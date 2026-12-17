import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:school_driver/core/network/app_exception.dart';
import 'package:school_driver/core/network/result.dart';
import 'package:school_driver/core/services/locale_controller.dart';
import 'package:school_driver/core/services/session_manager.dart';
import 'package:school_driver/core/services/theme_controller.dart';
import 'package:school_driver/core/storage/app_preferences.dart';
import 'package:school_driver/data/models/driver_user.dart';
import 'package:school_driver/data/repositories/auth_repository.dart';
import 'package:school_driver/data/repositories/school_repository.dart';
import 'package:school_driver/features/auth/login_view.dart';
import 'package:school_driver/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';

/// A login that waits until the test lets it finish.
class _SlowAuth extends FakeAuthRepository {
  final gate = Completer<void>();

  @override
  Future<Result<DriverUser>> login({
    required String login,
    required String password,
    String? deviceToken,
  }) async {
    await gate.future;
    return super.login(login: login, password: password);
  }
}

/// Pump a fixed time so the header animation finishes.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// The page scrolls on short screens: bring the button into view first.
Future<void> tapSignIn(WidgetTester t) async {
  await t.ensureVisible(find.text('Sign in'));
  await t.pump();
  await t.tap(find.text('Sign in'));
}

void main() {
  late FakeAuthRepository auth;
  late SessionManager session;
  late AppPreferences prefs;

  Widget app() => MultiProvider(
    providers: [
      Provider<AuthRepository>.value(value: auth),
      Provider<AppPreferences>.value(value: prefs),
      Provider<SchoolRepository>.value(value: FakeSchoolRepository()),
      ChangeNotifierProvider.value(value: session),
      ChangeNotifierProvider.value(value: LocaleController(prefs)),
      ChangeNotifierProvider.value(value: ThemeController(prefs)),
    ],
    child: const MaterialApp(
      localizationsDelegates: [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: LoginView(),
    ),
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await AppPreferences.create();
    auth = FakeAuthRepository();
    session = SessionManager(auth);
  });

  testWidgets('validates empty fields without calling the API', (t) async {
    await t.pumpWidget(app());
    await settle(t);

    await tapSignIn(t);
    await settle(t);

    expect(find.text('This field is required'), findsNWidgets(2));
    expect(auth.loginCalls, 0);
  });

  testWidgets('shows the server message on a failed login', (t) async {
    auth.loginResult = const Failure(BusinessException('Invalid credentials'));
    await t.pumpWidget(app());
    await settle(t);

    await t.enterText(find.byType(TextFormField).first, 'driver@school.com');
    await t.enterText(find.byType(TextFormField).last, 'wrong');
    await tapSignIn(t);
    await settle(t);

    expect(find.text('Invalid credentials'), findsOneWidget);
    expect(session.isAuthenticated, isFalse);
  });

  testWidgets('signs in on success', (t) async {
    await t.pumpWidget(app());
    await settle(t);

    await t.enterText(find.byType(TextFormField).first, 'driver@school.com');
    await t.enterText(find.byType(TextFormField).last, 'secret');
    await tapSignIn(t);
    await settle(t);

    expect(session.isAuthenticated, isTrue);
    expect(session.user!.name, 'Karim Driver');
    expect(
      prefs.lastLogin,
      'driver@school.com',
      reason: 'pre-filled next time',
    );
  });

  testWidgets('shrinks into a circle loader while signing in', (t) async {
    final slow = _SlowAuth();
    auth = slow;
    session = SessionManager(slow);
    await t.pumpWidget(app());
    await settle(t);

    final button = find.byType(FilledButton);
    final fullWidth = t.getSize(button).width;

    await t.enterText(find.byType(TextFormField).first, 'driver@school.com');
    await t.enterText(find.byType(TextFormField).last, 'secret');
    await tapSignIn(t);
    await settle(t);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Sign in'), findsNothing);
    expect(t.getSize(button), const Size(56, 56), reason: 'a circle');
    expect(fullWidth, greaterThan(200));

    // A second tap while busy does not send another request.
    await t.tap(button, warnIfMissed: false);
    await settle(t);
    expect(slow.loginCalls, 0, reason: 'still waiting on the first call');

    slow.gate.complete();
    await settle(t);
    expect(slow.loginCalls, 1);
    expect(session.isAuthenticated, isTrue);
  });

  testWidgets('grows back to full width when sign-in fails', (t) async {
    auth.loginResult = const Failure(BusinessException('Invalid credentials'));
    await t.pumpWidget(app());
    await settle(t);
    final fullWidth = t.getSize(find.byType(FilledButton)).width;

    await t.enterText(find.byType(TextFormField).first, 'driver@school.com');
    await t.enterText(find.byType(TextFormField).last, 'wrong');
    await tapSignIn(t);
    await settle(t);

    expect(find.text('Sign in'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(t.getSize(find.byType(FilledButton)).width, fullWidth);
  });
}
