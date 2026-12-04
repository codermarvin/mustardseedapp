import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/botanical_states.dart';
import '../../../../core/widgets/diamond_marker.dart';
import '../../../../core/widgets/reading_plan_section.dart';
import '../../application/providers/app_providers.dart';
import '../../domain/entities/reading_assignment.dart';

enum _PlanFilter {
  all('All'),
  unfinished('Unfinished'),
  completed('Completed'),
  historical('Historical'),
  chronological('Chronological'),
  bookmarked('Bookmarks');

  const _PlanFilter(this.label);
  final String label;
}

class ReadingPlanScreen extends ConsumerStatefulWidget {
  const ReadingPlanScreen({super.key});

  @override
  ConsumerState<ReadingPlanScreen> createState() => _ReadingPlanScreenState();
}

class _ReadingPlanScreenState extends ConsumerState<ReadingPlanScreen> {
  _PlanFilter _filter = _PlanFilter.all;

  @override
  Widget build(BuildContext context) {
    final planAsync = ref.watch(readingPlanProvider);
    final appState = ref.watch(mustardSeedProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppHeader(
        title: 'Reading Plan',
        useEditorialSerif: true,
        onSettingsTap: () => context.push('/settings'),
      ),
      body: planAsync.when(
        loading: () => const LoadingState(label: 'Loading reading schedule...'),
        error: (err, _) => EmptyState(
          icon: Icons.menu_book_outlined,
          title: 'Error loading schedule',
          message: '$err',
          actionLabel: 'Retry',
          onAction: () => ref.invalidate(readingPlanProvider),
        ),
        data: (plan) {
          final completedIds = appState.completedAssignmentIds;
          final bookmarkedIds = appState.bookmarks
              .map((b) => b.assignmentId)
              .toSet();
          final todayAssignment = plan.nextIncompleteAssignment(completedIds);

          final matchingSections = plan.sections
              .map(
                (section) => (
                  section: section,
                  assignments: section.assignments
                      .where(
                        (a) => _matchesFilter(a, completedIds, bookmarkedIds),
                      )
                      .toList(),
                ),
              )
              .where((entry) => entry.assignments.isNotEmpty)
              .toList();

          final total = plan.totalAssignments;
          final done = completedIds.length;
          final pct = total > 0 ? (done / total).clamp(0.0, 1.0) : 0.0;

          return Column(
            children: [
              // Filter bar
              SizedBox(
                height: 48,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _PlanFilter.values.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final f = _PlanFilter.values[index];
                    return ChoiceChip(
                      label: _buildFilterLabel(f),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    );
                  },
                ),
              ),

              // Compact summary & Jump to Today bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${(pct * 100).toStringAsFixed(0)}% complete · $done/$total days',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (todayAssignment != null) ...[
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: () =>
                            context.push('/reading/${todayAssignment.id}'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.today_rounded, size: 16),
                        label: const Text('Jump to Today'),
                      ),
                    ],
                  ],
                ),
              ),

              Expanded(
                child: matchingSections.isEmpty
                    ? EmptyState(
                        icon: Icons.menu_book_outlined,
                        title: 'No readings match "${_filter.label}" yet.',
                        message:
                            'Try another filter or complete a daily reading to see it here.',
                        actionLabel: _filter != _PlanFilter.all
                            ? 'Show All Readings'
                            : null,
                        onAction: _filter != _PlanFilter.all
                            ? () => setState(() => _filter = _PlanFilter.all)
                            : null,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                        itemCount: matchingSections.length,
                        itemBuilder: (context, sIndex) {
                          final entry = matchingSections[sIndex];
                          final section = entry.section;
                          final containsToday =
                              todayAssignment != null &&
                              section.id == todayAssignment.sectionId;

                          return ReadingPlanSection(
                            section: section,
                            filteredAssignments: entry.assignments,
                            completedIds: completedIds,
                            currentAssignmentId: todayAssignment?.id,
                            initiallyExpanded:
                                sIndex == 0 ||
                                containsToday ||
                                _filter != _PlanFilter.all,
                            filterKey: _filter.name,
                            onTapAssignment: (assignment) =>
                                context.push('/reading/${assignment.id}'),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterLabel(_PlanFilter filter) {
    switch (filter) {
      case _PlanFilter.historical:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(filter.label),
            const SizedBox(width: 6),
            const DiamondMarker(size: 12),
          ],
        );
      case _PlanFilter.chronological:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(filter.label),
            const SizedBox(width: 6),
            const Icon(
              Icons.circle,
              size: 12,
              color: AppColors.chronologicalBlueDot,
            ),
          ],
        );
      default:
        return Text(filter.label);
    }
  }

  bool _matchesFilter(
    ReadingAssignment a,
    Set<String> completedIds,
    Set<String> bookmarkedIds,
  ) {
    switch (_filter) {
      case _PlanFilter.all:
        return true;
      case _PlanFilter.unfinished:
        return !completedIds.contains(a.id);
      case _PlanFilter.completed:
        return completedIds.contains(a.id);
      case _PlanFilter.historical:
        return a.historicalOverview;
      case _PlanFilter.chronological:
        return a.chronologicalOverview;
      case _PlanFilter.bookmarked:
        return bookmarkedIds.contains(a.id);
    }
  }
}
