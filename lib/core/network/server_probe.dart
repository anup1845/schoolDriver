import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Checks whether a school server answers at all (any HTTP response counts),
/// so the login screen can tell "wrong password" from "can't reach server".
class ServerProbe {
  ServerProbe({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 6),
              receiveTimeout: const Duration(seconds: 6),
              validateStatus: (_) => true,
              headers: {'Accept': 'application/json'},
            ),
          );

  final Dio _dio;

  Future<bool> isReachable(String baseUrl) async {
    final uri = Uri.tryParse('$baseUrl/api/login');
    if (uri == null || uri.host.isEmpty) return false;
    try {
      final response = await _dio.getUri<Object?>(uri);
      return response.statusCode != null;
    } on DioException catch (e) {
      debugPrint('Server probe $uri failed: ${e.type.name} ${e.error ?? ''}');
      return false;
    }
  }
}
