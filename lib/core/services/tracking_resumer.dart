import 'package:flutter/widgets.dart';

import '../../data/repositories/trip_repository.dart';
import '../network/app_exception.dart';
import '../network/result.dart';
import 'permission_service.dart';
import 'trip_tracking_service.dart';

/// Brings back GPS for a trip that was running when the app went away,
/// without waiting for any screen.
///
/// Runs at every app start (also a start without UI: Android boot, app
/// update or watchdog alarm; iOS relaunch for a location change) and
/// whenever the native keep-alive asks. Safe to call any time: it does
/// nothing when no trip is saved or the trip is already tracked.
class TrackingResumer {
  TrackingResumer({
    required this._tracking,
    required this._trips,
    required this._permissions,
    required this._loadToken,
    bool Function()? isForeground,
  }) : _isForeground = isForeground ?? _appIsVisible;

  final TripTrackingService _tracking;
  final TripRepository _trips;
  final PermissionService _permissions;
  final Future<String?> Function() _loadToken;
  final bool Function() _isForeground;
  bool _running = false;

  static bool _appIsVisible() =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  Future<void> resumeIfNeeded() async {
    if (_running) return;
    _running = true;
    try {
      await _resume();
    } catch (e, s) {
      debugPrint('Resuming tracking failed: $e\n$s');
    } finally {
      _running = false;
    }
  }

  Future<void> _resume() async {
    final saved = _tracking.savedTrip;
    if (saved == null) {
      await _tracking.resumeSaved(); // clears a stray native watchdog
      return;
    }
    final tripId = saved.session.tripId;

    final token = await _loadToken();
    if (token == null || token.isEmpty) {
      // Signed out meanwhile: the trip cannot be reported any more.
      await _tracking.stop(clearQueue: true);
      return;
    }

    if (!_tracking.isTracking) {
      final access = await _permissions.checkLocation();
      if (!access.canTrack) return; // the trip screen will ask
      // Without a screen Android only lets a location service start with
      // "Allow all the time" and no battery optimisation; starting it
      // anyway would crash. The trip screen resumes it when opened.
      if (!_isForeground() &&
          !await _permissions.canTrackWithoutScreen(access)) {
        debugPrint('Saved trip $tripId waits for the app to be opened');
        return;
      }
      await _tracking.resumeSaved();
    }

    // GPS runs from here (offline too). Make sure the trip still runs.
    final active = await _trips.getActiveTrip();
    final stillOurs = _tracking.session?.tripId == tripId;
    switch (active) {
      case Success(:final data) when data?.tripId != tripId && stillOurs:
        debugPrint('Saved trip $tripId is no longer running: stopping GPS');
        await _tracking.stop(clearQueue: true);
      case Failure(error: UnauthorizedException()) when stillOurs:
        await _tracking.stop(clearQueue: true);
      default:
        break; // running, or offline: keep tracking
    }
  }
}
