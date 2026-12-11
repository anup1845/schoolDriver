import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n_extensions.dart';
import '../../core/router/app_router.dart';
import '../../core/storage/app_preferences.dart';
import '../../core/theme/app_colors.dart';
import 'splash_view_model.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView>
    with SingleTickerProviderStateMixin {
  late final SplashViewModel _viewModel = SplashViewModel(
    context.read(),
    context.read(),
  );

  /// Drives the percentage every frame.
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;

  /// The percentage on screen, 0..1. Eases toward [_target].
  double _shown = 0;
  SplashStep _step = SplashStep.session;
  final _filled = Completer<void>();

  /// Where the bar heads: a slow creep over time so it never looks stuck,
  /// lifted by each finished stage, and 100% only when startup is done.
  double _target(Duration elapsed) {
    if (_step == SplashStep.ready) return 1;
    final creep =
        .8 *
        Curves.easeOutCubic.transform(
          (elapsed.inMilliseconds / 2200).clamp(0, 1),
        );
    final floor = _step == SplashStep.trips ? .55 : 0.0;
    return math.min(.94, math.max(creep, floor));
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    final target = _target(elapsed);
    // Frame-rate independent easing; quicker for the final fill.
    final speed = _step == SplashStep.ready ? 14.0 : 6.0;
    var next = _shown + (target - _shown) * (1 - math.exp(-speed * dt));
    if ((target - next).abs() < .003) next = target;
    if (next != _shown) setState(() => _shown = next);
    if (_shown >= 1 && !_filled.isCompleted) {
      _ticker.stop();
      _filled.complete();
    }
  }

  @override
  void initState() {
    super.initState();
    unawaited(_ticker.start());
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    final destination = await _viewModel.bootstrap(
      onStep: (step) {
        if (mounted) setState(() => _step = step);
      },
    );
    // Let the bar reach 100% and rest a moment before leaving.
    await _filled.future;
    await Future<void>.delayed(const Duration(milliseconds: 180));
    if (!mounted) return;
    final router = GoRouter.of(context);
    switch (destination) {
      case GoToLogin():
        // First launch on this phone: the welcome slides come first.
        final seen = context.read<AppPreferences>().onboardingSeen;
        router.go(seen ? AppRoutes.login : AppRoutes.onboarding);
      case GoToToday():
        router.go(AppRoutes.today);
      case ResumeTrip(:final session):
        // Today stays underneath so "back" from the trip lands somewhere useful.
        router.go(AppRoutes.today);
        await router.push(AppRoutes.trip, extra: session);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Always ink, so the status bar always needs light icons.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.primaryDark,
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.screenGradient),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(Radii.xl),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.accent.withValues(alpha: .35),
                                blurRadius: 48,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.directions_bus_filled_rounded,
                            size: 64,
                            color: AppColors.onAccent,
                          ),
                        )
                        .animate()
                        .fadeIn(duration: Motion.slow)
                        .scale(
                          begin: const Offset(.9, .9),
                          duration: Motion.slow,
                          curve: Motion.enter,
                        ),
                    Gaps.h24,
                    Text(
                      context.l10n.appTitle,
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: Colors.white,
                      ),
                    ).animate().fadeIn(delay: 150.ms, duration: Motion.slow),
                    Gaps.h8,
                    Text(
                      context.l10n.splashTagline,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: Colors.white.withValues(alpha: .8),
                      ),
                    ).animate().fadeIn(delay: 250.ms, duration: Motion.slow),
                    const SizedBox(height: 44),
                    _Progress(
                      value: _shown,
                      status: switch (_step) {
                        SplashStep.session => context.l10n.splashStepSession,
                        SplashStep.trips => context.l10n.splashStepTrips,
                        SplashStep.ready => context.l10n.splashStepReady,
                      },
                    ).animate().fadeIn(delay: 300.ms, duration: Motion.slow),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "64%" in lime over a slim bar, with what startup is doing below.
class _Progress extends StatelessWidget {
  const _Progress({required this.value, required this.status});

  final double value;
  final String status;

  static const _width = 220.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final percent = NumberFormat.percentPattern(context.localeName)
        .format(value);
    return Semantics(
      label: context.l10n.splashProgress,
      value: percent,
      liveRegion: true,
      excludeSemantics: true,
      child: SizedBox(
        width: _width,
        child: Column(
          children: [
            Text(
              percent,
              style: theme.textTheme.displaySmall?.copyWith(
                color: AppColors.accent,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Gaps.h12,
            Container(
              height: 6,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(3),
              ),
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: value.clamp(0, 1),
                heightFactor: 1,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(3),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accent.withValues(alpha: .55),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Gaps.h12,
            AnimatedSwitcher(
              duration: Motion.slow,
              // The old line fades out fully before the new one fades in,
              // so the two never overlap. (Outgoing runs from 1 down to 0.)
              switchInCurve: const Interval(.5, 1),
              switchOutCurve: const Interval(.5, 1),
              child: Text(
                status,
                key: ValueKey(status),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: .62),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
