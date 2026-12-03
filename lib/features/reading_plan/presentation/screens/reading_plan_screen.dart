import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/book_group_colors.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/botanical_states.dart';
import '../../../../core/widgets/reading_plan_section.dart';
import '../../application/providers/app_providers.dart';
import '../../domain/entities/reading_assignment.dart';
import '../../domain/entities/reading_section.dart';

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
      appBar: AppHeader(
        title: 'Reading Plan',
        useEditorialSerif: true,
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

          if (_showByBook) {
            return _BookProgressView(
              books: plan.orderedBooks,
              sections: plan.sections,
              allAssignments: plan.allAssignments,
              completedIds: completedIds,
            );
          }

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
                      label: Text(f.label),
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
    required this.sections,
    required this.allAssignments,
    required this.completedIds,
  });

  final List<String> books;
  final List<ReadingSection> sections;
  final List<ReadingAssignment> allAssignments;
  final Set<String> completedIds;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final baseCardColor = theme.cardTheme.color ?? theme.colorScheme.surface;
    final bookToSection = <String, ReadingSection>{};
    for (final section in sections) {
      for (final assignment in section.assignments) {
        for (final reading in assignment.readings) {
          bookToSection.putIfAbsent(reading.book, () => section);
        }
      }
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: books.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final book = books[index];
        final section = bookToSection[book];
        final palette = section != null
            ? BookGroupColors.forSectionId(section.id, theme.brightness)
            : BookGroupColors.forBook(book, theme.brightness);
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
          clipBehavior: Clip.antiAlias,
          color: palette.tintedCardColor(baseCardColor, theme.brightness),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadii.card,
            side: BorderSide(color: palette.border, width: 1.3),
          ),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 4,
                child: ColoredBox(color: palette.accent),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: palette.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            book,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: palette.border,
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            '$doneCount / ${bookAssignments.length}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: palette.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (section != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: palette.border, width: 0.8),
                        ),
                        child: Text(
                          section.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: pct,
                        minHeight: 7,
                        color: palette.accent,
                        backgroundColor: palette.border.withValues(
                          alpha: theme.brightness == Brightness.dark
                              ? 0.65
                              : 0.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
