import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../data/models/location_point.dart';
import '../../data/models/trip_session.dart';
import '../../data/repositories/trip_repository.dart';
import '../constants/app_constants.dart';
import '../network/app_exception.dart';
import '../network/result.dart';
import '../utils/date_time_utils.dart';
import 'location_queue.dart';
import 'location_source.dart';

enum TrackingState {
  /// No trip is being tracked.
  idle,

  /// Tracking started, no fix yet.
  waitingForFix,

  /// Points are reaching the server.
  live,

  /// Points are being queued because the last send failed.
  offline,

  /// Location permission was revoked or location services were turned off.
  permissionDenied,

  /// The server answered "No running trip found": GPS has been stopped.
  endedByServer,
}

/// Sends the bus position for the running trip every 10 seconds.
///
/// * Listens to a continuous position stream that keeps running in the
///   background (Android foreground service / iOS background location).
/// * Every [AppConstants.gpsSendInterval] it queues the newest fix and
///   flushes the queue in batches of up to 500, oldest first.
/// * Failed sends stay in the persistent [LocationQueue]; the queue is flushed
///   again on the next tick and as soon as connectivity returns.
/// * Stops by itself when the server says the trip is no longer running.
class TripTrackingService extends ChangeNotifier {
  TripTrackingService({
    required this._repository,
    required this._queue,
    required this._source,
    this._connectivityChanges,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final TripRepository _repository;
  final LocationQueue _queue;
  final LocationSource _source;
  final Stream<bool>? _connectivityChanges;
  final DateTime Function() _clock;

  StreamSubscription<Position>? _positionSub;
  StreamSubscription<bool>? _connectivitySub;
  Timer? _timer;

  TripSession? _session;
  TrackingState _state = TrackingState.idle;
  Position? _lastPosition;
  DateTime? _lastQueuedFix;
  DateTime? _lastSyncAt;
  bool _flushing = false;
  bool _ticking = false;

  TripSession? get session => _session;
  TrackingState get state => _state;
  Position? get lastPosition => _lastPosition;
  DateTime? get lastSyncAt => _lastSyncAt;
  int get pendingPoints => _queue.length;
  bool get isTracking => _session != null;

  /// Starts (or resumes) tracking [session]. Calling it again for the same
  /// trip is a no-op, so it is safe on app resume.
  Future<void> start(
    TripSession session, {
    required TrackingNotification notification,
  }) async {
    if (_session?.tripId == session.tripId && _positionSub != null) return;
    await _cancelStreams();

    _session = session;
    _queue.bindTrip(session.tripId);
    _lastQueuedFix = null;
    _setState(TrackingState.waitingForFix);

    _positionSub = _source
        .watch(notification)
        .listen(_onPosition, onError: _onPositionError);
    _connectivitySub = _connectivityChanges?.listen((online) {
      if (online) unawaited(flush());
    });
    _timer = Timer.periodic(AppConstants.gpsSendInterval, (_) => _tick());
    unawaited(_tick());
  }

  /// Stops GPS. With [clearQueue] unsent points are discarded (trip ended).
  Future<void> stop({bool clearQueue = false}) async {
    await _cancelStreams();
    _session = null;
    if (clearQueue) _queue.clear();
    _setState(TrackingState.idle);
  }

  /// Sends queued points now. Returns when the queue is empty or a send fails.
  Future<void> flush() async {
    final tripId = _session?.tripId;
    if (_flushing || tripId == null || _queue.isEmpty) return;
    _flushing = true;
    try {
      while (!_queue.isEmpty && _session?.tripId == tripId) {
        final batch = _queue.peek(AppConstants.maxLocationBatch);
        final result = await _repository.sendLocations(tripId, batch);
        // The trip was stopped or replaced while this batch was in flight
        // (e.g. ended by the driver): its queue and state are no longer ours.
        if (_session?.tripId != tripId) return;
        switch (result) {
          case Success():
            _queue.removeFirst(batch.length);
            _lastSyncAt = _clock();
            _setState(TrackingState.live);
          case Failure(:final error):
            await _handleSendError(error, batch.length, tripId);
            return;
        }
      }
    } finally {
      _flushing = false;
      notifyListeners();
    }
  }

  Future<void> _handleSendError(
    AppException error,
    int batchSize,
    int tripId,
  ) async {
    switch (error) {
      case BusinessException():
        // Usually "No running trip found", but the server sends other
        // refusals the same way (HTTP 400, status:false). Ask before
        // stopping GPS for the rest of the trip.
        final active = await _repository.getActiveTrip();
        if (_session?.tripId != tripId) return;
        switch (active) {
          case Success(:final data) when data?.tripId == tripId:
            // Still running: only this batch was refused. Drop it so it
            // does not block the queue.
            debugPrint('Dropping $batchSize refused GPS points: $error');
            _queue.removeFirst(batchSize);
          case Success():
            // The trip ended elsewhere. Stop sending.
            await _cancelStreams();
            _queue.clear();
            _session = null;
            _setState(TrackingState.endedByServer);
          case Failure():
            // Could not confirm: keep the points and retry next tick.
            _setState(TrackingState.offline);
        }
      case ValidationException():
        // A malformed batch would block the queue forever: drop it.
        debugPrint('Dropping $batchSize invalid GPS points: ${error.errors}');
        _queue.removeFirst(batchSize);
      case UnauthorizedException():
        // The session layer sends the user to login; keep the points.
        break;
      default:
        _setState(TrackingState.offline);
    }
  }

  void _onPosition(Position position) {
    _lastPosition = position;
    if (_state == TrackingState.waitingForFix ||
        _state == TrackingState.permissionDenied) {
      _setState(TrackingState.live);
    } else {
      notifyListeners();
    }
  }

  void _onPositionError(Object error) {
    debugPrint('Position stream error: $error');
    if (error is PermissionDeniedException ||
        error is LocationServiceDisabledException) {
      _setState(TrackingState.permissionDenied);
    }
  }

  @visibleForTesting
  Future<void> tick() => _tick();

  Future<void> _tick() async {
    if (_ticking || _session == null) return;
    _ticking = true;
    try {
      var position = _lastPosition;
      final now = _clock();
      final isStale =
          position == null ||
          now.difference(position.timestamp) > AppConstants.staleFixThreshold;
      if (isStale) {
        // Stationary buses may get no stream update: ask for a fresh fix so
        // the guardian does not see "No signal" at a long stop.
        final fresh = await _source.current();
        if (fresh != null) position = _lastPosition = fresh;
      }
      if (_session == null) return;

      if (position == null) {
        if (_state == TrackingState.live) {
          _setState(TrackingState.waitingForFix);
        }
      } else if (_lastQueuedFix == null ||
          position.timestamp.isAfter(_lastQueuedFix!)) {
        _queue.add(pointFromPosition(position));
        _lastQueuedFix = position.timestamp;
      }
      await flush();
    } finally {
      _ticking = false;
    }
  }

  @visibleForTesting
  static LocationPoint pointFromPosition(Position p) => LocationPoint(
    latitude: p.latitude,
    longitude: p.longitude,
    recordedAt: DateTimeUtils.toIsoWithOffset(p.timestamp),
    // Position.speed is m/s; the API expects km/h.
    speedKmh: p.speed >= 0 ? p.speed * 3.6 : null,
    heading: p.heading >= 0 ? p.heading.round().toString() : null,
    accuracy: p.accuracy > 0 ? p.accuracy : null,
  );

  void _setState(TrackingState state) {
    _state = state;
    notifyListeners();
  }

  Future<void> _cancelStreams() async {
    _timer?.cancel();
    _timer = null;
    await _positionSub?.cancel();
    _positionSub = null;
    await _connectivitySub?.cancel();
    _connectivitySub = null;
  }

  @override
  void dispose() {
    unawaited(_cancelStreams());
    super.dispose();
  }
}
