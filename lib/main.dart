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
  final savedSettings = repo.getSettings();
  final savedProfile = repo.getProfile();
  final evaluatedGrowth = const MustardSeedGrowthEngine().evaluateForDate(
    repo.getGrowthState(),
    DateTime.now(),
  );

  final analyticsService = await FirebaseAnalyticsService.create(
    initialEnabled: savedSettings.analyticsEnabled,
    options: DefaultFirebaseOptions.currentPlatform,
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
    analyticsService.logEvent(
      AnalyticsEventNames.appOpened,
      parameters: {
        'launch_type': 'cold',
        'onboarding_completed': savedProfile.onboardingCompleted,
        'plant_condition':
            PlantCondition.fromIndex(evaluatedGrowth.conditionIndex).name,
        'current_streak': evaluatedGrowth.currentStreak,
      },
    ),
  );

  if (savedSettings.remindersEnabled) {
    final todayKey = MustardSeedGrowthEngine.toLocalDateKey(DateTime.now());
    final completedToday =
        repo.getGrowthState().lastCompletedDateKey == todayKey ||
        repo.getReadingHistory().any(
          (entry) =>
              entry.localDateKey == todayKey && entry.sessionIds.isNotEmpty,
        );
    final dismissedToday = savedSettings.dismissedReminderDateKey == todayKey;
    await reminderService.scheduleDailyReminder(
      hour: savedSettings.reminderHour,
      minute: savedSettings.reminderMinute,
      snoozeEnabled: savedSettings.reminderSnoozeEnabled,
      snoozeMinutes: savedSettings.reminderSnoozeMinutes,
      skipToday: completedToday || dismissedToday,
    );
  }

  runApp(
    ProviderScope(
      overrides: [
        reminderServiceProvider.overrideWithValue(reminderService),
        analyticsServiceProvider.overrideWithValue(analyticsService),
      ],
      child: const MustardSeedApp(),
    ),
  );
}
