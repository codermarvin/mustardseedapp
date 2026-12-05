import '../../../core/database/hive_models.dart';
import '../../bible/domain/bible_book_catalog.dart';
import '../../reading_plan/domain/entities/bible_reading.dart';
import '../../reading_plan/domain/entities/reading_assignment.dart';
import '../../reading_plan/domain/entities/reading_plan.dart';
import '../../reading_plan/domain/entities/reading_section.dart';
import 'entities/reading_goal.dart';

/// Pure resolver that synthesizes a goal-specific [ReadingPlan] from a
/// [ReadingGoal] and the bundled base [ReadingPlan], plus cross-goal completion helpers.
abstract final class GoalPlanResolver {
  static const String psalm119Part1Id = 'sbr_one_year_day_193';
  static const String psalm119Part2Id = 'sbr_one_year_day_194';

  /// Builds the ordered [ReadingPlan] for [goal] without mutating [basePlan].
  static ReadingPlan resolve({
    required ReadingGoal goal,
    required ReadingPlan basePlan,
  }) {
    switch (goal.sourceType) {
      case GoalSourceType.fullOneYearPlan:
        return basePlan;
      case GoalSourceType.planSections:
        return _resolvePlanSections(goal: goal, basePlan: basePlan);
      case GoalSourceType.bibleBooks:
        return _resolveBibleBooks(goal: goal);
    }
  }

  static ReadingPlan _resolvePlanSections({
    required ReadingGoal goal,
    required ReadingPlan basePlan,
  }) {
    final sectionsById = {
      for (final section in basePlan.sections) section.id: section,
    };

    final resolvedSections = <ReadingSection>[];
    var dayCursor = 1;
    final seenIds = <String>{};

    for (final sectionId in goal.orderedItemIds) {
      if (!seenIds.add(sectionId)) continue;
      final sourceSection = sectionsById[sectionId];
      if (sourceSection == null) continue;

      final reindexedAssignments = <ReadingAssignment>[];
      for (final assignment in sourceSection.assignments) {
        reindexedAssignments.add(
          ReadingAssignment(
            id: assignment.id,
            day: dayCursor++,
            sectionId: sourceSection.id,
            sectionTitle: sourceSection.title,
            readings: assignment.readings,
            historicalOverview: assignment.historicalOverview,
            chronologicalOverview: assignment.chronologicalOverview,
          ),
        );
      }

      resolvedSections.add(
        ReadingSection(
          id: sourceSection.id,
          title: sourceSection.title,
          assignments: reindexedAssignments,
        ),
      );
    }

    return ReadingPlan(
      planId: goal.id,
      title: goal.title,
      description: basePlan.description,
      version: basePlan.version,
      source: basePlan.source,
      sections: resolvedSections,
    );
  }

  static ReadingPlan _resolveBibleBooks({required ReadingGoal goal}) {
    final pace = goal.chaptersPerDay.clamp(
      ReadingGoal.minChaptersPerDay,
      ReadingGoal.maxChaptersPerDay,
    );

    final resolvedSections = <ReadingSection>[];
    var dayCursor = 1;
    final seenBooks = <String>{};

    for (final bookName in goal.orderedItemIds) {
      if (!seenBooks.add(bookName)) continue;
      final book = BibleBookCatalog.byName(bookName);
      if (book == null) continue;

      final sectionId = 'book_${book.slug}';
      final assignments = <ReadingAssignment>[];

      for (var start = 1; start <= book.chapterCount; start += pace) {
        final end = (start + pace - 1).clamp(start, book.chapterCount);
        final chapters = [for (var ch = start; ch <= end; ch++) ch];
        final assignmentId = start == end
            ? 'book_${book.slug}_ch_$start'
            : 'book_${book.slug}_ch_${start}_$end';

        assignments.add(
          ReadingAssignment(
            id: assignmentId,
            day: dayCursor++,
            sectionId: sectionId,
            sectionTitle: book.name,
            readings: [
              BibleReading(
                book: book.name,
                chapters: chapters,
              ),
            ],
            historicalOverview: false,
            chronologicalOverview: false,
          ),
        );
      }

      resolvedSections.add(
        ReadingSection(
          id: sectionId,
          title: book.name,
          assignments: assignments,
        ),
      );
    }

    return ReadingPlan(
      planId: goal.id,
      title: goal.title,
      description: 'Custom Bible book reading goal ($pace chapters/day).',
      version: 1,
      sections: resolvedSections,
    );
  }

  /// Whether [assignment] is one of the two split Psalm 119 SBR assignments.
  static bool isPsalm119SplitAssignment(ReadingAssignment assignment) {
    if (assignment.id == psalm119Part1Id || assignment.id == psalm119Part2Id) {
      return true;
    }
    return assignment.readings.any(
      (r) =>
          r.book == 'Psalms' &&
          r.chapters.contains(119) &&
          (r.displayRange?.contains('119:') ?? false),
    );
  }

  /// All canonical `Book:Chapter` keys covered by [assignment].
  static List<String> chapterKeysForAssignment(ReadingAssignment assignment) {
    final keys = <String>[];
    for (final reading in assignment.readings) {
      for (final chapter in reading.chapters) {
        keys.add(ReadingProgress.chapterKey(reading.book, chapter));
      }
    }
    return keys;
  }

  /// All canonical `Book:Chapter` keys covered by [plan].
  static Set<String> chapterKeysForPlan(ReadingPlan plan) {
    final keys = <String>{};
    for (final assignment in plan.allAssignments) {
      keys.addAll(chapterKeysForAssignment(assignment));
    }
    return keys;
  }

  /// Determines whether [assignment] is completed under cross-goal chapter sync.
  ///
  /// For the split Psalm 119 SBR days (`193` and `194`), completion requires
  /// either the specific assignment ID in [completedAssignmentIds] or full
  /// `Psalms:119` completion in [readChapterKeys] (set when both halves or a
  /// Bible-book Psalms 119 assignment are completed).
  static bool isAssignmentCompleted({
    required ReadingAssignment assignment,
    required Set<String> readChapterKeys,
    required Set<String> completedAssignmentIds,
  }) {
    if (completedAssignmentIds.contains(assignment.id)) {
      return true;
    }
    if (assignment.readings.isEmpty) {
      return false;
    }
    if (isPsalm119SplitAssignment(assignment)) {
      return readChapterKeys.contains(ReadingProgress.chapterKey('Psalms', 119));
    }
    for (final reading in assignment.readings) {
      for (final chapter in reading.chapters) {
        if (!readChapterKeys.contains(
          ReadingProgress.chapterKey(reading.book, chapter),
        )) {
          return false;
        }
      }
    }
    return true;
  }

  /// Returns all completed assignment IDs for [plan] under cross-goal sync.
  static Set<String> completedAssignmentIdsForPlan({
    required ReadingPlan plan,
    required Set<String> readChapterKeys,
    required Set<String> completedAssignmentIds,
  }) {
    final completed = <String>{};
    for (final assignment in plan.allAssignments) {
      if (isAssignmentCompleted(
        assignment: assignment,
        readChapterKeys: readChapterKeys,
        completedAssignmentIds: completedAssignmentIds,
      )) {
        completed.add(assignment.id);
      }
    }
    return completed;
  }

  /// Estimates total daily assignments for a [ReadingGoal] preview in Goal Builder.
  static int estimateAssignmentCount({
    required GoalSourceType sourceType,
    required List<String> orderedItemIds,
    required int chaptersPerDay,
    required ReadingPlan basePlan,
  }) {
    switch (sourceType) {
      case GoalSourceType.fullOneYearPlan:
        return basePlan.totalAssignments;
      case GoalSourceType.planSections:
        final byId = {for (final s in basePlan.sections) s.id: s};
        var count = 0;
        for (final id in orderedItemIds.toSet()) {
          count += byId[id]?.assignments.length ?? 0;
        }
        return count;
      case GoalSourceType.bibleBooks:
        final pace = chaptersPerDay.clamp(
          ReadingGoal.minChaptersPerDay,
          ReadingGoal.maxChaptersPerDay,
        );
        var count = 0;
        for (final bookName in orderedItemIds.toSet()) {
          final book = BibleBookCatalog.byName(bookName);
          if (book == null) continue;
          count += (book.chapterCount / pace).ceil();
        }
        return count;
    }
  }

  /// Estimates total chapters for a [ReadingGoal] preview in Goal Builder.
  static int estimateChapterCount({
    required GoalSourceType sourceType,
    required List<String> orderedItemIds,
    required ReadingPlan basePlan,
  }) {
    switch (sourceType) {
      case GoalSourceType.fullOneYearPlan:
        return 1189;
      case GoalSourceType.planSections:
        final byId = {for (final s in basePlan.sections) s.id: s};
        final chapters = <String>{};
        for (final id in orderedItemIds.toSet()) {
          final section = byId[id];
          if (section == null) continue;
          for (final a in section.assignments) {
            chapters.addAll(chapterKeysForAssignment(a));
          }
        }
        return chapters.length;
      case GoalSourceType.bibleBooks:
        return BibleBookCatalog.totalChaptersForBooks(orderedItemIds.toSet());
    }
  }
}
