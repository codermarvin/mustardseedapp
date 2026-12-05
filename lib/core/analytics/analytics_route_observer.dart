import 'dart:async';

import 'package:flutter/widgets.dart';

import 'analytics_service.dart';

/// [NavigatorObserver] that emits normalized `screen_view` events to
/// [AnalyticsService] without leaking raw route arguments or dynamic IDs.
class AnalyticsRouteObserver extends NavigatorObserver {
  AnalyticsRouteObserver(
    this._analytics, {
    this.activeShellScreenProvider,
  });

  final AnalyticsService _analytics;
  final String? Function()? activeShellScreenProvider;
  String? _lastLoggedScreen;

  /// Maps raw GoRouter / Material route names to clean canonical screen names.
  static String? normalizeRouteName(String? rawName) {
    if (rawName == null || rawName.isEmpty) return null;
    if (rawName == '/onboarding') return 'onboarding';
    if (rawName == '/garden') return 'garden';
    if (rawName == '/read') return 'read';
    if (rawName == '/plan') return 'plan';
    if (rawName == '/growth') return 'growth';
    if (rawName == '/settings') return 'settings';
    if (rawName == '/goals') return 'manage_goals';
    if (rawName == '/goals/new' ||
        (rawName.startsWith('/goals/') && rawName.endsWith('/edit'))) {
      return 'goal_builder';
    }
    if (rawName.startsWith('/reading')) return 'reading_detail';
    if (rawName == 'bible_webview') return 'bible_webview';
    return null;
  }

  /// Records a canonical screen view (such as a shell branch switch) while
  /// keeping deduplication state synchronized with navigator transitions.
  void recordScreen(String screenName) {
    if (screenName.isEmpty || screenName == _lastLoggedScreen) return;
    _lastLoggedScreen = screenName;
    unawaited(_analytics.logScreenView(screenName));
  }

  void _recordRoute(Route<dynamic>? route, {bool isPop = false}) {
    if (route is! PageRoute) return;
    final rawName = route.settings.name;
    final String? normalized;
    if (rawName == null || rawName.isEmpty) {
      normalized = activeShellScreenProvider?.call();
      if (normalized == null || normalized.isEmpty) {
        if (isPop) {
          _lastLoggedScreen = null;
        }
        return;
      }
    } else {
      normalized = normalizeRouteName(rawName);
      if (normalized == null) return;
    }
    recordScreen(normalized);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _recordRoute(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _recordRoute(newRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _recordRoute(previousRoute, isPop: true);
  }
}
