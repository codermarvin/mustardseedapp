import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Manages optional, gentle daily local reading reminders.
class ReminderService {
  ReminderService();

  static const int dailyReminderId = 1001;
  static const String channelId = 'mustard_seed_daily_reminder';
  static const String channelName = 'Daily Reading Reminder';
  static const String channelDescription =
      'Gentle daily reminder to nourish your Mustard Seed through Bible reading.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      tz.initializeTimeZones();
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const settings = InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      );
      await _plugin.initialize(settings);
      _initialized = true;
    } catch (_) {
      // Safe fallback on unsupported platforms or widget test environments.
    }
  }

  /// Requests notification permission only when the user explicitly opts in.
  Future<bool> requestPermission() async {
    await init();
    if (!_initialized) return false;
    try {
      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final androidGranted =
          await androidImpl?.requestNotificationsPermission() ?? true;

      final iosImpl = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final iosGranted =
          await iosImpl?.requestPermissions(
            alert: true,
            badge: false,
            sound: true,
          ) ??
          true;

      return androidGranted && iosGranted;
    } catch (_) {
      return false;
    }
  }

  Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
  }) async {
    await init();
    if (!_initialized) return;
    try {
      final now = tz.TZDateTime.now(tz.local);
      var scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        hour.clamp(0, 23),
        minute.clamp(0, 59),
      );
      if (scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: channelDescription,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      );

      await _plugin.zonedSchedule(
        dailyReminderId,
        'Time to tend your Mustard Seed',
        'A calm moment of Bible reading awaits whenever you are ready.',
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {
      // Do not crash app if platform scheduling is unavailable.
    }
  }

  Future<void> cancelDailyReminder() async {
    await init();
    if (!_initialized) return;
    try {
      await _plugin.cancel(dailyReminderId);
    } catch (_) {}
  }
}
