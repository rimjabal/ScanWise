"""Concrete numbers for one product: grams per portion and the share of the
WHO daily limits. The LLM is bad at arithmetic, so the code does it and the
model only reads the results ("one 30 g bag = 18 g of sugars = 36% of the
WHO daily limit for free sugars").

The limits are copied from the WHO documents of the knowledge base, for an
adult eating about 2000 kcal a day:
- free sugars: under 10% of energy, about 50 g a day; ideally under 5%,
  about 25 g (Sugars intake guideline 2015, Healthy diet fact sheet);
- salt: under 5 g a day, i.e. 2 g of sodium (Sodium intake guideline 2012);
- saturated fat: under 10% of energy (Saturated and trans fatty acids
  guideline 2023), i.e. about 22 g for 2000 kcal (2000 x 10% / 9 kcal per g).
"""

from .schemas import ProductData, ScannedProduct

REFERENCE_KCAL = 2000

# value key -> (label, daily limit in g, ideal limit in g or None, note)
LIMITS = {
    "sugars_g": (
        "sugars",
        50.0,
        25.0,
        "The label counts all sugars: it does not say whether they are added (free) sugars, so "
        "just say \"sugars\".",
    ),
    "salt_g": ("salt", 5.0, None, ""),
    "saturated_fat_g": ("saturated fat", 22.0, None, ""),
}


# Always given to the general chat: the daily amounts of the WHO healthy diet
# fact sheet and guidelines (same documents as the knowledge base).
DAILY_AMOUNTS = """Official daily amounts for an adult (WHO), for the WHOLE day, all foods together:
- salt: less than 5 g a day = about 1 teaspoon ("1 cuillère à café"); that is less than 2 g of sodium
- free sugars: less than 10% of energy = about 50 g a day; ideally less than 5% = about 25 g a day
- fibre: at least 25 g a day
- fruit AND vegetables TOGETHER: at least 400 g a day = 5 portions of 80 g (never say 400 g of fruit alone)
- saturated fat: less than 10% of energy = about 22 g a day
- potassium: at least 3510 mg a day, from fruit, vegetables and legumes (people with kidney problems must ask their doctor)"""


def portion_facts(product: ProductData | ScannedProduct) -> list[str]:
    """One line per nutrient that has a WHO daily limit, with its numbers.
    Empty when the product has none of these values."""
    values = _values(product)
    grams = product.serving_g
    lines = []
    if grams:
        written = f" ({product.serving_size})" if product.serving_size else ""
        lines.append(
            f"One portion = {_fmt(grams)} g of the product{written}. Use only this portion: "
            "never invent another one (glass, spoon, bowl)."
        )
    else:
        lines.append("Portion size unknown: the numbers below are for 100 g of the product.")
    portion = "one portion" if grams else "100 g of the product"

    for key, (label, limit, ideal, note) in LIMITS.items():
        per_100g = values.get(key)
        if per_100g is None:
            continue
        amount = per_100g * grams / 100 if grams else per_100g
        ideal_text = f" (ideally under {_fmt(ideal)} g a day)" if ideal else ""
        lines.append(
            f"{label.upper()}: {portion} contains {_fmt(amount)} g of {label}. "
            f"Eaten every day: {_pct(amount, limit)} of the WHO daily limit for {label} "
            f"(under {_fmt(limit)} g a day{ideal_text}). "
            # Weekly habits as a daily average: every percentage is then a
            # share of the same daily limit, which the model can't mislabel.
            f"Eaten once a week: on average {_pct(amount / 7, limit)} of the daily limit; "
            f"twice a week: {_pct(amount * 2 / 7, limit)}; "
            f"3 times a week: {_pct(amount * 3 / 7, limit)}. {note}".strip()
        )
    return lines if len(lines) > 1 else []


def _values(product: ProductData | ScannedProduct) -> dict[str, float]:
    values = {k: v for k, v in product.per_100g.items() if v is not None}
    # Salt can be computed from sodium (salt = sodium x 2.5).
    if "salt_g" not in values and "sodium_g" in values:
        values["salt_g"] = values["sodium_g"] * 2.5
    return values


def _pct(amount: float, limit: float) -> str:
    return f"{round(amount / limit * 100)}%"


def _fmt(value: float) -> str:
    """12.0 -> "12", 1.25 -> "1.3", 0.04 -> "0.04"."""
    if value >= 10:
        return str(round(value))
    if value >= 1:
        return f"{value:.1f}".rstrip("0").rstrip(".")
    return f"{value:.2f}".rstrip("0").rstrip(".") or "0"
