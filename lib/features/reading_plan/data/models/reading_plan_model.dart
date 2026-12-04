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
    final source = json['source'];
    final rawSections = json['sections'];

    if (planId is! String || planId.trim().isEmpty) {
      throw const FormatException('ReadingPlan missing valid "planId"');
    }
    if (title is! String || title.trim().isEmpty) {
      throw const FormatException('ReadingPlan missing valid "title"');
    }
    if (description != null && description is! String) {
      throw const FormatException('ReadingPlan "description" must be a string');
    }
    if (version != null && version is! int) {
      throw const FormatException('ReadingPlan "version" must be an int');
    }
    if (source != null && source is! String) {
      throw const FormatException('ReadingPlan "source" must be a string');
    }
    if (rawSections is! List || rawSections.isEmpty) {
      throw const FormatException('ReadingPlan has no sections');
    }

    final sections = <ReadingSectionModel>[];
    for (var i = 0; i < rawSections.length; i++) {
      final rawSection = rawSections[i];
      if (rawSection is! Map) {
        throw FormatException('ReadingPlan section[$i] must be an object');
      }
      final sectionMap = <String, dynamic>{};
      for (final entry in rawSection.entries) {
        if (entry.key is! String) {
          throw FormatException(
            'ReadingPlan section[$i] has non-string key',
          );
        }
        sectionMap[entry.key as String] = entry.value;
      }
      sections.add(ReadingSectionModel.fromJson(sectionMap));
    }

    return ReadingPlanModel(
      planId: planId.trim(),
      title: title.trim(),
      description: description is String ? description.trim() : '',
      version: version is int ? version : 1,
      source: source is String ? source.trim() : '',
      sections: List<ReadingSectionModel>.unmodifiable(sections),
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
