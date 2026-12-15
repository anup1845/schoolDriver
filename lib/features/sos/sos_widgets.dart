import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../../core/theme/app_colors.dart';
import 'sos_view_model.dart';

/// Always-visible red SOS button with a subtle heartbeat.
class SosFab extends StatelessWidget {
  const SosFab({super.key, this.heroTag = 'sos-fab'});

  final Object heroTag;

  @override
  Widget build(BuildContext context) =>
      FloatingActionButton.extended(
            heroTag: heroTag,
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
            elevation: 6,
            onPressed: () => showSosSheet(context),
            icon: const Icon(Icons.sos_rounded),
            label: Text(
              context.l10n.sos,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
          )
          // A few breaths to draw the eye, then still: a forever animation
          // would redraw the trip screen (and its map) 60 times a second.
          .animate(onPlay: (c) => c.repeat(reverse: true, count: 3))
          .scaleXY(end: 1.04, duration: 900.ms, curve: Curves.easeInOut);
}

Future<void> showSosSheet(BuildContext context) {
  HapticFeedback.mediumImpact();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => ChangeNotifierProvider(
      create: (_) =>
          SosViewModel(context.read(), context.read(), context.read()),
      child: const _SosSheet(),
    ),
  );
}

class _SosSheet extends StatefulWidget {
  const _SosSheet();

  @override
  State<_SosSheet> createState() => _SosSheetState();
}

class _SosSheetState extends State<_SosSheet> {
  final _message = TextEditingController();

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final vm = context.watch<SosViewModel>();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Gaps.xl,
        0,
        Gaps.xl,
        MediaQuery.of(context).viewInsets.bottom + Gaps.xl,
      ),
      child: AnimatedSwitcher(
        duration: 400.ms,
        switchInCurve: Curves.easeOutBack,
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: ScaleTransition(scale: a, child: child),
        ),
        child: vm.isSent
            ? _SosSent(key: const ValueKey('sent'), message: l10n.sosSent)
            : Column(
                key: const ValueKey('form'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.sosTitle,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: context.status.danger,
                    ),
                  ),
                  Gaps.h8,
                  Text(
                    l10n.sosDescription,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Gaps.h16,
                  TextField(
                    controller: _message,
                    maxLength: AppConstants.sosMessageMaxLength,
                    maxLines: 2,
                    minLines: 1,
                    enabled: !vm.isBusy,
                    decoration: InputDecoration(
                      hintText: l10n.sosMessageHint,
                      prefixIcon: const Icon(Icons.edit_note_rounded),
                    ),
                  ),
                  if (vm.error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Gaps.sm),
                      child: Text(
                        vm.error!.describe(l10n),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: context.status.danger),
                      ),
                    ).animate().shakeX(hz: 4, amount: 4),
                  Gaps.h8,
                  HoldToSendButton(
                    busy: vm.isBusy,
                    onConfirmed: () {
                      HapticFeedback.heavyImpact();
                      vm.send(_message.text);
                    },
                  ),
                  Gaps.h12,
                  Text(
                    vm.isBusy ? l10n.sosSending : l10n.sosHoldToSend,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _SosSent extends StatelessWidget {
  const _SosSent({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Gaps.h16,
      Container(
            width: 110,
            height: 110,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.success,
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 64,
              color: Colors.white,
            ),
          )
          .animate()
          .scale(duration: 600.ms, curve: Curves.elasticOut)
          .then()
          .shimmer(duration: 900.ms),
      Gaps.h24,
      Text(
        message,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w700),
      ).animate().fadeIn(delay: 200.ms),
      Gaps.h24,
      SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.done),
        ),
      ),
    ],
  );
}

/// A round button that must be held for [AppConstants.sosHoldDuration]:
/// the confirmation step that prevents accidental alarms.
class HoldToSendButton extends StatefulWidget {
  const HoldToSendButton({
    super.key,
    required this.onConfirmed,
    this.busy = false,
    this.size = 148,
  });

  final VoidCallback onConfirmed;
  final bool busy;
  final double size;

  @override
  State<HoldToSendButton> createState() => _HoldToSendButtonState();
}

class _HoldToSendButtonState extends State<HoldToSendButton>
    with TickerProviderStateMixin {
  late final AnimationController _hold =
      AnimationController(vsync: this, duration: AppConstants.sosHoldDuration)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) {
            widget.onConfirmed();
            _hold.reset();
          }
        });

  late final AnimationController _ripple = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();

  @override
  void dispose() {
    _hold.dispose();
    _ripple.dispose();
    super.dispose();
  }

  void _down(_) {
    if (widget.busy) return;
    HapticFeedback.selectionClick();
    _hold.forward();
  }

  void _up([_]) {
    if (_hold.status != AnimationStatus.completed) _hold.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return GestureDetector(
      onTapDown: _down,
      onTapUp: _up,
      onTapCancel: _up,
      child: SizedBox(
        width: size * 1.5,
        height: size * 1.5,
        child: AnimatedBuilder(
          animation: Listenable.merge([_hold, _ripple]),
          builder: (context, _) {
            final pressed = _hold.value;
            return Stack(
              alignment: Alignment.center,
              children: [
                // Radar ripples.
                for (final offset in [0.0, .5])
                  Builder(
                    builder: (_) {
                      final t = (_ripple.value + offset) % 1;
                      return Container(
                        width: size + size * .5 * t,
                        height: size + size * .5 * t,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: context.status.danger.withValues(
                            alpha: .18 * (1 - t),
                          ),
                        ),
                      );
                    },
                  ),
                // Progress ring.
                SizedBox(
                  width: size + 14,
                  height: size + 14,
                  child: CircularProgressIndicator(
                    value: widget.busy ? null : pressed,
                    strokeWidth: 6,
                    strokeCap: StrokeCap.round,
                    color: context.status.danger,
                    backgroundColor: context.status.danger.withValues(
                      alpha: .12,
                    ),
                  ),
                ),
                Transform.scale(
                  scale: 1 - pressed * .08,
                  child: Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppColors.sosGradient,
                      boxShadow: [
                        BoxShadow(
                          color: context.status.danger.withValues(alpha: .45),
                          blurRadius: 24 - pressed * 12,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Center(
                      child: widget.busy
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(
                              context.l10n.sos,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 36,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2,
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
