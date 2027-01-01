"""The app's own food table (assets/data/foods.json, values per 100 g).

Used by the menu (menu.py) and by the chat: when the question names a food
("les olives, c'est bon pour moi ?"), the model gets its real values. Without
them it guessed, and once gave olives the salt of a scanned biscuit.
"""

import json
import re
from functools import lru_cache
from pathlib import Path

from .guardrails import allergens_in, contains_any, food_words, normalize, sentences
from .schemas import HealthProfile

FOODS_FILE = Path(__file__).resolve().parents[2] / "assets" / "data" / "foods.json"

MEAT = {"chicken_breast", "chicken_thigh", "beef_mince", "beef_steak", "lamb", "kefta", "merguez", "turkey", "khlii",
        "tuna_water", "tuna_oil", "sardines_canned", "sardines_fresh", "salmon", "white_fish", "shrimp", "calamari",
        "tajine_chicken", "tajine_kefta", "pastilla", "rfissa", "tanjia", "mechoui", "burger", "shawarma", "harira"}

_ANIMAL_FATS = {"butter", "smen", "cream"}
_SWEET_DRINKS = {"cola", "orange_juice", "atay"}

# Words of everyday questions that are also a food name or alias.
_TOO_GENERAL = {"sucre", "sugar", "sel", "salt", "سكر", "ملح"}


@lru_cache(maxsize=1)
def foods() -> dict[str, dict]:
    return {f["id"]: f for f in json.loads(FOODS_FILE.read_text(encoding="utf-8"))}


def broken_rules(food: dict, profile: HealthProfile) -> list[str]:
    """The allergies and diets of the user that this food breaks."""
    allergens = food.get("allergens", [])
    names = " , ".join([*food["names"].values(), *food.get("aliases", [])])
    broken = [a for a in profile.allergies if a in allergens or allergens_in(names, [a])]
    diets = profile.diets
    if "gluten_free" in diets and "gluten" in allergens:
        broken.append("gluten-free diet")
    if "lactose_intolerant" in diets and "milk" in allergens:
        broken.append("lactose intolerance")
    if "vegetarian" in diets and food["id"] in MEAT:
        broken.append("vegetarian diet")
    if "vegan" in diets and (food["id"] in MEAT or food["id"] == "honey" or {"milk", "eggs"} & set(allergens)):
        broken.append("vegan diet")
    return broken


def named_in(text: str) -> list[dict]:
    """The foods named in a question, the longest names first ("pain
    complet" is the wholemeal bread, not also "pain")."""
    # "Coca Zero" is not the cola of the table: it has no sugar.
    rest = re.sub(r"\b\w+[- ](?:zero|light)\b", " ", food_words(text))
    rest = re.sub(r"(?<!\w)(?:ال|وال|بال)(?=\w{3})", "", rest)  # Arabic article
    names = []
    for food in foods().values():
        for name in [*food["names"].values(), *food.get("aliases", [])]:
            plain = normalize(re.sub(r"\s*\(.*?\)", "", name)).strip()
            if len(plain) > 2 and plain not in _TOO_GENERAL:
                names.append((plain, food))
    found = []
    for plain, food in sorted(names, key=lambda n: -len(n[0])):
        if food not in found and contains_any(rest, [plain]):
            found.append(food)
            rest = re.sub(rf"(?<!\w){re.escape(plain)}(?:s|es|x)?(?!\w)", " ", rest)
    return found[:4]


# English names that are also French words.
_ALSO_FRENCH = {"dates", "raisins", "melon", "orange", "chips", "pain", "cola", "biscuits", "pizza", "burger"}


@lru_cache(maxsize=1)
def _english_names() -> list[tuple[re.Pattern, str]]:
    pairs = {}
    for food in foods().values():
        clean = lambda name: re.sub(r"\s*\(.*?\)", "", name).strip().lower()  # noqa: E731
        english, french = clean(food["names"]["en"]), clean(food["names"]["fr"])
        if english != french and english not in _ALSO_FRENCH:
            pairs.setdefault(english, french)
    # The longest first: "sweet potato" before "potato".
    return [
        (re.compile(rf"(?<!\w){re.escape(e)}(?:e?s)?(?!\w)", re.I), f)
        for e, f in sorted(pairs.items(), key=lambda p: -len(p[0]))
    ]


def in_language(text: str, language: str) -> str:
    """The sources are in English: the model sometimes leaves "sweet
    potatoes" in a French answer."""
    if language != "fr" or not re.search(r"\b(?:vous|votre|les|des|est|le|la)\b", text):
        return text
    text = re.sub(r"\bfree sugars?\b", "sucres libres", text, flags=re.I)
    for pattern, french in _english_names():
        text = pattern.sub(french, text)
    return text


def named_by_the_model(names: list[str]) -> list[dict]:
    """The foods the rewriting step found ("olives" -> "Green olives")."""
    found = []
    for name in names:
        word = normalize(name).strip().rstrip("s")
        if len(word) < 3 or word in ("sugar", "salt", "food"):
            continue
        exact = named_in(name)
        near = [f for f in foods().values() if re.search(rf"\b{re.escape(word)}s?\b", normalize(f["names"]["en"]))]
        for food in (exact or near)[:1]:
            if food not in found:
                found.append(food)
    return found[:3]


_RULE_NAMES = {
    "gluten-free diet": ("votre régime sans gluten", "your gluten-free diet", "نظامك الخالي من الغلوتين"),
    "lactose intolerance": ("votre intolérance au lactose", "your lactose intolerance", "عدم تحمل اللاكتوز لديك"),
    "vegetarian diet": ("votre régime végétarien", "your vegetarian diet", "نظامك النباتي"),
    "vegan diet": ("votre régime végan", "your vegan diet", "نظامك النباتي الصرف"),
}


def warning(food: dict, profile: HealthProfile) -> str:
    """The sentence written by the code when the model did not manage to
    say why a food is a problem for this user ("" if it is not one)."""
    lang = {"en": 1, "ar": 2}.get(profile.language, 0)
    name = re.sub(r"\s*\(.*?\)", "", food["names"][("fr", "en", "ar")[lang]])
    broken = broken_rules(food, profile)
    if broken:
        allergy = ("votre allergie", "your allergy", "حساسيتك")[lang]
        why = ", ".join(dict.fromkeys(_RULE_NAMES[b][lang] if b in _RULE_NAMES else allergy for b in broken))
        return (f"{name} : à éviter, à cause de {why}.", f"{name}: avoid it, because of {why}.",
                f"{name}: يجب تجنبه بسبب {why}.")[lang]
    sweet = "diabetes" in profile.diseases and (food["sugar"] >= 22.5 or food["id"] in _SWEET_DRINKS)
    salty = "hypertension" in profile.diseases and food["salt"] >= 1.5
    if not sweet and not salty and food["id"] in _ANIMAL_FATS:
        return (
            f"{name} : en petite quantité seulement, car c'est riche en graisses saturées. L'huile d'olive est un meilleur choix.",
            f"{name}: only a small amount, because it is high in saturated fat. Olive oil is a better choice.",
            f"{name}: كمية صغيرة فقط، لأنه غني بالدهون المشبعة. زيت الزيتون خيار أفضل.",
        )[lang]
    if not sweet and not salty:
        return ""
    value = food["salt"] if salty else food["sugar"]
    kind = (("sel", "salt", "ملح") if salty else ("sucres", "sugars", "سكريات"))[lang]
    return (
        f"{name} : déconseillé pour vous, sauf une très petite quantité de temps en temps, car il y a {value:g} g de {kind} pour 100 g.",
        f"{name}: not recommended for you, except a very small amount from time to time: {value:g} g of {kind} per 100 g.",
        f"{name}: لا ينصح به لك، إلا كمية صغيرة جدا من حين لآخر، لأنه يحتوي على {value:g} غ من ال{kind} في كل 100 غ.",
    )[lang]


# Foods that people count: "how many dates can I eat?".
_PIECES = {"dates", "medjool", "dried_figs", "chebakia", "ghriba", "gazelle_horns", "biscuits", "granola_bar", "olives"}


def how_many(food: dict, profile: HealthProfile) -> str:
    """"How many dates?": arithmetic on the table. The model answered that
    two dates are 50 g of sugar. "" when the food is not a problem."""
    if food["id"] not in _PIECES or broken_rules(food, profile):
        return ""
    salty = "hypertension" in profile.diseases and food["salt"] >= 1.5
    if not salty and not ("diabetes" in profile.diseases and food["sugar"] >= 22.5):
        return ""
    lang = {"en": 1, "ar": 2}.get(profile.language, 0)
    name = food["names"][("fr", "en", "ar")[lang]]
    grams = food["salt" if salty else "sugar"] * food["unit_g"] / 100
    value = f"{grams:.1f}"
    limit = 5 if salty else 50
    kind = (("de sel", "of salt", "من الملح") if salty else ("de sucres", "of sugars", "من السكر"))[lang]
    return (
        f"{name} : très peu, et pas tous les jours. Une seule pièce ({food['unit_g']} g) apporte déjà environ "
        f"{value.replace('.', ',')} g {kind}. Pour comparer, le maximum conseillé par l'OMS est de {limit} g par jour"
        + (" au total." if salty else " de sucres libres."),
        f"{name}: very few, and not every day. One piece ({food['unit_g']} g) already brings about {value} g {kind}. "
        f"To compare, the maximum advised by WHO is {limit} g per day" + (" in total." if salty else " of free sugars."),
        f"{name}: كمية قليلة جدا وليس كل يوم. حبة واحدة ({food['unit_g']} غ) تحتوي على حوالي {value} غ {kind}. "
        f"للمقارنة، الحد الأقصى الذي توصي به منظمة الصحة العالمية هو {limit} غ في اليوم" + ("." if salty else " من السكريات الحرة."),
    )[lang]


_DIET_REASON = re.compile(r"allerg|gluten|lactose|halal|vegan|vegeta|intoleran|حساسي|غلوتين|لاكتوز|حلال|نباتي")
_CONFLICT = re.compile(
    r"\bne (?:\w+ )?(?:convien|pouvez|devez|devriez|respect|correspond|sont pas|est pas)|\bn'est pas\b|interdit|eviter|evitez"
    r"|deconseill|incompatib|\bnot\b|n't\b|cannot|avoid|forbidden|(?<!\w)(?:لا|ليس|ليست|غير|ممنوع|تجنب|يجب تجنب)(?!\w)"
)


def invented_conflicts(answer: str, asked: list[dict], profile: HealthProfile) -> list[str]:
    """The sentences that forbid a food because of a diet or an allergy,
    when the table says that the food is allowed ("olives are not halal")."""
    wrong = []
    for s in sentences(answer):
        plain = normalize(s)
        if _DIET_REASON.search(plain) and _CONFLICT.search(plain):
            about = named_in(s) or asked
            if about and not any(broken_rules(f, profile) for f in [*about, *asked]):
                wrong.append(s)
    return wrong


def facts(food: dict, profile: HealthProfile) -> str:
    """One line for the model: the values, and what the app's rules say."""
    line = (
        f"{food['names']['en']} ({food['names']['fr']}), per 100 g: {food['kcal']} kcal, sugars {food['sugar']} g, "
        f"carbohydrates {food['carbs']} g, fibre {food['fiber']} g, fat {food['fat']} g, "
        f"protein {food['protein']} g, salt {food['salt']} g."
    )
    # What a whole bowl brings: harira has "only" 0.8 g of salt per 100 g, but
    # a 300 g bowl is half of the salt of the day.
    heavy = False
    portion = food.get("unit_g") or 0
    for key, name, limit in (("salt", "salt", 5), ("sugar", "sugars", 50)):
        grams = food[key] * portion / 100
        if portion >= 100 and grams >= limit * 0.3 and food[key] < (1.5 if key == "salt" else 22.5):
            heavy = True
            line += f" One bowl or piece ({portion} g) = {grams:.1f} g of {name} = {round(grams / limit * 100)}% of the daily limit."
            if key == "salt":
                line += " So it is SALTY: only sometimes, a small bowl, with little salt added."
    verdicts = [f"FORBIDDEN for this user ({b})" for b in broken_rules(food, profile)]
    # Same thresholds as the app (UK FSA: 22.5 g of sugar, 1.5 g of salt).
    if food["sugar"] >= 22.5:
        verdicts.append("very sugary" + (", NOT good with diabetes: a very small amount, not every day"
                                         if "diabetes" in profile.diseases else ""))
    elif food["id"] in _SWEET_DRINKS:
        verdicts.append("a sugary drink" + (", NOT good with diabetes: water is better"
                                            if "diabetes" in profile.diseases else ": water is better"))
    if food["salt"] >= 1.5:
        verdicts.append("very salty" + (", NOT good with high blood pressure: a very small amount, not every day"
                                        if "hypertension" in profile.diseases else ""))
    if food["id"] in _ANIMAL_FATS:
        verdicts.append("high in saturated fat: only a small amount, olive oil is better")
    if not broken_rules(food, profile):
        # Without this the model once said that olives "contain lard", or
        # that they are not halal.
        verdicts.append("allowed by this user's diets and allergies")
    return line + (f" The app says: {'; '.join(verdicts)}." if verdicts else "")
