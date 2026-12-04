import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../domain/bible_resource_service.dart';
import '../domain/wol_language.dart';

/// Fetches and parses the official JW Watchtower Online Library language list.
///
/// Attempts a live HTTPS fetch from `wol.jw.org/en/wol/li/r1/lp-e` and falls
/// back cleanly to the bundled WOL language snapshot (`assets/data/wol_languages.json`)
/// when offline or if the remote endpoint is unavailable.
class WolLanguageService {
  WolLanguageService({
    this.httpGet,
    Future<String> Function(String key)? loadAsset,
    this.requestTimeout = const Duration(seconds: 10),
  }) : _loadAsset = loadAsset ?? rootBundle.loadString;

  static const String languageIndexUrl =
      'https://wol.jw.org/en/wol/li/r1/lp-e';
  static const String bundledAssetPath = 'assets/data/wol_languages.json';

  static final RegExp _rowSplitPattern = RegExp(r'<li\s+role="row"');
  static final RegExp _anchorAttrPattern = RegExp(
    r'data-rsconf="([^"]+)"\s+data-lib="([^"]+)"\s+data-locale="([^"]+)"\s+'
    r'data-lang="([^"]+)"\s+data-meps-symbol="([^"]+)"[^>]*data-dir="([^"]+)"',
    dotAll: true,
  );
  static final RegExp _englishNamePattern = RegExp(
    r'<li\s+class="language"[^>]*>\s*<span[^>]*lang="en"[^>]*>\s*<span>(.*?)</span>',
    dotAll: true,
  );
  static const int _maxTokenLength = 32;
  static const int _maxRedirects = 3;
  static const int maxResponseBytes = 2 * 1024 * 1024;
  static final RegExp _validSegmentPattern = RegExp(
    r'^[A-Za-z0-9][A-Za-z0-9_-]*$',
  );
  static final RegExp _htmlEntityPattern = RegExp(
    r'&(?:amp|quot|apos|lt|gt|nbsp|#\d+|#[xX][0-9A-Fa-f]+);',
  );

  final Future<String> Function(Uri uri)? httpGet;
  final Future<String> Function(String key) _loadAsset;
  final Duration requestTimeout;

  HttpClient? _httpClient;
  List<WolLanguage>? _cachedLanguages;
  List<WolLanguage>? _bundledLanguages;
  Future<List<WolLanguage>>? _inFlightLoad;

  /// Closes the underlying HTTP client if one was created.
  void close({bool force = false}) {
    _httpClient?.close(force: force);
    _httpClient = null;
  }

  /// Loads languages from JW WOL (live when available, otherwise bundled snapshot).
  ///
  /// Only live results are cached in [_cachedLanguages] so subsequent calls
  /// retry the live fetch when previously offline.
  Future<List<WolLanguage>> loadLanguages({bool forceRefresh = false}) {
    if (!forceRefresh && _cachedLanguages != null) {
      return Future<List<WolLanguage>>.value(_cachedLanguages!);
    }

    if (!forceRefresh && _inFlightLoad != null) {
      return _inFlightLoad!;
    }

    late final Future<List<WolLanguage>> future;
    future = _performLoadLanguages().whenComplete(() {
      if (identical(_inFlightLoad, future)) {
        _inFlightLoad = null;
      }
    });
    _inFlightLoad = future;
    return future;
  }

  Future<List<WolLanguage>> _performLoadLanguages() async {
    final live = await _tryFetchLiveLanguages();
    if (live.isNotEmpty) {
      _cachedLanguages = live;
      return live;
    }

    final bundled = _bundledLanguages ?? await _tryLoadBundledLanguages();
    if (bundled.isNotEmpty) {
      _bundledLanguages = bundled;
      return bundled;
    }

    return const [WolLanguage.english];
  }

  /// Parses the HTML returned by `https://wol.jw.org/en/wol/li/r1/lp-e`.
  static List<WolLanguage> parseLanguageIndexHtml(String html) {
    final blocks = html.split(_rowSplitPattern);
    if (blocks.length <= 1) return const [];

    final seenSymbols = <String>{};
    final languages = <WolLanguage>[];

    for (var i = 1; i < blocks.length; i++) {
      final block = blocks[i];
      final match = _anchorAttrPattern.firstMatch(block);
      if (match == null) continue;

      final rsconf = _unescapeHtml(match.group(1)!.trim());
      final lib = _unescapeHtml(match.group(2)!.trim());
      final locale = _unescapeHtml(match.group(3)!.trim());
      final vernacular = _unescapeHtml(match.group(4)!.trim());
      final mepsSymbol = _unescapeHtml(match.group(5)!.trim());
      final direction = _unescapeHtml(match.group(6)!.trim());

      if (!_isValidPathToken(rsconf) ||
          !_isValidPathToken(lib) ||
          !_isValidPathToken(locale) ||
          !_isValidPathToken(mepsSymbol)) {
        continue;
      }

      if (!seenSymbols.add(mepsSymbol)) continue;

      final enMatch = _englishNamePattern.firstMatch(block);
      final name = enMatch != null
          ? _unescapeHtml(enMatch.group(1)!.trim())
          : vernacular;

      if (name.isEmpty) continue;

      languages.add(
        WolLanguage(
          mepsSymbol: mepsSymbol,
          locale: locale,
          rsconf: rsconf,
          lib: lib,
          name: name,
          vernacularName: vernacular.isEmpty ? name : vernacular,
          direction: direction == 'rtl' ? 'rtl' : 'ltr',
        ),
      );
    }

    return _normalizeAndSort(languages);
  }

  /// Parses the bundled JSON array of [WolLanguage] entries.
  static List<WolLanguage> parseBundledJson(String jsonString) {
    final decoded = jsonDecode(jsonString);
    if (decoded is! List) return const [];

    final seenSymbols = <String>{};
    final languages = <WolLanguage>[];
    for (final item in decoded) {
      if (item is! Map<String, dynamic>) continue;
      try {
        final lang = WolLanguage.fromJson(item);
        if (!_isValidPathToken(lang.rsconf) ||
            !_isValidPathToken(lang.lib) ||
            !_isValidPathToken(lang.locale) ||
            !_isValidPathToken(lang.mepsSymbol)) {
          continue;
        }
        if (seenSymbols.add(lang.mepsSymbol)) {
          languages.add(lang);
        }
      } on FormatException {
        continue;
      }
    }
    return _normalizeAndSort(languages);
  }

  Future<List<WolLanguage>> _tryFetchLiveLanguages() async {
    final uri = Uri.parse(languageIndexUrl);
    if (!BibleResourceService.isTrustedUri(uri)) {
      return const [];
    }
    try {
      final html = httpGet != null
          ? await httpGet!(uri).timeout(requestTimeout)
          : await _defaultHttpGet(uri);
      return parseLanguageIndexHtml(html);
    } catch (_) {
      return const [];
    }
  }

  Future<List<WolLanguage>> _tryLoadBundledLanguages() async {
    try {
      final raw = await _loadAsset(bundledAssetPath);
      return parseBundledJson(raw);
    } catch (_) {
      return const [];
    }
  }

  HttpClient _getOrCreateClient() {
    return _httpClient ??= HttpClient()
      ..connectionTimeout = requestTimeout
      ..idleTimeout = const Duration(seconds: 15);
  }

  Future<String> _defaultHttpGet(Uri uri) async {
    final client = _getOrCreateClient();
    var currentUri = uri;

    for (var redirects = 0; ; redirects++) {
      if (!BibleResourceService.isTrustedUri(currentUri)) {
        throw HttpException('Untrusted request URI', uri: currentUri);
      }

      final request = await client.getUrl(currentUri).timeout(requestTimeout);
      var responseConsumed = false;
      try {
        request.followRedirects = false;
        request.headers.set(HttpHeaders.userAgentHeader, 'Mozilla/5.0');
        request.headers.set(HttpHeaders.acceptHeader, 'text/html');
        final response = await request.close().timeout(requestTimeout);

        if (response.statusCode >= 300 && response.statusCode < 400) {
          final location = response.headers.value(HttpHeaders.locationHeader);
          await response.drain<void>().timeout(requestTimeout);
          responseConsumed = true;
          if (redirects >= _maxRedirects ||
              location == null ||
              location.isEmpty) {
            throw HttpException(
              'Too many or invalid redirects (${response.statusCode})',
              uri: currentUri,
            );
          }
          final nextUri = currentUri.resolve(location);
          if (!BibleResourceService.isTrustedUri(nextUri)) {
            throw HttpException('Untrusted redirect target', uri: nextUri);
          }
          currentUri = nextUri;
          continue;
        }

        if (response.statusCode != HttpStatus.ok) {
          await response.drain<void>().timeout(requestTimeout);
          responseConsumed = true;
          throw HttpException(
            'Unexpected status code ${response.statusCode}',
            uri: currentUri,
          );
        }

        final body = await _readBoundedBody(response, currentUri);
        responseConsumed = true;
        return body;
      } finally {
        if (!responseConsumed) {
          request.abort();
        }
      }
    }
  }

  Future<String> _readBoundedBody(
    HttpClientResponse response,
    Uri uri,
  ) async {
    final declaredLength = response.contentLength;
    if (declaredLength > maxResponseBytes) {
      await response.listen((_) {}).cancel();
      throw HttpException(
        'Response exceeded $maxResponseBytes byte limit',
        uri: uri,
      );
    }

    final builder = BytesBuilder(copy: false);
    final completer = Completer<Uint8List>();
    StreamSubscription<List<int>>? subscription;
    final timeoutTimer = Timer(requestTimeout, () {
      final sub = subscription;
      if (sub != null) {
        unawaited(sub.cancel());
      }
      if (!completer.isCompleted) {
        completer.completeError(
          TimeoutException('Response body read timed out', requestTimeout),
        );
      }
    });

    subscription = response.listen(
      (chunk) {
        if (builder.length + chunk.length > maxResponseBytes) {
          timeoutTimer.cancel();
          final sub = subscription;
          if (sub != null) {
            unawaited(sub.cancel());
          }
          if (!completer.isCompleted) {
            completer.completeError(
              HttpException(
                'Response exceeded $maxResponseBytes byte limit',
                uri: uri,
              ),
            );
          }
          return;
        }
        builder.add(chunk);
      },
      onError: (Object error, StackTrace stackTrace) {
        timeoutTimer.cancel();
        if (!completer.isCompleted) {
          completer.completeError(error, stackTrace);
        }
      },
      onDone: () {
        timeoutTimer.cancel();
        if (!completer.isCompleted) {
          completer.complete(builder.takeBytes());
        }
      },
      cancelOnError: true,
    );

    try {
      final bytes = await completer.future;
      return utf8.decode(bytes);
    } finally {
      timeoutTimer.cancel();
    }
  }

  static List<WolLanguage> _normalizeAndSort(List<WolLanguage> raw) {
    if (raw.isEmpty) return const [];
    final list = List<WolLanguage>.from(raw);
    if (!list.any((l) => l.mepsSymbol == WolLanguage.english.mepsSymbol)) {
      list.add(WolLanguage.english);
    }
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return List<WolLanguage>.unmodifiable(list);
  }

  static bool _isValidPathToken(String value) =>
      value.isNotEmpty &&
      value.length <= _maxTokenLength &&
      _validSegmentPattern.hasMatch(value);

  static String _unescapeHtml(String value) {
    return value.replaceAllMapped(_htmlEntityPattern, (match) {
      final token = match.group(0)!;
      switch (token) {
        case '&quot;':
          return '"';
        case '&apos;':
          return "'";
        case '&lt;':
          return '<';
        case '&gt;':
          return '>';
        case '&nbsp;':
          return ' ';
        case '&amp;':
          return '&';
      }
      if (token.startsWith('&#x') || token.startsWith('&#X')) {
        final codePoint = int.tryParse(
          token.substring(3, token.length - 1),
          radix: 16,
        );
        return _decodeCodePoint(codePoint) ?? token;
      }
      if (token.startsWith('&#')) {
        final codePoint = int.tryParse(token.substring(2, token.length - 1));
        return _decodeCodePoint(codePoint) ?? token;
      }
      return token;
    });
  }

  static String? _decodeCodePoint(int? codePoint) {
    if (codePoint == null ||
        codePoint <= 0 ||
        codePoint > 0x10FFFF ||
        (codePoint >= 0xD800 && codePoint <= 0xDFFF)) {
      return null;
    }
    return String.fromCharCode(codePoint);
  }
}
