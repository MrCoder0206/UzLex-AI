# UzLex AI

O‘zbekiston Respublikasi Konstitutsiyasi bo‘yicha manbali axborot olishga mo‘ljallangan Android ilovasi va FastAPI backend monoreposi. Hozirgi holat: **2-bosqich — mobil UI/UX poydevori**.

## Texnologiyalar

- Mobile: Flutter, Dart, Material 3, Riverpod, GoRouter, Dio, SQLite (`sqflite`), SharedPreferences va Flutter Localizations.
- Backend: Python, FastAPI, Pydantic Settings, Uvicorn, Pytest va HTTPX.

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

Health endpoint: `http://127.0.0.1:8000/api/v1/health`. OpenAPI/Swagger hujjatlari `http://127.0.0.1:8000/docs` manzilida mavjud.

## Ilovalar aloqasi

Flutter ilovasi Dio orqali backendning `/api/v1` REST API’siga murojaat qiladi. Android emulator ichidan host kompyuterga `10.0.2.2` ishlatiladi. Gemini kaliti faqat backend muhit o‘zgaruvchisida saqlanadi; hozirgi bosqichda Gemini integratsiyasi yo‘q.

## Joriy bosqich

Mobil ilovada to‘rtta asosiy bo‘lim, theme/til tanlash, yordamchi va Konstitutsiya uchun UI tayyor. Chat xabarlari vaqtincha xotirada ko‘rsatiladi va backendga yuborilmaydi; Konstitutsiya matni ilovaga import qilinmagan. RAG, Gemini, haqiqiy modda qidiruvi va SQLite saqlash keyingi bosqichlarga tegishli. `lex.txt` o‘zgartirilmagan.

Tekshiruv buyruqlari va mahalliy SDK cheklovlari uchun [Linux ishlab chiqish qo‘llanmasi](docs/development-guide.md)ga qarang.
