import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../../l10n/l10n_extensions.dart';

/// Top-level background callback invoked when the user taps a notification
/// action (Snooze or Dismiss) while the app is not in the foreground.
@pragma('vm:entry-point')
Future<void> reminderNotificationBackgroundHandler(
  NotificationResponse response,
) async {
  final actionId = response.actionId;
  if (actionId == null || actionId.isEmpty) return;

  final service = ReminderService();
  await service.init(registerBackgroundHandler: false);
  await service.handleNotificationAction(
    actionId: actionId,
    payload: response.payload,
  );
}

/// Manages optional, gentle daily local reading reminders with snooze follow-ups
/// until the user completes their scheduled reading or dismisses the reminder.
class ReminderService {
  ReminderService();

  static const int dailyReminderId = 1001;
  static const int testNotificationId = 1002;
  static const int nextDayReminderBaseId = 1010;
  static const int nextDayFallbackCount = 7;
  static const int snoozeReminderBaseId = 1100;
  static const int maxSnoozeFollowUps = 12;

  static const int defaultSnoozeMinutes = 30;
  static const int minSnoozeMinutes = 5;
  static const int maxSnoozeMinutes = 180;
  static const List<int> supportedSnoozeIntervals = [15, 30, 60, 120];

  static const String reminderCategoryId =
      'mustard_seed_daily_reminder_category';
  static const String snoozeActionId = 'snooze_reminder';
  static const String dismissActionId = 'dismiss_reminder';

  static const MethodChannel _systemSettingsChannel = MethodChannel(
    'com.marvinaquino.mustardseed.app/system_settings',
  );
  static const String channelId = 'mustard_seed_daily_reminder';
  static const String channelName = 'Daily Reading Reminder';
  static const String channelDescription =
      'Gentle daily reminder to nourish your Mustard Seed through Bible reading.';

  static NotificationDetails _buildReminderNotificationDetails(
    AppLocalizations l10n,
  ) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        l10n.notificationChannelName,
        channelDescription: l10n.notificationChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction(
            snoozeActionId,
            l10n.notificationActionSnooze,
            showsUserInterface: false,
            cancelNotification: true,
          ),
          AndroidNotificationAction(
            dismissActionId,
            l10n.notificationActionDismiss,
            showsUserInterface: false,
            cancelNotification: true,
          ),
        ],
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentList: true,
        presentSound: true,
        categoryIdentifier: reminderCategoryId,
      ),
    );
  }

  static NotificationDetails _buildTestNotificationDetails(
    AppLocalizations l10n,
  ) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        l10n.notificationChannelName,
        channelDescription: l10n.notificationChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentList: true,
        presentSound: true,
      ),
    );
  }

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// Optional foreground listener notified when the user taps a notification
  /// action (such as Snooze or Dismiss) while the app is running.
  void Function(String actionId, String? payload)? onNotificationAction;

  Future<void> init({bool registerBackgroundHandler = true}) async {
    if (_initialized || kIsWeb) return;
    try {
      tz.initializeTimeZones();
      tz.setLocalLocation(resolveLocalLocation());
      final l10n = resolveAppLocalizations();
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      final iosInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
        notificationCategories: <DarwinNotificationCategory>[
          DarwinNotificationCategory(
            reminderCategoryId,
            actions: <DarwinNotificationAction>[
              DarwinNotificationAction.plain(
                snoozeActionId,
                l10n.notificationActionSnooze,
              ),
              DarwinNotificationAction.plain(
                dismissActionId,
                l10n.notificationActionDismiss,
                options: <DarwinNotificationActionOption>{
                  DarwinNotificationActionOption.destructive,
                },
              ),
            ],
          ),
        ],
      );
      final settings = InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      );
      await _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: _onNotificationResponse,
        onDidReceiveBackgroundNotificationResponse: registerBackgroundHandler
            ? reminderNotificationBackgroundHandler
            : null,
      );
      _initialized = true;
    } catch (error, stackTrace) {
      // Safe fallback on unsupported platforms or widget test environments.
      _logError('ReminderService.init failed', error, stackTrace);
    }
  }

  void _onNotificationResponse(NotificationResponse response) {
    final actionId = response.actionId;
    if (actionId == null || actionId.isEmpty) return;

    final listener = onNotificationAction;
    if (listener != null) {
      listener(actionId, response.payload);
      return;
    }

    handleNotificationAction(actionId: actionId, payload: response.payload);
  }

  /// Processes a notification action (`snooze_reminder` or `dismiss_reminder`).
  Future<void> handleNotificationAction({
    required String actionId,
    String? payload,
  }) async {
    final parsed = parsePayload(payload);
    final snoozeMinutes =
        parsed.snoozeMinutes ?? ReminderService.defaultSnoozeMinutes;

    if (actionId == dismissActionId) {
      if (parsed.hour != null && parsed.minute != null) {
        await scheduleDailyReminder(
          hour: parsed.hour!,
          minute: parsed.minute!,
          snoozeEnabled: true,
          snoozeMinutes: snoozeMinutes,
          skipToday: true,
        );
      } else {
        await cancelSnoozeReminders();
      }
      return;
    }

    if (actionId == snoozeActionId) {
      await snoozeReminder(
        snoozeMinutes: snoozeMinutes,
        reminderHour: parsed.hour,
        reminderMinute: parsed.minute,
      );
    }
  }

  /// Parses JSON notification payloads safely, returning nulls for invalid data.
  static ({int? hour, int? minute, int? snoozeMinutes}) parsePayload(
    String? payload,
  ) {
    if (payload == null || payload.trim().isEmpty) {
      return (hour: null, minute: null, snoozeMinutes: null);
    }
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map) {
        return (hour: null, minute: null, snoozeMinutes: null);
      }
      final hour = decoded['hour'] is int
          ? (decoded['hour'] as int).clamp(0, 23)
          : null;
      final minute = decoded['minute'] is int
          ? (decoded['minute'] as int).clamp(0, 59)
          : null;
      final snoozeMinutes = decoded['snoozeMinutes'] is int
          ? (decoded['snoozeMinutes'] as int).clamp(
              minSnoozeMinutes,
              maxSnoozeMinutes,
            )
          : null;
      return (hour: hour, minute: minute, snoozeMinutes: snoozeMinutes);
    } catch (_) {
      return (hour: null, minute: null, snoozeMinutes: null);
    }
  }

  /// Computes today's future auto-snooze timestamps after the daily reminder time.
  /// Returns an empty list if snooze is disabled or today's reminder is skipped.
  @visibleForTesting
  static List<DateTime> computeSnoozeScheduleTimes({
    required DateTime now,
    required int hour,
    required int minute,
    required int snoozeMinutes,
    required bool snoozeEnabled,
    required bool skipToday,
  }) {
    if (!snoozeEnabled || skipToday) {
      return const [];
    }

    final clampedHour = hour.clamp(0, 23);
    final clampedMinute = minute.clamp(0, 59);
    final clampedInterval = snoozeMinutes.clamp(
      minSnoozeMinutes,
      maxSnoozeMinutes,
    );
    final interval = Duration(minutes: clampedInterval);

    final anchor = DateTime(
      now.year,
      now.month,
      now.day,
      clampedHour,
      clampedMinute,
    );
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59);

    var candidate = anchor.add(interval);
    while (!candidate.isAfter(now) && !candidate.isAfter(endOfDay)) {
      candidate = candidate.add(interval);
    }

    final result = <DateTime>[];
    while (result.length < maxSnoozeFollowUps &&
        !candidate.isAfter(endOfDay) &&
        candidate.year == now.year &&
        candidate.month == now.month &&
        candidate.day == now.day) {
      result.add(candidate);
      candidate = candidate.add(interval);
    }
    return result;
  }

  /// Computes follow-up snooze timestamps starting from `now + snoozeMinutes`
  /// when the user explicitly snoozes an active reminder.
  @visibleForTesting
  static List<DateTime> computeManualSnoozeScheduleTimes({
    required DateTime now,
    required int snoozeMinutes,
  }) {
    final clampedInterval = snoozeMinutes.clamp(
      minSnoozeMinutes,
      maxSnoozeMinutes,
    );
    final interval = Duration(minutes: clampedInterval);
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59);

    final result = <DateTime>[];
    var candidate = now.add(interval);
    while (result.length < maxSnoozeFollowUps &&
        !candidate.isAfter(endOfDay) &&
        candidate.year == now.year &&
        candidate.month == now.month &&
        candidate.day == now.day) {
      result.add(candidate);
      candidate = candidate.add(interval);
    }
    return result;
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

  /// Schedules the daily reminder in the device local timezone, along with
  /// follow-up snooze reminders for today when [snoozeEnabled] is true and
  /// [skipToday] is false.
  ///
  /// When [skipToday] is true (today's reading is already completed or today's
  /// reminder was dismissed), today's snooze notifications are cleared and
  /// reminders resume tomorrow.
  Future<bool> scheduleDailyReminder({
    required int hour,
    required int minute,
    bool snoozeEnabled = true,
    int snoozeMinutes = defaultSnoozeMinutes,
    bool skipToday = false,
  }) async {
    await init();
    if (!_initialized) return false;
    try {
      tz.setLocalLocation(resolveLocalLocation());
      final clampedHour = hour.clamp(0, 23);
      final clampedMinute = minute.clamp(0, 59);
      final clampedSnooze = snoozeMinutes.clamp(
        minSnoozeMinutes,
        maxSnoozeMinutes,
      );
      final now = tz.TZDateTime.now(tz.local);
      final todayScheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        clampedHour,
        clampedMinute,
      );

      final payload = _buildPayload(
        hour: clampedHour,
        minute: clampedMinute,
        snoozeMinutes: clampedSnooze,
      );

      final l10n = resolveAppLocalizations();
      final reminderDetails = _buildReminderNotificationDetails(l10n);

      await _cancelAllReminderSlots();

      if (skipToday && todayScheduled.isAfter(now)) {
        // Skip today's not-yet-fired occurrence while ensuring upcoming days
        // still notify even if the app isn't opened before tomorrow.
        for (var dayOffset = 1; dayOffset <= nextDayFallbackCount; dayOffset++) {
          final futureDate = todayScheduled.add(Duration(days: dayOffset));
          await _plugin.zonedSchedule(
            nextDayReminderBaseId + (dayOffset - 1),
            l10n.notificationDailyTitle,
            l10n.notificationDailyBody,
            futureDate,
            reminderDetails,
            payload: payload,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        }
        return true;
      }

      final nextDaily = todayScheduled.isAfter(now)
          ? todayScheduled
          : todayScheduled.add(const Duration(days: 1));

      await _plugin.zonedSchedule(
        dailyReminderId,
        l10n.notificationDailyTitle,
        l10n.notificationDailyBody,
        nextDaily,
        reminderDetails,
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );

      final snoozeTimes = computeSnoozeScheduleTimes(
        now: DateTime(
          now.year,
          now.month,
          now.day,
          now.hour,
          now.minute,
          now.second,
        ),
        hour: clampedHour,
        minute: clampedMinute,
        snoozeMinutes: clampedSnooze,
        snoozeEnabled: snoozeEnabled,
        skipToday: skipToday,
      );

      for (var i = 0; i < snoozeTimes.length; i++) {
        final localTime = snoozeTimes[i];
        final tzTime = tz.TZDateTime(
          tz.local,
          localTime.year,
          localTime.month,
          localTime.day,
          localTime.hour,
          localTime.minute,
          localTime.second,
        );
        await _plugin.zonedSchedule(
          snoozeReminderBaseId + i,
          l10n.notificationSnoozeTitle,
          l10n.notificationSnoozeBody,
          tzTime,
          reminderDetails,
          payload: payload,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }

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

  /// Reschedules today's snooze follow-ups starting [snoozeMinutes] from now.
  Future<bool> snoozeReminder({
    required int snoozeMinutes,
    int? reminderHour,
    int? reminderMinute,
  }) async {
    await init();
    if (!_initialized) return false;
    try {
      tz.setLocalLocation(resolveLocalLocation());
      final clampedSnooze = snoozeMinutes.clamp(
        minSnoozeMinutes,
        maxSnoozeMinutes,
      );
      final now = tz.TZDateTime.now(tz.local);
      final payload = _buildPayload(
        hour: reminderHour,
        minute: reminderMinute,
        snoozeMinutes: clampedSnooze,
      );

      final l10n = resolveAppLocalizations();
      final reminderDetails = _buildReminderNotificationDetails(l10n);

      await _cancelSnoozeSlots();

      final snoozeTimes = computeManualSnoozeScheduleTimes(
        now: DateTime(
          now.year,
          now.month,
          now.day,
          now.hour,
          now.minute,
          now.second,
        ),
        snoozeMinutes: clampedSnooze,
      );

      for (var i = 0; i < snoozeTimes.length; i++) {
        final localTime = snoozeTimes[i];
        final tzTime = tz.TZDateTime(
          tz.local,
          localTime.year,
          localTime.month,
          localTime.day,
          localTime.hour,
          localTime.minute,
          localTime.second,
        );
        await _plugin.zonedSchedule(
          snoozeReminderBaseId + i,
          l10n.notificationSnoozeTitle,
          l10n.notificationSnoozeBody,
          tzTime,
          reminderDetails,
          payload: payload,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
      return true;
    } catch (error, stackTrace) {
      _logError('ReminderService.snoozeReminder failed', error, stackTrace);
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

      final l10n = resolveAppLocalizations();
      await _plugin.show(
        testNotificationId,
        l10n.notificationTestTitle,
        l10n.notificationTestBody,
        _buildTestNotificationDetails(l10n),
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

  /// Cancels only today's pending snooze follow-up notifications.
  Future<void> cancelSnoozeReminders() async {
    await init();
    if (!_initialized) return;
    try {
      await _cancelSnoozeSlots();
    } catch (error, stackTrace) {
      _logError(
        'ReminderService.cancelSnoozeReminders failed',
        error,
        stackTrace,
      );
    }
  }

  /// Cancels the daily reminder and all pending snooze/fallback reminders.
  Future<void> cancelDailyReminder() async {
    await init();
    if (!_initialized) return;
    try {
      await _cancelAllReminderSlots();
    } catch (error, stackTrace) {
      _logError('ReminderService.cancelDailyReminder failed', error, stackTrace);
    }
  }

  Future<void> _cancelSnoozeSlots() async {
    for (var i = 0; i < maxSnoozeFollowUps; i++) {
      await _plugin.cancel(snoozeReminderBaseId + i);
    }
  }

  Future<void> _cancelAllReminderSlots() async {
    await _plugin.cancel(dailyReminderId);
    for (var i = 0; i < nextDayFallbackCount; i++) {
      await _plugin.cancel(nextDayReminderBaseId + i);
    }
    await _cancelSnoozeSlots();
  }

  static String _buildPayload({
    int? hour,
    int? minute,
    required int snoozeMinutes,
  }) {
    return jsonEncode({
      'hour': ?hour,
      'minute': ?minute,
      'snoozeMinutes': snoozeMinutes,
    });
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
