import '../../core/config/app_config.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/json_parsing.dart';
import 'trip_type.dart';

/// A student's state on one trip, from the `status` field of
/// `GET /api/driver/duty/schedules/{id}/students`.
enum BoardingStatus {
  /// Not marked yet (`status: null`).
  none,

  /// On the bus (`checked_in`).
  checkedIn,

  /// Got off the bus (`checked_out`).
  checkedOut,

  /// Did not come (`absent`).
  absent;

  /// Reads `status`, falling back to the older `is_present` field
  /// (`null` not marked, `1` checked in or out, `0` absent).
  static BoardingStatus fromJson(Json json) {
    switch (asString(json['status'])) {
      case 'checked_in':
        return BoardingStatus.checkedIn;
      case 'checked_out':
        return BoardingStatus.checkedOut;
      case 'absent':
        return BoardingStatus.absent;
    }
    if (json['status'] != null) return BoardingStatus.none;
    return switch (asInt(json['is_present'])) {
      1 =>
        asString(json['check_out_time']) != null
            ? BoardingStatus.checkedOut
            : BoardingStatus.checkedIn,
      0 => BoardingStatus.absent,
      _ => BoardingStatus.none,
    };
  }

  bool get isMarked => this != BoardingStatus.none;

  /// The status this [action] leads to.
  static BoardingStatus after(StudentAction action) => switch (action) {
    StudentAction.checkIn => BoardingStatus.checkedIn,
    StudentAction.checkOut => BoardingStatus.checkedOut,
    StudentAction.absent => BoardingStatus.absent,
  };
}

/// The `action` of `POST /api/driver/enrollment/reports`.
enum StudentAction {
  checkIn('check_in'),
  checkOut('check_out'),
  absent('absent');

  const StudentAction(this.apiValue);

  final String apiValue;
}

/// One item of `GET /api/driver/duty/schedules/{id}/students`.
class RouteStudent {
  const RouteStudent({
    required this.studentId,
    required this.fullName,
    this.enrollmentId,
    this.rollNo,
    this.photo,
    this.className,
    this.section,
    this.stoppageId,
    this.stoppageName,
    this.status = BoardingStatus.none,
    this.checkInAt,
    this.checkOutAt,
    this.notRiding = false,
    this.guardianNote,
    this.shortNote,
    this.markedAt,
    this.guardianName,
    this.guardianPhone,
  });

  factory RouteStudent.fromJson(Json json) => RouteStudent(
    enrollmentId: asInt(json['enrollment_id']),
    studentId: asInt(json['student_id']) ?? 0,
    fullName: asString(json['full_name']) ?? asString(json['name']) ?? '',
    rollNo: asString(json['roll_no']),
    photo: AppConfig.resolveMediaUrl(asString(json['photo'])),
    className: asString(json['class']),
    section: asString(json['section']),
    stoppageId: asInt(json['stoppage_id']),
    stoppageName: asString(json['stoppage_name']),
    status: BoardingStatus.fromJson(json),
    checkInAt: DateTimeUtils.parseClockTime(asString(json['check_in_time'])),
    checkOutAt: DateTimeUtils.parseClockTime(asString(json['check_out_time'])),
    notRiding: asBool(json['not_riding']),
    guardianNote: asString(json['guardian_note']),
    shortNote: asString(json['short_note']),
    markedAt: asDateTime(json['marked_at']),
    guardianName: asString(json['guardian_name']),
    guardianPhone: asString(json['guardian_phone']),
  );

  final int studentId;
  final String fullName;
  final int? enrollmentId;
  final String? rollNo;
  final String? photo;
  final String? className;
  final String? section;
  final int? stoppageId;
  final String? stoppageName;
  final BoardingStatus status;

  /// Today's check-in / check-out time (server sends `"07:12 AM"`).
  final DateTime? checkInAt;
  final DateTime? checkOutAt;

  /// The guardian said the child will not ride this trip.
  final bool notRiding;
  final String? guardianNote;
  final String? shortNote;
  final DateTime? markedAt;
  final String? guardianName;
  final String? guardianPhone;

  /// The driver has nothing left to do for this student on a [type] trip.
  ///
  /// Matches the server's `unmarked_students` on trip end: on a pickup a
  /// student still on the bus is checked out automatically at school; on a
  /// drop they must be checked out at their stop.
  bool isSettled(TripType type) => switch (status) {
    BoardingStatus.none => false,
    BoardingStatus.checkedIn => type == TripType.pickup,
    BoardingStatus.checkedOut || BoardingStatus.absent => true,
  };

  /// Expected on the bus: not-riding students count only once marked.
  bool get isExpected => !notRiding || status.isMarked;

  String get classLabel => [
    className,
    section,
  ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  /// The local copy after [action] was sent at [at] (optimistic update).
  /// Mirrors the server: `check_out` without a check-in counts as both, and
  /// `check_in` after a check-out undoes the check-out.
  RouteStudent applying(StudentAction action, DateTime at, {String? note}) {
    final status = BoardingStatus.after(action);
    return RouteStudent(
      studentId: studentId,
      fullName: fullName,
      enrollmentId: enrollmentId,
      rollNo: rollNo,
      photo: photo,
      className: className,
      section: section,
      stoppageId: stoppageId,
      stoppageName: stoppageName,
      status: status,
      checkInAt: switch (action) {
        StudentAction.checkIn => at,
        StudentAction.checkOut => checkInAt ?? at,
        StudentAction.absent => null,
      },
      checkOutAt: action == StudentAction.checkOut ? at : null,
      notRiding: notRiding,
      guardianNote: guardianNote,
      shortNote: action == StudentAction.absent ? note : null,
      markedAt: at,
      guardianName: guardianName,
      guardianPhone: guardianPhone,
    );
  }
}

/// One student entry of `POST /api/driver/enrollment/reports`.
class StudentMark {
  const StudentMark({
    required this.studentId,
    required this.action,
    required this.timestamp,
    this.shortNote,
  });

  final int studentId;
  final StudentAction action;

  /// ISO 8601 with offset: when the driver tapped.
  final String timestamp;
  final String? shortNote;

  Json toJson() => {
    'student_id': studentId,
    'action': action.apiValue,
    'timestamp': timestamp,
    if (shortNote != null && shortNote!.isNotEmpty) 'short_note': shortNote,
  };
}
