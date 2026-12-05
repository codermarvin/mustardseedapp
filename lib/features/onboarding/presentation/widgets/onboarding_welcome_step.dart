import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../../garden/domain/growth_engine.dart';
import '../../../garden/presentation/widgets/mustard_plant_canvas.dart';

/// Step 1 of onboarding: warm welcome, brand identity, and backup restore entry.
class OnboardingWelcomeStep extends StatelessWidget {
  const OnboardingWelcomeStep({
    super.key,
    required this.isBusy,
    required this.onRestoreBackup,
  });

  final bool isBusy;
  final VoidCallback onRestoreBackup;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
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
                      color: isDark ? AppColors.darkGold : AppColors.earthBrown,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Center(
            child: MustardPlantCanvas(
              stage: GrowthStage.mustardSeed,
              condition: PlantCondition.healthy,
              size: 196,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            l10n.appTagline,
            textAlign: TextAlign.center,
            style: AppTypography.editorialHeading(
              context,
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.onboardingIntroBody,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 28),
          Center(
            child: TextButton.icon(
              onPressed: isBusy ? null : onRestoreBackup,
              icon: const Icon(Icons.restore_rounded, size: 18),
              label: Text(l10n.onboardingRestoreBackup),
            ),
          ),
        ],
      ),
    );
  }
}
