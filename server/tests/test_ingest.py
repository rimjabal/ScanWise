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
    # Never served to users by accident (the real documents may be there too).
    assert "SAMPLE_test_only.md" not in kb.sources()

    report = ingest.ingest(kb, knowledge, include_samples=True)
    assert "SAMPLE_test_only.md" in kb.sources()


def _meta():
    return {
        "title": "T", "organisation": "O", "date": "2026",
        "diseases": ["diabetes"], "language": "en",
    }


# ------------------------------------------------------------------ PDF

PDF_META = """title: Placeholder PDF
organisation: Test org
date: 2026
diseases: [diabetes]
language: en
"""


def make_pdf(path: Path, pages: list[str]) -> Path:
    """Writes a tiny valid PDF, one line of text per page (no extra library)."""
    objects = ["<< /Type /Catalog /Pages 2 0 R >>", ""]  # 1 and 2 (filled below)
    kids = []
    for text in pages:
        stream = f"BT /F1 12 Tf 72 720 Td ({text}) Tj ET"
        objects.append(f"<< /Length {len(stream)} >>\nstream\n{stream}\nendstream")
        content_id = len(objects)
        objects.append(
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] "
            f"/Contents {content_id} 0 R /Resources << /Font << /F1 << /Type /Font "
            "/Subtype /Type1 /BaseFont /Helvetica >> >> >> >>"
        )
        kids.append(f"{len(objects)} 0 R")
    objects[1] = f"<< /Type /Pages /Kids [{' '.join(kids)}] /Count {len(kids)} >>"

    out = b"%PDF-1.4\n"
    offsets = []
    for number, body in enumerate(objects, start=1):
        offsets.append(len(out))
        out += f"{number} 0 obj\n{body}\nendobj\n".encode("latin-1")
    xref = len(out)
    out += f"xref\n0 {len(objects) + 1}\n0000000000 65535 f \n".encode()
    out += "".join(f"{o:010d} 00000 n \n" for o in offsets).encode()
    out += f"trailer\n<< /Size {len(objects) + 1} /Root 1 0 R >>\nstartxref\n{xref}\n%%EOF\n".encode()
    path.write_bytes(out)
    return path


def test_pdf_with_its_yml_is_read(tmp_path):
    pdf = make_pdf(tmp_path / "guide.pdf", ["Page one text.", "Page two text."])
    write(tmp_path, "guide.yml", PDF_META)
    meta, body = ingest.parse_document(pdf)
    assert ingest.validate(meta)["title"] == "Placeholder PDF"
    assert "Page one text." in body and "Page two text." in body


def test_pdf_pages_keeps_only_those_pages(tmp_path):
    pdf = make_pdf(tmp_path / "guide.pdf", ["Intro.", "Recommendation.", "References."])
    write(tmp_path, "guide.yml", PDF_META + "pages: 2\n")
    _, body = ingest.parse_document(pdf)
    assert body == "Recommendation."


@pytest.mark.parametrize("pages", ["0-1", "2-9", "a-b", "1-2-3"])
def test_bad_page_ranges_are_rejected(pages):
    with pytest.raises(ingest.DocumentError, match="pages"):
        ingest.parse_pages(pages, 3)


def test_pdf_without_yml_is_an_error_not_a_crash(tmp_path):
    make_pdf(tmp_path / "guide.pdf", ["Text."])
    with pytest.raises(ingest.DocumentError, match="guide.yml"):
        ingest.parse_document(tmp_path / "guide.pdf")


def test_pdf_lines_become_paragraphs():
    text = "A recommen-\ndation on two\nlines.\nNext one\n\nLast."
    assert ingest.clean_pdf_text(text) == (
        "A recommendation on two lines.\n\nNext one\n\nLast."
    )
