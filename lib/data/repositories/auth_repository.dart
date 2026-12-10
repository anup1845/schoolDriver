import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../core/network/app_exception.dart';
import '../../core/network/result.dart';
import '../../core/storage/app_preferences.dart';
import '../../core/storage/token_storage.dart';
import '../../core/utils/json_parsing.dart';
import '../models/driver_user.dart';

abstract interface class AuthRepository {
  /// Signs in with email or username. Stores the token on success.
  Future<Result<DriverUser>> login({
    required String login,
    required String password,
    String? deviceToken,
  });

  /// Restores a stored session, or `null` when signed out.
  Future<DriverUser?> restoreSession();

  /// Registers the FCM token so pushes arrive.
  Future<Result<void>> updateDeviceToken(String token);

  /// Revokes the token on the server (best effort), then clears it locally.
  Future<void> logout();

  /// Clears the stored session without calling the server (token expired).
  Future<void> clearSession();
}

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._api, this._tokens, this._prefs);

  final ApiClient _api;
  final TokenStorage _tokens;
  final AppPreferences _prefs;

  @override
  Future<Result<DriverUser>> login({
    required String login,
    required String password,
    String? deviceToken,
  }) => guard(() async {
    final envelope = await _api.post(
      ApiEndpoints.login,
      body: {
        'email': login.trim(),
        'password': password,
        'device_token': ?deviceToken,
        // A driver's phone stays signed in between shifts.
        'keep_logged_in': true,
      },
    );
    final userJson = asJson(envelope.dataAsMap['user']);
    final token = asString(userJson?['access_token']);
    if (userJson == null || token == null || token.isEmpty) {
      throw const ParseException('Missing access token');
    }
    final user = DriverUser.fromJson(userJson);
    await _tokens.save(token);
    await _prefs.setUserJson(jsonEncode(user.toJson()));
    return user;
  });

  @override
  Future<DriverUser?> restoreSession() async {
    final token = await _tokens.load();
    if (token == null || token.isEmpty) return null;
    final raw = _prefs.userJson;
    if (raw == null) return const DriverUser(id: 0, name: '');
    try {
      return DriverUser.fromJson(jsonDecode(raw) as Json);
    } catch (_) {
      return const DriverUser(id: 0, name: '');
    }
  }

  @override
  Future<Result<void>> updateDeviceToken(String token) => guard(() async {
    await _api.post(
      ApiEndpoints.updateDeviceToken,
      body: {'device_token': token},
    );
  });

  @override
  Future<void> logout() async {
    final result = await guard(
      () => _api.post(ApiEndpoints.logout).timeout(const Duration(seconds: 5)),
    );
    if (result case Failure(:final error)) {
      // The local session is cleared anyway; the token expires on its own.
      debugPrint('Server logout failed: $error');
    }
    await clearSession();
  }

  @override
  Future<void> clearSession() async {
    await _tokens.clear();
    await _prefs.setUserJson(null);
  }
}
