import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/trip_session.dart';
import '../../features/auth/login_view.dart';
import '../../features/onboarding/onboarding_view.dart';
import '../../features/schedules/today_schedules_view.dart';
import '../../features/school/school_picker_view.dart';
import '../../features/settings/settings_view.dart';
import '../../features/splash/splash_view.dart';
import '../../features/trip/trip_view.dart';
import '../services/session_manager.dart';

abstract final class AppRoutes {
  static const splash = '/';
  static const onboarding = '/welcome';
  static const school = '/school';
  static const login = '/login';
  static const today = '/today';
  static const trip = '/trip';
  static const settings = '/today/settings';
}

/// Declarative routing. Auth guarding lives in one place ([_redirect]):
/// signing out (or a 401) anywhere sends the driver back to login, and login
/// opens only once [schoolChosen], since it needs the school's server.
GoRouter buildRouter(
  SessionManager session, {
  required bool Function() schoolChosen,
}) => GoRouter(
  initialLocation: AppRoutes.splash,
  refreshListenable: session,
  redirect: (context, state) =>
      _redirect(session, state.matchedLocation, schoolChosen()),
  routes: [
    GoRoute(
      path: AppRoutes.splash,
      pageBuilder: (_, state) => _fade(state, const SplashView()),
    ),
    GoRoute(
      path: AppRoutes.onboarding,
      pageBuilder: (_, state) => _fade(state, const OnboardingView()),
    ),
    GoRoute(
      path: AppRoutes.school,
      pageBuilder: (_, state) => _fade(state, const SchoolPickerView()),
    ),
    GoRoute(
      path: AppRoutes.login,
      pageBuilder: (_, state) => _fade(state, const LoginView()),
    ),
    GoRoute(
      path: AppRoutes.today,
      pageBuilder: (_, state) => _fade(state, const TodaySchedulesView()),
      routes: [
        GoRoute(
          path: 'settings',
          pageBuilder: (_, state) => _slideUp(state, const SettingsView()),
        ),
      ],
    ),
    GoRoute(
      path: AppRoutes.trip,
      redirect: (_, state) =>
          state.extra is TripSession ? null : AppRoutes.today,
      pageBuilder: (_, state) =>
          _slideUp(state, TripView(session: state.extra! as TripSession)),
    ),
  ],
);

@visibleForTesting
String? redirectFor(
  SessionManager session,
  String location, {
  bool schoolChosen = true,
}) => _redirect(session, location, schoolChosen);

String? _redirect(SessionManager session, String location, bool schoolChosen) {
  if (session.status == AuthStatus.unknown) {
    return location == AppRoutes.splash ? null : AppRoutes.splash;
  }
  if (!session.isAuthenticated) {
    // The welcome slides lead to login, so both are open while signed out.
    // The splash stays too: it decides between the slides and login once
    // its progress reaches 100%. Without it, restoring a signed-out session
    // would jump straight to login and the slides could never show.
    const open = {AppRoutes.splash, AppRoutes.onboarding, AppRoutes.school};
    if (open.contains(location)) return null;
    if (!schoolChosen) return AppRoutes.school;
    return location == AppRoutes.login ? null : AppRoutes.login;
  }
  const signedOutOnly = {
    AppRoutes.login,
    AppRoutes.onboarding,
    AppRoutes.school,
  };
  if (signedOutOnly.contains(location)) return AppRoutes.today;
  return null;
}

CustomTransitionPage<void> _fade(GoRouterState state, Widget child) =>
    CustomTransitionPage(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 450),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      ),
    );

CustomTransitionPage<void> _slideUp(GoRouterState state, Widget child) =>
    CustomTransitionPage(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 320),
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, .08),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
