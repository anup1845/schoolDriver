import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';

// Animated illustrations for the welcome slides. Each one loops while its
// slide is on screen and rests on a meaningful still frame when the phone
// asks for reduced motion. All drawing is sized from the space given, so
// the scenes fit small and large phones alike.

/// 0..1 progress of [t] through the window [a]..[b].
double _seg(double t, double a, double b) => ((t - a) / (b - a)).clamp(0, 1);

/// Fades the moving parts in at the start of a loop and out at its end, so
/// the restart never jumps.
double _loopFade(double t, {double inEnd = .05, double outStart = .9}) =>
    t < inEnd
    ? t / inEnd
    : t > outStart
    ? (1 - t) / (1 - outStart)
    : 1;

/// Drives a repeating 0..1 timeline while [active]; parks at 0 otherwise,
/// so a slide always starts its story from the beginning.
class _Looping extends StatefulWidget {
  const _Looping({
    required this.active,
    required this.period,
    required this.still,
    required this.builder,
  });

  final bool active;
  final Duration period;

  /// The frame shown when animations are turned off.
  final double still;
  final Widget Function(BuildContext context, double t) builder;

  @override
  State<_Looping> createState() => _LoopingState();
}

class _LoopingState extends State<_Looping>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  );
  bool _reduce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = Motion.reduce(context);
    _sync();
  }

  @override
  void didUpdateWidget(_Looping old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active) _sync();
  }

  void _sync() {
    if (_reduce) {
      _controller
        ..stop()
        ..value = widget.still;
    } else if (widget.active) {
      if (!_controller.isAnimating) {
        _controller
          ..value = 0
          ..repeat();
      }
    } else {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) => widget.builder(context, _controller.value),
  );
}

/// Places [child] so that its [anchor] point sits on [at].
Widget _place(
  Offset at,
  Widget child, {
  Offset anchor = const Offset(.5, .5),
}) => Positioned(
  left: at.dx,
  top: at.dy,
  child: FractionalTranslation(
    translation: Offset(-anchor.dx, -anchor.dy),
    child: child,
  ),
);

// ───────────────────────────── 1. Route ─────────────────────────────

/// The bus drives from home to school along a winding road, ticking off
/// each stop, then the chip confirms it arrived on time.
class OnboardingRouteScene extends StatelessWidget {
  const OnboardingRouteScene({super.key, required this.active});

  final bool active;

  static const _stops = [.24, .47, .68];

  /// The bus parks this far along, just short of the school badge.
  static const _park = .85;

  static Path _path(Size s, bool rtl) {
    final w = s.width, h = s.height;
    double x(double f) => rtl ? w * (1 - f) : w * f;
    return Path()
      ..moveTo(x(.13), h * .82)
      ..cubicTo(x(.44), h * .88, x(.16), h * .5, x(.47), h * .52)
      ..cubicTo(x(.76), h * .54, x(.62), h * .26, x(.86), h * .3);
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final l10n = context.l10n;
    return _Looping(
      active: active,
      period: const Duration(milliseconds: 5600),
      still: .86,
      builder: (context, t) => LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final u = size.shortestSide;
          final metric = _path(size, rtl).computeMetrics().first;
          Offset at(double f) =>
              metric.getTangentForOffset(metric.length * f)!.position;

          final drive = Curves.easeInOutCubic.transform(_seg(t, .06, .74));
          final fade = _loopFade(t);
          final arrived = drive >= 1;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _RoadPainter(
                    metric: metric,
                    travelled: drive * _park,
                    fade: fade,
                    stops: _stops,
                  ),
                ),
              ),
              _place(
                at(0),
                _Badge(
                  icon: Icons.home_rounded,
                  size: u * .13,
                  color: Colors.white,
                  iconColor: AppColors.ink,
                ),
              ),
              _place(
                at(1),
                _Badge(
                  icon: Icons.school_rounded,
                  size: u * .15,
                  color: arrived ? AppColors.accent : Colors.white,
                  iconColor: AppColors.ink,
                  pulse: arrived ? _seg(t, .74, .9) : null,
                ),
              ),
              _place(
                at(drive * _park),
                Opacity(
                  opacity: fade,
                  child: _BusMarker(size: u * .17, halo: (t * 5) % 1),
                ),
              ),
              PositionedDirectional(
                top: u * .04,
                start: 0,
                child: AnimatedSwitcher(
                  duration: Motion.medium,
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: ScaleTransition(
                      scale: Tween(begin: .9, end: 1.0).animate(a),
                      child: child,
                    ),
                  ),
                  child: arrived
                      ? _GlassChip(
                          key: const ValueKey('arrived'),
                          leading: const _CheckDot(),
                          label: l10n.onboardingChipArrived,
                        )
                      : _GlassChip(
                          key: const ValueKey('way'),
                          leading: _BlinkDot(t: t),
                          label: l10n.onboardingChipOnTheWay,
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RoadPainter extends CustomPainter {
  const _RoadPainter({
    required this.metric,
    required this.travelled,
    required this.fade,
    required this.stops,
  });

  final PathMetric metric;
  final double travelled;
  final double fade;
  final List<double> stops;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.shortestSide;
    final len = metric.length;
    final road = metric.extractPath(0, len);

    // Road bed.
    canvas.drawPath(
      road,
      Paint()
        ..color = Colors.white.withValues(alpha: .07)
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * .09
        ..strokeCap = StrokeCap.round,
    );

    // Dashes ahead of the bus.
    final done = len * travelled * fade;
    final dash = Paint()
      ..color = Colors.white.withValues(alpha: .32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    final step = u * .05;
    for (var d = done; d < len; d += step) {
      canvas.drawPath(metric.extractPath(d, d + step * .45), dash);
    }

    // The driven part: a soft glow under a solid lime line.
    if (done > 0) {
      final trail = metric.extractPath(0, done);
      canvas
        ..drawPath(
          trail,
          Paint()
            ..color = AppColors.accent.withValues(alpha: .4)
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * .05
            ..strokeCap = StrokeCap.round
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .025),
        )
        ..drawPath(
          trail,
          Paint()
            ..color = AppColors.accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * .02
            ..strokeCap = StrokeCap.round,
        );
    }

    // Stops: white until the bus passes, then lime with a tick and a pop.
    for (final s in stops) {
      final p = metric.getTangentForOffset(len * s)!.position;
      final reached = (_seg(travelled, s - .01, s + .05) * fade);
      final pop = math.sin(math.pi * _seg(travelled, s - .01, s + .08));
      final r = u * .034 * (1 + .3 * pop * fade);
      canvas
        ..drawCircle(p, r + 3, Paint()..color = AppColors.ink)
        ..drawCircle(
          p,
          r,
          Paint()
            ..color = Color.lerp(
              Colors.white.withValues(alpha: .85),
              AppColors.accent,
              reached,
            )!,
        );
      if (reached > .5) {
        final k = r * .5;
        canvas.drawPath(
          Path()
            ..moveTo(p.dx - k, p.dy)
            ..lineTo(p.dx - k * .25, p.dy + k * .7)
            ..lineTo(p.dx + k, p.dy - k * .6),
          Paint()
            ..color = AppColors.ink.withValues(alpha: (reached - .5) * 2)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.travelled != travelled || old.fade != fade || old.metric != metric;
}

// ─────────────────────────── 2. Live map ───────────────────────────

/// Live navigation: on a small city map the bus follows the streets to
/// school with a heading arrow and radar pulses, while the ETA card below
/// counts down and then confirms the arrival.
class OnboardingLiveScene extends StatelessWidget {
  const OnboardingLiveScene({super.key, required this.active});

  final bool active;

  /// Street center lines, as fractions of the map.
  static const _streetsX = [.15, .5, .85];
  static const _streetsY = [.2, .56, .9];

  /// Minutes on the ETA card when the bus sets off.
  static const _etaStart = 5;

  /// The route along the streets, from the bottom start corner to school.
  static Path _route(Size s, bool rtl) {
    final w = s.width, h = s.height;
    double x(int i) => w * (rtl ? 1 - _streetsX[i] : _streetsX[i]);
    double y(int i) => h * _streetsY[i];
    return _roundedPolyline([
      Offset(x(0), y(2)),
      Offset(x(0), y(1)),
      Offset(x(1), y(1)),
      Offset(x(1), y(0)),
      Offset(x(2), y(0)),
    ], s.shortestSide * .1);
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return _Looping(
      active: active,
      period: const Duration(milliseconds: 8000),
      still: .86,
      builder: (context, t) {
        final drive = Curves.easeInOutSine.transform(_seg(t, .06, .8));
        final fade = _loopFade(t);
        final arrived = drive >= 1;
        final minutes = math.max(1, (_etaStart * (1 - drive)).ceil());
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _LivePill(t: t),
                const Spacer(),
                _SignalBars(t: t),
              ],
            ),
            Gaps.h12,
            Expanded(
              child: _LiveMap(
                rtl: rtl,
                t: t,
                drive: drive,
                fade: fade,
                arrived: arrived,
              ),
            ),
            Gaps.h12,
            _EtaCard(
              arrived: arrived,
              minutes: minutes,
              progress: drive * fade,
            ),
          ],
        );
      },
    );
  }
}

class _LiveMap extends StatelessWidget {
  const _LiveMap({
    required this.rtl,
    required this.t,
    required this.drive,
    required this.fade,
    required this.arrived,
  });

  final bool rtl;
  final double t;
  final double drive;
  final double fade;
  final bool arrived;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xFF161912),
      borderRadius: BorderRadius.circular(Radii.xl),
      border: Border.all(color: Colors.white.withValues(alpha: .09)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x66000000),
          blurRadius: 40,
          offset: Offset(0, 18),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(Radii.xl),
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final u = size.shortestSide;
          final metric = OnboardingLiveScene._route(
            size,
            rtl,
          ).computeMetrics().first;
          final len = metric.length;
          // The bus stops one marker short of the pin so both stay visible.
          final along = (len - u * .2) * drive;
          final tangent = metric.getTangentForOffset(along)!;
          final start = metric.getTangentForOffset(0)!.position;
          final school = metric.getTangentForOffset(len)!.position;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _MapPainter(
                    metric: metric,
                    along: along,
                    bus: tangent.position,
                    t: t,
                    fade: fade,
                    rtl: rtl,
                  ),
                ),
              ),
              _place(start, _OriginDot(size: u * .07)),
              _place(
                school,
                _DestinationPin(
                  size: u * .15,
                  arrived: arrived,
                  pulse: arrived ? _seg(t, .8, .92) : null,
                ),
                anchor: const Offset(.5, 1),
              ),
              _place(
                tangent.position,
                Opacity(
                  opacity: fade,
                  child: _HeadingMarker(
                    size: u * .14,
                    angle:
                        math.atan2(tangent.vector.dy, tangent.vector.dx) +
                        math.pi / 2,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// [points] joined by straight lines with rounded corners of [radius].
Path _roundedPolyline(List<Offset> points, double radius) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (var i = 1; i < points.length - 1; i++) {
    final a = points[i - 1], b = points[i], c = points[i + 1];
    final inDir = b - a, outDir = c - b;
    final r = math.min(radius, math.min(inDir.distance, outDir.distance) / 2);
    final p1 = b - inDir / inDir.distance * r;
    final p2 = b + outDir / outDir.distance * r;
    path
      ..lineTo(p1.dx, p1.dy)
      ..quadraticBezierTo(b.dx, b.dy, p2.dx, p2.dy);
  }
  return path..lineTo(points.last.dx, points.last.dy);
}

class _MapPainter extends CustomPainter {
  const _MapPainter({
    required this.metric,
    required this.along,
    required this.bus,
    required this.t,
    required this.fade,
    required this.rtl,
  });

  final PathMetric metric;

  /// Distance driven along [metric].
  final double along;
  final Offset bus;
  final double t;
  final double fade;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, u = size.shortestSide;
    final street = u * .075;

    // City blocks between the streets; two of them are parks.
    final xs = [
      0.0,
      for (final f in OnboardingLiveScene._streetsX) w * (rtl ? 1 - f : f),
      w,
    ]..sort();
    final ys = [0.0, for (final f in OnboardingLiveScene._streetsY) h * f, h];
    final block = Paint()..color = Colors.white.withValues(alpha: .05);
    final park = Paint()..color = AppColors.accent.withValues(alpha: .1);
    final tree = Paint()..color = AppColors.accent.withValues(alpha: .16);
    for (var c = 0; c < xs.length - 1; c++) {
      for (var r = 0; r < ys.length - 1; r++) {
        final rect = Rect.fromLTRB(
          xs[c] + (c == 0 ? -street : street / 2),
          ys[r] + (r == 0 ? -street : street / 2),
          xs[c + 1] - (c == xs.length - 2 ? -street : street / 2),
          ys[r + 1] - (r == ys.length - 2 ? -street : street / 2),
        );
        if (rect.width <= 0 || rect.height <= 0) continue;
        final isPark = (c == 1 && r == 2) || (c == 2 && r == 1);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(u * .035)),
          isPark ? park : block,
        );
        if (isPark) {
          for (final (fx, fy) in const [(.3, .35), (.62, .5), (.42, .72)]) {
            canvas.drawCircle(
              Offset(rect.left + rect.width * fx, rect.top + rect.height * fy),
              u * .028,
              tree,
            );
          }
        }
      }
    }

    // Lane markings on the streets.
    final lane = Paint()
      ..color = Colors.white.withValues(alpha: .07)
      ..strokeWidth = 1.2;
    final dash = u * .03;
    for (final y in ys.sublist(1, ys.length - 1)) {
      for (var x = 0.0; x < w; x += dash * 2) {
        canvas.drawLine(Offset(x, y), Offset(x + dash, y), lane);
      }
    }
    for (final x in xs.sublist(1, xs.length - 1)) {
      for (var y = 0.0; y < h; y += dash * 2) {
        canvas.drawLine(Offset(x, y), Offset(x, y + dash), lane);
      }
    }

    // Route: driven part grey, the road ahead bright lime with a glow.
    final len = metric.length;
    final width = u * .028;
    final driven = along * fade;
    if (driven > 0) {
      canvas.drawPath(
        metric.extractPath(0, driven),
        Paint()
          ..color = Colors.white.withValues(alpha: .28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }
    final ahead = metric.extractPath(driven, len);
    canvas
      ..drawPath(
        ahead,
        Paint()
          ..color = AppColors.accent.withValues(alpha: .35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * 2.2
          ..strokeCap = StrokeCap.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, width),
      )
      ..drawPath(
        ahead,
        Paint()
          ..color = AppColors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );

    // Radar pulses from the bus.
    for (var i = 0; i < 2; i++) {
      final phase = (t * 5 + i / 2) % 1;
      canvas.drawCircle(
        bus,
        u * (.06 + .16 * phase),
        Paint()
          ..color = AppColors.accent.withValues(alpha: .5 * (1 - phase) * fade)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.t != t || old.metric != metric || old.along != along;
}

/// Where the bus set off: a small ringed dot.
class _OriginDot extends StatelessWidget {
  const _OriginDot({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: AppColors.ink,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: size * .22),
    ),
  );
}

/// The school as a map pin; it turns lime and pulses on arrival.
class _DestinationPin extends StatelessWidget {
  const _DestinationPin({
    required this.size,
    required this.arrived,
    this.pulse,
  });

  final double size;
  final bool arrived;
  final double? pulse;

  @override
  Widget build(BuildContext context) {
    final fill = arrived ? AppColors.accent : Colors.white;
    return SizedBox(
      width: size * 1.8,
      height: size * 1.35,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          // Ring around the pin's tip.
          if (pulse case final p? when p > 0 && p < 1)
            Positioned(
              bottom: -size * .3 * (1 + p),
              child: Container(
                width: size * .6 * (1 + p * 1.6),
                height: size * .6 * (1 + p * 1.6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 1 - p),
                    width: 2,
                  ),
                ),
              ),
            ),
          Icon(
            Icons.location_on_rounded,
            size: size * 1.35,
            color: fill,
            shadows: const [Shadow(color: Color(0x88000000), blurRadius: 10)],
          ),
          Positioned(
            top: size * .26,
            child: Icon(
              Icons.school_rounded,
              size: size * .5,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeadingMarker extends StatelessWidget {
  const _HeadingMarker({required this.size, required this.angle});

  final double size;
  final double angle;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: AppColors.accent,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 3),
      boxShadow: [
        BoxShadow(
          color: AppColors.accent.withValues(alpha: .5),
          blurRadius: 22,
        ),
      ],
    ),
    child: Transform.rotate(
      angle: angle,
      child: Icon(
        Icons.navigation_rounded,
        size: size * .5,
        color: AppColors.ink,
      ),
    ),
  );
}

class _LivePill extends StatelessWidget {
  const _LivePill({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    final blink = .35 + .65 * (.5 + .5 * math.cos(t * math.pi * 2 * 9));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: .85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: .12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: blink),
              shape: BoxShape.circle,
            ),
          ),
          Gaps.w8,
          Text(
            context.l10n.onboardingLive,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _SignalBars extends StatelessWidget {
  const _SignalBars({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    final lit = 2 + (t * 9).floor() % 3;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: .85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: .12)),
      ),
      // Signal bars rise left to right in every language.
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        textDirection: TextDirection.ltr,
        children: [
          const Icon(
            Icons.gps_fixed_rounded,
            size: 14,
            color: AppColors.accent,
          ),
          Gaps.w8,
          for (var i = 0; i < 4; i++) ...[
            if (i > 0) const SizedBox(width: 2.5),
            AnimatedContainer(
              duration: Motion.fast,
              width: 3.5,
              height: 5 + i * 3.0,
              decoration: BoxDecoration(
                color: i < lit
                    ? AppColors.accent
                    : Colors.white.withValues(alpha: .22),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Live ETA: counts the minutes down with a progress bar, then confirms
/// the arrival.
class _EtaCard extends StatelessWidget {
  const _EtaCard({
    required this.arrived,
    required this.minutes,
    required this.progress,
  });

  final bool arrived;
  final int minutes;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final title = arrived
        ? l10n.onboardingArrivedTitle
        : l10n.onboardingNoticeTitle;
    final subtitle = arrived
        ? l10n.onboardingArrivedBody
        : l10n.onboardingEtaMinutes(minutes);
    return Container(
      padding: const EdgeInsets.fromLTRB(Gaps.md, Gaps.md, Gaps.lg, Gaps.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(Radii.md),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 30,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AnimatedContainer(
                duration: Motion.medium,
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: arrived ? AppColors.ink : AppColors.accent,
                  borderRadius: BorderRadius.circular(Radii.sm),
                ),
                child: AnimatedSwitcher(
                  duration: Motion.medium,
                  child: Icon(
                    arrived
                        ? Icons.check_rounded
                        : Icons.directions_bus_filled_rounded,
                    key: ValueKey(arrived),
                    size: 22,
                    color: arrived ? AppColors.accent : AppColors.ink,
                  ),
                ),
              ),
              Gaps.w12,
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: Motion.fast,
                      layoutBuilder: (current, previous) => Stack(
                        alignment: AlignmentDirectional.centerStart,
                        children: [...previous, ?current],
                      ),
                      child: Text(
                        subtitle,
                        key: ValueKey(subtitle),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.ink.withValues(alpha: .62),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Gaps.h12,
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              color: AppColors.ink,
              backgroundColor: AppColors.ink.withValues(alpha: .08),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────── 3. Boarding ───────────────────────────

/// Students check in one by one while the ring fills to "4/4 on board".
class OnboardingBoardingScene extends StatelessWidget {
  const OnboardingBoardingScene({super.key, required this.active});

  final bool active;

  static const _arabicStudents = [
    ('يع', 'يوسف'),
    ('مح', 'مريم'),
    ('عس', 'عمر'),
    ('زأ', 'زينب'),
  ];

  static const _englishStudents = [
    ('AR', 'Ayaan'),
    ('SI', 'Sara'),
    ('NJ', 'Nusrat'),
    ('RH', 'Rafi'),
  ];

  static double _checkAt(int i) => .14 + .15 * i;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final students = Localizations.localeOf(context).languageCode == 'ar'
        ? _arabicStudents
        : _englishStudents;
    return _Looping(
      active: active,
      period: const Duration(milliseconds: 6400),
      still: .86,
      builder: (context, t) => LayoutBuilder(
        builder: (context, box) {
          final u = math.min(box.maxWidth, box.maxHeight * 1.05);
          final fade = _loopFade(t, inEnd: .001, outStart: .9);
          final levels = [
            for (var i = 0; i < students.length; i++)
              _seg(t, _checkAt(i), _checkAt(i) + .08) * fade,
          ];
          final progress =
              levels
                  .map(Curves.easeOutCubic.transform)
                  .fold(.0, (a, b) => a + b) /
              students.length;
          final count = levels.where((k) => k >= .5).length;
          final ring = u * .44;

          return Center(
            child: SizedBox(
              width: u,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox.square(
                    dimension: ring,
                    child: CustomPaint(
                      painter: _RingPainter(progress: progress),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.directions_bus_filled_rounded,
                              size: ring * .14,
                              color: AppColors.accent,
                            ),
                            Text(
                              '$count/${students.length}',
                              style: theme.textTheme.displaySmall?.copyWith(
                                color: Colors.white,
                                fontSize: ring * .22,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            Text(
                              context.l10n.onboardingOnBoard,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: Colors.white.withValues(alpha: .62),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: u * .07),
                  for (var row = 0; row < 2; row++) ...[
                    if (row > 0) SizedBox(height: u * .03),
                    Row(
                      children: [
                        for (var col = 0; col < 2; col++) ...[
                          if (col > 0) SizedBox(width: u * .03),
                          Expanded(
                            child: _StudentChip(
                              initials: students[row * 2 + col].$1,
                              name: students[row * 2 + col].$2,
                              level: levels[row * 2 + col],
                              unit: u,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final stroke = size.width * .075;
    final r = (size.width - stroke) / 2;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas
      ..drawCircle(
        c,
        r - stroke * 1.4,
        Paint()..color = Colors.white.withValues(alpha: .04),
      )
      ..drawCircle(
        c,
        r,
        Paint()
          ..color = Colors.white.withValues(alpha: .09)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke,
      );
    if (progress <= 0) return;
    final sweep = math.pi * 2 * progress;
    canvas
      ..drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = AppColors.accent.withValues(alpha: .45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke * 1.6
          ..strokeCap = StrokeCap.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, stroke * .8),
      )
      ..drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = AppColors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

class _StudentChip extends StatelessWidget {
  const _StudentChip({
    required this.initials,
    required this.name,
    required this.level,
    required this.unit,
  });

  final String initials;
  final String name;

  /// 0 waiting .. 1 checked in.
  final double level;
  final double unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final k = Curves.easeOut.transform(level);
    final pop = 1 + .28 * math.sin(math.pi * level);
    final avatar = unit * .1;
    final badge = unit * .062;
    return Container(
      padding: EdgeInsetsDirectional.fromSTEB(
        unit * .025,
        unit * .025,
        unit * .03,
        unit * .025,
      ),
      decoration: BoxDecoration(
        color: Color.lerp(
          Colors.white.withValues(alpha: .06),
          AppColors.accent.withValues(alpha: .12),
          k,
        ),
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(
          color: Color.lerp(
            Colors.white.withValues(alpha: .08),
            AppColors.accent.withValues(alpha: .6),
            k,
          )!,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: avatar,
            height: avatar,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Color.lerp(
                Colors.white.withValues(alpha: .12),
                AppColors.accent,
                k,
              ),
              shape: BoxShape.circle,
            ),
            child: Text(
              initials,
              style: theme.textTheme.labelSmall?.copyWith(
                color: Color.lerp(Colors.white, AppColors.ink, k),
                fontWeight: FontWeight.w800,
                letterSpacing: 0,
              ),
            ),
          ),
          SizedBox(width: unit * .025),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: unit * .012),
                FractionallySizedBox(
                  widthFactor: .6,
                  child: Container(
                    height: unit * .016,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Transform.scale(
            scale: pop,
            child: Container(
              width: badge,
              height: badge,
              decoration: BoxDecoration(
                color: Color.lerp(Colors.transparent, AppColors.accent, k),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: .3 * (1 - k)),
                  width: 1.5,
                ),
              ),
              child: Icon(
                k > .5 ? Icons.check_rounded : Icons.schedule_rounded,
                size: badge * .66,
                color: k > .5
                    ? AppColors.ink
                    : Colors.white.withValues(alpha: .5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────── Shared ─────────────────────────────

class _Badge extends StatelessWidget {
  const _Badge({
    required this.icon,
    required this.size,
    required this.color,
    required this.iconColor,
    this.pulse,
  });

  final IconData icon;
  final double size;
  final Color color;
  final Color iconColor;

  /// 0..1 phase of an expanding ring, or null for none.
  final double? pulse;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size * 2,
    child: Stack(
      alignment: Alignment.center,
      children: [
        if (pulse case final p? when p > 0 && p < 1)
          Container(
            width: size * (1 + p),
            height: size * (1 + p),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 1 - p),
                width: 2,
              ),
            ),
          ),
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.ink, width: 3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x66000000),
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Icon(icon, size: size * .5, color: iconColor),
        ),
      ],
    ),
  );
}

class _BusMarker extends StatelessWidget {
  const _BusMarker({required this.size, required this.halo});

  final double size;

  /// 0..1 phase of the "I'm here" ring.
  final double halo;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size * 2,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: size * (1 + halo * .9),
          height: size * (1 + halo * .9),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.accent.withValues(alpha: .18 * (1 - halo)),
          ),
        ),
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.accent,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: AppColors.accent.withValues(alpha: .5),
                blurRadius: 24,
              ),
              const BoxShadow(
                color: Color(0x66000000),
                blurRadius: 12,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Icon(
            Icons.directions_bus_filled_rounded,
            size: size * .52,
            color: AppColors.ink,
          ),
        ),
      ],
    ),
  );
}

class _GlassChip extends StatelessWidget {
  const _GlassChip({super.key, required this.leading, required this.label});

  final Widget leading;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 14, 8),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: Colors.white.withValues(alpha: .14)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        leading,
        Gaps.w8,
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: Colors.white),
        ),
      ],
    ),
  );
}

class _BlinkDot extends StatelessWidget {
  const _BlinkDot({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: AppColors.accent.withValues(
        alpha: .4 + .6 * (.5 + .5 * math.cos(t * math.pi * 2 * 6)),
      ),
    ),
  );
}

class _CheckDot extends StatelessWidget {
  const _CheckDot();

  @override
  Widget build(BuildContext context) => Container(
    width: 18,
    height: 18,
    decoration: const BoxDecoration(
      color: AppColors.accent,
      shape: BoxShape.circle,
    ),
    child: const Icon(Icons.check_rounded, size: 13, color: AppColors.ink),
  );
}
