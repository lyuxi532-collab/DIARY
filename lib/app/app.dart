import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:forui/forui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/design_system/theme.dart';
import '../core/design_system/forui_theme.dart';
import '../core/di.dart';
import '../features/settings/domain/settings_state.dart';
import '../l10n/l10n.dart';
import '../features/settings/data/settings_repository.dart';
import 'router.dart';

/// Root widget: theme comes from persisted settings before the first frame,
/// and one router serves the whole app.
class PageLogApp extends ConsumerWidget {
  const PageLogApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(currentSettingsProvider);
    ref.watch(trashJanitorProvider);
    ref.watch(welcomeSeedProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appName,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(
        palette: AppPalette.light,
        bodySize: settings.bodySize,
      ),
      darkTheme: buildAppTheme(
        palette: AppPalette.dark,
        bodySize: settings.bodySize,
      ),
      themeMode: settings.materialThemeMode,
      routerConfig: router,
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        final reduce =
            settings.reduceMotion == ReduceMotionMode.always ||
            mediaQuery.disableAnimations;
        final palette = context.palette;
        return MediaQuery(
          data: mediaQuery.copyWith(disableAnimations: reduce),
          child: FTheme(
            data: buildForuiTheme(palette),
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      localizationsDelegates: const <LocalizationsDelegate<Object>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        FlutterQuillLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
