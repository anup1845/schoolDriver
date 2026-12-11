import '../../core/base/base_view_model.dart';
import '../../core/network/app_exception.dart';
import '../../core/network/result.dart';
import '../../core/services/session_manager.dart';
import '../../data/models/driver_user.dart';
import '../../data/models/duty_schedule.dart';
import '../../data/models/trip_session.dart';
import '../../data/models/trip_type.dart';
import '../../data/repositories/schedule_repository.dart';
import '../../data/repositories/trip_repository.dart';

/// What the trip button on a schedule card should do.
enum TripAction { start, resume, completed, unavailable }

enum DayPart { morning, afternoon, evening }

class TodaySchedulesViewModel extends BaseViewModel {
  TodaySchedulesViewModel(
    this._schedules,
    this._trips,
    this._session, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ScheduleRepository _schedules;
  final TripRepository _trips;
  final SessionManager _session;
  final DateTime Function() _clock;

  List<DutySchedule> _items = const [];
  TripSession? _activeTrip;
  bool _loaded = false;
  String? _startingKey;

  List<DutySchedule> get schedules => _items;
  TripSession? get activeTrip => _activeTrip;
  DriverUser? get user => _session.user;
  bool get isInitialLoading => !_loaded && isBusy;
  bool get isEmpty => _loaded && _items.isEmpty;

  DayPart get dayPart {
    final h = _clock().hour;
    if (h < 12) return DayPart.morning;
    if (h < 17) return DayPart.afternoon;
    return DayPart.evening;
  }

  DateTime get today => _clock();

  bool isStarting(DutySchedule s, TripType t) => _startingKey == _key(s.id, t);

  /// Pickup + drop of every run today.
  int get tripsTotal => _items.length * TripType.values.length;

  int get tripsDone => _items.fold(
    0,
    (n, s) =>
        n +
        TripType.values
            .where((t) => s.statusOf(t) == TripStatus.completed)
            .length,
  );

  /// The first trip that can be started now, in time order (pickup first).
  ({DutySchedule schedule, TripType type})? get nextTrip {
    for (final schedule in _items) {
      for (final type in TripType.values) {
        if (actionFor(schedule, type) == TripAction.start) {
          return (schedule: schedule, type: type);
        }
      }
    }
    return null;
  }

  /// Some trip cannot start because another one is running.
  bool get hasBlockedTrips => _items.any(
    (s) =>
        TripType.values.any((t) => actionFor(s, t) == TripAction.unavailable),
  );

  Future<void> load() async {
    setBusy(true);
    // Both calls run in parallel.
    final (schedulesResult, activeResult) = await (
      _schedules.getTodaySchedules(),
      _trips.getActiveTrip(),
    ).wait;
    setBusy(false);

    switch (schedulesResult) {
      case Success(:final data):
        _items = sortedByStartTime(data);
        _loaded = true;
        setError(null);
      case Failure(:final error):
        // Keep the last data on screen; only show a full error when empty.
        setError(error);
    }
    if (activeResult case Success(:final data)) {
      _activeTrip = data == null ? null : _withSchedule(data);
    }
    notify();
  }

  /// A driver may have several runs a day: show them in time order.
  /// Equal or missing times keep the server's order.
  static List<DutySchedule> sortedByStartTime(List<DutySchedule> items) {
    int minutes(DutySchedule s) {
      final parts = (s.startTime ?? '').split(':');
      final h = int.tryParse(parts.first);
      final m = parts.length > 1 ? int.tryParse(parts[1]) : 0;
      return h == null || m == null ? 24 * 60 : h * 60 + m;
    }

    final indexed = items.indexed.toList()
      ..sort((a, b) {
        final byTime = minutes(a.$2).compareTo(minutes(b.$2));
        return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
      });
    return [for (final (_, s) in indexed) s];
  }

  /// The running trip's bus and stops come from its own schedule card.
  TripSession _withSchedule(TripSession trip) {
    for (final schedule in _items) {
      if (schedule.id == trip.scheduleId) return trip.withSchedule(schedule);
    }
    return trip;
  }

  /// The schedule whose trip is running, if it is in today's list.
  DutySchedule? get activeSchedule {
    final active = _activeTrip;
    if (active == null) return null;
    for (final s in _items) {
      if (s.id == active.scheduleId) return s;
    }
    return null;
  }

  TripAction actionFor(DutySchedule schedule, TripType type) {
    final active = _activeTrip;
    if (active != null &&
        active.scheduleId == schedule.id &&
        active.type == type) {
      return TripAction.resume;
    }
    return switch (schedule.statusOf(type)) {
      TripStatus.completed => TripAction.completed,
      TripStatus.running => TripAction.resume,
      // Only one bus can be driven at a time.
      TripStatus.pending when active != null => TripAction.unavailable,
      TripStatus.pending => TripAction.start,
    };
  }

  /// Starts the trip, or resumes it (the server returns the same trip id for
  /// a running trip, so this is safe to call for "Continue" too).
  /// Returns `null` when a start is already in flight (double tap).
  Future<Result<TripSession>?> openTrip(
    DutySchedule schedule,
    TripType type,
  ) async {
    final active = _activeTrip;
    if (active != null &&
        active.scheduleId == schedule.id &&
        active.type == type) {
      return Success(active);
    }
    if (_startingKey != null) return null;
    _startingKey = _key(schedule.id, type);
    notify();
    final result = await _trips.startTrip(schedule, type);
    _startingKey = null;
    switch (result) {
      case Success(:final data):
        _activeTrip = data;
        notify();
      case Failure(error: BusinessException()):
        // e.g. "End the running trip first: …" or "already ended": the
        // statuses on screen are stale. Reload so the view can open the
        // trip that is really running.
        await load();
      case Failure():
        notify();
    }
    return result;
  }

  static String _key(int id, TripType t) => '$id-${t.apiValue}';
}
