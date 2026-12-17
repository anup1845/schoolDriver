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
import 'tracking_keep_alive.dart';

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

/// Records the bus position during a trip and uploads it in batches.
///
/// Follows the backend's "smooth road-following movement" guide:
///
/// * **Record** every fix that passes [shouldRecord]: one every 2 s while
///   moving (sooner after 10 m), one every 10 s while standing, never a
///   fix worse than 50 m, older than the previous one or mocked (release).
/// * **Upload** everything recorded once every 5 s, oldest first, at most
///   500 per request. The first point of a trip goes out at once.
/// * **Heartbeat**: a standing bus may get no stream updates (iOS distance
///   filter), so if nothing was recorded for 10 s a one-shot fix is taken.
/// * **Offline**: failed uploads stay in the persistent [LocationQueue] and
///   go out on the next upload or as soon as connectivity returns.
/// * Stops by itself when the server says the trip is no longer running.
///
/// Listeners are told about state and sync changes only. The fast-moving
/// position is a separate [position] listenable, so widgets that show the
/// GPS state are not rebuilt on every fix.
class TripTrackingService extends ChangeNotifier {
  TripTrackingService({
    required this._repository,
    required this._queue,
    required this._source,
    this._connectivityChanges,
    this._store,
    this._keepAlive = const NoopKeepAlive(),
    DateTime Function()? clock,
    bool? allowMockedLocations,
  }) : _clock = clock ?? DateTime.now,
       _allowMocked = allowMockedLocations ?? !kReleaseMode;

  final ActiveTripStore? _store;
  final TrackingKeepAlive _keepAlive;

  /// Chains [start] and [stop] so they never interleave.
  Future<void> _lifecycle = Future.value();

  final TripRepository _repository;
  final LocationQueue _queue;
  final LocationSource _source;
  final Stream<bool>? _connectivityChanges;
  final DateTime Function() _clock;

  /// Mock locations (emulator, GPX playback) are only accepted in
  /// debug/profile builds: never send a faked bus position for real.
  final bool _allowMocked;

  StreamSubscription<Position>? _positionSub;
  StreamSubscription<bool>? _connectivitySub;
  Timer? _uploadTimer;
  Timer? _heartbeatTimer;

  TripSession? _session;
  TrackingState _state = TrackingState.idle;
  final ValueNotifier<Position?> _position = ValueNotifier(null);

  /// The last fix that was queued for the server.
  Position? _lastRecorded;

  /// Phone time when [_lastRecorded] was queued (heartbeat timing).
  DateTime? _lastRecordedAt;
  DateTime? _lastSyncAt;
  bool _flushing = false;
  bool _heartbeating = false;

  TripSession? get session => _session;
  TrackingState get state => _state;

  /// Every usable fix from the GPS, for the driver's own map. Changes up to
  /// once a second while driving.
  ValueListenable<Position?> get position => _position;
  Position? get lastPosition => _position.value;
  DateTime? get lastSyncAt => _lastSyncAt;
  int get pendingPoints => _queue.length;
  bool get isTracking => _session != null;

  /// Starts (or resumes) tracking [session]. Calling it again for the same
  /// trip is a no-op, so it is safe on app resume. Calls are serialised:
  /// the startup resume and the trip screen may both ask at once.
  Future<void> start(
    TripSession session, {
    required TrackingNotification notification,
  }) {
    final next = _lifecycle.then((_) => _start(session, notification));
    _lifecycle = next.catchError((Object _) {});
    return next;
  }

  Future<void> _start(
    TripSession session,
    TrackingNotification notification,
  ) async {
    if (_session?.tripId == session.tripId && _positionSub != null) return;
    await _cancelStreams();

    _session = session;
    _queue.bindTrip(session.tripId);
    _lastRecorded = null;
    _lastRecordedAt = null;
    _setState(TrackingState.waitingForFix);
    // Saved first, so a crash right after still resumes this trip.
    await _store?.save(session, notification);
    unawaited(_keepAlive.setTripActive(true));

    _positionSub = _source
        .watch(notification)
        .listen(_onPosition, onError: _onPositionError);
    _connectivitySub = _connectivityChanges?.listen((online) {
      if (online) unawaited(flush());
    });
    _uploadTimer = Timer.periodic(
      AppConstants.gpsUploadInterval,
      (_) => unawaited(flush()),
    );
    // Checked often so a standing bus keeps its 10 s rhythm.
    _heartbeatTimer = Timer.periodic(
      AppConstants.gpsRecordInterval,
      (_) => unawaited(_heartbeat()),
    );
    // Points left from before a restart, then a first fix right away.
    unawaited(tick());
  }

  /// The trip saved by the last [start] that was not stopped, if any.
  SavedTracking? get savedTrip => _store?.read();

  /// Restarts tracking for the saved trip (app restarted without a screen,
  /// or woken by the native keep-alive). Returns whether a trip is tracked.
  Future<bool> resumeSaved() async {
    if (isTracking) return true;
    final saved = savedTrip;
    if (saved == null) {
      // A stray watchdog with nothing to watch.
      unawaited(_keepAlive.setTripActive(false));
      return false;
    }
    await start(saved.session, notification: saved.notification);
    return true;
  }

  /// Stops GPS. With [clearQueue] unsent points are discarded (trip ended).
  Future<void> stop({bool clearQueue = false}) {
    final next = _lifecycle.then((_) async {
      await _cancelStreams();
      _session = null;
      if (clearQueue) _queue.clear();
      await _forgetTrip();
      _setState(TrackingState.idle);
    });
    _lifecycle = next.catchError((Object _) {});
    return next;
  }

  /// The trip is over for good: nothing must resume it later.
  Future<void> _forgetTrip() async {
    await _store?.clear();
    await _keepAlive.setTripActive(false);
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
            _state = TrackingState.live;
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
            await _forgetTrip();
            _state = TrackingState.endedByServer;
          case Failure():
            // Could not confirm: keep the points and retry next upload.
            _state = TrackingState.offline;
        }
      case ValidationException():
        // A malformed batch would block the queue forever: drop it.
        debugPrint('Dropping $batchSize invalid GPS points: ${error.errors}');
        _queue.removeFirst(batchSize);
      case UnauthorizedException():
        // The session layer sends the user to login; keep the points.
        break;
      default:
        _state = TrackingState.offline;
    }
  }

  void _onPosition(Position position) {
    if (_session == null || !_isUsable(position)) return;
    _position.value = position;
    if (_state == TrackingState.waitingForFix ||
        _state == TrackingState.permissionDenied) {
      _setState(TrackingState.live);
    }
    _record(position);
  }

  void _onPositionError(Object error) {
    debugPrint('Position stream error: $error');
    if (error is PermissionDeniedException ||
        error is LocationServiceDisabledException) {
      _setState(TrackingState.permissionDenied);
    }
  }

  bool _isUsable(Position p) =>
      (_allowMocked || !p.isMocked) &&
      p.latitude.isFinite &&
      p.longitude.isFinite &&
      // Accuracy 0 means "unknown" on some devices: keep those.
      (!p.accuracy.isFinite || p.accuracy <= AppConstants.gpsMaxAccuracyMetres);

  /// Queues [p] if [shouldRecord] says so. The first point of a trip is
  /// uploaded at once so guardians see the bus without waiting.
  void _record(Position p) {
    if (!shouldRecord(p, _lastRecorded)) return;
    final isFirst = _lastRecorded == null;
    _lastRecorded = p;
    _lastRecordedAt = _clock();
    _queue.add(pointFromPosition(p));
    if (isFirst) {
      unawaited(flush());
    } else if (_state == TrackingState.offline) {
      notifyListeners(); // pending count on the GPS chip
    }
  }

  /// The recording rules for a fix that passed accuracy and mock checks.
  @visibleForTesting
  static bool shouldRecord(Position p, Position? last) {
    if (last == null) return true;
    // Older or repeated fix: the server would ignore it for the position.
    if (!p.timestamp.isAfter(last.timestamp)) return false;

    final gap = p.timestamp.difference(last.timestamp);
    final moved = Geolocator.distanceBetween(
      last.latitude,
      last.longitude,
      p.latitude,
      p.longitude,
    );
    final standing =
        (p.speed.isNaN || p.speed < AppConstants.gpsStandingSpeed) &&
        moved < AppConstants.gpsStandingRadiusMetres;
    if (standing) return gap >= AppConstants.gpsHeartbeatInterval;

    return gap >= AppConstants.gpsRecordInterval ||
        (moved >= AppConstants.gpsRecordDistanceMetres &&
            gap >= AppConstants.gpsMinRecordGap);
  }

  /// One heartbeat check, then an upload. Exposed for tests.
  @visibleForTesting
  Future<void> tick() async {
    await _heartbeat();
    await flush();
  }

  /// Makes sure a standing bus still sends a point every 10 s.
  Future<void> _heartbeat() async {
    if (_heartbeating || _session == null) return;
    final now = _clock();
    final lastAt = _lastRecordedAt;
    if (lastAt != null &&
        now.difference(lastAt) < AppConstants.gpsHeartbeatInterval) {
      return;
    }
    _heartbeating = true;
    try {
      var fix = _position.value;
      if (fix == null ||
          now.difference(fix.timestamp) > AppConstants.staleFixThreshold) {
        fix = await _source.current();
      }
      if (_session == null) return;
      if (fix == null) {
        if (_state == TrackingState.live && _lastRecorded == null) {
          _setState(TrackingState.waitingForFix);
        }
        return;
      }
      _onPosition(fix);
    } finally {
      _heartbeating = false;
    }
  }

  @visibleForTesting
  static LocationPoint pointFromPosition(Position p) {
    final moving = p.speed.isFinite && p.speed >= AppConstants.gpsStandingSpeed;
    return LocationPoint(
      latitude: p.latitude,
      longitude: p.longitude,
      recordedAt: DateTimeUtils.toIsoWithOffset(p.timestamp),
      // Position.speed is m/s (negative when unknown); the API wants km/h.
      speedKmh: p.speed.isFinite && p.speed >= 0 ? p.speed * 3.6 : null,
      // Degrees 0-360. Under 1 m/s the GPS course is random: send none.
      heading: moving && p.heading.isFinite && p.heading >= 0
          ? p.heading % 360
          : null,
      accuracy: p.accuracy.isFinite && p.accuracy > 0 ? p.accuracy : null,
    );
  }

  void _setState(TrackingState state) {
    _state = state;
    notifyListeners();
  }

  Future<void> _cancelStreams() async {
    _uploadTimer?.cancel();
    _uploadTimer = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    await _positionSub?.cancel();
    _positionSub = null;
    await _connectivitySub?.cancel();
    _connectivitySub = null;
  }

  @override
  void dispose() {
    unawaited(_cancelStreams());
    _position.dispose();
    super.dispose();
  }
}
