import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../core/network/result.dart';
import '../models/route_student.dart';
import '../models/trip_type.dart';

abstract interface class StudentRepository {
  Future<Result<List<RouteStudent>>> getRouteStudents({
    required int scheduleId,
    required TripType type,
    int? stoppageId,
    String? search,
  });

  /// Marks one or more students of a stop. Re-sending updates the record and
  /// only pushes the guardian when the status changes, so retries are safe.
  Future<Result<void>> markStudents({
    required int scheduleId,
    required TripType type,
    required int stoppageId,
    required List<StudentMark> marks,
  });
}

class StudentRepositoryImpl implements StudentRepository {
  StudentRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<Result<List<RouteStudent>>> getRouteStudents({
    required int scheduleId,
    required TripType type,
    int? stoppageId,
    String? search,
  }) => guard(() async {
    final envelope = await _api.get(
      ApiEndpoints.scheduleStudents(scheduleId),
      query: {
        'type': type.apiValue,
        'stoppage_id': stoppageId,
        'search': search,
      },
    );
    return envelope.dataAsList.map(RouteStudent.fromJson).toList();
  });

  @override
  Future<Result<void>> markStudents({
    required int scheduleId,
    required TripType type,
    required int stoppageId,
    required List<StudentMark> marks,
  }) => guard(() async {
    await _api.post(
      ApiEndpoints.enrollmentReports,
      body: {
        'driver_duty_schedule_id': scheduleId,
        'type': type.apiValue,
        'route_stoppage_id': stoppageId,
        'students': marks.map((m) => m.toJson()).toList(),
      },
    );
  });
}
