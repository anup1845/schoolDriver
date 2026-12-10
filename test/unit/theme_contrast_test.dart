import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:school_driver/core/theme/app_colors.dart';
import 'package:school_driver/core/theme/app_theme.dart';

/// WCAG 2.1 contrast ratio.
double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + .05) / (math.min(la, lb) + .05);
}

const _text = 4.5; // AA, normal text
const _ui = 3.0; // AA, icons, large text, input borders

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Only colors are checked: don't download fonts in tests.
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  for (final dark in [false, true]) {
    group(dark ? 'dark theme' : 'light theme', () {
      late ColorScheme s;
      late StatusColors status;
      setUp(() {
        final theme = dark ? AppTheme.dark() : AppTheme.light();
        s = theme.colorScheme;
        status = theme.extension<StatusColors>()!;
      });

      void expectPair(String name, Color fg, Color bg, double min) {
        final r = contrast(fg, bg);
        expect(
          r,
          greaterThanOrEqualTo(min),
          reason: '$name is ${r.toStringAsFixed(2)}:1',
        );
      }

      test('text on surfaces', () {
        for (final bg in [
          s.surface,
          s.surfaceContainerLow,
          s.surfaceContainerHigh,
        ]) {
          expectPair('onSurface', s.onSurface, bg, _text);
          expectPair('onSurfaceVariant', s.onSurfaceVariant, bg, _text);
          expectPair('primary as text', s.primary, bg, _text);
          expectPair('error as text', s.error, bg, _text);
        }
      });

      test('filled roles', () {
        expectPair('onPrimary', s.onPrimary, s.primary, _text);
        expectPair(
          'onSecondary (bus amber)',
          s.onSecondary,
          s.secondary,
          _text,
        );
        expectPair(
          'onPrimaryContainer',
          s.onPrimaryContainer,
          s.primaryContainer,
          _text,
        );
        expectPair(
          'onSecondaryContainer',
          s.onSecondaryContainer,
          s.secondaryContainer,
          _text,
        );
        expectPair('onError', s.onError, s.error, _text);
        expectPair(
          'onErrorContainer',
          s.onErrorContainer,
          s.errorContainer,
          _text,
        );
        expectPair(
          'onInverseSurface',
          s.onInverseSurface,
          s.inverseSurface,
          _text,
        );
      });

      test('status colors as text', () {
        for (final bg in [s.surface, s.surfaceContainerLow]) {
          expectPair('success', status.success, bg, _text);
          expectPair('warning', status.warning, bg, _text);
          expectPair('danger', status.danger, bg, _text);
          expectPair('info', status.info, bg, _text);
        }
      });

      test('outline is visible', () {
        expectPair('outline', s.outline, s.surfaceContainerLow, _ui);
      });
    });
  }

  test('brand fills carry white text in both themes', () {
    for (final c in [
      AppColors.primary,
      AppColors.primaryDark,
      AppColors.success,
      AppColors.danger,
      AppColors.warning,
      ...AppColors.brandGradient.colors,
      ...AppColors.sosGradient.colors,
    ]) {
      expect(
        contrast(Colors.white, c),
        greaterThanOrEqualTo(_text),
        reason: '$c',
      );
    }
    expect(
      contrast(AppColors.onAccent, AppColors.accent),
      greaterThanOrEqualTo(_text),
    );
  });

  test('decorative glow is never safe as text on light surfaces', () {
    // Documents why AppColors.glow is decoration only.
    expect(contrast(AppColors.glow, AppColors.surfaceLight), lessThan(_ui));
  });
}
