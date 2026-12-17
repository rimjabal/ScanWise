"""The knowledge base: passages of the reference documents, indexed in ChromaDB.

Each passage is stored with:
  - its text and its vector (from the embedding model),
  - its metadata: source file, title, organisation, date, url, language,
    and the diseases it concerns.
The metadata lets us cite the source (BF12) and filter the search by
disease and by language (cahier, section 9).

ChromaDB metadata values must be simple (text, number, true/false), so a
disease list is stored as one true/false flag per disease:
    d_diabetes=True, d_hypertension=False, d_cholesterol=True
"""

import re
import threading
from collections.abc import Callable
from dataclasses import dataclass
from pathlib import Path

import chromadb
from chromadb.api.shared_system_client import SharedSystemClient
from chromadb.config import Settings as ChromaSettings

DISEASES = ("diabetes", "hypertension", "cholesterol")

# A function that turns texts into vectors (OllamaClient.embed, or a fake one in tests).
Embedder = Callable[[list[str]], list[list[float]]]


@dataclass
class Passage:
    id: str
    text: str
    source: str  # file name in server/knowledge
    title: str
    organisation: str
    date: str
    url: str
    language: str
    relevance: float  # 0..1, 1 = same meaning as the question


class KnowledgeBase:
    COLLECTION = "scanwise_knowledge"

    def __init__(self, chroma_dir: str, embed: Embedder):
        self.embed = embed
        self.chroma_dir = chroma_dir
        # The app sends /explain and /alternatives at the same time: they run
        # in parallel threads. One lock stops two threads from reopening the
        # index at once (that made ChromaDB crash with a KeyError).
        self._lock = threading.RLock()
        self._open()

    def _open(self) -> None:
        """Opens (or reopens) the index stored in chroma_dir."""
        # Forget the copy ChromaDB keeps in memory, so a reopen reads the disk.
        SharedSystemClient.clear_system_cache()
        # anonymized_telemetry=False: ChromaDB sends nothing outside.
        client = chromadb.PersistentClient(
            path=self.chroma_dir, settings=ChromaSettings(anonymized_telemetry=False)
        )
        # Cosine distance: 0 = same direction (same meaning), 1 = unrelated.
        # embedding_function=None: we always give the vectors ourselves.
        self.collection = client.get_or_create_collection(
            self.COLLECTION,
            configuration={"hnsw": {"space": "cosine"}},
            embedding_function=None,
        )
        # Read the date AFTER opening: opening writes to the file itself, and
        # reading it before made every request reopen the index.
        self._opened_at = self._disk_stamp()

    def _disk_stamp(self) -> float:
        """When the index on disk was last written (0 if not created yet)."""
        database = Path(self.chroma_dir) / "chroma.sqlite3"
        return database.stat().st_mtime if database.exists() else 0.0

    def refresh(self) -> None:
        """`python ingest.py` runs in another program while the server is
        running. ChromaDB doesn't notice what another program wrote, so the
        server reopens the index when the file on disk changed."""
        with self._lock:
            if self._disk_stamp() != self._opened_at:
                self._open()

    def count(self) -> int:
        with self._lock:
            return self.collection.count()

    def sources(self) -> set[str]:
        """The source files that have passages in the base."""
        metadatas = self.collection.get(include=["metadatas"])["metadatas"] or []
        return {m["source"] for m in metadatas}

    def add_document(self, source: str, passages: list[str], meta: dict) -> int:
        """Indexes one document. Its old passages are removed first, so
        running the ingestion again UPDATES the document (BF22)."""
        self.remove_document(source)
        if not passages:
            return 0
        diseases = meta["diseases"]
        metadata = {
            "source": source,
            "title": meta["title"],
            "organisation": meta["organisation"],
            "date": meta["date"],
            "url": meta.get("url", ""),
            "language": meta["language"],
            "diseases": ",".join(diseases),
            **{f"d_{d}": d in diseases for d in DISEASES},
        }
        self.collection.add(
            ids=[f"{source}#{i}" for i in range(len(passages))],
            documents=passages,
            embeddings=self.embed(passages),
            metadatas=[metadata] * len(passages),
        )
        return len(passages)

    def remove_document(self, source: str) -> None:
        self.collection.delete(where={"source": source})

    def search(
        self,
        query: str,
        diseases: list[str],
        language: str,
        top_k: int,
        min_relevance: float,
    ) -> list[Passage]:
        """The most relevant passages for this query.

        1. Only passages about the user's diseases (all three if none given).
        2. Passages in the user's language first; if there are none,
           passages in any language (the LLM answers in the user's language).
        3. Passages below `min_relevance` are dropped: an empty list means
           "the knowledge base does not know", and the server says so.
        """
        vector = self.embed([query])[0]
        with self._lock:
            # 3x more candidates by meaning, then reranked with the words
            # they share with the query (hybrid search).
            candidates = self._search(vector, diseases, language, top_k * 3, min_relevance)
        return rerank(query, candidates, top_k)

    def _search(
        self,
        vector: list[float],
        diseases: list[str],
        language: str,
        top_k: int,
        min_relevance: float,
    ) -> list[Passage]:
        """search() once the vector is ready. Runs under the lock, so the
        index can't be reopened in the middle of a query."""
        self.refresh()
        if self.count() == 0:
            return []
        disease_filter = _disease_filter(diseases)
        for language_filter in ({"language": language}, None):
            where = _combine(disease_filter, language_filter)
            passages = self._query(vector, where, top_k)
            relevant = [p for p in passages if p.relevance >= min_relevance]
            if relevant:
                return relevant
        return []

    def _query(self, vector: list[float], where: dict | None, top_k: int) -> list[Passage]:
        result = self.collection.query(
            query_embeddings=[vector],
            n_results=top_k,
            where=where,
            include=["documents", "metadatas", "distances"],
        )
        passages = []
        for pid, text, meta, distance in zip(
            result["ids"][0],
            result["documents"][0],
            result["metadatas"][0],
            result["distances"][0],
        ):
            passages.append(
                Passage(
                    id=pid,
                    text=text,
                    source=meta["source"],
                    title=meta["title"],
                    organisation=meta["organisation"],
                    date=meta["date"],
                    url=meta.get("url", ""),
                    language=meta["language"],
                    # cosine distance 0..2 -> relevance 1..-1
                    relevance=round(1 - distance, 4),
                )
            )
        return passages


# Words that say nothing about the topic of a question.
_STOPWORDS = set(
    "pour dans avec sans plus moins tres est sont peux puis faire quel quelle quels quelles "
    "comment combien pourquoi quand cette votre notre leur elle elles nous vous what which "
    "with without that this have does should could would about from your much many when "
    "there their they them then than".split()
)
KEYWORD_WEIGHT = 0.15  # a passage with every keyword gains 0.15 relevance
MAX_PER_SOURCE = 2  # answers combine several documents


def _keywords(text: str) -> set[str]:
    words = re.findall(r"[a-zà-ÿ]{4,}", text.lower())
    # "sugars" and "sugar" count as the same word.
    return {w.rstrip("s") for w in words if w not in _STOPWORDS}


def rerank(query: str, candidates: list[Passage], top_k: int) -> list[Passage]:
    """Keeps the best top_k passages: meaning (relevance) + shared keywords,
    at most MAX_PER_SOURCE from the same document."""
    keywords = _keywords(query)

    def score(p: Passage) -> float:
        if not keywords:
            return p.relevance
        shared = len(keywords & _keywords(p.text))
        return p.relevance + KEYWORD_WEIGHT * shared / len(keywords)

    ranked = sorted(candidates, key=score, reverse=True)
    chosen, per_source = [], {}
    for p in ranked:
        if per_source.get(p.source, 0) < MAX_PER_SOURCE:
            chosen.append(p)
            per_source[p.source] = per_source.get(p.source, 0) + 1
    # Not enough different documents: fill with the next best ones.
    chosen += [p for p in ranked if p not in chosen]
    return chosen[:top_k]


def _disease_filter(diseases: list[str]) -> dict | None:
    """{"d_diabetes": True} or {"$or": [...]} for several diseases."""
    conditions = [{f"d_{d}": True} for d in dict.fromkeys(diseases) if d in DISEASES]
    if not conditions:
        return None  # no disease in the profile: all passages
    return conditions[0] if len(conditions) == 1 else {"$or": conditions}


def _combine(a: dict | None, b: dict | None) -> dict | None:
    """ChromaDB wants "$and" to join two conditions."""
    if a and b:
        return {"$and": [a, b]}
    return a or b
