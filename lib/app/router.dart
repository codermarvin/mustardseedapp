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
import '../features/goals/presentation/screens/goal_builder_screen.dart';
import '../features/goals/presentation/screens/manage_goals_screen.dart';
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

  final analytics = ref.read(analyticsServiceProvider);
  late final GoRouter router;
  final routeObserver = AnalyticsRouteObserver(
    analytics,
    activeShellScreenProvider: () =>
        AnalyticsRouteObserver.normalizeRouteName(
          router.routerDelegate.currentConfiguration.uri.path,
        ) ??
        'garden',
  );

  router = GoRouter(
    initialLocation: onboardingNotifier.value ? '/garden' : '/onboarding',
    refreshListenable: onboardingNotifier,
    observers: [routeObserver],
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
            routeObserver: routeObserver,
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
        path: '/goals',
        builder: (context, state) => const ManageGoalsScreen(),
      ),
      GoRoute(
        path: '/goals/new',
        builder: (context, state) => const GoalBuilderScreen(),
      ),
      GoRoute(
        path: '/goals/:goalId/edit',
        builder: (context, state) {
          final goalId = state.pathParameters['goalId'] ?? '';
          return GoalBuilderScreen(goalId: goalId);
        },
      ),
      GoRoute(
        path: '/reading/:goalId/:assignmentId',
        builder: (context, state) {
          final goalId = state.pathParameters['goalId'] ?? '';
          final id = state.pathParameters['assignmentId'] ?? '';
          return ReadingDetailScreen(assignmentId: id, goalId: goalId);
        },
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

class _AppShellScaffold extends StatefulWidget {
  const _AppShellScaffold({
    required this.navigationShell,
    required this.analytics,
    required this.routeObserver,
  });

  static const List<String> _tabNames = ['garden', 'read', 'plan', 'growth'];

  final StatefulNavigationShell navigationShell;
  final AnalyticsService analytics;
  final AnalyticsRouteObserver routeObserver;

  @override
  State<_AppShellScaffold> createState() => _AppShellScaffoldState();
}

class _AppShellScaffoldState extends State<_AppShellScaffold> {
  late int _lastBranchIndex;

  @override
  void initState() {
    super.initState();
    _lastBranchIndex = widget.navigationShell.currentIndex;
  }

  @override
  void didUpdateWidget(covariant _AppShellScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    final index = widget.navigationShell.currentIndex;
    if (index != _lastBranchIndex &&
        index >= 0 &&
        index < _AppShellScaffold._tabNames.length) {
      _lastBranchIndex = index;
      widget.routeObserver.recordScreen(_AppShellScaffold._tabNames[index]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.navigationShell,
      bottomNavigationBar: AppBottomNavigation(
        selectedIndex: widget.navigationShell.currentIndex,
        onDestinationSelected: (index) {
          final previousIndex = widget.navigationShell.currentIndex;
          if (index != previousIndex &&
              index >= 0 &&
              index < _AppShellScaffold._tabNames.length &&
              previousIndex >= 0 &&
              previousIndex < _AppShellScaffold._tabNames.length) {
            final nextTab = _AppShellScaffold._tabNames[index];
            final prevTab = _AppShellScaffold._tabNames[previousIndex];
            _lastBranchIndex = index;
            unawaited(
              widget.analytics.logEvent(
                AnalyticsEventNames.tabSelected,
                parameters: {'tab_name': nextTab, 'previous_tab': prevTab},
              ),
            );
            widget.routeObserver.recordScreen(nextTab);
          }
          widget.navigationShell.goBranch(
            index,
            initialLocation: index == widget.navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}
