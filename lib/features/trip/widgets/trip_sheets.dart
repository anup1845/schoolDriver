import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/trip_results.dart';

/// Asks for an optional absence note. Returns `null` when dismissed,
/// otherwise the note (possibly empty).
Future<String?> showAbsentSheet(BuildContext context, String studentName) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AbsentSheet(name: studentName),
    );

class _AbsentSheet extends StatefulWidget {
  const _AbsentSheet({required this.name});

  final String name;

  @override
  State<_AbsentSheet> createState() => _AbsentSheetState();
}

class _AbsentSheetState extends State<_AbsentSheet> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final reasons = [
      l10n.absentReasonNotAtStop,
      l10n.absentReasonGuardianInformed,
      l10n.absentReasonSick,
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Gaps.xl,
        0,
        Gaps.xl,
        MediaQuery.of(context).viewInsets.bottom + Gaps.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.absentSheetTitle(widget.name),
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          Gaps.h16,
          Wrap(
            spacing: Gaps.sm,
            runSpacing: Gaps.sm,
            children: [
              for (final (i, r) in reasons.indexed)
                ActionChip(
                  avatar: const Icon(Icons.bolt_rounded, size: 16),
                  label: Text(r),
                  onPressed: () => setState(() => _note.text = r),
                ).animate(delay: (50 * i).ms).fadeIn().slideX(begin: .2),
            ],
          ),
          Gaps.h16,
          TextField(
            controller: _note,
            maxLength: AppConstants.shortNoteMaxLength,
            decoration: InputDecoration(
              hintText: l10n.absentNoteHint,
              prefixIcon: const Icon(Icons.sticky_note_2_outlined),
            ),
          ),
          Gaps.h8,
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: context.status.danger,
            ),
            onPressed: () => Navigator.pop(context, _note.text.trim()),
            icon: const Icon(Icons.person_off_rounded),
            label: Text(l10n.markAbsent),
          ),
        ],
      ),
    );
  }
}

/// Shown after "End trip". Lists unmarked students so the driver checks the bus.
Future<void> showTripEndedSheet(BuildContext context, TripEndResult result) =>
    showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _TripEndedSheet(result: result),
    );

class _TripEndedSheet extends StatelessWidget {
  const _TripEndedSheet({required this.result});

  final TripEndResult result;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final unmarked = result.unmarkedStudents;
    final warn = unmarked.isNotEmpty;
    final color = warn ? context.status.warning : context.status.success;

    return Padding(
      padding: const EdgeInsets.fromLTRB(Gaps.xl, 0, Gaps.xl, Gaps.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child:
                Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: color.withValues(alpha: .4),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Icon(
                        warn ? Icons.priority_high_rounded : Icons.flag_rounded,
                        color: Colors.white,
                        size: 52,
                      ),
                    )
                    .animate()
                    .scale(duration: 700.ms, curve: Curves.elasticOut)
                    .then()
                    .shake(hz: warn ? 4 : 0, duration: 400.ms),
          ),
          Gaps.h16,
          Text(
            warn ? l10n.unmarkedTitle : l10n.tripEndedTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          Gaps.h8,
          Text(
            warn ? l10n.unmarkedMessage : l10n.tripEndedMessage,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (warn) ...[
            Gaps.h16,
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * .35,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: unmarked.length,
                separatorBuilder: (_, _) => Gaps.h8,
                itemBuilder: (_, i) => Container(
                  padding: const EdgeInsets.all(Gaps.md),
                  decoration: BoxDecoration(
                    color: context.status.warning.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(Radii.sm),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.person_search_rounded,
                        color: context.status.warning,
                      ),
                      Gaps.w12,
                      Expanded(
                        child: Text(
                          unmarked[i].name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ).animate(delay: (60 * i).ms).fadeIn().slideX(begin: .1),
              ),
            ),
          ],
          Gaps.h24,
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.done),
          ),
        ],
      ),
    );
  }
}
