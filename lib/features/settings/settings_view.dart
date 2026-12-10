import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n_extensions.dart';
import '../../core/services/permission_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_avatar.dart';
import '../../core/widgets/feedback.dart';
import 'settings_view_model.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => SettingsViewModel(
      context.read(),
      context.read(),
      context.read(),
      context.read(),
    )..refreshPermissions(),
    child: const _SettingsBody(),
  );
}

class _SettingsBody extends StatefulWidget {
  const _SettingsBody();

  @override
  State<_SettingsBody> createState() => _SettingsBodyState();
}

class _SettingsBodyState extends State<_SettingsBody>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back from the system settings page.
    if (state == AppLifecycleState.resumed) {
      context.read<SettingsViewModel>().refreshPermissions();
    }
  }

  Future<void> _logout(SettingsViewModel vm) async {
    final l10n = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l10n.logout,
      message: vm.tripRunning
          ? l10n.logoutTripRunningWarning
          : l10n.logoutConfirm,
      confirmLabel: l10n.logout,
      icon: Icons.logout_rounded,
      color: context.status.danger,
    );
    if (ok) await vm.logout();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SettingsViewModel>();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final user = vm.user;
    final language = vm.currentLanguage(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        padding: const EdgeInsets.all(Gaps.lg),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(Gaps.lg),
              child: Row(
                children: [
                  AppAvatar(
                    initials: user?.initials ?? '',
                    imageUrl: user?.photo,
                    radius: 30,
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.primaryDark,
                  ),
                  Gaps.w16,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? '',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (user?.email != null)
                          Text(
                            user!.email!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          _SectionTitle(l10n.language),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(Gaps.md),
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: 'en', label: Text(l10n.english)),
                  ButtonSegment(value: 'ar', label: Text(l10n.arabic)),
                ],
                selected: {language},
                onSelectionChanged: (s) => vm.setLanguage(s.first),
              ),
            ),
          ),
          _SectionTitle(l10n.permissions),
          Card(
            child: Column(
              children: [
                _PermissionTile(
                  icon: Icons.my_location_rounded,
                  title: l10n.locationAlways,
                  granted: vm.locationAccess == LocationAccess.always,
                  onFix: vm.fixLocation,
                ),
                const Divider(height: 1, indent: 56),
                _PermissionTile(
                  icon: Icons.battery_saver_rounded,
                  title: l10n.batteryOptimization,
                  granted: vm.batteryOk,
                  onFix: vm.fixBattery,
                ),
                const Divider(height: 1, indent: 56),
                _PermissionTile(
                  icon: Icons.notifications_active_rounded,
                  title: l10n.notifications,
                  granted: vm.notificationsOk,
                  onFix: vm.fixNotifications,
                ),
              ],
            ),
          ),
          Gaps.h24,
          OutlinedButton.icon(
            onPressed: () => _logout(vm),
            style: OutlinedButton.styleFrom(
              foregroundColor: context.status.danger,
              side: BorderSide(color: context.status.danger),
              minimumSize: const Size.fromHeight(52),
            ),
            icon: const Icon(Icons.logout_rounded),
            label: Text(l10n.logout),
          ),
        ].animate(interval: 50.ms).fadeIn(duration: 300.ms).slideY(begin: .08),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Gaps.xs, Gaps.xl, Gaps.xs, Gaps.sm),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w800,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.granted,
    required this.onFix,
  });

  final IconData icon;
  final String title;
  final bool granted;
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final color = granted ? context.status.success : context.status.warning;
    return ListTile(
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      onTap: granted ? null : onFix,
      trailing: AnimatedSwitcher(
        duration: 250.ms,
        child: Container(
          key: ValueKey(granted),
          padding: const EdgeInsets.symmetric(
            horizontal: Gaps.sm,
            vertical: Gaps.xs,
          ),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(Radii.sm),
          ),
          child: Text(
            granted ? l10n.granted : l10n.notGranted,
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}
