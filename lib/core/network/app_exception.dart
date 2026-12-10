/// Every failure the data layer can report to a ViewModel.
///
/// [message] is the server's own text when it sent one. It is shown to the
/// user as sent but never matched on.
sealed class AppException implements Exception {
  const AppException([this.message]);

  final String? message;

  @override
  String toString() => '$runtimeType(${message ?? ''})';
}

/// No connection, DNS failure or timeout.
final class NetworkException extends AppException {
  const NetworkException([super.message]);
}

/// HTTP 401: token missing or expired. The user must sign in again.
final class UnauthorizedException extends AppException {
  const UnauthorizedException([super.message]);
}

/// HTTP 403: e.g. a non-driver account calling `/api/driver/*`.
final class ForbiddenException extends AppException {
  const ForbiddenException([super.message]);
}

/// HTTP 422: invalid input. [errors] maps field names to messages.
final class ValidationException extends AppException {
  const ValidationException(super.message, {this.errors = const {}});

  final Map<String, List<String>> errors;

  String? get firstError {
    for (final list in errors.values) {
      if (list.isNotEmpty) return list.first;
    }
    return message;
  }
}

/// HTTP 200 with `"status": false`: a readable business error.
final class BusinessException extends AppException {
  const BusinessException(String super.message);
}

/// Any other HTTP error (5xx, 404, ...).
final class ServerException extends AppException {
  const ServerException({this.statusCode, String? message}) : super(message);

  final int? statusCode;
}

/// The response did not have the expected shape.
final class ParseException extends AppException {
  const ParseException([super.message]);
}

/// Anything unexpected.
final class UnknownException extends AppException {
  const UnknownException([super.message]);
}
