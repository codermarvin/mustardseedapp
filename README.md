# Mustard Seed

**"Start small. Grow steadily. Stay rooted."**

A calm, offline-first, zero-cost Flutter Bible-reading habit application that grows a visual mustard seed into a flourishing tree as you complete daily readings.

- **Package Name**: `mustard_seed`
- **Android Application ID**: `com.marvinaquino.mustardseed.app`
- **iOS Bundle Identifier**: `com.marvinaquino.mustardseed.app`

## Architecture Overview

- **Static Bible Reading Schedule**: Bundled offline JSON at `assets/data/bible_reading_schedule.json` extracted from `SBR_E.pdf` (364 daily assignments, 66 books, 1,189 chapters, 106 historical overview red-diamond days, 17 chronological overview blue-dot days). Read-only source of truth; never duplicated into Hive.
- **Local User Data**: Persisted strictly on-device using **Hive CE** (`hive_ce` + `hive_ce_flutter`) with versioned migrations and typed `TypeAdapter`s.
- **State Management**: Riverpod (`flutter_riverpod`).
- **Navigation**: GoRouter (`go_router`).
- **Bible Reading & Listening**: Opens official Watchtower Online Library (`https://wol.jw.org/en/wol/bibles/r1/lp-e`) and `jw.org` audio Bible links through a domain-allowlisted HTTPS WebView or external browser. No copyrighted Bible text or audio is scraped or redistributed.

See [docs/ARCHITECTURE_AND_STORAGE.md](docs/ARCHITECTURE_AND_STORAGE.md), [docs/SCHEDULE_VALIDATION_REPORT.md](docs/SCHEDULE_VALIDATION_REPORT.md), and [SECURITY_AUDIT.md](SECURITY_AUDIT.md) for full details.

## Getting Started

### Prerequisites
- Flutter SDK (tested with Flutter 3.44.0 / Dart 3.12.0)
- Android SDK (for Android builds) and/or Xcode (for iOS builds)

### Install Dependencies
```bash
flutter pub get
```

### Environment Configuration
Copy `.env.example` to `.env` and set `IOS_APP_STORE_ID` once the iOS App Store listing is created (`.env` is gitignored):
```bash
cp .env.example .env
```

### Run the Application
```bash
flutter run --dart-define-from-file=.env
```

### Run Automated Tests & Static Analysis
```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```

### Build Android Debug APK
```bash
flutter build apk --debug
```
Output: `build/app/outputs/flutter-apk/app-debug.apk`

## Backing Up Local Data

Open **Settings > Export Local Data (JSON)** inside the app to inspect and copy a complete JSON backup of your reading progress, streaks, growth state, unlocked milestones, bookmarks, and reflections.
