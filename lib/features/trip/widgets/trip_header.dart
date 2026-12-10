import 'dart:async';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/services/trip_tracking_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/widgets/pulse_dot.dart';
import '../../../data/models/trip_session.dart';
import '../../../data/models/trip_type.dart';

/// Gradient header: trip type, route, bus, live elapsed time and GPS state.
class TripHeader extends StatelessWidget {
  const TripHeader({super.key, required this.session, this.onBack});

  final TripSession session;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final vehicle = session.vehicle;
    final isPickup = session.type == TripType.pickup;

    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(Radii.xl)),
      ),
      padding: EdgeInsets.fromLTRB(
        Gaps.sm,
        MediaQuery.of(context).padding.top + Gaps.xs,
        Gaps.lg,
        Gaps.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: onBack,
                color: Colors.white,
                icon: const BackButtonIcon(),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: Gaps.md,
                  vertical: Gaps.xs,
                ),
                decoration: BoxDecoration(
                  color: isPickup ? AppColors.accent : Colors.white,
                  borderRadius: BorderRadius.circular(Radii.sm),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isPickup
                          ? Icons.wb_sunny_rounded
                          : Icons.nights_stay_rounded,
                      size: 16,
                      color: AppColors.primaryDark,
                    ),
                    Gaps.w4,
                    Text(
                      session.type.tripLabel(l10n),
                      style: const TextStyle(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              const GpsStatusPill(),
            ],
          ),
          Gaps.h12,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gaps.md),
            child: Row(
              children: [
                Hero(
                  tag: 'bus-${session.scheduleId}',
                  child: Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(Radii.md),
                    ),
                    child: const Icon(
                      Icons.directions_bus_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                ),
                Gaps.w12,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.route?.title ?? vehicle?.name ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Gaps.h4,
                      Text(
                        [
                          vehicle?.name,
                          vehicle?.nameplate,
                        ].whereType<String>().join(' · '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                _ElapsedClock(startedAt: session.startedAt),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ElapsedClock extends StatefulWidget {
  const _ElapsedClock({this.startedAt});

  final DateTime? startedAt;

  @override
  State<_ElapsedClock> createState() => _ElapsedClockState();
}

class _ElapsedClockState extends State<_ElapsedClock> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final started = widget.startedAt;
    if (started == null) return const SizedBox.shrink();
    var elapsed = DateTime.now().difference(started);
    if (elapsed.isNegative) elapsed = Duration.zero;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          DateTimeUtils.formatElapsed(elapsed),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        Text(
          context.l10n.tripStartedAt(
            DateTimeUtils.formatTime(started, context.localeName),
          ),
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    );
  }
}

/// Live GPS state: live / waiting / offline with queued points / no permission.
class GpsStatusPill extends StatelessWidget {
  const GpsStatusPill({super.key});

  @override
  Widget build(BuildContext context) {
    final tracking = context.watch<TripTrackingService>();
    final l10n = context.l10n;
    final (label, color, pulse) = switch (tracking.state) {
      TrackingState.live => (l10n.gpsLive, context.status.success, true),
      TrackingState.waitingForFix => (
        l10n.gpsWaiting,
        context.status.warning,
        true,
      ),
      TrackingState.offline => (
        l10n.gpsOffline(tracking.pendingPoints),
        context.status.warning,
        false,
      ),
      TrackingState.permissionDenied => (
        l10n.gpsPermissionMissing,
        context.status.danger,
        false,
      ),
      TrackingState.idle || TrackingState.endedByServer => (
        l10n.gpsStopped,
        Theme.of(context).colorScheme.onSurfaceVariant,
        false,
      ),
    };

    return AnimatedSwitcher(
      duration: 300.ms,
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: SizeTransition(
          sizeFactor: a,
          axis: Axis.horizontal,
          child: child,
        ),
      ),
      child: Container(
        key: ValueKey(label),
        padding: const EdgeInsets.fromLTRB(4, 2, Gaps.md, 2),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(Radii.xl),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PulseDot(color: color, size: 8, animate: pulse),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "X / Y students marked" with an animated bar and percentage ring.
class TripProgressCard extends StatelessWidget {
  const TripProgressCard({
    super.key,
    required this.marked,
    required this.total,
    this.onBus,
  });

  final int marked;
  final int total;

  /// Students on the bus right now; hidden when `null`.
  final int? onBus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = total == 0 ? 0.0 : marked / total;
    final done = total > 0 && marked == total;
    final color = done ? context.status.success : theme.colorScheme.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Gaps.lg),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: progress),
          duration: 600.ms,
          curve: Curves.easeOutCubic,
          builder: (context, value, _) => Row(
            children: [
              SizedBox(
                width: 54,
                height: 54,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: value,
                      strokeWidth: 6,
                      strokeCap: StrokeCap.round,
                      color: color,
                      backgroundColor: color.withValues(alpha: .12),
                    ),
                    Center(
                      child: AnimatedSwitcher(
                        duration: 300.ms,
                        transitionBuilder: (c, a) =>
                            ScaleTransition(scale: a, child: c),
                        child: done
                            ? Icon(
                                Icons.check_rounded,
                                key: const ValueKey('done'),
                                color: context.status.success,
                              )
                            : Text(
                                '${(value * 100).round()}%',
                                key: const ValueKey('pct'),
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              Gaps.w16,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.studentsMarked(marked, total),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Gaps.h8,
                    ClipRRect(
                      borderRadius: BorderRadius.circular(Radii.sm),
                      child: LinearProgressIndicator(
                        value: value,
                        minHeight: 8,
                        color: color,
                        backgroundColor: color.withValues(alpha: .12),
                      ),
                    ),
                    if (onBus != null) ...[
                      Gaps.h8,
                      Row(
                        children: [
                          Icon(
                            Icons.directions_bus_rounded,
                            size: 16,
                            color: context.status.info,
                          ),
                          Gaps.w4,
                          Text(
                            context.l10n.onBusCount(onBus!),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: context.status.info,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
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
