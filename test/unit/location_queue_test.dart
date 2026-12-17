import 'package:flutter_test/flutter_test.dart';
import 'package:school_driver/core/services/location_queue.dart';
import 'package:school_driver/core/storage/app_preferences.dart';
import 'package:school_driver/data/models/location_point.dart';
import 'package:shared_preferences/shared_preferences.dart';

LocationPoint point(int i) => LocationPoint(
  latitude: 23 + i / 1000,
  longitude: 90,
  recordedAt: '2026-12-04T15:35:${i.toString().padLeft(2, '0')}+06:00',
);

void main() {
  late AppPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await AppPreferences.create();
  });

  test('keeps points in order and removes from the front', () {
    final queue = LocationQueue(prefs)..bindTrip(1);
    for (var i = 0; i < 5; i++) {
      queue.add(point(i));
    }
    expect(queue.peek(2).map((p) => p.recordedAt), [
      point(0).recordedAt,
      point(1).recordedAt,
    ]);
    queue.removeFirst(2);
    expect(queue.length, 3);
    expect(queue.peek(1).single.recordedAt, point(2).recordedAt);
  });

  test('survives a restart (persisted)', () async {
    final queue = LocationQueue(prefs)..bindTrip(42);
    queue
      ..add(point(1))
      ..add(point(2));
    await Future<void>.delayed(Duration.zero);

    final restored = LocationQueue(await AppPreferences.create());
    expect(restored.tripId, 42);
    expect(restored.length, 2);
  });

  test('binding another trip drops the old trip points', () {
    final queue = LocationQueue(prefs)..bindTrip(1);
    queue.add(point(1));
    queue.bindTrip(1);
    expect(queue.length, 1, reason: 'same trip keeps its points');
    queue.bindTrip(2);
    expect(queue.length, 0);
  });

  test('drops the oldest points beyond capacity', () {
    final queue = LocationQueue(prefs, capacity: 3)..bindTrip(1);
    for (var i = 0; i < 5; i++) {
      queue.add(point(i));
    }
    expect(queue.length, 3);
    expect(queue.peek(1).single.recordedAt, point(2).recordedAt);
  });

  test(
    'a long offline backlog is saved in the background, not per point',
    () async {
      final queue = LocationQueue(
        prefs,
        persistDelay: const Duration(milliseconds: 20),
      )..bindTrip(7);
      for (var i = 0; i < LocationQueue.eagerPersistLimit + 5; i++) {
        queue.add(point(i % 60));
      }
      await Future<void>.delayed(const Duration(milliseconds: 60));

      final restored = LocationQueue(await AppPreferences.create());
      expect(restored.length, LocationQueue.eagerPersistLimit + 5);
    },
  );
}
