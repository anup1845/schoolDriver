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
    // Older builds queued it as text ("45"): still readable.
    heading: asDouble(json['heading']),
    accuracy: asDouble(json['accuracy']),
  );

  final double latitude;
  final double longitude;

  /// ISO 8601 with offset: when the GPS fix was taken (not the upload time).
  final String recordedAt;
  final double? speedKmh;

  /// GPS course in degrees, 0 to 360. `null` when standing (the course is
  /// random then).
  final double? heading;

  /// Metres. Points above 200 m do not move the bus on the server.
  final double? accuracy;

  Json toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    // Unknown values are left out, which the server reads as null.
    if (speedKmh != null) 'speed': _round1(speedKmh!),
    if (heading != null) 'heading': _round1(heading!),
    if (accuracy != null) 'accuracy': _round1(accuracy!),
    'recorded_at': recordedAt,
  };

  static double _round1(double v) => (v * 10).roundToDouble() / 10;
}
