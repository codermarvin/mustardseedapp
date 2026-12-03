import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Manages optional, gentle daily local reading reminders.
class ReminderService {
  ReminderService();

  static const int dailyReminderId = 1001;
  static const int testNotificationId = 1002;
  static const MethodChannel _systemSettingsChannel = MethodChannel(
    'com.marvinaquino.mustardseed.app/system_settings',
  );
  static const String channelId = 'mustard_seed_daily_reminder';
  static const String channelName = 'Daily Reading Reminder';
  static const String channelDescription =
      'Gentle daily reminder to nourish your Mustard Seed through Bible reading.';

  static const NotificationDetails _notificationDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentSound: true,
    ),
  );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      tz.initializeTimeZones();
      tz.setLocalLocation(resolveLocalLocation());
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
    } catch (error, stackTrace) {
      // Safe fallback on unsupported platforms or widget test environments.
      _logError('ReminderService.init failed', error, stackTrace);
    }
  }

  /// Resolves the device local [tz.Location] from the bundled timezone database
  /// without network calls, falling back to UTC if no match is found.
  @visibleForTesting
  static tz.Location resolveLocalLocation([DateTime? now]) {
    final localNow = now ?? DateTime.now();
    final locations = tz.timeZoneDatabase.locations;
    if (locations.isEmpty) {
      return tz.UTC;
    }

    final zoneName = localNow.timeZoneName;
    final exactMatch = locations[zoneName];
    if (exactMatch != null) {
      return exactMatch;
    }

    final offsetMs = localNow.timeZoneOffset.inMilliseconds;
    tz.Location? nonEtcOffsetMatch;
    tz.Location? anyOffsetMatch;

    final epochMs = localNow.millisecondsSinceEpoch;
    for (final location in locations.values) {
      final currentZone = location.timeZone(epochMs);
      if (currentZone.offset != offsetMs) {
        continue;
      }
      if (currentZone.abbreviation == zoneName) {
        return location;
      }
      anyOffsetMatch ??= location;
      if (!location.name.startsWith('Etc/')) {
        nonEtcOffsetMatch ??= location;
      }
    }

    return nonEtcOffsetMatch ?? anyOffsetMatch ?? tz.UTC;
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
    } catch (error, stackTrace) {
      _logError('ReminderService.requestPermission failed', error, stackTrace);
      return false;
    }
  }

  /// Schedules the daily reminder in the device local timezone.
  /// Returns `false` if notifications are unavailable or scheduling fails.
  Future<bool> scheduleDailyReminder({
    required int hour,
    required int minute,
  }) async {
    await init();
    if (!_initialized) return false;
    try {
      tz.setLocalLocation(resolveLocalLocation());
      final now = tz.TZDateTime.now(tz.local);
      var scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        hour.clamp(0, 23),
        minute.clamp(0, 59),
      );
      if (!scheduled.isAfter(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }

      await _plugin.cancel(dailyReminderId);
      await _plugin.zonedSchedule(
        dailyReminderId,
        'Time to tend your Mustard Seed',
        'A calm moment of Bible reading awaits whenever you are ready.',
        scheduled,
        _notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      return true;
    } catch (error, stackTrace) {
      _logError(
        'ReminderService.scheduleDailyReminder failed',
        error,
        stackTrace,
      );
      return false;
    }
  }

  /// Displays an immediate test notification so the user can verify delivery.
  /// Returns `false` if permission is denied or notifications are unavailable.
  Future<bool> sendTestNotification() async {
    await init();
    if (!_initialized) return false;
    try {
      final granted = await requestPermission();
      if (!granted) return false;

      await _plugin.show(
        testNotificationId,
        'Mustard Seed Test Reminder',
        'Your daily reading reminders are working properly.',
        _notificationDetails,
      );
      return true;
    } catch (error, stackTrace) {
      _logError(
        'ReminderService.sendTestNotification failed',
        error,
        stackTrace,
      );
      return false;
    }
  }

  Future<void> cancelDailyReminder() async {
    await init();
    if (!_initialized) return;
    try {
      await _plugin.cancel(dailyReminderId);
    } catch (error, stackTrace) {
      _logError('ReminderService.cancelDailyReminder failed', error, stackTrace);
    }
  }

  /// Opens this app's notification settings screen in the OS Settings app.
  Future<bool> openNotificationSettings() async {
    if (kIsWeb) return false;
    try {
      final opened = await _systemSettingsChannel.invokeMethod<bool>(
        'openNotificationSettings',
      );
      return opened ?? false;
    } catch (error, stackTrace) {
      _logError(
        'ReminderService.openNotificationSettings failed',
        error,
        stackTrace,
      );
      return false;
    }
  }

  static void _logError(
    String message,
    Object error,
    StackTrace stackTrace,
  ) {
    developer.log(
      jsonEncode({
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'level': 'warn',
        'message': message,
        'errorType': error.runtimeType.toString(),
        'errorMessage': error.toString(),
      }),
      name: 'ReminderService',
      error: error,
      stackTrace: stackTrace,
    );
  }
}
