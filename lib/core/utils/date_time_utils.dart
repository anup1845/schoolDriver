import 'package:intl/intl.dart';

abstract final class DateTimeUtils {
  /// ISO 8601 with the device's UTC offset, as the server requires:
  /// `2026-12-04T15:35:34+06:00`.
  static String toIsoWithOffset(DateTime dateTime) {
    final local = dateTime.toLocal();
    final offset = local.timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final abs = offset.abs();
    final hh = abs.inHours.toString().padLeft(2, '0');
    final mm = (abs.inMinutes % 60).toString().padLeft(2, '0');
    final base = DateFormat("yyyy-MM-dd'T'HH:mm:ss").format(local);
    return '$base$sign$hh:$mm';
  }

  /// Formats `"07:00:00"` (server time of day) as `7:00 AM` for [locale].
  static String formatTimeOfDay(String? hms, String locale) {
    if (hms == null || hms.isEmpty) return '--';
    final parts = hms.split(':');
    final h = int.tryParse(parts.first);
    final m = parts.length > 1 ? int.tryParse(parts[1]) : 0;
    if (h == null || m == null) return hms;
    return DateFormat.jm(locale).format(DateTime(2000, 1, 1, h, m));
  }

  /// Parses a server clock time such as `"07:12 AM"` (or `"19:12"`) as
  /// that time today. ISO 8601 date-times are accepted too.
  static DateTime? parseClockTime(String? value, {DateTime? today}) {
    final text = value?.trim();
    if (text == null || text.isEmpty) return null;
    final match = _clockTime.firstMatch(text);
    if (match == null) return DateTime.tryParse(text)?.toLocal();
    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final second = int.tryParse(match.group(3) ?? '') ?? 0;
    final meridiem = match.group(4)?.toUpperCase();
    if (meridiem != null) {
      if (hour < 1 || hour > 12) return null;
      hour = hour % 12 + (meridiem == 'PM' ? 12 : 0);
    }
    if (hour > 23 || minute > 59 || second > 59) return null;
    final day = today ?? DateTime.now();
    return DateTime(day.year, day.month, day.day, hour, minute, second);
  }

  static final _clockTime = RegExp(
    r'^(\d{1,2}):(\d{2})(?::(\d{2}))?\s*([AaPp][Mm])?$',
  );

  /// Parses an HTTP `Date` header (`Fri, 04 Dec 2026 09:35:34 GMT`) as UTC.
  static DateTime? parseHttpDate(String? value) {
    if (value == null || value.isEmpty) return null;
    try {
      return DateFormat(
        'EEE, dd MMM yyyy HH:mm:ss',
        'en_US',
      ).parseUtc(value.replaceAll(RegExp(r'\s*GMT$'), ''));
    } on FormatException {
      return null;
    }
  }

  static String formatTime(DateTime? dateTime, String locale) =>
      dateTime == null
      ? '--'
      : DateFormat.jm(locale).format(dateTime.toLocal());

  /// `01:05:09` style elapsed time.
  static String formatElapsed(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
}
