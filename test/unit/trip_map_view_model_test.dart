import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:school_driver/core/services/location_queue.dart';
import 'package:school_driver/core/services/location_source.dart';
import 'package:school_driver/core/services/trip_tracking_service.dart';
import 'package:school_driver/core/storage/app_preferences.dart';
import 'package:school_driver/data/models/trip_session.dart';
import 'package:school_driver/data/models/trip_type.dart';
import 'package:school_driver/data/models/vehicle_route.dart';
import 'package:school_driver/data/repositories/directions_repository.dart';
import 'package:school_driver/features/trip/trip_map_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';

/// Out-and-back road: east along a street, then back west on the same street.
final outAndBack = [
  for (var i = 0; i <= 10; i++) LatLng(23.78, 90.40 + i * .001),
  for (var i = 9; i >= 0; i--) LatLng(23.78, 90.40 + i * .001),
];

class _FixedRoute implements DirectionsRepository {
  @override
  Future<RoadRoute> roadRoute(List<LatLng> stops) async =>
      RoadRoute(points: outAndBack, snappedToRoads: true);
}

class _CountingRoute implements DirectionsRepository {
  int calls = 0;

  @override
  Future<RoadRoute> roadRoute(List<LatLng> stops) async {
    calls++;
    return RoadRoute(points: outAndBack, snappedToRoads: true);
  }
}

void main() {
  test(
    'the route is requested once, even when two maps share the vm',
    () async {
      SharedPreferences.setMockInitialValues({});
      final tracking = TripTrackingService(
        repository: FakeTripRepository(),
        queue: LocationQueue(await AppPreferences.create()),
        source: FakeLocationSource(),
      );
      final directions = _CountingRoute();
      final vm = TripMapViewModel(
        stops: const [
          Stoppage(id: 1, name: 'A', latitude: 23.78, longitude: 90.40),
          Stoppage(id: 2, name: 'B', latitude: 23.78, longitude: 90.41),
        ],
        directions: directions,
        tracking: tracking,
      );
      // Inline map and full-screen map both ask, the second one mid-flight.
      await Future.wait([vm.loadRoute(), vm.loadRoute()]);
      await vm.loadRoute();
      expect(directions.calls, 1);
      expect(vm.route, isNotNull);
      vm.dispose();
    },
  );

  test('progress only moves forward on a route that doubles back', () async {
    SharedPreferences.setMockInitialValues({});
    final source = FakeLocationSource();
    final tracking = TripTrackingService(
      repository: FakeTripRepository(),
      queue: LocationQueue(await AppPreferences.create()),
      source: source,
    );
    await tracking.start(
      const TripSession(tripId: 1, scheduleId: 1, type: TripType.pickup),
      notification: const TrackingNotification(title: 't', text: 't'),
    );
    final vm = TripMapViewModel(
      stops: const [
        Stoppage(id: 1, name: 'A', latitude: 23.78, longitude: 90.40),
        Stoppage(id: 2, name: 'B', latitude: 23.78, longitude: 90.41),
      ],
      directions: _FixedRoute(),
      tracking: tracking,
    );
    await vm.loadRoute();

    Future<void> driveTo(LatLng p) async {
      source.controller.add(fakePosition(lat: p.latitude, lng: p.longitude));
      await Future<void>.delayed(Duration.zero);
    }

    // One step of the street (0.001° of longitude) in metres.
    final step = TripMapViewModel.metresBetween(outAndBack[0], outAndBack[1]);

    // Outbound: progress follows the bus.
    for (var i = 0; i <= 10; i++) {
      await driveTo(outAndBack[i]);
    }
    expect(vm.progress, closeTo(10 * step, 1));

    // Way back over the same street: progress keeps growing, never jumps
    // back to the matching outbound point.
    await driveTo(outAndBack[14]);
    expect(vm.progress, closeTo(14 * step, 1));
    await driveTo(outAndBack[18]);
    expect(vm.progress, closeTo(18 * step, 1));
    expect(vm.remaining.length, outAndBack.length - 18);

    await tracking.stop();
    vm.dispose();
  });

  test('a parked bus ignores GPS drift within the fix accuracy', () async {
    SharedPreferences.setMockInitialValues({});
    final source = FakeLocationSource();
    final tracking = TripTrackingService(
      repository: FakeTripRepository(),
      queue: LocationQueue(await AppPreferences.create()),
      source: source,
    );
    await tracking.start(
      const TripSession(tripId: 1, scheduleId: 1, type: TripType.pickup),
      notification: const TrackingNotification(title: 't', text: 't'),
    );
    final vm = TripMapViewModel(
      stops: const [],
      directions: _FixedRoute(),
      tracking: tracking,
    );
    Future<void> fix(double lat, {required double speed}) async {
      source.controller.add(
        fakePosition(lat: lat, lng: 90.40, speed: speed, accuracy: 40),
      );
      await Future<void>.delayed(Duration.zero);
    }

    await fix(23.78, speed: 0);
    final parked = vm.bus;
    await fix(23.78 + .0002, speed: 0); // ~22 m of drift, accuracy 40 m
    expect(vm.bus, parked, reason: 'drift while parked is ignored');
    await fix(23.78 + .0002, speed: 6); // really moving
    expect(vm.bus, isNot(parked));

    await tracking.stop();
    vm.dispose();
  });

  group('road snapping', () {
    late FakeLocationSource source;
    late TripTrackingService tracking;
    late TripMapViewModel vm;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      source = FakeLocationSource();
      tracking = TripTrackingService(
        repository: FakeTripRepository(),
        queue: LocationQueue(await AppPreferences.create()),
        source: source,
      );
      await tracking.start(
        const TripSession(tripId: 1, scheduleId: 1, type: TripType.pickup),
        notification: const TrackingNotification(title: 't', text: 't'),
      );
      vm = TripMapViewModel(
        stops: const [
          Stoppage(id: 1, name: 'A', latitude: 23.78, longitude: 90.40),
          Stoppage(id: 2, name: 'B', latitude: 23.78, longitude: 90.41),
        ],
        directions: _FixedRoute(),
        tracking: tracking,
      );
      await vm.loadRoute();
    });

    tearDown(() async {
      await tracking.stop();
      vm.dispose();
    });

    /// About [m] metres north of the street.
    double north(double m) => 23.78 + m / 111320;

    Future<void> fix(double lat, double lng, {double speed = 8}) async {
      source.controller.add(fakePosition(lat: lat, lng: lng, speed: speed));
      await Future<void>.delayed(Duration.zero);
    }

    test('a fix beside the road puts the bus on the road', () async {
      await fix(north(20), 90.4031);
      expect(vm.bus!.latitude, closeTo(23.78, 1e-7), reason: 'on the street');
      expect(vm.bus!.longitude, closeTo(90.4031, 1e-6));
      expect(vm.busAlong, isNotNull);
      expect(
        vm.heading,
        closeTo(90, 1),
        reason: 'faces along the street (east)',
      );
    });

    test(
      'far from the road (detour) the bus shows the real position',
      () async {
        await fix(north(120), 90.4031);
        expect(vm.busAlong, isNull);
        expect(vm.bus!.latitude, closeTo(north(120), 1e-7));
      },
    );

    test('GPS jitter backwards does not move the bus back', () async {
      await fix(23.78, 90.405);
      final ahead = vm.busAlong!;
      await fix(north(5), 90.4049); // ~10 m behind
      expect(vm.busAlong, ahead);
    });

    test('pointAt follows the road shape', () {
      final step = TripMapViewModel.metresBetween(outAndBack[0], outAndBack[1]);
      final p = vm.pointAt(2.5 * step);
      expect(p.longitude, closeTo(90.4025, 1e-6));
      expect(p.latitude, closeTo(23.78, 1e-9));
    });
  });
}
