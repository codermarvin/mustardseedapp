import 'dart:convert';
import 'dart:developer' as developer;

import 'package:url_launcher/url_launcher.dart';

import 'bible_version.dart';
import 'wol_language.dart';

/// Authorized Bible reading & listening URL builder and validator.
///
/// Respects copyright and website terms: never scrapes, caches, or redistributes
/// Bible text or audio. Restricts navigation strictly to trusted HTTPS domains.
class BibleResourceService {
  const BibleResourceService();

  static const String primaryBibleBaseUrl =
      'https://wol.jw.org/en/wol/bibles/r1/lp-e';
  static const String primaryAudioBaseUrl =
      'https://www.jw.org/en/library/bible/study-bible/books/';

  /// Trusted HTTPS hosts allowed for embedded WebView and external launch.
  static const Set<String> trustedHosts = {
    'wol.jw.org',
    'www.jw.org',
    'jw.org',
  };

  /// Canonical 1..66 Bible book numbers matching WOL URL structure.
  static const Map<String, int> bookNumbers = {
    'Genesis': 1,
    'Exodus': 2,
    'Leviticus': 3,
    'Numbers': 4,
    'Deuteronomy': 5,
    'Joshua': 6,
    'Judges': 7,
    'Ruth': 8,
    '1 Samuel': 9,
    '2 Samuel': 10,
    '1 Kings': 11,
    '2 Kings': 12,
    '1 Chronicles': 13,
    '2 Chronicles': 14,
    'Ezra': 15,
    'Nehemiah': 16,
    'Esther': 17,
    'Job': 18,
    'Psalms': 19,
    'Proverbs': 20,
    'Ecclesiastes': 21,
    'Song of Solomon': 22,
    'Isaiah': 23,
    'Jeremiah': 24,
    'Lamentations': 25,
    'Ezekiel': 26,
    'Daniel': 27,
    'Hosea': 28,
    'Joel': 29,
    'Amos': 30,
    'Obadiah': 31,
    'Jonah': 32,
    'Micah': 33,
    'Nahum': 34,
    'Habakkuk': 35,
    'Zephaniah': 36,
    'Haggai': 37,
    'Zechariah': 38,
    'Malachi': 39,
    'Matthew': 40,
    'Mark': 41,
    'Luke': 42,
    'John': 43,
    'Acts': 44,
    'Romans': 45,
    '1 Corinthians': 46,
    '2 Corinthians': 47,
    'Galatians': 48,
    'Ephesians': 49,
    'Philippians': 50,
    'Colossians': 51,
    '1 Thessalonians': 52,
    '2 Thessalonians': 53,
    '1 Timothy': 54,
    '2 Timothy': 55,
    'Titus': 56,
    'Philemon': 57,
    'Hebrews': 58,
    'James': 59,
    '1 Peter': 60,
    '2 Peter': 61,
    '1 John': 62,
    '2 John': 63,
    '3 John': 64,
    'Jude': 65,
    'Revelation': 66,
  };

  /// Returns a validated HTTPS [Uri] for reading [book] chapter [chapter] on WOL
  /// in the selected [version] and [language] (defaults to New World Translation
  /// in English).
  Uri buildReadingUri({
    required String book,
    required int chapter,
    WolLanguage language = WolLanguage.english,
    BibleVersion version = BibleVersion.newWorldTranslation,
  }) {
    final effectiveLanguage = version.supportsMultipleLanguages
        ? _sanitizeLanguage(language)
        : WolLanguage.english;
    final bookNum = bookNumbers[book];
    if (bookNum == null || chapter <= 0) {
      if (effectiveLanguage.isEnglish) {
        return Uri.parse(primaryBibleBaseUrl);
      }
      return Uri.https(
        'wol.jw.org',
        '/${effectiveLanguage.locale}/wol/bibles/${effectiveLanguage.rsconf}/${effectiveLanguage.lib}',
      );
    }
    final edition = version.wolEditionFor(effectiveLanguage);
    return Uri.https(
      'wol.jw.org',
      '/${effectiveLanguage.locale}/wol/b/${effectiveLanguage.rsconf}/${effectiveLanguage.lib}/$edition/$bookNum/$chapter',
    );
  }

  /// Returns a validated HTTPS [Uri] for listening to [book] chapter [chapter]
  /// on jw.org in the selected [language] (defaults to English).
  Uri buildListeningUri({
    required String book,
    required int chapter,
    WolLanguage language = WolLanguage.english,
  }) {
    final safeLanguage = _sanitizeLanguage(language);
    final bookNum = bookNumbers[book];
    if (safeLanguage.isEnglish) {
      final slug = _toJwSlug(book);
      if (slug == null || chapter <= 0) {
        return Uri.parse(primaryAudioBaseUrl);
      }
      return Uri.https(
        'www.jw.org',
        '/en/library/bible/study-bible/books/$slug/$chapter/',
      );
    }

    return _buildFinderUri(
      bookNum: bookNum,
      chapter: chapter,
      language: safeLanguage,
    );
  }

  /// Returns a validated HTTPS [Uri] for watching a sign-language Bible
  /// [book] chapter [chapter] on jw.org in the selected [language].
  Uri buildWatchingUri({
    required String book,
    required int chapter,
    WolLanguage language = WolLanguage.english,
  }) {
    final safeLanguage = _sanitizeLanguage(language);
    final bookNum = bookNumbers[book];
    return _buildFinderUri(
      bookNum: bookNum,
      chapter: chapter,
      language: safeLanguage,
    );
  }

  static Uri _buildFinderUri({
    required int? bookNum,
    required int chapter,
    required WolLanguage language,
  }) {
    if (bookNum == null || chapter <= 0) {
      return Uri.https('www.jw.org', '/finder', {
        'wtlocale': language.mepsSymbol,
        'prefer': 'lang',
        'pub': 'nwt',
      });
    }

    final bibleCode =
        '${bookNum.toString().padLeft(2, '0')}${chapter.toString().padLeft(3, '0')}001';
    return Uri.https('www.jw.org', '/finder', {
      'wtlocale': language.mepsSymbol,
      'prefer': 'lang',
      'bible': bibleCode,
    });
  }

  static const int maxTokenLength = 32;
  static final RegExp _safeTokenPattern = RegExp(
    r'^[A-Za-z0-9][A-Za-z0-9_-]*$',
  );

  /// Returns whether [value] is a bounded single path/query token without dot segments.
  static bool isSafeToken(String value) =>
      value.isNotEmpty &&
      value.length <= maxTokenLength &&
      _safeTokenPattern.hasMatch(value);

  static WolLanguage _sanitizeLanguage(WolLanguage language) {
    if (!isSafeToken(language.mepsSymbol) ||
        !isSafeToken(language.locale) ||
        !isSafeToken(language.rsconf) ||
        !isSafeToken(language.lib)) {
      return WolLanguage.english;
    }
    return language;
  }

  /// Validates that [uri] uses HTTPS, has no userinfo or non-standard port,
  /// and belongs strictly to [trustedHosts].
  static bool isTrustedUri(Uri uri) {
    return uri.scheme == 'https' &&
        uri.userInfo.isEmpty &&
        (!uri.hasPort || uri.port == 443) &&
        trustedHosts.contains(uri.host.toLowerCase());
  }

  /// Launches a validated trusted HTTPS URL in the user's external browser.
  Future<bool> launchTrustedUrl(Uri uri) async {
    if (!isTrustedUri(uri)) {
      return false;
    }
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (error, stackTrace) {
      developer.log(
        jsonEncode({
          'timestamp': DateTime.now().toUtc().toIso8601String(),
          'level': 'warn',
          'message': 'BibleResourceService.launchTrustedUrl failed',
          'errorType': error.runtimeType.toString(),
          'errorMessage': error.toString(),
          'host': uri.host,
        }),
        name: 'BibleResourceService',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  static String? _toJwSlug(String book) {
    if (!bookNumbers.containsKey(book)) return null;
    return book.toLowerCase().replaceAll(' ', '-');
  }
}
