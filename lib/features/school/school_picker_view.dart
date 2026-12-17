import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n_extensions.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/language_toggle_button.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/theme_toggle_button.dart';
import '../../data/models/school.dart';
import 'school_picker_view_model.dart';

/// Shown before sign-in: the driver picks country, city and school, and the
/// app then talks to that school's server. Also opened from the login screen
/// to change school; it then pops with `true` once a school was chosen.
class SchoolPickerView extends StatelessWidget {
  const SchoolPickerView({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => SchoolPickerViewModel(context.read())..load(),
    child: const _PickerBody(),
  );
}

class _PickerBody extends StatelessWidget {
  const _PickerBody();

  Future<void> _choose(BuildContext context, School school) async {
    final saved = await context.read<SchoolPickerViewModel>().selectSchool(
      school,
    );
    if (!saved || !context.mounted) return;
    unawaited(HapticFeedback.lightImpact());
    if (Navigator.canPop(context)) {
      context.pop(true);
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SchoolPickerViewModel>();
    final theme = Theme.of(context);
    final firstStep = vm.step == SchoolStep.country;

    return PopScope(
      // The phone's back button goes one step back first.
      canPop: firstStep,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) vm.back();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AppColors.primaryDark,
          body: DecoratedBox(
            decoration: const BoxDecoration(gradient: AppColors.screenGradient),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(
                  vm: vm,
                  onBack: !firstStep
                      ? vm.back
                      : Navigator.canPop(context)
                      ? () => context.pop()
                      : null,
                ),
                Expanded(
                  child: Material(
                    color: theme.scaffoldBackgroundColor,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(Radii.xl),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: AnimatedSwitcher(
                      duration: Motion.reduce(context)
                          ? Duration.zero
                          : Motion.medium,
                      child: _StepList(
                        // A new step starts with an empty search field.
                        key: ValueKey(vm.step),
                        vm: vm,
                        step: vm.step,
                        onSchool: (school) => _choose(context, school),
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

/// Back, theme and language, what to choose now, and the progress.
class _Header extends StatelessWidget {
  const _Header({required this.vm, required this.onBack});

  final SchoolPickerViewModel vm;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final path = [?vm.country?.name, ?vm.city?.name].join(' · ');
    final step = vm.step.index + 1;
    final steps = SchoolStep.values.length;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          Gaps.xl,
          Gaps.md,
          Gaps.lg,
          Gaps.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (onBack != null)
                  IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .backButtonTooltip,
                    onPressed: onBack,
                    style: IconButton.styleFrom(
                      fixedSize: const Size(44, 44),
                      backgroundColor: Colors.white.withValues(alpha: .12),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.arrow_back_rounded, size: 22),
                  )
                else
                  const AppLogo(size: 44),
                const Spacer(),
                const ThemeToggleButton(onDeep: true),
                Gaps.w8,
                const LanguageToggleButton(),
              ],
            ),
            Gaps.h24,
            Semantics(
              header: true,
              liveRegion: true,
              child: Text(
                switch (vm.step) {
                  SchoolStep.country => l10n.chooseCountry,
                  SchoolStep.city => l10n.chooseCity,
                  SchoolStep.school => l10n.chooseSchool,
                },
                style: theme.textTheme.displaySmall?.copyWith(
                  color: Colors.white,
                ),
              ),
            ),
            Gaps.h8,
            Text(
              path.isEmpty ? l10n.chooseSchoolIntro : path,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: Colors.white.withValues(alpha: .72),
              ),
            ),
            Gaps.h16,
            Semantics(
              label: l10n.stepOf(step, steps),
              child: Row(
                children: [
                  for (var i = 0; i < steps; i++) ...[
                    if (i > 0) Gaps.w8,
                    Expanded(
                      child: AnimatedContainer(
                        duration: Motion.medium,
                        height: 5,
                        decoration: BoxDecoration(
                          color: i < step
                              ? AppColors.accent
                              : Colors.white.withValues(alpha: .18),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepList extends StatelessWidget {
  const _StepList({
    super.key,
    required this.vm,
    required this.step,
    required this.onSchool,
  });

  final SchoolPickerViewModel vm;

  /// The step this list was built for. It differs from the view model's
  /// only while the old list fades out.
  final SchoolStep step;
  final ValueChanged<School> onSchool;

  /// Short lists need no search field.
  static const _searchFrom = 8;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final error = vm.error;
    if (vm.isBusy) return const SkeletonList(itemCount: 5, itemHeight: 68);
    if (error != null) {
      return _centered(
        ErrorStateView(message: error.describe(l10n), onRetry: vm.load),
      );
    }
    if (vm.total == 0) {
      return _centered(
        EmptyStateView(
          icon: Icons.search_off_rounded,
          title: switch (step) {
            SchoolStep.country => l10n.noCountries,
            SchoolStep.city => l10n.noCities,
            SchoolStep.school => l10n.noSchools,
          },
          action: step == SchoolStep.country
              ? FilledButton.tonalIcon(
                  onPressed: vm.load,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(l10n.retry),
                )
              : FilledButton.tonalIcon(
                  onPressed: vm.back,
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: Text(
                    step == SchoolStep.city
                        ? l10n.chooseCountry
                        : l10n.chooseCity,
                  ),
                ),
        ),
      );
    }

    final tiles = switch (step) {
      SchoolStep.country => [
        for (final c in vm.countries)
          _Tile(
            key: ValueKey(c.id),
            title: c.name,
            imageUrl: c.flagUrl,
            icon: Icons.public_rounded,
            onTap: () => vm.selectCountry(c),
          ),
      ],
      SchoolStep.city => [
        for (final c in vm.cities)
          _Tile(
            key: ValueKey(c.id),
            title: c.name,
            icon: Icons.location_city_rounded,
            onTap: () => vm.selectCity(c),
          ),
      ],
      SchoolStep.school => [
        for (final s in vm.schools)
          _Tile(
            key: ValueKey(s.id),
            title: s.name,
            subtitle: Uri.parse(s.baseUrl).host,
            imageUrl: s.logoUrl,
            icon: Icons.school_rounded,
            onTap: () => onSchool(s),
          ),
      ],
    };

    return Column(
      children: [
        if (vm.total >= _searchFrom)
          Padding(
            padding: const EdgeInsets.fromLTRB(Gaps.lg, Gaps.lg, Gaps.lg, 0),
            child: TextField(
              onChanged: vm.search,
              autocorrect: false,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.search,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
        Expanded(
          child: tiles.isEmpty
              ? _centered(
                  EmptyStateView(
                    icon: Icons.search_off_rounded,
                    title: l10n.noMatches,
                  ),
                )
              : ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                    Gaps.lg,
                    Gaps.lg,
                    Gaps.lg,
                    Gaps.lg + MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: tiles.length,
                  separatorBuilder: (_, _) => Gaps.h12,
                  itemBuilder: (_, i) => tiles[i],
                ),
        ),
      ],
    );
  }

  /// Scrolls when the keyboard or large text leaves too little room.
  Widget _centered(Widget child) =>
      Center(child: SingleChildScrollView(child: child));
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.imageUrl,
  });

  final String title;
  final String? subtitle;
  final String? imageUrl;

  /// Shown without an image, or while it loads.
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fallback = Icon(icon, size: 24, color: scheme.primary);
    final url = imageUrl;
    return Semantics(
      button: true,
      child: Material(
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 68),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Gaps.lg,
                vertical: Gaps.md,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: url == null || url.isEmpty
                        ? fallback
                        : Image.network(
                            url,
                            fit: BoxFit.contain,
                            excludeFromSemantics: true,
                            errorBuilder: (_, _, _) => fallback,
                            frameBuilder: (_, child, frame, sync) =>
                                frame == null && !sync ? fallback : child,
                          ),
                  ),
                  Gaps.w16,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Gaps.w8,
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
