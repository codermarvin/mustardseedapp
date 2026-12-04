import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/backup_file_service.dart';
import '../../../../core/database/hive_models.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../reading_plan/application/providers/app_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _isBackupInFlight = false;

  @override
  Widget build(BuildContext context) {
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
          'Settings',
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
          const _SectionHeader(title: 'Appearance'),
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
                  segments: const [
                    ButtonSegment(
                      value: 'system',
                      label: Text(
                        'System',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      icon: Icon(Icons.brightness_auto_rounded, size: 18),
                    ),
                    ButtonSegment(
                      value: 'light',
                      label: Text(
                        'Light',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      icon: Icon(Icons.light_mode_rounded, size: 18),
                    ),
                    ButtonSegment(
                      value: 'dark',
                      label: Text(
                        'Dark',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      icon: Icon(Icons.dark_mode_rounded, size: 18),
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
          const _SectionHeader(title: 'Daily Reminder'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text(
                    'Gentle Daily Reminder',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Local notification on this device only',
                  ),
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
                        message:
                            'Notification permission denied. Please enable notifications in system settings.',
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
                    title: const Text('Reminder Time'),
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
                          );
                      if (!context.mounted) return;
                      if (!active) {
                        _showPermissionDeniedSnackBar(
                          context,
                          ref,
                          message:
                              'Notification permission denied. Please enable notifications in system settings.',
                        );
                      }
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.notifications_active_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    title: const Text(
                      'Send Test Notification',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Verify local notifications appear on this device',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      final sent = await ref
                          .read(mustardSeedProvider.notifier)
                          .sendTestNotification();
                      if (!context.mounted) return;
                      if (sent) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Test notification sent.'),
                          ),
                        );
                      } else {
                        _showPermissionDeniedSnackBar(
                          context,
                          ref,
                          message:
                              'Could not send test notification. Please enable notifications in system settings.',
                        );
                      }
                    },
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 18),
          const _SectionHeader(title: 'Reading Preferences'),
          Card(
            child: SwitchListTile(
              title: const Text(
                'Open Bible inside app (WebView)',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Restricted to trusted wol.jw.org & jw.org HTTPS pages. Turn off to always use your external browser.',
              ),
              value: settings.preferEmbeddedReader,
              onChanged: (v) => ref
                  .read(mustardSeedProvider.notifier)
                  .updatePreferEmbeddedReader(v),
            ),
          ),

          const SizedBox(height: 18),
          const _SectionHeader(title: 'Local Data & Backup'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.save_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text(
                    'Create Backup',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Save your reading progress, streaks, bookmarks, and reflections to a file',
                  ),
                  enabled: !_isBackupInFlight,
                  onTap: _isBackupInFlight ? null : _exportBackupToFile,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.restore_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text(
                    'Restore Backup',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Pick a saved backup file to restore your progress, bookmarks, reflections, and settings',
                  ),
                  enabled: !_isBackupInFlight,
                  onTap: _isBackupInFlight ? null : _restoreBackupFromFile,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.restart_alt_rounded,
                    color: theme.colorScheme.error,
                  ),
                  title: Text(
                    'Reset Reading Plan Checkmarks',
                    style: TextStyle(
                      color: theme.colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Starts the 364-day checklist fresh while preserving your lifetime sessions and achievements',
                  ),
                  onTap: () => _confirmReset(context, ref),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          const _SectionHeader(title: 'Privacy & About'),
          Card(
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.lock_outline_rounded),
                  title: Text(
                    'Private & Offline-First',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'No accounts, no analytics, no cloud tracking. Your reading schedule is bundled offline and your progress stays on your device in Hive.',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/icon/app_icon.png',
                      width: 40,
                      height: 40,
                      semanticLabel: 'Mustard Seed app icon',
                    ),
                  ),
                  title: const Text(
                    'Mustard Seed v1.0.0',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Start small. Grow steadily. Stay rooted.'),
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
          label: 'Open Settings',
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
    try {
      final result = await ref
          .read(mustardSeedProvider.notifier)
          .exportUserDataToFile();
      if (!context.mounted) return;
      if (result.isSaved) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup saved as ${result.fileName}.')),
        );
      }
    } on BackupFileException catch (error) {
      if (!context.mounted) return;
      _showErrorSnackBar(error.message);
    } catch (error, stackTrace) {
      _logError('Unexpected error exporting backup', error, stackTrace);
      if (!context.mounted) return;
      _showErrorSnackBar('Could not export backup file. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isBackupInFlight = false);
      }
    }
  }

  Future<void> _restoreBackupFromFile() async {
    if (_isBackupInFlight) return;
    setState(() => _isBackupInFlight = true);
    try {
      final ValidatedBackupSelection selection;
      try {
        selection = await ref
            .read(mustardSeedProvider.notifier)
            .pickAndValidateBackupFile();
      } on BackupValidationException catch (error) {
        if (!context.mounted) return;
        _showErrorSnackBar(error.message);
        return;
      } on FormatException catch (error) {
        if (!context.mounted) return;
        _showErrorSnackBar(error.message);
        return;
      } on BackupFileException catch (error) {
        if (!context.mounted) return;
        _showErrorSnackBar(error.message);
        return;
      } catch (error, stackTrace) {
        _logError('Unexpected error picking backup file', error, stackTrace);
        if (!context.mounted) return;
        _showErrorSnackBar('Could not open the selected backup file.');
        return;
      }

      if (!context.mounted) return;
      final payload = selection.payload;
      if (selection.isCancelled || payload == null) {
        return;
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Restore Local Data?'),
          content: Text(
            'Restoring "${selection.fileName ?? 'this backup'}" will replace all current local data on this device, including your reading progress, streaks, milestones, bookmarks, reflections, and settings. This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Restore Data'),
            ),
          ],
        ),
      );

      if (!context.mounted || confirmed != true) {
        return;
      }

      try {
        final restoreResult = await ref
            .read(mustardSeedProvider.notifier)
            .restoreBackupPayload(payload);
        if (!context.mounted) return;
        if (restoreResult.remindersPermissionDenied) {
          _showPermissionDeniedSnackBar(
            context,
            ref,
            message:
                'Local data restored. Notification permission was denied, so daily reminders were turned off.',
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Local data restored successfully.')),
          );
        }
      } catch (error, stackTrace) {
        _logError('Unexpected error restoring backup', error, stackTrace);
        if (!context.mounted) return;
        _showErrorSnackBar('Could not restore local data from backup.');
      }
    } finally {
      if (mounted) {
        setState(() => _isBackupInFlight = false);
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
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

  void _confirmReset(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Reading Plan?'),
        content: const Text(
          'This clears your daily schedule checkmarks so you can read through the 1-year schedule again. Your lifetime sessions, chapters read, longest streak, and milestones remain safely preserved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              await ref.read(mustardSeedProvider.notifier).resetReadingPlan();
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Reading plan reset. Lifetime achievements preserved.',
                    ),
                  ),
                );
              }
            },
            child: const Text('Reset Plan'),
          ),
        ],
      ),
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
