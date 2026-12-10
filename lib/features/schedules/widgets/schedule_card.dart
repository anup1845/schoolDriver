import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/widgets/pulse_dot.dart';
import '../../../data/models/duty_schedule.dart';
import '../../../data/models/trip_type.dart';
import '../today_schedules_view_model.dart';

/// One duty schedule: bus, route, and a pickup + drop trip tile.
class ScheduleCard extends StatelessWidget {
  const ScheduleCard({
    super.key,
    required this.schedule,
    required this.actionFor,
    required this.isStarting,
    required this.onTripPressed,
  });

  final DutySchedule schedule;
  final TripAction Function(TripType) actionFor;
  final bool Function(TripType) isStarting;
  final void Function(TripType) onTripPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final vehicle = schedule.vehicle;
    final route = schedule.route;
    final blocked = TripType.values.any(
      (t) => actionFor(t) == TripAction.unavailable,
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Gaps.lg,
              Gaps.lg,
              Gaps.lg,
              Gaps.md,
            ),
            child: Row(
              children: [
                Hero(
                  tag: 'bus-${schedule.id}',
                  child: _VehicleThumb(photo: vehicle?.photo),
                ),
                Gaps.w12,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicle?.name ?? '—',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Gaps.h4,
                      Wrap(
                        spacing: Gaps.sm,
                        runSpacing: Gaps.xs,
                        children: [
                          if (vehicle?.nameplate != null)
                            _Tag(
                              icon: Icons.pin_rounded,
                              label: vehicle!.nameplate!,
                            ),
                          _Tag(
                            icon: Icons.groups_rounded,
                            label: l10n.studentsCount(schedule.totalStudents),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                _TimeBadge(
                  time: DateTimeUtils.formatTimeOfDay(
                    schedule.startTime,
                    context.localeName,
                  ),
                ),
              ],
            ),
          ),
          if (route != null)
            _RouteLine(
              start: route.startPoint ?? '—',
              end: route.endPoint ?? '—',
              stops: route.stoppages.length,
            ),
          Padding(
            padding: const EdgeInsets.all(Gaps.md),
            child: Row(
              children: [
                for (final type in TripType.values) ...[
                  if (type == TripType.drop) Gaps.w12,
                  Expanded(
                    child: _TripTile(
                      type: type,
                      status: schedule.statusOf(type),
                      action: actionFor(type),
                      loading: isStarting(type),
                      onPressed: () => onTripPressed(type),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (blocked)
            Padding(
              padding: const EdgeInsets.fromLTRB(Gaps.lg, 0, Gaps.lg, Gaps.md),
              child: Row(
                children: [
                  Icon(
                    Icons.lock_clock_rounded,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  Gaps.w8,
                  Expanded(
                    child: Text(
                      l10n.endRunningTripFirst,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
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

class _VehicleThumb extends StatelessWidget {
  const _VehicleThumb({this.photo});

  final String? photo;

  @override
  Widget build(BuildContext context) {
    const fallback = DecoratedBox(
      decoration: BoxDecoration(gradient: AppColors.brandGradient),
      child: Center(
        child: Icon(
          Icons.directions_bus_rounded,
          color: Colors.white,
          size: 30,
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.md),
      child: SizedBox(
        width: 56,
        height: 56,
        child: photo == null
            ? fallback
            : Image.network(
                photo!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gaps.sm, vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: .6),
        borderRadius: BorderRadius.circular(Radii.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
          Gaps.w4,
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeBadge extends StatelessWidget {
  const _TimeBadge({required this.time});

  final String time;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: Gaps.md, vertical: Gaps.sm),
    decoration: BoxDecoration(
      color: AppColors.accent.withValues(alpha: .15),
      borderRadius: BorderRadius.circular(Radii.sm),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.schedule_rounded, size: 16, color: context.status.warning),
        Gaps.w4,
        Text(
          time,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: context.status.warning,
          ),
        ),
      ],
    ),
  );
}

/// "Start ●┄┄┄┄┄┄● End" with the number of stops.
class _RouteLine extends StatelessWidget {
  const _RouteLine({
    required this.start,
    required this.end,
    required this.stops,
  });

  final String start;
  final String end;
  final int stops;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: Gaps.lg),
      padding: const EdgeInsets.all(Gaps.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: .05),
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Row(
        children: [
          Icon(
            Icons.trip_origin_rounded,
            size: 18,
            color: context.status.success,
          ),
          Gaps.w8,
          Flexible(
            child: Text(
              start,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gaps.sm),
              child: Row(
                children: [
                  Expanded(child: _Dashes(color: muted)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      '$stops',
                      style: theme.textTheme.labelSmall?.copyWith(color: muted),
                    ),
                  ),
                  Expanded(child: _Dashes(color: muted)),
                ],
              ),
            ),
          ),
          Flexible(
            child: Text(
              end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Gaps.w8,
          Icon(
            Icons.location_on_rounded,
            size: 18,
            color: context.status.danger,
          ),
        ],
      ),
    );
  }
}

class _Dashes extends StatelessWidget {
  const _Dashes({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final count = (c.maxWidth / 7).floor().clamp(1, 60);
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(
          count,
          (_) => Container(
            width: 3,
            height: 2,
            color: color.withValues(alpha: .5),
          ),
        ),
      );
    },
  );
}

class _TripTile extends StatelessWidget {
  const _TripTile({
    required this.type,
    required this.status,
    required this.action,
    required this.loading,
    required this.onPressed,
  });

  final TripType type;
  final TripStatus status;
  final TripAction action;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final statusColor = switch (status) {
      TripStatus.pending => theme.colorScheme.onSurfaceVariant,
      TripStatus.running => context.status.success,
      TripStatus.completed => AppColors.primary,
    };
    final running = action == TripAction.resume;

    return AnimatedContainer(
      duration: 300.ms,
      padding: const EdgeInsets.all(Gaps.md),
      decoration: BoxDecoration(
        color: running
            ? context.status.success.withValues(alpha: .08)
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: .4),
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(
          color: running
              ? context.status.success.withValues(alpha: .4)
              : Colors.transparent,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                type == TripType.pickup
                    ? Icons.wb_sunny_rounded
                    : Icons.nights_stay_rounded,
                size: 18,
                color: type == TripType.pickup
                    ? AppColors.accent
                    : AppColors.primary,
              ),
              Gaps.w4,
              Expanded(
                child: Text(
                  type.label(l10n),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          Gaps.h4,
          Row(
            children: [
              if (status == TripStatus.running)
                PulseDot(color: context.status.success, size: 7)
              else
                Icon(
                  status == TripStatus.completed
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 14,
                  color: statusColor,
                ),
              Gaps.w4,
              Text(
                status.label(l10n),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Gaps.h12,
          SizedBox(
            width: double.infinity,
            height: 42,
            child: _ActionButton(
              action: action,
              loading: loading,
              onPressed: onPressed,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.action,
    required this.loading,
    required this.onPressed,
  });

  final TripAction action;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (label, icon, color) = switch (action) {
      TripAction.start => (
        l10n.startTrip,
        Icons.play_arrow_rounded,
        AppColors.primary,
      ),
      TripAction.resume => (
        l10n.continueTrip,
        Icons.navigation_rounded,
        context.status.success,
      ),
      TripAction.completed => (
        l10n.statusCompleted,
        Icons.done_all_rounded,
        null,
      ),
      TripAction.unavailable => (
        l10n.startTrip,
        Icons.play_arrow_rounded,
        null,
      ),
    };
    final enabled = action == TripAction.start || action == TripAction.resume;
    return FilledButton(
      onPressed: enabled && !loading ? onPressed : null,
      style: FilledButton.styleFrom(
        backgroundColor: color,
        minimumSize: Size.zero,
        padding: const EdgeInsets.symmetric(horizontal: Gaps.sm),
      ),
      child: AnimatedSwitcher(
        duration: 200.ms,
        child: loading
            ? const SizedBox(
                key: ValueKey('loading'),
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : FittedBox(
                key: ValueKey(action),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [Icon(icon, size: 18), Gaps.w4, Text(label)],
                ),
              ),
      ),
    );
  }
}
