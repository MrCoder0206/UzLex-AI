# UzLex AI — Flutter Mobile App

Oʻzbekiston Respublikasi Konstitutsiyasi uchun oflayn oʻqish va FastAPI + Gemini RAG AI yordamchisi Android ilovasi.

---

## 1. Talablar

- Flutter SDK (`>=3.9.0`)
- Android SDK / Emulator yoki USB debugging yoqilgan Android qurilma
- AI Assistant ishlashi uchun ishlayotgan UzLex AI FastAPI backend (`backend/`)

> **Xavfsizlik:** Gemini API kaliti yoki boshqa backend secretlari **hech qachon** Flutter kodiga yozilmaydi. Barcha AI soʻrovlari FastAPI backend orqali bajariladi.

---

## 2. Backend manzilini (`API_BASE_URL`) sozlash

Backend manzili `--dart-define=API_BASE_URL=...` orqali beriladi (`UZLEX_API_BASE_URL` ham qoʻllab-quvvatlanadi):

| Muhit | Tavsiya etilgan `API_BASE_URL` | Izoh |
|---|---|---|
| **Android Emulator** | `http://10.0.2.2:8000` | Standart qiymat (`--dart-define` berilmasa shu ishlatiladi) |
| **Fizik Android telefon (USB / Wi-Fi)** | `http://<KOMPYUTER_LAN_IP>:8000` | `localhost` va `10.0.2.2` fizik telefonda ishlamaydi! Kompyuter va telefon bitta Wi-Fi tarmoqda boʻlishi kerak |
| **Production** | `https://api.example.com` | Production da faqat HTTPS ishlatiladi |

### Fizik qurilma uchun backendni ishga tushirish

Fizik telefon ulanishi uchun backend `0.0.0.0` hostida tinglashi kerak:

```bash
cd backend
.venv/bin/uvicorn app.main:app --host 0.0.0.0 --port 8000
```

---

## 3. Ilovani ishga tushirish

```bash
cd mobile
flutter pub get
```

**Android Emulator da:**
```bash
flutter run
```

**Fizik Android qurilmada (masalan, Redmi Note 12):**
```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000
```

*(Shu bilan birga, USB orqali ulangan qurilmada `adb reverse tcp:8000 tcp:8000` ishlatilsa, `http://127.0.0.1:8000` orqali ham ulanish mumkin.)*

---

## 4. Debug APK yaratish

```bash
cd mobile
flutter build apk --debug --dart-define=API_BASE_URL=http://<LAN_IP>:8000
```

Yaratilgan APK manzili:
`mobile/build/app/outputs/flutter-apk/app-debug.apk`

---

## 5. Tekshiruv va testlar

```bash
cd mobile
flutter analyze
flutter test
```
