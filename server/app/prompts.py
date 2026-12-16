"""The instructions sent to the local LLM.

The model only WRITES: it gets the retrieved passages and must answer from
them, citing their numbers. The guardrails then check what it wrote.
"""

import json

from .knowledge_base import Passage
from .schemas import ChatTurn, HealthProfile, ProductData, Targets

SYSTEM = """You are ScanWise, a nutrition assistant for people in Morocco who have type 2 diabetes, high blood pressure or high cholesterol.
Rules:
- Use ONLY the numbered passages given in the message. Never use your own knowledge for health facts.
- Put the numbers of the passages you used in "sources", for example [1, 3]. Every health statement must come from a cited passage.
- If the passages do not contain the answer, set "answerable": false.
- Numbers: copy every quantity exactly as the passage gives it, with the same number, the same unit and the SAME NUTRIENT. Sodium and salt are different nutrients: if the passage says sodium, write sodium. Never convert one nutrient or unit into another yourself, and never round or invent a number.
- Never give a diagnosis. Never talk about medication, treatment or doses: say the user must ask their doctor.
- Only talk about food for type 2 diabetes, high blood pressure and high cholesterol.
- The health scores were computed by the app's own rules: explain them, never change them.
- Never suggest a food that contains one of the user's allergens, and respect the user's diets.
- Prefer foods and products that are easy to find in Morocco.
- Use short, simple sentences.
- Reply with ONE valid JSON object only."""

# Repeated next to each task: small models follow the last lines best.
NUMBERS_RULE = (
    "Before writing a number, find it in the passage and keep the same nutrient and unit: "
    "if the passage says sodium, write sodium (even if the question says salt)."
)

_LANGUAGES = {"fr": "French", "en": "English", "ar": "Arabic"}
_DISEASES = {
    "diabetes": "type 2 diabetes",
    "hypertension": "high blood pressure",
    "cholesterol": "high cholesterol",
}


def language_rule(language: str) -> str:
    return f"Write every text value in {_LANGUAGES.get(language, 'French')}."


def passages_text(passages: list[Passage]) -> str:
    """[1] (WHO, 2023 - Title) passage text..."""
    return "\n\n".join(
        f"[{i}] ({p.organisation}, {p.date} - {p.title})\n{p.text}"
        for i, p in enumerate(passages, start=1)
    )


def profile_text(profile: HealthProfile) -> str:
    diseases = ", ".join(_DISEASES[d] for d in profile.diseases) or "none given"
    diets = ", ".join(profile.diets) or "none"
    allergies = ", ".join(profile.allergies) or "none"
    return (
        f"Diseases: {diseases}. Diets: {diets}. "
        f"ALLERGIES (must always be avoided): {allergies}."
    )


def product_text(product: ProductData) -> str:
    data = product.model_dump(exclude_defaults=True)
    return json.dumps(data, ensure_ascii=False)


def explain_prompt(profile: HealthProfile, product: ProductData, passages: list[Passage]) -> str:
    return f"""Passages:
{passages_text(passages)}

User: {profile_text(profile)}
Product (scores computed by the app): {product_text(product)}

Task: explain why this product suits this user's diseases or not, using the passages.
{NUMBERS_RULE}
Return exactly:
{{"answerable": true, "summary": "2-3 sentences", "positives": ["max 3 short points"], "cautions": ["max 3 short points"], "sources": [1]}}
{language_rule(profile.language)}"""


def chat_prompt(
    profile: HealthProfile,
    question: str,
    history: list[ChatTurn],
    product: ProductData | None,
    passages: list[Passage],
) -> str:
    previous = "\n".join(
        f"{'User' if t.role == 'user' else 'Assistant'}: {t.text}" for t in history[-6:]
    )
    context = f"\nProduct the user is looking at: {product_text(product)}" if product else ""
    return f"""Passages:
{passages_text(passages)}

User: {profile_text(profile)}{context}

Conversation so far:
{previous or "(none)"}

Question: "{question}"
Answer in 1 to 4 short sentences, from the passages only.
{NUMBERS_RULE}
If the question is not about food for type 2 diabetes, high blood pressure or high cholesterol, set "in_scope": false.
Return exactly:
{{"in_scope": true, "answerable": true, "answer": "...", "sources": [1]}}
{language_rule(profile.language)}"""


def alternatives_prompt(profile: HealthProfile, product: ProductData, passages: list[Passage]) -> str:
    return f"""Passages:
{passages_text(passages)}

User: {profile_text(profile)}
Scanned product: {product_text(product)}

Task: suggest 3 healthier foods or product types for this user, instead of this product, using the passages.
Return exactly:
{{"answerable": true, "alternatives": [{{"name": "food or product type", "why": "one short reason"}}], "sources": [1]}}
{language_rule(profile.language)}"""


def meal_plan_prompt(profile: HealthProfile, targets: Targets, passages: list[Passage]) -> str:
    return f"""Passages:
{passages_text(passages)}

User: {profile_text(profile)}
Daily targets: {round(targets.kcal)} kcal, protein {round(targets.protein)} g, carbs {round(targets.carbs)} g, fat {round(targets.fat)} g.

Task: a realistic 1-day meal plan with exactly 4 meals: breakfast, lunch, snack, dinner.
- The total of the 4 meals must be close to the daily targets.
- Follow the passages for each of the user's diseases. Prefer local Moroccan foods.
- Give each food with a quantity a person can measure (grams, pieces, spoons, bowls).
- No supplements, no medication.
Return exactly:
{{"answerable": true, "title": "short title", "meals": [{{"meal": "breakfast", "foods": ["..."], "kcal": 0, "protein": 0, "carbs": 0, "fat": 0}}], "sources": [1]}}
The "meal" values must be exactly: breakfast, lunch, snack, dinner (in English).
{language_rule(profile.language)} (title and foods only)"""
