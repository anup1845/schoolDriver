import '../../core/base/base_view_model.dart';
import '../../core/config/app_config.dart';
import '../../core/network/server_probe.dart';
import '../../core/storage/app_preferences.dart';

enum ServerCheck { idle, checking, reachable, unreachable, invalid }

class ServerSettingsViewModel extends BaseViewModel {
  ServerSettingsViewModel(this._prefs, this._probe);

  final AppPreferences _prefs;
  final ServerProbe _probe;

  ServerCheck _check = ServerCheck.idle;
  ServerCheck get check => _check;

  String get currentUrl => AppConfig.baseUrl;
  String get defaultUrl => AppConfig.buildDefaultBaseUrl;

  static bool isValid(String input) {
    final uri = Uri.tryParse(AppConfig.normalizeBaseUrl(input));
    return uri != null && uri.host.isNotEmpty && uri.host.contains('.');
  }

  void inputChanged() {
    if (_check != ServerCheck.idle) {
      _check = ServerCheck.idle;
      notify();
    }
  }

  Future<bool> test(String input) async {
    if (!isValid(input)) {
      _check = ServerCheck.invalid;
      notify();
      return false;
    }
    _check = ServerCheck.checking;
    notify();
    final ok = await _probe.isReachable(AppConfig.normalizeBaseUrl(input));
    _check = ok ? ServerCheck.reachable : ServerCheck.unreachable;
    notify();
    return ok;
  }

  /// Saves the server. Returns `false` when the address is invalid.
  Future<bool> save(String input) async {
    if (!isValid(input)) {
      _check = ServerCheck.invalid;
      notify();
      return false;
    }
    final url = AppConfig.normalizeBaseUrl(input);
    AppConfig.setBaseUrl(url);
    await _prefs.setServerUrl(url == defaultUrl ? null : url);
    return true;
  }
}
