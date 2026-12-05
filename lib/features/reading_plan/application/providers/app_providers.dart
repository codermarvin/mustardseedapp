import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/analytics/analytics_events.dart';
import '../../../../core/analytics/analytics_service.dart';
import '../../../../core/config/store_config.dart';
import '../../../../core/database/backup_file_service.dart';
import '../../../../core/database/hive_models.dart';
import '../../../../core/database/hive_user_data_repository.dart';
import '../../../../core/database/sample_data_builder.dart';
import '../../../../core/theme/goal_colors.dart';
import '../../../bible/data/bible_audio_availability_service.dart';
import '../../../bible/data/wol_language_service.dart';
import '../../../bible/domain/bible_resource_service.dart';
import '../../../bible/domain/bible_version.dart';
import '../../../bible/domain/wol_language.dart';
import '../../../garden/domain/growth_engine.dart';
import '../../../garden/domain/plant_species.dart';
import '../../../goals/domain/entities/reading_goal.dart';
import '../../../goals/domain/goal_plan_resolver.dart';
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
      ref
          .read(analyticsServiceProvider)
          .logEvent(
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
    Provider<BibleAudioAvailabilityService>((ref) {
      final service = BibleAudioAvailabilityService();
      ref.onDispose(service.close);
      return service;
    });

final bibleAudioAvailabilityProvider = FutureProvider.autoDispose
    .family<bool, BibleAudioQuery>((ref, query) async {
      return ref
          .watch(bibleAudioAvailabilityServiceProvider)
          .hasAudio(
            book: query.book,
            chapter: query.chapter,
            language: query.language,
          );
    });

final wolLanguageServiceProvider = Provider<WolLanguageService>((ref) {
  final service = WolLanguageService();
  ref.onDispose(service.close);
  return service;
});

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

/// Whether non-production developer tools (such as Load Sample Data) are enabled.
///
/// Always `false` in release/production builds (`kReleaseMode`), and overridable
/// in debug/test environments.
final showDeveloperToolsProvider = Provider<bool>((ref) => !kReleaseMode);

/// Immutable snapshot of all local user state synced with Hive.
class MustardSeedAppState {
  const MustardSeedAppState({
    required this.profile,
    required this.settings,
    required this.growthState,
    required this.completedAssignmentIds,
    this.readChaptersByAssignment = const {},
    this.readChapterKeys = const {},
    this.goals = const [],
    this.growthStatesByGoal = const {},
    required this.milestones,
    required this.readingHistory,
    required this.streakRecords,
    required this.bookmarks,
    required this.reflections,
    this.growthEngine = const MustardSeedGrowthEngine(),
  });

  final UserProfile profile;
  final UserSettings settings;
  final UserGrowthState growthState;
  final Set<String> completedAssignmentIds;
  final Map<String, Set<String>> readChaptersByAssignment;
  final Set<String> readChapterKeys;
  final List<ReadingGoal> goals;
  final Map<String, UserGrowthState> growthStatesByGoal;
  final List<GrowthMilestone> milestones;
  final List<ReadingHistory> readingHistory;
  final List<StreakRecord> streakRecords;
  final List<Bookmark> bookmarks;
  final List<Reflection> reflections;
  final MustardSeedGrowthEngine growthEngine;

  List<ReadingGoal> get activeGoals =>
      goals.where((g) => g.isActive).toList(growable: false);

  List<ReadingGoal> get archivedGoals =>
      goals.where((g) => g.isArchived).toList(growable: false);

  ReadingGoal get activeGoal {
    final active = activeGoals;
    for (final g in active) {
      if (g.id == profile.activeGoalId) return g;
    }
    if (active.isNotEmpty) return active.first;
    if (goals.isNotEmpty) return goals.first;
    return ReadingGoal.defaultOneYear(createdAt: profile.createdAt);
  }

  ReadingGoal? goalById(String goalId) {
    for (final g in goals) {
      if (g.id == goalId) return g;
    }
    return null;
  }

  UserGrowthState growthStateForGoal(String goalId) =>
      growthStatesByGoal[goalId] ??
      (goalId == activeGoal.id ? growthState : const UserGrowthState());

  GrowthStage growthStageForGoal(String goalId, {int? totalGoalSessions}) {
    final gs = growthStateForGoal(goalId);
    if (totalGoalSessions != null) {
      return growthEngine.stageForSessions(
        gs.lifetimeSessions,
        totalGoalSessions: totalGoalSessions,
      );
    }
    return GrowthStage.fromIndex(gs.stageIndex);
  }

  PlantCondition plantConditionForGoal(String goalId) =>
      PlantCondition.fromIndex(growthStateForGoal(goalId).conditionIndex);

  StageProgressInfo stageProgressForGoal(
    String goalId, {
    int? totalGoalSessions,
  }) => growthEngine.stageProgressForSessions(
    growthStateForGoal(goalId).lifetimeSessions,
    totalGoalSessions: totalGoalSessions,
  );

  bool hasCompletedGoalToday(String goalId) {
    final todayKey = MustardSeedGrowthEngine.toLocalDateKey(DateTime.now());
    return growthStateForGoal(goalId).lastCompletedDateKey == todayKey;
  }

  int get wholeGardenUniqueChaptersRead => readChapterKeys.length;

  int get wholeGardenTotalSessions =>
      readingHistory.fold<int>(0, (sum, h) => sum + h.sessionIds.length);

  int get wholeGardenBestCurrentStreak {
    var best = growthState.currentStreak;
    for (final gs in growthStatesByGoal.values) {
      if (gs.currentStreak > best) best = gs.currentStreak;
    }
    return best;
  }

  int get wholeGardenLongestStreak {
    var best = growthState.longestStreak;
    for (final gs in growthStatesByGoal.values) {
      if (gs.longestStreak > best) best = gs.longestStreak;
    }
    return best;
  }

  GrowthStage get growthStage => GrowthStage.fromIndex(growthState.stageIndex);
  PlantCondition get plantCondition =>
      PlantCondition.fromIndex(growthState.conditionIndex);
  StageProgressInfo get stageProgress =>
      growthEngine.stageProgressForSessions(growthState.lifetimeSessions);

  bool isCompleted(String assignmentId) =>
      completedAssignmentIds.contains(assignmentId);

  bool isAssignmentCompleted(ReadingAssignment assignment) =>
      GoalPlanResolver.isAssignmentCompleted(
        assignment: assignment,
        readChapterKeys: readChapterKeys,
        completedAssignmentIds: completedAssignmentIds,
      );

  Set<String> completedAssignmentIdsForPlan(ReadingPlan plan) =>
      GoalPlanResolver.completedAssignmentIdsForPlan(
        plan: plan,
        readChapterKeys: readChapterKeys,
        completedAssignmentIds: completedAssignmentIds,
      );

  bool isChapterRead(String assignmentId, String book, int chapter) {
    if (isCompleted(assignmentId)) return true;
    final key = ReadingProgress.chapterKey(book, chapter);
    if (readChapterKeys.contains(key)) {
      return true;
    }
    return readChaptersByAssignment[assignmentId]?.contains(key) ?? false;
  }

  int readChapterCountFor(ReadingAssignment assignment) {
    if (isAssignmentCompleted(assignment)) return assignment.totalChapters;
    var count = 0;
    for (final reading in assignment.readings) {
      for (final ch in reading.chapters) {
        if (isChapterRead(assignment.id, reading.book, ch)) {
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

  /// Whether the user has completed at least one scheduled reading on [date]
  /// across any goal.
  bool hasCompletedReadingOnDate(DateTime date) {
    final dateKey = MustardSeedGrowthEngine.toLocalDateKey(date);
    if (growthState.lastCompletedDateKey == dateKey) return true;
    for (final gs in growthStatesByGoal.values) {
      if (gs.lastCompletedDateKey == dateKey) return true;
    }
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
    final localNow = now.toLocal();
    if (!settings.remindersEnabled || !settings.reminderSnoozeEnabled) {
      return false;
    }
    if (hasCompletedReadingOnDate(localNow) ||
        isReminderDismissedForDate(localNow)) {
      return false;
    }
    final snoozedUntil = settings.reminderSnoozedUntil;
    if (snoozedUntil != null &&
        localNow.toUtc().isBefore(snoozedUntil.toUtc())) {
      return false;
    }
    final scheduledToday = DateTime(
      localNow.year,
      localNow.month,
      localNow.day,
      settings.reminderHour.clamp(0, 23),
      settings.reminderMinute.clamp(0, 59),
    );
    return !localNow.isBefore(scheduledToday);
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
    String? fileName,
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
    ReadingPlanRepository? readingPlanRepository,
    BackupFileService backupFileService = const FilePickerBackupFileService(),
    InAppReviewService? inAppReviewService,
    InAppReviewPolicy inAppReviewPolicy = const InAppReviewPolicy(),
    AnalyticsService analyticsService = const NoOpAnalyticsService(),
  }) : _repo = repository,
       _engine = growthEngine,
       _reminders = reminderService,
       _planRepo = readingPlanRepository ?? JsonReadingPlanRepository(),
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
  final ReadingPlanRepository _planRepo;
  final BackupFileService _backupFiles;
  final InAppReviewService _reviewService;
  final InAppReviewPolicy _reviewPolicy;
  final AnalyticsService _analytics;
  Future<void> _writeTail = Future<void>.value();

  /// Serializes mutating controller operations so concurrent writes cannot
  /// interleave or clobber Hive settings/progress/growth snapshots.
  Future<T> _enqueueWrite<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    final previous = _writeTail;
    _writeTail = previous.whenComplete(() async {
      try {
        final result = await action();
        if (!completer.isCompleted) {
          completer.complete(result);
        }
      } catch (error, stackTrace) {
        if (!completer.isCompleted) {
          completer.completeError(error, stackTrace);
        }
      }
    });
    return completer.future;
  }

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
        dismissReminderForToday(
          source: ReminderActionSource.notificationAction,
        ),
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
    final now = DateTime.now();
    final profile = repo.getProfile();
    final goals = repo.getGoals();
    final rawGrowthMap = repo.getAllGrowthStates();
    final evaluatedGrowthMap = <String, UserGrowthState>{
      for (final entry in rawGrowthMap.entries)
        entry.key: engine.evaluateForDate(entry.value, now),
    };
    final activeGoals = goals.where((g) => g.isActive).toList(growable: false);
    final activeGoalId = activeGoals.any((g) => g.id == profile.activeGoalId)
        ? profile.activeGoalId
        : (activeGoals.isNotEmpty
              ? activeGoals.first.id
              : ReadingGoal.defaultOneYearGoalId);
    final activeGrowth =
        evaluatedGrowthMap[activeGoalId] ??
        engine.evaluateForDate(repo.getGrowthState(goalId: activeGoalId), now);

    return MustardSeedAppState(
      profile: profile,
      settings: repo.getSettings(),
      growthState: activeGrowth,
      completedAssignmentIds: repo.getCompletedAssignmentIds(),
      readChaptersByAssignment: repo.getReadChaptersByAssignment(),
      readChapterKeys: repo.getReadChapterKeys(),
      goals: goals,
      growthStatesByGoal: evaluatedGrowthMap,
      milestones: repo.getMilestones(),
      readingHistory: repo.getReadingHistory(),
      streakRecords: repo.getStreakRecords(),
      bookmarks: repo.getBookmarks(),
      reflections: repo.getReflections(),
      growthEngine: engine,
    );
  }

  void _refreshState() {
    if (!mounted) return;
    state = _loadInitialState(_repo, _engine);
  }

  static bool _hasCompletedReadingOnDate(
    UserGrowthState growthState,
    List<ReadingHistory> readingHistory,
    DateTime date,
  ) {
    final dateKey = MustardSeedGrowthEngine.toLocalDateKey(date);
    if (growthState.lastCompletedDateKey == dateKey) return true;
    return readingHistory.any(
      (entry) => entry.localDateKey == dateKey && entry.sessionIds.isNotEmpty,
    );
  }

  static bool _isReminderDismissedForDate(
    UserSettings settings,
    DateTime date,
  ) {
    final dateKey = MustardSeedGrowthEngine.toLocalDateKey(date);
    return settings.dismissedReminderDateKey == dateKey;
  }

  void _syncAnalyticsUserProperties() {
    final currentSettings = _repo.getSettings();
    final currentProfile = _repo.getProfile();
    final goals = _repo.getGoals();
    final activeGoals = goals.where((g) => g.isActive).toList();
    final activeGoal = activeGoals.firstWhere(
      (g) => g.id == currentProfile.activeGoalId,
      orElse: () => activeGoals.isNotEmpty ? activeGoals.first : goals.first,
    );
    final currentStage = GrowthStage.fromIndex(
      _repo.getGrowthState(goalId: activeGoal.id).stageIndex,
    );
    unawaited(
      _analytics.setUserProperty(
        name: AnalyticsUserProperties.themeMode,
        value: currentSettings.themeMode,
      ),
    );
    unawaited(
      _analytics.setUserProperty(
        name: AnalyticsUserProperties.preferEmbeddedReader,
        value: currentSettings.preferEmbeddedReader.toString(),
      ),
    );
    unawaited(
      _analytics.setUserProperty(
        name: AnalyticsUserProperties.bibleLanguage,
        value: currentSettings.bibleLanguageCode,
      ),
    );
    unawaited(
      _analytics.setUserProperty(
        name: AnalyticsUserProperties.bibleVersion,
        value: currentSettings.bibleVersion.id,
      ),
    );
    unawaited(
      _analytics.setUserProperty(
        name: AnalyticsUserProperties.remindersEnabled,
        value: currentSettings.remindersEnabled.toString(),
      ),
    );
    unawaited(
      _analytics.setUserProperty(
        name: AnalyticsUserProperties.growthStage,
        value: currentStage.name,
      ),
    );
    unawaited(
      _analytics.setUserProperty(
        name: AnalyticsUserProperties.activeGoalsCount,
        value: activeGoals.length.toString(),
      ),
    );
    unawaited(
      _analytics.setUserProperty(
        name: AnalyticsUserProperties.activeGoalSource,
        value: activeGoal.sourceType.id,
      ),
    );
  }

  /// Re-evaluates plant condition and active streak against the current local date,
  /// and refreshes today's reminder/snooze schedule if reminders are enabled.
  void evaluateCurrentDate({bool isAppResume = false}) {
    if (!mounted) return;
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
    unawaited(syncDailyReminders());
  }

  static const int maxDisplayNameLength = 40;

  Future<bool> completeOnboarding({
    required String selectedPlanId,
    required bool enableReminders,
    required int reminderHour,
    required int reminderMinute,
    String? displayName,
    BibleVersion? bibleVersion,
    WolLanguage? bibleLanguage,
    List<String>? recentBibleLanguageCodes,
    String ctaType = 'plant_seed',
  }) {
    return _enqueueWrite(() async {
      var remindersActive = false;
      if (enableReminders) {
        final granted = await _reminders.requestPermission();
        if (!mounted) return false;
        if (granted) {
          final currentSettings = _repo.getSettings();
          final now = DateTime.now();
          final skipToday =
              _hasCompletedReadingOnDate(
                _repo.getGrowthState(),
                _repo.getReadingHistory(),
                now,
              ) ||
              _isReminderDismissedForDate(currentSettings, now);
          remindersActive = await _reminders.scheduleDailyReminder(
            hour: reminderHour,
            minute: reminderMinute,
            snoozeEnabled: currentSettings.reminderSnoozeEnabled,
            snoozeMinutes: currentSettings.reminderSnoozeMinutes,
            skipToday: skipToday,
          );
          if (!mounted) return false;
        }
      }

      final normalizedName = _normalizeDisplayName(displayName);
      late BibleVersion effectiveVersion;
      late WolLanguage effectiveLanguage;

      await _repo.runAtomic(() async {
        final currentProfile = _repo.getProfile();
        final existingDefault = _repo.getGoalById(
          ReadingGoal.defaultOneYearGoalId,
        );
        if (existingDefault == null ||
            !_repo.getGoals().any(
              (g) => g.id == ReadingGoal.defaultOneYearGoalId,
            )) {
          await _repo.saveGoal(
            ReadingGoal.defaultOneYear(createdAt: currentProfile.createdAt),
          );
        }
        final updatedProfile = currentProfile.copyWith(
          onboardingCompleted: true,
          selectedPlanId: selectedPlanId,
          activeGoalId: ReadingGoal.defaultOneYearGoalId,
          displayName: normalizedName,
        );
        final freshSettings = _repo.getSettings();
        effectiveVersion = bibleVersion ?? freshSettings.bibleVersion;
        final requestedLanguage = bibleLanguage ?? freshSettings.bibleLanguage;
        effectiveLanguage = effectiveVersion.supportsMultipleLanguages
            ? requestedLanguage
            : WolLanguage.english;
        final updatedRecentCodes = recentBibleLanguageCodes != null
            ? List<String>.unmodifiable(
                recentBibleLanguageCodes
                    .where(
                      (code) =>
                          code.isNotEmpty &&
                          code != effectiveLanguage.mepsSymbol,
                    )
                    .take(UserSettings.maxRecentBibleLanguages),
              )
            : UserSettings.recordPreviousLanguage(
                existing: freshSettings.recentBibleLanguageCodes,
                previousCode: freshSettings.bibleLanguageCode,
                nextCode: effectiveLanguage.mepsSymbol,
              );
        final updatedSettings = freshSettings.copyWith(
          remindersEnabled: remindersActive,
          reminderHour: reminderHour,
          reminderMinute: reminderMinute,
          bibleVersionId: effectiveVersion.id,
          bibleLanguageCode: effectiveLanguage.mepsSymbol,
          bibleLanguageName: effectiveLanguage.name,
          bibleLanguageLocale: effectiveLanguage.locale,
          bibleLanguageRsconf: effectiveLanguage.rsconf,
          bibleLanguageLib: effectiveLanguage.lib,
          recentBibleLanguageCodes: updatedRecentCodes,
        );
        await _repo.saveProfile(updatedProfile);
        await _repo.saveSettings(updatedSettings);
      });
      if (!mounted) return remindersActive;
      _refreshState();

      unawaited(
        _analytics.setUserProperty(
          name: AnalyticsUserProperties.remindersEnabled,
          value: remindersActive.toString(),
        ),
      );
      unawaited(
        _analytics.setUserProperty(
          name: AnalyticsUserProperties.bibleVersion,
          value: effectiveVersion.id,
        ),
      );
      unawaited(
        _analytics.setUserProperty(
          name: AnalyticsUserProperties.bibleLanguage,
          value: effectiveLanguage.mepsSymbol,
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
            'bible_version': effectiveVersion.id,
            'bible_language': effectiveLanguage.mepsSymbol,
            'has_custom_name':
                normalizedName != null &&
                normalizedName.isNotEmpty &&
                normalizedName.toLowerCase() != 'reader',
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
    });
  }

  static String? _normalizeDisplayName(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.length <= maxDisplayNameLength) return trimmed;
    return trimmed.substring(0, maxDisplayNameLength).trimRight();
  }

  /// Marks [assignment] completed, updates Hive, syncs canonical chapters across
  /// overlapping goals, recalculates streaks & proportional growth, and
  /// serializes concurrent calls to prevent lost growth state.
  Future<CompletionFeedback> completeAssignment(
    ReadingAssignment assignment, {
    String? goalId,
    DateTime? completedAt,
    ReadingActionSource source = ReadingActionSource.readingDetail,
  }) {
    return _enqueueWrite(
      () => _completeAssignmentImpl(
        assignment,
        goalId: goalId,
        completedAt: completedAt,
        source: source,
      ),
    );
  }

  static int _chaptersToCredit(
    ReadingAssignment assignment, {
    required Set<String> completedIdsBefore,
    required Map<String, Set<String>> readChaptersByAssignment,
  }) {
    var count = assignment.totalChapters;
    final isPsalm119Split =
        assignment.readings.any(
          (r) =>
              r.book == 'Psalms' &&
              r.chapters.contains(119) &&
              (r.displayRange?.contains('119:') ?? false),
        ) ||
        assignment.id == 'sbr_one_year_day_193' ||
        assignment.id == 'sbr_one_year_day_194';

    if (isPsalm119Split) {
      final psalm119AlreadyCredited = completedIdsBefore.any((id) {
        if (id == assignment.id) return false;
        if (id == 'sbr_one_year_day_193' || id == 'sbr_one_year_day_194') {
          return true;
        }
        return readChaptersByAssignment[id]?.contains('Psalms:119') ?? false;
      });
      if (psalm119AlreadyCredited && count > 0) {
        count -= 1;
      }
    }
    return count;
  }

  static int _readChapterCountFromMap(
    ReadingAssignment assignment,
    Map<String, Set<String>> readChaptersByAssignment,
    Set<String> completedIds,
  ) {
    if (completedIds.contains(assignment.id)) return assignment.totalChapters;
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

  Future<ReadingPlan?> _loadBasePlanSafe() async {
    try {
      return await _planRepo.loadPlan();
    } catch (_) {
      return null;
    }
  }

  Future<CompletionFeedback> _completeAssignmentImpl(
    ReadingAssignment assignment, {
    String? goalId,
    DateTime? completedAt,
    ReadingActionSource source = ReadingActionSource.readingDetail,
  }) async {
    final now = completedAt ?? DateTime.now();
    final dateKey = MustardSeedGrowthEngine.toLocalDateKey(now);
    final targetGoalId = goalId ?? _repo.getProfile().activeGoalId;
    final completedIdsBefore = _repo.getCompletedAssignmentIds();
    final readChaptersBefore = _repo.getReadChaptersByAssignment();
    final readChapterKeysBefore = _repo.getReadChapterKeys();

    final alreadyCompletedViaSync = GoalPlanResolver.isAssignmentCompleted(
      assignment: assignment,
      readChapterKeys: readChapterKeysBefore,
      completedAssignmentIds: completedIdsBefore,
    );
    if (alreadyCompletedViaSync) {
      return const CompletionFeedback(newlyCompleted: false);
    }

    final allChaptersCheckedPrior =
        assignment.totalChapters > 0 &&
        _readChapterCountFromMap(
              assignment,
              readChaptersBefore,
              completedIdsBefore,
            ) >=
            assignment.totalChapters;

    final allChapterKeys = GoalPlanResolver.chapterKeysForAssignment(
      assignment,
    );

    final goals = _repo.getGoals();
    final activeGoals = goals.where((g) => g.isActive).toList(growable: false);
    final targetGoal = _repo.getGoalById(targetGoalId);
    final needsMultiGoalPlanResolution =
        activeGoals.length > 1 || !(targetGoal?.isDefault ?? true);
    final basePlan = needsMultiGoalPlanResolution
        ? await _loadBasePlanSafe()
        : null;
    final resolvedPlansByGoal = <String, ReadingPlan>{};
    final completedCountsBeforeByGoal = <String, int>{};
    if (basePlan != null) {
      for (final g in activeGoals) {
        final plan = GoalPlanResolver.resolve(goal: g, basePlan: basePlan);
        resolvedPlansByGoal[g.id] = plan;
        completedCountsBeforeByGoal[g.id] =
            GoalPlanResolver.completedAssignmentIdsForPlan(
              plan: plan,
              readChapterKeys: readChapterKeysBefore,
              completedAssignmentIds: completedIdsBefore,
            ).length;
      }
    }

    final targetPlanTotalSessions = (targetGoal?.isDefault ?? true)
        ? null
        : resolvedPlansByGoal[targetGoalId]?.totalAssignments;
    final previousState = _repo.getGrowthState(goalId: targetGoalId);
    final selectedPlanId = _repo.getProfile().selectedPlanId;
    final chaptersToCredit = _chaptersToCredit(
      assignment,
      completedIdsBefore: completedIdsBefore,
      readChaptersByAssignment: readChaptersBefore,
    );
    final previousCondition = PlantCondition.fromIndex(
      _engine.evaluateForDate(previousState, now).conditionIndex,
    );
    final growthResult = _engine.recordCompletedSession(
      currentState: previousState,
      chaptersRead: chaptersToCredit,
      completedAt: now,
      totalGoalSessions: targetPlanTotalSessions,
    );

    final bool recorded;
    try {
      recorded = await _repo.runAtomic(() async {
        final marked = await _repo.markAssignmentCompleted(
          planId: selectedPlanId,
          assignmentId: assignment.id,
          chaptersCount: chaptersToCredit > 0
              ? chaptersToCredit
              : assignment.totalChapters,
          completedAt: now,
          localDateKey: dateKey,
          readChapters: allChapterKeys,
        );
        if (!marked) {
          return false;
        }

        await _repo.saveGrowthState(
          growthResult.updatedState,
          goalId: targetGoalId,
        );

        for (final milestone in growthResult.newlyUnlockedMilestones) {
          await _repo.saveMilestone(milestone);
        }

        // Sync growth for any other active goals that gained newly completed
        // assignments via shared chapter progress.
        if (basePlan != null) {
          final updatedReadChapters = _repo.getReadChapterKeys();
          final updatedCompletedIds = _repo.getCompletedAssignmentIds();
          for (final g in activeGoals) {
            if (g.id == targetGoalId) continue;
            final otherPlan = resolvedPlansByGoal[g.id];
            if (otherPlan == null) continue;
            final afterCount = GoalPlanResolver.completedAssignmentIdsForPlan(
              plan: otherPlan,
              readChapterKeys: updatedReadChapters,
              completedAssignmentIds: updatedCompletedIds,
            ).length;
            final beforeCount = completedCountsBeforeByGoal[g.id] ?? 0;
            final delta = afterCount - beforeCount;
            if (delta > 0) {
              final otherPrev = _repo.getGrowthState(goalId: g.id);
              final otherResult = _engine.recordCompletedSession(
                currentState: otherPrev,
                chaptersRead: chaptersToCredit,
                completedAt: now,
                totalGoalSessions: otherPlan.totalAssignments,
                sessionsDelta: delta,
              );
              await _repo.saveGrowthState(
                otherResult.updatedState,
                goalId: g.id,
              );
              for (final milestone in otherResult.newlyUnlockedMilestones) {
                await _repo.saveMilestone(milestone);
              }
            }
          }
        }

        // Store one StreakRecord per contiguous streak span by updating the active span.
        final streakRecord = _buildUpdatedStreakRecord(
          goalId: targetGoalId,
          existingRecords: _repo.getStreakRecords(),
          previousLastDateKey: previousState.lastCompletedDateKey,
          currentDateKey: dateKey,
          effectiveEndDateKey:
              growthResult.updatedState.lastCompletedDateKey ?? dateKey,
          newStreakLength: growthResult.updatedState.currentStreak,
        );
        await _repo.saveStreakRecord(streakRecord);

        final freshSettings = _repo.getSettings();
        final updatedLastByGoal = Map<String, String>.from(
          freshSettings.lastOpenedAssignmentByGoal,
        );
        var settingsChanged = false;
        if (updatedLastByGoal[targetGoalId] == assignment.id) {
          updatedLastByGoal.remove(targetGoalId);
          settingsChanged = true;
        }
        final clearLegacy =
            freshSettings.lastOpenedAssignmentId == assignment.id;
        if (settingsChanged || clearLegacy) {
          await _repo.saveSettings(
            freshSettings.copyWith(
              clearLastOpenedAssignment: clearLegacy,
              lastOpenedAssignmentByGoal: Map<String, String>.unmodifiable(
                updatedLastByGoal,
              ),
            ),
          );
        }
        return true;
      });
    } catch (error, stackTrace) {
      _logWarn(
        'Failed to persist assignment completion; rolled back',
        error,
        stackTrace,
      );
      if (mounted) {
        _refreshState();
      }
      rethrow;
    }

    if (!recorded) {
      return const CompletionFeedback(newlyCompleted: false);
    }

    final remindersEnabled = _repo.getSettings().remindersEnabled;
    if (!mounted) {
      return CompletionFeedback(
        newlyCompleted: true,
        wasRestored: growthResult.wasRestored,
        stageUpgraded: growthResult.stageUpgraded,
        newStage: GrowthStage.fromIndex(growthResult.updatedState.stageIndex),
        unlockedMilestones: growthResult.newlyUnlockedMilestones,
      );
    }
    _refreshState();

    final newStage = GrowthStage.fromIndex(
      growthResult.updatedState.stageIndex,
    );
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
    if (remindersEnabled) {
      try {
        await _syncDailyRemindersImpl(now: now);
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
    required String goalId,
    required List<StreakRecord> existingRecords,
    required String? previousLastDateKey,
    required String currentDateKey,
    String? effectiveEndDateKey,
    required int newStreakLength,
  }) {
    final hasValidPrev =
        previousLastDateKey != null &&
        MustardSeedGrowthEngine.isValidDateKey(previousLastDateKey);
    final delta = !hasValidPrev
        ? null
        : MustardSeedGrowthEngine.calendarDaysBetween(
            previousLastDateKey,
            currentDateKey,
          );
    final isContinuing = delta != null && delta <= 1;
    final goalPrefix = 'streak_${goalId}_';

    if (isContinuing) {
      for (final existing in existingRecords) {
        final matchesGoal =
            existing.id.startsWith(goalPrefix) ||
            (goalId == ReadingGoal.defaultOneYearGoalId &&
                existing.id == 'streak_${existing.startDateKey}');
        if (!matchesGoal) continue;
        if (existing.endDateKey == previousLastDateKey ||
            (delta < 0 &&
                currentDateKey.compareTo(existing.startDateKey) >= 0 &&
                currentDateKey.compareTo(existing.endDateKey) <= 0)) {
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

    final resolvedEnd =
        (effectiveEndDateKey != null &&
            effectiveEndDateKey.compareTo(currentDateKey) >= 0)
        ? effectiveEndDateKey
        : currentDateKey;
    return StreakRecord(
      id: '$goalPrefix$currentDateKey',
      startDateKey: currentDateKey,
      endDateKey: resolvedEnd,
      lengthDays: newStreakLength,
    );
  }

  Future<void> setLastOpenedAssignment(String assignmentId, {String? goalId}) {
    return _enqueueWrite(() async {
      final targetGoalId = goalId ?? _repo.getProfile().activeGoalId;
      final currentSettings = _repo.getSettings();
      final existingForGoal = currentSettings.lastOpenedAssignmentForGoal(
        targetGoalId,
      );
      if (existingForGoal == assignmentId &&
          (targetGoalId != ReadingGoal.defaultOneYearGoalId ||
              currentSettings.lastOpenedAssignmentId == assignmentId)) {
        return;
      }
      final updatedMap = Map<String, String>.from(
        currentSettings.lastOpenedAssignmentByGoal,
      )..[targetGoalId] = assignmentId;
      await _repo.saveSettings(
        currentSettings.copyWith(
          lastOpenedAssignmentId:
              targetGoalId == ReadingGoal.defaultOneYearGoalId
              ? assignmentId
              : currentSettings.lastOpenedAssignmentId,
          lastOpenedAssignmentByGoal: Map<String, String>.unmodifiable(
            updatedMap,
          ),
        ),
      );
      if (!mounted) return;
      _refreshState();
    });
  }

  // --- Multi-Goal Management ---

  Future<void> setActiveGoal(String goalId) {
    return _enqueueWrite(() async {
      final goal = _repo.getGoalById(goalId);
      if (goal == null || goal.isArchived) return;
      final profile = _repo.getProfile();
      if (profile.activeGoalId == goalId) return;
      await _repo.saveProfile(profile.copyWith(activeGoalId: goalId));
      if (!mounted) return;
      _refreshState();
      _syncAnalyticsUserProperties();
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.goalSwitched,
          parameters: {
            'source_type': goal.sourceType.id,
            'active_goal_count': state.activeGoals.length,
          },
        ),
      );
    });
  }

  Future<ReadingGoal> createGoal({
    required String title,
    required GoalSourceType sourceType,
    required List<String> orderedItemIds,
    int chaptersPerDay = ReadingGoal.defaultChaptersPerDay,
    String plantSpeciesId = 'mustard_seed',
    String colorId = GoalColors.defaultColorId,
    bool setActive = true,
  }) {
    return _enqueueWrite(() async {
      final trimmedTitle = title.trim();
      final normalizedTitle = trimmedTitle.length > ReadingGoal.maxTitleLength
          ? trimmedTitle.substring(0, ReadingGoal.maxTitleLength).trimRight()
          : trimmedTitle;
      final existingGoals = _repo.getGoals();
      final nextSortOrder = existingGoals.isEmpty
          ? 0
          : existingGoals
                    .map((g) => g.sortOrder)
                    .reduce((a, b) => a > b ? a : b) +
                1;
      final now = DateTime.now();
      final newGoal = ReadingGoal(
        id: 'goal_${now.microsecondsSinceEpoch}',
        title: normalizedTitle.isEmpty ? 'Reading Goal' : normalizedTitle,
        sourceType: sourceType,
        orderedItemIds: List<String>.unmodifiable(orderedItemIds),
        chaptersPerDay: chaptersPerDay.clamp(
          ReadingGoal.minChaptersPerDay,
          ReadingGoal.maxChaptersPerDay,
        ),
        plantSpeciesId: PlantSpecies.isValidId(plantSpeciesId)
            ? plantSpeciesId
            : PlantSpecies.defaultSpecies.id,
        colorId: GoalColors.isValidId(colorId)
            ? colorId
            : GoalColors.defaultColorId,
        createdAt: now,
        sortOrder: nextSortOrder,
        isDefault: false,
      );

      // Initialize growth state to reflect any already-synced completed assignments.
      final basePlan = await _loadBasePlanSafe();
      var initialGrowth = const UserGrowthState();
      var unlockedMilestones = const <GrowthMilestone>[];
      if (basePlan != null) {
        final resolvedPlan = GoalPlanResolver.resolve(
          goal: newGoal,
          basePlan: basePlan,
        );
        final alreadyCompletedCount =
            GoalPlanResolver.completedAssignmentIdsForPlan(
              plan: resolvedPlan,
              readChapterKeys: _repo.getReadChapterKeys(),
              completedAssignmentIds: _repo.getCompletedAssignmentIds(),
            ).length;
        if (alreadyCompletedCount > 0) {
          final stage = _engine.stageForSessions(
            alreadyCompletedCount,
            totalGoalSessions: resolvedPlan.totalAssignments,
          );
          unlockedMilestones = _unlockedMilestonesForSessions(
            alreadyCompletedCount,
            now,
          );
          initialGrowth = UserGrowthState(
            stageIndex: stage.index,
            conditionIndex: PlantCondition.healthy.index,
            lifetimeSessions: alreadyCompletedCount,
            unlockedMilestoneIds: [
              for (final m in unlockedMilestones) m.id,
            ],
          );
        }
      }

      await _repo.runAtomic(() async {
        await _repo.saveGoal(newGoal);
        await _repo.saveGrowthState(initialGrowth, goalId: newGoal.id);
        for (final milestone in unlockedMilestones) {
          await _repo.saveMilestone(milestone);
        }
        if (setActive) {
          final profile = _repo.getProfile();
          await _repo.saveProfile(profile.copyWith(activeGoalId: newGoal.id));
        }
      });

      if (mounted) {
        _refreshState();
      }
      _syncAnalyticsUserProperties();
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.goalCreated,
          parameters: {
            'source_type': newGoal.sourceType.id,
            'item_count': newGoal.orderedItemIds.length,
            'chapters_per_day': newGoal.chaptersPerDay,
            'color_id': newGoal.colorId,
            'plant_species': newGoal.plantSpeciesId,
          },
        ),
      );
      return newGoal;
    });
  }

  Future<void> updateGoal(ReadingGoal updatedGoal) {
    return _enqueueWrite(() async {
      final existing = _repo.getGoalById(updatedGoal.id);
      if (existing == null) return;
      final trimmedTitle = updatedGoal.title.trim();
      final resolvedTitle = trimmedTitle.isEmpty
          ? existing.title
          : (trimmedTitle.length > ReadingGoal.maxTitleLength
                ? trimmedTitle
                      .substring(0, ReadingGoal.maxTitleLength)
                      .trimRight()
                : trimmedTitle);
      final resolvedPlantSpeciesId =
          PlantSpecies.isValidId(updatedGoal.plantSpeciesId)
          ? updatedGoal.plantSpeciesId
          : existing.plantSpeciesId;
      final resolvedColorId = GoalColors.isValidId(updatedGoal.colorId)
          ? updatedGoal.colorId
          : existing.colorId;
      final GoalSourceType resolvedSourceType;
      final List<String> resolvedOrderedItemIds;
      final int resolvedChaptersPerDay;
      if (existing.isDefault) {
        resolvedSourceType = GoalSourceType.fullOneYearPlan;
        resolvedOrderedItemIds = const [];
        resolvedChaptersPerDay = existing.chaptersPerDay;
      } else {
        resolvedSourceType =
            updatedGoal.sourceType == GoalSourceType.fullOneYearPlan
            ? existing.sourceType
            : updatedGoal.sourceType;
        resolvedOrderedItemIds = updatedGoal.orderedItemIds.isEmpty
            ? existing.orderedItemIds
            : List<String>.unmodifiable(updatedGoal.orderedItemIds);
        resolvedChaptersPerDay = updatedGoal.chaptersPerDay;
      }
      final normalized = updatedGoal.copyWith(
        title: resolvedTitle,
        sourceType: resolvedSourceType,
        orderedItemIds: resolvedOrderedItemIds,
        chaptersPerDay: resolvedChaptersPerDay,
        plantSpeciesId: resolvedPlantSpeciesId,
        colorId: resolvedColorId,
        isDefault: existing.isDefault,
      );

      final planStructureChanged =
          normalized.sourceType != existing.sourceType ||
          !listEquals(normalized.orderedItemIds, existing.orderedItemIds) ||
          (normalized.sourceType == GoalSourceType.bibleBooks &&
              normalized.chaptersPerDay != existing.chaptersPerDay);
      final basePlan = planStructureChanged ? await _loadBasePlanSafe() : null;
      await _repo.runAtomic(() async {
        await _repo.saveGoal(normalized);
        if (basePlan != null) {
          final resolvedPlan = GoalPlanResolver.resolve(
            goal: normalized,
            basePlan: basePlan,
          );
          final syncedCompletedCount =
              GoalPlanResolver.completedAssignmentIdsForPlan(
                plan: resolvedPlan,
                readChapterKeys: _repo.getReadChapterKeys(),
                completedAssignmentIds: _repo.getCompletedAssignmentIds(),
              ).length;
          final currentGrowth = _repo.getGrowthState(goalId: normalized.id);
          final effectiveSessions = syncedCompletedCount;
          final updatedStage = _engine.stageForSessions(
            effectiveSessions,
            totalGoalSessions: resolvedPlan.totalAssignments,
          );
          final unlockedMilestones = _unlockedMilestonesForSessions(
            effectiveSessions,
            DateTime.now(),
          );
          await _repo.saveGrowthState(
            currentGrowth.copyWith(
              stageIndex: updatedStage.index,
              lifetimeSessions: effectiveSessions,
              unlockedMilestoneIds: [
                for (final m in unlockedMilestones) m.id,
              ],
            ),
            goalId: normalized.id,
          );
          for (final milestone in unlockedMilestones) {
            await _repo.saveMilestone(milestone);
          }
        }
      });

      if (mounted) {
        _refreshState();
      }
      _syncAnalyticsUserProperties();
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.goalUpdated,
          parameters: {
            'source_type': normalized.sourceType.id,
            'item_count': normalized.orderedItemIds.length,
            'chapters_per_day': normalized.chaptersPerDay,
            'color_id': normalized.colorId,
          },
        ),
      );
    });
  }

  List<GrowthMilestone> _unlockedMilestonesForSessions(
    int sessions,
    DateTime achievedAt,
  ) {
    return [
      for (final def in _engine.milestones)
        if (sessions >= def.requiredSessions)
          GrowthMilestone(
            id: def.id,
            title: def.title,
            description: def.description,
            requiredSessions: def.requiredSessions,
            achievedAt: achievedAt,
          ),
    ];
  }

  Future<bool> archiveGoal(String goalId) {
    return _enqueueWrite(() async {
      final goals = _repo.getGoals();
      final activeGoals = goals.where((g) => g.isActive).toList();
      if (activeGoals.length <= 1) return false;
      final target = _repo.getGoalById(goalId);
      if (target == null || target.isArchived) return false;

      final remainingActive = activeGoals
          .where((g) => g.id != goalId)
          .toList();
      await _repo.runAtomic(() async {
        await _repo.saveGoal(target.copyWith(archivedAt: DateTime.now()));
        final profile = _repo.getProfile();
        if (profile.activeGoalId == goalId && remainingActive.isNotEmpty) {
          await _repo.saveProfile(
            profile.copyWith(activeGoalId: remainingActive.first.id),
          );
        }
      });

      if (mounted) {
        _refreshState();
      }
      _syncAnalyticsUserProperties();
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.goalArchived,
          parameters: {'is_default': target.isDefault},
        ),
      );
      return true;
    });
  }

  Future<void> unarchiveGoal(String goalId, {bool setActive = true}) {
    return _enqueueWrite(() async {
      final target = _repo.getGoalById(goalId);
      if (target == null || target.isActive) return;

      await _repo.runAtomic(() async {
        await _repo.saveGoal(target.copyWith(clearArchivedAt: true));
        if (setActive) {
          final profile = _repo.getProfile();
          await _repo.saveProfile(profile.copyWith(activeGoalId: goalId));
        }
      });

      if (mounted) {
        _refreshState();
      }
      _syncAnalyticsUserProperties();
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.goalUnarchived,
          parameters: {'is_default': target.isDefault},
        ),
      );
    });
  }

  Future<bool> deleteGoal(String goalId) {
    return _enqueueWrite(() async {
      final target = _repo.getGoalById(goalId);
      if (target == null || target.isDefault) return false;
      final activeGoals = _repo.getGoals().where((g) => g.isActive).toList();
      if (target.isActive && activeGoals.length <= 1) return false;

      final remainingActive = activeGoals
          .where((g) => g.id != goalId)
          .toList();
      await _repo.runAtomic(() async {
        await _repo.deleteGoal(goalId);
        final profile = _repo.getProfile();
        if (profile.activeGoalId == goalId && remainingActive.isNotEmpty) {
          await _repo.saveProfile(
            profile.copyWith(activeGoalId: remainingActive.first.id),
          );
        }
        final settings = _repo.getSettings();
        if (settings.lastOpenedAssignmentByGoal.containsKey(goalId)) {
          final nextMap = Map<String, String>.from(
            settings.lastOpenedAssignmentByGoal,
          )..remove(goalId);
          await _repo.saveSettings(
            settings.copyWith(
              lastOpenedAssignmentByGoal: Map<String, String>.unmodifiable(
                nextMap,
              ),
            ),
          );
        }
      });

      if (mounted) {
        _refreshState();
      }
      _syncAnalyticsUserProperties();
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.goalDeleted,
          parameters: {'source_type': target.sourceType.id},
        ),
      );
      return true;
    });
  }

  /// Resets progress for [goalId].
  ///
  /// When [clearSharedChapters] is false, resets only this goal's plant growth
  /// and streak while preserving shared canonical chapter progress.
  /// When [clearSharedChapters] is true, also clears this goal's chapters from
  /// shared progress and re-evaluates affected goals' stages.
  Future<void> resetGoalProgress(
    String goalId, {
    required bool clearSharedChapters,
  }) {
    return _enqueueWrite(() async {
      final target = _repo.getGoalById(goalId);
      if (target == null) return;
      final basePlan = await _loadBasePlanSafe();

      await _repo.runAtomic(() async {
        await _repo.resetGoalGrowthState(goalId);
        final settings = _repo.getSettings();
        final nextMap = Map<String, String>.from(
          settings.lastOpenedAssignmentByGoal,
        )..remove(goalId);
        await _repo.saveSettings(
          settings.copyWith(
            clearLastOpenedAssignment:
                goalId == ReadingGoal.defaultOneYearGoalId,
            lastOpenedAssignmentByGoal: Map<String, String>.unmodifiable(
              nextMap,
            ),
          ),
        );

        if (clearSharedChapters && basePlan != null) {
          final targetPlan = GoalPlanResolver.resolve(
            goal: target,
            basePlan: basePlan,
          );
          final chapterKeys = GoalPlanResolver.chapterKeysForPlan(targetPlan);
          final assignmentIds = targetPlan.allAssignments
              .map((a) => a.id)
              .toSet();
          await _repo.clearChaptersAndProgressForGoal(
            chapterKeys: chapterKeys,
            assignmentIds: assignmentIds,
          );

          // Re-sync stage counts for remaining goals that shared chapters.
          final remainingChapters = _repo.getReadChapterKeys();
          final remainingAssignments = _repo.getCompletedAssignmentIds();
          for (final g in _repo.getGoals()) {
            if (g.id == goalId) continue;
            final otherPlan = GoalPlanResolver.resolve(
              goal: g,
              basePlan: basePlan,
            );
            final syncedCount = GoalPlanResolver.completedAssignmentIdsForPlan(
              plan: otherPlan,
              readChapterKeys: remainingChapters,
              completedAssignmentIds: remainingAssignments,
            ).length;
            final otherGrowth = _repo.getGrowthState(goalId: g.id);
            if (syncedCount < otherGrowth.lifetimeSessions) {
              final nextStage = _engine.stageForSessions(
                syncedCount,
                totalGoalSessions: otherPlan.totalAssignments,
              );
              await _repo.saveGrowthState(
                otherGrowth.copyWith(
                  stageIndex: nextStage.index,
                  lifetimeSessions: syncedCount,
                ),
                goalId: g.id,
              );
            }
          }
        }
      });

      if (mounted) {
        _refreshState();
      }
      _syncAnalyticsUserProperties();
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.goalProgressReset,
          parameters: {
            'clear_shared_chapters': clearSharedChapters,
            'is_default': target.isDefault,
          },
        ),
      );
    });
  }

  Future<bool> toggleChapterRead(
    ReadingAssignment assignment, {
    required String book,
    required int chapter,
    ReadingActionSource source = ReadingActionSource.readingDetail,
  }) {
    return _enqueueWrite(() async {
      final selectedPlanId = _repo.getProfile().selectedPlanId;
      final isNowRead = await _repo.toggleChapterRead(
        planId: selectedPlanId,
        assignmentId: assignment.id,
        chapterKey: ReadingProgress.chapterKey(book, chapter),
        totalChapters: assignment.totalChapters,
      );
      if (!mounted) return isNowRead;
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
    });
  }

  Future<bool> toggleBookmark(ReadingAssignment assignment) {
    return _enqueueWrite(() async {
      final bookmarked = await _repo.toggleBookmark(
        assignmentId: assignment.id,
        label: assignment.displayTitle,
      );
      if (!mounted) return bookmarked;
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
    });
  }

  Future<void> saveReflection(
    String assignmentId,
    String content, {
    String inputMethod = 'typed',
  }) {
    return _enqueueWrite(() async {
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
            'length_bucket': AnalyticsSanitizer.reflectionLengthBucket(
              trimmedLen,
            ),
            'input_method': inputMethod,
          },
        ),
      );
    });
  }

  Future<void> updateThemeMode(String themeMode, {String source = 'settings'}) {
    return _enqueueWrite(() async {
      final currentSettings = _repo.getSettings();
      await _repo.saveSettings(currentSettings.copyWith(themeMode: themeMode));
      if (!mounted) return;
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
    });
  }

  Future<void> updateReadingFontSize(double fontSize) {
    return _enqueueWrite(() async {
      final clamped = fontSize.clamp(14.0, 26.0);
      final currentSettings = _repo.getSettings();
      await _repo.saveSettings(
        currentSettings.copyWith(readingFontSize: clamped),
      );
      if (!mounted) return;
      _refreshState();
    });
  }

  Future<void> updatePreferEmbeddedReader(bool preferEmbedded) {
    return _enqueueWrite(() async {
      final currentSettings = _repo.getSettings();
      await _repo.saveSettings(
        currentSettings.copyWith(preferEmbeddedReader: preferEmbedded),
      );
      if (!mounted) return;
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
    });
  }

  Future<void> updateBibleLanguage(WolLanguage language) {
    return _enqueueWrite(() async {
      final currentSettings = _repo.getSettings();
      final effectiveLanguage =
          currentSettings.bibleVersion.supportsMultipleLanguages
          ? language
          : WolLanguage.english;
      final recentCodes = UserSettings.recordPreviousLanguage(
        existing: currentSettings.recentBibleLanguageCodes,
        previousCode: currentSettings.bibleLanguageCode,
        nextCode: effectiveLanguage.mepsSymbol,
      );
      await _repo.saveSettings(
        currentSettings.copyWith(
          bibleLanguageCode: effectiveLanguage.mepsSymbol,
          bibleLanguageName: effectiveLanguage.name,
          bibleLanguageLocale: effectiveLanguage.locale,
          bibleLanguageRsconf: effectiveLanguage.rsconf,
          bibleLanguageLib: effectiveLanguage.lib,
          recentBibleLanguageCodes: recentCodes,
        ),
      );
      if (!mounted) return;
      _refreshState();
      unawaited(
        _analytics.setUserProperty(
          name: AnalyticsUserProperties.bibleLanguage,
          value: effectiveLanguage.mepsSymbol,
        ),
      );
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.bibleLanguageChanged,
          parameters: {
            'language_code': effectiveLanguage.mepsSymbol,
            'locale': effectiveLanguage.locale,
          },
        ),
      );
    });
  }

  /// Updates the preferred [BibleVersion]. When switching to an English-only
  /// translation, resets the Bible language to English automatically.
  /// Returns `true` if the Bible language was reset to English.
  Future<bool> updateBibleVersion(BibleVersion version) {
    return _enqueueWrite(() async {
      final currentSettings = _repo.getSettings();
      final shouldResetLanguage =
          !version.supportsMultipleLanguages &&
          !currentSettings.bibleLanguage.isEnglish;
      final updatedSettings = shouldResetLanguage
          ? currentSettings.copyWith(
              bibleVersionId: version.id,
              bibleLanguageCode: WolLanguage.english.mepsSymbol,
              bibleLanguageName: WolLanguage.english.name,
              bibleLanguageLocale: WolLanguage.english.locale,
              bibleLanguageRsconf: WolLanguage.english.rsconf,
              bibleLanguageLib: WolLanguage.english.lib,
              recentBibleLanguageCodes: UserSettings.recordPreviousLanguage(
                existing: currentSettings.recentBibleLanguageCodes,
                previousCode: currentSettings.bibleLanguageCode,
                nextCode: WolLanguage.english.mepsSymbol,
              ),
            )
          : currentSettings.copyWith(bibleVersionId: version.id);
      await _repo.saveSettings(updatedSettings);
      if (!mounted) return shouldResetLanguage;
      _refreshState();
      unawaited(
        _analytics.setUserProperty(
          name: AnalyticsUserProperties.bibleVersion,
          value: version.id,
        ),
      );
      if (shouldResetLanguage) {
        unawaited(
          _analytics.setUserProperty(
            name: AnalyticsUserProperties.bibleLanguage,
            value: WolLanguage.english.mepsSymbol,
          ),
        );
      }
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.bibleVersionChanged,
          parameters: {
            'bible_version': version.id,
            'language_reset_to_english': shouldResetLanguage,
          },
        ),
      );
      return shouldResetLanguage;
    });
  }

  Future<void> updateAnalyticsEnabled(
    bool enabled, {
    String source = 'settings',
  }) {
    return _enqueueWrite(() async {
      if (!enabled) {
        await _analytics.logEvent(
          AnalyticsEventNames.analyticsPreferenceChanged,
          parameters: {'enabled': false, 'source': source},
        );
        await _analytics.setEnabled(false);
        await _analytics.resetAnalyticsData();
      }

      final currentSettings = _repo.getSettings();
      await _repo.saveSettings(
        currentSettings.copyWith(analyticsEnabled: enabled),
      );
      if (!mounted) return;
      _refreshState();

      if (enabled) {
        await _analytics.setEnabled(true);
        if (!mounted) return;
        unawaited(
          _analytics.logEvent(
            AnalyticsEventNames.analyticsPreferenceChanged,
            parameters: {'enabled': true, 'source': source},
          ),
        );
        _syncAnalyticsUserProperties();
      }
    });
  }

  Future<bool> updateReminderSettings({
    required bool enabled,
    required int hour,
    required int minute,
    bool? snoozeEnabled,
    int? snoozeMinutes,
    String changedField = 'toggle',
  }) {
    return _enqueueWrite(() async {
      final initialSettings = _repo.getSettings();
      final nextSnoozeEnabled =
          snoozeEnabled ?? initialSettings.reminderSnoozeEnabled;
      final nextSnoozeMinutes =
          (snoozeMinutes ?? initialSettings.reminderSnoozeMinutes).clamp(
            ReminderService.minSnoozeMinutes,
            ReminderService.maxSnoozeMinutes,
          );
      final timeOrToggleChanged =
          enabled != initialSettings.remindersEnabled ||
          hour != initialSettings.reminderHour ||
          minute != initialSettings.reminderMinute ||
          nextSnoozeEnabled != initialSettings.reminderSnoozeEnabled ||
          nextSnoozeMinutes != initialSettings.reminderSnoozeMinutes;

      // If the user explicitly updates reminder settings, clear any prior
      // dismissal for today unless they already completed today's reading.
      final now = DateTime.now();
      final clearDismissed = enabled && timeOrToggleChanged;
      final skipToday =
          _hasCompletedReadingOnDate(
            _repo.getGrowthState(),
            _repo.getReadingHistory(),
            now,
          ) ||
          (!clearDismissed &&
              _isReminderDismissedForDate(initialSettings, now));

      var active = false;
      if (enabled) {
        final granted = await _reminders.requestPermission();
        if (!mounted) return false;
        if (granted) {
          active = await _reminders.scheduleDailyReminder(
            hour: hour,
            minute: minute,
            snoozeEnabled: nextSnoozeEnabled,
            snoozeMinutes: nextSnoozeMinutes,
            skipToday: skipToday,
          );
          if (!mounted) return false;
        }
      } else {
        await _reminders.cancelDailyReminder();
        active = false;
      }

      final freshSettings = _repo.getSettings();
      await _repo.saveSettings(
        freshSettings.copyWith(
          remindersEnabled: active,
          reminderHour: hour,
          reminderMinute: minute,
          reminderSnoozeEnabled: nextSnoozeEnabled,
          reminderSnoozeMinutes: nextSnoozeMinutes,
          clearDismissedReminderDateKey: clearDismissed || !active,
          clearReminderSnoozedUntil: clearDismissed || !active,
        ),
      );
      if (!mounted) return active;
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
    });
  }

  /// Dismisses today's reminder and cancels all pending snooze follow-ups for
  /// today while keeping tomorrow's scheduled reminder active.
  Future<void> dismissReminderForToday({
    DateTime? now,
    ReminderActionSource source = ReminderActionSource.inAppBanner,
  }) {
    return _enqueueWrite(() async {
      final effectiveNow = now ?? DateTime.now();
      final dateKey = MustardSeedGrowthEngine.toLocalDateKey(effectiveNow);
      final currentSettings = _repo.getSettings();
      final updatedSettings = currentSettings.copyWith(
        dismissedReminderDateKey: dateKey,
        clearReminderSnoozedUntil: true,
      );
      await _repo.saveSettings(updatedSettings);
      if (mounted) {
        _refreshState();
      }
      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.reminderDismissedToday,
          parameters: {'source': source.value},
        ),
      );

      try {
        if (updatedSettings.remindersEnabled) {
          await _reminders.scheduleDailyReminder(
            hour: updatedSettings.reminderHour,
            minute: updatedSettings.reminderMinute,
            snoozeEnabled: updatedSettings.reminderSnoozeEnabled,
            snoozeMinutes: updatedSettings.reminderSnoozeMinutes,
            skipToday: true,
          );
        } else {
          await _reminders.cancelSnoozeReminders();
        }
      } catch (error, stackTrace) {
        _logWarn('Failed to dismiss reminder for today', error, stackTrace);
      }
    });
  }

  /// Snoozes the active reminder by [snoozeMinutes] (defaults to user's setting)
  /// and hides the active reminder banner until the snooze window elapses.
  Future<bool> snoozeReminderNow({
    int? snoozeMinutes,
    DateTime? now,
    ReminderActionSource source = ReminderActionSource.inAppBanner,
  }) {
    return _enqueueWrite(() async {
      final currentSettings = _repo.getSettings();
      if (!currentSettings.remindersEnabled) return false;
      final minutes = (snoozeMinutes ?? currentSettings.reminderSnoozeMinutes)
          .clamp(
            ReminderService.minSnoozeMinutes,
            ReminderService.maxSnoozeMinutes,
          );
      try {
        final scheduled = await _reminders.snoozeReminder(
          snoozeMinutes: minutes,
          reminderHour: currentSettings.reminderHour,
          reminderMinute: currentSettings.reminderMinute,
          snoozeEnabled: currentSettings.reminderSnoozeEnabled,
        );
        if (!scheduled) return false;
        final effectiveNow = (now ?? DateTime.now()).toUtc();
        final freshSettings = _repo.getSettings();
        await _repo.saveSettings(
          freshSettings.copyWith(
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
    });
  }

  /// Synchronizes the OS notification schedule with any pending background
  /// notification actions and today's completion/dismissal state.
  Future<void> syncDailyReminders({DateTime? now}) {
    return _enqueueWrite(() => _syncDailyRemindersImpl(now: now));
  }

  Future<void> _syncDailyRemindersImpl({DateTime? now}) async {
    final effectiveNow = now ?? DateTime.now();
    PendingBackgroundReminderAction? pendingAction;
    try {
      pendingAction = await _reminders.consumeBackgroundAction();
    } catch (error, stackTrace) {
      _logWarn(
        'Failed to consume background reminder action',
        error,
        stackTrace,
      );
    }

    var settings = _repo.getSettings();
    if (pendingAction != null) {
      final dismissedKey = pendingAction.dismissedDateKey;
      final snoozedUntil = pendingAction.snoozedUntil;
      final hasValidDismiss =
          dismissedKey != null &&
          MustardSeedGrowthEngine.isValidDateKey(dismissedKey);
      if (hasValidDismiss) {
        settings = settings.copyWith(
          dismissedReminderDateKey: dismissedKey,
          clearReminderSnoozedUntil: true,
        );
        await _repo.saveSettings(settings);
        if (mounted) {
          _refreshState();
        }
      } else if (snoozedUntil != null) {
        settings = settings.copyWith(
          reminderSnoozedUntil: snoozedUntil.toUtc(),
        );
        await _repo.saveSettings(settings);
        if (mounted) {
          _refreshState();
        }
      }
    }

    if (!settings.remindersEnabled) return;

    final skipToday =
        _hasCompletedReadingOnDate(
          _repo.getGrowthState(),
          _repo.getReadingHistory(),
          effectiveNow,
        ) ||
        _isReminderDismissedForDate(settings, effectiveNow);

    // Do not overwrite an active manual snooze schedule unless today's reminder
    // is now skipped (completed or dismissed).
    final snoozedUntil = settings.reminderSnoozedUntil;
    if (!skipToday &&
        snoozedUntil != null &&
        effectiveNow.toUtc().isBefore(snoozedUntil.toUtc())) {
      return;
    }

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
  }) {
    return _enqueueWrite(() async {
      final effectiveNow = now ?? DateTime.now();
      final profile = _repo.getProfile();
      final eligible = _reviewPolicy.shouldPrompt(
        newlyCompleted: feedback.newlyCompleted,
        wasRestored: feedback.wasRestored,
        profile: profile,
        growthState: _repo.getGrowthState(goalId: profile.activeGoalId),
        settings: _repo.getSettings(),
        now: effectiveNow,
      );
      if (!eligible) return false;

      try {
        final available = await _reviewService.isAvailable();
        if (!available || !mounted) return false;

        final requested = await _reviewService.requestReview();
        if (!requested || !mounted) return false;

        final freshSettings = _repo.getSettings();
        final nextPromptCount = freshSettings.reviewPromptCount + 1;
        await _repo.saveSettings(
          freshSettings.copyWith(
            reviewPromptCount: nextPromptCount,
            lastReviewPromptAt: effectiveNow.toUtc(),
          ),
        );
        if (!mounted) return true;
        _refreshState();
        final growthState = _repo.getGrowthState(
          goalId: _repo.getProfile().activeGoalId,
        );
        unawaited(
          _analytics.logEvent(
            AnalyticsEventNames.inAppReviewPrompted,
            parameters: {
              'prompt_count': nextPromptCount,
              'lifetime_sessions': growthState.lifetimeSessions,
              'current_streak': growthState.currentStreak,
            },
          ),
        );
        return true;
      } catch (error, stackTrace) {
        _logWarn('Failed to trigger in-app review prompt', error, stackTrace);
        return false;
      }
    });
  }

  /// Opens the platform store listing from Settings and suppresses future
  /// automatic review prompts on this device.
  Future<bool> openStoreReviewListing({
    String? iosAppStoreId,
    String source = 'settings',
  }) {
    return _enqueueWrite(() async {
      final currentSettings = _repo.getSettings();
      if (!currentSettings.hasTappedStoreReview) {
        await _repo.saveSettings(
          currentSettings.copyWith(hasTappedStoreReview: true),
        );
        if (mounted) {
          _refreshState();
        }
      }

      var opened = false;
      try {
        final effectiveAppStoreId = iosAppStoreId != null
            ? StoreConfig.validateIosAppStoreId(iosAppStoreId)
            : StoreConfig.validatedIosAppStoreId;
        opened = await _reviewService.openStoreListing(
          appStoreId: effectiveAppStoreId,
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
    });
  }

  Future<void> resetReadingPlan() {
    return _enqueueWrite(() async {
      final completedBeforeReset = _repo.getCompletedAssignmentIds().length;
      final lifetimeSessions = _repo.getGrowthState().lifetimeSessions;
      await _repo.resetReadingPlanProgress();
      if (!mounted) return;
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
    });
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
    final trimmedName = pickResult.fileName?.trim();
    return ValidatedBackupSelection.picked(
      fileName: (trimmedName != null && trimmedName.isNotEmpty)
          ? trimmedName
          : null,
      payload: payload,
    );
  }

  /// Parses, validates, and restores all local user data from [json],
  /// then refreshes app state and re-syncs daily reminder notifications.
  Future<RestoreBackupResult> restoreUserDataFromJson(String json) async {
    final payload = _repo.parseBackupJson(json);
    return restoreBackupPayload(payload);
  }

  /// Populates local storage with realistic sample goals, reading progress,
  /// streaks, milestones, bookmarks, and reflections.
  ///
  /// Only permitted outside production release builds (`!kReleaseMode`).
  Future<RestoreBackupResult> loadSampleData({DateTime? now}) async {
    if (kReleaseMode) {
      throw StateError('Sample data cannot be loaded in release builds.');
    }
    final basePlan = await _planRepo.loadPlan();
    final payload = SampleDataBuilder.build(
      basePlan: basePlan,
      currentSettings: _repo.getSettings(),
      now: now,
      growthEngine: _engine,
    );
    return restoreBackupPayload(payload, ensureOnboardingCompleted: true);
  }

  /// Replaces all local Hive user data from a validated [payload],
  /// then refreshes app state and re-syncs daily reminder notifications.
  Future<RestoreBackupResult> restoreBackupPayload(
    BackupPayload payload, {
    bool ensureOnboardingCompleted = false,
  }) {
    return _enqueueWrite(() async {
      await _repo.restoreAllUserData(payload);
      if (ensureOnboardingCompleted) {
        final restoredProfile = _repo.getProfile();
        if (!restoredProfile.onboardingCompleted) {
          await _repo.saveProfile(
            restoredProfile.copyWith(onboardingCompleted: true),
          );
        }
      }
      if (mounted) {
        _refreshState();
      }
      try {
        await _reminders.consumeBackgroundAction();
      } catch (_) {
        // Ignore stale background action errors during restore.
      }
      final restoredAnalyticsEnabled = _repo.getSettings().analyticsEnabled;
      await _analytics.setEnabled(restoredAnalyticsEnabled);
      if (!restoredAnalyticsEnabled) {
        await _analytics.resetAnalyticsData();
      }
      final result = await _syncRemindersAfterRestore();
      if (restoredAnalyticsEnabled) {
        _syncAnalyticsUserProperties();
      }
      if (result.remindersPermissionDenied) {
        unawaited(
          _analytics.logEvent(
            AnalyticsEventNames.notificationPermissionDenied,
            parameters: {'source': 'backup_restore'},
          ),
        );
      }
      return result;
    });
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
        final now = DateTime.now();
        final skipToday =
            _hasCompletedReadingOnDate(
              _repo.getGrowthState(goalId: _repo.getProfile().activeGoalId),
              _repo.getReadingHistory(),
              now,
            ) ||
            _isReminderDismissedForDate(restoredSettings, now);
        active = await _reminders.scheduleDailyReminder(
          hour: restoredSettings.reminderHour,
          minute: restoredSettings.reminderMinute,
          snoozeEnabled: restoredSettings.reminderSnoozeEnabled,
          snoozeMinutes: restoredSettings.reminderSnoozeMinutes,
          skipToday: skipToday,
        );
      }
    } catch (error, stackTrace) {
      _logWarn('Failed to schedule reminders after restore', error, stackTrace);
      active = false;
    }

    if (!active) {
      final latestSettings = _repo.getSettings();
      await _repo.saveSettings(
        latestSettings.copyWith(remindersEnabled: false),
      );
      if (mounted) {
        _refreshState();
      }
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
        readingPlanRepository: ref.watch(readingPlanRepositoryProvider),
        backupFileService: ref.watch(backupFileServiceProvider),
        inAppReviewService: ref.watch(inAppReviewServiceProvider),
        inAppReviewPolicy: ref.watch(inAppReviewPolicyProvider),
        analyticsService: ref.watch(analyticsServiceProvider),
      );
    });

/// Resolves the ordered [ReadingPlan] for any [ReadingGoal] ID.
final resolvedPlanForGoalProvider =
    Provider.family<AsyncValue<ReadingPlan>, String>((ref, goalId) {
      final basePlanAsync = ref.watch(readingPlanProvider);
      final goal = ref.watch(
        mustardSeedProvider.select((s) => s.goalById(goalId) ?? s.activeGoal),
      );
      return basePlanAsync.whenData(
        (basePlan) => GoalPlanResolver.resolve(goal: goal, basePlan: basePlan),
      );
    });

/// Convenience provider for the currently active goal's resolved [ReadingPlan].
final activeGoalPlanProvider = Provider<AsyncValue<ReadingPlan>>((ref) {
  final activeGoalId = ref.watch(
    mustardSeedProvider.select((s) => s.activeGoal.id),
  );
  return ref.watch(resolvedPlanForGoalProvider(activeGoalId));
});
