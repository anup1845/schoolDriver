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
import 'package:school_driver/core/storage/app_preferences.dart';
import 'package:school_driver/data/repositories/auth_repository.dart';
import 'package:school_driver/features/auth/login_view.dart';
import 'package:school_driver/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';

/// The login header animates forever, so pump a fixed time instead of
/// waiting for the tree to settle.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late FakeAuthRepository auth;
  late SessionManager session;
  late AppPreferences prefs;

  Widget app() => MultiProvider(
    providers: [
      Provider<AuthRepository>.value(value: auth),
      Provider<AppPreferences>.value(value: prefs),
      ChangeNotifierProvider.value(value: session),
      ChangeNotifierProvider.value(value: LocaleController(prefs)),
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

    await t.tap(find.text('Sign in'));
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
    await t.tap(find.text('Sign in'));
    await settle(t);

    expect(find.text('Invalid credentials'), findsOneWidget);
    expect(session.isAuthenticated, isFalse);
  });

  testWidgets('signs in on success', (t) async {
    await t.pumpWidget(app());
    await settle(t);

    await t.enterText(find.byType(TextFormField).first, 'driver@school.com');
    await t.enterText(find.byType(TextFormField).last, 'secret');
    await t.tap(find.text('Sign in'));
    await settle(t);

    expect(session.isAuthenticated, isTrue);
    expect(session.user!.name, 'Karim Driver');
    expect(
      prefs.lastLogin,
      'driver@school.com',
      reason: 'pre-filled next time',
    );
  });
}
