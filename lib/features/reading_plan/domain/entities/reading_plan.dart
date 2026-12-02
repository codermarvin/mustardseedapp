import 'reading_assignment.dart';
import 'reading_section.dart';

/// Immutable static Bible reading plan loaded from bundled JSON.
class ReadingPlan {
  ReadingPlan({
    required this.planId,
    required this.title,
    required this.description,
    required this.version,
    required this.sections,
    this.source = '',
  })  : allAssignments = List<ReadingAssignment>.unmodifiable(
          sections.expand((s) => s.assignments),
        ),
        _byId = {
          for (final section in sections)
            for (final assignment in section.assignments)
              assignment.id: assignment,
        },
        _byDay = {
          for (final section in sections)
            for (final assignment in section.assignments)
              assignment.day: assignment,
        };

  final String planId;
  final String title;
  final String description;
  final int version;
  final String source;
  final List<ReadingSection> sections;
  final List<ReadingAssignment> allAssignments;
  final Map<String, ReadingAssignment> _byId;
  final Map<int, ReadingAssignment> _byDay;

  int get totalAssignments => allAssignments.length;

  ReadingAssignment? assignmentById(String id) => _byId[id];

  ReadingAssignment? assignmentByDay(int day) => _byDay[day];

  ReadingAssignment? nextAssignment(String currentId) {
    final current = _byId[currentId];
    if (current == null) return null;
    return _byDay[current.day + 1];
  }

  ReadingAssignment? previousAssignment(String currentId) {
    final current = _byId[currentId];
    if (current == null) return null;
    return _byDay[current.day - 1];
  }

  List<ReadingAssignment> get historicalOverviewAssignments =>
      allAssignments.where((a) => a.historicalOverview).toList(growable: false);

  List<ReadingAssignment> get chronologicalOverviewAssignments => allAssignments
      .where((a) => a.chronologicalOverview)
      .toList(growable: false);

  /// Returns the first incomplete assignment in schedule order, or the last assignment if all done.
  ReadingAssignment? nextIncompleteAssignment(Set<String> completedIds) {
    for (final assignment in allAssignments) {
      if (!completedIds.contains(assignment.id)) {
        return assignment;
      }
    }
    return allAssignments.isNotEmpty ? allAssignments.last : null;
  }

  /// Unique ordered list of all Bible books in this plan.
  List<String> get orderedBooks {
    final seen = <String>{};
    final books = <String>[];
    for (final a in allAssignments) {
      for (final r in a.readings) {
        if (seen.add(r.book)) {
          books.add(r.book);
        }
      }
    }
    return List<String>.unmodifiable(books);
  }
}
