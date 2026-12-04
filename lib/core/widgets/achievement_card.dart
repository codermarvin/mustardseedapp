import 'package:flutter/material.dart';

import '../../features/garden/domain/growth_engine.dart';
import '../../l10n/l10n_extensions.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';

/// Botanical milestone/achievement card with unlocked gold accents or
/// calm progress toward the next milestone.
class AchievementCard extends StatelessWidget {
  const AchievementCard({
    super.key,
    required this.milestone,
    required this.unlocked,
    required this.lifetimeSessions,
  });

  final MilestoneDefinition milestone;
  final bool unlocked;
  final int lifetimeSessions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final progress = milestone.requiredSessions > 0
        ? (lifetimeSessions / milestone.requiredSessions).clamp(0.0, 1.0)
        : 1.0;

    final badgeBg = unlocked
        ? (isDark
              ? AppColors.darkGold.withValues(alpha: 0.18)
              : AppColors.warmMustardSoft)
        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.65);

    final badgeColor = unlocked
        ? (isDark ? AppColors.darkGold : AppColors.mustardGold)
        : theme.colorScheme.onSurfaceVariant;

    return Card(
      color: unlocked
          ? (isDark ? AppColors.darkCard : AppColors.cardLight)
          : (isDark
                ? AppColors.darkSurface.withValues(alpha: 0.8)
                : AppColors.cardIvory),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: AppRadii.chip,
              ),
              child: Icon(
                unlocked
                    ? Icons.workspace_premium_rounded
                    : Icons.eco_outlined,
                color: badgeColor,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          milestone.localizedTitle(l10n),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: unlocked
                              ? (isDark
                                    ? AppColors.darkOliveAccent.withValues(
                                        alpha: 0.18,
                                      )
                                    : AppColors.softSage)
                              : theme.colorScheme.surfaceContainerHighest,
                          borderRadius: AppRadii.fullPill,
                        ),
                        child: Text(
                          unlocked
                              ? l10n.achievementUnlocked
                              : l10n.commonDayNumber(
                                  milestone.requiredSessions,
                                ),
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: unlocked
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    milestone.localizedDescription(l10n),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (!unlocked) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: AppRadii.fullPill,
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        backgroundColor: theme.colorScheme.primary.withValues(
                          alpha: 0.12,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
