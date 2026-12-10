import 'package:flutter_test/flutter_test.dart';
import 'package:school_driver/core/config/app_config.dart';
import 'package:school_driver/data/models/duty_schedule.dart';
import 'package:school_driver/data/models/route_student.dart';
import 'package:school_driver/data/models/trip_results.dart';
import 'package:school_driver/data/models/trip_session.dart';
import 'package:school_driver/data/models/trip_type.dart';

/// Payloads copied from the backend tracking guide.
void main() {
  final scheduleJson = {
    'id': 7,
    'vehicle_route_id': 1,
    'driver_id': 1,
    'vehicle_id': 1,
    'day_of_week': 'Friday',
    'start_time': '07:00:00',
    'end_time': '17:00:00',
    'pickup_status': 'running',
    'drop_status': 'pending',
    'total_students_count': 1,
    'vehicle': {
      'id': 1,
      'display_name': 'Hero',
      'nameplate': 'GA-120-562',
      'color': 'RED',
      'vehicle_photo': 'backend/uploads/vehicles/1762929290oYh7reHvVb.jpg',
    },
    'vehicle_route': {
      'id': 1,
      'start_point': 'Shyamoli',
      'end_point': 'Gulshan 1',
      'stoppages': [
        {
          'id': 6,
          'name': 'Gulshan 1',
          'latitude': '23.78206240',
          'longitude': '90.41605270',
          'interval_time': 10,
          'sequence': 2,
        },
        {
          'id': 1,
          'name': 'Shyamoli',
          'latitude': '23.77100700',
          'longitude': '90.36392550',
          'interval_time': 10,
          'sequence': 1,
        },
      ],
    },
  };

  test('DutySchedule parses statuses, vehicle and sorted stops', () {
    final s = DutySchedule.fromJson(scheduleJson);
    expect(s.id, 7);
    expect(s.pickupStatus, TripStatus.running);
    expect(s.dropStatus, TripStatus.pending);
    expect(s.vehicle!.name, 'Hero');
    expect(
      s.vehicle!.photo,
      '${AppConfig.baseUrl}/backend/uploads/vehicles/1762929290oYh7reHvVb.jpg',
    );
    expect(s.route!.stoppages.map((e) => e.id), [1, 6]);
    expect(s.route!.stoppages.first.latitude, closeTo(23.771007, 1e-6));
  });

  test('TripSession.fromActiveJson reads the nested schedule', () {
    final session = TripSession.fromActiveJson({
      'id': 755,
      'duty_schedule_id': 7,
      'type': 'drop',
      'is_completed': 0,
      'started_at': '2026-12-04T09:34:44.000000Z',
      'duty_schedule': {
        'vehicle': scheduleJson['vehicle'],
        'vehicle_route': scheduleJson['vehicle_route'],
      },
    });
    expect(session.tripId, 755);
    expect(session.scheduleId, 7);
    expect(session.type, TripType.drop);
    expect(session.startedAt!.isUtc, isFalse);
    // Drop trips visit the stops in reverse order.
    expect(session.orderedStops.map((e) => e.id), [6, 1]);
  });

  test('TripSession.fromStartJson falls back to the schedule route', () {
    final schedule = DutySchedule.fromJson(scheduleJson);
    final session = TripSession.fromStartJson({
      'trip_id': 755,
      'schedule_id': 7,
      'type': 'pickup',
      'started_at': '2026-12-04 15:34:44',
      'vehicle': <String, dynamic>{},
      'route': {'stoppages': <dynamic>[]},
    }, schedule: schedule);
    expect(session.tripId, 755);
    expect(session.vehicle!.name, 'Hero');
    expect(session.orderedStops.map((e) => e.id), [1, 6]);
  });

  Map<String, dynamic> studentJson([Map<String, dynamic> extra = const {}]) => {
    'enrollment_id': 17,
    'student_id': 10,
    'full_name': 'Sibling Student',
    'roll_no': 113,
    'stoppage_id': 1,
    'stoppage_name': 'Shyamoli',
    'is_present': null,
    'status': null,
    'check_in_time': null,
    'check_out_time': null,
    'not_riding': true,
    'guardian_note': 'Doctor visit',
    'guardian_name': 'Guardian Name',
    'guardian_phone': '0123456789',
    ...extra,
  };

  test(
    'RouteStudent reads status null / checked_in / checked_out / absent',
    () {
      BoardingStatus parse(Object? status) =>
          RouteStudent.fromJson(studentJson({'status': status})).status;
      expect(parse(null), BoardingStatus.none);
      expect(parse('checked_in'), BoardingStatus.checkedIn);
      expect(parse('checked_out'), BoardingStatus.checkedOut);
      expect(parse('absent'), BoardingStatus.absent);
      expect(parse('something_new'), BoardingStatus.none);

      final s = RouteStudent.fromJson(studentJson());
      expect(s.notRiding, isTrue);
      expect(s.guardianNote, 'Doctor visit');
      expect(s.rollNo, '113');
      expect(s.initials, 'SS');
    },
  );

  test('RouteStudent falls back to the older is_present field', () {
    BoardingStatus parse(Map<String, dynamic> extra) =>
        RouteStudent.fromJson(studentJson(extra)).status;
    expect(parse({'is_present': 0}), BoardingStatus.absent);
    expect(parse({'is_present': 1}), BoardingStatus.checkedIn);
    expect(
      parse({'is_present': 1, 'check_out_time': '08:01 AM'}),
      BoardingStatus.checkedOut,
    );
    // `status` wins over `is_present` when both are sent.
    expect(
      parse({'is_present': 1, 'status': 'checked_out'}),
      BoardingStatus.checkedOut,
    );
  });

  test('RouteStudent parses check-in and check-out times', () {
    final s = RouteStudent.fromJson(
      studentJson({
        'status': 'checked_out',
        'check_in_time': '07:12 AM',
        'check_out_time': '12:05 PM',
      }),
    );
    expect((s.checkInAt!.hour, s.checkInAt!.minute), (7, 12));
    expect((s.checkOutAt!.hour, s.checkOutAt!.minute), (12, 5));
  });

  test('isSettled matches the server unmarked_students rule', () {
    RouteStudent of(BoardingStatus status) =>
        RouteStudent(studentId: 1, fullName: 'A', status: status);
    // Pickup: ending the trip checks out whoever is still on the bus.
    expect(of(BoardingStatus.none).isSettled(TripType.pickup), isFalse);
    expect(of(BoardingStatus.checkedIn).isSettled(TripType.pickup), isTrue);
    // Drop: a child still checked in may still be on the bus.
    expect(of(BoardingStatus.checkedIn).isSettled(TripType.drop), isFalse);
    expect(of(BoardingStatus.checkedOut).isSettled(TripType.drop), isTrue);
    expect(of(BoardingStatus.absent).isSettled(TripType.drop), isTrue);
  });

  test('applying an action mirrors the server rules', () {
    final at = DateTime(2026, 12, 4, 7, 12);
    final later = DateTime(2026, 12, 4, 8, 1);
    const fresh = RouteStudent(studentId: 1, fullName: 'A');

    final inBus = fresh.applying(StudentAction.checkIn, at);
    expect(inBus.status, BoardingStatus.checkedIn);
    expect(inBus.checkInAt, at);

    final out = inBus.applying(StudentAction.checkOut, later);
    expect(out.status, BoardingStatus.checkedOut);
    expect((out.checkInAt, out.checkOutAt), (at, later));

    // check_out without check_in counts as both.
    final direct = fresh.applying(StudentAction.checkOut, later);
    expect((direct.checkInAt, direct.checkOutAt), (later, later));

    // check_in after check_out undoes the check-out.
    final undone = out.applying(StudentAction.checkIn, later);
    expect(undone.status, BoardingStatus.checkedIn);
    expect(undone.checkOutAt, isNull);

    final absent = fresh.applying(StudentAction.absent, at, note: 'Sick');
    expect(absent.shortNote, 'Sick');
    expect(absent.checkInAt, isNull);
  });

  test('StudentMark JSON matches the enrollment report contract', () {
    const checkIn = StudentMark(
      studentId: 10,
      action: StudentAction.checkIn,
      timestamp: '2026-12-04T07:12:10+06:00',
    );
    expect(checkIn.toJson(), {
      'student_id': 10,
      'action': 'check_in',
      'timestamp': '2026-12-04T07:12:10+06:00',
    });

    const absent = StudentMark(
      studentId: 11,
      action: StudentAction.absent,
      timestamp: '2026-12-04T07:13:00+06:00',
      shortNote: 'Not at the stop',
    );
    expect(absent.toJson(), {
      'student_id': 11,
      'action': 'absent',
      'timestamp': '2026-12-04T07:13:00+06:00',
      'short_note': 'Not at the stop',
    });
    expect(StudentAction.checkOut.apiValue, 'check_out');
  });

  test('TripEndResult lists unmarked students', () {
    final r = TripEndResult.fromJson({
      'trip_id': 756,
      'schedule_id': 7,
      'type': 'drop',
      'is_completed': 1,
      'ended_at': '2026-12-04 15:35:38',
      'unmarked_students': [
        {'student_id': 10, 'name': 'Sibling Student'},
      ],
    });
    expect(r.unmarkedStudents.single.name, 'Sibling Student');
    expect(r.type, TripType.drop);
  });
}
