import 'package:flutter/widgets.dart';

import '../../core/base/base_view_model.dart';
import '../../core/services/locale_controller.dart';
import '../../core/services/permission_service.dart';
import '../../core/services/session_manager.dart';
import '../../core/services/trip_tracking_service.dart';
import '../../data/models/driver_user.dart';

class SettingsViewModel extends BaseViewModel {
  SettingsViewModel(
    this._session,
    this._locale,
    this._permissions,
    this._tracking,
  );

  final SessionManager _session;
  final LocaleController _locale;
  final PermissionService _permissions;
  final TripTrackingService _tracking;

  LocationAccess? locationAccess;
  bool batteryOk = false;
  bool notificationsOk = false;

  DriverUser? get user => _session.user;
  bool get tripRunning => _tracking.isTracking;

  String currentLanguage(BuildContext context) =>
      (_locale.locale ?? Localizations.localeOf(context)).languageCode;

  Future<void> refreshPermissions() async {
    final (location, battery, notifications) = await (
      _permissions.checkLocation(),
      _permissions.isBatteryOptimizationDisabled(),
      _permissions.isNotificationGranted(),
    ).wait;
    locationAccess = location;
    batteryOk = battery;
    notificationsOk = notifications;
    notify();
  }

  Future<void> fixLocation() async {
    final access = await _permissions.checkLocation();
    if (access == LocationAccess.deniedForever ||
        access == LocationAccess.whileInUse) {
      await _permissions.openAppSettings();
    } else if (access == LocationAccess.serviceDisabled) {
      await _permissions.openLocationSettings();
    } else {
      await _permissions.requestLocation();
    }
    await refreshPermissions();
  }

  Future<void> fixBattery() async {
    await _permissions.requestDisableBatteryOptimization();
    await refreshPermissions();
  }

  Future<void> fixNotifications() async {
    await _permissions.openAppSettings();
    await refreshPermissions();
  }

  Future<void> setLanguage(String code) => _locale.setLocale(Locale(code));

  Future<void> logout() => _session.signOut();
}
