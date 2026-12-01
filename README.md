# NAU Graduate Policy Assistant

A Flutter mobile app that answers graduate students' questions about North American University
(NAU) academic policy, grounded in the 2026-27 Academic Catalog with a citation for every claim.
Built as an M.S. Computer Science capstone (software engineering concentration).

## How it works

```
Catalog PDF → extract + clean → section / calendar-aware chunks (259)
            → embeddings (all-MiniLM-L6-v2) in ChromaDB + stemmed BM25
Question    → hybrid retrieval (reciprocal rank fusion, top 5)
            → LLM answer that cites passages as [n]
            → safeguards: refusal checks, date verification against cited sources
            → FastAPI /ask → Flutter app (answer + section and page citations)
```

- **LLM providers** (switch with `LLM_PROVIDER` in `backend/.env`): Claude Haiku 4.5 (hosted API)
  or Qwen 2.5 14B via Ollama (self-hosted). Both run at temperature 0.
- **Refusal:** the system says "I couldn't find this in the NAU catalog" instead of guessing when
  retrieval is weak, the model finds no answer in the passages, or a date can't be verified.

## Repository layout

| Path | Contents |
|---|---|
| `backend/rag/` | ingestion, chunking, retrieval, generation, safeguards, evaluation |
| `backend/app/` | FastAPI app (`/ask`, `/health`) |
| `backend/scripts/` | pipeline steps and `evaluate.py` |
| `backend/tests/` | safeguard unit tests |
| `data/raw/` | source catalog PDF and manifest |
| `eval/` | evaluation datasets (`full.jsonl`: 76 questions) |
| `docs/` | evaluation results |
| `mobile/` | Flutter app |

## Run the backend

### With Docker
```
cp backend/.env.example backend/.env    # add ANTHROPIC_API_KEY
docker compose up --build               # API on http://localhost:8000
curl -X POST localhost:8000/ask -H "Content-Type: application/json" \
     -d '{"question": "How many credits do graduate students need to be full-time?"}'
```
For the self-hosted model, set `LLM_PROVIDER=ollama` and `OLLAMA_MODEL=qwen2.5:14b` in `backend/.env`.
On a Mac, run Ollama natively (it uses the Apple GPU); the container reaches it automatically.
On a Linux server, see the comments in `docker-compose.yml` to run Ollama as a container too.

### Without Docker (Python 3.10+)
```
cd backend
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env                    # add ANTHROPIC_API_KEY
python -m scripts.extract && python -m scripts.clean && python -m scripts.chunk && python -m scripts.build_index
uvicorn app.main:app --reload
```

## Run the app
```
cd mobile
flutter pub get
flutter run
```
The app calls `http://localhost:8000` (iOS simulator) or `http://10.0.2.2:8000` (Android emulator).

## Evaluate
```
cd backend
python -m pytest -q tests
python -m scripts.evaluate full.jsonl
LLM_PROVIDER=ollama OLLAMA_MODEL=qwen2.5:14b python -m scripts.evaluate full.jsonl
```

### Results (76 questions: 63 answerable, 13 unanswerable)

| | Claude Haiku 4.5 | Qwen 2.5 14B |
|---|---|---|
| Correct answers (after manual review) | 62/63 (98.4%) | 59/63 (93.7%) |
| Wrong facts stated | 0 | 1 |
| Unanswerable questions handled safely | 13/13 | 13/13 |
| Recall@5 / MRR | 0.984 / 0.751 | same retrieval |
| Average answer time | 1.1 s | 8.1 s |

Full per-question results are in `docs/`.

## Limitations
- Covers the 2026-27 catalog and graduate policies only. Some catalog dates conflict
  (e.g., graduation application deadlines in the calendar vs. the Graduation Policy); the
  assistant cites its source, but students should confirm deadlines with the Registrar.
- Not an official NAU service.
