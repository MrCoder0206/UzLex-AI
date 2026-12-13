# Architecture

UzLex AI is a Flutter Android client backed by a FastAPI service. Reading and saving constitutional content is local-first; AI question answering uses the backend and Google Gemini.

## System overview

```mermaid
flowchart LR
  subgraph Android[Flutter Android application]
    UI[Reader, search, assistant]
    JSON[Bundled Constitution JSON]
    DB[(SQLite<br/>sections, chapters, articles, bookmarks, conversations, messages)]
    Prefs[(SharedPreferences<br/>locale and theme)]
    JSON -->|validated import| DB
    UI <--> DB
    UI <--> Prefs
  end

  UI -->|Dio REST client| API[FastAPI /api/v1]
  API --> Exact[Exact article lookup]
  API --> BM25[BM25 index]
  API --> Emb[Gemini Embeddings]
  Emb --> Chroma[(Persistent ChromaDB)]
  Exact --> RRF[Reciprocal Rank Fusion]
  BM25 --> RRF
  Chroma --> RRF
  RRF --> Gen[Gemini answer generation]
  Gen --> API
  API -->|answer and backend-selected sources| UI
  UI -->|source tap opens article number| DB
```

## Mobile client

- `mobile/lib/app/` contains the Material 3 app, navigation shell, and routes.
- `mobile/lib/features/` contains Constitution, assistant, saved content, and settings features.
- The bundled `mobile/assets/data/constitution/constitution.json` is validated and imported into SQLite on first use. Reader navigation, local search, bookmarks, saved AI answers, and conversation history use the device database.
- Theme and locale preferences use SharedPreferences. Uzbek, Russian, and English localize the interface; the bundled Constitution text is Uzbek.
- `API_BASE_URL` is a build-time Dart define. Android emulator builds default to `http://10.0.2.2:8000`; release builds require an HTTPS domain.

## Backend and retrieval

The FastAPI lifespan loads and validates the corpus, builds the BM25 index, initializes Gemini and the embedding service, and synchronizes article vectors to ChromaDB. Unchanged article vectors are reused by content hash. Chat retrieval combines exact article-number lookup, BM25 candidates, and dense vector candidates using Reciprocal Rank Fusion. Retrieved article records are the only source of response citations; Gemini generates the answer using that retrieved context.

The backend also provides article search and detail endpoints. The offline reader does not depend on it. Production startup requires a Gemini key and explicit HTTPS CORS origins. `/api/v1/health` checks process liveness; `/api/v1/ready` reports whether the corpus and AI pipeline are ready.

## Constitution data flow

`lex.txt` is the original source. `tools/constitution_parser.py` generates the validated structured dataset under `data/constitution/`. The mobile copy under `mobile/assets/data/constitution/` packages the same JSON for offline use. Both copies are required; keep them synchronized when the source dataset changes. This repository's preparation changes do not alter either Constitution dataset or the protected source/specification files.

## Runtime boundaries

- SQLite and SharedPreferences data remain on the device.
- Gemini credentials remain on the backend; they are never embedded in the mobile client.
- ChromaDB persists at the configured `CHROMA_PERSIST_DIR`; Docker Compose mounts a named volume.
- The current chat rate limiter is process-local. A multi-replica deployment needs a shared rate limit store or edge proxy policy.
