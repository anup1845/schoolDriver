import 'package:flutter/foundation.dart';

import '../network/app_exception.dart';

/// Base class for every ViewModel.
///
/// * [notify] is safe after dispose (async calls may finish late).
/// * [isBusy] / [error] cover the common loading + error UI states.
abstract class BaseViewModel extends ChangeNotifier {
  bool _disposed = false;
  bool _busy = false;
  AppException? _error;

  bool get isBusy => _busy;
  AppException? get error => _error;
  bool get hasError => _error != null;
  bool get isDisposed => _disposed;

  @protected
  void setBusy(bool value) {
    if (_busy == value) return;
    _busy = value;
    notify();
  }

  @protected
  void setError(AppException? value) {
    _error = value;
    notify();
  }

  @protected
  void notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
