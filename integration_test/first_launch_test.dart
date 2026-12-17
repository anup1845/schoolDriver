// End-to-end first launch on a real device/simulator, no backend needed:
//
// flutter test integration_test/first_launch_test.dart -d <device>
//
// Recreates a reinstall on iOS: the preferences are gone but the Keychain
// still holds an old token. The app must start signed out, show the welcome
// slides, walk through them and land on the school choice before sign-in.
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:school_driver/app/app.dart';
import 'package:school_driver/app/dependencies.dart';
import 'package:school_driver/core/storage/app_preferences.dart';
import 'package:school_driver/features/onboarding/onboarding_view.dart';
import 'package:school_driver/features/school/school_picker_view.dart';
import 'package:school_driver/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pumps frames until [finder] matches (the app has looping animations,
/// so `pumpAndSettle` would never return).
Future<void> pumpUntil(
  WidgetTester t,
  Finder finder, {
  Duration timeout = const Duration(seconds: 20),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await t.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  final texts = find
      .byType(Text)
      .evaluate()
      .map((e) => (e.widget as Text).data)
      .whereType<String>()
      .take(15)
      .join(' | ');
  fail('Timed out waiting for $finder. On screen: $texts');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('reinstall: stale token is dropped and onboarding shows', (
    t,
  ) async {
    // The state an iOS reinstall leaves behind.
    const keychain = FlutterSecureStorage();
    await keychain.write(key: 'access_token', value: 'left-over-token');
    await (await SharedPreferences.getInstance()).clear();

    final dependencies = await AppDependencies.create();
    expect(
      await keychain.read(key: 'access_token'),
      isNull,
      reason: 'a fresh install must not reuse the old Keychain token',
    );

    await t.pumpWidget(SchoolDriverApp(dependencies: dependencies));
    // Splash → (counts to 100%) → welcome slides.
    await pumpUntil(t, find.byType(OnboardingView));

    final l10n = AppLocalizations.of(
      t.element(find.byType(OnboardingView)),
    );
    await pumpUntil(t, find.text(l10n.onboardingTitle1));

    await t.tap(find.text(l10n.onboardingNext));
    await pumpUntil(t, find.text(l10n.onboardingTitle2));

    await t.tap(find.text(l10n.onboardingNext));
    await pumpUntil(t, find.text(l10n.onboardingTitle3));

    await t.tap(find.text(l10n.onboardingGetStarted));
    await pumpUntil(t, find.byType(SchoolPickerView));
    expect(find.text(l10n.chooseCountry), findsOneWidget);

    final prefs = await AppPreferences.create();
    expect(prefs.onboardingSeen, isTrue);
    expect(prefs.isFreshInstall, isFalse);
  });
}
