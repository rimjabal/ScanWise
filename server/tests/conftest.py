"""Shared test helpers. No test needs Ollama or a real model:

- fake_embed: a tiny "bag of words" embedder. Two texts sharing words get
  close vectors, which is enough to test the retrieval logic.
- FakeLlm: returns prepared JSON answers and remembers the prompts.
The passages used in the tests are placeholders, not medical content.
"""

import hashlib
import math
import re

import pytest

from app.knowledge_base import KnowledgeBase
from app.prompts import SYSTEM_CHECK, SYSTEM_REWRITE

DIMENSIONS = 256


def fake_embed(texts: list[str]) -> list[list[float]]:
    vectors = []
    for text in texts:
        vector = [0.0] * DIMENSIONS
        for word in re.findall(r"\w+", text.lower()):
            index = int(hashlib.md5(word.encode()).hexdigest(), 16) % DIMENSIONS
            vector[index] += 1.0
        norm = math.sqrt(sum(v * v for v in vector)) or 1.0
        vectors.append([v / norm for v in vector])
    return vectors


class FakeLlm:
    def __init__(self, *answers: dict):
        self.answers = list(answers)
        self.prompts: list[str] = []
        self.wrong: list[int] = []  # what the second reading answers
        self.meaning: dict = {}  # what the rewriting of the question answers

    def __call__(self, system: str, prompt: str, temperature: float = 0.2) -> dict:
        if system == SYSTEM_REWRITE:
            return self.meaning
        if system == SYSTEM_CHECK:
            wrong, self.wrong = self.wrong, []
            return {"wrong": wrong}
        self.prompts.append(prompt)
        if not self.answers:
            raise AssertionError("The LLM was called more times than expected")
        answer = self.answers.pop(0)
        if isinstance(answer, Exception):
            raise answer
        return answer


def meta(diseases, language="en", title="Test doc", organisation="Test org"):
    return {
        "title": title,
        "organisation": organisation,
        "date": "2026",
        "url": "",
        "diseases": diseases,
        "language": language,
    }


@pytest.fixture
def kb(tmp_path):
    return KnowledgeBase(str(tmp_path / "chroma"), fake_embed)


@pytest.fixture
def filled_kb(kb):
    """Three placeholder documents, one per disease (and one in French)."""
    kb.add_document("alpha.md", ["placeholder alpha sugar text for tests"], meta(["diabetes"], title="Alpha"))
    kb.add_document("beta.md", ["placeholder beta salt text for tests"], meta(["hypertension"], title="Beta"))
    kb.add_document(
        "gamma.md", ["texte gamma graisses pour les tests"], meta(["cholesterol"], "fr", title="Gamma")
    )
    return kb
