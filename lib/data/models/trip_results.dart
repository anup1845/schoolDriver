import '../../core/utils/json_parsing.dart';
import 'trip_type.dart';

/// `POST /api/driver/trip/end` result.
class TripEndResult {
  const TripEndResult({
    required this.tripId,
    required this.type,
    this.endedAt,
    this.unmarkedStudents = const [],
  });

  factory TripEndResult.fromJson(Json json) => TripEndResult(
    tripId: asInt(json['trip_id']) ?? 0,
    type: TripType.fromApi(asString(json['type'])),
    endedAt: asDateTime(json['ended_at']),
    unmarkedStudents: asJsonList(json['unmarked_students'])
        .map(
          (s) => UnmarkedStudent(
            studentId: asInt(s['student_id']) ?? 0,
            name: asString(s['name']) ?? '',
          ),
        )
        .toList(),
  );

  final int tripId;
  final TripType type;
  final DateTime? endedAt;
  final List<UnmarkedStudent> unmarkedStudents;
}

class UnmarkedStudent {
  const UnmarkedStudent({required this.studentId, required this.name});

  final int studentId;
  final String name;
}

/// `POST /api/driver/sos` result. Re-sending within a minute returns the same
/// [incidentId] without a second alert.
class SosResult {
  const SosResult({required this.incidentId, this.sentAt});

  factory SosResult.fromJson(Json json) => SosResult(
    incidentId: asInt(json['incident_id']) ?? 0,
    sentAt: asDateTime(json['sent_at']),
  );

  final int incidentId;
  final DateTime? sentAt;
}
