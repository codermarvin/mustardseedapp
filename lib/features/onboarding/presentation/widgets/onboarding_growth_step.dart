import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../../garden/domain/growth_engine.dart';
import '../../../garden/presentation/widgets/mustard_plant_canvas.dart';

/// Step 2 of onboarding: interactive botanical stage preview and philosophy highlights.
class OnboardingGrowthStep extends StatefulWidget {
  const OnboardingGrowthStep({super.key});

  @override
  State<OnboardingGrowthStep> createState() => _OnboardingGrowthStepState();
}

class _OnboardingGrowthStepState extends State<OnboardingGrowthStep> {
  static const List<GrowthStage> _previewStages = [
    GrowthStage.mustardSeed,
    GrowthStage.sprout,
    GrowthStage.flourishingPlant,
    GrowthStage.matureTree,
  ];

  GrowthStage _selectedStage = GrowthStage.sprout;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.onboardingGrowthTitle,
            textAlign: TextAlign.center,
            style: AppTypography.editorialHeading(
              context,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.onboardingGrowthSubtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: MustardPlantCanvas(
              stage: _selectedStage,
              condition: PlantCondition.healthy,
              size: 164,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _selectedStage.localizedSubtitle(l10n),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: _previewStages.map((stage) {
              final selected = stage == _selectedStage;
              return ChoiceChip(
                label: Text(stage.localizedTitle(l10n)),
                selected: selected,
                onSelected: (_) => setState(() => _selectedStage = stage),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _OnboardingFeatureRow(
                    icon: Icons.menu_book_rounded,
                    title: l10n.onboardingFeaturePlanTitle,
                    subtitle: l10n.onboardingFeaturePlanSubtitle,
                  ),
                  const Divider(height: 20),
                  _OnboardingFeatureRow(
                    icon: Icons.spa_rounded,
                    title: l10n.onboardingFeatureGraceTitle,
                    subtitle: l10n.onboardingFeatureGraceSubtitle,
                  ),
                  const Divider(height: 20),
                  _OnboardingFeatureRow(
                    icon: Icons.lock_outline_rounded,
                    title: l10n.onboardingFeaturePrivacyTitle,
                    subtitle: l10n.onboardingFeaturePrivacySubtitle,
                  ),
                ],
              ),
            ),
          ),
        ],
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
