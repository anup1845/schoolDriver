import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n_extensions.dart';
import '../../core/services/permission_service.dart';
import '../../core/services/theme_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_avatar.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/pulse_dot.dart';
import '../../data/models/driver_user.dart';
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
    final themeController = context.watch<ThemeController>();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final language = vm.currentLanguage(context);
    final permissions = [
      vm.locationAccess == LocationAccess.always,
      vm.batteryOk,
      vm.notificationsOk,
    ];
    final granted = permissions.where((g) => g).length;

    final children = <Widget>[
      _ProfileCard(user: vm.user, tripRunning: vm.tripRunning),
      _SectionTitle(l10n.appearance),
      Row(
        children: [
          for (final (i, (mode, icon, label)) in [
            (ThemeMode.system, Icons.brightness_auto_rounded, l10n.themeSystem),
            (ThemeMode.light, Icons.light_mode_rounded, l10n.themeLight),
            (ThemeMode.dark, Icons.dark_mode_rounded, l10n.themeDark),
          ].indexed) ...[
            if (i > 0) Gaps.w8,
            Expanded(
              child: _ChoiceTile(
                selected: themeController.mode == mode,
                leading: Icon(icon, size: 22),
                label: label,
                onTap: () => themeController.setMode(mode),
              ),
            ),
          ],
        ],
      ),
      _SectionTitle(l10n.language),
      Row(
        children: [
          for (final (i, (code, badge, label)) in [
            ('en', 'EN', l10n.english),
            ('ar', 'ع', l10n.arabic),
          ].indexed) ...[
            if (i > 0) Gaps.w8,
            Expanded(
              child: _ChoiceTile(
                selected: language == code,
                leading: Text(
                  badge,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
                label: label,
                onTap: () => vm.setLanguage(code),
              ),
            ),
          ],
        ],
      ),
      _SectionTitle(l10n.permissions),
      Container(
        decoration: Surfaces.card(context, color: _cardColor(context)),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              _PermissionSummary(granted: granted, total: permissions.length),
              const Divider(height: 1),
              _PermissionTile(
                icon: Icons.my_location_rounded,
                title: l10n.locationAlways,
                granted: permissions[0],
                onFix: vm.fixLocation,
              ),
              const Divider(height: 1, indent: 68),
              _PermissionTile(
                icon: Icons.battery_charging_full_rounded,
                title: l10n.batteryOptimization,
                granted: permissions[1],
                onFix: vm.fixBattery,
              ),
              const Divider(height: 1, indent: 68),
              _PermissionTile(
                icon: Icons.notifications_active_rounded,
                title: l10n.notifications,
                granted: permissions[2],
                onFix: vm.fixNotifications,
              ),
            ],
          ),
        ),
      ),
      Gaps.h32,
      _LogoutButton(name: vm.user?.name, onPressed: () => _logout(vm)),
    ];

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            toolbarHeight: 64,
            scrolledUnderElevation: 0,
            surfaceTintColor: Colors.transparent,
            backgroundColor: theme.scaffoldBackgroundColor,
            titleSpacing: Navigator.of(context).canPop() ? 0 : Gaps.lg,
            title: Text(
              l10n.settings,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              Gaps.lg,
              Gaps.xs,
              Gaps.lg,
              Gaps.xxl + MediaQuery.paddingOf(context).bottom,
            ),
            sliver: SliverList.list(
              children: Motion.reduce(context)
                  ? children
                  : children
                        .animate(interval: 30.ms)
                        .fadeIn(duration: Motion.slow, curve: Motion.enter)
                        .slideY(begin: .04, curve: Motion.enter),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cards are white on the paper background, a lifted surface in dark.
Color _cardColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? Theme.of(context).colorScheme.surfaceContainerLow
    : Colors.white;

/// Ink hero: avatar with a lime ring, name, email, role and trip state.
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.user, required this.tripRunning});

  final DriverUser? user;
  final bool tripRunning;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final contact = [
      user?.email,
      user?.phone,
    ].whereType<String>().where((s) => s.isNotEmpty).firstOrNull;
    return Container(
      decoration: Surfaces.hero(context, radius: Radii.lg),
      padding: const EdgeInsets.all(Gaps.xl - 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.accent, width: 2),
            ),
            child: AppAvatar(
              initials: user?.initials ?? '',
              imageUrl: user?.photo,
              radius: 30,
              backgroundColor: AppColors.accent,
              foregroundColor: AppColors.onAccent,
            ),
          ),
          Gaps.w16,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.name ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (contact != null)
                  Text(
                    contact,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: .7),
                    ),
                  ),
                Gaps.h8,
                Wrap(
                  spacing: Gaps.sm,
                  runSpacing: Gaps.xs,
                  children: [
                    _HeroChip(
                      icon: Icons.directions_bus_rounded,
                      label: l10n.settingsDriverRole,
                    ),
                    if (tripRunning)
                      _HeroChip(label: l10n.tripInProgress, live: true),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.label, this.icon, this.live = false});

  final String label;
  final IconData? icon;
  final bool live;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: ShapeDecoration(
      color: live ? AppColors.accent : Colors.white.withValues(alpha: .1),
      shape: const StadiumBorder(),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (live)
          PulseDot(
            color: AppColors.onAccent,
            size: 7,
            animate: !Motion.reduce(context),
          )
        else if (icon != null) ...[
          Icon(icon, size: 14, color: AppColors.accent),
          Gaps.w4,
        ],
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: live ? AppColors.onAccent : Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

/// A big tappable option: ink when picked in light mode, lime in dark,
/// with a check badge.
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.selected,
    required this.leading,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final Widget leading;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final fill = selected
        ? (dark ? AppColors.accent : AppColors.primaryDark)
        : _cardColor(context);
    final ink = selected
        ? (dark ? AppColors.onAccent : Colors.white)
        : scheme.onSurface;
    final bubble = selected
        ? (dark ? AppColors.onAccent : AppColors.accent)
        : (dark ? scheme.surfaceContainerHigh : Swatches.limeSoft);
    final onBubble = selected
        ? (dark ? AppColors.accent : AppColors.onAccent)
        : (dark ? AppColors.accent : AppColors.primaryDark);
    final duration = Motion.reduce(context) ? Duration.zero : Motion.medium;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: duration,
        curve: Motion.enter,
        decoration: Surfaces.card(
          context,
          radius: Radii.md,
          color: fill,
          borderColor: selected ? fill : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(Radii.md),
            onTap: selected ? null : onTap,
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Gaps.md,
                    Gaps.lg,
                    Gaps.md,
                    Gaps.md,
                  ),
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: duration,
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: bubble,
                          shape: BoxShape.circle,
                        ),
                        child: IconTheme.merge(
                          data: IconThemeData(color: onBubble),
                          child: DefaultTextStyle.merge(
                            style: TextStyle(color: onBubble),
                            child: leading,
                          ),
                        ),
                      ),
                      Gaps.h8,
                      AnimatedDefaultTextStyle(
                        duration: duration,
                        style: theme.textTheme.labelLarge!.copyWith(
                          color: ink,
                          fontWeight: FontWeight.w800,
                        ),
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                PositionedDirectional(
                  top: Gaps.sm,
                  end: Gaps.sm,
                  child: AnimatedScale(
                    scale: selected ? 1 : 0,
                    duration: duration,
                    curve: Curves.easeOutBack,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: dark ? AppColors.onAccent : AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: dark ? AppColors.accent : AppColors.onAccent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(
      Gaps.xs,
      Gaps.xl,
      Gaps.xs,
      Gaps.md,
    ),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w800),
    ),
  );
}

/// "2 of 3 allowed" with a ring, at the top of the permissions card.
class _PermissionSummary extends StatelessWidget {
  const _PermissionSummary({required this.granted, required this.total});

  final int granted;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final allSet = granted == total;
    final color = allSet ? context.status.success : context.status.warning;
    return Padding(
      padding: const EdgeInsets.all(Gaps.lg),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            height: 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(end: total == 0 ? 0 : granted / total),
                  duration: Motion.reduce(context)
                      ? Duration.zero
                      : Motion.slow,
                  curve: Motion.enter,
                  builder: (_, v, _) => CircularProgressIndicator(
                    value: v,
                    strokeWidth: 4,
                    strokeCap: StrokeCap.round,
                    color: color,
                    backgroundColor: color.withValues(alpha: .15),
                  ),
                ),
                Icon(
                  allSet ? Icons.verified_user_rounded : Icons.shield_outlined,
                  size: 18,
                  color: color,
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
                  l10n.permissionsSummary(granted, total),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  allSet
                      ? l10n.permissionsAllSet
                      : l10n.permissionsNeedAttention,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final success = context.status.success;
    final warning = context.status.warning;
    return ListTile(
      contentPadding: const EdgeInsetsDirectional.fromSTEB(
        Gaps.lg,
        Gaps.xs,
        Gaps.md,
        Gaps.xs,
      ),
      leading: AnimatedContainer(
        duration: Motion.medium,
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: granted
              ? (dark ? scheme.surfaceContainerHigh : Swatches.limeSoft)
              : warning.withValues(alpha: .14),
          borderRadius: BorderRadius.circular(Radii.sm),
        ),
        child: Icon(
          icon,
          size: 20,
          color: granted
              ? (dark ? AppColors.accent : AppColors.primaryDark)
              : warning,
        ),
      ),
      title: Text(
        title,
        style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: granted
          ? null
          : Text(
              l10n.notGranted,
              style: theme.textTheme.bodySmall?.copyWith(color: warning),
            ),
      onTap: granted ? null : onFix,
      trailing: AnimatedSwitcher(
        duration: Motion.medium,
        transitionBuilder: (child, a) => ScaleTransition(
          scale: a,
          child: FadeTransition(opacity: a, child: child),
        ),
        child: granted
            ? Row(
                key: const ValueKey(true),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_rounded, size: 18, color: success),
                  Gaps.w4,
                  Text(
                    l10n.granted,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              )
            : FilledButton(
                key: const ValueKey(false),
                onPressed: onFix,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: Gaps.lg),
                  textStyle: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                child: Text(l10n.permissionAllow),
              ),
      ),
    );
  }
}

/// Log out: red tint with a solid icon, readable in both themes (the
/// danger color itself is lighter in dark mode).
class _LogoutButton extends StatelessWidget {
  const _LogoutButton({required this.onPressed, this.name});

  final VoidCallback onPressed;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final dark = theme.brightness == Brightness.dark;
    final danger = context.status.danger;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radii.lg),
      side: BorderSide(color: danger.withValues(alpha: dark ? .4 : .28)),
    );
    return Semantics(
      button: true,
      label: l10n.logout,
      excludeSemantics: true,
      child: Material(
        color: danger.withValues(alpha: dark ? .14 : .07),
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          splashColor: danger.withValues(alpha: .12),
          highlightColor: danger.withValues(alpha: .06),
          child: Padding(
            padding: const EdgeInsets.all(Gaps.md + 2),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: danger,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.logout_rounded,
                    size: 20,
                    color: context.status.onFill(danger),
                  ),
                ),
                Gaps.w12,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.logout,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: danger,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (name != null && name!.isNotEmpty)
                        Text(
                          l10n.logoutSubtitle(name!),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: danger),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
