import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../core/network/result.dart';
import '../models/duty_schedule.dart';

abstract interface class ScheduleRepository {
  /// The driver's own schedules for today.
  Future<Result<List<DutySchedule>>> getTodaySchedules();
}

class ScheduleRepositoryImpl implements ScheduleRepository {
  ScheduleRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<Result<List<DutySchedule>>> getTodaySchedules() => guard(() async {
    final envelope = await _api.get(ApiEndpoints.todaySchedules);
    return envelope.dataAsList.map(DutySchedule.fromJson).toList();
  });
}
