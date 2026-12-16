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
