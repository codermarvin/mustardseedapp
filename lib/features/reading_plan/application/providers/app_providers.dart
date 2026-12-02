import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/hive_models.dart';
import '../../../../core/database/hive_user_data_repository.dart';
import '../../../bible/domain/bible_resource_service.dart';
import '../../../garden/domain/growth_engine.dart';
import '../../../notifications/data/reminder_service.dart';
import '../../data/repositories/json_reading_plan_repository.dart';
import '../../domain/entities/reading_assignment.dart';
import '../../domain/entities/reading_plan.dart';
import '../../domain/repositories/reading_plan_repository.dart';

final readingPlanRepositoryProvider = Provider<ReadingPlanRepository>(
  (ref) => JsonReadingPlanRepository(),
);

final readingPlanProvider = FutureProvider<ReadingPlan>((ref) async {
  return ref.watch(readingPlanRepositoryProvider).loadPlan();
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

final reminderServiceProvider = Provider<ReminderService>(
  (ref) => ReminderService(),
);

/// Immutable snapshot of all local user state synced with Hive.
class MustardSeedAppState {
  const MustardSeedAppState({
    required this.profile,
    required this.settings,
    required this.growthState,
    required this.completedAssignmentIds,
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
  final List<GrowthMilestone> milestones;
  final List<ReadingHistory> readingHistory;
  final List<StreakRecord> streakRecords;
  final List<Bookmark> bookmarks;
  final List<Reflection> reflections;

  GrowthStage get growthStage => GrowthStage.fromIndex(growthState.stageIndex);
  PlantCondition get plantCondition =>
      PlantCondition.fromIndex(growthState.conditionIndex);

  bool isCompleted(String assignmentId) =>
      completedAssignmentIds.contains(assignmentId);

  bool isBookmarked(String assignmentId) =>
      bookmarks.any((b) => b.assignmentId == assignmentId);

  Reflection? reflectionFor(String assignmentId) {
    for (final r in reflections) {
      if (r.assignmentId == assignmentId) return r;
    }
    return null;
  }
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

class MustardSeedController extends StateNotifier<MustardSeedAppState> {
  MustardSeedController({
    required HiveUserDataRepository repository,
    required MustardSeedGrowthEngine growthEngine,
    required ReminderService reminderService,
  }) : _repo = repository,
       _engine = growthEngine,
       _reminders = reminderService,
       super(_loadInitialState(repository, growthEngine));

  final HiveUserDataRepository _repo;
  final MustardSeedGrowthEngine _engine;
  final ReminderService _reminders;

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

  Future<void> completeOnboarding({
    required String selectedPlanId,
    required bool enableReminders,
    required int reminderHour,
    required int reminderMinute,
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
        await _reminders.scheduleDailyReminder(
          hour: reminderHour,
          minute: reminderMinute,
        );
        remindersActive = true;
      }
    }

    final updatedSettings = state.settings.copyWith(
      remindersEnabled: remindersActive,
      reminderHour: reminderHour,
      reminderMinute: reminderMinute,
    );
    await _repo.saveSettings(updatedSettings);
    _refreshState();
  }

  /// Marks [assignment] completed, updates Hive, recalculates streaks & growth,
  /// and prevents duplicate completion rewards.
  Future<CompletionFeedback> completeAssignment(
    ReadingAssignment assignment, {
    DateTime? completedAt,
  }) async {
    final now = completedAt ?? DateTime.now();
    final dateKey = MustardSeedGrowthEngine.toLocalDateKey(now);

    final recorded = await _repo.markAssignmentCompleted(
      planId: state.profile.selectedPlanId,
      assignmentId: assignment.id,
      chaptersCount: assignment.totalChapters,
      completedAt: now,
      localDateKey: dateKey,
    );

    if (!recorded) {
      return const CompletionFeedback(newlyCompleted: false);
    }

    final growthResult = _engine.recordCompletedSession(
      currentState: _repo.getGrowthState(),
      chaptersRead: assignment.totalChapters,
      completedAt: now,
    );

    await _repo.saveGrowthState(growthResult.updatedState);

    for (final milestone in growthResult.newlyUnlockedMilestones) {
      await _repo.saveMilestone(milestone);
    }

    // Persist streak record snapshot for history view.
    await _repo.saveStreakRecord(
      StreakRecord(
        id: 'streak_${growthResult.updatedState.lastCompletedDateKey}',
        startDateKey: dateKey,
        endDateKey: dateKey,
        lengthDays: growthResult.updatedState.currentStreak,
      ),
    );

    _refreshState();
    return CompletionFeedback(
      newlyCompleted: true,
      wasRestored: growthResult.wasRestored,
      stageUpgraded: growthResult.stageUpgraded,
      newStage: GrowthStage.fromIndex(growthResult.updatedState.stageIndex),
      unlockedMilestones: growthResult.newlyUnlockedMilestones,
    );
  }

  Future<void> setLastOpenedAssignment(String assignmentId) async {
    if (state.settings.lastOpenedAssignmentId == assignmentId) return;
    await _repo.saveSettings(
      state.settings.copyWith(lastOpenedAssignmentId: assignmentId),
    );
    _refreshState();
  }

  Future<bool> toggleBookmark(ReadingAssignment assignment) async {
    final bookmarked = await _repo.toggleBookmark(
      assignmentId: assignment.id,
      label: assignment.displayTitle,
    );
    _refreshState();
    return bookmarked;
  }

  Future<void> saveReflection(String assignmentId, String content) async {
    await _repo.saveReflection(assignmentId: assignmentId, content: content);
    _refreshState();
  }

  Future<void> updateThemeMode(String themeMode) async {
    await _repo.saveSettings(state.settings.copyWith(themeMode: themeMode));
    _refreshState();
  }

  Future<void> updateReadingFontSize(double fontSize) async {
    final clamped = fontSize.clamp(14.0, 28.0);
    await _repo.saveSettings(state.settings.copyWith(readingFontSize: clamped));
    _refreshState();
  }

  Future<void> updatePreferEmbeddedReader(bool preferEmbedded) async {
    await _repo.saveSettings(
      state.settings.copyWith(preferEmbeddedReader: preferEmbedded),
    );
    _refreshState();
  }

  Future<bool> updateReminderSettings({
    required bool enabled,
    required int hour,
    required int minute,
  }) async {
    var active = false;
    if (enabled) {
      final granted = await _reminders.requestPermission();
      if (granted) {
        await _reminders.scheduleDailyReminder(hour: hour, minute: minute);
        active = true;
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
      ),
    );
    _refreshState();
    return active;
  }

  Future<void> resetReadingPlan() async {
    await _repo.resetReadingPlanProgress();
    _refreshState();
  }

  String exportUserDataJson() => _repo.exportAllUserDataJson();
}

final mustardSeedProvider =
    StateNotifierProvider<MustardSeedController, MustardSeedAppState>((ref) {
      return MustardSeedController(
        repository: ref.watch(userDataRepositoryProvider),
        growthEngine: ref.watch(growthEngineProvider),
        reminderService: ref.watch(reminderServiceProvider),
      );
    });
