import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/widgets/pulse_dot.dart';
import '../../../data/models/duty_schedule.dart';
import '../../../data/models/trip_type.dart';
import '../today_schedules_view_model.dart';

/// One run of the day: start time, route and bus, then the pickup and drop
/// trips side by side, each one tap to start or continue.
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
    final running = TripType.values.any(
      (t) => actionFor(t) == TripAction.resume,
    );

    // "7:00 AM" → "7:00" over "AM"; Arabic "٧:٠٠ ص" splits the same way.
    final time = DateTimeUtils.formatTimeOfDay(
      schedule.startTime,
      context.localeName,
    );
    // intl puts a narrow no-break space before AM/PM.
    final match = RegExp(r'^(.*\S)[\s\u00A0\u202F]+(\S+)$').firstMatch(time);
    final clock = match?.group(1) ?? time;
    final period = match?.group(2) ?? '';

    final bus = [
      vehicle?.name,
      vehicle?.nameplate,
    ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
    final done = TripType.values.every(
      (t) => schedule.statusOf(t) == TripStatus.completed,
    );
    final dark = theme.brightness == Brightness.dark;

    return AnimatedContainer(
      duration: Motion.medium,
      decoration: Surfaces.card(
        context,
        radius: Radii.lg,
        // The running duty is outlined: ink on light, lime on dark.
        borderColor: running ? (dark ? AppColors.accent : AppColors.ink) : null,
        borderWidth: running ? 1.5 : 1,
      ),
      padding: const EdgeInsets.all(Gaps.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Start time block.
              Container(
                constraints: const BoxConstraints(minWidth: 58),
                padding: const EdgeInsets.symmetric(
                  horizontal: Gaps.sm,
                  vertical: Gaps.sm,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(Radii.sm),
                ),
                child: Column(
                  children: [
                    Text(
                      clock,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (period.isNotEmpty)
                      Text(
                        period,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              Gaps.w12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      route?.title ?? vehicle?.name ?? '—',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Gaps.h8,
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: Gaps.md,
                            runSpacing: Gaps.xs,
                            children: [
                              if (bus.isNotEmpty)
                                _Meta(
                                  icon: Icons.directions_bus_outlined,
                                  label: bus,
                                ),
                              _Meta(
                                icon: Icons.people_outline_rounded,
                                label: l10n.studentsCount(
                                  schedule.totalStudents,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Gaps.w8,
                        _StatusBadge(running: running, done: done),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Gaps.md),
            child: CustomPaint(
              size: const Size.fromHeight(1),
              painter: _DashedLine(color: theme.colorScheme.outlineVariant),
            ),
          ),
          Row(
            children: [
              for (final (i, type) in TripType.values.indexed) ...[
                if (i > 0) Gaps.w8,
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
        ],
      ),
    );
  }
}

/// "● In progress" (lime), "Completed" or "Upcoming".
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.running, required this.done});

  final bool running;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final (Color bg, Color fg, String label) = running
        ? (AppColors.accent, AppColors.onAccent, l10n.heroInProgress)
        : done
        ? (
            scheme.primaryContainer,
            scheme.onPrimaryContainer,
            l10n.statusCompleted,
          )
        : (
            scheme.surfaceContainer,
            scheme.onSurfaceVariant,
            l10n.todayBadgeUpcoming,
          );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (running) ...[
            PulseDot(color: fg, size: 6),
            const SizedBox(width: 6),
          ] else if (done) ...[
            Icon(Icons.check_rounded, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w800,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        Gaps.w4,
        Text(label, style: theme.textTheme.bodySmall?.copyWith(color: color)),
      ],
    );
  }
}

class _DashedLine extends CustomPainter {
  const _DashedLine({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    for (var x = 0.0; x < size.width; x += 9) {
      canvas.drawLine(Offset(x, 0), Offset(x + 5, 0), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedLine old) => old.color != color;
}

/// "☀ Pickup / Running   (→)": the whole tile is the button.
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
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final enabled =
        !loading && (action == TripAction.start || action == TripAction.resume);
    final running = action == TripAction.resume;

    final statusColor = switch (status) {
      TripStatus.pending => scheme.onSurfaceVariant,
      // On the lime running tile.
      TripStatus.running => AppColors.onAccent,
      TripStatus.completed => scheme.primary,
    };
    final actionLabel = switch (action) {
      TripAction.start => l10n.startTrip,
      TripAction.resume => l10n.continueTrip,
      TripAction.completed => l10n.statusCompleted,
      TripAction.unavailable => l10n.endRunningTripFirst,
    };

    final Widget trailing = loading
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: scheme.onSurfaceVariant,
            ),
          )
        : switch (action) {
            TripAction.start => _Round(
              color: scheme.brightness == Brightness.dark
                  ? scheme.onSurface
                  : AppColors.ink,
              iconColor: scheme.surface,
              icon: Icons.play_arrow_rounded,
            ),
            TripAction.resume => const _Round(
              color: AppColors.ink,
              iconColor: AppColors.accent,
              icon: Icons.arrow_forward_rounded,
            ),
            TripAction.completed => Icon(
              Icons.check_circle_rounded,
              size: 22,
              color: scheme.primary,
            ),
            TripAction.unavailable => Icon(
              Icons.lock_outline_rounded,
              size: 18,
              color: scheme.onSurfaceVariant,
            ),
          };

    return Semantics(
      button: enabled,
      enabled: enabled,
      label: '${type.tripLabel(l10n)}, ${status.label(l10n)}. $actionLabel',
      excludeSemantics: true,
      child: Tooltip(
        message: actionLabel,
        child: Material(
          color: running ? AppColors.accent : scheme.surfaceContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.md),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                Gaps.md,
                Gaps.sm + 2,
                Gaps.sm + 2,
                Gaps.sm + 2,
              ),
              child: Row(
                children: [
                  Icon(
                    type == TripType.pickup
                        ? Icons.wb_sunny_outlined
                        : Icons.nights_stay_outlined,
                    size: 18,
                    color: running
                        ? AppColors.onAccent
                        : scheme.onSurfaceVariant,
                  ),
                  Gaps.w8,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          type.label(l10n),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: running ? AppColors.onAccent : null,
                          ),
                        ),
                        Row(
                          children: [
                            if (status == TripStatus.running) ...[
                              PulseDot(color: statusColor, size: 6),
                              Gaps.w4,
                            ],
                            Flexible(
                              child: Text(
                                status.label(l10n),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: statusColor,
                                  letterSpacing: 0,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  trailing,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Round extends StatelessWidget {
  const _Round({
    required this.color,
    required this.iconColor,
    required this.icon,
  });

  final Color color;
  final Color iconColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 30,
    height: 30,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: Icon(icon, size: 18, color: iconColor),
  );
}
