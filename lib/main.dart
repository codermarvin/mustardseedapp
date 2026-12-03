import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/database/hive_initializer.dart';
import 'core/database/hive_user_data_repository.dart';
import 'features/notifications/data/reminder_service.dart';
import 'features/reading_plan/application/providers/app_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HiveInitializer.init();

  final reminderService = ReminderService();
  await reminderService.init();
  final savedSettings = HiveUserDataRepository().getSettings();
  if (savedSettings.remindersEnabled) {
    await reminderService.scheduleDailyReminder(
      hour: savedSettings.reminderHour,
      minute: savedSettings.reminderMinute,
    );
  }

  runApp(
    ProviderScope(
      overrides: [reminderServiceProvider.overrideWithValue(reminderService)],
      child: const MustardSeedApp(),
    ),
  );
}
