import 'package:flutter_test/flutter_test.dart';
import 'package:school_driver/core/router/app_router.dart';
import 'package:school_driver/core/services/session_manager.dart';
import 'package:school_driver/data/models/driver_user.dart';

import '../helpers/fakes.dart';

void main() {
  Future<SessionManager> session({DriverUser? user}) async {
    final s = SessionManager(FakeAuthRepository()..stored = user);
    await s.restore();
    return s;
  }

  test('signed out: the splash is not cut short, so it can show the '
      'welcome slides', () async {
    final s = await session();
    expect(s.isAuthenticated, isFalse);
    expect(redirectFor(s, AppRoutes.splash), isNull);
    expect(redirectFor(s, AppRoutes.onboarding), isNull);
    expect(redirectFor(s, AppRoutes.login), isNull);
    expect(redirectFor(s, AppRoutes.today), AppRoutes.login);
  });

  test('signed out without a school: login waits for the school', () async {
    final s = await session();
    String? go(String to) => redirectFor(s, to, schoolChosen: false);
    expect(go(AppRoutes.splash), isNull);
    expect(go(AppRoutes.onboarding), isNull);
    expect(go(AppRoutes.school), isNull);
    expect(go(AppRoutes.login), AppRoutes.school);
    expect(go(AppRoutes.today), AppRoutes.school);
  });

  test('signed in before schools existed: stays signed in', () async {
    final s = await session(user: const DriverUser(id: 1, name: 'K'));
    expect(redirectFor(s, AppRoutes.today, schoolChosen: false), isNull);
    expect(redirectFor(s, AppRoutes.school), AppRoutes.today);
  });

  test('signed in: welcome and login lead to today', () async {
    final s = await session(user: const DriverUser(id: 1, name: 'K'));
    expect(redirectFor(s, AppRoutes.splash), isNull);
    expect(redirectFor(s, AppRoutes.onboarding), AppRoutes.today);
    expect(redirectFor(s, AppRoutes.login), AppRoutes.today);
    expect(redirectFor(s, AppRoutes.today), isNull);
  });

  test('before the session is known everything waits on the splash', () {
    final s = SessionManager(FakeAuthRepository());
    expect(redirectFor(s, AppRoutes.login), AppRoutes.splash);
    expect(redirectFor(s, AppRoutes.splash), isNull);
  });
}
