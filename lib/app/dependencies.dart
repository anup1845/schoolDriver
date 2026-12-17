import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/services/locale_controller.dart';
import '../core/services/location_queue.dart';
import '../core/services/location_source.dart';
import '../core/services/permission_service.dart';
import '../core/services/server_clock.dart';
import '../core/services/session_manager.dart';
import '../core/services/theme_controller.dart';
import '../core/services/tracking_keep_alive.dart';
import '../core/services/tracking_resumer.dart';
import '../core/services/trip_tracking_service.dart';
import '../core/storage/app_preferences.dart';
import '../core/storage/token_storage.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/directions_repository.dart';
import '../data/repositories/schedule_repository.dart';
import '../data/repositories/school_repository.dart';
import '../data/repositories/sos_repository.dart';
import '../data/repositories/student_repository.dart';
import '../data/repositories/trip_repository.dart';

/// Composition root: builds every long-lived object once and exposes them
/// through Provider. ViewModels receive what they need via constructor
/// injection, which keeps them unit-testable.
class AppDependencies {
  AppDependencies._({
    required this.preferences,
    required this.session,
    required this.serverClock,
    required this.localeController,
    required this.themeController,
    required this.permissions,
    required this.resumer,
    required this.locationSource,
    required this.tracking,
    required this.authRepository,
    required this.schoolRepository,
    required this.scheduleRepository,
    required this.tripRepository,
    required this.studentRepository,
    required this.sosRepository,
  });

  static Future<AppDependencies> create() async {
    final preferences = await AppPreferences.create();
    final savedServer = preferences.serverUrl;
    if (savedServer != null && savedServer.isNotEmpty) {
      AppConfig.setBaseUrl(savedServer);
    }
    final tokens = TokenStorage();
    if (preferences.isFreshInstall) {
      // A reinstall on iOS: drop the old Keychain token, so the app starts
      // signed out and shows the welcome slides.
      await tokens.clear();
    }
    await preferences.markInstalled();

    late final SessionManager session;
    final serverClock = ServerClock();
    final api = ApiClient(
      tokenProvider: () => tokens.token,
      onUnauthorized: () => session.onUnauthorized(),
      onForbidden: () => session.onForbidden(),
      onServerDate: serverClock.record,
    );

    final authRepository = AuthRepositoryImpl(api, tokens, preferences);
    session = SessionManager(authRepository);
    final tripRepository = TripRepositoryImpl(api);

    final locationSource = GeolocatorLocationSource();
    final keepAlive = PlatformKeepAlive();
    final tracking = TripTrackingService(
      repository: tripRepository,
      queue: LocationQueue(preferences),
      source: locationSource,
      store: ActiveTripStore(preferences),
      keepAlive: keepAlive,
      connectivityChanges: Connectivity().onConnectivityChanged.map(
        (results) => results.any((r) => r != ConnectivityResult.none),
      ),
    );
    // Leaving the account must never leave GPS running.
    session.addSignOutHook(() => tracking.stop());

    final schoolRepository = SchoolRepositoryImpl(
      ApiClient(tokenProvider: () => null, onUnauthorized: () {}),
      preferences,
      // Trip ids repeat between schools: GPS points still waiting for the
      // old school must never reach the new one.
      onServerChanging: () => tracking.stop(clearQueue: true),
    );

    final permissions = PermissionService();
    final resumer = TrackingResumer(
      tracking: tracking,
      trips: tripRepository,
      permissions: permissions,
      loadToken: () async => tokens.token ?? await tokens.load(),
    );
    keepAlive.onResumeRequested = resumer.resumeIfNeeded;

    return AppDependencies._(
      preferences: preferences,
      session: session,
      serverClock: serverClock,
      localeController: LocaleController(preferences),
      themeController: ThemeController(preferences),
      permissions: permissions,
      resumer: resumer,
      locationSource: locationSource,
      tracking: tracking,
      authRepository: authRepository,
      schoolRepository: schoolRepository,
      scheduleRepository: ScheduleRepositoryImpl(api),
      tripRepository: tripRepository,
      studentRepository: StudentRepositoryImpl(api),
      sosRepository: SosRepositoryImpl(api),
    );
  }

  final AppPreferences preferences;
  final SessionManager session;
  final ServerClock serverClock;
  final LocaleController localeController;
  final ThemeController themeController;
  final PermissionService permissions;

  /// Restarts GPS for a trip that was running when the app went away.
  final TrackingResumer resumer;
  final LocationSource locationSource;
  final TripTrackingService tracking;
  final AuthRepository authRepository;
  final SchoolRepository schoolRepository;
  final ScheduleRepository scheduleRepository;
  final TripRepository tripRepository;
  final StudentRepository studentRepository;
  final SosRepository sosRepository;
  final DirectionsRepository directionsRepository =
      GoogleDirectionsRepository();

  List<SingleChildWidget> get providers => [
    Provider<AppPreferences>.value(value: preferences),
    Provider<PermissionService>.value(value: permissions),
    Provider<LocationSource>.value(value: locationSource),
    Provider<AuthRepository>.value(value: authRepository),
    Provider<SchoolRepository>.value(value: schoolRepository),
    Provider<ScheduleRepository>.value(value: scheduleRepository),
    Provider<TripRepository>.value(value: tripRepository),
    Provider<StudentRepository>.value(value: studentRepository),
    Provider<SosRepository>.value(value: sosRepository),
    Provider<DirectionsRepository>.value(value: directionsRepository),
    ChangeNotifierProvider<SessionManager>.value(value: session),
    ChangeNotifierProvider<ServerClock>.value(value: serverClock),
    ChangeNotifierProvider<LocaleController>.value(value: localeController),
    ChangeNotifierProvider<ThemeController>.value(value: themeController),
    ChangeNotifierProvider<TripTrackingService>.value(value: tracking),
  ];
}
