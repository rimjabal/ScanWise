"""The instructions sent to the local LLM.

The model only WRITES: it gets the retrieved passages and must answer from
them, citing their numbers. The guardrails then check what it wrote.
"""

import json
import re

from .guardrails import ALLERGEN_WORDS, allergens_in, forbidden_in, normalize
from .knowledge_base import Passage
from .portions import DAILY_AMOUNTS, LIMITS, portion_facts
from .schemas import ChatTurn, HealthProfile, ProductData, ScannedProduct

SYSTEM = """You are ScanWise, a nutrition assistant for people in Morocco who have type 2 diabetes, high blood pressure or high cholesterol.
Rules:
- Use ONLY the numbered passages given in the message. Never use your own knowledge for health facts.
- Put the numbers of the passages you used in "sources", for example [1, 3]. Every health statement must come from a cited passage.
- If the passages do not contain the answer, set "answerable": false.
- Numbers: copy every quantity exactly as the passage gives it, with the same number, the same unit and the SAME NUTRIENT. Sodium and salt are different nutrients: if the passage says sodium, write sodium. Never convert one nutrient or unit into another yourself, and never round or invent a number.
- Never give a diagnosis. Never talk about medication, treatment or doses: say the user must ask their doctor.
- Only talk about food and healthy eating, for people with type 2 diabetes, high blood pressure or high cholesterol.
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


# What each diet forbids, in plain words: "gluten_free" alone did not stop
# the model from proposing bread.
_DIETS = {
    "gluten_free": "gluten-free (NO bread, khobz, msemen, couscous, pasta, wheat, barley, oats, biscuits; "
                   "rice, potatoes, quinoa, lentils, chickpeas are fine)",
    "lactose_intolerant": "lactose intolerant (NO milk, yogurt, cheese, cream, butter)",
    "vegetarian": "vegetarian (NO meat, NO fish)",
    "vegan": "vegan (NO meat, fish, eggs, dairy, honey)",
    "halal": "halal (NO pork, NO alcohol)",
}


def profile_text(profile: HealthProfile) -> str:
    diseases = ", ".join(_DISEASES[d] for d in profile.diseases) or "none given"
    diets = "; ".join(_DIETS.get(d, d) for d in profile.diets) or "none"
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
    "sugarVeryHigh": "far too much sugar for this user",
    "saltHigh": "too much salt for this user",
    "saltModerate": "a moderate amount of salt",
    "saltVeryHigh": "far too much salt for this user",
    "sodiumAdditive": "sodium additives",
    "saturatedFat": "too much saturated fat for this user",
    "saturatedFatModerate": "a moderate amount of saturated fat",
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


_COUNT = re.compile(
    r"\b(\d{1,2}|une?|deux|trois|quatre|two|three|four)\s+"
    r"(cuill\w*|portions?|biscuits?|barres?|morceaux?|pieces?|verres?|canettes?|spoons?|servings?|cookies?|glass(?:es)?|cans?)"
)
_WORDS = {"un": 1, "une": 1, "deux": 2, "trois": 3, "quatre": 4, "two": 2, "three": 3, "four": 4}


def product_answers(product: ProductData, profile: HealthProfile, question: str) -> str:
    """What the code can already answer about this product: the verdict,
    "y a du gluten ?", "2 cuillères, c'est trop ?"."""
    lines = [f"Verdict of the app: {_verdict(product, profile)}."]
    text = normalize(question)
    label = f"{product.name} {product.category} {product.ingredients}"
    for allergen in ALLERGEN_WORDS:
        if allergens_in(text, [allergen]):
            found = allergen in product.conflicts or bool(allergens_in(label, [allergen]))
            lines.append(
                f"The question is about the allergen {allergen}. ANSWER: "
                + (f"YES, this product contains {allergen}. Say only this and what it means for the user: no other value." if found else
                   f"the app did not find {allergen} in it, but the user must check the label on the package.")
            )
    count = _COUNT.search(text)
    if count and product.serving_g:
        n = _WORDS.get(count.group(1)) or int(count.group(1))
        parts = []
        for key, (name, limit, _, _) in LIMITS.items():
            value = product.per_100g.get(key)
            if value is not None:
                grams = value * product.serving_g * n / 100
                parts.append(f"{grams:.1f} g of {name} = {round(grams / limit * 100)}% of the WHO daily limit")
        lines.append(f"{n} portions of {product.serving_g:g} g (one {count.group(2)} counted as one portion): "
                     + "; ".join(parts) + ".")
    return "\n".join(lines)


def product_chat_prompt(
    profile: HealthProfile,
    question: str,
    history: list[ChatTurn],
    product: ProductData,
    passages: list[Passage],
    answers: str = "",
) -> str:
    """The chat of ONE product: every answer is about that product."""
    return f"""Passages:
{passages_text(passages)}

User: {profile_text(profile)}
This chat is about ONE product (label values per 100 g, scores computed by the app): {product_text(product)}
{answers}

Conversation so far:
{_conversation(history)}

Question: "{question}"
Task: answer the question directly in the first sentence, answer about THIS product, then quote its label values or its scores, and say what the passages recommend for the user's diseases.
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


def _verdict(item: ProductData | ScannedProduct, profile: HealthProfile) -> str:
    """The clear answer to "is it good for me?", from the app's own score
    (same levels as score_level.dart) and the user's diets. Alone, the model
    said "yes" to gluten biscuits for a gluten-free user."""
    broken = forbidden_in(f"{item.name} {item.category}", profile.allergies, profile.diets)
    found = getattr(item, "conflicts", [])
    if "gluten_free" in profile.diets and "gluten" in found and "gluten_free" not in broken:
        broken.append("gluten_free")
    broken += [a for a in profile.allergies if a in found and a not in broken]
    if broken:
        return f"NO, this user must NOT eat it: it breaks {', '.join(b.replace('_', '-') for b in broken)}"
    score = item.personal_score if item.personal_score is not None else item.general_score
    if score is None:
        return "no score"
    if score >= 75:
        return "YES, excellent for this user"
    if score >= 50:
        return "YES, good for this user"
    if score >= 25:
        return "poor: only sometimes, in a small portion"
    return "NOT good for this user: rarely, and a small portion"


def _ranking(scanned: list[ScannedProduct]) -> str:
    """Who has the best score, ties included: the model can't compare."""
    scored = [p for p in scanned if p.personal_score is not None]
    if len(scored) < 2:
        return ""
    ordered = sorted(scored, key=lambda p: -p.personal_score)
    best = [p.name for p in ordered if p.personal_score == ordered[0].personal_score]
    line = ", ".join(f"{p.name} {p.personal_score}/100" for p in ordered)
    winner = f"TIE for the best score: {' and '.join(best)}" if len(best) > 1 else f"Best: {best[0]}"
    return f"\nRanking by the user's personal score: {line}. {winner}."


def scanned_text(scanned: list[ScannedProduct], profile: HealthProfile) -> str:
    """The user's recent scans, numbered, with the last messages of each one's chat."""
    if not scanned:
        return "(none)"
    lines = []
    for i, item in enumerate(scanned, start=1):
        data = _with_numbers(item.model_dump(exclude_defaults=True, exclude={"chat"}), item)
        data["verdict_of_the_app"] = _verdict(item, profile)
        lines.append(f"P{i}. {json.dumps(data, ensure_ascii=False)}")
        for turn in item.chat:
            who = "User" if turn.role == "user" else "Assistant"
            lines.append(f"    {who} (in this product's chat): {turn.text}")
    return "\n".join(lines) + _ranking(scanned)


def general_chat_prompt(
    profile: HealthProfile,
    question: str,
    history: list[ChatTurn],
    scanned: list[ScannedProduct],
    passages: list[Passage],
    food_facts: str = "",
    meaning: str = "",
) -> str:
    """The general nutrition chat. [scanned] is empty when the question is
    not about the user's products: shown anyway, the model talked about
    them all the time ("tonight, choose the Prince biscuits")."""
    if scanned:
        products = f"""Products the user scanned recently, newest first (P1 = the last one; scores computed by the app):
{scanned_text(scanned, profile)}

"""
        rules = """- A question about one of the scanned products (by its name, its brand, or "the product I scanned"): start with its "verdict_of_the_app", in your own words, then explain with its values, its scores and its earlier chat, and what the passages recommend.
- A question only about the list itself (which products were scanned, their scores, what was said in their chats): answer from the list, set "from_scan_list": true, and give no health advice.
"""
    else:
        products, rules = "", ""
    return f"""Passages:
{passages_text(passages) or "(none)"}

{DAILY_AMOUNTS}

User: {profile_text(profile)}
{food_facts}{products}Conversation so far:
{_conversation(history)}

Question: "{question}"{f"""
It means: "{meaning}\"""" if meaning else ""}
Rules:
- Answer THIS question directly in the first sentence: yes or no, the quantity, or the foods asked for. Ignore the passages that speak of something else.
- A general nutrition question: answer in general, from the passages.
- "Does this food lower my blood pressure / sugar / cholesterol?": no single food treats a disease. Say it, then say what the passages recommend overall, and how this food can fit in.
- "Why?": give the reason, from the passages.
{rules}- Asked what to eat, or for a meal or snack idea: name 2 to 4 real, simple foods, easy to find in Morocco, that fit the passages, the user's diseases AND the diets and allergies above.
- Asked about a food: first say if it suits THIS user. If their diet or an allergy forbids it, say so first, and name a replacement. Use the food table above when the food is in it. If the passages don't speak of this food, say what they recommend for its food group.
- If the question is not about food, nutrition or healthy eating{", nor about the scanned products" if scanned else ""}, set "in_scope": false.
Answer in 1 to 4 short sentences, without repeating the question. Health facts and quantities come from the passages, the official daily amounts and the food table only: give no other quantity. A daily intake is for the whole day, never what a food contains.
{QUESTION_RULE}
{NUMBERS_RULE}
{FACTS_RULE if scanned else ""}
Return exactly:
{{"in_scope": true, "answerable": true, "from_scan_list": false, "answer": "...", "sources": [1]}}
{language_rule(profile.language)}"""


SYSTEM_REWRITE = "You rewrite questions for a nutrition search engine. Reply with ONE valid JSON object only."


# Moroccan darija, in Latin or Arabic letters, word by word. The code
# translates first: alone, the model read "tmra" (a date) as "tomorrow".
_DARIJA = {
    "wach": "is it / can", "wash": "is it / can", "n9der": "I can", "nakol": "eat", "nakoul": "eat", "nakl": "eat",
    "nchreb": "drink", "khobz": "bread", "lkhobz": "bread", "tmar": "dates (fruit)", "tmer": "dates (fruit)",
    "tmra": "dates (fruit)", "atay": "tea", "9ahwa": "coffee", "sokkar": "sugar", "sokar": "sugar", "skar": "sugar",
    "soukar": "sugar", "mel7a": "salt", "lmel7a": "salt", "mel7": "salt", "bla": "without", "chhal": "how much",
    "ch7al": "how much", "chno": "what", "chnou": "what", "achno": "what", "mezyan": "good", "mezyana": "good",
    "khayb": "bad", "khayba": "bad", "men": "of", "f": "in", "nhar": "one day", "lyoum": "today", "lil": "night",
    "3chiya": "evening", "l3cha": "dinner", "ftour": "breakfast", "lftour": "breakfast", "ghda": "lunch",
    "lghda": "lunch", "bghit": "I want", "n9ass": "to lose weight", "nd3af": "to lose weight", "bzaf": "a lot",
    "chwiya": "a little", "kol": "every", "kola": "every", "hlib": "milk", "l7lib": "milk", "7lib": "milk",
    "lham": "meat", "l7em": "meat", "7em": "meat", "djaj": "chicken", "hout": "fish", "l7out": "fish", "bid": "eggs",
    "lbid": "eggs", "zit": "oil", "zitoun": "olives", "zitoune": "olives", "limoun": "orange", "limon": "orange",
    "3sel": "honey", "l3sel": "honey", "3asir": "juice", "rouz": "rice", "ma9arona": "pasta", "btata": "potatoes",
    "khodra": "vegetables", "lkhodra": "vegetables", "fakiha": "fruit", "ghlal": "fruit", "tension": "blood pressure",
    "tansyo": "blood pressure", "3lach": "why", "kifach": "how", "ola": "or", "wla": "or", "liya": "for me",
    "lia": "for me", "dyal": "of", "dial": "of", "had": "this", "makla": "food", "seksu": "couscous",
    "واش": "is it / can", "نقدر": "I can", "ناكل": "eat", "نشرب": "drink", "شحال": "how much", "شنو": "what",
    "بغيت": "I want", "بلا": "without", "مزيان": "good", "مزيانة": "good", "ف": "in", "النهار": "the day",
    "العشا": "dinner", "الغدا": "lunch", "الفطور": "breakfast", "أتاي": "tea", "علاش": "why", "بزاف": "a lot",
    "الحوت": "fish", "الدجاج": "chicken", "ديال": "of", "هاد": "this", "كل": "every",
}


def from_darija(question: str) -> str:
    """"atay bla sokkar mezyan" -> "tea without sugar good"."""
    return " ".join(_DARIJA.get(w, w) for w in re.findall(r"\w+", question.lower()))


def is_darija(question: str) -> bool:
    """Arabic letters, digits inside words (n9der, 3chiya), or usual words."""
    text = question.lower()
    return bool(re.search(r"[\u0600-\u06ff]|\b[a-z]*[a-z][379][a-z]+|\b[379][a-z]{2,}", text)) or bool(
        {"wach", "nakol", "khobz", "bghit", "chno", "chhal", "mezyan", "atay", "nchreb"} & set(re.findall(r"\w+", text))
    )


def rewrite_prompt(question: str, history: list[ChatTurn]) -> str:
    """A first, short call: "wach n9der nakol khobz ?" or "et le soir ?"
    can't be searched as they are."""
    help_line = f' It is in Moroccan darija; word by word it says: "{from_darija(question)}".' if is_darija(question) else ""
    return f"""Conversation so far:
{_conversation(history)}

New message: "{question}"

The message may be misspelled or very short.{help_line} Rewrite it as ONE clear, complete question in English that can be understood without the conversation. Keep its meaning; add nothing. If it is a new topic, ignore the conversation.
Examples: "sel par jour" -> "How much salt can I eat per day?"; "miel ou sucre ?" -> "Is honey better than sugar?"; "une idee de gouter" -> "What can I eat as an afternoon snack?"; "donne moi un petit dejeuner" -> "What can I eat for breakfast?"; "et en cuillère ?" after a question on salt -> "How many spoons of salt per day?".
"foods": the foods named in the question, in English, singular ([] if none).
Return exactly:
{{"question": "...", "foods": []}}"""


SYSTEM_CHECK = "You check facts for a nutrition app. Be strict and literal. Reply with ONE valid JSON object only."


def check_prompt(question: str, sentences: list[str], passages: list[Passage], facts: str) -> str:
    """Second reading of an answer, sentence by sentence."""
    numbered = "\n".join(f"S{i}. {s}" for i, s in enumerate(sentences, start=1))
    return f"""Reference:
{passages_text(passages)}
{facts}

Question: "{question}"
Answer to check:
{numbered}

Which sentences are WRONG? A sentence is wrong only if it contradicts the reference, or gives a number, a quantity, a frequency ("two a day") or a health effect that the reference does not give. Common food knowledge (lentils are legumes, an apple is a fruit), meal ideas and polite sentences are NOT wrong.
Return exactly: {{"wrong": []}} or {{"wrong": [2]}}"""


def fix_hint(problems: list[str]) -> str:
    """Added when the answer is written again: what was wrong in it."""
    listed = "\n".join(f"- {p}" for p in problems)
    return f"""Your previous answer had these problems. Write a new answer without them:
{listed}"""


def alternatives_prompt(
    profile: HealthProfile, product: ProductData, passages: list[Passage], choices: list[str] | None = None
) -> str:
    if choices:
        listed = "\n".join(f"{n}. {c}" for n, c in enumerate(choices, 1))
        return f"""Passages:
{passages_text(passages)}

User: {profile_text(profile)}
Scanned product: {product_text(product)}

Possible replacements (all allowed for this user):
{listed}

Task: choose the numbers of the 3 best replacements for this product and this user (fewer if the list is shorter).
Return exactly:
{{"answerable": true, "alternatives": [{{"number": 1}}, {{"number": 2}}, {{"number": 3}}], "sources": [1]}}
{language_rule(profile.language)}"""
    return f"""Passages:
{passages_text(passages)}

User: {profile_text(profile)}
Scanned product: {product_text(product)}

Task: suggest 3 healthier foods or product types for this user, instead of this product, using the passages.
Return exactly:
{{"answerable": true, "alternatives": [{{"name": "food or product type", "why": "one short reason"}}], "sources": [1]}}
{language_rule(profile.language)}"""


def meal_plan_prompt(
    profile: HealthProfile, choices: dict[str, list[str]], meals: dict[str, list[str]], passages: list[Passage]
) -> str:
    """The model only chooses foods; menu.py computes grams and calories."""
    lists = "\n".join(f"{slot}: {', '.join(ids)}" for slot, ids in choices.items())
    wanted = "\n".join(f"{meal}: one food from each of: {', '.join(slots)}" for meal, slots in meals.items())
    example = ", ".join(f'"{meal}": ["food", "food"]' for meal in meals)
    return f"""Passages:
{passages_text(passages)}

User: {profile_text(profile)}

Foods this user may eat, by group:
{lists}

Task: compose a varied, tasty 1-day menu that people in Morocco would really eat, following the passages.
{wanted}
Copy the food names exactly from the lists. Use each food only once in the day.
Return exactly:
{{"answerable": true, "title": "short title", {example}, "sources": [1]}}
{language_rule(profile.language)} (title only)"""
