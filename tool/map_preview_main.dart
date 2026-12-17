// Standalone visual preview of the trip map (real Google Maps + Routes API,
// simulated GPS, nothing sent to the school server):
//   flutter run -t tool/map_preview_main.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:school_driver/core/services/location_queue.dart';
import 'package:school_driver/core/services/location_source.dart';
import 'package:school_driver/core/services/trip_tracking_service.dart';
import 'package:school_driver/core/storage/app_preferences.dart';
import 'package:school_driver/core/theme/app_theme.dart';
import 'package:school_driver/data/models/trip_session.dart';
import 'package:school_driver/data/models/trip_type.dart';
import 'package:school_driver/data/models/vehicle_route.dart';
import 'package:school_driver/data/repositories/directions_repository.dart';
import 'package:school_driver/features/trip/trip_map_view_model.dart';
import 'package:school_driver/features/trip/widgets/trip_map_card.dart';
import 'package:school_driver/l10n/generated/app_localizations.dart';

import '../test/helpers/fakes.dart';

const stops = [
  Stoppage(
    id: 4,
    name: 'Mohakhali',
    latitude: 23.7777571,
    longitude: 90.4057408,
    sequence: 1,
  ),
  Stoppage(
    id: 5,
    name: 'Road Number 11',
    latitude: 23.7912211,
    longitude: 90.4017847,
    sequence: 2,
  ),
  Stoppage(
    id: 6,
    name: 'Gulshan 1',
    latitude: 23.7820624,
    longitude: 90.4160527,
    sequence: 3,
  ),
  Stoppage(
    id: 3,
    name: 'Bijoy Sarani',
    latitude: 23.7646248,
    longitude: 90.3865823,
    sequence: 4,
  ),
  Stoppage(
    id: 2,
    name: 'Agargaon',
    latitude: 23.7791954,
    longitude: 90.3736584,
    sequence: 5,
  ),
  Stoppage(
    id: 1,
    name: 'Shyamoli',
    latitude: 23.771007,
    longitude: 90.3639255,
    sequence: 6,
  ),
];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final source = FakeLocationSource();
  final tracking = TripTrackingService(
    repository: FakeTripRepository(),
    queue: LocationQueue(await AppPreferences.create()),
    source: source,
  );
  final vm = TripMapViewModel(
    stops: stops,
    directions: GoogleDirectionsRepository(),
    tracking: tracking,
  );
  await tracking.start(
    const TripSession(tripId: 1, scheduleId: 1, type: TripType.pickup),
    notification: const TrackingNotification(title: 't', text: 't'),
  );
  // Drive the bus along the road route once it has loaded: a fix every
  // 2 s at ~40 km/h, scattered by up to 15 m like city GPS.
  var along = 0.0;
  final noise = math.Random(7);
  Timer.periodic(const Duration(seconds: 2), (_) {
    if (vm.route == null) return;
    along += 22;
    final p = vm.pointAt(along);
    final dLat = (noise.nextDouble() - .5) * 30 / 111320;
    final dLng = (noise.nextDouble() - .5) * 30 / 102000;
    source.controller.add(
      fakePosition(
        lat: p.latitude + dLat,
        lng: p.longitude + dLng,
        speed: 11,
        accuracy: 12,
      ),
    );
  });

  runApp(
    MultiProvider(
      providers: [ChangeNotifierProvider.value(value: tracking)],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: ChangeNotifierProvider.value(
          value: vm,
          child: const TripMapPage(title: 'Gulshan → Shyamoli'),
        ),
      ),
    ),
  );
}
