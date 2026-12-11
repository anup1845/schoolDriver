import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// A winding road with stops and the bus: brand decoration on the ink hero.
class RouteArtPainter extends CustomPainter {
  const RouteArtPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(-10, h * .92)
      ..cubicTo(w * .18, h * .9, w * .3, h * .3, w * .45, h * .32)
      ..cubicTo(w * .62, h * .34, w * .7, h * .55, w * .82, h * .32)
      ..cubicTo(w * .9, h * .16, w * .95, h * .05, w + 10, h * .1);

    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withValues(alpha: .1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round,
    );
    final dash = Paint()
      ..color = AppColors.onDeepAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 22) {
        canvas.drawPath(metric.extractPath(d, d + 8), dash);
      }
    }
    Offset at(double t) {
      final metric = path.computeMetrics().first;
      return metric.getTangentForOffset(metric.length * t)!.position;
    }

    final white = Paint()..color = Colors.white;
    for (final t in [.42, .8]) {
      canvas.drawCircle(at(t), 9, white);
    }
    final bus = at(.22);
    canvas
      ..drawCircle(bus, 13, white)
      ..drawCircle(bus, 9, Paint()..color = AppColors.accent);
  }

  @override
  bool shouldRepaint(RouteArtPainter oldDelegate) => false;
}
