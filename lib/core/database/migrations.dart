import 'package:hive_ce/hive.dart';

import '../../features/goals/domain/entities/reading_goal.dart';
import '../../features/goals/domain/goal_plan_resolver.dart';
import 'database_boxes.dart';
import 'hive_models.dart';

/// Handles versioned Hive schema migrations safely without data loss.
class HiveMigrationRunner {
  static const int currentSchemaVersion = 2;
  static const String versionKey = 'schema_version';
  static const String migratedAtKey = 'last_migrated_at';

  /// Runs any pending schema migrations from [storedVersion] to [currentSchemaVersion].
  Future<int> run(Box<dynamic> metaBox) async {
    final storedVersion = metaBox.get(versionKey) as int? ?? 0;

    if (storedVersion == currentSchemaVersion) {
      return storedVersion;
    }

    if (storedVersion > currentSchemaVersion) {
      // Never downgrade or wipe newer user data; preserve as-is.
      return storedVersion;
    }

    var version = storedVersion;
    if (version < 1) {
      // Version 0 -> 1: Initial schema baseline.
      version = 1;
    }

    if (version < 2) {
      // Version 1 -> 2: Multi-goal storage & canonical chapter progress ledger.
      await _migrateV1ToV2();
      version = 2;
    }

    await metaBox.put(versionKey, version);
    await metaBox.put(migratedAtKey, DateTime.now().toUtc().toIso8601String());
    return version;
  }

  Future<void> _migrateV1ToV2() async {
    const defaultKey = 'current';
    const defaultGoalId = ReadingGoal.defaultOneYearGoalId;

    // 1. Ensure default One-Year goal exists in reading_goals.
    if (Hive.isBoxOpen(DatabaseBoxes.readingGoals)) {
      final goalsBox = Hive.box<ReadingGoal>(DatabaseBoxes.readingGoals);
      if (!goalsBox.containsKey(defaultGoalId)) {
        DateTime? profileCreatedAt;
        if (Hive.isBoxOpen(DatabaseBoxes.userProfile)) {
          profileCreatedAt = Hive.box<UserProfile>(
            DatabaseBoxes.userProfile,
          ).get(defaultKey)?.createdAt;
        }
        await goalsBox.put(
          defaultGoalId,
          ReadingGoal.defaultOneYear(createdAt: profileCreatedAt),
        );
      }
    }

    // 2. Copy single 'current' growth state under 'goal_sbr_one_year'.
    if (Hive.isBoxOpen(DatabaseBoxes.growthState)) {
      final growthBox = Hive.box<UserGrowthState>(DatabaseBoxes.growthState);
      final legacyGrowth = growthBox.get(defaultKey);
      if (legacyGrowth != null && !growthBox.containsKey(defaultGoalId)) {
        await growthBox.put(defaultGoalId, legacyGrowth);
      }
    }

    // 3. Backfill canonical chapter_progress from existing reading_progress.
    if (Hive.isBoxOpen(DatabaseBoxes.readingProgress) &&
        Hive.isBoxOpen(DatabaseBoxes.chapterProgress)) {
      final progressBox = Hive.box<ReadingProgress>(
        DatabaseBoxes.readingProgress,
      );
      final chapterBox = Hive.box<int>(DatabaseBoxes.chapterProgress);
      final psalm119BothDone =
          (progressBox.get(GoalPlanResolver.psalm119Part1Id)?.completed ??
              false) &&
          (progressBox.get(GoalPlanResolver.psalm119Part2Id)?.completed ??
              false);
      final psalm119Key = ReadingProgress.chapterKey('Psalms', 119);

      final updates = <String, int>{};
      for (final progress in progressBox.values) {
        final isSplitPsalm =
            progress.assignmentId == GoalPlanResolver.psalm119Part1Id ||
            progress.assignmentId == GoalPlanResolver.psalm119Part2Id;
        final ts = progress.completedAt.millisecondsSinceEpoch;
        for (final chapterKey in progress.readChapters) {
          if (isSplitPsalm && chapterKey == psalm119Key && !psalm119BothDone) {
            continue;
          }
          if (!chapterBox.containsKey(chapterKey)) {
            updates[chapterKey] = ts;
          }
        }
      }
      if (updates.isNotEmpty) {
        await chapterBox.putAll(updates);
      }
    }

    // 4. Ensure activeGoalId is populated on UserProfile.
    if (Hive.isBoxOpen(DatabaseBoxes.userProfile)) {
      final profileBox = Hive.box<UserProfile>(DatabaseBoxes.userProfile);
      final profile = profileBox.get(defaultKey);
      if (profile != null && profile.activeGoalId.trim().isEmpty) {
        await profileBox.put(
          defaultKey,
          profile.copyWith(activeGoalId: defaultGoalId),
        );
      }
    }

    // 5. Copy legacy lastOpenedAssignmentId into per-goal resume map.
    if (Hive.isBoxOpen(DatabaseBoxes.userSettings)) {
      final settingsBox = Hive.box<UserSettings>(DatabaseBoxes.userSettings);
      final settings = settingsBox.get(defaultKey);
      if (settings != null &&
          settings.lastOpenedAssignmentId != null &&
          settings.lastOpenedAssignmentByGoal.isEmpty) {
        await settingsBox.put(
          defaultKey,
          settings.copyWith(
            lastOpenedAssignmentByGoal: {
              defaultGoalId: settings.lastOpenedAssignmentId!,
            },
          ),
        );
      }
    }
  }
}
