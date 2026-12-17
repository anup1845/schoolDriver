import '../../core/base/base_view_model.dart';
import '../../core/config/app_config.dart';
import '../../core/network/app_exception.dart';
import '../../core/network/result.dart';
import '../../core/network/server_probe.dart';
import '../../core/services/session_manager.dart';
import '../../core/storage/app_preferences.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/school_repository.dart';

class LoginViewModel extends BaseViewModel {
  LoginViewModel(
    this._auth,
    this._session,
    this._prefs,
    this._schools, {
    ServerProbe? probe,
  }) : _probe = probe ?? ServerProbe() {
    signOutReason = _session.consumeSignOutReason();
  }

  final AuthRepository _auth;
  final SessionManager _session;
  final AppPreferences _prefs;
  final SchoolRepository _schools;
  final ServerProbe _probe;

  /// Shown once when the user was sent here by a 401 or 403.
  late final SignOutReason? signOutReason;

  bool _obscurePassword = true;
  bool get obscurePassword => _obscurePassword;

  /// `null` while checking.
  bool? _serverReachable;
  bool? get serverReachable => _serverReachable;

  /// The chosen school, or the server's host in a build for a fixed server.
  String get schoolName => _schools.selected?.name ?? _serverHost;

  String get _serverHost {
    final uri = Uri.tryParse(AppConfig.baseUrl);
    final host = uri?.host ?? AppConfig.baseUrl;
    return uri != null && uri.hasPort ? '$host:${uri.port}' : host;
  }

  /// The email used last time, to pre-fill the form.
  String get lastLogin => _prefs.lastLogin ?? '';

  /// The failure was "can't reach the server" (not a wrong password).
  bool get isConnectionError => error is NetworkException;

  void togglePasswordVisibility() {
    _obscurePassword = !_obscurePassword;
    notify();
  }

  void clearError() {
    if (hasError) setError(null);
  }

  Future<void> checkServer() async {
    _serverReachable = null;
    notify();
    _serverReachable = await _probe.isReachable(AppConfig.baseUrl);
    notify();
  }

  /// Called after another school was chosen.
  Future<void> schoolChanged() async {
    setError(null);
    await checkServer();
  }

  /// Returns `true` on success. The router then moves to the home screen.
  Future<bool> login(String login, String password) async {
    if (isBusy) return false;
    setError(null);
    setBusy(true);
    // TODO(push): pass the FCM token here once Firebase is configured.
    final result = await _auth.login(login: login, password: password);
    switch (result) {
      case Success(:final data):
        // Stay busy until the router leaves: no second submit, and the
        // button does not flash back to "Sign in" on the way out.
        await _prefs.setLastLogin(login.trim());
        _session.signedIn(data);
        return true;
      case Failure(:final error):
        setBusy(false);
        setError(error);
        if (error is NetworkException) {
          _serverReachable = false;
          notify();
        }
        return false;
    }
  }
}
