import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';

import '../../../core/config/store_config.dart';

/// Platform abstraction for native in-app review prompts and store listings.
abstract class InAppReviewService {
  Future<bool> isAvailable();

  /// Requests the OS-native in-app review dialog.
  ///
  /// Returns `true` when the request completed without throwing; note that
  /// iOS and Android may still throttle or suppress the dialog silently.
  Future<bool> requestReview();

  /// Opens the app's Play Store or App Store listing page directly.
  Future<bool> openStoreListing({String? appStoreId});
}

/// `in_app_review` implementation of [InAppReviewService].
class PlatformInAppReviewService implements InAppReviewService {
  PlatformInAppReviewService({InAppReview? instance})
    : _inAppReview = instance ?? InAppReview.instance;

  final InAppReview _inAppReview;

  @override
  Future<bool> isAvailable() async {
    if (kIsWeb) return false;
    try {
      return await _inAppReview.isAvailable();
    } catch (error, stackTrace) {
      _logWarn('Failed to check in-app review availability', error, stackTrace);
      return false;
    }
  }

  @override
  Future<bool> requestReview() async {
    if (kIsWeb) return false;
    try {
      await _inAppReview.requestReview();
      return true;
    } catch (error, stackTrace) {
      _logWarn('Failed to request in-app review', error, stackTrace);
      return false;
    }
  }

  @override
  Future<bool> openStoreListing({String? appStoreId}) async {
    if (kIsWeb) return false;
    final validatedId = StoreConfig.validateIosAppStoreId(appStoreId);
    final isApplePlatform =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
    if (isApplePlatform && validatedId == null) {
      _logWarn(
        'Cannot open Apple App Store listing because IOS_APP_STORE_ID is missing or invalid',
        StateError('Invalid or missing IOS_APP_STORE_ID'),
        StackTrace.current,
      );
      return false;
    }

    try {
      await _inAppReview.openStoreListing(appStoreId: validatedId);
      return true;
    } catch (error, stackTrace) {
      _logWarn('Failed to open store listing', error, stackTrace);
      return false;
    }
  }

  static void _logWarn(String message, Object error, StackTrace stackTrace) {
    developer.log(
      jsonEncode({
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'level': 'warn',
        'message': message,
        'errorType': error.runtimeType.toString(),
        'errorMessage': error.toString(),
      }),
      name: 'InAppReviewService',
      error: error,
      stackTrace: stackTrace,
    );
  }
}
