import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shimmer/shimmer.dart';

import '../l10n/l10n_extensions.dart';
import '../theme/app_colors.dart';

/// Friendly illustration-style empty / info state.
class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.color,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tint = color ?? theme.colorScheme.primary;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Gaps.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children:
              [
                    Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            color: tint.withValues(alpha: .1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(icon, size: 44, color: tint),
                        )
                        .animate()
                        .scale(duration: 500.ms, curve: Curves.easeOutBack)
                        .then()
                        .shimmer(
                          duration: 1200.ms,
                          color: tint.withValues(alpha: .25),
                        ),
                    Gaps.h24,
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (message != null) ...[
                      Gaps.h8,
                      Text(
                        message!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (action != null) ...[Gaps.h24, action!],
                  ]
                  .animate(interval: 60.ms)
                  .fadeIn(duration: 350.ms)
                  .slideY(begin: .15),
        ),
      ),
    );
  }
}

/// Error state with a retry button.
class ErrorStateView extends StatelessWidget {
  const ErrorStateView({
    super.key,
    required this.message,
    this.onRetry,
    this.actionLabel,
    this.actionIcon = Icons.refresh_rounded,
  });

  final String message;
  final VoidCallback? onRetry;
  final String? actionLabel;
  final IconData actionIcon;

  @override
  Widget build(BuildContext context) => EmptyStateView(
    icon: Icons.wifi_tethering_error_rounded,
    color: context.status.danger,
    title: message,
    action: onRetry == null
        ? null
        : FilledButton.tonalIcon(
            onPressed: onRetry,
            icon: Icon(actionIcon),
            label: Text(actionLabel ?? context.l10n.retry),
          ),
  );
}

/// Skeleton placeholder shown while a list loads.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.itemCount = 3, this.itemHeight = 180});

  final int itemCount;
  final double itemHeight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Shimmer.fromColors(
      baseColor: scheme.surfaceContainerHighest,
      highlightColor: scheme.surfaceContainerLow,
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        padding: const EdgeInsets.all(Gaps.lg),
        itemCount: itemCount,
        separatorBuilder: (_, _) => Gaps.h16,
        itemBuilder: (_, _) => Container(
          height: itemHeight,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(Radii.lg),
          ),
        ),
      ),
    );
  }
}
