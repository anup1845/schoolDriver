import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the Sanctum access token in the Keychain / Android Keystore, with an
/// in-memory copy so every request can read it synchronously.
class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'access_token';

  final FlutterSecureStorage _storage;
  String? _cached;

  String? get token => _cached;

  Future<String?> load() async {
    try {
      _cached = await _storage.read(key: _key);
    } catch (_) {
      // Corrupted keystore after reinstall: treat as signed out.
      _cached = null;
    }
    return _cached;
  }

  Future<void> save(String token) async {
    _cached = token;
    await _storage.write(key: _key, value: token);
  }

  Future<void> clear() async {
    _cached = null;
    try {
      await _storage.delete(key: _key);
    } catch (_) {
      // Unreadable keystore: nothing usable to delete.
    }
  }
}
