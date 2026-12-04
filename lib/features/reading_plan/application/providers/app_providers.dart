import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/analytics/analytics_events.dart';
import '../../../../core/analytics/analytics_service.dart';
import '../../../../core/config/store_config.dart';
import '../../../../core/database/backup_file_service.dart';
import '../../../../core/database/hive_models.dart';
import '../../../../core/database/hive_user_data_repository.dart';
import '../../../bible/data/bible_audio_availability_service.dart';
import '../../../bible/data/wol_language_service.dart';
import '../../../bible/domain/bible_resource_service.dart';
import '../../../bible/domain/wol_language.dart';
import '../../../garden/domain/growth_engine.dart';
import '../../../notifications/data/reminder_service.dart';
import '../../../reading/data/speech_dictation_service.dart';
import '../../../review/data/in_app_review_service.dart';
import '../../../review/domain/in_app_review_policy.dart';
import '../../data/repositories/json_reading_plan_repository.dart';
import '../../domain/entities/reading_assignment.dart';
import '../../domain/entities/reading_plan.dart';
import '../../domain/repositories/reading_plan_repository.dart';

final readingPlanRepositoryProvider = Provider<ReadingPlanRepository>(
  (ref) => JsonReadingPlanRepository(),
);

final readingPlanProvider = FutureProvider<ReadingPlan>((ref) async {
  try {
    return await ref.watch(readingPlanRepositoryProvider).loadPlan();
  } catch (error) {
    unawaited(
      ref.read(analyticsServiceProvider).logEvent(
        AnalyticsEventNames.readingPlanLoadFailed,
        parameters: {'error_type': error.runtimeType.toString()},
      ),
    );
    rethrow;
  }
});

final userDataRepositoryProvider = Provider<HiveUserDataRepository>(
  (ref) => HiveUserDataRepository(),
);

final growthEngineProvider = Provider<MustardSeedGrowthEngine>(
  (ref) => const MustardSeedGrowthEngine(),
);

final bibleResourceServiceProvider = Provider<BibleResourceService>(
  (ref) => const BibleResourceService(),
);

final bibleAudioAvailabilityServiceProvider =
    Provider<BibleAudioAvailabilityService>(
      (ref) => BibleAudioAvailabilityService(),
    );

final bibleAudioAvailabilityProvider =
    FutureProvider.family<bool, BibleAudioQuery>((ref, query) async {
      return ref
          .watch(bibleAudioAvailabilityServiceProvider)
          .hasAudio(
            book: query.book,
            chapter: query.chapter,
            language: query.language,
          );
    });

final wolLanguageServiceProvider = Provider<WolLanguageService>(
  (ref) => WolLanguageService(),
);

final wolLanguagesProvider = FutureProvider<List<WolLanguage>>((ref) async {
  return ref.watch(wolLanguageServiceProvider).loadLanguages();
});

final reminderServiceProvider = Provider<ReminderService>(
  (ref) => ReminderService(),
);

final backupFileServiceProvider = Provider<BackupFileService>(
  (ref) => const FilePickerBackupFileService(),
);

final speechDictationServiceProvider = Provider<SpeechDictationService>(
  (ref) => PlatformSpeechDictationService(),
);

final inAppReviewServiceProvider = Provider<InAppReviewService>(
  (ref) => PlatformInAppReviewService(),
);

final inAppReviewPolicyProvider = Provider<InAppReviewPolicy>(
  (ref) => const InAppReviewPolicy(),
);

final analyticsServiceProvider = Provider<AnalyticsService>(
  (ref) => const NoOpAnalyticsService(),
);

/// Immutable snapshot of all local user state synced with Hive.
class MustardSeedAppState {
  const MustardSeedAppState({
    required this.profile,
    required this.settings,
    required this.growthState,
    required this.completedAssignmentIds,
    this.readChaptersByAssignment = const {},
    required this.milestones,
    required this.readingHistory,
    required this.streakRecords,
    required this.bookmarks,
    required this.reflections,
  });

  final UserProfile profile;
  final UserSettings settings;
  final UserGrowthState growthState;
  final Set<String> completedAssignmentIds;
  final Map<String, Set<String>> readChaptersByAssignment;
  final List<GrowthMilestone> milestones;
  final List<ReadingHistory> readingHistory;
  final List<StreakRecord> streakRecords;
  final List<Bookmark> bookmarks;
  final List<Reflection> reflections;

  GrowthStage get growthStage => GrowthStage.fromIndex(growthState.stageIndex);
  PlantCondition get plantCondition =>
      PlantCondition.fromIndex(growthState.conditionIndex);
  StageProgressInfo get stageProgress => const MustardSeedGrowthEngine()
      .stageProgressForSessions(growthState.lifetimeSessions);

  bool isCompleted(String assignmentId) =>
      completedAssignmentIds.contains(assignmentId);

  bool isChapterRead(String assignmentId, String book, int chapter) {
    if (isCompleted(assignmentId)) return true;
    final key = ReadingProgress.chapterKey(book, chapter);
    return readChaptersByAssignment[assignmentId]?.contains(key) ?? false;
  }

  int readChapterCountFor(ReadingAssignment assignment) {
    if (isCompleted(assignment.id)) return assignment.totalChapters;
    final readSet = readChaptersByAssignment[assignment.id];
    if (readSet == null || readSet.isEmpty) return 0;
    var count = 0;
    for (final reading in assignment.readings) {
      for (final ch in reading.chapters) {
        if (readSet.contains(ReadingProgress.chapterKey(reading.book, ch))) {
          count++;
        }
      }
    }
    return count;
  }

  bool isBookmarked(String assignmentId) =>
      bookmarks.any((b) => b.assignmentId == assignmentId);

  Reflection? reflectionFor(String assignmentId) {
    for (final r in reflections) {
      if (r.assignmentId == assignmentId) return r;
    }
    return null;
  }

  /// Whether the user has completed at least one scheduled reading on [date].
  bool hasCompletedReadingOnDate(DateTime date) {
    final dateKey = MustardSeedGrowthEngine.toLocalDateKey(date);
    if (growthState.lastCompletedDateKey == dateKey) return true;
    return readingHistory.any(
      (entry) => entry.localDateKey == dateKey && entry.sessionIds.isNotEmpty,
    );
  }

  bool get hasCompletedReadingToday =>
      hasCompletedReadingOnDate(DateTime.now());

  /// Whether the user dismissed the daily reminder for [date].
  bool isReminderDismissedForDate(DateTime date) {
    final dateKey = MustardSeedGrowthEngine.toLocalDateKey(date);
    return settings.dismissedReminderDateKey == dateKey;
  }

  bool get isReminderDismissedToday =>
      isReminderDismissedForDate(DateTime.now());

  /// Whether snooze follow-ups are currently active at [now] (reminders &
  /// snooze enabled, past today's scheduled time, not completed, not dismissed,
  /// and not currently inside an active snooze window).
  bool isReminderSnoozeActiveAt(DateTime now) {
    if (!settings.remindersEnabled || !settings.reminderSnoozeEnabled) {
      return false;
    }
    if (hasCompletedReadingOnDate(now) || isReminderDismissedForDate(now)) {
      return false;
    }
    final snoozedUntil = settings.reminderSnoozedUntil;
    if (snoozedUntil != null && now.toUtc().isBefore(snoozedUntil.toUtc())) {
      return false;
    }
    final scheduledToday = DateTime(
      now.year,
      now.month,
      now.day,
      settings.reminderHour.clamp(0, 23),
      settings.reminderMinute.clamp(0, 59),
    );
    return !now.isBefore(scheduledToday);
  }

  bool get isReminderSnoozeActiveToday =>
      isReminderSnoozeActiveAt(DateTime.now());
}

/// Outcome returned to UI after attempting to complete a reading assignment.
class CompletionFeedback {
  const CompletionFeedback({
    required this.newlyCompleted,
    this.wasRestored = false,
    this.stageUpgraded = false,
    this.newStage,
    this.unlockedMilestones = const [],
  });

  final bool newlyCompleted;
  final bool wasRestored;
  final bool stageUpgraded;
  final GrowthStage? newStage;
  final List<GrowthMilestone> unlockedMilestones;
}

/// Outcome of picking and validating a local backup JSON file before confirmation.
class ValidatedBackupSelection {
  const ValidatedBackupSelection._({
    required this.isCancelled,
    this.fileName,
    this.payload,
  });

  const ValidatedBackupSelection.cancelled() : this._(isCancelled: true);

  const ValidatedBackupSelection.picked({
    required String fileName,
    required BackupPayload payload,
  }) : this._(isCancelled: false, fileName: fileName, payload: payload);

  final bool isCancelled;
  final String? fileName;
  final BackupPayload? payload;

  bool get isPicked => !isCancelled && payload != null;
}

/// Outcome of restoring a validated backup and syncing device reminders.
class RestoreBackupResult {
  const RestoreBackupResult({
    required this.remindersEnabled,
    this.remindersPermissionDenied = false,
  });

  final bool remindersEnabled;
  final bool remindersPermissionDenied;
}

class MustardSeedController extends StateNotifier<MustardSeedAppState> {
  MustardSeedController({
    required HiveUserDataRepository repository,
    required MustardSeedGrowthEngine growthEngine,
    required ReminderService reminderService,
    BackupFileService backupFileService = const FilePickerBackupFileService(),
    InAppReviewService? inAppReviewService,
    InAppReviewPolicy inAppReviewPolicy = const InAppReviewPolicy(),
    AnalyticsService analyticsService = const NoOpAnalyticsService(),
  }) : _repo = repository,
       _engine = growthEngine,
       _reminders = reminderService,
       _backupFiles = backupFileService,
       _reviewService = inAppReviewService ?? PlatformInAppReviewService(),
       _reviewPolicy = inAppReviewPolicy,
       _analytics = analyticsService,
       super(_loadInitialState(repository, growthEngine)) {
    _reminders.onNotificationAction = _handleNotificationAction;
  }

  final HiveUserDataRepository _repo;
  final MustardSeedGrowthEngine _engine;
  final ReminderService _reminders;
  final BackupFileService _backupFiles;
  final InAppReviewService _reviewService;
  final InAppReviewPolicy _reviewPolicy;
  final AnalyticsService _analytics;
  Future<void>? _activeCompletion;

  @override
  void dispose() {
    if (_reminders.onNotificationAction == _handleNotificationAction) {
      _reminders.onNotificationAction = null;
    }
    super.dispose();
  }

  void _handleNotificationAction(String actionId, String? payload) {
    if (!mounted) return;
    if (actionId == ReminderService.dismissActionId) {
      unawaited(
        dismissReminderForToday(source: ReminderActionSource.notificationAction),
      );
    } else if (actionId == ReminderService.snoozeActionId) {
      final parsed = ReminderService.parsePayload(payload);
      unawaited(
        snoozeReminderNow(
          snoozeMinutes: parsed.snoozeMinutes,
          source: ReminderActionSource.notificationAction,
        ),
      );
    }
  }

  static MustardSeedAppState _loadInitialState(
    HiveUserDataRepository repo,
    MustardSeedGrowthEngine engine,
  ) {
    final evaluatedGrowth = engine.evaluateForDate(
      repo.getGrowthState(),
      DateTime.now(),
    );
    return MustardSeedAppState(
      profile: repo.getProfile(),
      settings: repo.getSettings(),
      growthState: evaluatedGrowth,
      completedAssignmentIds: repo.getCompletedAssignmentIds(),
      readChaptersByAssignment: repo.getReadChaptersByAssignment(),
      milestones: repo.getMilestones(),
      readingHistory: repo.getReadingHistory(),
      streakRecords: repo.getStreakRecords(),
      bookmarks: repo.getBookmarks(),
      reflections: repo.getReflections(),
    );
  }

  void _refreshState() {
    state = _loadInitialState(_repo, _engine);
  }

  /// Re-evaluates plant condition and active streak against the current local date,
  /// and refreshes today's reminder/snooze schedule if reminders are enabled.
  void evaluateCurrentDate({bool isAppResume = false}) {
    final previousCondition = state.plantCondition;
    _refreshState();
    final nextCondition = state.plantCondition;
    if (nextCondition.index > previousCondition.index) {
      final lastKey = state.growthState.lastCompletedDateKey;
      final daysMissed = lastKey == null
          ? 0
          : (MustardSeedGrowthEngine.calendarDaysBetween(
                      lastKey,
                      MustardSeedGrowthEngine.toLocalDateKey(DateTime.now()),
                    ) -
                    1)
                .clamp(0, 9999);
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.plantConditionDegraded,
          parameters: {
            'from_condition': previousCondition.name,
            'to_condition': nextCondition.name,
            'days_missed': daysMissed,
          },
        ),
      );
    }
    if (isAppResume) {
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.appOpened,
          parameters: {
            'launch_type': 'resume',
            'onboarding_completed': state.profile.onboardingCompleted,
            'plant_condition': nextCondition.name,
            'current_streak': state.growthState.currentStreak,
          },
        ),
      );
    }
    if (state.settings.remindersEnabled) {
      unawaited(syncDailyReminders());
    }
  }

  Future<bool> completeOnboarding({
    required String selectedPlanId,
    required bool enableReminders,
    required int reminderHour,
    required int reminderMinute,
    String ctaType = 'plant_seed',
  }) async {
    final updatedProfile = state.profile.copyWith(
      onboardingCompleted: true,
      selectedPlanId: selectedPlanId,
    );
    await _repo.saveProfile(updatedProfile);

    var remindersActive = false;
    if (enableReminders) {
      final granted = await _reminders.requestPermission();
      if (granted) {
        remindersActive = await _reminders.scheduleDailyReminder(
          hour: reminderHour,
          minute: reminderMinute,
          snoozeEnabled: state.settings.reminderSnoozeEnabled,
          snoozeMinutes: state.settings.reminderSnoozeMinutes,
          skipToday:
              state.hasCompletedReadingToday || state.isReminderDismissedToday,
        );
      }
    }

    final updatedSettings = state.settings.copyWith(
      remindersEnabled: remindersActive,
      reminderHour: reminderHour,
      reminderMinute: reminderMinute,
    );
    await _repo.saveSettings(updatedSettings);
    _refreshState();

    unawaited(
      _analytics.setUserProperty(
        name: AnalyticsUserProperties.remindersEnabled,
        value: remindersActive.toString(),
      ),
    );
    unawaited(
      _analytics.logEvent(
        AnalyticsEventNames.onboardingCompleted,
        parameters: {
          'cta_type': ctaType,
          'reminders_requested': enableReminders,
          'reminders_active': remindersActive,
          if (enableReminders) 'reminder_hour': reminderHour,
          'selected_plan_id': selectedPlanId,
        },
      ),
    );
    if (enableReminders && !remindersActive) {
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.notificationPermissionDenied,
          parameters: {'source': 'onboarding'},
        ),
      );
    }
    return remindersActive;
  }

  /// Marks [assignment] completed, updates Hive, recalculates streaks & growth,
  /// and serializes concurrent calls to prevent lost growth state.
  Future<CompletionFeedback> completeAssignment(
    ReadingAssignment assignment, {
    DateTime? completedAt,
    ReadingActionSource source = ReadingActionSource.readingDetail,
  }) async {
    final previous = _activeCompletion;
    final completer = Completer<void>();
    _activeCompletion = completer.future;

    try {
      if (previous != null) {
        await previous.catchError((_) {});
      }
      return await _completeAssignmentImpl(
        assignment,
        completedAt: completedAt,
        source: source,
      );
    } finally {
      completer.complete();
      if (identical(_activeCompletion, completer.future)) {
        _activeCompletion = null;
      }
    }
  }

  Future<CompletionFeedback> _completeAssignmentImpl(
    ReadingAssignment assignment, {
    DateTime? completedAt,
    ReadingActionSource source = ReadingActionSource.readingDetail,
  }) async {
    final now = completedAt ?? DateTime.now();
    final dateKey = MustardSeedGrowthEngine.toLocalDateKey(now);
    final allChaptersCheckedPrior =
        assignment.totalChapters > 0 &&
        state.readChapterCountFor(assignment) >= assignment.totalChapters;

    final allChapterKeys = <String>[
      for (final reading in assignment.readings)
        for (final chapter in reading.chapters)
          ReadingProgress.chapterKey(reading.book, chapter),
    ];

    final recorded = await _repo.markAssignmentCompleted(
      planId: state.profile.selectedPlanId,
      assignmentId: assignment.id,
      chaptersCount: assignment.totalChapters,
      completedAt: now,
      localDateKey: dateKey,
      readChapters: allChapterKeys,
    );

    if (!recorded) {
      return const CompletionFeedback(newlyCompleted: false);
    }

    final previousState = _repo.getGrowthState();
    final previousCondition = PlantCondition.fromIndex(
      _engine.evaluateForDate(previousState, now).conditionIndex,
    );
    final growthResult = _engine.recordCompletedSession(
      currentState: previousState,
      chaptersRead: assignment.totalChapters,
      completedAt: now,
    );

    await _repo.saveGrowthState(growthResult.updatedState);

    for (final milestone in growthResult.newlyUnlockedMilestones) {
      await _repo.saveMilestone(milestone);
    }

    // Store one StreakRecord per contiguous streak span by updating the active span.
    final streakRecord = _buildUpdatedStreakRecord(
      existingRecords: _repo.getStreakRecords(),
      previousLastDateKey: previousState.lastCompletedDateKey,
      currentDateKey: dateKey,
      newStreakLength: growthResult.updatedState.currentStreak,
    );
    await _repo.saveStreakRecord(streakRecord);

    _refreshState();

    final newStage = GrowthStage.fromIndex(growthResult.updatedState.stageIndex);
    unawaited(
      _analytics.logEvent(
        AnalyticsEventNames.readingCompleted,
        parameters: {
          'assignment_id': assignment.id,
          'day': assignment.day,
          'section_id': assignment.sectionId,
          'chapters_count': assignment.totalChapters,
          'source': source.value,
          'current_streak': growthResult.updatedState.currentStreak,
          'lifetime_sessions': growthResult.updatedState.lifetimeSessions,
          'was_restored': growthResult.wasRestored,
          'stage_upgraded': growthResult.stageUpgraded,
          'all_chapters_checked_prior': allChaptersCheckedPrior,
        },
      ),
    );
    if (growthResult.stageUpgraded) {
      unawaited(
        _analytics.setUserProperty(
          name: AnalyticsUserProperties.growthStage,
          value: newStage.name,
        ),
      );
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.growthStageUpgraded,
          parameters: {
            'new_stage_index': newStage.index,
            'new_stage_name': newStage.name,
            'lifetime_sessions': growthResult.updatedState.lifetimeSessions,
          },
        ),
      );
    }
    for (final milestone in growthResult.newlyUnlockedMilestones) {
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.milestoneUnlocked,
          parameters: {
            'milestone_id': milestone.id,
            'required_sessions': milestone.requiredSessions,
            'lifetime_sessions': growthResult.updatedState.lifetimeSessions,
          },
        ),
      );
    }
    if (growthResult.wasRestored) {
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.plantRestored,
          parameters: {
            'previous_condition': previousCondition.name,
            'lifetime_sessions': growthResult.updatedState.lifetimeSessions,
          },
        ),
      );
    }

    // Completing today's scheduled reading automatically stops today's snooze
    // follow-ups while keeping tomorrow's daily reminder intact.
    if (state.settings.remindersEnabled) {
      try {
        await syncDailyReminders(now: now);
      } catch (error, stackTrace) {
        _logWarn(
          'Failed to sync reminders after reading completion',
          error,
          stackTrace,
        );
      }
    }

    return CompletionFeedback(
      newlyCompleted: true,
      wasRestored: growthResult.wasRestored,
      stageUpgraded: growthResult.stageUpgraded,
      newStage: newStage,
      unlockedMilestones: growthResult.newlyUnlockedMilestones,
    );
  }

  static StreakRecord _buildUpdatedStreakRecord({
    required List<StreakRecord> existingRecords,
    required String? previousLastDateKey,
    required String currentDateKey,
    required int newStreakLength,
  }) {
    final delta = previousLastDateKey == null
        ? null
        : MustardSeedGrowthEngine.calendarDaysBetween(
            previousLastDateKey,
            currentDateKey,
          );
    final isContinuing = delta != null && delta <= 1;

    if (isContinuing) {
      for (final existing in existingRecords) {
        if (existing.endDateKey == previousLastDateKey) {
          final updatedEnd = currentDateKey.compareTo(existing.endDateKey) >= 0
              ? currentDateKey
              : existing.endDateKey;
          return StreakRecord(
            id: existing.id,
            startDateKey: existing.startDateKey,
            endDateKey: updatedEnd,
            lengthDays: newStreakLength,
          );
        }
      }
    }

    return StreakRecord(
      id: 'streak_$currentDateKey',
      startDateKey: currentDateKey,
      endDateKey: currentDateKey,
      lengthDays: newStreakLength,
    );
  }

  Future<void> setLastOpenedAssignment(String assignmentId) async {
    if (state.settings.lastOpenedAssignmentId == assignmentId) return;
    await _repo.saveSettings(
      state.settings.copyWith(lastOpenedAssignmentId: assignmentId),
    );
    _refreshState();
  }

  Future<bool> toggleChapterRead(
    ReadingAssignment assignment, {
    required String book,
    required int chapter,
    ReadingActionSource source = ReadingActionSource.readingDetail,
  }) async {
    final isNowRead = await _repo.toggleChapterRead(
      planId: state.profile.selectedPlanId,
      assignmentId: assignment.id,
      chapterKey: ReadingProgress.chapterKey(book, chapter),
      totalChapters: assignment.totalChapters,
    );
    _refreshState();
    unawaited(
      _analytics.logEvent(
        AnalyticsEventNames.chapterReadToggled,
        parameters: {
          'assignment_id': assignment.id,
          'book': book,
          'chapter': chapter,
          'is_read': isNowRead,
          'source': source.value,
          'chapters_read_count': state.readChapterCountFor(assignment),
          'total_chapters': assignment.totalChapters,
        },
      ),
    );
    return isNowRead;
  }

  Future<bool> toggleBookmark(ReadingAssignment assignment) async {
    final bookmarked = await _repo.toggleBookmark(
      assignmentId: assignment.id,
      label: assignment.displayTitle,
    );
    _refreshState();
    unawaited(
      _analytics.logEvent(
        AnalyticsEventNames.bookmarkToggled,
        parameters: {
          'assignment_id': assignment.id,
          'bookmarked': bookmarked,
          'total_bookmarks': state.bookmarks.length,
        },
      ),
    );
    return bookmarked;
  }

  Future<void> saveReflection(
    String assignmentId,
    String content, {
    String inputMethod = 'typed',
  }) async {
    await _repo.saveReflection(assignmentId: assignmentId, content: content);
    if (!mounted) return;
    _refreshState();
    final trimmedLen = content.trim().length;
    unawaited(
      _analytics.logEvent(
        AnalyticsEventNames.reflectionSaved,
        parameters: {
          'assignment_id': assignmentId,
          'has_content': trimmedLen > 0,
          'length_bucket': AnalyticsSanitizer.reflectionLengthBucket(trimmedLen),
          'input_method': inputMethod,
        },
      ),
    );
  }

  Future<void> updateThemeMode(
    String themeMode, {
    String source = 'settings',
  }) async {
    await _repo.saveSettings(state.settings.copyWith(themeMode: themeMode));
    _refreshState();
    unawaited(
      _analytics.setUserProperty(
        name: AnalyticsUserProperties.themeMode,
        value: themeMode,
      ),
    );
    unawaited(
      _analytics.logEvent(
        AnalyticsEventNames.themeModeChanged,
        parameters: {'theme_mode': themeMode, 'source': source},
      ),
    );
  }

  Future<void> updateReadingFontSize(double fontSize) async {
    final clamped = fontSize.clamp(14.0, 26.0);
    await _repo.saveSettings(state.settings.copyWith(readingFontSize: clamped));
    _refreshState();
  }

  Future<void> updatePreferEmbeddedReader(bool preferEmbedded) async {
    await _repo.saveSettings(
      state.settings.copyWith(preferEmbeddedReader: preferEmbedded),
    );
    _refreshState();
    unawaited(
      _analytics.setUserProperty(
        name: AnalyticsUserProperties.preferEmbeddedReader,
        value: preferEmbedded.toString(),
      ),
    );
    unawaited(
      _analytics.logEvent(
        AnalyticsEventNames.readerPreferenceChanged,
        parameters: {'prefer_embedded': preferEmbedded},
      ),
    );
  }

  Future<void> updateBibleLanguage(WolLanguage language) async {
    await _repo.saveSettings(
      state.settings.copyWith(
        bibleLanguageCode: language.mepsSymbol,
        bibleLanguageName: language.name,
        bibleLanguageLocale: language.locale,
        bibleLanguageRsconf: language.rsconf,
        bibleLanguageLib: language.lib,
      ),
    );
    _refreshState();
    unawaited(
      _analytics.setUserProperty(
        name: AnalyticsUserProperties.bibleLanguage,
        value: language.mepsSymbol,
      ),
    );
    unawaited(
      _analytics.logEvent(
        AnalyticsEventNames.bibleLanguageChanged,
        parameters: {
          'language_code': language.mepsSymbol,
          'locale': language.locale,
        },
      ),
    );
  }

  Future<void> updateAnalyticsEnabled(
    bool enabled, {
    String source = 'settings',
  }) async {
    if (!enabled) {
      await _analytics.logEvent(
        AnalyticsEventNames.analyticsPreferenceChanged,
        parameters: {'enabled': false, 'source': source},
      );
      await _analytics.setEnabled(false);
    }

    await _repo.saveSettings(
      state.settings.copyWith(analyticsEnabled: enabled),
    );
    if (!mounted) return;
    _refreshState();

    if (enabled) {
      await _analytics.setEnabled(true);
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.analyticsPreferenceChanged,
          parameters: {'enabled': true, 'source': source},
        ),
      );
      unawaited(
        _analytics.setUserProperty(
          name: AnalyticsUserProperties.themeMode,
          value: state.settings.themeMode,
        ),
      );
      unawaited(
        _analytics.setUserProperty(
          name: AnalyticsUserProperties.preferEmbeddedReader,
          value: state.settings.preferEmbeddedReader.toString(),
        ),
      );
      unawaited(
        _analytics.setUserProperty(
          name: AnalyticsUserProperties.remindersEnabled,
          value: state.settings.remindersEnabled.toString(),
        ),
      );
      unawaited(
        _analytics.setUserProperty(
          name: AnalyticsUserProperties.growthStage,
          value: state.growthStage.name,
        ),
      );
    }
  }

  Future<bool> updateReminderSettings({
    required bool enabled,
    required int hour,
    required int minute,
    bool? snoozeEnabled,
    int? snoozeMinutes,
    String changedField = 'toggle',
  }) async {
    final nextSnoozeEnabled =
        snoozeEnabled ?? state.settings.reminderSnoozeEnabled;
    final nextSnoozeMinutes =
        (snoozeMinutes ?? state.settings.reminderSnoozeMinutes).clamp(
          ReminderService.minSnoozeMinutes,
          ReminderService.maxSnoozeMinutes,
        );
    final timeOrToggleChanged =
        enabled != state.settings.remindersEnabled ||
        hour != state.settings.reminderHour ||
        minute != state.settings.reminderMinute ||
        nextSnoozeEnabled != state.settings.reminderSnoozeEnabled ||
        nextSnoozeMinutes != state.settings.reminderSnoozeMinutes;

    // If the user explicitly updates reminder settings, clear any prior
    // dismissal for today unless they already completed today's reading.
    final clearDismissed = enabled && timeOrToggleChanged;
    final skipToday =
        state.hasCompletedReadingToday ||
        (!clearDismissed && state.isReminderDismissedToday);

    var active = false;
    if (enabled) {
      final granted = await _reminders.requestPermission();
      if (granted) {
        active = await _reminders.scheduleDailyReminder(
          hour: hour,
          minute: minute,
          snoozeEnabled: nextSnoozeEnabled,
          snoozeMinutes: nextSnoozeMinutes,
          skipToday: skipToday,
        );
      }
    } else {
      await _reminders.cancelDailyReminder();
      active = false;
    }

    await _repo.saveSettings(
      state.settings.copyWith(
        remindersEnabled: active,
        reminderHour: hour,
        reminderMinute: minute,
        reminderSnoozeEnabled: nextSnoozeEnabled,
        reminderSnoozeMinutes: nextSnoozeMinutes,
        clearDismissedReminderDateKey: clearDismissed || !active,
        clearReminderSnoozedUntil: clearDismissed || !active,
      ),
    );
    _refreshState();

    unawaited(
      _analytics.setUserProperty(
        name: AnalyticsUserProperties.remindersEnabled,
        value: active.toString(),
      ),
    );
    unawaited(
      _analytics.logEvent(
        AnalyticsEventNames.reminderSettingsUpdated,
        parameters: {
          'enabled': active,
          'reminder_hour': hour,
          'snooze_enabled': nextSnoozeEnabled,
          'snooze_minutes': nextSnoozeMinutes,
          'changed_field': changedField,
        },
      ),
    );
    if (enabled && !active) {
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.notificationPermissionDenied,
          parameters: {
            'source': changedField == 'time'
                ? 'settings_time'
                : 'settings_toggle',
          },
        ),
      );
    }
    return active;
  }

  /// Dismisses today's reminder and cancels all pending snooze follow-ups for
  /// today while keeping tomorrow's scheduled reminder active.
  Future<void> dismissReminderForToday({
    DateTime? now,
    ReminderActionSource source = ReminderActionSource.inAppBanner,
  }) async {
    final effectiveNow = now ?? DateTime.now();
    final dateKey = MustardSeedGrowthEngine.toLocalDateKey(effectiveNow);
    await _repo.saveSettings(
      state.settings.copyWith(
        dismissedReminderDateKey: dateKey,
        clearReminderSnoozedUntil: true,
      ),
    );
    _refreshState();
    unawaited(
      _analytics.logEvent(
        AnalyticsEventNames.reminderDismissedToday,
        parameters: {'source': source.value},
      ),
    );

    try {
      if (state.settings.remindersEnabled) {
        await _reminders.scheduleDailyReminder(
          hour: state.settings.reminderHour,
          minute: state.settings.reminderMinute,
          snoozeEnabled: state.settings.reminderSnoozeEnabled,
          snoozeMinutes: state.settings.reminderSnoozeMinutes,
          skipToday: true,
        );
      } else {
        await _reminders.cancelSnoozeReminders();
      }
    } catch (error, stackTrace) {
      _logWarn('Failed to dismiss reminder for today', error, stackTrace);
    }
  }

  /// Snoozes the active reminder by [snoozeMinutes] (defaults to user's setting)
  /// and hides the active reminder banner until the snooze window elapses.
  Future<bool> snoozeReminderNow({
    int? snoozeMinutes,
    DateTime? now,
    ReminderActionSource source = ReminderActionSource.inAppBanner,
  }) async {
    if (!state.settings.remindersEnabled) return false;
    final minutes = (snoozeMinutes ?? state.settings.reminderSnoozeMinutes)
        .clamp(
          ReminderService.minSnoozeMinutes,
          ReminderService.maxSnoozeMinutes,
        );
    try {
      final scheduled = await _reminders.snoozeReminder(
        snoozeMinutes: minutes,
        reminderHour: state.settings.reminderHour,
        reminderMinute: state.settings.reminderMinute,
      );
      if (!scheduled) return false;
      final effectiveNow = (now ?? DateTime.now()).toUtc();
      await _repo.saveSettings(
        state.settings.copyWith(
          reminderSnoozedUntil: effectiveNow.add(Duration(minutes: minutes)),
        ),
      );
      if (mounted) {
        _refreshState();
      }
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.reminderSnoozed,
          parameters: {'snooze_minutes': minutes, 'source': source.value},
        ),
      );
      return true;
    } catch (error, stackTrace) {
      _logWarn('Failed to snooze reminder', error, stackTrace);
      return false;
    }
  }

  /// Synchronizes the OS notification schedule with today's completion and
  /// dismissal state so snooze follow-ups stop once completed or dismissed.
  Future<void> syncDailyReminders({DateTime? now}) async {
    final settings = state.settings;
    if (!settings.remindersEnabled) return;
    final effectiveNow = now ?? DateTime.now();
    final skipToday =
        state.hasCompletedReadingOnDate(effectiveNow) ||
        state.isReminderDismissedForDate(effectiveNow);
    try {
      await _reminders.scheduleDailyReminder(
        hour: settings.reminderHour,
        minute: settings.reminderMinute,
        snoozeEnabled: settings.reminderSnoozeEnabled,
        snoozeMinutes: settings.reminderSnoozeMinutes,
        skipToday: skipToday,
      );
    } catch (error, stackTrace) {
      _logWarn('Failed to sync daily reminders', error, stackTrace);
    }
  }

  Future<bool> sendTestNotification() async {
    final sent = await _reminders.sendTestNotification();
    unawaited(
      _analytics.logEvent(
        AnalyticsEventNames.testNotificationSent,
        parameters: {'success': sent},
      ),
    );
    return sent;
  }

  Future<bool> openNotificationSettings({String source = 'settings'}) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEventNames.notificationSettingsOpened,
        parameters: {'source': source},
      ),
    );
    return _reminders.openNotificationSettings();
  }

  /// Evaluates [InAppReviewPolicy] after a reading completion celebration and
  /// requests the OS-native review prompt when eligible and available.
  Future<bool> maybeRequestInAppReview({
    required CompletionFeedback feedback,
    DateTime? now,
  }) async {
    final effectiveNow = now ?? DateTime.now();
    final eligible = _reviewPolicy.shouldPrompt(
      newlyCompleted: feedback.newlyCompleted,
      wasRestored: feedback.wasRestored,
      profile: state.profile,
      growthState: state.growthState,
      settings: state.settings,
      now: effectiveNow,
    );
    if (!eligible) return false;

    try {
      final available = await _reviewService.isAvailable();
      if (!available) return false;

      final requested = await _reviewService.requestReview();
      if (!requested || !mounted) return false;

      final nextPromptCount = state.settings.reviewPromptCount + 1;
      await _repo.saveSettings(
        state.settings.copyWith(
          reviewPromptCount: nextPromptCount,
          lastReviewPromptAt: effectiveNow.toUtc(),
        ),
      );
      if (!mounted) return true;
      _refreshState();
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.inAppReviewPrompted,
          parameters: {
            'prompt_count': nextPromptCount,
            'lifetime_sessions': state.growthState.lifetimeSessions,
            'current_streak': state.growthState.currentStreak,
          },
        ),
      );
      return true;
    } catch (error, stackTrace) {
      _logWarn('Failed to trigger in-app review prompt', error, stackTrace);
      return false;
    }
  }

  /// Opens the platform store listing from Settings and suppresses future
  /// automatic review prompts on this device.
  Future<bool> openStoreReviewListing({
    String? iosAppStoreId,
    String source = 'settings',
  }) async {
    if (!state.settings.hasTappedStoreReview) {
      await _repo.saveSettings(
        state.settings.copyWith(hasTappedStoreReview: true),
      );
      if (mounted) {
        _refreshState();
      }
    }

    var opened = false;
    try {
      opened = await _reviewService.openStoreListing(
        appStoreId: iosAppStoreId ?? StoreConfig.iosAppStoreId,
      );
    } catch (error, stackTrace) {
      _logWarn('Failed to open store review listing', error, stackTrace);
      opened = false;
    }
    unawaited(
      _analytics.logEvent(
        AnalyticsEventNames.storeReviewOpened,
        parameters: {'opened': opened, 'source': source},
      ),
    );
    return opened;
  }

  Future<void> resetReadingPlan() async {
    final completedBeforeReset = state.completedAssignmentIds.length;
    final lifetimeSessions = state.growthState.lifetimeSessions;
    await _repo.resetReadingPlanProgress();
    _refreshState();
    unawaited(
      _analytics.logEvent(
        AnalyticsEventNames.readingPlanReset,
        parameters: {
          'completed_count_before_reset': completedBeforeReset,
          'lifetime_sessions': lifetimeSessions,
        },
      ),
    );
  }

  String exportUserDataJson() => _repo.exportAllUserDataJson();

  /// Exports all local user data directly to a user-selected `.json` file.
  Future<BackupSaveResult> exportUserDataToFile() {
    final jsonContent = _repo.exportAllUserDataJson();
    final dateKey = MustardSeedGrowthEngine.toLocalDateKey(DateTime.now());
    final suggestedFileName = 'mustard_seed_backup_$dateKey.json';
    return _backupFiles.saveBackupJson(
      jsonContent: jsonContent,
      suggestedFileName: suggestedFileName,
    );
  }

  /// Picks a `.json` backup file and validates it before any restore confirmation.
  /// Throws [BackupValidationException] or [BackupFileException] on invalid input.
  Future<ValidatedBackupSelection> pickAndValidateBackupFile() async {
    final pickResult = await _backupFiles.pickBackupJson();
    final jsonContent = pickResult.jsonContent;
    if (pickResult.isCancelled || jsonContent == null) {
      return const ValidatedBackupSelection.cancelled();
    }
    final payload = _repo.parseBackupJson(jsonContent);
    return ValidatedBackupSelection.picked(
      fileName: pickResult.fileName ?? 'backup.json',
      payload: payload,
    );
  }

  /// Parses, validates, and restores all local user data from [json],
  /// then refreshes app state and re-syncs daily reminder notifications.
  Future<RestoreBackupResult> restoreUserDataFromJson(String json) async {
    final payload = _repo.parseBackupJson(json);
    return restoreBackupPayload(payload);
  }

  /// Replaces all local Hive user data from a validated [payload],
  /// then refreshes app state and re-syncs daily reminder notifications.
  Future<RestoreBackupResult> restoreBackupPayload(
    BackupPayload payload,
  ) async {
    await _repo.restoreAllUserData(payload);
    _refreshState();
    await _analytics.setEnabled(state.settings.analyticsEnabled);
    final result = await _syncRemindersAfterRestore();
    if (result.remindersPermissionDenied) {
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.notificationPermissionDenied,
          parameters: {'source': 'backup_restore'},
        ),
      );
    }
    return result;
  }

  Future<RestoreBackupResult> _syncRemindersAfterRestore() async {
    final restoredSettings = _repo.getSettings();
    if (!restoredSettings.remindersEnabled) {
      try {
        await _reminders.cancelDailyReminder();
      } catch (error, stackTrace) {
        _logWarn('Failed to cancel reminders after restore', error, stackTrace);
      }
      return const RestoreBackupResult(remindersEnabled: false);
    }

    var active = false;
    try {
      final granted = await _reminders.requestPermission();
      if (granted) {
        active = await _reminders.scheduleDailyReminder(
          hour: restoredSettings.reminderHour,
          minute: restoredSettings.reminderMinute,
          snoozeEnabled: restoredSettings.reminderSnoozeEnabled,
          snoozeMinutes: restoredSettings.reminderSnoozeMinutes,
          skipToday:
              state.hasCompletedReadingToday || state.isReminderDismissedToday,
        );
      }
    } catch (error, stackTrace) {
      _logWarn('Failed to schedule reminders after restore', error, stackTrace);
      active = false;
    }

    if (!active) {
      await _repo.saveSettings(
        restoredSettings.copyWith(remindersEnabled: false),
      );
      _refreshState();
      return const RestoreBackupResult(
        remindersEnabled: false,
        remindersPermissionDenied: true,
      );
    }

    return const RestoreBackupResult(remindersEnabled: true);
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
      name: 'MustardSeedController',
      error: error,
      stackTrace: stackTrace,
    );
  }
}

final mustardSeedProvider =
    StateNotifierProvider<MustardSeedController, MustardSeedAppState>((ref) {
      return MustardSeedController(
        repository: ref.watch(userDataRepositoryProvider),
        growthEngine: ref.watch(growthEngineProvider),
        reminderService: ref.watch(reminderServiceProvider),
        backupFileService: ref.watch(backupFileServiceProvider),
        inAppReviewService: ref.watch(inAppReviewServiceProvider),
        inAppReviewPolicy: ref.watch(inAppReviewPolicyProvider),
        analyticsService: ref.watch(analyticsServiceProvider),
      );
    });
