import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../core/network/result.dart';
import '../models/trip_results.dart';

abstract interface class SosRepository {
  Future<Result<SosResult>> sendSos({
    double? latitude,
    double? longitude,
    String? message,
  });
}

class SosRepositoryImpl implements SosRepository {
  SosRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<Result<SosResult>> sendSos({
    double? latitude,
    double? longitude,
    String? message,
  }) => guard(() async {
    final envelope = await _api.post(
      ApiEndpoints.sos,
      body: {
        'latitude': ?latitude,
        'longitude': ?longitude,
        if (message != null && message.trim().isNotEmpty)
          'message': message.trim(),
      },
    );
    return SosResult.fromJson(envelope.dataAsMap);
  });
}
