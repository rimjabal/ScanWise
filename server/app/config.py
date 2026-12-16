"""Settings of the AI server.

Everything comes from environment variables, or from the file server/.env
(copy .env.example to .env). Nothing secret is written in the code.
"""

import os
from dataclasses import dataclass
from pathlib import Path

from dotenv import load_dotenv

# The "server" folder (this file is server/app/config.py).
SERVER_DIR = Path(__file__).resolve().parent.parent

# Reads server/.env if it exists. Real environment variables win.
load_dotenv(SERVER_DIR / ".env")


@dataclass(frozen=True)
class Settings:
    ollama_url: str  # where Ollama runs, e.g. http://localhost:11434
    llm_model: str  # the open-source model that writes the answers
    embed_model: str  # the open-source multilingual embedding model
    chroma_dir: str  # folder of the ChromaDB database (the indexed passages)
    knowledge_dir: str  # folder of the reference documents (server/knowledge)
    api_key: str  # shared key the app must send; empty = no key required
    top_k: int  # how many passages we give to the LLM
    min_relevance: float  # 0..1: below this, a passage is "not relevant"
    llm_timeout: float  # seconds before we give up on the LLM


def load_settings() -> Settings:
    """Reads the settings (with a default value for each one)."""
    env = os.environ.get
    return Settings(
        ollama_url=env("OLLAMA_URL", "http://localhost:11434").rstrip("/"),
        llm_model=env("LLM_MODEL", "qwen2.5:7b-instruct"),
        embed_model=env("EMBED_MODEL", "bge-m3"),
        chroma_dir=env("CHROMA_DIR", str(SERVER_DIR / "data" / "chroma")),
        knowledge_dir=env("KNOWLEDGE_DIR", str(SERVER_DIR / "knowledge")),
        api_key=env("RAG_SERVER_KEY", ""),
        top_k=int(env("TOP_K", "4")),
        min_relevance=float(env("MIN_RELEVANCE", "0.45")),
        llm_timeout=float(env("LLM_TIMEOUT", "120")),
    )
