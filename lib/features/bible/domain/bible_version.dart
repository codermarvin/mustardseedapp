import 'wol_language.dart';

/// Supported Bible translations available on Watchtower Online Library (wol.jw.org)
/// and jw.org (`https://www.jw.org/en/library/bible/`).
enum BibleVersion {
  newWorldTranslation(
    id: 'nwt',
    name: 'New World Translation',
    supportsMultipleLanguages: true,
    supportsAudio: true,
  ),
  kingJamesVersion(
    id: 'bi10',
    name: 'King James Version',
    supportsMultipleLanguages: false,
    supportsAudio: false,
  ),
  americanStandardVersion(
    id: 'bi22',
    name: 'American Standard Version',
    supportsMultipleLanguages: false,
    supportsAudio: false,
  ),
  bibleInLivingEnglish(
    id: 'by',
    name: 'The Bible in Living English',
    supportsMultipleLanguages: false,
    supportsAudio: false,
  ),
  emphasizedBible(
    id: 'rh',
    name: 'The Emphasized Bible',
    supportsMultipleLanguages: false,
    supportsAudio: false,
  );

  const BibleVersion({
    required this.id,
    required this.name,
    required this.supportsMultipleLanguages,
    required this.supportsAudio,
  });

  /// Stable persisted identifier matching WOL/jw.org edition codes.
  final String id;

  /// Human-readable translation title matching jw.org.
  final String name;

  /// Whether this translation is available in multiple WOL languages.
  /// Historic reference translations on jw.org are English-only.
  final bool supportsMultipleLanguages;

  /// Whether official jw.org MP3 chapter audio is available for this version.
  final bool supportsAudio;

  /// Default Bible version.
  static const BibleVersion defaultVersion = BibleVersion.newWorldTranslation;

  /// Returns the WOL Bible edition segment for [language].
  String wolEditionFor(WolLanguage language) {
    if (this == BibleVersion.newWorldTranslation) {
      return language.isEnglish ? 'nwtsty' : 'nwt';
    }
    return id;
  }

  /// Resolves a persisted [id] to a [BibleVersion], defaulting to
  /// [BibleVersion.newWorldTranslation] for null or unrecognized values.
  static BibleVersion fromId(String? id) {
    if (id == null) return defaultVersion;
    final normalized = id.trim().toLowerCase();
    for (final version in values) {
      if (version.id == normalized) return version;
    }
    return defaultVersion;
  }

  /// Returns whether [id] matches one of the supported [BibleVersion] ids.
  static bool isValidId(String id) {
    final normalized = id.trim().toLowerCase();
    return values.any((v) => v.id == normalized);
  }
}
