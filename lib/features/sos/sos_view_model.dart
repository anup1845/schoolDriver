import '../../core/base/base_view_model.dart';
import '../../core/network/result.dart';
import '../../core/services/location_source.dart';
import '../../core/services/trip_tracking_service.dart';
import '../../data/models/trip_results.dart';
import '../../data/repositories/sos_repository.dart';

class SosViewModel extends BaseViewModel {
  SosViewModel(this._repository, this._tracking, this._location);

  final SosRepository _repository;
  final TripTrackingService _tracking;
  final LocationSource _location;

  SosResult? _result;
  SosResult? get result => _result;
  bool get isSent => _result != null;

  /// Sends the SOS with the best position we have. Re-sending within a
  /// minute is harmless: the server returns the same incident.
  Future<bool> send(String message) async {
    if (isBusy) return false;
    setError(null);
    setBusy(true);

    var position = _tracking.lastPosition;
    if (position == null ||
        DateTime.now().difference(position.timestamp).inMinutes >= 2) {
      position =
          await _location.current(timeLimit: const Duration(seconds: 5)) ??
          position;
    }

    final result = await _repository.sendSos(
      latitude: position?.latitude,
      longitude: position?.longitude,
      message: message,
    );
    setBusy(false);
    switch (result) {
      case Success(:final data):
        _result = data;
        notify();
        return true;
      case Failure(:final error):
        setError(error);
        return false;
    }
  }
}
