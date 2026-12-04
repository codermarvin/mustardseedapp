import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/analytics/analytics_events.dart';
import '../core/analytics/analytics_route_observer.dart';
import '../core/analytics/analytics_service.dart';
import '../core/widgets/app_bottom_navigation.dart';
import '../features/garden/presentation/screens/growth_history_screen.dart';
import '../features/garden/presentation/screens/home_garden_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/reading/presentation/screens/read_tab_screen.dart';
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

  final analytics = ref.watch(analyticsServiceProvider);

  final router = GoRouter(
    initialLocation: onboardingNotifier.value ? '/garden' : '/onboarding',
    refreshListenable: onboardingNotifier,
    observers: [AnalyticsRouteObserver(analytics)],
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
          return _AppShellScaffold(
            navigationShell: navigationShell,
            analytics: analytics,
          );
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
                path: '/read',
                builder: (context, state) => const ReadTabScreen(),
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
        ],
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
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
  const _AppShellScaffold({
    required this.navigationShell,
    required this.analytics,
  });

  static const List<String> _tabNames = ['garden', 'read', 'plan', 'growth'];

  final StatefulNavigationShell navigationShell;
  final AnalyticsService analytics;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: AppBottomNavigation(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          final previousIndex = navigationShell.currentIndex;
          if (index != previousIndex &&
              index >= 0 &&
              index < _tabNames.length &&
              previousIndex >= 0 &&
              previousIndex < _tabNames.length) {
            final nextTab = _tabNames[index];
            final prevTab = _tabNames[previousIndex];
            unawaited(
              analytics.logEvent(
                AnalyticsEventNames.tabSelected,
                parameters: {'tab_name': nextTab, 'previous_tab': prevTab},
              ),
            );
            unawaited(analytics.logScreenView(nextTab));
          }
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}
