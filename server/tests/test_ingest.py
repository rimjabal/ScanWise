"""Ingestion of the documents (BF22)."""

from pathlib import Path

import pytest

import ingest
from app.config import SERVER_DIR

HEADER = """---
title: Placeholder document
organisation: Test org
date: 2026-01-15
url: https://example.org/doc
diseases: [diabetes, cholesterol]
language: fr
---
"""


def write(folder: Path, name: str, content: str) -> Path:
    path = folder / name
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")
    return path


def test_metadata_and_text_are_read(tmp_path):
    path = write(tmp_path, "doc.md", HEADER + "Paragraphe un.\n\nParagraphe deux.\n")
    meta, body = ingest.parse_document(path)
    clean = ingest.validate(meta)
    assert clean["title"] == "Placeholder document"
    assert clean["date"] == "2026-01-15"  # read as a date by YAML, stored as text
    assert clean["diseases"] == ["diabetes", "cholesterol"]
    assert clean["language"] == "fr"
    assert body.startswith("Paragraphe un.")


def test_general_means_the_three_diseases():
    clean = ingest.validate({**_meta(), "diseases": "general"})
    assert clean["diseases"] == ["diabetes", "hypertension", "cholesterol"]


@pytest.mark.parametrize("change, error", [
    ({"title": ""}, "missing metadata: title"),
    ({"language": "de"}, "language"),
    ({"diseases": ["cancer"]}, "diseases"),
])
def test_bad_metadata_is_rejected(change, error):
    with pytest.raises(ingest.DocumentError, match=error):
        ingest.validate({**_meta(), **change})


def test_file_without_metadata_is_rejected(tmp_path):
    path = write(tmp_path, "doc.md", "Just text.")
    with pytest.raises(ingest.DocumentError):
        ingest.parse_document(path)


def test_passages_respect_the_size_limit():
    text = "\n\n".join(f"Phrase numéro {i}. Encore une phrase." for i in range(60))
    passages = ingest.split_passages(text, max_chars=200)
    assert len(passages) > 1
    assert all(len(p) <= 200 for p in passages)
    # Nothing is lost.
    assert sum(p.count("Phrase numéro") for p in passages) == 60


def test_long_paragraph_is_cut_between_sentences():
    paragraph = " ".join(f"Sentence {i} ends here." for i in range(40))
    passages = ingest.split_passages(paragraph, max_chars=100)
    assert all(p.endswith(".") for p in passages)


def test_folder_is_indexed_with_metadata(tmp_path, kb):
    write(tmp_path, "a.md", HEADER + "Texte A.\n")
    write(tmp_path, "sub/b.txt", HEADER + "Texte B.\n")
    write(tmp_path, "README.md", "Not a document.")
    report = ingest.ingest(kb, tmp_path)
    assert len(report["indexed"]) == 2
    assert report["errors"] == []
    assert kb.sources() == {"a.md", "sub/b.txt"}

    stored = kb.collection.get(include=["metadatas"])["metadatas"][0]
    assert stored["organisation"] == "Test org"
    assert stored["d_diabetes"] is True
    assert stored["d_hypertension"] is False


def test_running_again_updates_without_duplicates(tmp_path, kb):
    path = write(tmp_path, "a.md", HEADER + "Ancien texte.\n\n" + "x " * 600)
    ingest.ingest(kb, tmp_path)
    first = kb.count()
    path.write_text(HEADER + "Nouveau texte.\n", encoding="utf-8")
    ingest.ingest(kb, tmp_path)
    assert kb.count() < first
    texts = kb.collection.get(include=["documents"])["documents"]
    assert texts == ["Nouveau texte."]


def test_deleted_file_is_removed_from_the_index(tmp_path, kb):
    path = write(tmp_path, "a.md", HEADER + "Texte A.\n")
    write(tmp_path, "b.md", HEADER + "Texte B.\n")
    ingest.ingest(kb, tmp_path)
    path.unlink()
    report = ingest.ingest(kb, tmp_path)
    assert report["removed"] == ["a.md"]
    assert kb.sources() == {"b.md"}


def test_bad_file_is_reported_and_others_still_indexed(tmp_path, kb):
    write(tmp_path, "good.md", HEADER + "Texte.\n")
    write(tmp_path, "bad.md", "---\ntitle: x\n---\nTexte.\n")
    report = ingest.ingest(kb, tmp_path)
    assert kb.sources() == {"good.md"}
    assert report["errors"][0].startswith("bad.md")


def test_the_sample_file_is_valid_but_skipped_by_default(kb):
    knowledge = SERVER_DIR / "knowledge"
    report = ingest.ingest(kb, knowledge)
    assert any("SAMPLE" in line for line in report["skipped"])
    assert kb.count() == 0  # never served to users by accident

    report = ingest.ingest(kb, knowledge, include_samples=True)
    assert kb.sources() == {"SAMPLE_test_only.md"}
    assert kb.count() >= 1


def _meta():
    return {
        "title": "T", "organisation": "O", "date": "2026",
        "diseases": ["diabetes"], "language": "en",
    }
