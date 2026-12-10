import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n_extensions.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import 'splash_view_model.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  late final SplashViewModel _viewModel = SplashViewModel(
    context.read(),
    context.read(),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    final destination = await _viewModel.bootstrap();
    if (!mounted) return;
    final router = GoRouter.of(context);
    switch (destination) {
      case GoToLogin():
        router.go(AppRoutes.login);
      case GoToToday():
        router.go(AppRoutes.today);
      case ResumeTrip(:final session):
        // Today stays underneath so "back" from the trip lands somewhere useful.
        router.go(AppRoutes.today);
        await router.push(AppRoutes.trip, extra: session);
    }
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.brandGradient),
        child: Stack(
          children: [
            // Soft moving road lines in the background.
            Positioned.fill(
              child: Opacity(
                opacity: .08,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(
                    6,
                    (i) => Container(height: 4, width: 220, color: Colors.white)
                        .animate(onPlay: (c) => c.repeat())
                        .slideX(
                          begin: i.isEven ? -1.5 : 1.5,
                          end: i.isEven ? 1.5 : -1.5,
                          duration: (2400 + i * 300).ms,
                        ),
                  ),
                ),
              ),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(36),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.accent.withValues(alpha: .45),
                              blurRadius: 40,
                              offset: const Offset(0, 16),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.directions_bus_rounded,
                          size: 68,
                          color: AppColors.primaryDark,
                        ),
                      )
                      .animate()
                      .scale(
                        begin: const Offset(.4, .4),
                        duration: 700.ms,
                        curve: Curves.elasticOut,
                      )
                      .then(delay: 150.ms)
                      .shake(hz: 3, rotation: .04, duration: 500.ms),
                  Gaps.h24,
                  Text(
                        context.l10n.appTitle,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.5,
                        ),
                      )
                      .animate()
                      .fadeIn(delay: 350.ms, duration: 500.ms)
                      .slideY(begin: .4, curve: Curves.easeOutCubic),
                  Gaps.h8,
                  Text(
                    context.l10n.splashTagline,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: Colors.white.withValues(alpha: .8),
                    ),
                  ).animate().fadeIn(delay: 600.ms, duration: 500.ms),
                  Gaps.h32,
                  const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.6,
                      color: Colors.white,
                    ),
                  ).animate().fadeIn(delay: 900.ms),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
