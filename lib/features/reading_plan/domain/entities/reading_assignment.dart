import 'bible_reading.dart';

/// A single daily Bible reading assignment from the bundled JSON schedule.
class ReadingAssignment {
  const ReadingAssignment({
    required this.id,
    required this.day,
    required this.sectionId,
    required this.sectionTitle,
    required this.readings,
    required this.historicalOverview,
    required this.chronologicalOverview,
  });

  final String id;
  final int day;
  final String sectionId;
  final String sectionTitle;
  final List<BibleReading> readings;

  /// Red diamond in SBR_E.pdf: historical overview of God's dealings with the Israelites.
  final bool historicalOverview;

  /// Blue dot in SBR_E.pdf: chronological overview of the development of the Christian congregation.
  final bool chronologicalOverview;

  int get totalChapters =>
      readings.fold<int>(0, (sum, item) => sum + item.chapterCount);

  String get displayTitle =>
      readings.map((r) => r.formattedLabel).join(' & ');

  String get primaryBook => readings.isNotEmpty ? readings.first.book : '';

  int get primaryStartChapter =>
      readings.isNotEmpty && readings.first.chapters.isNotEmpty
          ? readings.first.chapters.first
          : 1;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ReadingAssignment && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
