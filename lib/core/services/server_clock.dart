import 'package:flutter/foundation.dart';

/// Compares the phone clock with the server's (HTTP `Date` header).
///
/// The server only moves the bus for GPS points newer than the last one and
/// after the trip started, so a phone clock that is far off makes the bus
/// look frozen to guardians. The trip screen warns the driver when
/// [isDeviceClockWrong].
class ServerClock extends ChangeNotifier {
  ServerClock({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  /// Larger offsets are shown as a warning. `Date` has 1 s resolution and
  /// requests take time, so small offsets are normal.
  static const tolerance = Duration(minutes: 2);

  Duration? _offset;

  /// Phone time minus server time, from the latest response.
  Duration? get offset => _offset;

  bool get isDeviceClockWrong => _offset != null && _offset!.abs() > tolerance;

  /// Called by the API client with every response's `Date`.
  void record(DateTime serverUtc) {
    final offset = _clock().toUtc().difference(serverUtc);
    final wasWrong = isDeviceClockWrong;
    _offset = offset;
    if (wasWrong != isDeviceClockWrong) notifyListeners();
  }
}
