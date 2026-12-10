import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n_extensions.dart';
import '../../core/services/locale_controller.dart';
import '../../core/services/session_manager.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/pulse_dot.dart';
import 'login_view_model.dart';
import 'server_settings_sheet.dart';
import 'widgets/road_scene.dart';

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
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final keyboardOpen = media.viewInsets.bottom > 0;
    final heroHeight = media.size.height * .3;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.primaryDark,
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: AppColors.brandGradient),
          child: Column(
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Gaps.xl,
                    Gaps.md,
                    Gaps.lg,
                    0,
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.directions_bus_rounded,
                          color: AppColors.onAccent,
                          size: 22,
                        ),
                      ),
                      Gaps.w12,
                      Expanded(
                        child: Text(
                          l10n.appTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const _LanguageToggle(),
                    ],
                  ).animate().fadeIn(duration: 400.ms),
                ),
              ),
              // Headline + animated road. Folds away when the keyboard opens.
              AnimatedContainer(
                duration: 300.ms,
                curve: Curves.easeOutCubic,
                height: keyboardOpen ? Gaps.lg : heroHeight,
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    minHeight: heroHeight,
                    maxHeight: heroHeight,
                    child: Column(
                      children: [
                        Gaps.h16,
                        Text(
                              l10n.loginHeadline,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.3,
                              ),
                            )
                            .animate()
                            .fadeIn(delay: 150.ms, duration: 500.ms)
                            .slideY(begin: .3, curve: Curves.easeOutCubic),
                        const Expanded(child: RoadScene()),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child:
                    DecoratedBox(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(Radii.xl),
                            ),
                          ),
                          child: SingleChildScrollView(
                            padding: EdgeInsets.fromLTRB(
                              Gaps.xl,
                              Gaps.xl,
                              Gaps.xl,
                              Gaps.xl + media.padding.bottom,
                            ),
                            child: _LoginForm(
                              formKey: _formKey,
                              loginController: _loginController,
                              passwordController: _passwordController,
                              passwordFocus: _passwordFocus,
                              onSubmit: _submit,
                              onServerTap: _openServerSettings,
                            ),
                          ),
                        )
                        .animate()
                        .slideY(
                          begin: .25,
                          duration: 600.ms,
                          curve: Curves.easeOutCubic,
                        )
                        .fadeIn(duration: 400.ms),
              ),
            ],
          ),
        ),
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
          children:
              [
                    Text(
                      l10n.loginTitle,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.3,
                      ),
                    ),
                    Gaps.h4,
                    Text(
                      l10n.loginSubtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Gaps.h24,
                    _ErrorBanner(vm: vm, onChangeServer: onServerTap),
                    _AuthField(
                      controller: loginController,
                      label: l10n.emailOrUsername,
                      icon: Icons.mail_rounded,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [
                        AutofillHints.username,
                        AutofillHints.email,
                      ],
                      enabled: !vm.isBusy,
                      onChanged: (_) => vm.clearError(),
                      onSubmitted: (_) => passwordFocus.requestFocus(),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? l10n.fieldRequired
                          : null,
                    ),
                    Gaps.h16,
                    _AuthField(
                      controller: passwordController,
                      focusNode: passwordFocus,
                      label: l10n.password,
                      icon: Icons.lock_rounded,
                      obscureText: vm.obscurePassword,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      enabled: !vm.isBusy,
                      onChanged: (_) => vm.clearError(),
                      onSubmitted: (_) => onSubmit(),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? l10n.fieldRequired : null,
                      suffix: IconButton(
                        tooltip: vm.obscurePassword
                            ? l10n.showPassword
                            : l10n.hidePassword,
                        onPressed: vm.togglePasswordVisibility,
                        icon: AnimatedSwitcher(
                          duration: 200.ms,
                          transitionBuilder: (child, a) => RotationTransition(
                            turns: Tween(begin: .75, end: 1.0).animate(a),
                            child: FadeTransition(opacity: a, child: child),
                          ),
                          child: Icon(
                            vm.obscurePassword
                                ? Icons.visibility_rounded
                                : Icons.visibility_off_rounded,
                            key: ValueKey(vm.obscurePassword),
                          ),
                        ),
                      ),
                    ),
                    Gaps.h24,
                    _SignInButton(
                      busy: vm.isBusy,
                      label: l10n.signIn,
                      onPressed: onSubmit,
                    ),
                    Gaps.h24,
                    Center(
                      child: _ServerChip(vm: vm, onTap: onServerTap),
                    ),
                    Gaps.h12,
                    Text(
                      l10n.loginHelp,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ]
                  .animate(interval: 50.ms, delay: 250.ms)
                  .fadeIn(duration: 350.ms)
                  .slideY(begin: .2),
        ),
      ),
    );
  }
}

/// Filled text field whose icon tile lights up on focus.
class _AuthField extends StatefulWidget {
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
  State<_AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<_AuthField> {
  late final FocusNode _focus = widget.focusNode ?? FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  void _onFocus() => setState(() {});

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    if (widget.focusNode == null) _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final focused = _focus.hasFocus;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.md),
      borderSide: BorderSide.none,
    );

    return TextFormField(
      controller: widget.controller,
      focusNode: _focus,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      obscureText: widget.obscureText,
      enabled: widget.enabled,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      validator: widget.validator,
      style: const TextStyle(fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: widget.label,
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        border: border,
        enabledBorder: border,
        disabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: border.copyWith(
          borderSide: BorderSide(color: context.status.danger),
        ),
        focusedErrorBorder: border.copyWith(
          borderSide: BorderSide(color: context.status.danger, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Gaps.lg,
          vertical: 18,
        ),
        prefixIcon: Padding(
          padding: const EdgeInsetsDirectional.only(start: 10, end: 8),
          child: AnimatedContainer(
            duration: 200.ms,
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: focused
                  ? scheme.primary
                  : scheme.primary.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(Radii.sm),
            ),
            child: Icon(
              widget.icon,
              size: 20,
              color: focused ? scheme.onPrimary : scheme.primary,
            ),
          ),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 56),
        suffixIcon: widget.suffix,
      ),
    );
  }
}

/// Gradient button that morphs into a round spinner while signing in.
class _SignInButton extends StatelessWidget {
  const _SignInButton({
    required this.busy,
    required this.label,
    required this.onPressed,
  });

  final bool busy;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => Center(
      child: AnimatedContainer(
        duration: 350.ms,
        curve: Curves.easeInOutCubic,
        width: busy ? 58 : c.maxWidth,
        height: 58,
        decoration: BoxDecoration(
          gradient: AppColors.brandGradient,
          borderRadius: BorderRadius.circular(busy ? 29 : Radii.md),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: .35),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(busy ? 29 : Radii.md),
            onTap: busy ? null : onPressed,
            child: Center(
              child: AnimatedSwitcher(
                duration: 200.ms,
                child: busy
                    ? const SizedBox(
                        key: ValueKey('busy'),
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.6,
                          color: Colors.white,
                        ),
                      )
                    : FittedBox(
                        key: const ValueKey('label'),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Gaps.w8,
                            const Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Server status dot + host. Tap to change the school server.
class _ServerChip extends StatelessWidget {
  const _ServerChip({required this.vm, required this.onTap});

  final LoginViewModel vm;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reachable = vm.serverReachable;
    final color = switch (reachable) {
      null => context.status.warning,
      true => context.status.success,
      false => context.status.danger,
    };
    return Material(
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: .5),
      borderRadius: BorderRadius.circular(Radii.xl),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.xl),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(4, 4, Gaps.md, 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PulseDot(color: color, size: 8, animate: reachable != false),
              Icon(
                vm.serverIsSecure ? Icons.lock_rounded : Icons.dns_rounded,
                size: 15,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              Gaps.w4,
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: Text(
                  vm.serverHost,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Gaps.w4,
              Icon(
                Icons.edit_rounded,
                size: 14,
                color: theme.colorScheme.primary,
              ),
            ],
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
      duration: 250.ms,
      curve: Curves.easeOut,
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
            ).animate().shakeX(hz: 4, amount: 4, duration: 400.ms),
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
        padding: const EdgeInsets.symmetric(horizontal: Gaps.md),
      ),
      icon: const Icon(Icons.translate_rounded, size: 18),
      label: Text(next == 'ar' ? 'العربية' : 'English'),
    );
  }
}
