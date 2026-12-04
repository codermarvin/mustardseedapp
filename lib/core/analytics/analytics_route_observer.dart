import 'dart:async';

import 'package:flutter/widgets.dart';

import 'analytics_service.dart';

/// [NavigatorObserver] that emits normalized `screen_view` events to
/// [AnalyticsService] without leaking raw route arguments or dynamic IDs.
class AnalyticsRouteObserver extends NavigatorObserver {
  AnalyticsRouteObserver(this._analytics);

  final AnalyticsService _analytics;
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
    if (rawName.startsWith('/reading')) return 'reading_detail';
    if (rawName == 'bible_webview') return 'bible_webview';
    return null;
  }

  void _recordRoute(Route<dynamic>? route) {
    if (route is! PageRoute) return;
    final normalized = normalizeRouteName(route.settings.name);
    if (normalized == null || normalized == _lastLoggedScreen) return;
    _lastLoggedScreen = normalized;
    unawaited(_analytics.logScreenView(normalized));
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
    _recordRoute(previousRoute);
  }
}
