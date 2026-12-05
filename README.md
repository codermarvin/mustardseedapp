# Mustard Seed

"Start small. Grow steadily. Stay rooted."

Mustard Seed is an offline-first Flutter Bible-reading habit app that grows a visual mustard plant into a tree as you complete daily readings. All personal reading progress, goals, bookmarks, and reflections stay on your device.

| Property | Value |
|---|---|
| Package Name | `mustard_seed` |
| Android Application ID | `com.marvinaquino.mustardseed.app` |
| iOS Bundle Identifier | `com.marvinaquino.mustardseed.app` |
| Dart SDK | `^3.12.0` |

## Features

- **Multi-Goal Reading Plans**: Track the bundled 364-day One-Year Bible Reading Schedule (66 books, 1,189 chapters, 106 historical overview red-diamond days, and 17 chronological overview blue-dot days) alongside custom goals built from selected schedule sections or chosen Bible books (1 to 10 chapters per day). Each goal has its own plant, accent color, streaks, and progress.
- **Botanical Growth and Milestones**: A custom-painted mustard plant progresses through 7 growth stages as you complete readings, with gentle wilting and immediate restoration states plus lifetime milestones.
- **Guided Onboarding**: Four-step first-launch setup covering welcome, growth overview, Bible version and language selection, and optional daily reminders, with a direct option to restore from a backup file.
- **Bible Reading, Audio, and Sign Language**: Opens official Watchtower Online Library (`wol.jw.org`) and `jw.org` links in a domain-allowlisted HTTPS WebView or your external browser. Supports 5 translations (New World Translation across multiple WOL languages, plus English-only King James Version, American Standard Version, The Bible in Living English, and The Emphasized Bible), automatic chapter audio availability checks, and a Watch action for sign-language selections. No copyrighted Bible text or audio is scraped or redistributed.
- **Bookmarks, Reflections, and Dictation**: Save bookmarks and private reflection notes on any reading assignment, with optional speech-to-text dictation.
- **Daily Reminders with Snooze**: Optional local notifications with a custom reminder time, repeat snooze intervals until completed, and one-tap dismissal for the day.
- **File-Based Backup and Restore**: Export and restore complete local data backups as JSON files using the system file picker.
- **Privacy Controls**: No accounts or cloud sync. Optional anonymous usage analytics (Firebase Analytics) can be turned off in **Settings > Privacy & About > Share Anonymous Usage Analytics**. Personal reflections, bookmarks, display names, and backup contents are never sent.

## Architecture and Tech Stack

- **Static Reading Schedule**: Read-only bundled JSON at `assets/data/bible_reading_schedule.json` (extracted from `SBR_E.pdf`) and `assets/data/wol_languages.json`. Static schedule data is never duplicated into Hive.
- **Local Storage**: On-device persistence with Hive CE (`hive_ce` and `hive_ce_flutter`), manual `TypeAdapter`s, versioned schema migrations, and box-corruption recovery (`lib/core/database/`).
- **State Management**: Riverpod (`flutter_riverpod`).
- **Navigation**: GoRouter (`go_router`) with a four-tab shell (`garden`, `read`, `plan`, `growth`) plus routes for onboarding, settings, goals, and reading details (`lib/app/router.dart`).
- **Localization**: Flutter ARB localization (`lib/l10n/app_en.arb`, configured in `l10n.yaml`).
- **Analytics and Reviews**: `firebase_analytics` (with PII sanitization and graceful no-op fallback when unconfigured) and `in_app_review`.

### Repository Layout

```text
assets/data/         Bundled reading schedule and WOL language catalog
docs/                Architecture, storage, and schedule validation docs
lib/app/             Root app widget and GoRouter configuration
lib/core/            Analytics, store config, Hive database, themes, shared widgets
lib/features/        Feature modules (bible, garden, goals, notifications, onboarding,
                     reading, reading_plan, review, settings)
lib/l10n/            ARB localization source and generated localization classes
test/                Unit tests, widget tests, and test helpers
```

### Related Documentation

- [docs/ARCHITECTURE_AND_STORAGE.md](docs/ARCHITECTURE_AND_STORAGE.md): Architecture, Hive boxes, migrations, and growth rules
- [docs/SCHEDULE_VALIDATION_REPORT.md](docs/SCHEDULE_VALIDATION_REPORT.md): Verification of the 364-day reading schedule
- [SECURITY_AUDIT.md](SECURITY_AUDIT.md): Security controls, WebView allowlisting, permissions, and privacy audit
- [DECISIONS.md](DECISIONS.md): Architectural decision log

## Getting Started

### Prerequisites

- Flutter SDK with Dart `^3.12.0`
- Android SDK (for Android builds) and/or Xcode with CocoaPods (for iOS builds)

### Install Dependencies

```bash
flutter pub get
# or
make get
```

### Environment Configuration

Create a gitignored `.env` file in the repository root if you are building iOS store links (`lib/core/config/store_config.dart`):

```env
IOS_APP_STORE_ID=
```

Set `IOS_APP_STORE_ID` to the numeric App Store Connect ID once the iOS listing exists. Android uses `applicationId` (`com.marvinaquino.mustardseed.app`) automatically.

### Firebase Configuration (Optional)

Firebase config files (`lib/firebase_options.dart`, `android/app/google-services.json`, and `ios/Runner/GoogleService-Info.plist`) are gitignored. To connect your own Firebase project for anonymous analytics, run:

```bash
flutterfire configure
```

If native Firebase configuration is absent, the app starts normally and analytics degrades to local debug logging or a no-op.

### Run the App

```bash
flutter run --dart-define-from-file=.env
```

If you did not create a `.env` file, run `flutter run` directly.

### Regenerate Localizations

After editing `lib/l10n/app_en.arb`:

```bash
flutter gen-l10n
```

## Testing and Static Analysis

Run formatting, static analysis, and the test suite:

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```

Equivalent `Makefile` targets:

```bash
make format
make lint
make test
```

## Building

### Android Debug APK

```bash
flutter build apk --debug
```

Output: `build/app/outputs/flutter-apk/app-debug.apk`

### Release Builds

```bash
make apk         # Release APK
make appbundle   # Release Android App Bundle (Google Play)
make ios         # Release iOS build
make ipa         # Release iOS IPA (App Store)
```

For iOS release builds that include `IOS_APP_STORE_ID`, pass `--dart-define-from-file=.env`:

```bash
flutter build ipa --release --dart-define-from-file=.env
```

## Backing Up and Restoring Local Data

- **Create a backup**: Open **Settings > Local Data & Backup > Create Backup** to save a JSON backup file of your reading goals, progress, streaks, milestones, bookmarks, reflections, and settings via the system save dialog.
- **Restore a backup**: Open **Settings > Local Data & Backup > Restore Backup** (or tap **Restore from backup** during onboarding) and select a saved backup file. Mustard Seed validates the file (non-empty, 10 MB maximum, valid Mustard Seed backup format) and asks for confirmation before replacing local data on the device.
