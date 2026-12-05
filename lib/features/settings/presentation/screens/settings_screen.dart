import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/analytics/analytics_events.dart';
import '../../../../core/database/backup_file_service.dart';
import '../../../../core/database/hive_models.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../../bible/domain/bible_version.dart';
import '../../../bible/domain/wol_language.dart';
import '../../../notifications/data/reminder_service.dart';
import '../../../reading_plan/application/providers/app_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _isBackupInFlight = false;
  bool _isResetInFlight = false;
  bool _isOpeningReview = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final appState = ref.watch(mustardSeedProvider);
    final settings = appState.settings;
    final theme = Theme.of(context);

    final reminderTime = TimeOfDay(
      hour: settings.reminderHour,
      minute: settings.reminderMinute,
    );
    final selectedThemeMode = AppTheme.parseThemeMode(settings.themeMode).name;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.settingsTitle,
          style: AppTypography.editorialHeading(
            context,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          _SectionHeader(title: l10n.settingsSectionAppearance),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  style: SegmentedButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    minimumSize: const Size(0, 48),
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 12,
                    ),
                  ),
                  segments: [
                    ButtonSegment(
                      value: 'system',
                      label: Text(
                        l10n.settingsThemeSystem,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      icon: const Icon(Icons.brightness_auto_rounded, size: 18),
                    ),
                    ButtonSegment(
                      value: 'light',
                      label: Text(
                        l10n.settingsThemeLight,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      icon: const Icon(Icons.light_mode_rounded, size: 18),
                    ),
                    ButtonSegment(
                      value: 'dark',
                      label: Text(
                        l10n.settingsThemeDark,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      icon: const Icon(Icons.dark_mode_rounded, size: 18),
                    ),
                  ],
                  selected: {selectedThemeMode},
                  onSelectionChanged: (selection) {
                    ref
                        .read(mustardSeedProvider.notifier)
                        .updateThemeMode(selection.first);
                  },
                ),
              ),
            ),
          ),

          const SizedBox(height: 18),
          _SectionHeader(title: l10n.settingsSectionDailyReminder),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: Text(
                    l10n.settingsGentleReminderTitle,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(l10n.settingsGentleReminderSubtitle),
                  value: settings.remindersEnabled,
                  onChanged: (enabled) async {
                    final active = await ref
                        .read(mustardSeedProvider.notifier)
                        .updateReminderSettings(
                          enabled: enabled,
                          hour: settings.reminderHour,
                          minute: settings.reminderMinute,
                        );
                    if (!context.mounted) return;
                    if (enabled && !active) {
                      _showPermissionDeniedSnackBar(
                        context,
                        ref,
                        message: l10n.settingsPermissionDenied,
                      );
                    }
                  },
                ),
                if (settings.remindersEnabled) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.schedule_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(l10n.settingsReminderTime),
                    trailing: Text(
                      reminderTime.format(context),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: reminderTime,
                      );
                      if (!context.mounted || picked == null) return;
                      final active = await ref
                          .read(mustardSeedProvider.notifier)
                          .updateReminderSettings(
                            enabled: true,
                            hour: picked.hour,
                            minute: picked.minute,
                            changedField: 'time',
                          );
                      if (!context.mounted) return;
                      if (!active) {
                        _showPermissionDeniedSnackBar(
                          context,
                          ref,
                          message: l10n.settingsPermissionDenied,
                        );
                      }
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: Icon(
                      Icons.snooze_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(
                      l10n.settingsSnoozeTitle,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(l10n.settingsSnoozeSubtitle),
                    value: settings.reminderSnoozeEnabled,
                    onChanged: (snoozeEnabled) async {
                      final active = await ref
                          .read(mustardSeedProvider.notifier)
                          .updateReminderSettings(
                            enabled: true,
                            hour: settings.reminderHour,
                            minute: settings.reminderMinute,
                            snoozeEnabled: snoozeEnabled,
                            snoozeMinutes: settings.reminderSnoozeMinutes,
                            changedField: 'snooze_toggle',
                          );
                      if (!context.mounted) return;
                      if (!active) {
                        _showPermissionDeniedSnackBar(
                          context,
                          ref,
                          message: l10n.settingsPermissionDenied,
                        );
                      }
                    },
                  ),
                  if (settings.reminderSnoozeEnabled) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.timer_outlined,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(l10n.settingsSnoozeInterval),
                      trailing: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value:
                              ReminderService.supportedSnoozeIntervals.contains(
                                settings.reminderSnoozeMinutes,
                              )
                              ? settings.reminderSnoozeMinutes
                              : ReminderService.defaultSnoozeMinutes,
                          items: ReminderService.supportedSnoozeIntervals
                              .map(
                                (minutes) => DropdownMenuItem<int>(
                                  value: minutes,
                                  child: Text(
                                    _formatSnoozeInterval(l10n, minutes),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (minutes) async {
                            if (minutes == null) return;
                            final active = await ref
                                .read(mustardSeedProvider.notifier)
                                .updateReminderSettings(
                                  enabled: true,
                                  hour: settings.reminderHour,
                                  minute: settings.reminderMinute,
                                  snoozeEnabled: true,
                                  snoozeMinutes: minutes,
                                  changedField: 'snooze_interval',
                                );
                            if (!context.mounted) return;
                            if (!active) {
                              _showPermissionDeniedSnackBar(
                                context,
                                ref,
                                message: l10n.settingsPermissionDenied,
                              );
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.notifications_active_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(
                      l10n.settingsSendTestNotificationTitle,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(l10n.settingsSendTestNotificationSubtitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      final sent = await ref
                          .read(mustardSeedProvider.notifier)
                          .sendTestNotification();
                      if (!context.mounted) return;
                      if (sent) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(l10n.settingsTestNotificationSent),
                          ),
                        );
                      } else {
                        _showPermissionDeniedSnackBar(
                          context,
                          ref,
                          message: l10n.settingsTestNotificationFailed,
                        );
                      }
                    },
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 18),
          _SectionHeader(title: l10n.settingsSectionReadingPreferences),
          Card(
            child: Column(
              children: [
                _PreferencePickerTile(
                  icon: Icons.menu_book_rounded,
                  title: l10n.settingsBibleVersionTitle,
                  selectedValue: settings.bibleVersion.name,
                  subtitle: l10n.settingsBibleVersionSubtitle,
                  onTap: () => _openBibleVersionPicker(context, settings),
                ),
                const Divider(height: 1),
                _PreferencePickerTile(
                  icon: Icons.translate_rounded,
                  title: l10n.settingsBibleLanguageTitle,
                  selectedValue: settings.bibleLanguage.name,
                  subtitle: l10n.settingsBibleLanguageSubtitle,
                  onTap: () => _openBibleLanguagePicker(context, settings),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: Text(
                    l10n.settingsPreferEmbeddedTitle,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(l10n.settingsPreferEmbeddedSubtitle),
                  value: settings.preferEmbeddedReader,
                  onChanged: (v) => ref
                      .read(mustardSeedProvider.notifier)
                      .updatePreferEmbeddedReader(v),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          _SectionHeader(title: l10n.settingsSectionLocalData),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.save_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text(
                    l10n.settingsCreateBackupTitle,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(l10n.settingsCreateBackupSubtitle),
                  enabled: !_isBackupInFlight && !_isResetInFlight,
                  onTap: (_isBackupInFlight || _isResetInFlight)
                      ? null
                      : _exportBackupToFile,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.restore_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text(
                    l10n.settingsRestoreBackupTitle,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(l10n.settingsRestoreBackupSubtitle),
                  enabled: !_isBackupInFlight && !_isResetInFlight,
                  onTap: (_isBackupInFlight || _isResetInFlight)
                      ? null
                      : _restoreBackupFromFile,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.restart_alt_rounded,
                    color: theme.colorScheme.error,
                  ),
                  title: Text(
                    l10n.settingsResetPlanTitle,
                    style: TextStyle(
                      color: theme.colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(l10n.settingsResetPlanSubtitle),
                  enabled: !_isBackupInFlight && !_isResetInFlight,
                  onTap: (_isBackupInFlight || _isResetInFlight)
                      ? null
                      : () => _confirmReset(context, ref),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          _SectionHeader(title: l10n.settingsSectionPrivacyAbout),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.lock_outline_rounded),
                  title: Text(
                    l10n.settingsPrivateOfflineTitle,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(l10n.settingsPrivateOfflineSubtitle),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: Icon(
                    Icons.insights_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text(
                    l10n.settingsAnalyticsTitle,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(l10n.settingsAnalyticsSubtitle),
                  value: settings.analyticsEnabled,
                  onChanged: (enabled) => ref
                      .read(mustardSeedProvider.notifier)
                      .updateAnalyticsEnabled(enabled, source: 'settings'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.star_outline_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text(
                    l10n.settingsRateAppTitle,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(_storeReviewSubtitle(l10n)),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  enabled: !_isOpeningReview,
                  onTap: _isOpeningReview ? null : _openStoreReview,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.asset(
                      'assets/icon/app_icon.png',
                      width: 24,
                      height: 24,
                      semanticLabel: l10n.appIconSemanticLabel,
                    ),
                  ),
                  title: Text(
                    l10n.appVersionTitle('1.0.0'),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(l10n.appTagline),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showPermissionDeniedSnackBar(
    BuildContext context,
    WidgetRef ref, {
    required String message,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: SnackBarAction(
          label: context.l10n.commonOpenSettings,
          onPressed: () {
            ref.read(mustardSeedProvider.notifier).openNotificationSettings();
          },
        ),
      ),
    );
  }

  Future<void> _exportBackupToFile() async {
    if (_isBackupInFlight) return;
    setState(() => _isBackupInFlight = true);
    final analytics = ref.read(analyticsServiceProvider);
    try {
      final result = await ref
          .read(mustardSeedProvider.notifier)
          .exportUserDataToFile();
      unawaited(
        analytics.logEvent(
          AnalyticsEventNames.backupExported,
          parameters: {'outcome': result.isSaved ? 'saved' : 'cancelled'},
        ),
      );
      if (!mounted) return;
      if (result.isSaved) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.l10n.settingsBackupSaved(result.fileName)),
          ),
        );
      }
    } on BackupFileException catch (error, stackTrace) {
      unawaited(
        analytics.logEvent(
          AnalyticsEventNames.backupExported,
          parameters: {'outcome': 'error', 'error_category': 'file_io'},
        ),
      );
      _logError('Backup file export error', error, stackTrace);
      if (!mounted) return;
      _showErrorSnackBar(context.l10n.settingsBackupExportError);
    } catch (error, stackTrace) {
      unawaited(
        analytics.logEvent(
          AnalyticsEventNames.backupExported,
          parameters: {'outcome': 'error', 'error_category': 'unexpected'},
        ),
      );
      _logError('Unexpected error exporting backup', error, stackTrace);
      if (!mounted) return;
      _showErrorSnackBar(context.l10n.settingsBackupExportError);
    } finally {
      if (mounted) {
        setState(() => _isBackupInFlight = false);
      }
    }
  }

  Future<void> _restoreBackupFromFile() async {
    if (_isBackupInFlight) return;
    setState(() => _isBackupInFlight = true);
    final analytics = ref.read(analyticsServiceProvider);
    final l10n = context.l10n;
    try {
      final ValidatedBackupSelection selection;
      try {
        selection = await ref
            .read(mustardSeedProvider.notifier)
            .pickAndValidateBackupFile();
      } on BackupValidationException catch (error) {
        unawaited(
          analytics.logEvent(
            AnalyticsEventNames.backupRestored,
            parameters: {'outcome': 'validation_error'},
          ),
        );
        if (!mounted) return;
        _showErrorSnackBar(
          _localizedBackupValidationError(l10n, error),
        );
        return;
      } on FormatException catch (error) {
        unawaited(
          analytics.logEvent(
            AnalyticsEventNames.backupRestored,
            parameters: {'outcome': 'validation_error'},
          ),
        );
        if (!mounted) return;
        _showErrorSnackBar(
          _localizedBackupValidationError(l10n, error),
        );
        return;
      } on BackupFileException catch (error, stackTrace) {
        unawaited(
          analytics.logEvent(
            AnalyticsEventNames.backupRestored,
            parameters: {'outcome': 'file_error'},
          ),
        );
        _logError('Backup file open error', error, stackTrace);
        if (!mounted) return;
        _showErrorSnackBar(l10n.settingsBackupOpenError);
        return;
      } catch (error, stackTrace) {
        unawaited(
          analytics.logEvent(
            AnalyticsEventNames.backupRestored,
            parameters: {'outcome': 'unexpected_error'},
          ),
        );
        _logError('Unexpected error picking backup file', error, stackTrace);
        if (!mounted) return;
        _showErrorSnackBar(l10n.settingsBackupOpenError);
        return;
      }

      if (!mounted) return;
      final payload = selection.payload;
      if (selection.isCancelled || payload == null) {
        unawaited(
          analytics.logEvent(
            AnalyticsEventNames.backupRestored,
            parameters: {'outcome': 'cancelled_pick'},
          ),
        );
        return;
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.settingsRestoreDialogTitle),
          content: Text(
            l10n.settingsRestoreDialogContent(
              selection.fileName ?? l10n.settingsBackupDefaultFileName,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.settingsRestoreDialogConfirm),
            ),
          ],
        ),
      );

      if (!mounted || confirmed != true) {
        unawaited(
          analytics.logEvent(
            AnalyticsEventNames.backupRestored,
            parameters: {'outcome': 'cancelled_confirm'},
          ),
        );
        return;
      }

      try {
        final restoreResult = await ref
            .read(mustardSeedProvider.notifier)
            .restoreBackupPayload(payload);
        unawaited(
          analytics.logEvent(
            AnalyticsEventNames.backupRestored,
            parameters: {
              'outcome': 'restored',
              'reminders_permission_denied':
                  restoreResult.remindersPermissionDenied,
            },
          ),
        );
        if (!mounted) return;
        if (restoreResult.remindersPermissionDenied) {
          _showPermissionDeniedSnackBar(
            context,
            ref,
            message: l10n.settingsRestoreSuccessPermissionDenied,
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.settingsRestoreSuccess)),
          );
        }
      } catch (error, stackTrace) {
        unawaited(
          analytics.logEvent(
            AnalyticsEventNames.backupRestored,
            parameters: {'outcome': 'unexpected_error'},
          ),
        );
        _logError('Unexpected error restoring backup', error, stackTrace);
        if (!mounted) return;
        _showErrorSnackBar(l10n.settingsRestoreError);
      }
    } finally {
      if (mounted) {
        setState(() => _isBackupInFlight = false);
      }
    }
  }

  Future<void> _openStoreReview() async {
    if (_isOpeningReview) return;
    setState(() => _isOpeningReview = true);
    try {
      final opened = await ref
          .read(mustardSeedProvider.notifier)
          .openStoreReviewListing();
      if (!mounted) return;
      if (!opened) {
        _showErrorSnackBar(context.l10n.settingsStoreListingError);
      }
    } catch (error, stackTrace) {
      _logError('Failed to open store review listing', error, stackTrace);
      if (!mounted) return;
      _showErrorSnackBar(context.l10n.settingsStoreListingError);
    } finally {
      if (mounted) {
        setState(() => _isOpeningReview = false);
      }
    }
  }

  static String _storeReviewSubtitle(AppLocalizations l10n) {
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS ||
      TargetPlatform.macOS => l10n.settingsRateAppSubtitleApple,
      TargetPlatform.android => l10n.settingsRateAppSubtitleAndroid,
      _ => l10n.settingsRateAppSubtitleDefault,
    };
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  static String _localizedBackupValidationError(
    AppLocalizations l10n,
    FormatException error,
  ) {
    final msg = error.message;
    if (msg.contains('Backup file is empty')) {
      return l10n.settingsBackupErrorEmpty;
    }
    if (msg.contains('10 MB')) {
      return l10n.settingsBackupErrorTooLarge;
    }
    if (msg.contains('not valid JSON') || msg.contains('not valid UTF-8')) {
      return l10n.settingsBackupErrorInvalidJson;
    }
    if (msg.contains('not a Mustard Seed backup') ||
        msg.contains('bundle identifier')) {
      return l10n.settingsBackupErrorWrongApp;
    }
    return l10n.settingsBackupErrorInvalidFormat;
  }

  static String _formatSnoozeInterval(AppLocalizations l10n, int minutes) {
    if (minutes % 60 == 0) {
      final hours = minutes ~/ 60;
      return l10n.durationHoursShort(hours);
    }
    return l10n.durationMinutesShort(minutes);
  }

  static void _logError(String message, Object error, StackTrace stackTrace) {
    developer.log(
      jsonEncode({
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'level': 'error',
        'message': message,
        'errorType': error.runtimeType.toString(),
        'errorMessage': error.toString(),
      }),
      name: 'SettingsScreen',
      error: error,
      stackTrace: stackTrace,
    );
  }

  Future<void> _openBibleVersionPicker(
    BuildContext context,
    UserSettings settings,
  ) async {
    final selected = await showModalBottomSheet<BibleVersion>(
      context: context,
      useSafeArea: true,
      builder: (_) => _BibleVersionPickerSheet(
        selectedVersion: settings.bibleVersion,
      ),
    );
    if (!mounted || selected == null) return;
    if (selected == settings.bibleVersion) return;

    try {
      final languageReset = await ref
          .read(mustardSeedProvider.notifier)
          .updateBibleVersion(selected);
      if (!mounted) return;
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(
          content: Text(
            languageReset
                ? this.context.l10n.settingsBibleVersionUpdatedWithEnglishReset(
                    selected.name,
                  )
                : this.context.l10n.settingsBibleVersionUpdated(selected.name),
          ),
        ),
      );
    } catch (error, stackTrace) {
      _logError('Failed to save Bible version', error, stackTrace);
      if (!mounted) return;
      _showErrorSnackBar(this.context.l10n.settingsBibleVersionSaveError);
    }
  }

  Future<void> _openBibleLanguagePicker(
    BuildContext context,
    UserSettings settings,
  ) async {
    final selected = await showModalBottomSheet<WolLanguage>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _BibleLanguagePickerSheet(
        selectedMepsSymbol: settings.bibleLanguage.mepsSymbol,
        bibleVersion: settings.bibleVersion,
      ),
    );
    if (!mounted || selected == null) return;
    if (selected.mepsSymbol == settings.bibleLanguage.mepsSymbol) return;

    try {
      await ref
          .read(mustardSeedProvider.notifier)
          .updateBibleLanguage(selected);
      if (!mounted) return;
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(
          content: Text(
            this.context.l10n.settingsBibleLanguageUpdated(selected.name),
          ),
        ),
      );
    } catch (error, stackTrace) {
      _logError('Failed to save Bible language', error, stackTrace);
      if (!mounted) return;
      _showErrorSnackBar(this.context.l10n.settingsBibleLanguageSaveError);
    }
  }

  void _confirmReset(BuildContext context, WidgetRef ref) {
    if (_isBackupInFlight || _isResetInFlight) return;
    final l10n = context.l10n;
    showDialog<void>(
      context: context,
      builder: (ctx) {
        var isSubmitting = false;
        return StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            title: Text(l10n.settingsResetDialogTitle),
            content: Text(l10n.settingsResetDialogContent),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
                child: Text(l10n.commonCancel),
              ),
              FilledButton(
                onPressed: isSubmitting
                    ? null
                    : () async {
                        if (_isResetInFlight) return;
                        setDialogState(() => isSubmitting = true);
                        if (mounted) {
                          setState(() => _isResetInFlight = true);
                        }
                        try {
                          await ref
                              .read(mustardSeedProvider.notifier)
                              .resetReadingPlan();
                          if (ctx.mounted) {
                            Navigator.of(ctx).pop();
                          }
                          if (mounted) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(content: Text(l10n.settingsResetSuccess)),
                            );
                          }
                        } catch (error, stackTrace) {
                          _logError(
                            'Failed to reset reading plan',
                            error,
                            stackTrace,
                          );
                          if (ctx.mounted) {
                            Navigator.of(ctx).pop();
                          }
                          if (mounted) {
                            _showErrorSnackBar(l10n.settingsResetError);
                          }
                        } finally {
                          if (mounted) {
                            setState(() => _isResetInFlight = false);
                          }
                        }
                      },
                child: Text(l10n.settingsResetDialogConfirm),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BibleVersionPickerSheet extends StatelessWidget {
  const _BibleVersionPickerSheet({required this.selectedVersion});

  final BibleVersion selectedVersion;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.settingsBibleVersionPickerTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.commonCancel,
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: BibleVersion.values.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final version = BibleVersion.values[index];
              final isSelected = version == selectedVersion;
              return ListTile(
                title: Text(
                  version.name,
                  style: TextStyle(
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? theme.colorScheme.primary : null,
                  ),
                ),
                subtitle: Text(
                  version.supportsMultipleLanguages
                      ? l10n.settingsBibleVersionAllLanguages
                      : l10n.settingsBibleVersionEnglishOnly,
                ),
                trailing: isSelected
                    ? Icon(Icons.check_rounded, color: theme.colorScheme.primary)
                    : null,
                onTap: () => Navigator.of(context).pop(version),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BibleLanguagePickerSheet extends ConsumerStatefulWidget {
  const _BibleLanguagePickerSheet({
    required this.selectedMepsSymbol,
    required this.bibleVersion,
  });

  final String selectedMepsSymbol;
  final BibleVersion bibleVersion;

  @override
  ConsumerState<_BibleLanguagePickerSheet> createState() =>
      _BibleLanguagePickerSheetState();
}

class _BibleLanguagePickerSheetState
    extends ConsumerState<_BibleLanguagePickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final supportsMultipleLanguages =
        widget.bibleVersion.supportsMultipleLanguages;
    final languagesAsync = supportsMultipleLanguages
        ? ref.watch(wolLanguagesProvider)
        : const AsyncValue<List<WolLanguage>>.data([WolLanguage.english]);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: supportsMultipleLanguages ? 0.85 : 0.45,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.settingsBibleLanguagePickerTitle,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.commonCancel,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            if (supportsMultipleLanguages)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: l10n.settingsBibleLanguageSearchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    isDense: true,
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
              )
            else
              Material(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.6,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.settingsBibleLanguageEnglishOnlyNotice(
                            widget.bibleVersion.name,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const Divider(height: 1),
            Expanded(
              child: languagesAsync.when(
                loading: () => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 12),
                      Text(l10n.settingsBibleLanguageLoading),
                    ],
                  ),
                ),
                error: (_, _) => Column(
                  children: [
                    Material(
                      color: theme.colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.wifi_off_rounded,
                              size: 18,
                              color: theme.colorScheme.onErrorContainer,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                l10n.settingsBibleLanguageLoadError,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  ref.invalidate(wolLanguagesProvider),
                              child: Text(l10n.commonRetry),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: _buildLanguageList(
                        context,
                        const [WolLanguage.english],
                        theme,
                        l10n,
                      ),
                    ),
                  ],
                ),
                data: (languages) =>
                    _buildLanguageList(context, languages, theme, l10n),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageList(
    BuildContext context,
    List<WolLanguage> languages,
    ThemeData theme,
    AppLocalizations l10n,
  ) {
    final filtered = _query.trim().isEmpty
        ? languages
        : languages.where((lang) => lang.matchesQuery(_query)).toList();

    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            l10n.settingsBibleLanguageEmpty,
            style: theme.textTheme.bodyMedium,
          ),
        ),
      );
    }

    return ListView.separated(
      itemCount: filtered.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final lang = filtered[index];
        final isSelected = lang.mepsSymbol == widget.selectedMepsSymbol;
        final hasDistinctVernacular =
            lang.vernacularName.trim().isNotEmpty &&
            lang.vernacularName.trim().toLowerCase() !=
                lang.name.trim().toLowerCase();

        return ListTile(
          title: Text(
            lang.name,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? theme.colorScheme.primary : null,
            ),
          ),
          subtitle: hasDistinctVernacular ? Text(lang.vernacularName) : null,
          trailing: isSelected
              ? Icon(Icons.check_rounded, color: theme.colorScheme.primary)
              : null,
          onTap: () => Navigator.of(context).pop(lang),
        );
      },
    );
  }
}

class _PreferencePickerTile extends StatelessWidget {
  const _PreferencePickerTile({
    required this.icon,
    required this.title,
    required this.selectedValue,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String selectedValue;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 4),
          Text(
            selectedValue,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(subtitle),
        ],
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
