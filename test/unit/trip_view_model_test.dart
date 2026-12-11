import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:school_driver/core/network/app_exception.dart';
import 'package:school_driver/core/network/result.dart';
import 'package:school_driver/core/services/location_queue.dart';
import 'package:school_driver/core/services/trip_tracking_service.dart';
import 'package:school_driver/core/storage/app_preferences.dart';
import 'package:school_driver/data/models/route_student.dart';
import 'package:school_driver/data/models/trip_results.dart';
import 'package:school_driver/data/models/trip_session.dart';
import 'package:school_driver/data/models/trip_type.dart';
import 'package:school_driver/data/models/vehicle_route.dart';
import 'package:school_driver/features/trip/trip_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';

const route = VehicleRoute(
  id: 1,
  stoppages: [
    Stoppage(id: 1, name: 'Shyamoli', sequence: 1),
    Stoppage(id: 2, name: 'Mirpur', sequence: 2),
    Stoppage(id: 6, name: 'Gulshan 1', sequence: 3),
  ],
);

RouteStudent student(
  int id,
  int stop, {
  BoardingStatus status = BoardingStatus.none,
  bool notRiding = false,
}) => RouteStudent(
  studentId: id,
  fullName: 'Student $id',
  stoppageId: stop,
  status: status,
  notRiding: notRiding,
);

void main() {
  late FakeStudentRepository students;
  late FakeTripRepository trips;
  late TripTrackingService tracking;

  Future<TripViewModel> build(TripType type) async {
    final vm = TripViewModel(
      session: TripSession(
        tripId: 755,
        scheduleId: 7,
        type: type,
        route: route,
      ),
      students: students,
      trips: trips,
      tracking: tracking,
    );
    await vm.load();
    return vm;
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    students = FakeStudentRepository([
      student(10, 6),
      student(11, 1),
      student(12, 1, notRiding: true),
      student(13, 2, status: BoardingStatus.checkedIn),
    ]);
    trips = FakeTripRepository();
    tracking = TripTrackingService(
      repository: trips,
      queue: LocationQueue(await AppPreferences.create()),
      source: FakeLocationSource(),
    );
  });

  test('pickup groups follow stop sequence', () async {
    final vm = await build(TripType.pickup);
    expect(vm.groups.map((g) => g.stopId), [1, 2, 6]);
    expect(vm.groups.map((g) => g.position), [1, 2, 3]);
  });

  test('drop groups follow reverse stop sequence', () async {
    final vm = await build(TripType.drop);
    expect(vm.groups.map((g) => g.stopId), [6, 2, 1]);
  });

  test('not-riding students are not counted as expected', () async {
    final vm = await build(TripType.pickup);
    expect(vm.totalCount, 3);
    expect(vm.markedCount, 1);
    expect(vm.unmarkedCount, 2);
  });

  test('check-in updates optimistically and sends the stop id', () async {
    final vm = await build(TripType.pickup);
    students.gate = Completer<void>();
    final future = vm.mark(
      vm.groups.first.students.first,
      StudentAction.checkIn,
    );

    expect(vm.isMarking(11), isTrue);
    expect(vm.markedCount, 2, reason: 'optimistic');
    expect(vm.onBusCount, 2);

    students.gate!.complete();
    expect(await future, isNull);
    final call = students.markCalls.single;
    expect(call.stopId, 1);
    expect(call.marks.single.action, StudentAction.checkIn);
    expect(vm.isMarking(11), isFalse);
  });

  test('a refused mark is rolled back', () async {
    final vm = await build(TripType.pickup);
    students.markResult = const Failure(
      BusinessException('Student is not enrolled in this route'),
    );
    final error = await vm.mark(
      vm.groups.first.students.first,
      StudentAction.absent,
      note: 'Not at the stop',
    );
    expect(error, isA<BusinessException>());
    expect(vm.markedCount, 1);
    expect(vm.groups.first.students.first.status, BoardingStatus.none);
    expect(students.markCalls.single.marks.single.shortNote, 'Not at the stop');
  });

  test('a double tap sends one request', () async {
    final vm = await build(TripType.pickup);
    students.gate = Completer<void>();
    final s = vm.groups.first.students.first;
    final first = vm.mark(s, StudentAction.checkIn);
    await vm.mark(s, StudentAction.checkIn);
    students.gate!.complete();
    await first;
    expect(students.markCalls, hasLength(1));
  });

  test(
    '"All: Check In" sends one request with the stop\'s pending riders',
    () async {
      final vm = await build(TripType.pickup);
      final stop1 = vm.groups.first;
      expect(stop1.toCheckIn.map((s) => s.studentId), [
        11,
      ], reason: 'not-riding student 12 is left out');
      await vm.markStop(stop1, StudentAction.checkIn);
      final call = students.markCalls.single;
      expect(call.stopId, 1);
      expect(call.marks.map((m) => m.studentId), [11]);
      expect(call.marks.single.action, StudentAction.checkIn);
      expect(vm.groups.first.isDone, isTrue);
    },
  );

  test(
    '"All: Check Out" on a drop stop sends only students on the bus',
    () async {
      final vm = await build(TripType.drop);
      final stop2 = vm.groups.firstWhere((g) => g.stopId == 2);
      await vm.markStop(stop2, StudentAction.checkOut);
      expect(students.markCalls.single.marks.map((m) => m.studentId), [13]);
      expect(
        students.markCalls.single.marks.single.action,
        StudentAction.checkOut,
      );
    },
  );

  test(
    'pickup: at school checks out everyone on the bus, one request per stop',
    () async {
      students.students = [
        student(10, 6, status: BoardingStatus.checkedIn),
        student(11, 1, status: BoardingStatus.checkedIn),
        student(12, 1, status: BoardingStatus.absent),
        student(13, 2, status: BoardingStatus.checkedOut),
      ];
      final vm = await build(TripType.pickup);
      expect(vm.schoolAction, StudentAction.checkOut);
      expect(vm.schoolStop!.id, 6);
      expect(vm.schoolTargets.map((s) => s.studentId), [10, 11]);

      await vm.markEveryone();
      expect(students.markCalls.map((c) => c.stopId).toSet(), {6, 1});
      expect(
        students.markCalls.expand((c) => c.marks).map((m) => m.action).toSet(),
        {StudentAction.checkOut},
      );
      expect(vm.onBusCount, 0);
      expect(vm.schoolTargets, isEmpty);
    },
  );

  test('drop: at school checks in every unmarked rider', () async {
    final vm = await build(TripType.drop);
    expect(vm.schoolAction, StudentAction.checkIn);
    expect(vm.schoolTargets.map((s) => s.studentId), [10, 11]);
  });

  test('drop: a student still on the bus is not settled', () async {
    final vm = await build(TripType.drop);
    // 13 is checked in: on a drop they still have to get off.
    expect(vm.markedCount, 0);
    expect(vm.unmarkedCount, 3);
  });

  test('only the refused stop is rolled back', () async {
    students.students = [
      student(10, 6, status: BoardingStatus.checkedIn),
      student(11, 1, status: BoardingStatus.checkedIn),
    ];
    final vm = await build(TripType.pickup);
    students.resultFor = (stopId) =>
        stopId == 1 ? const Failure(NetworkException()) : const Success(null);
    final error = await vm.markEveryone();
    expect(error, isA<NetworkException>());
    final byId = {
      for (final g in vm.groups)
        for (final s in g.students) s.studentId: s.status,
    };
    expect(byId, {10: BoardingStatus.checkedOut, 11: BoardingStatus.checkedIn});
  });

  test('a reload keeps marks that are still being sent', () async {
    final vm = await build(TripType.pickup);
    students.gate = Completer<void>();
    final future = vm.mark(
      vm.groups.first.students.first,
      StudentAction.checkIn,
    );
    await vm.load();
    expect(vm.groups.first.students.first.status, BoardingStatus.checkedIn);
    students.gate!.complete();
    await future;
  });

  test('filters waiting and done students', () async {
    final vm = await build(TripType.pickup);
    Set<int> ids() => {
      for (final g in vm.groups) ...g.students.map((s) => s.studentId),
    };

    vm.setFilter(StudentFilter.waiting);
    expect(ids(), {10, 11}); // the not-riding student is not waited for
    vm.setFilter(StudentFilter.done);
    expect(ids(), {13});
    vm.setFilter(StudentFilter.all);
    expect(ids(), {10, 11, 12, 13});
  });

  test('search filters by name', () async {
    final vm = await build(TripType.pickup);
    vm.search('student 13');
    expect(vm.groups.single.stopId, 2);
  });

  test('ending the trip stops GPS only on success', () async {
    final vm = await build(TripType.pickup);
    trips.endResult = const Failure(NetworkException());
    expect((await vm.endTrip()).isSuccess, isFalse);

    trips.endResult = const Success(
      TripEndResult(tripId: 755, type: TripType.pickup),
    );
    expect((await vm.endTrip()).isSuccess, isTrue);
    expect(trips.endCalls, 2);
    expect(tracking.isTracking, isFalse);
  });
}
