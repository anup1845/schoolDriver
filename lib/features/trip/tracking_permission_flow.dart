import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n_extensions.dart';
import '../../core/services/permission_service.dart';
import '../../core/storage/app_preferences.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/feedback.dart';

/// Walks the driver through everything background GPS needs:
/// location ("all the time"), notifications (Android 13+) and, once,
/// battery optimisation. Returns `true` when tracking can run.
Future<bool> ensureTrackingPermissions(BuildContext context) async {
  final permissions = context.read<PermissionService>();
  final prefs = context.read<AppPreferences>();
  final l10n = context.l10n;

  var access = await permissions.checkLocation();
  if (!context.mounted) return false;

  if (access == LocationAccess.serviceDisabled) {
    final open = await showConfirmDialog(
      context,
      title: l10n.permissionLocationTitle,
      message: l10n.locationServiceDisabled,
      confirmLabel: l10n.openSettings,
      icon: Icons.location_off_rounded,
      color: context.status.warning,
    );
    if (open) await permissions.openLocationSettings();
    return false;
  }

  if (access == LocationAccess.deniedForever) {
    final open = await showConfirmDialog(
      context,
      title: l10n.permissionLocationTitle,
      message: l10n.permissionDeniedForever,
      confirmLabel: l10n.openSettings,
      icon: Icons.location_disabled_rounded,
      color: context.status.warning,
    );
    if (open) await permissions.openAppSettings();
    return false;
  }

  if (access != LocationAccess.always) {
    final proceed = await showConfirmDialog(
      context,
      title: l10n.permissionLocationTitle,
      message: l10n.permissionLocationMessage,
      confirmLabel: l10n.allow,
      icon: Icons.my_location_rounded,
    );
    if (!proceed) return access.canTrack;
    access = await permissions.requestLocation();
    if (!context.mounted) return false;
  }

  if (!access.canTrack) {
    AppToast.show(
      context,
      l10n.permissionLocationMessage,
      kind: ToastKind.error,
    );
    return false;
  }
  if (access == LocationAccess.whileInUse) {
    AppToast.show(context, l10n.permissionWhileInUseOnly);
  }

  await permissions.requestNotifications();
  if (!context.mounted) return true;

  if (!prefs.batteryPromptShown &&
      !await permissions.isBatteryOptimizationDisabled()) {
    await prefs.setBatteryPromptShown();
    if (!context.mounted) return true;
    final allow = await showConfirmDialog(
      context,
      title: l10n.batteryTitle,
      message: l10n.batteryMessage,
      confirmLabel: l10n.allow,
      icon: Icons.battery_charging_full_rounded,
      color: context.status.success,
    );
    if (allow) await permissions.requestDisableBatteryOptimization();
  }
  return true;
}
