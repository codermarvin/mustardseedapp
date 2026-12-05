import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../features/reading_plan/application/providers/app_providers.dart';
import '../l10n/l10n_extensions.dart';
import 'router.dart';
import 'splash_overlay.dart';

class MustardSeedApp extends ConsumerWidget {
  const MustardSeedApp({super.key, this.showSplash = false});

  final bool showSplash;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeModeStr = ref.watch(
      mustardSeedProvider.select((s) => s.settings.themeMode),
    );

    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appName,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: AppTheme.parseThemeMode(themeModeStr),
      routerConfig: router,
      builder: showSplash
          ? (context, child) =>
                SplashOverlay(child: child ?? const SizedBox.shrink())
          : null,
    );
  }
}
