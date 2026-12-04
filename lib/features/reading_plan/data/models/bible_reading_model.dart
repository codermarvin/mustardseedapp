import '../../domain/entities/bible_reading.dart';

class BibleReadingModel {
  const BibleReadingModel({
    required this.book,
    required this.chapters,
    this.displayRange,
  });

  final String book;
  final List<int> chapters;
  final String? displayRange;

  factory BibleReadingModel.fromJson(Map<String, dynamic> json) {
    final book = json['book'];
    final rawChapters = json['chapters'];
    final rawDisplayRange = json['displayRange'];
    if (book is! String || book.trim().isEmpty) {
      throw const FormatException('Invalid or missing "book" field');
    }
    if (rawChapters is! List || rawChapters.isEmpty) {
      throw FormatException('Invalid or empty "chapters" for book "$book"');
    }
    if (rawDisplayRange != null && rawDisplayRange is! String) {
      throw FormatException('Invalid "displayRange" for book "$book"');
    }
    final chapters = rawChapters
        .map((c) {
          if (c is! int || c <= 0) {
            throw FormatException(
              'Chapter must be positive int for "$book": $c',
            );
          }
          return c;
        })
        .toList(growable: false);

    return BibleReadingModel(
      book: book.trim(),
      chapters: chapters,
      displayRange: rawDisplayRange as String?,
    );
  }

  BibleReading toEntity() =>
      BibleReading(book: book, chapters: chapters, displayRange: displayRange);
}
