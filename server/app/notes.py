"""Short facts for the questions people ask most, each one taken from a
document of the knowledge base (named in brackets).

The search alone was not enough for a small model: for "miel ou sucre ?" it
found the right document but still answered that honey is better. The note
puts the answer in plain words, and its query finds the source to cite.
"""

from .guardrails import contains_any, food_words

# trigger words of the question (all groups must match) -> note, search query
_NOTES = [
    ([["combien", "how much", "how many", "jour", "day", "chhal", "شحال", "كم"],
      ["fruit", "fruits", "legume", "legumes", "vegetable", "vegetables", "فواكه", "الفواكه", "خضر", "الخضر"]],
     "Adults: at least 400 g of fruit AND vegetables together per day, that is 5 portions of 80 g (one portion = about "
     "one medium fruit), for example 2 fruits and 3 portions of vegetables. Smaller amounts in the documents are for "
     "children. [WHO Healthy diet]",
     "adults at least 400 g five portions of fruit and vegetables per day"),
    ([["miel", "honey", "عسل", "العسل", "sirop", "syrup", "3sel"]],
     "Honey and syrups count as FREE SUGARS, exactly like table sugar: honey is not better than sugar, both must be "
     "limited in the same way. [WHO Healthy diet; WHO Sugars guideline]",
     "free sugars include sugars naturally present in honey, syrups and fruit juices"),
    ([["jus", "juice", "عصير", "العصير", "3asir"]],
     "The sugars of fruit juice, even 100% fruit juice, count as FREE SUGARS; a whole fruit does not. Even diluted, "
     "juice is to be avoided with diabetes: water, or tea and coffee WITHOUT sugar, are the good drinks. [WHO Healthy diet; WHO Sugars guideline]",
     "free sugars include sugars naturally present in honey, syrups and fruit juices"),
    ([["the", "tea", "cafe", "coffee", "atay", "9ahwa", "الشاي", "شاي", "قهوة", "أتاي"]],
     "Tea and coffee WITHOUT sugar are fine. Sugar added to tea counts as free sugars: put as little as possible. "
     "[WHO Healthy diet; Dietary Guidelines]",
     "unsweetened tea coffee water beverages without added sugars"),
    ([["zero", "light", "edulcorant", "edulcorants", "sweetener", "sweeteners", "diet", "aspartame"]],
     "Drinks called zero, light or diet contain NO SUGAR (0 g) but sweeteners. For blood sugar they are BETTER than "
     "a sugary drink or a fruit juice, but the best choice is still WATER. WHO: reduce free sugars WITHOUT using non-sugar "
     "sweeteners; so prefer water. [WHO Healthy diet]",
     "reducing free sugars should be accomplished without the use of non-sugar sweeteners"),
    ([["remplacer", "remplace", "replace", "instead", "substitute", "sans", "moins", "reduire", "reduce", "بدل"],
      ["sel", "salt", "sodium", "ملح", "الملح"]],
     "To replace salt: flavour food with herbs, spices, lemon, lime, vinegar, garlic or onion. Do NOT propose "
     "potassium salt substitutes: they can be dangerous with kidney problems or some treatments, only a doctor can "
     "advise them. [DASH guide]",
     "flavor foods with herbs, spices, lemon, lime, vinegar, or salt-free seasoning blends"),
    ([["citron", "lemon", "limon", "ail", "garlic", "vinaigre", "vinegar", "cannelle", "cinnamon", "gingembre",
       "ginger", "الليمون", "ليمون", "الثوم", "القرفة", "nigelle", "fenugrec"]],
     "No single food or spice treats blood pressure, diabetes or cholesterol. Lemon, vinegar, garlic, herbs and "
     "spices are useful to flavour food WITHOUT SALT. [DASH guide]",
     "flavor foods with herbs, spices, lemon, lime, vinegar, or salt-free seasoning blends"),
    ([["oeuf", "oeufs", "egg", "eggs", "بيض", "البيض", "bid", "lbid"]],
     "Eggs: no more than 4 egg YOLKS (in French: jaunes d'œufs) per week in total (they are high in cholesterol); egg whites are not limited. "
     "[DASH guide]",
     "eggs are high in cholesterol, limit egg yolk intake to no more than four per week"),
    ([["beurre", "butter", "smen", "huile", "huiles", "oil", "oils", "زيت", "زبدة", "zit"]],
     "Vegetable oils such as olive or sunflower oil (unsaturated fat) are preferable to butter, smen/ghee, palm and "
     "coconut oil (saturated fat). [WHO Healthy diet]",
     "unsaturated fat olive oil is preferable to saturated fat butter ghee"),
    ([["maigrir", "poids", "mincir", "weight", "slim", "وزن", "الوزن", "nd3af", "ndi3af"]],
     "To lose weight: eat fewer calories than you use: smaller portions, more vegetables, legumes, fruit and whole "
     "grains, water instead of sweet drinks, less fried and sweet food, and move every day. Also ask a doctor. "
     "[Healthy Living with Diabetes; Dietary Guidelines]",
     "lose weight fewer calories smaller portions healthy foods physical activity"),
    ([["potassium", "بوتاسيوم", "البوتاسيوم"]],
     "Foods rich in potassium: potatoes, sweet potatoes, spinach, broccoli, carrots, tomatoes, bananas, oranges, "
     "apricots, dates, melon, lentils, beans, yogurt, fish. [DASH guide]",
     "many fruits and vegetables, some milk products, and fish are rich sources of potassium"),
    ([["diabete", "diabetes", "diabetique", "sokkar", "السكري", "maladie"], ["fruit", "fruits", "فواكه", "الفواكه"]],
     "Whole fresh fruit is recommended with diabetes too, in reasonable portions; its sugars are not free sugars. "
     "AVOID fruit juice and dried fruit (in French: évitez), which are concentrated in sugar. [WHO Healthy diet; Healthy Living with "
     "Diabetes]",
     "fruits diabetes healthy foods plate method"),
    ([["riz", "rice", "pain", "bread", "pates", "pasta", "couscous", "khobz", "الأرز", "الخبز", "rouz", "ma9arona"]],
     "Starchy foods: prefer whole grains (brown rice, wholemeal bread), and with diabetes let them fill only a "
     "QUARTER of the plate, half being vegetables. They can be eaten every day like that. [Healthy Living with "
     "Diabetes; WHO Carbohydrate guideline]",
     "plate method fill one quarter with carb foods whole grains half with vegetables"),
]


def notes_for(question: str) -> tuple[list[str], list[str]]:
    """(notes, search queries) for this question, 3 at most."""
    normalized = food_words(question)
    found = [(note, query) for groups, note, query in _NOTES if all(contains_any(normalized, g) for g in groups)][:3]
    return [note for note, _ in found], [query for _, query in found]
