import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/app_config.dart';
import '../../core/network/app_exception.dart';
import '../../core/network/result.dart';
import '../../core/utils/polyline_codec.dart';

/// A road-following path through the route's stops.
class RoadRoute {
  const RoadRoute({required this.points, required this.snappedToRoads});

  final List<LatLng> points;

  /// `false` when Google could not be reached and the path is straight lines.
  final bool snappedToRoads;
}

abstract interface class DirectionsRepository {
  /// Road path visiting [stops] in order. Never fails: falls back to straight
  /// lines between stops when routing is unavailable.
  Future<RoadRoute> roadRoute(List<LatLng> stops);
}

/// Uses the Google **Routes API** (`computeRoutes`), falling back to the
/// legacy Directions API, then to straight lines.
///
/// Routes rarely change, so results are cached in memory and on disk:
/// one route costs one API call per device, not one per trip screen.
class GoogleDirectionsRepository implements DirectionsRepository {
  GoogleDirectionsRepository({Dio? dio, String? apiKey})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
            ),
          ),
      _apiKey = apiKey ?? AppConfig.mapsApiKey;

  final Dio _dio;
  final String _apiKey;
  final Map<String, List<LatLng>> _memory = {};

  /// Routes API allows 25 intermediate waypoints per request.
  static const _maxStopsPerRequest = 27;
  static const _cachePrefix = 'road_route_v1:';

  @override
  Future<RoadRoute> roadRoute(List<LatLng> stops) async {
    if (stops.length < 2) {
      return RoadRoute(points: stops, snappedToRoads: false);
    }
    final key = _cacheKey(stops);
    final cached = _memory[key] ?? await _readDisk(key);
    if (cached != null) {
      _memory[key] = cached;
      return RoadRoute(points: cached, snappedToRoads: true);
    }
    if (_apiKey.isEmpty) return RoadRoute(points: stops, snappedToRoads: false);

    final points = <LatLng>[];
    // Long routes: chain windows that share their end stop.
    for (var start = 0; start < stops.length - 1;) {
      final end = (start + _maxStopsPerRequest - 1).clamp(0, stops.length - 1);
      final window = stops.sublist(start, end + 1);
      final result = await _fetch(window);
      switch (result) {
        case Success(:final data):
          points.addAll(points.isEmpty ? data : data.skip(1));
        case Failure(:final error):
          debugPrint('Road route unavailable, using straight lines: $error');
          return RoadRoute(points: stops, snappedToRoads: false);
      }
      start = end;
    }
    _memory[key] = points;
    await _writeDisk(key, points);
    return RoadRoute(points: points, snappedToRoads: true);
  }

  Future<Result<List<LatLng>>> _fetch(List<LatLng> stops) async {
    final routes = await guard(() => _routesApi(stops));
    if (routes.isSuccess) return routes;
    return guard(() => _directionsApi(stops));
  }

  Future<List<LatLng>> _routesApi(List<LatLng> stops) async {
    Map<String, dynamic> waypoint(LatLng p) => {
      'location': {
        'latLng': {'latitude': p.latitude, 'longitude': p.longitude},
      },
    };
    final response = await _dio.post<Map<String, dynamic>>(
      'https://routes.googleapis.com/directions/v2:computeRoutes',
      options: Options(
        headers: {
          'X-Goog-Api-Key': _apiKey,
          'X-Goog-FieldMask': 'routes.polyline.encodedPolyline',
        },
      ),
      data: {
        'origin': waypoint(stops.first),
        'destination': waypoint(stops.last),
        if (stops.length > 2)
          'intermediates': [
            for (final p in stops.sublist(1, stops.length - 1)) waypoint(p),
          ],
        'travelMode': 'DRIVE',
        'polylineQuality': 'HIGH_QUALITY',
      },
    );
    final routes = response.data?['routes'];
    if (routes is! List || routes.isEmpty) {
      throw const ParseException('Routes API: no route');
    }
    final encoded =
        ((routes.first as Map)['polyline'] as Map?)?['encodedPolyline'];
    if (encoded is! String) throw const ParseException('Routes API: no line');
    return decodePolyline(encoded);
  }

  Future<List<LatLng>> _directionsApi(List<LatLng> stops) async {
    String fmt(LatLng p) => '${p.latitude},${p.longitude}';
    final response = await _dio.get<Map<String, dynamic>>(
      'https://maps.googleapis.com/maps/api/directions/json',
      queryParameters: {
        'origin': fmt(stops.first),
        'destination': fmt(stops.last),
        if (stops.length > 2)
          'waypoints': stops.sublist(1, stops.length - 1).map(fmt).join('|'),
        'mode': 'driving',
        'key': _apiKey,
      },
    );
    final data = response.data;
    final routes = data?['routes'];
    if (data?['status'] != 'OK' || routes is! List || routes.isEmpty) {
      throw ParseException('Directions API: ${data?['status']}');
    }
    final encoded =
        ((routes.first as Map)['overview_polyline'] as Map?)?['points'];
    if (encoded is! String) throw const ParseException('Directions: no line');
    return decodePolyline(encoded);
  }

  static String _cacheKey(List<LatLng> stops) =>
      '$_cachePrefix${stops.map((p) => '${p.latitude.toStringAsFixed(5)},${p.longitude.toStringAsFixed(5)}').join(';')}';

  Future<List<LatLng>?> _readDisk(String key) async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(key);
      if (raw == null) return null;
      final list = jsonDecode(raw) as List<dynamic>;
      return [
        for (final p in list.cast<List<dynamic>>())
          LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble()),
      ];
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeDisk(String key, List<LatLng> points) async {
    try {
      await (await SharedPreferences.getInstance()).setString(
        key,
        jsonEncode([
          for (final p in points) [p.latitude, p.longitude],
        ]),
      );
    } catch (_) {}
  }
}
