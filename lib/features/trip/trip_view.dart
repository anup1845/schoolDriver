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
import 'widgets/background_access_banner.dart';
import 'widgets/school_action_card.dart';
import 'widgets/stop_section.dart';
import 'widgets/student_filter_bar.dart';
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
    // Closing ourselves: a late "trip ended by server" must not pop too.
    _closing = true;
    final result = await _vm.endTrip();
    if (!mounted) return;
    switch (result) {
      case Success(:final data):
        await showTripEndedSheet(context, data);
        if (mounted) Navigator.of(context).pop();
      case Failure(:final error):
        _closing = false;
        AppToast.show(context, error.describe(l10n), kind: ToastKind.error);
        // The server may have ended the trip meanwhile: close as usual.
        _onViewModelChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TripViewModel>();
    final clockWrong = context.select<ServerClock, bool>(
      (c) => c.isDeviceClockWrong,
    );

    return Scaffold(
      bottomNavigationBar: _EndTripBar(
        busy: vm.isEnding,
        left: vm.isLoaded ? vm.unmarkedCount : null,
        onPressed: _endTrip,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TripHeader(
            session: vm.session,
            marked: vm.markedCount,
            total: vm.totalCount,
            onBus: vm.isLoaded ? vm.onBusCount : null,
            onBack: () => Navigator.of(context).maybePop(),
          ),
          const BackgroundAccessBanner(),
          if (clockWrong)
            const Padding(
              padding: EdgeInsets.fromLTRB(Gaps.lg, 0, Gaps.lg, Gaps.md),
              child: ClockWarningBanner(),
            ),
          Expanded(
            child: _TripStage(
              onMark: _mark,
              onMarkStop: _markStop,
              onMarkEveryone: _markEveryone,
            ),
          ),
        ],
      ),
    );
  }
}

/// The map fills the stage; the students live in a sheet dragged up over
/// it. Collapsed, the sheet shows a summary; the "Students" button on the
/// map, the chevron or a drag opens it.
class _TripStage extends StatefulWidget {
  const _TripStage({
    required this.onMark,
    required this.onMarkStop,
    required this.onMarkEveryone,
  });

  final Future<void> Function(RouteStudent, StudentAction) onMark;
  final Future<void> Function(StopGroup, StudentAction) onMarkStop;
  final Future<void> Function() onMarkEveryone;

  @override
  State<_TripStage> createState() => _TripStageState();
}

class _TripStageState extends State<_TripStage> {
  /// What the collapsed sheet shows: handle, title row and progress.
  static const double _peekHeight = 112;

  /// Pinned top of the open sheet: the peek, search and filters.
  static const double _headerHeight = 236;

  final _sheet = DraggableScrollableController();
  double _peek = .2;

  @override
  void dispose() {
    _sheet.dispose();
    super.dispose();
  }

  double get _size => _sheet.isAttached ? _sheet.size : _peek;
  bool get _isOpen => _size > _peek + .08;

  void _animateTo(double size) {
    if (!_sheet.isAttached) return;
    _sheet.animateTo(
      size,
      duration: Motion.reduce(context) ? Duration.zero : Motion.slow,
      curve: Curves.easeOutCubic,
    );
  }

  void _open() => _animateTo(1);
  void _toggle() => _isOpen ? _animateTo(_peek) : _open();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final height = box.maxHeight;
      _peek = (_peekHeight / height).clamp(.08, .4);
      return Stack(
        fit: StackFit.expand,
        children: [
          // The map sits under the sheet's rounded corners.
          Positioned.fill(
            child: Selector<TripViewModel, TripSession>(
              selector: (_, vm) => vm.session,
              builder: (context, session, _) => TripLiveMap(
                stops: session.orderedStops,
                title: session.route?.title,
                bottomInset: _peekHeight,
                overlay: _FadeWhenOpen(
                  sheet: _sheet,
                  isOpen: () => _isOpen,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _StudentsButton(onPressed: _open),
                      Gaps.h8,
                      const _MapGpsPill(),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (AppConfig.sosEnabled)
            AnimatedBuilder(
              animation: _sheet,
              builder: (context, child) => PositionedDirectional(
                end: Gaps.md,
                bottom: _size * height + Gaps.md,
                child: IgnorePointer(
                  ignoring: _isOpen,
                  child: AnimatedOpacity(
                    opacity: _isOpen ? 0 : 1,
                    duration: Motion.fast,
                    child: child,
                  ),
                ),
              ),
              child: const SosFab(heroTag: 'sos-trip'),
            ),
          DraggableScrollableSheet(
            controller: _sheet,
            initialChildSize: _peek,
            minChildSize: _peek,
            maxChildSize: 1,
            snap: true,
            snapSizes: const [.6],
            builder: (context, scroll) => _StudentSheet(
              scroll: scroll,
              sheet: _sheet,
              headerHeight: _headerHeight,
              isOpen: () => _isOpen,
              onToggle: _toggle,
              onSearchFocus: _open,
              onMark: widget.onMark,
              onMarkStop: widget.onMarkStop,
              onMarkEveryone: widget.onMarkEveryone,
            ),
          ),
        ],
      );
    },
  );
}

/// Hides [child] while the sheet is open (it would be under it anyway).
class _FadeWhenOpen extends StatelessWidget {
  const _FadeWhenOpen({
    required this.sheet,
    required this.isOpen,
    required this.child,
  });

  final DraggableScrollableController sheet;
  final bool Function() isOpen;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: sheet,
    builder: (context, child) => IgnorePointer(
      ignoring: isOpen(),
      child: AnimatedOpacity(
        opacity: isOpen() ? 0 : 1,
        duration: Motion.fast,
        child: child,
      ),
    ),
    child: child,
  );
}

/// GPS state on a surface chip, readable over any map tiles.
class _MapGpsPill extends StatelessWidget {
  const _MapGpsPill();

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    shape: const StadiumBorder(),
    elevation: 3,
    shadowColor: Colors.black26,
    child: const Padding(padding: EdgeInsets.all(3), child: GpsStatusPill()),
  );
}

/// Ink pill over the map: "Students · 3/6", opens the sheet.
class _StudentsButton extends StatelessWidget {
  const _StudentsButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final vm = context.watch<TripViewModel>();
    final dark = theme.brightness == Brightness.dark;
    final fill = dark ? AppColors.accent : AppColors.primaryDark;
    final ink = dark ? AppColors.onAccent : Colors.white;
    final badge = dark ? AppColors.primaryDark : AppColors.accent;
    final onBadge = dark ? Colors.white : AppColors.onAccent;
    return Semantics(
      button: true,
      label: '${l10n.showStudentList}, ${vm.markedCount}/${vm.totalCount}',
      excludeSemantics: true,
      child: Material(
        color: fill,
        shape: const StadiumBorder(),
        elevation: 4,
        shadowColor: Colors.black38,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 8, 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.groups_rounded, size: 20, color: ink),
                Gaps.w8,
                Text(
                  l10n.studentsSheetTitle,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Gaps.w8,
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: ShapeDecoration(
                    color: badge,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    '${vm.markedCount}/${vm.totalCount}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: onBadge,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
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

class _StudentSheet extends StatelessWidget {
  const _StudentSheet({
    required this.scroll,
    required this.sheet,
    required this.headerHeight,
    required this.isOpen,
    required this.onToggle,
    required this.onSearchFocus,
    required this.onMark,
    required this.onMarkStop,
    required this.onMarkEveryone,
  });

  final ScrollController scroll;
  final DraggableScrollableController sheet;
  final double headerHeight;
  final bool Function() isOpen;
  final VoidCallback onToggle;
  final VoidCallback onSearchFocus;
  final Future<void> Function(RouteStudent, StudentAction) onMark;
  final Future<void> Function(StopGroup, StudentAction) onMarkStop;
  final Future<void> Function() onMarkEveryone;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TripViewModel>();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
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
              onPressed: onMarkEveryone,
            ),
          );
    // Pickup ends at school, drop starts there.
    final schoolFirst = vm.type == TripType.drop;

    return Material(
      color: dark ? theme.colorScheme.surface : theme.scaffoldBackgroundColor,
      elevation: 16,
      shadowColor: Colors.black45,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
      ),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: CustomScrollView(
          controller: scroll,
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: _SheetHeader(
                height: headerHeight,
                child: _SheetTop(
                  sheet: sheet,
                  isOpen: isOpen,
                  onToggle: onToggle,
                  onSearchFocus: onSearchFocus,
                ),
              ),
            ),
            if (vm.isInitialLoading)
              const SliverToBoxAdapter(
                child: SkeletonList(itemCount: 3, itemHeight: 140),
              )
            else if (!vm.isLoaded && vm.error != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Gaps.xxl),
                  child: ErrorStateView(
                    message: vm.error!.describe(l10n),
                    onRetry: vm.load,
                  ),
                ),
              )
            else if (groups.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Gaps.xxl),
                  child: EmptyStateView(
                    icon: vm.query.isNotEmpty
                        ? Icons.search_off_rounded
                        : vm.filter == StudentFilter.waiting
                        ? Icons.task_alt_rounded
                        : Icons.people_outline_rounded,
                    title: vm.query.isNotEmpty
                        ? l10n.noSearchResults(vm.query)
                        : vm.filter == StudentFilter.waiting
                        ? l10n.studentsLeft(0)
                        : l10n.noStudentsTitle,
                  ),
                ),
              )
            else ...[
              if (schoolFirst && schoolCard != null)
                SliverToBoxAdapter(child: schoolCard),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(Gaps.md, 0, Gaps.lg, 0),
                sliver: SliverList.builder(
                  itemCount: groups.length,
                  itemBuilder: (context, i) {
                    final group = groups[i];
                    final section = StopSection(
                      key: ValueKey(group.stopId),
                      group: group,
                      isLast: i == groups.length - 1,
                      isMarking: vm.isMarking,
                      markingStop: vm.markingStop(group.stopId),
                      onAction: onMark,
                      onStopAction: (action) => onMarkStop(group, action),
                    );
                    return Motion.reduce(context)
                        ? section
                        : section
                              .animate(delay: (40 * i.clamp(0, 6)).ms)
                              .fadeIn(
                                duration: Motion.slow,
                                curve: Motion.enter,
                              )
                              .slideY(begin: .04, curve: Motion.enter);
                  },
                ),
              ),
              if (!schoolFirst && schoolCard != null)
                SliverToBoxAdapter(child: schoolCard),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: Gaps.xxl)),
          ],
        ),
      ),
    );
  }
}

class _SheetHeader extends SliverPersistentHeaderDelegate {
  _SheetHeader({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      child;

  @override
  bool shouldRebuild(_SheetHeader old) =>
      old.height != height || old.child != child;
}

/// Handle, title with progress and the open/close chevron, then search and
/// filters. Dragging anywhere here moves the sheet.
class _SheetTop extends StatelessWidget {
  const _SheetTop({
    required this.sheet,
    required this.isOpen,
    required this.onToggle,
    required this.onSearchFocus,
  });

  final DraggableScrollableController sheet;
  final bool Function() isOpen;
  final VoidCallback onToggle;
  final VoidCallback onSearchFocus;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TripViewModel>();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final total = vm.totalCount;
    final marked = vm.markedCount;
    final allDone = total > 0 && marked == total;

    return ColoredBox(
      color: dark ? scheme.surface : theme.scaffoldBackgroundColor,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gaps.lg, 0, Gaps.lg, Gaps.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                margin: const EdgeInsets.only(top: 10, bottom: 12),
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            SizedBox(
              height: 48,
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(Radii.sm),
                    ),
                    child: const Icon(
                      Icons.groups_rounded,
                      color: AppColors.onAccent,
                    ),
                  ),
                  Gaps.w12,
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.studentsSheetTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          vm.isLoaded
                              ? l10n.studentsLeft(vm.unmarkedCount)
                              : l10n.studentsMarked(marked, total),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: allDone
                                ? context.status.success
                                : scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedBuilder(
                    animation: sheet,
                    builder: (context, _) {
                      final open = isOpen();
                      return IconButton.filledTonal(
                        onPressed: onToggle,
                        tooltip: open
                            ? l10n.hideStudentList
                            : l10n.showStudentList,
                        style: IconButton.styleFrom(
                          backgroundColor: scheme.surfaceContainerHigh,
                          foregroundColor: scheme.onSurface,
                        ),
                        icon: AnimatedRotation(
                          turns: open ? .5 : 0,
                          duration: Motion.medium,
                          curve: Motion.enter,
                          child: const Icon(Icons.keyboard_arrow_up_rounded),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            Gaps.h12,
            Semantics(
              label: l10n.studentsMarked(marked, total),
              excludeSemantics: true,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: total == 0 ? 0 : marked / total),
                duration: Motion.reduce(context) ? Duration.zero : Motion.slow,
                curve: Motion.enter,
                builder: (_, value, _) => ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 6,
                    backgroundColor: scheme.surfaceContainerHigh,
                    color: dark ? AppColors.accent : AppColors.primary,
                  ),
                ),
              ),
            ),
            const Spacer(),
            SizedBox(
              height: 48,
              child: TextField(
                onChanged: vm.search,
                onTap: onSearchFocus,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.searchStudents,
                  prefixIcon: const Icon(Icons.search_rounded),
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Radii.xl),
                    borderSide: BorderSide(color: scheme.outlineVariant),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Radii.xl),
                    borderSide: BorderSide(color: scheme.outlineVariant),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Radii.xl),
                    borderSide: BorderSide(
                      color: dark ? AppColors.accent : AppColors.primaryDark,
                      width: 1.6,
                    ),
                  ),
                ),
              ),
            ),
            Gaps.h12,
            StudentFilterBar(
              value: vm.filter,
              counts: {
                StudentFilter.all: vm.totalCount,
                StudentFilter.waiting: vm.unmarkedCount,
                StudentFilter.done: vm.markedCount,
              },
              onChanged: vm.setFilter,
            ),
          ],
        ),
      ),
    );
  }
}

class _EndTripBar extends StatelessWidget {
  const _EndTripBar({required this.busy, required this.onPressed, this.left});

  final bool busy;
  final VoidCallback onPressed;

  /// Students still to deal with; `null` while loading.
  final int? left;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final done = left == 0;
    // Solid, no blur: the bar sits below the map, so a blur showed nothing,
    // and on Android a BackdropFilter next to the native map view is very
    // expensive to redraw on every frame.
    return ColoredBox(
      color: theme.colorScheme.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(
            Gaps.lg,
            Gaps.md,
            Gaps.lg,
            Gaps.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: busy ? null : onPressed,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                icon: busy
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      )
                    : Icon(done ? Icons.flag_rounded : Icons.flag_outlined),
                label: Text(l10n.endTrip),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
