import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../data/models/trip_session.dart';
import '../../data/models/trip_type.dart';
import '../storage/app_preferences.dart';
import '../utils/json_parsing.dart';
import 'location_source.dart';

/// The trip being tracked, saved on the phone so tracking can resume without
/// any screen: after the app was swiped away and its process later killed,
/// after a reboot, an app update, or an iOS relaunch for a location change.
class SavedTracking {
  const SavedTracking({required this.session, required this.notification});

  final TripSession session;
  final TrackingNotification notification;
}

class ActiveTripStore {
  ActiveTripStore(this._prefs);

  final AppPreferences _prefs;

  SavedTracking? read() {
    final raw = _prefs.activeTracking;
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Json;
      final tripId = asInt(json['trip_id']);
      if (tripId == null) return null;
      return SavedTracking(
        session: TripSession(
          tripId: tripId,
          scheduleId: asInt(json['schedule_id']) ?? 0,
          type: TripType.fromApi(asString(json['type'])),
        ),
        notification: TrackingNotification(
          title: asString(json['title']) ?? '',
          text: asString(json['text']) ?? '',
        ),
      );
    } catch (e) {
      debugPrint('Discarding unreadable saved trip: $e');
      return null;
    }
  }

  Future<void> save(TripSession session, TrackingNotification n) =>
      _prefs.setActiveTracking(
        jsonEncode({
          'trip_id': session.tripId,
          'schedule_id': session.scheduleId,
          'type': session.type.apiValue,
          'title': n.title,
          'text': n.text,
        }),
      );

  Future<void> clear() => _prefs.setActiveTracking(null);
}

/// Native help that keeps a trip tracked when Flutter alone cannot:
///
/// * Android: a 15-minute watchdog alarm, and a boot / app-update receiver,
///   which bring the app back (without a screen) if the system killed it.
/// * iOS: significant-location-change monitoring, so iOS relaunches the
///   app in the background after the driver swiped it away.
///
/// Native code calls [onResumeRequested] when it has woken the app.
abstract interface class TrackingKeepAlive {
  Future<void> setTripActive(bool active);
  set onResumeRequested(Future<void> Function()? handler);
}

class NoopKeepAlive implements TrackingKeepAlive {
  const NoopKeepAlive();

  @override
  Future<void> setTripActive(bool active) async {}

  @override
  set onResumeRequested(Future<void> Function()? handler) {}
}

class PlatformKeepAlive implements TrackingKeepAlive {
  static const _channel = MethodChannel('school_driver/background');

  Future<void> Function()? _handler;

  @override
  set onResumeRequested(Future<void> Function()? handler) {
    _handler = handler;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'resumeTracking') await _handler?.call();
    });
  }

  @override
  Future<void> setTripActive(bool active) async {
    try {
      await _channel.invokeMethod<void>('setTripActive', active);
    } on MissingPluginException {
      // Platforms without the native side (tests, desktop): nothing to do.
    } on PlatformException catch (e) {
      debugPrint('Keep-alive $active failed: $e');
    }
  }
}
