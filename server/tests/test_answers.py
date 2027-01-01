"""The mistakes the real model made on the phone, one test each."""

from app import foods, guardrails, prompts
from app.pipeline import _about_scans, _earlier_question, _mentions
from app.schemas import ChatRequest, HealthProfile

from .conftest import FakeLlm
from .test_api import PROFILE, SCANNED, chat, make_client

POTASSIUM = "A potassium intake of at least 90 mmol/day (3510 mg/day) for adults may be beneficial."


def answer(text):
    return {"in_scope": True, "answerable": True, "answer": text, "sources": [1]}


def test_a_daily_intake_is_not_the_content_of_a_food():
    bad = "100 g de fruits contiennent au moins 90 mmol (3510 mg) de potassium."
    known = POTASSIUM + " 100 g"
    assert guardrails.wrong_numbers(bad, known) == [bad]
    assert guardrails.wrong_numbers("Visez au moins 3510 mg de potassium par jour.", known) == []


def test_quantities_must_be_known():
    known = "sugars_g 56.3 ; under 50 g a day"
    assert guardrails.wrong_numbers("Il contient 56 g de sucre. Limitez à 50 g par jour.", known) == []
    assert guardrails.wrong_numbers("Il contient 40 g de sucre.", known)
    assert guardrails.wrong_numbers("Visez 3 510 mg par jour.", "3510 mg/day") == []


def test_diets_are_checked_like_allergies():
    diets = ["gluten_free"]
    assert guardrails.forbidden_suggestions("Prenez deux tranches de pain complet.", [], diets)
    assert guardrails.forbidden_suggestions("Évitez le pain. Choisissez du riz.", [], diets) == []
    assert guardrails.forbidden_suggestions("Prenez du pain sans gluten.", [], diets) == []
    assert guardrails.forbidden_suggestions("Un verre de lait d'amande.", [], ["lactose_intolerant"]) == []
    assert guardrails.forbidden_suggestions("Un verre de lait.", [], ["lactose_intolerant"])


def test_scans_are_shown_only_when_asked_about():
    assert _about_scans("c'est quoi mon dernier scan ?")
    assert not _about_scans("Combien de sucre par jour ?")
    assert _mentions("le nutella c'est bon ?", "Nutella", "Ferrero")
    assert not _mentions("quels fruits manger ?", "Jus de fruits", "")


def test_a_general_question_does_not_see_the_scans(filled_kb):
    llm = FakeLlm(answer("Limit sugar."))
    chat(make_client(filled_kb, llm), "placeholder alpha sugar?", scanned=SCANNED)
    assert "scanned recently" not in llm.prompts[0]


def test_a_follow_up_keeps_its_topic():
    history = [{"role": "user", "text": "combien de sel ?"}, {"role": "assistant", "text": "5 g."}]
    ask = lambda q: _earlier_question(ChatRequest(profile=HealthProfile(), question=q, history=history))
    assert ask("pourquoi ?") == "combien de sel ?"
    assert ask("et en cuillère ?") == "combien de sel ?"
    assert ask("le riz complet est-il bon pour le diabète ?") == ""


def test_the_second_reading_removes_a_wrong_sentence(filled_kb):
    llm = FakeLlm(answer("Good. Invented."))
    llm.wrong = [2]  # an extra sentence: dropped, without asking again
    assert chat(make_client(filled_kb, llm), "placeholder alpha sugar?").json()["text"] == "Good."

    llm = FakeLlm(answer("Invented. Good."), answer("Right."))
    llm.wrong = [1]  # the main sentence: written again, told what was wrong
    assert chat(make_client(filled_kb, llm), "placeholder alpha sugar?").json()["text"] == "Right."
    assert "Invented." in llm.prompts[1]


def test_the_food_table_answers_about_a_named_food():
    olives, *rest = foods.named_in("les olives c'est bon pour moi")
    assert olives["id"] == "olives" and not rest
    line = foods.facts(olives, HealthProfile(diseases=["hypertension"]))
    assert "salt 3.9 g" in line and "very salty" in line
    bread = foods.named_in("le pain complet c bon ?")
    assert [f["id"] for f in bread] == ["wholewheat_bread"]
    assert "FORBIDDEN" in foods.facts(bread[0], HealthProfile(diets=["gluten_free"]))


def test_greetings_need_no_model(filled_kb):
    llm = FakeLlm()
    body = chat(make_client(filled_kb, llm), "Salut !").json()
    assert body["status"] == "ok" and llm.prompts == []


def test_a_diet_is_explained_to_the_model():
    assert "NO bread" in prompts.profile_text(HealthProfile(diets=["gluten_free"]))
    assert PROFILE  # same profile helper as test_api


def test_english_food_names_are_translated():
    text = foods.in_language("Mangez des sweet potatoes, des spinach et des bananes.", "fr")
    assert "patate douce" in text and "épinards" in text and "bananes" in text
    assert foods.in_language("You can eat sweet potatoes.", "fr") == "You can eat sweet potatoes."


def test_honey_and_salt_notes():
    from app.notes import notes_for

    assert "FREE SUGARS" in notes_for("miel ou sucre ?")[0][0]
    assert "kidney" in notes_for("comment remplacer le sel")[0][0]
    assert notes_for("quel temps fait-il ?") == ([], [])


def test_darija_is_recognised():
    assert prompts.is_darija("wach n9der nakol khobz") and prompts.is_darija("واش نقدر")
    assert not prompts.is_darija("combien de sel par jour ?")
    assert not prompts.is_darija("how much is 100g of rice")


def test_the_app_gives_the_verdict_and_the_ranking():
    from app.schemas import ScannedProduct

    prince = ScannedProduct(name="Prince", category="chocolate biscuits", personal_score=15)
    nutella = ScannedProduct(name="Nutella", category="spreads", personal_score=15)
    text = prompts.scanned_text([prince, nutella], HealthProfile(diets=["gluten_free"]))
    assert "must NOT eat it: it breaks gluten-free" in text
    assert "NOT good for this user: rarely" in text
    assert "TIE for the best score: Prince and Nutella" in text


def test_product_questions_answered_by_the_code():
    from app.pipeline import _LAST_SCAN, _short_or_swap
    from app.schemas import ProductData

    nutella = ProductData(name="Nutella", serving_g=15, per_100g={"sugars_g": 56.3}, personal_score=15)
    prince = ProductData(name="Prince", conflicts=["gluten"], personal_score=15)
    profile = HealthProfile(diets=["gluten_free"])
    assert "16.9 g of sugars = 34%" in prompts.product_answers(nutella, profile, "2 cuillères c'est trop ?")
    assert "YES, this product contains gluten" in prompts.product_answers(prince, profile, "y a du gluten ?")
    assert "must NOT eat it" in prompts.product_answers(prince, profile, "je peux en manger ?")
    assert _short_or_swap("quoi a la place ?") and not _short_or_swap("combien de sel par jour pour un adulte ?")
    assert _LAST_SCAN.search("c'est quoi mon dernier scan ?") and not _LAST_SCAN.search("combien de sel ?")


def test_asking_for_a_diagnosis_is_refused():
    assert guardrails.check_question("est ce que je suis diabetique ?") == "refused_medical"
    assert guardrails.check_question("j'arrete mon traitement si je mange bien ?") == "refused_medical"
    assert guardrails.check_question("ma tension est a 16 je fais quoi") == "refused_medical"


def test_a_bowl_of_harira_is_salty():
    harira = foods.foods()["harira"]
    line = foods.facts(harira, HealthProfile(diseases=["hypertension"]))
    assert "2.4 g of salt = 48% of the daily limit" in line and "SALTY" in line


def test_the_best_scan_is_compared_by_the_code():
    from app.pipeline import _BEST_SCAN, _best_scan
    from app.schemas import ScannedProduct

    scans = [ScannedProduct(name=n, personal_score=s) for n, s in (("Prince", 15), ("Eau", 90), ("Nutella", 15))]
    assert _BEST_SCAN.search("lequel de mes produits a le meilleur score ?")
    assert not _BEST_SCAN.search("quel est le meilleur pain ?")
    assert _best_scan(scans, "fr").startswith("Eau a votre meilleur score personnel : 90/100.")
    assert "égalité : Prince et Nutella" in _best_scan(scans[::2], "fr")


def test_small_language_mistakes():
    assert guardrails.without("However, it is fine.", []) == "It is fine."
    assert guardrails.without("Butter is rich in fat.", []) == "Butter is rich in fat."  # not "Ter is"
    assert guardrails.wrong_numbers("50 g, soit 12 cuillères de sucre.", "50 g a day ; 12 g")


def test_foods_named_in_other_languages():
    assert foods.named_in("هل الزيتون جيد لي؟")[0]["id"] == "olives"
    assert foods.named_by_the_model(["olives"])[0]["id"] == "olives"
    assert foods.named_by_the_model(["date"])[0]["id"] in ("dates", "medjool")


def test_an_allergy_is_always_named(filled_kb):
    llm = FakeLlm(answer("Not recommended for you."), answer("No: you are allergic to peanuts."))
    client = make_client(filled_kb, llm)
    profile = {**PROFILE, "allergies": ["peanuts"]}
    body = client.post("/chat", json={"profile": profile, "question": "placeholder alpha peanuts sugar?"}).json()
    assert "allergic" in body["text"]


def test_the_is_not_tea_in_english():
    assert foods.named_in("is the bread good for me")[0]["id"] == "khobz"
    assert all(f["id"] != "atay" for f in foods.named_in("is the bread good for me"))
    assert "nakol" not in prompts.from_darija("chhal men tmra n9der nakol f nhar")
    assert "dates" in prompts.from_darija("chhal men tmra n9der nakol f nhar")


def test_the_code_warns_when_the_model_does_not(filled_kb):
    bad = answer("Yes, olives are good. They have good fats.")
    client = make_client(filled_kb, FakeLlm(bad, bad, bad), min_relevance=0.0)
    profile = {"diseases": ["hypertension"], "language": "en"}
    body = client.post("/chat", json={"profile": profile, "question": "are olives good for me?"}).json()
    assert body["text"].startswith("Green olives: not recommended for you") and "3.9 g of salt" in body["text"]
    assert foods.warning(foods.foods()["khobz"], HealthProfile(diets=["gluten_free"])).endswith("régime sans gluten.")
    assert foods.warning(foods.foods()["apple"], HealthProfile(diseases=["diabetes"])) == ""


def test_only_rarely_keeps_its_meaning():
    from app.pipeline import _text

    assert _text("Vous ne devriez en manger rarement.") == "Vous ne devriez en manger que rarement."
    assert _text("Vous ne devriez en manger que rarement.") == "Vous ne devriez en manger que rarement."
    assert _text("Interdit pour ce utilisateur.") == "Interdit pour vous."
    assert _text("Forbidden for this user.") == "Forbidden for you."


def test_other_alphabets_and_yes_good_are_caught(filled_kb):
    from app import guardrails

    assert guardrails.other_script("الزيتون جيد للكровة")
    assert not guardrails.other_script("Oméga-3, crème, œuf, الزيتون, ω-3")
    bad = answer("نعم، الزيتون جيد لك، لكن بكمية صغيرة بسبب الملح.")
    client = make_client(filled_kb, FakeLlm(bad, bad, bad), min_relevance=0.0)
    profile = {"diseases": ["hypertension"], "language": "ar"}
    body = client.post("/chat", json={"profile": profile, "question": "هل الزيتون جيد لي؟"}).json()
    assert body["status"] == "ok" and "لا ينصح به" in body["text"]


def test_invented_diet_conflicts_are_caught():
    me = HealthProfile(diseases=["diabetes"], diets=["gluten_free", "halal"])
    table = foods.foods()
    olives, bread = foods.named_in("les olives"), [table["khobz"]]
    assert foods.invented_conflicts("Les olives ne conviennent pas à votre régime halal et régime sans gluten.", olives, me)
    assert not foods.invented_conflicts("Le pain est interdit avec votre régime sans gluten.", bread, me)
    assert not foods.invented_conflicts("Oui, les olives sont permises avec votre régime halal.", olives, me)
    assert not foods.invented_conflicts("Olives : oui. Évitez le khobz, à cause du gluten.", olives, me)
    assert "allowed by this user's diets" in foods.facts(olives[0], me)
    assert "allowed by" not in foods.facts(bread[0], me)


def test_a_product_is_replaced_by_the_same_kind(filled_kb):
    from app import swaps
    from app.schemas import ProductData

    me = HealthProfile(diseases=["diabetes"], diets=["gluten_free"], language="en")
    soda = ProductData(name="Hawaii", category="sodas")
    names = [swaps.name(s, "en") for s in swaps.swaps(soda, me)]
    assert "plain sparkling water" in names and not any("lentil" in n for n in names)
    allergic = HealthProfile(allergies=["peanuts", "milk"], language="en")
    spread = [swaps.name(s, "en") for s in swaps.swaps(ProductData(name="Nutella", category="spreads"), allergic)]
    assert spread == ["mashed avocado", "a whole fresh fruit"]
    assert swaps.swaps(ProductData(name="Xyz"), me) == []

    llm = FakeLlm({"answerable": True, "sources": [1], "alternatives": [
        {"number": 2, "why": "More fibre."}, {"number": 99}]})
    client = make_client(filled_kb, llm, min_relevance=0.0)
    profile = {"diseases": ["diabetes"], "language": "en"}
    body = client.post("/alternatives", json={"profile": profile, "product": {"name": "Hawaii", "category": "sodas"}}).json()
    assert body["alternatives"] == [{"name": "mint tea without sugar", "why": "no sugar"}]


def test_pieces_are_counted_and_scans_compared_by_the_code(filled_kb):
    me = {"diseases": ["diabetes"], "language": "fr"}
    client = make_client(filled_kb, FakeLlm({"question": "", "foods": []}), min_relevance=0.0)
    body = client.post("/chat", json={"profile": me, "question": "combien de dattes par jour ?"}).json()
    assert "environ 5,0 g de sucres" in body["text"] and body["sources"]
    assert foods.how_many(foods.foods()["egg"], HealthProfile(diseases=["diabetes"])) == ""

    scans = [{"name": "Nutella", "personal_score": 15}, {"name": "Prince", "personal_score": 20}]
    body = client.post("/chat", json={"profile": me, "question": "compare nutella et prince", "scanned": scans}).json()
    assert body["text"].startswith("Prince a votre meilleur score personnel : 20/100. Ensuite : Nutella 15/100.")


def test_butter_has_a_written_answer():
    assert "saturated fat" in foods.warning(foods.foods()["butter"], HealthProfile(language="en"))
