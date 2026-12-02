# Architecture, Storage, and Growth Rules — Mustard Seed

## 1. Clean Feature-First Architecture

- **`lib/app/`**: Application shell (`app.dart`) and `GoRouter` configuration (`router.dart`).
- **`lib/core/database/`**: Centralized Hive initialization (`hive_initializer.dart`), box constants (`database_boxes.dart`), typed models (`hive_models.dart`), manual `TypeAdapter`s (`hive_adapters.dart`), schema migrations (`migrations.dart`), and repository (`hive_user_data_repository.dart`).
- **`lib/core/theme/`**: Calm botanical Material 3 light & dark themes (`app_theme.dart`).
- **`lib/features/`**:
  - `onboarding/`: First-launch welcome, plan overview, optional reminder setup.
  - `garden/`: Pure `MustardSeedGrowthEngine`, animated `MustardPlantCanvas` (`CustomPainter`), Home Garden screen, Growth Timeline & Milestones screen.
  - `reading_plan/`: Read-only bundled JSON repository (`JsonReadingPlanRepository`), immutable domain entities, Riverpod providers/controller, and filterable Reading Plan screen.
  - `reading/`: Reading Detail screen with chapter navigation, bookmarks, reflections, text-size control, and completion tracking.
  - `bible/`: `BibleResourceService` (trusted HTTPS URL builder & validator) and `TrustedBibleWebViewScreen`.
  - `notifications/`: Optional gentle local reminder scheduling (`ReminderService`).
  - `settings/`: Theme, reminder, reading mode, JSON backup export, safe plan reset, privacy & about info.

## 2. Strict Data Separation

- **Static Schedule = Bundled JSON (`assets/data/bible_reading_schedule.json`)**:
  - Read-only, offline-first, loaded through `rootBundle` by `JsonReadingPlanRepository`.
  - Never duplicated into Hive or modified at runtime.
- **User Data = Hive (`hive_ce` + `hive_ce_flutter`)**:
  - Records only user-specific state referencing static assignments by `assignmentId` (e.g. `sbr_one_year_day_001`).

## 3. Hive Boxes & TypeAdapters

| Box Name | Stored Model | TypeAdapter ID | Purpose |
|---|---|---|---|
| `schema_meta` | `dynamic` (int/String) | Built-in | Schema version & last migration timestamp |
| `user_profile` | `UserProfile` | `1` | Onboarding flag, selected plan ID |
| `user_settings` | `UserSettings` | `2` | Theme, font size, reminders, reader mode, resume ID |
| `reading_progress` | `ReadingProgress` | `3` | Completed assignment records keyed by `assignmentId` |
| *(embedded/events)* | `ReadingSession` | `4` | Session event model adapter |
| `reading_history` | `ReadingHistory` | `5` | Daily aggregated sessions & chapter counts keyed by `YYYY-MM-DD` |
| `growth_state` | `UserGrowthState` | `6` | Stage, condition, current/longest streak, lifetime totals |
| `achievements` | `GrowthMilestone` | `7` | Unlocked lifetime milestones |
| `streak_history` | `StreakRecord` | `8` | Historical streak spans |
| `bookmarks` | `Bookmark` | `9` | Bookmarked reading assignments |
| `reflections` | `Reflection` | `10` | Private reflection notes per assignment |

All `TypeAdapter`s serialize fields as `Map<int, dynamic>` with stable integer field keys, allowing backward-compatible field additions without breaking existing user boxes.

## 4. Database Migration Strategy

`HiveMigrationRunner` (`lib/core/database/migrations.dart`) runs during `HiveInitializer.init()` before feature boxes are opened:
- Reads `schema_version` from `schema_meta`.
- Applies ordered, idempotent upgrade steps up to `currentSchemaVersion` (currently `1`).
- Never downgrades or wipes user data if a newer schema version is encountered.

## 5. Growth & Streak Rules

- **Growth Stages (by lifetime completed sessions)**:
  1. Mustard Seed (`0+`)
  2. Germinating Seed (`3+`)
  3. Sprout (`7+`)
  4. Young Plant (`30+`)
  5. Growing Plant (`60+`)
  6. Flourishing Plant (`90+`)
  7. Mature Tree (`180+`)
- **Milestones**: Configurable in `MustardSeedGrowthEngine.defaultMilestones` (Days 1, 3, 7, 14, 30, 60, 90, 180, 364).
- **Wilting & Restoration**:
  - `0` missed days (read today or yesterday): `healthy` (Nourished)
  - `1` missed day: `thirsty` (Slightly Thirsty)
  - `2–3` missed days: `drooping` (Drooping Leaves)
  - `4+` missed days: `dormant` (Resting)
  - Completing any reading immediately restores condition to `healthy`. Lifetime sessions, chapters, longest streak, and milestones are never erased.
- **Timezone & Duplicate Protection**:
  - Calendar date keys (`YYYY-MM-DD`) are derived from local time and compared via UTC midnight to prevent DST drift.
  - Duplicate completion of an already-completed assignment is rejected by `HiveUserDataRepository.markAssignmentCompleted`.

## 6. Bible Integration & Known Limitations

- **Primary Resource**: `https://wol.jw.org/en/wol/bibles/r1/lp-e` (text) and `https://www.jw.org/en/library/bible/study-bible/books/` (audio).
- **Copyright & Licensing**: Mustard Seed does not scrape, bundle, or redistribute copyrighted Bible text or audio files.
- **Limitation**: Native offline Bible text and native background audio playback are intentionally omitted because no redistribution license for the NWT text/audio is bundled. Users read via the domain-restricted embedded WebView or external browser, and listen via the official `jw.org` audio Bible page. All schedule tracking, growth, bookmarks, and reflections work 100% offline.

## 7. Open-Source Dependencies & Licenses

All dependencies are free and open-source (zero paid services):
- `flutter` / `dart` (BSD-3-Clause)
- `flutter_riverpod` (MIT)
- `go_router` (BSD-3-Clause)
- `hive_ce` / `hive_ce_flutter` (Apache-2.0)
- `path_provider` (BSD-3-Clause)
- `url_launcher` (BSD-3-Clause)
- `webview_flutter` (BSD-3-Clause)
- `flutter_local_notifications` (BSD-3-Clause)
- `timezone` (BSD-2-Clause)
- `intl` (BSD-3-Clause)
