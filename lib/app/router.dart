import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/garden/presentation/screens/growth_history_screen.dart';
import '../features/garden/presentation/screens/home_garden_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/reading/presentation/screens/reading_detail_screen.dart';
import '../features/reading_plan/application/providers/app_providers.dart';
import '../features/reading_plan/presentation/screens/reading_plan_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final onboardingNotifier = ValueNotifier<bool>(
    ref.read(mustardSeedProvider).profile.onboardingCompleted,
  );

  ref.listen<bool>(
    mustardSeedProvider.select((s) => s.profile.onboardingCompleted),
    (_, next) {
      onboardingNotifier.value = next;
    },
  );

  final router = GoRouter(
    initialLocation: onboardingNotifier.value ? '/garden' : '/onboarding',
    refreshListenable: onboardingNotifier,
    redirect: (context, state) {
      final onboardingDone = onboardingNotifier.value;
      final onOnboarding = state.matchedLocation == '/onboarding';
      if (!onboardingDone && !onOnboarding) {
        return '/onboarding';
      }
      if (onboardingDone && onOnboarding) {
        return '/garden';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _AppShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/garden',
                builder: (context, state) => const HomeGardenScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/plan',
                builder: (context, state) => const ReadingPlanScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/growth',
                builder: (context, state) => const GrowthHistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/reading/:assignmentId',
        builder: (context, state) {
          final id = state.pathParameters['assignmentId'] ?? '';
          return ReadingDetailScreen(assignmentId: id);
        },
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    onboardingNotifier.dispose();
  });

  return router;
});

class _AppShellScaffold extends StatelessWidget {
  const _AppShellScaffold({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.eco_outlined),
            selectedIcon: Icon(Icons.eco_rounded),
            label: 'Garden',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'Plan',
          ),
          NavigationDestination(
            icon: Icon(Icons.timeline_outlined),
            selectedIcon: Icon(Icons.timeline_rounded),
            label: 'Growth',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
