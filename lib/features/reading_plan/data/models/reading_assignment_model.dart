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
    if (id is! String || id.trim().isEmpty) {
      throw const FormatException('Assignment missing valid "id"');
    }
    if (day is! int || day <= 0) {
      throw FormatException('Assignment "$id" has invalid "day": $day');
    }
    if (rawReadings is! List || rawReadings.isEmpty) {
      throw FormatException('Assignment "$id" missing "readings"');
    }

    return ReadingAssignmentModel(
      id: id.trim(),
      day: day,
      readings: rawReadings
          .map((e) => BibleReadingModel.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      historicalOverview: json['historicalOverview'] == true,
      chronologicalOverview: json['chronologicalOverview'] == true,
    );
  }

  ReadingAssignment toEntity({
    required String sectionId,
    required String sectionTitle,
  }) =>
      ReadingAssignment(
        id: id,
        day: day,
        sectionId: sectionId,
        sectionTitle: sectionTitle,
        readings: readings.map((r) => r.toEntity()).toList(growable: false),
        historicalOverview: historicalOverview,
        chronologicalOverview: chronologicalOverview,
      );
}
