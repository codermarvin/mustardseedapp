import 'package:flutter/foundation.dart';

/// Canonical analytics event names following GA4 / Firebase snake_case rules
/// (<= 40 characters, starts with a letter).
abstract final class AnalyticsEventNames {
  // App lifecycle & navigation
  static const String appOpened = 'app_opened';
  static const String tabSelected = 'tab_selected';
  static const String plantConditionDegraded = 'plant_condition_degraded';

  // Onboarding
  static const String onboardingStarted = 'onboarding_started';
  static const String onboardingStepViewed = 'onboarding_step_viewed';
  static const String onboardingBackupRestored = 'onboarding_backup_restored';
  static const String onboardingCompleted = 'onboarding_completed';
  static const String notificationPermissionDenied =
      'notification_permission_denied';

  // Core reading habit & Bible integration
  static const String assignmentOpened = 'assignment_opened';
  static const String bibleChapterOpened = 'bible_chapter_opened';
  static const String chapterReadToggled = 'chapter_read_toggled';
  static const String readingCompleted = 'reading_completed';
  static const String scriptureVerseOpened = 'scripture_verse_opened';
  static const String webviewOpenedExternal = 'webview_opened_external';
  static const String webviewRetried = 'webview_retried';
  static const String bibleLinkLaunchFailed = 'bible_link_launch_failed';

  // Growth, streaks & milestones
  static const String growthStageUpgraded = 'growth_stage_upgraded';
  static const String milestoneUnlocked = 'milestone_unlocked';
  static const String plantRestored = 'plant_restored';

  // Reading plan discovery
  static const String planFilterSelected = 'plan_filter_selected';
  static const String gardenProgressCardTapped = 'garden_progress_card_tapped';

  // Multi-goal management (privacy-strict: never log raw user goal title)
  static const String goalCreated = 'goal_created';
  static const String goalUpdated = 'goal_updated';
  static const String goalSwitched = 'goal_switched';
  static const String goalArchived = 'goal_archived';
  static const String goalUnarchived = 'goal_unarchived';
  static const String goalDeleted = 'goal_deleted';
  static const String goalProgressReset = 'goal_progress_reset';
  static const String goalBuilderStepViewed = 'goal_builder_step_viewed';
  static const String growthScopeSelected = 'growth_scope_selected';

  // Study tools (privacy-strict: never log raw user text)
  static const String bookmarkToggled = 'bookmark_toggled';
  static const String reflectionSaved = 'reflection_saved';
  static const String dictationStarted = 'dictation_started';
  static const String dictationCompleted = 'dictation_completed';
  static const String dictationFailed = 'dictation_failed';

  // Reminders, notifications & in-app review
  static const String reminderSettingsUpdated = 'reminder_settings_updated';
  static const String reminderSnoozed = 'reminder_snoozed';
  static const String reminderDismissedToday = 'reminder_dismissed_today';
  static const String testNotificationSent = 'test_notification_sent';
  static const String notificationSettingsOpened =
      'notification_settings_opened';
  static const String inAppReviewPrompted = 'in_app_review_prompted';
  static const String storeReviewOpened = 'store_review_opened';

  // Settings, backup & data management
  static const String themeModeChanged = 'theme_mode_changed';
  static const String readerPreferenceChanged = 'reader_preference_changed';
  static const String bibleLanguageChanged = 'bible_language_changed';
  static const String bibleVersionChanged = 'bible_version_changed';
  static const String analyticsPreferenceChanged =
      'analytics_preference_changed';
  static const String backupExported = 'backup_exported';
  static const String backupRestored = 'backup_restored';
  static const String readingPlanReset = 'reading_plan_reset';

  // Reliability & system errors
  static const String readingPlanLoadFailed = 'reading_plan_load_failed';
  static const String webviewLoadError = 'webview_load_error';
}

/// Canonical user property names for Firebase Analytics.
abstract final class AnalyticsUserProperties {
  static const String themeMode = 'theme_mode';
  static const String preferEmbeddedReader = 'prefer_embedded_reader';
  static const String bibleLanguage = 'bible_language';
  static const String bibleVersion = 'bible_version';
  static const String remindersEnabled = 'reminders_enabled';
  static const String growthStage = 'growth_stage';
  static const String activeGoalsCount = 'active_goals_count';
  static const String activeGoalSource = 'active_goal_source';
}

/// Entry points from which a user can open a reading assignment.
enum ReadingEntrySource {
  gardenCta('garden_cta'),
  gardenResume('garden_resume'),
  readTab('read_tab'),
  planList('plan_list'),
  planJumpToday('plan_jump_today'),
  prevNav('prev_nav'),
  nextNav('next_nav');

  const ReadingEntrySource(this.value);
  final String value;
}

/// Source of a reminder snooze or dismissal action.
enum ReminderActionSource {
  inAppBanner('in_app_banner'),
  notificationAction('notification_action');

  const ReminderActionSource(this.value);
  final String value;
}

/// Source of a completion or chapter-toggle action.
enum ReadingActionSource {
  gardenCta('garden_cta'),
  readingDetail('reading_detail'),
  bibleWebview('bible_webview');

  const ReadingActionSource(this.value);
  final String value;
}

/// Privacy-safe sanitizer that strips forbidden PII keys and enforces Firebase
/// Analytics naming/value constraints.
abstract final class AnalyticsSanitizer {
  static const int maxNameLength = 40;
  static const int maxUserPropertyNameLength = 24;
  static const int maxUserPropertyValueLength = 36;
  static const int maxStringValueLength = 100;
  static const int maxParameterCount = 25;

  static final RegExp _validNamePattern = RegExp(r'^[a-z][a-z0-9_]{0,39}$');
  static final RegExp _validUserPropertyPattern = RegExp(
    r'^[a-zA-Z][a-zA-Z0-9_]{0,23}$',
  );
  static const List<String> _reservedPrefixes = ['firebase_', 'google_', 'ga_'];

  /// Keys that must never leave the device in analytics payloads.
  static const Set<String> forbiddenKeys = {
    'content',
    'reflection',
    'reflection_text',
    'note',
    'goal_title',
    'display_name',
    'user_name',
    'user_id',
    'profile_id',
    'email',
    'phone',
    'file_name',
    'file_path',
    'path',
    'url',
    'uri',
    'raw_error',
    'stack_trace',
  };

  static bool _hasReservedPrefix(String name) {
    final lower = name.toLowerCase();
    return _reservedPrefixes.any(lower.startsWith);
  }

  /// Returns whether [name] is a valid Firebase Analytics event or param name.
  static bool isValidName(String name) =>
      _validNamePattern.hasMatch(name) && !_hasReservedPrefix(name);

  /// Returns whether [name] is a valid Firebase Analytics user property name.
  static bool isValidUserPropertyName(String name) =>
      _validUserPropertyPattern.hasMatch(name) &&
      !_hasReservedPrefix(name) &&
      !forbiddenKeys.contains(name.toLowerCase());

  /// Sanitizes a Firebase Analytics user property value (max 36 characters).
  static String? sanitizeUserPropertyValue(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    if (trimmed.length <= maxUserPropertyValueLength) return trimmed;
    return trimmed.substring(0, maxUserPropertyValueLength);
  }

  /// Buckets reflection text length so raw text or exact character counts are
  /// never logged.
  static String reflectionLengthBucket(int trimmedLength) {
    if (trimmedLength <= 0) return '0';
    if (trimmedLength <= 50) return '1_50';
    if (trimmedLength <= 200) return '51_200';
    return '201_plus';
  }

  /// Strips disallowed keys, drops nulls, and normalizes values to
  /// Firebase-compatible types (`String`, `int`, `double`). Booleans are
  /// encoded as `1` / `0` for GA4 compatibility.
  static Map<String, Object> sanitizeParameters(
    Map<String, Object?> rawParameters,
  ) {
    final sanitized = <String, Object>{};
    for (final entry in rawParameters.entries) {
      if (sanitized.length >= maxParameterCount) break;
      final key = entry.key;
      final value = entry.value;
      if (value == null) continue;

      if (forbiddenKeys.contains(key.toLowerCase())) {
        assert(
          false,
          'Forbidden PII key "$key" passed to analytics. Remove it.',
        );
        continue;
      }
      if (!isValidName(key)) {
        assert(false, 'Invalid analytics parameter name "$key".');
        continue;
      }

      final normalized = _normalizeValue(value);
      if (normalized != null) {
        sanitized[key] = normalized;
      }
    }
    return Map<String, Object>.unmodifiable(sanitized);
  }

  static Object? _normalizeValue(Object value) {
    if (value is bool) return value ? 1 : 0;
    if (value is int) return value;
    if (value is double) {
      if (value.isNaN || value.isInfinite) return null;
      return value;
    }
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.length <= maxStringValueLength) return trimmed;
      return trimmed.substring(0, maxStringValueLength);
    }
    if (kDebugMode) {
      assert(
        false,
        'Unsupported analytics parameter type: ${value.runtimeType}',
      );
    }
    final str = value.toString();
    return str.length <= maxStringValueLength
        ? str
        : str.substring(0, maxStringValueLength);
  }
}
