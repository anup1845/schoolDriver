import 'dart:async';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/services/trip_tracking_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/pulse_dot.dart';
import '../../../data/models/trip_session.dart';
import '../../../data/models/trip_type.dart';

/// Compact header so the map gets the height: back, the route with the
/// trip type and bus, GPS state, and an ink strip with three glanceable
/// numbers (marked, on the bus, elapsed) over a lime progress bar.
class TripHeader extends StatelessWidget {
  const TripHeader({
    super.key,
    required this.session,
    required this.marked,
    required this.total,
    this.onBus,
    this.onBack,
  });

  final TripSession session;
  final int marked;
  final int total;

  /// Students on the bus right now; `null` while loading.
  final int? onBus;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final vehicle = session.vehicle;
    final isPickup = session.type == TripType.pickup;
    final bus = [
      vehicle?.name,
      vehicle?.nameplate,
    ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
    final allMarked = total > 0 && marked == total;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Gaps.lg,
        MediaQuery.paddingOf(context).top + Gaps.sm,
        Gaps.lg,
        Gaps.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton.outlined(
                onPressed: onBack,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                style: IconButton.styleFrom(
                  minimumSize: const Size(46, 46),
                  backgroundColor: scheme.surfaceContainerLow,
                  side: BorderSide(color: scheme.outlineVariant),
                ),
                icon: const BackButtonIcon(),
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
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          isPickup
                              ? Icons.wb_sunny_outlined
                              : Icons.nights_stay_outlined,
                          size: 14,
                          color: scheme.onSurfaceVariant,
                        ),
                        Gaps.w4,
                        Flexible(
                          child: Text(
                            [
                              session.type.tripLabel(l10n),
                              if (bus.isNotEmpty) bus,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          Gaps.h12,
          Container(
            decoration: Surfaces.hero(context, radius: Radii.md),
            padding: const EdgeInsets.fromLTRB(
              Gaps.xs,
              Gaps.md,
              Gaps.xs,
              Gaps.md,
            ),
            child: Column(
              children: [
                IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _StatTile(
                          value: '$marked/$total',
                          label: l10n.marked,
                          highlight: true,
                        ),
                      ),
                      const _StripDivider(),
                      Expanded(
                        child: _StatTile(
                          value: onBus == null ? '–' : '$onBus',
                          label: l10n.onBus,
                        ),
                      ),
                      const _StripDivider(),
                      Expanded(
                        child: _ElapsedTile(startedAt: session.startedAt),
                      ),
                    ],
                  ),
                ),
                Gaps.h12,
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Gaps.md),
                  child: Semantics(
                    label: l10n.studentsMarked(marked, total),
                    excludeSemantics: true,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: total == 0 ? 0 : marked / total),
                      duration: Motion.reduce(context)
                          ? Duration.zero
                          : Motion.slow,
                      curve: Motion.enter,
                      builder: (_, value, _) => ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: value,
                          minHeight: 5,
                          backgroundColor: Colors.white.withValues(alpha: .12),
                          color: allMarked
                              ? Swatches.limeBright
                              : AppColors.accent,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StripDivider extends StatelessWidget {
  const _StripDivider();

  @override
  Widget build(BuildContext context) => VerticalDivider(
    width: 1,
    thickness: 1,
    color: Colors.white.withValues(alpha: .12),
  );
}

/// Big number over a small label, on the ink strip.
class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.value,
    required this.label,
    this.highlight = false,
  });

  final String value;
  final String label;

  /// Lime number: the one the driver is working towards.
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gaps.sm),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: highlight ? AppColors.accent : Colors.white,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: .66),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Elapsed time since the trip started, ticking every second.
class _ElapsedTile extends StatefulWidget {
  const _ElapsedTile({this.startedAt});

  final DateTime? startedAt;

  @override
  State<_ElapsedTile> createState() => _ElapsedTileState();
}

class _ElapsedTileState extends State<_ElapsedTile> {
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
    var elapsed = started == null
        ? Duration.zero
        : DateTime.now().difference(started);
    if (elapsed.isNegative) elapsed = Duration.zero;
    final h = elapsed.inHours;
    final m = (elapsed.inMinutes % 60).toString().padLeft(2, '0');
    // h:mm reads the same in every language.
    final value = started == null ? '–' : '$h:$m';
    return _StatTile(value: value, label: context.l10n.elapsed);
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
      // Static while waiting: it can last long indoors, and a forever
      // pulse would redraw the trip screen 60 times a second.
      TrackingState.waitingForFix => (
        l10n.gpsWaiting,
        context.status.warning,
        false,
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
        height: 36,
        padding: const EdgeInsetsDirectional.fromSTEB(6, 0, Gaps.md, 0),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // One pulse per position that reached the server.
            PulseDot(
              color: color,
              size: 8,
              animate: pulse && !Motion.reduce(context),
              beat: tracking.lastSyncAt ?? 0,
            ),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
