import 'dart:io';

import '../domain/bible_resource_service.dart';
import '../domain/wol_language.dart';

/// Query key identifying a specific Bible chapter and language for audio lookup.
class BibleAudioQuery {
  const BibleAudioQuery({
    required this.book,
    required this.chapter,
    required this.language,
  });

  final String book;
  final int chapter;
  final WolLanguage language;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BibleAudioQuery &&
        other.book == book &&
        other.chapter == chapter &&
        other.language.mepsSymbol.toUpperCase() ==
            language.mepsSymbol.toUpperCase();
  }

  @override
  int get hashCode =>
      Object.hash(book, chapter, language.mepsSymbol.toUpperCase());
}

/// Checks whether official JW.org MP3 Bible audio exists for a chapter and
/// language using lightweight HTTP HEAD requests against the pub-media API.
///
/// Only checks availability metadata; never downloads, caches, or redistributes
/// copyrighted audio files.
class BibleAudioAvailabilityService {
  BibleAudioAvailabilityService({
    this.httpHeadStatus,
    this.requestTimeout = const Duration(seconds: 6),
  });

  static const String pubMediaHost = 'b.jw-cdn.org';
  static const String pubMediaPath = '/apis/pub-media/GETPUBMEDIALINKS';
  static const List<String> _bibleAudioPubs = ['nwt', 'bi12'];
  static final RegExp _safeTokenPattern = RegExp(r'^[A-Za-z0-9._-]+$');

  final Future<int> Function(Uri uri)? httpHeadStatus;
  final Duration requestTimeout;

  final Map<String, bool> _cache = {};
  final Map<String, Future<bool>> _inFlight = {};

  /// Returns `true` if official MP3 audio exists for [book] [chapter] in
  /// [language], `false` if unavailable.
  Future<bool> hasAudio({
    required String book,
    required int chapter,
    required WolLanguage language,
  }) {
    if (language.isSignLanguage) {
      return Future<bool>.value(false);
    }
    final bookNum = BibleResourceService.bookNumbers[book];
    if (bookNum == null || chapter <= 0) {
      return Future<bool>.value(false);
    }

    final safeMeps = _safeTokenPattern.hasMatch(language.mepsSymbol)
        ? language.mepsSymbol
        : WolLanguage.english.mepsSymbol;
    final cacheKey = '${safeMeps.toUpperCase()}:$bookNum:$chapter';

    final cached = _cache[cacheKey];
    if (cached != null) {
      return Future<bool>.value(cached);
    }

    final existing = _inFlight[cacheKey];
    if (existing != null) {
      return existing;
    }

    final future = _checkAvailability(
      bookNum: bookNum,
      chapter: chapter,
      mepsSymbol: safeMeps,
      language: language,
      cacheKey: cacheKey,
    );
    _inFlight[cacheKey] = future;
    return future.whenComplete(() => _inFlight.remove(cacheKey));
  }

  /// Builds the JW.org pub-media metadata URI for a Bible chapter audio check.
  static Uri buildPubMediaUri({
    required int bookNum,
    required int chapter,
    required String mepsSymbol,
    String pub = 'nwt',
  }) {
    return Uri.https(pubMediaHost, pubMediaPath, {
      'booknum': '$bookNum',
      'track': '$chapter',
      'output': 'json',
      'pub': pub,
      'fileformat': 'MP3',
      'alllangs': '0',
      'langwritten': mepsSymbol,
    });
  }

  Future<bool> _checkAvailability({
    required int bookNum,
    required int chapter,
    required String mepsSymbol,
    required WolLanguage language,
    required String cacheKey,
  }) async {
    var sawTransientFailure = false;

    for (final pub in _bibleAudioPubs) {
      final uri = buildPubMediaUri(
        bookNum: bookNum,
        chapter: chapter,
        mepsSymbol: mepsSymbol,
        pub: pub,
      );
      try {
        final status = httpHeadStatus != null
            ? await httpHeadStatus!(uri)
            : await _defaultHttpHeadStatus(uri);
        if (status == HttpStatus.ok) {
          _cache[cacheKey] = true;
          return true;
        }
        if (status != HttpStatus.notFound) {
          sawTransientFailure = true;
        }
      } catch (_) {
        sawTransientFailure = true;
      }
    }

    if (sawTransientFailure) {
      return language.isEnglish;
    }

    _cache[cacheKey] = false;
    return false;
  }

  Future<int> _defaultHttpHeadStatus(Uri uri) async {
    final client = HttpClient()..connectionTimeout = requestTimeout;
    try {
      final request = await client.headUrl(uri).timeout(requestTimeout);
      request.headers.set(HttpHeaders.userAgentHeader, 'Mozilla/5.0');
      final response = await request.close().timeout(requestTimeout);
      await response.drain<void>();
      return response.statusCode;
    } finally {
      client.close(force: true);
    }
  }
}
