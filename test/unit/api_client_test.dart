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
