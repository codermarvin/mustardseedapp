import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/book_group_colors.dart';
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
                child: matchingSections.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.menu_book_outlined,
                                size: 48,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No readings match "${_filter.label}" yet.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Try another filter or complete a daily reading to see it here.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: matchingSections.length,
                        itemBuilder: (context, sIndex) {
                          final entry = matchingSections[sIndex];
                          final section = entry.section;
                          final filtered = entry.assignments;

                          final sectionDone = section.assignments
                              .where((a) => completedIds.contains(a.id))
                              .length;
                          final sectionProgress = section.assignmentCount == 0
                              ? 0.0
                              : sectionDone / section.assignmentCount;
                          final palette = BookGroupColors.forSectionId(
                            section.id,
                            theme.brightness,
                          );
                          final isDark = theme.brightness == Brightness.dark;
                          final baseCardColor =
                              theme.cardTheme.color ??
                              theme.colorScheme.surface;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Card(
                              clipBehavior: Clip.antiAlias,
                              color: palette.tintedCardColor(
                                baseCardColor,
                                theme.brightness,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                                side: BorderSide(
                                  color: palette.border,
                                  width: 1.4,
                                ),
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
                                    padding: const EdgeInsets.only(left: 5),
                                    child: ExpansionTile(
                                      key: ValueKey(
                                        '${section.id}_${_filter.name}',
                                      ),
                                      initiallyExpanded:
                                          sIndex == 0 ||
                                          _filter != _PlanFilter.all,
                                      collapsedBackgroundColor: palette.surface
                                          .withValues(
                                            alpha: isDark ? 0.85 : 0.72,
                                          ),
                                      backgroundColor: palette.surface
                                          .withValues(
                                            alpha: isDark ? 0.35 : 0.22,
                                          ),
                                      collapsedIconColor: palette.onSurface,
                                      iconColor: palette.accent,
                                      shape: const Border(),
                                      collapsedShape: const Border(),
                                      title: Row(
                                        children: [
                                          Container(
                                            width: 9,
                                            height: 9,
                                            decoration: BoxDecoration(
                                              color: palette.accent,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              section.title,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                color: palette.onSurface,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      subtitle: Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    '$sectionDone / ${section.assignmentCount} completed · Days ${section.firstDay}–${section.lastDay}',
                                                    style: theme
                                                        .textTheme
                                                        .bodySmall
                                                        ?.copyWith(
                                                          color: palette
                                                              .onSurface
                                                              .withValues(
                                                                alpha: 0.85,
                                                              ),
                                                        ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 2,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: palette.accent
                                                        .withValues(
                                                          alpha: isDark
                                                              ? 0.22
                                                              : 0.14,
                                                        ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          10,
                                                        ),
                                                    border: Border.all(
                                                      color: palette.border,
                                                      width: 0.8,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    '${(sectionProgress * 100).round()}%',
                                                    style: theme
                                                        .textTheme
                                                        .labelSmall
                                                        ?.copyWith(
                                                          color:
                                                              palette.onSurface,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              child: LinearProgressIndicator(
                                                value: sectionProgress,
                                                minHeight: 4,
                                                color: palette.accent,
                                                backgroundColor: palette.border
                                                    .withValues(alpha: 0.45),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      children: filtered.map((assignment) {
                                        final done = completedIds.contains(
                                          assignment.id,
                                        );
                                        return ListTile(
                                          dense: true,
                                          tileColor: baseCardColor,
                                          leading: CircleAvatar(
                                            radius: 15,
                                            backgroundColor: done
                                                ? palette.accent
                                                : palette.surface,
                                            child: done
                                                ? Icon(
                                                    Icons.check_rounded,
                                                    size: 16,
                                                    color: isDark
                                                        ? AppColors.darkBg
                                                        : Colors.white,
                                                  )
                                                : Text(
                                                    '${assignment.day}',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: palette.onSurface,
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
                                                  color: AppColors
                                                      .historicalRedDiamond,
                                                ),
                                              if (assignment
                                                  .chronologicalOverview)
                                                const Padding(
                                                  padding: EdgeInsets.only(
                                                    left: 4,
                                                  ),
                                                  child: Icon(
                                                    Icons.circle,
                                                    size: 10,
                                                    color: AppColors
                                                        .chronologicalBlueDot,
                                                  ),
                                                ),
                                              const SizedBox(width: 4),
                                              const Icon(
                                                Icons.chevron_right_rounded,
                                                size: 18,
                                              ),
                                            ],
                                          ),
                                          onTap: () => context.push(
                                            '/reading/${assignment.id}',
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ],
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
            borderRadius: BorderRadius.circular(20),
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
