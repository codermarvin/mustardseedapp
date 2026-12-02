/// Represents a single Bible book and chapter range within a daily assignment.
class BibleReading {
  const BibleReading({
    required this.book,
    required this.chapters,
    this.displayRange,
  });

  final String book;
  final List<int> chapters;
  final String? displayRange;

  int get chapterCount => chapters.length;

  String get formattedChapters {
    if (displayRange != null && displayRange!.isNotEmpty) {
      return displayRange!;
    }
    if (chapters.isEmpty) return '';
    if (chapters.length == 1) return '${chapters.first}';
    return '${chapters.first}-${chapters.last}';
  }

  String get formattedLabel => '$book $formattedChapters'.trim();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BibleReading &&
          book == other.book &&
          displayRange == other.displayRange &&
          chapters.length == other.chapters.length &&
          _listEquals(chapters, other.chapters);

  @override
  int get hashCode => Object.hash(book, displayRange, Object.hashAll(chapters));

  static bool _listEquals(List<int> a, List<int> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
