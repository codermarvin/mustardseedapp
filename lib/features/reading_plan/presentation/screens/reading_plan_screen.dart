import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../application/providers/app_providers.dart';
import '../../domain/entities/reading_assignment.dart';

enum _PlanFilter {
  all('All'),
  unfinished('Unfinished'),
  completed('Completed'),
  historical('Historical ♦'),
  chronological('Chronological ●'),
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
  bool _showByBook = false;

  @override
  Widget build(BuildContext context) {
    final planAsync = ref.watch(readingPlanProvider);
    final appState = ref.watch(mustardSeedProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Reading Plan',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: _showByBook ? 'View by Section' : 'Progress by Book',
            icon: Icon(
              _showByBook
                  ? Icons.view_list_rounded
                  : Icons.library_books_rounded,
            ),
            onPressed: () => setState(() => _showByBook = !_showByBook),
          ),
        ],
      ),
      body: planAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error loading schedule: $err')),
        data: (plan) {
          final completedIds = appState.completedAssignmentIds;
          final bookmarkedIds = appState.bookmarks
              .map((b) => b.assignmentId)
              .toSet();

          if (_showByBook) {
            return _BookProgressView(
              books: plan.orderedBooks,
              allAssignments: plan.allAssignments,
              completedIds: completedIds,
            );
          }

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
                      label: Text(f.label),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: plan.sections.length,
                  itemBuilder: (context, sIndex) {
                    final section = plan.sections[sIndex];
                    final filtered = section.assignments
                        .where(
                          (a) => _matchesFilter(a, completedIds, bookmarkedIds),
                        )
                        .toList();
                    if (filtered.isEmpty) {
                      return const SizedBox.shrink();
                    }

                    final sectionDone = section.assignments
                        .where((a) => completedIds.contains(a.id))
                        .length;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Card(
                        clipBehavior: Clip.antiAlias,
                        child: ExpansionTile(
                          initiallyExpanded:
                              sIndex == 0 || _filter != _PlanFilter.all,
                          title: Text(
                            section.title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '$sectionDone / ${section.assignmentCount} completed · Days ${section.firstDay}–${section.lastDay}',
                            style: theme.textTheme.bodySmall,
                          ),
                          children: filtered.map((assignment) {
                            final done = completedIds.contains(assignment.id);
                            return ListTile(
                              dense: true,
                              leading: CircleAvatar(
                                radius: 15,
                                backgroundColor: done
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.primary.withValues(
                                        alpha: 0.10,
                                      ),
                                child: done
                                    ? const Icon(
                                        Icons.check_rounded,
                                        size: 16,
                                        color: Colors.white,
                                      )
                                    : Text(
                                        '${assignment.day}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: theme.colorScheme.primary,
                                        ),
                                      ),
                              ),
                              title: Text(
                                assignment.displayTitle,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  decoration: done
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (assignment.historicalOverview)
                                    const Icon(
                                      Icons.diamond_rounded,
                                      size: 14,
                                      color: AppColors.historicalRedDiamond,
                                    ),
                                  if (assignment.chronologicalOverview)
                                    const Padding(
                                      padding: EdgeInsets.only(left: 4),
                                      child: Icon(
                                        Icons.circle,
                                        size: 10,
                                        color: AppColors.chronologicalBlueDot,
                                      ),
                                    ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    size: 18,
                                  ),
                                ],
                              ),
                              onTap: () =>
                                  context.push('/reading/${assignment.id}'),
                            );
                          }).toList(),
                        ),
                      ),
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

class _BookProgressView extends StatelessWidget {
  const _BookProgressView({
    required this.books,
    required this.allAssignments,
    required this.completedIds,
  });

  final List<String> books;
  final List<ReadingAssignment> allAssignments;
  final Set<String> completedIds;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: books.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final book = books[index];
        final bookAssignments = allAssignments
            .where((a) => a.readings.any((r) => r.book == book))
            .toList();
        final doneCount = bookAssignments
            .where((a) => completedIds.contains(a.id))
            .length;
        final pct = bookAssignments.isEmpty
            ? 0.0
            : doneCount / bookAssignments.length;

        return Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      book,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '$doneCount / ${bookAssignments.length}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 7,
                    backgroundColor: theme.colorScheme.primary.withValues(
                      alpha: 0.10,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
