import 'package:flutter/widgets.dart';

import '../storage/app_preferences.dart';

/// App language (English / Arabic). `null` follows the device language.
class LocaleController extends ChangeNotifier {
  LocaleController(this._prefs) {
    final code = _prefs.localeCode;
    if (code != null) _locale = Locale(code);
  }

  static const supported = [Locale('en'), Locale('ar')];

  final AppPreferences _prefs;
  Locale? _locale;

  Locale? get locale => _locale;

  Future<void> setLocale(Locale locale) async {
    if (_locale == locale) return;
    _locale = locale;
    notifyListeners();
    await _prefs.setLocaleCode(locale.languageCode);
  }
}
