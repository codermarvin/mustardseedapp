import 'reading_assignment.dart';

/// A thematic section of the Bible reading schedule (e.g. The Writings of Moses).
class ReadingSection {
  const ReadingSection({
    required this.id,
    required this.title,
    required this.assignments,
  });

  final String id;
  final String title;
  final List<ReadingAssignment> assignments;

  int get assignmentCount => assignments.length;

  int get firstDay => assignments.isNotEmpty ? assignments.first.day : 0;
  int get lastDay => assignments.isNotEmpty ? assignments.last.day : 0;
}
