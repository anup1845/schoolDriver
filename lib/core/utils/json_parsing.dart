/// Lenient JSON readers. The backend sends ids and coordinates sometimes as
/// numbers and sometimes as strings (e.g. `"latitude": "23.77100700"`).
typedef Json = Map<String, dynamic>;

int? asInt(Object? v) => switch (v) {
  int() => v,
  num() => v.toInt(),
  String() => int.tryParse(v) ?? double.tryParse(v)?.toInt(),
  bool() => v ? 1 : 0,
  _ => null,
};

double? asDouble(Object? v) => switch (v) {
  num() => v.toDouble(),
  String() => double.tryParse(v),
  _ => null,
};

String? asString(Object? v) => switch (v) {
  null => null,
  String() => v,
  _ => v.toString(),
};

bool asBool(Object? v, {bool fallback = false}) => switch (v) {
  bool() => v,
  num() => v != 0,
  String() => v == '1' || v.toLowerCase() == 'true',
  _ => fallback,
};

Json? asJson(Object? v) => v is Map<String, dynamic> ? v : null;

List<Json> asJsonList(Object? v) =>
    v is List ? v.whereType<Map<String, dynamic>>().toList() : const [];

DateTime? asDateTime(Object? v) {
  final s = asString(v);
  if (s == null || s.isEmpty) return null;
  return DateTime.tryParse(s)?.toLocal();
}
