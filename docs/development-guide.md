# Linux ishlab chiqish qo‘llanmasi

## Muhitni tayyorlash

Flutter stable SDK, Android Studio/Android SDK va JDK 17 o‘rnating. `flutter doctor` xabarlaridagi Android litsenziyalarini qabul qiling. Python 3.11+ o‘rnating.

## Backend

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -e '.[dev]'
cp .env.example .env
uvicorn app.main:app --reload
```

`GET http://127.0.0.1:8000/api/v1/health` health tekshiruvi. Testlar: `python -m pytest`.

## Konstitutsiya datasetini yaratish

Repository root’dan quyidagilarni bajaring:

```bash
python3 -m pip install -r data/constitution/requirements.txt
python3 tools/constitution_parser.py
python3 -m unittest discover -s tests -v
```

Parser faqat root’dagi `lex.txt`ni o‘qiydi va `data/constitution/constitution.json` hamda `validation-report.json`ni qayta yaratadi. JSON Schema `data/constitution/schema.json` orqali tekshiriladi. Parser/testlar Flutter, backend xizmatlari yoki tarmoqqa bog‘liq emas; natijalar `data/constitution/README.md`da hujjatlashtirilgan. Dataset hozircha Flutter yoki backend tomonidan import qilinmaydi.

## Android ilova

```bash
cd mobile
flutter pub get
flutter gen-l10n
python3 tool/patch_l10n_delegates.py
dart format lib test
flutter analyze
flutter test
flutter build apk --debug
flutter run
```

Loyiha Flutter 3.50.1 va u bilan keladigan Dart 3.14.0 bilan tekshiriladi. Flutter 3.50.1 `gen-l10n` hali generated convenience delegate ro‘yxatida deprecated `flutter_localizations` Material/Cupertino eksportlarini ishlatadi. Ilovaning `MaterialApp.router` konfiguratsiyasi esa `material_ui` va `cupertino_ui` delegate’larini bevosita va aniq ro‘yxatlaydi. Generatorning hozirgi sozlamalarida convenience ro‘yxatini o‘chirib qo‘yish opsiyasi yo‘qligi sababli, `tool/patch_l10n_delegates.py` faqat generated `app_localizations.dart` faylining aniq importlarini o‘zgartiradi. U kutilgan patternlar yagona bo‘lmasa xato beradi va faylni atomar yangilaydi.

Har bir `flutter gen-l10n` buyrug‘idan keyin patch utilitasini ishga tushiring. Build ham lokalizatsiya faylini qayta yaratishi mumkin; shuning uchun builddan keyin analyze/test bajariladigan workflow’da patchni yana ishga tushiring. `app_localizations.dart` va `app_localizations_*.dart` fayllari `.arb` fayllaridan generatsiya qilinadi — ularni qo‘lda tahrirlamang.

Yangi tarjima qo‘shish uchun `lib/l10n/app_uz.arb`, `lib/l10n/app_ru.arb` va `lib/l10n/app_en.arb` fayllariga bir xil key qo‘shib, keyin `flutter gen-l10n` va patch utilitasini bajaring. Generator sinxron Dart fayllarini yaratadi.

Kod tekshiruvining tartibi: `dart format lib test`, `flutter analyze`, `flutter test`, `flutter build apk --debug`. Debug APK `build/app/outputs/flutter-apk/app-debug.apk` manzilida yaratiladi. Constitution reader ma’lumoti `../data/constitution/constitution.json` app assetidan olinadi; Flutter ichida JSON nusxasi yaratilmaydi. SQLite schema v2 preamble va dataset metadata jadvallarini o‘z ichiga oladi. Linux testlarida `sqflite_common_ffi` ishlatiladi; Android qurilmada `sqflite` native SQLite’dan foydalanadi.

Debug APK: `flutter build apk --debug`. Flutter SDK yo‘q bo‘lsa, bu buyruqlarni bajarish uchun SDK o‘rnatilishi kerak. Android emulator uchun backend URL `http://10.0.2.2:8000`; jismoniy qurilmada host kompyuterning LAN IP manzilini `ApiConfig.baseUrl` orqali belgilang.

## Xavfsizlik

Haqiqiy kalitlarni `.env`ga kiriting, `.env` Git’da kuzatilmaydi. `.env.example` faqat bo‘sh yoki namunaviy qiymatlar uchun. Gemini kalitini mobile konfiguratsiyasiga joylamang. Production’da HTTPS ishlating.
