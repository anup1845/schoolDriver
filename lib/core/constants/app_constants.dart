/// Business rules agreed with the backend team. Do not change them casually.
abstract final class AppConstants {
  /// The driver app sends one GPS point every 10 seconds while a trip runs.
  static const Duration gpsSendInterval = Duration(seconds: 10);

  /// A cached fix older than this is refreshed with a one-shot GPS read.
  static const Duration staleFixThreshold = Duration(seconds: 15);

  /// The server accepts 1 to 500 points per request.
  static const int maxLocationBatch = 500;

  /// Upper bound for the offline queue (about 55 hours at one point / 10 s).
  static const int maxQueuedLocations = 20000;

  /// SOS: hold-to-send confirmation length and message limit.
  static const Duration sosHoldDuration = Duration(seconds: 2);
  static const int sosMessageMaxLength = 200;

  static const int shortNoteMaxLength = 200;
}
