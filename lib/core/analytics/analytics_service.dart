import 'dart:convert';
import 'dart:developer' as developer;

import 'analytics_events.dart';

/// Provider-agnostic analytics contract.
///
/// Feature code and controllers depend exclusively on this interface so the
/// underlying telemetry backend can be swapped, mocked in tests, or disabled
/// via user consent without touching callers.
abstract class AnalyticsService {
  const AnalyticsService();

  /// Whether analytics collection is currently enabled.
  bool get isEnabled;

  /// Enables or disables analytics collection at runtime.
  Future<void> setEnabled(bool enabled);

  /// Logs a sanitized domain event. Implementations must never throw.
  Future<void> logEvent(
    String name, {
    Map<String, Object?> parameters = const {},
  });

  /// Logs a normalized screen view (e.g. `garden`, `reading_detail`).
  Future<void> logScreenView(String screenName, {String? screenClass});

  /// Sets a non-PII user property (e.g. `theme_mode`, `growth_stage`).
  Future<void> setUserProperty({
    required String name,
    required String? value,
  });

  /// Clears cached analytics data on the device (e.g. upon user opt-out).
  Future<void> resetAnalyticsData();
}

/// Zero-network, zero-side-effect implementation used in unit/widget tests and
/// as a fallback when no analytics backend is configured.
class NoOpAnalyticsService extends AnalyticsService {
  const NoOpAnalyticsService();

  @override
  bool get isEnabled => false;

  @override
  Future<void> setEnabled(bool enabled) async {}

  @override
  Future<void> logEvent(
    String name, {
    Map<String, Object?> parameters = const {},
  }) async {}

  @override
  Future<void> logScreenView(String screenName, {String? screenClass}) async {}

  @override
  Future<void> setUserProperty({
    required String name,
    required String? value,
  }) async {}

  @override
  Future<void> resetAnalyticsData() async {}
}

/// Structured console logger for local development when Firebase native config
/// is not yet present on the machine.
class DebugAnalyticsService extends AnalyticsService {
  DebugAnalyticsService({bool initialEnabled = true})
    : _enabled = initialEnabled;

  bool _enabled;

  @override
  bool get isEnabled => _enabled;

  @override
  Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
    developer.log(
      jsonEncode({'type': 'analytics_consent', 'enabled': enabled}),
      name: 'Analytics',
    );
  }

  @override
  Future<void> logEvent(
    String name, {
    Map<String, Object?> parameters = const {},
  }) async {
    if (!_enabled) return;
    if (!AnalyticsSanitizer.isValidName(name)) {
      assert(false, 'Invalid analytics event name "$name".');
      return;
    }
    final sanitized = AnalyticsSanitizer.sanitizeParameters(parameters);
    developer.log(
      jsonEncode({'type': 'event', 'name': name, 'params': sanitized}),
      name: 'Analytics',
    );
  }

  @override
  Future<void> logScreenView(String screenName, {String? screenClass}) async {
    if (!_enabled) return;
    if (!AnalyticsSanitizer.isValidName(screenName)) {
      assert(false, 'Invalid analytics screen name "$screenName".');
      return;
    }
    developer.log(
      jsonEncode({
        'type': 'screen_view',
        'screen_name': screenName,
        'screen_class': screenClass,
      }),
      name: 'Analytics',
    );
  }

  @override
  Future<void> setUserProperty({
    required String name,
    required String? value,
  }) async {
    if (!_enabled) return;
    if (!AnalyticsSanitizer.isValidUserPropertyName(name)) {
      assert(false, 'Invalid analytics user property name "$name".');
      return;
    }
    final sanitizedValue = AnalyticsSanitizer.sanitizeUserPropertyValue(value);
    developer.log(
      jsonEncode({
        'type': 'user_property',
        'name': name,
        'value': sanitizedValue,
      }),
      name: 'Analytics',
    );
  }

  @override
  Future<void> resetAnalyticsData() async {
    developer.log(
      jsonEncode({'type': 'analytics_reset'}),
      name: 'Analytics',
    );
  }
}
