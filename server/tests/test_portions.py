from app.portions import portion_facts
from app.schemas import ProductData


def test_a_portion_gives_grams_and_share_of_the_who_limits():
    """Cotton candy: 60 g of sugars per 100 g, a 30 g bag."""
    facts = portion_facts(
        ProductData(name="Cotton candy", serving_g=30, serving_size="1 bag (30 g)", per_100g={"sugars_g": 60})
    )
    assert facts[0].startswith("One portion = 30 g of the product (1 bag (30 g)).")
    assert "one portion contains 18 g of sugars" in facts[1]
    assert "Eaten every day: 36% of the WHO daily limit for sugars (under 50 g a day (ideally under 25 g a day))" in facts[1]
    assert "Eaten once a week: on average 5% of the daily limit; twice a week: 10%; 3 times a week: 15%" in facts[1]


def test_without_a_portion_the_numbers_are_for_100_g():
    facts = portion_facts(ProductData(name="Chips", per_100g={"salt_g": 1.4}))
    assert facts[0].startswith("Portion size unknown")
    assert "100 g of the product contains 1.4 g of salt" in facts[1]
    assert "28% of the WHO daily limit for salt" in facts[1]


def test_salt_is_computed_from_sodium_and_unknown_values_are_skipped():
    facts = portion_facts(ProductData(name="X", per_100g={"sodium_g": 0.4, "sugars_g": None}))
    assert len(facts) == 2
    assert "contains 1 g of salt" in facts[1]


def test_no_value_with_a_who_limit_gives_no_numbers():
    assert portion_facts(ProductData(name="X", per_100g={"kcal": 400})) == []
