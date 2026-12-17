// On-device check that trip GPS survives the background, a locked screen
// and swiping the app away from Recents. Uses the real GPS, tracking
// service and engine setup; uploads go to a logging fake (no server).
//   flutter build apk --debug -t tool/background_probe_main.dart
//   adb logcat -s flutter   (look for "PROBE")
import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:school_driver/core/network/result.dart';
import 'package:school_driver/core/services/location_queue.dart';
import 'package:school_driver/core/services/location_source.dart';
import 'package:school_driver/core/services/permission_service.dart';
import 'package:school_driver/core/services/tracking_keep_alive.dart';
import 'package:school_driver/core/services/tracking_resumer.dart';
import 'package:school_driver/core/services/trip_tracking_service.dart';
import 'package:school_driver/core/storage/app_preferences.dart';
import 'package:school_driver/data/models/duty_schedule.dart';
import 'package:school_driver/data/models/location_point.dart';
import 'package:school_driver/data/models/trip_results.dart';
import 'package:school_driver/data/models/trip_session.dart';
import 'package:school_driver/data/models/trip_type.dart';
import 'package:school_driver/data/repositories/trip_repository.dart';

const probeTrip = TripSession(
  tripId: 990001,
  scheduleId: 0,
  type: TripType.pickup,
);

class LoggingTrips implements TripRepository {
  int batches = 0, points = 0;

  @override
  Future<Result<void>> sendLocations(int tripId, List<LocationPoint> p) async {
    batches++;
    points += p.length;
    debugPrint(
      'PROBE upload #$batches: ${p.length} pts (total $points), '
      'last ${p.last.recordedAt} acc=${p.last.accuracy}',
    );
    return const Success(null);
  }

  @override
  Future<Result<TripSession?>> getActiveTrip() async =>
      const Success(probeTrip);

  @override
  Future<Result<TripSession>> startTrip(DutySchedule s, TripType t) =>
      throw UnimplementedError();

  @override
  Future<Result<TripEndResult>> endTrip({
    required int scheduleId,
    required TripType type,
  }) => throw UnimplementedError();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('PROBE main() started');
  Timer.periodic(const Duration(seconds: 15), (_) => debugPrint('PROBE alive'));
  final prefs = await AppPreferences.create();
  final trips = LoggingTrips();
  final keepAlive = PlatformKeepAlive();
  final tracking = TripTrackingService(
    repository: trips,
    queue: LocationQueue(prefs),
    source: GeolocatorLocationSource(),
    store: ActiveTripStore(prefs),
    keepAlive: keepAlive,
  );
  final resumer = TrackingResumer(
    tracking: tracking,
    trips: trips,
    permissions: PermissionService(),
    loadToken: () async => 'probe',
  );
  keepAlive.onResumeRequested = () async {
    debugPrint('PROBE native asked to resume');
    await resumer.resumeIfNeeded();
  };
  tracking.position.addListener(() {
    final p = tracking.lastPosition;
    if (p != null) {
      debugPrint(
        'PROBE fix acc=${p.accuracy.toStringAsFixed(0)} v=${p.speed.toStringAsFixed(1)}',
      );
    }
  });
  var permission = await Geolocator.checkPermission();
  debugPrint('PROBE permission $permission');
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  final saved = tracking.savedTrip;
  debugPrint(
    'PROBE saved trip: ${saved?.session.tripId} '
    'lifecycle=${WidgetsBinding.instance.lifecycleState}',
  );
  if (saved == null) {
    await tracking.start(
      probeTrip,
      notification: const TrackingNotification(
        title: 'GPS probe',
        text: 'Background test',
      ),
    );
    debugPrint('PROBE tracking started fresh');
  } else {
    await resumer.resumeIfNeeded();
    debugPrint('PROBE resumer done: tracking=${tracking.isTracking}');
  }
  runApp(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: ListenableBuilder(
            listenable: tracking,
            builder: (_, _) => Text(
              'PROBE ${tracking.state.name}\nuploads ${trips.batches} / points ${trips.points}',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    ),
  );
}
