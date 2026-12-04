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
        other.language.isSignLanguage == language.isSignLanguage &&
        other.language.isEnglish == language.isEnglish &&
        other.language.mepsSymbol.trim().toUpperCase() ==
            language.mepsSymbol.trim().toUpperCase() &&
        other.language.locale.trim().toLowerCase() ==
            language.locale.trim().toLowerCase() &&
        other.language.rsconf.trim().toLowerCase() ==
            language.rsconf.trim().toLowerCase() &&
        other.language.lib.trim().toLowerCase() ==
            language.lib.trim().toLowerCase();
  }

  @override
  int get hashCode => Object.hash(
    book,
    chapter,
    language.isSignLanguage,
    language.isEnglish,
    language.mepsSymbol.trim().toUpperCase(),
    language.locale.trim().toLowerCase(),
    language.rsconf.trim().toLowerCase(),
    language.lib.trim().toLowerCase(),
  );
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
  static const int _maxRedirects = 3;

  final Future<int> Function(Uri uri)? httpHeadStatus;
  final Duration requestTimeout;

  HttpClient? _httpClient;
  final Map<String, bool> _cache = {};
  final Map<String, Future<bool>> _inFlight = {};

  /// Closes the underlying HTTP client if one was created.
  void close({bool force = false}) {
    _httpClient?.close(force: force);
    _httpClient = null;
  }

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

    final safeMeps = BibleResourceService.isSafeToken(language.mepsSymbol)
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
            ? await httpHeadStatus!(uri).timeout(requestTimeout)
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

  HttpClient _getOrCreateClient() {
    return _httpClient ??= HttpClient()
      ..connectionTimeout = requestTimeout
      ..idleTimeout = const Duration(seconds: 15);
  }

  static bool _isTrustedAudioUri(Uri uri) {
    if (uri.scheme != 'https' ||
        uri.userInfo.isNotEmpty ||
        (uri.hasPort && uri.port != 443)) {
      return false;
    }
    return uri.host.toLowerCase() == pubMediaHost ||
        BibleResourceService.isTrustedUri(uri);
  }

  Future<int> _defaultHttpHeadStatus(Uri uri) async {
    final client = _getOrCreateClient();
    var currentUri = uri;

    for (var redirects = 0; ; redirects++) {
      if (!_isTrustedAudioUri(currentUri)) {
        throw HttpException('Untrusted audio metadata URI', uri: currentUri);
      }

      final request = await client.headUrl(currentUri).timeout(requestTimeout);
      var responseConsumed = false;
      try {
        request.followRedirects = false;
        request.headers.set(HttpHeaders.userAgentHeader, 'Mozilla/5.0');
        final response = await request.close().timeout(requestTimeout);
        final statusCode = response.statusCode;

        if (statusCode >= 300 && statusCode < 400) {
          final location = response.headers.value(HttpHeaders.locationHeader);
          await response.drain<void>().timeout(requestTimeout);
          responseConsumed = true;
          if (redirects >= _maxRedirects ||
              location == null ||
              location.isEmpty) {
            throw HttpException(
              'Too many or invalid redirects ($statusCode)',
              uri: currentUri,
            );
          }
          final nextUri = currentUri.resolve(location);
          if (!_isTrustedAudioUri(nextUri)) {
            throw HttpException('Untrusted redirect target', uri: nextUri);
          }
          currentUri = nextUri;
          continue;
        }

        await response.drain<void>().timeout(requestTimeout);
        responseConsumed = true;
        return statusCode;
      } finally {
        if (!responseConsumed) {
          request.abort();
        }
      }
    }
  }
}
