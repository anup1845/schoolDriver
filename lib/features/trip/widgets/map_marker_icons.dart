import 'dart:ui' as ui;

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// Draws crisp marker bitmaps at the device pixel ratio, cached per style.
abstract final class MapMarkerIcons {
  static final Map<String, BitmapDescriptor> _cache = {};

  /// Numbered stop pin. Start = green, end = red, others = brand blue.
  static Future<BitmapDescriptor> stop({
    required int number,
    required Color color,
    required double pixelRatio,
  }) async {
    final key = 'stop-$number-${color.toARGB32()}-$pixelRatio';
    final cached = _cache[key];
    if (cached != null) return cached;

    const size = 34.0;
    final icon = await _draw(size, pixelRatio, (canvas) {
      const c = Offset(size / 2, size / 2);
      canvas
        ..drawCircle(
          c.translate(0, 1.5),
          size / 2 - 2,
          Paint()
            ..color = Colors.black26
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
        )
        ..drawCircle(c, size / 2 - 2, Paint()..color = Colors.white)
        ..drawCircle(c, size / 2 - 5, Paint()..color = color);
      _text(
        canvas,
        '$number',
        c,
        const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      );
    });
    return _cache[key] = icon;
  }

  /// The bus: amber disc with a bus glyph and a heading arrow. Rotate the
  /// marker with `rotation` + `flat: true` to point it along the road.
  static Future<BitmapDescriptor> bus({required double pixelRatio}) async {
    final key = 'bus-$pixelRatio';
    final cached = _cache[key];
    if (cached != null) return cached;

    const size = 64.0;
    final icon = await _draw(size, pixelRatio, (canvas) {
      const c = Offset(size / 2, size / 2);
      // Heading arrow (points "up" = north before rotation).
      final arrow = Path()
        ..moveTo(c.dx, 2)
        ..lineTo(c.dx - 9, 16)
        ..lineTo(c.dx + 9, 16)
        ..close();
      canvas
        ..drawCircle(
          c,
          size / 2 - 4,
          Paint()..color = AppColors.accent.withValues(alpha: .28),
        )
        ..drawPath(arrow, Paint()..color = AppColors.primaryDark)
        ..drawCircle(
          c.translate(0, 1.5),
          17,
          Paint()
            ..color = Colors.black38
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        )
        ..drawCircle(c, 17, Paint()..color = Colors.white)
        ..drawCircle(c, 14, Paint()..color = AppColors.accent);
      _text(
        canvas,
        String.fromCharCode(Icons.directions_bus_rounded.codePoint),
        c,
        TextStyle(
          fontFamily: Icons.directions_bus_rounded.fontFamily,
          package: Icons.directions_bus_rounded.fontPackage,
          fontSize: 18,
          color: AppColors.primaryDark,
        ),
      );
    });
    return _cache[key] = icon;
  }

  static void _text(Canvas canvas, String text, Offset center, TextStyle s) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: s),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  static Future<BitmapDescriptor> _draw(
    double logicalSize,
    double pixelRatio,
    void Function(Canvas canvas) paint,
  ) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(pixelRatio);
    paint(canvas);
    final px = (logicalSize * pixelRatio).round();
    final image = await recorder.endRecording().toImage(px, px);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(
      bytes!.buffer.asUint8List(),
      imagePixelRatio: pixelRatio,
    );
  }
}
