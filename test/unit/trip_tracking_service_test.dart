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

/// Lets queued microtasks and chained futures (send → active-trip check)
/// finish.
Future<void> settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// About 1 m of latitude.
const metre = 1 / 111320;

void main() {
  late FakeTripRepository repo;
  late FakeLocationSource source;
  late LocationQueue queue;
  late TripTrackingService service;
  late DateTime now;

  TripTrackingService build({bool allowMocked = true}) => TripTrackingService(
    repository: repo,
    queue: queue,
    source: source,
    clock: () => now,
    allowMockedLocations: allowMocked,
  );

  /// Feeds a fix taken [seconds] after the start, [north] metres north.
  Future<void> fix(
    double seconds, {
    double north = 0,
    double speed = 5,
    double accuracy = 6,
    bool mocked = false,
  }) async {
    final at = start.add(Duration(milliseconds: (seconds * 1000).round()));
    now = at;
    source.controller.add(
      fakePosition(
        lat: 23.77 + north * metre,
        at: at,
        speed: speed,
        accuracy: accuracy,
        isMocked: mocked,
      ),
    );
    await settle();
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    repo = FakeTripRepository();
    source = FakeLocationSource();
    queue = LocationQueue(await AppPreferences.create());
    now = start;
    service = build();
  });

  tearDown(() => service.stop());

  group('recording', () {
    test('sends the first fix right away and goes live', () async {
      source.next = fakePosition(at: now);
      await service.start(session, notification: notification);
      await settle();

      expect(repo.sentBatches, hasLength(1));
      final p = repo.sentBatches.single.single;
      expect(p.latitude, 23.7712);
      expect(p.speedKmh, closeTo(18, .01), reason: '5 m/s = 18 km/h');
      expect(p.heading, 45.0, reason: 'degrees as a number');
      expect(p.accuracy, 6);
      expect(service.state, TrackingState.live);
      expect(service.pendingPoints, 0);
    });

    test('a moving bus records a point every 2 seconds', () async {
      await service.start(session, notification: notification);
      await settle();
      // City speed: a fix every second, 5 m apart.
      for (var s = 0; s <= 8; s++) {
        await fix(s.toDouble(), north: s * 5.0);
      }
      await service.flush();

      final sent = repo.sentBatches.expand((b) => b).toList();
      expect(sent.map((p) => p.recordedAt), [
        for (final s in [0, 2, 4, 6, 8]) iso(s),
      ]);
    });

    test(
      'a fast bus also records every 10 m (at most once a second)',
      () async {
        await service.start(session, notification: notification);
        await settle();
        for (var s = 0; s <= 3; s++) {
          await fix(s.toDouble(), north: s * 15.0, speed: 15);
        }
        await fix(3.5, north: 60, speed: 15); // 15 m but only 0.5 s later
        await service.flush();
        expect(repo.sentBatches.expand((b) => b), hasLength(4));
      },
    );

    test('a standing bus sends one point per 10 s, without heading', () async {
      await service.start(session, notification: notification);
      await settle();
      // Parked with a few metres of GPS drift, a fix every 2 s.
      for (var s = 0; s <= 20; s += 2) {
        await fix(s.toDouble(), north: (s % 4).toDouble(), speed: 0.3);
      }
      await service.flush();

      final sent = repo.sentBatches.expand((b) => b).toList();
      expect(sent.map((p) => p.recordedAt), [iso(0), iso(10), iso(20)]);
      expect(sent.map((p) => p.heading), everyElement(isNull));
    });

    test('drops inaccurate, out-of-order and repeated fixes', () async {
      await service.start(session, notification: notification);
      await settle();
      await fix(0);
      await fix(3, north: 30, accuracy: 80); // worse than 50 m
      await fix(4, north: 40);
      // Older than the last recorded fix (delivered late).
      now = start.add(const Duration(seconds: 6));
      source.controller.add(
        fakePosition(lat: 23.77 + 50 * metre, at: start.add(seconds(1))),
      );
      await settle();
      await service.flush();

      final sent = repo.sentBatches.expand((b) => b).toList();
      expect(sent.map((p) => p.recordedAt), [iso(0), iso(4)]);
    });

    test('mock locations are refused when not allowed (release)', () async {
      await service.stop();
      service = build(allowMocked: false);
      await service.start(session, notification: notification);
      await settle();
      await fix(0, mocked: true);
      await service.flush();
      expect(repo.sentBatches, isEmpty);
      expect(service.state, TrackingState.waitingForFix);

      await fix(1);
      expect(repo.sentBatches, hasLength(1));
    });

    test('heartbeat takes a fresh fix when the stream is quiet', () async {
      await service.start(session, notification: notification);
      await settle();
      await fix(0, speed: 0);

      // 10 s later, no stream update (iOS distance filter while parked).
      now = start.add(seconds(10));
      source.next = fakePosition(lat: 23.77, at: now, speed: 0);
      await service.tick();

      final sent = repo.sentBatches.expand((b) => b).toList();
      expect(sent.map((p) => p.recordedAt), [iso(0), iso(10)]);
    });

    test('no heartbeat while points are still fresh', () async {
      await service.start(session, notification: notification);
      await settle();
      await fix(0, speed: 0);
      now = start.add(seconds(5));
      source.next = fakePosition(lat: 23.77, at: now, speed: 0);
      await service.tick();
      expect(repo.sentBatches.expand((b) => b), hasLength(1));
    });

    test('a new fix updates the position, not the state listeners', () async {
      await service.start(session, notification: notification);
      await settle();
      await fix(0);
      var stateCalls = 0, positionCalls = 0;
      service.addListener(() => stateCalls++);
      service.position.addListener(() => positionCalls++);

      await fix(1, north: 5); // not recorded (1 s), shown on the map
      await fix(2, north: 10); // recorded, uploaded later
      expect(positionCalls, 2);
      expect(stateCalls, 0);
    });
  });

  group('uploading', () {
    test(
      'starting the same trip twice does not open a second stream',
      () async {
        await service.start(session, notification: notification);
        await service.start(session, notification: notification);
        expect(source.watchCalls, 1);
      },
    );

    test(
      'queues points while offline and delivers them oldest first',
      () async {
        await service.start(session, notification: notification);
        await settle();

        repo.sendResults.add(networkFailure);
        await fix(0, north: 0);
        expect(service.state, TrackingState.offline);

        await fix(10, north: 100);
        expect(service.pendingPoints, 2);

        // Network is back.
        await service.flush();
        expect(service.pendingPoints, 0);
        expect(service.state, TrackingState.live);
        expect(repo.sentBatches.last.map((p) => p.recordedAt), [
          iso(0),
          iso(10),
        ]);
      },
    );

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

        expect(service.isTracking, isTrue);
        expect(service.state, isNot(TrackingState.endedByServer));
        expect(
          service.pendingPoints,
          0,
          reason: 'the refused batch is dropped',
        );
      },
    );

    test('a send result for a trip that was stopped is ignored', () async {
      queue.bindTrip(session.tripId);
      queue.add(
        const LocationPoint(latitude: 1, longitude: 1, recordedAt: 't'),
      );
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
  });

  group('point format', () {
    test('heading is left out under 1 m/s, speed when unknown', () {
      final standing = TripTrackingService.pointFromPosition(
        fakePosition(at: start, speed: .5, heading: 200),
      );
      expect(standing.heading, isNull);
      expect(standing.speedKmh, closeTo(1.8, .01));

      final unknown = TripTrackingService.pointFromPosition(
        fakePosition(at: start, speed: -1, heading: -1),
      );
      expect(unknown.speedKmh, isNull);
      expect(unknown.heading, isNull);
      expect(unknown.toJson().containsKey('heading'), isFalse);
      expect(unknown.toJson().containsKey('speed'), isFalse);
    });

    test('json: numeric heading, rounded values, fix time with offset', () {
      final json = TripTrackingService.pointFromPosition(
        fakePosition(at: start, speed: 9.72, heading: 92.54, accuracy: 4.26),
      ).toJson();
      expect(json['heading'], 92.5);
      expect(json['speed'], 35.0);
      expect(json['accuracy'], 4.3);
      expect(json['recorded_at'], iso(0));
    });

    test('reads points queued by older builds (heading as text)', () {
      final p = LocationPoint.fromJson({
        'latitude': 1,
        'longitude': 2,
        'heading': '45',
        'recorded_at': 'x',
      });
      expect(p.heading, 45.0);
    });
  });
}

final start = DateTime(2026, 12, 4, 15, 35);

Duration seconds(int s) => Duration(seconds: s);

/// The `recorded_at` of a fix taken [s] seconds after [start].
String iso(int s) => TripTrackingService.pointFromPosition(
  fakePosition(at: start.add(seconds(s))),
).recordedAt;
