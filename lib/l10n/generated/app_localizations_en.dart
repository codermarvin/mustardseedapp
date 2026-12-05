// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Mustard Seed';

  @override
  String get appNameUppercase => 'MUSTARD SEED';

  @override
  String get appTagline => 'Start small. Grow steadily. Stay rooted.';

  @override
  String get appLogoSemanticLabel => 'Mustard Seed logo';

  @override
  String get appIconSemanticLabel => 'Mustard Seed app icon';

  @override
  String appVersionTitle(String version) {
    return 'Mustard Seed v$version';
  }

  @override
  String get navGarden => 'Garden';

  @override
  String get navGardenTooltip => 'Garden home dashboard';

  @override
  String get navRead => 'Read';

  @override
  String get navReadTooltip => 'Read today\'s Scripture assignment';

  @override
  String get navPlan => 'Plan';

  @override
  String get navPlanTooltip => 'One-year Bible reading plan';

  @override
  String get navGrowth => 'Growth';

  @override
  String get navGrowthTooltip => 'Growth timeline and milestones';

  @override
  String get settingsTooltip => 'Settings';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonCompleted => 'Completed';

  @override
  String get commonCompleting => 'Completing...';

  @override
  String get commonRead => 'Read';

  @override
  String get commonListen => 'Listen';

  @override
  String get commonWatch => 'Watch';

  @override
  String commonDayNumber(int day) {
    return 'Day $day';
  }

  @override
  String commonDaysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String commonDaysShort(int count) {
    return '${count}d';
  }

  @override
  String commonChaptersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chapters',
      one: '1 chapter',
    );
    return '$_temp0';
  }

  @override
  String commonErrorMessage(String error) {
    return 'Error: $error';
  }

  @override
  String get commonOpenSettings => 'Open Settings';

  @override
  String streakSemanticLabel(String label) {
    return 'Current reading streak: $label';
  }

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingAfternoon => 'Good afternoon';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String greetingWithName(String greeting, String name) {
    return '$greeting, $name';
  }

  @override
  String get homeLoadingLabel => 'Tending your garden...';

  @override
  String get homeLoadErrorTitle => 'Unable to load reading schedule';

  @override
  String homeResumeDayTitle(int day, String title) {
    return 'Resume Day $day: $title';
  }

  @override
  String get homeVerseLinkError =>
      'Could not open wol.jw.org link. Check your browser settings.';

  @override
  String get homeAudioLinkError =>
      'Could not open external audio Bible link. Check your browser settings.';

  @override
  String get homeVideoLinkError =>
      'Could not open external sign-language Bible link. Check your browser settings.';

  @override
  String get homeReadingAlreadyCompleted =>
      'This reading is already completed.';

  @override
  String homeReminderSnoozed(String duration) {
    return 'Reminder snoozed for $duration.';
  }

  @override
  String get homeReminderSnoozeFailed => 'Could not snooze reminder.';

  @override
  String get homeReminderDismissedToday => 'Reminder dismissed for today.';

  @override
  String get homeActiveReminderTitle => 'Reading reminder is active';

  @override
  String homeActiveReminderBody(String interval) {
    return 'Snoozes every $interval until you complete today\'s reading or dismiss it.';
  }

  @override
  String get homeDismissToday => 'Dismiss today';

  @override
  String homeSnoozeAction(String interval) {
    return 'Snooze $interval';
  }

  @override
  String durationMinutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String durationHoursLong(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String durationHoursShort(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hrs',
      one: '1 hr',
    );
    return '$_temp0';
  }

  @override
  String dailyReadingOverline(int day) {
    return 'TODAY\'S READING · DAY $day';
  }

  @override
  String get historicalOverviewTooltip => 'Historical overview (Red Diamond)';

  @override
  String get chronologicalOverviewTooltip =>
      'Chronological overview (Blue Dot)';

  @override
  String get historicalOverviewLabel => 'Historical Overview';

  @override
  String get chronologicalOverviewLabel => 'Chronological Overview';

  @override
  String get continueReadingButton => 'Continue Reading';

  @override
  String get markReadingCompletedButton => 'Mark Reading Completed';

  @override
  String gardenStageOfTotal(int current, int total) {
    return 'Stage $current of $total';
  }

  @override
  String gardenNextStage(String stageTitle) {
    return 'Next stage: $stageTitle';
  }

  @override
  String get gardenFullCanopy => 'Full canopy growth';

  @override
  String get gardenStatStreak => 'Streak';

  @override
  String get gardenStatBest => 'Best';

  @override
  String get gardenStatChapters => 'Chapters';

  @override
  String plantCanvasSemanticLabel(
    String stageTitle,
    int percent,
    String conditionLabel,
  ) {
    return '$stageTitle illustration ($percent% stage growth), status: $conditionLabel';
  }

  @override
  String get weeklyProgressDefaultTitle => 'This Week';

  @override
  String weeklyProgressCount(int completed) {
    return '$completed / 7 days';
  }

  @override
  String weeklyProgressDayCompleted(String dateKey) {
    return '$dateKey: completed reading';
  }

  @override
  String weeklyProgressDayNone(String dateKey) {
    return '$dateKey: no reading recorded';
  }

  @override
  String get weekdayMondayShort => 'M';

  @override
  String get weekdayTuesdayShort => 'T';

  @override
  String get weekdayWednesdayShort => 'W';

  @override
  String get weekdayThursdayShort => 'T';

  @override
  String get weekdayFridayShort => 'F';

  @override
  String get weekdaySaturdayShort => 'S';

  @override
  String get weekdaySundayShort => 'S';

  @override
  String get readingProgressTitle => 'One-Year Schedule Progress';

  @override
  String readingProgressDaysRatio(int completed, int total) {
    return '$completed / $total days';
  }

  @override
  String readingProgressSummary(String percent, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lifetime sessions',
      one: '1 lifetime session',
    );
    return '$percent% complete · $_temp0';
  }

  @override
  String get scriptureReflectionOverline => 'SCRIPTURE REFLECTION';

  @override
  String get scriptureSourceDomain => 'wol.jw.org';

  @override
  String celebrationStageUpgraded(String stageTitle) {
    return 'Your seed grew to $stageTitle!';
  }

  @override
  String get celebrationPlantRestored => 'Your plant is restored!';

  @override
  String get celebrationGardenNourished => 'Your garden is nourished';

  @override
  String celebrationSummary(String assignmentTitle, int streak) {
    return 'Completed $assignmentTitle · $streak day streak';
  }

  @override
  String celebrationMilestoneUnlocked(String title) {
    return 'Milestone Unlocked: $title';
  }

  @override
  String get achievementUnlocked => 'Unlocked';

  @override
  String get chapterNavStart => 'Start';

  @override
  String get chapterNavEnd => 'End';

  @override
  String get planScreenTitle => 'Reading Plan';

  @override
  String get planLoadingLabel => 'Loading reading schedule...';

  @override
  String get planLoadErrorTitle => 'Error loading schedule';

  @override
  String get planFilterAll => 'All';

  @override
  String get planFilterUnfinished => 'Unfinished';

  @override
  String get planFilterCompleted => 'Completed';

  @override
  String get planFilterHistorical => 'Historical';

  @override
  String get planFilterChronological => 'Chronological';

  @override
  String get planFilterBookmarked => 'Bookmarks';

  @override
  String planProgressBarSummary(String percent, int done, int total) {
    return '$percent% complete · $done/$total days';
  }

  @override
  String get planJumpToToday => 'Jump to Today';

  @override
  String planEmptyFilterTitle(String filter) {
    return 'No readings match \"$filter\" yet.';
  }

  @override
  String get planEmptyFilterMessage =>
      'Try another filter or complete a daily reading to see it here.';

  @override
  String get planShowAllReadings => 'Show All Readings';

  @override
  String planSectionSubtitle(int done, int total, int firstDay, int lastDay) {
    return '$done / $total completed · Days $firstDay–$lastDay';
  }

  @override
  String planSectionPercent(int percent) {
    return '$percent%';
  }

  @override
  String get planUpNextBadge => 'Up next';

  @override
  String get readTabLoadingLabel => 'Preparing today\'s reading...';

  @override
  String get readTabLoadErrorTitle => 'Unable to load reading';

  @override
  String get readTabNoAssignmentTitle => 'No reading assignment available';

  @override
  String get readTabNoAssignmentMessage =>
      'Open the Plan tab to explore the one-year schedule.';

  @override
  String get readingDetailLoadingLabel => 'Opening Scripture assignment...';

  @override
  String get readingDetailAppBarFallback => 'Reading';

  @override
  String get readingDetailNotFoundTitle => 'Reading Not Found';

  @override
  String get readingDetailUnavailableTitle => 'Assignment unavailable';

  @override
  String get readingDetailUnavailableMessage =>
      'This assignment could not be found.';

  @override
  String readingDetailDayOfTotal(int day, int total) {
    return 'Day $day of $total';
  }

  @override
  String get readingDetailRemoveBookmark => 'Remove Bookmark';

  @override
  String get readingDetailAddBookmark => 'Add Bookmark';

  @override
  String get readingDetailToggleTheme => 'Toggle Light/Dark Theme';

  @override
  String get readingDetailExternalLinkError =>
      'Could not open Bible link in external browser.';

  @override
  String get readingDetailAlreadyCompleted => 'Already completed.';

  @override
  String readingDetailCompletedPrefix(String title) {
    return 'Completed $title!';
  }

  @override
  String get readingDetailRestoredSuffix => 'Your plant is restored!';

  @override
  String readingDetailReachedStageSuffix(String stageTitle) {
    return 'Reached $stageTitle!';
  }

  @override
  String get readingDetailChaptersHeader => 'Chapters in This Assignment';

  @override
  String readingDetailChaptersReadCount(int read, int total) {
    return '$read/$total read';
  }

  @override
  String get readingDetailCopyrightNotice =>
      'Scripture text and audio open directly from Watchtower Online Library (wol.jw.org / jw.org) to respect copyright.';

  @override
  String get readingDetailReadingCompleted => 'Reading Completed';

  @override
  String get readingDetailCompleteAndNourish =>
      'Complete Reading & Nourish Seed';

  @override
  String chapterChipReadTooltip(String book, int chapter) {
    return '$book $chapter read';
  }

  @override
  String chapterChipMarkUnreadTooltip(String book, int chapter) {
    return 'Mark $book $chapter unread';
  }

  @override
  String chapterChipMarkReadTooltip(String book, int chapter) {
    return 'Mark $book $chapter read';
  }

  @override
  String chapterChipOpenWolTooltip(String book, int chapter) {
    return 'Open $book $chapter on WOL';
  }

  @override
  String chapterChipLabel(int chapter) {
    return 'Ch $chapter';
  }

  @override
  String get reflectionTitle => 'Personal Reflection';

  @override
  String get reflectionHint =>
      'Write or dictate a private thought or takeaway (auto-saved locally)...';

  @override
  String get reflectionUndoTooltip => 'Undo';

  @override
  String get reflectionRedoTooltip => 'Redo';

  @override
  String get reflectionStartDictationTooltip => 'Start dictation';

  @override
  String get reflectionStopDictationTooltip => 'Stop dictation';

  @override
  String get reflectionDictateButton => 'Dictate';

  @override
  String get reflectionStopButton => 'Stop';

  @override
  String get reflectionStatusListening => 'Listening...';

  @override
  String get reflectionStatusSaving => 'Saving...';

  @override
  String get reflectionStatusSaved => 'Saved';

  @override
  String get reflectionDictationUnavailable =>
      'Speech dictation is unavailable or microphone permission was denied.';

  @override
  String reflectionDictationStopped(String message) {
    return 'Dictation stopped: $message';
  }

  @override
  String webviewLoadError(String description) {
    return 'Unable to load online Bible resource ($description). You can still track your reading offline.';
  }

  @override
  String get webviewChapterReadTooltip => 'Chapter read';

  @override
  String get webviewMarkChapterUnreadTooltip => 'Mark chapter unread';

  @override
  String get webviewMarkChapterReadTooltip => 'Mark chapter read';

  @override
  String webviewMarkedReadSnackBar(String book, int chapter) {
    return 'Marked $book $chapter as read.';
  }

  @override
  String webviewMarkedUnreadSnackBar(String book, int chapter) {
    return 'Marked $book $chapter as unread.';
  }

  @override
  String get webviewOpenExternal => 'Open in External Browser';

  @override
  String get growthScreenTitle => 'Growth & Milestones';

  @override
  String get growthLifetimePreserved =>
      'Lifetime growth is always preserved — even when streaks pause.';

  @override
  String growthNextMilestone(String title) {
    return 'Next milestone: $title';
  }

  @override
  String growthSessionsProgress(int current, int required) {
    return '$current/$required sessions';
  }

  @override
  String get growthMetricSessions => 'Sessions';

  @override
  String get growthMetricChapters => 'Chapters';

  @override
  String get growthMetricStreak => 'Streak';

  @override
  String get growthMetricLongest => 'Longest';

  @override
  String get growthConsistencyTitle => 'Reading Consistency';

  @override
  String get growthTimelineTitle => 'Growth Timeline';

  @override
  String get growthCurrentBadge => 'Current';

  @override
  String growthStageMinSessions(int count) {
    return '$count+';
  }

  @override
  String get growthMilestonesTitle => 'Milestones & Achievements';

  @override
  String get growthRecentActivityTitle => 'Recent Reading Activity';

  @override
  String growthRecentActivityTrailing(int sessions, int chapters) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions sessions',
      one: '1 session',
    );
    return '$_temp0 · $chapters ch';
  }

  @override
  String get onboardingIntroBody =>
      'Every completed Bible reading nourishes your mustard seed into a flourishing tree. No accounts, no pressure, and your lifetime progress is always preserved.';

  @override
  String get onboardingGetStarted => 'Get Started';

  @override
  String get onboardingRestoreBackup => 'Restore from backup';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingBack => 'Back';

  @override
  String onboardingStepProgress(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get onboardingGrowthTitle => 'How Your Garden Grows';

  @override
  String get onboardingGrowthSubtitle =>
      'Every completed reading nourishes your plant through 7 botanical stages. Tap a stage to preview your journey.';

  @override
  String get onboardingBibleSetupTitle => 'Your Bible & Greeting';

  @override
  String get onboardingBibleSetupSubtitle =>
      'Choose how you prefer to read Scripture. You can change these anytime in Settings.';

  @override
  String get onboardingNameLabel => 'Your Name (Optional)';

  @override
  String get onboardingNameHint => 'What should we call you?';

  @override
  String get onboardingNameHelper =>
      'Stored only on this device for your Garden greeting.';

  @override
  String get onboardingReminderStepTitle => 'Stay Rooted Gently';

  @override
  String get onboardingReminderStepSubtitle =>
      'Set an optional local reminder at a calm moment in your day. No account or cloud required.';

  @override
  String get onboardingReminderPresetMorning => 'Morning';

  @override
  String get onboardingReminderPresetMidday => 'Midday';

  @override
  String get onboardingReminderPresetEvening => 'Evening';

  @override
  String get onboardingReminderPresetCustom => 'Custom';

  @override
  String get onboardingFeaturePlanTitle => 'One-Year Bible Reading Plan';

  @override
  String get onboardingFeaturePlanSubtitle =>
      '364 daily assignments covering all 66 books and 1,189 chapters, bundled offline.';

  @override
  String get onboardingFeatureGraceTitle => 'Grace Over Guilt';

  @override
  String get onboardingFeatureGraceSubtitle =>
      'Grow through 7 botanical stages and milestones. Missed days never erase lifetime growth.';

  @override
  String get onboardingFeaturePrivacyTitle => 'Private & Offline-First';

  @override
  String get onboardingFeaturePrivacySubtitle =>
      'No sign-up and no cloud required. Your notes stay on your device; anonymous usage analytics can be turned off in Settings.';

  @override
  String get onboardingReminderTitle => 'Gentle Daily Reminder';

  @override
  String get onboardingReminderSubtitle =>
      'Optional local notification (skip or change anytime)';

  @override
  String get onboardingReminderTime => 'Reminder Time';

  @override
  String get onboardingPlantButton => 'Plant Your Seed';

  @override
  String get onboardingPlantingButton => 'Planting...';

  @override
  String get onboardingSkipReminders => 'Skip reminders and begin';

  @override
  String get onboardingPermissionDenied =>
      'Notification permission denied. You can enable daily reminders later in Settings.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionAppearance => 'Appearance';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsSectionDailyReminder => 'Daily Reminder';

  @override
  String get settingsGentleReminderTitle => 'Gentle Daily Reminder';

  @override
  String get settingsGentleReminderSubtitle =>
      'Local notification on this device only';

  @override
  String get settingsReminderTime => 'Reminder Time';

  @override
  String get settingsSnoozeTitle => 'Snooze Until Completed';

  @override
  String get settingsSnoozeSubtitle =>
      'Repeat gently until you complete today\'s reading or dismiss it';

  @override
  String get settingsSnoozeInterval => 'Snooze Interval';

  @override
  String get settingsSendTestNotificationTitle => 'Send Test Notification';

  @override
  String get settingsSendTestNotificationSubtitle =>
      'Verify local notifications appear on this device';

  @override
  String get settingsTestNotificationSent => 'Test notification sent.';

  @override
  String get settingsTestNotificationFailed =>
      'Could not send test notification. Please enable notifications in system settings.';

  @override
  String get settingsPermissionDenied =>
      'Notification permission denied. Please enable notifications in system settings.';

  @override
  String get settingsSectionReadingPreferences => 'Reading Preferences';

  @override
  String get settingsBibleVersionTitle => 'Bible Version';

  @override
  String get settingsBibleVersionSubtitle =>
      'Translation used when opening Scripture on wol.jw.org';

  @override
  String get settingsBibleVersionPickerTitle => 'Select Bible Version';

  @override
  String get settingsBibleVersionAllLanguages => 'All available languages';

  @override
  String get settingsBibleVersionEnglishOnly => 'English only';

  @override
  String settingsBibleVersionUpdated(String version) {
    return 'Bible version set to $version.';
  }

  @override
  String settingsBibleVersionUpdatedWithEnglishReset(String version) {
    return 'Bible version set to $version. Language reset to English.';
  }

  @override
  String get settingsBibleLanguageTitle => 'Bible Language';

  @override
  String get settingsBibleLanguageSubtitle =>
      'Language used when opening Scripture on wol.jw.org & jw.org';

  @override
  String get settingsBibleLanguagePickerTitle => 'Select Bible Language';

  @override
  String settingsBibleLanguageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count languages',
      one: '1 language',
    );
    return '$_temp0';
  }

  @override
  String settingsBibleLanguageFilteredCount(int filtered, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total languages',
      one: '1 language',
    );
    return '$filtered of $_temp0';
  }

  @override
  String get settingsBibleLanguageSearchHint => 'Search languages...';

  @override
  String get settingsBibleLanguageLoading =>
      'Loading languages from wol.jw.org...';

  @override
  String get settingsBibleLanguageEmpty => 'No languages match your search.';

  @override
  String settingsBibleLanguageEnglishOnlyNotice(String version) {
    return '$version is available in English only.';
  }

  @override
  String settingsBibleLanguageUpdated(String language) {
    return 'Bible language set to $language.';
  }

  @override
  String get settingsPreferEmbeddedTitle => 'Open Bible inside app (WebView)';

  @override
  String get settingsPreferEmbeddedSubtitle =>
      'Restricted to trusted wol.jw.org & jw.org HTTPS pages. Turn off to always use your external browser.';

  @override
  String get settingsSectionLocalData => 'Local Data & Backup';

  @override
  String get settingsCreateBackupTitle => 'Create Backup';

  @override
  String get settingsCreateBackupSubtitle =>
      'Save your reading goals, progress, streaks, bookmarks, and reflections to a file';

  @override
  String get settingsRestoreBackupTitle => 'Restore Backup';

  @override
  String get settingsRestoreBackupSubtitle =>
      'Pick a saved backup file to restore your reading goals, progress, bookmarks, reflections, and settings';

  @override
  String get settingsManageGoalsTitle => 'Manage Reading Goals';

  @override
  String settingsManageGoalsSubtitle(int count) {
    return '$count active · Add, reorder, edit, archive, or reset goals';
  }

  @override
  String get settingsResetPlanTitle => 'Reset Reading Plan Checkmarks';

  @override
  String get settingsResetPlanSubtitle =>
      'Starts the 364-day checklist fresh while preserving your lifetime sessions and achievements';

  @override
  String get settingsSectionPrivacyAbout => 'Privacy & About';

  @override
  String get settingsPrivateOfflineTitle => 'Private & Offline-First';

  @override
  String get settingsPrivateOfflineSubtitle =>
      'No accounts and no cloud sync. Your reading schedule is bundled offline and your progress, bookmarks, and reflections stay on your device in Hive.';

  @override
  String get settingsAnalyticsTitle => 'Share Anonymous Usage Analytics';

  @override
  String get settingsAnalyticsSubtitle =>
      'Helps improve reading flows and reliability via Firebase Analytics. Never includes your reflections, bookmarks, or personal identity.';

  @override
  String get settingsRateAppTitle => 'Rate Mustard Seed';

  @override
  String get settingsRateAppSubtitleApple => 'Share a review on the App Store';

  @override
  String get settingsRateAppSubtitleAndroid => 'Share a review on Google Play';

  @override
  String get settingsRateAppSubtitleDefault =>
      'Share a review on the app store';

  @override
  String get settingsStoreListingError =>
      'Could not open the store listing on this device.';

  @override
  String settingsBackupSaved(String fileName) {
    return 'Backup saved as $fileName.';
  }

  @override
  String get settingsBackupExportError =>
      'Could not export backup file. Please try again.';

  @override
  String get settingsBackupOpenError =>
      'Could not open the selected backup file.';

  @override
  String get settingsBackupDefaultFileName => 'this backup';

  @override
  String get settingsRestoreDialogTitle => 'Restore Local Data?';

  @override
  String settingsRestoreDialogContent(String fileName) {
    return 'Restoring \"$fileName\" will replace all current local data on this device, including your reading goals, progress, streaks, milestones, bookmarks, reflections, and settings. This action cannot be undone.';
  }

  @override
  String get settingsRestoreDialogConfirm => 'Restore Data';

  @override
  String get settingsRestoreSuccess => 'Local data restored successfully.';

  @override
  String get settingsRestoreSuccessPermissionDenied =>
      'Local data restored. Notification permission was denied, so daily reminders were turned off.';

  @override
  String get settingsRestoreError =>
      'Could not restore local data from backup.';

  @override
  String get settingsResetDialogTitle => 'Reset Reading Plan?';

  @override
  String get settingsResetDialogContent =>
      'This clears your daily schedule checkmarks so you can read through the 1-year schedule again. Your lifetime sessions, chapters read, longest streak, and milestones remain safely preserved.';

  @override
  String get settingsResetDialogConfirm => 'Reset Plan';

  @override
  String get settingsResetSuccess =>
      'Reading plan reset. Lifetime achievements preserved.';

  @override
  String get settingsLoadSampleDataTitle => 'Load Sample Data';

  @override
  String get settingsLoadSampleDataSubtitle =>
      'Populate sample goals, reading progress, streaks, bookmarks, and reflections for testing';

  @override
  String get settingsLoadSampleDataDialogTitle => 'Load Sample Data?';

  @override
  String get settingsLoadSampleDataDialogContent =>
      'This will replace all current local data on this device with sample reading goals, progress, streaks, milestones, bookmarks, and reflections. This action cannot be undone.';

  @override
  String get settingsLoadSampleDataDialogConfirm => 'Load Sample Data';

  @override
  String get settingsLoadSampleDataSuccess => 'Sample data loaded.';

  @override
  String get settingsLoadSampleDataError => 'Could not load sample data.';

  @override
  String get stageMustardSeedTitle => 'Mustard Seed';

  @override
  String get stageMustardSeedSubtitle => 'Small beginnings hold quiet promise.';

  @override
  String get stageGerminatingSeedTitle => 'Germinating Seed';

  @override
  String get stageGerminatingSeedSubtitle =>
      'Roots are taking hold beneath the surface.';

  @override
  String get stageSproutTitle => 'Sprout';

  @override
  String get stageSproutSubtitle =>
      'First tender leaves reach toward the light.';

  @override
  String get stageYoungPlantTitle => 'Young Plant';

  @override
  String get stageYoungPlantSubtitle =>
      'Steady daily reading builds a strong stem.';

  @override
  String get stageGrowingPlantTitle => 'Growing Plant';

  @override
  String get stageGrowingPlantSubtitle =>
      'New branches unfold with calm consistency.';

  @override
  String get stageFlourishingPlantTitle => 'Flourishing Plant';

  @override
  String get stageFlourishingPlantSubtitle =>
      'Vibrant foliage and golden mustard blossoms.';

  @override
  String get stageMatureTreeTitle => 'Mature Tree';

  @override
  String get stageMatureTreeSubtitle =>
      'Deeply rooted, bearing shade and quiet strength.';

  @override
  String get conditionHealthyLabel => 'Nourished';

  @override
  String get conditionHealthyEncouragement =>
      'Your plant is well nourished and thriving.';

  @override
  String get conditionThirstyLabel => 'Slightly Thirsty';

  @override
  String get conditionThirstyEncouragement =>
      'A gentle reading today will refresh your plant.';

  @override
  String get conditionDroopingLabel => 'Drooping Leaves';

  @override
  String get conditionDroopingEncouragement =>
      'Your plant misses you. One reading restores its vitality.';

  @override
  String get conditionDormantLabel => 'Resting';

  @override
  String get conditionDormantEncouragement =>
      'Your roots are safe. Return whenever you are ready.';

  @override
  String get milestoneDay1Title => 'Seed Planted';

  @override
  String get milestoneDay1Description =>
      'Completed your first Bible reading session.';

  @override
  String get milestoneDay3Title => 'Germination';

  @override
  String get milestoneDay3Description => 'Completed 3 reading sessions.';

  @override
  String get milestoneDay7Title => 'First Leaves';

  @override
  String get milestoneDay7Description => 'Completed 7 reading sessions.';

  @override
  String get milestoneDay14Title => 'Stronger Sprout';

  @override
  String get milestoneDay14Description => 'Completed 14 reading sessions.';

  @override
  String get milestoneDay30Title => 'Young Plant';

  @override
  String get milestoneDay30Description => 'Completed 30 reading sessions.';

  @override
  String get milestoneDay60Title => 'Branches Develop';

  @override
  String get milestoneDay60Description => 'Completed 60 reading sessions.';

  @override
  String get milestoneDay90Title => 'Flourishing Plant';

  @override
  String get milestoneDay90Description => 'Completed 90 reading sessions.';

  @override
  String get milestoneDay180Title => 'Mature Plant';

  @override
  String get milestoneDay180Description => 'Completed 180 reading sessions.';

  @override
  String get milestoneDay365Title => 'Flourishing Tree';

  @override
  String get milestoneDay365Description =>
      'Completed 364+ reading sessions across the full schedule.';

  @override
  String get notificationChannelName => 'Daily Reading Reminder';

  @override
  String get notificationChannelDescription =>
      'Gentle daily reminder to nourish your Mustard Seed through Bible reading.';

  @override
  String get notificationActionSnooze => 'Snooze';

  @override
  String get notificationActionDismiss => 'Dismiss';

  @override
  String get notificationDailyTitle => 'Time to tend your Mustard Seed';

  @override
  String get notificationDailyBody =>
      'A calm moment of Bible reading awaits whenever you are ready.';

  @override
  String get notificationSnoozeTitle => 'Still time to tend your Mustard Seed';

  @override
  String get notificationSnoozeBody =>
      'Your scheduled Bible reading is waiting. Snooze or dismiss anytime.';

  @override
  String get notificationTestTitle => 'Mustard Seed Test Reminder';

  @override
  String get notificationTestBody =>
      'Your daily reading reminders are working properly.';

  @override
  String get onboardingSaveError =>
      'Could not save your onboarding preferences. Please try again.';

  @override
  String get readingCompleteError =>
      'Could not save reading completion. Please try again.';

  @override
  String get planLoadErrorMessage =>
      'Unable to load the reading schedule right now. Please try again.';

  @override
  String get reflectionSaveError =>
      'Could not save your reflection locally. Please try again.';

  @override
  String get settingsResetError =>
      'Could not reset the reading plan. Please try again.';

  @override
  String get settingsBibleLanguageLoadError =>
      'Could not load the full language list. Showing English only.';

  @override
  String get settingsBibleLanguageSaveError =>
      'Could not update Bible language. Please try again.';

  @override
  String get settingsBibleVersionSaveError =>
      'Could not update Bible version. Please try again.';

  @override
  String get settingsBackupErrorEmpty => 'The selected backup file is empty.';

  @override
  String get settingsBackupErrorTooLarge =>
      'The selected backup file exceeds the 10 MB size limit.';

  @override
  String get settingsBackupErrorInvalidJson =>
      'The selected file is not valid JSON.';

  @override
  String get settingsBackupErrorWrongApp =>
      'The selected file is not a Mustard Seed backup.';

  @override
  String get settingsBackupErrorInvalidFormat =>
      'The selected backup file is invalid or uses an unsupported format.';

  @override
  String get commonBack => 'Back';

  @override
  String get commonNext => 'Next';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonReset => 'Reset';

  @override
  String get commonRestore => 'Restore';

  @override
  String get commonArchive => 'Archive';

  @override
  String get commonRemove => 'Remove';

  @override
  String get commonPleaseTryAgain => 'Please try again.';

  @override
  String get growthScopeActiveGoal => 'Active Goal';

  @override
  String get growthScopeGarden => 'Garden';

  @override
  String get growthScopeGoals => 'Goals';

  @override
  String get growthWholeGardenTitle => 'Whole Garden Overview';

  @override
  String growthWholeGardenSummary(int chapters, int sessions, int streak) {
    return '$chapters unique chapters read · $sessions sessions · ${streak}d best streak';
  }

  @override
  String growthGoalArchivedLabel(String title) {
    return '$title (Archived)';
  }

  @override
  String get goalsScreenTitle => 'Reading Goals';

  @override
  String get goalsNewGoalButton => 'New Goal';

  @override
  String get goalsManageTooltip => 'Manage goals';

  @override
  String get goalsLoadingLabel => 'Loading goals...';

  @override
  String get goalsLoadErrorTitle => 'Unable to load goals';

  @override
  String goalsActiveSectionTitle(int count) {
    return 'Active Goals ($count)';
  }

  @override
  String goalsArchivedSectionTitle(int count) {
    return 'Archived Goals ($count)';
  }

  @override
  String get goalsActiveBadge => 'Active';

  @override
  String goalsCardProgressSummary(
    int done,
    int total,
    int streak,
    String stage,
  ) {
    return '$done of $total days · ${streak}d streak · $stage';
  }

  @override
  String get goalsSetAsActiveButton => 'Set as Active';

  @override
  String goalsProgressResetSnackBar(String title) {
    return 'Progress reset for \"$title\".';
  }

  @override
  String goalsDeleteDialogTitle(String title) {
    return 'Delete \"$title\"?';
  }

  @override
  String get goalsDeleteDialogContent =>
      'This removes the goal and its plant. Shared read chapters remain intact.';

  @override
  String goalResetDialogTitle(String title) {
    return 'Reset \"$title\"?';
  }

  @override
  String get goalResetDialogPrompt => 'Choose how you want to reset this goal:';

  @override
  String get goalResetPlantOnlyDescription =>
      '• Plant & streak only: Restarts this plant from a seed while keeping shared read chapters intact.';

  @override
  String get goalResetChaptersAndPlantDescription =>
      '• Chapters & plant: Clears this goal\'s chapters across all synced goals and resets this plant.';

  @override
  String goalResetOverlappingWarning(String goals) {
    return 'Clearing chapters will also update synced progress in: $goals.';
  }

  @override
  String get goalResetPlantOnlyButton => 'Plant & Streak Only';

  @override
  String get goalResetChaptersAndPlantButton => 'Chapters & Plant';

  @override
  String get goalBuilderEditTitle => 'Edit Goal';

  @override
  String get goalBuilderNewTitle => 'New Reading Goal';

  @override
  String get goalBuilderDefaultTitle => 'Custom Reading Goal';

  @override
  String get goalBuilderLoadErrorTitle => 'Unable to load schedule';

  @override
  String get goalBuilderStepReadings => '1. Readings';

  @override
  String get goalBuilderStepOrder => '2. Order';

  @override
  String get goalBuilderStepSeedColor => '3. Seed & Color';

  @override
  String goalBuilderSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String goalBuilderEstimateSummary(int chapters, int days) {
    return '$chapters chapters · $days days';
  }

  @override
  String get goalBuilderSaveChanges => 'Save Changes';

  @override
  String get goalBuilderPlantGoal => 'Plant Goal';

  @override
  String get goalBuilderNameLabel => 'Goal Name';

  @override
  String get goalBuilderNameHint =>
      'e.g., Prophets & Paul, or The Four Gospels';

  @override
  String get goalBuilderSourceSections => 'Plan Sections';

  @override
  String get goalBuilderSourceBooks => 'Bible Books';

  @override
  String get goalBuilderPickSectionsPrompt =>
      'Pick one or more reading plan sections:';

  @override
  String get goalBuilderDailyPaceTitle => 'Daily Pace';

  @override
  String goalBuilderChaptersPerDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chapters per day',
      one: '1 chapter per day',
    );
    return '$_temp0';
  }

  @override
  String get goalBuilderSearchBooksHint =>
      'Search Bible books (e.g., Matthew, Psalms)';

  @override
  String get goalBuilderFilterAllBooks => 'All (66)';

  @override
  String get goalBuilderFilterHebrewBooks => 'Hebrew (39)';

  @override
  String get goalBuilderFilterGreekBooks => 'Greek (27)';

  @override
  String goalBuilderReadingDaysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reading days',
      one: '1 reading day',
    );
    return '$_temp0';
  }

  @override
  String get goalBuilderOrderPrompt => 'Drag to set your reading order:';

  @override
  String get goalBuilderOrderCanonical => 'Canonical';

  @override
  String get goalBuilderOrderReverse => 'Reverse';

  @override
  String get goalBuilderChoosePlantTitle => 'Choose a Seed / Plant';

  @override
  String get goalBuilderAssignColorTitle => 'Assign Goal Color';

  @override
  String goalBuilderSuggestedTitleMore(String prefix, int remaining) {
    return '$prefix + $remaining more';
  }

  @override
  String get plantSpeciesMustardSeedName => 'Mustard Seed';

  @override
  String get plantSpeciesMustardSeedSubtitle =>
      'Grows from a tiny seed into a flourishing golden tree.';

  @override
  String get goalColorForestSage => 'Forest Sage';

  @override
  String get goalColorOliveGold => 'Olive Gold';

  @override
  String get goalColorTerracotta => 'Terracotta';

  @override
  String get goalColorDuskIndigo => 'Dusk Indigo';

  @override
  String get goalColorPlumBerry => 'Plum Berry';

  @override
  String get goalColorCedarTeal => 'Cedar Teal';

  @override
  String get goalColorWarmOchre => 'Warm Ochre';

  @override
  String get goalColorMossSlate => 'Moss Slate';
}
