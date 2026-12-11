import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:school_driver/core/services/theme_controller.dart';
import 'package:school_driver/core/storage/app_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('follows the phone until a mode is chosen', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = ThemeController(await AppPreferences.create());
    expect(controller.mode, ThemeMode.system);
  });

  test('the chosen mode is saved and restored', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await AppPreferences.create();
    await ThemeController(prefs).setMode(ThemeMode.dark);
    expect(ThemeController(prefs).mode, ThemeMode.dark);

    await ThemeController(prefs).setMode(ThemeMode.system);
    expect(ThemeController(prefs).mode, ThemeMode.system);
  });
}
