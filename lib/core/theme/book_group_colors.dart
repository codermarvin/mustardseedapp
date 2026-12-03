import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Resolved SBR_E.pdf book group colors for a single [Brightness].
@immutable
class BookGroupPalette {
  const BookGroupPalette({
    required this.surface,
    required this.accent,
    required this.border,
    required this.onSurface,
  });

  final Color surface;
  final Color accent;
  final Color border;
  final Color onSurface;

  /// Blends [surface] subtly over [base] so cards keep clean contrast with markers.
  Color tintedCardColor(Color base, Brightness brightness) {
    final alpha = brightness == Brightness.dark ? 0.28 : 0.20;
    return Color.alphaBlend(surface.withValues(alpha: alpha), base);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BookGroupPalette &&
          surface == other.surface &&
          accent == other.accent &&
          border == other.border &&
          onSurface == other.onSurface;

  @override
  int get hashCode => Object.hash(surface, accent, border, onSurface);
}

/// Light and dark [BookGroupPalette] pair for an SBR_E.pdf book group.
@immutable
class BookGroupPalettePair {
  const BookGroupPalettePair({
    required this.light,
    required this.dark,
  });

  final BookGroupPalette light;
  final BookGroupPalette dark;

  BookGroupPalette resolved(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BookGroupPalettePair &&
          light == other.light &&
          dark == other.dark;

  @override
  int get hashCode => Object.hash(light, dark);
}

/// Exact SBR_E.pdf book group color coding across all 11 schedule sections.
abstract final class BookGroupColors {
  /// Ordered list of all 11 section IDs in `bible_reading_schedule.json`.
  static const List<String> sectionIds = <String>[
    'writings_of_moses',
    'israel_enters_promised_land',
    'when_the_kings_ruled_israel',
    'jews_return_from_exile',
    'writings_of_moses_job',
    'songs_and_practical_wisdom',
    'the_prophets',
    'accounts_of_jesus',
    'growth_of_christian_congregation',
    'letters_of_paul',
    'writings_of_other_apostles',
  ];

  // Shared pale olive-lime palette for Genesis–Deuteronomy and Job (SBR_E.pdf pp. 2–5).
  static const BookGroupPalettePair _writingsOfMosesPair = BookGroupPalettePair(
    light: BookGroupPalette(
      surface: Color(0xFFE6ECBE),
      accent: Color(0xFF6B7A2C),
      border: Color(0xFFC5D085),
      onSurface: Color(0xFF2C3312),
    ),
    dark: BookGroupPalette(
      surface: Color(0xFF2B311B),
      accent: Color(0xFFC2D17A),
      border: Color(0xFF4D5930),
      onSurface: Color(0xFFEEF3D2),
    ),
  );

  static const BookGroupPalettePair _fallbackPair = BookGroupPalettePair(
    light: BookGroupPalette(
      surface: AppColors.softSage,
      accent: AppColors.forestGreen,
      border: Color(0xFFB5CEBC),
      onSurface: AppColors.inkDark,
    ),
    dark: BookGroupPalette(
      surface: AppColors.darkSurface,
      accent: Color(0xFF7BB88D),
      border: Color(0xFF395241),
      onSurface: AppColors.darkInk,
    ),
  );

  static const Map<String, BookGroupPalettePair> _palettes =
      <String, BookGroupPalettePair>{
        'writings_of_moses': _writingsOfMosesPair,
        'israel_enters_promised_land': BookGroupPalettePair(
          light: BookGroupPalette(
            surface: Color(0xFFD4E1F4),
            accent: Color(0xFF3D6399),
            border: Color(0xFFA9C2E6),
            onSurface: Color(0xFF1A2B45),
          ),
          dark: BookGroupPalette(
            surface: Color(0xFF1D2736),
            accent: Color(0xFF8EB4EB),
            border: Color(0xFF364B69),
            onSurface: Color(0xFFDCE8FA),
          ),
        ),
        'when_the_kings_ruled_israel': BookGroupPalettePair(
          light: BookGroupPalette(
            surface: Color(0xFFFCE6C2),
            accent: Color(0xFFA86B1D),
            border: Color(0xFFE8C58E),
            onSurface: Color(0xFF3D260A),
          ),
          dark: BookGroupPalette(
            surface: Color(0xFF332718),
            accent: Color(0xFFE8B872),
            border: Color(0xFF634B2B),
            onSurface: Color(0xFFFAECD5),
          ),
        ),
        'jews_return_from_exile': BookGroupPalettePair(
          light: BookGroupPalette(
            surface: Color(0xFFDFE6EB),
            accent: Color(0xFF4F6678),
            border: Color(0xFFB8C7D1),
            onSurface: Color(0xFF1F2B33),
          ),
          dark: BookGroupPalette(
            surface: Color(0xFF222B31),
            accent: Color(0xFF9EB6C7),
            border: Color(0xFF435461),
            onSurface: Color(0xFFE1EBF2),
          ),
        ),
        'writings_of_moses_job': _writingsOfMosesPair,
        'songs_and_practical_wisdom': BookGroupPalettePair(
          light: BookGroupPalette(
            surface: Color(0xFFC4DFEE),
            accent: Color(0xFF2F6E94),
            border: Color(0xFF94C2DC),
            onSurface: Color(0xFF133042),
          ),
          dark: BookGroupPalette(
            surface: Color(0xFF1A2B36),
            accent: Color(0xFF82BCE0),
            border: Color(0xFF315469),
            onSurface: Color(0xFFD6ECF7),
          ),
        ),
        'the_prophets': BookGroupPalettePair(
          light: BookGroupPalette(
            surface: Color(0xFFF9CBB9),
            accent: Color(0xFFB55336),
            border: Color(0xFFE6A187),
            onSurface: Color(0xFF421B10),
          ),
          dark: BookGroupPalette(
            surface: Color(0xFF36201A),
            accent: Color(0xFFED9E85),
            border: Color(0xFF693C2F),
            onSurface: Color(0xFFFCE2D9),
          ),
        ),
        'accounts_of_jesus': BookGroupPalettePair(
          light: BookGroupPalette(
            surface: Color(0xFFFCE38D),
            accent: Color(0xFF966F0A),
            border: Color(0xFFE5C353),
            onSurface: Color(0xFF3B2B03),
          ),
          dark: BookGroupPalette(
            surface: Color(0xFF332B14),
            accent: Color(0xFFEBC95B),
            border: Color(0xFF635324),
            onSurface: Color(0xFFFAF0CC),
          ),
        ),
        'growth_of_christian_congregation': BookGroupPalettePair(
          light: BookGroupPalette(
            surface: Color(0xFFDCF0F9),
            accent: Color(0xFF2A7491),
            border: Color(0xFFA5D5EA),
            onSurface: Color(0xFF103240),
          ),
          dark: BookGroupPalette(
            surface: Color(0xFF192D36),
            accent: Color(0xFF85CBE6),
            border: Color(0xFF2F5869),
            onSurface: Color(0xFFDCF2FA),
          ),
        ),
        'letters_of_paul': BookGroupPalettePair(
          light: BookGroupPalette(
            surface: Color(0xFFF6D7D3),
            accent: Color(0xFFA84E49),
            border: Color(0xFFE2ACA5),
            onSurface: Color(0xFF3D1A18),
          ),
          dark: BookGroupPalette(
            surface: Color(0xFF331F1E),
            accent: Color(0xFFE89E99),
            border: Color(0xFF633B39),
            onSurface: Color(0xFFFAE3E1),
          ),
        ),
        'writings_of_other_apostles': BookGroupPalettePair(
          light: BookGroupPalette(
            surface: Color(0xFFE3D4CD),
            accent: Color(0xFF7D5D50),
            border: Color(0xFFC7B0A5),
            onSurface: Color(0xFF30221C),
          ),
          dark: BookGroupPalette(
            surface: Color(0xFF2C2420),
            accent: Color(0xFFC9B1A6),
            border: Color(0xFF57463F),
            onSurface: Color(0xFFEDE3DF),
          ),
        ),
      };

  static const Map<String, String> _bookToSectionId = <String, String>{
    'Genesis': 'writings_of_moses',
    'Exodus': 'writings_of_moses',
    'Leviticus': 'writings_of_moses',
    'Numbers': 'writings_of_moses',
    'Deuteronomy': 'writings_of_moses',
    'Joshua': 'israel_enters_promised_land',
    'Judges': 'israel_enters_promised_land',
    'Ruth': 'israel_enters_promised_land',
    '1 Samuel': 'when_the_kings_ruled_israel',
    '2 Samuel': 'when_the_kings_ruled_israel',
    '1 Kings': 'when_the_kings_ruled_israel',
    '2 Kings': 'when_the_kings_ruled_israel',
    '1 Chronicles': 'when_the_kings_ruled_israel',
    '2 Chronicles': 'when_the_kings_ruled_israel',
    'Ezra': 'jews_return_from_exile',
    'Nehemiah': 'jews_return_from_exile',
    'Esther': 'jews_return_from_exile',
    'Job': 'writings_of_moses_job',
    'Psalms': 'songs_and_practical_wisdom',
    'Proverbs': 'songs_and_practical_wisdom',
    'Ecclesiastes': 'songs_and_practical_wisdom',
    'Song of Solomon': 'songs_and_practical_wisdom',
    'Isaiah': 'the_prophets',
    'Jeremiah': 'the_prophets',
    'Lamentations': 'the_prophets',
    'Ezekiel': 'the_prophets',
    'Daniel': 'the_prophets',
    'Hosea': 'the_prophets',
    'Joel': 'the_prophets',
    'Amos': 'the_prophets',
    'Obadiah': 'the_prophets',
    'Jonah': 'the_prophets',
    'Micah': 'the_prophets',
    'Nahum': 'the_prophets',
    'Habakkuk': 'the_prophets',
    'Zephaniah': 'the_prophets',
    'Haggai': 'the_prophets',
    'Zechariah': 'the_prophets',
    'Malachi': 'the_prophets',
    'Matthew': 'accounts_of_jesus',
    'Mark': 'accounts_of_jesus',
    'Luke': 'accounts_of_jesus',
    'John': 'accounts_of_jesus',
    'Acts': 'growth_of_christian_congregation',
    'Romans': 'letters_of_paul',
    '1 Corinthians': 'letters_of_paul',
    '2 Corinthians': 'letters_of_paul',
    'Galatians': 'letters_of_paul',
    'Ephesians': 'letters_of_paul',
    'Philippians': 'letters_of_paul',
    'Colossians': 'letters_of_paul',
    '1 Thessalonians': 'letters_of_paul',
    '2 Thessalonians': 'letters_of_paul',
    '1 Timothy': 'letters_of_paul',
    '2 Timothy': 'letters_of_paul',
    'Titus': 'letters_of_paul',
    'Philemon': 'letters_of_paul',
    'Hebrews': 'letters_of_paul',
    'James': 'writings_of_other_apostles',
    '1 Peter': 'writings_of_other_apostles',
    '2 Peter': 'writings_of_other_apostles',
    '1 John': 'writings_of_other_apostles',
    '2 John': 'writings_of_other_apostles',
    '3 John': 'writings_of_other_apostles',
    'Jude': 'writings_of_other_apostles',
    'Revelation': 'writings_of_other_apostles',
  };

  /// Returns `true` when [sectionId] has an explicit SBR_E.pdf color definition.
  static bool hasSection(String sectionId) => _palettes.containsKey(sectionId);

  /// Returns the light/dark palette pair for [sectionId], or the botanical fallback.
  static BookGroupPalettePair pairForSectionId(String sectionId) =>
      _palettes[sectionId] ?? _fallbackPair;

  /// Resolves the SBR_E.pdf palette for [sectionId] and [brightness], falling back safely if unknown.
  static BookGroupPalette forSectionId(
    String sectionId,
    Brightness brightness,
  ) => pairForSectionId(sectionId).resolved(brightness);

  /// Returns the canonical SBR_E.pdf section ID for a Bible [book], or `null` if unknown.
  static String? sectionIdForBook(String book) => _bookToSectionId[book];

  /// Resolves the SBR_E.pdf palette for a Bible [book] and [brightness], falling back safely if unknown.
  static BookGroupPalette forBook(String book, Brightness brightness) {
    final sectionId = _bookToSectionId[book];
    if (sectionId == null) {
      return _fallbackPair.resolved(brightness);
    }
    return forSectionId(sectionId, brightness);
  }
}
