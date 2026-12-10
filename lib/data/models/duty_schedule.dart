import '../../core/utils/json_parsing.dart';
import 'trip_type.dart';
import 'vehicle.dart';
import 'vehicle_route.dart';

/// One item of `GET /api/driver/duty/schedules/today`.
class DutySchedule {
  const DutySchedule({
    required this.id,
    this.dayOfWeek,
    this.startTime,
    this.endTime,
    this.pickupStatus = TripStatus.pending,
    this.dropStatus = TripStatus.pending,
    this.totalStudents = 0,
    this.vehicle,
    this.route,
  });

  factory DutySchedule.fromJson(Json json) => DutySchedule(
    id: asInt(json['id']) ?? 0,
    dayOfWeek: asString(json['day_of_week']),
    startTime: asString(json['start_time']),
    endTime: asString(json['end_time']),
    pickupStatus: TripStatus.fromApi(asString(json['pickup_status'])),
    dropStatus: TripStatus.fromApi(asString(json['drop_status'])),
    totalStudents: asInt(json['total_students_count']) ?? 0,
    vehicle: Vehicle.maybeFromJson(json['vehicle']),
    route: VehicleRoute.maybeFromJson(json['vehicle_route']),
  );

  final int id;
  final String? dayOfWeek;
  final String? startTime;
  final String? endTime;
  final TripStatus pickupStatus;
  final TripStatus dropStatus;
  final int totalStudents;
  final Vehicle? vehicle;
  final VehicleRoute? route;

  TripStatus statusOf(TripType type) =>
      type == TripType.pickup ? pickupStatus : dropStatus;

  bool get hasRunningTrip =>
      pickupStatus == TripStatus.running || dropStatus == TripStatus.running;
}
