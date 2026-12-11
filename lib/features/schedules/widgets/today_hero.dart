import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/widgets/pulse_dot.dart';
import '../../../core/widgets/route_art.dart';
import '../../../data/models/duty_schedule.dart';
import '../../../data/models/trip_session.dart';
import '../../../data/models/trip_type.dart';
import '../../../data/models/vehicle.dart';
import '../../../data/models/vehicle_route.dart';

/// What the hero card is about.
sealed class HeroState {
  const HeroState();
}

/// A trip is running: offer to go back to it.
final class HeroRunning extends HeroState {
  const HeroRunning(this.session, this.schedule);
  final TripSession session;
  final DutySchedule? schedule;
}

/// Nothing runs: the next trip that can be started.
final class HeroNext extends HeroState {
  const HeroNext(this.schedule, this.type);
  final DutySchedule schedule;
  final TripType type;
}

/// Every trip of the day is completed.
final class HeroDone extends HeroState {
  const HeroDone();
}

/// The ink and lime card at the top of Today: the one thing to do next,
/// with the day's progress (v4 "Next trip" card).
class TodayHero extends StatelessWidget {
  const TodayHero({
    super.key,
    required this.state,
    required this.tripsDone,
    required this.tripsTotal,
    required this.busy,
    required this.onPressed,
  });

  final HeroState state;
  final int tripsDone;
  final int tripsTotal;
  final bool busy;
  final VoidCallback onPressed;

  (
    String overline,
    String title,
    VehicleRoute? route,
    Vehicle? vehicle,
    int? students,
    String? time,
    String? cta,
  )
  _texts(BuildContext context) {
    final l10n = context.l10n;
    return switch (state) {
      HeroRunning(:final session, :final schedule) => (
        '${l10n.heroInProgress} · ${session.type.label(l10n)}',
        (schedule?.route ?? session.route)?.title ?? l10n.tripInProgress,
        schedule?.route ?? session.route,
        schedule?.vehicle ?? session.vehicle,
        schedule?.totalStudents ?? session.totalStudents,
        null,
        l10n.continueTripLong,
      ),
      HeroNext(:final schedule, :final type) => (
        '${l10n.heroNextTrip} · ${type.label(l10n)}',
        schedule.route?.title ?? schedule.vehicle?.name ?? '—',
        schedule.route,
        schedule.vehicle,
        schedule.totalStudents,
        DateTimeUtils.formatTimeOfDay(schedule.startTime, context.localeName),
        type == TripType.pickup ? l10n.startPickup : l10n.startDrop,
      ),
      HeroDone() => (
        l10n.today,
        l10n.heroAllDoneTitle,
        null,
        null,
        null,
        null,
        null,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: Surfaces.hero(context, radius: Radii.lg),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Faint road in the top corner: brand texture, not content.
          PositionedDirectional(
            top: -18,
            end: -48,
            width: 240,
            height: 90,
            child: ExcludeSemantics(
              child: Opacity(
                opacity: .14,
                child: Transform.flip(
                  flipX: Directionality.of(context) == TextDirection.rtl,
                  child: const CustomPaint(painter: RouteArtPainter()),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(Gaps.lg + 4),
            child: _content(context),
          ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    const accent = AppColors.onDeepAccent;
    final (
      String overline,
      String title,
      VehicleRoute? route,
      Vehicle? vehicle,
      int? students,
      String? time,
      String? cta,
    ) = _texts(
      context,
    );
    final running = state is HeroRunning;
    final dim = Colors.white.withValues(alpha: .72);
    final bus = vehicle == null
        ? null
        : [
            vehicle.name,
            vehicle.nameplate,
          ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Flexible(
              child: Container(
                padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 10, 4),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: .28),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (running)
                      const PulseDot(color: accent, size: 7)
                    else
                      const Icon(
                        Icons.schedule_rounded,
                        size: 13,
                        color: accent,
                      ),
                    Gaps.w4,
                    Flexible(
                      child: Text(
                        overline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: accent,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (time != null) ...[
              const Spacer(),
              Text(
                time,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: Colors.white,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ],
        ),
        Gaps.h12,
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.headlineMedium?.copyWith(color: Colors.white),
        ),
        if (state is HeroDone) ...[
          Gaps.h4,
          Text(
            l10n.heroAllDoneMessage,
            style: theme.textTheme.bodyMedium?.copyWith(color: dim),
          ),
        ],
        if (bus != null || students != null || route != null) ...[
          Gaps.h8,
          Wrap(
            spacing: Gaps.md,
            runSpacing: Gaps.xs,
            children: [
              if (bus != null && bus.isNotEmpty)
                _Meta(icon: Icons.directions_bus_outlined, label: bus),
              if (students != null)
                _Meta(
                  icon: Icons.people_outline_rounded,
                  label: l10n.studentsCount(students),
                ),
              if (route != null && route.stoppages.isNotEmpty)
                _Meta(
                  icon: Icons.place_outlined,
                  label: l10n.stopsCount(route.stoppages.length),
                ),
            ],
          ),
        ],
        if (cta != null) ...[
          Gaps.h16,
          FilledButton.icon(
            onPressed: busy ? null : onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: AppColors.onAccent,
              disabledBackgroundColor: AppColors.accent.withValues(alpha: .6),
              disabledForegroundColor: AppColors.onAccent,
              minimumSize: const Size.fromHeight(54),
              shape: const StadiumBorder(),
            ),
            icon: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.primaryDark,
                    ),
                  )
                : Icon(
                    running
                        ? Icons.navigation_rounded
                        : Icons.play_arrow_rounded,
                    size: 20,
                  ),
            label: Text(cta),
          ),
        ],
        if (tripsTotal > 0) ...[
          Gaps.h16,
          Semantics(
            label: l10n.tripsDone(tripsDone, tripsTotal),
            excludeSemantics: true,
            child: Row(
              children: [
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: tripsDone / tripsTotal),
                    duration: Motion.reduce(context)
                        ? Duration.zero
                        : Motion.slow,
                    curve: Motion.enter,
                    builder: (_, value, _) => ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: value,
                        minHeight: 6,
                        color: accent,
                        backgroundColor: Colors.white.withValues(alpha: .14),
                      ),
                    ),
                  ),
                ),
                Gaps.w12,
                Text(
                  l10n.tripsDone(tripsDone, tripsTotal),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: dim,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = Colors.white.withValues(alpha: .72);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        Gaps.w4,
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
        ),
      ],
    );
  }
}
