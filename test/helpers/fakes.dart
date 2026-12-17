import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:school_driver/core/network/app_exception.dart';
import 'package:school_driver/core/network/result.dart';
import 'package:school_driver/core/services/location_source.dart';
import 'package:school_driver/data/models/driver_user.dart';
import 'package:school_driver/data/models/duty_schedule.dart';
import 'package:school_driver/data/models/location_point.dart';
import 'package:school_driver/data/models/route_student.dart';
import 'package:school_driver/data/models/school.dart';
import 'package:school_driver/data/models/trip_results.dart';
import 'package:school_driver/data/models/trip_session.dart';
import 'package:school_driver/data/models/trip_type.dart';
import 'package:school_driver/data/repositories/auth_repository.dart';
import 'package:school_driver/data/repositories/school_repository.dart';
import 'package:school_driver/data/repositories/student_repository.dart';
import 'package:school_driver/data/repositories/trip_repository.dart';

Position fakePosition({
  double lat = 23.7712,
  double lng = 90.364,
  DateTime? at,
  double speed = 5,
  double heading = 45,
  double accuracy = 6,
  bool isMocked = false,
}) => Position(
  latitude: lat,
  longitude: lng,
  timestamp: at ?? DateTime.now(),
  accuracy: accuracy,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: heading,
  headingAccuracy: 0,
  speed: speed,
  speedAccuracy: 0,
  isMocked: isMocked,
);

class FakeLocationSource implements LocationSource {
  final controller = StreamController<Position>.broadcast();
  Position? next;
  int watchCalls = 0;

  @override
  Stream<Position> watch(TrackingNotification notification) {
    watchCalls++;
    return controller.stream;
  }

  @override
  Future<Position?> current({Duration timeLimit = Duration.zero}) async => next;
}

class FakeTripRepository implements TripRepository {
  final List<List<LocationPoint>> sentBatches = [];
  final List<Result<void>> sendResults = [];
  Result<TripEndResult> endResult = const Success(
    TripEndResult(tripId: 1, type: TripType.pickup),
  );
  Result<TripSession?> activeResult = const Success(null);
  Result<TripSession>? startResult;
  int endCalls = 0;
  int startCalls = 0;

  @override
  Future<Result<void>> sendLocations(
    int tripId,
    List<LocationPoint> points,
  ) async {
    sentBatches.add(points);
    return sendResults.isEmpty ? const Success(null) : sendResults.removeAt(0);
  }

  @override
  Future<Result<TripEndResult>> endTrip({
    required int scheduleId,
    required TripType type,
  }) async {
    endCalls++;
    return endResult;
  }

  @override
  Future<Result<TripSession?>> getActiveTrip() async => activeResult;

  @override
  Future<Result<TripSession>> startTrip(
    DutySchedule schedule,
    TripType type,
  ) async {
    startCalls++;
    return startResult ??
        Success(TripSession(tripId: 99, scheduleId: schedule.id, type: type));
  }
}

class FakeStudentRepository implements StudentRepository {
  FakeStudentRepository(this.students);

  List<RouteStudent> students;
  final List<({int stopId, List<StudentMark> marks})> markCalls = [];
  Result<void> markResult = const Success(null);

  /// Per-stop result; overrides [markResult] when set.
  Result<void> Function(int stopId)? resultFor;
  Completer<void>? gate;

  @override
  Future<Result<List<RouteStudent>>> getRouteStudents({
    required int scheduleId,
    required TripType type,
    int? stoppageId,
    String? search,
  }) async => Success(students);

  @override
  Future<Result<void>> markStudents({
    required int scheduleId,
    required TripType type,
    required int stoppageId,
    required List<StudentMark> marks,
  }) async {
    markCalls.add((stopId: stoppageId, marks: marks));
    await gate?.future;
    return resultFor?.call(stoppageId) ?? markResult;
  }
}

class FakeAuthRepository implements AuthRepository {
  Result<DriverUser> loginResult = const Success(
    DriverUser(id: 1, name: 'Karim Driver'),
  );
  DriverUser? stored;
  int loginCalls = 0;
  int logoutCalls = 0;
  int clearCalls = 0;

  @override
  Future<void> clearSession() async => clearCalls++;

  @override
  Future<void> logout() async => logoutCalls++;

  @override
  Future<Result<DriverUser>> login({
    required String login,
    required String password,
    String? deviceToken,
  }) async {
    loginCalls++;
    return loginResult;
  }

  @override
  Future<DriverUser?> restoreSession() async => stored;

  @override
  Future<Result<void>> updateDeviceToken(String token) async =>
      const Success(null);
}

const networkFailure = Failure<void>(NetworkException());

class FakeSchoolRepository implements SchoolRepository {
  Result<List<Country>> countries = const Success([
    Country(id: 98, name: 'Iraq'),
    Country(id: 106, name: 'Jordan'),
  ]);
  Map<int, Result<List<City>>> cities = {
    98: const Success([
      City(id: 18, name: 'Baghdad'),
      City(id: 25, name: 'Erbil'),
    ]),
  };
  Map<int, Result<List<School>>> schools = {
    18: const Success([
      School(id: 135, name: 'Agora', baseUrl: 'https://agora.radarschool.com'),
    ]),
  };

  @override
  School? selected;

  @override
  Future<Result<List<Country>>> getCountries() async => countries;

  @override
  Future<Result<List<City>>> getCities(int countryId) async =>
      cities[countryId] ?? const Success([]);

  @override
  Future<Result<List<School>>> getSchools(int cityId) async =>
      schools[cityId] ?? const Success([]);

  @override
  Future<void> select(School school) async => selected = school;
}
