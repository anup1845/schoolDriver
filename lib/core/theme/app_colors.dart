import 'package:material_ui/material_ui.dart';

/// Raw swatches: lime and ink, after the reference screens (lime delivery
/// app, lime-on-black car app). Use the semantic roles in [AppColors], the
/// [ColorScheme] or [StatusColors] in widgets, never these directly.
abstract final class Swatches {
  // Lime: the brand highlight. Always put ink on it, never white.
  static const Color lime = Color(0xFFD4F36B);
  static const Color limeBright = Color(0xFFE3FA8A);
  static const Color limeSoft = Color(0xFFEEF7CC); // tinted chips, light
  static const Color limeWash = Color(0xFFF6FBE3);
  static const Color olive = Color(0xFF4B6200); // lime as text on light
  static const Color oliveDeep = Color(0xFF2B3800);
  static const Color moss = Color(0xFF283112); // lime-tinted dark fill

  // Ink: near-black with a faint green cast.
  static const Color ink = Color(0xFF121410);
  static const Color inkRaised = Color(0xFF1C1F18);
  static const Color inkSoft = Color(0xFF5A5F55);

  // Light page.
  static const Color paper = Color(0xFFF2F3EE); // page background
  static const Color paperDim = Color(0xFFEAECE4);
  static const Color paperDeep = Color(0xFFE2E5DB);
  static const Color hairline = Color(0xFFE0E3D8);
  static const Color field = Color(0xFF858A7F); // input border, 3:1 on white

  // Night.
  static const Color night = Color(0xFF0B0C0A);
  static const Color nightLowest = Color(0xFF070806);
  static const Color nightLow = Color(0xFF151713);
  static const Color nightMid = Color(0xFF1B1E18);
  static const Color nightHigh = Color(0xFF23281A);
  static const Color nightHighest = Color(0xFF282C23);
  static const Color nightLine = Color(0xFF2A2F25);
  static const Color nightOutline = Color(0xFF7D8475);
  static const Color nightInk = Color(0xFFEEF1E7);
  static const Color nightInkSoft = Color(0xFFA4AA9A);

  // Amber: warnings only.
  static const Color amber400 = Color(0xFFFFB74D);
  static const Color amber800 = Color(0xFF8B4000);

  // Status.
  static const Color cherry = Color(0xFFB3123A);
  static const Color sos = Color(0xFFC8102E);
  static const Color rubyDeep = Color(0xFF8F0417);
  static const Color pistachio700 = Color(0xFF2E6B2A);
  static const Color pistachio400 = Color(0xFF8FCF6A);
  static const Color midnight = Color(0xFF1857D6);
  static const Color sky = Color(0xFF93C5FD);
}

/// Brand roles. Contrast (WCAG 2.1) is checked in
/// `test/unit/theme_contrast_test.dart`.
abstract final class AppColors {
  /// Lime as text, links, route line and selected states on light surfaces
  /// (olive, 6.9:1 on white). Dark mode uses [Swatches.lime] instead.
  static const Color primary = Swatches.olive;

  /// The ink hero surfaces (login, Today's next trip, profile). White text
  /// on it: 18:1.
  static const Color primaryDark = Swatches.ink;

  /// Near-black: the main call to action on light pages.
  static const Color ink = Swatches.ink;

  /// Lime accents on [primaryDark] surfaces: text, progress, route.
  static const Color onDeepAccent = Swatches.lime;

  /// Lime fill (bus marker, highlight buttons). Put [onAccent] on it.
  static const Color accent = Swatches.lime;
  static const Color onAccent = Swatches.ink;

  /// Decorative lime (glows). Fails contrast as text or icon on light
  /// backgrounds, so never use it for either there.
  static const Color glow = Swatches.lime;

  // Status colors for the light theme, for places without a BuildContext
  // (map markers). In widgets use `context.status`, which follows dark mode.
  static const Color success = Swatches.pistachio700;
  static const Color warning = Swatches.amber800;
  static const Color danger = Swatches.cherry;
  static const Color info = Swatches.midnight;

  static const Color surfaceLight = Swatches.paper;
  static const Color surfaceDark = Swatches.night;

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Swatches.olive, Swatches.ink],
  );

  /// The ink hero with a lime glow rising from the top end corner.
  static const RadialGradient heroGradient = RadialGradient(
    center: AlignmentDirectional(.95, -1.1),
    radius: 1.35,
    colors: [Color(0xFF4F611A), Color(0xFF242A14), Swatches.ink],
    stops: [0, .45, 1],
  );

  /// Full-screen version of [heroGradient] (login, splash): the glow sits
  /// behind the illustration.
  static const RadialGradient screenGradient = RadialGradient(
    center: Alignment(0, -.45),
    radius: .95,
    colors: [Color(0xFF55691B), Color(0xFF232913), Swatches.ink],
    stops: [0, .5, 1],
  );

  static const LinearGradient sosGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Swatches.sos, Swatches.rubyDeep],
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
    danger: Color(0xFFFF8A9A),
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
      : Swatches.ink;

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

/// Card surfaces: a soft shadow in light mode, a hairline in dark mode
/// (shadows don't show on dark backgrounds).
abstract final class Surfaces {
  static BoxDecoration card(
    BuildContext context, {
    double radius = Radii.lg,
    Color? color,
    Color? borderColor,
    double borderWidth = 1,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    return BoxDecoration(
      color: color ?? scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color:
            borderColor ??
            (dark
                ? scheme.outlineVariant
                : scheme.outlineVariant.withValues(alpha: .7)),
        width: borderWidth,
      ),
      boxShadow: dark ? null : shadow,
    );
  }

  static const List<BoxShadow> shadow = [
    BoxShadow(color: Color(0x0D121410), blurRadius: 24, offset: Offset(0, 8)),
    BoxShadow(color: Color(0x0A121410), blurRadius: 3, offset: Offset(0, 1)),
  ];

  /// The ink hero with a lime glow (Today's next trip, profile).
  static BoxDecoration hero(BuildContext context, {double radius = Radii.xl}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      gradient: AppColors.heroGradient,
      borderRadius: BorderRadius.circular(radius),
      border: dark
          ? Border.all(color: Colors.white.withValues(alpha: .08))
          : null,
      boxShadow: dark
          ? null
          : const [
              BoxShadow(
                color: Color(0x33121410),
                blurRadius: 32,
                offset: Offset(0, 14),
              ),
            ],
    );
  }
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
  static const double sm = 14;
  static const double md = 20;
  static const double lg = 26;
  static const double xl = 34;
}

/// Shared motion tokens. Keep motion short and calm: this app is used
/// at the wheel. Widgets check [reduce] before decorative animation.
abstract final class Motion {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 350);
  static const Curve enter = Cubic(.2, .8, .2, 1); // --out
  static const Curve spring = Cubic(.34, 1.56, .64, 1); // --spring

  /// The phone asks for less motion (iOS Reduce Motion, Android
  /// "Remove animations").
  static bool reduce(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}
