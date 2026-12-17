import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:school_driver/core/network/app_exception.dart';
import 'package:school_driver/core/network/result.dart';
import 'package:school_driver/core/router/app_router.dart';
import 'package:school_driver/core/services/locale_controller.dart';
import 'package:school_driver/core/services/session_manager.dart';
import 'package:school_driver/core/services/theme_controller.dart';
import 'package:school_driver/core/storage/app_preferences.dart';
import 'package:school_driver/data/models/school.dart';
import 'package:school_driver/data/repositories/auth_repository.dart';
import 'package:school_driver/data/repositories/school_repository.dart';
import 'package:school_driver/data/repositories/trip_repository.dart';
import 'package:school_driver/features/auth/login_view.dart';
import 'package:school_driver/features/school/school_picker_view.dart';
import 'package:school_driver/features/school/school_picker_view_model.dart';
import 'package:school_driver/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';

/// Fixed time: the empty and loading states have long animations.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 25; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// Cities answer only when the test says so.
class _SlowCities extends FakeSchoolRepository {
  final answers = <int, Completer<Result<List<City>>>>{};

  @override
  Future<Result<List<City>>> getCities(int countryId) =>
      (answers[countryId] = Completer()).future;
}

void main() {
  late FakeSchoolRepository schools;
  late AppPreferences prefs;
  late SessionManager session;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'onboarding_seen': true});
    prefs = await AppPreferences.create();
    schools = FakeSchoolRepository();
    session = SessionManager(FakeAuthRepository());
  });

  /// The real router from the splash, signed out: it heads for login.
  Future<void> openApp(WidgetTester t) async {
    final router = buildRouter(
      session,
      schoolChosen: () => schools.selected != null,
    );
    addTearDown(router.dispose);
    await t.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppPreferences>.value(value: prefs),
          Provider<AuthRepository>.value(value: FakeAuthRepository()),
          Provider<TripRepository>.value(value: FakeTripRepository()),
          Provider<SchoolRepository>.value(value: schools),
          ChangeNotifierProvider.value(value: session),
          ChangeNotifierProvider.value(value: LocaleController(prefs)),
          ChangeNotifierProvider.value(value: ThemeController(prefs)),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await settle(t);
    await settle(t);
  }

  Future<void> tap(WidgetTester t, String text) async {
    await t.ensureVisible(find.text(text));
    await t.pump();
    await t.tap(find.text(text));
    await settle(t);
  }

  testWidgets('country → city → school, then login', (t) async {
    await openApp(t);
    expect(find.byType(LoginView), findsNothing);
    expect(find.text('Choose your country'), findsOneWidget);

    await tap(t, 'Iraq');
    expect(find.text('Choose your city'), findsOneWidget);

    await tap(t, 'Baghdad');
    expect(find.text('Choose your school'), findsOneWidget);
    expect(find.text('Iraq · Baghdad'), findsOneWidget);

    await tap(t, 'Agora');
    expect(schools.selected!.id, 135);
    expect(find.byType(LoginView), findsOneWidget);
    expect(find.byType(SchoolPickerView), findsNothing);
    expect(find.text('Agora'), findsOneWidget, reason: 'the school chip');
  });

  testWidgets('the phone back button goes one step back', (t) async {
    await openApp(t);
    await tap(t, 'Iraq');
    await tap(t, 'Baghdad');

    await t.binding.handlePopRoute();
    await settle(t);
    expect(find.text('Choose your city'), findsOneWidget);
    expect(find.text('Erbil'), findsOneWidget);

    await t.binding.handlePopRoute();
    await settle(t);
    expect(find.text('Jordan'), findsOneWidget);
  });

  testWidgets('a city without schools offers another city', (t) async {
    await openApp(t);
    await tap(t, 'Iraq');
    await tap(t, 'Erbil');
    expect(find.text('No schools in this city yet'), findsOneWidget);

    await tap(t, 'Choose your city');
    expect(find.text('Baghdad'), findsOneWidget);
  });

  testWidgets('offline: shows the error, Retry loads again', (t) async {
    final ok = schools.countries;
    schools.countries = const Failure(NetworkException());
    await openApp(t);
    expect(find.textContaining('No internet connection'), findsOneWidget);

    schools.countries = ok;
    await tap(t, 'Retry');
    expect(find.text('Iraq'), findsOneWidget);
  });

  testWidgets('the school can be changed from login', (t) async {
    schools.selected = const School(
      id: 1,
      name: 'Old School',
      baseUrl: 'https://old.com',
    );
    await openApp(t);
    await tap(t, 'Old School');
    expect(find.text('Choose your country'), findsOneWidget);

    // Back out: nothing changes.
    await t.tap(find.byTooltip('Back'));
    await settle(t);
    expect(find.text('Old School'), findsOneWidget);

    await tap(t, 'Old School');
    await tap(t, 'Iraq');
    await tap(t, 'Baghdad');
    await tap(t, 'Agora');
    expect(find.byType(LoginView), findsOneWidget);
    expect(find.text('Agora'), findsOneWidget);
    expect(find.text('Old School'), findsNothing);
  });

  testWidgets('long lists can be searched', (t) async {
    schools.countries = Success([
      for (var i = 0; i < 12; i++) Country(id: i, name: 'Land $i'),
      const Country(id: 98, name: 'Iraq'),
    ]);
    await openApp(t);
    await t.enterText(find.byType(TextField), 'ira');
    await settle(t);
    expect(find.text('Iraq'), findsOneWidget);
    expect(find.text('Land 1'), findsNothing);

    await t.enterText(find.byType(TextField), 'zzz');
    await settle(t);
    expect(find.text('No matches found'), findsOneWidget);
  });

  test('a late answer for a country the driver left is ignored', () async {
    final slow = _SlowCities();
    final vm = SchoolPickerViewModel(slow);
    addTearDown(vm.dispose);
    await vm.load();

    final first = vm.selectCountry(const Country(id: 98, name: 'Iraq'));
    vm.back();
    final second = vm.selectCountry(const Country(id: 106, name: 'Jordan'));
    slow.answers[106]!.complete(const Success([City(id: 17, name: 'Amman')]));
    await second;
    slow.answers[98]!.complete(const Success([City(id: 18, name: 'Baghdad')]));
    await first;

    expect(vm.cities.single.name, 'Amman');
    expect(vm.isBusy, isFalse);
  });
}
