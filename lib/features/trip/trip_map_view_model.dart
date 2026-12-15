import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/base/base_view_model.dart';
import '../../core/services/trip_tracking_service.dart';
import '../../data/models/vehicle_route.dart';
import '../../data/repositories/directions_repository.dart';

/// State behind the trip map: the road route through the stops, the bus
/// target position/heading, and how much of the route is already driven.
class TripMapViewModel extends BaseViewModel {
  TripMapViewModel({
    required List<Stoppage> stops,
    required this._directions,
    required this._tracking,
  }) : stops = stops.where((s) => s.hasCoordinates).toList() {
    _tracking.addListener(_onTracking);
    _onTracking();
  }

  final DirectionsRepository _directions;
  final TripTrackingService _tracking;

  /// Stops with coordinates, in trip order.
  final List<Stoppage> stops;

  RoadRoute? _route;
  LatLng? _bus;
  double _heading = 0;
  int _progressIndex = -1;

  /// Bus is considered on the route within this distance of the line.
  static const _onRouteMeters = 150.0;

  List<LatLng> get stopPoints => [
    for (final s in stops) LatLng(s.latitude!, s.longitude!),
  ];

  RoadRoute? get route => _route;
  bool get routeLoading => _route == null && stops.length > 1;
  LatLng? get bus => _bus;
  double get heading => _heading;

  /// Route already driven (start → bus). Empty when unknown.
  List<LatLng> get travelled {
    final r = _route, b = _bus;
    if (r == null || b == null || _progressIndex < 0) return const [];
    return [...r.points.take(_progressIndex + 1), b];
  }

  /// Route still ahead (bus → end), or the whole route.
  List<LatLng> get remaining {
    final r = _route;
    if (r == null) return stopPoints;
    final b = _bus;
    if (b == null || _progressIndex < 0) return r.points;
    return [b, ...r.points.skip(_progressIndex + 1)];
  }

  /// Everything the camera should show at first.
  List<LatLng> get overviewPoints => [...(_route?.points ?? stopPoints), ?_bus];

  bool _routeRequested = false;

  /// Loads the road route once; later calls (e.g. from the full-screen map,
  /// which shares this view model) are no-ops.
  Future<void> loadRoute() async {
    if (stops.length < 2 || _routeRequested) return;
    _routeRequested = true;
    _route = await _directions.roadRoute(stopPoints);
    _updateProgress();
    notify();
  }

  void _onTracking() {
    final p = _tracking.lastPosition;
    if (p == null) return;
    final next = LatLng(p.latitude, p.longitude);
    if (next == _bus) return;
    // A parked bus still gets fixes that wander by about the GPS accuracy
    // (often 10-40 m indoors or between buildings). Ignore that drift so
    // the marker does not creep, spin and drag the camera around at a stop.
    if (_bus != null && p.speed < 1) {
      final drift = p.accuracy.isFinite && p.accuracy > 0
          ? p.accuracy.clamp(5.0, 30.0)
          : 5.0;
      if (metresBetween(_bus!, next) < drift) return;
    }
    // Heading is only meaningful while moving (> ~3.6 km/h).
    if (p.speed > 1 && p.heading >= 0) {
      _heading = p.heading;
    } else if (_bus != null) {
      final b = _bearing(_bus!, next);
      if (metresBetween(_bus!, next) > 5) _heading = b;
    }
    _bus = next;
    _updateProgress();
    notify();
  }

  /// How far ahead of the last match we look. Routes can use the same road
  /// twice (out and back), so progress only moves forward along the line.
  static const _searchWindow = 400;

  void _updateProgress() {
    final r = _route, b = _bus;
    if (r == null || b == null || !r.snappedToRoads || r.points.isEmpty) {
      _progressIndex = -1;
      return;
    }
    final from = _progressIndex < 0 ? 0 : _progressIndex;
    final to = _progressIndex < 0
        ? r.points.length
        : (from + _searchWindow).clamp(0, r.points.length);
    var best = -1;
    var bestDistance = double.infinity;
    for (var i = from; i < to; i++) {
      final d = metresBetween(r.points[i], b);
      if (d < bestDistance) {
        bestDistance = d;
        best = i;
      }
    }
    if (bestDistance <= _onRouteMeters) {
      _progressIndex = best;
    } else if (_progressIndex >= 0) {
      // Off the route (detour or GPS noise): keep the last progress.
    } else {
      _progressIndex = -1;
    }
  }

  @visibleForTesting
  int get progressIndex => _progressIndex;

  /// Approximate ground distance in metres (equirectangular; fine at city
  /// scale).
  static double metresBetween(LatLng a, LatLng b) {
    const r = 6371000.0;
    final dLat = _rad(b.latitude - a.latitude);
    final dLng =
        _rad(b.longitude - a.longitude) *
        math.cos(_rad((a.latitude + b.latitude) / 2));
    return r * math.sqrt(dLat * dLat + dLng * dLng);
  }

  static double _bearing(LatLng a, LatLng b) {
    final y =
        math.sin(_rad(b.longitude - a.longitude)) * math.cos(_rad(b.latitude));
    final x =
        math.cos(_rad(a.latitude)) * math.sin(_rad(b.latitude)) -
        math.sin(_rad(a.latitude)) *
            math.cos(_rad(b.latitude)) *
            math.cos(_rad(b.longitude - a.longitude));
    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }

  static double _rad(double deg) => deg * math.pi / 180;

  @override
  void dispose() {
    _tracking.removeListener(_onTracking);
    super.dispose();
  }
}
