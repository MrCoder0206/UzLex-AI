# UzLex AI arxitekturasi

## Umumiy ko‘rinish

```mermaid
flowchart LR
  Mobile[Flutter Android ilovasi] -->|HTTPS, /api/v1| API[FastAPI]
  Mobile --> Local[(SQLite: kelajakdagi offline ma'lumotlar)]
  Mobile --> Settings[Riverpod: joriy ishga tushirishdagi UI sozlamalari]
  API --> Services[Services]
  Services -. kelajakdagi retrieval .-> Corpus[(Konstitutsiya korpusi / SQLite FTS5)]
  Services -. kelajakdagi generatsiya .-> Gemini[Gemini API]
```

## Mobile qatlamlari

- `app/`: Material 3 app shell, GoRouter marshrutlari va rang/typography mavzulari.
- `core/`: API manzili, Dio client, xatoliklar, SQLite boshlang‘ich abstraksiyasi va umumiy vositalar.
- `features/`: `assistant`, `constitution`, `saved`, `settings` mustaqil feature’lari. Har birida keyinchalik presentation/application/data/domain qatlamlari zaruratga qarab qo‘shiladi.
- `assets/`: rasm, ikonka va shriftlar uchun kataloglar.

GoRouter `StatefulShellRoute.indexedStack` orqali to‘rtta bo‘lim holatini tablar orasida saqlaydi. Riverpod mavzu va tilni ishga tushirish davomida boshqaradi; bu tanlovlar hozircha diskka yozilmaydi. Chat savollari ham faqat xotirada ko‘rsatiladi, serverga yuborilmaydi. Rasmiy Konstitutsiya matni ilovaga ulanmagani uchun bo‘lim/modda ekranlari buni ochiq ko‘rsatadi. `sqflite` va `shared_preferences` keyingi offline ma’lumotlar bosqichiga ajratilgan.

## Backend qatlamlari

- `api/v1`: versiyalangan HTTP yo‘llari; hozircha faqat health endpoint.
- `schemas`: Pydantic javob modellari.
- `core`: Pydantic Settings, logging va xavfsiz xatolik asoslari.
- `services`: biznes logikasi uchun joy.
- `repositories`: keyingi ma’lumot manbalari uchun joy; hozir DB ulanishi yo‘q.

Konfiguratsiya `.env` va muhit o‘zgaruvchilaridan olinadi. CORS originlari sozlanadi. Gemini kaliti backendda qoladi. Keyin RAG pipeline `services/` ichida, ingestion vositalari alohida backend modulida, SQLite FTS5 indeksi repository/data qatlamida qo‘shilishi mumkin. `lex.txt` asl korpus manbai sifatida saqlanadi va 1-bosqichda o‘qib o‘zgartirilmaydi.

## Aloqa

Mobil klient Dio orqali `/api/v1` prefiksidan foydalanadi. Mahalliy Android emulator hostdagi backendga `http://10.0.2.2:8000` orqali murojaat qiladi; production bazaviy URL build konfiguratsiyasidan berilishi rejalashtirilgan. Haqiqiy deployment HTTPS talab qiladi.
