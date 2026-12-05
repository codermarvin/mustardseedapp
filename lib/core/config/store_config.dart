/// Build-time store configuration sourced from `.env` via
/// `--dart-define-from-file=.env`.
abstract final class StoreConfig {
  /// Numeric App Store Connect ID for iOS store listing links.
  ///
  /// Set `IOS_APP_STORE_ID=<numeric_id>` in `.env` and run or build with
  /// `--dart-define-from-file=.env`. Android uses `applicationId`
  /// (`com.marvinaquino.mustardseed.app`) automatically.
  static const String iosAppStoreId = String.fromEnvironment(
    'IOS_APP_STORE_ID',
    defaultValue: '',
  );

  static final RegExp _numericAppStoreIdPattern = RegExp(r'^\d+$');

  /// Returns a trimmed numeric App Store ID if [rawId] matches `^\d+$`, or `null`.
  static String? validateIosAppStoreId(String? rawId) {
    final trimmed = rawId?.trim();
    if (trimmed == null || !_numericAppStoreIdPattern.hasMatch(trimmed)) {
      return null;
    }
    return trimmed;
  }

  /// Trimmed [iosAppStoreId] when numeric and non-empty; otherwise `null`.
  static String? get validatedIosAppStoreId =>
      validateIosAppStoreId(iosAppStoreId);

  /// Whether [iosAppStoreId] is a valid non-empty numeric App Store ID.
  static bool get hasValidIosAppStoreId => validatedIosAppStoreId != null;
}
