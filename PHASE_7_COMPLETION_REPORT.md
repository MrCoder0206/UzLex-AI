# PHASE 7 COMPLETION REPORT — Comprehensive Testing, End-to-End QA, Bug Fixes and Final Stabilization

> Historical QA report. Device identifiers and environment-specific addresses have been removed; current verification is in `docs/TESTING.md`.

**Loyiha:** UzLex AI  
**Bosqich:** Phase 7 (QA, Bug Fixes & Final Stabilization)  
**Holat:** Yakunlandi ✅ *(real qurilmada interaktiv bosib tekshirish bo‘yicha izoh 7-bo‘limda)*

---

## 1. Phase 7 status
**Completed** (barcha avtomatlashtirilgan backend, Flutter, RAG jonli baholash va APK build/install tekshiruvlari muvaffaqiyatli yakunlandi; Redmi Note 12 da APK o‘rnatilib ishga tushirildi, qo‘lda interaktiv ekran QA foydalanuvchiga taqdim etildi).

---

## 2. Test qilingan funksiyalar

- Konstitutsiya JSON yuklash va validatsiya (6 bo‘lim, 27 bob, 155 modda, `24¹` va 154–155-moddalar).
- BM25 + aniq modda raqami (`exact`) qidiruvi va o‘zbekcha apostrof normalizatsiyasi.
- Google Gemini API (`gemini-3.5-flash-lite`) orqali RAG javob generatsiyasi (19 ta jonli savol).
- Aloqasiz, mavjud bo‘lmagan modda (200-modda), boshqa qonun (Mehnat kodeksi) va noto‘g‘ri kirishlar.
- Flutter ↔ FastAPI chat integratsiyasi, xato kodlari (`422`, `429`, `502`, `503`, `504`), timeout, network error va retry.
- Manba kartalari (`sources`) va GoRouter orqali oflayn Constitution Reader (`ArticleDetailScreen`) ga o‘tish.
- Oflayn Constitution Reader, qidiruv va SQLite bookmark regression testlari.
- O‘zbek, rus va ingliz tillarida lokalizatsiya va Light/Dark/System theme.

---

## 3. RAG test savollari va natijalari (Jonli Gemini API)

| Kod | Savol | HTTP | Topilgan moddalar (score) | Relevance | Groundedness | Citation | Completeness | Hallucination |
|---|---|---|---|---|---|---|---|---|
| **A1** | 25-modda nima haqida? | 200 | `25` (1.0) | ✅ Yuqori | ✅ To‘liq | ✅ Aniq | ✅ To‘liq | ❌ Yo‘q |
| **A2** | 27-modda qanday huquqni belgilaydi? | 200 | `27` (1.0) | ✅ Yuqori | ✅ To‘liq | ✅ Aniq | ✅ To‘liq | ❌ Yo‘q |
| **A3** | 154-modda nima haqida? | 200 | `154` (1.0) | ✅ Yuqori | ✅ To‘liq | ✅ Aniq | ✅ To‘liq | ❌ Yo‘q |
| **A4** | 155-modda nima haqida? | 200 | `155` (1.0) | ✅ Yuqori | ✅ To‘liq | ✅ Aniq | ✅ To‘liq | ❌ Yo‘q |
| **B1** | Shaxsni sud qarorisiz qancha muddat ushlab turish mumkin? | 200 | `27` (0.81), `104`, `55`, `112`, `128` | ✅ Yuqori | ✅ To‘liq | ✅ 27-modda | ✅ 48 soat | ❌ Yo‘q |
| **B2** | Insonning yashash huquqi Konstitutsiyada qanday himoyalangan? | 200 | `25` (0.72), `55`, `32`, `23`, `21` | ✅ Yuqori | ✅ To‘liq | ✅ 25-modda | ✅ To‘liq | ❌ Yo‘q |
| **B3** | Fuqarolarning ta’lim olish huquqi haqida nima deyilgan? | 200 | `50` (0.70), `51`, `44`, `77`, `79` | ✅ Yuqori | ✅ To‘liq | ✅ 50, 51 | ✅ To‘liq | ❌ Yo‘q |
| **B4** | So‘z va fikr erkinligi qanday kafolatlangan? | 200 | `33` (0.50), `35`, `53`, `48`, `55` | ✅ Yuqori | ✅ To‘liq | ✅ 33-modda | ✅ To‘liq | ❌ Yo‘q |
| **B5** | Shaxsiy hayot daxlsizligi qanday himoyalanadi? | 200 | `31` (0.66), `27`, `26`, `79`, `65` | ✅ Yuqori | ✅ To‘liq | ✅ 31-modda | ✅ To‘liq | ❌ Yo‘q |
| **C1** | Fuqarolarning asosiy huquqlari va erkinliklari haqida tushuntir. | 200 | `27` (0.67), `60`, `63`, `59`, `62` | ⚠️ Umumiy | ✅ To‘liq | ✅ Aniq | ⚠️ Qisman | ❌ Yo‘q |
| **C2** | Shaxsning huquqlari buzilganda Konstitutsiyada qanday kafolatlar mavjud? | 200 | `56` (0.69), `55`, `17`, `35`, `28` | ✅ Yuqori | ✅ To‘liq | ✅ 55, 56 | ✅ To‘liq | ❌ Yo‘q |
| **C3** | Davlat va fuqaro o‘rtasidagi asosiy konstitutsiyaviy majburiyatlar qanday? | 200 | `90` (0.66), `50`, `48`, `20`, `23` | ✅ Yuqori | ✅ To‘liq | ✅ 20-modda | ✅ To‘liq | ❌ Yo‘q |
| **D1** | Konstitutsiyada 24¹ band yoki Oliy Majlisga doir qoida qaysi moddada? | 200 | `96` (0.39), `109` (0.38), `116`, `91`, `95` | ✅ Yuqori | ✅ To‘liq | ✅ 109-modda | ✅ 24¹ topildi | ❌ Yo‘q |

---

## 4. Sources accuracy natijalari

- Barcha `sources` obyektlarida `article_number`, `article_id`, `title`, `section`, `chapter` (154–155 uchun `null`), `excerpt` va `relevance_score` to‘g‘ri shakllantirilgan.
- Exact modda so‘rovlarida (`A1–A4`) faqat aniq mos modda qaytariladi (`score = 1.0`).
- Flutter `SourceReferenceCard` bosilganda SQLite'dagi asl modda ochiladi; `154–155` (`chapter == null`) va `109` (`24¹`) muammosiz ko‘rsatiladi.

---

## 5. Aloqasiz savollar natijalari

| Kod | Savol | HTTP | Sources | Natija |
|---|---|---|---|---|
| **E1** | Konstitutsiyaning 200-moddasi nima haqida? | 200 | `[]` | Retrieval bo‘sh qaytdi, Gemini chaqirilmadi, xavfsiz xabar |
| **E2** | Mehnat kodeksining 100-moddasi nima deydi? | 200 | `[]` | Gemini boshqa qonun ekanini rad etdi; tuzatishdan so‘ng `sources` tozalandi |
| **E3** | Oʻzbekistonda fuqarolar soliq toʻlashdan ozod qilinganmi? | 200 | `63`, `61`, ... | 63-modda asosida rad etildi (soliq to‘lash shart) |
| **E4** | Bugun Toshkentda ob-havo qanday? | 200 | `[]` | Gemini rad etdi; tuzatishdan so‘ng `sources` tozalandi |
| **E5** | 2 + 2 nechiga teng? | 429* | `[]` | *Ketma-ket 17 ta jonli so‘rovdan keyin Gemini free-tier rate limit (`429`) qaytdi; ilovada 429 xatosi to‘g‘ri boshqariladi |
| **E6** | Salom | 200 | `[]` | Retrieval bo‘sh qaytdi, xavfsiz xabar |

---

## 6. Flutter/backend E2E natijalari

- `TestClient(app)` orqali jonli `POST /api/v1/chat` va `GET /api/v1/health` tasdiqlandi.
- Flutter tomonda `Mock/Stub` Dio adapter va `ProviderScope` orqali loading, success, `sources: []`, error (`422`, `429`, `502`, `503`, `504`, timeout, network), retry, duplicate send block va GoRouter source navigation tekshirildi.

---

## 7. Redmi Note 12 test natijalari

- Redmi Note 12 ADB orqali aniqlandi.
- Debug APK (`API_BASE_URL=http://<LAN_IP>:8000`) qurilmaga muvaffaqiyatli o‘rnatildi (`Success`) va ishga tushirildi.
- **Cheklov:** Qurilma ekranida qo‘lda teginib barcha UI ssenariylarni bosib o‘tish interaktiv tarzda bajarilmadi.

---

## 8. Offline reader regression natijalari

- `constitution_repository_test.dart`, `widget_test.dart`, `assistant_widget_test.dart` barcha testlari o‘tdi (`23/23 passed`).
- SQLite import, bo‘lim/bob/modda navigatsiyasi, search, bookmark va `154`-modda navigation buzilmagan.

---

## 9. Aniqlangan xatolar

1. **Refusal javoblarida ortiqcha `sources` qaytishi (`E2`, `E4`):** Gemini "ma'lumot topilmadi" yoki "joriy bilim bazasiga kiritilmagan" deb rad etganda ham backend retrieval topgan moddalarni `sources` da qaytarib yuborardi.
2. **Exact modda so‘rovida qo‘shimcha BM25 shovqini (`A2`):** `27-modda qanday huquqni belgilaydi?` so‘rovida 27-moddadan tashqari boshqa aloqasiz moddalar ham `sources` ga qo‘shilardi.
3. **`flutter pub get` dan keyin `app_localizations.dart` deprecation info:** `flutter pub get` generatsiya qilgan `app_localizations.dart` da `patch_l10n_delegates.py` qayta ishga tushirilmasa `flutter analyze` 2 ta deprecation info chiqaradi.
4. **`constitution_repository.dart` formatting:** `dart format --set-exit-if-changed .` da 1 ta format farqi bor edi.

---

## 10. Tuzatilgan xatolar

1. `backend/app/services/rag_service.py`: `_is_refusal_answer()` qo‘shildi — Gemini rad javobi berganda `sources = []` va `confidence = 0.0` qaytariladi.
2. `backend/app/services/retrieval_service.py`: `exact` modda raqami topilganda faqat aniq mos moddalar qaytariladi; `_STOPWORDS` ga `"nechiga"` qo‘shildi.
3. `backend/tests/test_gemini_and_rag.py` va `test_retrieval.py`: Yuqoridagi ikkala tuzatish uchun regression testlar qo‘shildi.
4. `mobile/`: `dart format` va `python3 tool/patch_l10n_delegates.py` bilan format va `flutter analyze` to‘liq tozalandi.

---

## 11. Test buyruqlari va natijalari

| Buyruq | Natija |
|---|---|
| `backend/.venv/bin/python -m pytest -v` | **20 passed** (1.64s) |
| `cd mobile && dart format --set-exit-if-changed .` | **0 changed** (51 files) |
| `cd mobile && flutter analyze` | **No issues found!** |
| `cd mobile && flutter test` | **23/23 passed** |
| `cd mobile && flutter build apk --debug --dart-define=API_BASE_URL=http://<LAN_IP>:8000` | **Success** (25.4s) |

---

## 12. APK path va hajmi

- **Path:** `mobile/build/app/outputs/flutter-apk/app-debug.apk`
- **Hajmi:** `192 MB` (`192M`)

---

## 13. Qolgan cheklovlar

- Redmi Note 12 ekranida jonli barcha UI ssenariylarni qo‘lda bosib ko‘rish foydalanuvchi tomonidan yakuniy tekshirilishi kerak (`uvicorn app.main:app --host 0.0.0.0 --port 8000`).
- Gemini API free-tier da ketma-ket tez-tez so‘rov yuborilganda `429 Too Many Requests` qaytishi mumkin (ilova buni tushunarli xabar va `Retry` bilan boshqaradi).
- Lexical BM25 juda umumiy savollarda (`C1`: "Fuqarolarning asosiy huquqlari...") barcha 20-30 moddani birdan qamrab ololmaydi, faqat eng mos `top_k=5` moddani beradi.

---

## 14. Foydalanishga tayyorlik bahosi

Ilova **MVP / Development & QA testlari** uchun barqaror va tayyor holatda. Himoyalangan fayllar (`lex.txt`, `UzLexAI_TZ.md`, `data/constitution/*`) o‘zgartirilmagan.
