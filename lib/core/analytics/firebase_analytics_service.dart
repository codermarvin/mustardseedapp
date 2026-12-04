import 'dart:convert';
import 'dart:developer' as developer;

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'analytics_events.dart';
import 'analytics_service.dart';

/// Firebase Analytics implementation of [AnalyticsService].
///
/// Wraps every SDK call in fault-isolated error handling and strips disallowed
/// PII keys via [AnalyticsSanitizer] before dispatch.
class FirebaseAnalyticsService extends AnalyticsService {
  FirebaseAnalyticsService._(this._analytics, {required bool initialEnabled})
    : _enabled = initialEnabled;

  final FirebaseAnalytics _analytics;
  bool _enabled;

  /// Initializes Firebase Core and returns a configured
  /// [FirebaseAnalyticsService].
  ///
  /// If native Firebase configuration (`google-services.json` /
  /// `GoogleService-Info.plist`) is not yet present on this build, falls back
  /// gracefully to [DebugAnalyticsService] in debug mode or
  /// [NoOpAnalyticsService] in release mode without crashing app startup.
  static Future<AnalyticsService> create({
    required bool initialEnabled,
    FirebaseOptions? options,
    FirebaseOptions Function()? optionsBuilder,
  }) async {
    try {
      final resolvedOptions = options ?? optionsBuilder?.call();
      if (Firebase.apps.isEmpty) {
        if (resolvedOptions != null) {
          await Firebase.initializeApp(options: resolvedOptions);
        } else {
          await Firebase.initializeApp();
        }
      }
      final analytics = FirebaseAnalytics.instance;
      await analytics.setAnalyticsCollectionEnabled(initialEnabled);
      return FirebaseAnalyticsService._(
        analytics,
        initialEnabled: initialEnabled,
      );
    } catch (error, stackTrace) {
      _logWarn(
        'Firebase Analytics unavailable; falling back to local analytics',
        error,
        stackTrace,
      );
      if (kDebugMode) {
        return DebugAnalyticsService(initialEnabled: initialEnabled);
      }
      return const NoOpAnalyticsService();
    }
  }

  @override
  bool get isEnabled => _enabled;

  @override
  Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
    try {
      await _analytics.setAnalyticsCollectionEnabled(enabled);
    } catch (error, stackTrace) {
      _logWarn('Failed to update Firebase analytics consent', error, stackTrace);
    }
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
    try {
      await _analytics.logEvent(
        name: name,
        parameters: sanitized.isEmpty ? null : sanitized,
      );
    } catch (error, stackTrace) {
      _logWarn('Failed to log Firebase event "$name"', error, stackTrace);
    }
  }

  @override
  Future<void> logScreenView(String screenName, {String? screenClass}) async {
    if (!_enabled) return;
    if (!AnalyticsSanitizer.isValidName(screenName)) {
      assert(false, 'Invalid analytics screen name "$screenName".');
      return;
    }
    try {
      await _analytics.logScreenView(
        screenName: screenName,
        screenClass: screenClass,
      );
    } catch (error, stackTrace) {
      _logWarn(
        'Failed to log Firebase screen_view "$screenName"',
        error,
        stackTrace,
      );
    }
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
    try {
      await _analytics.setUserProperty(name: name, value: sanitizedValue);
    } catch (error, stackTrace) {
      _logWarn(
        'Failed to set Firebase user property "$name"',
        error,
        stackTrace,
      );
    }
  }

  @override
  Future<void> resetAnalyticsData() async {
    try {
      await _analytics.resetAnalyticsData();
    } catch (error, stackTrace) {
      _logWarn(
        'Failed to reset Firebase analytics data',
        error,
        stackTrace,
      );
    }
  }

  static void _logWarn(String message, Object error, StackTrace stackTrace) {
    developer.log(
      jsonEncode({
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'level': 'warn',
        'message': message,
        'errorType': error.runtimeType.toString(),
      }),
      name: 'FirebaseAnalyticsService',
      error: error,
      stackTrace: stackTrace,
    );
  }
}
