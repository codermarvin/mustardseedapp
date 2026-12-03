import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../reading_plan/application/providers/app_providers.dart';
import '../../domain/growth_engine.dart';
import '../widgets/mustard_plant_canvas.dart';

class GrowthHistoryScreen extends ConsumerWidget {
  const GrowthHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appState = ref.watch(mustardSeedProvider);
    final engine = ref.watch(growthEngineProvider);
    final theme = Theme.of(context);
    final unlockedIds = appState.growthState.unlockedMilestoneIds.toSet();
    final nextMilestone = engine.nextMilestone(
      appState.growthState.lifetimeSessions,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Growth & Milestones',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  MustardPlantCanvas(
                    stage: appState.growthStage,
                    condition: appState.plantCondition,
                    stageProgress: appState.stageProgress.progress,
                    lifetimeSessions: appState.growthState.lifetimeSessions,
                    size: 165,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    appState.growthStage.title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (nextMilestone != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Next milestone: ${nextMilestone.title} (${appState.growthState.lifetimeSessions}/${nextMilestone.requiredSessions} sessions)',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _MetricColumn(
                        value: '${appState.growthState.lifetimeSessions}',
                        label: 'Sessions',
                      ),
                      _MetricColumn(
                        value: '${appState.growthState.lifetimeChapters}',
                        label: 'Chapters',
                      ),
                      _MetricColumn(
                        value: '${appState.growthState.currentStreak}d',
                        label: 'Streak',
                      ),
                      _MetricColumn(
                        value: '${appState.growthState.longestStreak}d',
                        label: 'Longest',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),
          Text(
            'Growth Timeline',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: GrowthStage.values.map((stage) {
                final reached = appState.growthStage.index >= stage.index;
                final isCurrent = appState.growthStage == stage;
                return ListTile(
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor: reached
                        ? theme.colorScheme.primary
                        : theme.colorScheme.surfaceContainerHighest,
                    child: Icon(
                      reached ? Icons.eco_rounded : Icons.lock_outline_rounded,
                      size: 16,
                      color: reached
                          ? theme.colorScheme.onPrimary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  title: Text(
                    stage.title,
                    style: TextStyle(
                      fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(stage.subtitle),
                  trailing: Text(
                    '${stage.minSessions}+',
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

          const SizedBox(height: 20),
          Text(
            'Milestones & Achievements',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: engine.milestones.map((m) {
                final unlocked = unlockedIds.contains(m.id);
                return ListTile(
                  leading: Icon(
                    unlocked
                        ? Icons.workspace_premium_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: unlocked
                        ? AppColors.mustardGold
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  title: Text(
                    m.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(m.description),
                  trailing: Text(
                    'Day ${m.requiredSessions}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          if (appState.readingHistory.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'Recent Reading Activity',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: Column(
                children: appState.readingHistory.take(14).map((h) {
                  return ListTile(
                    dense: true,
                    leading: const Icon(Icons.calendar_today_rounded, size: 18),
                    title: Text(h.localDateKey),
                    trailing: Text(
                      '${h.sessionIds.length} session${h.sessionIds.length == 1 ? '' : 's'} · ${h.totalChapters} ch',
                      style: theme.textTheme.labelMedium,
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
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
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.primary,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
