import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

enum LocationAccess {
  /// "Allow all the time": tracking survives a locked screen.
  always,

  /// Works while the app is open; Android's foreground service keeps it going,
  /// but "always" is still recommended.
  whileInUse,
  denied,
  deniedForever,
  serviceDisabled;

  bool get canTrack => this == always || this == whileInUse;
}

/// Wraps the location, background-location, battery and notification
/// permissions the trip tracking needs.
class PermissionService {
  Future<LocationAccess> checkLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceDisabled;
    }
    return _map(await Geolocator.checkPermission());
  }

  /// Requests "while in use" first, then upgrades to "all the time"
  /// (on Android 11+ this opens the system settings page).
  Future<LocationAccess> requestLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceDisabled;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.whileInUse) {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        // geolocator asks iOS for "Always" because Info.plist declares
        // NSLocationAlwaysAndWhenInUseUsageDescription.
        permission = await Geolocator.requestPermission();
      } else {
        try {
          final status = await ph.Permission.locationAlways.request();
          if (status.isGranted) return LocationAccess.always;
        } catch (e) {
          debugPrint('locationAlways request failed: $e');
        }
      }
    }
    return _map(permission);
  }

  /// Android 13+: the foreground-service notification needs this.
  Future<void> requestNotifications() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    if (await ph.Permission.notification.isDenied) {
      await ph.Permission.notification.request();
    }
  }

  Future<bool> isNotificationGranted() => ph.Permission.notification.isGranted;

  /// Battery optimisation only exists on Android.
  Future<bool> isBatteryOptimizationDisabled() async {
    if (defaultTargetPlatform != TargetPlatform.android) return true;
    return ph.Permission.ignoreBatteryOptimizations.isGranted;
  }

  Future<bool> requestDisableBatteryOptimization() async {
    if (defaultTargetPlatform != TargetPlatform.android) return true;
    return (await ph.Permission.ignoreBatteryOptimizations.request()).isGranted;
  }

  /// Whether GPS may be (re)started while no screen of the app is open.
  /// Android needs "Allow all the time" and an exemption from battery
  /// optimisation to start a location service from the background; iOS
  /// needs "Always".
  Future<bool> canTrackWithoutScreen([LocationAccess? access]) async {
    access ??= await checkLocation();
    if (access != LocationAccess.always) return false;
    return isBatteryOptimizationDisabled();
  }

  Future<bool> openAppSettings() => ph.openAppSettings();

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  static LocationAccess _map(LocationPermission p) => switch (p) {
    LocationPermission.always => LocationAccess.always,
    LocationPermission.whileInUse => LocationAccess.whileInUse,
    LocationPermission.deniedForever => LocationAccess.deniedForever,
    _ => LocationAccess.denied,
  };
}
