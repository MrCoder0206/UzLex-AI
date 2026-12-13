# Testing and verification

Commands below were run during the 2026-12-13 GitHub preparation session. They describe local checks, not hosted CI.

## Backend

Run from the repository root:

```bash
cd backend
./.venv/bin/python -m pytest -q
```

Result: **49 passed, 1 skipped**. Coverage includes API health/readiness and validation, article search/detail, corpus parsing/loading, BM25 and hybrid retrieval, Gemini/RAG behavior, and vector-store logic. One upstream ChromaDB/Python deprecation warning was reported.

## Flutter

Run from `mobile/`:

```bash
flutter pub get --offline
python3 tool/patch_l10n_delegates.py
flutter analyze
flutter test
flutter build apk --debug
```

Results: offline dependency resolution succeeded, the generated localization delegate patch applied, analyzer reported **no issues**, **23 Flutter tests passed**, and a debug APK built. Flutter warned that the current Gradle/Android Gradle Plugin versions will need attention in a future Flutter release and that Kotlin Gradle Plugin migration will eventually be required. Dependency versions were not upgraded for this presentation task.

The debug APK was installed on a connected Redmi Note 12 and UzLex AI launched. The custom launcher icon was visible in the Android launcher. Device screenshots of the app screens are in `docs/screenshots/`.

## Docker

`docker compose config --quiet` passed. A container image build completed in the preceding production-readiness session, before the final HTTPS-origin validation refinement in `backend/app/core/config.py`; the image was not rebuilt after that small configuration change. This is a local check, not a hosted deployment.

## Limits of these checks

- Gemini credentials were not configured for the test run, so live Gemini chat and a production-ready response screenshot were not re-verified during this session. Unit and integration tests use mocks for upstream generation where appropriate.
- The project has no cloud deployment target configured; no cloud deployment was attempted.
