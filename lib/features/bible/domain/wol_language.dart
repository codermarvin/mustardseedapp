/// A Watchtower Online Library (wol.jw.org) language configuration.
class WolLanguage {
  const WolLanguage({
    required this.mepsSymbol,
    required this.locale,
    required this.rsconf,
    required this.lib,
    required this.name,
    required this.vernacularName,
    this.direction = 'ltr',
  });

  /// Default Bible language: English (`https://wol.jw.org/en/wol/bibles/r1/lp-e`).
  static const WolLanguage english = WolLanguage(
    mepsSymbol: 'E',
    locale: 'en',
    rsconf: 'r1',
    lib: 'lp-e',
    name: 'English',
    vernacularName: 'English',
    direction: 'ltr',
  );

  /// JW MEPS language symbol (`wtlocale`), e.g. `E`, `TG`, `S`, `J`.
  final String mepsSymbol;

  /// WOL URL locale segment, e.g. `en`, `tl`, `es`, `ja`.
  final String locale;

  /// WOL region/config segment, e.g. `r1`, `r27`, `r4`, `r7`.
  final String rsconf;

  /// WOL library segment, e.g. `lp-e`, `lp-tg`, `lp-s`, `lp-j`.
  final String lib;

  /// English display name from WOL, e.g. `Spanish`, `Japanese`.
  final String name;

  /// Native/vernacular name from WOL, e.g. `español`, `日本語`.
  final String vernacularName;

  /// Script text direction (`ltr` or `rtl`).
  final String direction;

  bool get isEnglish =>
      mepsSymbol.toUpperCase() == english.mepsSymbol &&
      locale.toLowerCase() == english.locale &&
      rsconf.toLowerCase() == english.rsconf &&
      lib.toLowerCase() == english.lib;

  /// Whether this language is a sign language (video-based Bible on jw.org).
  bool get isSignLanguage {
    final lowerName = name.toLowerCase();
    final lowerLocale = locale.toLowerCase();
    return lowerName.contains('sign language') ||
        lowerLocale.startsWith('sgn-');
  }

  /// Human-readable label combining English and native names when they differ.
  String get displayLabel {
    final trimmedVernacular = vernacularName.trim();
    if (trimmedVernacular.isEmpty ||
        trimmedVernacular.toLowerCase() == name.trim().toLowerCase()) {
      return name;
    }
    return '$name ($trimmedVernacular)';
  }

  /// Whether this language matches a user search [query].
  bool matchesQuery(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return true;
    return name.toLowerCase().contains(normalized) ||
        vernacularName.toLowerCase().contains(normalized) ||
        locale.toLowerCase().contains(normalized) ||
        mepsSymbol.toLowerCase().contains(normalized);
  }

  Map<String, dynamic> toJson() => {
    'mepsSymbol': mepsSymbol,
    'locale': locale,
    'rsconf': rsconf,
    'lib': lib,
    'name': name,
    'vernacularName': vernacularName,
    'direction': direction,
  };

  factory WolLanguage.fromJson(Map<String, dynamic> json) {
    final mepsSymbol = (json['mepsSymbol'] as String? ?? '').trim();
    final locale = (json['locale'] as String? ?? '').trim();
    final rsconf = (json['rsconf'] as String? ?? '').trim();
    final lib = (json['lib'] as String? ?? '').trim();
    final name = (json['name'] as String? ?? '').trim();
    final vernacularName = (json['vernacularName'] as String? ?? name).trim();
    final direction = (json['direction'] as String? ?? 'ltr').trim();

    if (mepsSymbol.isEmpty ||
        locale.isEmpty ||
        rsconf.isEmpty ||
        lib.isEmpty ||
        name.isEmpty) {
      throw const FormatException('Invalid WolLanguage JSON entry.');
    }

    return WolLanguage(
      mepsSymbol: mepsSymbol,
      locale: locale,
      rsconf: rsconf,
      lib: lib,
      name: name,
      vernacularName: vernacularName.isEmpty ? name : vernacularName,
      direction: direction == 'rtl' ? 'rtl' : 'ltr',
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WolLanguage &&
        other.mepsSymbol == mepsSymbol &&
        other.locale == locale &&
        other.rsconf == rsconf &&
        other.lib == lib &&
        other.name == name &&
        other.vernacularName == vernacularName &&
        other.direction == direction;
  }

  @override
  int get hashCode => Object.hash(
    mepsSymbol,
    locale,
    rsconf,
    lib,
    name,
    vernacularName,
    direction,
  );
}
