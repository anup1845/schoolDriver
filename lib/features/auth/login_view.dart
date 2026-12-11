import 'dart:async';
import 'dart:ui' show PathMetric;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n_extensions.dart';
import '../../core/services/locale_controller.dart';
import '../../core/services/session_manager.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/pulse_dot.dart';
import '../../core/widgets/theme_toggle_button.dart';
import 'login_view_model.dart';
import 'server_settings_sheet.dart';

class LoginView extends StatelessWidget {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) =>
        LoginViewModel(context.read(), context.read(), context.read())
          ..checkServer(),
    child: const _LoginBody(),
  );
}

class _LoginBody extends StatefulWidget {
  const _LoginBody();

  @override
  State<_LoginBody> createState() => _LoginBodyState();
}

class _LoginBodyState extends State<_LoginBody> {
  final _formKey = GlobalKey<FormState>();
  late final _loginController = TextEditingController(
    text: context.read<LoginViewModel>().lastLogin,
  );
  final _passwordController = TextEditingController();
  final _passwordFocus = FocusNode();

  @override
  void dispose() {
    _loginController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      unawaited(HapticFeedback.mediumImpact());
      return;
    }
    final ok = await context.read<LoginViewModel>().login(
      _loginController.text,
      _passwordController.text,
    );
    if (ok) unawaited(HapticFeedback.lightImpact());
  }

  Future<void> _openServerSettings() async {
    final vm = context.read<LoginViewModel>();
    if (await showServerSettingsSheet(context)) await vm.serverChanged();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.primaryDark,
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: AppColors.screenGradient),
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Hero(compact: keyboardOpen),
                    Expanded(
                      child: _FormSheet(
                        bottomInset: bottomInset,
                        child: _LoginForm(
                          formKey: _formKey,
                          loginController: _loginController,
                          passwordController: _passwordController,
                          passwordFocus: _passwordFocus,
                          onSubmit: _submit,
                          onServerTap: _openServerSettings,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The ink and lime top: app mark, theme and language switches, the route
/// illustration and the greeting. The art folds away while typing.
class _Hero extends StatelessWidget {
  const _Hero({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              Gaps.xl,
              Gaps.md,
              Gaps.lg,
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
                    l10n.appTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const ThemeToggleButton(onDeep: true),
                Gaps.w8,
                const _LanguageToggle(),
              ],
            ),
          ),
          AnimatedSize(
            duration: Motion.medium,
            curve: Motion.enter,
            child: compact
                ? const SizedBox(width: double.infinity, height: Gaps.lg)
                : const SizedBox(
                    height: 168,
                    child: ExcludeSemantics(child: _RouteScene()),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Gaps.xl,
              0,
              Gaps.xl,
              Gaps.xl + Gaps.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.loginHeadline,
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: Colors.white,
                  ),
                ),
                if (!compact) ...[
                  Gaps.h8,
                  Text(
                    l10n.loginSubtitle,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: Colors.white.withValues(alpha: .72),
                    ),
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

/// A dashed road from home to school. The amber bus drives the first
/// part of it once when the screen opens (skipped with Reduce Motion).
class _RouteScene extends StatefulWidget {
  const _RouteScene();

  @override
  State<_RouteScene> createState() => _RouteSceneState();
}

class _RouteSceneState extends State<_RouteScene>
    with SingleTickerProviderStateMixin {
  static const _busStop = .58;

  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final _progress = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOutCubic,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduce(context)) {
      _controller.value = 1;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final metric = _roadPath(size, rtl).computeMetrics().first;
        Offset at(double t) =>
            metric.getTangentForOffset(metric.length * t)!.position;
        final school = at(1);
        return AnimatedBuilder(
          animation: _progress,
          builder: (context, _) {
            final t = .06 + (_busStop - .06) * _progress.value;
            final bus = at(t);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _RoadPainter(metric: metric, travelled: t),
                  ),
                ),
                Positioned(
                  left: school.dx - 22,
                  top: school.dy - 50,
                  child: const _Pin(),
                ),
                Positioned(
                  left: bus.dx - 26,
                  top: bus.dy - 26,
                  child: const _BusMarker(),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

Path _roadPath(Size size, bool rtl) {
  final w = size.width, h = size.height;
  double x(double f) => rtl ? w * (1 - f) : w * f;
  return Path()
    ..moveTo(x(-.04), h * .86)
    ..cubicTo(x(.22), h * .86, x(.26), h * .42, x(.46), h * .46)
    ..cubicTo(x(.64), h * .5, x(.66), h * .78, x(.8), h * .66)
    ..cubicTo(x(.86), h * .6, x(.86), h * .5, x(.86), h * .48);
}

class _RoadPainter extends CustomPainter {
  const _RoadPainter({required this.metric, required this.travelled});

  final PathMetric metric;
  final double travelled;

  @override
  void paint(Canvas canvas, Size size) {
    final path = metric.extractPath(0, metric.length);

    // Soft glow behind the school.
    final school = metric.getTangentForOffset(metric.length)!.position;
    canvas.drawCircle(
      school,
      size.height * .55,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                AppColors.onDeepAccent.withValues(alpha: .22),
                AppColors.onDeepAccent.withValues(alpha: 0),
              ],
            ).createShader(
              Rect.fromCircle(center: school, radius: size.height * .55),
            ),
    );

    // The road bed.
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withValues(alpha: .08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..strokeCap = StrokeCap.round,
    );

    // Dashes ahead, a solid line behind the bus.
    final ahead = Paint()
      ..color = Colors.white.withValues(alpha: .45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final done = metric.length * travelled;
    for (var d = done; d < metric.length; d += 16) {
      canvas.drawPath(metric.extractPath(d, d + 7), ahead);
    }
    canvas.drawPath(
      metric.extractPath(0, done),
      Paint()
        ..color = AppColors.onDeepAccent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );

    // Stops along the way.
    for (final t in const [.3, .78]) {
      final p = metric.getTangentForOffset(metric.length * t)!.position;
      final reached = t <= travelled;
      canvas
        ..drawCircle(p, 8, Paint()..color = AppColors.primaryDark)
        ..drawCircle(
          p,
          6,
          Paint()
            ..color = reached
                ? AppColors.onDeepAccent
                : Colors.white.withValues(alpha: .9),
        );
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.travelled != travelled || old.metric != metric;
}

class _BusMarker extends StatelessWidget {
  const _BusMarker();

  @override
  Widget build(BuildContext context) => Container(
    width: 52,
    height: 52,
    decoration: BoxDecoration(
      color: AppColors.accent,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 3),
      boxShadow: const [
        BoxShadow(
          color: Color(0x55000000),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: const Icon(
      Icons.directions_bus_filled_rounded,
      color: AppColors.onAccent,
      size: 26,
    ),
  );
}

/// The school: a white map pin at the end of the road.
class _Pin extends StatelessWidget {
  const _Pin();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 44,
    height: 52,
    child: Stack(
      alignment: Alignment.topCenter,
      children: [
        const Positioned(
          top: 0,
          child: Icon(Icons.location_on_rounded, size: 52, color: Colors.white),
        ),
        Positioned(
          top: 9,
          child: Icon(
            Icons.school_rounded,
            size: 20,
            color: AppColors.primaryDark.withValues(alpha: .95),
          ),
        ),
      ],
    ),
  );
}

/// The rounded sheet that holds the form and runs to the bottom edge.
class _FormSheet extends StatelessWidget {
  const _FormSheet({required this.child, required this.bottomInset});

  final Widget child;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(Radii.xl),
        ),
        border: dark
            ? Border(
                top: BorderSide(color: Colors.white.withValues(alpha: .08)),
              )
            : null,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          Gaps.xl,
          Gaps.xl + Gaps.xs,
          Gaps.xl,
          Gaps.lg + bottomInset,
        ),
        child: child,
      ),
    );
  }
}

class _LoginForm extends StatelessWidget {
  const _LoginForm({
    required this.formKey,
    required this.loginController,
    required this.passwordController,
    required this.passwordFocus,
    required this.onSubmit,
    required this.onServerTap,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController loginController;
  final TextEditingController passwordController;
  final FocusNode passwordFocus;
  final VoidCallback onSubmit;
  final VoidCallback onServerTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final vm = context.watch<LoginViewModel>();

    return Form(
      key: formKey,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.loginTitle,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Gaps.h16,
            _ErrorBanner(vm: vm, onChangeServer: onServerTap),
            _AuthField(
              controller: loginController,
              label: l10n.emailOrUsername,
              icon: Icons.person_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [
                AutofillHints.username,
                AutofillHints.email,
              ],
              enabled: !vm.isBusy,
              onChanged: (_) => vm.clearError(),
              onSubmitted: (_) => passwordFocus.requestFocus(),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? l10n.fieldRequired : null,
            ),
            Gaps.h16,
            _AuthField(
              controller: passwordController,
              focusNode: passwordFocus,
              label: l10n.password,
              icon: Icons.lock_outline_rounded,
              obscureText: vm.obscurePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              enabled: !vm.isBusy,
              onChanged: (_) => vm.clearError(),
              onSubmitted: (_) => onSubmit(),
              validator: (v) =>
                  (v == null || v.isEmpty) ? l10n.fieldRequired : null,
              suffix: Padding(
                padding: const EdgeInsetsDirectional.only(end: 4),
                child: IconButton(
                  tooltip: vm.obscurePassword
                      ? l10n.showPassword
                      : l10n.hidePassword,
                  onPressed: vm.togglePasswordVisibility,
                  icon: Icon(
                    vm.obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
            Gaps.h24,
            _SignInButton(busy: vm.isBusy, onPressed: onSubmit),
            const Spacer(),
            Gaps.h24,
            Center(
              child: _ServerChip(vm: vm, onTap: onServerTap),
            ),
            Gaps.h8,
            Text(
              l10n.loginHelp,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The one call to action: a full-width pill in the theme's main style
/// (ink in light mode, lime in dark mode). On tap it shrinks into a circle
/// with a spinner while signing in, and grows back if sign-in fails.
class _SignInButton extends StatelessWidget {
  const _SignInButton({required this.busy, required this.onPressed});

  final bool busy;
  final VoidCallback onPressed;

  static const _height = 56.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final style = theme.filledButtonTheme.style;
    final fill = style?.backgroundColor?.resolve({}) ?? AppColors.ink;
    final onFill = style?.foregroundColor?.resolve({}) ?? Colors.white;
    final reduce = Motion.reduce(context);
    final morph = reduce ? Duration.zero : const Duration(milliseconds: 420);

    return Semantics(
      liveRegion: busy,
      label: busy ? l10n.signingIn : null,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: busy ? 1 : 0),
        duration: morph,
        curve: Curves.easeInOutCubic,
        builder: (context, t, child) => CustomSingleChildLayout(
          delegate: _MorphLayout(t: t, height: _height),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              shape: const StadiumBorder(),
              // A soft glow while the circle spins.
              shadows: [
                BoxShadow(
                  color: fill.withValues(alpha: .35 * t),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: child,
          ),
        ),
        child: FilledButton(
          onPressed: busy ? null : onPressed,
          style: FilledButton.styleFrom(
            minimumSize: const Size(_height, _height),
            padding: EdgeInsets.zero,
            shape: const StadiumBorder(),
            // Busy is not "disabled": keep the full color.
            disabledBackgroundColor: busy ? fill : null,
            disabledForegroundColor: busy ? onFill : null,
            textStyle: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          child: AnimatedSwitcher(
            duration: morph,
            // The label fades out in the first third of the shrink; the
            // spinner fades in once the pill is nearly a circle. (The
            // outgoing curve runs from 1 down to 0, hence .65..1.)
            switchInCurve: const Interval(.55, 1, curve: Curves.easeOut),
            switchOutCurve: const Interval(.65, 1, curve: Curves.easeIn),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween(begin: .6, end: 1.0).animate(animation),
                child: child,
              ),
            ),
            child: busy
                ? SizedBox.square(
                    key: const ValueKey('busy'),
                    dimension: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.8,
                      strokeCap: StrokeCap.round,
                      color: onFill,
                      backgroundColor: onFill.withValues(alpha: .18),
                    ),
                  )
                : Text(
                    l10n.signIn,
                    key: const ValueKey('idle'),
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.clip,
                  ),
          ),
        ),
      ),
    );
  }
}

/// Lays the button out [t] of the way from full width (0) to a circle (1),
/// centered. Unlike LayoutBuilder it can report its size ahead of layout,
/// which the scrolling login form asks for.
class _MorphLayout extends SingleChildLayoutDelegate {
  const _MorphLayout({required this.t, required this.height});

  final double t;
  final double height;

  double _full(BoxConstraints c) => c.hasBoundedWidth ? c.maxWidth : height;

  @override
  Size getSize(BoxConstraints constraints) =>
      constraints.constrain(Size(_full(constraints), height));

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tight(
        Size(height + (_full(constraints) - height) * (1 - t), height),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) =>
      Offset((size.width - childSize.width) / 2, 0);

  @override
  bool shouldRelayout(_MorphLayout old) => old.t != t || old.height != height;
}

/// A text field with its label above it (never a placeholder-only label).
class _AuthField extends StatelessWidget {
  const _AuthField({
    required this.controller,
    required this.label,
    required this.icon,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.obscureText = false,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
    this.validator,
    this.suffix,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final bool obscureText;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FormFieldValidator<String>? validator;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Merged so screen readers announce the label with the field.
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: theme.textTheme.titleSmall),
          Gaps.h8,
          TextFormField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            autofillHints: autofillHints,
            obscureText: obscureText,
            enabled: enabled,
            onChanged: onChanged,
            onFieldSubmitted: onSubmitted,
            validator: validator,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              prefixIcon: Icon(icon, size: 22),
              suffixIcon: suffix,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: Gaps.lg,
                vertical: Gaps.lg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "● school.example.com" pill: server status. Tap to change the server.
class _ServerChip extends StatelessWidget {
  const _ServerChip({required this.vm, required this.onTap});

  final LoginViewModel vm;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final reachable = vm.serverReachable;
    final color = switch (reachable) {
      null => context.status.warning,
      true => context.status.success,
      false => context.status.danger,
    };
    return Semantics(
      button: true,
      label:
          '${l10n.schoolServer}: ${vm.serverHost}. '
          '${reachable == false ? l10n.connectionFailed : l10n.connectionOk}',
      excludeSemantics: true,
      child: Material(
        color: color.withValues(alpha: .1),
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gaps.lg),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PulseDot(color: color, size: 9, animate: reachable == null),
                  Gaps.w4,
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 240),
                    child: Text(
                      vm.serverHost,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: color,
                      ),
                    ),
                  ),
                  Gaps.w8,
                  Icon(Icons.tune_rounded, size: 16, color: color),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.vm, required this.onChangeServer});

  final LoginViewModel vm;
  final VoidCallback onChangeServer;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final connection = vm.isConnectionError;
    final text = connection
        ? l10n.errorServerUnreachable(vm.serverHost)
        : vm.error?.describe(l10n) ??
              switch (vm.signOutReason) {
                SignOutReason.sessionExpired => l10n.errorSessionExpired,
                SignOutReason.accessDenied => l10n.errorAccessDenied,
                null => null,
              };

    return AnimatedSize(
      duration: Motion.medium,
      curve: Motion.enter,
      child: text == null
          ? const SizedBox(width: double.infinity)
          : Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: Gaps.lg),
              padding: const EdgeInsets.all(Gaps.md),
              decoration: BoxDecoration(
                color: context.status.danger.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(Radii.md),
                border: Border.all(
                  color: context.status.danger.withValues(alpha: .25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        connection
                            ? Icons.cloud_off_rounded
                            : Icons.error_outline_rounded,
                        color: context.status.danger,
                        size: 20,
                      ),
                      Gaps.w8,
                      Expanded(
                        child: Text(
                          text,
                          style: TextStyle(
                            color: context.status.danger,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (connection)
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton.icon(
                        onPressed: onChangeServer,
                        icon: const Icon(Icons.dns_rounded, size: 18),
                        label: Text(l10n.changeServer),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<LocaleController>();
    final current =
        (controller.locale ?? Localizations.localeOf(context)).languageCode;
    final next = current == 'ar' ? 'en' : 'ar';
    return TextButton.icon(
      onPressed: () => controller.setLocale(Locale(next)),
      style: TextButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: Colors.white.withValues(alpha: .12),
        shape: const StadiumBorder(),
        minimumSize: const Size(48, 44),
        padding: const EdgeInsets.symmetric(horizontal: Gaps.lg),
      ),
      icon: const Icon(Icons.translate_rounded, size: 18),
      label: Text(next == 'ar' ? 'العربية' : 'English'),
    );
  }
}
