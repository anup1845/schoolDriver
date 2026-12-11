import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:school_driver/core/router/app_router.dart';
import 'package:school_driver/core/services/session_manager.dart';
import 'package:school_driver/core/storage/app_preferences.dart';
import 'package:school_driver/data/models/driver_user.dart';
import 'package:school_driver/data/repositories/trip_repository.dart';
import 'package:school_driver/features/splash/splash_view.dart';
import 'package:school_driver/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeAuthRepository auth;
  late AppPreferences prefs;

  Widget app() {
    final router = GoRouter(
      initialLocation: AppRoutes.splash,
      routes: [
        GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashView()),
        for (final (path, label) in const [
          (AppRoutes.login, 'login page'),
          (AppRoutes.onboarding, 'welcome page'),
          (AppRoutes.today, 'today page'),
        ])
          GoRoute(path: path, builder: (_, _) => Text(label)),
      ],
    );
    return MultiProvider(
      providers: [
        Provider<AppPreferences>.value(value: prefs),
        Provider<TripRepository>.value(value: FakeTripRepository()),
        ChangeNotifierProvider.value(value: SessionManager(auth)),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
  }

  /// The percentage currently on screen, e.g. 64 for "64%".
  int shownPercent(WidgetTester t) {
    final text = find.textContaining('%').evaluate().single.widget as Text;
    return int.parse(text.data!.replaceAll(RegExp(r'[^0-9]'), ''));
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await AppPreferences.create();
    auth = FakeAuthRepository();
  });

  testWidgets('counts up to 100% and only then leaves', (t) async {
    auth.stored = const DriverUser(id: 1, name: 'Karim');
    await t.pumpWidget(app());
    await t.pump();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    var last = shownPercent(t);
    for (var i = 0; i < 14; i++) {
      await t.pump(const Duration(milliseconds: 100));
      final now = shownPercent(t);
      expect(now, greaterThanOrEqualTo(last), reason: 'never goes back');
      last = now;
    }
    expect(last, inInclusiveRange(30, 99), reason: 'still loading');
    expect(find.text('Loading today\'s trips…'), findsOneWidget);

    // Past the minimum splash time: fills to 100%, then navigates.
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('All set'), findsOneWidget);

    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('today page'), findsOneWidget);
  });

  testWidgets('signed out on first launch goes to the welcome slides', (
    t,
  ) async {
    await t.pumpWidget(app());
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('welcome page'), findsOneWidget);
  });
}
