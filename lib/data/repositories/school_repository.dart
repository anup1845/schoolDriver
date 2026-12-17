import 'dart:convert';

import '../../core/config/app_config.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../core/network/app_exception.dart';
import '../../core/network/result.dart';
import '../../core/storage/app_preferences.dart';
import '../../core/utils/json_parsing.dart';
import '../models/school.dart';

/// The central directory (country → city → school) and the school chosen on
/// this phone. The chosen school's domain becomes [AppConfig.baseUrl].
abstract interface class SchoolRepository {
  Future<Result<List<Country>>> getCountries();
  Future<Result<List<City>>> getCities(int countryId);
  Future<Result<List<School>>> getSchools(int cityId);

  /// `null` until the driver has chosen one.
  School? get selected;

  /// Points the app at [school] and remembers it.
  Future<void> select(School school);
}

class SchoolRepositoryImpl implements SchoolRepository {
  /// [_directory] must be a client without a token: these calls go to the
  /// central server, never to the school's.
  SchoolRepositoryImpl(
    this._directory,
    this._prefs, {
    required this._onServerChanging,
  });

  final ApiClient _directory;
  final AppPreferences _prefs;

  /// Runs before the app moves to another server, to drop data that belongs
  /// to the old one.
  final Future<void> Function() _onServerChanging;

  @override
  Future<Result<List<Country>>> getCountries() => guard(() async {
    final envelope = await _directory.get(ApiEndpoints.saasCountries);
    return envelope.dataAsList.map(Country.tryParse).nonNulls.toList();
  });

  @override
  Future<Result<List<City>>> getCities(int countryId) => guard(() async {
    final envelope = await _directory.get(ApiEndpoints.saasCities(countryId));
    return envelope.dataAsList.map(City.tryParse).nonNulls.toList();
  });

  @override
  Future<Result<List<School>>> getSchools(int cityId) => guard(() async {
    try {
      final envelope = await _directory.get(ApiEndpoints.saasSchools(cityId));
      return envelope.dataAsList.map(School.tryParse).nonNulls.toList();
    } on BusinessException {
      // A city without schools answers HTTP 400:
      //   {"status":false,"message":"No School Found","data":[]}
      return const [];
    }
  });

  @override
  School? get selected {
    final raw = _prefs.schoolJson;
    if (raw == null) return null;
    try {
      return School.tryParse(jsonDecode(raw) as Json);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> select(School school) async {
    if (school.baseUrl != AppConfig.baseUrl) await _onServerChanging();
    AppConfig.setBaseUrl(school.baseUrl);
    // The server first: if the app dies in between, it only asks again.
    await _prefs.setServerUrl(school.baseUrl);
    await _prefs.setSchoolJson(jsonEncode(school.toJson()));
  }
}
