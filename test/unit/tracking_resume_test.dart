import 'package:flutter_test/flutter_test.dart';
import 'package:school_driver/core/network/app_exception.dart';
import 'package:school_driver/core/network/result.dart';
import 'package:school_driver/core/services/location_queue.dart';
import 'package:school_driver/core/services/location_source.dart';
import 'package:school_driver/core/services/permission_service.dart';
import 'package:school_driver/core/services/tracking_keep_alive.dart';
import 'package:school_driver/core/services/tracking_resumer.dart';
import 'package:school_driver/core/services/trip_tracking_service.dart';
import 'package:school_driver/core/storage/app_preferences.dart';
import 'package:school_driver/data/models/trip_session.dart';
import 'package:school_driver/data/models/trip_type.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';

const notification = TrackingNotification(title: 'Trip', text: 'Route A');
const session = TripSession(tripId: 755, scheduleId: 7, type: TripType.drop);

class FakeKeepAlive implements TrackingKeepAlive {
  final List<bool> calls = [];

  @override
  Future<void> setTripActive(bool active) async => calls.add(active);

  @override
  set onResumeRequested(Future<void> Function()? handler) {}
}

class FakePermissions implements PermissionService {
  LocationAccess access = LocationAccess.always;
  bool batteryExempt = true;

  @override
  Future<LocationAccess> checkLocation() async => access;

  @override
  Future<bool> canTrackWithoutScreen([LocationAccess? a]) async =>
      (a ?? access) == LocationAccess.always && batteryExempt;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late AppPreferences prefs;
  late FakeTripRepository repo;
  late FakeLocationSource source;
  late FakeKeepAlive keepAlive;
  late TripTrackingService tracking;

  TripTrackingService build() => TripTrackingService(
    repository: repo,
    queue: LocationQueue(prefs),
    source: source,
    store: ActiveTripStore(prefs),
    keepAlive: keepAlive,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await AppPreferences.create();
    repo = FakeTripRepository();
    source = FakeLocationSource();
    keepAlive = FakeKeepAlive();
    tracking = build();
  });

  tearDown(() => tracking.stop());

  group('saved trip', () {
    test('start saves the trip and turns the native keep-alive on', () async {
      await tracking.start(session, notification: notification);
      await settle();
      final saved = ActiveTripStore(prefs).read()!;
      expect(saved.session.tripId, 755);
      expect(saved.session.scheduleId, 7);
      expect(saved.session.type, TripType.drop);
      expect(saved.notification.text, 'Route A');
      expect(keepAlive.calls, [true]);
    });

    test('stop forgets the trip and turns the keep-alive off', () async {
      await tracking.start(session, notification: notification);
      await tracking.stop(clearQueue: true);
      await settle();
      expect(ActiveTripStore(prefs).read(), isNull);
      expect(keepAlive.calls.last, isFalse);
    });

    test('a trip ended on the server is forgotten too', () async {
      repo.sendResults.add(
        const Failure(BusinessException('No running trip found')),
      );
      source.next = fakePosition();
      await tracking.start(session, notification: notification);
      await settle();
      expect(tracking.state, TrackingState.endedByServer);
      expect(ActiveTripStore(prefs).read(), isNull);
      expect(keepAlive.calls.last, isFalse);
    });

    test('a new process resumes the saved trip', () async {
      await tracking.start(session, notification: notification);
      await settle();
      // The process dies; a new one starts from the same preferences.
      final next = build();
      expect(await next.resumeSaved(), isTrue);
      expect(next.session?.tripId, 755);
      await next.stop();
    });

    test('start and resume at the same time open one GPS stream', () async {
      await ActiveTripStore(prefs).save(session, notification);
      await Future.wait([
        tracking.resumeSaved(),
        tracking.start(session, notification: notification),
      ]);
      expect(source.watchCalls, 1);
    });
  });

  group('TrackingResumer', () {
    late FakePermissions permissions;
    String? token;
    var foreground = false;

    TrackingResumer resumer() => TrackingResumer(
      tracking: tracking,
      trips: repo,
      permissions: permissions,
      loadToken: () async => token,
      isForeground: () => foreground,
    );

    setUp(() async {
      permissions = FakePermissions();
      token = 'token';
      foreground = false;
      await ActiveTripStore(prefs).save(session, notification);
      repo.activeResult = const Success(session);
    });

    test('resumes without a screen and keeps going', () async {
      await resumer().resumeIfNeeded();
      expect(tracking.session?.tripId, 755);
      expect(source.watchCalls, 1);
    });

    test('does nothing without a saved trip', () async {
      await ActiveTripStore(prefs).clear();
      await resumer().resumeIfNeeded();
      expect(tracking.isTracking, isFalse);
      expect(source.watchCalls, 0);
    });

    test('signed out: forgets the trip', () async {
      token = null;
      await resumer().resumeIfNeeded();
      expect(tracking.isTracking, isFalse);
      expect(ActiveTripStore(prefs).read(), isNull);
    });

    test(
      'without "all the time" it waits for the app to open, then resumes',
      () async {
        permissions.access = LocationAccess.whileInUse;
        await resumer().resumeIfNeeded();
        expect(tracking.isTracking, isFalse);
        expect(ActiveTripStore(prefs).read(), isNotNull, reason: 'kept');

        foreground = true; // the driver opened the app
        await resumer().resumeIfNeeded();
        expect(tracking.session?.tripId, 755);
      },
    );

    test('stops when the server no longer runs the trip', () async {
      repo.activeResult = const Success(null);
      await resumer().resumeIfNeeded();
      expect(tracking.isTracking, isFalse);
      expect(ActiveTripStore(prefs).read(), isNull);
    });

    test('keeps tracking offline (server unreachable)', () async {
      repo.activeResult = const Failure(NetworkException());
      await resumer().resumeIfNeeded();
      expect(tracking.session?.tripId, 755);
    });

    test('stops on an expired token', () async {
      repo.activeResult = const Failure(UnauthorizedException());
      await resumer().resumeIfNeeded();
      expect(tracking.isTracking, isFalse);
    });
  });
}
