import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/analytics/analytics_events.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/botanical_states.dart';
import '../../../../core/widgets/diamond_marker.dart';
import '../../../../core/widgets/reading_plan_section.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../../goals/presentation/widgets/active_goal_title_header.dart';
import '../../application/providers/app_providers.dart';
import '../../domain/entities/reading_assignment.dart';

enum _PlanFilter {
  all,
  unfinished,
  completed,
  historical,
  chronological,
  bookmarked;

  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      _PlanFilter.all => l10n.planFilterAll,
      _PlanFilter.unfinished => l10n.planFilterUnfinished,
      _PlanFilter.completed => l10n.planFilterCompleted,
      _PlanFilter.historical => l10n.planFilterHistorical,
      _PlanFilter.chronological => l10n.planFilterChronological,
      _PlanFilter.bookmarked => l10n.planFilterBookmarked,
    };
  }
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
    final l10n = context.l10n;
    final appState = ref.watch(mustardSeedProvider);
    final activeGoal = appState.activeGoal;
    final planAsync = ref.watch(activeGoalPlanProvider);
    final theme = Theme.of(context);
    final availableFilters = activeGoal.supportsSbrMarkers
        ? _PlanFilter.values
        : const [
            _PlanFilter.all,
            _PlanFilter.unfinished,
            _PlanFilter.completed,
            _PlanFilter.bookmarked,
          ];
    final effectiveFilter = availableFilters.contains(_filter)
        ? _filter
        : _PlanFilter.all;

    return Scaffold(
      appBar: AppHeader(
        title: l10n.planScreenTitle,
        useEditorialSerif: true,
        onSettingsTap: () => context.push('/settings'),
      ),
      body: planAsync.when(
        loading: () => LoadingState(label: l10n.planLoadingLabel),
        error: (err, stackTrace) {
          _logError('Failed to load reading schedule', err, stackTrace);
          return EmptyState(
            icon: Icons.menu_book_outlined,
            title: l10n.planLoadErrorTitle,
            message: l10n.planLoadErrorMessage,
            actionLabel: l10n.commonRetry,
            onAction: () => ref.invalidate(readingPlanProvider),
          );
        },
        data: (plan) {
          final completedIds = appState.completedAssignmentIdsForPlan(plan);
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
                        (a) => _matchesFilter(
                          a,
                          completedIds,
                          bookmarkedIds,
                          filterOverride: effectiveFilter,
                        ),
                      )
                      .toList(),
                ),
              )
              .where((entry) => entry.assignments.isNotEmpty)
              .toList();

          final total = plan.totalAssignments;
          final done = completedIds.length;
          final pct = total > 0 ? (done / total).clamp(0.0, 1.0) : 0.0;
          final percentText = (total > 0 && done < total)
              ? (pct * 100).clamp(0.0, 99.9).toStringAsFixed(1)
              : (pct * 100).toStringAsFixed(1);
          final hasTodaySection =
              todayAssignment != null &&
              matchingSections.any(
                (entry) => entry.section.id == todayAssignment.sectionId,
              );

          return Column(
            children: [
              ActiveGoalTitleHeader(
                goal: activeGoal,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              ),

              // Filter bar
              SizedBox(
                height: 48,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: availableFilters.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final f = availableFilters[index];
                    return ChoiceChip(
                      label: _buildFilterLabel(f, l10n),
                      selected: effectiveFilter == f,
                      onSelected: (_) {
                        if (effectiveFilter == f) return;
                        setState(() => _filter = f);
                        final nextMatchCount = plan.sections
                            .where(
                              (section) => section.assignments.any(
                                (a) => _matchesFilter(
                                  a,
                                  completedIds,
                                  bookmarkedIds,
                                  filterOverride: f,
                                ),
                              ),
                            )
                            .length;
                        unawaited(
                          ref.read(analyticsServiceProvider).logEvent(
                            AnalyticsEventNames.planFilterSelected,
                            parameters: {
                              'filter': f.name,
                              'matching_section_count': nextMatchCount,
                            },
                          ),
                        );
                      },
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
                        l10n.planProgressBarSummary(
                          percentText,
                          done,
                          total,
                        ),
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
                        onPressed: () {
                          unawaited(
                            ref.read(analyticsServiceProvider).logEvent(
                              AnalyticsEventNames.assignmentOpened,
                              parameters: {
                                'assignment_id': todayAssignment.id,
                                'day': todayAssignment.day,
                                'section_id': todayAssignment.sectionId,
                                'source':
                                    ReadingEntrySource.planJumpToday.value,
                                'is_completed': completedIds.contains(
                                  todayAssignment.id,
                                ),
                              },
                            ),
                          );
                          context.push(
                            activeGoal.isDefault
                                ? '/reading/${todayAssignment.id}'
                                : '/reading/${activeGoal.id}/${todayAssignment.id}',
                          );
                        },
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.today_rounded, size: 16),
                        label: Text(l10n.planJumpToToday),
                      ),
                    ],
                  ],
                ),
              ),

              Expanded(
                child: matchingSections.isEmpty
                    ? EmptyState(
                        icon: Icons.menu_book_outlined,
                        title: l10n.planEmptyFilterTitle(
                          _filter.localizedLabel(l10n),
                        ),
                        message: l10n.planEmptyFilterMessage,
                        actionLabel: _filter != _PlanFilter.all
                            ? l10n.planShowAllReadings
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
                            initiallyExpanded: _filter == _PlanFilter.all
                                ? (sIndex == 0 || containsToday)
                                : (hasTodaySection
                                      ? containsToday
                                      : sIndex == 0),
                            filterKey: _filter.name,
                            onTapAssignment: (assignment) {
                              unawaited(
                                ref.read(analyticsServiceProvider).logEvent(
                                  AnalyticsEventNames.assignmentOpened,
                                  parameters: {
                                    'assignment_id': assignment.id,
                                    'day': assignment.day,
                                    'section_id': assignment.sectionId,
                                    'source': ReadingEntrySource.planList.value,
                                    'is_completed': completedIds.contains(
                                      assignment.id,
                                    ),
                                  },
                                ),
                              );
                              context.push(
                                activeGoal.isDefault
                                    ? '/reading/${assignment.id}'
                                    : '/reading/${activeGoal.id}/${assignment.id}',
                              );
                            },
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

  Widget _buildFilterLabel(_PlanFilter filter, AppLocalizations l10n) {
    final label = filter.localizedLabel(l10n);
    switch (filter) {
      case _PlanFilter.historical:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label),
            const SizedBox(width: 6),
            const DiamondMarker(size: 12),
          ],
        );
      case _PlanFilter.chronological:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label),
            const SizedBox(width: 6),
            const Icon(
              Icons.circle,
              size: 12,
              color: AppColors.chronologicalBlueDot,
            ),
          ],
        );
      default:
        return Text(label);
    }
  }

  bool _matchesFilter(
    ReadingAssignment a,
    Set<String> completedIds,
    Set<String> bookmarkedIds, {
    _PlanFilter? filterOverride,
  }) {
    final active = filterOverride ?? _filter;
    switch (active) {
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

  static void _logError(String message, Object error, StackTrace stackTrace) {
    developer.log(
      jsonEncode({
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'level': 'error',
        'message': message,
        'errorType': error.runtimeType.toString(),
        'errorMessage': error.toString(),
      }),
      name: 'ReadingPlanScreen',
      error: error,
      stackTrace: stackTrace,
    );
  }
}
