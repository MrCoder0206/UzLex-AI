# Phase 4 — Offline Constitution Reader

## Delivered

- Reused the existing Flutter project, four-tab app shell, Riverpod, GoRouter and Material 3 styling.
- Added a versioned SQLite schema for sections, chapters, articles, preamble, dataset metadata and bookmarks. Foreign keys are enabled; the migration handles Phase 1's empty version-1 placeholder, and downgrade attempts fail without deleting user data.
- Imported the existing Phase 3 JSON asset transactionally, validated its hierarchy and expected counts, skipped repeat imports when its source checksum matches, and retained bookmarks for article IDs that remain present.
- Added section/chapter navigation, exact article text, adjustable reading size, previous/next article navigation, local number/text search and persistent article bookmarks.
- Added Uzbek, Russian and English strings for reader states and actions. Kept the JSON as one app asset; no copied corpus or generated legal/AI text was added.
- Added FFI-backed repository tests and updated the Constitution screen widget test. Updated architecture and development documentation.

## Dataset and persistence verification

The imported Phase 3 dataset reports 6 sections, 27 chapters and 155 articles. Tests verified these stored counts, direct articles 154 and 155 in section VI, exact-number search, idempotent initialization, duplicate-save handling, bookmark persistence after closing and reopening SQLite, and safe migration from a version-1 database.

## Commands

Executed from `mobile/` in the requested order:

```text
flutter pub get                 passed
dart format lib test            passed
flutter analyze                 passed — No issues found
flutter test                    passed — All tests passed (9 tests)
flutter build apk --debug       passed — ✓ Built
```

Debug APK: `mobile/build/app/outputs/flutter-apk/app-debug.apk` (234,429,996 bytes; approximately 224 MiB).

## Remaining limitations

- Reader content is the existing Uzbek Phase 3 dataset. Russian and English content translations are not present in that dataset; those locales translate the app interface only.
- AI answers, RAG, backend retrieval, authentication, saved AI responses and conversation history are not part of this reader implementation.
- Flutter reported future compatibility warnings for the current Gradle 9.3.1 and Android Gradle Plugin 9.1.1 versions, and recommended migrating the Kotlin Gradle Plugin to built-in Kotlin. They did not prevent the debug build; this cleanup was left outside the reader scope.

## Scope integrity

`lex.txt`, `UzLexAI_TZ.md`, the Phase 3 JSON dataset, its validation report and backend files were not modified. Their SHA-256 values match the pre-implementation audit. No credentials or secrets were introduced.
