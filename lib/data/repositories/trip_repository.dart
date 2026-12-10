import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../core/network/result.dart';
import '../models/duty_schedule.dart';
import '../models/location_point.dart';
import '../models/trip_results.dart';
import '../models/trip_session.dart';
import '../models/trip_type.dart';

abstract interface class TripRepository {
  /// The driver's running trip, or `null`.
  Future<Result<TripSession?>> getActiveTrip();

  /// Safe to retry: the same running trip returns the same `trip_id`.
  Future<Result<TripSession>> startTrip(DutySchedule schedule, TripType type);

  /// Never blocked by the server; may report unmarked students.
  Future<Result<TripEndResult>> endTrip({
    required int scheduleId,
    required TripType type,
  });

  /// Sends 1–500 points, oldest first.
  Future<Result<void>> sendLocations(int tripId, List<LocationPoint> points);
}

class TripRepositoryImpl implements TripRepository {
  TripRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<Result<TripSession?>> getActiveTrip() => guard(() async {
    final envelope = await _api.get(ApiEndpoints.activeTrip);
    final data = envelope.dataAsMapOrNull;
    if (data == null || data.isEmpty) return null;
    return TripSession.fromActiveJson(data);
  });

  @override
  Future<Result<TripSession>> startTrip(DutySchedule schedule, TripType type) =>
      guard(() async {
        final envelope = await _api.post(
          ApiEndpoints.startTrip,
          body: {'schedule_id': schedule.id, 'type': type.apiValue},
        );
        return TripSession.fromStartJson(
          envelope.dataAsMap,
          schedule: schedule,
        );
      });

  @override
  Future<Result<TripEndResult>> endTrip({
    required int scheduleId,
    required TripType type,
  }) => guard(() async {
    final envelope = await _api.post(
      ApiEndpoints.endTrip,
      body: {'schedule_id': scheduleId, 'type': type.apiValue},
    );
    return TripEndResult.fromJson(envelope.dataAsMap);
  });

  @override
  Future<Result<void>> sendLocations(int tripId, List<LocationPoint> points) =>
      guard(() async {
        await _api.post(
          ApiEndpoints.tripLocation(tripId),
          body: {'locations': points.map((p) => p.toJson()).toList()},
        );
      });
}
