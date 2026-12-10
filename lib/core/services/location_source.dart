import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

/// Text of the persistent Android notification shown while tracking.
class TrackingNotification {
  const TrackingNotification({required this.title, required this.text});

  final String title;
  final String text;
}

/// Abstraction over the device GPS so the tracking logic can be unit-tested.
abstract interface class LocationSource {
  /// Continuous updates that keep running in the background
  /// (Android foreground service, iOS background location mode).
  Stream<Position> watch(TrackingNotification notification);

  /// One-shot fix, or `null` if none within [timeLimit].
  Future<Position?> current({Duration timeLimit});
}

class GeolocatorLocationSource implements LocationSource {
  @override
  Stream<Position> watch(TrackingNotification notification) =>
      Geolocator.getPositionStream(locationSettings: _settings(notification));

  @override
  Future<Position?> current({
    Duration timeLimit = const Duration(seconds: 8),
  }) async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeLimit,
        ),
      );
    } catch (e) {
      debugPrint('One-shot GPS read failed: $e');
      return null;
    }
  }

  static LocationSettings _settings(TrackingNotification n) {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return AndroidSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 0,
          intervalDuration: const Duration(seconds: 5),
          foregroundNotificationConfig: ForegroundNotificationConfig(
            notificationTitle: n.title,
            notificationText: n.text,
            notificationChannelName: 'Trip tracking',
            setOngoing: true,
            enableWakeLock: true,
            enableWifiLock: true,
          ),
        );
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        return AppleSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          activityType: ActivityType.automotiveNavigation,
          distanceFilter: 0,
          pauseLocationUpdatesAutomatically: false,
          allowBackgroundLocationUpdates: true,
          showBackgroundLocationIndicator: true,
        );
      default:
        return const LocationSettings(accuracy: LocationAccuracy.high);
    }
  }
}
