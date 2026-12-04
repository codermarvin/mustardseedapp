import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:path_provider/path_provider.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../../l10n/l10n_extensions.dart';

/// Persisted reminder action recorded by a background notification isolate
/// before the main UI isolate synchronizes Hive settings.
class PendingBackgroundReminderAction {
  const PendingBackgroundReminderAction({
    this.dismissedDateKey,
    this.snoozedUntilIso,
  });

  final String? dismissedDateKey;
  final String? snoozedUntilIso;

  DateTime? get snoozedUntil =>
      snoozedUntilIso == null ? null : DateTime.tryParse(snoozedUntilIso!);
}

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
  ReminderService({
    Future<Directory> Function()? supportDirectoryProvider,
  }) : _supportDirectoryProvider =
           supportDirectoryProvider ?? getApplicationSupportDirectory;

  static const int dailyReminderId = 1001;
  static const int testNotificationId = 1002;
  static const int nextDayReminderBaseId = 1010;
  static const int nextDayFallbackCount = 7;
  static const int _sameWeekdayFallbackWeeks = 4;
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

  static const String _backgroundActionFileName =
      'reminder_background_action.json';
  static const MethodChannel _timezoneChannel = MethodChannel(
    'mustard_seed/timezone',
  );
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
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentSound: true,
      categoryIdentifier: reminderCategoryId,
    );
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
      iOS: darwinDetails,
      macOS: darwinDetails,
    );
  }

  static NotificationDetails _buildTestNotificationDetails(
    AppLocalizations l10n,
  ) {
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentSound: true,
    );
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        l10n.notificationChannelName,
        channelDescription: l10n.notificationChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: darwinDetails,
      macOS: darwinDetails,
    );
  }

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final Future<Directory> Function() _supportDirectoryProvider;
  bool _initialized = false;

  /// Optional foreground listener notified when the user taps a notification
  /// action (such as Snooze or Dismiss) while the app is running.
  void Function(String actionId, String? payload)? onNotificationAction;

  Future<void> init({bool registerBackgroundHandler = true}) async {
    if (_initialized || kIsWeb) return;
    try {
      tz.initializeTimeZones();
      tz.setLocalLocation(await _resolveDeviceLocation());
      final l10n = resolveAppLocalizations();
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      final darwinInit = DarwinInitializationSettings(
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
        iOS: darwinInit,
        macOS: darwinInit,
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

    unawaited(
      handleNotificationAction(
        actionId: actionId,
        payload: response.payload,
      ).catchError((Object error, StackTrace stackTrace) {
        _logError(
          'ReminderService._onNotificationResponse failed',
          error,
          stackTrace,
        );
      }),
    );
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
      final snoozeEnabled = parsed.snoozeEnabled ?? true;
      var handled = false;
      if (parsed.hour != null && parsed.minute != null) {
        handled = await scheduleDailyReminder(
          hour: parsed.hour!,
          minute: parsed.minute!,
          snoozeEnabled: snoozeEnabled,
          snoozeMinutes: snoozeMinutes,
          skipToday: true,
        );
      } else {
        await cancelSnoozeReminders();
        handled = _initialized;
      }
      if (handled) {
        final localNow = _initialized
            ? tz.TZDateTime.now(tz.local)
            : DateTime.now();
        await _persistBackgroundAction({
          'dismissedDateKey': _formatDateKey(localNow),
        });
      }
      return;
    }

    if (actionId == snoozeActionId) {
      final snoozed = await snoozeReminder(
        snoozeMinutes: snoozeMinutes,
        reminderHour: parsed.hour,
        reminderMinute: parsed.minute,
        snoozeEnabled: parsed.snoozeEnabled,
      );
      if (snoozed) {
        final snoozedUntil = DateTime.now().toUtc().add(
          Duration(minutes: snoozeMinutes),
        );
        await _persistBackgroundAction({
          'snoozedUntilIso': snoozedUntil.toIso8601String(),
        });
      }
    }
  }

  /// Reads and clears any pending reminder action persisted by a background
  /// notification isolate, returning `null` if none exists.
  Future<PendingBackgroundReminderAction?> consumeBackgroundAction() async {
    final file = await _getBackgroundActionFile();
    if (file == null) return null;
    try {
      if (!await file.exists()) return null;
      final raw = await file.readAsString();
      await file.delete();
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final dismissedDateKey = decoded['dismissedDateKey'] is String
          ? (decoded['dismissedDateKey'] as String).trim()
          : null;
      final snoozedUntilIso = decoded['snoozedUntilIso'] is String
          ? (decoded['snoozedUntilIso'] as String).trim()
          : null;
      if ((dismissedDateKey == null || dismissedDateKey.isEmpty) &&
          (snoozedUntilIso == null || snoozedUntilIso.isEmpty)) {
        return null;
      }
      return PendingBackgroundReminderAction(
        dismissedDateKey:
            dismissedDateKey != null && dismissedDateKey.isNotEmpty
            ? dismissedDateKey
            : null,
        snoozedUntilIso: snoozedUntilIso != null && snoozedUntilIso.isNotEmpty
            ? snoozedUntilIso
            : null,
      );
    } catch (error, stackTrace) {
      _logError(
        'ReminderService.consumeBackgroundAction failed',
        error,
        stackTrace,
      );
      return null;
    }
  }

  /// Parses JSON notification payloads safely, returning nulls for invalid data.
  static ({
    int? hour,
    int? minute,
    int? snoozeMinutes,
    bool? snoozeEnabled,
  }) parsePayload(String? payload) {
    if (payload == null || payload.trim().isEmpty) {
      return (hour: null, minute: null, snoozeMinutes: null, snoozeEnabled: null);
    }
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map) {
        return (
          hour: null,
          minute: null,
          snoozeMinutes: null,
          snoozeEnabled: null,
        );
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
      final snoozeEnabled = decoded['snoozeEnabled'] is bool
          ? decoded['snoozeEnabled'] as bool
          : null;
      return (
        hour: hour,
        minute: minute,
        snoozeMinutes: snoozeMinutes,
        snoozeEnabled: snoozeEnabled,
      );
    } catch (_) {
      return (hour: null, minute: null, snoozeMinutes: null, snoozeEnabled: null);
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

    return _collectSameDaySnoozeTimes<DateTime>(
      initialCandidate: candidate,
      endOfDay: endOfDay,
      year: now.year,
      month: now.month,
      day: now.day,
      interval: interval,
      addStep: (current, step) => current.add(step),
    );
  }

  /// Computes today's future auto-snooze timestamps directly in [now.location].
  @visibleForTesting
  static List<tz.TZDateTime> computeSnoozeTzScheduleTimes({
    required tz.TZDateTime now,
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

    final anchor = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day,
      clampedHour,
      clampedMinute,
    );
    final endOfDay = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day,
      23,
      59,
    );

    var candidate = anchor.add(interval);
    while (!candidate.isAfter(now) && !candidate.isAfter(endOfDay)) {
      candidate = candidate.add(interval);
    }

    return _collectSameDaySnoozeTimes<tz.TZDateTime>(
      initialCandidate: candidate,
      endOfDay: endOfDay,
      year: now.year,
      month: now.month,
      day: now.day,
      interval: interval,
      addStep: (current, step) => current.add(step),
    );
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

    return _collectSameDaySnoozeTimes<DateTime>(
      initialCandidate: now.add(interval),
      endOfDay: endOfDay,
      year: now.year,
      month: now.month,
      day: now.day,
      interval: interval,
      addStep: (current, step) => current.add(step),
    );
  }

  /// Computes manual snooze follow-ups directly in [now.location].
  @visibleForTesting
  static List<tz.TZDateTime> computeManualSnoozeTzScheduleTimes({
    required tz.TZDateTime now,
    required int snoozeMinutes,
  }) {
    final clampedInterval = snoozeMinutes.clamp(
      minSnoozeMinutes,
      maxSnoozeMinutes,
    );
    final interval = Duration(minutes: clampedInterval);
    final endOfDay = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day,
      23,
      59,
    );

    return _collectSameDaySnoozeTimes<tz.TZDateTime>(
      initialCandidate: now.add(interval),
      endOfDay: endOfDay,
      year: now.year,
      month: now.month,
      day: now.day,
      interval: interval,
      addStep: (current, step) => current.add(step),
    );
  }

  static List<T> _collectSameDaySnoozeTimes<T extends DateTime>({
    required T initialCandidate,
    required T endOfDay,
    required int year,
    required int month,
    required int day,
    required Duration interval,
    required T Function(T current, Duration step) addStep,
  }) {
    final result = <T>[];
    var candidate = initialCandidate;
    while (result.length < maxSnoozeFollowUps &&
        !candidate.isAfter(endOfDay) &&
        candidate.year == year &&
        candidate.month == month &&
        candidate.day == day) {
      result.add(candidate);
      candidate = addStep(candidate, interval);
    }
    return result;
  }

  Future<tz.Location> _resolveDeviceLocation() async {
    try {
      final timezoneName = await _timezoneChannel.invokeMethod<String>(
        'getLocalTimezone',
      );
      final trimmed = timezoneName?.trim();
      if (trimmed != null && trimmed.isNotEmpty) {
        final location = tz.timeZoneDatabase.locations[trimmed];
        if (location != null) {
          return location;
        }
      }
    } catch (_) {
      // Fall back to offset/abbreviation matching when native channel is absent.
    }
    return resolveLocalLocation();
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

      final macOsImpl = _plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >();
      final macOsGranted =
          await macOsImpl?.requestPermissions(
            alert: true,
            badge: false,
            sound: true,
          ) ??
          true;

      return androidGranted && iosGranted && macOsGranted;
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
      tz.setLocalLocation(await _resolveDeviceLocation());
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
        snoozeEnabled: snoozeEnabled,
      );

      final l10n = resolveAppLocalizations();
      final reminderDetails = _buildReminderNotificationDetails(l10n);

      await _cancelAllReminderSlots();

      if (skipToday && todayScheduled.isAfter(now)) {
        // DateTimeComponents.time ignores the date part on Android/iOS and fires
        // today if todayScheduled is still in the future. Schedule the other 6
        // weekdays with dayOfWeekAndTime so they recur indefinitely without
        // firing today, plus weekly one-shots for today's weekday.
        for (var dayOffset = 1; dayOffset < nextDayFallbackCount; dayOffset++) {
          final futureDate = tz.TZDateTime(
            tz.local,
            now.year,
            now.month,
            now.day + dayOffset,
            clampedHour,
            clampedMinute,
          );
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
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          );
        }
        for (var week = 1; week <= _sameWeekdayFallbackWeeks; week++) {
          final futureSameWeekday = tz.TZDateTime(
            tz.local,
            now.year,
            now.month,
            now.day + (nextDayFallbackCount * week),
            clampedHour,
            clampedMinute,
          );
          await _plugin.zonedSchedule(
            nextDayReminderBaseId + (nextDayFallbackCount - 1) + (week - 1),
            l10n.notificationDailyTitle,
            l10n.notificationDailyBody,
            futureSameWeekday,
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
          : tz.TZDateTime(
              tz.local,
              now.year,
              now.month,
              now.day + 1,
              clampedHour,
              clampedMinute,
            );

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

      final snoozeTimes = computeSnoozeTzScheduleTimes(
        now: now,
        hour: clampedHour,
        minute: clampedMinute,
        snoozeMinutes: clampedSnooze,
        snoozeEnabled: snoozeEnabled,
        skipToday: skipToday,
      );

      for (var i = 0; i < snoozeTimes.length; i++) {
        await _plugin.zonedSchedule(
          snoozeReminderBaseId + i,
          l10n.notificationSnoozeTitle,
          l10n.notificationSnoozeBody,
          snoozeTimes[i],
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
    bool? snoozeEnabled,
  }) async {
    await init();
    if (!_initialized) return false;
    try {
      tz.setLocalLocation(await _resolveDeviceLocation());
      final clampedSnooze = snoozeMinutes.clamp(
        minSnoozeMinutes,
        maxSnoozeMinutes,
      );
      final now = tz.TZDateTime.now(tz.local);
      final snoozeTimes = computeManualSnoozeTzScheduleTimes(
        now: now,
        snoozeMinutes: clampedSnooze,
      );
      if (snoozeTimes.isEmpty) {
        return false;
      }

      final payload = _buildPayload(
        hour: reminderHour,
        minute: reminderMinute,
        snoozeMinutes: clampedSnooze,
        snoozeEnabled: snoozeEnabled,
      );

      final l10n = resolveAppLocalizations();
      final reminderDetails = _buildReminderNotificationDetails(l10n);

      await _cancelSnoozeSlots();

      for (var i = 0; i < snoozeTimes.length; i++) {
        await _plugin.zonedSchedule(
          snoozeReminderBaseId + i,
          l10n.notificationSnoozeTitle,
          l10n.notificationSnoozeBody,
          snoozeTimes[i],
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
    const totalFallbackSlots =
        (nextDayFallbackCount - 1) + _sameWeekdayFallbackWeeks;
    for (var i = 0; i < totalFallbackSlots; i++) {
      await _plugin.cancel(nextDayReminderBaseId + i);
    }
    await _cancelSnoozeSlots();
  }

  Future<File?> _getBackgroundActionFile() async {
    if (kIsWeb) return null;
    try {
      final dir = await _supportDirectoryProvider();
      return File('${dir.path}/$_backgroundActionFileName');
    } catch (_) {
      return null;
    }
  }

  Future<void> _persistBackgroundAction(Map<String, Object?> data) async {
    final file = await _getBackgroundActionFile();
    if (file == null) return;
    try {
      await file.parent.create(recursive: true);
      await file.writeAsString(jsonEncode(data), flush: true);
    } catch (error, stackTrace) {
      _logError(
        'ReminderService._persistBackgroundAction failed',
        error,
        stackTrace,
      );
    }
  }

  static String _formatDateKey(DateTime dateTime) {
    final y = dateTime.year.toString().padLeft(4, '0');
    final m = dateTime.month.toString().padLeft(2, '0');
    final d = dateTime.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String _buildPayload({
    int? hour,
    int? minute,
    required int snoozeMinutes,
    bool? snoozeEnabled,
  }) {
    return jsonEncode({
      'hour': ?hour,
      'minute': ?minute,
      'snoozeMinutes': snoozeMinutes,
      'snoozeEnabled': ?snoozeEnabled,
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
