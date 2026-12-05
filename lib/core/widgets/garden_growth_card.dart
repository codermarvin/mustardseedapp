import 'package:flutter/material.dart';

import '../../features/garden/domain/growth_engine.dart';
import '../../features/garden/presentation/widgets/mustard_plant_canvas.dart';
import '../../l10n/l10n_extensions.dart';
import '../theme/app_theme.dart';
import '../theme/book_group_colors.dart';
import '../theme/design_tokens.dart';

/// Centerpiece botanical hero card on the Garden dashboard.
class GardenGrowthCard extends StatelessWidget {
  const GardenGrowthCard({
    super.key,
    required this.stage,
    required this.condition,
    required this.stageProgress,
    required this.lifetimeSessions,
    required this.currentStreak,
    required this.longestStreak,
    required this.lifetimeChapters,
    this.plantSize = 216,
    this.goalTitle,
    this.goalPalette,
  });

  final GrowthStage stage;
  final PlantCondition condition;
  final StageProgressInfo stageProgress;
  final int lifetimeSessions;
  final int currentStreak;
  final int longestStreak;
  final int lifetimeChapters;
  final double plantSize;
  final String? goalTitle;
  final BookGroupPalette? goalPalette;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: AppRadii.heroCard,
        boxShadow: AppShadows.card(theme.brightness),
      ),
      child: Card(
        color: goalPalette?.tintedCardColor(
          theme.colorScheme.surface,
          theme.brightness,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.heroCard,
          side: BorderSide(
            color: goalPalette != null
                ? goalPalette!.border
                : (isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : AppColors.deepOlive.withValues(alpha: 0.12)),
          ),
        ),
        child: Padding(
          padding: AppSpacing.cardPadding,
          child: Column(
            children: [
              if (goalTitle != null && goalTitle!.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (goalPalette != null) ...[
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: goalPalette!.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        goalTitle!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: goalPalette?.onSurface ??
                              theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(child: _ConditionPill(condition: condition)),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurface
                            : AppColors.warmIvory,
                        borderRadius: AppRadii.fullPill,
                      ),
                      child: Text(
                        l10n.gardenStageOfTotal(
                          stage.index + 1,
                          GrowthStage.values.length,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              MustardPlantCanvas(
                stage: stage,
                condition: condition,
                stageProgress: stageProgress.progress,
                lifetimeSessions: lifetimeSessions,
                size: plantSize,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                stage.localizedTitle(l10n),
                textAlign: TextAlign.center,
                style: AppTypography.editorialHeading(
                  context,
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                condition == PlantCondition.healthy
                    ? stage.localizedSubtitle(l10n)
                    : condition.localizedEncouragement(l10n),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _StageProgressBar(stageProgress: stageProgress),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _StatPill(
                      label: l10n.gardenStatStreak,
                      value: l10n.commonDaysShort(currentStreak),
                      icon: Icons.local_fire_department_rounded,
                      iconColor: isDark
                          ? AppColors.darkGold
                          : AppColors.mustardGold,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatPill(
                      label: l10n.gardenStatBest,
                      value: l10n.commonDaysShort(longestStreak),
                      icon: Icons.emoji_events_rounded,
                      iconColor: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatPill(
                      label: l10n.gardenStatChapters,
                      value: '$lifetimeChapters',
                      icon: Icons.auto_stories_rounded,
                      iconColor: isDark
                          ? const Color(0xFFC49E87)
                          : AppColors.earthBrown,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConditionPill extends StatelessWidget {
  const _ConditionPill({required this.condition});

  final PlantCondition condition;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bg;
    final Color fg;
    final IconData icon;

    switch (condition) {
      case PlantCondition.healthy:
        bg = isDark
            ? AppColors.darkOliveAccent.withValues(alpha: 0.18)
            : AppColors.softSage;
        fg = isDark ? AppColors.darkOliveAccent : AppColors.deepOlive;
        icon = Icons.spa_rounded;
        break;
      case PlantCondition.thirsty:
        bg = isDark
            ? AppColors.darkGold.withValues(alpha: 0.18)
            : AppColors.warmMustardSoft;
        fg = isDark ? AppColors.darkGold : AppColors.earthBrown;
        icon = Icons.water_drop_outlined;
        break;
      case PlantCondition.drooping:
      case PlantCondition.dormant:
        bg = isDark
            ? const Color(0xFF3A2E27)
            : const Color(0xFFF3E7DF);
        fg = isDark ? const Color(0xFFD9B7A2) : AppColors.earthBrown;
        icon = Icons.wb_twilight_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadii.fullPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              condition.localizedLabel(context.l10n),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StageProgressBar extends StatelessWidget {
  const _StageProgressBar({required this.stageProgress});

  final StageProgressInfo stageProgress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final nextStage = stageProgress.nextStage;
    final label = nextStage != null
        ? l10n.gardenNextStage(nextStage.localizedTitle(l10n))
        : l10n.gardenFullCanopy;
    final countText =
        '${stageProgress.sessionsInStage} / ${stageProgress.stageSpan}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              countText,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: AppRadii.fullPill,
          child: LinearProgressIndicator(
            key: const ValueKey('stage_progress_indicator'),
            value: stageProgress.progress,
            minHeight: 8,
            backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.14),
          ),
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurface.withValues(alpha: 0.85)
            : AppColors.warmIvory.withValues(alpha: 0.85),
        borderRadius: AppRadii.control,
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
