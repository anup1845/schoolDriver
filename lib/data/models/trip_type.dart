/// `pickup` = home → school, `drop` = school → home.
enum TripType {
  pickup('pickup'),
  drop('drop');

  const TripType(this.apiValue);

  final String apiValue;

  static TripType fromApi(String? value) =>
      value == 'drop' ? TripType.drop : TripType.pickup;
}

/// A schedule's per-trip status from `pickup_status` / `drop_status`.
enum TripStatus {
  pending,
  running,
  completed;

  static TripStatus fromApi(String? value) => switch (value) {
    'running' || 'in_transit' => TripStatus.running,
    'completed' => TripStatus.completed,
    _ => TripStatus.pending,
  };
}
