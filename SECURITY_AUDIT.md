# Security Audit Report — Mustard Seed

Date: 2026-12-03
Application ID: `com.marvinaquino.mustardseed.app`
Audit Scope: Source code, Android/iOS configuration, WebView security, external URL handling, Hive local persistence, and third-party dependencies.

## Summary of Findings

| Severity | Count | Status |
|---|---|---|
| Critical | 0 | Clean |
| High | 0 | Clean |
| Medium | 0 | Clean |
| Low / Informational | 2 | Documented below |

## Verified Security Controls

1. **Zero Hardcoded Secrets or Credentials**: Verified across `lib/`, `android/`, `ios/`, and `assets/`. The application requires no API keys, no remote backend, and no cloud authentication.
2. **Strict HTTPS and Domain Allowlist (`BibleResourceService`)**:
   - External URL launches and embedded WebView navigation are strictly validated by `BibleResourceService.isTrustedUri(Uri)`.
   - Only `https://` URLs belonging to `wol.jw.org`, `www.jw.org`, or `jw.org` are permitted.
   - HTTP, `javascript:`, `file:`, and untrusted external hosts are blocked and covered by unit tests (`test/unit/bible_resource_service_test.dart`).
3. **Android Network Security**:
   - `android:usesCleartextTraffic="false"` is explicitly set in `android/app/src/main/AndroidManifest.xml`.
4. **Minimal Device Permissions**:
   - Android declares only `POST_NOTIFICATIONS` and `RECEIVE_BOOT_COMPLETED` for optional user-enabled daily reminders. No location, camera, microphone, contacts, or storage permissions are requested.
   - iOS notification permission is requested only when the user opts in (`requestAlertPermission: false` at initialization).
5. **WebView Hardening (`TrustedBibleWebViewScreen`)**:
   - `NavigationDelegate.onNavigationRequest` enforces `BibleResourceService.isTrustedUri(uri)` on every navigation request and returns `NavigationDecision.prevent` for any non-allowlisted origin.
   - Note: `JavaScriptMode.unrestricted` is enabled only for the allowlisted `wol.jw.org` / `jw.org` hosts because Watchtower Online Library requires JavaScript to render chapter navigation; untrusted origins are never loaded.
6. **Local Privacy & Data Handling**:
   - All personal reading progress, bookmarks, and reflections remain strictly on-device in Hive boxes.
   - Local storage is currently unencrypted standard Hive storage (relying on OS app-sandbox file protection on Android/iOS). We do not claim application-layer Hive encryption.
   - JSON data export contains only user-owned reading progress and notes; no credentials or device identifiers are included.

## Low / Informational Notes

1. **Unencrypted Hive Boxes**: User reflections and reading history rely on Android/iOS application sandbox isolation rather than custom `HiveAesCipher`. If stronger at-rest protection is desired in a future release, generate a random 256-bit key stored in OS Keychain/Keystore via `flutter_secure_storage` (never hardcoded).
2. **WebView JavaScript**: Required by `wol.jw.org` for rendering; mitigated by strict HTTPS host allowlisting in `NavigationDelegate`. Users who prefer zero embedded WebView can disable "Open Bible inside app" in Settings to launch external browsers exclusively.
