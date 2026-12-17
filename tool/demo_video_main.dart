// Plays a guided tour of the app by itself for a demo video, in Arabic when
// the phone is set to Arabic, otherwise in English.
// Sample data only: no sign-in, GPS or student data reaches a server.
//   flutter build ios --simulator --debug -t tool/demo_video_main.dart \
//     --dart-define=MARKS=/absolute/marks.json
// The screen is magenta for a moment first, so an editor can find the start;
// MARKS then gets the time of every scene.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/gestures.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:google_maps_flutter/google_maps_flutter.dart' show LatLng;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:school_driver/core/network/result.dart';
import 'package:school_driver/core/router/app_router.dart';
import 'package:school_driver/core/services/locale_controller.dart';
import 'package:school_driver/core/services/location_queue.dart';
import 'package:school_driver/core/services/location_source.dart';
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
import 'package:school_driver/data/models/trip_results.dart';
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
import 'package:school_driver/features/trip/widgets/stop_section.dart';
import 'package:school_driver/l10n/generated/app_localizations.dart';
import 'package:school_driver/l10n/generated/app_localizations_ar.dart';
import 'package:school_driver/l10n/generated/app_localizations_en.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/helpers/fakes.dart';

const _marksPath = String.fromEnvironment('MARKS');
final _arabic =
    WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'ar';
String _t(String ar, String en) => _arabic ? ar : en;

final _schoolName = _t('مدرسة المستقبل', 'Future School');

final _route = VehicleRoute(
  id: 1,
  startPoint: _t('حي الجامعة', 'University District'),
  endPoint: _schoolName,
  stoppages: [
    Stoppage(
      id: 1,
      name: _t('حي الجامعة', 'University District'),
      sequence: 1,
      latitude: 33.3262,
      longitude: 44.3236,
    ),
    Stoppage(
      id: 2,
      name: _t('اليرموك', 'Yarmouk'),
      sequence: 2,
      latitude: 33.3009,
      longitude: 44.3405,
    ),
    Stoppage(
      id: 3,
      name: _t('المنصور', 'Mansour'),
      sequence: 3,
      latitude: 33.3140,
      longitude: 44.3535,
    ),
    Stoppage(
      id: 4,
      name: _schoolName,
      sequence: 4,
      latitude: 33.3032,
      longitude: 44.4205,
    ),
  ],
);
final _bus = Vehicle(
  id: 1,
  name: _t('حافلة ١', 'Bus 1'),
  nameplate: _t('بغداد 12045', 'BGD 12045'),
);

RouteStudent _student(
  int id,
  String name,
  int stop, {
  bool notRiding = false,
}) => RouteStudent(
  studentId: id,
  fullName: name,
  rollNo: '${100 + id}',
  className: _t('الصف ${3 + id % 4}', 'Class ${3 + id % 4}'),
  section: _t('أ', 'A'),
  stoppageId: stop,
  notRiding: notRiding,
  guardianNote: notRiding ? _t('موعد مع الطبيب', "Doctor's appointment") : null,
);

/// Today's duties; the morning pickup follows the demo trip.
class _Duties implements ScheduleRepository {
  TripStatus pickup = TripStatus.pending;

  @override
  Future<Result<List<DutySchedule>>> getTodaySchedules() async => Success([
    DutySchedule(
      id: 7,
      startTime: '07:15:00',
      pickupStatus: pickup,
      totalStudents: 8,
      vehicle: _bus,
      route: _route,
    ),
  ]);
}

class _Trips extends FakeTripRepository {
  _Trips(this._duties);
  final _Duties _duties;

  @override
  Future<Result<TripSession>> startTrip(
    DutySchedule schedule,
    TripType type,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    _duties.pickup = TripStatus.running;
    final session = TripSession(
      tripId: 99,
      scheduleId: schedule.id,
      type: type,
      startedAt: DateTime.now(),
      vehicle: schedule.vehicle,
      route: schedule.route,
      totalStudents: schedule.totalStudents,
      startTime: schedule.startTime,
    );
    activeResult = Success(session);
    return Success(session);
  }

  @override
  Future<Result<TripEndResult>> endTrip({
    required int scheduleId,
    required TripType type,
  }) async {
    _duties.pickup = TripStatus.completed;
    activeResult = const Success(null);
    return Success(TripEndResult(tripId: 99, type: type));
  }
}

class _SlowAuth extends FakeAuthRepository {
  @override
  Future<Result<DriverUser>> login({
    required String login,
    required String password,
    String? deviceToken,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    return Success(DriverUser(id: 1, name: _t('أحمد كريم', 'Ahmed Kareem')));
  }
}

class _Permissions extends PermissionService {
  @override
  Future<LocationAccess> checkLocation() async => LocationAccess.always;
  @override
  Future<bool> isBatteryOptimizationDisabled() async => true;
  @override
  Future<bool> isNotificationGranted() async => true;
}

/// The real road route, kept so the demo bus can drive along it.
class _Directions implements DirectionsRepository {
  final _google = GoogleDirectionsRepository();
  List<LatLng> points = const [];

  @override
  Future<RoadRoute> roadRoute(List<LatLng> stops) async {
    final route = await _google.roadRoute(stops);
    points = route.points;
    return route;
  }
}

/// Sends a GPS fix every half second along the route.
class _BusDriver {
  _BusDriver(this._directions, this._source, this._tracking);
  final _Directions _directions;
  final FakeLocationSource _source;
  final TripTrackingService _tracking;

  /// Metres per fix.
  double pace = 30;
  double _along = 0;

  void start() => Timer.periodic(const Duration(milliseconds: 500), (_) {
    final points = _directions.points;
    if (points.length < 2 || !_tracking.isTracking) return;
    _along += pace;
    var left = _along;
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      final length = _metres(a, b);
      if (left <= length || i == points.length - 1) {
        final t = length == 0 ? 1.0 : (left / length).clamp(0.0, 1.0);
        _source.controller.add(
          fakePosition(
            lat: a.latitude + (b.latitude - a.latitude) * t,
            lng: a.longitude + (b.longitude - a.longitude) * t,
            speed: 12,
          ),
        );
        return;
      }
      left -= length;
    }
  });

  static double _metres(LatLng a, LatLng b) {
    final dy = (b.latitude - a.latitude) * 111320;
    final dx =
        (b.longitude - a.longitude) *
        111320 *
        math.cos(a.latitude * math.pi / 180);
    return math.sqrt(dx * dx + dy * dy);
  }
}

/// Where the demo "finger" is, or null.
final _finger = ValueNotifier<Offset?>(null);
final _covered = ValueNotifier<bool>(true);

/// Finds widgets on screen and touches them like a driver would.
class _Tour {
  final _clock = Stopwatch();
  final _marks = <Map<String, Object>>[];
  int _pointer = 1000;

  void begin() => _clock.start();

  void mark(String id) =>
      _marks.add({'id': id, 't': _clock.elapsedMilliseconds});

  void save({String? error}) {
    if (_marksPath.isEmpty) return;
    File('$_marksPath.part')
      ..writeAsStringSync(
        jsonEncode({
          'marks': _marks,
          'end': _clock.elapsedMilliseconds,
          'error': error,
        }),
      )
      ..renameSync(_marksPath);
  }

  Future<void> wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

  /// The last (topmost) match in the tree.
  Element? find(bool Function(Widget w) test, {Element? under}) {
    Element? found;
    void visit(Element e) {
      if (test(e.widget)) found = e;
      e.visitChildren(visit);
    }

    (under ?? WidgetsBinding.instance.rootElement!).visitChildren(visit);
    return found;
  }

  Future<Element> waitFor(String what, Element? Function() look) async {
    for (var i = 0; i < 100; i++) {
      final e = look();
      if (e != null) return e;
      await wait(100);
    }
    throw StateError('Not on screen: $what');
  }

  Future<void> tapText(String text, {bool scroll = false}) => _tapWhere(
    text,
    () => find((w) => w is Text && w.data == text),
    scroll: scroll,
  );

  Future<void> tapTooltip(String text) =>
      _tapWhere(text, () => find((w) => w is Tooltip && w.message == text));

  Future<void> tapStudent(int id, String label) =>
      _tapWhere('$label for student $id', () {
        final tile = find((w) => w is StudentTile && w.student.studentId == id);
        return tile == null
            ? null
            : find((w) => w is Text && w.data == label, under: tile);
      }, scroll: true);

  Future<void> _tapWhere(
    String what,
    Element? Function() look, {
    bool scroll = false,
  }) async {
    if (scroll) await _scrollTo(what, look);
    await waitFor(what, look);
    await wait(350);
    final box = (await waitFor(what, look)).renderObject! as RenderBox;
    final at = box.localToGlobal(box.size.center(Offset.zero));
    _finger.value = at;
    await wait(420);
    final pointer = _pointer++;
    final view = WidgetsBinding.instance.platformDispatcher.views.first.viewId;
    GestureBinding.instance.handlePointerEvent(
      PointerDownEvent(pointer: pointer, position: at, viewId: view),
    );
    await wait(90);
    GestureBinding.instance.handlePointerEvent(
      PointerUpEvent(pointer: pointer, position: at, viewId: view),
    );
    await wait(200);
    _finger.value = null;
  }

  /// The student list builds rows as they come into view.
  Future<void> _scrollTo(String what, Element? Function() look) async {
    for (var i = 0; i < 12; i++) {
      final e = look();
      if (e != null) {
        await Scrollable.ensureVisible(
          e,
          alignment: .6,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
        );
        return;
      }
      final row = find((w) => w is StudentTile);
      if (row == null) {
        await wait(200);
        continue;
      }
      final position = Scrollable.of(row).position;
      await position.animateTo(
        math.min(position.pixels + 260, position.maxScrollExtent),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
    throw StateError('Could not scroll to: $what');
  }

  Future<void> type(bool password, String text) async {
    final field = await waitFor(
      'text field',
      () => find((w) => w is EditableText && w.obscureText == password),
    );
    final controller = (field.widget as EditableText).controller;
    for (var i = 1; i <= text.length; i++) {
      controller.text = text.substring(0, i);
      await wait(60);
    }
  }
}

Future<void> _play(_Tour tour, _BusDriver driver) async {
  final AppLocalizations l = _arabic
      ? AppLocalizationsAr()
      : AppLocalizationsEn();
  await tour.waitFor(
    'onboarding',
    () => tour.find((w) => w is Text && w.data == l.onboardingNext),
  );
  tour.mark('welcome');
  await tour.wait(2600);
  await tour.tapText(l.onboardingNext);
  await tour.wait(2600);
  await tour.tapText(l.onboardingNext);
  await tour.wait(2600);
  await tour.tapText(l.onboardingGetStarted);

  await tour.waitFor(
    'countries',
    () => tour.find((w) => w is Text && w.data == _t('العراق', 'Iraq')),
  );
  tour.mark('school');
  await tour.wait(1500);
  await tour.tapText(_t('العراق', 'Iraq'));
  await tour.wait(900);
  await tour.tapText(_t('بغداد', 'Baghdad'));
  await tour.wait(900);
  await tour.tapText(_schoolName);

  await tour.waitFor(
    'login',
    () => tour.find((w) => w is Text && w.data == l.loginTitle),
  );
  tour.mark('login');
  await tour.wait(1500);
  await tour.type(false, 'ahmed.driver');
  await tour.wait(250);
  await tour.type(true, 'demo-pass');
  await tour.wait(400);
  await tour.tapText(l.signIn);

  await tour.waitFor(
    'today',
    () => tour.find((w) => w is Text && w.data == l.startPickup),
  );
  tour.mark('today');
  await tour.wait(3600);
  tour.mark('start');
  await tour.tapText(l.startPickup);
  await tour.wait(1900);
  await tour.tapText(l.start);

  await tour.waitFor(
    'trip',
    () => tour.find((w) => w is Text && w.data == l.studentsSheetTitle),
  );
  tour.mark('map');
  await tour.wait(9000);

  tour.mark('board');
  driver.pace = 70;
  await tour.tapTooltip(l.showStudentList);
  await tour.wait(1500);
  await tour.tapText(l.checkInAll(3), scroll: true);
  await tour.wait(2200);

  tour.mark('absent');
  await tour.tapStudent(5, l.absent);
  await tour.wait(900);
  await tour.tapText(l.absentReasonNotAtStop);
  await tour.wait(700);
  await tour.tapText(l.markAbsent);
  await tour.wait(1300);
  await tour.tapStudent(4, l.checkIn);
  await tour.wait(1000);
  await tour.tapText(l.checkInAll(2), scroll: true);
  await tour.wait(1500);

  tour.mark('arrive');
  await tour.tapText(l.checkOutAll(6), scroll: true);
  await tour.wait(1900);
  await tour.tapText(l.checkOut);
  await tour.wait(2300);

  tour.mark('end');
  await tour.tapText(l.endTrip);
  await tour.wait(1500);
  await tour.tapText(l.endTrip);
  await tour.wait(2200);
  await tour.tapText(l.done);
  await tour.wait(2600);

  tour.mark('settings');
  await tour.tapTooltip(l.openSettingsTooltip);
  await tour.wait(1900);
  await tour.tapText(l.themeDark);
  await tour.wait(1700);
  await tour._tapWhere('back', () => tour.find((w) => w is BackButton));
  await tour.wait(2600);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // In memory: every run starts like a new install.
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({
    'locale': _arabic ? 'ar' : 'en',
    'theme_mode': 'light',
  });
  final prefs = await AppPreferences.create();
  final auth = _SlowAuth();
  final session = SessionManager(auth);
  final duties = _Duties();
  final trips = _Trips(duties);
  final source = FakeLocationSource();
  final directions = _Directions();
  final tracking = TripTrackingService(
    repository: trips,
    queue: LocationQueue(prefs),
    source: source,
  );
  session.addSignOutHook(() => tracking.stop());
  final schools = FakeSchoolRepository()
    ..countries = Success([
      Country(
        id: 98,
        name: _t('العراق', 'Iraq'),
        flagUrl: 'https://flagcdn.com/w160/iq.png',
      ),
      Country(
        id: 106,
        name: _t('الأردن', 'Jordan'),
        flagUrl: 'https://flagcdn.com/w160/jo.png',
      ),
      Country(
        id: 113,
        name: _t('الكويت', 'Kuwait'),
        flagUrl: 'https://flagcdn.com/w160/kw.png',
      ),
      Country(
        id: 159,
        name: _t('عُمان', 'Oman'),
        flagUrl: 'https://flagcdn.com/w160/om.png',
      ),
      Country(
        id: 183,
        name: _t('السعودية', 'Saudi Arabia'),
        flagUrl: 'https://flagcdn.com/w160/sa.png',
      ),
    ])
    ..cities = {
      98: Success([
        City(id: 18, name: _t('بغداد', 'Baghdad')),
        City(id: 25, name: _t('أربيل', 'Erbil')),
        City(id: 26, name: _t('دهوك', 'Duhok')),
        City(id: 27, name: _t('السليمانية', 'Sulaymaniyah')),
      ]),
    }
    ..schools = {
      18: Success([
        School(id: 1, name: _schoolName, baseUrl: 'https://school.example'),
      ]),
    };
  final students = FakeStudentRepository([
    _student(1, _t('يوسف علي', 'Yousef Ali'), 1),
    _student(2, _t('مريم حسن', 'Maryam Hassan'), 1),
    _student(3, _t('عمر سعد', 'Omar Saad'), 1),
    _student(4, _t('زينب أحمد', 'Zainab Ahmed'), 2),
    _student(5, _t('حسين جاسم', 'Hussein Jasim'), 2),
    _student(6, _t('نور كاظم', 'Noor Kadhim'), 2, notRiding: true),
    _student(7, _t('سارة محمود', 'Sara Mahmoud'), 3),
    _student(8, _t('علي رضا', 'Ali Ridha'), 3),
  ]);
  final router = buildRouter(
    session,
    schoolChosen: () => schools.selected != null,
  );
  final driver = _BusDriver(directions, source, tracking)..start();

  Widget app() => MultiProvider(
    providers: [
      Provider<AppPreferences>.value(value: prefs),
      Provider<PermissionService>.value(value: _Permissions()),
      Provider<LocationSource>.value(value: source),
      Provider<AuthRepository>.value(value: auth),
      Provider<SchoolRepository>.value(value: schools),
      Provider<ScheduleRepository>.value(value: duties),
      Provider<TripRepository>.value(value: trips),
      Provider<StudentRepository>.value(value: students),
      Provider<DirectionsRepository>.value(value: directions),
      ChangeNotifierProvider.value(value: session),
      ChangeNotifierProvider.value(value: ServerClock()),
      ChangeNotifierProvider.value(value: LocaleController(prefs)),
      ChangeNotifierProvider.value(value: ThemeController(prefs)),
      ChangeNotifierProvider.value(value: tracking),
    ],
    child: Consumer2<LocaleController, ThemeController>(
      builder: (context, locale, theme, _) => MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(tracking: !_arabic),
        darkTheme: AppTheme.dark(tracking: !_arabic),
        themeMode: theme.mode,
        locale: locale.locale,
        supportedLocales: LocaleController.supported,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        routerConfig: router,
        builder: (context, child) => Stack(
          children: [
            child!,
            const Positioned.fill(child: _FingerLayer()),
          ],
        ),
      ),
    ),
  );

  runApp(
    ValueListenableBuilder<bool>(
      valueListenable: _covered,
      builder: (_, covered, _) =>
          covered ? const ColoredBox(color: Color(0xFFFF00FF)) : app(),
    ),
  );
  await Future<void>.delayed(const Duration(milliseconds: 1500));
  final tour = _Tour()..begin();
  _covered.value = false;
  String? error;
  try {
    await _play(tour, driver);
  } catch (e) {
    error = '$e';
  }
  tour.save(error: error);
}

/// A soft dot where the demo touches the screen.
class _FingerLayer extends StatelessWidget {
  const _FingerLayer();

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ValueListenableBuilder<Offset?>(
      valueListenable: _finger,
      builder: (_, at, _) => at == null
          ? const SizedBox.shrink()
          : CustomPaint(painter: _FingerPainter(at)),
    ),
  );
}

class _FingerPainter extends CustomPainter {
  const _FingerPainter(this.at);
  final Offset at;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawCircle(at, 24, Paint()..color = const Color(0x55808080))
      ..drawCircle(
        at,
        24,
        Paint()
          ..color = const Color(0xDDFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
  }

  @override
  bool shouldRepaint(_FingerPainter old) => old.at != at;
}
