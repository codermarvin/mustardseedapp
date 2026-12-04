import 'dart:convert';
import 'dart:io';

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
  static final RegExp _validSegmentPattern = RegExp(r'^[A-Za-z0-9._-]+$');

  final Future<String> Function(Uri uri)? httpGet;
  final Future<String> Function(String key) _loadAsset;
  final Duration requestTimeout;

  List<WolLanguage>? _cachedLanguages;

  /// Loads languages from JW WOL (live when available, otherwise bundled snapshot).
  Future<List<WolLanguage>> loadLanguages({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedLanguages != null) {
      return _cachedLanguages!;
    }

    final live = await _tryFetchLiveLanguages();
    if (live.isNotEmpty) {
      _cachedLanguages = live;
      return live;
    }

    final bundled = await _tryLoadBundledLanguages();
    if (bundled.isNotEmpty) {
      _cachedLanguages = bundled;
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
          ? await httpGet!(uri)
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

  Future<String> _defaultHttpGet(Uri uri) async {
    final client = HttpClient()..connectionTimeout = requestTimeout;
    try {
      final request = await client.getUrl(uri).timeout(requestTimeout);
      request.headers.set(HttpHeaders.userAgentHeader, 'Mozilla/5.0');
      request.headers.set(HttpHeaders.acceptHeader, 'text/html');
      final response = await request.close().timeout(requestTimeout);
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw HttpException(
          'Unexpected status code ${response.statusCode}',
          uri: uri,
        );
      }
      return await response
          .transform(utf8.decoder)
          .join()
          .timeout(requestTimeout);
    } finally {
      client.close(force: true);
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
      value.isNotEmpty && _validSegmentPattern.hasMatch(value);

  static String _unescapeHtml(String value) {
    return value
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ');
  }
}
