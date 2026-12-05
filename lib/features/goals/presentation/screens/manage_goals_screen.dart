import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../../../core/theme/goal_colors.dart';
import '../../../../core/widgets/botanical_states.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../../garden/presentation/widgets/mustard_plant_canvas.dart';
import '../../../reading_plan/application/providers/app_providers.dart';
import '../../../reading_plan/domain/entities/reading_plan.dart';
import '../../domain/entities/reading_goal.dart';
import '../../domain/goal_plan_resolver.dart';
import '../widgets/goal_reset_dialog.dart';

/// Screen for managing active and archived [ReadingGoal]s: switch active, edit,
/// reset progress, archive/restore, or delete custom goals.
class ManageGoalsScreen extends ConsumerWidget {
  const ManageGoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final appState = ref.watch(mustardSeedProvider);
    final basePlanAsync = ref.watch(readingPlanProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.goalsScreenTitle),
        actions: [
          FilledButton.tonalIcon(
            onPressed: () => context.push('/goals/new'),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(l10n.goalsNewGoalButton),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: basePlanAsync.when(
        loading: () => LoadingState(label: l10n.goalsLoadingLabel),
        error: (_, _) => EmptyState(
          icon: Icons.eco_outlined,
          title: l10n.goalsLoadErrorTitle,
          message: l10n.commonPleaseTryAgain,
          actionLabel: l10n.commonRetry,
          onAction: () => ref.invalidate(readingPlanProvider),
        ),
        data: (basePlan) {
          return ListView(
            padding: AppSpacing.screenPadding,
            children: [
              ReadingGoalsListBody(
                basePlan: basePlan,
                appState: appState,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Reusable Reading Goals list body (Active Goals with the Active goal on top,
/// followed by Archived Goals) shared by [ManageGoalsScreen] and [GrowthHistoryScreen].
class ReadingGoalsListBody extends StatelessWidget {
  const ReadingGoalsListBody({
    super.key,
    required this.basePlan,
    required this.appState,
    this.showNewGoalButton = false,
  });

  final ReadingPlan basePlan;
  final MustardSeedAppState appState;
  final bool showNewGoalButton;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final activeGoalId = appState.activeGoal.id;
    final activeGoals = [
      ...appState.activeGoals.where((g) => g.id == activeGoalId),
      ...appState.activeGoals.where((g) => g.id != activeGoalId),
    ];
    final archivedGoals = appState.archivedGoals;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.goalsActiveSectionTitle(activeGoals.length),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            if (showNewGoalButton)
              FilledButton.tonalIcon(
                onPressed: () => context.push('/goals/new'),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(l10n.goalsNewGoalButton),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final goal in activeGoals)
          _GoalManagementCard(
            goal: goal,
            basePlan: basePlan,
            appState: appState,
            isActiveSelection: goal.id == appState.activeGoal.id,
            canArchiveOrDelete: activeGoals.length > 1,
          ),
        if (archivedGoals.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.goalsArchivedSectionTitle(archivedGoals.length),
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final goal in archivedGoals)
            _GoalManagementCard(
              goal: goal,
              basePlan: basePlan,
              appState: appState,
              isActiveSelection: false,
              canArchiveOrDelete: true,
            ),
        ],
      ],
    );
  }
}

class _GoalManagementCard extends ConsumerWidget {
  const _GoalManagementCard({
    required this.goal,
    required this.basePlan,
    required this.appState,
    required this.isActiveSelection,
    required this.canArchiveOrDelete,
  });

  final ReadingGoal goal;
  final ReadingPlan basePlan;
  final MustardSeedAppState appState;
  final bool isActiveSelection;
  final bool canArchiveOrDelete;

  List<String> _findOverlappingGoalTitles() {
    final targetPlan = GoalPlanResolver.resolve(goal: goal, basePlan: basePlan);
    final targetChapters = GoalPlanResolver.chapterKeysForPlan(targetPlan);
    final titles = <String>[];
    for (final other in appState.goals) {
      if (other.id == goal.id) continue;
      final otherPlan = GoalPlanResolver.resolve(
        goal: other,
        basePlan: basePlan,
      );
      final otherChapters = GoalPlanResolver.chapterKeysForPlan(otherPlan);
      if (otherChapters.any(targetChapters.contains)) {
        titles.add(other.title);
      }
    }
    return titles;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final palette = GoalColors.resolve(goal.colorId, theme.brightness);
    final resolvedPlan = GoalPlanResolver.resolve(
      goal: goal,
      basePlan: basePlan,
    );
    final total = resolvedPlan.totalAssignments;
    final done = appState.completedAssignmentIdsForPlan(resolvedPlan).length;
    final pct = total > 0 ? (done / total).clamp(0.0, 1.0) : 0.0;
    final growth = appState.growthStateForGoal(goal.id);
    final stage = appState.growthStageForGoal(
      goal.id,
      totalGoalSessions: total,
    );
    final stageProgress = appState.stageProgressForGoal(
      goal.id,
      totalGoalSessions: total,
    );
    final condition = appState.plantConditionForGoal(goal.id);

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.card,
        side: BorderSide(
          color: isActiveSelection
              ? palette.accent
              : palette.border.withValues(alpha: 0.6),
          width: isActiveSelection ? 1.6 : 1.0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                MustardPlantCanvas(
                  stage: stage,
                  condition: condition,
                  stageProgress: stageProgress.progress,
                  lifetimeSessions: growth.lifetimeSessions,
                  size: 62,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: palette.accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              goal.title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (isActiveSelection) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: palette.surface,
                                borderRadius: AppRadii.fullPill,
                              ),
                              child: Text(
                                l10n.goalsActiveBadge,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: palette.onSurface,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.goalsCardProgressSummary(
                          done,
                          total,
                          growth.currentStreak,
                          stage.localizedTitle(l10n),
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: AppRadii.fullPill,
                        child: LinearProgressIndicator(
                          value: pct,
                          minHeight: 6,
                          color: palette.accent,
                          backgroundColor: palette.surface,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (goal.isActive && !isActiveSelection)
                  FilledButton.tonal(
                    onPressed: () async {
                      await ref
                          .read(mustardSeedProvider.notifier)
                          .setActiveGoal(goal.id);
                      ref.read(viewedGoalIdProvider.notifier).state = goal.id;
                    },
                    child: Text(l10n.goalsSetAsActiveButton),
                  ),
                if (goal.isArchived)
                  FilledButton.tonal(
                    onPressed: () async {
                      await ref
                          .read(mustardSeedProvider.notifier)
                          .unarchiveGoal(goal.id);
                      ref.read(viewedGoalIdProvider.notifier).state = goal.id;
                    },
                    child: Text(l10n.commonRestore),
                  ),
                if (!goal.isDefault)
                  OutlinedButton.icon(
                    onPressed: () => context.push('/goals/${goal.id}/edit'),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: Text(l10n.commonEdit),
                  ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final choice = await showGoalResetDialog(
                      context,
                      goal: goal,
                      overlappingGoalTitles: _findOverlappingGoalTitles(),
                    );
                    if (choice == null || !context.mounted) return;
                    await ref
                        .read(mustardSeedProvider.notifier)
                        .resetGoalProgress(
                          goal.id,
                          clearSharedChapters:
                              choice == GoalResetChoice.chaptersAndPlant,
                        );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          l10n.goalsProgressResetSnackBar(goal.title),
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.restart_alt_rounded, size: 16),
                  label: Text(l10n.commonReset),
                ),
                if (goal.isActive && canArchiveOrDelete)
                  TextButton.icon(
                    onPressed: () async {
                      await ref
                          .read(mustardSeedProvider.notifier)
                          .archiveGoal(goal.id);
                    },
                    icon: const Icon(Icons.archive_outlined, size: 16),
                    label: Text(l10n.commonArchive),
                  ),
                if (!goal.isDefault && canArchiveOrDelete)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                    ),
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text(l10n.goalsDeleteDialogTitle(goal.title)),
                          content: Text(l10n.goalsDeleteDialogContent),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(false),
                              child: Text(l10n.commonCancel),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: theme.colorScheme.error,
                                foregroundColor: theme.colorScheme.onError,
                              ),
                              onPressed: () => Navigator.of(ctx).pop(true),
                              child: Text(l10n.commonDelete),
                            ),
                          ],
                        ),
                      );
                      if (confirmed != true || !context.mounted) return;
                      await ref
                          .read(mustardSeedProvider.notifier)
                          .deleteGoal(goal.id);
                    },
                    icon: const Icon(Icons.delete_outline_rounded, size: 16),
                    label: Text(l10n.commonDelete),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
