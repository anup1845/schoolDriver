import '../../core/config/app_config.dart';
import '../../core/utils/json_parsing.dart';

/// A country where schools use the system.
class Country {
  const Country({required this.id, required this.name, this.flagUrl});

  final int id;
  final String name;
  final String? flagUrl;

  /// `null` when the entry has no id or name (it could not be chosen).
  static Country? tryParse(Json json) {
    final id = asInt(json['id']);
    final name = asString(json['name'])?.trim() ?? '';
    if (id == null || name.isEmpty) return null;
    return Country(id: id, name: name, flagUrl: asString(json['flag_icon']));
  }
}

class City {
  const City({required this.id, required this.name});

  final int id;
  final String name;

  static City? tryParse(Json json) {
    final id = asInt(json['id']);
    final name = asString(json['name'])?.trim() ?? '';
    if (id == null || name.isEmpty) return null;
    return City(id: id, name: name);
  }
}

/// A school and the server it runs on.
class School {
  const School({
    required this.id,
    required this.name,
    required this.baseUrl,
    this.logoUrl,
  });

  final int id;
  final String name;

  /// The school's own domain, without `/api` (see [AppConfig.baseUrl]).
  final String baseUrl;
  final String? logoUrl;

  /// `null` when the entry has no usable server address.
  static School? tryParse(Json json) {
    final id = asInt(json['id']);
    final name = asString(json['name'])?.trim() ?? '';
    final baseUrl = AppConfig.normalizeBaseUrl(asString(json['api_url']) ?? '');
    final host = Uri.tryParse(baseUrl)?.host ?? '';
    if (id == null || name.isEmpty || host.isEmpty) return null;
    return School(
      id: id,
      name: name,
      baseUrl: baseUrl,
      logoUrl: asString(json['logo']),
    );
  }

  /// Same keys as the API, so [tryParse] reads it back.
  Json toJson() => {
    'id': id,
    'name': name,
    'api_url': baseUrl,
    'logo': logoUrl,
  };
}
