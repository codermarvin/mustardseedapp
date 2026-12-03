import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../reading_plan/application/providers/app_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appState = ref.watch(mustardSeedProvider);
    final settings = appState.settings;
    final theme = Theme.of(context);

    final reminderTime = TimeOfDay(
      hour: settings.reminderHour,
      minute: settings.reminderMinute,
    );
    final selectedThemeMode = AppTheme.parseThemeMode(settings.themeMode).name;
    final clampedFontSize = settings.readingFontSize.clamp(14.0, 26.0);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _SectionHeader(title: 'Appearance'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'system',
                    label: Text('System'),
                    icon: Icon(Icons.brightness_auto_rounded, size: 18),
                  ),
                  ButtonSegment(
                    value: 'light',
                    label: Text('Light'),
                    icon: Icon(Icons.light_mode_rounded, size: 18),
                  ),
                  ButtonSegment(
                    value: 'dark',
                    label: Text('Dark'),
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

          const SizedBox(height: 18),
          _SectionHeader(title: 'Daily Reminder'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Gentle Daily Reminder'),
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
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Notification permission denied. Please enable notifications in system settings.',
                          ),
                        ),
                      );
                    }
                  },
                ),
                if (settings.remindersEnabled) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.schedule_rounded),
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
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Notification permission denied. Please enable notifications in system settings.',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 18),
          _SectionHeader(title: 'Reading Preferences'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Open Bible inside app (WebView)'),
                  subtitle: const Text(
                    'Restricted to trusted wol.jw.org & jw.org HTTPS pages. Turn off to always use your external browser.',
                  ),
                  value: settings.preferEmbeddedReader,
                  onChanged: (v) => ref
                      .read(mustardSeedProvider.notifier)
                      .updatePreferEmbeddedReader(v),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      const Text('Reading Text Size'),
                      Expanded(
                        child: Slider(
                          value: clampedFontSize,
                          min: 14,
                          max: 26,
                          divisions: 6,
                          label: '${clampedFontSize.round()}',
                          onChanged: (v) => ref
                              .read(mustardSeedProvider.notifier)
                              .updateReadingFontSize(v),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          _SectionHeader(title: 'Local Data & Backup'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.download_rounded),
                  title: const Text('Export Local Data (JSON)'),
                  subtitle: const Text(
                    'Copy your reading progress, streaks, bookmarks, and reflections',
                  ),
                  onTap: () => _showExportDialog(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.restart_alt_rounded,
                    color: theme.colorScheme.error,
                  ),
                  title: Text(
                    'Reset Reading Plan Checkmarks',
                    style: TextStyle(color: theme.colorScheme.error),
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
          _SectionHeader(title: 'Privacy & About'),
          Card(
            child: Column(
              children: const [
                ListTile(
                  leading: Icon(Icons.lock_outline_rounded),
                  title: Text('Private & Offline-First'),
                  subtitle: Text(
                    'No accounts, no analytics, no cloud tracking. Your reading schedule is bundled offline and your progress stays on your device in Hive.',
                  ),
                ),
                Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.eco_rounded),
                  title: Text('Mustard Seed v1.0.0'),
                  subtitle: Text(
                    'Start small. Grow steadily. Stay rooted.\nID: com.marvinaquino.mustardseed.app',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showExportDialog(BuildContext context, WidgetRef ref) {
    final json = ref.read(mustardSeedProvider.notifier).exportUserDataJson();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Export Local Data'),
        content: SizedBox(
          width: double.maxFinite,
          height: 260,
          child: SingleChildScrollView(
            child: SelectableText(
              json,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: json));
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Backup JSON copied to clipboard.'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copy JSON'),
          ),
        ],
      ),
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
