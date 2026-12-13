# PHASE 6 COMPLETION REPORT — Flutter ↔ FastAPI Integration, Real AI Assistant va Constitution Sources Navigation

> Historical implementation report. Environment-specific device addresses and identifiers have been removed; current verification is in `docs/TESTING.md`.

**Loyiha:** UzLex AI  
**Bosqich:** Phase 6 (Flutter ↔ FastAPI Integration)  
**Holat:** Yakunlandi ✅  

---

## 1. Phase 6 maqsadi

Phase 5 da yaratilgan FastAPI + BM25 RAG + Gemini API backendini mavjud Flutter Android ilovasiga ulash: foydalanuvchi AI Assistant ekranida savol yuborishi, real backend javobi va manbalarni ko‘rishi, hamda manba kartasini bosganda oflayn Constitution Reader'dagi tegishli modda sahifasiga o‘tishi.

---

## 2. Amalga oshirilgan funksiyalar

- `--dart-define=API_BASE_URL=...` (va `UZLEX_API_BASE_URL`) orqali tashqaridan boshqariladigan backend manzili (`http://10.0.2.2:8000` standart emulator uchun).
- `POST /api/v1/chat` bilan to‘liq integratsiya (`Dio`, `ChatRequest`, `ChatResponse`, `AnswerSource`).
- Riverpod `ChatMessagesController` (`ChatState`: initial, sending, success, error, retry, takroriy yuborishni bloklash).
- Real Gemini javoblari va nusxalash (`Copy`) tugmasi.
- Manbalar (`sources`) kartalari, `sources: []` holatini to‘g‘ri boshqarish va VI bo‘limdagi `chapter == null` (154–155-moddalar) bilan ishlash.
- Manba kartasini bosganda GoRouter (`/article/:number`) orqali oflayn SQLite `ArticleDetailScreen` ga o‘tish.
- Barcha tarmoq va HTTP xatolari (timeout, internet yo‘q, 422, 429, 502, 503, 504, noto‘g‘ri JSON) uchun lokalizatsiya qilingan xato banneri va `Retry` tugmasi.
- O‘zbek, rus va ingliz tillarida to‘liq lokalizatsiya.

---

## 3. Flutter ↔ FastAPI arxitekturasi

```text
AssistantScreen
  └── ChatMessagesController (Riverpod Notifier<ChatState>)
        └── RemoteAssistantRepository (AssistantRepository)
              └── AssistantRemoteDataSource (Dio + Error Mapper)
                    └── ApiClient (BaseOptions: API_BASE_URL + /api/v1)
                          └── FastAPI POST /api/v1/chat
```

- **Source Navigation:** `SourceReferenceCard.onTap` → `context.push('/article/${source.articleNumber}')` → `ArticleDetailScreen` → `constitutionArticleProvider(number)` (oflayn SQLite `ConstitutionRepository`).

---

## 4. API Endpoint va Request/Response Contract

- **Endpoint:** `POST /api/v1/chat`
- **Request:**
  ```json
  {
    "message": "string",
    "conversation_id": "string | null",
    "language": "uz | ru | en",
    "selected_article_id": "string | null"
  }
  ```
- **Response (`200 OK`):**
  ```json
  {
    "conversation_id": "string",
    "answer": "string",
    "sources": [
      {
        "article_number": 27,
        "article_id": "article-027",
        "title": "27-modda.",
        "section": "string",
        "chapter": "string | null",
        "excerpt": "string",
        "relevance_score": 0.8075
      }
    ],
    "confidence": 0.8075,
    "model": "gemini-3.5-flash-lite",
    "request_id": "string"
  }
  ```
- **Error Response:** `{"error": {"code": "string", "message": "string"}}` (`422`, `429`, `502`, `503`, `504`).

---

## 5. Yangi va o‘zgartirilgan muhim fayllar

### Yangi fayllar
- `mobile/lib/features/assistant/domain/chat_models.dart` — `ChatRequest` va `ChatResponse`.
- `mobile/lib/features/assistant/data/assistant_remote_data_source.dart` — Dio HTTP chaqiruvi va markazlashgan xato xaritalash.
- `mobile/lib/features/assistant/data/assistant_repository.dart` — `AssistantRepository` interfeysi, implementatsiyasi va Riverpod providerlar.
- `mobile/test/assistant_models_test.dart` — Model serialization/parsing unit testlari.
- `mobile/test/assistant_repository_test.dart` — Mock Dio adapter bilan repository/error testlari.
- `mobile/test/chat_controller_test.dart` — Riverpod `ChatMessagesController` state testlari.
- `mobile/test/assistant_widget_test.dart` — Assistant UI, source navigation (154-modda), `sources: []`, retry va 3 til testlari.
- `mobile/README.md` — Flutter ishga tushirish, `API_BASE_URL` va APK build yo‘riqnomasi.
- `PHASE_6_COMPLETION_REPORT.md` — Ushbu hisobot.

### O‘zgartirilgan fayllar
- `mobile/lib/core/constants/api_config.dart` — `API_BASE_URL` va timeout konstantalari.
- `mobile/lib/core/errors/app_exception.dart` — `AppErrorType` enum va `statusCode`.
- `mobile/lib/core/network/api_client.dart` — `apiClientProvider` va timeout/header konfiguratsiyasi.
- `mobile/lib/features/assistant/domain/answer_source.dart` — Backend `SourceArticle` ga moslash (`articleId`, nullable `chapter`, `relevanceScore`, `fromJson`).
- `mobile/lib/features/assistant/domain/chat_message.dart` — `ChatRole`, `sources`, `confidence`, `model`, `requestId`.
- `mobile/lib/features/assistant/application/chat_messages.dart` — `ChatState` va `ChatMessagesController`.
- `mobile/lib/features/assistant/presentation/assistant_screen.dart` — Real backend integratsiyasi, loading bubble, error/retry banner, source navigation.
- `mobile/lib/features/assistant/presentation/widgets/chat_message_bubble.dart` — User/Assistant bubble dizayni, manba kartalari va Copy tugmasi.
- `mobile/lib/features/assistant/presentation/widgets/source_reference_card.dart` — Nullable `chapter` ni to‘g‘ri ko‘rsatish va `openArticle` tooltip.
- `mobile/lib/l10n/app_uz.arb`, `app_ru.arb`, `app_en.arb` va generatsiya qilingan `app_localizations*.dart` — Yangi UI/xato matnlari.
- `mobile/test/widget_test.dart` — Phase 6 chat oqimiga moslashtirilgan integration test.

### Himoyalangan fayllar
- `lex.txt`, `UzLexAI_TZ.md`, `data/constitution/*` — o‘zgartirilmadi.
- Phase 4 oflayn Constitution Reader, SQLite va bookmark mexanizmi o‘zgartirilmadi.

---

## 6. Test natijalari

| Tekshiruv | Buyruq | Natija |
|---|---|---|
| Dart format | `dart format ...` | 0 xato |
| Flutter static analysis | `flutter analyze` | `No issues found!` |
| Flutter unit & widget testlar | `flutter test` | **23/23 passed** |
| Backend regression testlar | `backend/.venv/bin/python -m pytest -v` | **20/20 passed** |

---

## 7. Build va Redmi Note 12 natijasi

- **Build buyrug‘i:** `flutter build apk --debug --dart-define=API_BASE_URL=http://<LAN_IP>:8000`
- **APK path:** `mobile/build/app/outputs/flutter-apk/app-debug.apk`
- **APK hajmi:** `192 MB` (192M)
- **Redmi Note 12:**
  - `adb install -r` muvaffaqiyatli (`Success`).
  - Ilova qurilmada ishga tushirildi (`pidof uz.uzlex.ai` → `10853`).
  - **Cheklov:** Qurilma ekranida qo‘lda barcha UI ssenariylarni (jonli chat yuborish, manba bosish, internetni uzib tekshirish) bosib ko‘rish interaktiv tarzda bajarilmadi; jonli chatni telefonda tekshirish uchun kompyuterda `backend/.venv/bin/uvicorn app.main:app --host 0.0.0.0 --port 8000` ishga tushirilishi kerak.

---

## 8. Keyingi bosqich (Phase 7)

Keyingi bosqichda quyidagilarni ko‘rib chiqish mumkin:
- Redmi Note 12 da jonli end-to-end QA (jonli savol → Gemini → manba → offline reader).
- Saqlangan AI javoblar va suhbatlar tarixini SQLite'ga yozish (`Saved` tab).
- Release APK (`--release`) va backendni bepul hostingga (masalan, Render) deploy qilish.
