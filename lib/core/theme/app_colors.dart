import 'package:material_ui/material_ui.dart';

/// Raw swatches from the design team's color plate ("UI UX COLOR PLATE").
/// Use the semantic roles in [AppColors], the [ColorScheme] or [StatusColors]
/// in widgets, never these directly.
abstract final class Swatches {
  // Teal UI (ready-made roles in the plate).
  static const Color tealPrimary = Color(0xFF0B3D3B);
  static const Color tealAccent = Color(0xFF14B8A6);
  static const Color tealSecondary = Color(0xFF99F6E4);
  static const Color tealSurface = Color(0xFFE6FFFB);
  static const Color tealBackground = Color(0xFFF8FFFE);

  // Tropical Aqua.
  static const Color aqua600 = Color(0xFF007E7A);
  static const Color aqua400 = Color(0xFF34DCC7);

  // Ocean Teal (dark surfaces).
  static const Color oceanDeep = Color(0xFF05161A);
  static const Color oceanSurface = Color(0xFF072E33);
  static const Color oceanRaised = Color(0xFF0F3D3E);

  // Arctic Slate / Slate UI (neutrals).
  static const Color slateInk = Color(0xFF06141B);
  static const Color slateMuted = Color(0xFF4A5C6A);
  static const Color slateOutline = Color(0xFF7B919C);
  static const Color slateSoft = Color(0xFF9BA8AB);
  static const Color slateLine = Color(0xFFCCD0CE);
  static const Color slateLineDark = Color(0xFF253745);

  // Amber Glow (school-bus color).
  static const Color amber400 = Color(0xFFFFB74D);
  static const Color amber800 = Color(0xFF8B4000);

  // Status.
  static const Color cherry = Color(0xFFD4193C);
  static const Color ruby = Color(0xFFE11D3A);
  static const Color rubyDeep = Color(0xFF8F0417);
  static const Color rubySoft = Color(0xFFFFA3AE);
  static const Color pistachio700 = Color(0xFF2E5D2C);
  static const Color pistachio400 = Color(0xFF8FCF6A);
  static const Color midnight = Color(0xFF1857D6);
  static const Color sky = Color(0xFF93C5FD);
}

/// Brand roles. Contrast (WCAG 2.1) is checked in
/// `test/unit/theme_contrast_test.dart`.
abstract final class AppColors {
  /// Buttons, links, focus, route line. White text on it: 4.9:1.
  static const Color primary = Swatches.aqua600;

  /// Deep brand teal: headers, gradient end. White text on it: 12:1.
  static const Color primaryDark = Swatches.tealPrimary;

  /// School-bus amber. Put [onAccent] on it (7:1), never white.
  static const Color accent = Swatches.amber400;
  static const Color onAccent = Swatches.tealPrimary;

  /// Decorative teal (glows, highlights). Fails contrast as text or icon on
  /// light backgrounds (2.5:1), so never use it for either there.
  static const Color glow = Swatches.tealAccent;

  // Status colors for the light theme, for places without a BuildContext
  // (map markers). In widgets use `context.status`, which follows dark mode.
  static const Color success = Swatches.pistachio700;
  static const Color warning = Swatches.amber800;
  static const Color danger = Swatches.cherry;
  static const Color info = Swatches.midnight;

  static const Color surfaceLight = Swatches.tealBackground;
  static const Color surfaceDark = Swatches.oceanDeep;

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Swatches.aqua600, Swatches.tealPrimary],
  );

  static const LinearGradient sosGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Swatches.ruby, Swatches.rubyDeep],
  );
}

/// Status colors that pass 4.5:1 as text on the theme's surfaces, in light
/// and dark mode. Read with `context.status`.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
  });

  static const light = StatusColors(
    success: Swatches.pistachio700,
    warning: Swatches.amber800,
    danger: Swatches.cherry,
    info: Swatches.midnight,
  );

  static const dark = StatusColors(
    success: Swatches.pistachio400,
    warning: Swatches.amber400,
    danger: Swatches.rubySoft,
    info: Swatches.sky,
  );

  final Color success;
  final Color warning;
  final Color danger;
  final Color info;

  /// Text/icon color for a filled [color] background.
  Color onFill(Color color) =>
      ThemeData.estimateBrightnessForColor(color) == Brightness.dark
      ? Colors.white
      : Swatches.oceanDeep;

  @override
  StatusColors copyWith({
    Color? success,
    Color? warning,
    Color? danger,
    Color? info,
  }) => StatusColors(
    success: success ?? this.success,
    warning: warning ?? this.warning,
    danger: danger ?? this.danger,
    info: info ?? this.info,
  );

  @override
  StatusColors lerp(StatusColors? other, double t) => other == null
      ? this
      : StatusColors(
          success: Color.lerp(success, other.success, t)!,
          warning: Color.lerp(warning, other.warning, t)!,
          danger: Color.lerp(danger, other.danger, t)!,
          info: Color.lerp(info, other.info, t)!,
        );
}

extension StatusColorsContext on BuildContext {
  StatusColors get status =>
      Theme.of(this).extension<StatusColors>() ?? StatusColors.light;
}

/// Spacing scale, so paddings stay consistent across screens.
abstract final class Gaps {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  static const SizedBox h4 = SizedBox(height: xs);
  static const SizedBox h8 = SizedBox(height: sm);
  static const SizedBox h12 = SizedBox(height: md);
  static const SizedBox h16 = SizedBox(height: lg);
  static const SizedBox h24 = SizedBox(height: xl);
  static const SizedBox h32 = SizedBox(height: xxl);
  static const SizedBox w4 = SizedBox(width: xs);
  static const SizedBox w8 = SizedBox(width: sm);
  static const SizedBox w12 = SizedBox(width: md);
  static const SizedBox w16 = SizedBox(width: lg);
}

abstract final class Radii {
  static const double sm = 10;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}
