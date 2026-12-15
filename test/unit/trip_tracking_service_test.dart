import 'package:flutter_test/flutter_test.dart';
import 'package:school_driver/core/network/app_exception.dart';
import 'package:school_driver/core/network/result.dart';
import 'package:school_driver/core/services/location_queue.dart';
import 'package:school_driver/core/services/location_source.dart';
import 'package:school_driver/core/services/trip_tracking_service.dart';
import 'package:school_driver/core/storage/app_preferences.dart';
import 'package:school_driver/data/models/location_point.dart';
import 'package:school_driver/data/models/trip_session.dart';
import 'package:school_driver/data/models/trip_type.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';

const notification = TrackingNotification(title: 't', text: 't');
const session = TripSession(tripId: 755, scheduleId: 7, type: TripType.pickup);

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeTripRepository repo;
  late FakeLocationSource source;
  late LocationQueue queue;
  late TripTrackingService service;
  late DateTime now;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    repo = FakeTripRepository();
    source = FakeLocationSource();
    queue = LocationQueue(await AppPreferences.create());
    now = DateTime(2026, 12, 4, 15, 35);
    service = TripTrackingService(
      repository: repo,
      queue: queue,
      source: source,
      clock: () => now,
    );
  });

  tearDown(() => service.stop());

  test('sends the first fix right away and goes live', () async {
    source.next = fakePosition(at: now);
    await service.start(session, notification: notification);
    await settle();

    expect(repo.sentBatches, hasLength(1));
    final p = repo.sentBatches.single.single;
    expect(p.latitude, 23.7712);
    expect(p.speedKmh, closeTo(18, .01), reason: '5 m/s = 18 km/h');
    expect(p.heading, '45');
    expect(service.state, TrackingState.live);
    expect(service.pendingPoints, 0);
  });

  test('starting the same trip twice does not open a second stream', () async {
    await service.start(session, notification: notification);
    await service.start(session, notification: notification);
    expect(source.watchCalls, 1);
  });

  test('queues points while offline and delivers them oldest first', () async {
    await service.start(session, notification: notification);
    await settle();

    repo.sendResults.addAll([networkFailure, networkFailure]);
    source.controller.add(fakePosition(lat: 1, at: now));
    await settle();
    await service.tick();
    expect(service.state, TrackingState.offline);

    now = now.add(const Duration(seconds: 10));
    source.controller.add(fakePosition(lat: 2, at: now));
    await settle();
    await service.tick();
    expect(service.pendingPoints, 2);

    // Network is back.
    await service.flush();
    expect(service.pendingPoints, 0);
    expect(service.state, TrackingState.live);
    expect(repo.sentBatches.last.map((p) => p.latitude), [1, 2]);
  });

  test('does not re-send the same fix', () async {
    final fix = fakePosition(at: now);
    await service.start(session, notification: notification);
    source.controller.add(fix);
    await settle();
    await service.tick();
    final sent = repo.sentBatches.length;
    await service.tick();
    expect(repo.sentBatches.length, sent);
  });

  test('splits a large backlog into batches of 500', () async {
    queue.bindTrip(session.tripId);
    for (var i = 0; i < 1203; i++) {
      queue.add(LocationPoint(latitude: 1, longitude: 1, recordedAt: 't$i'));
    }
    await service.start(session, notification: notification);
    await settle();
    await service.flush();
    expect(repo.sentBatches.map((b) => b.length), [500, 500, 203]);
  });

  test('stops when the server says the trip is no longer running', () async {
    repo.sendResults.add(
      const Failure(BusinessException('No running trip found')),
    );
    source.next = fakePosition(at: now);
    await service.start(session, notification: notification);
    await settle();

    expect(service.state, TrackingState.endedByServer);
    expect(service.isTracking, isFalse);
    expect(service.pendingPoints, 0);
  });

  test(
    'a refused batch on a trip that is still running keeps GPS on',
    () async {
      repo.sendResults.add(
        const Failure(BusinessException('Validation Error')),
      );
      repo.activeResult = const Success(session);
      source.next = fakePosition(at: now);
      await service.start(session, notification: notification);
      await settle();
      await settle();

      expect(service.isTracking, isTrue);
      expect(service.state, isNot(TrackingState.endedByServer));
      expect(service.pendingPoints, 0, reason: 'the refused batch is dropped');
    },
  );

  test('a send result for a trip that was stopped is ignored', () async {
    queue.bindTrip(session.tripId);
    queue.add(const LocationPoint(latitude: 1, longitude: 1, recordedAt: 't'));
    await service.start(session, notification: notification);
    final inFlight = service.flush();
    await service.stop();
    await inFlight;
    expect(service.state, TrackingState.idle);
  });

  test('stop(clearQueue) discards unsent points', () async {
    repo.sendResults.add(networkFailure);
    source.next = fakePosition(at: now);
    await service.start(session, notification: notification);
    await settle();
    expect(service.pendingPoints, 1);

    await service.stop(clearQueue: true);
    expect(service.pendingPoints, 0);
    expect(service.state, TrackingState.idle);
  });
}
