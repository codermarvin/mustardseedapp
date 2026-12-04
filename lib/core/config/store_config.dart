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
}
