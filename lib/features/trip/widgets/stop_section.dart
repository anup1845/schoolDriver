import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../data/models/route_student.dart';
import '../../../data/models/trip_type.dart';
import '../trip_view_model.dart';

/// The bulk action that belongs at a student's own stop: pickup checks in
/// where the child gets on, drop checks out where the child gets off.
/// The opposite bulk action happens at school ([SchoolActionCard]), so a
/// tap at a home stop can never tell guardians "Reached school".
StudentAction stopBulkAction(TripType type) =>
    type == TripType.pickup ? StudentAction.checkIn : StudentAction.checkOut;

/// Color that stands for a student's status.
Color boardingColor(BuildContext context, BoardingStatus status) =>
    switch (status) {
      BoardingStatus.none => Theme.of(context).colorScheme.onSurfaceVariant,
      BoardingStatus.checkedIn => context.status.info,
      BoardingStatus.checkedOut => context.status.success,
      BoardingStatus.absent => context.status.danger,
    };

IconData boardingIcon(BoardingStatus status) => switch (status) {
  BoardingStatus.none => Icons.radio_button_unchecked_rounded,
  BoardingStatus.checkedIn => Icons.directions_bus_rounded,
  BoardingStatus.checkedOut => Icons.check_circle_rounded,
  BoardingStatus.absent => Icons.cancel_rounded,
};

IconData _badgeIcon(BoardingStatus status) => switch (status) {
  BoardingStatus.none => Icons.remove_rounded,
  BoardingStatus.checkedIn => Icons.directions_bus_rounded,
  BoardingStatus.checkedOut => Icons.check_rounded,
  BoardingStatus.absent => Icons.close_rounded,
};

/// A stop in the trip timeline with its students and the stop's bulk action.
class StopSection extends StatelessWidget {
  const StopSection({
    super.key,
    required this.group,
    required this.isLast,
    required this.isMarking,
    required this.markingStop,
    required this.onAction,
    required this.onStopAction,
  });

  final StopGroup group;
  final bool isLast;
  final bool Function(int studentId) isMarking;

  /// The bulk action running for this stop, if any.
  final StudentAction? markingStop;
  final void Function(RouteStudent student, StudentAction action) onAction;
  final void Function(StudentAction action) onStopAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final done = group.isDone;
    final pending = group.pendingCount;
    final bulk = stopBulkAction(group.type);
    final bulkCount = group.targetsFor(bulk).length;
    final railColor = done
        ? context.status.success
        : theme.brightness == Brightness.dark
        ? theme.colorScheme.primary
        : AppColors.primaryDark;
    final onRail = context.status.onFill(railColor);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Timeline rail.
          SizedBox(
            width: 40,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: 300.ms,
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: railColor,
                  ),
                  alignment: Alignment.center,
                  child: AnimatedSwitcher(
                    duration: 250.ms,
                    transitionBuilder: (c, a) =>
                        ScaleTransition(scale: a, child: c),
                    child: done
                        ? Icon(
                            Icons.check_rounded,
                            key: const ValueKey('done'),
                            size: 18,
                            color: onRail,
                          )
                        : Text(
                            '${group.position}',
                            key: const ValueKey('num'),
                            style: TextStyle(
                              color: onRail,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: AnimatedContainer(
                      duration: 300.ms,
                      width: 3,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: done
                            ? context.status.success
                            : theme.colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Gaps.w8,
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: Gaps.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(group.name, style: theme.textTheme.titleMedium),
                  Text(
                    [
                      l10n.stopNumber(group.position),
                      l10n.studentsCount(group.students.length),
                      if (pending > 0) l10n.leftCount(pending),
                    ].join(' · '),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  AnimatedSize(
                    duration: 250.ms,
                    curve: Curves.easeOut,
                    alignment: Alignment.topCenter,
                    child: bulkCount == 0
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.only(top: Gaps.sm),
                            child: _BulkButton(
                              action: bulk,
                              count: bulkCount,
                              busy: markingStop == bulk,
                              onPressed: () => onStopAction(bulk),
                            ),
                          ),
                  ),
                  Gaps.h12,
                  for (final (i, student) in group.students.indexed) ...[
                    if (i > 0) Gaps.h8,
                    StudentTile(
                      key: ValueKey(student.studentId),
                      student: student,
                      type: group.type,
                      busy: isMarking(student.studentId),
                      onAction: (action) => onAction(student, action),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BulkButton extends StatelessWidget {
  const _BulkButton({
    required this.action,
    required this.count,
    required this.busy,
    required this.onPressed,
  });

  final StudentAction action;
  final int count;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: FilledButton.tonalIcon(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? Theme.of(context).colorScheme.surfaceContainerHigh
            : Swatches.limeSoft,
        foregroundColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.accent
            : AppColors.primaryDark,
        minimumSize: const Size(0, 44),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: Gaps.lg),
      ),
      icon: busy
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(
              action == StudentAction.checkIn
                  ? Icons.login_rounded
                  : Icons.logout_rounded,
              size: 18,
            ),
      label: Text(action.allLabel(context.l10n, count)),
    ),
  );
}

/// One student: who they are, their status today and what can be done next.
class StudentTile extends StatefulWidget {
  const StudentTile({
    super.key,
    required this.student,
    required this.type,
    required this.busy,
    required this.onAction,
  });

  final RouteStudent student;
  final TripType type;
  final bool busy;
  final ValueChanged<StudentAction> onAction;

  @override
  State<StudentTile> createState() => _StudentTileState();
}

class _StudentTileState extends State<StudentTile> {
  /// Shows every action, to correct an already-marked student.
  bool _editing = false;

  @override
  void didUpdateWidget(StudentTile old) {
    super.didUpdateWidget(old);
    if (old.student.status != widget.student.status) _editing = false;
  }

  Future<void> _call() async {
    final phone = widget.student.guardianPhone;
    if (phone == null) return;
    await launchUrl(Uri(scheme: 'tel', path: phone));
  }

  void _act(StudentAction action) {
    HapticFeedback.lightImpact();
    widget.onAction(action);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final s = widget.student;
    final status = s.status;
    final color = boardingColor(context, status);

    // Status is shown by the status line and the avatar badge; the card
    // itself stays calm. Only "not riding" is flagged on the border.
    final notRidingBorder = s.notRiding && status == BoardingStatus.none
        ? context.status.warning.withValues(alpha: .5)
        : null;

    final dark = theme.brightness == Brightness.dark;
    return AnimatedContainer(
      duration: Motion.medium,
      curve: Motion.enter,
      decoration: Surfaces.card(
        context,
        radius: Radii.lg,
        color: dark ? theme.colorScheme.surfaceContainerLow : Colors.white,
        borderColor: notRidingBorder,
      ),
      padding: const EdgeInsets.all(Gaps.md + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  // A ring in the status color, so a glance down the list
                  // shows who is done.
                  AnimatedContainer(
                    duration: Motion.medium,
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: status.isMarked
                            ? color
                            : theme.colorScheme.outlineVariant,
                        width: 2,
                      ),
                    ),
                    child: AppAvatar(
                      initials: s.initials,
                      imageUrl: s.photo,
                      radius: 21,
                    ),
                  ),
                  if (status.isMarked)
                    PositionedDirectional(
                      end: -3,
                      bottom: -3,
                      child:
                          Container(
                            key: ValueKey(status),
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: dark
                                    ? theme.colorScheme.surfaceContainerLow
                                    : Colors.white,
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              _badgeIcon(status),
                              size: 12,
                              color: context.status.onFill(color),
                            ),
                          ).animate().scale(
                            curve: Motion.spring,
                            duration: Motion.reduce(context)
                                ? Duration.zero
                                : Motion.slow,
                          ),
                    ),
                ],
              ),
              Gaps.w12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (s.rollNo != null) l10n.rollNo(s.rollNo!),
                        if (s.classLabel.isNotEmpty) s.classLabel,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (s.guardianPhone != null)
                IconButton.filled(
                  tooltip: s.guardianName == null
                      ? l10n.callGuardian
                      : '${l10n.callGuardian} · ${s.guardianName}',
                  onPressed: _call,
                  style: IconButton.styleFrom(
                    backgroundColor: dark
                        ? theme.colorScheme.surfaceContainerHigh
                        : Swatches.limeSoft,
                    foregroundColor: dark
                        ? AppColors.accent
                        : AppColors.primaryDark,
                  ),
                  constraints: const BoxConstraints.tightFor(
                    width: 44,
                    height: 44,
                  ),
                  icon: const Icon(Icons.call_rounded, size: 19),
                ),
            ],
          ),
          if (s.notRiding) ...[Gaps.h8, _NotRidingBadge(note: s.guardianNote)],
          Gaps.h12,
          AnimatedSwitcher(
            duration: Motion.reduce(context) ? Duration.zero : Motion.medium,
            switchInCurve: Motion.enter,
            transitionBuilder: (child, a) =>
                FadeTransition(opacity: a, child: child),
            child: widget.busy
                ? const SizedBox(
                    key: ValueKey('busy'),
                    height: 44,
                    child: Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      ),
                    ),
                  )
                : Column(
                    key: ValueKey((status, _editing)),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (status.isMarked) ...[
                        _StatusLine(
                          student: s,
                          type: widget.type,
                          editing: _editing,
                          onToggleEdit: () =>
                              setState(() => _editing = !_editing),
                        ),
                      ],
                      if (!status.isMarked || _editing) ...[
                        if (status.isMarked) Gaps.h8,
                        _ActionButtons(
                          actions: [
                            for (final a in StudentAction.values)
                              if (BoardingStatus.after(a) != status) a,
                          ],
                          onAction: _act,
                        ),
                      ] else if (status == BoardingStatus.checkedIn) ...[
                        Gaps.h8,
                        _ActionButtons(
                          actions: const [StudentAction.checkOut],
                          onAction: _act,
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _NotRidingBadge extends StatelessWidget {
  const _NotRidingBadge({this.note});

  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(Gaps.sm),
      decoration: BoxDecoration(
        color: context.status.warning.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(Radii.sm),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.event_busy_rounded,
            size: 18,
            color: context.status.warning,
          ),
          Gaps.w8,
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: context.l10n.notRidingToday,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (note != null && note!.isNotEmpty)
                    TextSpan(text: ' — “$note”'),
                ],
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.status.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pill buttons: check in (lime, the main action), check out (calm
/// outline) and absent (soft red).
class _ActionButtons extends StatelessWidget {
  const _ActionButtons({required this.actions, required this.onAction});

  final List<StudentAction> actions;
  final ValueChanged<StudentAction> onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final danger = context.status.danger;
    // No color here: each button's foreground color must win.
    final labelStyle = TextStyle(
      fontSize: theme.textTheme.labelLarge?.fontSize,
      fontWeight: FontWeight.w800,
    );
    Widget content(IconData icon, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17),
        Gaps.w4,
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: labelStyle,
          ),
        ),
      ],
    );
    const minSize = Size(0, 46);
    const padding = EdgeInsets.symmetric(horizontal: Gaps.xs + 2);
    const shape = StadiumBorder();

    Widget button(StudentAction action) => switch (action) {
      StudentAction.checkIn => FilledButton(
        onPressed: () => onAction(action),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.onAccent,
          minimumSize: minSize,
          padding: padding,
          shape: shape,
        ),
        child: content(Icons.login_rounded, action.label(l10n)),
      ),
      // Calm on purpose: on a pickup it stays visible all the way
      // to school, so it must not compete with "Check in".
      StudentAction.checkOut => OutlinedButton(
        onPressed: () => onAction(action),
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outline, width: 1.2),
          minimumSize: minSize,
          padding: padding,
          shape: shape,
        ),
        child: content(Icons.logout_rounded, action.label(l10n)),
      ),
      StudentAction.absent => FilledButton(
        onPressed: () => onAction(action),
        style: FilledButton.styleFrom(
          backgroundColor: danger.withValues(alpha: .12),
          foregroundColor: danger,
          minimumSize: minSize,
          padding: padding,
          shape: shape,
        ),
        child: content(Icons.close_rounded, action.label(l10n)),
      ),
    };

    // Three never fit one row with full labels: the main action gets its
    // own row, the other two share the next.
    final main = actions.contains(StudentAction.checkIn) && actions.length > 2
        ? StudentAction.checkIn
        : null;
    final rest = [
      for (final a in actions)
        if (a != main) a,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (main != null) ...[button(main), Gaps.h8],
        Row(
          children: [
            for (final (i, action) in rest.indexed) ...[
              if (i > 0) Gaps.w8,
              Expanded(child: button(action)),
            ],
          ],
        ),
      ],
    );
  }
}

/// "On the bus · In 7:12 AM" with a Change / Cancel toggle.
class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.student,
    required this.type,
    required this.editing,
    required this.onToggleEdit,
  });

  final RouteStudent student;
  final TripType type;
  final bool editing;
  final VoidCallback onToggleEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeName;
    final status = student.status;
    final color = boardingColor(context, status);
    final details = [
      status.label(l10n, type),
      if (student.checkInAt != null && status != BoardingStatus.absent)
        l10n.checkedInAt(DateTimeUtils.formatTime(student.checkInAt, locale)),
      if (student.checkOutAt != null && status == BoardingStatus.checkedOut)
        l10n.checkedOutAt(DateTimeUtils.formatTime(student.checkOutAt, locale)),
      if (status == BoardingStatus.absent &&
          (student.shortNote?.isNotEmpty ?? false))
        student.shortNote!,
    ];

    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsetsDirectional.fromSTEB(6, 6, 6, 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(Radii.xl),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(
              _badgeIcon(status),
              color: context.status.onFill(color),
              size: 17,
            ),
          ),
          Gaps.w8,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  details.first,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (details.length > 1)
                  Text(
                    details.skip(1).join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          Gaps.w4,
          TextButton(
            onPressed: onToggleEdit,
            style: TextButton.styleFrom(
              backgroundColor: theme.colorScheme.surface,
              foregroundColor: theme.colorScheme.onSurface,
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: Gaps.md),
              shape: const StadiumBorder(),
              textStyle: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            child: Text(editing ? l10n.cancel : l10n.change),
          ),
        ],
      ),
    );
  }
}
