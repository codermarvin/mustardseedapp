import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../l10n/l10n_extensions.dart';

/// Preset reminder times offered during onboarding.
enum OnboardingReminderPreset {
  morning(hour: 7, minute: 30),
  midday(hour: 12, minute: 30),
  evening(hour: 20, minute: 30);

  const OnboardingReminderPreset({required this.hour, required this.minute});

  final int hour;
  final int minute;

  TimeOfDay get timeOfDay => TimeOfDay(hour: hour, minute: minute);

  bool matches(TimeOfDay time) => time.hour == hour && time.minute == minute;
}

/// Step 4 of onboarding: optional local daily reminder with quick time presets.
class OnboardingReminderStep extends StatelessWidget {
  const OnboardingReminderStep({
    super.key,
    required this.enableReminders,
    required this.reminderTime,
    required this.isBusy,
    required this.onToggleReminders,
    required this.onSelectTime,
    required this.onPickCustomTime,
  });

  final bool enableReminders;
  final TimeOfDay reminderTime;
  final bool isBusy;
  final ValueChanged<bool> onToggleReminders;
  final ValueChanged<TimeOfDay> onSelectTime;
  final VoidCallback onPickCustomTime;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isCustomTime = !OnboardingReminderPreset.values.any(
      (preset) => preset.matches(reminderTime),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark
                    ? AppColors.darkOliveAccent.withValues(alpha: 0.16)
                    : AppColors.softSage,
              ),
              child: Icon(
                Icons.notifications_active_outlined,
                size: 34,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.onboardingReminderStepTitle,
            textAlign: TextAlign.center,
            style: AppTypography.editorialHeading(
              context,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.onboardingReminderStepSubtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      l10n.onboardingReminderTitle,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(l10n.onboardingReminderSubtitle),
                    value: enableReminders,
                    onChanged: isBusy ? null : onToggleReminders,
                  ),
                  if (enableReminders) ...[
                    const Divider(height: 20),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: Text(l10n.onboardingReminderPresetMorning),
                          selected: OnboardingReminderPreset.morning.matches(
                            reminderTime,
                          ),
                          onSelected: isBusy
                              ? null
                              : (_) => onSelectTime(
                                  OnboardingReminderPreset.morning.timeOfDay,
                                ),
                        ),
                        ChoiceChip(
                          label: Text(l10n.onboardingReminderPresetMidday),
                          selected: OnboardingReminderPreset.midday.matches(
                            reminderTime,
                          ),
                          onSelected: isBusy
                              ? null
                              : (_) => onSelectTime(
                                  OnboardingReminderPreset.midday.timeOfDay,
                                ),
                        ),
                        ChoiceChip(
                          label: Text(l10n.onboardingReminderPresetEvening),
                          selected: OnboardingReminderPreset.evening.matches(
                            reminderTime,
                          ),
                          onSelected: isBusy
                              ? null
                              : (_) => onSelectTime(
                                  OnboardingReminderPreset.evening.timeOfDay,
                                ),
                        ),
                        ChoiceChip(
                          label: Text(l10n.onboardingReminderPresetCustom),
                          selected: isCustomTime,
                          onSelected: isBusy ? null : (_) => onPickCustomTime(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.schedule_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(l10n.onboardingReminderTime),
                      trailing: TextButton(
                        onPressed: isBusy ? null : onPickCustomTime,
                        child: Text(
                          reminderTime.format(context),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
