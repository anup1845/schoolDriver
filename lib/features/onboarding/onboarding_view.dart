import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n_extensions.dart';
import '../../core/router/app_router.dart';
import '../../core/storage/app_preferences.dart';
import '../../core/theme/app_colors.dart';
import 'widgets/onboarding_scenes.dart';

/// The animated scene of each slide, in order. Each plays only while its
/// slide is the current one.
final _scenes = <Widget Function(bool active)>[
  (active) => OnboardingRouteScene(active: active),
  (active) => OnboardingLiveScene(active: active),
  (active) => OnboardingBoardingScene(active: active),
];

/// First-launch welcome: three swipeable, animated slides on the ink and
/// lime glow (route, live map, boarding),
/// with the message in a lime panel and a "Get started" pill. Shown once;
/// finishing or skipping goes to sign-in.
class OnboardingView extends StatefulWidget {
  const OnboardingView({super.key});

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView> {
  final _pages = PageController();
  int _index = 0;

  bool get _last => _index == _scenes.length - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    unawaited(HapticFeedback.lightImpact());
    await context.read<AppPreferences>().setOnboardingSeen();
    if (mounted) context.go(AppRoutes.login);
  }

  void _next() {
    if (_last) {
      unawaited(_finish());
      return;
    }
    unawaited(
      _pages.nextPage(
        duration: Motion.reduce(context) ? Duration.zero : Motion.slow,
        curve: Motion.enter,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final titles = [
      l10n.onboardingTitle1,
      l10n.onboardingTitle2,
      l10n.onboardingTitle3,
    ];
    final bodies = [
      l10n.onboardingBody1,
      l10n.onboardingBody2,
      l10n.onboardingBody3,
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.primaryDark,
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: AppColors.screenGradient),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TopBar(
                  showSkip: !_last,
                  skipLabel: l10n.onboardingSkip,
                  onSkip: _finish,
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: _scenes.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (context, i) =>
                        _Stage(child: _scenes[i](i == _index)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Gaps.md,
                    0,
                    Gaps.md,
                    Gaps.md,
                  ),
                  child: _Panel(
                    index: _index,
                    count: _scenes.length,
                    title: titles[_index],
                    body: bodies[_index],
                    action: _last
                        ? l10n.onboardingGetStarted
                        : l10n.onboardingNext,
                    stepLabel: l10n.onboardingStep(_index + 1, _scenes.length),
                    onAction: _next,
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

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.showSkip,
    required this.skipLabel,
    required this.onSkip,
  });

  final bool showSkip;
  final String skipLabel;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        Gaps.xl,
        Gaps.md,
        Gaps.md,
        0,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(Radii.sm),
            ),
            child: const Icon(
              Icons.directions_bus_filled_rounded,
              color: AppColors.onAccent,
              size: 24,
            ),
          ),
          Gaps.w12,
          Expanded(
            child: Text(
              context.l10n.appTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          AnimatedOpacity(
            opacity: showSkip ? 1 : 0,
            duration: Motion.fast,
            child: IgnorePointer(
              ignoring: !showSkip,
              child: TextButton(
                onPressed: onSkip,
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: .12),
                  padding: const EdgeInsets.symmetric(horizontal: Gaps.lg),
                ),
                child: Text(skipLabel),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A lime halo behind the slide's scene, with even margins around it.
class _Stage extends StatelessWidget {
  const _Stage({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                radius: .7,
                colors: [
                  AppColors.accent.withValues(alpha: .16),
                  AppColors.accent.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Gaps.xl,
            Gaps.lg,
            Gaps.xl,
            Gaps.xl,
          ),
          child: child,
        ),
      ],
    ),
  );
}

/// The lime card at the bottom: progress, message and the main button.
class _Panel extends StatelessWidget {
  const _Panel({
    required this.index,
    required this.count,
    required this.title,
    required this.body,
    required this.action,
    required this.stepLabel,
    required this.onAction,
  });

  final int index;
  final int count;
  final String title;
  final String body;
  final String action;
  final String stepLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final duration = Motion.reduce(context) ? Duration.zero : Motion.medium;
    return Container(
      padding: const EdgeInsets.fromLTRB(Gaps.xl, Gaps.xl, Gaps.xl, Gaps.lg),
      decoration: BoxDecoration(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(Radii.xl),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: stepLabel,
            excludeSemantics: true,
            child: Row(
              children: [
                for (var i = 0; i < count; i++)
                  AnimatedContainer(
                    duration: duration,
                    curve: Motion.enter,
                    margin: const EdgeInsetsDirectional.only(end: 6),
                    width: i == index ? 28 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == index
                          ? AppColors.ink
                          : AppColors.ink.withValues(alpha: .22),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
          ),
          Gaps.h16,
          AnimatedSwitcher(
            duration: duration,
            layoutBuilder: (current, previous) => Stack(
              alignment: AlignmentDirectional.topStart,
              children: [...previous, ?current],
            ),
            child: Column(
              key: ValueKey(index),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: AppColors.ink,
                  ),
                ),
                Gaps.h8,
                Text(
                  body,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: AppColors.ink.withValues(alpha: .74),
                  ),
                ),
              ],
            ),
          ),
          Gaps.h24,
          FilledButton(
            onPressed: onAction,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.ink,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(60),
              padding: const EdgeInsetsDirectional.fromSTEB(Gaps.xl, 6, 6, 6),
              shape: const StadiumBorder(),
              textStyle: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: duration,
                    child: Align(
                      key: ValueKey(action),
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(action),
                    ),
                  ),
                ),
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  // Mirrors itself in right-to-left languages.
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    size: 22,
                    color: AppColors.ink,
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
