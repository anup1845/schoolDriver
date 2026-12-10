// Read-only smoke test against a real backend, run on a device/simulator:
//
// flutter test integration_test/backend_smoke_test.dart -d <device> \
//   --dart-define=TEST_LOGIN=driver@mail.com --dart-define=TEST_PASSWORD=secret
//
// It signs in and reads today's schedules and the active trip. It never
// starts, ends or marks anything and never sends GPS.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:school_driver/core/config/app_config.dart';
import 'package:school_driver/core/network/api_client.dart';
import 'package:school_driver/core/storage/app_preferences.dart';
import 'package:school_driver/core/storage/token_storage.dart';
import 'package:school_driver/data/repositories/auth_repository.dart';
import 'package:school_driver/data/repositories/schedule_repository.dart';
import 'package:school_driver/data/repositories/trip_repository.dart';

const _login = String.fromEnvironment('TEST_LOGIN');
const _password = String.fromEnvironment('TEST_PASSWORD');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('login → today schedules → active trip', (_) async {
    if (_login.isEmpty) {
      markTestSkipped('Pass --dart-define=TEST_LOGIN / TEST_PASSWORD');
      return;
    }
    final tokens = TokenStorage();
    final prefs = await AppPreferences.create();
    final api = ApiClient(
      tokenProvider: () => tokens.token,
      onUnauthorized: () {},
    );

    final auth = await AuthRepositoryImpl(
      api,
      tokens,
      prefs,
    ).login(login: _login, password: _password);
    expect(auth.errorOrNull, isNull, reason: 'login on ${AppConfig.baseUrl}');
    // ignore: avoid_print
    print('Signed in as ${auth.dataOrNull!.name} on ${AppConfig.baseUrl}');

    final schedules = await ScheduleRepositoryImpl(api).getTodaySchedules();
    expect(schedules.errorOrNull, isNull);
    for (final s in schedules.dataOrNull!) {
      // ignore: avoid_print
      print(
        'Schedule ${s.id}: ${s.route?.title} · ${s.vehicle?.name} · '
        'pickup=${s.pickupStatus.name} drop=${s.dropStatus.name} · '
        '${s.route?.stoppages.length} stops',
      );
    }

    final active = await TripRepositoryImpl(api).getActiveTrip();
    expect(active.isSuccess, isTrue);
    final trip = active.dataOrNull;
    // ignore: avoid_print
    print(
      trip == null
          ? 'No active trip'
          : 'Active trip ${trip.tripId} (${trip.type.name})',
    );
    await tokens.clear();
  });
}
