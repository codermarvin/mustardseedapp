import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mustard_seed/core/database/database_boxes.dart';
import 'package:mustard_seed/core/database/hive_initializer.dart';
import 'package:mustard_seed/core/database/hive_models.dart';
import 'package:mustard_seed/core/database/hive_user_data_repository.dart';
import 'package:mustard_seed/core/database/migrations.dart';

void main() {
  late Directory tempDir;
  late HiveUserDataRepository repo;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mustard_seed_hive_test_');
    await HiveInitializer.init(testPath: tempDir.path);
    repo = HiveUserDataRepository();
  });

  tearDown(() async {
    await HiveInitializer.closeAll();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('Hive Persistence & Migrations', () {
    test('runs schema migration to current version on init', () {
      final metaBox = Hive.box<dynamic>(DatabaseBoxes.schemaMeta);
      expect(
        metaBox.get(HiveMigrationRunner.versionKey),
        HiveMigrationRunner.currentSchemaVersion,
      );
    });

    test(
      'persists progress, bookmarks, reflections, and survives restart',
      () async {
        final now = DateTime(2026, 5, 10, 8, 30);

        await repo.saveProfile(
          repo.getProfile().copyWith(onboardingCompleted: true),
        );
        await repo.saveSettings(
          repo.getSettings().copyWith(themeMode: 'dark', readingFontSize: 22.0),
        );

        final firstMark = await repo.markAssignmentCompleted(
          planId: 'sbr_one_year',
          assignmentId: 'sbr_one_year_day_001',
          chaptersCount: 3,
          completedAt: now,
          localDateKey: '2026-05-10',
        );
        expect(firstMark, isTrue);

        // Duplicate completion prevention
        final duplicateMark = await repo.markAssignmentCompleted(
          planId: 'sbr_one_year',
          assignmentId: 'sbr_one_year_day_001',
          chaptersCount: 3,
          completedAt: now,
          localDateKey: '2026-05-10',
        );
        expect(duplicateMark, isFalse);

        // Invalid record rejection
        final invalidMark = await repo.markAssignmentCompleted(
          planId: 'sbr_one_year',
          assignmentId: '',
          chaptersCount: 0,
          completedAt: now,
          localDateKey: '2026-05-10',
        );
        expect(invalidMark, isFalse);

        await repo.toggleBookmark(
          assignmentId: 'sbr_one_year_day_001',
          label: 'Genesis 1-3',
        );
        await repo.saveReflection(
          assignmentId: 'sbr_one_year_day_001',
          content: 'In the beginning.',
        );
        await repo.saveGrowthState(
          const UserGrowthState(
            stageIndex: 1,
            currentStreak: 3,
            longestStreak: 3,
            lifetimeSessions: 3,
            lifetimeChapters: 10,
            lastCompletedDateKey: '2026-05-10',
          ),
        );

        // Simulate full application restart
        await HiveInitializer.closeAll();
        await HiveInitializer.init(testPath: tempDir.path);
        final restartedRepo = HiveUserDataRepository();

        expect(restartedRepo.getProfile().onboardingCompleted, isTrue);
        expect(restartedRepo.getSettings().themeMode, 'dark');
        expect(restartedRepo.getSettings().readingFontSize, 22.0);
        expect(
          restartedRepo.isAssignmentCompleted('sbr_one_year_day_001'),
          isTrue,
        );
        expect(restartedRepo.isBookmarked('sbr_one_year_day_001'), isTrue);
        expect(
          restartedRepo
              .getReflectionForAssignment('sbr_one_year_day_001')
              ?.content,
          'In the beginning.',
        );
        expect(restartedRepo.getGrowthState().lifetimeSessions, 3);
        expect(restartedRepo.getGrowthState().lifetimeChapters, 10);
      },
    );

    test(
      'resetReadingPlanProgress clears checklist but preserves lifetime stats',
      () async {
        await repo.markAssignmentCompleted(
          planId: 'sbr_one_year',
          assignmentId: 'sbr_one_year_day_001',
          chaptersCount: 3,
          completedAt: DateTime(2026, 5, 10),
          localDateKey: '2026-05-10',
        );
        await repo.saveGrowthState(
          const UserGrowthState(
            lifetimeSessions: 15,
            lifetimeChapters: 45,
            longestStreak: 12,
          ),
        );

        await repo.resetReadingPlanProgress();

        expect(repo.getCompletedAssignmentIds(), isEmpty);
        expect(repo.getGrowthState().lifetimeSessions, 15);
        expect(repo.getGrowthState().lifetimeChapters, 45);
        expect(repo.getGrowthState().longestStreak, 12);
      },
    );

    test('exports valid JSON backup containing user data', () async {
      await repo.saveReflection(
        assignmentId: 'sbr_one_year_day_001',
        content: 'Peaceful start',
      );
      final raw = repo.exportAllUserDataJson();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;

      expect(decoded['app'], 'Mustard Seed');
      expect(decoded['bundleId'], 'com.marvinaquino.mustardseed.app');
      expect(
        decoded['schemaVersion'],
        HiveMigrationRunner.currentSchemaVersion,
      );
      expect((decoded['reflections'] as List).length, 1);
    });
  });
}
