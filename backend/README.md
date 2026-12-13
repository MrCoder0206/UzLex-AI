# UzLex AI — FastAPI Backend

Oʻzbekiston Respublikasi Konstitutsiyasi (2023-yilgi yangi tahrir) boʻyicha RAG (Retrieval-Augmented Generation) va Google Gemini API asosida ishlovchi FastAPI backend xizmati.

---

## 1. Arxitektura

```text
backend/
├── app/
│   ├── main.py                      # FastAPI entry point, CORS, lifespan, exception handlers
│   ├── core/
│   │   ├── config.py                # Pydantic BaseSettings (.env konfiguratsiya)
│   │   ├── exceptions.py            # ApplicationError ierarxiyasi va xavfsiz JSON handler
│   │   ├── lifespan.py              # Startup da corpus, BM25 index, Gemini va RAG ni yuklash
│   │   └── logging.py               # Markazlashtirilgan logging
│   ├── api/v1/
│   │   ├── router.py                # /api/v1 router
│   │   └── endpoints/
│   │       ├── health.py            # GET /api/v1/health
│   │       ├── chat.py              # POST /api/v1/chat
│   │       └── articles.py          # GET /api/v1/articles/search, GET /api/v1/articles/{number}
│   ├── schemas/
│   │   ├── health.py
│   │   ├── chat.py                  # ChatRequest, ChatResponse, SourceArticle
│   │   └── articles.py              # ArticleDetail, ArticleSearchResponse
│   ├── cli/
│   │   └── index_constitution.py    # ChromaDB vektor indeksini yaratish / qayta qurish CLI
│   └── services/
│       ├── constitution_loader.py   # data/constitution/constitution.json yuklash va validatsiya (155 modda)
│       ├── embedding_service.py     # gemini-embedding-001 (google-genai SDK) + L2 normalizatsiya
│       ├── vector_store_service.py  # ChromaDB doimiy lokal vektor bazasi va content-hash sinxronizatsiya
│       ├── retrieval_service.py     # Exact lookup + BM25 + Dense + RRF Hybrid retrieval
│       ├── gemini_service.py        # google-genai SDK orqali Gemini API chaqiruvi
│       └── rag_service.py           # Hybrid Retrieval + Gemini orchestration va manbalar
├── evaluation/
│   ├── eval_dataset.json            # 37 ta savollik retrieval baholash to'plami
│   └── evaluate_retrieval.py        # BM25 vs Dense vs Hybrid RRF metrika skripti
├── data/chroma/                     # ChromaDB doimiy saqlash papkasi (avtomatik yaratiladi)
├── tests/                           # Pytest unit va integration testlar
├── pyproject.toml
└── .env.example
```

---

## 2. Lokal ishga tushirish

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -e ".[dev]"
```

`.env` faylini yarating va `GEMINI_API_KEY` ni kiriting:

```bash
cp .env.example .env
# backend/.env ichida GEMINI_API_KEY=... ni to'ldiring
```

Serverni ishga tushirish:

```bash
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Swagger hujjatlari: `http://localhost:8000/docs`

Testlarni ishga tushirish:

```bash
python -m pytest -v
```

Vektor indeksini qoʻlda yaratish yoki qayta qurish:

```bash
# Birinchi marta yaratish (yoki faqat o'zgargan moddalarni yangilash)
python -m app.cli.index_constitution

# Konstitutsiya ma'lumotlari yangilanganda to'liq qayta qurish
python -m app.cli.index_constitution --rebuild
```

> Eslatma: Backend ishga tushganda (`lifespan`) ChromaDB avtomatik tekshiriladi. Agar barcha 155 moddaning `content_hash` qiymati oʻzgarmagan boʻlsa, Gemini Embedding API ga **0 ta soʻrov** yuboriladi va saqlangan vektorlar qayta ishlatiladi.

Retrieval sifatini baholash (BM25 vs Dense vs Hybrid RRF):

```bash
python -m evaluation.evaluate_retrieval
```

---

## 3. Environment Variables

| Oʻzgaruvchi | Standart qiymat | Tavsif |
|---|---|---|
| `APP_ENV` | `development` | Muhit nomi (`development`, `production`) |
| `APP_NAME` | `UzLex AI API` | Servis nomi |
| `APP_VERSION` | `1.0.0` | API versiyasi |
| `API_V1_PREFIX` | `/api/v1` | Barcha endpointlar prefiksi |
| `ALLOWED_ORIGINS` | `http://localhost,http://127.0.0.1` | CORS ruxsat etilgan originlar (vergul bilan); production HTTPS origin talab qiladi |
| `GEMINI_API_KEY` | *(boʻsh)* | Google Gemini API kaliti (faqat `.env` da saqlanadi) |
| `GEMINI_MODEL` | `gemini-3.5-flash-lite` | Foydalaniladigan Gemini modeli |
| `GEMINI_EMBEDDING_MODEL` | `gemini-embedding-001` | Embedding modeli nomi |
| `GEMINI_EMBEDDING_DIMENSIONS` | `768` | Embedding vektor oʻlchami |
| `GEMINI_EMBEDDING_BATCH_SIZE` | `50` | Indekslashda batch hajmi |
| `GEMINI_TIMEOUT_SECONDS` | `30` | Gemini API soʻrov timeout (soniya) |
| `CHROMA_PERSIST_DIR` | `data/chroma` | ChromaDB doimiy saqlash papkasi |
| `CHROMA_COLLECTION_NAME` | `constitution_articles` | ChromaDB kolleksiya nomi |
| `RAG_TOP_K` | `5` | Retrieval qaytaradigan maksimal moddalar soni |
| `RAG_RELEVANCE_THRESHOLD` | `0.18` | BM25 minimal relevance chegarasi (0.0 – 1.0) |
| `HYBRID_BM25_TOP_K` | `5` | RRF uchun BM25 nomzodlar soni |
| `HYBRID_DENSE_TOP_K` | `5` | RRF uchun Dense nomzodlar soni |
| `HYBRID_RRF_K` | `60` | Reciprocal Rank Fusion konstanta (`k`) |
| `DENSE_MIN_SIMILARITY` | `0.62` | Dense cosine similarity minimal chegarasi |
| `MAX_QUESTION_LENGTH` | `2000` | Savol matni maksimal uzunligi (belgi) |

---

## 4. API Endpointlar

### `GET /api/v1/health`
Process liveness tekshiruvi. AI/Gemini tayyorligini kafolatlamaydi.
```json
{
  "status": "ok",
  "service": "UzLex AI API",
  "version": "1.0.0"
}
```

### `GET /api/v1/ready`
Traffic router va Docker healthcheck uchun corpus hamda RAG tayyorligini tekshiradi. Barcha zarur komponentlar mavjud bo‘lsa `200` (`status: "ready"`), aks holda `503` (`status: "not_ready"`) qaytaradi. Javobda `components` holatlari va yuklangan moddalar soni bor.

### `POST /api/v1/chat`
Foydalanuvchi savoliga Konstitutsiya asosida RAG javobi qaytaradi.

**Request:**
```json
{
  "message": "Shaxsni sud qarorisiz qancha muddat ushlab turish mumkin?",
  "conversation_id": null,
  "language": "uz",
  "selected_article_id": null
}
```

**Response (`200 OK`):**
```json
{
  "conversation_id": "2fabc2104553423fa30a22e0be554d2f",
  "answer": "...",
  "sources": [
    {
      "article_number": 27,
      "article_id": "article-027",
      "title": "27-modda.",
      "section": "INSON VA FUQARONING ASOSIY HUQUQLARI, ERKINLIKLARI VA BURCHLARI",
      "chapter": "Shaxsiy huquq va erkinliklar",
      "excerpt": "...",
      "relevance_score": 0.8075
    }
  ],
  "confidence": 0.8075,
  "model": "gemini-3.5-flash-lite",
  "request_id": "b01eb837d7ab"
}
```

**Xato kodlari:**
- `422` — Boʻsh savol yoki `MAX_QUESTION_LENGTH` dan uzun savol.
- `429` — Gemini API rate limit / quota tugagan.
- `502` — Gemini API yoki tarmoq xatosi.
- `503` — `GEMINI_API_KEY` sozlanmagan yoki Konstitutsiya korpusi yuklanmagan.
- `504` — Gemini API timeout.

### `GET /api/v1/articles/search`
Query parametrlari: `q` (majburiy), `article_number` (ixtiyoriy, 1–155), `limit` (1–50, standart 10).

### `GET /api/v1/articles/{article_number}`
Modda raqami boʻyicha toʻliq modda matni va iyerarxiyasini qaytaradi (`404` agar topilmasa).

---

## 5. RAG va Gemini Integratsiyasi

1. **Corpus Loader** (`constitution_loader.py`): Startup da `data/constitution/constitution.json` ni oʻqiydi, 6 ta boʻlim, 27 ta bob va 155 ta moddani (jumladan VI boʻlimga bevosita biriktirilgan 154–155-moddalarni) asl matnni oʻzgartirmasdan yuklaydi va sonlarni tekshiradi.
2. **Retrieval** (`retrieval_service.py`):
   - Aniq modda raqami (`43-modda`, `modda 43`, `article 43`, `43-statya`) aniqlansa `exact` natija (`score = 1.0`) beradi.
   - Oʻzbekcha apostrof variantlari (`ʻ`, `ʼ`, `'`, `’`, `` ` ``) birxillashtiriladi, savol/bogʻlovchi stopwordlar olib tashlanadi va `BM25Okapi` orqali eng mos `top_k` moddalar saralanadi.
   - `raw / (raw + 12.0)` formulasi bilan ballar `[0, 1]` oraligʻiga keltiriladi; `rag_relevance_threshold` dan past natijalar chiqarib tashlanadi.
3. **Generation** (`gemini_service.py` + `rag_service.py`):
   - Agar mos modda topilmasa, Gemini API ga soʻrov yuborilmasdan xavfsiz javob qaytariladi.
   - Aks holda `google-genai` SDK orqali qatʼiy `SYSTEM_INSTRUCTION` va topilgan moddalar konteksti bilan javob generatsiya qilinadi.
   - `sources` roʻyxati faqat backend retrieval natijalaridan shakllantiriladi.
