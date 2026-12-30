# ScanWise AI server

The AI part of ScanWise. It runs on a machine of the team (not on the phone, not at an AI
provider) and answers **only** from a validated knowledge base, citing its sources.

```
app ──► 1. API (FastAPI) ──► 2. Retrieval (ChromaDB) ──► 3. Local LLM (Ollama) ──► 4. Guardrails ──► answer + sources
                                   ▲
           server/knowledge/ ──► ingest.py (offline: split + index the documents)
```

- **Scores and allergy alerts are never computed here.** The phone computes them with coded
  rules; the server only explains them.
- **Guardrails** (`app/guardrails.py`, plain rules with tests): diagnosis, medication, dose and
  other diseases are refused and sent to a doctor; an answer must cite at least one passage of
  the knowledge base; if no relevant passage exists, the server says so; suggestions that
  contain one of the user's allergens are removed.
- **Privacy:** the app sends only the diseases, allergies, diets, language and the product.
  Nothing leaves the machine: Ollama and ChromaDB run locally (ChromaDB telemetry is off).

## 1. Install (Windows)

Requirements: **Python 3.12 or newer** (tested with 3.14) and **[Ollama](https://ollama.com/download)**.
A GPU with 8 GB (for example an RTX 4060) runs the default model comfortably; without a GPU,
use the smaller model (see step 2).

```powershell
cd server
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements-dev.txt
copy .env.example .env
```

If PowerShell refuses to run `Activate.ps1`, run once:
`Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`.

## 2. Download the models (once)

```powershell
ollama pull qwen2.5:7b-instruct   # writes the answers (about 4.7 GB)
ollama pull bge-m3                # multilingual embeddings FR/EN/AR (about 1.2 GB)
```

On a machine without a GPU, use `qwen2.5:3b` (about 2 GB) and set `LLM_MODEL=qwen2.5:3b` in
`.env`. Every setting is explained in `.env.example`.

## 3. Index the knowledge base

Put the reference documents in `server/knowledge/` (format: [knowledge/README.md](knowledge/README.md)),
then:

```powershell
python ingest.py
```

Run it again after adding, changing or deleting a document. `python ingest.py --reset`
rebuilds everything. The index is stored in `server/data/chroma/` (not committed).

The file `knowledge/SAMPLE_test_only.md` is a test fixture, not medical content: it is skipped
unless you pass `--include-samples`. **Never** use that option for the real server.

## 4. Run the server

```powershell
uvicorn app.main:app --host 0.0.0.0 --port 8000
```

- Check it: open http://localhost:8000/health → `{"status": "ok", "llm": true, "passages": …}`.
- Interactive docs of every endpoint: http://localhost:8000/docs
- `--host 0.0.0.0` lets a phone on the same Wi-Fi reach it at `http://<PC address>:8000`
  (find the address with `ipconfig`). The first time, allow Python in the Windows firewall
  for **private** networks.
- Optional: set `RAG_SERVER_KEY` in `.env` (and the same value in the app's `.env`) so that
  only the app can call the server.

## 5. Run the tests

```powershell
python -m pytest
```

The tests use a fake LLM and a fake embedder, so they need neither Ollama nor the models.
They cover the guardrails, the ingestion, the retrieval and every endpoint.

### Test the answers of the real model

`eval/questions.py` holds 38 real questions (analysis, "can I eat it once a week?", general
questions, refusals) with what a good answer must contain. With the server running:

```powershell
.venv\Scripts\python.exe eval\run_eval.py
```

`eval/user_questions.py` holds 75 more, written like real users write them (short, misspelled,
follow-ups, English, Arabic, darija): `eval\run_users.py http://127.0.0.1:8000`.

Each answer is printed with `OK` or `BAD` and the reason. Run it after changing a prompt, a
document or a setting, and compare the total with the previous run.

## Endpoints

Every answer is JSON with `status`, `text` and `sources`:

| `status` | Meaning |
|---|---|
| `ok` | A normal answer, with at least one source. |
| `refused` | Diagnosis, medication, dose or out-of-scope question; `text` says to ask a doctor. |
| `no_source` | No relevant passage in the knowledge base; `text` says so. |
| `unsafe` | Every suggestion contained one of the user's allergens; nothing is shown. |

| Endpoint | Body | Extra fields in the answer |
|---|---|---|
| `GET /health` | – | `llm`, `model`, `passages` |
| `POST /explain` | `profile`, `product` | `positives`, `cautions` |
| `POST /chat` | `profile`, `question`, `history`, optional `product` | – |
| `POST /alternatives` | `profile`, `product` | `alternatives` (`name`, `why`) |
| `POST /meal-plan` | `profile`, `targets` (`kcal`, `protein`, `carbs`, `fat`) | `title`, `meals` |

Example:

```json
POST /chat
{
  "profile": {"diseases": ["diabetes"], "allergies": ["eggs"], "diets": ["halal"], "language": "fr"},
  "question": "Puis-je manger des dattes ?",
  "history": []
}
```

```json
{
  "status": "ok",
  "text": "…",
  "sources": [{"title": "…", "organisation": "…", "date": "…", "url": "…"}]
}
```

`diseases` accepts `diabetes`, `hypertension` and `cholesterol` only. If Ollama is down or
slower than `LLM_TIMEOUT`, the server answers **HTTP 503** and the app shows "AI unavailable"
while scores and alerts keep working.

## Tuning

- **Off-topic questions get answers** → raise `MIN_RELEVANCE` (for example 0.5).
- **Good questions get "no information found"** → lower `MIN_RELEVANCE`, or add a document
  that covers the topic.
- **Answers too slow** → a smaller model (`qwen2.5:3b`), or fewer passages (`TOP_K=3`).

## Files

| File | Role |
|---|---|
| `app/main.py` | FastAPI endpoints, API key, 503 when the LLM is down |
| `app/pipeline.py` | The four steps for each endpoint |
| `app/knowledge_base.py` | ChromaDB: store and search passages by disease and language |
| `app/ollama_client.py` | Calls to Ollama (embeddings and JSON answers) |
| `app/guardrails.py` | Refusals, required sources, allergen and medication checks |
| `app/prompts.py` | The instructions given to the model |
| `app/portions.py` | Grams per portion and share of the WHO daily limits, computed by the code |
| `app/schemas.py` | The JSON shapes (requests and answers) |
| `app/config.py` | Settings from `.env` |
| `ingest.py` | Indexes `knowledge/` |
| `tests/` | pytest tests |
| `eval/` | Test questions for the real model (`run_eval.py`) |
