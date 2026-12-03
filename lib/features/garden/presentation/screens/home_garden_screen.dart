import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/book_group_colors.dart';
import '../../../reading_plan/application/providers/app_providers.dart';
import '../../../reading_plan/domain/entities/reading_assignment.dart';
import '../../domain/growth_engine.dart';
import '../widgets/mustard_plant_canvas.dart';

class HomeGardenScreen extends ConsumerStatefulWidget {
  const HomeGardenScreen({super.key});

  @override
  ConsumerState<HomeGardenScreen> createState() => _HomeGardenScreenState();
}

class _HomeGardenScreenState extends ConsumerState<HomeGardenScreen>
    with WidgetsBindingObserver {
  bool _isCompleting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      ref.read(mustardSeedProvider.notifier).evaluateCurrentDate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(mustardSeedProvider);
    final planAsync = ref.watch(readingPlanProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Mustard Seed',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: _StreakBadge(streak: appState.growthState.currentStreak),
          ),
        ],
      ),
      body: planAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Unable to load reading schedule: $err'),
          ),
        ),
        data: (plan) {
          final todayAssignment = plan.nextIncompleteAssignment(
            appState.completedAssignmentIds,
          );
          final totalAssignments = plan.totalAssignments;
          final completedCount = appState.completedAssignmentIds.length;
          final progressFraction = totalAssignments > 0
              ? (completedCount / totalAssignments).clamp(0.0, 1.0)
              : 0.0;

          final lastOpenedId = appState.settings.lastOpenedAssignmentId;
          final resumeAssignment =
              (lastOpenedId != null &&
                  todayAssignment != null &&
                  lastOpenedId != todayAssignment.id)
              ? plan.assignmentById(lastOpenedId)
              : null;

          return RefreshIndicator(
            onRefresh: () async {
              ref.read(mustardSeedProvider.notifier).evaluateCurrentDate();
              ref.invalidate(readingPlanProvider);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                // Primary visual centerpiece: The Mustard Plant Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: _ConditionPill(
                                condition: appState.plantCondition,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Stage ${appState.growthStage.index + 1} of ${GrowthStage.values.length}',
                                textAlign: TextAlign.end,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        MustardPlantCanvas(
                          stage: appState.growthStage,
                          condition: appState.plantCondition,
                          stageProgress: appState.stageProgress.progress,
                          lifetimeSessions:
                              appState.growthState.lifetimeSessions,
                          size: 210,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          appState.growthStage.title,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          appState.plantCondition == PlantCondition.healthy
                              ? appState.growthStage.subtitle
                              : appState.plantCondition.encouragement,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _StageProgressBar(
                          stageProgress: appState.stageProgress,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _StatTile(
                                label: 'Current Streak',
                                value: '${appState.growthState.currentStreak}d',
                                icon: Icons.local_fire_department_rounded,
                                iconColor: AppColors.mustardGold,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _StatTile(
                                label: 'Longest Streak',
                                value: '${appState.growthState.longestStreak}d',
                                icon: Icons.emoji_events_rounded,
                                iconColor: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _StatTile(
                                label: 'Chapters',
                                value:
                                    '${appState.growthState.lifetimeChapters}',
                                icon: Icons.auto_stories_rounded,
                                iconColor: AppColors.earthBrown,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // Today's Reading Assignment Card
                if (todayAssignment != null)
                  _TodayReadingCard(
                    assignment: todayAssignment,
                    isCompleted: appState.isCompleted(todayAssignment.id),
                    isCompleting: _isCompleting,
                    onRead: () =>
                        context.push('/reading/${todayAssignment.id}'),
                    onListen: () =>
                        _openAudioListening(todayAssignment),
                    onComplete: () =>
                        _completeReading(todayAssignment),
                  ),

                if (resumeAssignment != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.history_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(
                        'Resume Day ${resumeAssignment.day}: ${resumeAssignment.displayTitle}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(resumeAssignment.sectionTitle),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () =>
                          context.push('/reading/${resumeAssignment.id}'),
                    ),
                  ),
                ],

                const SizedBox(height: 18),

                // Schedule Progress Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'One-Year Schedule Progress',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '$completedCount / $totalAssignments days',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: progressFraction,
                            minHeight: 10,
                            backgroundColor: theme.colorScheme.primary
                                .withValues(alpha: 0.12),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${(progressFraction * 100).toStringAsFixed(1)}% complete · ${appState.growthState.lifetimeSessions} lifetime sessions',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openAudioListening(ReadingAssignment assignment) async {
    final service = ref.read(bibleResourceServiceProvider);
    final uri = service.buildListeningUri(
      book: assignment.primaryBook,
      chapter: assignment.primaryStartChapter,
    );
    final launched = await service.launchTrustedUrl(uri);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not open external audio Bible link. Check your browser settings.',
          ),
        ),
      );
    }
  }

  Future<void> _completeReading(ReadingAssignment assignment) async {
    if (_isCompleting) return;
    setState(() => _isCompleting = true);
    try {
      final feedback = await ref
          .read(mustardSeedProvider.notifier)
          .completeAssignment(assignment);
      if (!mounted) return;
      if (!feedback.newlyCompleted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This reading is already completed.')),
        );
        return;
      }
      final buffer = StringBuffer(
        'Nourished! Completed ${assignment.displayTitle}.',
      );
      if (feedback.wasRestored) {
        buffer.write(' Your plant is restored!');
      }
      if (feedback.stageUpgraded && feedback.newStage != null) {
        buffer.write(' Grew to ${feedback.newStage!.title}!');
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(buffer.toString())));
    } finally {
      if (mounted) {
        setState(() => _isCompleting = false);
      }
    }
  }
}

class _StreakBadge extends StatelessWidget {
  const _StreakBadge({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.warmMustardSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.eco_rounded, size: 16, color: AppColors.forestGreen),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              '$streak day${streak == 1 ? '' : 's'}',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: AppColors.inkDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConditionPill extends StatelessWidget {
  const _ConditionPill({required this.condition});

  final PlantCondition condition;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    switch (condition) {
      case PlantCondition.healthy:
        bg = AppColors.softSage;
        fg = AppColors.forestGreen;
        break;
      case PlantCondition.thirsty:
        bg = AppColors.warmMustardSoft;
        fg = AppColors.earthBrown;
        break;
      case PlantCondition.drooping:
      case PlantCondition.dormant:
        bg = const Color(0xFFF3E7DF);
        fg = AppColors.earthBrown;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        condition.label,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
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
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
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

class _TodayReadingCard extends StatelessWidget {
  const _TodayReadingCard({
    required this.assignment,
    required this.isCompleted,
    required this.isCompleting,
    required this.onRead,
    required this.onListen,
    required this.onComplete,
  });

  final ReadingAssignment assignment;
  final bool isCompleted;
  final bool isCompleting;
  final VoidCallback onRead;
  final VoidCallback onListen;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = BookGroupColors.forSectionId(
      assignment.sectionId,
      theme.brightness,
    );
    final baseCardColor = theme.cardTheme.color ?? theme.colorScheme.surface;

    return Card(
      clipBehavior: Clip.antiAlias,
      color: palette.tintedCardColor(baseCardColor, theme.brightness),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: palette.border, width: 1.4),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 5,
            child: ColoredBox(color: palette.accent),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'TODAY\'S READING · DAY ${assignment.day}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          letterSpacing: 1.0,
                          fontWeight: FontWeight.w700,
                          color: palette.onSurface.withValues(alpha: 0.78),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (assignment.historicalOverview)
                      const Tooltip(
                        message: 'Historical overview (Red Diamond)',
                        child: Icon(
                          Icons.diamond_rounded,
                          size: 16,
                          color: AppColors.historicalRedDiamond,
                        ),
                      ),
                    if (assignment.chronologicalOverview)
                      const Padding(
                        padding: EdgeInsets.only(left: 6),
                        child: Tooltip(
                          message: 'Chronological overview (Blue Dot)',
                          child: Icon(
                            Icons.circle,
                            size: 12,
                            color: AppColors.chronologicalBlueDot,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  assignment.displayTitle,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: palette.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: palette.accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              assignment.sectionTitle,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: palette.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${assignment.totalChapters} chapter${assignment.totalChapters == 1 ? '' : 's'}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onRead,
                        icon: const Icon(Icons.menu_book_rounded, size: 18),
                        label: const Text('Read'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onListen,
                        icon: const Icon(Icons.headphones_rounded, size: 18),
                        label: const Text('Listen'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: (isCompleted || isCompleting) ? null : onComplete,
                    icon: Icon(
                      isCompleted
                          ? Icons.check_circle_rounded
                          : Icons.check_circle_outline_rounded,
                    ),
                    label: Text(
                      isCompleted
                          ? 'Completed'
                          : (isCompleting
                                ? 'Completing...'
                                : 'Mark Reading Completed'),
                    ),
                  ),
                ),
              ],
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
    final theme = Theme.of(context);
    final nextStage = stageProgress.nextStage;
    final label = nextStage != null
        ? 'Next stage: ${nextStage.title}'
        : 'Full canopy growth';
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
            const SizedBox(width: 8),
            Text(
              countText,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            key: const ValueKey('stage_progress_indicator'),
            value: stageProgress.progress,
            minHeight: 7,
            backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.14),
          ),
        ),
      ],
    );
  }
}
