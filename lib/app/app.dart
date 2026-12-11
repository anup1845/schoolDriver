import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/router/app_router.dart';
import '../core/services/locale_controller.dart';
import '../core/services/theme_controller.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../l10n/generated/app_localizations.dart';
import 'dependencies.dart';

class SchoolDriverApp extends StatefulWidget {
  const SchoolDriverApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<SchoolDriverApp> createState() => _SchoolDriverAppState();
}

class _SchoolDriverAppState extends State<SchoolDriverApp> {
  late final GoRouter _router = buildRouter(widget.dependencies.session);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: widget.dependencies.providers,
    child: Consumer2<LocaleController, ThemeController>(
      builder: (context, localeController, themeController, _) =>
          MaterialApp.router(
            onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeController.mode,
            themeAnimationDuration: Motion.medium,
            themeAnimationCurve: Motion.enter,
            locale: localeController.locale,
            supportedLocales: LocaleController.supported,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            routerConfig: _router,
            // Arabic: same theme without letter spacing (it breaks the joins).
            builder: (context, child) {
              if (Directionality.of(context) != TextDirection.rtl) {
                return child!;
              }
              final dark = Theme.of(context).brightness == Brightness.dark;
              return Theme(
                data: dark
                    ? AppTheme.dark(tracking: false)
                    : AppTheme.light(tracking: false),
                child: child!,
              );
            },
          ),
    ),
  );
}
