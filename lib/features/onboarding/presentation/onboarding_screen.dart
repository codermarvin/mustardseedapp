import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../l10n/l10n_extensions.dart';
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

  @override
  void initState() {
    super.initState();
    unawaited(
      ref
          .read(analyticsServiceProvider)
          .logEvent(AnalyticsEventNames.onboardingStarted),
    );
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
    );
    if (!mounted || picked == null) return;
    setState(() => _reminderTime = picked);
  }

  Future<void> _beginJourney({String ctaType = 'plant_seed'}) async {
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
            ctaType: ctaType,
          );
      if (!mounted) return;
      if (_enableReminders && !remindersActive) {
        final l10n = context.l10n;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.onboardingPermissionDenied),
            action: SnackBarAction(
              label: l10n.commonOpenSettings,
              onPressed: () {
                ref
                    .read(mustardSeedProvider.notifier)
                    .openNotificationSettings(source: 'onboarding');
              },
            ),
          ),
        );
      }
      context.go('/garden');
    } catch (error, stackTrace) {
      _logError('Failed to complete onboarding', error, stackTrace);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.onboardingSaveError)),
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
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
      name: 'OnboardingScreen',
      error: error,
      stackTrace: stackTrace,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkGold.withValues(alpha: 0.16)
                        : AppColors.warmMustardSoft,
                    borderRadius: AppRadii.fullPill,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: Image.asset(
                          'assets/icon/app_icon.png',
                          width: 18,
                          height: 18,
                          semanticLabel: l10n.appLogoSemanticLabel,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        l10n.appNameUppercase,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                          color: isDark
                              ? AppColors.darkGold
                              : AppColors.earthBrown,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Center(
                child: MustardPlantCanvas(
                  stage: GrowthStage.mustardSeed,
                  condition: PlantCondition.healthy,
                  size: 184,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.appTagline,
                textAlign: TextAlign.center,
                style: AppTypography.editorialHeading(
                  context,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.onboardingIntroBody,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 22),

              // Compact philosophy & schedule highlights
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _OnboardingFeatureRow(
                        icon: Icons.menu_book_rounded,
                        title: l10n.onboardingFeaturePlanTitle,
                        subtitle: l10n.onboardingFeaturePlanSubtitle,
                      ),
                      const Divider(height: 22),
                      _OnboardingFeatureRow(
                        icon: Icons.spa_rounded,
                        title: l10n.onboardingFeatureGraceTitle,
                        subtitle: l10n.onboardingFeatureGraceSubtitle,
                      ),
                      const Divider(height: 22),
                      _OnboardingFeatureRow(
                        icon: Icons.lock_outline_rounded,
                        title: l10n.onboardingFeaturePrivacyTitle,
                        subtitle: l10n.onboardingFeaturePrivacySubtitle,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l10n.onboardingReminderTitle,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(l10n.onboardingReminderSubtitle),
                        value: _enableReminders,
                        onChanged: _submitting
                            ? null
                            : (v) => setState(() => _enableReminders = v),
                      ),
                      if (_enableReminders) ...[
                        const Divider(height: 16),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            Icons.schedule_rounded,
                            color: theme.colorScheme.primary,
                          ),
                          title: Text(l10n.onboardingReminderTime),
                          trailing: TextButton(
                            onPressed: _submitting ? null : _pickTime,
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
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: _submitting ? null : _beginJourney,
                icon: const Icon(Icons.eco_rounded),
                label: Text(
                  _submitting
                      ? l10n.onboardingPlantingButton
                      : l10n.onboardingPlantButton,
                ),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: _submitting
                    ? null
                    : () {
                        setState(() => _enableReminders = false);
                        _beginJourney(ctaType: 'skip_reminders');
                      },
                child: Text(l10n.onboardingSkipReminders),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingFeatureRow extends StatelessWidget {
  const _OnboardingFeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.darkOliveAccent.withValues(alpha: 0.16)
                : AppColors.softSage,
            borderRadius: AppRadii.chip,
          ),
          child: Icon(icon, size: 19, color: theme.colorScheme.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
