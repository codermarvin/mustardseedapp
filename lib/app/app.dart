import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../features/reading_plan/application/providers/app_providers.dart';
import 'router.dart';

class MustardSeedApp extends ConsumerWidget {
  const MustardSeedApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeModeStr = ref.watch(
      mustardSeedProvider.select((s) => s.settings.themeMode),
    );

    return MaterialApp.router(
      title: 'Mustard Seed',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: AppTheme.parseThemeMode(themeModeStr),
      routerConfig: router,
    );
  }
}
