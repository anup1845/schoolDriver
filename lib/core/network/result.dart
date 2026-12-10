import 'package:flutter/foundation.dart';

import 'app_exception.dart';

/// The outcome of a repository call. ViewModels `switch` over it.
sealed class Result<T> {
  const Result();

  bool get isSuccess => this is Success<T>;

  T? get dataOrNull => switch (this) {
    Success<T>(:final data) => data,
    Failure<T>() => null,
  };

  AppException? get errorOrNull => switch (this) {
    Success<T>() => null,
    Failure<T>(:final error) => error,
  };
}

final class Success<T> extends Result<T> {
  const Success(this.data, {this.message});

  final T data;

  /// The server's `message`, e.g. "Trip Started Successfully".
  final String? message;
}

final class Failure<T> extends Result<T> {
  const Failure(this.error);

  final AppException error;
}

/// Runs [body] and converts any thrown exception into a [Failure].
Future<Result<T>> guard<T>(Future<T> Function() body) async {
  try {
    return Success(await body());
  } on AppException catch (e) {
    return Failure(e);
  } on FormatException catch (e) {
    return Failure(ParseException(e.message));
  } on TypeError catch (e) {
    debugPrint('Parse error: $e');
    return const Failure(ParseException());
  } catch (e) {
    debugPrint('Unexpected error: $e');
    return Failure(UnknownException(e.toString()));
  }
}
