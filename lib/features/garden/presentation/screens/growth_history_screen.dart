import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/analytics/analytics_events.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/theme/goal_colors.dart';
import '../../../../core/widgets/achievement_card.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/botanical_states.dart';
import '../../../../core/widgets/weekly_progress.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../../goals/domain/goal_plan_resolver.dart';
import '../../../goals/presentation/screens/manage_goals_screen.dart';
import '../../../goals/presentation/widgets/active_goal_title_header.dart';
import '../../../reading_plan/application/providers/app_providers.dart';
import '../../domain/growth_engine.dart';
import '../widgets/mustard_plant_canvas.dart';

enum _GrowthViewScope { activeGoal, wholeGarden, readingGoals }

class GrowthHistoryScreen extends ConsumerStatefulWidget {
  const GrowthHistoryScreen({super.key});

  @override
  ConsumerState<GrowthHistoryScreen> createState() =>
      _GrowthHistoryScreenState();
}

class _GrowthHistoryScreenState extends ConsumerState<GrowthHistoryScreen> {
  _GrowthViewScope _scope = _GrowthViewScope.activeGoal;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final appState = ref.watch(mustardSeedProvider);
    final engine = ref.watch(growthEngineProvider);
    final basePlanAsync = ref.watch(readingPlanProvider);
    final basePlan = basePlanAsync.valueOrNull;
    final activeGoal = appState.activeGoal;
    final activePlan = ref.watch(activeGoalPlanProvider).valueOrNull;
    final totalGoalSessions = activeGoal.isDefault
        ? null
        : activePlan?.totalAssignments;
    final activeGrowth = appState.growthStateForGoal(activeGoal.id);
    final activeStage = appState.growthStageForGoal(
      activeGoal.id,
      totalGoalSessions: totalGoalSessions,
    );
    final activeCondition = appState.plantConditionForGoal(activeGoal.id);
    final activeStageProgress = appState.stageProgressForGoal(
      activeGoal.id,
      totalGoalSessions: totalGoalSessions,
    );
    final stageThresholds = engine.stageThresholdsForGoal(totalGoalSessions);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activePalette = GoalColors.resolve(
      activeGoal.colorId,
      theme.brightness,
    );
    final unlockedIds = activeGrowth.unlockedMilestoneIds.toSet();
    final unlockedCount = engine.milestones
        .where((m) => unlockedIds.contains(m.id))
        .length;
    final nextMilestone = engine.nextMilestone(activeGrowth.lifetimeSessions);
    final nextMilestoneProgress =
        nextMilestone != null && nextMilestone.requiredSessions > 0
        ? (activeGrowth.lifetimeSessions / nextMilestone.requiredSessions)
              .clamp(0.0, 1.0)
        : 1.0;

    return Scaffold(
      appBar: AppHeader(
        title: l10n.growthScreenTitle,
        useEditorialSerif: true,
        onSettingsTap: () => context.push('/settings'),
      ),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          SegmentedButton<_GrowthViewScope>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment<_GrowthViewScope>(
                value: _GrowthViewScope.activeGoal,
                icon: const Icon(Icons.eco_outlined, size: 17),
                label: Text(l10n.growthScopeActiveGoal),
              ),
              ButtonSegment<_GrowthViewScope>(
                value: _GrowthViewScope.wholeGarden,
                icon: const Icon(Icons.park_outlined, size: 17),
                label: Text(l10n.growthScopeGarden),
              ),
              ButtonSegment<_GrowthViewScope>(
                value: _GrowthViewScope.readingGoals,
                icon: const Icon(Icons.flag_outlined, size: 17),
                label: Text(l10n.growthScopeGoals),
              ),
            ],
            selected: {_scope},
            onSelectionChanged: (selection) {
              final nextScope = selection.first;
              if (nextScope == _scope) return;
              setState(() => _scope = nextScope);
              final scopeName = switch (nextScope) {
                _GrowthViewScope.activeGoal => 'active_goal',
                _GrowthViewScope.wholeGarden => 'whole_garden',
                _GrowthViewScope.readingGoals => 'reading_goals',
              };
              unawaited(
                ref.read(analyticsServiceProvider).logEvent(
                  AnalyticsEventNames.growthScopeSelected,
                  parameters: {'scope': scopeName},
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),

          if (_scope == _GrowthViewScope.readingGoals) ...[
            basePlanAsync.when(
              loading: () => LoadingState(label: l10n.goalsLoadingLabel),
              error: (_, _) => EmptyState(
                icon: Icons.eco_outlined,
                title: l10n.goalsLoadErrorTitle,
                message: l10n.commonPleaseTryAgain,
                actionLabel: l10n.commonRetry,
                onAction: () => ref.invalidate(readingPlanProvider),
              ),
              data: (loadedPlan) => ReadingGoalsListBody(
                basePlan: loadedPlan,
                appState: appState,
                showNewGoalButton: true,
              ),
            ),
          ] else ...[
            if (_scope == _GrowthViewScope.activeGoal) ...[
              ActiveGoalTitleHeader(goal: activeGoal),
              const SizedBox(height: AppSpacing.sm),
            ] else ...[
            Card(
              shape: RoundedRectangleBorder(borderRadius: AppRadii.heroCard),
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.growthWholeGardenTitle,
                      style: AppTypography.editorialHeading(
                        context,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.growthWholeGardenSummary(
                        appState.wholeGardenUniqueChaptersRead,
                        appState.wholeGardenTotalSessions,
                        appState.wholeGardenLongestStreak,
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    for (final goal in appState.goals) ...[
                      Builder(
                        builder: (context) {
                          final gPlan = basePlan == null
                              ? null
                              : GoalPlanResolver.resolve(
                                  goal: goal,
                                  basePlan: basePlan,
                                );
                          final gTotal = gPlan?.totalAssignments ?? 364;
                          final gDone = gPlan == null
                              ? appState
                                    .growthStateForGoal(goal.id)
                                    .lifetimeSessions
                              : appState
                                    .completedAssignmentIdsForPlan(gPlan)
                                    .length;
                          final gPalette = GoalColors.resolve(
                            goal.colorId,
                            theme.brightness,
                          );
                          final gStage = appState.growthStageForGoal(
                            goal.id,
                            totalGoalSessions: gTotal,
                          );
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 5),
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: gPalette.accent,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        goal.isArchived
                                            ? l10n.growthGoalArchivedLabel(
                                                goal.title,
                                              )
                                            : goal.title,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '$gDone/$gTotal · ${gStage.localizedTitle(l10n)}',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // Botanical Journey Hero Card
          Container(
            decoration: BoxDecoration(
              borderRadius: AppRadii.heroCard,
              boxShadow: AppShadows.card(theme.brightness),
            ),
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: AppRadii.heroCard,
                side: BorderSide(
                  color: appState.goals.length > 1
                      ? activePalette.border
                      : (isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : AppColors.deepOlive.withValues(alpha: 0.12)),
                ),
              ),
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Column(
                  children: [
                    MustardPlantCanvas(
                      stage: activeStage,
                      condition: activeCondition,
                      stageProgress: activeStageProgress.progress,
                      lifetimeSessions: activeGrowth.lifetimeSessions,
                      size: 168,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      activeStage.localizedTitle(l10n),
                      style: AppTypography.editorialHeading(
                        context,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.growthLifetimePreserved,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (nextMilestone != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.growthNextMilestone(
                                nextMilestone.localizedTitle(l10n),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.growthSessionsProgress(
                              activeGrowth.lifetimeSessions,
                              nextMilestone.requiredSessions,
                            ),
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: AppRadii.fullPill,
                        child: LinearProgressIndicator(
                          value: nextMilestoneProgress,
                          minHeight: 7,
                          backgroundColor: theme.colorScheme.primary.withValues(
                            alpha: 0.14,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: _MetricColumn(
                            value: '${activeGrowth.lifetimeSessions}',
                            label: l10n.growthMetricSessions,
                          ),
                        ),
                        Expanded(
                          child: _MetricColumn(
                            value: '${activeGrowth.lifetimeChapters}',
                            label: l10n.growthMetricChapters,
                          ),
                        ),
                        Expanded(
                          child: _MetricColumn(
                            value: l10n.commonDaysShort(
                              activeGrowth.currentStreak,
                            ),
                            label: l10n.growthMetricStreak,
                          ),
                        ),
                        Expanded(
                          child: _MetricColumn(
                            value: l10n.commonDaysShort(
                              activeGrowth.longestStreak,
                            ),
                            label: l10n.growthMetricLongest,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          // Weekly Consistency Card
          WeeklyProgress(
            readingHistory: appState.readingHistory,
            title: l10n.growthConsistencyTitle,
          ),

          const SizedBox(height: AppSpacing.xl),
          Text(
            l10n.growthTimelineTitle,
            style: AppTypography.editorialHeading(
              context,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: GrowthStage.values.map((stage) {
                final reached = activeStage.index >= stage.index;
                final isCurrent = activeStage == stage;
                return ListTile(
                  leading: CircleAvatar(
                    radius: 17,
                    backgroundColor: isCurrent
                        ? (isDark ? AppColors.darkGold : AppColors.mustardGold)
                        : (reached
                              ? theme.colorScheme.primary
                              : theme.colorScheme.surfaceContainerHighest),
                    child: Icon(
                      reached ? Icons.eco_rounded : Icons.lock_outline_rounded,
                      size: 16,
                      color: isCurrent
                          ? AppColors.charcoal
                          : (reached
                                ? theme.colorScheme.onPrimary
                                : theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          stage.localizedTitle(l10n),
                          style: TextStyle(
                            fontWeight: isCurrent
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                        ),
                      ),
                      if (isCurrent) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkOliveAccent.withValues(
                                    alpha: 0.18,
                                  )
                                : AppColors.softSage,
                            borderRadius: AppRadii.fullPill,
                          ),
                          child: Text(
                            l10n.growthCurrentBadge,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  subtitle: Text(stage.localizedSubtitle(l10n)),
                  trailing: Text(
                    l10n.growthStageMinSessions(stageThresholds[stage.index]),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: reached
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.growthMilestonesTitle,
                  style: AppTypography.editorialHeading(
                    context,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '$unlockedCount/${engine.milestones.length}',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...engine.milestones.map((m) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AchievementCard(
                milestone: m,
                unlocked: unlockedIds.contains(m.id),
                lifetimeSessions: activeGrowth.lifetimeSessions,
              ),
            );
          }),

          if (appState.readingHistory.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.growthRecentActivityTitle,
              style: AppTypography.editorialHeading(
                context,
                fontSize: 19,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: Column(
                children: appState.readingHistory.take(14).map((h) {
                  return ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.calendar_today_rounded,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(
                      _formatHistoryDate(context, h.localDateKey),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: Text(
                      l10n.growthRecentActivityTrailing(
                        h.sessionIds.length,
                        h.totalChapters,
                      ),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
          ],
        ],
      ),
    );
  }

  static String _formatHistoryDate(BuildContext context, String localDateKey) {
    final parsed = MustardSeedGrowthEngine.parseDateKey(localDateKey);
    if (parsed == null) return localDateKey;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return DateFormat.yMMMd(locale).format(parsed);
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
