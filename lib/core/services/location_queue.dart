import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../data/models/location_point.dart';
import '../constants/app_constants.dart';
import '../storage/app_preferences.dart';
import '../utils/json_parsing.dart';

/// Persistent FIFO of GPS points not yet accepted by the server.
///
/// Survives app restarts, so points recorded offline (or right before the app
/// was killed) are still delivered, oldest first, when the network returns.
///
/// A point is recorded every 2 s while driving. A short queue (the normal
/// case, flushed every 5 s) is saved on every change. A long offline queue
/// is saved at most once per [persistDelay], so the whole backlog is not
/// re-encoded for each new point.
class LocationQueue {
  LocationQueue(
    this._prefs, {
    this._capacity = AppConstants.maxQueuedLocations,
    this.persistDelay = const Duration(seconds: 5),
  }) {
    _restore();
  }

  final AppPreferences _prefs;
  final int _capacity;
  final Duration persistDelay;

  /// Up to this many points are saved immediately on every add.
  static const eagerPersistLimit = 100;
  Timer? _persistTimer;
  final List<LocationPoint> _points = [];
  int? _tripId;

  int? get tripId => _tripId;
  int get length => _points.length;
  bool get isEmpty => _points.isEmpty;

  /// Ties the queue to [tripId]. Points of an older trip are dropped: the
  /// server refuses points for a trip that is no longer running.
  void bindTrip(int tripId) {
    if (_tripId == tripId) return;
    _tripId = tripId;
    _points.clear();
    _persist();
  }

  void add(LocationPoint point) {
    _points.add(point);
    if (_points.length > _capacity) {
      _points.removeRange(0, _points.length - _capacity);
    }
    if (_points.length <= eagerPersistLimit) {
      _persist();
    } else {
      _persistTimer ??= Timer(persistDelay, _persist);
    }
  }

  /// Up to [count] of the oldest points.
  List<LocationPoint> peek(int count) => List.unmodifiable(_points.take(count));

  void removeFirst(int count) {
    _points.removeRange(0, count.clamp(0, _points.length));
    _persist();
  }

  void clear() {
    _points.clear();
    _tripId = null;
    _persist();
  }

  void _restore() {
    final raw = _prefs.locationQueue;
    if (raw == null) return;
    try {
      final json = jsonDecode(raw) as Json;
      _tripId = asInt(json['trip_id']);
      _points.addAll(asJsonList(json['points']).map(LocationPoint.fromJson));
    } catch (e) {
      debugPrint('Discarding unreadable GPS queue: $e');
      unawaited(_prefs.setLocationQueue(null));
    }
  }

  void _persist() {
    _persistTimer?.cancel();
    _persistTimer = null;
    final value = _tripId == null && _points.isEmpty
        ? null
        : jsonEncode({
            'trip_id': _tripId,
            'points': _points.map((p) => p.toJson()).toList(),
          });
    unawaited(_prefs.setLocationQueue(value));
  }
}
