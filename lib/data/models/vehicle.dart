import '../../core/config/app_config.dart';
import '../../core/utils/json_parsing.dart';

class Vehicle {
  const Vehicle({
    required this.id,
    required this.name,
    this.nameplate,
    this.color,
    this.photo,
  });

  static Vehicle? maybeFromJson(Object? raw) {
    final json = asJson(raw);
    if (json == null || json.isEmpty) return null;
    return Vehicle(
      id: asInt(json['id']) ?? 0,
      name: asString(json['display_name']) ?? asString(json['name']) ?? '',
      nameplate: asString(json['nameplate']),
      color: asString(json['color']),
      // Schedules send a relative path: prefix it with the base URL.
      photo: AppConfig.resolveMediaUrl(
        asString(json['vehicle_photo']) ?? asString(json['photo']),
      ),
    );
  }

  final int id;
  final String name;
  final String? nameplate;
  final String? color;
  final String? photo;
}
