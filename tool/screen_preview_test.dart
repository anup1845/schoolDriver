// ignore_for_file: invalid_use_of_visible_for_testing_member
// Renders the main screens with sample data to PNG files, for design review.
//
//   flutter test tool/screen_preview_test.dart --update-goldens \
//     --dart-define=PREVIEW_DIR=/absolute/output/dir
//
// Not part of `flutter test` (lives outside test/). Uses the bundled fonts,
// so the images match the device.
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:school_driver/core/network/result.dart';
import 'package:school_driver/core/services/locale_controller.dart';
import 'package:school_driver/core/services/location_queue.dart';
import 'package:school_driver/core/services/permission_service.dart';
import 'package:school_driver/core/services/server_clock.dart';
import 'package:school_driver/core/services/session_manager.dart';
import 'package:school_driver/core/services/theme_controller.dart';
import 'package:school_driver/core/services/trip_tracking_service.dart';
import 'package:school_driver/core/storage/app_preferences.dart';
import 'package:school_driver/core/theme/app_theme.dart';
import 'package:school_driver/data/models/driver_user.dart';
import 'package:school_driver/data/models/duty_schedule.dart';
import 'package:school_driver/data/models/route_student.dart';
import 'package:school_driver/data/models/school.dart';
import 'package:school_driver/data/models/trip_session.dart';
import 'package:school_driver/data/models/trip_type.dart';
import 'package:school_driver/data/models/vehicle.dart';
import 'package:school_driver/data/models/vehicle_route.dart';
import 'package:school_driver/data/repositories/auth_repository.dart';
import 'package:school_driver/data/repositories/directions_repository.dart';
import 'package:school_driver/data/repositories/schedule_repository.dart';
import 'package:school_driver/data/repositories/school_repository.dart';
import 'package:school_driver/data/repositories/student_repository.dart';
import 'package:school_driver/data/repositories/trip_repository.dart';
import 'package:school_driver/features/auth/login_view.dart';
import 'package:school_driver/features/onboarding/onboarding_view.dart';
import 'package:school_driver/features/schedules/today_schedules_view.dart';
import 'package:school_driver/features/school/school_picker_view.dart';
import 'package:school_driver/features/settings/settings_view.dart';
import 'package:school_driver/features/trip/trip_view.dart';
import 'package:school_driver/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/helpers/fakes.dart';

const _outDir = String.fromEnvironment('PREVIEW_DIR');

Future<void> _loadFonts() async {
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final f in files) {
      loader.addFont(
        Future.value(ByteData.sublistView(File(f).readAsBytesSync())),
      );
    }
    await loader.load();
  }

  await family('Inter', [
    for (final w in [400, 500, 600, 700, 800, 900]) 'assets/fonts/Inter-$w.ttf',
  ]);
  await family('NotoKufiArabic', [
    for (final w in [400, 600, 700, 800]) 'assets/fonts/NotoKufiArabic-$w.ttf',
  ]);
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? '';
  await family('MaterialIcons', [
    '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ]);
}

class _Schedules implements ScheduleRepository {
  _Schedules(this.items);
  final List<DutySchedule> items;
  @override
  Future<Result<List<DutySchedule>>> getTodaySchedules() async =>
      Success(items);
}

class _Permissions extends PermissionService {
  @override
  Future<LocationAccess> checkLocation() async => LocationAccess.always;

  @override
  Future<bool> isBatteryOptimizationDisabled() async => false;

  @override
  Future<bool> isNotificationGranted() async => true;
}

class _Directions implements DirectionsRepository {
  @override
  Future<RoadRoute> roadRoute(List<LatLng> stops) async =>
      RoadRoute(points: stops, snappedToRoads: true);
}

const _route = VehicleRoute(
  id: 1,
  startPoint: 'Shyamoli',
  endPoint: 'Gulshan 1',
  stoppages: [
    Stoppage(
      id: 1,
      name: 'Shyamoli',
      sequence: 1,
      latitude: 23.771,
      longitude: 90.363,
    ),
    Stoppage(
      id: 2,
      name: 'Mohammadpur',
      sequence: 2,
      latitude: 23.765,
      longitude: 90.358,
    ),
    Stoppage(
      id: 3,
      name: 'Road 11, Banani',
      sequence: 3,
      latitude: 23.794,
      longitude: 90.404,
    ),
    Stoppage(
      id: 6,
      name: 'Gulshan 1',
      sequence: 4,
      latitude: 23.780,
      longitude: 90.416,
    ),
  ],
);
const _vehicle = Vehicle(id: 1, name: 'Hero', nameplate: 'GA-120-562');

const _morning = DutySchedule(
  id: 7,
  startTime: '07:00:00',
  pickupStatus: TripStatus.running,
  totalStudents: 18,
  vehicle: _vehicle,
  route: _route,
);
const _afternoon = DutySchedule(
  id: 8,
  startTime: '13:30:00',
  totalStudents: 12,
  vehicle: Vehicle(id: 2, name: 'Falcon', nameplate: 'GA-221-104'),
  route: VehicleRoute(
    id: 2,
    startPoint: 'Uttara Sector 4',
    endPoint: 'Gulshan 1',
    stoppages: [
      Stoppage(id: 11, name: 'Uttara', sequence: 1),
      Stoppage(id: 12, name: 'Airport', sequence: 2),
      Stoppage(id: 6, name: 'Gulshan 1', sequence: 3),
    ],
  ),
);

RouteStudent _student(
  int id,
  String name,
  int stop,
  BoardingStatus status, {
  bool notRiding = false,
  String? note,
}) => RouteStudent(
  studentId: id,
  fullName: name,
  rollNo: '${100 + id}',
  className: 'Class ${3 + id % 4}',
  section: 'A',
  stoppageId: stop,
  status: status,
  checkInAt: status == BoardingStatus.none || status == BoardingStatus.absent
      ? null
      : DateTime(2026, 12, 10, 7, 4 + id),
  checkOutAt: status == BoardingStatus.checkedOut
      ? DateTime(2026, 12, 10, 7, 52)
      : null,
  shortNote: note,
  notRiding: notRiding,
  guardianNote: notRiding ? 'Dentist appointment' : null,
  guardianPhone: '0123456789',
);

final _students = [
  _student(1, 'Ayaan Rahman', 1, BoardingStatus.checkedIn),
  _student(2, 'Sara Islam', 1, BoardingStatus.checkedIn),
  _student(
    3,
    'Nusrat Jahan',
    2,
    BoardingStatus.absent,
    note: 'Not at the stop',
  ),
  _student(4, 'Rafi Hasan', 3, BoardingStatus.none),
  _student(5, 'Mim Akter', 3, BoardingStatus.none, notRiding: true),
  _student(6, 'Tanvir Ahmed', 3, BoardingStatus.none),
];

Future<void> main() async {
  late AppPreferences prefs;
  late SessionManager session;
  late TripTrackingService tracking;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The native map has no test implementation: an empty box stands in.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          SystemChannels.platform_views,
          (_) async => 0,
        );
    for (var id = 0; id < 50; id++) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            MethodChannel('plugins.flutter.io/google_maps_$id'),
            (_) async => null,
          );
    }
    await _loadFonts();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await AppPreferences.create();
    final auth = FakeAuthRepository()
      ..stored = const DriverUser(id: 33, name: 'Karim Uddin');
    session = SessionManager(auth);
    await session.restore();
    tracking = TripTrackingService(
      repository: FakeTripRepository(),
      queue: LocationQueue(prefs),
      source: FakeLocationSource(),
    );
  });

  Widget app(Widget home, {required Locale locale, required bool dark}) {
    final trips = FakeTripRepository()
      ..activeResult = const Success(
        TripSession(tripId: 755, scheduleId: 7, type: TripType.pickup),
      );
    final rtl = locale.languageCode == 'ar';
    return MultiProvider(
      providers: [
        Provider<AppPreferences>.value(value: prefs),
        Provider<AuthRepository>.value(value: FakeAuthRepository()),
        Provider<SchoolRepository>.value(
          value: FakeSchoolRepository()
            ..selected = const School(
              id: 135,
              name: 'Agora',
              baseUrl: 'https://agora.radarschool.com',
            ),
        ),
        Provider<ScheduleRepository>.value(
          value: _Schedules([_afternoon, _morning]),
        ),
        Provider<TripRepository>.value(value: trips),
        Provider<StudentRepository>.value(
          value: FakeStudentRepository(_students),
        ),
        Provider<PermissionService>.value(value: _Permissions()),
        Provider<DirectionsRepository>.value(value: _Directions()),
        ChangeNotifierProvider.value(value: session),
        ChangeNotifierProvider.value(value: LocaleController(prefs)),
        ChangeNotifierProvider.value(value: ThemeController(prefs)),
        ChangeNotifierProvider.value(value: tracking),
        ChangeNotifierProvider.value(value: ServerClock()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: locale,
        theme: AppTheme.light(tracking: !rtl),
        darkTheme: AppTheme.dark(tracking: !rtl),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    );
  }

  final screens = <String, Widget Function()>{
    'onboarding': () => const OnboardingView(),
    'school': () => const SchoolPickerView(),
    'login': () => const LoginView(),
    'today': () => const TodaySchedulesView(),
    'settings': () => const SettingsView(),
    'trip': () => TripView(
      session: TripSession(
        tripId: 755,
        scheduleId: 7,
        type: TripType.pickup,
        vehicle: _vehicle,
        route: _route,
        startedAt: DateTime.now().subtract(const Duration(minutes: 23)),
      ),
    ),
  };
  const variants = [('en', false), ('en', true), ('ar', false)];
  const only = String.fromEnvironment('ONLY');

  for (final MapEntry(key: name, value: build) in screens.entries) {
    for (final (lang, dark) in variants) {
      final id = '$name-$lang${dark ? '-dark' : ''}';
      if (only.isNotEmpty && !id.startsWith(only)) continue;
      testWidgets(id, (t) async {
        // Real soft shadows, like on a phone (tests draw them solid).
        debugDisableShadows = false;
        addTearDown(() => debugDisableShadows = true);
        // iPhone 15: 393 x 852 pt, rendered at 2x, tall enough to scroll.
        t.view.physicalSize = Size(
          393 * 2,
          (const {'login', 'onboarding', 'school'}.contains(name) ? 852 : 1600) * 2,
        );
        t.view.devicePixelRatio = 2;
        t.platformDispatcher.textScaleFactorTestValue = 1;
        addTearDown(t.view.reset);
        await t.runAsync(() async {
          await t.pumpWidget(app(build(), locale: Locale(lang), dark: dark));
          await Future<void>.delayed(const Duration(milliseconds: 300));
        });
        for (var i = 0; i < 20; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(Uri.file('$_outDir/$id.png')),
        );
        // Drop errors from plugins that have no test implementation.
        t.takeException();
      });
    }
  }
}
