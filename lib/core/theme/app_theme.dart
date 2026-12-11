import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  /// Bundled fonts (see pubspec.yaml). Arabic glyphs come from the fallback.
  static const fontFamily = 'Inter';
  static const fontFallback = ['NotoKufiArabic'];

  /// [tracking] tightens headings like the reference screens. Turn it off for
  /// right-to-left text: letter spacing breaks the joins of Arabic script.
  static ThemeData light({bool tracking = true}) =>
      _build(Brightness.light, tracking: tracking);
  static ThemeData dark({bool tracking = true}) =>
      _build(Brightness.dark, tracking: tracking);

  static ThemeData _build(Brightness brightness, {required bool tracking}) {
    final isDark = brightness == Brightness.dark;
    // Every role is set from the design plate so nothing is left to the
    // seed algorithm; pairs are contrast-checked in theme_contrast_test.dart.
    final scheme = isDark ? _darkScheme : _lightScheme;

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFallback,
      scaffoldBackgroundColor: scheme.surface,
      splashFactory: InkSparkle.splashFactory,
      extensions: [isDark ? StatusColors.dark : StatusColors.light],
    );
    final textTheme = _textTheme(
      base.textTheme,
      tracking: tracking,
    ).apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);

    // Field borders keep 3:1 against the field (WCAG 1.4.11).
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.md),
      borderSide: BorderSide(
        color: isDark ? scheme.outline : Swatches.field,
        width: 1.2,
      ),
    );
    // Pill buttons, as in the reference screens.
    const buttonShape = StadiumBorder();
    // The main call to action is ink in light mode and lime in dark mode:
    // the strongest mark on the page, in both.
    final ctaBackground = isDark ? Swatches.lime : AppColors.ink;
    final ctaForeground = isDark ? Swatches.ink : Colors.white;

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        elevation: isDark ? 0 : 3,
        shadowColor: AppColors.ink.withValues(alpha: .25),
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          side: BorderSide(
            color: isDark
                ? scheme.outlineVariant
                : scheme.outlineVariant.withValues(alpha: .7),
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          minimumSize: const Size(0, 48),
          textStyle: textTheme.labelMedium,
          selectedBackgroundColor: isDark ? Swatches.lime : AppColors.ink,
          selectedForegroundColor: isDark ? Swatches.ink : Colors.white,
          side: BorderSide(color: scheme.outlineVariant),
          shape: const StadiumBorder(),
        ),
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: Gaps.md,
        titleTextStyle: textTheme.titleSmall,
        subtitleTextStyle: textTheme.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        iconColor: scheme.onSurfaceVariant,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ctaBackground,
          foregroundColor: ctaForeground,
          disabledBackgroundColor: scheme.onSurface.withValues(alpha: .12),
          disabledForegroundColor: scheme.onSurface.withValues(alpha: .38),
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: Gaps.xl),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          shape: buttonShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          backgroundColor: scheme.surfaceContainerLow,
          minimumSize: const Size(64, 44),
          side: BorderSide(color: scheme.outlineVariant, width: 1.4),
          textStyle: textTheme.labelLarge,
          shape: buttonShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isDark ? scheme.primary : scheme.onSurface,
          minimumSize: const Size(48, 44),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Gaps.lg,
          vertical: Gaps.md + 2,
        ),
        hintStyle: textTheme.bodyLarge?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        border: outline,
        enabledBorder: outline,
        focusedBorder: outline.copyWith(
          borderSide: BorderSide(color: scheme.onSurface, width: 2),
        ),
        errorBorder: outline.copyWith(
          borderSide: BorderSide(color: scheme.error, width: 1.4),
        ),
        focusedErrorBorder: outline.copyWith(
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: isDark ? scheme.primary : AppColors.ink,
        linearTrackColor: scheme.outlineVariant.withValues(alpha: .6),
        circularTrackColor: scheme.outlineVariant.withValues(alpha: .6),
        linearMinHeight: 8,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      chipTheme: base.chipTheme.copyWith(
        labelStyle: textTheme.labelMedium,
        side: BorderSide(color: scheme.outlineVariant),
        selectedColor: Swatches.lime,
        checkmarkColor: Swatches.ink,
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: Swatches.ink,
        ),
        shape: const StadiumBorder(),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Swatches.ink : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Swatches.lime : null,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Swatches.lime : null,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? Swatches.nightHighest : AppColors.ink,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: isDark ? Swatches.nightInk : Colors.white,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.md),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        showDragHandle: true,
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: scheme.outlineVariant,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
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

  /// Type scale: a 15 px body, semibold titles and bold, slightly tight
  /// headings, close to the platform defaults. Sizes follow the system
  /// text size, so drivers who need bigger text still get it.
  static TextTheme _textTheme(TextTheme base, {required bool tracking}) {
    TextStyle? style(
      TextStyle? s,
      double size,
      FontWeight weight,
      double track, {
      double height = 1.25,
    }) => s?.copyWith(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFallback,
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: tracking ? track * size : 0,
    );

    // Heavy, tight headings like the reference screens.
    const heavy = FontWeight.w800;
    const bold = FontWeight.w700;
    const semi = FontWeight.w600;
    const regular = FontWeight.w400;
    return base.copyWith(
      displayLarge: style(base.displayLarge, 34, heavy, -.035, height: 1.05),
      displayMedium: style(base.displayMedium, 30, heavy, -.035, height: 1.05),
      displaySmall: style(base.displaySmall, 27, heavy, -.03, height: 1.1),
      headlineLarge: style(base.headlineLarge, 24, heavy, -.03, height: 1.15),
      headlineMedium: style(base.headlineMedium, 21, heavy, -.025, height: 1.2),
      headlineSmall: style(base.headlineSmall, 18.5, bold, -.015, height: 1.25),
      titleLarge: style(base.titleLarge, 16.5, semi, -.01),
      titleMedium: style(base.titleMedium, 15, semi, -.005),
      titleSmall: style(base.titleSmall, 14, semi, 0),
      bodyLarge: style(base.bodyLarge, 15, regular, 0, height: 1.5),
      bodyMedium: style(base.bodyMedium, 13.5, regular, 0, height: 1.45),
      bodySmall: style(base.bodySmall, 12, regular, 0, height: 1.4),
      labelLarge: style(base.labelLarge, 14.5, semi, 0),
      labelMedium: style(base.labelMedium, 12.5, semi, 0),
      labelSmall: style(base.labelSmall, 11, semi, .03),
    );
  }

  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.primary,
    onPrimary: Colors.white,
    primaryContainer: Swatches.limeSoft,
    onPrimaryContainer: Swatches.oliveDeep,
    secondary: AppColors.accent,
    onSecondary: AppColors.onAccent,
    secondaryContainer: Swatches.lime,
    onSecondaryContainer: Swatches.ink,
    tertiary: Swatches.ink,
    onTertiary: Colors.white,
    error: Swatches.cherry,
    onError: Colors.white,
    errorContainer: Color(0xFFFDEBEE),
    onErrorContainer: Swatches.rubyDeep,
    surface: Swatches.paper,
    onSurface: Swatches.ink,
    onSurfaceVariant: Swatches.inkSoft,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Colors.white,
    surfaceContainer: Swatches.paperDim,
    surfaceContainerHigh: Swatches.limeWash,
    surfaceContainerHighest: Swatches.paperDeep,
    outline: Swatches.field,
    outlineVariant: Swatches.hairline,
    inverseSurface: Swatches.ink,
    onInverseSurface: Swatches.paper,
    inversePrimary: Swatches.lime,
    shadow: Colors.black,
    scrim: Colors.black,
    surfaceTint: Colors.transparent,
  );

  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Swatches.lime,
    onPrimary: Swatches.ink,
    primaryContainer: Swatches.moss,
    onPrimaryContainer: Swatches.limeBright,
    secondary: AppColors.accent,
    onSecondary: AppColors.onAccent,
    secondaryContainer: Swatches.lime,
    onSecondaryContainer: Swatches.ink,
    tertiary: Swatches.limeBright,
    onTertiary: Swatches.night,
    error: Color(0xFFFF8A9A),
    onError: Swatches.night,
    errorContainer: Color(0xFF3A1219),
    onErrorContainer: Color(0xFFFFD9DE),
    surface: Swatches.night,
    onSurface: Swatches.nightInk,
    onSurfaceVariant: Swatches.nightInkSoft,
    surfaceContainerLowest: Swatches.nightLowest,
    surfaceContainerLow: Swatches.nightLow,
    surfaceContainer: Swatches.nightMid,
    surfaceContainerHigh: Swatches.nightHigh,
    surfaceContainerHighest: Swatches.nightHighest,
    outline: Swatches.nightOutline,
    outlineVariant: Swatches.nightLine,
    inverseSurface: Swatches.nightInk,
    onInverseSurface: Swatches.night,
    inversePrimary: AppColors.primary,
    shadow: Colors.black,
    scrim: Colors.black,
    surfaceTint: Colors.transparent,
  );
}
