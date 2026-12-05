import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import '../../features/goals/domain/entities/reading_goal.dart';
import 'database_boxes.dart';
import 'hive_adapters.dart';
import 'hive_models.dart';
import 'migrations.dart';

/// Centralized Hive initialization, adapter registration, box opening, and migration.
class HiveInitializer {
  HiveInitializer._();

  static bool _initialized = false;

  /// Initializes Hive for production (`testPath == null`) or isolated unit tests (`testPath != null`).
  static Future<void> init({String? testPath}) async {
    if (testPath != null) {
      Hive.init(testPath);
    } else if (!_initialized) {
      await Hive.initFlutter();
    }

    registerHiveAdapters();

    final metaBox = await _openBoxSafe<dynamic>(DatabaseBoxes.schemaMeta);

    await Future.wait([
      _openBoxSafe<UserProfile>(DatabaseBoxes.userProfile),
      _openBoxSafe<UserSettings>(DatabaseBoxes.userSettings),
      _openBoxSafe<ReadingProgress>(DatabaseBoxes.readingProgress),
      _openBoxSafe<ReadingHistory>(DatabaseBoxes.readingHistory),
      _openBoxSafe<UserGrowthState>(DatabaseBoxes.growthState),
      _openBoxSafe<StreakRecord>(DatabaseBoxes.streakHistory),
      _openBoxSafe<GrowthMilestone>(DatabaseBoxes.achievements),
      _openBoxSafe<Bookmark>(DatabaseBoxes.bookmarks),
      _openBoxSafe<Reflection>(DatabaseBoxes.reflections),
      _openBoxSafe<ReadingGoal>(DatabaseBoxes.readingGoals),
      _openBoxSafe<int>(DatabaseBoxes.chapterProgress),
    ]);

    await HiveMigrationRunner().run(metaBox);

    _initialized = true;
  }

  static Future<Box<T>> _openBoxSafe<T>(String name) async {
    if (Hive.isBoxOpen(name)) {
      return Hive.box<T>(name);
    }
    try {
      return await Hive.openBox<T>(name);
    } catch (error, stackTrace) {
      if (error is! HiveError &&
          error is! RangeError &&
          error is! FormatException &&
          error is! TypeError &&
          error is! ArgumentError) {
        rethrow;
      }
      if (kDebugMode) {
        developer.log(
          jsonEncode({
            'timestamp': DateTime.now().toUtc().toIso8601String(),
            'level': 'warn',
            'message': 'Corrupted Hive box detected; deleting and re-opening',
            'box': name,
            'errorType': error.runtimeType.toString(),
          }),
          name: 'HiveInitializer',
          error: error,
          stackTrace: stackTrace,
        );
      }
      await Hive.deleteBoxFromDisk(name);
      return Hive.openBox<T>(name);
    }
  }

  /// Closes all open boxes (primarily used in tests to simulate app restart).
  static Future<void> closeAll() async {
    await Hive.close();
    _initialized = false;
  }
}
