import '../../domain/entities/reading_section.dart';
import 'reading_assignment_model.dart';

class ReadingSectionModel {
  const ReadingSectionModel({
    required this.id,
    required this.title,
    required this.assignments,
  });

  final String id;
  final String title;
  final List<ReadingAssignmentModel> assignments;

  factory ReadingSectionModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    final rawAssignments = json['assignments'];
    if (id is! String || id.trim().isEmpty) {
      throw const FormatException('Section missing valid "id"');
    }
    if (title is! String || title.trim().isEmpty) {
      throw FormatException('Section "$id" missing valid "title"');
    }
    if (rawAssignments is! List || rawAssignments.isEmpty) {
      throw FormatException('Section "$id" has no assignments');
    }

    final assignments = <ReadingAssignmentModel>[];
    for (var i = 0; i < rawAssignments.length; i++) {
      final rawAssignment = rawAssignments[i];
      if (rawAssignment is! Map) {
        throw FormatException(
          'Section "$id" assignment[$i] must be an object',
        );
      }
      final assignmentMap = <String, dynamic>{};
      for (final entry in rawAssignment.entries) {
        if (entry.key is! String) {
          throw FormatException(
            'Section "$id" assignment[$i] has non-string key',
          );
        }
        assignmentMap[entry.key as String] = entry.value;
      }
      assignments.add(ReadingAssignmentModel.fromJson(assignmentMap));
    }

    return ReadingSectionModel(
      id: id.trim(),
      title: title.trim(),
      assignments: List<ReadingAssignmentModel>.unmodifiable(assignments),
    );
  }

  ReadingSection toEntity() => ReadingSection(
    id: id,
    title: title,
    assignments: assignments
        .map((a) => a.toEntity(sectionId: id, sectionTitle: title))
        .toList(growable: false),
  );
}
