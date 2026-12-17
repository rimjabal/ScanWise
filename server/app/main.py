"""The API of the AI server (FastAPI). Start it with:

    uvicorn app.main:app --host 0.0.0.0 --port 8000

Endpoints (all answers are JSON with "status", "text" and "sources"):
    GET  /health        is the server up? is Ollama up? how many passages?
    POST /explain       why a product suits the user's diseases or not (BF11)
    POST /chat          nutrition question, product optional (BF13)
    POST /alternatives  healthier foods instead of a product (BF14)
    POST /meal-plan     a 1-day meal plan (BF17)

If RAG_SERVER_KEY is set, the app must send it in the "X-API-Key" header.
If the LLM is down or too slow, the answer is HTTP 503: the app then shows
"AI unavailable" and keeps the scores it computed itself (BF23).
"""

import secrets
import threading
from collections.abc import Callable

from fastapi import Depends, FastAPI, Header, HTTPException

from .config import Settings, load_settings
from .knowledge_base import KnowledgeBase
from .ollama_client import LlmError, OllamaClient
from .pipeline import RagPipeline
from .schemas import (
    AlternativesRequest,
    AlternativesResponse,
    ChatRequest,
    ChatResponse,
    ExplainRequest,
    ExplainResponse,
    MealPlanRequest,
    MealPlanResponse,
)


def build_pipeline(settings: Settings) -> tuple[RagPipeline, OllamaClient]:
    """The real pipeline: ChromaDB + Ollama."""
    ollama = OllamaClient(
        settings.ollama_url, settings.llm_model, settings.embed_model, settings.llm_timeout
    )
    kb = KnowledgeBase(settings.chroma_dir, ollama.embed)
    pipeline = RagPipeline(kb, ollama.chat_json, settings.top_k, settings.min_relevance)
    return pipeline, ollama


def create_app(
    settings: Settings | None = None,
    pipeline: RagPipeline | None = None,
    llm_is_up: Callable[[], bool] | None = None,
) -> FastAPI:
    """Tests give their own pipeline (fake LLM); otherwise the real one is
    built at the first request, so importing this file opens nothing."""
    settings = settings or load_settings()
    app = FastAPI(title="ScanWise AI server", version="1.0")
    state: dict = {"pipeline": pipeline, "llm_is_up": llm_is_up}
    # The app sends /explain and /alternatives together: without this lock,
    # the first two requests each built a pipeline, and the two ChromaDB
    # clients crashed each other.
    building = threading.Lock()

    def get_pipeline() -> RagPipeline:
        with building:
            if state["pipeline"] is None:
                state["pipeline"], ollama = build_pipeline(settings)
                state["llm_is_up"] = ollama.is_up
        return state["pipeline"]

    def check_key(x_api_key: str | None = Header(default=None)) -> None:
        # compare_digest: same time whatever the key, so it can't be guessed.
        if settings.api_key and not secrets.compare_digest(x_api_key or "", settings.api_key):
            raise HTTPException(status_code=401, detail="Invalid API key")

    def run(task: Callable, request):
        try:
            return task(request)
        except LlmError:
            raise HTTPException(status_code=503, detail="AI model unavailable") from None

    @app.get("/health")
    def health():
        p = get_pipeline()
        llm_up = state["llm_is_up"]() if state["llm_is_up"] else False
        return {
            "status": "ok",
            "llm": llm_up,
            "model": settings.llm_model,
            "passages": p.kb.count(),
        }

    protected = [Depends(check_key)]

    @app.post("/explain", response_model=ExplainResponse, dependencies=protected)
    def explain(request: ExplainRequest):
        return run(get_pipeline().explain, request)

    @app.post("/chat", response_model=ChatResponse, dependencies=protected)
    def chat(request: ChatRequest):
        return run(get_pipeline().chat, request)

    @app.post("/alternatives", response_model=AlternativesResponse, dependencies=protected)
    def alternatives(request: AlternativesRequest):
        return run(get_pipeline().alternatives, request)

    @app.post("/meal-plan", response_model=MealPlanResponse, dependencies=protected)
    def meal_plan(request: MealPlanRequest):
        return run(get_pipeline().meal_plan, request)

    return app


# Used by "uvicorn app.main:app".
app = create_app()
