import 'package:hive_ce/hive.dart';

import 'hive_models.dart';

/// Stable Hive TypeAdapter IDs. Never reuse or renumber once released.
abstract final class HiveTypeIds {
  static const int userProfile = 1;
  static const int userSettings = 2;
  static const int readingProgress = 3;
  static const int readingSession = 4;
  static const int readingHistory = 5;
  static const int userGrowthState = 6;
  static const int growthMilestone = 7;
  static const int streakRecord = 8;
  static const int bookmark = 9;
  static const int reflection = 10;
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
  if (!Hive.isAdapterRegistered(HiveTypeIds.readingSession)) {
    Hive.registerAdapter(ReadingSessionAdapter());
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
}

class UserProfileAdapter extends TypeAdapter<UserProfile> {
  @override
  final int typeId = HiveTypeIds.userProfile;

  @override
  UserProfile read(BinaryReader reader) {
    final fields = reader.readMap().cast<int, dynamic>();
    return UserProfile(
      id: fields[0] as String? ?? 'default',
      displayName: fields[1] as String? ?? 'Reader',
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        fields[2] as int? ?? DateTime.now().millisecondsSinceEpoch,
      ),
      onboardingCompleted: fields[3] as bool? ?? false,
      selectedPlanId: fields[4] as String? ?? 'sbr_one_year',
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
    });
  }
}

class UserSettingsAdapter extends TypeAdapter<UserSettings> {
  @override
  final int typeId = HiveTypeIds.userSettings;

  @override
  UserSettings read(BinaryReader reader) {
    final fields = reader.readMap().cast<int, dynamic>();
    return UserSettings(
      themeMode: fields[0] as String? ?? 'system',
      readingFontSize: (fields[1] as num?)?.toDouble() ?? 18.0,
      remindersEnabled: fields[2] as bool? ?? false,
      reminderHour: fields[3] as int? ?? 7,
      reminderMinute: fields[4] as int? ?? 30,
      preferEmbeddedReader: fields[5] as bool? ?? true,
      lastOpenedAssignmentId: fields[6] as String?,
    );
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
    });
  }
}

class ReadingSessionAdapter extends TypeAdapter<ReadingSession> {
  @override
  final int typeId = HiveTypeIds.readingSession;

  @override
  ReadingSession read(BinaryReader reader) {
    final fields = reader.readMap().cast<int, dynamic>();
    return ReadingSession(
      id: fields[0] as String? ?? '',
      planId: fields[1] as String? ?? 'sbr_one_year',
      assignmentId: fields[2] as String? ?? '',
      completedAt: DateTime.fromMillisecondsSinceEpoch(
        fields[3] as int? ?? DateTime.now().millisecondsSinceEpoch,
      ),
      chaptersRead: fields[4] as int? ?? 0,
      localDateKey: fields[5] as String? ?? '',
    );
  }

  @override
  void write(BinaryWriter writer, ReadingSession obj) {
    writer.writeMap({
      0: obj.id,
      1: obj.planId,
      2: obj.assignmentId,
      3: obj.completedAt.millisecondsSinceEpoch,
      4: obj.chaptersRead,
      5: obj.localDateKey,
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
      sessionIds: (fields[1] as List?)?.cast<String>() ?? const [],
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
      unlockedMilestoneIds: (fields[8] as List?)?.cast<String>() ?? const [],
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
