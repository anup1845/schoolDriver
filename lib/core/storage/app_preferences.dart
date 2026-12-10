import 'package:shared_preferences/shared_preferences.dart';

/// Non-secret key/value storage.
class AppPreferences {
  AppPreferences(this._prefs);

  static Future<AppPreferences> create() async =>
      AppPreferences(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  static const _userKey = 'driver_user';
  static const _localeKey = 'locale';
  static const _locationQueueKey = 'gps_queue_v1';
  static const _batteryPromptKey = 'battery_prompt_shown';
  static const _serverUrlKey = 'server_url';
  static const _lastLoginKey = 'last_login';

  String? get userJson => _prefs.getString(_userKey);
  Future<void> setUserJson(String? value) => value == null
      ? _prefs.remove(_userKey)
      : _prefs.setString(_userKey, value);

  String? get localeCode => _prefs.getString(_localeKey);
  Future<void> setLocaleCode(String code) => _prefs.setString(_localeKey, code);

  String? get locationQueue => _prefs.getString(_locationQueueKey);
  Future<void> setLocationQueue(String? value) => value == null
      ? _prefs.remove(_locationQueueKey)
      : _prefs.setString(_locationQueueKey, value);

  bool get batteryPromptShown => _prefs.getBool(_batteryPromptKey) ?? false;
  Future<void> setBatteryPromptShown() =>
      _prefs.setBool(_batteryPromptKey, true);

  /// Server chosen in the app; `null` uses the build default.
  String? get serverUrl => _prefs.getString(_serverUrlKey);
  Future<void> setServerUrl(String? value) => value == null
      ? _prefs.remove(_serverUrlKey)
      : _prefs.setString(_serverUrlKey, value);

  /// Pre-fills the email field on the next login.
  String? get lastLogin => _prefs.getString(_lastLoginKey);
  Future<void> setLastLogin(String value) =>
      _prefs.setString(_lastLoginKey, value);
}
