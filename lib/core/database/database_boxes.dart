/// Centralized Hive box names for local user data persistence.
///
/// Static Bible reading schedule data lives exclusively in bundled JSON
/// (`assets/data/bible_reading_schedule.json`) and is never stored here.
abstract final class DatabaseBoxes {
  static const String schemaMeta = 'schema_meta';
  static const String userProfile = 'user_profile';
  static const String userSettings = 'user_settings';
  static const String readingProgress = 'reading_progress';
  static const String readingHistory = 'reading_history';
  static const String growthState = 'growth_state';
  static const String streakHistory = 'streak_history';
  static const String achievements = 'achievements';
  static const String bookmarks = 'bookmarks';
  static const String reflections = 'reflections';
  static const String readingGoals = 'reading_goals';
  static const String chapterProgress = 'chapter_progress';

  static const List<String> allBoxNames = [
    schemaMeta,
    userProfile,
    userSettings,
    readingProgress,
    readingHistory,
    growthState,
    streakHistory,
    achievements,
    bookmarks,
    reflections,
    readingGoals,
    chapterProgress,
  ];
}
