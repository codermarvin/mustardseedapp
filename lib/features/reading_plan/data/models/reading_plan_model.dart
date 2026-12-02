import '../../domain/entities/reading_plan.dart';
import 'reading_section_model.dart';

class ReadingPlanModel {
  const ReadingPlanModel({
    required this.planId,
    required this.title,
    required this.description,
    required this.version,
    required this.sections,
    this.source = '',
  });

  final String planId;
  final String title;
  final String description;
  final int version;
  final String source;
  final List<ReadingSectionModel> sections;

  factory ReadingPlanModel.fromJson(Map<String, dynamic> json) {
    final planId = json['planId'];
    final title = json['title'];
    final description = json['description'];
    final version = json['version'];
    final rawSections = json['sections'];

    if (planId is! String || planId.trim().isEmpty) {
      throw const FormatException('ReadingPlan missing valid "planId"');
    }
    if (title is! String || title.trim().isEmpty) {
      throw const FormatException('ReadingPlan missing valid "title"');
    }
    if (rawSections is! List || rawSections.isEmpty) {
      throw const FormatException('ReadingPlan has no sections');
    }

    return ReadingPlanModel(
      planId: planId.trim(),
      title: title.trim(),
      description: description is String ? description.trim() : '',
      version: version is int ? version : 1,
      source: json['source'] is String ? (json['source'] as String).trim() : '',
      sections: rawSections
          .map((e) => ReadingSectionModel.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  ReadingPlan toEntity() => ReadingPlan(
        planId: planId,
        title: title,
        description: description,
        version: version,
        source: source,
        sections: sections.map((s) => s.toEntity()).toList(growable: false),
      );
}
