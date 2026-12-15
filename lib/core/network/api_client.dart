import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../utils/date_time_utils.dart';
import 'app_exception.dart';

/// The backend's response envelope: `{ "status": true, "message": "...", "data": ... }`.
class ApiEnvelope {
  const ApiEnvelope({required this.message, required this.data});

  final String message;
  final Object? data;

  Map<String, dynamic> get dataAsMap {
    final value = data;
    if (value is Map<String, dynamic>) return value;
    throw const ParseException('Expected an object in "data"');
  }

  Map<String, dynamic>? get dataAsMapOrNull =>
      data is Map<String, dynamic> ? data! as Map<String, dynamic> : null;

  List<Map<String, dynamic>> get dataAsList {
    final value = data;
    if (value is List) return value.whereType<Map<String, dynamic>>().toList();
    if (value == null) return const [];
    throw const ParseException('Expected a list in "data"');
  }
}

/// Thin wrapper around Dio that:
/// * adds `Accept`, `Content-Type` and `Authorization: Bearer` headers,
/// * unwraps the envelope and turns `"status": false` into [BusinessException]
///   (business errors come back with HTTP 200),
/// * maps HTTP 401 / 403 / 422 / 5xx and connection errors to [AppException]s,
/// * calls [onUnauthorized] on 401 and [onForbidden] on 403 so the session
///   can be cleared,
/// * reports the server's `Date` header to [onServerDate] (clock check).
class ApiClient {
  ApiClient({
    required this._tokenProvider,
    required this._onUnauthorized,
    this._onForbidden,
    this._onServerDate,
    Dio? dio,
  }) : _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = AppConfig.baseUrl
      ..connectTimeout = AppConfig.connectTimeout
      ..receiveTimeout = AppConfig.receiveTimeout
      ..sendTimeout = AppConfig.receiveTimeout
      ..responseType = ResponseType.json
      // We inspect every status ourselves.
      ..validateStatus = (_) => true;

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          // Read on every request: the server can be changed at runtime.
          options.baseUrl = AppConfig.baseUrl;
          options.headers['Accept'] = 'application/json';
          if (options.data != null) {
            options.headers['Content-Type'] = 'application/json';
          }
          final token = _tokenProvider();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
    if (kDebugMode) {
      _dio.interceptors.add(
        LogInterceptor(
          requestHeader: false,
          responseHeader: false,
          requestBody: true,
          responseBody: true,
          logPrint: (line) => debugPrint(line.toString()),
        ),
      );
    }
  }

  final Dio _dio;
  final String? Function() _tokenProvider;
  final VoidCallback _onUnauthorized;
  final VoidCallback? _onForbidden;
  final void Function(DateTime serverUtc)? _onServerDate;

  Future<ApiEnvelope> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get<Object?>(path, queryParameters: _clean(query)));

  Future<ApiEnvelope> post(String path, {Object? body}) =>
      _send(() => _dio.post<Object?>(path, data: body ?? const {}));

  Future<ApiEnvelope> delete(String path) =>
      _send(() => _dio.delete<Object?>(path));

  Future<ApiEnvelope> _send(Future<Response<Object?>> Function() call) async {
    final Response<Object?> response;
    try {
      response = await call();
    } on DioException catch (e) {
      debugPrint(
        'API ${e.requestOptions.method} ${e.requestOptions.uri} failed: '
        '${e.type.name} ${e.error ?? e.message ?? ''}',
      );
      throw _mapDioError(e);
    }
    final serverDate = DateTimeUtils.parseHttpDate(
      response.headers.value('date'),
    );
    if (serverDate != null) _onServerDate?.call(serverDate);
    return parseResponse(response.statusCode ?? 0, response.data);
  }

  /// Visible for testing: maps an HTTP status + body to an envelope or error.
  ApiEnvelope parseResponse(int statusCode, Object? body) {
    final json = body is Map<String, dynamic> ? body : null;
    final message = json?['message']?.toString();

    switch (statusCode) {
      case 401:
        _onUnauthorized();
        throw UnauthorizedException(message);
      case 403:
        // Only the backend's own JSON refusal means "not a driver". A proxy
        // or WAF block page (Cloudflare answers 403 with HTML) must not sign
        // the driver out mid-trip.
        if (json != null) _onForbidden?.call();
        throw ForbiddenException(message);
      case 422:
        throw ValidationException(message, errors: _parseErrors(json));
    }
    // The live server answers refusals with HTTP 400 and the normal envelope:
    //   {"status":false,"message":"Invalid Credentials","data":[]}
    //   {"status":false,"message":"Validation Error","data":{"email":["..."]}}
    // A 4xx carrying `status:false` is a readable refusal, not a server fault.
    if (statusCode >= 400 && statusCode < 500 && _isRefusal(json)) {
      final errors = _parseErrors(json);
      if (errors.isNotEmpty) throw ValidationException(message, errors: errors);
      throw BusinessException(message ?? 'Request failed');
    }
    if (statusCode < 200 || statusCode >= 300) {
      throw ServerException(statusCode: statusCode, message: message);
    }
    if (json == null) throw const ParseException('Response is not JSON');

    final status = json['status'];
    final ok = status == true || status == 1 || status == 'true';
    if (!ok) throw BusinessException(message ?? 'Request failed');

    return ApiEnvelope(message: message ?? '', data: json['data']);
  }

  static bool _isRefusal(Map<String, dynamic>? json) {
    if (json == null || !json.containsKey('status')) return false;
    final status = json['status'];
    return status == false || status == 0 || status == 'false';
  }

  /// Field errors from Laravel's `errors` (422) or, on this backend's 400
  /// "Validation Error", from `data`. Only `{field: [messages]}` maps count,
  /// so an ordinary `data` object is never mistaken for errors.
  static Map<String, List<String>> _parseErrors(Map<String, dynamic>? json) {
    final raw = json?['errors'] is Map ? json!['errors'] : json?['data'];
    if (raw is! Map || raw.isEmpty) return const {};
    if (!raw.values.every((v) => v is List || v is String)) return const {};
    return {
      for (final entry in raw.entries)
        entry.key.toString(): entry.value is List
            ? (entry.value as List).map((e) => e.toString()).toList()
            : [entry.value.toString()],
    };
  }

  static AppException _mapDioError(DioException e) => switch (e.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.connectionError ||
    DioExceptionType.badCertificate => NetworkException(e.message),
    DioExceptionType.unknown when e.error is Exception => NetworkException(
      e.message,
    ),
    _ => UnknownException(e.message),
  };

  static Map<String, dynamic>? _clean(Map<String, dynamic>? query) {
    if (query == null) return null;
    return Map.of(query)
      ..removeWhere((_, v) => v == null || (v is String && v.isEmpty));
  }
}
