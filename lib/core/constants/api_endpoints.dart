import '../config/app_config.dart';

/// All backend paths used by the driver app (see the backend tracking guide).
abstract final class ApiEndpoints {
  static const String login = '/api/login';
  static const String logout = '/api/logout';
  static const String updateDeviceToken = '/api/update-device-token';

  // Central school directory: absolute, so never sent to a school's server.
  static const String _saas = '${AppConfig.directoryUrl}/api/saas';
  static const String saasCountries = '$_saas/get-country';
  static String saasCities(int countryId) => '$_saas/get-city/$countryId';
  static String saasSchools(int cityId) => '$_saas/get-school/$cityId';

  // Driver duty
  static const String todaySchedules = '/api/driver/duty/schedules/today';
  static String scheduleStudents(int scheduleId) =>
      '/api/driver/duty/schedules/$scheduleId/students';

  // Driver trip
  static const String activeTrip = '/api/driver/trip/active';
  static const String startTrip = '/api/driver/trip/start';
  static const String endTrip = '/api/driver/trip/end';
  static String tripLocation(int tripId) => '/api/driver/trip/$tripId/location';

  // Check in / check out / absent
  static const String enrollmentReports = '/api/driver/enrollment/reports';

  /// Phase 2: returns 404 until the school enables it. See [AppConfig.sosEnabled].
  static const String sos = '/api/driver/sos';
}
