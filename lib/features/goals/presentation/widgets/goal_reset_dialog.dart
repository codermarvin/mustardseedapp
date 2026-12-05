import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../../../l10n/l10n_extensions.dart';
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
  final l10n = context.l10n;
  final theme = Theme.of(context);
  return showDialog<GoalResetChoice>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.goalResetDialogTitle(goal.title)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.goalResetDialogPrompt,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.goalResetPlantOnlyDescription,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.goalResetChaptersAndPlantDescription,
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
                l10n.goalResetOverlappingWarning(
                  overlappingGoalTitles.join(', '),
                ),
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
          child: Text(l10n.commonCancel),
        ),
        OutlinedButton(
          onPressed: () => Navigator.of(ctx).pop(GoalResetChoice.plantOnly),
          child: Text(l10n.goalResetPlantOnlyButton),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
          ),
          onPressed: () =>
              Navigator.of(ctx).pop(GoalResetChoice.chaptersAndPlant),
          child: Text(l10n.goalResetChaptersAndPlantButton),
        ),
      ],
    ),
  );
}
