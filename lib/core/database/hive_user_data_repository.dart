import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:hive_ce/hive.dart';

import '../../features/goals/domain/entities/reading_goal.dart';
import '../../features/goals/domain/goal_plan_resolver.dart';
import 'database_boxes.dart';
import 'hive_models.dart';
import 'migrations.dart';

/// Repository abstraction for all local Hive user persistence.
///
/// Widgets never touch Hive directly; all state changes flow through Riverpod
/// controllers into this repository.
class HiveUserDataRepository {
  HiveUserDataRepository();

  static const String _defaultKey = 'current';
  final Object _serializedZoneKey = Object();
  Future<void> _writeTail = Future<void>.value();

  /// Serializes repository mutations so concurrent writes or restores cannot
  /// interleave or corrupt snapshots. Reentrant calls inside an active
  /// serialized zone execute immediately.
  Future<T> runSerialized<T>(Future<T> Function() action) {
    if (Zone.current[_serializedZoneKey] == true) {
      return Future<T>.sync(action);
    }
    final completer = Completer<T>();
    final previous = _writeTail;
    _writeTail = previous.whenComplete(() async {
      try {
        final result = await runZoned(
          action,
          zoneValues: {_serializedZoneKey: true},
        );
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

  /// Runs [action] inside a serialized transaction, capturing in-memory
  /// snapshots of all mutable Hive boxes beforehand and restoring them if
  /// [action] throws.
  Future<T> runAtomic<T>(Future<T> Function() action) {
    return runSerialized(() async {
      final snapshot = _captureSnapshot();
      try {
        return await action();
      } catch (error, stackTrace) {
        _logEvent(
          level: 'error',
          message: 'Atomic repository transaction failed; rolling back',
          error: error,
          stackTrace: stackTrace,
        );
        try {
          await _restoreSnapshot(snapshot);
        } catch (rollbackError, rollbackStack) {
          _logEvent(
            level: 'error',
            message: 'Rollback after failed atomic transaction also failed',
            error: rollbackError,
            stackTrace: rollbackStack,
          );
        }
        rethrow;
      }
    });
  }

  _HiveBoxesSnapshot _captureSnapshot() {
    return _HiveBoxesSnapshot(
      profile: Map<dynamic, UserProfile>.from(_profileBox.toMap()),
      settings: Map<dynamic, UserSettings>.from(_settingsBox.toMap()),
      growth: Map<dynamic, UserGrowthState>.from(_growthBox.toMap()),
      progress: Map<dynamic, ReadingProgress>.from(_progressBox.toMap()),
      history: Map<dynamic, ReadingHistory>.from(_historyBox.toMap()),
      milestones: Map<dynamic, GrowthMilestone>.from(_milestonesBox.toMap()),
      streaks: Map<dynamic, StreakRecord>.from(_streakBox.toMap()),
      bookmarks: Map<dynamic, Bookmark>.from(_bookmarksBox.toMap()),
      reflections: Map<dynamic, Reflection>.from(_reflectionsBox.toMap()),
      goals: Map<dynamic, ReadingGoal>.from(_goalsBox.toMap()),
      chapterProgress: Map<dynamic, int>.from(_chapterProgressBox.toMap()),
    );
  }

  Future<void> _restoreSnapshot(_HiveBoxesSnapshot snapshot) async {
    await Future.wait([
      _profileBox.clear(),
      _settingsBox.clear(),
      _growthBox.clear(),
      _progressBox.clear(),
      _historyBox.clear(),
      _milestonesBox.clear(),
      _streakBox.clear(),
      _bookmarksBox.clear(),
      _reflectionsBox.clear(),
      _goalsBox.clear(),
      _chapterProgressBox.clear(),
    ]);
    await Future.wait([
      if (snapshot.profile.isNotEmpty) _profileBox.putAll(snapshot.profile),
      if (snapshot.settings.isNotEmpty) _settingsBox.putAll(snapshot.settings),
      if (snapshot.growth.isNotEmpty) _growthBox.putAll(snapshot.growth),
      if (snapshot.progress.isNotEmpty) _progressBox.putAll(snapshot.progress),
      if (snapshot.history.isNotEmpty) _historyBox.putAll(snapshot.history),
      if (snapshot.milestones.isNotEmpty)
        _milestonesBox.putAll(snapshot.milestones),
      if (snapshot.streaks.isNotEmpty) _streakBox.putAll(snapshot.streaks),
      if (snapshot.bookmarks.isNotEmpty)
        _bookmarksBox.putAll(snapshot.bookmarks),
      if (snapshot.reflections.isNotEmpty)
        _reflectionsBox.putAll(snapshot.reflections),
      if (snapshot.goals.isNotEmpty) _goalsBox.putAll(snapshot.goals),
      if (snapshot.chapterProgress.isNotEmpty)
        _chapterProgressBox.putAll(snapshot.chapterProgress),
    ]);
  }

  Box<UserProfile> get _profileBox =>
      Hive.box<UserProfile>(DatabaseBoxes.userProfile);
  Box<UserSettings> get _settingsBox =>
      Hive.box<UserSettings>(DatabaseBoxes.userSettings);
  Box<ReadingProgress> get _progressBox =>
      Hive.box<ReadingProgress>(DatabaseBoxes.readingProgress);
  Box<ReadingHistory> get _historyBox =>
      Hive.box<ReadingHistory>(DatabaseBoxes.readingHistory);
  Box<UserGrowthState> get _growthBox =>
      Hive.box<UserGrowthState>(DatabaseBoxes.growthState);
  Box<StreakRecord> get _streakBox =>
      Hive.box<StreakRecord>(DatabaseBoxes.streakHistory);
  Box<GrowthMilestone> get _milestonesBox =>
      Hive.box<GrowthMilestone>(DatabaseBoxes.achievements);
  Box<Bookmark> get _bookmarksBox =>
      Hive.box<Bookmark>(DatabaseBoxes.bookmarks);
  Box<Reflection> get _reflectionsBox =>
      Hive.box<Reflection>(DatabaseBoxes.reflections);
  Box<ReadingGoal> get _goalsBox =>
      Hive.box<ReadingGoal>(DatabaseBoxes.readingGoals);
  Box<int> get _chapterProgressBox =>
      Hive.box<int>(DatabaseBoxes.chapterProgress);

  // --- Reading Goals ---

  List<ReadingGoal> getGoals() {
    final goals = _goalsBox.values.toList();
    if (!goals.any((g) => g.id == ReadingGoal.defaultOneYearGoalId)) {
      goals.insert(
        0,
        ReadingGoal.defaultOneYear(createdAt: getProfile().createdAt),
      );
    }
    goals.sort((a, b) {
      final orderCmp = a.sortOrder.compareTo(b.sortOrder);
      if (orderCmp != 0) return orderCmp;
      return a.createdAt.compareTo(b.createdAt);
    });
    return goals;
  }

  ReadingGoal? getGoalById(String goalId) {
    final stored = _goalsBox.get(goalId);
    if (stored != null) return stored;
    if (goalId == ReadingGoal.defaultOneYearGoalId) {
      return ReadingGoal.defaultOneYear(createdAt: getProfile().createdAt);
    }
    return null;
  }

  Future<void> saveGoal(ReadingGoal goal) {
    return runSerialized(() => _goalsBox.put(goal.id, goal));
  }

  Future<void> deleteGoal(String goalId) {
    return runSerialized(() async {
      final existing = _goalsBox.get(goalId);
      if (existing == null || existing.isDefault) {
        return;
      }
      await _goalsBox.delete(goalId);
      await _growthBox.delete(goalId);
    });
  }

  // --- Canonical Chapter Progress (Shared Across Goals) ---

  Set<String> getReadChapterKeys() {
    final keys = <String>{};
    for (final key in _chapterProgressBox.keys) {
      if (key is String && key.isNotEmpty) {
        keys.add(key);
      }
    }
    return keys;
  }

  Map<String, int> getChapterProgressMap() {
    final result = <String, int>{};
    for (final entry in _chapterProgressBox.toMap().entries) {
      if (entry.key is String) {
        result[entry.key as String] = entry.value;
      }
    }
    return result;
  }

  /// Marks canonical `Book:Chapter` keys as read. Returns the count of chapters
  /// that were newly marked (not already read).
  Future<int> markChaptersRead(
    Iterable<String> chapterKeys, {
    required DateTime completedAt,
  }) {
    return runSerialized(() async {
      final ts = completedAt.millisecondsSinceEpoch;
      final updates = <String, int>{};
      for (final key in chapterKeys) {
        if (key.trim().isEmpty) continue;
        if (!_chapterProgressBox.containsKey(key)) {
          updates[key] = ts;
        }
      }
      if (updates.isNotEmpty) {
        await _chapterProgressBox.putAll(updates);
      }
      return updates.length;
    });
  }

  Future<void> unmarkChaptersRead(Iterable<String> chapterKeys) {
    return runSerialized(() async {
      final keysToDelete = chapterKeys
          .where((k) => _chapterProgressBox.containsKey(k))
          .toList(growable: false);
      if (keysToDelete.isNotEmpty) {
        await _chapterProgressBox.deleteAll(keysToDelete);
      }
    });
  }

  // --- Profile ---

  UserProfile getProfile() {
    return _profileBox.get(_defaultKey) ??
        UserProfile(
          id: 'local_user',
          displayName: 'Reader',
          createdAt: DateTime.now(),
          onboardingCompleted: false,
          selectedPlanId: 'sbr_one_year',
        );
  }

  Future<void> saveProfile(UserProfile profile) {
    return runSerialized(() => _profileBox.put(_defaultKey, profile));
  }

  // --- Settings ---

  UserSettings getSettings() {
    return _settingsBox.get(_defaultKey) ?? const UserSettings();
  }

  Future<void> saveSettings(UserSettings settings) {
    return runSerialized(() => _settingsBox.put(_defaultKey, settings));
  }

  // --- Reading Progress ---

  Set<String> getCompletedAssignmentIds() {
    return _progressBox.values
        .where((p) => p.completed)
        .map((p) => p.assignmentId)
        .toSet();
  }

  bool isAssignmentCompleted(String assignmentId) {
    final record = _progressBox.get(assignmentId);
    return record != null && record.completed;
  }

  Map<String, Set<String>> getReadChaptersByAssignment() {
    final result = <String, Set<String>>{};
    for (final progress in _progressBox.values) {
      if (progress.readChapters.isNotEmpty) {
        result[progress.assignmentId] = Set<String>.unmodifiable(
          progress.readChapters,
        );
      }
    }
    return result;
  }

  Set<String> getReadChapters(String assignmentId) {
    final record = _progressBox.get(assignmentId);
    if (record == null || record.readChapters.isEmpty) {
      return const {};
    }
    return Set<String>.unmodifiable(record.readChapters);
  }

  bool _isChapterOwnedByOtherCompletedAssignment({
    required String chapterKey,
    required String excludingAssignmentId,
  }) {
    final psalm119Key = ReadingProgress.chapterKey('Psalms', 119);
    final psalm119BothDone =
        isAssignmentCompleted(GoalPlanResolver.psalm119Part1Id) &&
        isAssignmentCompleted(GoalPlanResolver.psalm119Part2Id);
    for (final progress in _progressBox.values) {
      if (progress.assignmentId == excludingAssignmentId) continue;
      if (!progress.completed) continue;
      if (!progress.readChapters.contains(chapterKey)) continue;
      final isSplitPsalm =
          progress.assignmentId == GoalPlanResolver.psalm119Part1Id ||
          progress.assignmentId == GoalPlanResolver.psalm119Part2Id;
      // Split Psalm 119 halves only own canonical Psalms:119 when both are complete.
      if (isSplitPsalm && chapterKey == psalm119Key && !psalm119BothDone) {
        continue;
      }
      return true;
    }
    return false;
  }

  Future<void> _pruneChapterFromIncompleteProgress({
    required String chapterKey,
    required String excludingAssignmentId,
  }) async {
    final psalm119Key = ReadingProgress.chapterKey('Psalms', 119);
    final entries = _progressBox.values.toList(growable: false);
    for (final progress in entries) {
      if (progress.assignmentId == excludingAssignmentId) continue;
      if (progress.completed) continue;
      if (!progress.readChapters.contains(chapterKey)) continue;
      final isSplitPsalm =
          progress.assignmentId == GoalPlanResolver.psalm119Part1Id ||
          progress.assignmentId == GoalPlanResolver.psalm119Part2Id;
      if (isSplitPsalm && chapterKey == psalm119Key) {
        continue;
      }
      final remaining = progress.readChapters
          .where((key) => key != chapterKey)
          .toList(growable: false);
      if (remaining.isEmpty) {
        await _progressBox.delete(progress.assignmentId);
      } else {
        await _progressBox.put(
          progress.assignmentId,
          progress.copyWith(readChapters: remaining),
        );
      }
    }
  }

  /// Toggles whether [chapterKey] is marked read for [assignmentId].
  /// Returns the new read state (`true` if marked read, `false` if unmarked).
  /// Completed assignments keep all chapters read.
  Future<bool> toggleChapterRead({
    required String planId,
    required String assignmentId,
    required String chapterKey,
    required int totalChapters,
  }) {
    return runSerialized(() async {
      if (assignmentId.trim().isEmpty || chapterKey.trim().isEmpty) {
        return false;
      }

      final existing = _progressBox.get(assignmentId);
      if (existing != null && existing.completed) {
        return true;
      }

      final isSplitPsalm =
          assignmentId == GoalPlanResolver.psalm119Part1Id ||
          assignmentId == GoalPlanResolver.psalm119Part2Id;
      final psalm119Key = ReadingProgress.chapterKey('Psalms', 119);
      final isSplitPsalmChapter = isSplitPsalm && chapterKey == psalm119Key;
      final updated = <String>{...?existing?.readChapters};
      final wasRead =
          updated.contains(chapterKey) ||
          _chapterProgressBox.containsKey(chapterKey);

      final bool isNowRead;
      if (wasRead) {
        if (_isChapterOwnedByOtherCompletedAssignment(
          chapterKey: chapterKey,
          excludingAssignmentId: assignmentId,
        )) {
          return true;
        }
        updated.remove(chapterKey);
        isNowRead = false;
        await _chapterProgressBox.delete(chapterKey);
        await _pruneChapterFromIncompleteProgress(
          chapterKey: chapterKey,
          excludingAssignmentId: assignmentId,
        );
      } else {
        updated.add(chapterKey);
        isNowRead = true;
        if (!isSplitPsalmChapter) {
          await _chapterProgressBox.put(
            chapterKey,
            DateTime.now().millisecondsSinceEpoch,
          );
        }
      }

      if (updated.isEmpty) {
        await _progressBox.delete(assignmentId);
      } else {
        await _progressBox.put(
          assignmentId,
          ReadingProgress(
            planId: existing?.planId ?? planId,
            assignmentId: assignmentId,
            completed: false,
            completedAt: existing?.completedAt ?? DateTime.now(),
            chaptersCount: existing?.chaptersCount ?? totalChapters,
            readChapters: updated.toList(growable: false),
          ),
        );
      }
      return isNowRead;
    });
  }

  /// Persists completion for [assignmentId]. Returns false if already completed
  /// to enforce duplicate completion prevention.
  Future<bool> markAssignmentCompleted({
    required String planId,
    required String assignmentId,
    required int chaptersCount,
    required DateTime completedAt,
    required String localDateKey,
    List<String> readChapters = const [],
  }) {
    return runSerialized(() async {
      if (assignmentId.trim().isEmpty || chaptersCount <= 0) {
        return false;
      }
      if (isAssignmentCompleted(assignmentId)) {
        return false;
      }

      final existing = _progressBox.get(assignmentId);
      final mergedReadChapters = <String>{
        ...?existing?.readChapters,
        ...readChapters,
      }.toList(growable: false);

      final progress = ReadingProgress(
        planId: planId,
        assignmentId: assignmentId,
        completed: true,
        completedAt: completedAt,
        chaptersCount: chaptersCount,
        readChapters: mergedReadChapters,
      );
      await _progressBox.put(assignmentId, progress);

      // Sync canonical chapters across all goals (with Psalm 119 split safeguard).
      final isSplitPsalm =
          assignmentId == GoalPlanResolver.psalm119Part1Id ||
          assignmentId == GoalPlanResolver.psalm119Part2Id;
      final psalm119Key = ReadingProgress.chapterKey('Psalms', 119);
      final psalm119BothDone =
          isAssignmentCompleted(GoalPlanResolver.psalm119Part1Id) &&
          isAssignmentCompleted(GoalPlanResolver.psalm119Part2Id);
      final chaptersToSync = <String>[
        for (final key in mergedReadChapters)
          if (!(isSplitPsalm && key == psalm119Key && !psalm119BothDone)) key,
      ];
      final newlyAddedChapters = <String>[
        for (final key in chaptersToSync)
          if (key.trim().isNotEmpty && !_chapterProgressBox.containsKey(key))
            key,
      ];

      try {
        if (chaptersToSync.isNotEmpty) {
          await markChaptersRead(chaptersToSync, completedAt: completedAt);
        }

        final existingHistory = _historyBox.get(localDateKey);
        final updatedSessionIds = <String>[
          ...?existingHistory?.sessionIds,
          assignmentId,
        ];
        final updatedHistory = ReadingHistory(
          localDateKey: localDateKey,
          sessionIds: updatedSessionIds,
          totalChapters: (existingHistory?.totalChapters ?? 0) + chaptersCount,
        );
        await _historyBox.put(localDateKey, updatedHistory);
      } catch (error, stackTrace) {
        _logEvent(
          level: 'error',
          message:
              'Failed to update reading history after progress write; rolling back progress',
          error: error,
          stackTrace: stackTrace,
        );
        try {
          if (existing == null) {
            await _progressBox.delete(assignmentId);
          } else {
            await _progressBox.put(assignmentId, existing);
          }
          final addedKeysToDelete = newlyAddedChapters
              .where(_chapterProgressBox.containsKey)
              .toList(growable: false);
          if (addedKeysToDelete.isNotEmpty) {
            await _chapterProgressBox.deleteAll(addedKeysToDelete);
          }
        } catch (rollbackError, rollbackStack) {
          _logEvent(
            level: 'error',
            message: 'Rollback of reading progress failed',
            error: rollbackError,
            stackTrace: rollbackStack,
          );
        }
        rethrow;
      }
      return true;
    });
  }

  // --- Growth State ---

  UserGrowthState getGrowthState({String? goalId}) {
    final resolvedId = goalId ?? ReadingGoal.defaultOneYearGoalId;
    final direct = _growthBox.get(resolvedId);
    if (direct != null) return direct;
    if (resolvedId == ReadingGoal.defaultOneYearGoalId) {
      return _growthBox.get(_defaultKey) ?? const UserGrowthState();
    }
    return const UserGrowthState();
  }

  Map<String, UserGrowthState> getAllGrowthStates() {
    final result = <String, UserGrowthState>{};
    for (final goal in getGoals()) {
      result[goal.id] = getGrowthState(goalId: goal.id);
    }
    return result;
  }

  Future<void> saveGrowthState(UserGrowthState state, {String? goalId}) {
    return runSerialized(() async {
      final resolvedId = goalId ?? ReadingGoal.defaultOneYearGoalId;
      await _growthBox.put(resolvedId, state);
      if (resolvedId == ReadingGoal.defaultOneYearGoalId) {
        await _growthBox.put(_defaultKey, state);
      }
    });
  }

  Future<void> resetGoalGrowthState(String goalId) {
    return runSerialized(() async {
      const fresh = UserGrowthState();
      await _growthBox.put(goalId, fresh);
      if (goalId == ReadingGoal.defaultOneYearGoalId) {
        await _growthBox.put(_defaultKey, fresh);
      }
    });
  }

  Future<void> clearChaptersAndProgressForGoal({
    required Set<String> chapterKeys,
    required Set<String> assignmentIds,
  }) {
    return runSerialized(() async {
      if (chapterKeys.isNotEmpty) {
        await unmarkChaptersRead(chapterKeys);
      }
      final toDelete = <String>[];
      final toUpdate = <String, ReadingProgress>{};
      for (final entry in _progressBox.toMap().entries) {
        final key = entry.key;
        final progress = entry.value;
        if (key is! String) continue;
        final matchesAssignment = assignmentIds.contains(progress.assignmentId);
        final remainingChapters = progress.readChapters
            .where((ch) => !chapterKeys.contains(ch))
            .toList(growable: false);
        if (matchesAssignment ||
            (progress.readChapters.isNotEmpty &&
                remainingChapters.length < progress.readChapters.length)) {
          if (remainingChapters.isEmpty) {
            toDelete.add(key);
          } else {
            toUpdate[key] = progress.copyWith(
              completed: false,
              readChapters: remainingChapters,
            );
          }
        }
      }
      if (toDelete.isNotEmpty) {
        await _progressBox.deleteAll(toDelete);
      }
      if (toUpdate.isNotEmpty) {
        await _progressBox.putAll(toUpdate);
      }
    });
  }

  // --- Milestones / Achievements ---

  List<GrowthMilestone> getMilestones() {
    final list = _milestonesBox.values.toList();
    list.sort((a, b) => a.requiredSessions.compareTo(b.requiredSessions));
    return list;
  }

  Future<void> saveMilestone(GrowthMilestone milestone) {
    return runSerialized(() async {
      if (!_milestonesBox.containsKey(milestone.id)) {
        await _milestonesBox.put(milestone.id, milestone);
      }
    });
  }

  // --- Streak History ---

  List<StreakRecord> getStreakRecords() {
    final list = _streakBox.values.toList();
    list.sort((a, b) => b.endDateKey.compareTo(a.endDateKey));
    return list;
  }

  Future<void> saveStreakRecord(StreakRecord record) {
    return runSerialized(() => _streakBox.put(record.id, record));
  }

  // --- Reading History ---

  List<ReadingHistory> getReadingHistory() {
    final list = _historyBox.values.toList();
    list.sort((a, b) => b.localDateKey.compareTo(a.localDateKey));
    return list;
  }

  // --- Bookmarks ---

  List<Bookmark> getBookmarks() {
    final list = _bookmarksBox.values.toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  bool isBookmarked(String assignmentId) =>
      _bookmarksBox.containsKey(assignmentId);

  Future<bool> toggleBookmark({
    required String assignmentId,
    required String label,
    String note = '',
  }) {
    return runSerialized(() async {
      if (_bookmarksBox.containsKey(assignmentId)) {
        await _bookmarksBox.delete(assignmentId);
        return false;
      }
      await _bookmarksBox.put(
        assignmentId,
        Bookmark(
          id: assignmentId,
          assignmentId: assignmentId,
          label: label,
          createdAt: DateTime.now(),
          note: note,
        ),
      );
      return true;
    });
  }

  Future<void> deleteBookmark(String assignmentId) {
    return runSerialized(() => _bookmarksBox.delete(assignmentId));
  }

  // --- Reflections ---

  List<Reflection> getReflections() {
    final list = _reflectionsBox.values.toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  Reflection? getReflectionForAssignment(String assignmentId) =>
      _reflectionsBox.get(assignmentId);

  Future<void> saveReflection({
    required String assignmentId,
    required String content,
  }) {
    return runSerialized(() async {
      final trimmed = content.trim();
      if (trimmed.isEmpty) {
        await _reflectionsBox.delete(assignmentId);
        return;
      }
      final now = DateTime.now();
      final existing = _reflectionsBox.get(assignmentId);
      await _reflectionsBox.put(
        assignmentId,
        Reflection(
          id: assignmentId,
          assignmentId: assignmentId,
          content: trimmed,
          createdAt: existing?.createdAt ?? now,
          updatedAt: now,
        ),
      );
    });
  }

  Future<void> deleteReflection(String assignmentId) {
    return runSerialized(() => _reflectionsBox.delete(assignmentId));
  }

  // --- Reset Reading Plan (preserves lifetime achievements and stats) ---

  Future<void> resetReadingPlanProgress() {
    return runSerialized(() async {
      await _progressBox.clear();
      await _chapterProgressBox.clear();
      final settings = getSettings();
      await _settingsBox.put(
        _defaultKey,
        settings.copyWith(
          clearLastOpenedAssignment: true,
          lastOpenedAssignmentByGoal: const {},
        ),
      );
    });
  }

  // --- Data Export ---

  String exportAllUserDataJson() {
    final growthByGoal = getAllGrowthStates();
    final payload = {
      'app': 'Mustard Seed',
      'bundleId': 'com.marvinaquino.mustardseed.app',
      'schemaVersion': HiveMigrationRunner.currentSchemaVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'profile': getProfile().toJson(),
      'settings': getSettings().toJson(),
      'growthState': getGrowthState().toJson(),
      'goals': getGoals().map((e) => e.toJson()).toList(),
      'growthStatesByGoal': {
        for (final entry in growthByGoal.entries)
          entry.key: entry.value.toJson(),
      },
      'chapterProgress': getChapterProgressMap(),
      'readingProgress': _progressBox.values.map((e) => e.toJson()).toList(),
      'readingHistory': getReadingHistory().map((e) => e.toJson()).toList(),
      'milestones': getMilestones().map((e) => e.toJson()).toList(),
      'streakHistory': getStreakRecords().map((e) => e.toJson()).toList(),
      'bookmarks': getBookmarks().map((e) => e.toJson()).toList(),
      'reflections': getReflections().map((e) => e.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  // --- Data Restore ---

  /// Parses and strictly validates [jsonString] in memory without modifying Hive.
  /// Throws [BackupValidationException] (a [FormatException]) on invalid input.
  BackupPayload parseBackupJson(String jsonString) {
    try {
      return BackupPayload.fromJsonString(jsonString);
    } on FormatException catch (error, stackTrace) {
      _logEvent(
        level: 'warn',
        message: 'Backup JSON validation failed',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    } on Error catch (error, stackTrace) {
      _logEvent(
        level: 'warn',
        message: 'Backup JSON validation failed with runtime error',
        error: error,
        stackTrace: stackTrace,
      );
      throw const BackupValidationException(
        'Selected file could not be parsed as a valid backup.',
      );
    }
  }

  /// Replaces all 11 local Hive user data boxes with a validated [payload].
  /// Snapshots existing box entries before clearing so any write failure rolls back.
  Future<void> restoreAllUserData(BackupPayload payload) {
    return runSerialized(() async {
      final snapshot = _captureSnapshot();

      try {
        await Future.wait([
          _profileBox.clear(),
          _settingsBox.clear(),
          _growthBox.clear(),
          _progressBox.clear(),
          _historyBox.clear(),
          _milestonesBox.clear(),
          _streakBox.clear(),
          _bookmarksBox.clear(),
          _reflectionsBox.clear(),
          _goalsBox.clear(),
          _chapterProgressBox.clear(),
        ]);

        final restoredGoals = <ReadingGoal>[...payload.goals];
        if (!restoredGoals.any(
          (g) => g.id == ReadingGoal.defaultOneYearGoalId,
        )) {
          restoredGoals.insert(
            0,
            ReadingGoal.defaultOneYear(createdAt: payload.profile.createdAt),
          );
        }

        // Ensure at least one active goal exists (unarchive default goal if all were archived).
        var activeRestoredGoals = restoredGoals
            .where((g) => g.isActive)
            .toList(growable: false);
        if (activeRestoredGoals.isEmpty) {
          final defaultIdx = restoredGoals.indexWhere(
            (g) => g.id == ReadingGoal.defaultOneYearGoalId,
          );
          if (defaultIdx != -1) {
            restoredGoals[defaultIdx] = restoredGoals[defaultIdx].copyWith(
              clearArchivedAt: true,
            );
            activeRestoredGoals = [restoredGoals[defaultIdx]];
          }
        }

        // Ensure restored profile points to an existing, non-archived goal.
        final hasValidActiveGoal = activeRestoredGoals.any(
          (g) => g.id == payload.profile.activeGoalId,
        );
        final resolvedActiveGoalId = hasValidActiveGoal
            ? payload.profile.activeGoalId
            : (activeRestoredGoals.isNotEmpty
                  ? activeRestoredGoals.first.id
                  : ReadingGoal.defaultOneYearGoalId);
        final restoredProfile =
            resolvedActiveGoalId == payload.profile.activeGoalId
            ? payload.profile
            : payload.profile.copyWith(activeGoalId: resolvedActiveGoalId);

        // Backfill per-goal resume map when restoring a v1 backup.
        final restoredSettings =
            (payload.settings.lastOpenedAssignmentByGoal.isEmpty &&
                payload.settings.lastOpenedAssignmentId != null &&
                payload.settings.lastOpenedAssignmentId!.isNotEmpty)
            ? payload.settings.copyWith(
                lastOpenedAssignmentByGoal: {
                  ReadingGoal.defaultOneYearGoalId:
                      payload.settings.lastOpenedAssignmentId!,
                },
              )
            : payload.settings;

        final growthEntries = <String, UserGrowthState>{
          ...payload.growthStatesByGoal,
        };
        growthEntries.putIfAbsent(
          ReadingGoal.defaultOneYearGoalId,
          () => payload.growthState,
        );
        growthEntries[_defaultKey] =
            growthEntries[ReadingGoal.defaultOneYearGoalId] ??
            payload.growthState;

        // Backfill chapterProgress when restoring a v1 backup.
        final restoredChapters = <String, int>{...payload.chapterProgress};
        if (restoredChapters.isEmpty && payload.readingProgress.isNotEmpty) {
          final completedIds = {
            for (final p in payload.readingProgress)
              if (p.completed) p.assignmentId,
          };
          final psalm119BothDone =
              completedIds.contains(GoalPlanResolver.psalm119Part1Id) &&
              completedIds.contains(GoalPlanResolver.psalm119Part2Id);
          final psalm119Key = ReadingProgress.chapterKey('Psalms', 119);
          for (final p in payload.readingProgress) {
            final isSplitPsalm =
                p.assignmentId == GoalPlanResolver.psalm119Part1Id ||
                p.assignmentId == GoalPlanResolver.psalm119Part2Id;
            for (final ch in p.readChapters) {
              if (isSplitPsalm && ch == psalm119Key && !psalm119BothDone) {
                continue;
              }
              restoredChapters.putIfAbsent(
                ch,
                () => p.completedAt.millisecondsSinceEpoch,
              );
            }
          }
        }

        await Future.wait([
          _profileBox.put(_defaultKey, restoredProfile),
          _settingsBox.put(_defaultKey, restoredSettings),
          _growthBox.putAll(growthEntries),
          _goalsBox.putAll({for (final g in restoredGoals) g.id: g}),
          if (restoredChapters.isNotEmpty)
            _chapterProgressBox.putAll(restoredChapters),
          if (payload.readingProgress.isNotEmpty)
            _progressBox.putAll({
              for (final item in payload.readingProgress) item.assignmentId: item,
            }),
          if (payload.readingHistory.isNotEmpty)
            _historyBox.putAll({
              for (final item in payload.readingHistory) item.localDateKey: item,
            }),
          if (payload.milestones.isNotEmpty)
            _milestonesBox.putAll({
              for (final item in payload.milestones) item.id: item,
            }),
          if (payload.streakHistory.isNotEmpty)
            _streakBox.putAll({
              for (final item in payload.streakHistory) item.id: item,
            }),
          if (payload.bookmarks.isNotEmpty)
            _bookmarksBox.putAll({
              for (final item in payload.bookmarks) item.assignmentId: item,
            }),
          if (payload.reflections.isNotEmpty)
            _reflectionsBox.putAll({
              for (final item in payload.reflections) item.assignmentId: item,
            }),
        ]);

        developer.log(
          jsonEncode({
            'timestamp': DateTime.now().toUtc().toIso8601String(),
            'level': 'info',
            'message': 'Local user data restored from backup',
            'schemaVersion': payload.schemaVersion,
            'goalsCount': restoredGoals.length,
            'chapterProgressCount': restoredChapters.length,
            'progressCount': payload.readingProgress.length,
            'historyCount': payload.readingHistory.length,
            'milestonesCount': payload.milestones.length,
            'streaksCount': payload.streakHistory.length,
            'bookmarksCount': payload.bookmarks.length,
            'reflectionsCount': payload.reflections.length,
          }),
          name: 'HiveUserDataRepository',
        );
      } catch (error, stackTrace) {
        _logEvent(
          level: 'error',
          message: 'Failed to restore local user data to Hive; rolling back',
          error: error,
          stackTrace: stackTrace,
        );
        try {
          await _restoreSnapshot(snapshot);
        } catch (rollbackError, rollbackStack) {
          _logEvent(
            level: 'error',
            message: 'Rollback after failed restore also failed',
            error: rollbackError,
            stackTrace: rollbackStack,
          );
        }
        rethrow;
      }
    });
  }

  /// Validates [jsonString] completely before clearing and repopulating all 11 Hive boxes.
  Future<void> importAllUserDataJson(String jsonString) async {
    final payload = parseBackupJson(jsonString);
    await restoreAllUserData(payload);
  }

  static void _logEvent({
    required String level,
    required String message,
    required Object error,
    required StackTrace stackTrace,
  }) {
    developer.log(
      jsonEncode({
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'level': level,
        'message': message,
        'errorType': error.runtimeType.toString(),
        'errorMessage': error.toString(),
      }),
      name: 'HiveUserDataRepository',
      error: error,
      stackTrace: stackTrace,
    );
  }
}

class _HiveBoxesSnapshot {
  const _HiveBoxesSnapshot({
    required this.profile,
    required this.settings,
    required this.growth,
    required this.progress,
    required this.history,
    required this.milestones,
    required this.streaks,
    required this.bookmarks,
    required this.reflections,
    required this.goals,
    required this.chapterProgress,
  });

  final Map<dynamic, UserProfile> profile;
  final Map<dynamic, UserSettings> settings;
  final Map<dynamic, UserGrowthState> growth;
  final Map<dynamic, ReadingProgress> progress;
  final Map<dynamic, ReadingHistory> history;
  final Map<dynamic, GrowthMilestone> milestones;
  final Map<dynamic, StreakRecord> streaks;
  final Map<dynamic, Bookmark> bookmarks;
  final Map<dynamic, Reflection> reflections;
  final Map<dynamic, ReadingGoal> goals;
  final Map<dynamic, int> chapterProgress;
}
