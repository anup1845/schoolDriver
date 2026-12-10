import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:school_driver/core/config/app_config.dart';
import 'package:school_driver/core/utils/polyline_codec.dart';
import 'package:school_driver/data/repositories/directions_repository.dart';

void main() {
  group('AppConfig.normalizeBaseUrl', () {
    test('removes trailing slashes and /api', () {
      expect(
        AppConfig.normalizeBaseUrl(
          'http://demoschool.192.168.7.20.nip.io:8000/',
        ),
        'http://demoschool.192.168.7.20.nip.io:8000',
      );
      expect(
        AppConfig.normalizeBaseUrl(' https://school.com/api/ '),
        'https://school.com',
      );
    });

    test('adds https:// when the scheme is missing', () {
      expect(AppConfig.normalizeBaseUrl('school.com'), 'https://school.com');
    });

    test('media paths are joined with a single slash', () {
      expect(
        AppConfig.resolveMediaUrl('backend/uploads/a.jpg'),
        '${AppConfig.baseUrl}/backend/uploads/a.jpg',
      );
      expect(AppConfig.baseUrl.endsWith('/'), isFalse);
    });
  });

  test('decodePolyline matches Google\'s documented example', () {
    final points = decodePolyline('_p~iF~ps|U_ulLnnqC_mqNvxq`@');
    expect(points, hasLength(3));
    expect(points[0].latitude, closeTo(38.5, 1e-5));
    expect(points[0].longitude, closeTo(-120.2, 1e-5));
    expect(points[2].latitude, closeTo(43.252, 1e-5));
    expect(points[2].longitude, closeTo(-126.453, 1e-5));
  });

  test('without an API key the route falls back to straight lines', () async {
    final repo = GoogleDirectionsRepository(apiKey: '');
    const stops = [LatLng(23.77, 90.40), LatLng(23.79, 90.40)];
    final route = await repo.roadRoute(stops);
    expect(route.snappedToRoads, isFalse);
    expect(route.points, stops);
  });
}
