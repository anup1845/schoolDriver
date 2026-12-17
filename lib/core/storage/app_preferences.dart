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
  static const _schoolKey = 'school';
  static const _lastLoginKey = 'last_login';
  static const _themeModeKey = 'theme_mode';
  static const _onboardingKey = 'onboarding_seen';
  static const _installedKey = 'installed';
  static const _activeTrackingKey = 'active_tracking_v1';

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

  /// The trip being tracked (see `ActiveTripStore`), or `null`.
  String? get activeTracking => _prefs.getString(_activeTrackingKey);
  Future<void> setActiveTracking(String? value) => value == null
      ? _prefs.remove(_activeTrackingKey)
      : _prefs.setString(_activeTrackingKey, value);

  bool get batteryPromptShown => _prefs.getBool(_batteryPromptKey) ?? false;
  Future<void> setBatteryPromptShown() =>
      _prefs.setBool(_batteryPromptKey, true);

  /// Server chosen in the app; `null` uses the build default.
  String? get serverUrl => _prefs.getString(_serverUrlKey);
  Future<void> setServerUrl(String value) =>
      _prefs.setString(_serverUrlKey, value);

  /// The chosen school (see `SchoolRepository`), or `null`.
  String? get schoolJson => _prefs.getString(_schoolKey);
  Future<void> setSchoolJson(String value) =>
      _prefs.setString(_schoolKey, value);

  /// Pre-fills the email field on the next login.
  String? get lastLogin => _prefs.getString(_lastLoginKey);
  Future<void> setLastLogin(String value) =>
      _prefs.setString(_lastLoginKey, value);

  /// `light`, `dark` or `null` (follow the phone).
  String? get themeMode => _prefs.getString(_themeModeKey);
  Future<void> setThemeMode(String? value) => value == null
      ? _prefs.remove(_themeModeKey)
      : _prefs.setString(_themeModeKey, value);

  /// The welcome slides were finished or skipped once on this phone.
  bool get onboardingSeen => _prefs.getBool(_onboardingKey) ?? false;
  Future<void> setOnboardingSeen() => _prefs.setBool(_onboardingKey, true);

  /// First launch after installing: nothing saved yet. iOS wipes these
  /// preferences on uninstall but keeps the Keychain, so a token found now
  /// is left over from an old install. An update keeps the preferences
  /// (a signed-in driver always has [userJson]), so it is not "fresh".
  bool get isFreshInstall =>
      !_prefs.containsKey(_installedKey) && _prefs.getKeys().isEmpty;
  Future<void> markInstalled() => _prefs.setBool(_installedKey, true);
}
