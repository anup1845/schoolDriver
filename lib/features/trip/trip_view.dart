import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../../core/network/app_exception.dart';
import '../../core/network/result.dart';
import '../../core/services/location_source.dart';
import '../../core/services/permission_service.dart';
import '../../core/services/server_clock.dart';
import '../../core/services/trip_tracking_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/route_student.dart';
import '../../data/models/trip_session.dart';
import '../../data/models/trip_type.dart';
import '../sos/sos_widgets.dart';
import 'tracking_permission_flow.dart';
import 'trip_view_model.dart';
import 'widgets/school_action_card.dart';
import 'widgets/stop_section.dart';
import 'widgets/trip_header.dart';
import 'widgets/trip_map_card.dart';
import 'widgets/trip_sheets.dart';

class TripView extends StatelessWidget {
  const TripView({super.key, required this.session});

  final TripSession session;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => TripViewModel(
      session: session,
      students: context.read(),
      trips: context.read(),
      tracking: context.read(),
    )..load(),
    child: const _TripBody(),
  );
}

class _TripBody extends StatefulWidget {
  const _TripBody();

  @override
  State<_TripBody> createState() => _TripBodyState();
}

class _TripBodyState extends State<_TripBody> with WidgetsBindingObserver {
  late final TripViewModel _vm = context.read<TripViewModel>();
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _vm.addListener(_onViewModelChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _startTracking());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _vm.removeListener(_onViewModelChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      // Guardians may have added "not riding today" notes meanwhile.
      _vm.load();
      context.read<TripTrackingService>().flush();
    }
  }

  Future<void> _startTracking() async {
    final l10n = context.l10n;
    final tracking = context.read<TripTrackingService>();
    // Resuming a trip after the app was killed: permissions may be gone.
    if (!tracking.isTracking) {
      final access = await context.read<PermissionService>().checkLocation();
      if (!access.canTrack && mounted) await ensureTrackingPermissions(context);
    }
    if (!mounted) return;
    await _vm.startTracking(
      TrackingNotification(
        title: l10n.tripInProgress,
        text: _vm.session.route?.title ?? l10n.gpsLive,
      ),
    );
  }

  void _onViewModelChanged() {
    if (_vm.endedRemotely && !_closing) {
      _closing = true;
      AppToast.show(context, context.l10n.tripEndedByServer);
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _mark(RouteStudent student, StudentAction action) async {
    String? note;
    if (action == StudentAction.absent) {
      note = await showAbsentSheet(context, student.fullName);
      if (note == null || !mounted) return;
    }
    _showError(await _vm.mark(student, action, note: note));
  }

  Future<void> _markStop(StopGroup group, StudentAction action) async {
    unawaited(HapticFeedback.mediumImpact());
    _showError(await _vm.markStop(group, action));
  }

  /// The bulk action at school. Confirmed first: every guardian gets a push.
  Future<void> _markEveryone() async {
    final l10n = context.l10n;
    final count = _vm.schoolTargets.length;
    final checkOut = _vm.schoolAction == StudentAction.checkOut;
    final confirmed = await showConfirmDialog(
      context,
      title: checkOut
          ? l10n.checkOutAllConfirmTitle(count)
          : l10n.checkInAllConfirmTitle(count),
      message: checkOut
          ? l10n.checkOutAllConfirmMessage
          : l10n.checkInAllConfirmMessage,
      confirmLabel: _vm.schoolAction.label(l10n),
      icon: Icons.school_rounded,
    );
    if (!confirmed || !mounted) return;
    unawaited(HapticFeedback.mediumImpact());
    _showError(await _vm.markEveryone());
  }

  void _showError(AppException? error) {
    if (error == null || !mounted) return;
    AppToast.show(context, error.describe(context.l10n), kind: ToastKind.error);
  }

  Future<void> _endTrip() async {
    final l10n = context.l10n;
    final unmarked = _vm.unmarkedCount;
    // On a drop a child still checked in may still be on the bus.
    final onBus = _vm.type == TripType.drop ? _vm.onBusCount : 0;
    final warnings = [
      if (onBus > 0) l10n.endTripDropOnBusWarning(onBus),
      if (unmarked > onBus) l10n.endTripUnmarkedWarning(unmarked - onBus),
    ];
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.endTripConfirmTitle,
      message: l10n.endTripConfirmMessage,
      confirmLabel: l10n.endTrip,
      icon: Icons.flag_rounded,
      color: context.status.danger,
      extra: warnings.isEmpty
          ? null
          : Text(
              warnings.join('\n'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.status.warning,
                fontWeight: FontWeight.w700,
              ),
            ),
    );
    if (!confirmed || !mounted) return;

    unawaited(HapticFeedback.heavyImpact());
    final result = await _vm.endTrip();
    if (!mounted) return;
    switch (result) {
      case Success(:final data):
        _closing = true;
        await showTripEndedSheet(context, data);
        if (mounted) Navigator.of(context).pop();
      case Failure(:final error):
        AppToast.show(context, error.describe(l10n), kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TripViewModel>();
    final clockWrong = context.select<ServerClock, bool>(
      (c) => c.isDeviceClockWrong,
    );
    final l10n = context.l10n;
    final groups = vm.groups;
    final schoolCount = vm.isLoaded && vm.query.isEmpty
        ? vm.schoolTargets.length
        : 0;
    final schoolCard = schoolCount == 0 && vm.markingEveryone == null
        ? null
        : Padding(
            padding: const EdgeInsets.fromLTRB(Gaps.lg, 0, Gaps.lg, Gaps.lg),
            child: SchoolActionCard(
              action: vm.schoolAction,
              count: schoolCount,
              busy: vm.markingEveryone != null,
              schoolName: vm.schoolStop?.name,
              onPressed: _markEveryone,
            ),
          );
    // Pickup ends at school, drop starts there.
    final schoolFirst = vm.type == TripType.drop;

    return Scaffold(
      floatingActionButton: AppConfig.sosEnabled
          ? const SosFab(heroTag: 'sos-trip')
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: _EndTripBar(busy: vm.isEnding, onPressed: _endTrip),
      body: RefreshIndicator(
        onRefresh: vm.load,
        edgeOffset: 140,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: TripHeader(
                session: vm.session,
                onBack: () => Navigator.of(context).maybePop(),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(Gaps.lg, Gaps.lg, Gaps.lg, 0),
              sliver: SliverList.list(
                children:
                    [
                          if (clockWrong) ...[
                            const ClockWarningBanner(),
                            Gaps.h12,
                          ],
                          TripProgressCard(
                            marked: vm.markedCount,
                            total: vm.totalCount,
                            onBus: vm.isLoaded ? vm.onBusCount : null,
                          ),
                          Gaps.h12,
                          TripMapCard(
                            stops: vm.session.orderedStops,
                            title: vm.session.route?.title,
                          ),
                          Gaps.h12,
                          TextField(
                            onChanged: vm.search,
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                              hintText: l10n.searchStudents,
                              prefixIcon: const Icon(Icons.search_rounded),
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: Gaps.md,
                              ),
                            ),
                          ),
                          Gaps.h16,
                        ]
                        .animate(interval: 60.ms)
                        .fadeIn(duration: 350.ms)
                        .slideY(begin: .1),
              ),
            ),
            if (vm.isInitialLoading)
              const SliverToBoxAdapter(
                child: SkeletonList(itemCount: 3, itemHeight: 140),
              )
            else if (!vm.isLoaded && vm.error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: ErrorStateView(
                  message: vm.error!.describe(l10n),
                  onRetry: vm.load,
                ),
              )
            else if (groups.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyStateView(
                  icon: vm.query.isEmpty
                      ? Icons.people_outline_rounded
                      : Icons.search_off_rounded,
                  title: vm.query.isEmpty
                      ? l10n.noStudentsTitle
                      : l10n.noSearchResults(vm.query),
                ),
              )
            else ...[
              if (schoolFirst && schoolCard != null)
                SliverToBoxAdapter(child: schoolCard),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  Gaps.md,
                  0,
                  Gaps.lg,
                  !schoolFirst && schoolCard != null ? 0 : Gaps.xxl * 3,
                ),
                sliver: SliverList.builder(
                  itemCount: groups.length,
                  itemBuilder: (context, i) {
                    final group = groups[i];
                    return StopSection(
                          key: ValueKey(group.stopId),
                          group: group,
                          isLast: i == groups.length - 1,
                          isMarking: vm.isMarking,
                          markingStop: vm.markingStop(group.stopId),
                          onAction: _mark,
                          onStopAction: (action) => _markStop(group, action),
                        )
                        .animate(delay: (70 * i.clamp(0, 8)).ms)
                        .fadeIn(duration: 400.ms)
                        .slideX(begin: .06, curve: Curves.easeOutCubic);
                  },
                ),
              ),
              if (!schoolFirst && schoolCard != null)
                SliverPadding(
                  padding: const EdgeInsets.only(bottom: Gaps.xxl * 2),
                  sliver: SliverToBoxAdapter(child: schoolCard),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EndTripBar extends StatelessWidget {
  const _EndTripBar({required this.busy, required this.onPressed});

  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        minimum: const EdgeInsets.fromLTRB(Gaps.lg, Gaps.md, Gaps.lg, Gaps.md),
        child: FilledButton.icon(
          onPressed: busy ? null : onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primaryDark,
            minimumSize: const Size.fromHeight(56),
          ),
          icon: busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.flag_rounded),
          label: Text(context.l10n.endTrip),
        ),
      ),
    );
  }
}
