import 'package:flutter_test/flutter_test.dart';
import 'package:school_driver/core/network/app_exception.dart';
import 'package:school_driver/core/network/result.dart';
import 'package:school_driver/core/services/session_manager.dart';
import 'package:school_driver/data/models/duty_schedule.dart';
import 'package:school_driver/data/models/trip_session.dart';
import 'package:school_driver/data/models/trip_type.dart';
import 'package:school_driver/data/repositories/schedule_repository.dart';
import 'package:school_driver/features/schedules/today_schedules_view_model.dart';

import '../helpers/fakes.dart';

class _Schedules implements ScheduleRepository {
  _Schedules(this.items);
  List<DutySchedule> items;

  @override
  Future<Result<List<DutySchedule>>> getTodaySchedules() async =>
      Success(items);
}

void main() {
  const s1 = DutySchedule(id: 1, pickupStatus: TripStatus.completed);
  const s2 = DutySchedule(id: 2);

  Future<TodaySchedulesViewModel> build({TripSession? active}) async {
    final trips = FakeTripRepository()..activeResult = Success(active);
    final vm = TodaySchedulesViewModel(
      _Schedules([s1, s2]),
      trips,
      SessionManager(FakeAuthRepository()),
    );
    await vm.load();
    return vm;
  }

  test('actions reflect trip statuses', () async {
    final vm = await build();
    expect(vm.schedules, hasLength(2));
    expect(vm.actionFor(s1, TripType.pickup), TripAction.completed);
    expect(vm.actionFor(s1, TripType.drop), TripAction.start);
  });

  test('a running trip is resumed and blocks starting another', () async {
    final vm = await build(
      active: const TripSession(tripId: 9, scheduleId: 2, type: TripType.drop),
    );
    expect(vm.actionFor(s2, TripType.drop), TripAction.resume);
    expect(vm.actionFor(s2, TripType.pickup), TripAction.unavailable);

    final result = await vm.openTrip(s2, TripType.drop);
    expect(result!.dataOrNull!.tripId, 9, reason: 'no new start call');
  });

  test('several runs a day are sorted by start time', () {
    const a = DutySchedule(id: 1, startTime: '08:00:00');
    const b = DutySchedule(id: 2, startTime: '07:00:00');
    const c = DutySchedule(id: 3);
    const d = DutySchedule(id: 4, startTime: '07:00:00');
    expect(
      TodaySchedulesViewModel.sortedByStartTime([a, c, b, d]).map((s) => s.id),
      [2, 4, 1, 3],
    );
  });

  test(
    '"End the running trip first" reloads and exposes the running trip',
    () async {
      const routeA = DutySchedule(id: 1, startTime: '07:00:00');
      const routeB = DutySchedule(id: 2, startTime: '08:00:00');
      final schedules = _Schedules([routeA, routeB]);
      final trips = FakeTripRepository();
      final vm = TodaySchedulesViewModel(
        schedules,
        trips,
        SessionManager(FakeAuthRepository()),
      );
      await vm.load();
      expect(vm.actionFor(routeB, TripType.pickup), TripAction.start);

      // Route A was started on another device meanwhile.
      trips
        ..startResult = const Failure(
          BusinessException('End the running trip first: A (Pickup trip).'),
        )
        ..activeResult = const Success(
          TripSession(tripId: 755, scheduleId: 1, type: TripType.pickup),
        );
      final result = await vm.openTrip(routeB, TripType.pickup);

      expect(result!.errorOrNull, isA<BusinessException>());
      expect(vm.activeTrip!.scheduleId, 1);
      expect(vm.activeSchedule, routeA);
      expect(vm.actionFor(routeB, TripType.pickup), TripAction.unavailable);
    },
  );

  test('a running trip borrows its bus and stops from its schedule', () async {
    const schedule = DutySchedule(
      id: 2,
      startTime: '08:00:00',
      totalStudents: 12,
    );
    final trips = FakeTripRepository()
      ..activeResult = const Success(
        TripSession(tripId: 9, scheduleId: 2, type: TripType.drop),
      );
    final vm = TodaySchedulesViewModel(
      _Schedules([schedule]),
      trips,
      SessionManager(FakeAuthRepository()),
    );
    await vm.load();
    expect(vm.activeTrip!.totalStudents, 12);
    expect(vm.activeTrip!.startTime, '08:00:00');
  });
}
