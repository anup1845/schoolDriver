import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_driver/core/config/app_config.dart';
import 'package:school_driver/core/network/api_client.dart';
import 'package:school_driver/core/network/app_exception.dart';
import 'package:school_driver/core/storage/app_preferences.dart';
import 'package:school_driver/data/models/school.dart';
import 'package:school_driver/data/repositories/school_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Answers every request with one canned response and records the request.
class _Adapter implements HttpClientAdapter {
  int status = 200;
  Object body = const <String, Object>{};
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _Adapter server;
  late AppPreferences prefs;
  late SchoolRepositoryImpl repo;
  late int serverChanges;
  final originalUrl = AppConfig.baseUrl;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await AppPreferences.create();
    server = _Adapter();
    serverChanges = 0;
    repo = SchoolRepositoryImpl(
      ApiClient(
        tokenProvider: () => null,
        onUnauthorized: () {},
        dio: Dio()..httpClientAdapter = server,
      ),
      prefs,
      onServerChanging: () async => serverChanges++,
    );
  });
  tearDown(() => AppConfig.setBaseUrl(originalUrl));

  // The bodies below are what radarschool.com actually returns.
  test('asks the central server, whatever the base URL is', () async {
    AppConfig.setBaseUrl('https://other-school.com');
    server.body = {
      'status': true,
      'message': 'Country List',
      'data': [
        {
          'id': 98,
          'name': 'Iraq',
          'flag_icon': 'https://flagcdn.com/w40/iq.png',
        },
      ],
    };
    final countries = (await repo.getCountries()).dataOrNull!;
    expect(countries.single.name, 'Iraq');
    expect(countries.single.flagUrl, 'https://flagcdn.com/w40/iq.png');

    await repo.getCities(98);
    await repo.getSchools(18);
    expect(server.requests.map((r) => r.uri.toString()), [
      'https://radarschool.com/api/saas/get-country',
      'https://radarschool.com/api/saas/get-city/98',
      'https://radarschool.com/api/saas/get-school/18',
    ]);
    expect(
      server.requests.any((r) => r.headers.containsKey('Authorization')),
      isFalse,
    );
  });

  test('a school carries its own domain; one without is left out', () async {
    server.body = {
      'status': true,
      'message': 'School List',
      'data': [
        {
          'id': 135,
          'name': 'Agora Marketing ',
          'logo': 'https://radarschool.com/backend/uploads/settings/l.png',
          'api_url': 'https://agora.radarschool.com/api',
        },
        {'id': 136, 'name': 'No address', 'logo': null, 'api_url': null},
      ],
    };
    final school = (await repo.getSchools(18)).dataOrNull!.single;
    expect(school.name, 'Agora Marketing');
    expect(school.baseUrl, 'https://agora.radarschool.com');
  });

  test('"No School Found" (HTTP 400) is an empty list, not an error', () async {
    server
      ..status = 400
      ..body = {'status': false, 'message': 'No School Found', 'data': []};
    expect((await repo.getSchools(25)).dataOrNull, isEmpty);
  });

  test('a server fault is still an error', () async {
    server.status = 500;
    expect((await repo.getSchools(25)).errorOrNull, isA<ServerException>());
  });

  test('choosing a school switches the server and is remembered', () async {
    const school = School(
      id: 135,
      name: 'Agora',
      baseUrl: 'https://agora.radarschool.com',
    );
    expect(repo.selected, isNull);

    await repo.select(school);
    expect(AppConfig.baseUrl, 'https://agora.radarschool.com');
    expect(prefs.serverUrl, 'https://agora.radarschool.com');
    expect(repo.selected!.name, 'Agora');
    expect(repo.selected!.baseUrl, school.baseUrl);
    expect(serverChanges, 1);

    await repo.select(school);
    expect(serverChanges, 1, reason: 'same server: nothing to drop');
  });
}
