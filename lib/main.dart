import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/analytics/analytics_events.dart';
import 'core/analytics/firebase_analytics_service.dart';
import 'core/database/hive_initializer.dart';
import 'core/database/hive_user_data_repository.dart';
import 'features/garden/domain/growth_engine.dart';
import 'features/notifications/data/reminder_service.dart';
import 'features/reading_plan/application/providers/app_providers.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HiveInitializer.init();

  final reminderService = ReminderService();
  await reminderService.init();
  final repo = HiveUserDataRepository();
  final pendingAction = await reminderService.consumeBackgroundAction();
  if (pendingAction != null) {
    final currentSettings = repo.getSettings();
    final dismissedKey = pendingAction.dismissedDateKey;
    final snoozedUntil = pendingAction.snoozedUntil;
    final hasValidDismiss =
        dismissedKey != null &&
        MustardSeedGrowthEngine.isValidDateKey(dismissedKey);
    if (hasValidDismiss) {
      await repo.saveSettings(
        currentSettings.copyWith(
          dismissedReminderDateKey: dismissedKey,
          clearReminderSnoozedUntil: true,
        ),
      );
    } else if (snoozedUntil != null) {
      await repo.saveSettings(
        currentSettings.copyWith(
          reminderSnoozedUntil: snoozedUntil.toUtc(),
        ),
      );
    }
  }
  final savedSettings = repo.getSettings();
  final savedProfile = repo.getProfile();
  final savedGoals = repo.getGoals();
  final activeGoals = savedGoals.where((g) => g.isActive).toList();
  final activeGoal = activeGoals.firstWhere(
    (g) => g.id == savedProfile.activeGoalId,
    orElse: () => activeGoals.isNotEmpty ? activeGoals.first : savedGoals.first,
  );
  final evaluatedGrowth = const MustardSeedGrowthEngine().evaluateForDate(
    repo.getGrowthState(goalId: activeGoal.id),
    DateTime.now(),
  );

  final analyticsService = await FirebaseAnalyticsService.create(
    initialEnabled: savedSettings.analyticsEnabled,
    optionsBuilder: () => DefaultFirebaseOptions.currentPlatform,
  );
  unawaited(
    analyticsService.setUserProperty(
      name: AnalyticsUserProperties.themeMode,
      value: savedSettings.themeMode,
    ),
  );
  unawaited(
    analyticsService.setUserProperty(
      name: AnalyticsUserProperties.preferEmbeddedReader,
      value: savedSettings.preferEmbeddedReader.toString(),
    ),
  );
  unawaited(
    analyticsService.setUserProperty(
      name: AnalyticsUserProperties.remindersEnabled,
      value: savedSettings.remindersEnabled.toString(),
    ),
  );
  unawaited(
    analyticsService.setUserProperty(
      name: AnalyticsUserProperties.growthStage,
      value: GrowthStage.fromIndex(evaluatedGrowth.stageIndex).name,
    ),
  );
  unawaited(
    analyticsService.setUserProperty(
      name: AnalyticsUserProperties.bibleLanguage,
      value: savedSettings.bibleLanguageCode,
    ),
  );
  unawaited(
    analyticsService.setUserProperty(
      name: AnalyticsUserProperties.bibleVersion,
      value: savedSettings.bibleVersion.id,
    ),
  );
  unawaited(
    analyticsService.setUserProperty(
      name: AnalyticsUserProperties.activeGoalsCount,
      value: activeGoals.length.toString(),
    ),
  );
  unawaited(
    analyticsService.setUserProperty(
      name: AnalyticsUserProperties.activeGoalSource,
      value: activeGoal.sourceType.id,
    ),
  );
  unawaited(
    analyticsService.logEvent(
      AnalyticsEventNames.appOpened,
      parameters: {
        'launch_type': 'cold',
        'onboarding_completed': savedProfile.onboardingCompleted,
        'plant_condition':
            PlantCondition.fromIndex(evaluatedGrowth.conditionIndex).name,
        'current_streak': evaluatedGrowth.currentStreak,
        'active_goal_count': activeGoals.length,
      },
    ),
  );

  if (savedSettings.remindersEnabled) {
    final now = DateTime.now();
    final todayKey = MustardSeedGrowthEngine.toLocalDateKey(now);
    final completedToday =
        repo.getGrowthState(goalId: activeGoal.id).lastCompletedDateKey ==
            todayKey ||
        repo.getReadingHistory().any(
          (entry) =>
              entry.localDateKey == todayKey && entry.sessionIds.isNotEmpty,
        );
    final dismissedToday = savedSettings.dismissedReminderDateKey == todayKey;
    final skipToday = completedToday || dismissedToday;
    final snoozedUntil = savedSettings.reminderSnoozedUntil;
    final snoozeActive =
        snoozedUntil != null && snoozedUntil.toUtc().isAfter(now.toUtc());
    if (skipToday || !snoozeActive) {
      await reminderService.scheduleDailyReminder(
        hour: savedSettings.reminderHour,
        minute: savedSettings.reminderMinute,
        snoozeEnabled: savedSettings.reminderSnoozeEnabled,
        snoozeMinutes: savedSettings.reminderSnoozeMinutes,
        skipToday: skipToday,
      );
    }
  }

  runApp(
    ProviderScope(
      overrides: [
        reminderServiceProvider.overrideWithValue(reminderService),
        analyticsServiceProvider.overrideWithValue(analyticsService),
      ],
      child: const MustardSeedApp(showSplash: true),
    ),
  );
}
