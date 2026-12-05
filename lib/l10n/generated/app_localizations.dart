import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Mustard Seed'**
  String get appName;

  /// No description provided for @appNameUppercase.
  ///
  /// In en, this message translates to:
  /// **'MUSTARD SEED'**
  String get appNameUppercase;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Start small. Grow steadily. Stay rooted.'**
  String get appTagline;

  /// No description provided for @appLogoSemanticLabel.
  ///
  /// In en, this message translates to:
  /// **'Mustard Seed logo'**
  String get appLogoSemanticLabel;

  /// No description provided for @appIconSemanticLabel.
  ///
  /// In en, this message translates to:
  /// **'Mustard Seed app icon'**
  String get appIconSemanticLabel;

  /// No description provided for @appVersionTitle.
  ///
  /// In en, this message translates to:
  /// **'Mustard Seed v{version}'**
  String appVersionTitle(String version);

  /// No description provided for @navGarden.
  ///
  /// In en, this message translates to:
  /// **'Garden'**
  String get navGarden;

  /// No description provided for @navGardenTooltip.
  ///
  /// In en, this message translates to:
  /// **'Garden home dashboard'**
  String get navGardenTooltip;

  /// No description provided for @navRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get navRead;

  /// No description provided for @navReadTooltip.
  ///
  /// In en, this message translates to:
  /// **'Read today\'s Scripture assignment'**
  String get navReadTooltip;

  /// No description provided for @navPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get navPlan;

  /// No description provided for @navPlanTooltip.
  ///
  /// In en, this message translates to:
  /// **'One-year Bible reading plan'**
  String get navPlanTooltip;

  /// No description provided for @navGrowth.
  ///
  /// In en, this message translates to:
  /// **'Growth'**
  String get navGrowth;

  /// No description provided for @navGrowthTooltip.
  ///
  /// In en, this message translates to:
  /// **'Growth timeline and milestones'**
  String get navGrowthTooltip;

  /// No description provided for @settingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTooltip;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @commonCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get commonCompleted;

  /// No description provided for @commonCompleting.
  ///
  /// In en, this message translates to:
  /// **'Completing...'**
  String get commonCompleting;

  /// No description provided for @commonRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get commonRead;

  /// No description provided for @commonListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get commonListen;

  /// No description provided for @commonWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get commonWatch;

  /// No description provided for @commonDayNumber.
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String commonDayNumber(int day);

  /// No description provided for @commonDaysCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String commonDaysCount(int count);

  /// No description provided for @commonDaysShort.
  ///
  /// In en, this message translates to:
  /// **'{count}d'**
  String commonDaysShort(int count);

  /// No description provided for @commonChaptersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chapter} other{{count} chapters}}'**
  String commonChaptersCount(int count);

  /// No description provided for @commonErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String commonErrorMessage(String error);

  /// No description provided for @commonOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get commonOpenSettings;

  /// No description provided for @streakSemanticLabel.
  ///
  /// In en, this message translates to:
  /// **'Current reading streak: {label}'**
  String streakSemanticLabel(String label);

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get greetingEvening;

  /// No description provided for @greetingWithName.
  ///
  /// In en, this message translates to:
  /// **'{greeting}, {name}'**
  String greetingWithName(String greeting, String name);

  /// No description provided for @homeLoadingLabel.
  ///
  /// In en, this message translates to:
  /// **'Tending your garden...'**
  String get homeLoadingLabel;

  /// No description provided for @homeLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to load reading schedule'**
  String get homeLoadErrorTitle;

  /// No description provided for @homeResumeDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Resume Day {day}: {title}'**
  String homeResumeDayTitle(int day, String title);

  /// No description provided for @homeVerseLinkError.
  ///
  /// In en, this message translates to:
  /// **'Could not open wol.jw.org link. Check your browser settings.'**
  String get homeVerseLinkError;

  /// No description provided for @homeAudioLinkError.
  ///
  /// In en, this message translates to:
  /// **'Could not open external audio Bible link. Check your browser settings.'**
  String get homeAudioLinkError;

  /// No description provided for @homeVideoLinkError.
  ///
  /// In en, this message translates to:
  /// **'Could not open external sign-language Bible link. Check your browser settings.'**
  String get homeVideoLinkError;

  /// No description provided for @homeReadingAlreadyCompleted.
  ///
  /// In en, this message translates to:
  /// **'This reading is already completed.'**
  String get homeReadingAlreadyCompleted;

  /// No description provided for @homeReminderSnoozed.
  ///
  /// In en, this message translates to:
  /// **'Reminder snoozed for {duration}.'**
  String homeReminderSnoozed(String duration);

  /// No description provided for @homeReminderSnoozeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not snooze reminder.'**
  String get homeReminderSnoozeFailed;

  /// No description provided for @homeReminderDismissedToday.
  ///
  /// In en, this message translates to:
  /// **'Reminder dismissed for today.'**
  String get homeReminderDismissedToday;

  /// No description provided for @homeActiveReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading reminder is active'**
  String get homeActiveReminderTitle;

  /// No description provided for @homeActiveReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Snoozes every {interval} until you complete today\'s reading or dismiss it.'**
  String homeActiveReminderBody(String interval);

  /// No description provided for @homeDismissToday.
  ///
  /// In en, this message translates to:
  /// **'Dismiss today'**
  String get homeDismissToday;

  /// No description provided for @homeSnoozeAction.
  ///
  /// In en, this message translates to:
  /// **'Snooze {interval}'**
  String homeSnoozeAction(String interval);

  /// No description provided for @durationMinutesShort.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String durationMinutesShort(int minutes);

  /// No description provided for @durationHoursLong.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{1 hour} other{{hours} hours}}'**
  String durationHoursLong(int hours);

  /// No description provided for @durationHoursShort.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{1 hr} other{{hours} hrs}}'**
  String durationHoursShort(int hours);

  /// No description provided for @dailyReadingOverline.
  ///
  /// In en, this message translates to:
  /// **'TODAY\'S READING · DAY {day}'**
  String dailyReadingOverline(int day);

  /// No description provided for @historicalOverviewTooltip.
  ///
  /// In en, this message translates to:
  /// **'Historical overview (Red Diamond)'**
  String get historicalOverviewTooltip;

  /// No description provided for @chronologicalOverviewTooltip.
  ///
  /// In en, this message translates to:
  /// **'Chronological overview (Blue Dot)'**
  String get chronologicalOverviewTooltip;

  /// No description provided for @historicalOverviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Historical Overview'**
  String get historicalOverviewLabel;

  /// No description provided for @chronologicalOverviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Chronological Overview'**
  String get chronologicalOverviewLabel;

  /// No description provided for @continueReadingButton.
  ///
  /// In en, this message translates to:
  /// **'Continue Reading'**
  String get continueReadingButton;

  /// No description provided for @markReadingCompletedButton.
  ///
  /// In en, this message translates to:
  /// **'Mark Reading Completed'**
  String get markReadingCompletedButton;

  /// No description provided for @gardenStageOfTotal.
  ///
  /// In en, this message translates to:
  /// **'Stage {current} of {total}'**
  String gardenStageOfTotal(int current, int total);

  /// No description provided for @gardenNextStage.
  ///
  /// In en, this message translates to:
  /// **'Next stage: {stageTitle}'**
  String gardenNextStage(String stageTitle);

  /// No description provided for @gardenFullCanopy.
  ///
  /// In en, this message translates to:
  /// **'Full canopy growth'**
  String get gardenFullCanopy;

  /// No description provided for @gardenStatStreak.
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get gardenStatStreak;

  /// No description provided for @gardenStatBest.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get gardenStatBest;

  /// No description provided for @gardenStatChapters.
  ///
  /// In en, this message translates to:
  /// **'Chapters'**
  String get gardenStatChapters;

  /// No description provided for @plantCanvasSemanticLabel.
  ///
  /// In en, this message translates to:
  /// **'{stageTitle} illustration ({percent}% stage growth), status: {conditionLabel}'**
  String plantCanvasSemanticLabel(
    String stageTitle,
    int percent,
    String conditionLabel,
  );

  /// No description provided for @weeklyProgressDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get weeklyProgressDefaultTitle;

  /// No description provided for @weeklyProgressCount.
  ///
  /// In en, this message translates to:
  /// **'{completed} / 7 days'**
  String weeklyProgressCount(int completed);

  /// No description provided for @weeklyProgressDayCompleted.
  ///
  /// In en, this message translates to:
  /// **'{dateKey}: completed reading'**
  String weeklyProgressDayCompleted(String dateKey);

  /// No description provided for @weeklyProgressDayNone.
  ///
  /// In en, this message translates to:
  /// **'{dateKey}: no reading recorded'**
  String weeklyProgressDayNone(String dateKey);

  /// No description provided for @weekdayMondayShort.
  ///
  /// In en, this message translates to:
  /// **'M'**
  String get weekdayMondayShort;

  /// No description provided for @weekdayTuesdayShort.
  ///
  /// In en, this message translates to:
  /// **'T'**
  String get weekdayTuesdayShort;

  /// No description provided for @weekdayWednesdayShort.
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get weekdayWednesdayShort;

  /// No description provided for @weekdayThursdayShort.
  ///
  /// In en, this message translates to:
  /// **'T'**
  String get weekdayThursdayShort;

  /// No description provided for @weekdayFridayShort.
  ///
  /// In en, this message translates to:
  /// **'F'**
  String get weekdayFridayShort;

  /// No description provided for @weekdaySaturdayShort.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get weekdaySaturdayShort;

  /// No description provided for @weekdaySundayShort.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get weekdaySundayShort;

  /// No description provided for @readingProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'One-Year Schedule Progress'**
  String get readingProgressTitle;

  /// No description provided for @readingProgressDaysRatio.
  ///
  /// In en, this message translates to:
  /// **'{completed} / {total} days'**
  String readingProgressDaysRatio(int completed, int total);

  /// No description provided for @readingProgressSummary.
  ///
  /// In en, this message translates to:
  /// **'{percent}% complete · {count, plural, =1{1 lifetime session} other{{count} lifetime sessions}}'**
  String readingProgressSummary(String percent, int count);

  /// No description provided for @scriptureReflectionOverline.
  ///
  /// In en, this message translates to:
  /// **'SCRIPTURE REFLECTION'**
  String get scriptureReflectionOverline;

  /// No description provided for @scriptureSourceDomain.
  ///
  /// In en, this message translates to:
  /// **'wol.jw.org'**
  String get scriptureSourceDomain;

  /// No description provided for @celebrationStageUpgraded.
  ///
  /// In en, this message translates to:
  /// **'Your seed grew to {stageTitle}!'**
  String celebrationStageUpgraded(String stageTitle);

  /// No description provided for @celebrationPlantRestored.
  ///
  /// In en, this message translates to:
  /// **'Your plant is restored!'**
  String get celebrationPlantRestored;

  /// No description provided for @celebrationGardenNourished.
  ///
  /// In en, this message translates to:
  /// **'Your garden is nourished'**
  String get celebrationGardenNourished;

  /// No description provided for @celebrationSummary.
  ///
  /// In en, this message translates to:
  /// **'Completed {assignmentTitle} · {streak} day streak'**
  String celebrationSummary(String assignmentTitle, int streak);

  /// No description provided for @celebrationMilestoneUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Milestone Unlocked: {title}'**
  String celebrationMilestoneUnlocked(String title);

  /// No description provided for @achievementUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Unlocked'**
  String get achievementUnlocked;

  /// No description provided for @chapterNavStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get chapterNavStart;

  /// No description provided for @chapterNavEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get chapterNavEnd;

  /// No description provided for @planScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading Plan'**
  String get planScreenTitle;

  /// No description provided for @planLoadingLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading reading schedule...'**
  String get planLoadingLabel;

  /// No description provided for @planLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Error loading schedule'**
  String get planLoadErrorTitle;

  /// No description provided for @planFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get planFilterAll;

  /// No description provided for @planFilterUnfinished.
  ///
  /// In en, this message translates to:
  /// **'Unfinished'**
  String get planFilterUnfinished;

  /// No description provided for @planFilterCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get planFilterCompleted;

  /// No description provided for @planFilterHistorical.
  ///
  /// In en, this message translates to:
  /// **'Historical'**
  String get planFilterHistorical;

  /// No description provided for @planFilterChronological.
  ///
  /// In en, this message translates to:
  /// **'Chronological'**
  String get planFilterChronological;

  /// No description provided for @planFilterBookmarked.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get planFilterBookmarked;

  /// No description provided for @planProgressBarSummary.
  ///
  /// In en, this message translates to:
  /// **'{percent}% complete · {done}/{total} days'**
  String planProgressBarSummary(String percent, int done, int total);

  /// No description provided for @planJumpToToday.
  ///
  /// In en, this message translates to:
  /// **'Jump to Today'**
  String get planJumpToToday;

  /// No description provided for @planEmptyFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'No readings match \"{filter}\" yet.'**
  String planEmptyFilterTitle(String filter);

  /// No description provided for @planEmptyFilterMessage.
  ///
  /// In en, this message translates to:
  /// **'Try another filter or complete a daily reading to see it here.'**
  String get planEmptyFilterMessage;

  /// No description provided for @planShowAllReadings.
  ///
  /// In en, this message translates to:
  /// **'Show All Readings'**
  String get planShowAllReadings;

  /// No description provided for @planSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total} completed · Days {firstDay}–{lastDay}'**
  String planSectionSubtitle(int done, int total, int firstDay, int lastDay);

  /// No description provided for @planSectionPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String planSectionPercent(int percent);

  /// No description provided for @planUpNextBadge.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get planUpNextBadge;

  /// No description provided for @readTabLoadingLabel.
  ///
  /// In en, this message translates to:
  /// **'Preparing today\'s reading...'**
  String get readTabLoadingLabel;

  /// No description provided for @readTabLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to load reading'**
  String get readTabLoadErrorTitle;

  /// No description provided for @readTabNoAssignmentTitle.
  ///
  /// In en, this message translates to:
  /// **'No reading assignment available'**
  String get readTabNoAssignmentTitle;

  /// No description provided for @readTabNoAssignmentMessage.
  ///
  /// In en, this message translates to:
  /// **'Open the Plan tab to explore the one-year schedule.'**
  String get readTabNoAssignmentMessage;

  /// No description provided for @readingDetailLoadingLabel.
  ///
  /// In en, this message translates to:
  /// **'Opening Scripture assignment...'**
  String get readingDetailLoadingLabel;

  /// No description provided for @readingDetailAppBarFallback.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get readingDetailAppBarFallback;

  /// No description provided for @readingDetailNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading Not Found'**
  String get readingDetailNotFoundTitle;

  /// No description provided for @readingDetailUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Assignment unavailable'**
  String get readingDetailUnavailableTitle;

  /// No description provided for @readingDetailUnavailableMessage.
  ///
  /// In en, this message translates to:
  /// **'This assignment could not be found.'**
  String get readingDetailUnavailableMessage;

  /// No description provided for @readingDetailDayOfTotal.
  ///
  /// In en, this message translates to:
  /// **'Day {day} of {total}'**
  String readingDetailDayOfTotal(int day, int total);

  /// No description provided for @readingDetailRemoveBookmark.
  ///
  /// In en, this message translates to:
  /// **'Remove Bookmark'**
  String get readingDetailRemoveBookmark;

  /// No description provided for @readingDetailAddBookmark.
  ///
  /// In en, this message translates to:
  /// **'Add Bookmark'**
  String get readingDetailAddBookmark;

  /// No description provided for @readingDetailToggleTheme.
  ///
  /// In en, this message translates to:
  /// **'Toggle Light/Dark Theme'**
  String get readingDetailToggleTheme;

  /// No description provided for @readingDetailExternalLinkError.
  ///
  /// In en, this message translates to:
  /// **'Could not open Bible link in external browser.'**
  String get readingDetailExternalLinkError;

  /// No description provided for @readingDetailAlreadyCompleted.
  ///
  /// In en, this message translates to:
  /// **'Already completed.'**
  String get readingDetailAlreadyCompleted;

  /// No description provided for @readingDetailCompletedPrefix.
  ///
  /// In en, this message translates to:
  /// **'Completed {title}!'**
  String readingDetailCompletedPrefix(String title);

  /// No description provided for @readingDetailRestoredSuffix.
  ///
  /// In en, this message translates to:
  /// **'Your plant is restored!'**
  String get readingDetailRestoredSuffix;

  /// No description provided for @readingDetailReachedStageSuffix.
  ///
  /// In en, this message translates to:
  /// **'Reached {stageTitle}!'**
  String readingDetailReachedStageSuffix(String stageTitle);

  /// No description provided for @readingDetailChaptersHeader.
  ///
  /// In en, this message translates to:
  /// **'Chapters in This Assignment'**
  String get readingDetailChaptersHeader;

  /// No description provided for @readingDetailChaptersReadCount.
  ///
  /// In en, this message translates to:
  /// **'{read}/{total} read'**
  String readingDetailChaptersReadCount(int read, int total);

  /// No description provided for @readingDetailCopyrightNotice.
  ///
  /// In en, this message translates to:
  /// **'Scripture text and audio open directly from Watchtower Online Library (wol.jw.org / jw.org) to respect copyright.'**
  String get readingDetailCopyrightNotice;

  /// No description provided for @readingDetailReadingCompleted.
  ///
  /// In en, this message translates to:
  /// **'Reading Completed'**
  String get readingDetailReadingCompleted;

  /// No description provided for @readingDetailCompleteAndNourish.
  ///
  /// In en, this message translates to:
  /// **'Complete Reading & Nourish Seed'**
  String get readingDetailCompleteAndNourish;

  /// No description provided for @chapterChipReadTooltip.
  ///
  /// In en, this message translates to:
  /// **'{book} {chapter} read'**
  String chapterChipReadTooltip(String book, int chapter);

  /// No description provided for @chapterChipMarkUnreadTooltip.
  ///
  /// In en, this message translates to:
  /// **'Mark {book} {chapter} unread'**
  String chapterChipMarkUnreadTooltip(String book, int chapter);

  /// No description provided for @chapterChipMarkReadTooltip.
  ///
  /// In en, this message translates to:
  /// **'Mark {book} {chapter} read'**
  String chapterChipMarkReadTooltip(String book, int chapter);

  /// No description provided for @chapterChipOpenWolTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open {book} {chapter} on WOL'**
  String chapterChipOpenWolTooltip(String book, int chapter);

  /// No description provided for @chapterChipLabel.
  ///
  /// In en, this message translates to:
  /// **'Ch {chapter}'**
  String chapterChipLabel(int chapter);

  /// No description provided for @reflectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Personal Reflection'**
  String get reflectionTitle;

  /// No description provided for @reflectionHint.
  ///
  /// In en, this message translates to:
  /// **'Write or dictate a private thought or takeaway (auto-saved locally)...'**
  String get reflectionHint;

  /// No description provided for @reflectionUndoTooltip.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get reflectionUndoTooltip;

  /// No description provided for @reflectionRedoTooltip.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get reflectionRedoTooltip;

  /// No description provided for @reflectionStartDictationTooltip.
  ///
  /// In en, this message translates to:
  /// **'Start dictation'**
  String get reflectionStartDictationTooltip;

  /// No description provided for @reflectionStopDictationTooltip.
  ///
  /// In en, this message translates to:
  /// **'Stop dictation'**
  String get reflectionStopDictationTooltip;

  /// No description provided for @reflectionDictateButton.
  ///
  /// In en, this message translates to:
  /// **'Dictate'**
  String get reflectionDictateButton;

  /// No description provided for @reflectionStopButton.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get reflectionStopButton;

  /// No description provided for @reflectionStatusListening.
  ///
  /// In en, this message translates to:
  /// **'Listening...'**
  String get reflectionStatusListening;

  /// No description provided for @reflectionStatusSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get reflectionStatusSaving;

  /// No description provided for @reflectionStatusSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get reflectionStatusSaved;

  /// No description provided for @reflectionDictationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Speech dictation is unavailable or microphone permission was denied.'**
  String get reflectionDictationUnavailable;

  /// No description provided for @reflectionDictationStopped.
  ///
  /// In en, this message translates to:
  /// **'Dictation stopped: {message}'**
  String reflectionDictationStopped(String message);

  /// No description provided for @webviewLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load online Bible resource ({description}). You can still track your reading offline.'**
  String webviewLoadError(String description);

  /// No description provided for @webviewChapterReadTooltip.
  ///
  /// In en, this message translates to:
  /// **'Chapter read'**
  String get webviewChapterReadTooltip;

  /// No description provided for @webviewMarkChapterUnreadTooltip.
  ///
  /// In en, this message translates to:
  /// **'Mark chapter unread'**
  String get webviewMarkChapterUnreadTooltip;

  /// No description provided for @webviewMarkChapterReadTooltip.
  ///
  /// In en, this message translates to:
  /// **'Mark chapter read'**
  String get webviewMarkChapterReadTooltip;

  /// No description provided for @webviewMarkedReadSnackBar.
  ///
  /// In en, this message translates to:
  /// **'Marked {book} {chapter} as read.'**
  String webviewMarkedReadSnackBar(String book, int chapter);

  /// No description provided for @webviewMarkedUnreadSnackBar.
  ///
  /// In en, this message translates to:
  /// **'Marked {book} {chapter} as unread.'**
  String webviewMarkedUnreadSnackBar(String book, int chapter);

  /// No description provided for @webviewOpenExternal.
  ///
  /// In en, this message translates to:
  /// **'Open in External Browser'**
  String get webviewOpenExternal;

  /// No description provided for @growthScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Growth & Milestones'**
  String get growthScreenTitle;

  /// No description provided for @growthLifetimePreserved.
  ///
  /// In en, this message translates to:
  /// **'Lifetime growth is always preserved — even when streaks pause.'**
  String get growthLifetimePreserved;

  /// No description provided for @growthNextMilestone.
  ///
  /// In en, this message translates to:
  /// **'Next milestone: {title}'**
  String growthNextMilestone(String title);

  /// No description provided for @growthSessionsProgress.
  ///
  /// In en, this message translates to:
  /// **'{current}/{required} sessions'**
  String growthSessionsProgress(int current, int required);

  /// No description provided for @growthMetricSessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get growthMetricSessions;

  /// No description provided for @growthMetricChapters.
  ///
  /// In en, this message translates to:
  /// **'Chapters'**
  String get growthMetricChapters;

  /// No description provided for @growthMetricStreak.
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get growthMetricStreak;

  /// No description provided for @growthMetricLongest.
  ///
  /// In en, this message translates to:
  /// **'Longest'**
  String get growthMetricLongest;

  /// No description provided for @growthConsistencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading Consistency'**
  String get growthConsistencyTitle;

  /// No description provided for @growthTimelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Growth Timeline'**
  String get growthTimelineTitle;

  /// No description provided for @growthCurrentBadge.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get growthCurrentBadge;

  /// No description provided for @growthStageMinSessions.
  ///
  /// In en, this message translates to:
  /// **'{count}+'**
  String growthStageMinSessions(int count);

  /// No description provided for @growthMilestonesTitle.
  ///
  /// In en, this message translates to:
  /// **'Milestones & Achievements'**
  String get growthMilestonesTitle;

  /// No description provided for @growthRecentActivityTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent Reading Activity'**
  String get growthRecentActivityTitle;

  /// No description provided for @growthRecentActivityTrailing.
  ///
  /// In en, this message translates to:
  /// **'{sessions, plural, =1{1 session} other{{sessions} sessions}} · {chapters} ch'**
  String growthRecentActivityTrailing(int sessions, int chapters);

  /// No description provided for @onboardingIntroBody.
  ///
  /// In en, this message translates to:
  /// **'Every completed Bible reading nourishes your mustard seed into a flourishing tree. No accounts, no pressure, and your lifetime progress is always preserved.'**
  String get onboardingIntroBody;

  /// No description provided for @onboardingGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get onboardingGetStarted;

  /// No description provided for @onboardingRestoreBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get onboardingRestoreBackup;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get onboardingBack;

  /// No description provided for @onboardingStepProgress.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String onboardingStepProgress(int current, int total);

  /// No description provided for @onboardingGrowthTitle.
  ///
  /// In en, this message translates to:
  /// **'How Your Garden Grows'**
  String get onboardingGrowthTitle;

  /// No description provided for @onboardingGrowthSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Every completed reading nourishes your plant through 7 botanical stages. Tap a stage to preview your journey.'**
  String get onboardingGrowthSubtitle;

  /// No description provided for @onboardingBibleSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Bible & Greeting'**
  String get onboardingBibleSetupTitle;

  /// No description provided for @onboardingBibleSetupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose how you prefer to read Scripture. You can change these anytime in Settings.'**
  String get onboardingBibleSetupSubtitle;

  /// No description provided for @onboardingNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Your Name (Optional)'**
  String get onboardingNameLabel;

  /// No description provided for @onboardingNameHint.
  ///
  /// In en, this message translates to:
  /// **'What should we call you?'**
  String get onboardingNameHint;

  /// No description provided for @onboardingNameHelper.
  ///
  /// In en, this message translates to:
  /// **'Stored only on this device for your Garden greeting.'**
  String get onboardingNameHelper;

  /// No description provided for @onboardingReminderStepTitle.
  ///
  /// In en, this message translates to:
  /// **'Stay Rooted Gently'**
  String get onboardingReminderStepTitle;

  /// No description provided for @onboardingReminderStepSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set an optional local reminder at a calm moment in your day. No account or cloud required.'**
  String get onboardingReminderStepSubtitle;

  /// No description provided for @onboardingReminderPresetMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get onboardingReminderPresetMorning;

  /// No description provided for @onboardingReminderPresetMidday.
  ///
  /// In en, this message translates to:
  /// **'Midday'**
  String get onboardingReminderPresetMidday;

  /// No description provided for @onboardingReminderPresetEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get onboardingReminderPresetEvening;

  /// No description provided for @onboardingReminderPresetCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get onboardingReminderPresetCustom;

  /// No description provided for @onboardingFeaturePlanTitle.
  ///
  /// In en, this message translates to:
  /// **'One-Year Bible Reading Plan'**
  String get onboardingFeaturePlanTitle;

  /// No description provided for @onboardingFeaturePlanSubtitle.
  ///
  /// In en, this message translates to:
  /// **'364 daily assignments covering all 66 books and 1,189 chapters, bundled offline.'**
  String get onboardingFeaturePlanSubtitle;

  /// No description provided for @onboardingFeatureGraceTitle.
  ///
  /// In en, this message translates to:
  /// **'Grace Over Guilt'**
  String get onboardingFeatureGraceTitle;

  /// No description provided for @onboardingFeatureGraceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Grow through 7 botanical stages and milestones. Missed days never erase lifetime growth.'**
  String get onboardingFeatureGraceSubtitle;

  /// No description provided for @onboardingFeaturePrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Private & Offline-First'**
  String get onboardingFeaturePrivacyTitle;

  /// No description provided for @onboardingFeaturePrivacySubtitle.
  ///
  /// In en, this message translates to:
  /// **'No sign-up and no cloud required. Your notes stay on your device; anonymous usage analytics can be turned off in Settings.'**
  String get onboardingFeaturePrivacySubtitle;

  /// No description provided for @onboardingReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Gentle Daily Reminder'**
  String get onboardingReminderTitle;

  /// No description provided for @onboardingReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Optional local notification (skip or change anytime)'**
  String get onboardingReminderSubtitle;

  /// No description provided for @onboardingReminderTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder Time'**
  String get onboardingReminderTime;

  /// No description provided for @onboardingPlantButton.
  ///
  /// In en, this message translates to:
  /// **'Plant Your Seed'**
  String get onboardingPlantButton;

  /// No description provided for @onboardingPlantingButton.
  ///
  /// In en, this message translates to:
  /// **'Planting...'**
  String get onboardingPlantingButton;

  /// No description provided for @onboardingSkipReminders.
  ///
  /// In en, this message translates to:
  /// **'Skip reminders and begin'**
  String get onboardingSkipReminders;

  /// No description provided for @onboardingPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Notification permission denied. You can enable daily reminders later in Settings.'**
  String get onboardingPermissionDenied;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsSectionAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsSectionAppearance;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsSectionDailyReminder.
  ///
  /// In en, this message translates to:
  /// **'Daily Reminder'**
  String get settingsSectionDailyReminder;

  /// No description provided for @settingsGentleReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Gentle Daily Reminder'**
  String get settingsGentleReminderTitle;

  /// No description provided for @settingsGentleReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Local notification on this device only'**
  String get settingsGentleReminderSubtitle;

  /// No description provided for @settingsReminderTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder Time'**
  String get settingsReminderTime;

  /// No description provided for @settingsSnoozeTitle.
  ///
  /// In en, this message translates to:
  /// **'Snooze Until Completed'**
  String get settingsSnoozeTitle;

  /// No description provided for @settingsSnoozeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Repeat gently until you complete today\'s reading or dismiss it'**
  String get settingsSnoozeSubtitle;

  /// No description provided for @settingsSnoozeInterval.
  ///
  /// In en, this message translates to:
  /// **'Snooze Interval'**
  String get settingsSnoozeInterval;

  /// No description provided for @settingsSendTestNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Send Test Notification'**
  String get settingsSendTestNotificationTitle;

  /// No description provided for @settingsSendTestNotificationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Verify local notifications appear on this device'**
  String get settingsSendTestNotificationSubtitle;

  /// No description provided for @settingsTestNotificationSent.
  ///
  /// In en, this message translates to:
  /// **'Test notification sent.'**
  String get settingsTestNotificationSent;

  /// No description provided for @settingsTestNotificationFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send test notification. Please enable notifications in system settings.'**
  String get settingsTestNotificationFailed;

  /// No description provided for @settingsPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Notification permission denied. Please enable notifications in system settings.'**
  String get settingsPermissionDenied;

  /// No description provided for @settingsSectionReadingPreferences.
  ///
  /// In en, this message translates to:
  /// **'Reading Preferences'**
  String get settingsSectionReadingPreferences;

  /// No description provided for @settingsBibleVersionTitle.
  ///
  /// In en, this message translates to:
  /// **'Bible Version'**
  String get settingsBibleVersionTitle;

  /// No description provided for @settingsBibleVersionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Translation used when opening Scripture on wol.jw.org'**
  String get settingsBibleVersionSubtitle;

  /// No description provided for @settingsBibleVersionPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Bible Version'**
  String get settingsBibleVersionPickerTitle;

  /// No description provided for @settingsBibleVersionAllLanguages.
  ///
  /// In en, this message translates to:
  /// **'All available languages'**
  String get settingsBibleVersionAllLanguages;

  /// No description provided for @settingsBibleVersionEnglishOnly.
  ///
  /// In en, this message translates to:
  /// **'English only'**
  String get settingsBibleVersionEnglishOnly;

  /// No description provided for @settingsBibleVersionUpdated.
  ///
  /// In en, this message translates to:
  /// **'Bible version set to {version}.'**
  String settingsBibleVersionUpdated(String version);

  /// No description provided for @settingsBibleVersionUpdatedWithEnglishReset.
  ///
  /// In en, this message translates to:
  /// **'Bible version set to {version}. Language reset to English.'**
  String settingsBibleVersionUpdatedWithEnglishReset(String version);

  /// No description provided for @settingsBibleLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Bible Language'**
  String get settingsBibleLanguageTitle;

  /// No description provided for @settingsBibleLanguageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Language used when opening Scripture on wol.jw.org & jw.org'**
  String get settingsBibleLanguageSubtitle;

  /// No description provided for @settingsBibleLanguagePickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Bible Language'**
  String get settingsBibleLanguagePickerTitle;

  /// No description provided for @settingsBibleLanguageCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 language} other{{count} languages}}'**
  String settingsBibleLanguageCount(int count);

  /// No description provided for @settingsBibleLanguageFilteredCount.
  ///
  /// In en, this message translates to:
  /// **'{filtered} of {total, plural, =1{1 language} other{{total} languages}}'**
  String settingsBibleLanguageFilteredCount(int filtered, int total);

  /// No description provided for @settingsBibleLanguageSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search languages...'**
  String get settingsBibleLanguageSearchHint;

  /// No description provided for @settingsBibleLanguageLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading languages from wol.jw.org...'**
  String get settingsBibleLanguageLoading;

  /// No description provided for @settingsBibleLanguageEmpty.
  ///
  /// In en, this message translates to:
  /// **'No languages match your search.'**
  String get settingsBibleLanguageEmpty;

  /// No description provided for @settingsBibleLanguageEnglishOnlyNotice.
  ///
  /// In en, this message translates to:
  /// **'{version} is available in English only.'**
  String settingsBibleLanguageEnglishOnlyNotice(String version);

  /// No description provided for @settingsBibleLanguageUpdated.
  ///
  /// In en, this message translates to:
  /// **'Bible language set to {language}.'**
  String settingsBibleLanguageUpdated(String language);

  /// No description provided for @settingsPreferEmbeddedTitle.
  ///
  /// In en, this message translates to:
  /// **'Open Bible inside app (WebView)'**
  String get settingsPreferEmbeddedTitle;

  /// No description provided for @settingsPreferEmbeddedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Restricted to trusted wol.jw.org & jw.org HTTPS pages. Turn off to always use your external browser.'**
  String get settingsPreferEmbeddedSubtitle;

  /// No description provided for @settingsSectionLocalData.
  ///
  /// In en, this message translates to:
  /// **'Local Data & Backup'**
  String get settingsSectionLocalData;

  /// No description provided for @settingsCreateBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Backup'**
  String get settingsCreateBackupTitle;

  /// No description provided for @settingsCreateBackupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save your reading goals, progress, streaks, bookmarks, and reflections to a file'**
  String get settingsCreateBackupSubtitle;

  /// No description provided for @settingsRestoreBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore Backup'**
  String get settingsRestoreBackupTitle;

  /// No description provided for @settingsRestoreBackupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a saved backup file to restore your reading goals, progress, bookmarks, reflections, and settings'**
  String get settingsRestoreBackupSubtitle;

  /// No description provided for @settingsManageGoalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage Reading Goals'**
  String get settingsManageGoalsTitle;

  /// No description provided for @settingsManageGoalsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count} active · Add, reorder, edit, archive, or reset goals'**
  String settingsManageGoalsSubtitle(int count);

  /// No description provided for @settingsResetPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Reading Plan Checkmarks'**
  String get settingsResetPlanTitle;

  /// No description provided for @settingsResetPlanSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Starts the 364-day checklist fresh while preserving your lifetime sessions and achievements'**
  String get settingsResetPlanSubtitle;

  /// No description provided for @settingsSectionPrivacyAbout.
  ///
  /// In en, this message translates to:
  /// **'Privacy & About'**
  String get settingsSectionPrivacyAbout;

  /// No description provided for @settingsPrivateOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'Private & Offline-First'**
  String get settingsPrivateOfflineTitle;

  /// No description provided for @settingsPrivateOfflineSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No accounts and no cloud sync. Your reading schedule is bundled offline and your progress, bookmarks, and reflections stay on your device in Hive.'**
  String get settingsPrivateOfflineSubtitle;

  /// No description provided for @settingsAnalyticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Share Anonymous Usage Analytics'**
  String get settingsAnalyticsTitle;

  /// No description provided for @settingsAnalyticsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Helps improve reading flows and reliability via Firebase Analytics. Never includes your reflections, bookmarks, or personal identity.'**
  String get settingsAnalyticsSubtitle;

  /// No description provided for @settingsRateAppTitle.
  ///
  /// In en, this message translates to:
  /// **'Rate Mustard Seed'**
  String get settingsRateAppTitle;

  /// No description provided for @settingsRateAppSubtitleApple.
  ///
  /// In en, this message translates to:
  /// **'Share a review on the App Store'**
  String get settingsRateAppSubtitleApple;

  /// No description provided for @settingsRateAppSubtitleAndroid.
  ///
  /// In en, this message translates to:
  /// **'Share a review on Google Play'**
  String get settingsRateAppSubtitleAndroid;

  /// No description provided for @settingsRateAppSubtitleDefault.
  ///
  /// In en, this message translates to:
  /// **'Share a review on the app store'**
  String get settingsRateAppSubtitleDefault;

  /// No description provided for @settingsStoreListingError.
  ///
  /// In en, this message translates to:
  /// **'Could not open the store listing on this device.'**
  String get settingsStoreListingError;

  /// No description provided for @settingsBackupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved as {fileName}.'**
  String settingsBackupSaved(String fileName);

  /// No description provided for @settingsBackupExportError.
  ///
  /// In en, this message translates to:
  /// **'Could not export backup file. Please try again.'**
  String get settingsBackupExportError;

  /// No description provided for @settingsBackupOpenError.
  ///
  /// In en, this message translates to:
  /// **'Could not open the selected backup file.'**
  String get settingsBackupOpenError;

  /// No description provided for @settingsBackupDefaultFileName.
  ///
  /// In en, this message translates to:
  /// **'this backup'**
  String get settingsBackupDefaultFileName;

  /// No description provided for @settingsRestoreDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore Local Data?'**
  String get settingsRestoreDialogTitle;

  /// No description provided for @settingsRestoreDialogContent.
  ///
  /// In en, this message translates to:
  /// **'Restoring \"{fileName}\" will replace all current local data on this device, including your reading goals, progress, streaks, milestones, bookmarks, reflections, and settings. This action cannot be undone.'**
  String settingsRestoreDialogContent(String fileName);

  /// No description provided for @settingsRestoreDialogConfirm.
  ///
  /// In en, this message translates to:
  /// **'Restore Data'**
  String get settingsRestoreDialogConfirm;

  /// No description provided for @settingsRestoreSuccess.
  ///
  /// In en, this message translates to:
  /// **'Local data restored successfully.'**
  String get settingsRestoreSuccess;

  /// No description provided for @settingsRestoreSuccessPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Local data restored. Notification permission was denied, so daily reminders were turned off.'**
  String get settingsRestoreSuccessPermissionDenied;

  /// No description provided for @settingsRestoreError.
  ///
  /// In en, this message translates to:
  /// **'Could not restore local data from backup.'**
  String get settingsRestoreError;

  /// No description provided for @settingsResetDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Reading Plan?'**
  String get settingsResetDialogTitle;

  /// No description provided for @settingsResetDialogContent.
  ///
  /// In en, this message translates to:
  /// **'This clears your daily schedule checkmarks so you can read through the 1-year schedule again. Your lifetime sessions, chapters read, longest streak, and milestones remain safely preserved.'**
  String get settingsResetDialogContent;

  /// No description provided for @settingsResetDialogConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset Plan'**
  String get settingsResetDialogConfirm;

  /// No description provided for @settingsResetSuccess.
  ///
  /// In en, this message translates to:
  /// **'Reading plan reset. Lifetime achievements preserved.'**
  String get settingsResetSuccess;

  /// No description provided for @settingsLoadSampleDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Load Sample Data'**
  String get settingsLoadSampleDataTitle;

  /// No description provided for @settingsLoadSampleDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Populate sample goals, reading progress, streaks, bookmarks, and reflections for testing'**
  String get settingsLoadSampleDataSubtitle;

  /// No description provided for @settingsLoadSampleDataDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Load Sample Data?'**
  String get settingsLoadSampleDataDialogTitle;

  /// No description provided for @settingsLoadSampleDataDialogContent.
  ///
  /// In en, this message translates to:
  /// **'This will replace all current local data on this device with sample reading goals, progress, streaks, milestones, bookmarks, and reflections. This action cannot be undone.'**
  String get settingsLoadSampleDataDialogContent;

  /// No description provided for @settingsLoadSampleDataDialogConfirm.
  ///
  /// In en, this message translates to:
  /// **'Load Sample Data'**
  String get settingsLoadSampleDataDialogConfirm;

  /// No description provided for @settingsLoadSampleDataSuccess.
  ///
  /// In en, this message translates to:
  /// **'Sample data loaded.'**
  String get settingsLoadSampleDataSuccess;

  /// No description provided for @settingsLoadSampleDataError.
  ///
  /// In en, this message translates to:
  /// **'Could not load sample data.'**
  String get settingsLoadSampleDataError;

  /// No description provided for @stageMustardSeedTitle.
  ///
  /// In en, this message translates to:
  /// **'Mustard Seed'**
  String get stageMustardSeedTitle;

  /// No description provided for @stageMustardSeedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Small beginnings hold quiet promise.'**
  String get stageMustardSeedSubtitle;

  /// No description provided for @stageGerminatingSeedTitle.
  ///
  /// In en, this message translates to:
  /// **'Germinating Seed'**
  String get stageGerminatingSeedTitle;

  /// No description provided for @stageGerminatingSeedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Roots are taking hold beneath the surface.'**
  String get stageGerminatingSeedSubtitle;

  /// No description provided for @stageSproutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sprout'**
  String get stageSproutTitle;

  /// No description provided for @stageSproutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'First tender leaves reach toward the light.'**
  String get stageSproutSubtitle;

  /// No description provided for @stageYoungPlantTitle.
  ///
  /// In en, this message translates to:
  /// **'Young Plant'**
  String get stageYoungPlantTitle;

  /// No description provided for @stageYoungPlantSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Steady daily reading builds a strong stem.'**
  String get stageYoungPlantSubtitle;

  /// No description provided for @stageGrowingPlantTitle.
  ///
  /// In en, this message translates to:
  /// **'Growing Plant'**
  String get stageGrowingPlantTitle;

  /// No description provided for @stageGrowingPlantSubtitle.
  ///
  /// In en, this message translates to:
  /// **'New branches unfold with calm consistency.'**
  String get stageGrowingPlantSubtitle;

  /// No description provided for @stageFlourishingPlantTitle.
  ///
  /// In en, this message translates to:
  /// **'Flourishing Plant'**
  String get stageFlourishingPlantTitle;

  /// No description provided for @stageFlourishingPlantSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Vibrant foliage and golden mustard blossoms.'**
  String get stageFlourishingPlantSubtitle;

  /// No description provided for @stageMatureTreeTitle.
  ///
  /// In en, this message translates to:
  /// **'Mature Tree'**
  String get stageMatureTreeTitle;

  /// No description provided for @stageMatureTreeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Deeply rooted, bearing shade and quiet strength.'**
  String get stageMatureTreeSubtitle;

  /// No description provided for @conditionHealthyLabel.
  ///
  /// In en, this message translates to:
  /// **'Nourished'**
  String get conditionHealthyLabel;

  /// No description provided for @conditionHealthyEncouragement.
  ///
  /// In en, this message translates to:
  /// **'Your plant is well nourished and thriving.'**
  String get conditionHealthyEncouragement;

  /// No description provided for @conditionThirstyLabel.
  ///
  /// In en, this message translates to:
  /// **'Slightly Thirsty'**
  String get conditionThirstyLabel;

  /// No description provided for @conditionThirstyEncouragement.
  ///
  /// In en, this message translates to:
  /// **'A gentle reading today will refresh your plant.'**
  String get conditionThirstyEncouragement;

  /// No description provided for @conditionDroopingLabel.
  ///
  /// In en, this message translates to:
  /// **'Drooping Leaves'**
  String get conditionDroopingLabel;

  /// No description provided for @conditionDroopingEncouragement.
  ///
  /// In en, this message translates to:
  /// **'Your plant misses you. One reading restores its vitality.'**
  String get conditionDroopingEncouragement;

  /// No description provided for @conditionDormantLabel.
  ///
  /// In en, this message translates to:
  /// **'Resting'**
  String get conditionDormantLabel;

  /// No description provided for @conditionDormantEncouragement.
  ///
  /// In en, this message translates to:
  /// **'Your roots are safe. Return whenever you are ready.'**
  String get conditionDormantEncouragement;

  /// No description provided for @milestoneDay1Title.
  ///
  /// In en, this message translates to:
  /// **'Seed Planted'**
  String get milestoneDay1Title;

  /// No description provided for @milestoneDay1Description.
  ///
  /// In en, this message translates to:
  /// **'Completed your first Bible reading session.'**
  String get milestoneDay1Description;

  /// No description provided for @milestoneDay3Title.
  ///
  /// In en, this message translates to:
  /// **'Germination'**
  String get milestoneDay3Title;

  /// No description provided for @milestoneDay3Description.
  ///
  /// In en, this message translates to:
  /// **'Completed 3 reading sessions.'**
  String get milestoneDay3Description;

  /// No description provided for @milestoneDay7Title.
  ///
  /// In en, this message translates to:
  /// **'First Leaves'**
  String get milestoneDay7Title;

  /// No description provided for @milestoneDay7Description.
  ///
  /// In en, this message translates to:
  /// **'Completed 7 reading sessions.'**
  String get milestoneDay7Description;

  /// No description provided for @milestoneDay14Title.
  ///
  /// In en, this message translates to:
  /// **'Stronger Sprout'**
  String get milestoneDay14Title;

  /// No description provided for @milestoneDay14Description.
  ///
  /// In en, this message translates to:
  /// **'Completed 14 reading sessions.'**
  String get milestoneDay14Description;

  /// No description provided for @milestoneDay30Title.
  ///
  /// In en, this message translates to:
  /// **'Young Plant'**
  String get milestoneDay30Title;

  /// No description provided for @milestoneDay30Description.
  ///
  /// In en, this message translates to:
  /// **'Completed 30 reading sessions.'**
  String get milestoneDay30Description;

  /// No description provided for @milestoneDay60Title.
  ///
  /// In en, this message translates to:
  /// **'Branches Develop'**
  String get milestoneDay60Title;

  /// No description provided for @milestoneDay60Description.
  ///
  /// In en, this message translates to:
  /// **'Completed 60 reading sessions.'**
  String get milestoneDay60Description;

  /// No description provided for @milestoneDay90Title.
  ///
  /// In en, this message translates to:
  /// **'Flourishing Plant'**
  String get milestoneDay90Title;

  /// No description provided for @milestoneDay90Description.
  ///
  /// In en, this message translates to:
  /// **'Completed 90 reading sessions.'**
  String get milestoneDay90Description;

  /// No description provided for @milestoneDay180Title.
  ///
  /// In en, this message translates to:
  /// **'Mature Plant'**
  String get milestoneDay180Title;

  /// No description provided for @milestoneDay180Description.
  ///
  /// In en, this message translates to:
  /// **'Completed 180 reading sessions.'**
  String get milestoneDay180Description;

  /// No description provided for @milestoneDay365Title.
  ///
  /// In en, this message translates to:
  /// **'Flourishing Tree'**
  String get milestoneDay365Title;

  /// No description provided for @milestoneDay365Description.
  ///
  /// In en, this message translates to:
  /// **'Completed 364+ reading sessions across the full schedule.'**
  String get milestoneDay365Description;

  /// No description provided for @notificationChannelName.
  ///
  /// In en, this message translates to:
  /// **'Daily Reading Reminder'**
  String get notificationChannelName;

  /// No description provided for @notificationChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Gentle daily reminder to nourish your Mustard Seed through Bible reading.'**
  String get notificationChannelDescription;

  /// No description provided for @notificationActionSnooze.
  ///
  /// In en, this message translates to:
  /// **'Snooze'**
  String get notificationActionSnooze;

  /// No description provided for @notificationActionDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get notificationActionDismiss;

  /// No description provided for @notificationDailyTitle.
  ///
  /// In en, this message translates to:
  /// **'Time to tend your Mustard Seed'**
  String get notificationDailyTitle;

  /// No description provided for @notificationDailyBody.
  ///
  /// In en, this message translates to:
  /// **'A calm moment of Bible reading awaits whenever you are ready.'**
  String get notificationDailyBody;

  /// No description provided for @notificationSnoozeTitle.
  ///
  /// In en, this message translates to:
  /// **'Still time to tend your Mustard Seed'**
  String get notificationSnoozeTitle;

  /// No description provided for @notificationSnoozeBody.
  ///
  /// In en, this message translates to:
  /// **'Your scheduled Bible reading is waiting. Snooze or dismiss anytime.'**
  String get notificationSnoozeBody;

  /// No description provided for @notificationTestTitle.
  ///
  /// In en, this message translates to:
  /// **'Mustard Seed Test Reminder'**
  String get notificationTestTitle;

  /// No description provided for @notificationTestBody.
  ///
  /// In en, this message translates to:
  /// **'Your daily reading reminders are working properly.'**
  String get notificationTestBody;

  /// No description provided for @onboardingSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save your onboarding preferences. Please try again.'**
  String get onboardingSaveError;

  /// No description provided for @readingCompleteError.
  ///
  /// In en, this message translates to:
  /// **'Could not save reading completion. Please try again.'**
  String get readingCompleteError;

  /// No description provided for @planLoadErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to load the reading schedule right now. Please try again.'**
  String get planLoadErrorMessage;

  /// No description provided for @reflectionSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save your reflection locally. Please try again.'**
  String get reflectionSaveError;

  /// No description provided for @settingsResetError.
  ///
  /// In en, this message translates to:
  /// **'Could not reset the reading plan. Please try again.'**
  String get settingsResetError;

  /// No description provided for @settingsBibleLanguageLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the full language list. Showing English only.'**
  String get settingsBibleLanguageLoadError;

  /// No description provided for @settingsBibleLanguageSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not update Bible language. Please try again.'**
  String get settingsBibleLanguageSaveError;

  /// No description provided for @settingsBibleVersionSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not update Bible version. Please try again.'**
  String get settingsBibleVersionSaveError;

  /// No description provided for @settingsBackupErrorEmpty.
  ///
  /// In en, this message translates to:
  /// **'The selected backup file is empty.'**
  String get settingsBackupErrorEmpty;

  /// No description provided for @settingsBackupErrorTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The selected backup file exceeds the 10 MB size limit.'**
  String get settingsBackupErrorTooLarge;

  /// No description provided for @settingsBackupErrorInvalidJson.
  ///
  /// In en, this message translates to:
  /// **'The selected file is not valid JSON.'**
  String get settingsBackupErrorInvalidJson;

  /// No description provided for @settingsBackupErrorWrongApp.
  ///
  /// In en, this message translates to:
  /// **'The selected file is not a Mustard Seed backup.'**
  String get settingsBackupErrorWrongApp;

  /// No description provided for @settingsBackupErrorInvalidFormat.
  ///
  /// In en, this message translates to:
  /// **'The selected backup file is invalid or uses an unsupported format.'**
  String get settingsBackupErrorInvalidFormat;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get commonNext;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get commonReset;

  /// No description provided for @commonRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get commonRestore;

  /// No description provided for @commonArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get commonArchive;

  /// No description provided for @commonRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// No description provided for @commonPleaseTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Please try again.'**
  String get commonPleaseTryAgain;

  /// No description provided for @growthScopeActiveGoal.
  ///
  /// In en, this message translates to:
  /// **'Active Goal'**
  String get growthScopeActiveGoal;

  /// No description provided for @growthScopeGarden.
  ///
  /// In en, this message translates to:
  /// **'Garden'**
  String get growthScopeGarden;

  /// No description provided for @growthScopeGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get growthScopeGoals;

  /// No description provided for @growthWholeGardenTitle.
  ///
  /// In en, this message translates to:
  /// **'Whole Garden Overview'**
  String get growthWholeGardenTitle;

  /// No description provided for @growthWholeGardenSummary.
  ///
  /// In en, this message translates to:
  /// **'{chapters} unique chapters read · {sessions} sessions · {streak}d best streak'**
  String growthWholeGardenSummary(int chapters, int sessions, int streak);

  /// No description provided for @growthGoalArchivedLabel.
  ///
  /// In en, this message translates to:
  /// **'{title} (Archived)'**
  String growthGoalArchivedLabel(String title);

  /// No description provided for @goalsScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading Goals'**
  String get goalsScreenTitle;

  /// No description provided for @goalsNewGoalButton.
  ///
  /// In en, this message translates to:
  /// **'New Goal'**
  String get goalsNewGoalButton;

  /// No description provided for @goalsManageTooltip.
  ///
  /// In en, this message translates to:
  /// **'Manage goals'**
  String get goalsManageTooltip;

  /// No description provided for @goalsLoadingLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading goals...'**
  String get goalsLoadingLabel;

  /// No description provided for @goalsLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to load goals'**
  String get goalsLoadErrorTitle;

  /// No description provided for @goalsActiveSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Active Goals ({count})'**
  String goalsActiveSectionTitle(int count);

  /// No description provided for @goalsArchivedSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Archived Goals ({count})'**
  String goalsArchivedSectionTitle(int count);

  /// No description provided for @goalsActiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get goalsActiveBadge;

  /// No description provided for @goalsCardProgressSummary.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} days · {streak}d streak · {stage}'**
  String goalsCardProgressSummary(
    int done,
    int total,
    int streak,
    String stage,
  );

  /// No description provided for @goalsSetAsActiveButton.
  ///
  /// In en, this message translates to:
  /// **'Set as Active'**
  String get goalsSetAsActiveButton;

  /// No description provided for @goalsProgressResetSnackBar.
  ///
  /// In en, this message translates to:
  /// **'Progress reset for \"{title}\".'**
  String goalsProgressResetSnackBar(String title);

  /// No description provided for @goalsDeleteDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{title}\"?'**
  String goalsDeleteDialogTitle(String title);

  /// No description provided for @goalsDeleteDialogContent.
  ///
  /// In en, this message translates to:
  /// **'This removes the goal and its plant. Shared read chapters remain intact.'**
  String get goalsDeleteDialogContent;

  /// No description provided for @goalResetDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset \"{title}\"?'**
  String goalResetDialogTitle(String title);

  /// No description provided for @goalResetDialogPrompt.
  ///
  /// In en, this message translates to:
  /// **'Choose how you want to reset this goal:'**
  String get goalResetDialogPrompt;

  /// No description provided for @goalResetPlantOnlyDescription.
  ///
  /// In en, this message translates to:
  /// **'• Plant & streak only: Restarts this plant from a seed while keeping shared read chapters intact.'**
  String get goalResetPlantOnlyDescription;

  /// No description provided for @goalResetChaptersAndPlantDescription.
  ///
  /// In en, this message translates to:
  /// **'• Chapters & plant: Clears this goal\'s chapters across all synced goals and resets this plant.'**
  String get goalResetChaptersAndPlantDescription;

  /// No description provided for @goalResetOverlappingWarning.
  ///
  /// In en, this message translates to:
  /// **'Clearing chapters will also update synced progress in: {goals}.'**
  String goalResetOverlappingWarning(String goals);

  /// No description provided for @goalResetPlantOnlyButton.
  ///
  /// In en, this message translates to:
  /// **'Plant & Streak Only'**
  String get goalResetPlantOnlyButton;

  /// No description provided for @goalResetChaptersAndPlantButton.
  ///
  /// In en, this message translates to:
  /// **'Chapters & Plant'**
  String get goalResetChaptersAndPlantButton;

  /// No description provided for @goalBuilderEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Goal'**
  String get goalBuilderEditTitle;

  /// No description provided for @goalBuilderNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New Reading Goal'**
  String get goalBuilderNewTitle;

  /// No description provided for @goalBuilderDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom Reading Goal'**
  String get goalBuilderDefaultTitle;

  /// No description provided for @goalBuilderLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to load schedule'**
  String get goalBuilderLoadErrorTitle;

  /// No description provided for @goalBuilderStepReadings.
  ///
  /// In en, this message translates to:
  /// **'1. Readings'**
  String get goalBuilderStepReadings;

  /// No description provided for @goalBuilderStepOrder.
  ///
  /// In en, this message translates to:
  /// **'2. Order'**
  String get goalBuilderStepOrder;

  /// No description provided for @goalBuilderStepSeedColor.
  ///
  /// In en, this message translates to:
  /// **'3. Seed & Color'**
  String get goalBuilderStepSeedColor;

  /// No description provided for @goalBuilderSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String goalBuilderSelectedCount(int count);

  /// No description provided for @goalBuilderEstimateSummary.
  ///
  /// In en, this message translates to:
  /// **'{chapters} chapters · {days} days'**
  String goalBuilderEstimateSummary(int chapters, int days);

  /// No description provided for @goalBuilderSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get goalBuilderSaveChanges;

  /// No description provided for @goalBuilderPlantGoal.
  ///
  /// In en, this message translates to:
  /// **'Plant Goal'**
  String get goalBuilderPlantGoal;

  /// No description provided for @goalBuilderNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Goal Name'**
  String get goalBuilderNameLabel;

  /// No description provided for @goalBuilderNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Prophets & Paul, or The Four Gospels'**
  String get goalBuilderNameHint;

  /// No description provided for @goalBuilderSourceSections.
  ///
  /// In en, this message translates to:
  /// **'Plan Sections'**
  String get goalBuilderSourceSections;

  /// No description provided for @goalBuilderSourceBooks.
  ///
  /// In en, this message translates to:
  /// **'Bible Books'**
  String get goalBuilderSourceBooks;

  /// No description provided for @goalBuilderPickSectionsPrompt.
  ///
  /// In en, this message translates to:
  /// **'Pick one or more reading plan sections:'**
  String get goalBuilderPickSectionsPrompt;

  /// No description provided for @goalBuilderDailyPaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Pace'**
  String get goalBuilderDailyPaceTitle;

  /// No description provided for @goalBuilderChaptersPerDay.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chapter per day} other{{count} chapters per day}}'**
  String goalBuilderChaptersPerDay(int count);

  /// No description provided for @goalBuilderSearchBooksHint.
  ///
  /// In en, this message translates to:
  /// **'Search Bible books (e.g., Matthew, Psalms)'**
  String get goalBuilderSearchBooksHint;

  /// No description provided for @goalBuilderFilterAllBooks.
  ///
  /// In en, this message translates to:
  /// **'All (66)'**
  String get goalBuilderFilterAllBooks;

  /// No description provided for @goalBuilderFilterHebrewBooks.
  ///
  /// In en, this message translates to:
  /// **'Hebrew (39)'**
  String get goalBuilderFilterHebrewBooks;

  /// No description provided for @goalBuilderFilterGreekBooks.
  ///
  /// In en, this message translates to:
  /// **'Greek (27)'**
  String get goalBuilderFilterGreekBooks;

  /// No description provided for @goalBuilderReadingDaysCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 reading day} other{{count} reading days}}'**
  String goalBuilderReadingDaysCount(int count);

  /// No description provided for @goalBuilderOrderPrompt.
  ///
  /// In en, this message translates to:
  /// **'Drag to set your reading order:'**
  String get goalBuilderOrderPrompt;

  /// No description provided for @goalBuilderOrderCanonical.
  ///
  /// In en, this message translates to:
  /// **'Canonical'**
  String get goalBuilderOrderCanonical;

  /// No description provided for @goalBuilderOrderReverse.
  ///
  /// In en, this message translates to:
  /// **'Reverse'**
  String get goalBuilderOrderReverse;

  /// No description provided for @goalBuilderChoosePlantTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a Seed / Plant'**
  String get goalBuilderChoosePlantTitle;

  /// No description provided for @goalBuilderAssignColorTitle.
  ///
  /// In en, this message translates to:
  /// **'Assign Goal Color'**
  String get goalBuilderAssignColorTitle;

  /// No description provided for @goalBuilderSuggestedTitleMore.
  ///
  /// In en, this message translates to:
  /// **'{prefix} + {remaining} more'**
  String goalBuilderSuggestedTitleMore(String prefix, int remaining);

  /// No description provided for @plantSpeciesMustardSeedName.
  ///
  /// In en, this message translates to:
  /// **'Mustard Seed'**
  String get plantSpeciesMustardSeedName;

  /// No description provided for @plantSpeciesMustardSeedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Grows from a tiny seed into a flourishing golden tree.'**
  String get plantSpeciesMustardSeedSubtitle;

  /// No description provided for @goalColorForestSage.
  ///
  /// In en, this message translates to:
  /// **'Forest Sage'**
  String get goalColorForestSage;

  /// No description provided for @goalColorOliveGold.
  ///
  /// In en, this message translates to:
  /// **'Olive Gold'**
  String get goalColorOliveGold;

  /// No description provided for @goalColorTerracotta.
  ///
  /// In en, this message translates to:
  /// **'Terracotta'**
  String get goalColorTerracotta;

  /// No description provided for @goalColorDuskIndigo.
  ///
  /// In en, this message translates to:
  /// **'Dusk Indigo'**
  String get goalColorDuskIndigo;

  /// No description provided for @goalColorPlumBerry.
  ///
  /// In en, this message translates to:
  /// **'Plum Berry'**
  String get goalColorPlumBerry;

  /// No description provided for @goalColorCedarTeal.
  ///
  /// In en, this message translates to:
  /// **'Cedar Teal'**
  String get goalColorCedarTeal;

  /// No description provided for @goalColorWarmOchre.
  ///
  /// In en, this message translates to:
  /// **'Warm Ochre'**
  String get goalColorWarmOchre;

  /// No description provided for @goalColorMossSlate.
  ///
  /// In en, this message translates to:
  /// **'Moss Slate'**
  String get goalColorMossSlate;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
