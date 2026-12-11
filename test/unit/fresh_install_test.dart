import 'package:flutter_test/flutter_test.dart';
import 'package:school_driver/core/storage/app_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('a brand-new install is fresh until marked', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await AppPreferences.create();
    expect(prefs.isFreshInstall, isTrue);
    await prefs.markInstalled();
    expect(prefs.isFreshInstall, isFalse);
  });

  test('an update from a version without the marker is not fresh', () async {
    // A signed-in driver always has the saved user.
    SharedPreferences.setMockInitialValues({'driver_user': '{"id":1}'});
    final prefs = await AppPreferences.create();
    expect(prefs.isFreshInstall, isFalse);
  });

  test('reinstall: preferences wiped, so onboarding shows again', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await AppPreferences.create();
    expect(prefs.isFreshInstall, isTrue);
    expect(prefs.onboardingSeen, isFalse);
  });
}
