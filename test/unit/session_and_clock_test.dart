import 'package:flutter_test/flutter_test.dart';
import 'package:school_driver/core/network/api_client.dart';
import 'package:school_driver/core/network/app_exception.dart';
import 'package:school_driver/core/services/server_clock.dart';
import 'package:school_driver/core/services/session_manager.dart';
import 'package:school_driver/data/models/driver_user.dart';

import '../helpers/fakes.dart';

void main() {
  group('SessionManager', () {
    late FakeAuthRepository auth;
    late SessionManager session;

    setUp(() async {
      auth = FakeAuthRepository()
        ..stored = const DriverUser(id: 33, name: 'Driver');
      session = SessionManager(auth);
      await session.restore();
    });

    test('403 signs out, revokes the token and says why', () async {
      session.onForbidden();
      await pumpEventQueue();
      expect(session.isAuthenticated, isFalse);
      expect(auth.logoutCalls, 1);
      expect(session.consumeSignOutReason(), SignOutReason.accessDenied);
      expect(session.consumeSignOutReason(), isNull, reason: 'shown once');
    });

    test('401 clears the session without calling the server', () async {
      session.onUnauthorized();
      await pumpEventQueue();
      expect(session.isAuthenticated, isFalse);
      expect((auth.logoutCalls, auth.clearCalls), (0, 1));
      expect(session.consumeSignOutReason(), SignOutReason.sessionExpired);
    });

    test('a driver logout revokes the token and runs hooks once', () async {
      var hooks = 0;
      session.addSignOutHook(() async => hooks++);
      await Future.wait([session.signOut(), session.signOut()]);
      expect((auth.logoutCalls, hooks), (1, 1));
      expect(session.consumeSignOutReason(), isNull);
    });
  });

  test('ApiClient reports 403 so the session can end', () {
    var forbidden = 0;
    final client = ApiClient(
      tokenProvider: () => 'token',
      onUnauthorized: () {},
      onForbidden: () => forbidden++,
    );
    expect(
      () => client.parseResponse(403, {'message': 'Access Denied'}),
      throwsA(isA<ForbiddenException>()),
    );
    expect(forbidden, 1);
  });

  group('ServerClock', () {
    final server = DateTime.utc(2026, 12, 4, 9, 35);

    test('small offsets are normal', () {
      final clock = ServerClock(
        clock: () => server.add(const Duration(seconds: 40)),
      )..record(server);
      expect(clock.isDeviceClockWrong, isFalse);
    });

    test('a phone clock minutes off is flagged and notifies once', () {
      var notified = 0;
      final clock = ServerClock(
        clock: () => server.subtract(const Duration(minutes: 9)),
      )..addListener(() => notified++);
      clock
        ..record(server)
        ..record(server);
      expect(clock.isDeviceClockWrong, isTrue);
      expect(clock.offset, const Duration(minutes: -9));
      expect(notified, 1);
    });
  });
}
