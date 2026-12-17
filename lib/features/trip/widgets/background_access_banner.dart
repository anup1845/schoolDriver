import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/services/permission_service.dart';
import '../../../core/theme/app_colors.dart';

/// Warns while the phone could not bring tracking back on its own after the
/// system closed the app: location is not "All the time" or battery
/// optimisation is on. Tracking still runs while the app is alive; this is
/// about recovering from a kill, a reboot or an app update mid-trip.
///
/// Re-checks whenever the app comes back to the foreground (the driver may
/// have changed the setting in the system settings).
class BackgroundAccessBanner extends StatefulWidget {
  const BackgroundAccessBanner({super.key});

  @override
  State<BackgroundAccessBanner> createState() => _BackgroundAccessBannerState();
}

class _BackgroundAccessBannerState extends State<BackgroundAccessBanner>
    with WidgetsBindingObserver {
  late final PermissionService _permissions = context.read<PermissionService>();
  bool _limited = false;
  bool _fixing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    bool ok;
    try {
      ok = await _permissions.canTrackWithoutScreen();
    } catch (_) {
      return; // no permission plugin (tests, desktop): show nothing
    }
    if (mounted && ok == _limited) setState(() => _limited = !ok);
  }

  Future<void> _fix() async {
    setState(() => _fixing = true);
    try {
      final access = await _permissions.checkLocation();
      if (access != LocationAccess.always) {
        await _permissions.requestLocation();
      }
      if (!await _permissions.isBatteryOptimizationDisabled()) {
        await _permissions.requestDisableBatteryOptimization();
      }
    } finally {
      if (mounted) setState(() => _fixing = false);
      await _check();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_limited) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final color = context.status.warning;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gaps.lg, 0, Gaps.lg, Gaps.md),
      child: Container(
        padding: const EdgeInsets.fromLTRB(Gaps.md, Gaps.md, Gaps.sm, Gaps.md),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(color: color.withValues(alpha: .35)),
        ),
        child: Row(
          children: [
            Icon(Icons.location_disabled_rounded, color: color),
            Gaps.w12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.backgroundLimitedTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    l10n.backgroundLimitedMessage,
                    style: theme.textTheme.bodySmall?.copyWith(color: color),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: _fixing ? null : _fix,
              style: TextButton.styleFrom(foregroundColor: color),
              child: Text(l10n.backgroundLimitedFix),
            ),
          ],
        ),
      ),
    );
  }
}
