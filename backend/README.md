# UzLex AI Backend

FastAPI poydevori. Python 3.11+ talab qilinadi.

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -e '.[dev]'
cp .env.example .env
uvicorn app.main:app --reload
```

Health: `GET /api/v1/health`; Swagger: `/docs`. Test: `python -m pytest`. Gemini/RAG ushbu bosqichda ataylab amalga oshirilmagan.
