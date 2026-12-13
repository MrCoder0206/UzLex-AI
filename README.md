<p align="center">
  <img src="mobile/assets/icons/uzlex_ai_launcher.png" width="112" alt="UzLex AI app icon" />
</p>

<h1 align="center">UzLex AI</h1>

<p align="center">
  An Android app for exploring the Constitution of the Republic of Uzbekistan
  offline and asking grounded questions with AI.
</p>

<p align="center">
  <a href="https://flutter.dev"><img alt="Flutter" src="https://img.shields.io/badge/Flutter-Android-02569B?logo=flutter&logoColor=white"></a>
  <a href="https://fastapi.tiangolo.com"><img alt="FastAPI" src="https://img.shields.io/badge/API-FastAPI-009688?logo=fastapi&logoColor=white"></a>
  <a href="https://www.python.org"><img alt="Python" src="https://img.shields.io/badge/Python-3.11%2B-3776AB?logo=python&logoColor=white"></a>
  <a href="https://ai.google.dev/gemini-api"><img alt="Google Gemini" src="https://img.shields.io/badge/AI-Gemini-8E75B2?logo=googlegemini&logoColor=white"></a>
</p>

## Overview

UzLex AI brings the Uzbek-language Constitution reader and an AI assistant into one Android application. The reader stores the Constitution on the device, so browsing, searching, and bookmarking articles work offline. For questions, the app connects to a FastAPI service that retrieves relevant constitutional articles and asks Gemini to answer with references to those sources.

The mobile interface is available in Uzbek, Russian, and English. The Constitution source data in this project is Uzbek.

## Screenshots

Captured from the running app on a Redmi Note 12. Screens show the current application build.

<p align="center">
  <img src="docs/screenshots/home.png" width="230" alt="UzLex AI assistant home screen" />
  &nbsp;&nbsp;
  <img src="docs/screenshots/constitution.png" width="230" alt="Offline Constitution sections in the reader" />
  &nbsp;&nbsp;
  <img src="docs/screenshots/article-detail.png" width="230" alt="Constitution article 44 detail screen" />
</p>

## AI-Powered Legal Question Answering

UzLex AI uses hybrid RAG retrieval to find relevant constitutional articles with exact article lookup, BM25 keyword search, and dense vector search. Gemini generates answers grounded in the retrieved text, and the app displays the constitutional source alongside each answer.

Three real responses captured from the Android app on a Redmi Note 12. Each answer shows its retrieved constitutional source.

<p align="center">
  <img src="docs/screenshots/ai-chat-answer.png" width="230" alt="UzLex AI answer about the right to life, sourced to Article 25" />
  &nbsp;&nbsp;
  <img src="docs/screenshots/ai-chat-answer-26.png" width="230" alt="UzLex AI answer about dignity and personal inviolability, sourced to Article 26" />
  &nbsp;&nbsp;
  <img src="docs/screenshots/ai-chat-answer-28.png" width="230" alt="UzLex AI answer about the presumption of innocence, sourced to Article 28" />
</p>

## Features

- Read the Constitution offline by section, chapter, and article.
- Search constitutional articles locally and bookmark articles on device.
- Ask Constitution questions through the Gemini-backed assistant.
- Retrieve context with exact article lookup, BM25 keyword search, and dense vector search combined by Reciprocal Rank Fusion.
- See source articles for AI responses and open their full text in the offline reader.
- Save AI answers and conversation history locally; settings retain the selected language and theme.
- Use the interface in Uzbek, Russian, or English.
- Run the backend locally or as a Docker Compose service with persistent ChromaDB storage.

## Architecture

```mermaid
flowchart LR
  subgraph Android[Flutter Android app]
    UI[Reader and assistant UI]
    SQLite[(SQLite<br/>articles, bookmarks, chats)]
    Asset[Bundled Constitution JSON]
    Prefs[(SharedPreferences<br/>locale and theme)]
    Asset --> SQLite
    UI <--> SQLite
    UI <--> Prefs
  end

  UI -->|REST /api/v1| API[FastAPI]
  API --> BM25[BM25 lexical retrieval]
  API --> Embed[Gemini Embeddings]
  Embed --> Chroma[(ChromaDB)]
  BM25 --> RRF[Reciprocal Rank Fusion]
  Chroma --> RRF
  RRF --> Gemini[Gemini answer generation]
  Gemini -->|answer and retrieved source references| API
  API --> UI
```

At backend startup, the service validates the Constitution corpus, builds the BM25 index, synchronizes article embeddings to ChromaDB, and makes the RAG service available when Gemini configuration is present. The mobile reader uses its bundled dataset and local SQLite database independently of the backend.

## Technology

| Area | Technologies |
| --- | --- |
| Android client | Flutter 3.50.1, Dart 3.14.0 (`>=3.9.0 <4.0.0`), Material 3, Riverpod, GoRouter, Dio |
| Local storage | SQLite via `sqflite`, SharedPreferences |
| API | Python 3.11+ (Docker image uses 3.12), FastAPI (`>=0.115,<1`), Pydantic Settings, Uvicorn `0.30.6` |
| Retrieval and generation | BM25 (`rank-bm25 >=0.2.2`), Google Gemini Embeddings (`google-genai >=1.0`), ChromaDB (`>=1.0,<2`), Reciprocal Rank Fusion, Gemini API |
| Android build | JDK 17, Android Gradle Plugin 9.1.1, Gradle 9.3.1 |
| Quality | Pytest, HTTPX, Flutter Test |
| Local backend packaging | Docker, Docker Compose |

Dependency constraints and exact Flutter package resolutions are recorded in `backend/pyproject.toml` and `mobile/pubspec.lock`.

## Repository layout

```text
backend/                 FastAPI API, RAG services, tests, and Dockerfile
data/constitution/       Validated source dataset used by the backend
docs/                    Setup, architecture, QA notes, and real device screenshots
mobile/                  Flutter app, Android project, and packaged dataset
tools/                   Constitution parsing and validation tools
lex.txt                  Original Constitution text source
UzLexAI_TZ.md            Project technical specification
docker-compose.yml       Local production-mode API service definition
```

## Getting started

### Prerequisites

- Python 3.11 or newer.
- Flutter and Dart compatible with the SDK constraint in `mobile/pubspec.yaml`.
- Android Studio or Android SDK, and JDK 17 for Android builds.
- A Gemini API key for AI chat and semantic embeddings. The offline reader does not require it.
- Docker Compose is optional for running the backend in a container.

### Run the backend

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -e '.[dev]'
cp .env.example .env
```

Put your own key in the local `backend/.env` file:

```dotenv
GEMINI_API_KEY=YOUR_GEMINI_API_KEY
```

Keep `.env` private; it is excluded from Git. Start the API from `backend/`:

```bash
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

The liveness endpoint is `http://127.0.0.1:8000/api/v1/health`; readiness is `http://127.0.0.1:8000/api/v1/ready`. Development OpenAPI docs are available at `/docs`. Production mode requires a Gemini key and explicit HTTPS CORS origins, and disables the interactive API docs.

### Run the Android app

```bash
cd mobile
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

`10.0.2.2` routes from an Android emulator to the host computer. For a physical Android device, use the computer's reachable LAN address, for example `http://192.168.1.10:8000`, and allow that connection through the local firewall. Set the backend's bind address to `0.0.0.0` as shown above. Release builds require a public HTTPS API URL.

More detailed instructions are in [local setup](docs/SETUP.md), [environment configuration](docs/ENVIRONMENT.md), and the [backend guide](backend/README.md).

## API

All routes use the `/api/v1` prefix.

| Method | Route | Purpose |
| --- | --- | --- |
| `GET` | `/health` | Process liveness |
| `GET` | `/ready` | Corpus and AI service readiness |
| `POST` | `/chat` | RAG answer and retrieved source references |
| `GET` | `/articles/search?q=...` | Search Constitution articles; optional `article_number` and `limit` |
| `GET` | `/articles/{article_number}` | Fetch the full text and hierarchy for one article |

Example chat request:

```bash
curl -X POST http://127.0.0.1:8000/api/v1/chat \
  -H 'Content-Type: application/json' \
  -d '{"message":"Ta’lim olish huquqi qaysi moddalarda belgilangan?","language":"uz"}'
```

The response includes an answer, retrieved `sources`, confidence, model name, conversation ID, and request ID. If Gemini is unavailable or not configured, chat returns a structured service error; article browsing and search remain available when the local corpus has loaded. See [backend/README.md](backend/README.md) for request and response schemas and error codes.

## Tests and verification

Verified during this preparation:

- Backend: `python -m pytest -q` — **49 passed, 1 skipped**.
- Flutter: `flutter analyze` — **no issues found**; `flutter test` — **23 passed**.
- Android: debug APK built and installed on a connected Redmi Note 12; UzLex AI launched successfully.
- Docker: Compose configuration validated.

These are local checks, not a hosted CI status. See [docs/TESTING.md](docs/TESTING.md) for environment details and known build warnings.

## Limitations

- AI responses need a reachable backend and valid Gemini API configuration; the Constitution reader itself works offline.
- The backend API has no user authentication. Its built-in chat rate limiter is process-local and is intended for a single API replica; a shared limiter or edge control is needed before scaling out.
- This repository contains no public cloud deployment configuration. Docker Compose is for self-managed local or server use.
- UzLex AI provides legal information based on the retrieved constitutional text. It is not a substitute for advice from a qualified legal professional.

## License

There is no project license file in this repository. GitHub's platform terms allow viewing and forking a public repository, but without a separate license the project does not grant general reuse, redistribution, or derivative-work permissions. The project owner should select a license before inviting reuse; none has been chosen here. See [GitHub's licensing guidance](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/licensing-a-repository).
