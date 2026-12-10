import '../../core/utils/json_parsing.dart';
import 'duty_schedule.dart';
import 'trip_type.dart';
import 'vehicle.dart';
import 'vehicle_route.dart';

/// A running trip: what the trip screen and the GPS service need.
class TripSession {
  const TripSession({
    required this.tripId,
    required this.scheduleId,
    required this.type,
    this.startedAt,
    this.vehicle,
    this.route,
    this.totalStudents,
    this.startTime,
  });

  /// From `GET /api/driver/trip/active` (`data` is the trip row).
  factory TripSession.fromActiveJson(Json json) {
    final schedule = asJson(json['duty_schedule']) ?? const <String, dynamic>{};
    return TripSession(
      tripId: asInt(json['id']) ?? 0,
      scheduleId: asInt(json['duty_schedule_id']) ?? asInt(schedule['id']) ?? 0,
      type: TripType.fromApi(asString(json['type'])),
      startedAt: asDateTime(json['started_at']),
      vehicle: Vehicle.maybeFromJson(schedule['vehicle']),
      route: VehicleRoute.maybeFromJson(schedule['vehicle_route']),
      totalStudents: asInt(schedule['total_students_count']),
      startTime: asString(schedule['start_time']),
    );
  }

  /// From `POST /api/driver/trip/start`. The started-from [schedule] fills any
  /// field the response leaves out.
  factory TripSession.fromStartJson(Json json, {DutySchedule? schedule}) {
    final route = VehicleRoute.maybeFromJson(json['route']);
    return TripSession(
      tripId: asInt(json['trip_id']) ?? 0,
      scheduleId: asInt(json['schedule_id']) ?? schedule?.id ?? 0,
      type: TripType.fromApi(asString(json['type'])),
      startedAt: asDateTime(json['started_at']) ?? DateTime.now(),
      vehicle: Vehicle.maybeFromJson(json['vehicle']) ?? schedule?.vehicle,
      route: (route != null && route.stoppages.isNotEmpty)
          ? route
          : (schedule?.route ?? route),
      totalStudents: schedule?.totalStudents,
      startTime: schedule?.startTime,
    );
  }

  /// Fills what the trip response left out from the trip's own [schedule].
  TripSession withSchedule(DutySchedule schedule) {
    final hasStops = route?.stoppages.isNotEmpty ?? false;
    return TripSession(
      tripId: tripId,
      scheduleId: scheduleId,
      type: type,
      startedAt: startedAt,
      vehicle: vehicle ?? schedule.vehicle,
      route: hasStops ? route : (schedule.route ?? route),
      totalStudents: totalStudents ?? schedule.totalStudents,
      startTime: startTime ?? schedule.startTime,
    );
  }

  final int tripId;
  final int scheduleId;
  final TripType type;
  final DateTime? startedAt;
  final Vehicle? vehicle;
  final VehicleRoute? route;
  final int? totalStudents;
  final String? startTime;

  /// Stops in trip order: sequence order for pickup, reverse for drop.
  List<Stoppage> get orderedStops {
    final stops = route?.stoppages ?? const <Stoppage>[];
    return type == TripType.pickup ? stops : stops.reversed.toList();
  }
}
