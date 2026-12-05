import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../domain/entities/reading_goal.dart';

/// User choice returned from [showGoalResetDialog].
enum GoalResetChoice {
  plantOnly,
  chaptersAndPlant,
}

/// Shows the two-option Reset Progress dialog for [goal], listing any
/// [overlappingGoalTitles] that share chapters with it.
Future<GoalResetChoice?> showGoalResetDialog(
  BuildContext context, {
  required ReadingGoal goal,
  List<String> overlappingGoalTitles = const [],
}) {
  final theme = Theme.of(context);
  return showDialog<GoalResetChoice>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Reset "${goal.title}"?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Choose how you want to reset this goal:',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            '• Plant & streak only: Restarts this plant from a seed while keeping shared read chapters intact.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '• Chapters & plant: Clears this goal\'s chapters across all synced goals and resets this plant.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (overlappingGoalTitles.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer.withValues(alpha: 0.45),
                borderRadius: AppRadii.chip,
              ),
              child: Text(
                'Clearing chapters will also update synced progress in: ${overlappingGoalTitles.join(', ')}.',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onErrorContainer,
                ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
        OutlinedButton(
          onPressed: () => Navigator.of(ctx).pop(GoalResetChoice.plantOnly),
          child: const Text('Plant & Streak Only'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
          ),
          onPressed: () =>
              Navigator.of(ctx).pop(GoalResetChoice.chaptersAndPlant),
          child: const Text('Chapters & Plant'),
        ),
      ],
    ),
  );
}
