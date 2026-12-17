import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/locale_controller.dart';
import '../theme/app_colors.dart';

/// Switches between English and Arabic. Styled for the ink header.
class LanguageToggleButton extends StatelessWidget {
  const LanguageToggleButton({super.key});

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
