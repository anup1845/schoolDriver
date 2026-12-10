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
import '../../core/widgets/pulse_dot.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/duty_schedule.dart';
import '../../data/models/trip_session.dart';
import '../../data/models/trip_type.dart';
import '../sos/sos_widgets.dart';
import '../trip/tracking_permission_flow.dart';
import 'today_schedules_view_model.dart';
import 'widgets/schedule_card.dart';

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

  Future<void> _onTripPressed(DutySchedule schedule, TripType type) async {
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

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TodaySchedulesViewModel>();
    final l10n = context.l10n;

    return Scaffold(
      floatingActionButton: AppConfig.sosEnabled ? const SosFab() : null,
      body: RefreshIndicator(
        onRefresh: vm.load,
        edgeOffset: 120,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            _Header(vm: vm),
            if (vm.activeTrip != null)
              SliverToBoxAdapter(
                child: _ActiveTripBanner(
                  session: vm.activeTrip!,
                  routeTitle: vm.activeSchedule?.route?.title,
                  onTap: () => _openTrip(vm.activeTrip!),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                Gaps.lg,
                Gaps.lg,
                Gaps.lg,
                Gaps.sm,
              ),
              sliver: SliverToBoxAdapter(
                child: Text(
                  l10n.todaysDuties,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            ..._content(vm),
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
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
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: Gaps.lg),
        sliver: SliverList.separated(
          itemCount: vm.schedules.length,
          separatorBuilder: (_, _) => Gaps.h16,
          itemBuilder: (context, i) {
            final schedule = vm.schedules[i];
            return ScheduleCard(
                  schedule: schedule,
                  actionFor: (t) => vm.actionFor(schedule, t),
                  isStarting: (t) => vm.isStarting(schedule, t),
                  onTripPressed: (t) => _onTripPressed(schedule, t),
                )
                .animate(delay: (80 * i).ms)
                .fadeIn(duration: 400.ms)
                .slideY(begin: .12, curve: Curves.easeOutCubic);
          },
        ),
      ),
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.vm});

  final TodaySchedulesViewModel vm;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final greeting = switch (vm.dayPart) {
      DayPart.morning => l10n.goodMorning,
      DayPart.afternoon => l10n.goodAfternoon,
      DayPart.evening => l10n.goodEvening,
    };
    final user = vm.user;
    final name = user?.firstName ?? '';
    final date = DateFormat.MMMMEEEEd(context.localeName).format(vm.today);

    return SliverToBoxAdapter(
      child: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.brandGradient,
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(Radii.xl),
          ),
        ),
        padding: EdgeInsets.fromLTRB(
          Gaps.xl,
          MediaQuery.of(context).padding.top + Gaps.lg,
          Gaps.lg,
          Gaps.xl,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    date,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                  Gaps.h4,
                  Text(
                    name.isEmpty ? greeting : '$greeting, $name',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ].animate(interval: 80.ms).fadeIn().slideX(begin: -.05),
              ),
            ),
            Material(
              color: Colors.white.withValues(alpha: .15),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => context.push(AppRoutes.settings),
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: AppAvatar(
                    initials: user?.initials ?? '',
                    imageUrl: user?.photo,
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.primaryDark,
                  ),
                ),
              ),
            ).animate().scale(delay: 200.ms, curve: Curves.easeOutBack),
          ],
        ),
      ),
    );
  }
}

class _ActiveTripBanner extends StatelessWidget {
  const _ActiveTripBanner({
    required this.session,
    required this.onTap,
    this.routeTitle,
  });

  final TripSession session;
  final VoidCallback onTap;

  /// Which run is going, when the driver has several today.
  final String? routeTitle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gaps.lg, Gaps.lg, Gaps.lg, 0),
      child: Material(
        color: AppColors.success,
        borderRadius: BorderRadius.circular(Radii.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.lg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(Gaps.lg),
            child: Row(
              children: [
                const PulseDot(color: Colors.white, size: 10),
                Gaps.w12,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${l10n.tripInProgress} · ${session.type.tripLabel(l10n)}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        routeTitle ??
                            session.route?.title ??
                            l10n.tripInProgressSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: Colors.white,
                      size: 18,
                    )
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .moveX(begin: 0, end: 4, duration: 700.ms),
              ],
            ),
          ),
        ),
      ),
    ).animate().fadeIn().slideY(begin: -.2, curve: Curves.easeOutBack);
  }
}
