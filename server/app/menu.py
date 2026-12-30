"""The menu of the day: the LLM CHOOSES the foods, the code does the rest.

A small model can't add calories (it once gave 1200 kcal for a 2329 kcal
goal) and sometimes proposed bread to a gluten-free user. So:
  1. the code lists the foods this user may eat (allergies, diets, diseases);
  2. the LLM picks foods from that list only, for each slot of each meal;
  3. the code sets the grams to get close to the daily targets, and
     computes the calories and macros from the food table.
The food table is the app's own (assets/data/foods.json, per 100 g).
"""

import random
import re
from dataclasses import dataclass

from .foods import broken_rules, foods
from .guardrails import contains_any, normalize
from .schemas import HealthProfile, Meal, Targets

# slot -> (food ids, minimum g, maximum g, step g)
_SLOTS = {
    "morning_starch": (["oats", "wholewheat_bread", "batbout", "khobz", "sweet_potato", "potato", "quinoa",
                        "brown_rice"], 40, 260, 10),
    "morning_protein": (["egg", "yogurt", "greek_yogurt", "lben", "jben", "fava", "chickpeas", "tuna_water"],
                        50, 250, 10),
    "starch": (["brown_rice", "rice", "quinoa", "bulgur", "couscous_plain", "pasta", "potato", "sweet_potato",
                "wholewheat_bread"], 60, 300, 10),
    "protein": (["chicken_breast", "turkey", "white_fish", "salmon", "sardines_fresh", "beef_steak", "egg",
                 "lentils", "chickpeas", "white_beans", "fava"], 80, 260, 10),
    "vegetable": (["tomato", "cucumber", "carrot", "zucchini", "eggplant", "bell_pepper", "spinach", "lettuce",
                   "broccoli", "cabbage", "cauliflower", "green_beans"], 80, 180, 10),
    "fruit": (["apple", "orange", "clementine", "pear", "peach", "apricot", "kiwi", "strawberries", "banana",
               "prickly_pear"], 70, 200, 10),
    "dessert": (["yogurt", "greek_yogurt", "orange", "clementine", "strawberries", "apple", "pear", "kiwi", "peach"],
                70, 200, 10),
    "snack": (["yogurt", "greek_yogurt", "lben", "almonds", "walnuts", "pistachios", "chickpeas", "carrot"],
              20, 200, 5),
    "oil": (["olive_oil", "argan_oil"], 5, 25, 5),
}
_DENSE = {"almonds": 45, "walnuts": 45, "pistachios": 45, "oats": 110, "khobz": 160, "batbout": 160,
          "wholewheat_bread": 160, "egg": 150, "jben": 80, "lettuce": 80, "spinach": 150}  # smaller maximum, in g

# The slots of each meal, and its share of the day's calories.
MEALS = {
    "breakfast": (["morning_starch", "morning_protein", "fruit", "oil"], 0.25),
    "lunch": (["protein", "starch", "vegetable", "vegetable", "oil", "dessert"], 0.35),
    "snack": (["fruit", "snack"], 0.10),
    "dinner": (["protein", "starch", "vegetable", "vegetable", "oil", "dessert"], 0.30),
}


@dataclass
class Portion:
    food: dict
    grams: int
    low: int
    high: int
    step: int

    def amount(self, key: str) -> float:
        return self.food[key] * self.grams / 100


def may_eat(food: dict, profile: HealthProfile) -> bool:
    """The user's allergies, diets and diseases, on the exact table values."""
    if broken_rules(food, profile):
        return False
    # Same idea as the app's rules: little sugar, salt or saturated fat.
    if "diabetes" in profile.diseases and food["id"] in {"banana", "rice"}:
        return False
    if "hypertension" in profile.diseases and food["salt"] > 0.6:
        return False
    if "cholesterol" in profile.diseases and food["id"] in {"beef_steak", "jben"}:
        return False
    return True


def choices(profile: HealthProfile) -> dict[str, list[str]]:
    """The foods this user may eat, for each slot."""
    table = foods()
    return {slot: [i for i in ids if may_eat(table[i], profile)] for slot, (ids, *_) in _SLOTS.items()}


# What people really eat at each moment: no roasted carrots for breakfast.
_IDEAS = {
    "breakfast": ({"starchy food": ["batbout", "khobz", "wholewheat_bread", "oats"],
                   "protein": ["egg", "yogurt", "lben", "jben", "bissara"],
                   "fruit": ["orange", "apple", "kiwi", "strawberries", "banana"],
                   "other": ["olive_oil", "almonds", "walnuts", "avocado"]}),
    "snack": ({"fruit": ["apple", "orange", "clementine", "pear", "peach", "strawberries", "kiwi"],
               "other": ["yogurt", "greek_yogurt", "lben", "almonds", "walnuts", "pistachios"]}),
    "meal": ({"protein": ["chicken_breast", "turkey", "white_fish", "sardines_fresh", "salmon", "egg", "lentils",
                          "chickpeas", "white_beans"],
              "vegetables": ["moroccan_salad", "zucchini", "eggplant", "carrot", "green_beans", "spinach", "broccoli",
                             "tajine_veg", "zaalouk"],
              "starchy food": ["brown_rice", "quinoa", "potato", "sweet_potato", "bulgur", "couscous_plain",
                               "wholewheat_bread"],
              "dessert": ["orange", "apple", "strawberries", "yogurt"]}),
}
_BREAKFAST = ["petit dejeuner", "petit-dejeuner", "breakfast", "matin", "morning", "فطور", "الفطور"]
_SNACK = ["gouter", "gouters", "snack", "collation", "grignoter", "dessert"]


def meal_ideas(profile: HealthProfile, question: str) -> str:
    """The foods to propose when the user asks what to eat: real names, in
    their language, already without what they can't eat."""
    normalized = normalize(question)
    kind = "breakfast" if contains_any(normalized, _BREAKFAST) else "snack" if contains_any(normalized, _SNACK) else "meal"
    table, language = foods(), profile.language
    lines = []
    for label, ids in _IDEAS[kind].items():
        names = [table[i]["names"].get(language) or table[i]["names"]["fr"] for i in ids if may_eat(table[i], profile)]
        if names:
            lines.append(f"- {label}: " + ", ".join(re.sub(r" \(.*?\)", "", n) for n in names))
    return f"Kind of meal: {kind}. Combine one food of each line:\n" + "\n".join(lines)


def _portion(slot: str, food_id: str) -> Portion:
    food = foods()[food_id]
    _, low, high, step = _SLOTS[slot]
    high = min(high, _DENSE.get(food_id, high))
    if food_id == "egg":  # whole eggs only
        low, step = 50, 50
    if food.get("unit_g") and slot in ("fruit", "dessert"):
        high = min(high, max(low, 2 * food["unit_g"]))  # two pieces at most
    low = min(low, high)
    middle = low + (high - low) // 2 // step * step
    return Portion(food, middle, low, high, step)


def pick(chosen: dict, profile: HealthProfile, rng: random.Random) -> dict[str, list[Portion]]:
    """The LLM's choices, checked one by one. A missing, unknown, forbidden
    or repeated food is replaced by an allowed one: the menu never fails."""
    allowed = choices(profile)
    day: dict[str, list[Portion]] = {}
    seen: set[str] = set()  # variety: a food once a day, except oil
    for meal, (slots, _) in MEALS.items():
        wanted = chosen.get(meal)
        wanted = [str(x) for x in wanted] if isinstance(wanted, list) else []
        portions = []
        for slot in slots:
            options = [i for i in allowed[slot] if slot == "oil" or i not in seen]
            if not options:
                continue
            food_id = next((i for i in wanted if i in options), None) or rng.choice(options)
            seen.add(food_id)
            portions.append(_portion(slot, food_id))
        day[meal] = portions
    return day


def _cost(day: dict[str, list[Portion]], targets: Targets) -> float:
    """How far the day is from the targets (0 = perfect)."""
    every = [p for portions in day.values() for p in portions]
    cost = 0.0
    for key, weight in (("kcal", 6.0), ("protein", 2.0), ("carbs", 1.0), ("fat", 1.0)):
        goal = max(getattr(targets, key), 1)
        cost += weight * ((sum(p.amount(key) for p in every) - goal) / goal) ** 2
    for meal, (_, share) in MEALS.items():
        goal = targets.kcal * share
        cost += 0.3 * ((sum(p.amount("kcal") for p in day[meal]) - goal) / goal) ** 2
    return cost


def fit(day: dict[str, list[Portion]], targets: Targets) -> None:
    """Changes one portion at a time, as long as the day gets closer."""
    every = [p for portions in day.values() for p in portions]
    if targets.kcal > 2500:  # athletes: larger plates
        for p in every:
            if p.food["id"] != "egg":
                p.high = int(p.high * targets.kcal / 2500 // p.step * p.step)
    best = _cost(day, targets)
    for _ in range(400):
        move = None
        for p in every:
            for grams in (p.grams - p.step, p.grams + p.step, p.grams - 4 * p.step, p.grams + 4 * p.step):
                if not p.low <= grams <= p.high:
                    continue
                before, p.grams = p.grams, grams
                cost = _cost(day, targets)
                p.grams = before
                if cost < best - 1e-9:
                    best, move = cost, (p, grams)
        if move is None:
            return
        move[0].grams = move[1]


def _label(p: Portion, language: str) -> str:
    """ "Pomme : 150 g" ("Œuf : 2 (100 g)" for eggs)."""
    name = p.food["names"].get(language) or p.food["names"]["fr"]
    if p.food["id"] == "egg":
        return f"{name} : {p.grams // 50} ({p.grams} g)"
    return f"{name} : {p.grams} g"


def to_meals(day: dict[str, list[Portion]], language: str) -> list[Meal]:
    return [
        Meal(
            meal=meal,
            foods=[_label(p, language) for p in portions],
            **{key: round(sum(p.amount(key) for p in portions)) for key in ("kcal", "protein", "carbs", "fat")},
        )
        for meal, portions in day.items()
        if portions
    ]


def build(chosen: dict, profile: HealthProfile, targets: Targets, rng: random.Random | None = None) -> list[Meal]:
    day = pick(chosen, profile, rng or random.Random())
    fit(day, targets)
    return to_meals(day, profile.language)
