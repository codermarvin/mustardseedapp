import 'dart:convert';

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

  Map<String, ReadingProgress> getAllReadingProgress() {
    final result = <String, ReadingProgress>{};
    for (final entry in _progressBox.toMap().entries) {
      final key = entry.key.toString();
      result[key] = entry.value;
    }
    return result;
  }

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

  /// Persists completion for [assignmentId]. Returns false if already completed
  /// to enforce duplicate completion prevention.
  Future<bool> markAssignmentCompleted({
    required String planId,
    required String assignmentId,
    required int chaptersCount,
    required DateTime completedAt,
    required String localDateKey,
  }) async {
    if (assignmentId.trim().isEmpty || chaptersCount <= 0) {
      return false;
    }
    if (isAssignmentCompleted(assignmentId)) {
      return false;
    }

    final progress = ReadingProgress(
      planId: planId,
      assignmentId: assignmentId,
      completed: true,
      completedAt: completedAt,
      chaptersCount: chaptersCount,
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
}
