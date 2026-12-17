/// Business rules agreed with the backend team. Do not change them casually.
abstract final class AppConstants {
  // ── GPS (backend guide, "smooth road-following movement", 2026-12-14) ──
  //
  // Guardians replay the bus about 15 s behind real time, interpolating
  // between the points we send. Dense points (2-3 s apart) are what keeps
  // their bus on the road at corners instead of cutting through blocks.

  /// A moving bus records a point at least this often.
  static const Duration gpsRecordInterval = Duration(seconds: 2);

  /// ...or as soon as it has moved this far (fast roads), but never more
  /// often than [gpsMinRecordGap].
  static const double gpsRecordDistanceMetres = 10;
  static const Duration gpsMinRecordGap = Duration(seconds: 1);

  /// Recorded points are uploaded together, once per interval.
  static const Duration gpsUploadInterval = Duration(seconds: 5);

  /// A standing bus sends one point per interval: enough to keep its
  /// signal "live" for guardians without repeating the same position.
  static const Duration gpsHeartbeatInterval = Duration(seconds: 10);

  /// Below this speed (m/s) the bus counts as standing and the GPS course
  /// is noise, so no heading is sent.
  static const double gpsStandingSpeed = 1;

  /// Movement under this, at standing speed, is GPS drift, not driving.
  static const double gpsStandingRadiusMetres = 10;

  /// Fixes less accurate than this are dropped on the phone (the server
  /// ignores > 200 m; 50 m keeps the guardians' line clean).
  static const double gpsMaxAccuracyMetres = 50;

  /// A cached fix older than this is refreshed with a one-shot GPS read
  /// before a heartbeat point is sent.
  static const Duration staleFixThreshold = Duration(seconds: 5);

  /// The server accepts 1 to 500 points per request.
  static const int maxLocationBatch = 500;

  /// Upper bound for the offline queue (about 11 hours at one point / 2 s).
  static const int maxQueuedLocations = 20000;

  /// SOS: hold-to-send confirmation length and message limit.
  static const Duration sosHoldDuration = Duration(seconds: 2);
  static const int sosMessageMaxLength = 200;

  static const int shortNoteMaxLength = 200;
}
