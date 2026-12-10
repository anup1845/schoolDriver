import '../../core/config/app_config.dart';
import '../../core/utils/json_parsing.dart';

/// The signed-in driver (from `data.user` of `POST /api/login`).
class DriverUser {
  const DriverUser({
    required this.id,
    required this.name,
    this.email,
    this.phone,
    this.photo,
    this.role,
  });

  factory DriverUser.fromJson(Json json) => DriverUser(
    id: asInt(json['id']) ?? 0,
    name:
        asString(json['name']) ??
        asString(json['full_name']) ??
        asString(json['username']) ??
        '',
    email: asString(json['email']),
    phone: asString(json['phone']),
    photo: AppConfig.resolveMediaUrl(
      asString(json['avatar']) ??
          asString(json['photo']) ??
          asString(json['image']),
    ),
    role: asString(json['role']) ?? asString(json['user_type']),
  );

  final int id;
  final String name;
  final String? email;
  final String? phone;
  final String? photo;
  final String? role;

  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  Json toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'photo': photo,
    'role': role,
  };
}
