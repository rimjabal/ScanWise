"""What can replace a product: something of the SAME USE (a drink for a
soda, a spread for a spread). Left alone, the model proposed lentils or
fish instead of a soda. The code gives the list, already filtered with the
allergies, diets and diseases of the user; the model chooses and explains."""

import re

from . import foods, menu
from .guardrails import normalize
from .schemas import HealthProfile, ProductData

# Why each one is better. Written here: asked for a reason, the model once
# answered that tea "has more fibre" than a soda.
_WHY = {
    "no_sugar": ("aucun sucre", "no sugar", "بدون أي سكر"),
    "plain": ("sans sucre ajouté, avec des protéines", "no added sugar, and some protein", "بدون سكر مضاف، ويحتوي على البروتين"),
    "fibre": ("des fibres et pas de sucre ajouté", "fibre and no added sugar", "ألياف وبدون سكر مضاف"),
    "nuts": ("de bonnes graisses et des fibres, sans sucre ajouté ni sel", "good fats and fibre, no added sugar or salt",
             "دهون جيدة وألياف، بدون سكر مضاف ولا ملح"),
    "plain_salt": ("des fibres, sans sel ajouté", "fibre, no added salt", "ألياف وبدون ملح مضاف"),
    "fibre_salt": ("des fibres et très peu de sel", "fibre and very little salt", "ألياف وقليل جدا من الملح"),
    "avocado": ("de bonnes graisses et presque pas de sucre", "good fats and almost no sugar", "دهون جيدة ويكاد يخلو من السكر"),
    "whole": ("une céréale complète, riche en fibres, sans sel ajouté", "a whole grain with fibre, no added salt",
              "حبوب كاملة غنية بالألياف، بدون ملح مضاف"),
    "salt": ("beaucoup moins de sel, et des légumes", "much less salt, and vegetables", "ملح أقل بكثير مع الخضر"),
    "lentils": ("des fibres et des protéines, et vous dosez le sel", "fibre and protein, and you control the salt",
                "ألياف وبروتين، وأنت تتحكم في الملح"),
    "lean": ("des protéines, avec beaucoup moins de sel", "protein, with much less salt", "بروتين مع ملح أقل بكثير"),
}

# (French, English, Arabic, ids of the food table used for the filter, why)
_WATER = ("eau avec des rondelles de citron", "water with slices of lemon", "ماء مع شرائح الليمون", [], "no_sugar")
_SPARKLING = ("eau gazeuse nature", "plain sparkling water", "ماء غازي بدون سكر", [], "no_sugar")
_TEA = ("thé à la menthe sans sucre", "mint tea without sugar", "شاي بالنعناع بدون سكر", [], "no_sugar")
_LBEN = ("lben nature", "plain lben (buttermilk)", "لبن طبيعي", ["lben"], "plain")
_FRUIT = ("un fruit frais entier", "a whole fresh fruit", "فاكهة طازجة كاملة", ["apple"], "fibre")
_YOGURT = ("yaourt nature avec des fruits frais", "plain yogurt with fresh fruit", "ياغورت طبيعي مع فواكه طازجة", ["yogurt"], "plain")
_NUTS = ("une petite poignée d'amandes ou de noix non salées", "a small handful of unsalted almonds or walnuts",
         "حفنة صغيرة من اللوز أو الجوز غير المملح", ["almonds", "walnuts"], "nuts")
_POPCORN = ("pop-corn maison sans sel ni sucre", "homemade popcorn without salt or sugar", "فشار منزلي بدون ملح ولا سكر", [], "plain_salt")
_CARROTS = ("bâtonnets de carotte et de concombre", "carrot and cucumber sticks", "أصابع الجزر والخيار", ["carrot"], "fibre_salt")
_PEANUT = ("beurre de cacahuète 100 % cacahuètes, sans sucre", "100% peanut butter, no sugar",
           "زبدة الفول السوداني 100% بدون سكر", ["peanut_butter"], "plain")
_AVOCADO = ("avocat écrasé", "mashed avocado", "أفوكادو مهروس", ["avocado"], "avocado")
_OATS = ("flocons d'avoine nature avec un fruit", "plain oats with a fruit", "شوفان طبيعي مع فاكهة", ["oats"], "fibre")
_RICE = ("riz complet avec des légumes", "brown rice with vegetables", "أرز كامل مع الخضر", ["brown_rice"], "whole")
_SOUP = ("soupe de légumes maison peu salée", "homemade vegetable soup with little salt", "شوربة خضر منزلية قليلة الملح", ["carrot"], "salt")
_LENTILS = ("lentilles cuisinées maison", "home-cooked lentils", "عدس مطبوخ في المنزل", ["lentils"], "lentils")
_CHICKEN = ("blanc de poulet grillé", "grilled chicken breast", "صدر دجاج مشوي", ["chicken_breast"], "lean")
_EGG = ("œuf dur", "boiled egg", "بيض مسلوق", ["egg"], "lean")
_FISH = ("poisson frais grillé", "grilled fresh fish", "سمك طازج مشوي", ["white_fish"], "lean")
_SKYR = ("yaourt grec nature", "plain Greek yogurt", "ياغورت يوناني طبيعي", ["greek_yogurt"], "plain")

# The first line that matches decides: drinks before chocolate, so that a
# chocolate milk is replaced by a drink.
_KINDS = [
    (r"soda|cola|soft drink|beverage|drink|juice|nectar|jus\b|boisson|limonade|sirop|syrup|مشروب|عصير", [_WATER, _TEA, _SPARKLING, _LBEN, _FRUIT]),
    (r"spread|tartiner|jam|confiture|honey|miel", [_PEANUT, _AVOCADO, _YOGURT, _FRUIT]),
    (r"noodle|nouille|pasta|pates|instant soup|soupe", [_RICE, _SOUP, _LENTILS]),
    (r"cereal|muesli|granola|cornflakes", [_OATS, _YOGURT, _FRUIT, _NUTS]),
    (r"chip|crisp|cracker|salty snack|sales\b|aperitif", [_NUTS, _POPCORN, _CARROTS]),
    (r"yogurt|yaourt|dessert|ice cream|glace|custard|flan", [_YOGURT, _SKYR, _FRUIT]),
    (r"sausage|saucisse|deli|charcuterie|ham\b|jambon|mortadel|cachir|processed meat", [_CHICKEN, _EGG, _FISH]),
    (r"biscuit|cookie|cake|gateau|chocolat|cand(?:y|ies)|bonbon|confection|sweet|gaufre|wafer|bar\b", [_FRUIT, _YOGURT, _NUTS]),
]


def swaps(product: ProductData, profile: HealthProfile) -> list[tuple]:
    """The possible replacements for this user ([] = unknown kind)."""
    text = normalize(f"{product.category} {product.name}")
    table = foods.foods()
    for pattern, items in _KINDS:
        if re.search(rf"\b(?:{pattern})", text):
            return [i for i in items if all(menu.may_eat(table[f], profile) for f in i[3])]
    return []


def name(item: tuple, language: str) -> str:
    return item[{"en": 1, "ar": 2}.get(language, 0)]


def why(item: tuple, language: str) -> str:
    return _WHY[item[4]][{"en": 1, "ar": 2}.get(language, 0)]
