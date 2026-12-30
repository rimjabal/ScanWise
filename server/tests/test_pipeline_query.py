from app.pipeline import _product_query
from app.schemas import HealthProfile, ProductData


def test_query_uses_the_nutrients_of_the_product():
    """An unknown name and no disease must still find the salt guideline."""
    product = ProductData(name="Indomie goût crevette", per_100g={"salt_g": 4.4, "fiber_g": None})
    query = _product_query(product, HealthProfile())
    assert "sodium" in query
    assert "fibres" not in query


def test_copied_headings_are_removed():
    from app.pipeline import _text

    assert _text("SUGARS: 100 g contiennent 56 g de sucre [1].") == "100 g contiennent 56 g de sucre."
    assert _text("SATURATED FAT: 10 g.") == "10 g."
    assert _text("Sugars: keep an eye on them.") == "Sugars: keep an eye on them."
