# UzLex AI

O‘zbekiston Respublikasi Konstitutsiyasini oflayn o‘qish, saqlash va Gemini asosidagi manbali AI javoblarini olish uchun Android ilovasi va FastAPI backend monoreposi.

## Texnologiyalar

- Mobile: Flutter, Dart, Material 3, Riverpod, GoRouter, Dio, SQLite (`sqflite`), SharedPreferences va Flutter Localizations.
- Backend: Python, FastAPI, Gemini, BM25 + ChromaDB hybrid retrieval, Pydantic Settings, Uvicorn, Pytest va HTTPX.

## Tuzilma

```text
mobile/       Flutter Android ilovasi va feature-based manba kodi
backend/      FastAPI ilovasi, sozlamalar va API testlari
docs/         Arxitektura va Linux ishlab chiqish qo‘llanmasi
UzLexAI_TZ.md Asosiy texnik topshiriq
lex.txt       Keyingi bosqichlarda ishlatiladigan asl Konstitutsiya manbasi
```

## Talablar

- Flutter stable va unga mos Dart SDK (Flutter rasmiy o‘rnatish yo‘riqnomasi).
- Android Studio yoki Android SDK, JDK 17.
- Python 3.11 yoki yangiroq va `pip` (yoki `uv`).

## Flutter ilovasini ishga tushirish

```bash
cd mobile
flutter pub get
flutter run
```

Android qurilma yoki emulator ulangan bo‘lishi kerak. API manzili `lib/core/constants/api_config.dart`-da boshqariladi; Android emulator uchun standart manzil `http://10.0.2.2:8000`.

## FastAPI backendni ishga tushirish

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -e '.[dev]'
cp .env.example .env
uvicorn app.main:app --reload
```

Health endpoint: `http://127.0.0.1:8000/api/v1/health`. Development muhitida OpenAPI/Swagger `http://127.0.0.1:8000/docs` da mavjud; `APP_ENV=production` bo‘lganda API hujjatlari o‘chiriladi.

## Ilovalar aloqasi

Flutter ilovasi Dio orqali backendning `/api/v1` REST API’siga murojaat qiladi. Android emulator ichidan host kompyuterga `10.0.2.2` ishlatiladi. Gemini kaliti faqat backend muhit o‘zgaruvchisida saqlanadi.

## Hujjatlar

- [Lokal sozlash](docs/SETUP.md)
- [Muhit o‘zgaruvchilari](docs/ENVIRONMENT.md)
- [Arxitektura](docs/architecture.md)
- [Testlar](docs/TESTING.md)
- [Ishlab chiqish qo‘llanmasi](docs/development-guide.md)
- [Phase 8 auditi](docs/PHASE_8_AUDIT_REPORT.md)
- [Phase 8 yakuniy hisoboti](docs/PHASE_8_FINAL_REPORT.md)

`lex.txt`, `UzLexAI_TZ.md` va `data/constitution/` loyiha manbasi sifatida saqlanadi. Nashr/deploy amallari bu repoda avtomatik bajarilmaydi.
