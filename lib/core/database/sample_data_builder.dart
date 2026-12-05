import '../../features/garden/domain/growth_engine.dart';
import '../../features/garden/domain/plant_species.dart';
import '../../features/goals/domain/entities/reading_goal.dart';
import '../../features/goals/domain/goal_plan_resolver.dart';
import '../../features/reading_plan/domain/entities/reading_assignment.dart';
import '../../features/reading_plan/domain/entities/reading_plan.dart';
import 'hive_models.dart';
import 'migrations.dart';

/// Builds a rich, internally consistent [BackupPayload] populated with sample
/// reading goals, progress, streaks, milestones, bookmarks, and reflections.
///
/// Intended strictly for non-production development, QA, and demo flows.
abstract final class SampleDataBuilder {
  static const String gospelsGoalId = 'goal_sample_gospels';
  static const String psalmsGoalId = 'goal_sample_psalms_proverbs';
  static const String _gospelsSectionId = 'accounts_of_jesus';
  static const int _targetDefaultSessions = 35;
  static const int _targetGospelsSessions = 10;
  static const int _targetPsalmsChapters = 12;
  static const int _psalmsChaptersPerDay = 3;

  static BackupPayload build({
    required ReadingPlan basePlan,
    required UserSettings currentSettings,
    DateTime? now,
    MustardSeedGrowthEngine growthEngine = const MustardSeedGrowthEngine(),
  }) {
    final referenceNow = (now ?? DateTime.now()).toLocal();
    final today = DateTime(
      referenceNow.year,
      referenceNow.month,
      referenceNow.day,
      8,
      15,
    );
    final profileCreatedAt = today.subtract(const Duration(days: 45));

    final defaultGoal = ReadingGoal.defaultOneYear(createdAt: profileCreatedAt);
    final goals = <ReadingGoal>[defaultGoal];

    final hasGospelsSection = basePlan.sections.any(
      (section) => section.id == _gospelsSectionId,
    );
    ReadingGoal? gospelsGoal;
    if (hasGospelsSection) {
      gospelsGoal = ReadingGoal(
        id: gospelsGoalId,
        title: "Jesus' Life & Ministry",
        sourceType: GoalSourceType.planSections,
        orderedItemIds: const [_gospelsSectionId],
        plantSpeciesId: PlantSpecies.defaultSpecies.id,
        colorId: 'olive_gold',
        createdAt: today.subtract(const Duration(days: 20)),
        sortOrder: 1,
      );
      goals.add(gospelsGoal);
    }

    final psalmsGoal = ReadingGoal(
      id: psalmsGoalId,
      title: 'Psalms & Proverbs',
      sourceType: GoalSourceType.bibleBooks,
      orderedItemIds: const ['Psalms', 'Proverbs'],
      chaptersPerDay: _psalmsChaptersPerDay,
      plantSpeciesId: PlantSpecies.defaultSpecies.id,
      colorId: 'dusk_indigo',
      createdAt: today.subtract(const Duration(days: 10)),
      sortOrder: goals.length,
    );
    goals.add(psalmsGoal);

    final readingProgressById = <String, ReadingProgress>{};
    final chapterProgress = <String, int>{};
    final historySessionsByDate = <String, List<String>>{};
    final historyChaptersByDate = <String, int>{};

    void recordHistory(
      DateTime completedAt,
      String assignmentId,
      int chapters,
    ) {
      final dateKey = MustardSeedGrowthEngine.toLocalDateKey(completedAt);
      final sessions = historySessionsByDate.putIfAbsent(
        dateKey,
        () => <String>[],
      );
      if (!sessions.contains(assignmentId)) {
        sessions.add(assignmentId);
      }
      historyChaptersByDate[dateKey] =
          (historyChaptersByDate[dateKey] ?? 0) + chapters;
    }

    // 1. Default One-Year goal progress: up to 35 assignments ending yesterday
    //    so currentStreak is active, plant is nourished, and today is ready.
    final allAssignments = basePlan.allAssignments;
    final defaultCompletedCount = allAssignments.length < _targetDefaultSessions
        ? allAssignments.length
        : _targetDefaultSessions;
    final defaultCompleted = allAssignments.sublist(0, defaultCompletedCount);

    var defaultTotalChapters = 0;
    final defaultDayOffsets = _buildDayOffsets(defaultCompletedCount);
    for (var i = 0; i < defaultCompleted.length; i++) {
      final assignment = defaultCompleted[i];
      final completedAt = today.subtract(Duration(days: defaultDayOffsets[i]));
      final chapterKeys = _chapterKeysFor(assignment);
      defaultTotalChapters += assignment.totalChapters;

      readingProgressById[assignment.id] = ReadingProgress(
        planId: basePlan.planId,
        assignmentId: assignment.id,
        completed: true,
        completedAt: completedAt,
        chaptersCount: assignment.totalChapters,
        readChapters: chapterKeys,
      );
      for (final key in chapterKeys) {
        chapterProgress.putIfAbsent(
          key,
          () => completedAt.millisecondsSinceEpoch,
        );
      }
      recordHistory(completedAt, assignment.id, assignment.totalChapters);
    }

    final defaultLastCompletedAt = defaultCompleted.isEmpty
        ? null
        : today.subtract(Duration(days: defaultDayOffsets.last));
    final defaultLastDateKey = defaultLastCompletedAt == null
        ? null
        : MustardSeedGrowthEngine.toLocalDateKey(defaultLastCompletedAt);

    final defaultCurrentStreak = _trailingConsecutiveDays(defaultDayOffsets);
    final defaultLongestStreak = _longestConsecutiveDays(defaultDayOffsets);

    final milestones = <GrowthMilestone>[];
    final unlockedMilestoneIds = <String>[];
    for (final def in growthEngine.milestones) {
      if (defaultCompletedCount >= def.requiredSessions) {
        final achievedIndex = (def.requiredSessions - 1).clamp(
          0,
          defaultDayOffsets.length - 1,
        );
        final achievedAt = today.subtract(
          Duration(days: defaultDayOffsets[achievedIndex]),
        );
        milestones.add(
          GrowthMilestone(
            id: def.id,
            title: def.title,
            description: def.description,
            requiredSessions: def.requiredSessions,
            achievedAt: achievedAt,
          ),
        );
        unlockedMilestoneIds.add(def.id);
      }
    }

    final defaultStage = growthEngine.stageForSessions(defaultCompletedCount);
    final defaultGrowthState = UserGrowthState(
      stageIndex: defaultStage.index,
      conditionIndex: PlantCondition.healthy.index,
      currentStreak: defaultCurrentStreak,
      longestStreak: defaultLongestStreak,
      lifetimeSessions: defaultCompletedCount,
      lifetimeChapters: defaultTotalChapters,
      lastCompletedDateKey: defaultLastDateKey,
      lastCompletedAt: defaultLastCompletedAt,
      unlockedMilestoneIds: unlockedMilestoneIds,
    );

    final growthStatesByGoal = <String, UserGrowthState>{
      defaultGoal.id: defaultGrowthState,
    };

    // 2. Gospels custom goal progress (planSections).
    String? gospelsNextAssignmentId;
    if (gospelsGoal != null) {
      final gospelsPlan = GoalPlanResolver.resolve(
        goal: gospelsGoal,
        basePlan: basePlan,
      );
      final gospelsAssignments = gospelsPlan.allAssignments;
      final gospelsCompletedCount =
          gospelsAssignments.length < _targetGospelsSessions
          ? gospelsAssignments.length
          : _targetGospelsSessions;
      final gospelsCompleted = gospelsAssignments.sublist(
        0,
        gospelsCompletedCount,
      );

      var gospelsChapters = 0;
      DateTime? gospelsLastAt;
      for (var i = 0; i < gospelsCompleted.length; i++) {
        final assignment = gospelsCompleted[i];
        final daysAgo = gospelsCompletedCount - i; // ends 1 day ago
        final completedAt = today
            .subtract(Duration(days: daysAgo))
            .add(const Duration(hours: 11));
        gospelsLastAt = completedAt;
        final chapterKeys = _chapterKeysFor(assignment);
        gospelsChapters += assignment.totalChapters;

        readingProgressById.putIfAbsent(
          assignment.id,
          () => ReadingProgress(
            planId: basePlan.planId,
            assignmentId: assignment.id,
            completed: true,
            completedAt: completedAt,
            chaptersCount: assignment.totalChapters,
            readChapters: chapterKeys,
          ),
        );
        for (final key in chapterKeys) {
          chapterProgress.putIfAbsent(
            key,
            () => completedAt.millisecondsSinceEpoch,
          );
        }
        recordHistory(completedAt, assignment.id, assignment.totalChapters);
      }

      final gospelsStage = growthEngine.stageForSessions(
        gospelsCompletedCount,
        totalGoalSessions: gospelsAssignments.length,
      );
      final gospelsStreak = gospelsCompletedCount > 5
          ? 5
          : gospelsCompletedCount;
      growthStatesByGoal[gospelsGoal.id] = UserGrowthState(
        stageIndex: gospelsStage.index,
        conditionIndex: PlantCondition.healthy.index,
        currentStreak: gospelsStreak,
        longestStreak: gospelsCompletedCount,
        lifetimeSessions: gospelsCompletedCount,
        lifetimeChapters: gospelsChapters,
        lastCompletedDateKey: gospelsLastAt == null
            ? null
            : MustardSeedGrowthEngine.toLocalDateKey(gospelsLastAt),
        lastCompletedAt: gospelsLastAt,
      );

      if (gospelsCompletedCount < gospelsAssignments.length) {
        gospelsNextAssignmentId = gospelsAssignments[gospelsCompletedCount].id;
      }
    }

    // 3. Psalms & Proverbs custom goal progress (bibleBooks), last read 2 days
    //    ago so it showcases the "Slightly Thirsty" plant condition.
    final psalmsPlan = GoalPlanResolver.resolve(
      goal: psalmsGoal,
      basePlan: basePlan,
    );
    final psalmsSessionsCount = _targetPsalmsChapters ~/ _psalmsChaptersPerDay;
    final psalmsLastAt = today.subtract(const Duration(days: 2));
    for (var ch = 1; ch <= _targetPsalmsChapters; ch++) {
      final sessionIndex = (ch - 1) ~/ _psalmsChaptersPerDay;
      final daysAgo = 2 + (psalmsSessionsCount - 1 - sessionIndex);
      final completedAt = today.subtract(Duration(days: daysAgo));
      chapterProgress.putIfAbsent(
        ReadingProgress.chapterKey('Psalms', ch),
        () => completedAt.millisecondsSinceEpoch,
      );
    }
    final psalmsStage = growthEngine.stageForSessions(
      psalmsSessionsCount,
      totalGoalSessions: psalmsPlan.allAssignments.length,
    );
    growthStatesByGoal[psalmsGoal.id] = UserGrowthState(
      stageIndex: psalmsStage.index,
      conditionIndex: PlantCondition.thirsty.index,
      currentStreak: 0,
      longestStreak: psalmsSessionsCount,
      lifetimeSessions: psalmsSessionsCount,
      lifetimeChapters: _targetPsalmsChapters,
      lastCompletedDateKey: MustardSeedGrowthEngine.toLocalDateKey(
        psalmsLastAt,
      ),
      lastCompletedAt: psalmsLastAt,
    );

    final readingHistory =
        historySessionsByDate.entries
            .map(
              (entry) => ReadingHistory(
                localDateKey: entry.key,
                sessionIds: entry.value,
                totalChapters: historyChaptersByDate[entry.key] ?? 0,
              ),
            )
            .toList()
          ..sort((a, b) => a.localDateKey.compareTo(b.localDateKey));

    final streakHistory = _buildStreakRecords(today, defaultDayOffsets);

    // Bookmarks & reflections on real completed assignments.
    final bookmarks = <Bookmark>[];
    final reflections = <Reflection>[];
    final reflectionSamples = <String>[
      'Noticed how creation unfolds with order and care. A quiet reminder to begin each morning intentionally.',
      'Abraham stepped forward in faith before seeing the full destination. Trust grows one small step at a time.',
      'Re-reading this passage slowly brought out details I usually skim past. Grateful for a steady daily rhythm.',
    ];

    final highlightIndices = <int>[
      if (defaultCompleted.isNotEmpty) 0,
      if (defaultCompleted.length > 3) 3,
      if (defaultCompleted.length > 10) 10,
    ];
    for (var i = 0; i < highlightIndices.length; i++) {
      final assignment = defaultCompleted[highlightIndices[i]];
      final completedAt = today.subtract(
        Duration(days: defaultDayOffsets[highlightIndices[i]]),
      );
      bookmarks.add(
        Bookmark(
          id: assignment.id,
          assignmentId: assignment.id,
          label: assignment.displayTitle,
          createdAt: completedAt,
        ),
      );
      reflections.add(
        Reflection(
          id: assignment.id,
          assignmentId: assignment.id,
          content: reflectionSamples[i % reflectionSamples.length],
          createdAt: completedAt,
          updatedAt: completedAt.add(const Duration(minutes: 12)),
        ),
      );
    }

    final defaultNextAssignmentId =
        defaultCompletedCount < allAssignments.length
        ? allAssignments[defaultCompletedCount].id
        : (allAssignments.isNotEmpty ? allAssignments.last.id : null);
    final psalmsNextAssignmentId =
        psalmsSessionsCount < psalmsPlan.allAssignments.length
        ? psalmsPlan.allAssignments[psalmsSessionsCount].id
        : null;

    final nextByGoal = <String, String>{
      defaultGoal.id: ?defaultNextAssignmentId,
      if (gospelsGoal != null) gospelsGoal.id: ?gospelsNextAssignmentId,
      psalmsGoal.id: ?psalmsNextAssignmentId,
    };

    final updatedSettings = currentSettings.copyWith(
      lastOpenedAssignmentId: defaultNextAssignmentId,
      clearLastOpenedAssignment: defaultNextAssignmentId == null,
      lastOpenedAssignmentByGoal: nextByGoal,
    );

    final profile = UserProfile(
      id: 'local_user',
      displayName: 'Hannah',
      createdAt: profileCreatedAt,
      onboardingCompleted: true,
      selectedPlanId: basePlan.planId,
      activeGoalId: defaultGoal.id,
    );

    return BackupPayload(
      app: BackupPayload.expectedAppName,
      bundleId: BackupPayload.expectedBundleId,
      schemaVersion: HiveMigrationRunner.currentSchemaVersion,
      exportedAt: referenceNow.toUtc(),
      profile: profile,
      settings: updatedSettings,
      growthState: defaultGrowthState,
      goals: goals,
      growthStatesByGoal: growthStatesByGoal,
      chapterProgress: chapterProgress,
      readingProgress: readingProgressById.values.toList(growable: false),
      readingHistory: readingHistory,
      milestones: milestones,
      streakHistory: streakHistory,
      bookmarks: bookmarks,
      reflections: reflections,
    );
  }

  /// Produces strictly decreasing day offsets (oldest -> newest, ending at 1
  /// day ago) with two natural 2-day pauses so streak history shows both a
  /// previous longest streak and an active current streak.
  static List<int> _buildDayOffsets(int count) {
    if (count <= 0) return const [];
    final offsetsDescending = <int>[];
    var dayOffset = 1;
    for (var i = 0; i < count; i++) {
      offsetsDescending.add(dayOffset);
      // Insert realistic rest gaps after 12 days and after 26 days.
      if (i == 11 || i == 25) {
        dayOffset += 3;
      } else {
        dayOffset += 1;
      }
    }
    return offsetsDescending.reversed.toList(growable: false);
  }

  static int _trailingConsecutiveDays(List<int> offsetsOldestToNewest) {
    if (offsetsOldestToNewest.isEmpty) return 0;
    var streak = 1;
    for (var i = offsetsOldestToNewest.length - 1; i > 0; i--) {
      if (offsetsOldestToNewest[i - 1] - offsetsOldestToNewest[i] == 1) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  static int _longestConsecutiveDays(List<int> offsetsOldestToNewest) {
    if (offsetsOldestToNewest.isEmpty) return 0;
    var best = 1;
    var current = 1;
    for (var i = 1; i < offsetsOldestToNewest.length; i++) {
      if (offsetsOldestToNewest[i - 1] - offsetsOldestToNewest[i] == 1) {
        current++;
        if (current > best) best = current;
      } else {
        current = 1;
      }
    }
    return best;
  }

  static List<StreakRecord> _buildStreakRecords(
    DateTime today,
    List<int> offsetsOldestToNewest,
  ) {
    if (offsetsOldestToNewest.isEmpty) return const [];
    final records = <StreakRecord>[];
    var spanStartIdx = 0;
    for (var i = 1; i <= offsetsOldestToNewest.length; i++) {
      final isBreak =
          i == offsetsOldestToNewest.length ||
          (offsetsOldestToNewest[i - 1] - offsetsOldestToNewest[i] != 1);
      if (isBreak) {
        final length = i - spanStartIdx;
        final startDate = today.subtract(
          Duration(days: offsetsOldestToNewest[spanStartIdx]),
        );
        final endDate = today.subtract(
          Duration(days: offsetsOldestToNewest[i - 1]),
        );
        final startKey = MustardSeedGrowthEngine.toLocalDateKey(startDate);
        final endKey = MustardSeedGrowthEngine.toLocalDateKey(endDate);
        records.add(
          StreakRecord(
            id: 'streak_${startKey}_$endKey',
            startDateKey: startKey,
            endDateKey: endKey,
            lengthDays: length,
          ),
        );
        spanStartIdx = i;
      }
    }
    return records;
  }

  static List<String> _chapterKeysFor(ReadingAssignment assignment) {
    final keys = <String>[];
    for (final reading in assignment.readings) {
      for (final ch in reading.chapters) {
        keys.add(ReadingProgress.chapterKey(reading.book, ch));
      }
    }
    return keys;
  }
}
