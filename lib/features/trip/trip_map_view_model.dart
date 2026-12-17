import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/base/base_view_model.dart';
import '../../core/services/trip_tracking_service.dart';
import '../../data/models/vehicle_route.dart';
import '../../data/repositories/directions_repository.dart';

/// State behind the trip map: the road route through the stops, where the
/// bus is on it, which way it faces and how much of the route is driven.
///
/// **Road snapping.** GPS fixes in a city wander 10-30 m between buildings.
/// While a fix is within [snapMetres] of the road route, the bus is put
/// *on* the road (the nearest point of the route) and faces the road's
/// direction. [busAlong] then gives its distance along the route, so the
/// map can animate it along the road instead of cutting corners. Progress
/// only moves forward: jitter backwards is ignored, and a route that uses
/// the same street twice (out and back) is matched in driving order. Off
/// the route (a detour) the bus shows at its real GPS position.
class TripMapViewModel extends BaseViewModel {
  TripMapViewModel({
    required List<Stoppage> stops,
    required this._directions,
    required this._tracking,
  }) : stops = stops.where((s) => s.hasCoordinates).toList() {
    // Fixes only: GPS state and upload changes do not touch the map.
    _tracking.position.addListener(_onTracking);
    _onTracking();
  }

  final DirectionsRepository _directions;
  final TripTrackingService _tracking;

  /// Stops with coordinates, in trip order.
  final List<Stoppage> stops;

  RoadRoute? _route;

  /// Metres from the route start to each route point.
  List<double> _along = const [];

  LatLng? _bus;
  double? _busAlong;
  double _heading = 0;

  /// Furthest point of the route reached so far (metres), or null.
  double? _progress;

  /// The last raw GPS fix used, for drift and heading checks.
  LatLng? _lastFix;

  /// A fix this close to the road is drawn on it.
  static const snapMetres = 40.0;

  /// A fix this far behind the progress is GPS jitter, not reversing.
  static const _backwardMetres = 30.0;

  /// Matching looks this far ahead of the progress first.
  static const _lookAheadMetres = 3000.0;

  List<LatLng> get stopPoints => [
    for (final s in stops) LatLng(s.latitude!, s.longitude!),
  ];

  RoadRoute? get route => _route;
  bool get routeLoading => _route == null && stops.length > 1;

  /// Where to draw the bus: on the road when matched, else the GPS fix.
  LatLng? get bus => _bus;

  /// Metres along the route of [bus], or null when off the route.
  double? get busAlong => _busAlong;
  double get heading => _heading;

  bool get _snappable => (_route?.snappedToRoads ?? false) && _along.length > 1;

  /// Route already driven (start → bus). Empty when unknown.
  List<LatLng> get travelled {
    final r = _route, p = _progress;
    if (r == null || p == null || !_snappable) return const [];
    final end = _segmentAt(p);
    return [...r.points.take(end + 1), pointAt(p)];
  }

  /// Route still ahead (bus → end), or the whole route.
  List<LatLng> get remaining {
    final r = _route;
    if (r == null) return stopPoints;
    final p = _progress;
    if (p == null || !_snappable) return r.points;
    return [pointAt(p), ...r.points.skip(_segmentAt(p) + 1)];
  }

  /// Everything the camera should show at first.
  List<LatLng> get overviewPoints => [...(_route?.points ?? stopPoints), ?_bus];

  bool _routeRequested = false;

  /// Loads the road route once; later calls (e.g. from the full-screen map,
  /// which shares this view model) are no-ops.
  Future<void> loadRoute() async {
    if (stops.length < 2 || _routeRequested) return;
    _routeRequested = true;
    final route = await _directions.roadRoute(stopPoints);
    _route = route;
    _along = [0];
    for (var i = 1; i < route.points.length; i++) {
      _along.add(
        _along[i - 1] + metresBetween(route.points[i - 1], route.points[i]),
      );
    }
    final fix = _lastFix;
    if (fix != null) _place(fix, speed: 0, gpsHeading: -1);
    notify();
  }

  void _onTracking() {
    final p = _tracking.lastPosition;
    if (p == null) return;
    final fix = LatLng(p.latitude, p.longitude);
    final last = _lastFix;
    if (fix == last) return;
    // A parked bus still gets fixes that wander by about the GPS accuracy
    // (often 10-40 m between buildings). Ignore that drift so the bus does
    // not creep, spin and drag the camera around at a stop.
    if (last != null && p.speed < 1) {
      final drift = p.accuracy.isFinite && p.accuracy > 0
          ? p.accuracy.clamp(5.0, 30.0)
          : 5.0;
      if (metresBetween(last, fix) < drift) return;
    }
    if (_place(fix, speed: p.speed, gpsHeading: p.heading)) notify();
  }

  /// Puts the bus for a new [fix]. Returns whether anything visible changed.
  bool _place(LatLng fix, {required double speed, required double gpsHeading}) {
    final previousFix = _lastFix;
    _lastFix = fix;
    final before = (_bus, _heading);

    final match = _snappable ? _match(fix) : null;
    if (match != null) {
      // Never backwards: small reverse moves are GPS jitter.
      final along = math.max(match, _progress ?? match);
      _progress = along;
      _busAlong = along;
      _bus = pointAt(along);
      _heading = headingAt(along);
    } else {
      _busAlong = null;
      _bus = fix;
      if (speed > 1 && gpsHeading >= 0) {
        _heading = gpsHeading;
      } else if (previousFix != null && metresBetween(previousFix, fix) > 5) {
        _heading = _bearing(previousFix, fix);
      }
    }
    return before != (_bus, _heading);
  }

  /// Distance along the route of the point nearest to [fix], if the fix is
  /// within [snapMetres] of the road. Searches forward from the progress.
  double? _match(LatLng fix) {
    final p = _progress;
    if (p == null) return _nearest(fix, 0, _along.length - 1);
    final from = _segmentAt(math.max(0, p - _backwardMetres));
    final windowEnd = _segmentAt(p + _lookAheadMetres) + 1;
    return _nearest(fix, from, windowEnd) ??
        (windowEnd < _along.length - 1
            ? _nearest(fix, windowEnd, _along.length - 1)
            : null);
  }

  /// Nearest projection of [fix] onto segments [from, to), within
  /// [snapMetres].
  double? _nearest(LatLng fix, int from, int to) {
    final pts = _route!.points;
    double? best;
    var bestDistance = snapMetres;
    final k = math.cos(_rad(fix.latitude));
    for (var i = from; i < to && i < pts.length - 1; i++) {
      final a = pts[i], b = pts[i + 1];
      final dx = (b.longitude - a.longitude) * k, dy = b.latitude - a.latitude;
      final px = (fix.longitude - a.longitude) * k,
          py = fix.latitude - a.latitude;
      final len2 = dx * dx + dy * dy;
      final t = len2 == 0 ? 0.0 : ((px * dx + py * dy) / len2).clamp(0.0, 1.0);
      final on = LatLng(
        a.latitude + (b.latitude - a.latitude) * t,
        a.longitude + (b.longitude - a.longitude) * t,
      );
      final d = metresBetween(fix, on);
      if (d < bestDistance) {
        bestDistance = d;
        best = _along[i] + (_along[i + 1] - _along[i]) * t;
      }
    }
    return best;
  }

  /// Index of the route segment that contains [along] metres.
  int _segmentAt(double along) {
    var lo = 0, hi = _along.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (_along[mid] <= along) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo.clamp(0, math.max(0, _along.length - 2));
  }

  /// The point [along] metres from the start of the route.
  LatLng pointAt(double along) {
    final pts = _route!.points;
    if (pts.length == 1) return pts.first;
    final i = _segmentAt(along);
    final len = _along[i + 1] - _along[i];
    final t = len == 0 ? 0.0 : ((along - _along[i]) / len).clamp(0.0, 1.0);
    final a = pts[i], b = pts[i + 1];
    return LatLng(
      a.latitude + (b.latitude - a.latitude) * t,
      a.longitude + (b.longitude - a.longitude) * t,
    );
  }

  /// Direction of the road at [along], looking a few metres ahead so the
  /// bus starts turning as it enters a corner, not after it.
  double headingAt(double along) {
    final total = _along.isEmpty ? 0.0 : _along.last;
    final from = math.min(along, math.max(0.0, total - 12));
    final a = pointAt(from), b = pointAt(math.min(total, from + 12));
    return metresBetween(a, b) < .5 ? _heading : _bearing(a, b);
  }

  @visibleForTesting
  double? get progress => _progress;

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
    _tracking.position.removeListener(_onTracking);
    super.dispose();
  }
}
