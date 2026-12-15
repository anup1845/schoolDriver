import 'secrets.dart';

/// Environment configuration.
///
/// The server can be set three ways (highest priority first):
/// 1. In the app: Login → "School server" (saved on the device),
/// 2. At build time: `flutter run --dart-define=BASE_URL=https://school.com`,
/// 3. [defaultBaseUrl].
abstract final class AppConfig {
  /// Live development backend (HTTPS, behind Cloudflare).
  ///
  /// For a local Laravel server use the in-app server sheet or
  /// `--dart-define=BASE_URL=http://demoschool.<lan-ip>.nip.io:8000`.
  static const String defaultBaseUrl = 'https://development2.radarschool.com';

  static const String _baseUrlOverride = String.fromEnvironment('BASE_URL');

  static String _baseUrl = normalizeBaseUrl(
    _baseUrlOverride.isNotEmpty ? _baseUrlOverride : defaultBaseUrl,
  );

  /// The school's own domain, without a trailing slash. Paths start with `/api`.
  static String get baseUrl => _baseUrl;

  static void setBaseUrl(String url) => _baseUrl = normalizeBaseUrl(url);

  /// The build-time default (used by "Reset" in server settings).
  static String get buildDefaultBaseUrl => normalizeBaseUrl(
    _baseUrlOverride.isNotEmpty ? _baseUrlOverride : defaultBaseUrl,
  );

  /// Accepts what people type (`school.com`, `https://school.com/`,
  /// `https://school.com/api`) and returns `https://school.com`.
  static String normalizeBaseUrl(String input) {
    var url = input.trim();
    if (url.isEmpty) return url;
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'https://$url';
    }
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    if (url.endsWith('/api')) url = url.substring(0, url.length - 4);
    return url;
  }

  /// SOS is not part of Phase 1: the server answers 404 until the school
  /// sets `TRANSPORT_SOS_ENABLED=true`. Build with `--dart-define=SOS_ENABLED=true`
  /// once the backend team switches it on.
  static const bool sosEnabled = bool.fromEnvironment('SOS_ENABLED');

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);

  /// Google Maps Platform key for the Routes API (road-following polylines).
  /// The native SDK keys are set in android/local.properties and
  /// ios/Flutter/Secrets.xcconfig.
  static const String mapsApiKey = String.fromEnvironment(
    'MAPS_API_KEY',
    defaultValue: Secrets.mapsApiKey,
  );

  /// Turns a relative media path (e.g. `backend/uploads/vehicles/x.jpg`) into
  /// an absolute URL. Absolute URLs are returned untouched.
  static String? resolveMediaUrl(String? path) {
    if (path == null || path.trim().isEmpty) return null;
    final value = path.trim();
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    final relative = value.startsWith('/') ? value.substring(1) : value;
    return '$baseUrl/$relative';
  }
}
