import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder;
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    // Every role is set from the design plate so nothing is left to the
    // seed algorithm; pairs are contrast-checked in theme_contrast_test.dart.
    final scheme = isDark ? _darkScheme : _lightScheme;

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      scaffoldBackgroundColor: scheme.surface,
      extensions: [isDark ? StatusColors.dark : StatusColors.light],
    );
    final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
        .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);

    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.md),
      borderSide: BorderSide(color: scheme.outlineVariant),
    );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: isDark ? .3 : .5),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          textStyle: textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.md),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          textStyle: textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.md),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Gaps.lg,
          vertical: Gaps.lg,
        ),
        border: outline,
        enabledBorder: outline,
        focusedBorder: outline.copyWith(
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: outline.copyWith(
          borderSide: BorderSide(color: scheme.error),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHighest,
        circularTrackColor: scheme.surfaceContainerHighest,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.sm),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.md),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }

  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.primary,
    onPrimary: Colors.white,
    primaryContainer: Swatches.tealSecondary,
    onPrimaryContainer: Swatches.tealPrimary,
    secondary: AppColors.accent,
    onSecondary: AppColors.onAccent,
    secondaryContainer: Color(0xFFFFE0B2),
    onSecondaryContainer: Color(0xFF3D1F00),
    tertiary: Swatches.tealPrimary,
    onTertiary: Colors.white,
    error: Swatches.cherry,
    onError: Colors.white,
    errorContainer: Color(0xFFFFE8EB),
    onErrorContainer: Swatches.rubyDeep,
    surface: Swatches.tealBackground,
    onSurface: Swatches.slateInk,
    onSurfaceVariant: Swatches.slateMuted,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Colors.white,
    surfaceContainer: Color(0xFFF0FBF9),
    surfaceContainerHigh: Swatches.tealSurface,
    surfaceContainerHighest: Color(0xFFDDF3EF),
    outline: Swatches.slateOutline,
    outlineVariant: Swatches.slateLine,
    inverseSurface: Swatches.oceanSurface,
    onInverseSurface: Swatches.tealSurface,
    inversePrimary: Swatches.aqua400,
    shadow: Colors.black,
    scrim: Colors.black,
    surfaceTint: Colors.transparent,
  );

  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Swatches.aqua400,
    onPrimary: Swatches.oceanDeep,
    primaryContainer: Swatches.oceanRaised,
    onPrimaryContainer: Swatches.tealSecondary,
    secondary: AppColors.accent,
    onSecondary: AppColors.onAccent,
    secondaryContainer: Color(0xFF3D1F00),
    onSecondaryContainer: Color(0xFFFFE0B2),
    tertiary: Swatches.tealSecondary,
    onTertiary: Swatches.oceanDeep,
    error: Swatches.rubySoft,
    onError: Swatches.oceanDeep,
    errorContainer: Color(0xFF5B0A14),
    onErrorContainer: Color(0xFFFFE8EB),
    surface: Swatches.oceanDeep,
    onSurface: Swatches.tealSurface,
    onSurfaceVariant: Swatches.slateSoft,
    surfaceContainerLowest: Color(0xFF03100F),
    surfaceContainerLow: Swatches.oceanSurface,
    surfaceContainer: Swatches.oceanSurface,
    surfaceContainerHigh: Swatches.oceanRaised,
    surfaceContainerHighest: Color(0xFF15484A),
    outline: Swatches.slateOutline,
    outlineVariant: Swatches.slateLineDark,
    inverseSurface: Swatches.tealSurface,
    onInverseSurface: Swatches.oceanDeep,
    inversePrimary: AppColors.primary,
    shadow: Colors.black,
    scrim: Colors.black,
    surfaceTint: Colors.transparent,
  );
}
