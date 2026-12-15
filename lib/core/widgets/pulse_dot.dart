import 'package:material_ui/material_ui.dart';

/// A dot with an expanding halo: a "live" indicator.
class PulseDot extends StatefulWidget {
  const PulseDot({
    super.key,
    required this.color,
    this.size = 10,
    this.animate = true,
    this.beat,
  });

  final Color color;
  final double size;
  final bool animate;

  /// When set, the dot pulses once each time this value changes instead of
  /// repeating forever. Use it on screens that stay open for long (the trip
  /// screen): a forever animation redraws the screen 60 times a second for
  /// as long as it is shown, which over a native map view keeps the GPU
  /// busy until Android reports the app as not responding.
  final Object? beat;

  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  bool get _beating => widget.beat != null;

  @override
  void initState() {
    super.initState();
    if (_beating) {
      _controller.value = 1; // halo hidden until the first beat
    } else if (widget.animate) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(PulseDot old) {
    super.didUpdateWidget(old);
    if (_beating) {
      if (_controller.isAnimating && old.beat == null) _controller.stop();
      if (widget.animate && widget.beat != old.beat) {
        _controller.forward(from: 0);
      }
      return;
    }
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s * 2.4,
      height: s * 2.4,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: s + s * 1.4 * t,
                height: s + s * 1.4 * t,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(alpha: .45 * (1 - t)),
                ),
              ),
              Container(
                width: s,
                height: s,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
