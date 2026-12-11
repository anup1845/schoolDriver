import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../trip_view_model.dart';

/// "All 6 · Waiting 2 · Done 4": a sliding pill control above the list.
class StudentFilterBar extends StatelessWidget {
  const StudentFilterBar({
    super.key,
    required this.value,
    required this.counts,
    required this.onChanged,
  });

  final StudentFilter value;
  final Map<StudentFilter, int> counts;
  final ValueChanged<StudentFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final selectedBg = dark ? scheme.surfaceContainerHighest : Colors.white;
    final duration = Motion.reduce(context) ? Duration.zero : Motion.medium;

    String label(StudentFilter f) => switch (f) {
      StudentFilter.all => l10n.filterAll,
      StudentFilter.waiting => l10n.filterWaiting,
      StudentFilter.done => l10n.filterDone,
    };

    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: dark ? scheme.surfaceContainerLow : scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(Radii.md),
        border: dark ? Border.all(color: scheme.outlineVariant) : null,
      ),
      child: Row(
        children: [
          for (final f in StudentFilter.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: f == value,
                label: '${label(f)}, ${counts[f] ?? 0}',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(f),
                  child: AnimatedContainer(
                    duration: duration,
                    curve: Motion.enter,
                    decoration: BoxDecoration(
                      color: f == value ? selectedBg : Colors.transparent,
                      borderRadius: BorderRadius.circular(Radii.sm),
                      boxShadow: f == value && !dark ? Surfaces.shadow : null,
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            label(f),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: f == value
                                  ? scheme.onSurface
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Gaps.w4,
                        AnimatedContainer(
                          duration: duration,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: f == value
                                ? scheme.primary
                                : scheme.onSurfaceVariant.withValues(
                                    alpha: .14,
                                  ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${counts[f] ?? 0}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              letterSpacing: 0,
                              color: f == value
                                  ? scheme.onPrimary
                                  : scheme.onSurfaceVariant,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
