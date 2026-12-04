import '../../domain/entities/reading_assignment.dart';
import 'bible_reading_model.dart';

class ReadingAssignmentModel {
  const ReadingAssignmentModel({
    required this.id,
    required this.day,
    required this.readings,
    required this.historicalOverview,
    required this.chronologicalOverview,
  });

  final String id;
  final int day;
  final List<BibleReadingModel> readings;
  final bool historicalOverview;
  final bool chronologicalOverview;

  factory ReadingAssignmentModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final day = json['day'];
    final rawReadings = json['readings'];
    final rawHistorical = json['historicalOverview'];
    final rawChronological = json['chronologicalOverview'];
    if (id is! String || id.trim().isEmpty) {
      throw const FormatException('Assignment missing valid "id"');
    }
    if (day is! int || day <= 0) {
      throw FormatException('Assignment "$id" has invalid "day": $day');
    }
    if (rawReadings is! List || rawReadings.isEmpty) {
      throw FormatException('Assignment "$id" missing "readings"');
    }
    if (rawHistorical != null && rawHistorical is! bool) {
      throw FormatException(
        'Assignment "$id" has invalid "historicalOverview"',
      );
    }
    if (rawChronological != null && rawChronological is! bool) {
      throw FormatException(
        'Assignment "$id" has invalid "chronologicalOverview"',
      );
    }

    final readings = <BibleReadingModel>[];
    for (var i = 0; i < rawReadings.length; i++) {
      final rawReading = rawReadings[i];
      if (rawReading is! Map) {
        throw FormatException(
          'Assignment "$id" reading[$i] must be an object',
        );
      }
      final readingMap = <String, dynamic>{};
      for (final entry in rawReading.entries) {
        if (entry.key is! String) {
          throw FormatException(
            'Assignment "$id" reading[$i] has non-string key',
          );
        }
        readingMap[entry.key as String] = entry.value;
      }
      readings.add(BibleReadingModel.fromJson(readingMap));
    }

    return ReadingAssignmentModel(
      id: id.trim(),
      day: day,
      readings: List<BibleReadingModel>.unmodifiable(readings),
      historicalOverview: rawHistorical == true,
      chronologicalOverview: rawChronological == true,
    );
  }

  ReadingAssignment toEntity({
    required String sectionId,
    required String sectionTitle,
  }) => ReadingAssignment(
    id: id,
    day: day,
    sectionId: sectionId,
    sectionTitle: sectionTitle,
    readings: readings.map((r) => r.toEntity()).toList(growable: false),
    historicalOverview: historicalOverview,
    chronologicalOverview: chronologicalOverview,
  );
}
