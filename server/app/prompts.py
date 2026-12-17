"""The instructions sent to the local LLM.

The model only WRITES: it gets the retrieved passages and must answer from
them, citing their numbers. The guardrails then check what it wrote.
"""

import json

from .knowledge_base import Passage
from .portions import portion_facts
from .schemas import ChatTurn, HealthProfile, ProductData, ScannedProduct, Targets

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

# For small yes/no decisions (no passages, no health content).
SYSTEM_CLASSIFY = "You classify questions for a nutrition app. Reply with ONE valid JSON object only."

# Repeated next to each task: small models follow the last lines best.
NUMBERS_RULE = (
    "Before writing a number, find it in the passage and keep the same nutrient and unit: "
    "if the passage says sodium, write sodium (even if the question says salt)."
)

# Repeated next to each task: the model must not add facts of its own.
FACTS_RULE = (
    "Talk only about the values listed in the product data; say nothing about what the product "
    "contains or lacks beyond them. To call a value high or too much, use only the app's "
    "\"problems_found_by_the_app\" and scores; otherwise just give the number. "
    "You may always say how much one portion represents, with the \"numbers_computed_by_the_app\" "
    "(grams per portion and share of the WHO daily limit): copy them, never compute your own. "
    "Never compare the product with other products, and never apply to it what a passage says "
    "about another food (for example salt substitutes)."
)

# The answer must reply to the question asked, to the user.
QUESTION_RULE = (
    "Answer the question that was asked, in your first sentence. If it asks how often or how much "
    "(every day, once a week, sometimes, a portion, a glass, how many, how much), start with a "
    "direct answer built on the \"numbers_computed_by_the_app\" (grams per portion, share of the "
    "WHO daily or weekly limit), then give the reason from the passages. "
    "Speak to the user directly (\"vous\" in French, \"you\" in English); never write "
    "\"the user\", \"this person\" or \"ce utilisateur\"."
)

# Last try when every sentence judged a value the app's rules did not flag.
NEUTRAL_HINT = (
    "Your summary must NOT judge any value (no high, low, rich, acceptable, problem). "
    "Write 2 sentences: first the values of the product data with their numbers, then what "
    "the passages recommend about these nutrients in general."
)

# Added when the model is asked again because a percentage was its own.
NUMBERS_HINT = (
    "Careful: every percentage you write must be copied from \"numbers_computed_by_the_app\" or "
    "from a passage. Never compute a percentage or a portion yourself."
)

# Added when the model is asked again because it called a value high on
# its own (the app's rules had not flagged it).
CLAIMS_HINT = (
    "Careful: do NOT say the product is rich in, high in or has too much sugar, carbohydrates, salt "
    "or fat unless that problem is in its \"problems_found_by_the_app\" list. Never say a value is "
    "acceptable, within limits or above a recommendation, and never mention a disease the user "
    "doesn't have. Give the number instead. Every percentage must be copied from "
    "\"numbers_computed_by_the_app\" or a passage: never compute one yourself."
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


# Clear names for the label values. "salt" alone was sometimes written as
# sodium by the model: the name now says which one it is.
_VALUE_NAMES = {
    "salt_g": "salt_g (this is SALT, not sodium)",
    "sodium_g": "sodium_g (this is SODIUM, not salt)",
}


def product_text(product: ProductData) -> str:
    data = product.model_dump(exclude_defaults=True)
    # Unknown values are left out: shown as null, the model guessed them.
    if "per_100g" in data:
        data["per_100g"] = {
            _VALUE_NAMES.get(k, k): v for k, v in data["per_100g"].items() if v is not None
        }
    # Plain words instead of the app's codes ("saltVeryHigh" was copied
    # into answers as it is).
    if "conflicts" in data:
        data["problems_found_by_the_app"] = [_FLAG_NAMES.get(c, c) for c in data.pop("conflicts")]
    return json.dumps(_with_numbers(data, product), ensure_ascii=False)


def _with_numbers(data: dict, product: ProductData | ScannedProduct) -> dict:
    """Adds the grams per portion and the share of the WHO limits,
    computed by the code (portions.py), instead of the raw portion size."""
    data.pop("serving_g", None)
    data.pop("serving_size", None)
    facts = portion_facts(product)
    if facts:
        data["numbers_computed_by_the_app"] = facts
    return data


_FLAG_NAMES = {
    "sugar": "too much sugar for this user",
    "saltHigh": "too much salt for this user",
    "saltVeryHigh": "far too much salt for this user",
    "sodiumAdditive": "sodium additives",
    "saturatedFat": "too much saturated fat for this user",
    "transFat": "trans fat",
    "gluten": "contains gluten", "milk": "contains milk", "pork": "contains pork",
    "alcohol": "contains alcohol", "gelatin": "contains gelatin",
    "meat": "contains meat", "animal": "contains animal products",
}


def explain_prompt(profile: HealthProfile, product: ProductData, passages: list[Passage]) -> str:
    return f"""Passages:
{passages_text(passages)}

User: {profile_text(profile)}
Product (scores computed by the app): {product_text(product)}

Task: explain why this product suits this user's diseases or not, using the passages. If the user has no disease, explain it for healthy eating in general. Speak to the user directly ("vous" in French, "you" in English).
{NUMBERS_RULE}
{FACTS_RULE}
Return exactly:
{{"answerable": true, "summary": "2-3 sentences", "positives": ["0 to 3 short points"], "cautions": ["0 to 3 short points"], "sources": [1]}}
"positives" and "cautions" may be empty lists: never fill them with something that is not in the product data or the passages.
{language_rule(profile.language)}"""


def chat_prompt(
    profile: HealthProfile,
    question: str,
    history: list[ChatTurn],
    product: ProductData | None,
    passages: list[Passage],
    scanned: list[ScannedProduct] | None = None,
) -> str:
    """The product's own chat when [product] is given, else the general chat."""
    if product:
        return product_chat_prompt(profile, question, history, product, passages)
    return general_chat_prompt(profile, question, history, scanned or [], passages)


def _conversation(history: list[ChatTurn]) -> str:
    return "\n".join(
        f"{'User' if t.role == 'user' else 'Assistant'}: {t.text}" for t in history[-6:]
    ) or "(none)"


def product_chat_prompt(
    profile: HealthProfile,
    question: str,
    history: list[ChatTurn],
    product: ProductData,
    passages: list[Passage],
) -> str:
    """The chat of ONE product: every answer is about that product."""
    return f"""Passages:
{passages_text(passages)}

User: {profile_text(profile)}
This chat is about ONE product (label values per 100 g, scores computed by the app): {product_text(product)}

Conversation so far:
{_conversation(history)}

Question: "{question}"
Task: answer about THIS product: quote its label values or its scores, and say what the passages recommend for the user's diseases.
If the question is not about food for type 2 diabetes, high blood pressure or high cholesterol, set "in_scope": false.
Answer in 1 to 4 short sentences. Health facts come from the passages only; the product's own values come from its label above.
{QUESTION_RULE}
{NUMBERS_RULE}
{FACTS_RULE}
Return exactly:
{{"in_scope": true, "answerable": true, "answer": "...", "sources": [1]}}
{language_rule(profile.language)}"""


def about_product_prompt(product: ProductData, question: str, history: list[ChatTurn]) -> str:
    """One small task before answering in a product's chat: is the question
    about this product? (Asked alone, the model decides much better than
    when it must decide and answer at the same time.)"""
    return f"""The user is in the chat of ONE product: {product.name} ({product.category}).

Conversation so far:
{_conversation(history)}

Question: "{question}"
Is this question about this product? It IS about the product if it asks about eating or drinking it, how often, how much, whether it is good or bad for the user, its sugars, salt, fats, calories, ingredients, additives or score, or what to eat instead of it. Words like "it", "this", "ce produit", "en", "le", "ça" refer to the product.
It is NOT about the product if it asks about other foods, meals, recipes or diets in general, without this product.
Return exactly: {{"about_product": true}} or {{"about_product": false}}"""


def scanned_text(scanned: list[ScannedProduct]) -> str:
    """The user's recent scans, numbered, with the last messages of each one's chat."""
    if not scanned:
        return "(none)"
    lines = []
    for i, item in enumerate(scanned, start=1):
        data = _with_numbers(item.model_dump(exclude_defaults=True, exclude={"chat"}), item)
        lines.append(f"P{i}. {json.dumps(data, ensure_ascii=False)}")
        for turn in item.chat:
            who = "User" if turn.role == "user" else "Assistant"
            lines.append(f"    {who} (in this product's chat): {turn.text}")
    return "\n".join(lines)


def general_chat_prompt(
    profile: HealthProfile,
    question: str,
    history: list[ChatTurn],
    scanned: list[ScannedProduct],
    passages: list[Passage],
) -> str:
    """The general nutrition chat, which also knows the user's scans."""
    return f"""Passages:
{passages_text(passages) or "(none)"}

User: {profile_text(profile)}
Products the user scanned recently, newest first (scores computed by the app):
{scanned_text(scanned)}

Conversation so far:
{_conversation(history)}

Question: "{question}"
Rules:
- A general nutrition question: answer in general, from the passages.
- A question about one of the scanned products (by its name, its brand, or "the product I scanned"): answer about THAT product, using its values, its scores and its earlier chat, and what the passages recommend.
- A question only about the list itself (which products were scanned, their scores, what was said in their chats): answer from the list, set "from_scan_list": true, and give no health advice.
- If the question is not about food for type 2 diabetes, high blood pressure or high cholesterol, and not about the scanned products, set "in_scope": false.
Answer in 1 to 4 short sentences. Health facts come from the passages only.
{QUESTION_RULE}
{NUMBERS_RULE}
{FACTS_RULE}
Return exactly:
{{"in_scope": true, "answerable": true, "from_scan_list": false, "answer": "...", "sources": [1]}}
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
