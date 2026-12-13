# Environment configuration

## Backend

The backend reads environment variables and, for local development, `backend/.env`. Start from the tracked template:

```bash
cd backend
cp .env.example .env
```

Set `GEMINI_API_KEY` in the local file; never commit `.env` or put the key in the Flutter app. Production requires a non-empty key and `ALLOWED_ORIGINS` as a comma-separated list of HTTPS origins with no paths or wildcard. Keep the defaults in the example file for local development only.

| Variable | Default | Purpose |
| --- | --- | --- |
| `APP_ENV` | `development` | Development or production behavior; production requires AI credentials and HTTPS origins |
| `APP_NAME`, `APP_VERSION` | `UzLex AI API`, `1.0.0` | Service metadata |
| `API_V1_PREFIX` | `/api/v1` | Versioned API route prefix |
| `ALLOWED_ORIGINS` | localhost origins | Comma-separated CORS allowlist; use HTTPS origins in production |
| `GEMINI_API_KEY` | empty | Backend-only Google Gemini API credential |
| `GEMINI_MODEL` | `gemini-3.5-flash-lite` | Answer generation model |
| `GEMINI_EMBEDDING_MODEL` | `gemini-embedding-001` | Dense retrieval embedding model |
| `GEMINI_EMBEDDING_DIMENSIONS` | `768` | Embedding size; must match the vector index |
| `GEMINI_EMBEDDING_BATCH_SIZE` | `50` | Article embedding batch size during index synchronization |
| `GEMINI_TIMEOUT_SECONDS` | `30` | Gemini request timeout |
| `CHROMA_PERSIST_DIR` | `data/chroma` | Persistent ChromaDB directory; Compose mounts `/data/chroma` |
| `CHROMA_COLLECTION_NAME` | `constitution_articles` | ChromaDB collection |
| `RAG_TOP_K` | `5` | Maximum articles passed through retrieval/generation |
| `RAG_RELEVANCE_THRESHOLD` | `0.18` | BM25 relevance threshold |
| `HYBRID_BM25_TOP_K`, `HYBRID_DENSE_TOP_K` | `5`, `5` | Candidate counts for hybrid retrieval |
| `HYBRID_RRF_K` | `60` | Reciprocal Rank Fusion constant |
| `DENSE_MIN_SIMILARITY` | `0.62` | Minimum dense similarity |
| `MAX_QUESTION_LENGTH` | `2000` | Maximum chat question length |
| `RATE_LIMIT_CHAT_PER_MINUTE` | `30` | Per-process chat request limit per client IP |

The full backend package constraints are in `backend/pyproject.toml`.

## Flutter and Android

The client accepts the API origin at build/run time:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

The Android emulator host alias is `10.0.2.2`. For a physical device, use a reachable LAN origin for a debug build. Release builds reject non-HTTPS and local/IP origins. Do not put Gemini credentials in Dart defines or the Android package.

Android release signing can be configured in ignored `mobile/android/key.properties` with a locally stored keystore. Keep both the key properties and keystore out of Git.

## Docker Compose

Compose sets `APP_ENV=production` and reads `backend/.env`. Before starting it, set a valid `GEMINI_API_KEY` and one or more real HTTPS `ALLOWED_ORIGINS`. ChromaDB is stored in the named `uzlex_chroma` volume. Back up that volume if retaining precomputed embeddings matters.
