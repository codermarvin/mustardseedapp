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

    return ReadingSectionModel(
      id: id.trim(),
      title: title.trim(),
      assignments: rawAssignments
          .map(
            (e) => ReadingAssignmentModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(growable: false),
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
