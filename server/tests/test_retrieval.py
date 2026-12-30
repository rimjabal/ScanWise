"""Retrieval: filter by disease and language, and the relevance threshold."""


def search(kb, query, diseases, language="en", min_relevance=0.2):
    return kb.search(query, diseases, language, top_k=5, min_relevance=min_relevance)


def test_only_passages_about_the_users_disease(filled_kb):
    found = search(filled_kb, "placeholder text for tests", ["hypertension"])
    assert [p.title for p in found] == ["Beta"]


def test_several_diseases_are_combined(filled_kb):
    found = search(filled_kb, "placeholder text for tests", ["diabetes", "hypertension"])
    assert {p.title for p in found} == {"Alpha", "Beta"}


def test_no_disease_in_the_profile_searches_every_disease(filled_kb):
    # English user: the English passages of every disease (Gamma is French).
    found = search(filled_kb, "placeholder text for tests", [], min_relevance=0.0)
    assert {p.title for p in found} == {"Alpha", "Beta"}
    found = search(filled_kb, "texte pour les tests", [], language="fr", min_relevance=0.0)
    assert {p.title for p in found} == {"Gamma"}


def test_users_language_comes_first(filled_kb):
    filled_kb.add_document(
        "alpha-fr.md",
        ["texte alpha sucre pour les tests"],
        {"title": "Alpha FR", "organisation": "Org", "date": "2026", "url": "",
         "diseases": ["diabetes"], "language": "fr"},
    )
    found = search(filled_kb, "alpha sucre tests", ["diabetes"], language="fr")
    assert [p.title for p in found] == ["Alpha FR"]


def test_other_languages_are_used_when_none_in_the_users_language(filled_kb):
    # Only an English passage about diabetes: an Arabic user still gets it.
    found = search(filled_kb, "placeholder alpha sugar", ["diabetes"], language="ar")
    assert [p.title for p in found] == ["Alpha"]


def test_unrelated_question_finds_nothing(filled_kb):
    found = search(filled_kb, "football match tonight", [], min_relevance=0.3)
    assert found == []


def test_passage_keeps_its_source_metadata(filled_kb):
    p = search(filled_kb, "placeholder alpha sugar", ["diabetes"])[0]
    assert (p.source, p.organisation, p.date) == ("alpha.md", "Test org", "2026")
    assert 0 < p.relevance <= 1


def test_empty_knowledge_base_returns_nothing(kb):
    assert search(kb, "anything", ["diabetes"]) == []


def test_parallel_searches_while_the_index_changes(filled_kb):
    """The app sends /explain and /alternatives at the same time. Even when
    the index file changes on disk (a new ingestion), parallel searches must
    not crash ChromaDB while it is reopened."""
    import os
    import threading
    from pathlib import Path

    database = Path(filled_kb.chroma_dir) / "chroma.sqlite3"
    errors = []

    def search():
        try:
            for _ in range(5):
                filled_kb.search("sugar", ["diabetes"], "en", top_k=2, min_relevance=0.1)
        except Exception as error:  # noqa: BLE001 - the test reports any crash
            errors.append(error)

    threads = [threading.Thread(target=search) for _ in range(4)]
    for thread in threads:
        thread.start()
    for step in range(5):
        stamp = database.stat().st_mtime + step + 1
        os.utime(database, (stamp, stamp))  # "another program wrote the index"
    for thread in threads:
        thread.join()
    assert errors == []


def test_opening_the_index_does_not_mark_it_as_changed(filled_kb):
    """Opening writes to the file itself: that must not count as a change,
    or every request would reopen the index."""
    filled_kb.refresh()
    stamp = filled_kb._opened_at
    filled_kb.search("sugar", ["diabetes"], "en", top_k=2, min_relevance=0.1)
    assert filled_kb._opened_at == stamp


def test_rerank_prefers_shared_keywords_and_mixes_documents():
    from app.knowledge_base import Passage, rerank

    def passage(pid, source, text, relevance):
        return Passage(pid, text, source, "t", "o", "2020", "", "en", relevance)

    candidates = [
        passage("a1", "a.md", "Carbohydrate quality and whole grains.", 0.70),
        passage("a2", "a.md", "More on carbohydrate quality.", 0.69),
        passage("a3", "a.md", "Even more on carbohydrates.", 0.68),
        passage("b1", "b.md", "Free sugars daily limit: under 50 g a day.", 0.62),
    ]
    chosen = rerank("free sugars daily limit", candidates, 3)
    assert chosen[0].id == "b1"  # every keyword: ranked first
    assert [p.source for p in chosen].count("a.md") == 2  # at most 2 per document
