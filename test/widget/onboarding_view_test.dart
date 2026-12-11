import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:school_driver/core/router/app_router.dart';
import 'package:school_driver/core/storage/app_preferences.dart';
import 'package:school_driver/features/onboarding/onboarding_view.dart';
import 'package:school_driver/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The scenes loop forever, so pump a fixed time instead of settling.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late AppPreferences prefs;

  Widget app() {
    final router = GoRouter(
      initialLocation: AppRoutes.onboarding,
      routes: [
        GoRoute(
          path: AppRoutes.onboarding,
          builder: (_, _) => const OnboardingView(),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (_, _) => const Text('login page'),
        ),
      ],
    );
    return Provider<AppPreferences>.value(
      value: prefs,
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await AppPreferences.create();
  });

  testWidgets('Next walks the slides, Get started finishes once', (t) async {
    await t.pumpWidget(app());
    await settle(t);

    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    await t.tap(find.text('Next'));
    await settle(t);
    await t.tap(find.text('Next'));
    await settle(t);

    expect(find.text('Get started'), findsOneWidget);
    expect(prefs.onboardingSeen, isFalse);

    await t.tap(find.text('Get started'));
    await settle(t);

    expect(find.text('login page'), findsOneWidget);
    expect(prefs.onboardingSeen, isTrue);
  });

  testWidgets('Skip goes straight to sign-in', (t) async {
    await t.pumpWidget(app());
    await settle(t);

    await t.tap(find.text('Skip'));
    await settle(t);

    expect(find.text('login page'), findsOneWidget);
    expect(prefs.onboardingSeen, isTrue);
  });
}
