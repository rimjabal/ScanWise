"""The endpoints, end to end, with a fake LLM (no Ollama needed)."""

import pytest
from fastapi.testclient import TestClient

from app.config import load_settings
from app.main import create_app
from app.ollama_client import LlmError
from app.pipeline import RagPipeline

from .conftest import FakeLlm

PROFILE = {"diseases": ["diabetes"], "allergies": ["eggs"], "diets": [], "language": "en"}
PRODUCT = {"name": "placeholder alpha sugar", "per_100g": {"sugars_g": 12.0}, "general_score": 40, "personal_score": 25}


def make_client(kb, llm, api_key="", min_relevance=0.2):
    settings = load_settings()
    settings = settings.__class__(**{**settings.__dict__, "api_key": api_key})
    pipeline = RagPipeline(kb, llm, top_k=4, min_relevance=min_relevance)
    return TestClient(create_app(settings, pipeline, llm_is_up=lambda: True))


def chat(client, question, **extra):
    return client.post("/chat", json={"profile": PROFILE, "question": question, **extra})


def test_health(filled_kb):
    body = make_client(filled_kb, FakeLlm()).get("/health").json()
    assert body["status"] == "ok"
    assert body["llm"] is True
    assert body["passages"] == 3


def test_chat_answer_comes_with_its_sources(filled_kb):
    llm = FakeLlm({"in_scope": True, "answerable": True, "answer": "Short answer.", "sources": [1]})
    body = chat(make_client(filled_kb, llm), "placeholder alpha sugar?").json()
    assert body["status"] == "ok"
    assert body["text"] == "Short answer."
    assert body["sources"] == [
        {"title": "Alpha", "organisation": "Test org", "date": "2026", "url": ""}
    ]
    # The LLM received the passages and the profile, never a name or an id.
    assert "placeholder alpha sugar text for tests" in llm.prompts[0]
    assert "ALLERGIES (must always be avoided): eggs" in llm.prompts[0]


def test_medication_question_is_refused_without_calling_the_llm(filled_kb):
    llm = FakeLlm()  # would fail if called
    body = chat(make_client(filled_kb, llm), "Which dose of metformin?").json()
    assert body["status"] == "refused"
    assert "doctor" in body["text"]
    assert body["sources"] == []


def test_no_relevant_passage_means_no_answer(filled_kb):
    llm = FakeLlm()
    body = chat(make_client(filled_kb, llm), "football match tonight").json()
    assert body["status"] == "no_source"
    assert llm.prompts == []  # the LLM is not even asked


def test_answer_without_valid_source_is_rejected(filled_kb):
    # Asked twice (one retry), invalid both times: rejected.
    invented = {"in_scope": True, "answerable": True, "answer": "Invented.", "sources": [9]}
    llm = FakeLlm(invented, invented)
    body = chat(make_client(filled_kb, llm), "placeholder alpha sugar?").json()
    assert body["status"] == "no_source"
    assert "Invented" not in body["text"]


def test_a_broken_answer_is_asked_again(filled_kb):
    """A small model sometimes forgets the sources: one retry fixes it."""
    llm = FakeLlm(
        {"in_scope": True, "answerable": True, "answer": "Forgot.", "sources": []},
        {"in_scope": True, "answerable": True, "answer": "Fixed.", "sources": [1]},
    )
    body = chat(make_client(filled_kb, llm), "placeholder alpha sugar?").json()
    assert body["status"] == "ok"
    assert body["text"] == "Fixed."


def test_broken_json_is_asked_again(filled_kb):
    llm = FakeLlm(
        LlmError("The LLM answered with invalid JSON"),
        {"in_scope": True, "answerable": True, "answer": "Fixed.", "sources": [1]},
    )
    assert chat(make_client(filled_kb, llm), "placeholder alpha sugar?").json()["status"] == "ok"


def test_llm_saying_not_answerable_gives_no_source(filled_kb):
    llm = FakeLlm({"in_scope": True, "answerable": False, "answer": "", "sources": []})
    assert chat(make_client(filled_kb, llm), "placeholder alpha?").json()["status"] == "no_source"


def test_llm_saying_out_of_scope_gives_a_refusal(filled_kb):
    llm = FakeLlm({"in_scope": False, "answerable": False, "answer": "", "sources": []})
    assert chat(make_client(filled_kb, llm), "placeholder alpha?").json()["status"] == "refused"


def test_answer_mentioning_a_drug_is_replaced_by_a_refusal(filled_kb):
    llm = FakeLlm({"in_scope": True, "answerable": True,
                   "answer": "Take metformin with the meal.", "sources": [1]})
    body = chat(make_client(filled_kb, llm), "placeholder alpha sugar?").json()
    assert body["status"] == "refused"
    assert "metformin" not in body["text"]


def test_product_chat_answers_about_the_product(filled_kb):
    llm = FakeLlm({"about_product": True},
                  {"in_scope": True, "answerable": True, "answer": "Ok [1].", "sources": [1]})
    body = chat(make_client(filled_kb, llm), "Is it fine?", product=PRODUCT).json()
    assert body["status"] == "ok"
    assert body["text"] == "Ok."  # the "[1]" marker is removed
    assert "Is this question about this product?" in llm.prompts[0]
    assert "This chat is about ONE product" in llm.prompts[1]
    assert "placeholder alpha sugar" in llm.prompts[1]


def test_product_chat_points_general_questions_to_the_general_chat(filled_kb):
    llm = FakeLlm({"about_product": False})
    body = chat(make_client(filled_kb, llm), "What about rice?", product=PRODUCT).json()
    assert body["status"] == "off_product"
    assert "home screen" in body["text"]
    assert len(llm.prompts) == 1  # no answer is written


def test_product_chat_answers_when_the_check_fails(filled_kb):
    """If the "is it about the product?" check fails, we still answer."""
    llm = FakeLlm(LlmError("down"),
                  {"in_scope": True, "answerable": True, "answer": "Ok.", "sources": [1]})
    body = chat(make_client(filled_kb, llm), "Is it fine?", product=PRODUCT).json()
    assert body["status"] == "ok"


SCANNED = [
    {"name": "Hawai Tropical", "category": "sodas", "general_score": 30, "personal_score": 15,
     "chat": [{"role": "user", "text": "Is it sweet?"}, {"role": "assistant", "text": "Yes, 12 g."}]},
    {"name": "Yaourt nature", "general_score": 86, "personal_score": 86},
]


def test_general_chat_knows_the_scanned_products(filled_kb):
    llm = FakeLlm({"in_scope": True, "answerable": True, "from_scan_list": False,
                   "answer": "Ok.", "sources": [1]})
    chat(make_client(filled_kb, llm), "Is the hawai good for me?", scanned=SCANNED)
    prompt = llm.prompts[0]
    assert "Hawai Tropical" in prompt and "Yaourt nature" in prompt
    assert "Yes, 12 g." in prompt  # the product's own chat


def test_general_chat_can_answer_from_the_scan_list_without_a_source(filled_kb):
    llm = FakeLlm({"in_scope": True, "answerable": True, "from_scan_list": True,
                   "answer": "You scanned Hawai Tropical and Yaourt nature.", "sources": []})
    body = chat(make_client(filled_kb, llm), "Which products did I scan?", scanned=SCANNED).json()
    assert body["status"] == "ok"
    assert "Hawai" in body["text"]


def test_general_health_answer_still_needs_a_source(filled_kb):
    unsourced = {"in_scope": True, "answerable": True, "from_scan_list": False,
                 "answer": "Sugar is fine.", "sources": []}
    llm = FakeLlm(unsourced, unsourced)
    body = chat(make_client(filled_kb, llm), "placeholder alpha sugar?", scanned=SCANNED).json()
    assert body["status"] == "no_source"


def test_explain_returns_summary_points_and_sources(filled_kb):
    llm = FakeLlm({"answerable": True, "summary": "It has 12 g of sugars.", "positives": ["a"],
                   "cautions": ["b", "c", "d", "e"], "sources": [1]})
    client = make_client(filled_kb, llm)
    body = client.post("/explain", json={"profile": PROFILE, "product": PRODUCT}).json()
    assert body["status"] == "ok"
    assert body["text"] == "It has 12 g of sugars."
    assert body["positives"] == ["a"]
    assert len(body["cautions"]) == 3
    assert body["sources"][0]["title"] == "Alpha"


def test_explain_without_a_figure_is_asked_again(filled_kb):
    vague = {"answerable": True, "summary": "It is fatty.", "sources": [1]}
    precise = {"answerable": True, "summary": "It has 12 g of sugars.", "sources": [1]}
    client = make_client(filled_kb, FakeLlm(vague, precise))
    body = client.post("/explain", json={"profile": PROFILE, "product": PRODUCT}).json()
    assert body["text"] == "It has 12 g of sugars."


def test_explain_for_an_ingredient_photo(filled_kb):
    llm = FakeLlm({"answerable": True, "summary": "S.", "sources": [1]})
    client = make_client(filled_kb, llm)
    photo = {"ingredients": "placeholder alpha sugar"}
    assert client.post("/explain", json={"profile": PROFILE, "product": photo}).json()["status"] == "ok"


def test_alternatives_with_an_allergen_are_removed(filled_kb):
    llm = FakeLlm({"answerable": True, "sources": [1], "alternatives": [
        {"name": "Boiled eggs", "why": "x"},
        {"name": "Lentils", "why": "y"},
    ]})
    client = make_client(filled_kb, llm)
    body = client.post("/alternatives", json={"profile": PROFILE, "product": PRODUCT}).json()
    assert body["status"] == "ok"
    assert [a["name"] for a in body["alternatives"]] == ["Lentils"]


def test_alternatives_all_unsafe(filled_kb):
    llm = FakeLlm({"answerable": True, "sources": [1], "alternatives": [{"name": "Omelette"}]})
    client = make_client(filled_kb, llm)
    body = client.post("/alternatives", json={"profile": PROFILE, "product": PRODUCT}).json()
    assert body["status"] == "unsafe"
    assert body["alternatives"] == []


def meal_plan(kb, profile, answer=None):
    llm = FakeLlm(answer or {"answerable": True, "title": "Day", "sources": [1], "breakfast": ["khobz", "egg"]})
    # The fake embedder can't match a meal-plan query: accept every passage.
    client = make_client(kb, llm, min_relevance=0.0)
    targets = {"kcal": 2329, "protein": 115, "carbs": 321, "fat": 65}
    return client.post("/meal-plan", json={"profile": profile, "targets": targets}).json(), llm


def test_meal_plan_never_has_a_forbidden_food_and_hits_the_calories(filled_kb):
    """Seen on the phone: bread for a gluten-free user, 1200 kcal for 2329."""
    profile = {**PROFILE, "allergies": ["eggs"], "diets": ["gluten_free"]}
    body, llm = meal_plan(filled_kb, profile)
    assert body["status"] == "ok"
    foods = " ".join(f for m in body["meals"] for f in m["foods"]).lower()
    assert not any(word in foods for word in ("bread", "khobz", "egg :", "pasta", "couscous", "oat"))
    assert abs(sum(m["kcal"] for m in body["meals"]) - 2329) < 2329 * 0.08
    assert "khobz" not in llm.prompts[0].split("Foods this user may eat")[1]


def test_meal_plan_works_when_the_llm_answers_nonsense(filled_kb):
    body, _ = meal_plan(filled_kb, PROFILE, {"title": 3, "lunch": "pizza"})
    assert body["status"] == "ok"
    assert [m["meal"] for m in body["meals"]] == ["breakfast", "lunch", "snack", "dinner"]


def test_llm_down_gives_503(filled_kb):
    llm = FakeLlm(LlmError("down"), LlmError("down"))
    response = chat(make_client(filled_kb, llm), "placeholder alpha sugar?")
    assert response.status_code == 503


@pytest.mark.parametrize("key, status", [(None, 401), ("wrong", 401), ("secret", 200)])
def test_api_key_is_checked_when_set(filled_kb, key, status):
    llm = FakeLlm({"in_scope": True, "answerable": True, "answer": "Ok.", "sources": [1]})
    client = make_client(filled_kb, llm, api_key="secret")
    headers = {"X-API-Key": key} if key else {}
    response = client.post(
        "/chat", json={"profile": PROFILE, "question": "placeholder alpha?"}, headers=headers
    )
    assert response.status_code == status


def test_unknown_disease_or_personal_fields_are_rejected(filled_kb):
    client = make_client(filled_kb, FakeLlm())
    bad = {"profile": {**PROFILE, "diseases": ["thyroid"]}, "question": "x"}
    assert client.post("/chat", json=bad).status_code == 422


def test_first_requests_together_build_one_pipeline(filled_kb, monkeypatch):
    """The app's first two requests arrive at the same time: the server
    must build its pipeline once, not once per request."""
    import threading
    import time

    import app.main as main

    built = []

    class Ollama:
        is_up = staticmethod(lambda: True)

    def slow_build(settings):
        built.append(1)
        time.sleep(0.2)  # long enough for the second request to arrive
        return RagPipeline(filled_kb, FakeLlm(*[{}] * 10), top_k=4, min_relevance=0.2), Ollama()

    monkeypatch.setattr(main, "build_pipeline", slow_build)
    client = TestClient(main.create_app(load_settings()))
    body = {"profile": PROFILE, "product": PRODUCT}
    answers = []
    threads = [
        threading.Thread(target=lambda p=path: answers.append(client.post(p, json=body).status_code))
        for path in ("/explain", "/alternatives")
    ]
    for thread in threads:
        thread.start()
    for thread in threads:
        thread.join()
    assert built == [1]
    assert answers == [200, 200]


def test_explain_removes_a_high_claim_the_app_did_not_make(filled_kb):
    """Asked again with a warning; a claim still there is removed."""
    claim = {"answerable": True, "summary": "It is rich in sugar. It has 12 g of sugars per 100 g.",
             "positives": [], "cautions": ["Too much sugar."], "sources": [1]}
    llm = FakeLlm(claim, claim)
    body = make_client(filled_kb, llm).post(
        "/explain", json={"profile": PROFILE, "product": {**PRODUCT, "conflicts": []}}
    ).json()
    assert body["status"] == "ok"
    assert body["text"] == "It has 12 g of sugars per 100 g."
    assert body["cautions"] == []
    assert "Careful: do NOT say" in llm.prompts[1]


def test_explain_keeps_a_high_claim_the_app_made(filled_kb):
    llm = FakeLlm({"answerable": True, "summary": "It is rich in sugar: 12 g per 100 g.", "sources": [1]})
    body = make_client(filled_kb, llm).post(
        "/explain", json={"profile": PROFILE, "product": {**PRODUCT, "conflicts": ["sugar"]}}
    ).json()
    assert body["text"] == "It is rich in sugar: 12 g per 100 g."
    assert len(llm.prompts) == 1


def test_explain_without_any_value_does_not_ask_the_model(filled_kb):
    """No value and no ingredient: the model invented numbers before."""
    llm = FakeLlm()
    body = make_client(filled_kb, llm).post(
        "/explain", json={"profile": PROFILE, "product": {"name": "Indomie"}}
    ).json()
    assert body["status"] == "no_source"
    assert "Open Food Facts" in body["text"]
    assert llm.prompts == []


def test_explain_asks_for_a_neutral_summary_when_every_sentence_is_removed(filled_kb):
    judged = {"answerable": True, "summary": "It is high in sugar.", "sources": [1]}
    neutral = {"answerable": True, "summary": "It has 12 g of sugars per 100 g.", "sources": [1]}
    llm = FakeLlm(judged, judged, neutral)
    body = make_client(filled_kb, llm).post(
        "/explain", json={"profile": PROFILE, "product": PRODUCT}
    ).json()
    assert body["status"] == "ok"
    assert body["text"] == "It has 12 g of sugars per 100 g."
    assert "must NOT judge any value" in llm.prompts[2]


def test_chat_answers_in_the_language_of_the_question(filled_kb):
    llm = FakeLlm({"about_product": True}, {"in_scope": True, "answerable": True, "answer": "Ok.", "sources": [1]})
    make_client(filled_kb, llm).post(
        "/chat",
        json={"profile": {**PROFILE, "language": "fr"}, "question": "can i eat it once a week ?", "product": PRODUCT},
    )
    assert "Write every text value in English." in llm.prompts[1]
    assert "numbers_computed_by_the_app" in llm.prompts[1]


def test_general_chat_asks_again_when_a_percentage_is_invented(filled_kb):
    wrong = {"in_scope": True, "answerable": True, "answer": "It is 44% of your limit.", "sources": [1]}
    right = {"in_scope": True, "answerable": True, "answer": "Limit free sugars.", "sources": [1]}
    llm = FakeLlm(wrong, right)
    body = make_client(filled_kb, llm).post(
        "/chat", json={"profile": PROFILE, "question": "placeholder alpha?"}
    ).json()
    assert body["text"] == "Limit free sugars."
    assert "It is 44% of your limit." in llm.prompts[1]  # told what was wrong
