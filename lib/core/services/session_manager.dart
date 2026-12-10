import 'package:flutter/foundation.dart';

import '../../data/models/driver_user.dart';
import '../../data/repositories/auth_repository.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Why the driver was signed out without asking for it.
enum SignOutReason {
  /// HTTP 401: the token is missing or expired.
  sessionExpired,

  /// HTTP 403 on `/api/driver/*`: the account is not a driver.
  accessDenied,
}

/// Single source of truth for "who is signed in". The router listens to it
/// and redirects to the login screen when the session ends (HTTP 401 / 403).
class SessionManager extends ChangeNotifier {
  SessionManager(this._auth);

  final AuthRepository _auth;
  final List<Future<void> Function()> _signOutHooks = [];

  AuthStatus _status = AuthStatus.unknown;
  DriverUser? _user;
  SignOutReason? _reason;

  AuthStatus get status => _status;
  DriverUser? get user => _user;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  /// Returned once after a forced sign-out, so the login screen can say why.
  SignOutReason? consumeSignOutReason() {
    final value = _reason;
    _reason = null;
    return value;
  }

  /// Run on sign-out, e.g. to stop GPS sharing.
  void addSignOutHook(Future<void> Function() hook) => _signOutHooks.add(hook);

  Future<void> restore() async {
    _user = await _auth.restoreSession();
    _status = _user == null
        ? AuthStatus.unauthenticated
        : AuthStatus.authenticated;
    notifyListeners();
  }

  void signedIn(DriverUser user) {
    _user = user;
    _reason = null;
    _status = AuthStatus.authenticated;
    notifyListeners();
  }

  /// Signs out. Without a [reason] (the driver chose to) the token is also
  /// revoked on the server.
  Future<void> signOut({SignOutReason? reason}) async {
    if (_status != AuthStatus.authenticated || _signingOut) return;
    _signingOut = true;
    try {
      for (final hook in _signOutHooks) {
        try {
          await hook();
        } catch (e) {
          debugPrint('Sign-out hook failed: $e');
        }
      }
      switch (reason) {
        case null || SignOutReason.accessDenied:
          await _auth.logout();
        case SignOutReason.sessionExpired:
          // The token is already invalid: nothing to revoke.
          await _auth.clearSession();
      }
      _user = null;
      _reason = reason;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
    } finally {
      _signingOut = false;
    }
  }

  bool _signingOut = false;

  /// Called by the API client on HTTP 401.
  void onUnauthorized() => signOut(reason: SignOutReason.sessionExpired);

  /// Called by the API client on HTTP 403: only drivers may use this app.
  void onForbidden() => signOut(reason: SignOutReason.accessDenied);
}
