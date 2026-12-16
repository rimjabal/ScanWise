"""Ingestion of the knowledge base (BF22), run by the team, offline.

    python ingest.py                     index new and changed documents
    python ingest.py --reset             rebuild the whole index
    python ingest.py --include-samples   also index SAMPLE files (tests only!)

It reads every .md / .txt document of server/knowledge/ (see the README
there for the format), cuts each one into passages and stores them in
ChromaDB with their metadata: source, title, organisation, date, url,
diseases, language. Documents deleted from the folder are removed from the
index. Adding or updating a document never requires changing the app.
"""

import argparse
import re
import shutil
import sys
from pathlib import Path

import yaml

LANGUAGES = {"fr", "en", "ar"}
DISEASES = ("diabetes", "hypertension", "cholesterol")
REQUIRED = ("title", "organisation", "date", "diseases", "language")
EXTENSIONS = {".md", ".txt"}

# A passage is a few paragraphs, at most about this many characters:
# small enough to be precise, big enough to keep the context.
MAX_PASSAGE_CHARS = 900


class DocumentError(Exception):
    pass


def parse_document(path: Path) -> tuple[dict, str]:
    """Splits a file into its metadata (the YAML block between the two
    "---" lines at the top) and its text."""
    content = path.read_text(encoding="utf-8").replace("\r\n", "\n")
    match = re.match(r"^---\n(.*?)\n---\n(.*)$", content, re.DOTALL)
    if not match:
        raise DocumentError("missing the metadata block (--- ... ---) at the top")
    try:
        meta = yaml.safe_load(match.group(1)) or {}
    except yaml.YAMLError as error:
        raise DocumentError(f"invalid metadata: {error}") from error
    if not isinstance(meta, dict):
        raise DocumentError("the metadata block must be 'key: value' lines")
    return meta, match.group(2).strip()


def validate(meta: dict) -> dict:
    """Checks the metadata and returns it cleaned. Raises DocumentError."""
    missing = [key for key in REQUIRED if not str(meta.get(key, "")).strip()]
    if missing:
        raise DocumentError(f"missing metadata: {', '.join(missing)}")

    language = str(meta["language"]).strip().lower()
    if language not in LANGUAGES:
        raise DocumentError(f"language must be one of {sorted(LANGUAGES)}")

    diseases = meta["diseases"]
    diseases = [diseases] if isinstance(diseases, str) else list(diseases)
    diseases = [str(d).strip().lower() for d in diseases]
    if "general" in diseases:  # "general" = concerns the three diseases
        diseases = list(DISEASES)
    unknown = [d for d in diseases if d not in DISEASES]
    if unknown or not diseases:
        raise DocumentError(f"diseases must be among {list(DISEASES)} or 'general'")

    return {
        "title": str(meta["title"]).strip(),
        "organisation": str(meta["organisation"]).strip(),
        "date": str(meta["date"]).strip(),  # YAML may read 2023-05-01 as a date
        "url": str(meta.get("url") or "").strip(),
        "language": language,
        "diseases": diseases,
        "sample": meta.get("sample") is True,
    }


def split_passages(text: str, max_chars: int = MAX_PASSAGE_CHARS) -> list[str]:
    """Cuts a text into passages: paragraphs are grouped until max_chars;
    a paragraph that is too long is cut between sentences."""
    pieces: list[str] = []
    for paragraph in re.split(r"\n\s*\n", text):
        paragraph = " ".join(paragraph.split())  # one line, single spaces
        if not paragraph:
            continue
        if len(paragraph) <= max_chars:
            pieces.append(paragraph)
            continue
        sentence_chunk = ""
        for sentence in re.split(r"(?<=[.!?؟])\s+", paragraph):
            if sentence_chunk and len(sentence_chunk) + len(sentence) + 1 > max_chars:
                pieces.append(sentence_chunk)
                sentence_chunk = sentence
            else:
                sentence_chunk = f"{sentence_chunk} {sentence}".strip()
        if sentence_chunk:
            pieces.append(sentence_chunk)

    passages: list[str] = []
    for piece in pieces:
        if passages and len(passages[-1]) + len(piece) + 2 <= max_chars:
            passages[-1] = f"{passages[-1]}\n\n{piece}"
        else:
            passages.append(piece)
    return passages


def find_documents(knowledge_dir: Path) -> list[Path]:
    """Every .md / .txt file, except the README files."""
    return sorted(
        p
        for p in knowledge_dir.rglob("*")
        if p.is_file() and p.suffix.lower() in EXTENSIONS and p.stem.upper() != "README"
    )


def ingest(kb, knowledge_dir: Path, include_samples: bool = False) -> dict:
    """Indexes the folder into the knowledge base `kb`. Returns a report."""
    report = {"indexed": [], "skipped": [], "errors": [], "removed": []}
    seen: set[str] = set()

    for path in find_documents(knowledge_dir):
        source = path.relative_to(knowledge_dir).as_posix()
        try:
            raw_meta, body = parse_document(path)
            meta = validate(raw_meta)
        except DocumentError as error:
            report["errors"].append(f"{source}: {error}")
            continue
        if meta["sample"] and not include_samples:
            report["skipped"].append(f"{source}: SAMPLE file (tests only)")
            continue
        passages = split_passages(body)
        if not passages:
            report["errors"].append(f"{source}: no text after the metadata")
            continue
        count = kb.add_document(source, passages, meta)
        seen.add(source)
        report["indexed"].append(f"{source}: {count} passage(s)")

    # A file deleted from the folder is deleted from the index too.
    # (A file with an error keeps its previous passages until it is fixed.)
    broken = {e.split(":")[0] for e in report["errors"]}
    for source in sorted(kb.sources() - seen - broken):
        kb.remove_document(source)
        report["removed"].append(source)
    return report


def main() -> int:
    parser = argparse.ArgumentParser(description="Index server/knowledge into ChromaDB.")
    parser.add_argument("--reset", action="store_true", help="delete the index and rebuild it")
    parser.add_argument(
        "--include-samples", action="store_true", help="also index SAMPLE files (tests only)"
    )
    args = parser.parse_args()

    # Imported here so that the tests can use the functions above alone.
    from app.config import load_settings
    from app.knowledge_base import KnowledgeBase
    from app.ollama_client import LlmError, OllamaClient

    settings = load_settings()
    if args.reset and Path(settings.chroma_dir).exists():
        shutil.rmtree(settings.chroma_dir)
        print(f"Index deleted: {settings.chroma_dir}")

    ollama = OllamaClient(
        settings.ollama_url, settings.llm_model, settings.embed_model, settings.llm_timeout
    )
    kb = KnowledgeBase(settings.chroma_dir, ollama.embed)
    try:
        report = ingest(kb, Path(settings.knowledge_dir), args.include_samples)
    except LlmError as error:
        print(f"ERROR: {error}. Is Ollama running, with the model '{settings.embed_model}'?")
        return 1

    for title in ("indexed", "skipped", "removed", "errors"):
        for line in report[title]:
            print(f"[{title}] {line}")
    print(f"Done: {kb.count()} passage(s) in the knowledge base.")
    return 1 if report["errors"] else 0


if __name__ == "__main__":
    sys.exit(main())
