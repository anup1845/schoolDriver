import 'dart:async';

import '../../core/base/base_view_model.dart';
import '../../core/network/app_exception.dart';
import '../../core/network/result.dart';
import '../../core/services/location_source.dart';
import '../../core/services/trip_tracking_service.dart';
import '../../core/utils/date_time_utils.dart';
import '../../data/models/route_student.dart';
import '../../data/models/trip_results.dart';
import '../../data/models/trip_session.dart';
import '../../data/models/trip_type.dart';
import '../../data/models/vehicle_route.dart';
import '../../data/repositories/student_repository.dart';
import '../../data/repositories/trip_repository.dart';

/// Students of one stop, in trip order.
class StopGroup {
  const StopGroup({
    required this.stopId,
    required this.name,
    required this.position,
    required this.type,
    required this.students,
    this.stop,
  });

  final int stopId;
  final String name;

  /// 1-based position in the trip.
  final int position;
  final TripType type;
  final Stoppage? stop;
  final List<RouteStudent> students;

  /// "All: Check In": not marked yet and expected to ride.
  List<RouteStudent> get toCheckIn => students
      .where((s) => s.status == BoardingStatus.none && !s.notRiding)
      .toList(growable: false);

  /// "All: Check Out": currently on the bus.
  List<RouteStudent> get toCheckOut => students
      .where((s) => s.status == BoardingStatus.checkedIn)
      .toList(growable: false);

  List<RouteStudent> targetsFor(StudentAction action) => switch (action) {
    StudentAction.checkIn => toCheckIn,
    StudentAction.checkOut => toCheckOut,
    StudentAction.absent => const [],
  };

  /// Students the driver still has to deal with (not-riding ones excluded).
  int get pendingCount =>
      students.where((s) => s.isExpected && !s.isSettled(type)).length;

  bool get isDone => pendingCount == 0;
}

class TripViewModel extends BaseViewModel {
  TripViewModel({
    required this.session,
    required StudentRepository students,
    required this._trips,
    required this._tracking,
    DateTime Function()? clock,
  }) : _studentsRepo = students,
       _clock = clock ?? DateTime.now {
    _tracking.addListener(_onTrackingChanged);
  }

  final TripSession session;
  final StudentRepository _studentsRepo;
  final TripRepository _trips;
  final TripTrackingService _tracking;
  final DateTime Function() _clock;

  List<RouteStudent> _students = const [];
  bool _loaded = false;
  String _query = '';
  StudentFilter _filter = StudentFilter.all;
  final Set<int> _markingStudents = {};

  /// Students marked since the newest [load] started: its snapshot predates
  /// their mark, so the local state wins.
  final Set<int> _markedSinceLoad = {};
  int _loadGeneration = 0;
  final Map<int, StudentAction> _markingStops = {};
  StudentAction? _markingEveryone;
  bool _ending = false;
  bool _endedRemotely = false;

  TripType get type => session.type;
  bool get isInitialLoading => !_loaded && isBusy;
  bool get isLoaded => _loaded;
  bool get isEnding => _ending;
  String get query => _query;
  StudentFilter get filter => _filter;

  /// The server stopped the trip (e.g. ended from another device).
  bool get endedRemotely => _endedRemotely;

  bool isMarking(int studentId) => _markingStudents.contains(studentId);

  /// The bulk action running for a stop, if any.
  StudentAction? markingStop(int stopId) => _markingStops[stopId];

  /// The "at school" bulk action running, if any.
  StudentAction? get markingEveryone => _markingEveryone;

  Iterable<RouteStudent> get _expected => _students.where((s) => s.isExpected);

  int get totalCount => _expected.length;

  /// "X / Y marked": students the driver has nothing left to do for.
  int get markedCount => _expected.where((s) => s.isSettled(type)).length;
  int get unmarkedCount => totalCount - markedCount;
  double get progress => totalCount == 0 ? 0 : markedCount / totalCount;

  /// Students currently on the bus.
  int get onBusCount =>
      _students.where((s) => s.status == BoardingStatus.checkedIn).length;

  /// The school: the last stop in sequence (pickup ends there, drop starts
  /// there).
  Stoppage? get schoolStop {
    final stops = session.route?.stoppages;
    return stops == null || stops.isEmpty ? null : stops.last;
  }

  /// The bulk action done at school: pickup checks everyone out on arrival,
  /// drop checks everyone in before leaving.
  StudentAction get schoolAction =>
      type == TripType.pickup ? StudentAction.checkOut : StudentAction.checkIn;

  /// Students [schoolAction] applies to, across all stops.
  List<RouteStudent> get schoolTargets => switch (schoolAction) {
    StudentAction.checkIn =>
      _students
          .where((s) => s.status == BoardingStatus.none && !s.notRiding)
          .toList(),
    _ => _students.where((s) => s.status == BoardingStatus.checkedIn).toList(),
  };

  /// Stops in trip order (pickup: sequence, drop: reverse), each with its
  /// students, filtered by the search query. Students whose stop is not on
  /// the route come last, in API order.
  List<StopGroup> get groups {
    final q = _query.trim().toLowerCase();
    final visible = _students.where(
      (s) =>
          (q.isEmpty ||
              s.fullName.toLowerCase().contains(q) ||
              (s.rollNo?.toLowerCase().contains(q) ?? false)) &&
          switch (_filter) {
            StudentFilter.all => true,
            StudentFilter.waiting => s.isExpected && !s.isSettled(type),
            StudentFilter.done => s.isSettled(type),
          },
    );

    final byStop = <int, List<RouteStudent>>{};
    for (final s in visible) {
      (byStop[s.stoppageId ?? -1] ??= []).add(s);
    }

    final result = <StopGroup>[];
    var position = 0;
    for (final stop in session.orderedStops) {
      position++;
      final list = byStop.remove(stop.id);
      if (list == null || list.isEmpty) continue;
      result.add(
        StopGroup(
          stopId: stop.id,
          name: stop.name,
          position: position,
          type: type,
          stop: stop,
          students: list,
        ),
      );
    }
    for (final entry in byStop.entries) {
      position++;
      result.add(
        StopGroup(
          stopId: entry.key,
          name: entry.value.first.stoppageName ?? '—',
          position: position,
          type: type,
          students: entry.value,
        ),
      );
    }
    return result;
  }

  Future<void> load() async {
    final generation = ++_loadGeneration;
    _markedSinceLoad.clear();
    setBusy(true);
    final result = await _studentsRepo.getRouteStudents(
      scheduleId: session.scheduleId,
      type: type,
    );
    // A newer load (resume + Retry) supersedes this one.
    if (generation != _loadGeneration) return;
    setBusy(false);
    switch (result) {
      case Success(:final data):
        // A reload must not undo a mark that is still being sent, or one
        // that was sent after this snapshot was taken.
        final keep = {..._markingStudents, ..._markedSinceLoad};
        final inFlight = {
          for (final s in _students)
            if (keep.contains(s.studentId)) s.studentId: s,
        };
        _students = [for (final s in data) inFlight[s.studentId] ?? s];
        _loaded = true;
        setError(null);
      case Failure(:final error):
        setError(error);
    }
  }

  void search(String value) {
    _query = value;
    notify();
  }

  void setFilter(StudentFilter value) {
    if (_filter == value) return;
    _filter = value;
    notify();
  }

  /// Starts (or resumes) background GPS for this trip.
  Future<void> startTracking(TrackingNotification notification) =>
      _tracking.start(session, notification: notification);

  /// Checks one student in or out, or marks them absent. The change shows
  /// immediately and is rolled back if the server refuses it.
  /// Returns the error, if any.
  Future<AppException?> mark(
    RouteStudent student,
    StudentAction action, {
    String? note,
  }) async {
    if (_markingStudents.contains(student.studentId)) return null;
    return _submit([student], action, note: note);
  }

  /// "All: Check In" / "All: Check Out" for one stop: one request with every
  /// student of the stop the action applies to.
  Future<AppException?> markStop(StopGroup group, StudentAction action) async {
    if (_markingStops.containsKey(group.stopId)) return null;
    final targets = _idle(group.targetsFor(action));
    if (targets.isEmpty) return null;
    _markingStops[group.stopId] = action;
    try {
      return await _submit(targets, action);
    } finally {
      _markingStops.remove(group.stopId);
      notify();
    }
  }

  /// The "at school" action ([schoolAction]) for every student on the trip.
  /// Sends one request per stop.
  Future<AppException?> markEveryone() async {
    if (_markingEveryone != null) return null;
    final targets = _idle(schoolTargets);
    if (targets.isEmpty) return null;
    _markingEveryone = schoolAction;
    try {
      return await _submit(targets, schoolAction);
    } finally {
      _markingEveryone = null;
      notify();
    }
  }

  List<RouteStudent> _idle(List<RouteStudent> students) => students
      .where((s) => !_markingStudents.contains(s.studentId))
      .toList(growable: false);

  /// Sends [targets] grouped by their stop, one request per stop, in
  /// parallel. Stops the server refuses are rolled back.
  Future<AppException?> _submit(
    List<RouteStudent> targets,
    StudentAction action, {
    String? note,
  }) async {
    final now = _clock();
    final timestamp = DateTimeUtils.toIsoWithOffset(now);
    final byStop = <int, List<RouteStudent>>{};
    for (final s in targets) {
      final stopId = s.stoppageId ?? schoolStop?.id;
      if (stopId != null) (byStop[stopId] ??= []).add(s);
    }
    if (byStop.isEmpty) return null;

    final previous = {
      for (final list in byStop.values)
        for (final s in list) s.studentId: s,
    };
    _markingStudents.addAll(previous.keys);
    _replace(previous.keys.toSet(), (s) => s.applying(action, now, note: note));

    final results = await Future.wait([
      for (final MapEntry(key: stopId, value: list) in byStop.entries)
        _studentsRepo
            .markStudents(
              scheduleId: session.scheduleId,
              type: type,
              stoppageId: stopId,
              marks: [
                for (final s in list)
                  StudentMark(
                    studentId: s.studentId,
                    action: action,
                    timestamp: timestamp,
                    shortNote: action == StudentAction.absent ? note : null,
                  ),
              ],
            )
            .then((result) => (list, result)),
    ]);

    _markingStudents.removeAll(previous.keys);
    _markedSinceLoad.addAll(previous.keys);
    AppException? firstError;
    final failed = <int>{};
    for (final (list, result) in results) {
      if (result case Failure(:final error)) {
        firstError ??= error;
        failed.addAll(list.map((s) => s.studentId));
      }
    }
    if (failed.isNotEmpty) {
      _replace(failed, (s) => previous[s.studentId]!);
    } else {
      notify();
    }
    return firstError;
  }

  void _replace(Set<int> ids, RouteStudent Function(RouteStudent) update) {
    _students = [
      for (final s in _students) ids.contains(s.studentId) ? update(s) : s,
    ];
    notify();
  }

  /// Sends any queued GPS points, ends the trip, then stops GPS.
  Future<Result<TripEndResult>> endTrip() async {
    if (_ending) return const Failure(UnknownException('busy'));
    _ending = true;
    notify();
    await _tracking.flush();
    final result = await _trips.endTrip(
      scheduleId: session.scheduleId,
      type: type,
    );
    if (result.isSuccess) await _tracking.stop(clearQueue: true);
    _ending = false;
    notify();
    return result;
  }

  void _onTrackingChanged() {
    if (_tracking.state == TrackingState.endedByServer && !_endedRemotely) {
      _endedRemotely = true;
      notify();
    }
  }

  @override
  void dispose() {
    _tracking.removeListener(_onTrackingChanged);
    super.dispose();
  }
}

/// Quick filter above the student list.
enum StudentFilter { all, waiting, done }
