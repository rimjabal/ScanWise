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
