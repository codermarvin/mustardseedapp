/// Local user profile persisted in Hive (no account or cloud login required).
class UserProfile {
  const UserProfile({
    required this.id,
    required this.displayName,
    required this.createdAt,
    required this.onboardingCompleted,
    required this.selectedPlanId,
  });

  final String id;
  final String displayName;
  final DateTime createdAt;
  final bool onboardingCompleted;
  final String selectedPlanId;

  UserProfile copyWith({
    String? displayName,
    bool? onboardingCompleted,
    String? selectedPlanId,
  }) =>
      UserProfile(
        id: id,
        displayName: displayName ?? this.displayName,
        createdAt: createdAt,
        onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
        selectedPlanId: selectedPlanId ?? this.selectedPlanId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'displayName': displayName,
        'createdAt': createdAt.toIso8601String(),
        'onboardingCompleted': onboardingCompleted,
        'selectedPlanId': selectedPlanId,
      };
}

/// Local user preferences persisted in Hive.
class UserSettings {
  const UserSettings({
    this.themeMode = 'system', // 'system' | 'light' | 'dark'
    this.readingFontSize = 18.0,
    this.remindersEnabled = false,
    this.reminderHour = 7,
    this.reminderMinute = 30,
    this.preferEmbeddedReader = true,
    this.lastOpenedAssignmentId,
  });

  final String themeMode;
  final double readingFontSize;
  final bool remindersEnabled;
  final int reminderHour;
  final int reminderMinute;
  final bool preferEmbeddedReader;
  final String? lastOpenedAssignmentId;

  UserSettings copyWith({
    String? themeMode,
    double? readingFontSize,
    bool? remindersEnabled,
    int? reminderHour,
    int? reminderMinute,
    bool? preferEmbeddedReader,
    String? lastOpenedAssignmentId,
    bool clearLastOpenedAssignment = false,
  }) =>
      UserSettings(
        themeMode: themeMode ?? this.themeMode,
        readingFontSize: readingFontSize ?? this.readingFontSize,
        remindersEnabled: remindersEnabled ?? this.remindersEnabled,
        reminderHour: reminderHour ?? this.reminderHour,
        reminderMinute: reminderMinute ?? this.reminderMinute,
        preferEmbeddedReader: preferEmbeddedReader ?? this.preferEmbeddedReader,
        lastOpenedAssignmentId: clearLastOpenedAssignment
            ? null
            : (lastOpenedAssignmentId ?? this.lastOpenedAssignmentId),
      );

  Map<String, dynamic> toJson() => {
        'themeMode': themeMode,
        'readingFontSize': readingFontSize,
        'remindersEnabled': remindersEnabled,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
        'preferEmbeddedReader': preferEmbeddedReader,
        'lastOpenedAssignmentId': lastOpenedAssignmentId,
      };
}

/// Records completion status of a single schedule assignment referenced by ID.
class ReadingProgress {
  const ReadingProgress({
    required this.planId,
    required this.assignmentId,
    required this.completed,
    required this.completedAt,
    required this.chaptersCount,
  });

  final String planId;
  final String assignmentId;
  final bool completed;
  final DateTime completedAt;
  final int chaptersCount;

  Map<String, dynamic> toJson() => {
        'planId': planId,
        'assignmentId': assignmentId,
        'completed': completed,
        'completedAt': completedAt.toIso8601String(),
        'chaptersCount': chaptersCount,
      };
}

/// Individual completed Bible reading session event.
class ReadingSession {
  const ReadingSession({
    required this.id,
    required this.planId,
    required this.assignmentId,
    required this.completedAt,
    required this.chaptersRead,
    required this.localDateKey,
  });

  final String id;
  final String planId;
  final String assignmentId;
  final DateTime completedAt;
  final int chaptersRead;

  /// Local calendar date string `YYYY-MM-DD` for timezone-safe streak calculation.
  final String localDateKey;

  Map<String, dynamic> toJson() => {
        'id': id,
        'planId': planId,
        'assignmentId': assignmentId,
        'completedAt': completedAt.toIso8601String(),
        'chaptersRead': chaptersRead,
        'localDateKey': localDateKey,
      };
}

/// Aggregated reading history summary stored per calendar date (`YYYY-MM-DD`).
class ReadingHistory {
  const ReadingHistory({
    required this.localDateKey,
    required this.sessionIds,
    required this.totalChapters,
  });

  final String localDateKey;
  final List<String> sessionIds;
  final int totalChapters;

  Map<String, dynamic> toJson() => {
        'localDateKey': localDateKey,
        'sessionIds': sessionIds,
        'totalChapters': totalChapters,
      };
}

/// Persistent growth and wilting state for the user's mustard seed plant.
class UserGrowthState {
  const UserGrowthState({
    this.stageIndex = 0,
    this.conditionIndex = 0,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.lifetimeSessions = 0,
    this.lifetimeChapters = 0,
    this.lastCompletedDateKey,
    this.lastCompletedAt,
    this.unlockedMilestoneIds = const [],
  });

  /// 0..6 corresponding to GrowthStage enum.
  final int stageIndex;

  /// 0..3 corresponding to PlantCondition enum (healthy, thirsty, drooping, dormant).
  final int conditionIndex;

  final int currentStreak;
  final int longestStreak;
  final int lifetimeSessions;
  final int lifetimeChapters;
  final String? lastCompletedDateKey;
  final DateTime? lastCompletedAt;
  final List<String> unlockedMilestoneIds;

  UserGrowthState copyWith({
    int? stageIndex,
    int? conditionIndex,
    int? currentStreak,
    int? longestStreak,
    int? lifetimeSessions,
    int? lifetimeChapters,
    String? lastCompletedDateKey,
    DateTime? lastCompletedAt,
    List<String>? unlockedMilestoneIds,
  }) =>
      UserGrowthState(
        stageIndex: stageIndex ?? this.stageIndex,
        conditionIndex: conditionIndex ?? this.conditionIndex,
        currentStreak: currentStreak ?? this.currentStreak,
        longestStreak: longestStreak ?? this.longestStreak,
        lifetimeSessions: lifetimeSessions ?? this.lifetimeSessions,
        lifetimeChapters: lifetimeChapters ?? this.lifetimeChapters,
        lastCompletedDateKey: lastCompletedDateKey ?? this.lastCompletedDateKey,
        lastCompletedAt: lastCompletedAt ?? this.lastCompletedAt,
        unlockedMilestoneIds: unlockedMilestoneIds ?? this.unlockedMilestoneIds,
      );

  Map<String, dynamic> toJson() => {
        'stageIndex': stageIndex,
        'conditionIndex': conditionIndex,
        'currentStreak': currentStreak,
        'longestStreak': longestStreak,
        'lifetimeSessions': lifetimeSessions,
        'lifetimeChapters': lifetimeChapters,
        'lastCompletedDateKey': lastCompletedDateKey,
        'lastCompletedAt': lastCompletedAt?.toIso8601String(),
        'unlockedMilestoneIds': unlockedMilestoneIds,
      };
}

/// An achieved growth milestone persisted for lifetime history.
class GrowthMilestone {
  const GrowthMilestone({
    required this.id,
    required this.title,
    required this.description,
    required this.requiredSessions,
    required this.achievedAt,
  });

  final String id;
  final String title;
  final String description;
  final int requiredSessions;
  final DateTime achievedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'requiredSessions': requiredSessions,
        'achievedAt': achievedAt.toIso8601String(),
      };
}

/// Historical streak span record.
class StreakRecord {
  const StreakRecord({
    required this.id,
    required this.startDateKey,
    required this.endDateKey,
    required this.lengthDays,
  });

  final String id;
  final String startDateKey;
  final String endDateKey;
  final int lengthDays;

  Map<String, dynamic> toJson() => {
        'id': id,
        'startDateKey': startDateKey,
        'endDateKey': endDateKey,
        'lengthDays': lengthDays,
      };
}

/// User bookmark for a specific Bible reading assignment or book/chapter.
class Bookmark {
  const Bookmark({
    required this.id,
    required this.assignmentId,
    required this.label,
    required this.createdAt,
    this.note = '',
  });

  final String id;
  final String assignmentId;
  final String label;
  final DateTime createdAt;
  final String note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'assignmentId': assignmentId,
        'label': label,
        'createdAt': createdAt.toIso8601String(),
        'note': note,
      };
}

/// Personal reflection note tied to a reading assignment.
class Reflection {
  const Reflection({
    required this.id,
    required this.assignmentId,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String assignmentId;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'assignmentId': assignmentId,
        'content': content,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };
}
