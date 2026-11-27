# Lokal ishga tushirish

## Backend

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -e '.[dev]'
cp .env.example .env
uvicorn app.main:app --reload
```

`backend/.env` ichida Gemini credential’ni lokal saqlang. U faylni repoga qo‘shmang. Dataset `data/constitution/constitution.json` yo‘lida bo‘lishi kerak.

## Flutter

Flutter/Dart stable va Android Studio/Android SDK o‘rnatilgan bo‘lishi kerak. Flutter SDK bilan Android SDK yo‘llarini muhitga moslang. Internet mavjud bo‘lsa:

```bash
cd mobile
flutter pub get
flutter run
```

Internet cheklanganida faqat barcha lockfile dependency’lari cache’da mavjud bo‘lsa:

```bash
flutter pub get --offline
```

Android emulator default debug API hosti `http://10.0.2.2:8000`; qurilma uchun `API_BASE_URL` ni lokal tarmoq backend manziliga `--dart-define` bilan bering. Release ilovada HTTPS API URL majburiy.

## Docker Compose

`backend/.env.example` ni `backend/.env` ga nusxalang va lokal qiymatlarni kiriting. `.env` ni repoga qo‘shmang. Backend image Konstitutsiya JSON datasetini image ichidagi `/data/constitution` manziliga oladi; ChromaDB esa named `uzlex_chroma` volume orqali `/data/chroma` da saqlanadi.

```bash
docker compose config --quiet
docker compose up --build -d
curl http://127.0.0.1:8000/api/v1/health
docker compose down
```

Production uchun `ALLOWED_ORIGINS` ni haqiqiy frontend originlariga sozlang. Chat rate limiter bitta backend jarayonining xotirasida ishlaydi; ko‘p replica ishlatilsa, reverse proxy yoki umumiy rate-limit ombori kerak.

## Android release

Release uchun haqiqiy HTTPS domenni build vaqtida bering:

```bash
cd mobile
flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com
```

`your-domain.uz` o‘rniga o‘zingiz boshqaradigan production hostni ishlating. Release uchun `android/key.properties` va keystore lokal saqlanadi; ular Git'ga qo‘shilmaydi. Keystore yaratilishi va xavfsiz saqlanishi loyiha operatorining vazifasidir.
