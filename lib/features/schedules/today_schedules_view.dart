import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../../core/network/app_exception.dart';
import '../../core/network/result.dart';
import '../../core/router/app_router.dart';
import '../../core/services/session_manager.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_avatar.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/theme_toggle_button.dart';
import '../../data/models/duty_schedule.dart';
import '../../data/models/trip_session.dart';
import '../../data/models/trip_type.dart';
import '../sos/sos_widgets.dart';
import '../trip/tracking_permission_flow.dart';
import 'today_schedules_view_model.dart';
import 'widgets/schedule_card.dart';
import 'widgets/today_hero.dart';

class TodaySchedulesView extends StatelessWidget {
  const TodaySchedulesView({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) =>
        TodaySchedulesViewModel(context.read(), context.read(), context.read())
          ..load(),
    child: const _TodayBody(),
  );
}

class _TodayBody extends StatefulWidget {
  const _TodayBody();

  @override
  State<_TodayBody> createState() => _TodayBodyState();
}

class _TodayBodyState extends State<_TodayBody> with WidgetsBindingObserver {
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
    // Statuses may have changed while the app was in the background.
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<TodaySchedulesViewModel>().load();
    }
  }

  /// True while a trip is being opened: a second tap (during the
  /// permission check or the push) must not open a second trip screen.
  bool _opening = false;

  Future<void> _once(Future<void> Function() action) async {
    if (_opening) return;
    _opening = true;
    try {
      await action();
    } finally {
      _opening = false;
    }
  }

  Future<void> _onTripPressed(DutySchedule schedule, TripType type) =>
      _once(() => _startOrResume(schedule, type));

  Future<void> _startOrResume(DutySchedule schedule, TripType type) async {
    final vm = context.read<TodaySchedulesViewModel>();
    final l10n = context.l10n;
    final isResume = vm.actionFor(schedule, type) == TripAction.resume;

    if (!isResume) {
      final confirmed = await showConfirmDialog(
        context,
        title: l10n.startTripConfirmTitle(type.tripLabel(l10n)),
        message: l10n.startTripConfirmMessage,
        confirmLabel: l10n.start,
        icon: Icons.route_rounded,
      );
      if (!confirmed || !mounted) return;
    }
    if (!await ensureTrackingPermissions(context) || !mounted) return;

    unawaited(HapticFeedback.mediumImpact());
    final result = await vm.openTrip(schedule, type);
    if (!mounted || result == null) return;
    switch (result) {
      case Success(:final data):
        await _openTrip(data);
      case Failure(:final error):
        AppToast.show(context, error.describe(l10n), kind: ToastKind.error);
        // "End the running trip first": the view model reloaded; take the
        // driver to the trip that is really running.
        final running = vm.activeTrip;
        if (error is BusinessException &&
            running != null &&
            (running.scheduleId != schedule.id || running.type != type)) {
          await _openTrip(running);
        }
    }
  }

  Future<void> _openTrip(TripSession session) async {
    await context.push(AppRoutes.trip, extra: session);
    if (mounted) await context.read<TodaySchedulesViewModel>().load();
  }

  HeroState? _heroState(TodaySchedulesViewModel vm) {
    final active = vm.activeTrip;
    if (active != null) return HeroRunning(active, vm.activeSchedule);
    final next = vm.nextTrip;
    if (next != null) return HeroNext(next.schedule, next.type);
    return vm.schedules.isEmpty ? null : const HeroDone();
  }

  void _onHeroPressed(HeroState state) => switch (state) {
    HeroRunning(:final session) => _once(() => _openTrip(session)),
    HeroNext(:final schedule, :final type) => _onTripPressed(schedule, type),
    HeroDone() => null,
  };

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TodaySchedulesViewModel>();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final hero = _heroState(vm);
    final heroBusy = switch (hero) {
      HeroNext(:final schedule, :final type) => vm.isStarting(schedule, type),
      _ => false,
    };

    return Scaffold(
      floatingActionButton: AppConfig.sosEnabled ? const SosFab() : null,
      body: RefreshIndicator(
        onRefresh: vm.load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            _TodayAppBar(vm: vm),
            if (hero != null && !vm.isInitialLoading)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  Gaps.lg,
                  Gaps.sm,
                  Gaps.lg,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: AnimatedSwitcher(
                    duration: Motion.reduce(context)
                        ? Duration.zero
                        : Motion.medium,
                    child: TodayHero(
                      key: ValueKey(hero.runtimeType),
                      state: hero,
                      tripsDone: vm.tripsDone,
                      tripsTotal: vm.tripsTotal,
                      busy: heroBusy,
                      onPressed: () => _onHeroPressed(hero),
                    ),
                  ),
                ),
              ),
            if (!vm.isInitialLoading && vm.schedules.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  Gaps.lg,
                  Gaps.md,
                  Gaps.lg,
                  0,
                ),
                sliver: SliverToBoxAdapter(child: _TodayStats(vm: vm)),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                Gaps.lg + 4,
                Gaps.xl,
                Gaps.lg + 4,
                Gaps.md,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          l10n.todaysDuties,
                          style: theme.textTheme.headlineSmall,
                        ),
                        if (vm.schedules.isNotEmpty) ...[
                          Gaps.w8,
                          Container(
                            constraints: const BoxConstraints(minWidth: 26),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${vm.schedules.length}',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: AppColors.onAccent,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (vm.hasBlockedTrips) ...[
                      Gaps.h4,
                      Row(
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 14,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          Gaps.w4,
                          Expanded(
                            child: Text(
                              l10n.endRunningTripFirst,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            ..._content(vm),
            const SliverToBoxAdapter(child: SizedBox(height: Gaps.xxl * 2)),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(TodaySchedulesViewModel vm) {
    final l10n = context.l10n;
    if (vm.isInitialLoading) {
      return const [SliverToBoxAdapter(child: SkeletonList())];
    }
    if (vm.schedules.isEmpty && vm.error != null) {
      final error = vm.error!;
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: ErrorStateView(
            message: error.describe(l10n),
            onRetry: error is ForbiddenException
                ? () => context.read<SessionManager>().signOut()
                : vm.load,
            actionLabel: error is ForbiddenException ? l10n.logout : null,
            actionIcon: error is ForbiddenException
                ? Icons.logout_rounded
                : Icons.refresh_rounded,
          ),
        ),
      ];
    }
    if (vm.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyStateView(
            icon: Icons.event_available_rounded,
            title: l10n.noSchedulesTitle,
            message: l10n.noSchedulesMessage,
          ),
        ),
      ];
    }
    final reduceMotion = Motion.reduce(context);
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: Gaps.lg),
        sliver: SliverList.separated(
          itemCount: vm.schedules.length,
          separatorBuilder: (_, _) => Gaps.h12,
          itemBuilder: (context, i) {
            final schedule = vm.schedules[i];
            final card = ScheduleCard(
              key: ValueKey(schedule.id),
              schedule: schedule,
              actionFor: (t) => vm.actionFor(schedule, t),
              isStarting: (t) => vm.isStarting(schedule, t),
              onTripPressed: (t) => _onTripPressed(schedule, t),
            );
            return reduceMotion
                ? card
                : card
                      .animate(delay: (50 * i.clamp(0, 6)).ms)
                      .fadeIn(duration: Motion.slow, curve: Motion.enter)
                      .slideY(begin: .04, curve: Motion.enter);
          },
        ),
      ),
    ];
  }
}

/// Pinned app bar: logo, "Today", theme switch and avatar. Expanded, it
/// also shows the date and a large greeting that fold into the bar as the
/// list scrolls; a hairline appears once it is collapsed.
class _TodayAppBar extends StatelessWidget {
  const _TodayAppBar({required this.vm});

  final TodaySchedulesViewModel vm;

  static const _toolbar = 64.0;
  static const _expanded = 150.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final user = vm.user;
    final greeting = switch (vm.dayPart) {
      DayPart.morning => l10n.goodMorning,
      DayPart.afternoon => l10n.goodAfternoon,
      DayPart.evening => l10n.goodEvening,
    };
    final name = user?.firstName ?? '';
    final date = DateFormat.MMMMEEEEd(context.localeName).format(vm.today);
    // Ink avatar on light, lime on dark, so it stands out in both.
    final dark = theme.brightness == Brightness.dark;
    final avatarFill = dark ? AppColors.accent : AppColors.primaryDark;
    final avatarInk = dark ? AppColors.onAccent : Colors.white;

    return SliverAppBar(
      pinned: true,
      automaticallyImplyLeading: false,
      toolbarHeight: _toolbar,
      expandedHeight: _expanded,
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleSpacing: Gaps.lg,
      title: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(Radii.sm),
            ),
            child: const Icon(
              Icons.directions_bus_filled_rounded,
              size: 22,
              color: AppColors.onAccent,
            ),
          ),
          Gaps.w12,
          Flexible(
            child: Text(
              l10n.today,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      actions: [
        const ThemeToggleButton(),
        Gaps.w8,
        Tooltip(
          message: l10n.openSettingsTooltip,
          child: Material(
            color: avatarFill,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.push(AppRoutes.settings),
              child: AppAvatar(
                initials: user?.initials ?? '',
                imageUrl: user?.photo,
                radius: 22,
                backgroundColor: avatarFill,
                foregroundColor: avatarInk,
              ),
            ),
          ),
        ),
        Gaps.w16,
      ],
      flexibleSpace: Builder(
        builder: (context) {
          final bar = context
              .dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>();
          final range = bar == null ? 1.0 : bar.maxExtent - bar.minExtent;
          // 1 fully expanded .. 0 collapsed.
          final t = bar == null || range <= 0
              ? 1.0
              : ((bar.currentExtent - bar.minExtent) / range).clamp(0.0, 1.0);
          return Stack(
            fit: StackFit.expand,
            children: [
              PositionedDirectional(
                start: Gaps.lg + 4,
                end: Gaps.lg + 4,
                bottom: Gaps.md,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: Curves.easeIn.transform(t),
                    child: Transform.translate(
                      offset: Offset(0, (1 - t) * 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            date,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          Gaps.h4,
                          Text(
                            name.isEmpty ? greeting : '$greeting, $name',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.headlineLarge,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                start: 0,
                end: 0,
                bottom: 0,
                child: Opacity(
                  opacity: 1 - t,
                  child: Divider(height: 1, color: scheme.outlineVariant),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Three tiles: trips done today, students to carry, and duties.
class _TodayStats extends StatelessWidget {
  const _TodayStats({required this.vm});

  final TodaySchedulesViewModel vm;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final students = vm.schedules.fold(0, (sum, s) => sum + s.totalStudents);
    final tiles = [
      (
        Icons.route_rounded,
        '${vm.tripsDone}/${vm.tripsTotal}',
        l10n.todayStatTrips,
      ),
      (Icons.groups_rounded, '$students', l10n.todayStatStudents),
      (
        Icons.event_note_rounded,
        '${vm.schedules.length}',
        l10n.todayStatDuties,
      ),
    ];
    return Row(
      children: [
        for (final (i, (icon, value, label)) in tiles.indexed) ...[
          if (i > 0) Gaps.w8,
          Expanded(
            child: _StatTile(icon: icon, value: value, label: label),
          ),
        ],
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          Gaps.md + 2,
          Gaps.md + 2,
          Gaps.sm,
          Gaps.md,
        ),
        decoration: Surfaces.card(context, radius: Radii.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 18, color: scheme.onPrimaryContainer),
            ),
            Gaps.h12,
            Text(
              value,
              maxLines: 1,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
