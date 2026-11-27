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

## Konstitutsiya ma’lumotlar qatlami (Phase 3)

Konstitutsiyaning asl manbasi root’dagi `lex.txt`; `tools/constitution_parser.py` uni UTF-8 sifatida o‘qib, `data/constitution/constitution.json` hierarxik datasetini yaratadi. Parser sarlavha, bo‘lim, bob va modda headinglarini manba satrlaridan ajratadi, lekin modda matnidagi satrlar, tinish belgilari va Unicode apostroflarini o‘zgartirmaydi. `schema.json` strukturani belgilaydi; `validation-report.json` manba checksumini, sanog‘ini, Schema natijasini va ajratilgan separatorlardan tashqari matnning aynan qayta tiklanishini qayd etadi.

```text
lex.txt
   |
   v
Constitution Parser
   |
   v
Structural Validation
   |
   v
constitution.json
   |
   +--> Future SQLite Import
   +--> Future Backend Retrieval / RAG
```

Hozirgi bosqichda dataset yaratish va validatsiya bor. Flutter UI importi, SQLite, offline qidiruv, backend retrieval va RAG keyingi bosqichlardir; ilova ularga ulanmagan.
