import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/route_student.dart';

/// The school end of the trip: pickup checks everyone still on the bus out
/// on arrival; drop checks everyone in before leaving.
class SchoolActionCard extends StatelessWidget {
  const SchoolActionCard({
    super.key,
    required this.action,
    required this.count,
    required this.busy,
    required this.onPressed,
    this.schoolName,
  });

  final StudentAction action;
  final int count;
  final bool busy;
  final String? schoolName;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final checkOut = action == StudentAction.checkOut;
    final color = checkOut ? context.status.info : context.status.success;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Gaps.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(Radii.sm),
                  ),
                  child: Icon(Icons.school_rounded, color: color),
                ),
                Gaps.w12,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        [
                          l10n.atSchool,
                          if (schoolName != null && schoolName!.isNotEmpty)
                            schoolName!,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        checkOut
                            ? l10n.schoolPickupMessage(count)
                            : l10n.schoolDropMessage(count),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Gaps.h12,
            FilledButton.icon(
              onPressed: busy ? null : onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: color,
                foregroundColor: context.status.onFill(color),
                minimumSize: const Size.fromHeight(48),
              ),
              icon: busy
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: context.status.onFill(color),
                      ),
                    )
                  : Icon(checkOut ? Icons.logout_rounded : Icons.login_rounded),
              label: Text(action.allLabel(l10n, count)),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: .08);
  }
}

/// Warns that the phone clock is off, so GPS points may not move the bus.
class ClockWarningBanner extends StatelessWidget {
  const ClockWarningBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final color = context.status.warning;
    return Container(
      padding: const EdgeInsets.all(Gaps.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(color: color.withValues(alpha: .35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.schedule_rounded, color: color),
          Gaps.w12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.clockWrongTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  l10n.clockWrongMessage,
                  style: theme.textTheme.bodySmall?.copyWith(color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn().shakeX(hz: 3, amount: 3, duration: 400.ms);
  }
}
