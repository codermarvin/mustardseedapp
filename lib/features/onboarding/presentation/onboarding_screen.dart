import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../garden/domain/growth_engine.dart';
import '../../garden/presentation/widgets/mustard_plant_canvas.dart';
import '../../reading_plan/application/providers/app_providers.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  bool _enableReminders = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 7, minute: 30);
  bool _submitting = false;

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
    );
    if (!mounted || picked == null) return;
    setState(() => _reminderTime = picked);
  }

  Future<void> _beginJourney() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final remindersActive = await ref
          .read(mustardSeedProvider.notifier)
          .completeOnboarding(
            selectedPlanId: 'sbr_one_year',
            enableReminders: _enableReminders,
            reminderHour: _reminderTime.hour,
            reminderMinute: _reminderTime.minute,
          );
      if (!mounted) return;
      if (_enableReminders && !remindersActive) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Notification permission denied. You can enable daily reminders later in Settings.',
            ),
          ),
        );
      }
      context.go('/garden');
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warmMustardSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'MUSTARD SEED',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                      color: AppColors.earthBrown,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Center(
                child: MustardPlantCanvas(
                  stage: GrowthStage.mustardSeed,
                  condition: PlantCondition.healthy,
                  size: 190,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Start small. Grow steadily. Stay rooted.',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Every completed Bible reading nourishes your mustard seed into a flourishing tree. No accounts, no pressure, and your lifetime progress is always preserved.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.menu_book_rounded,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Reading Schedule',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Bible Reading Schedule (One-Year Plan)',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '364 daily chapter groups covering all 66 books and 1,189 chapters, available completely offline with historical and chronological markers.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Gentle Daily Reminder',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text(
                          'Optional local notification (you can skip or change anytime)',
                        ),
                        value: _enableReminders,
                        onChanged: (v) => setState(() => _enableReminders = v),
                      ),
                      if (_enableReminders) ...[
                        const Divider(height: 16),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.schedule_rounded),
                          title: const Text('Reminder Time'),
                          trailing: TextButton(
                            onPressed: _pickTime,
                            child: Text(
                              _reminderTime.format(context),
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
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _submitting ? null : _beginJourney,
                icon: const Icon(Icons.eco_rounded),
                label: Text(_submitting ? 'Planting...' : 'Plant Your Seed'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _submitting
                    ? null
                    : () {
                        setState(() => _enableReminders = false);
                        _beginJourney();
                      },
                child: const Text('Skip reminders and begin'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
