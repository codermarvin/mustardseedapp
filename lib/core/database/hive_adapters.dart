import 'package:hive_ce/hive.dart';

import '../../features/goals/domain/entities/reading_goal.dart';
import 'hive_models.dart';

/// Stable Hive TypeAdapter IDs. Never reuse or renumber once released.
abstract final class HiveTypeIds {
  static const int userProfile = 1;
  static const int userSettings = 2;
  static const int readingProgress = 3;
  // Tombstone: HiveTypeIds.readingSession = 4 (removed; keep ID 4 reserved, never reuse).
  static const int readingHistory = 5;
  static const int userGrowthState = 6;
  static const int growthMilestone = 7;
  static const int streakRecord = 8;
  static const int bookmark = 9;
  static const int reflection = 10;
  static const int readingGoal = 11;
}

/// Registers all Mustard Seed Hive TypeAdapters idempotently.
void registerHiveAdapters() {
  if (!Hive.isAdapterRegistered(HiveTypeIds.userProfile)) {
    Hive.registerAdapter(UserProfileAdapter());
  }
  if (!Hive.isAdapterRegistered(HiveTypeIds.userSettings)) {
    Hive.registerAdapter(UserSettingsAdapter());
  }
  if (!Hive.isAdapterRegistered(HiveTypeIds.readingProgress)) {
    Hive.registerAdapter(ReadingProgressAdapter());
  }
  if (!Hive.isAdapterRegistered(HiveTypeIds.readingHistory)) {
    Hive.registerAdapter(ReadingHistoryAdapter());
  }
  if (!Hive.isAdapterRegistered(HiveTypeIds.userGrowthState)) {
    Hive.registerAdapter(UserGrowthStateAdapter());
  }
  if (!Hive.isAdapterRegistered(HiveTypeIds.growthMilestone)) {
    Hive.registerAdapter(GrowthMilestoneAdapter());
  }
  if (!Hive.isAdapterRegistered(HiveTypeIds.streakRecord)) {
    Hive.registerAdapter(StreakRecordAdapter());
  }
  if (!Hive.isAdapterRegistered(HiveTypeIds.bookmark)) {
    Hive.registerAdapter(BookmarkAdapter());
  }
  if (!Hive.isAdapterRegistered(HiveTypeIds.reflection)) {
    Hive.registerAdapter(ReflectionAdapter());
  }
  if (!Hive.isAdapterRegistered(HiveTypeIds.readingGoal)) {
    Hive.registerAdapter(ReadingGoalAdapter());
  }
}

class UserProfileAdapter extends TypeAdapter<UserProfile> {
  @override
  final int typeId = HiveTypeIds.userProfile;

  @override
  UserProfile read(BinaryReader reader) {
    final fields = reader.readMap().cast<int, dynamic>();
    final createdAtMs = fields[2] as int?;
    return UserProfile(
      id: fields[0] as String? ?? 'default',
      displayName: fields[1] as String? ?? 'Reader',
      createdAt: createdAtMs != null
          ? DateTime.fromMillisecondsSinceEpoch(createdAtMs)
          : DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      onboardingCompleted: fields[3] as bool? ?? false,
      selectedPlanId: fields[4] as String? ?? 'sbr_one_year',
      activeGoalId:
          (fields[5] as String?)?.trim().isNotEmpty == true
              ? fields[5] as String
              : ReadingGoal.defaultOneYearGoalId,
    );
  }

  @override
  void write(BinaryWriter writer, UserProfile obj) {
    writer.writeMap({
      0: obj.id,
      1: obj.displayName,
      2: obj.createdAt.millisecondsSinceEpoch,
      3: obj.onboardingCompleted,
      4: obj.selectedPlanId,
      5: obj.activeGoalId,
    });
  }
}

class UserSettingsAdapter extends TypeAdapter<UserSettings> {
  @override
  final int typeId = HiveTypeIds.userSettings;

  @override
  UserSettings read(BinaryReader reader) {
    final fields = reader.readMap().cast<int, dynamic>();
    final lastReviewPromptMs = fields[11] as int?;
    final snoozedUntilMs = fields[13] as int?;
    return UserSettings(
      themeMode: fields[0] as String? ?? 'system',
      readingFontSize: (fields[1] as num?)?.toDouble() ?? 18.0,
      remindersEnabled: fields[2] as bool? ?? false,
      reminderHour: fields[3] as int? ?? 7,
      reminderMinute: fields[4] as int? ?? 30,
      preferEmbeddedReader: fields[5] as bool? ?? true,
      lastOpenedAssignmentId: fields[6] as String?,
      reminderSnoozeEnabled: fields[7] as bool? ?? true,
      reminderSnoozeMinutes: (fields[8] as int? ?? 30).clamp(5, 180),
      dismissedReminderDateKey: fields[9] as String?,
      reviewPromptCount: (fields[10] as int? ?? 0).clamp(0, 1000),
      lastReviewPromptAt: lastReviewPromptMs != null
          ? DateTime.fromMillisecondsSinceEpoch(lastReviewPromptMs)
          : null,
      hasTappedStoreReview: fields[12] as bool? ?? false,
      reminderSnoozedUntil: snoozedUntilMs != null
          ? DateTime.fromMillisecondsSinceEpoch(snoozedUntilMs)
          : null,
      analyticsEnabled: fields[14] as bool? ?? true,
      bibleLanguageCode: fields[15] as String? ?? 'E',
      bibleLanguageName: fields[16] as String? ?? 'English',
      bibleLanguageLocale: fields[17] as String? ?? 'en',
      bibleLanguageRsconf: fields[18] as String? ?? 'r1',
      bibleLanguageLib: fields[19] as String? ?? 'lp-e',
      bibleVersionId: fields[20] as String? ?? 'nwt',
      lastOpenedAssignmentByGoal: _readStringMap(fields[21]),
      recentBibleLanguageCodes: _readStringList(fields[22]),
    );
  }

  static List<String> _readStringList(Object? raw) {
    if (raw is! List) return const [];
    final result = <String>[];
    for (final item in raw) {
      if (item is String && item.trim().isNotEmpty) {
        result.add(item);
      }
    }
    return List<String>.unmodifiable(result);
  }

  static Map<String, String> _readStringMap(Object? raw) {
    if (raw is! Map) return const {};
    final result = <String, String>{};
    for (final entry in raw.entries) {
      if (entry.key is String && entry.value is String) {
        result[entry.key as String] = entry.value as String;
      }
    }
    return Map<String, String>.unmodifiable(result);
  }

  @override
  void write(BinaryWriter writer, UserSettings obj) {
    writer.writeMap({
      0: obj.themeMode,
      1: obj.readingFontSize,
      2: obj.remindersEnabled,
      3: obj.reminderHour,
      4: obj.reminderMinute,
      5: obj.preferEmbeddedReader,
      6: obj.lastOpenedAssignmentId,
      7: obj.reminderSnoozeEnabled,
      8: obj.reminderSnoozeMinutes,
      9: obj.dismissedReminderDateKey,
      10: obj.reviewPromptCount,
      11: obj.lastReviewPromptAt?.millisecondsSinceEpoch,
      12: obj.hasTappedStoreReview,
      13: obj.reminderSnoozedUntil?.millisecondsSinceEpoch,
      14: obj.analyticsEnabled,
      15: obj.bibleLanguageCode,
      16: obj.bibleLanguageName,
      17: obj.bibleLanguageLocale,
      18: obj.bibleLanguageRsconf,
      19: obj.bibleLanguageLib,
      20: obj.bibleVersionId,
      21: obj.lastOpenedAssignmentByGoal,
      22: obj.recentBibleLanguageCodes,
    });
  }
}

class ReadingProgressAdapter extends TypeAdapter<ReadingProgress> {
  @override
  final int typeId = HiveTypeIds.readingProgress;

  @override
  ReadingProgress read(BinaryReader reader) {
    final fields = reader.readMap().cast<int, dynamic>();
    return ReadingProgress(
      planId: fields[0] as String? ?? 'sbr_one_year',
      assignmentId: fields[1] as String? ?? '',
      completed: fields[2] as bool? ?? false,
      completedAt: DateTime.fromMillisecondsSinceEpoch(
        fields[3] as int? ?? DateTime.now().millisecondsSinceEpoch,
      ),
      chaptersCount: fields[4] as int? ?? 0,
      readChapters:
          (fields[5] as List?)?.whereType<String>().toList(growable: false) ??
          const [],
    );
  }

  @override
  void write(BinaryWriter writer, ReadingProgress obj) {
    writer.writeMap({
      0: obj.planId,
      1: obj.assignmentId,
      2: obj.completed,
      3: obj.completedAt.millisecondsSinceEpoch,
      4: obj.chaptersCount,
      5: obj.readChapters,
    });
  }
}

class ReadingHistoryAdapter extends TypeAdapter<ReadingHistory> {
  @override
  final int typeId = HiveTypeIds.readingHistory;

  @override
  ReadingHistory read(BinaryReader reader) {
    final fields = reader.readMap().cast<int, dynamic>();
    return ReadingHistory(
      localDateKey: fields[0] as String? ?? '',
      sessionIds:
          (fields[1] as List?)?.whereType<String>().toList(growable: false) ??
          const [],
      totalChapters: fields[2] as int? ?? 0,
    );
  }

  @override
  void write(BinaryWriter writer, ReadingHistory obj) {
    writer.writeMap({
      0: obj.localDateKey,
      1: obj.sessionIds,
      2: obj.totalChapters,
    });
  }
}

class UserGrowthStateAdapter extends TypeAdapter<UserGrowthState> {
  @override
  final int typeId = HiveTypeIds.userGrowthState;

  @override
  UserGrowthState read(BinaryReader reader) {
    final fields = reader.readMap().cast<int, dynamic>();
    final lastAtMs = fields[7] as int?;
    return UserGrowthState(
      stageIndex: fields[0] as int? ?? 0,
      conditionIndex: fields[1] as int? ?? 0,
      currentStreak: fields[2] as int? ?? 0,
      longestStreak: fields[3] as int? ?? 0,
      lifetimeSessions: fields[4] as int? ?? 0,
      lifetimeChapters: fields[5] as int? ?? 0,
      lastCompletedDateKey: fields[6] as String?,
      lastCompletedAt: lastAtMs != null
          ? DateTime.fromMillisecondsSinceEpoch(lastAtMs)
          : null,
      unlockedMilestoneIds:
          (fields[8] as List?)?.whereType<String>().toList(growable: false) ??
          const [],
    );
  }

  @override
  void write(BinaryWriter writer, UserGrowthState obj) {
    writer.writeMap({
      0: obj.stageIndex,
      1: obj.conditionIndex,
      2: obj.currentStreak,
      3: obj.longestStreak,
      4: obj.lifetimeSessions,
      5: obj.lifetimeChapters,
      6: obj.lastCompletedDateKey,
      7: obj.lastCompletedAt?.millisecondsSinceEpoch,
      8: obj.unlockedMilestoneIds,
    });
  }
}

class GrowthMilestoneAdapter extends TypeAdapter<GrowthMilestone> {
  @override
  final int typeId = HiveTypeIds.growthMilestone;

  @override
  GrowthMilestone read(BinaryReader reader) {
    final fields = reader.readMap().cast<int, dynamic>();
    return GrowthMilestone(
      id: fields[0] as String? ?? '',
      title: fields[1] as String? ?? '',
      description: fields[2] as String? ?? '',
      requiredSessions: fields[3] as int? ?? 0,
      achievedAt: DateTime.fromMillisecondsSinceEpoch(
        fields[4] as int? ?? DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  @override
  void write(BinaryWriter writer, GrowthMilestone obj) {
    writer.writeMap({
      0: obj.id,
      1: obj.title,
      2: obj.description,
      3: obj.requiredSessions,
      4: obj.achievedAt.millisecondsSinceEpoch,
    });
  }
}

class StreakRecordAdapter extends TypeAdapter<StreakRecord> {
  @override
  final int typeId = HiveTypeIds.streakRecord;

  @override
  StreakRecord read(BinaryReader reader) {
    final fields = reader.readMap().cast<int, dynamic>();
    return StreakRecord(
      id: fields[0] as String? ?? '',
      startDateKey: fields[1] as String? ?? '',
      endDateKey: fields[2] as String? ?? '',
      lengthDays: fields[3] as int? ?? 0,
    );
  }

  @override
  void write(BinaryWriter writer, StreakRecord obj) {
    writer.writeMap({
      0: obj.id,
      1: obj.startDateKey,
      2: obj.endDateKey,
      3: obj.lengthDays,
    });
  }
}

class BookmarkAdapter extends TypeAdapter<Bookmark> {
  @override
  final int typeId = HiveTypeIds.bookmark;

  @override
  Bookmark read(BinaryReader reader) {
    final fields = reader.readMap().cast<int, dynamic>();
    return Bookmark(
      id: fields[0] as String? ?? '',
      assignmentId: fields[1] as String? ?? '',
      label: fields[2] as String? ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        fields[3] as int? ?? DateTime.now().millisecondsSinceEpoch,
      ),
      note: fields[4] as String? ?? '',
    );
  }

  @override
  void write(BinaryWriter writer, Bookmark obj) {
    writer.writeMap({
      0: obj.id,
      1: obj.assignmentId,
      2: obj.label,
      3: obj.createdAt.millisecondsSinceEpoch,
      4: obj.note,
    });
  }
}

class ReflectionAdapter extends TypeAdapter<Reflection> {
  @override
  final int typeId = HiveTypeIds.reflection;

  @override
  Reflection read(BinaryReader reader) {
    final fields = reader.readMap().cast<int, dynamic>();
    return Reflection(
      id: fields[0] as String? ?? '',
      assignmentId: fields[1] as String? ?? '',
      content: fields[2] as String? ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        fields[3] as int? ?? DateTime.now().millisecondsSinceEpoch,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        fields[4] as int? ?? DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  @override
  void write(BinaryWriter writer, Reflection obj) {
    writer.writeMap({
      0: obj.id,
      1: obj.assignmentId,
      2: obj.content,
      3: obj.createdAt.millisecondsSinceEpoch,
      4: obj.updatedAt.millisecondsSinceEpoch,
    });
  }
}

class ReadingGoalAdapter extends TypeAdapter<ReadingGoal> {
  @override
  final int typeId = HiveTypeIds.readingGoal;

  @override
  ReadingGoal read(BinaryReader reader) {
    final fields = reader.readMap().cast<int, dynamic>();
    final createdAtMs = fields[7] as int?;
    final archivedAtMs = fields[8] as int?;
    return ReadingGoal(
      id: fields[0] as String? ?? ReadingGoal.defaultOneYearGoalId,
      title: fields[1] as String? ?? ReadingGoal.defaultOneYearTitle,
      sourceType: GoalSourceType.fromId(fields[2] as String?),
      orderedItemIds:
          (fields[3] as List?)?.whereType<String>().toList(growable: false) ??
          const [],
      chaptersPerDay: (fields[4] as int? ?? ReadingGoal.defaultChaptersPerDay)
          .clamp(ReadingGoal.minChaptersPerDay, ReadingGoal.maxChaptersPerDay),
      plantSpeciesId: fields[5] as String? ?? 'mustard_seed',
      colorId: fields[6] as String? ?? 'forest_sage',
      createdAt: createdAtMs != null
          ? DateTime.fromMillisecondsSinceEpoch(createdAtMs)
          : DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      archivedAt: archivedAtMs != null
          ? DateTime.fromMillisecondsSinceEpoch(archivedAtMs)
          : null,
      sortOrder: fields[9] as int? ?? 0,
      isDefault: fields[10] as bool? ?? false,
    );
  }

  @override
  void write(BinaryWriter writer, ReadingGoal obj) {
    writer.writeMap({
      0: obj.id,
      1: obj.title,
      2: obj.sourceType.id,
      3: obj.orderedItemIds,
      4: obj.chaptersPerDay,
      5: obj.plantSpeciesId,
      6: obj.colorId,
      7: obj.createdAt.millisecondsSinceEpoch,
      8: obj.archivedAt?.millisecondsSinceEpoch,
      9: obj.sortOrder,
      10: obj.isDefault,
    });
  }
}
