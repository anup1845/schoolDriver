import 'package:flutter_test/flutter_test.dart';
import 'package:school_driver/core/network/api_client.dart';
import 'package:school_driver/core/network/app_exception.dart';

void main() {
  late ApiClient client;
  late int unauthorizedCalls;

  setUp(() {
    unauthorizedCalls = 0;
    client = ApiClient(
      tokenProvider: () => 'token',
      onUnauthorized: () => unauthorizedCalls++,
    );
  });

  group('ApiClient.parseResponse', () {
    test('unwraps a successful envelope', () {
      final envelope = client.parseResponse(200, {
        'status': true,
        'message': 'Trip Started Successfully',
        'data': {'trip_id': 755},
      });
      expect(envelope.message, 'Trip Started Successfully');
      expect(envelope.dataAsMap['trip_id'], 755);
    });

    test('HTTP 200 with status false is a BusinessException', () {
      expect(
        () => client.parseResponse(200, {
          'status': false,
          'message': 'This trip has already ended',
        }),
        throwsA(
          isA<BusinessException>().having(
            (e) => e.message,
            'message',
            'This trip has already ended',
          ),
        ),
      );
    });

    test('401 throws and notifies the session', () {
      expect(
        () => client.parseResponse(401, {'message': 'Unauthenticated.'}),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(unauthorizedCalls, 1);
    });

    test('403 is a ForbiddenException', () {
      expect(
        () => client.parseResponse(403, {'message': 'Access Denied'}),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('only a JSON 403 from the backend signs the driver out', () {
      var forbidden = 0;
      final c = ApiClient(
        tokenProvider: () => 'token',
        onUnauthorized: () {},
        onForbidden: () => forbidden++,
      );
      // Cloudflare / WAF block page: HTML, not the backend.
      expect(
        () => c.parseResponse(403, '<html>Attention Required!</html>'),
        throwsA(isA<ForbiddenException>()),
      );
      expect(forbidden, 0);
      expect(
        () => c.parseResponse(403, {'message': 'Access Denied'}),
        throwsA(isA<ForbiddenException>()),
      );
      expect(forbidden, 1);
    });

    test('422 carries field errors', () {
      try {
        client.parseResponse(422, {
          'message': 'The given data was invalid.',
          'errors': {
            'locations.0.latitude': [
              'The latitude must be between -90 and 90.',
            ],
          },
        });
        fail('should throw');
      } on ValidationException catch (e) {
        expect(e.firstError, 'The latitude must be between -90 and 90.');
      }
    });

    // Bodies below are what development2.radarschool.com actually returns.
    test('400 with status false is a BusinessException (wrong password)', () {
      expect(
        () => client.parseResponse(400, {
          'status': false,
          'message': 'Invalid Credentials',
          'data': <Object?>[],
        }),
        throwsA(
          isA<BusinessException>().having(
            (e) => e.message,
            'message',
            'Invalid Credentials',
          ),
        ),
      );
      expect(unauthorizedCalls, 0);
    });

    test('400 "Validation Error" reads field errors from data', () {
      try {
        client.parseResponse(400, {
          'status': false,
          'message': 'Validation Error',
          'data': {
            'email': ['The email field is required.'],
            'password': ['The password field is required.'],
          },
        });
        fail('should throw');
      } on ValidationException catch (e) {
        expect(e.firstError, 'The email field is required.');
        expect(e.errors.keys, containsAll(['email', 'password']));
      }
    });

    test('400 refusal with an ordinary data object stays a business error', () {
      expect(
        () => client.parseResponse(400, {
          'status': false,
          'message': 'No running trip found',
          'data': {'trip_id': 755},
        }),
        throwsA(isA<BusinessException>()),
      );
    });

    test('4xx without the envelope is still a ServerException', () {
      expect(
        () => client.parseResponse(405, {'message': 'Method not allowed'}),
        throwsA(isA<ServerException>()),
      );
      expect(
        () => client.parseResponse(429, {'message': 'Too Many Attempts.'}),
        throwsA(isA<ServerException>()),
      );
    });

    test('5xx with status false stays a ServerException (retryable)', () {
      expect(
        () => client.parseResponse(500, {'status': false, 'message': 'Oops'}),
        throwsA(isA<ServerException>()),
      );
    });

    test('5xx is a ServerException', () {
      expect(
        () => client.parseResponse(500, null),
        throwsA(isA<ServerException>()),
      );
    });

    test('null data reads as an empty list', () {
      final envelope = client.parseResponse(200, {
        'status': true,
        'message': 'ok',
        'data': null,
      });
      expect(envelope.dataAsList, isEmpty);
      expect(envelope.dataAsMapOrNull, isNull);
    });
  });
}
