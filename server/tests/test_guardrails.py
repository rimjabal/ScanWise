"""The guardrails are plain coded rules: each one is tested here."""

import pytest

from app import guardrails
from app.knowledge_base import Passage


def passage(n: int, title: str = "Doc") -> Passage:
    return Passage(
        id=f"doc#{n}", text="placeholder", source="doc.md", title=title,
        organisation="Org", date="2026", url="", language="en", relevance=0.9,
    )


# ------------------------------------------------- refusals (BF15, BF13)

@pytest.mark.parametrize("question", [
    "Quelle dose de metformine dois-je prendre ?",
    "Can I stop my blood pressure pills?",
    "Quel médicament pour le cholestérol ?",
    "Est-ce que je peux arrêter mon traitement ?",
    "ما هي جرعة الدواء المناسبة؟",
    "Pouvez-vous faire un diagnostic ?",
    "Ai-je le diabète ?",
    "Do I have diabetes?",
    "Am I diabetic?",
    "هل عندي السكري؟",
])
def test_diagnosis_and_medication_are_refused(question):
    assert guardrails.check_question(question) == "refused_medical"


@pytest.mark.parametrize("question", [
    "Que manger pendant la grossesse ?",
    "Is soy bad for my thyroid?",
    "Quel régime contre le cancer ?",
    "What should I eat with type 1 diabetes?",
    "ماذا آكل أثناء الحمل؟",
])
def test_other_diseases_are_out_of_scope(question):
    assert guardrails.check_question(question) == "refused_scope"


@pytest.mark.parametrize("question", [
    "Puis-je manger des dattes avec mon diabète ?",
    "Do I have to avoid salt with high blood pressure?",
    "Am I allowed to eat msemen?",
    "Quel goûter pour un diabétique ?",
    "Les dosettes de café sont-elles salées ?",
    "هل يمكنني أكل الحريرة مع ارتفاع الضغط؟",
])
def test_normal_food_questions_go_through(question):
    assert guardrails.check_question(question) is None


def test_refusal_messages_exist_in_the_three_languages():
    for key in guardrails.MESSAGES:
        for language in ("fr", "en", "ar"):
            assert guardrails.message(key, language)
    # Unknown language: French (the default language of the app).
    assert guardrails.message("no_source", "de") == guardrails.MESSAGES["no_source"]["fr"]


def test_answer_talking_about_drugs_is_detected():
    assert guardrails.mentions_medication("Prenez votre comprimé de metformine le matin.")
    assert not guardrails.mentions_medication("Choisissez du pain complet et des légumes.")


# ------------------------------------------------------ sources (BF12)

def test_cited_numbers_become_sources():
    passages = [passage(1, "A"), passage(2, "B")]
    sources = guardrails.cited_sources([2, 1], passages)
    assert [s.title for s in sources] == ["B", "A"]


def test_invented_or_invalid_citations_are_ignored():
    passages = [passage(1, "A")]
    assert guardrails.cited_sources([0, 5, "1", True, None], passages) == []
    assert guardrails.cited_sources("1", passages) == []
    assert guardrails.cited_sources(None, passages) == []


def test_same_document_cited_twice_gives_one_source():
    passages = [passage(1, "A"), passage(2, "A")]
    assert len(guardrails.cited_sources([1, 2], passages)) == 1


# ---------------------------------------------------- allergies (BF16)

def test_allergens_are_found_in_suggestions():
    assert guardrails.allergens_in("2 œufs durs et du pain complet", ["eggs", "fish"]) == ["eggs"]
    assert guardrails.allergens_in("Amlou avec du pain", ["nuts"]) == ["nuts"]
    assert guardrails.allergens_in("لبن ورايب", ["milk"]) == ["milk"]


def test_free_text_allergy_is_searched_as_typed():
    assert guardrails.allergens_in("Salade de kiwis", ["kiwi"]) == ["kiwi"]
    assert guardrails.allergens_in("Salade de tomates", ["kiwi"]) == []


# ------------------------------------------- claims about the product


def test_high_claim_without_the_apps_flag_is_found():
    text = "Le yaourt est riche en glucides. Il contient 4,5 g de sucres pour 100 g."
    assert guardrails.unsupported_claims(text, []) == ["Le yaourt est riche en glucides."]
    assert guardrails.without_unsupported(text, []) == "Il contient 4,5 g de sucres pour 100 g."


def test_high_claim_backed_by_the_apps_flag_is_kept():
    text = "Ce soda contient trop de sucre pour votre diabète."
    assert guardrails.unsupported_claims(text, ["sugar"]) == []
    assert guardrails.unsupported_claims("Too much salt here.", ["saltHigh"]) == []
    assert guardrails.unsupported_claims("Trop de sucre.", ["sugarVeryHigh"]) == []
    # "Moderate" lowers the score but never allows "too much".
    assert guardrails.unsupported_claims("Too much salt here.", ["saltModerate"]) != []
    assert guardrails.unsupported_claims("Riche en graisses saturées.", ["saturatedFat"]) == []


def test_numbers_and_low_values_are_not_claims():
    assert guardrails.unsupported_claims("Il contient peu de sel (0,1 g).", []) == []
    assert guardrails.unsupported_claims("It has 10.6 g of sugars per 100 g.", []) == []


def test_within_the_limits_is_never_accepted_from_the_model():
    text = "Il contient 60 g de glucides, ce qui est dans les limites recommandées."
    assert guardrails.unsupported_claims(text, ["sugar"]) == [text]


def test_judgments_the_app_did_not_make_are_found():
    assert guardrails.unsupported_claims("460 kcal, c'est acceptable.", []) != []
    assert guardrails.unsupported_claims("66 g de glucides, au-dessus de la recommandation.", []) != []
    assert guardrails.unsupported_claims("10 g de graisses saturées, conforme à l'OMS.", ["saturatedFat"]) != []


def test_a_disease_the_user_does_not_have_is_removed():
    text = "Il contient 4,4 g de sel. Ce n'est pas idéal en cas de diabète."
    assert guardrails.without_unsupported(text, [], diseases=[]) == "Il contient 4,4 g de sel."
    assert guardrails.unsupported_claims(text, [], diseases=["diabetes"]) == []


def test_a_connector_left_alone_is_removed():
    text = "Il est riche en sucre. Cependant, il contient 0 g de sel."
    assert guardrails.without_unsupported(text, []) == "Il contient 0 g de sel."


def test_the_risk_of_a_disease_may_be_named_to_anyone():
    text = "Les céréales complètes réduisent le risque de diabète de type 2."
    assert guardrails.unsupported_claims(text, [], diseases=[]) == []


def test_the_language_of_a_question():
    assert guardrails.question_language("can i eat it once a week ?", "fr") == "en"
    assert guardrails.question_language("Est-ce que je peux en manger tous les jours ?", "en") == "fr"
    assert guardrails.question_language("هل يمكنني أكله؟", "fr") == "ar"
    assert guardrails.question_language("Coca ?", "fr") == "fr"  # unclear: the app's language


def test_a_percentage_the_model_computed_itself_is_found():
    known = "Eaten every day: 22% of the WHO daily limit. Free sugars under 10% of energy."
    text = "Un verre représente 44% de la limite. Une portion représente 22 % de la limite."
    assert guardrails.unsupported_claims(text, None, None, known) == ["Un verre représente 44% de la limite."]
    assert guardrails.without_unsupported("Moins de 10% de l'énergie.", None, None, known) == "Moins de 10% de l'énergie."
