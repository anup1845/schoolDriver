import '../../core/utils/json_parsing.dart';

class Stoppage {
  const Stoppage({
    required this.id,
    required this.name,
    this.latitude,
    this.longitude,
    this.intervalTime,
    this.sequence = 0,
  });

  factory Stoppage.fromJson(Json json) => Stoppage(
    id: asInt(json['id']) ?? 0,
    name: asString(json['name']) ?? '',
    latitude: asDouble(json['latitude']),
    longitude: asDouble(json['longitude']),
    intervalTime: asInt(json['interval_time']),
    sequence: asInt(json['sequence']) ?? 0,
  );

  final int id;
  final String name;
  final double? latitude;
  final double? longitude;

  /// Minutes from the previous stop.
  final int? intervalTime;
  final int sequence;

  bool get hasCoordinates => latitude != null && longitude != null;
}

class VehicleRoute {
  const VehicleRoute({
    required this.id,
    this.startPoint,
    this.endPoint,
    this.stoppages = const [],
  });

  static VehicleRoute? maybeFromJson(Object? raw) {
    final json = asJson(raw);
    if (json == null || json.isEmpty) return null;
    // Stable sort: stops sharing a `sequence` keep the server's order.
    final parsed = asJsonList(json['stoppages'])
        .map(Stoppage.fromJson)
        .toList();
    final indexed = parsed.indexed.toList()
      ..sort((a, b) {
        final bySequence = a.$2.sequence.compareTo(b.$2.sequence);
        return bySequence != 0 ? bySequence : a.$1.compareTo(b.$1);
      });
    final stops = [for (final (_, stop) in indexed) stop];
    return VehicleRoute(
      id: asInt(json['id']) ?? 0,
      startPoint: asString(json['start_point']),
      endPoint: asString(json['end_point']),
      stoppages: stops,
    );
  }

  final int id;
  final String? startPoint;
  final String? endPoint;

  /// Sorted by `sequence` (pickup order).
  final List<Stoppage> stoppages;

  String get title => [startPoint, endPoint].whereType<String>().join(' → ');
}
