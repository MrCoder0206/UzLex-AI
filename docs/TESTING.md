# Test and QA results

## Backend

Run from `backend/`:

```bash
./.venv/bin/python -m pytest -q
```

Latest Phase 8 run: **29 passed, 0 failed**, with one upstream ChromaDB/Python deprecation warning. Tests cover FastAPI health, chat request validation and error responses, article detail and search, Constitution loading, retrieval, hybrid RAG and vector-store behavior. A live local API smoke check also returned HTTP 200 for `/api/v1/health`, `/api/v1/articles/search?q=ta%27lim`, `/api/v1/articles/25`, and a Gemini-backed `/api/v1/chat`; an empty chat message returned HTTP 422. On startup, the service loaded all 155 articles, reused all 155 Chroma vectors, and made zero embedding API calls. Gemini generation returned HTTP 200.

## Flutter

Run from `mobile/`:

```bash
flutter pub get --offline
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```

Latest Phase 8 run with Flutter 3.50.1 / Dart 3.14.0: offline dependency resolution succeeded; format checked 53 files with no changes; **23 Flutter tests passed**. `flutter analyze` reports two info-level deprecation notices in generated `lib/l10n/app_localizations.dart` and exits nonzero under this SDK; it reports no errors or warnings. The notices concern Flutter's generated localization delegates.

## Android

A debug APK was built with the Android SDK and JDK available in this environment. Its path and size are recorded in `PHASE_8_FINAL_REPORT.md`. The user separately confirmed that primary app functions worked on their Android phone; this is user-reported device QA, not a device run performed by this audit. Release APK creation was withheld because this checkout has no production HTTPS API domain and no release keystore/signing properties.

## Docker

`docker compose config --quiet` validates the Compose file. Docker daemon and registry access are required to build and run the image. The backend image must include `data/constitution/constitution.json` at `/data/constitution/constitution.json`; ChromaDB must be mounted at `/data/chroma` using the `uzlex_chroma` named volume. See the final report for the actual build and container results.
