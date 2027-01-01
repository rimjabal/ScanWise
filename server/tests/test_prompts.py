"""The instructions given to the model keep the rules that protect accuracy."""

from app import prompts
from app.schemas import HealthProfile, ProductData

PROFILE = HealthProfile(diseases=["hypertension"], language="fr")


def test_numbers_rule_is_in_the_system_prompt():
    # A real error found in testing: "2 g of sodium" was written as "2 g of salt".
    assert "SAME NUTRIENT" in prompts.SYSTEM
    assert "Sodium and salt are different" in prompts.SYSTEM


def test_numbers_rule_is_repeated_next_to_the_task():
    chat = prompts.chat_prompt(PROFILE, "Combien de sel ?", [], None, [])
    explain = prompts.explain_prompt(PROFILE, ProductData(name="Chips"), [])
    assert prompts.NUMBERS_RULE in chat
    assert prompts.NUMBERS_RULE in explain


def test_chat_about_a_product_can_answer_about_it():
    """In a product's chat the model answers about the product (its label
    values) and marks other questions as not about it."""
    from app.schemas import ProductData

    product = ProductData(name="Cola", per_100g={"sugars": 10.6}, general_score=63)
    chat = prompts.chat_prompt(PROFILE, "Je peux en boire ?", [], product, [])
    assert "answer about THIS product" in chat
    assert "Talk only about the values listed" in chat
    check = prompts.about_product_prompt(product, "Je peux en boire ?", [])
    assert '{"about_product": false}' in check
    assert '"sugars": 10.6' in chat
    general = prompts.chat_prompt(PROFILE, "Combien de sucre ?", [], None, [])
    assert "THIS product" not in general
    assert "scanned recently" not in general  # no scans given: not mentioned


def test_unknown_values_are_not_shown_to_the_model():
    """A null value made the model guess ("rich in fibre"): it is left out."""
    from app.schemas import ProductData

    text = prompts.product_text(ProductData(name="X", per_100g={"sugars_g": 4.5, "fiber_g": None}))
    assert "sugars_g" in text
    assert "fiber_g" not in text


def test_the_apps_codes_are_written_in_plain_words():
    from app.schemas import ProductData

    text = prompts.product_text(ProductData(name="X", conflicts=["saltVeryHigh"]))
    assert "saltVeryHigh" not in text
    assert "far too much salt for this user" in text
