import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// The app's logo: the front of a yellow school bus, stop arm out, on ink.
///
/// The launcher icons are rendered from the same drawing; after changing it
/// run `tool/app_icon_test.dart`.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 44, this.glow = false});

  final double size;

  /// A soft lime light around the tile (splash).
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * .28);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: glow
              ? [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: .28),
                    blurRadius: size * .4,
                    offset: Offset(0, size * .1),
                  ),
                ]
              : null,
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: Colors.white.withValues(alpha: .16)),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: const CustomPaint(painter: AppLogoPainter()),
        ),
      ),
    );
  }
}

/// Draws the logo on a 100 x 100 grid, scaled to the canvas.
class AppLogoPainter extends CustomPainter {
  const AppLogoPainter({
    this.background = true,
    this.mark = true,
    this.markScale = 1,
    this.flat,
  });

  final bool background;
  final bool mark;

  /// Size of the mark around the center.
  final double markScale;

  /// One plain color, for Android's themed icons.
  final Color? flat;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 100, size.height / 100);
    if (background) _paintBackground(canvas);
    if (mark) {
      canvas
        ..translate(50, 50)
        ..scale(markScale)
        ..translate(-50, -50);
      _paintMark(canvas);
    }
    canvas.restore();
  }

  void _paintBackground(Canvas canvas) {
    const tile = Rect.fromLTWH(0, 0, 100, 100);
    canvas
      ..drawRect(
        tile,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2A3018), Swatches.ink],
          ).createShader(tile),
      )
      ..drawRect(
        tile,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0, .5),
            radius: .75,
            colors: [
              const Color(0xFF6C8A14).withValues(alpha: .62),
              const Color(0xFF6C8A14).withValues(alpha: 0),
            ],
          ).createShader(tile),
      );
  }

  static const _dark = Color(0xFF15170F);
  static const _silver = Color(0xFFE9ECDF);
  static const _red = Color(0xFFE0301E);
  static const _amber = Color(0xFFFF8A00);

  static RRect _bar(double l, double t, double r, double b, double radius) =>
      RRect.fromLTRBR(l, t, r, b, Radius.circular(radius));

  static Rect _disc(double x, double y, double radius) =>
      Rect.fromCircle(center: Offset(x, y), radius: radius);

  /// The front of a school bus with its stop arm out.
  void _paintMark(Canvas canvas) {
    const warningLights = [
      (25.2, _red),
      (32.6, _amber),
      (61.4, _amber),
      (68.8, _red),
    ];
    const headlights = [21.0, 73.0];

    final tires = Path()
      ..addRRect(_bar(19, 74, 31, 87, 3))
      ..addRRect(_bar(63, 74, 75, 87, 3));
    final mirrors = Path()
      ..addRRect(_bar(7.8, 32.5, 13.2, 45.5, 2.4))
      ..addRRect(_bar(80.8, 32.5, 86.2, 45.5, 2.4))
      ..addRect(const Rect.fromLTRB(12, 33.9, 18, 36.1))
      ..addRect(const Rect.fromLTRB(76, 33.9, 82, 36.1));
    final cab = Path()
      ..moveTo(17, 72)
      ..lineTo(17, 27)
      ..quadraticBezierTo(17, 13, 31, 12.4)
      ..quadraticBezierTo(47, 11.4, 63, 12.4)
      ..quadraticBezierTo(77, 13, 77, 27)
      ..lineTo(77, 72)
      ..close();
    final fenders = RRect.fromLTRBAndCorners(
      13.5,
      57,
      80.5,
      76,
      topLeft: const Radius.circular(9),
      topRight: const Radius.circular(9),
    );
    final hood = Path()
      ..moveTo(30, 51.5)
      ..lineTo(64, 51.5)
      ..quadraticBezierTo(67.5, 51.5, 68, 55)
      ..lineTo(70, 76)
      ..lineTo(24, 76)
      ..lineTo(26, 55)
      ..quadraticBezierTo(26.5, 51.5, 30, 51.5)
      ..close();
    const outer = Radius.circular(5);
    const lower = Radius.circular(3);
    const inner = Radius.circular(1.6);
    final glass = Path()
      ..addRRect(
        RRect.fromLTRBAndCorners(
          22,
          28.5,
          46,
          48,
          topLeft: outer,
          bottomLeft: lower,
          topRight: inner,
          bottomRight: inner,
        ),
      )
      ..addRRect(
        RRect.fromLTRBAndCorners(
          48,
          28.5,
          72,
          48,
          topRight: outer,
          bottomRight: lower,
          topLeft: inner,
          bottomLeft: inner,
        ),
      );
    final sign = _bar(37.5, 17.4, 56.5, 24.4, 2);
    final grille = _bar(34, 58, 60, 72, 3);
    final bumper = _bar(10.5, 74.5, 83.5, 81.5, 3);
    final arm = _bar(77, 54.4, 85, 56.6, 1);
    const stop = Offset(88.5, 55.5);

    final color = flat;
    if (color != null) {
      final paint = Paint()..color = color;
      final holes = Path()
        ..addPath(glass, Offset.zero)
        ..addRRect(sign)
        ..addRRect(grille);
      for (final (x, _) in warningLights) {
        holes.addOval(_disc(x, 20.9, 2.6));
      }
      for (final x in headlights) {
        holes.addOval(_disc(x, 66, 4.2));
      }
      final body = Path.combine(
        PathOperation.union,
        cab,
        Path()..addRRect(fenders),
      );
      canvas
        ..drawPath(Path.combine(PathOperation.difference, body, holes), paint)
        ..drawRRect(bumper, paint)
        ..drawPath(tires, paint)
        ..drawPath(mirrors, paint)
        ..drawRRect(arm, paint)
        ..drawPath(_octagon(stop, 8), paint);
      return;
    }

    Paint fill(Color c) => Paint()..color = c;
    Paint shade(Rect area, List<Color> colors) => Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
      ).createShader(area);

    canvas
      ..drawPath(tires, fill(const Color(0xFF4A4F42)))
      ..drawPath(mirrors, fill(_silver))
      ..drawPath(
        cab,
        shade(const Rect.fromLTRB(17, 12, 77, 72), const [
          Color(0xFFFFDC55),
          Color(0xFFFFC21C),
          Color(0xFFEFA000),
        ]),
      )
      ..drawRRect(sign, fill(_dark))
      ..drawRRect(
        _bar(40.5, 20, 53.5, 21.8, .9),
        fill(const Color(0xFFFFD94A)),
      );
    for (final (x, light) in warningLights) {
      canvas
        ..drawOval(_disc(x, 20.9, 3.3), fill(_dark))
        ..drawOval(_disc(x, 20.9, 2.4), fill(light));
    }
    canvas
      ..drawPath(glass, fill(_dark))
      // Light across the windscreen.
      ..save()
      ..clipPath(glass);
    for (final x in const [29.0, 55.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(x, 28)
          ..lineTo(x + 9, 28)
          ..lineTo(x - 1, 49)
          ..lineTo(x - 10, 49)
          ..close(),
        fill(Colors.white.withValues(alpha: .17)),
      );
    }
    canvas
      ..restore()
      ..drawRRect(
        fenders,
        shade(fenders.outerRect, const [Color(0xFFFFB90F), Color(0xFFE59400)]),
      )
      ..drawPath(
        hood.shift(const Offset(0, -1.1)),
        fill(const Color(0x40000000)),
      )
      ..drawPath(
        hood,
        shade(const Rect.fromLTRB(24, 51, 70, 76), const [
          Color(0xFFFFE06A),
          Color(0xFFFFBE14),
        ]),
      )
      ..drawRRect(grille, fill(_dark));
    for (final y in const [61.2, 64.6, 68.0]) {
      canvas.drawRRect(
        _bar(36.5, y, 57.5, y + 1.3, .6),
        fill(const Color(0xFF6B7060)),
      );
    }
    for (final x in headlights) {
      canvas
        ..drawOval(_disc(x, 66, 5), fill(_dark))
        ..drawOval(_disc(x, 66, 3.8), fill(const Color(0xFFFFF6D2)));
    }
    canvas
      ..drawRRect(bumper, fill(_silver))
      ..drawRRect(arm, fill(_silver))
      ..drawPath(_octagon(stop, 8.6), fill(Colors.white))
      ..drawPath(_octagon(stop, 7), fill(_red));
  }

  static Path _octagon(Offset center, double radius) => Path()
    ..addPolygon([
      for (var i = 0; i < 8; i++)
        center + Offset.fromDirection((i + .5) * math.pi / 4, radius),
    ], true);

  @override
  bool shouldRepaint(AppLogoPainter old) =>
      old.background != background ||
      old.mark != mark ||
      old.markScale != markScale ||
      old.flat != flat;
}
