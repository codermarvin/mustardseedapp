import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../../../core/theme/goal_colors.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../domain/entities/reading_goal.dart';

/// Horizontal botanical pill strip for switching between active [ReadingGoal]s,
/// adding a new goal, or opening goal management.
class GoalSwitcherBar extends StatelessWidget {
  const GoalSwitcherBar({
    super.key,
    required this.goals,
    required this.activeGoalId,
    this.selectedGoalId,
    required this.onSelectGoal,
    required this.onAddGoal,
    this.onManageGoals,
    this.completedTodayGoalIds = const {},
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  final List<ReadingGoal> goals;

  /// Persisted Active goal ID, always pinned to the start of the pill row.
  final String activeGoalId;

  /// Currently viewed/selected pill ID (defaults to [activeGoalId]).
  final String? selectedGoalId;
  final ValueChanged<ReadingGoal> onSelectGoal;
  final VoidCallback onAddGoal;
  final VoidCallback? onManageGoals;
  final Set<String> completedTodayGoalIds;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final effectiveSelectedId = selectedGoalId ?? activeGoalId;
    final orderedGoals = [
      ...goals.where((g) => g.id == activeGoalId),
      ...goals.where((g) => g.id != activeGoalId),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: padding,
      child: Row(
        children: [
          for (final goal in orderedGoals) ...[
            _GoalPill(
              goal: goal,
              selected: goal.id == effectiveSelectedId,
              wateredToday: completedTodayGoalIds.contains(goal.id),
              brightness: brightness,
              onTap: () => onSelectGoal(goal),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          _NewGoalPill(onTap: onAddGoal),
          if (onManageGoals != null) ...[
            const SizedBox(width: AppSpacing.xs),
            IconButton(
              tooltip: context.l10n.goalsManageTooltip,
              onPressed: onManageGoals,
              icon: const Icon(Icons.tune_rounded, size: 20),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ],
      ),
    );
  }
}

class _NewGoalPill extends StatelessWidget {
  const _NewGoalPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      shape: StadiumBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
          width: 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.add_rounded,
                size: 16,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 5),
              Text(
                context.l10n.goalsNewGoalButton,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoalPill extends StatelessWidget {
  const _GoalPill({
    required this.goal,
    required this.selected,
    required this.wateredToday,
    required this.brightness,
    required this.onTap,
  });

  final ReadingGoal goal;
  final bool selected;
  final bool wateredToday;
  final Brightness brightness;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = GoalColors.resolve(goal.colorId, brightness);

    return Material(
      color: selected ? palette.surface : theme.colorScheme.surfaceContainerLow,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected
              ? palette.accent
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
          width: selected ? 1.5 : 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (wateredToday)
                Icon(
                  Icons.check_circle_rounded,
                  size: 15,
                  color: palette.accent,
                )
              else
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: palette.accent,
                    shape: BoxShape.circle,
                  ),
                ),
              const SizedBox(width: 7),
              Text(
                goal.title,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: selected
                      ? palette.onSurface
                      : theme.colorScheme.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
