import 'package:flutter_test/flutter_test.dart';
import 'package:school_driver/core/utils/date_time_utils.dart';

void main() {
  test('toIsoWithOffset produces ISO 8601 with the local offset', () {
    final now = DateTime(2026, 12, 4, 15, 35, 34);
    final iso = DateTimeUtils.toIsoWithOffset(now);
    expect(iso, matches(RegExp(r'^2026-12-04T15:35:34[+-]\d{2}:\d{2}$')));
    // The string must round-trip to the same instant.
    expect(DateTime.parse(iso).toUtc(), now.toUtc());
  });

  test('UTC input is converted to local time first', () {
    final utc = DateTime.utc(2026, 12, 4, 9, 35, 34);
    expect(DateTime.parse(DateTimeUtils.toIsoWithOffset(utc)), utc);
  });

  test('formatElapsed pads hours, minutes and seconds', () {
    expect(
      DateTimeUtils.formatElapsed(
        const Duration(hours: 1, minutes: 5, seconds: 9),
      ),
      '01:05:09',
    );
  });

  group('parseClockTime', () {
    final day = DateTime(2026, 12, 4);
    DateTime? parse(String? v) => DateTimeUtils.parseClockTime(v, today: day);

    test('reads 12-hour server times', () {
      expect(parse('07:12 AM'), DateTime(2026, 12, 4, 7, 12));
      expect(parse('12:05 PM'), DateTime(2026, 12, 4, 12, 5));
      expect(parse('12:30 am'), DateTime(2026, 12, 4, 0, 30));
      expect(parse('7:12PM'), DateTime(2026, 12, 4, 19, 12));
    });

    test('reads 24-hour times and rejects junk', () {
      expect(parse('19:12:30'), DateTime(2026, 12, 4, 19, 12, 30));
      expect(parse(null), isNull);
      expect(parse(''), isNull);
      expect(parse('13:00 PM'), isNull);
      expect(parse('soon'), isNull);
    });
  });

  test('parseHttpDate reads the Date header as UTC', () {
    expect(
      DateTimeUtils.parseHttpDate('Fri, 04 Dec 2026 09:35:34 GMT'),
      DateTime.utc(2026, 12, 4, 9, 35, 34),
    );
    expect(DateTimeUtils.parseHttpDate('garbage'), isNull);
    expect(DateTimeUtils.parseHttpDate(null), isNull);
  });
}
