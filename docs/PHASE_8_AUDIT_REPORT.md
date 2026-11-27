# UzLex AI — Phase 8 Technical Audit Report

**Date:** 2026-11-27  
**Scope:** Complete pre-release audit of Flutter mobile app (`mobile/`), FastAPI backend (`backend/`), Hybrid RAG pipeline, persistence, security, and deployment readiness.

---

## 1. Verification Update (2026-11-27)

- Backend discovery: **29 tests collected**.
- Full backend suite, run outside the restricted execution sandbox: **29 passed, 0 failed, 0 skipped in 4.51s**.
- Isolated FastAPI health endpoint: **1 passed in 2.40s**; lifespan startup measured at **246.5ms**.
- Running `TestClient` inside the restricted sandbox blocks at `TestClient.__enter__`, including for a minimal FastAPI app with no lifespan. The portal thread is idle while the calling thread waits. This is an execution sandbox thread/portal IPC limitation, not slow application startup.
- ChromaDB reused the existing 155 embeddings during startup; measured index sync was 14.1ms and made **0 embedding API calls**.
- These results supersede older baseline claims in this report. Flutter status is not part of this backend investigation and is not reasserted here.

---

## 2. Existing & Completed Functionality

- **Offline Constitution Reader**: 6 sections, 27 chapters, 155 articles loaded into local SQLite (`uzlex_constitution.db`, schema v2) with section/chapter/article navigation, search, and article bookmarking (`bookmarks` table).
- **AI Assistant UI & API Integration**: Riverpod `ChatMessagesController` + Dio `ApiClient` calling `POST /api/v1/chat`, loading indicator, localized error handling + retry, clickable source cards opening `/article/{number}`.
- **Hybrid RAG 2.0 Backend**: Exact article lookup (`1..155` + nonexistent guard), BM25 (`BM25Okapi`), Gemini Embeddings (`gemini-embedding-001`, 768 dims, L2-normalized), persistent ChromaDB (`data/chroma`, content-hash sync), Reciprocal Rank Fusion (`k=60`), and Gemini LLM generation (`gemini-3.5-flash-lite`) with refusal & source attribution safeguards.
- **Localization**: Uzbek (`uz`), Russian (`ru`), English (`en`) ARB files and generated localizations.

---

## 3. Discovered Issues & Required Fixes

| ID | Area | Issue Description | Priority |
|---|---|---|---|
| **AUD-01** | Mobile / Saved | `SavedScreen` tabs **AI javoblari** and **Suhbatlar** are hardcoded `EmptyState` placeholders; no SQLite tables (`saved_answers`, `conversations`, `messages`) exist in `LocalDatabase`. | **Critical** |
| **AUD-02** | Mobile / Assistant | `ChatMessageBubble` lacks a "Save AI answer" action; `ChatMessagesController` stores messages only in memory and loses history on app restart; no "New conversation" or conversation switching. | **Critical** |
| **AUD-03** | Backend / Security | `/docs` and `/redoc` remain enabled regardless of `APP_ENV=production`; no API rate limiting middleware; no structured request duration/status logging middleware. | **High** |
| **AUD-04** | Backend / Health | `GET /api/v1/health` does not report readiness of corpus, Gemini service, or ChromaDB vector store. | **High** |
| **AUD-05** | Deployment | Missing production `Dockerfile`, `.dockerignore`, `docker-compose.yml`, and persistent volume configuration for `data/chroma`. | **High** |
| **AUD-06** | Android Release | `build.gradle` has no `key.properties`-based release signing configuration; `AndroidManifest.xml` uses `@android:drawable/sym_def_app_icon` and lacks explicit release cleartext hardening. | **High** |
| **AUD-07** | Mobile / Settings | `AppSettingsController` does not persist theme/locale via `shared_preferences` despite `shared_preferences` being in `pubspec.yaml`; Settings displays `temporaryState` notice. | **Medium** |
| **AUD-08** | Mobile / Analyze | `flutter analyze` reports 2 deprecation info notices in `lib/l10n/app_localizations.dart`. | **Low** |
| **AUD-09** | Documentation | Missing `docs/SETUP.md`, `docs/DEPLOYMENT.md`, `docs/ENVIRONMENT.md`, `docs/ARCHITECTURE.md`, `docs/TESTING.md`, and `docs/PHASE_8_FINAL_REPORT.md`. | **Medium** |

---

## 4. Security & Privacy Review

- **Gemini API key**: Stored only in `backend/.env` (never in Flutter or Git-tracked files).
- **Cleartext HTTP**: Android 9+ blocks cleartext by default; debug builds can use LAN HTTP via `--dart-define=API_BASE_URL=...`, while release builds must target `https://...` with `usesCleartextTraffic="false"`.
- **Error leakage**: Backend `ApplicationError` handler masks stack traces; FastAPI unhandled 500 errors and rate limiting need explicit protection.
- **Public API**: Unauthenticated by TZ design; requires per-IP rate limiting and request size limits to prevent Gemini quota abuse.

---

## 5. Previously Recorded Action Plan

1. **Mobile Persistence (AUD-01, AUD-02, AUD-07)**: Upgrade `LocalDatabase` to schema v3 (`saved_answers`, `conversations`, `messages`), add `SavedAnswersRepository` & `ConversationRepository`, wire `ChatMessagesController` + `ChatMessageBubble` + `SavedScreen` + `AppSettingsController` persistence + l10n.
2. **Backend Hardening (AUD-03, AUD-04)**: Disable `/docs`/`/redoc` in production, add request logging & in-memory sliding-window rate limiter, extend `/api/v1/health` with component readiness while preserving backward compatibility.
3. **Deployment & Release (AUD-05, AUD-06)**: Add `backend/Dockerfile`, `backend/.dockerignore`, `docker-compose.yml`, Android release signing config (`key.properties` pattern), release manifest hardening, and build release APK.
4. **QA & Docs (AUD-08, AUD-09)**: Run full backend + Flutter + E2E + device checks and write all Phase 8 documentation.

## 6. Lifespan Investigation Result

Measured on the current checkout using `pytest -vv -s -o log_cli=true --log-cli-level=INFO tests/test_api_endpoints.py::test_health_endpoint` outside the restricted sandbox:

| Startup stage | Duration |
|---|---:|
| Settings load | 0.0 ms |
| Constitution load (155 articles) | 2.6 ms |
| BM25 initialization | 20.3 ms |
| Gemini client initialization | 66.6 ms |
| Embedding client initialization | 19.4 ms |
| ChromaDB initialization | 122.4 ms |
| Chroma index sync (reuse existing vectors) | 14.1 ms |
| Total application startup | 246.5 ms |

**Root cause:** the apparent TestClient hang occurs only in the restricted sandbox. A no-lifespan minimal FastAPI app reproduces the wait at TestClient portal startup. Outside the sandbox the real app starts normally, performs no embedding regeneration, and all 29 backend tests pass. No production behavior or test coverage was weakened. Lifespan stage timing logs were retained for operational diagnostics.

**Resolution:** execute TestClient-backed backend tests in an environment where AnyIO's blocking portal can communicate with its caller. The sandbox restriction itself cannot be corrected from application code; no application workaround was added.

## 7. Flutter and Android Verification Update (2026-11-27)

- The Flutter SDK copy at `/tmp/uzlex-flutter` works when `HOME` points to a writable temporary directory. Original SDK was left untouched.
- Pub DNS is unavailable in this environment. Offline `flutter pub get` succeeded using the existing `/home/shahboz/.pub-cache`; no dependency versions were changed.
- Dart format check passed for all 53 Dart files. Flutter analyze exited successfully with two informational generated-localization deprecation notices and no errors. Flutter tests passed **23/23**.
- Android SDK was present at `/home/shahboz/Android/Sdk` but not initially exposed via environment variables. With `ANDROID_HOME` / `ANDROID_SDK_ROOT`, Flutter recognized SDK platforms 35/36/37 and Build Tools 36.0.0; licenses are accepted. ADB discovery cannot start its daemon inside the sandbox due to socket permission restrictions.
- Android release config requires `API_BASE_URL` in release mode, sets `usesCleartextTraffic=false`, and uses optional ignored `key.properties`. No production URL or signing key is configured. No verified new APK build result exists; the pre-existing debug APK was not treated as a build result for this verification.
- Network failures to Pub, Google storage and Maven remain external environment blockers for clean dependency/Gradle downloads.

## 8. Finalization recheck (2026-11-27)

The earlier checklist is historical; the current verification supersedes its claims. Backend pytest passes **29/29**. A local HTTP smoke run returned 200 for health, article search, article detail, and one real Gemini-backed chat, and 422 for an invalid empty-message request. Startup loaded all 155 corpus articles and reused all 155 persisted Chroma embeddings without embedding API calls. Production OpenAPI docs are disabled, request logging and the configured chat rate limiter are now registered, and rate limiting no longer trusts raw client-supplied `X-Forwarded-For` values. Docker Compose YAML validation succeeds. The backend image recipe now includes the protected Constitution dataset at the absolute path the container loader resolves.

Flutter offline dependency resolution, formatting and 23 tests pass. The analyzer currently exits nonzero due only to two info-level deprecations in generated localization code. A debug APK was built during finalization; see `PHASE_8_FINAL_REPORT.md` for its exact path and size. No production URL or release signing material is configured, so no release APK was made. Docker image/Compose runtime results are recorded in the final report.
