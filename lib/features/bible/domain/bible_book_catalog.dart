import 'package:flutter/foundation.dart';

/// Scripture division for filtering canonical Bible books in the Goal Builder.
enum BibleTestament {
  hebrewScriptures,
  greekScriptures,
}

/// Canonical metadata for one of the 66 Bible books.
@immutable
class BibleBookInfo {
  const BibleBookInfo({
    required this.bookNumber,
    required this.name,
    required this.chapterCount,
    required this.testament,
  });

  /// Canonical 1..66 book number matching [BibleResourceService.bookNumbers].
  final int bookNumber;

  /// Canonical English book name matching `assets/data/bible_reading_schedule.json`.
  final String name;

  /// Total chapters in this book.
  final int chapterCount;

  /// Hebrew-Aramaic (books 1..39) or Christian Greek Scriptures (books 40..66).
  final BibleTestament testament;

  /// Stable URL- and ID-safe slug (e.g. `1_corinthians`, `song_of_solomon`).
  String get slug => name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
}

/// Static catalog of all 66 canonical Bible books (1,189 chapters total).
abstract final class BibleBookCatalog {
  static const List<BibleBookInfo> books = [
    BibleBookInfo(bookNumber: 1, name: 'Genesis', chapterCount: 50, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 2, name: 'Exodus', chapterCount: 40, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 3, name: 'Leviticus', chapterCount: 27, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 4, name: 'Numbers', chapterCount: 36, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 5, name: 'Deuteronomy', chapterCount: 34, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 6, name: 'Joshua', chapterCount: 24, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 7, name: 'Judges', chapterCount: 21, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 8, name: 'Ruth', chapterCount: 4, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 9, name: '1 Samuel', chapterCount: 31, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 10, name: '2 Samuel', chapterCount: 24, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 11, name: '1 Kings', chapterCount: 22, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 12, name: '2 Kings', chapterCount: 25, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 13, name: '1 Chronicles', chapterCount: 29, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 14, name: '2 Chronicles', chapterCount: 36, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 15, name: 'Ezra', chapterCount: 10, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 16, name: 'Nehemiah', chapterCount: 13, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 17, name: 'Esther', chapterCount: 10, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 18, name: 'Job', chapterCount: 42, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 19, name: 'Psalms', chapterCount: 150, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 20, name: 'Proverbs', chapterCount: 31, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 21, name: 'Ecclesiastes', chapterCount: 12, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 22, name: 'Song of Solomon', chapterCount: 8, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 23, name: 'Isaiah', chapterCount: 66, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 24, name: 'Jeremiah', chapterCount: 52, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 25, name: 'Lamentations', chapterCount: 5, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 26, name: 'Ezekiel', chapterCount: 48, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 27, name: 'Daniel', chapterCount: 12, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 28, name: 'Hosea', chapterCount: 14, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 29, name: 'Joel', chapterCount: 3, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 30, name: 'Amos', chapterCount: 9, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 31, name: 'Obadiah', chapterCount: 1, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 32, name: 'Jonah', chapterCount: 4, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 33, name: 'Micah', chapterCount: 7, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 34, name: 'Nahum', chapterCount: 3, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 35, name: 'Habakkuk', chapterCount: 3, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 36, name: 'Zephaniah', chapterCount: 3, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 37, name: 'Haggai', chapterCount: 2, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 38, name: 'Zechariah', chapterCount: 14, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 39, name: 'Malachi', chapterCount: 4, testament: BibleTestament.hebrewScriptures),
    BibleBookInfo(bookNumber: 40, name: 'Matthew', chapterCount: 28, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 41, name: 'Mark', chapterCount: 16, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 42, name: 'Luke', chapterCount: 24, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 43, name: 'John', chapterCount: 21, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 44, name: 'Acts', chapterCount: 28, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 45, name: 'Romans', chapterCount: 16, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 46, name: '1 Corinthians', chapterCount: 16, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 47, name: '2 Corinthians', chapterCount: 13, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 48, name: 'Galatians', chapterCount: 6, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 49, name: 'Ephesians', chapterCount: 6, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 50, name: 'Philippians', chapterCount: 4, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 51, name: 'Colossians', chapterCount: 4, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 52, name: '1 Thessalonians', chapterCount: 5, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 53, name: '2 Thessalonians', chapterCount: 3, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 54, name: '1 Timothy', chapterCount: 6, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 55, name: '2 Timothy', chapterCount: 4, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 56, name: 'Titus', chapterCount: 3, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 57, name: 'Philemon', chapterCount: 1, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 58, name: 'Hebrews', chapterCount: 13, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 59, name: 'James', chapterCount: 5, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 60, name: '1 Peter', chapterCount: 5, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 61, name: '2 Peter', chapterCount: 3, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 62, name: '1 John', chapterCount: 5, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 63, name: '2 John', chapterCount: 1, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 64, name: '3 John', chapterCount: 1, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 65, name: 'Jude', chapterCount: 1, testament: BibleTestament.greekScriptures),
    BibleBookInfo(bookNumber: 66, name: 'Revelation', chapterCount: 22, testament: BibleTestament.greekScriptures),
  ];

  static final Map<String, BibleBookInfo> _byName = {
    for (final book in books) book.name: book,
  };

  static BibleBookInfo? byName(String name) => _byName[name];

  static bool isValidBookName(String name) => _byName.containsKey(name);

  static int canonicalOrderIndex(String name) =>
      _byName[name]?.bookNumber ?? 999;

  static int totalChaptersForBooks(Iterable<String> bookNames) {
    var total = 0;
    for (final name in bookNames) {
      total += _byName[name]?.chapterCount ?? 0;
    }
    return total;
  }
}
