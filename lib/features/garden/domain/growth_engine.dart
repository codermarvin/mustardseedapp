import '../../../core/database/hive_models.dart';

/// Seven botanical growth stages of the Mustard Seed plant.
enum GrowthStage {
  mustardSeed(
    title: 'Mustard Seed',
    minSessions: 0,
    subtitle: 'Small beginnings hold quiet promise.',
  ),
  germinatingSeed(
    title: 'Germinating Seed',
    minSessions: 3,
    subtitle: 'Roots are taking hold beneath the surface.',
  ),
  sprout(
    title: 'Sprout',
    minSessions: 7,
    subtitle: 'First tender leaves reach toward the light.',
  ),
  youngPlant(
    title: 'Young Plant',
    minSessions: 30,
    subtitle: 'Steady daily reading builds a strong stem.',
  ),
  growingPlant(
    title: 'Growing Plant',
    minSessions: 60,
    subtitle: 'New branches unfold with calm consistency.',
  ),
  flourishingPlant(
    title: 'Flourishing Plant',
    minSessions: 90,
    subtitle: 'Vibrant foliage and golden mustard blossoms.',
  ),
  matureTree(
    title: 'Mature Tree',
    minSessions: 180,
    subtitle: 'Deeply rooted, bearing shade and quiet strength.',
  );

  const GrowthStage({
    required this.title,
    required this.minSessions,
    required this.subtitle,
  });

  final String title;
  final int minSessions;
  final String subtitle;

  static GrowthStage fromIndex(int index) {
    if (index < 0) return GrowthStage.mustardSeed;
    if (index >= GrowthStage.values.length) return GrowthStage.matureTree;
    return GrowthStage.values[index];
  }
}

/// Visual and emotional health state of the plant based on missed reading days.
///
/// The plant never dies permanently; returning to reading immediately begins restoration.
enum PlantCondition {
  healthy(
    label: 'Nourished',
    encouragement: 'Your plant is well nourished and thriving.',
  ),
  thirsty(
    label: 'Slightly Thirsty',
    encouragement: 'A gentle reading today will refresh your plant.',
  ),
  drooping(
    label: 'Drooping Leaves',
    encouragement: 'Your plant misses you. One reading restores its vitality.',
  ),
  dormant(
    label: 'Resting',
    encouragement: 'Your roots are safe. Return whenever you are ready.',
  );

  const PlantCondition({required this.label, required this.encouragement});

  final String label;
  final String encouragement;

  static PlantCondition fromIndex(int index) {
    if (index < 0) return PlantCondition.healthy;
    if (index >= PlantCondition.values.length) return PlantCondition.dormant;
    return PlantCondition.values[index];
  }
}

/// Configurable milestone definition.
class MilestoneDefinition {
  const MilestoneDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.requiredSessions,
  });

  final String id;
  final String title;
  final String description;
  final int requiredSessions;
}

/// Intra-stage growth progress toward the next [GrowthStage] (or full canopy).
class StageProgressInfo {
  const StageProgressInfo({
    required this.currentStage,
    required this.nextStage,
    required this.sessionsInStage,
    required this.stageSpan,
    required this.progress,
    required this.sessionsRemaining,
  });

  final GrowthStage currentStage;
  final GrowthStage? nextStage;
  final int sessionsInStage;
  final int stageSpan;
  final double progress;
  final int sessionsRemaining;
}

/// Result of recording a completed Bible reading session.
class GrowthUpdateResult {
  const GrowthUpdateResult({
    required this.updatedState,
    required this.newlyUnlockedMilestones,
    required this.wasRestored,
    required this.stageUpgraded,
  });

  final UserGrowthState updatedState;
  final List<GrowthMilestone> newlyUnlockedMilestones;
  final bool wasRestored;
  final bool stageUpgraded;
}

/// Pure, testable growth & streak calculation engine.
///
/// Uses local calendar dates (`YYYY-MM-DD`) and UTC-midnight day arithmetic so
/// timezone changes and DST shifts do not corrupt streaks.
class MustardSeedGrowthEngine {
  const MustardSeedGrowthEngine({this.milestones = defaultMilestones});

  final List<MilestoneDefinition> milestones;

  static const List<MilestoneDefinition> defaultMilestones = [
    MilestoneDefinition(
      id: 'day_1_seed_planted',
      title: 'Seed Planted',
      description: 'Completed your first Bible reading session.',
      requiredSessions: 1,
    ),
    MilestoneDefinition(
      id: 'day_3_germination',
      title: 'Germination',
      description: 'Completed 3 reading sessions.',
      requiredSessions: 3,
    ),
    MilestoneDefinition(
      id: 'day_7_first_leaves',
      title: 'First Leaves',
      description: 'Completed 7 reading sessions.',
      requiredSessions: 7,
    ),
    MilestoneDefinition(
      id: 'day_14_stronger_sprout',
      title: 'Stronger Sprout',
      description: 'Completed 14 reading sessions.',
      requiredSessions: 14,
    ),
    MilestoneDefinition(
      id: 'day_30_young_plant',
      title: 'Young Plant',
      description: 'Completed 30 reading sessions.',
      requiredSessions: 30,
    ),
    MilestoneDefinition(
      id: 'day_60_branches_develop',
      title: 'Branches Develop',
      description: 'Completed 60 reading sessions.',
      requiredSessions: 60,
    ),
    MilestoneDefinition(
      id: 'day_90_flourishing_plant',
      title: 'Flourishing Plant',
      description: 'Completed 90 reading sessions.',
      requiredSessions: 90,
    ),
    MilestoneDefinition(
      id: 'day_180_mature_plant',
      title: 'Mature Plant',
      description: 'Completed 180 reading sessions.',
      requiredSessions: 180,
    ),
    MilestoneDefinition(
      id: 'day_365_flourishing_tree',
      title: 'Flourishing Tree',
      description: 'Completed 364+ reading sessions across the full schedule.',
      requiredSessions: 364,
    ),
  ];

  static final RegExp _dateKeyPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// Formats a local [DateTime] into a canonical `YYYY-MM-DD` key.
  static String toLocalDateKey(DateTime dateTime) {
    final local = dateTime.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Parses a canonical `YYYY-MM-DD` [key] into a local calendar [DateTime],
  /// returning `null` if malformed or an invalid calendar date (e.g. `2026-02-31`).
  static DateTime? parseDateKey(String key) {
    final utc = _parseDateKeyToUtcMidnight(key);
    if (utc == null) return null;
    return DateTime(utc.year, utc.month, utc.day);
  }

  /// Whether [key] is a valid canonical `YYYY-MM-DD` calendar date.
  static bool isValidDateKey(String key) =>
      _parseDateKeyToUtcMidnight(key) != null;

  /// Computes exact calendar days between two `YYYY-MM-DD` date keys (DST-safe).
  static int calendarDaysBetween(String earlierKey, String laterKey) {
    final a = _parseDateKeyToUtcMidnight(earlierKey);
    final b = _parseDateKeyToUtcMidnight(laterKey);
    if (a == null || b == null) return 0;
    return b.difference(a).inDays;
  }

  static DateTime? _parseDateKeyToUtcMidnight(String key) {
    if (!_dateKeyPattern.hasMatch(key)) return null;
    final parts = key.split('-');
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    final parsed = DateTime.utc(y, m, d);
    if (parsed.year != y || parsed.month != m || parsed.day != d) {
      return null;
    }
    return parsed;
  }

  /// Target session count for full mature canopy progression (one-year plan).
  static const int fullCanopySessions = 364;

  static const List<double> _proportionalStageRatios = [
    0.0,
    0.02,
    0.05,
    0.15,
    0.35,
    0.60,
    0.85,
  ];

  /// Computes the 7 growth stage minimum-session thresholds for a goal with
  /// [totalGoalSessions] total assignments.
  ///
  /// For the default One-Year goal (`>= 364` sessions) or when omitted, returns
  /// the fixed canonical thresholds (`0, 3, 7, 30, 60, 90, 180`). For shorter
  /// custom goals, scales thresholds proportionally so every plant can reach
  /// [GrowthStage.matureTree] before goal completion.
  List<int> stageThresholdsForGoal(int? totalGoalSessions) {
    if (totalGoalSessions == null ||
        totalGoalSessions <= 0 ||
        totalGoalSessions >= fullCanopySessions) {
      return [for (final s in GrowthStage.values) s.minSessions];
    }

    final thresholds = <int>[0];
    for (var i = 1; i < GrowthStage.values.length; i++) {
      final raw = (_proportionalStageRatios[i] * totalGoalSessions).ceil();
      final minAllowed = (thresholds[i - 1] + 1).clamp(1, totalGoalSessions);
      final clamped = raw.clamp(minAllowed, totalGoalSessions);
      thresholds.add(clamped);
    }
    return thresholds;
  }

  /// Calculates the growth stage from lifetime completed reading sessions.
  GrowthStage stageForSessions(
    int lifetimeSessions, {
    int? totalGoalSessions,
  }) {
    final thresholds = stageThresholdsForGoal(totalGoalSessions);
    var result = GrowthStage.mustardSeed;
    for (var i = 0; i < GrowthStage.values.length; i++) {
      if (lifetimeSessions >= thresholds[i]) {
        result = GrowthStage.values[i];
      }
    }
    return result;
  }

  /// Computes continuous intra-stage progress (`0.0..1.0`) for [lifetimeSessions].
  StageProgressInfo stageProgressForSessions(
    int lifetimeSessions, {
    int? totalGoalSessions,
  }) {
    final safeSessions = lifetimeSessions < 0 ? 0 : lifetimeSessions;
    final thresholds = stageThresholdsForGoal(totalGoalSessions);
    final canopyTarget =
        (totalGoalSessions != null &&
            totalGoalSessions > 0 &&
            totalGoalSessions < fullCanopySessions)
        ? totalGoalSessions
        : fullCanopySessions;
    final current = stageForSessions(
      safeSessions,
      totalGoalSessions: totalGoalSessions,
    );
    final currentMin = thresholds[current.index];
    final nextIndex = current.index + 1;

    if (nextIndex < GrowthStage.values.length) {
      final next = GrowthStage.values[nextIndex];
      final nextMin = thresholds[nextIndex];
      final span = nextMin - currentMin;
      final inStage = (safeSessions - currentMin).clamp(0, span);
      final remaining = (nextMin - safeSessions).clamp(0, span);
      final progress = span > 0 ? (inStage / span).clamp(0.0, 1.0) : 1.0;
      return StageProgressInfo(
        currentStage: current,
        nextStage: next,
        sessionsInStage: inStage,
        stageSpan: span,
        progress: progress,
        sessionsRemaining: remaining,
      );
    }

    // Mature tree continues filling out canopy & blossoms until full canopy target.
    final span = canopyTarget - currentMin;
    final inStage = (safeSessions - currentMin).clamp(0, span);
    final remaining = (canopyTarget - safeSessions).clamp(0, span);
    final progress = span > 0 ? (inStage / span).clamp(0.0, 1.0) : 1.0;
    return StageProgressInfo(
      currentStage: current,
      nextStage: null,
      sessionsInStage: inStage,
      stageSpan: span,
      progress: progress,
      sessionsRemaining: remaining,
    );
  }

  /// Returns the next milestone the user is working toward, or null if all unlocked.
  MilestoneDefinition? nextMilestone(int lifetimeSessions) {
    for (final m in milestones) {
      if (lifetimeSessions < m.requiredSessions) {
        return m;
      }
    }
    return null;
  }

  /// Evaluates current plant condition and active streak on app open or day change.
  ///
  /// Does not mutate lifetime progress or award growth for simply opening the app.
  UserGrowthState evaluateForDate(UserGrowthState state, DateTime now) {
    final lastKey = state.lastCompletedDateKey;
    final lastDate =
        lastKey == null ? null : _parseDateKeyToUtcMidnight(lastKey);
    if (lastDate == null || state.lifetimeSessions == 0) {
      return state.copyWith(
        conditionIndex: PlantCondition.healthy.index,
        currentStreak: 0,
      );
    }

    final todayKey = toLocalDateKey(now);
    final todayDate = _parseDateKeyToUtcMidnight(todayKey)!;
    final daysSinceLast = todayDate.difference(lastDate).inDays;

    if (daysSinceLast <= 1) {
      // Read today (0), yesterday (1), or backward clock shift (< 0): streak stays intact.
      return state.copyWith(conditionIndex: PlantCondition.healthy.index);
    }

    // Missed days = daysSinceLast - 1
    final missedDays = daysSinceLast - 1;
    final PlantCondition condition;
    if (missedDays == 1) {
      condition = PlantCondition.thirsty;
    } else if (missedDays <= 3) {
      condition = PlantCondition.drooping;
    } else {
      condition = PlantCondition.dormant;
    }

    return state.copyWith(conditionIndex: condition.index, currentStreak: 0);
  }

  /// Applies a newly completed reading session and returns the updated growth state.
  GrowthUpdateResult recordCompletedSession({
    required UserGrowthState currentState,
    required int chaptersRead,
    required DateTime completedAt,
    int? totalGoalSessions,
    int sessionsDelta = 1,
  }) {
    final safeChaptersRead = chaptersRead < 0 ? 0 : chaptersRead;
    final evaluated = evaluateForDate(currentState, completedAt);
    final wasRestored =
        evaluated.conditionIndex != PlantCondition.healthy.index;

    final todayKey = toLocalDateKey(completedAt);
    final todayDate = _parseDateKeyToUtcMidnight(todayKey)!;
    final lastKey = currentState.lastCompletedDateKey;
    final lastDate =
        lastKey == null ? null : _parseDateKeyToUtcMidnight(lastKey);

    final int newStreak;
    final String effectiveLastDateKey;
    final DateTime effectiveLastAt;
    if (lastDate == null) {
      newStreak = 1;
      effectiveLastDateKey = todayKey;
      effectiveLastAt = completedAt;
    } else {
      final delta = todayDate.difference(lastDate).inDays;
      if (delta < 0) {
        // Backward clock or westward date-line travel: preserve later date key and streak.
        newStreak = currentState.currentStreak > 0
            ? currentState.currentStreak
            : 1;
        effectiveLastDateKey = lastKey!;
        final existingLastAt = currentState.lastCompletedAt;
        effectiveLastAt =
            (existingLastAt != null && existingLastAt.isAfter(completedAt))
            ? existingLastAt
            : completedAt;
      } else if (delta == 0) {
        // Additional reading completed on the same calendar day.
        newStreak = currentState.currentStreak > 0
            ? currentState.currentStreak
            : 1;
        effectiveLastDateKey = todayKey;
        effectiveLastAt = completedAt;
      } else if (delta == 1) {
        // Consecutive calendar day.
        newStreak = currentState.currentStreak + 1;
        effectiveLastDateKey = todayKey;
        effectiveLastAt = completedAt;
      } else {
        // Returning after missed days: restoration begins immediately!
        newStreak = 1;
        effectiveLastDateKey = todayKey;
        effectiveLastAt = completedAt;
      }
    }

    final newLongestStreak = newStreak > currentState.longestStreak
        ? newStreak
        : currentState.longestStreak;
    final safeSessionsDelta = sessionsDelta < 1 ? 1 : sessionsDelta;
    final newLifetimeSessions =
        currentState.lifetimeSessions + safeSessionsDelta;
    final newLifetimeChapters =
        currentState.lifetimeChapters + safeChaptersRead;

    final previousStage = GrowthStage.fromIndex(currentState.stageIndex);
    final newStage = stageForSessions(
      newLifetimeSessions,
      totalGoalSessions: totalGoalSessions,
    );
    final stageUpgraded = newStage.index > previousStage.index;

    final alreadyUnlocked = currentState.unlockedMilestoneIds.toSet();
    final newlyUnlocked = <GrowthMilestone>[];
    final updatedUnlockedIds = List<String>.from(
      currentState.unlockedMilestoneIds,
    );

    for (final def in milestones) {
      if (newLifetimeSessions >= def.requiredSessions &&
          !alreadyUnlocked.contains(def.id)) {
        updatedUnlockedIds.add(def.id);
        newlyUnlocked.add(
          GrowthMilestone(
            id: def.id,
            title: def.title,
            description: def.description,
            requiredSessions: def.requiredSessions,
            achievedAt: completedAt,
          ),
        );
      }
    }

    final updatedState = UserGrowthState(
      stageIndex: newStage.index,
      conditionIndex: PlantCondition.healthy.index,
      currentStreak: newStreak,
      longestStreak: newLongestStreak,
      lifetimeSessions: newLifetimeSessions,
      lifetimeChapters: newLifetimeChapters,
      lastCompletedDateKey: effectiveLastDateKey,
      lastCompletedAt: effectiveLastAt,
      unlockedMilestoneIds: updatedUnlockedIds,
    );

    return GrowthUpdateResult(
      updatedState: updatedState,
      newlyUnlockedMilestones: newlyUnlocked,
      wasRestored: wasRestored,
      stageUpgraded: stageUpgraded,
    );
  }
}
