"""The menu: right foods for the user, right calories."""

import random
from itertools import product

import pytest

from app import guardrails, menu
from app.schemas import HealthProfile, Targets

DIETS = ["gluten_free", "lactose_intolerant", "vegetarian", "vegan", "halal"]


@pytest.mark.parametrize("diet, disease", product([None, *DIETS], ["diabetes", "hypertension", "cholesterol"]))
@pytest.mark.parametrize("kcal", [1500, 2329, 3000])
def test_menu_respects_the_diet_and_the_calories(diet, disease, kcal):
    profile = HealthProfile(diseases=[disease], diets=[diet] if diet else [])
    targets = Targets(kcal=kcal, protein=kcal * 0.2 / 4, carbs=kcal * 0.55 / 4, fat=kcal * 0.25 / 9)
    allowed = {i for ids in menu.choices(profile).values() for i in ids}
    for seed in range(5):
        day = menu.pick({}, profile, random.Random(seed))
        menu.fit(day, targets)
        assert {p.food["id"] for portions in day.values() for p in portions} <= allowed
        total = sum(m.kcal for m in menu.to_meals(day, "fr"))
        assert abs(total - kcal) / kcal < 0.08
        assert all(day[m] for m in menu.MEALS)
        # The final check of the pipeline never refuses a menu by mistake.
        for language in ("fr", "en", "ar"):
            words = " , ".join(f for m in menu.to_meals(day, language) for f in m.foods)
            assert not guardrails.forbidden_in(words, [], profile.diets), words


def test_gluten_free_and_allergies_remove_foods():
    ids = {i for x in menu.choices(HealthProfile(diets=["gluten_free"], allergies=["eggs", "kiwi"])).values() for i in x}
    assert not ids & {"khobz", "batbout", "wholewheat_bread", "pasta", "couscous_plain", "bulgur", "oats", "egg", "kiwi"}


def test_the_llm_can_not_impose_a_forbidden_food():
    profile = HealthProfile(diets=["gluten_free"])
    day = menu.pick({"breakfast": ["khobz", "egg", "apple"]}, profile, random.Random(1))
    ids = [p.food["id"] for p in day["breakfast"]]
    assert "khobz" not in ids
    assert "egg" in ids and "apple" in ids
