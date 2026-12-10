import '../../core/utils/json_parsing.dart';

/// One GPS sample for `POST /api/driver/trip/{id}/location`.
class LocationPoint {
  const LocationPoint({
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
    this.speedKmh,
    this.heading,
    this.accuracy,
  });

  factory LocationPoint.fromJson(Json json) => LocationPoint(
    latitude: asDouble(json['latitude']) ?? 0,
    longitude: asDouble(json['longitude']) ?? 0,
    recordedAt: asString(json['recorded_at']) ?? '',
    speedKmh: asDouble(json['speed']),
    heading: asString(json['heading']),
    accuracy: asDouble(json['accuracy']),
  );

  final double latitude;
  final double longitude;

  /// ISO 8601 with offset: when the phone took the point.
  final String recordedAt;
  final double? speedKmh;

  /// Degrees as text, e.g. `"45"`.
  final String? heading;

  /// Metres. Points above 200 m do not move the bus on the server.
  final double? accuracy;

  Json toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    if (speedKmh != null) 'speed': double.parse(speedKmh!.toStringAsFixed(1)),
    if (heading != null) 'heading': heading,
    if (accuracy != null)
      'accuracy': double.parse(accuracy!.toStringAsFixed(1)),
    'recorded_at': recordedAt,
  };
}
