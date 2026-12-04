import 'dart:convert';
import 'dart:developer' as developer;

import 'package:hive_ce/hive.dart';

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

  Future<void> saveProfile(UserProfile profile) async {
    await _profileBox.put(_defaultKey, profile);
  }

  // --- Settings ---

  UserSettings getSettings() {
    return _settingsBox.get(_defaultKey) ?? const UserSettings();
  }

  Future<void> saveSettings(UserSettings settings) async {
    await _settingsBox.put(_defaultKey, settings);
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

  /// Toggles whether [chapterKey] is marked read for [assignmentId].
  /// Returns the new read state (`true` if marked read, `false` if unmarked).
  /// Completed assignments keep all chapters read.
  Future<bool> toggleChapterRead({
    required String planId,
    required String assignmentId,
    required String chapterKey,
    required int totalChapters,
  }) async {
    if (assignmentId.trim().isEmpty || chapterKey.trim().isEmpty) {
      return false;
    }

    final existing = _progressBox.get(assignmentId);
    if (existing != null && existing.completed) {
      return true;
    }

    final updated = <String>{...?existing?.readChapters};
    final bool isNowRead;
    if (updated.contains(chapterKey)) {
      updated.remove(chapterKey);
      isNowRead = false;
    } else {
      updated.add(chapterKey);
      isNowRead = true;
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
  }) async {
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
    return true;
  }

  // --- Growth State ---

  UserGrowthState getGrowthState() {
    return _growthBox.get(_defaultKey) ?? const UserGrowthState();
  }

  Future<void> saveGrowthState(UserGrowthState state) async {
    await _growthBox.put(_defaultKey, state);
  }

  // --- Milestones / Achievements ---

  List<GrowthMilestone> getMilestones() {
    final list = _milestonesBox.values.toList();
    list.sort((a, b) => a.requiredSessions.compareTo(b.requiredSessions));
    return list;
  }

  Future<void> saveMilestone(GrowthMilestone milestone) async {
    if (!_milestonesBox.containsKey(milestone.id)) {
      await _milestonesBox.put(milestone.id, milestone);
    }
  }

  // --- Streak History ---

  List<StreakRecord> getStreakRecords() {
    final list = _streakBox.values.toList();
    list.sort((a, b) => b.endDateKey.compareTo(a.endDateKey));
    return list;
  }

  Future<void> saveStreakRecord(StreakRecord record) async {
    await _streakBox.put(record.id, record);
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
  }) async {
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
  }

  Future<void> deleteBookmark(String assignmentId) async {
    await _bookmarksBox.delete(assignmentId);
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
  }) async {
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
  }

  Future<void> deleteReflection(String assignmentId) async {
    await _reflectionsBox.delete(assignmentId);
  }

  // --- Reset Reading Plan (preserves lifetime achievements and stats) ---

  Future<void> resetReadingPlanProgress() async {
    await _progressBox.clear();
    final settings = getSettings();
    await saveSettings(settings.copyWith(clearLastOpenedAssignment: true));
  }

  // --- Data Export ---

  String exportAllUserDataJson() {
    final payload = {
      'app': 'Mustard Seed',
      'bundleId': 'com.marvinaquino.mustardseed.app',
      'schemaVersion': HiveMigrationRunner.currentSchemaVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'profile': getProfile().toJson(),
      'settings': getSettings().toJson(),
      'growthState': getGrowthState().toJson(),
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
    }
  }

  /// Replaces all 9 local Hive user data boxes with a validated [payload].
  /// Snapshots existing box entries before clearing so any write failure rolls back.
  Future<void> restoreAllUserData(BackupPayload payload) async {
    final prevProfile = Map<dynamic, UserProfile>.from(_profileBox.toMap());
    final prevSettings = Map<dynamic, UserSettings>.from(_settingsBox.toMap());
    final prevGrowth = Map<dynamic, UserGrowthState>.from(_growthBox.toMap());
    final prevProgress = Map<dynamic, ReadingProgress>.from(_progressBox.toMap());
    final prevHistory = Map<dynamic, ReadingHistory>.from(_historyBox.toMap());
    final prevMilestones = Map<dynamic, GrowthMilestone>.from(_milestonesBox.toMap());
    final prevStreaks = Map<dynamic, StreakRecord>.from(_streakBox.toMap());
    final prevBookmarks = Map<dynamic, Bookmark>.from(_bookmarksBox.toMap());
    final prevReflections = Map<dynamic, Reflection>.from(_reflectionsBox.toMap());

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
      ]);

      await Future.wait([
        _profileBox.put(_defaultKey, payload.profile),
        _settingsBox.put(_defaultKey, payload.settings),
        _growthBox.put(_defaultKey, payload.growthState),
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
        ]);
        await Future.wait([
          if (prevProfile.isNotEmpty) _profileBox.putAll(prevProfile),
          if (prevSettings.isNotEmpty) _settingsBox.putAll(prevSettings),
          if (prevGrowth.isNotEmpty) _growthBox.putAll(prevGrowth),
          if (prevProgress.isNotEmpty) _progressBox.putAll(prevProgress),
          if (prevHistory.isNotEmpty) _historyBox.putAll(prevHistory),
          if (prevMilestones.isNotEmpty) _milestonesBox.putAll(prevMilestones),
          if (prevStreaks.isNotEmpty) _streakBox.putAll(prevStreaks),
          if (prevBookmarks.isNotEmpty) _bookmarksBox.putAll(prevBookmarks),
          if (prevReflections.isNotEmpty) _reflectionsBox.putAll(prevReflections),
        ]);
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
  }

  /// Validates [jsonString] completely before clearing and repopulating all 9 Hive boxes.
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
