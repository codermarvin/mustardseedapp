import 'package:flutter_test/flutter_test.dart';
import 'package:mustard_seed/core/database/hive_models.dart';
import 'package:mustard_seed/features/garden/domain/growth_engine.dart';

void main() {
  const engine = MustardSeedGrowthEngine();

  group('MustardSeedGrowthEngine', () {
    test('starts as Mustard Seed and never rewards simply opening the app', () {
      const initial = UserGrowthState();
      final evaluated = engine.evaluateForDate(initial, DateTime(2026, 5, 1));

      expect(
        GrowthStage.fromIndex(evaluated.stageIndex),
        GrowthStage.mustardSeed,
      );
      expect(
        PlantCondition.fromIndex(evaluated.conditionIndex),
        PlantCondition.healthy,
      );
      expect(evaluated.lifetimeSessions, 0);
      expect(evaluated.currentStreak, 0);
    });

    test(
      'tracks streaks across consecutive days and same-day multiple readings',
      () {
        var state = const UserGrowthState();

        // Day 1
        final r1 = engine.recordCompletedSession(
          currentState: state,
          chaptersRead: 3,
          completedAt: DateTime(2026, 5, 1, 7, 0),
        );
        state = r1.updatedState;
        expect(state.currentStreak, 1);
        expect(state.longestStreak, 1);
        expect(state.lifetimeSessions, 1);
        expect(state.lifetimeChapters, 3);
        expect(r1.newlyUnlockedMilestones.map((m) => m.id), [
          'day_1_seed_planted',
        ]);

        // Extra reading same day: sessions & chapters increase, streak stays 1
        final r1b = engine.recordCompletedSession(
          currentState: state,
          chaptersRead: 4,
          completedAt: DateTime(2026, 5, 1, 23, 55),
        );
        state = r1b.updatedState;
        expect(state.currentStreak, 1);
        expect(state.lifetimeSessions, 2);
        expect(state.lifetimeChapters, 7);

        // Day 2 just after midnight boundary
        final r2 = engine.recordCompletedSession(
          currentState: state,
          chaptersRead: 4,
          completedAt: DateTime(2026, 5, 2, 0, 5),
        );
        state = r2.updatedState;
        expect(state.currentStreak, 2);
        expect(state.longestStreak, 2);
        expect(state.lifetimeSessions, 3);
        expect(r2.stageUpgraded, isTrue);
        expect(
          GrowthStage.fromIndex(state.stageIndex),
          GrowthStage.germinatingSeed,
        );
      },
    );

    test(
      'wilts gradually on missed days and restores immediately on return',
      () {
        var state = const UserGrowthState();
        state = engine
            .recordCompletedSession(
              currentState: state,
              chaptersRead: 3,
              completedAt: DateTime(2026, 5, 1, 9, 0),
            )
            .updatedState;
        state = engine
            .recordCompletedSession(
              currentState: state,
              chaptersRead: 4,
              completedAt: DateTime(2026, 5, 2, 9, 0),
            )
            .updatedState;
        expect(state.longestStreak, 2);

        // Next day (May 3): still healthy, streak intact
        final dayAfter = engine.evaluateForDate(
          state,
          DateTime(2026, 5, 3, 20, 0),
        );
        expect(
          PlantCondition.fromIndex(dayAfter.conditionIndex),
          PlantCondition.healthy,
        );
        expect(dayAfter.currentStreak, 2);

        // 1 missed day (May 4): slightly thirsty
        final missed1 = engine.evaluateForDate(
          state,
          DateTime(2026, 5, 4, 10, 0),
        );
        expect(
          PlantCondition.fromIndex(missed1.conditionIndex),
          PlantCondition.thirsty,
        );
        expect(missed1.currentStreak, 0);

        // 2-3 missed days (May 5, May 6): drooping
        final missed2 = engine.evaluateForDate(
          state,
          DateTime(2026, 5, 5, 10, 0),
        );
        expect(
          PlantCondition.fromIndex(missed2.conditionIndex),
          PlantCondition.drooping,
        );

        // 4+ missed days (May 10): dormant, lifetime progress preserved
        final missedLong = engine.evaluateForDate(
          state,
          DateTime(2026, 5, 10, 10, 0),
        );
        expect(
          PlantCondition.fromIndex(missedLong.conditionIndex),
          PlantCondition.dormant,
        );
        expect(missedLong.lifetimeSessions, 2);
        expect(missedLong.longestStreak, 2);

        // Return on May 10: immediately restores to healthy!
        final restored = engine.recordCompletedSession(
          currentState: state,
          chaptersRead: 4,
          completedAt: DateTime(2026, 5, 10, 12, 0),
        );
        expect(restored.wasRestored, isTrue);
        expect(
          PlantCondition.fromIndex(restored.updatedState.conditionIndex),
          PlantCondition.healthy,
        );
        expect(restored.updatedState.currentStreak, 1);
        expect(restored.updatedState.longestStreak, 2);
        expect(restored.updatedState.lifetimeSessions, 3);
      },
    );

    test('computes all 7 growth stages accurately', () {
      expect(engine.stageForSessions(0), GrowthStage.mustardSeed);
      expect(engine.stageForSessions(3), GrowthStage.germinatingSeed);
      expect(engine.stageForSessions(7), GrowthStage.sprout);
      expect(engine.stageForSessions(30), GrowthStage.youngPlant);
      expect(engine.stageForSessions(60), GrowthStage.growingPlant);
      expect(engine.stageForSessions(90), GrowthStage.flourishingPlant);
      expect(engine.stageForSessions(180), GrowthStage.matureTree);
      expect(engine.stageForSessions(364), GrowthStage.matureTree);
    });
  });
}
