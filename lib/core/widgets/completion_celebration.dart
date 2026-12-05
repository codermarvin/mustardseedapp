import 'package:flutter/material.dart';

import '../../features/garden/domain/growth_engine.dart';
import '../../features/garden/presentation/widgets/mustard_plant_canvas.dart';
import '../../features/reading_plan/application/providers/app_providers.dart';
import '../../l10n/l10n_extensions.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';

/// Graceful, non-spammy botanical completion celebration sheet shown when a
/// user completes a reading assignment.
class CompletionCelebration extends StatelessWidget {
  const CompletionCelebration({
    super.key,
    required this.assignmentTitle,
    required this.feedback,
    required this.currentStage,
    required this.stageProgress,
    required this.currentStreak,
    required this.lifetimeSessions,
  });

  final String assignmentTitle;
  final CompletionFeedback feedback;
  final GrowthStage currentStage;
  final double stageProgress;
  final int currentStreak;
  final int lifetimeSessions;

  static Future<void> show(
    BuildContext context, {
    required String assignmentTitle,
    required CompletionFeedback feedback,
    required GrowthStage currentStage,
    required double stageProgress,
    required int currentStreak,
    required int lifetimeSessions,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => CompletionCelebration(
        assignmentTitle: assignmentTitle,
        feedback: feedback,
        currentStage: currentStage,
        stageProgress: stageProgress,
        currentStreak: currentStreak,
        lifetimeSessions: lifetimeSessions,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final headline = feedback.stageUpgraded && feedback.newStage != null
        ? l10n.celebrationStageUpgraded(
            feedback.newStage!.localizedTitle(l10n),
          )
        : (feedback.wasRestored
              ? l10n.celebrationPlantRestored
              : l10n.celebrationGardenNourished);

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(AppSpacing.md),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : AppColors.cardLight,
          borderRadius: AppRadii.heroCard,
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : AppColors.deepOlive.withValues(alpha: 0.14),
          ),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outline,
                  borderRadius: AppRadii.fullPill,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              MustardPlantCanvas(
                stage: currentStage,
                condition: PlantCondition.healthy,
                stageProgress: stageProgress,
                lifetimeSessions: lifetimeSessions,
                size: 136,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                headline,
                textAlign: TextAlign.center,
                style: AppTypography.editorialHeading(
                  context,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.celebrationSummary(assignmentTitle, currentStreak),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (feedback.unlockedMilestones.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkGold.withValues(alpha: 0.14)
                        : AppColors.warmMustardSoft,
                    borderRadius: AppRadii.control,
                  ),
                  child: Column(
                    children: [
                      for (
                        var i = 0;
                        i < feedback.unlockedMilestones.length;
                        i++
                      ) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Icon(
                              Icons.workspace_premium_rounded,
                              color: isDark
                                  ? AppColors.darkGold
                                  : AppColors.mustardGold,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.celebrationMilestoneUnlocked(
                                      feedback.unlockedMilestones[i]
                                          .localizedTitle(l10n),
                                    ),
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    feedback.unlockedMilestones[i]
                                        .localizedDescription(l10n),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.commonContinue),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
