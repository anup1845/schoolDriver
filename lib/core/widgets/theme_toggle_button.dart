import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n_extensions.dart';
import '../services/theme_controller.dart';
import '../theme/app_colors.dart';

/// Sun / moon button that flips light and dark mode. [onDeep] styles it for
/// the ink header.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key, this.onDeep = false});

  final bool onDeep;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ThemeController>();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return IconButton(
      tooltip: dark ? l10n.switchToLight : l10n.switchToDark,
      onPressed: () => controller.toggle(context),
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        fixedSize: const Size(44, 44),
        backgroundColor: onDeep
            ? Colors.white.withValues(alpha: .12)
            : scheme.surfaceContainerLow,
        foregroundColor: onDeep ? Colors.white : scheme.onSurface,
        side: onDeep ? null : BorderSide(color: scheme.outlineVariant),
      ),
      icon: AnimatedSwitcher(
        duration: Motion.reduce(context) ? Duration.zero : Motion.medium,
        transitionBuilder: (child, a) => RotationTransition(
          turns: Tween(begin: .75, end: 1.0).animate(a),
          child: FadeTransition(opacity: a, child: child),
        ),
        child: Icon(
          dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          key: ValueKey(dark),
          size: 20,
        ),
      ),
    );
  }
}
