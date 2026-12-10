import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// Animated header for the login screen: a city skyline drifting by, a road
/// with moving lane marks, a bobbing school bus and pulsing stop pins.
class RoadScene extends StatefulWidget {
  const RoadScene({super.key});

  @override
  State<RoadScene> createState() => _RoadSceneState();
}

class _RoadSceneState extends State<RoadScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drive = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  )..repeat();

  @override
  void dispose() {
    _drive.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return LayoutBuilder(
      builder: (context, c) {
        final roadTop = c.maxHeight * .62;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _drive,
                builder: (_, _) => CustomPaint(
                  painter: _ScenePainter(progress: _drive.value, rtl: rtl),
                ),
              ),
            ),
            // Stop pins.
            for (final (x, delay) in [(.14, 0), (.86, 700)])
              Positioned(
                left: c.maxWidth * x - 16,
                top: roadTop - 44,
                child: _Pin(delay: delay),
              ),
            // The bus.
            Positioned(
              left: c.maxWidth / 2 - 46,
              top: roadTop - 50,
              child: Transform.flip(
                flipX: rtl,
                child: const _Bus()
                    .animate(onPlay: (a) => a.repeat(reverse: true))
                    .moveY(
                      begin: 0,
                      end: -3,
                      duration: 420.ms,
                      curve: Curves.easeInOut,
                    ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Bus extends StatelessWidget {
  const _Bus();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 92,
    height: 56,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        // Body.
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          bottom: 10,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(8),
                bottomRight: Radius.circular(8),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .25),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(8, 7, 6, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    for (var i = 0; i < 4; i++)
                      Container(
                        width: i == 3 ? 14 : 13,
                        height: 13,
                        margin: const EdgeInsets.only(right: 4),
                        decoration: BoxDecoration(
                          color: Swatches.tealSurface,
                          borderRadius: BorderRadius.only(
                            topRight: Radius.circular(i == 3 ? 8 : 3),
                            topLeft: const Radius.circular(3),
                            bottomLeft: const Radius.circular(3),
                            bottomRight: const Radius.circular(3),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Container(
                  height: 4,
                  width: 70,
                  color: AppColors.primaryDark.withValues(alpha: .7),
                ),
              ],
            ),
          ),
        ),
        // Headlight.
        Positioned(
          right: -2,
          top: 28,
          child: Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.white, blurRadius: 8)],
            ),
          ),
        ),
        // Wheels.
        for (final x in [14.0, 62.0])
          Positioned(
            left: x,
            bottom: 0,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: Swatches.oceanDeep,
                shape: BoxShape.circle,
                border: Border.all(color: Swatches.slateSoft, width: 3),
              ),
            ),
          ),
      ],
    ),
  );
}

class _Pin extends StatelessWidget {
  const _Pin({required this.delay});

  final int delay;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 32,
    height: 44,
    child: Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Container(
              width: 26,
              height: 10,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .35),
                borderRadius: const BorderRadius.all(Radius.elliptical(26, 10)),
              ),
            )
            .animate(onPlay: (a) => a.repeat(), delay: delay.ms)
            .scaleXY(begin: .4, end: 1.4, duration: 1600.ms)
            .fadeOut(duration: 1600.ms),
        const Positioned(
          top: 0,
          child: Icon(Icons.location_on_rounded, color: Colors.white, size: 32),
        ),
      ],
    ),
  );
}

class _ScenePainter extends CustomPainter {
  _ScenePainter({required this.progress, required this.rtl});

  final double progress;
  final bool rtl;

  static const _buildings = [
    (.06, .32),
    (.09, .5),
    (.05, .38),
    (.08, .62),
    (.06, .44),
    (.1, .28),
    (.07, .55),
    (.05, .36),
    (.09, .48),
    (.06, .66),
    (.08, .4),
    (.06, .3),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final roadTop = size.height * .62;
    const roadHeight = 46.0;
    final dir = rtl ? 1 : -1;

    // Skyline (slow parallax).
    final skyline = Paint()..color = Colors.white.withValues(alpha: .07);
    final windows = Paint()..color = Colors.white.withValues(alpha: .09);
    final span =
        _buildings.fold<double>(0, (s, b) => s + b.$1 + .01) * size.width;
    final offset = (progress * span * dir) % span;
    for (var copy = -1; copy <= 1; copy++) {
      var x = offset + copy * span;
      for (final (w, h) in _buildings) {
        final bw = w * size.width;
        final bh = h * roadTop * .7;
        final rect = Rect.fromLTWH(x, roadTop - bh, bw, bh);
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            rect,
            topLeft: const Radius.circular(3),
            topRight: const Radius.circular(3),
          ),
          skyline,
        );
        for (var wy = rect.top + 8; wy < rect.bottom - 8; wy += 12) {
          for (var wx = rect.left + 5; wx < rect.right - 7; wx += 9) {
            canvas.drawRect(Rect.fromLTWH(wx, wy, 4, 5), windows);
          }
        }
        x += bw + .01 * size.width;
      }
    }

    // Road.
    final road = Rect.fromLTWH(0, roadTop, size.width, roadHeight);
    canvas
      ..drawRect(road, Paint()..color = Swatches.oceanDeep)
      ..drawRect(
        Rect.fromLTWH(0, roadTop, size.width, 3),
        Paint()..color = Colors.white.withValues(alpha: .15),
      );

    // Lane marks moving fast.
    const dash = 26.0, gap = 18.0;
    final lane = Paint()..color = AppColors.accent.withValues(alpha: .9);
    final shift = (progress * 12 * (dash + gap) * dir) % (dash + gap);
    for (var x = shift - (dash + gap); x < size.width; x += dash + gap) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, roadTop + roadHeight / 2 - 2, dash, 4),
          const Radius.circular(2),
        ),
        lane,
      );
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.progress != progress || old.rtl != rtl;
}
