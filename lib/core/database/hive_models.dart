import 'dart:convert';

import '../../features/bible/domain/bible_version.dart';
import '../../features/bible/domain/wol_language.dart';
import '../../features/garden/domain/plant_species.dart';
import '../../features/goals/domain/entities/reading_goal.dart';
import '../theme/goal_colors.dart';
import 'migrations.dart';

/// Exception thrown when a backup file or JSON payload fails schema or field validation.
class BackupValidationException implements FormatException {
  const BackupValidationException(this.message, [this.source, this.offset]);

  @override
  final String message;

  @override
  final dynamic source;

  @override
  final int? offset;

  @override
  String toString() => 'BackupValidationException: $message';
}

/// Local user profile persisted in Hive (no account or cloud login required).
class UserProfile {
  static const int maxDisplayNameLength = 40;

  const UserProfile({
    required this.id,
    required this.displayName,
    required this.createdAt,
    required this.onboardingCompleted,
    required this.selectedPlanId,
    this.activeGoalId = ReadingGoal.defaultOneYearGoalId,
  });

  final String id;
  final String displayName;
  final DateTime createdAt;
  final bool onboardingCompleted;
  final String selectedPlanId;
  final String activeGoalId;

  UserProfile copyWith({
    String? displayName,
    bool? onboardingCompleted,
    String? selectedPlanId,
    String? activeGoalId,
  }) => UserProfile(
    id: id,
    displayName: displayName ?? this.displayName,
    createdAt: createdAt,
    onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    selectedPlanId: selectedPlanId ?? this.selectedPlanId,
    activeGoalId: activeGoalId ?? this.activeGoalId,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'displayName': displayName,
    'createdAt': createdAt.toIso8601String(),
    'onboardingCompleted': onboardingCompleted,
    'selectedPlanId': selectedPlanId,
    'activeGoalId': activeGoalId,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final displayName = _requireString(
      json,
      'displayName',
      'profile.displayName',
      allowEmpty: true,
    );
    if (displayName.length > maxDisplayNameLength) {
      throw const BackupValidationException(
        'Invalid backup field "profile.displayName": must be at most $maxDisplayNameLength characters.',
      );
    }
    return UserProfile(
      id: _requireString(json, 'id', 'profile.id', allowEmpty: false),
      displayName: displayName,
      createdAt: _requireDateTime(json, 'createdAt', 'profile.createdAt'),
      onboardingCompleted: _requireBool(
        json,
        'onboardingCompleted',
        'profile.onboardingCompleted',
      ),
      selectedPlanId: _requireString(
        json,
        'selectedPlanId',
        'profile.selectedPlanId',
        allowEmpty: false,
      ),
      activeGoalId:
          _optionalString(
            json,
            'activeGoalId',
            'profile.activeGoalId',
            allowEmpty: false,
          ) ??
          ReadingGoal.defaultOneYearGoalId,
    );
  }
}

/// Local user preferences persisted in Hive.
class UserSettings {
  const UserSettings({
    this.themeMode = 'system', // 'system' | 'light' | 'dark'
    this.readingFontSize = 18.0,
    this.remindersEnabled = false,
    this.reminderHour = 7,
    this.reminderMinute = 30,
    this.preferEmbeddedReader = true,
    this.lastOpenedAssignmentId,
    this.reminderSnoozeEnabled = true,
    this.reminderSnoozeMinutes = 30,
    this.dismissedReminderDateKey,
    this.reviewPromptCount = 0,
    this.lastReviewPromptAt,
    this.hasTappedStoreReview = false,
    this.reminderSnoozedUntil,
    this.analyticsEnabled = true,
    this.bibleLanguageCode = 'E',
    this.bibleLanguageName = 'English',
    this.bibleLanguageLocale = 'en',
    this.bibleLanguageRsconf = 'r1',
    this.bibleLanguageLib = 'lp-e',
    this.bibleVersionId = 'nwt',
    this.lastOpenedAssignmentByGoal = const {},
    this.recentBibleLanguageCodes = const [],
  });

  static const int maxRecentBibleLanguages = 10;

  /// Records [previousCode] at the front of the recent-language list when
  /// switching to [nextCode], deduplicating and excluding [nextCode].
  static List<String> recordPreviousLanguage({
    required List<String> existing,
    required String previousCode,
    required String nextCode,
  }) {
    final trimmedPrev = previousCode.trim();
    final trimmedNext = nextCode.trim();
    if (trimmedPrev.isEmpty || trimmedPrev == trimmedNext) {
      return List<String>.unmodifiable(
        existing
            .where((code) => code.isNotEmpty && code != trimmedNext)
            .take(maxRecentBibleLanguages),
      );
    }
    final updated = <String>[
      trimmedPrev,
      for (final code in existing)
        if (code.isNotEmpty && code != trimmedPrev && code != trimmedNext) code,
    ];
    if (updated.length > maxRecentBibleLanguages) {
      return List<String>.unmodifiable(
        updated.sublist(0, maxRecentBibleLanguages),
      );
    }
    return List<String>.unmodifiable(updated);
  }

  final String themeMode;
  final double readingFontSize;
  final bool remindersEnabled;
  final int reminderHour;
  final int reminderMinute;
  final bool preferEmbeddedReader;
  final String? lastOpenedAssignmentId;
  final bool reminderSnoozeEnabled;
  final int reminderSnoozeMinutes;
  final String? dismissedReminderDateKey;
  final int reviewPromptCount;
  final DateTime? lastReviewPromptAt;
  final bool hasTappedStoreReview;
  final DateTime? reminderSnoozedUntil;
  final bool analyticsEnabled;
  final String bibleLanguageCode;
  final String bibleLanguageName;
  final String bibleLanguageLocale;
  final String bibleLanguageRsconf;
  final String bibleLanguageLib;
  final String bibleVersionId;
  final Map<String, String> lastOpenedAssignmentByGoal;
  final List<String> recentBibleLanguageCodes;

  String? lastOpenedAssignmentForGoal(String goalId) {
    final mapped = lastOpenedAssignmentByGoal[goalId];
    if (mapped != null && mapped.isNotEmpty) return mapped;
    if (goalId == ReadingGoal.defaultOneYearGoalId) {
      return lastOpenedAssignmentId;
    }
    return null;
  }

  /// Resolved [BibleVersion] for opening Scripture on WOL / jw.org.
  BibleVersion get bibleVersion => BibleVersion.fromId(bibleVersionId);

  /// Resolved [WolLanguage] for Bible reading and listening URLs.
  WolLanguage get bibleLanguage {
    if (!bibleVersion.supportsMultipleLanguages) {
      return WolLanguage.english;
    }
    return WolLanguage(
      mepsSymbol: bibleLanguageCode,
      locale: bibleLanguageLocale,
      rsconf: bibleLanguageRsconf,
      lib: bibleLanguageLib,
      name: bibleLanguageName,
      vernacularName: bibleLanguageName,
    );
  }

  UserSettings copyWith({
    String? themeMode,
    double? readingFontSize,
    bool? remindersEnabled,
    int? reminderHour,
    int? reminderMinute,
    bool? preferEmbeddedReader,
    String? lastOpenedAssignmentId,
    bool clearLastOpenedAssignment = false,
    bool? reminderSnoozeEnabled,
    int? reminderSnoozeMinutes,
    String? dismissedReminderDateKey,
    bool clearDismissedReminderDateKey = false,
    int? reviewPromptCount,
    DateTime? lastReviewPromptAt,
    bool clearLastReviewPromptAt = false,
    bool? hasTappedStoreReview,
    DateTime? reminderSnoozedUntil,
    bool clearReminderSnoozedUntil = false,
    bool? analyticsEnabled,
    String? bibleLanguageCode,
    String? bibleLanguageName,
    String? bibleLanguageLocale,
    String? bibleLanguageRsconf,
    String? bibleLanguageLib,
    String? bibleVersionId,
    Map<String, String>? lastOpenedAssignmentByGoal,
    List<String>? recentBibleLanguageCodes,
  }) => UserSettings(
    themeMode: themeMode ?? this.themeMode,
    readingFontSize: readingFontSize ?? this.readingFontSize,
    remindersEnabled: remindersEnabled ?? this.remindersEnabled,
    reminderHour: reminderHour ?? this.reminderHour,
    reminderMinute: reminderMinute ?? this.reminderMinute,
    preferEmbeddedReader: preferEmbeddedReader ?? this.preferEmbeddedReader,
    lastOpenedAssignmentId: clearLastOpenedAssignment
        ? null
        : (lastOpenedAssignmentId ?? this.lastOpenedAssignmentId),
    reminderSnoozeEnabled: reminderSnoozeEnabled ?? this.reminderSnoozeEnabled,
    reminderSnoozeMinutes: reminderSnoozeMinutes ?? this.reminderSnoozeMinutes,
    dismissedReminderDateKey: clearDismissedReminderDateKey
        ? null
        : (dismissedReminderDateKey ?? this.dismissedReminderDateKey),
    reviewPromptCount: reviewPromptCount ?? this.reviewPromptCount,
    lastReviewPromptAt: clearLastReviewPromptAt
        ? null
        : (lastReviewPromptAt ?? this.lastReviewPromptAt),
    hasTappedStoreReview: hasTappedStoreReview ?? this.hasTappedStoreReview,
    reminderSnoozedUntil: clearReminderSnoozedUntil
        ? null
        : (reminderSnoozedUntil ?? this.reminderSnoozedUntil),
    analyticsEnabled: analyticsEnabled ?? this.analyticsEnabled,
    bibleLanguageCode: bibleLanguageCode ?? this.bibleLanguageCode,
    bibleLanguageName: bibleLanguageName ?? this.bibleLanguageName,
    bibleLanguageLocale: bibleLanguageLocale ?? this.bibleLanguageLocale,
    bibleLanguageRsconf: bibleLanguageRsconf ?? this.bibleLanguageRsconf,
    bibleLanguageLib: bibleLanguageLib ?? this.bibleLanguageLib,
    bibleVersionId: bibleVersionId ?? this.bibleVersionId,
    lastOpenedAssignmentByGoal:
        lastOpenedAssignmentByGoal ?? this.lastOpenedAssignmentByGoal,
    recentBibleLanguageCodes:
        recentBibleLanguageCodes ?? this.recentBibleLanguageCodes,
  );

  Map<String, dynamic> toJson() => {
    'themeMode': themeMode,
    'readingFontSize': readingFontSize,
    'remindersEnabled': remindersEnabled,
    'reminderHour': reminderHour,
    'reminderMinute': reminderMinute,
    'preferEmbeddedReader': preferEmbeddedReader,
    'lastOpenedAssignmentId': lastOpenedAssignmentId,
    'reminderSnoozeEnabled': reminderSnoozeEnabled,
    'reminderSnoozeMinutes': reminderSnoozeMinutes,
    'dismissedReminderDateKey': dismissedReminderDateKey,
    'reviewPromptCount': reviewPromptCount,
    'lastReviewPromptAt': lastReviewPromptAt?.toIso8601String(),
    'hasTappedStoreReview': hasTappedStoreReview,
    'reminderSnoozedUntil': reminderSnoozedUntil?.toIso8601String(),
    'analyticsEnabled': analyticsEnabled,
    'bibleLanguageCode': bibleLanguageCode,
    'bibleLanguageName': bibleLanguageName,
    'bibleLanguageLocale': bibleLanguageLocale,
    'bibleLanguageRsconf': bibleLanguageRsconf,
    'bibleLanguageLib': bibleLanguageLib,
    'bibleVersionId': bibleVersionId,
    'lastOpenedAssignmentByGoal': lastOpenedAssignmentByGoal,
    'recentBibleLanguageCodes': recentBibleLanguageCodes,
  };

  factory UserSettings.fromJson(Map<String, dynamic> json) {
    final themeMode = _requireString(
      json,
      'themeMode',
      'settings.themeMode',
      allowEmpty: false,
    );
    if (!const {'system', 'light', 'dark'}.contains(themeMode)) {
      throw const BackupValidationException(
        'Invalid backup field "settings.themeMode": expected system, light, or dark.',
      );
    }
    final rawBibleVersionId = _optionalWolToken(
      json,
      'bibleVersionId',
      'settings.bibleVersionId',
    );
    if (rawBibleVersionId != null &&
        !BibleVersion.isValidId(rawBibleVersionId)) {
      throw const BackupValidationException(
        'Invalid backup field "settings.bibleVersionId": unsupported Bible version.',
      );
    }
    final bibleVersion = BibleVersion.fromId(rawBibleVersionId);
    final rawLanguageCode =
        _optionalWolToken(
          json,
          'bibleLanguageCode',
          'settings.bibleLanguageCode',
        ) ??
        WolLanguage.english.mepsSymbol;
    final rawLanguageName =
        _optionalBoundedString(
          json,
          'bibleLanguageName',
          'settings.bibleLanguageName',
          maxLength: 120,
        ) ??
        WolLanguage.english.name;
    final rawLanguageLocale =
        _optionalWolToken(
          json,
          'bibleLanguageLocale',
          'settings.bibleLanguageLocale',
        ) ??
        WolLanguage.english.locale;
    final rawLanguageRsconf =
        _optionalWolToken(
          json,
          'bibleLanguageRsconf',
          'settings.bibleLanguageRsconf',
        ) ??
        WolLanguage.english.rsconf;
    final rawLanguageLib =
        _optionalWolToken(
          json,
          'bibleLanguageLib',
          'settings.bibleLanguageLib',
        ) ??
        WolLanguage.english.lib;
    return UserSettings(
      themeMode: themeMode,
      readingFontSize: _requireDouble(
        json,
        'readingFontSize',
        'settings.readingFontSize',
        min: 10.0,
        max: 40.0,
      ),
      remindersEnabled: _requireBool(
        json,
        'remindersEnabled',
        'settings.remindersEnabled',
      ),
      reminderHour: _requireInt(
        json,
        'reminderHour',
        'settings.reminderHour',
        min: 0,
        max: 23,
      ),
      reminderMinute: _requireInt(
        json,
        'reminderMinute',
        'settings.reminderMinute',
        min: 0,
        max: 59,
      ),
      preferEmbeddedReader: _requireBool(
        json,
        'preferEmbeddedReader',
        'settings.preferEmbeddedReader',
      ),
      lastOpenedAssignmentId: _optionalString(
        json,
        'lastOpenedAssignmentId',
        'settings.lastOpenedAssignmentId',
        allowEmpty: false,
      ),
      reminderSnoozeEnabled:
          json.containsKey('reminderSnoozeEnabled') &&
              json['reminderSnoozeEnabled'] != null
          ? _requireBool(
              json,
              'reminderSnoozeEnabled',
              'settings.reminderSnoozeEnabled',
            )
          : true,
      reminderSnoozeMinutes:
          json.containsKey('reminderSnoozeMinutes') &&
              json['reminderSnoozeMinutes'] != null
          ? _requireInt(
              json,
              'reminderSnoozeMinutes',
              'settings.reminderSnoozeMinutes',
              min: 5,
              max: 180,
            )
          : 30,
      dismissedReminderDateKey: _optionalDateKey(
        json,
        'dismissedReminderDateKey',
        'settings.dismissedReminderDateKey',
      ),
      reviewPromptCount:
          json.containsKey('reviewPromptCount') &&
              json['reviewPromptCount'] != null
          ? _requireInt(
              json,
              'reviewPromptCount',
              'settings.reviewPromptCount',
              min: 0,
              max: 1000,
            )
          : 0,
      lastReviewPromptAt: _optionalDateTime(
        json,
        'lastReviewPromptAt',
        'settings.lastReviewPromptAt',
      ),
      hasTappedStoreReview:
          json.containsKey('hasTappedStoreReview') &&
              json['hasTappedStoreReview'] != null
          ? _requireBool(
              json,
              'hasTappedStoreReview',
              'settings.hasTappedStoreReview',
            )
          : false,
      reminderSnoozedUntil: _optionalDateTime(
        json,
        'reminderSnoozedUntil',
        'settings.reminderSnoozedUntil',
      ),
      analyticsEnabled:
          json.containsKey('analyticsEnabled') &&
              json['analyticsEnabled'] != null
          ? _requireBool(
              json,
              'analyticsEnabled',
              'settings.analyticsEnabled',
            )
          : true,
      bibleLanguageCode: bibleVersion.supportsMultipleLanguages
          ? rawLanguageCode
          : WolLanguage.english.mepsSymbol,
      bibleLanguageName: bibleVersion.supportsMultipleLanguages
          ? rawLanguageName
          : WolLanguage.english.name,
      bibleLanguageLocale: bibleVersion.supportsMultipleLanguages
          ? rawLanguageLocale
          : WolLanguage.english.locale,
      bibleLanguageRsconf: bibleVersion.supportsMultipleLanguages
          ? rawLanguageRsconf
          : WolLanguage.english.rsconf,
      bibleLanguageLib: bibleVersion.supportsMultipleLanguages
          ? rawLanguageLib
          : WolLanguage.english.lib,
      bibleVersionId: bibleVersion.id,
      lastOpenedAssignmentByGoal: _optionalStringMap(
        json,
        'lastOpenedAssignmentByGoal',
        'settings.lastOpenedAssignmentByGoal',
      ),
      recentBibleLanguageCodes: _optionalWolTokenList(
        json,
        'recentBibleLanguageCodes',
        'settings.recentBibleLanguageCodes',
        maxItems: maxRecentBibleLanguages,
      ),
    );
  }
}

/// Records completion status and per-chapter read tracking of a single schedule assignment referenced by ID.
class ReadingProgress {
  const ReadingProgress({
    required this.planId,
    required this.assignmentId,
    required this.completed,
    required this.completedAt,
    required this.chaptersCount,
    this.readChapters = const [],
  });

  /// Canonical storage key for a chapter within an assignment (e.g. `Mark:1`).
  static String chapterKey(String book, int chapter) =>
      '${book.trim()}:$chapter';

  final String planId;
  final String assignmentId;
  final bool completed;
  final DateTime completedAt;
  final int chaptersCount;
  final List<String> readChapters;

  ReadingProgress copyWith({
    String? planId,
    String? assignmentId,
    bool? completed,
    DateTime? completedAt,
    int? chaptersCount,
    List<String>? readChapters,
  }) => ReadingProgress(
    planId: planId ?? this.planId,
    assignmentId: assignmentId ?? this.assignmentId,
    completed: completed ?? this.completed,
    completedAt: completedAt ?? this.completedAt,
    chaptersCount: chaptersCount ?? this.chaptersCount,
    readChapters: readChapters ?? this.readChapters,
  );

  Map<String, dynamic> toJson() => {
    'planId': planId,
    'assignmentId': assignmentId,
    'completed': completed,
    'completedAt': completedAt.toIso8601String(),
    'chaptersCount': chaptersCount,
    'readChapters': readChapters,
  };

  factory ReadingProgress.fromJson(Map<String, dynamic> json) =>
      ReadingProgress(
        planId: _requireString(
          json,
          'planId',
          'readingProgress.planId',
          allowEmpty: false,
        ),
        assignmentId: _requireString(
          json,
          'assignmentId',
          'readingProgress.assignmentId',
          allowEmpty: false,
        ),
        completed: _requireBool(json, 'completed', 'readingProgress.completed'),
        completedAt: _requireDateTime(
          json,
          'completedAt',
          'readingProgress.completedAt',
        ),
        chaptersCount: _requireInt(
          json,
          'chaptersCount',
          'readingProgress.chaptersCount',
          min: 0,
        ),
        readChapters: _optionalStringList(
          json,
          'readChapters',
          'readingProgress.readChapters',
        ),
      );
}

/// Aggregated reading history summary stored per calendar date (`YYYY-MM-DD`).
class ReadingHistory {
  const ReadingHistory({
    required this.localDateKey,
    required this.sessionIds,
    required this.totalChapters,
  });

  final String localDateKey;
  final List<String> sessionIds;
  final int totalChapters;

  Map<String, dynamic> toJson() => {
    'localDateKey': localDateKey,
    'sessionIds': sessionIds,
    'totalChapters': totalChapters,
  };

  factory ReadingHistory.fromJson(Map<String, dynamic> json) => ReadingHistory(
    localDateKey: _requireDateKey(
      json,
      'localDateKey',
      'readingHistory.localDateKey',
    ),
    sessionIds: _requireStringList(
      json,
      'sessionIds',
      'readingHistory.sessionIds',
    ),
    totalChapters: _requireInt(
      json,
      'totalChapters',
      'readingHistory.totalChapters',
      min: 0,
    ),
  );
}

/// Persistent growth and wilting state for the user's mustard seed plant.
class UserGrowthState {
  const UserGrowthState({
    this.stageIndex = 0,
    this.conditionIndex = 0,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.lifetimeSessions = 0,
    this.lifetimeChapters = 0,
    this.lastCompletedDateKey,
    this.lastCompletedAt,
    this.unlockedMilestoneIds = const [],
  });

  /// 0..6 corresponding to GrowthStage enum.
  final int stageIndex;

  /// 0..3 corresponding to PlantCondition enum (healthy, thirsty, drooping, dormant).
  final int conditionIndex;

  final int currentStreak;
  final int longestStreak;
  final int lifetimeSessions;
  final int lifetimeChapters;
  final String? lastCompletedDateKey;
  final DateTime? lastCompletedAt;
  final List<String> unlockedMilestoneIds;

  UserGrowthState copyWith({
    int? stageIndex,
    int? conditionIndex,
    int? currentStreak,
    int? longestStreak,
    int? lifetimeSessions,
    int? lifetimeChapters,
    String? lastCompletedDateKey,
    bool clearLastCompletedDateKey = false,
    DateTime? lastCompletedAt,
    bool clearLastCompletedAt = false,
    List<String>? unlockedMilestoneIds,
  }) => UserGrowthState(
    stageIndex: stageIndex ?? this.stageIndex,
    conditionIndex: conditionIndex ?? this.conditionIndex,
    currentStreak: currentStreak ?? this.currentStreak,
    longestStreak: longestStreak ?? this.longestStreak,
    lifetimeSessions: lifetimeSessions ?? this.lifetimeSessions,
    lifetimeChapters: lifetimeChapters ?? this.lifetimeChapters,
    lastCompletedDateKey: clearLastCompletedDateKey
        ? null
        : (lastCompletedDateKey ?? this.lastCompletedDateKey),
    lastCompletedAt: clearLastCompletedAt
        ? null
        : (lastCompletedAt ?? this.lastCompletedAt),
    unlockedMilestoneIds: unlockedMilestoneIds ?? this.unlockedMilestoneIds,
  );

  Map<String, dynamic> toJson() => {
    'stageIndex': stageIndex,
    'conditionIndex': conditionIndex,
    'currentStreak': currentStreak,
    'longestStreak': longestStreak,
    'lifetimeSessions': lifetimeSessions,
    'lifetimeChapters': lifetimeChapters,
    'lastCompletedDateKey': lastCompletedDateKey,
    'lastCompletedAt': lastCompletedAt?.toIso8601String(),
    'unlockedMilestoneIds': unlockedMilestoneIds,
  };

  factory UserGrowthState.fromJson(Map<String, dynamic> json) {
    final currentStreak = _requireInt(
      json,
      'currentStreak',
      'growthState.currentStreak',
      min: 0,
    );
    final longestStreak = _requireInt(
      json,
      'longestStreak',
      'growthState.longestStreak',
      min: 0,
    );
    if (longestStreak < currentStreak) {
      throw const BackupValidationException(
        'Invalid backup field "growthState.longestStreak": must be at least currentStreak.',
      );
    }
    return UserGrowthState(
      stageIndex: _requireInt(
        json,
        'stageIndex',
        'growthState.stageIndex',
        min: 0,
        max: 6,
      ),
      conditionIndex: _requireInt(
        json,
        'conditionIndex',
        'growthState.conditionIndex',
        min: 0,
        max: 3,
      ),
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      lifetimeSessions: _requireInt(
        json,
        'lifetimeSessions',
        'growthState.lifetimeSessions',
        min: 0,
      ),
      lifetimeChapters: _requireInt(
        json,
        'lifetimeChapters',
        'growthState.lifetimeChapters',
        min: 0,
      ),
      lastCompletedDateKey: _optionalDateKey(
        json,
        'lastCompletedDateKey',
        'growthState.lastCompletedDateKey',
      ),
      lastCompletedAt: _optionalDateTime(
        json,
        'lastCompletedAt',
        'growthState.lastCompletedAt',
      ),
      unlockedMilestoneIds: _requireStringList(
        json,
        'unlockedMilestoneIds',
        'growthState.unlockedMilestoneIds',
      ),
    );
  }
}

/// An achieved growth milestone persisted for lifetime history.
class GrowthMilestone {
  const GrowthMilestone({
    required this.id,
    required this.title,
    required this.description,
    required this.requiredSessions,
    required this.achievedAt,
  });

  final String id;
  final String title;
  final String description;
  final int requiredSessions;
  final DateTime achievedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'requiredSessions': requiredSessions,
    'achievedAt': achievedAt.toIso8601String(),
  };

  factory GrowthMilestone.fromJson(
    Map<String, dynamic> json,
  ) => GrowthMilestone(
    id: _requireString(json, 'id', 'milestones.id', allowEmpty: false),
    title: _requireString(json, 'title', 'milestones.title', allowEmpty: false),
    description: _requireString(
      json,
      'description',
      'milestones.description',
      allowEmpty: true,
    ),
    requiredSessions: _requireInt(
      json,
      'requiredSessions',
      'milestones.requiredSessions',
      min: 0,
    ),
    achievedAt: _requireDateTime(json, 'achievedAt', 'milestones.achievedAt'),
  );
}

/// Historical streak span record.
class StreakRecord {
  const StreakRecord({
    required this.id,
    required this.startDateKey,
    required this.endDateKey,
    required this.lengthDays,
  });

  final String id;
  final String startDateKey;
  final String endDateKey;
  final int lengthDays;

  Map<String, dynamic> toJson() => {
    'id': id,
    'startDateKey': startDateKey,
    'endDateKey': endDateKey,
    'lengthDays': lengthDays,
  };

  factory StreakRecord.fromJson(Map<String, dynamic> json) {
    final startDateKey = _requireDateKey(
      json,
      'startDateKey',
      'streakHistory.startDateKey',
    );
    final endDateKey = _requireDateKey(
      json,
      'endDateKey',
      'streakHistory.endDateKey',
    );
    if (startDateKey.compareTo(endDateKey) > 0) {
      throw const BackupValidationException(
        'Invalid backup field "streakHistory.startDateKey": must not be after endDateKey.',
      );
    }
    return StreakRecord(
      id: _requireString(json, 'id', 'streakHistory.id', allowEmpty: false),
      startDateKey: startDateKey,
      endDateKey: endDateKey,
      lengthDays: _requireInt(
        json,
        'lengthDays',
        'streakHistory.lengthDays',
        min: 1,
      ),
    );
  }
}

/// User bookmark for a specific Bible reading assignment or book/chapter.
class Bookmark {
  const Bookmark({
    required this.id,
    required this.assignmentId,
    required this.label,
    required this.createdAt,
    this.note = '',
  });

  final String id;
  final String assignmentId;
  final String label;
  final DateTime createdAt;
  final String note;

  Map<String, dynamic> toJson() => {
    'id': id,
    'assignmentId': assignmentId,
    'label': label,
    'createdAt': createdAt.toIso8601String(),
    'note': note,
  };

  factory Bookmark.fromJson(Map<String, dynamic> json) {
    final id = _requireString(json, 'id', 'bookmarks.id', allowEmpty: false);
    final assignmentId = _requireString(
      json,
      'assignmentId',
      'bookmarks.assignmentId',
      allowEmpty: false,
    );
    if (id != assignmentId) {
      throw const BackupValidationException(
        'Invalid backup field "bookmarks.id": must match assignmentId.',
      );
    }
    return Bookmark(
      id: id,
      assignmentId: assignmentId,
      label: _requireString(json, 'label', 'bookmarks.label', allowEmpty: false),
      createdAt: _requireDateTime(json, 'createdAt', 'bookmarks.createdAt'),
      note: json.containsKey('note') && json['note'] != null
          ? _requireString(json, 'note', 'bookmarks.note', allowEmpty: true)
          : '',
    );
  }
}

/// Personal reflection note tied to a reading assignment.
class Reflection {
  const Reflection({
    required this.id,
    required this.assignmentId,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String assignmentId;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'assignmentId': assignmentId,
    'content': content,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Reflection.fromJson(Map<String, dynamic> json) {
    final id = _requireString(json, 'id', 'reflections.id', allowEmpty: false);
    final assignmentId = _requireString(
      json,
      'assignmentId',
      'reflections.assignmentId',
      allowEmpty: false,
    );
    if (id != assignmentId) {
      throw const BackupValidationException(
        'Invalid backup field "reflections.id": must match assignmentId.',
      );
    }
    return Reflection(
      id: id,
      assignmentId: assignmentId,
      content: _requireString(
        json,
        'content',
        'reflections.content',
        allowEmpty: false,
      ),
      createdAt: _requireDateTime(json, 'createdAt', 'reflections.createdAt'),
      updatedAt: _requireDateTime(json, 'updatedAt', 'reflections.updatedAt'),
    );
  }
}

/// Validated in-memory representation of a Mustard Seed local JSON backup.
class BackupPayload {
  const BackupPayload({
    required this.app,
    required this.bundleId,
    required this.schemaVersion,
    required this.exportedAt,
    required this.profile,
    required this.settings,
    required this.growthState,
    required this.readingProgress,
    required this.readingHistory,
    required this.milestones,
    required this.streakHistory,
    required this.bookmarks,
    required this.reflections,
    this.goals = const [],
    this.growthStatesByGoal = const {},
    this.chapterProgress = const {},
  });

  /// 10 MB upper bound to prevent memory exhaustion on untrusted backup files.
  static const int maxBackupSizeBytes = 10 * 1024 * 1024;
  static const int maxJsonNestingDepth = 32;
  static const String expectedAppName = 'Mustard Seed';
  static const String expectedBundleId = 'com.marvinaquino.mustardseed.app';

  final String app;
  final String? bundleId;
  final int schemaVersion;
  final DateTime? exportedAt;
  final UserProfile profile;
  final UserSettings settings;
  final UserGrowthState growthState;
  final List<ReadingProgress> readingProgress;
  final List<ReadingHistory> readingHistory;
  final List<GrowthMilestone> milestones;
  final List<StreakRecord> streakHistory;
  final List<Bookmark> bookmarks;
  final List<Reflection> reflections;
  final List<ReadingGoal> goals;
  final Map<String, UserGrowthState> growthStatesByGoal;
  final Map<String, int> chapterProgress;

  /// Parses and validates [jsonString] into typed models without mutating Hive.
  /// Throws [BackupValidationException] on size, syntax, schema, or type errors.
  factory BackupPayload.fromJsonString(
    String jsonString, {
    int maxSchemaVersion = HiveMigrationRunner.currentSchemaVersion,
  }) {
    if (jsonString.trim().isEmpty) {
      throw const BackupValidationException('Backup file is empty.');
    }
    if (jsonString.length > maxBackupSizeBytes ||
        (jsonString.length * 3 > maxBackupSizeBytes &&
            _utf8ByteLength(jsonString) > maxBackupSizeBytes)) {
      throw const BackupValidationException(
        'Backup file exceeds the 10 MB size limit.',
      );
    }
    _validateJsonNestingDepth(jsonString);

    final Object? decoded;
    try {
      decoded = jsonDecode(jsonString);
    } on FormatException {
      throw const BackupValidationException('Selected file is not valid JSON.');
    } on Error {
      throw const BackupValidationException('Selected file is not valid JSON.');
    }

    final root = _requireMap(decoded, 'root');
    return BackupPayload.fromJson(root, maxSchemaVersion: maxSchemaVersion);
  }

  /// Validates the top-level backup envelope and all nested data collections.
  factory BackupPayload.fromJson(
    Map<String, dynamic> json, {
    int maxSchemaVersion = HiveMigrationRunner.currentSchemaVersion,
  }) {
    final app = _requireString(json, 'app', 'app', allowEmpty: false);
    if (app != expectedAppName) {
      throw const BackupValidationException(
        'Selected file is not a Mustard Seed backup.',
      );
    }

    final bundleId = _optionalString(
      json,
      'bundleId',
      'bundleId',
      allowEmpty: false,
    );
    if (bundleId != null && bundleId != expectedBundleId) {
      throw const BackupValidationException(
        'Backup bundle identifier does not match Mustard Seed.',
      );
    }

    final schemaVersion = _requireInt(
      json,
      'schemaVersion',
      'schemaVersion',
      min: 1,
      max: maxSchemaVersion,
    );
    final exportedAt = _optionalDateTime(json, 'exportedAt', 'exportedAt');

    final profile = UserProfile.fromJson(_requireMapField(json, 'profile'));
    final settings = UserSettings.fromJson(_requireMapField(json, 'settings'));
    final growthState = UserGrowthState.fromJson(
      _requireMapField(json, 'growthState'),
    );

    final readingProgress = _parseObjectList(
      json,
      'readingProgress',
      ReadingProgress.fromJson,
      keySelector: (item) => item.assignmentId,
    );
    final readingHistory = _parseObjectList(
      json,
      'readingHistory',
      ReadingHistory.fromJson,
      keySelector: (item) => item.localDateKey,
    );
    final milestones = _parseObjectList(
      json,
      'milestones',
      GrowthMilestone.fromJson,
      keySelector: (item) => item.id,
    );
    final streakHistory = _parseObjectList(
      json,
      'streakHistory',
      StreakRecord.fromJson,
      keySelector: (item) => item.id,
    );
    final bookmarks = _parseObjectList(
      json,
      'bookmarks',
      Bookmark.fromJson,
      keySelector: (item) => item.assignmentId,
    );
    final reflections = _parseObjectList(
      json,
      'reflections',
      Reflection.fromJson,
      keySelector: (item) => item.assignmentId,
    );

    final goals = json.containsKey('goals') && json['goals'] != null
        ? _parseObjectList(
            json,
            'goals',
            _readingGoalFromJson,
            keySelector: (item) => item.id,
          )
        : <ReadingGoal>[
            ReadingGoal.defaultOneYear(createdAt: profile.createdAt),
          ];

    final growthStatesByGoal = <String, UserGrowthState>{};
    if (json.containsKey('growthStatesByGoal') &&
        json['growthStatesByGoal'] != null) {
      final rawMap = _requireMap(
        json['growthStatesByGoal'],
        'growthStatesByGoal',
      );
      for (final entry in rawMap.entries) {
        if (entry.key.trim().isEmpty) {
          throw const BackupValidationException(
            'Invalid backup field "growthStatesByGoal": goal key must not be empty.',
          );
        }
        growthStatesByGoal[entry.key] = UserGrowthState.fromJson(
          _requireMap(entry.value, 'growthStatesByGoal.${entry.key}'),
        );
      }
    } else {
      growthStatesByGoal[ReadingGoal.defaultOneYearGoalId] = growthState;
    }

    final chapterProgress = <String, int>{};
    if (json.containsKey('chapterProgress') &&
        json['chapterProgress'] != null) {
      final rawChapters = _requireMap(
        json['chapterProgress'],
        'chapterProgress',
      );
      for (final entry in rawChapters.entries) {
        if (entry.key.trim().isEmpty) {
          throw const BackupValidationException(
            'Invalid backup field "chapterProgress": chapter key must not be empty.',
          );
        }
        if (entry.value is! int || (entry.value as int) < 0) {
          throw BackupValidationException(
            'Invalid backup field "chapterProgress.${entry.key}": expected a non-negative timestamp.',
          );
        }
        chapterProgress[entry.key] = entry.value as int;
      }
    }

    return BackupPayload(
      app: app,
      bundleId: bundleId,
      schemaVersion: schemaVersion,
      exportedAt: exportedAt,
      profile: profile,
      settings: settings,
      growthState: growthState,
      readingProgress: readingProgress,
      readingHistory: readingHistory,
      milestones: milestones,
      streakHistory: streakHistory,
      bookmarks: bookmarks,
      reflections: reflections,
      goals: goals,
      growthStatesByGoal: growthStatesByGoal,
      chapterProgress: chapterProgress,
    );
  }
}

ReadingGoal _readingGoalFromJson(Map<String, dynamic> json) {
  final sourceTypeRaw = _requireString(
    json,
    'sourceType',
    'goals.sourceType',
    allowEmpty: false,
  );
  if (!GoalSourceType.isValidId(sourceTypeRaw)) {
    throw const BackupValidationException(
      'Invalid backup field "goals.sourceType": unsupported source type.',
    );
  }
  final plantSpeciesId =
      _optionalString(
        json,
        'plantSpeciesId',
        'goals.plantSpeciesId',
        allowEmpty: false,
      ) ??
      PlantSpecies.defaultSpecies.id;
  final colorId =
      _optionalString(json, 'colorId', 'goals.colorId', allowEmpty: false) ??
      GoalColors.defaultColorId;

  final title = _requireString(json, 'title', 'goals.title', allowEmpty: false);
  if (title.length > ReadingGoal.maxTitleLength) {
    throw const BackupValidationException(
      'Invalid backup field "goals.title": exceeds maximum length.',
    );
  }

  final id = _requireString(json, 'id', 'goals.id', allowEmpty: false);
  final sourceType = GoalSourceType.fromId(sourceTypeRaw);
  final isDefault =
      json.containsKey('isDefault') && json['isDefault'] != null
      ? _requireBool(json, 'isDefault', 'goals.isDefault')
      : false;
  if ((id == ReadingGoal.defaultOneYearGoalId) != isDefault ||
      (isDefault && sourceType != GoalSourceType.fullOneYearPlan)) {
    throw const BackupValidationException(
      'Invalid backup field "goals": only the default goal may have isDefault=true and it must use sourceType=full_one_year_plan.',
    );
  }

  return ReadingGoal(
    id: id,
    title: title,
    sourceType: sourceType,
    orderedItemIds: _optionalStringList(
      json,
      'orderedItemIds',
      'goals.orderedItemIds',
    ),
    chaptersPerDay:
        json.containsKey('chaptersPerDay') && json['chaptersPerDay'] != null
        ? _requireInt(
            json,
            'chaptersPerDay',
            'goals.chaptersPerDay',
            min: ReadingGoal.minChaptersPerDay,
            max: ReadingGoal.maxChaptersPerDay,
          )
        : ReadingGoal.defaultChaptersPerDay,
    plantSpeciesId: PlantSpecies.isValidId(plantSpeciesId)
        ? plantSpeciesId
        : PlantSpecies.defaultSpecies.id,
    colorId: GoalColors.isValidId(colorId)
        ? colorId
        : GoalColors.defaultColorId,
    createdAt: _requireDateTime(json, 'createdAt', 'goals.createdAt'),
    archivedAt: _optionalDateTime(json, 'archivedAt', 'goals.archivedAt'),
    sortOrder: json.containsKey('sortOrder') && json['sortOrder'] != null
        ? _requireInt(json, 'sortOrder', 'goals.sortOrder', min: 0, max: 10000)
        : 0,
    isDefault: isDefault,
  );
}

final RegExp _dateKeyPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final RegExp _wolTokenPattern = RegExp(r'^[A-Za-z0-9][A-Za-z0-9_-]*$');
const int _maxWolTokenLength = 32;

int _utf8ByteLength(String input) {
  var bytes = 0;
  for (var i = 0; i < input.length; i++) {
    final code = input.codeUnitAt(i);
    if (code <= 0x7F) {
      bytes += 1;
    } else if (code <= 0x7FF) {
      bytes += 2;
    } else if (code >= 0xD800 &&
        code <= 0xDBFF &&
        i + 1 < input.length &&
        input.codeUnitAt(i + 1) >= 0xDC00 &&
        input.codeUnitAt(i + 1) <= 0xDFFF) {
      bytes += 4;
      i++;
    } else {
      bytes += 3;
    }
  }
  return bytes;
}

void _validateJsonNestingDepth(String jsonString) {
  var depth = 0;
  var inString = false;
  var escaped = false;
  for (var i = 0; i < jsonString.length; i++) {
    final code = jsonString.codeUnitAt(i);
    if (inString) {
      if (escaped) {
        escaped = false;
      } else if (code == 0x5C /* \ */) {
        escaped = true;
      } else if (code == 0x22 /* " */) {
        inString = false;
      }
      continue;
    }
    if (code == 0x22 /* " */) {
      inString = true;
    } else if (code == 0x7B /* { */ || code == 0x5B /* [ */) {
      depth++;
      if (depth > BackupPayload.maxJsonNestingDepth) {
        throw const BackupValidationException(
          'Backup file exceeds maximum JSON nesting depth.',
        );
      }
    } else if (code == 0x7D /* } */ || code == 0x5D /* ] */) {
      if (depth > 0) {
        depth--;
      }
    }
  }
}

Map<String, dynamic> _requireMap(Object? value, String fieldPath) {
  if (value is! Map) {
    throw BackupValidationException(
      'Invalid backup field "$fieldPath": expected a JSON object.',
    );
  }
  final result = <String, dynamic>{};
  for (final entry in value.entries) {
    if (entry.key is! String) {
      throw BackupValidationException(
        'Invalid backup field "$fieldPath": object keys must be strings.',
      );
    }
    result[entry.key as String] = entry.value;
  }
  return result;
}

Map<String, dynamic> _requireMapField(Map<String, dynamic> json, String key) {
  if (!json.containsKey(key)) {
    throw BackupValidationException('Missing required backup section "$key".');
  }
  return _requireMap(json[key], key);
}

List<T> _parseObjectList<T>(
  Map<String, dynamic> json,
  String key,
  T Function(Map<String, dynamic>) parser, {
  String Function(T item)? keySelector,
}) {
  if (!json.containsKey(key)) {
    throw BackupValidationException('Missing required backup section "$key".');
  }
  final rawList = json[key];
  if (rawList is! List) {
    throw BackupValidationException(
      'Invalid backup section "$key": expected a JSON array.',
    );
  }
  final result = <T>[];
  final seenKeys = keySelector == null ? null : <String>{};
  for (var i = 0; i < rawList.length; i++) {
    final itemMap = _requireMap(rawList[i], '$key[$i]');
    final item = parser(itemMap);
    if (seenKeys != null) {
      final itemKey = keySelector!(item);
      if (!seenKeys.add(itemKey)) {
        throw BackupValidationException(
          'Duplicate key "$itemKey" in backup section "$key".',
        );
      }
    }
    result.add(item);
  }
  return result;
}

String _requireString(
  Map<String, dynamic> json,
  String key,
  String fieldPath, {
  required bool allowEmpty,
}) {
  if (!json.containsKey(key) || json[key] is! String) {
    throw BackupValidationException(
      'Invalid or missing backup field "$fieldPath": expected a string.',
    );
  }
  final value = json[key] as String;
  if (!allowEmpty && value.trim().isEmpty) {
    throw BackupValidationException(
      'Invalid backup field "$fieldPath": must not be empty.',
    );
  }
  return value;
}

String? _optionalString(
  Map<String, dynamic> json,
  String key,
  String fieldPath, {
  required bool allowEmpty,
}) {
  if (!json.containsKey(key) || json[key] == null) {
    return null;
  }
  return _requireString(json, key, fieldPath, allowEmpty: allowEmpty);
}

String? _optionalWolToken(
  Map<String, dynamic> json,
  String key,
  String fieldPath,
) {
  final value = _optionalString(json, key, fieldPath, allowEmpty: false);
  if (value == null) return null;
  if (value.length > _maxWolTokenLength || !_wolTokenPattern.hasMatch(value)) {
    throw BackupValidationException(
      'Invalid backup field "$fieldPath": expected a valid language token.',
    );
  }
  return value;
}

List<String> _optionalWolTokenList(
  Map<String, dynamic> json,
  String key,
  String fieldPath, {
  required int maxItems,
}) {
  if (!json.containsKey(key) || json[key] == null) {
    return const [];
  }
  final raw = _requireStringList(json, key, fieldPath);
  final seen = <String>{};
  final result = <String>[];
  for (var i = 0; i < raw.length; i++) {
    final token = raw[i].trim();
    if (token.length > _maxWolTokenLength ||
        !_wolTokenPattern.hasMatch(token)) {
      throw BackupValidationException(
        'Invalid backup field "$fieldPath[$i]": expected a valid language token.',
      );
    }
    if (seen.add(token)) {
      result.add(token);
      if (result.length >= maxItems) break;
    }
  }
  return List<String>.unmodifiable(result);
}

String? _optionalBoundedString(
  Map<String, dynamic> json,
  String key,
  String fieldPath, {
  required int maxLength,
}) {
  final value = _optionalString(json, key, fieldPath, allowEmpty: false);
  if (value == null) return null;
  if (value.length > maxLength) {
    throw BackupValidationException(
      'Invalid backup field "$fieldPath": must be at most $maxLength characters.',
    );
  }
  return value;
}

bool _requireBool(Map<String, dynamic> json, String key, String fieldPath) {
  if (!json.containsKey(key) || json[key] is! bool) {
    throw BackupValidationException(
      'Invalid or missing backup field "$fieldPath": expected a boolean.',
    );
  }
  return json[key] as bool;
}

int _requireInt(
  Map<String, dynamic> json,
  String key,
  String fieldPath, {
  int? min,
  int? max,
}) {
  if (!json.containsKey(key) || json[key] is! int) {
    throw BackupValidationException(
      'Invalid or missing backup field "$fieldPath": expected an integer.',
    );
  }
  final value = json[key] as int;
  if (min != null && value < min) {
    throw BackupValidationException(
      'Invalid backup field "$fieldPath": must be at least $min.',
    );
  }
  if (max != null && value > max) {
    throw BackupValidationException(
      'Invalid backup field "$fieldPath": must be at most $max.',
    );
  }
  return value;
}

double _requireDouble(
  Map<String, dynamic> json,
  String key,
  String fieldPath, {
  double? min,
  double? max,
}) {
  if (!json.containsKey(key) || json[key] is! num) {
    throw BackupValidationException(
      'Invalid or missing backup field "$fieldPath": expected a number.',
    );
  }
  final value = (json[key] as num).toDouble();
  if (!value.isFinite) {
    throw BackupValidationException(
      'Invalid backup field "$fieldPath": must be a finite number.',
    );
  }
  if (min != null && value < min) {
    throw BackupValidationException(
      'Invalid backup field "$fieldPath": must be at least $min.',
    );
  }
  if (max != null && value > max) {
    throw BackupValidationException(
      'Invalid backup field "$fieldPath": must be at most $max.',
    );
  }
  return value;
}

DateTime _requireDateTime(
  Map<String, dynamic> json,
  String key,
  String fieldPath,
) {
  final raw = _requireString(json, key, fieldPath, allowEmpty: false);
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) {
    throw BackupValidationException(
      'Invalid backup field "$fieldPath": expected an ISO-8601 date string.',
    );
  }
  return parsed;
}

DateTime? _optionalDateTime(
  Map<String, dynamic> json,
  String key,
  String fieldPath,
) {
  if (!json.containsKey(key) || json[key] == null) {
    return null;
  }
  return _requireDateTime(json, key, fieldPath);
}

String _requireDateKey(
  Map<String, dynamic> json,
  String key,
  String fieldPath,
) {
  final raw = _requireString(json, key, fieldPath, allowEmpty: false);
  if (!_dateKeyPattern.hasMatch(raw)) {
    throw BackupValidationException(
      'Invalid backup field "$fieldPath": expected YYYY-MM-DD.',
    );
  }
  final parts = raw.split('-');
  final year = int.parse(parts[0]);
  final month = int.parse(parts[1]);
  final day = int.parse(parts[2]);
  final parsed = DateTime(year, month, day);
  if (parsed.year != year || parsed.month != month || parsed.day != day) {
    throw BackupValidationException(
      'Invalid backup field "$fieldPath": invalid calendar date.',
    );
  }
  return raw;
}

String? _optionalDateKey(
  Map<String, dynamic> json,
  String key,
  String fieldPath,
) {
  if (!json.containsKey(key) || json[key] == null) {
    return null;
  }
  return _requireDateKey(json, key, fieldPath);
}

List<String> _requireStringList(
  Map<String, dynamic> json,
  String key,
  String fieldPath,
) {
  if (!json.containsKey(key) || json[key] is! List) {
    throw BackupValidationException(
      'Invalid or missing backup field "$fieldPath": expected a list of strings.',
    );
  }
  final raw = json[key] as List;
  final result = <String>[];
  for (var i = 0; i < raw.length; i++) {
    final item = raw[i];
    if (item is! String || item.trim().isEmpty) {
      throw BackupValidationException(
        'Invalid backup field "$fieldPath[$i]": expected a non-empty string.',
      );
    }
    result.add(item);
  }
  return result;
}

List<String> _optionalStringList(
  Map<String, dynamic> json,
  String key,
  String fieldPath,
) {
  if (!json.containsKey(key) || json[key] == null) {
    return const [];
  }
  return _requireStringList(json, key, fieldPath);
}

Map<String, String> _optionalStringMap(
  Map<String, dynamic> json,
  String key,
  String fieldPath,
) {
  if (!json.containsKey(key) || json[key] == null) {
    return const {};
  }
  final map = _requireMap(json[key], fieldPath);
  final result = <String, String>{};
  for (final entry in map.entries) {
    if (entry.key.trim().isEmpty) {
      throw BackupValidationException(
        'Invalid backup field "$fieldPath": map keys must not be empty.',
      );
    }
    if (entry.value is! String || (entry.value as String).trim().isEmpty) {
      throw BackupValidationException(
        'Invalid backup field "$fieldPath.${entry.key}": expected a non-empty string.',
      );
    }
    result[entry.key] = entry.value as String;
  }
  return Map<String, String>.unmodifiable(result);
}
