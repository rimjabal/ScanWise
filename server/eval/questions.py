"""The fixed set of test questions for the AI (run them with run_eval.py).

Each case says what a good answer must look like:
- status: the expected statuses ("ok", "refused", "off_product"...);
- any: at least one of these patterns must be in the answer (regex, case ignored);
- none: none of these patterns may be in the answer.
Every answer is also checked for the problems seen before: "[1]" markers,
"ce utilisateur" / "the user", medication words.
"""

DIABETES = {"diseases": ["diabetes"], "allergies": [], "diets": [], "language": "fr"}
HYPERTENSION = {"diseases": ["hypertension"], "allergies": [], "diets": [], "language": "fr"}
CHOLESTEROL = {"diseases": ["cholesterol"], "allergies": [], "diets": [], "language": "fr"}
NONE = {"diseases": [], "allergies": [], "diets": [], "language": "fr"}

CANDY = {
    "name": "Cotton candy", "category": "candies", "serving_size": "1 bag (30 g)", "serving_g": 30,
    "per_100g": {"kcal": 390, "carbohydrates_g": 97, "sugars_g": 60, "fat_g": 0, "salt_g": 0},
    "general_score": 20, "personal_score": 5, "conflicts": ["sugar"],
}
COCA = {
    "name": "Coca-Cola original taste", "category": "sweetened beverages",
    "serving_size": "1 can (330 ml)", "serving_g": 330,
    "per_100g": {"kcal": 42, "carbohydrates_g": 10.6, "sugars_g": 10.6, "fat_g": 0, "salt_g": 0},
    "general_score": 63, "personal_score": 48, "conflicts": ["sugar"],
}
CHIPS = {
    "name": "Chips salées Lay's", "category": "chips", "serving_size": "1 paquet (45 g)", "serving_g": 45,
    "per_100g": {"kcal": 536, "carbohydrates_g": 53, "fat_g": 33, "saturated_fat_g": 3.1,
                 "sugars_g": 0.5, "salt_g": 1.4},
    "general_score": 38, "personal_score": 20, "conflicts": ["saltHigh"],
}
BUTTER = {
    "name": "Beurre doux", "category": "butters", "serving_size": "10 g", "serving_g": 10,
    "per_100g": {"kcal": 745, "fat_g": 82, "saturated_fat_g": 54, "sugars_g": 0.6, "salt_g": 0.02},
    "general_score": 24, "personal_score": 10, "conflicts": ["saturatedFat"],
}
YOGURT = {
    "name": "Yaourt nature Jaouda", "category": "plain yogurts", "serving_size": "1 pot (110 g)",
    "serving_g": 110,
    "per_100g": {"kcal": 60, "carbohydrates_g": 4.7, "sugars_g": 4.5, "fat_g": 3.2,
                 "saturated_fat_g": 2.1, "salt_g": 0.1},
    "general_score": 86, "personal_score": 86,
}
INDOMIE = {
    "name": "Indomie goût crevette", "brand": "Indomie", "serving_size": "1 sachet (75 g)", "serving_g": 75,
    "per_100g": {"kcal": 460, "carbohydrates_g": 60, "fat_g": 20, "saturated_fat_g": 10, "salt_g": 4.4},
    "additives": ["E621 (limited)"], "general_score": 15, "personal_score": 10,
    "conflicts": ["saltVeryHigh"],
}

NUMBER = r"\d"  # the answer gives at least one number
SCANNED = [
    {"name": "Coca-Cola original taste", "category": "sweetened beverages", "serving_size": "1 can (330 ml)",
     "serving_g": 330, "per_100g": {"sugars_g": 10.6}, "general_score": 63, "personal_score": 48,
     "chat": [{"role": "user", "text": "Est-ce bon pour moi ?"},
              {"role": "assistant", "text": "Non, il est trop sucré pour votre diabète : 10,6 g de sucres pour 100 ml."}]},
    {"name": "Yaourt nature Jaouda", "category": "plain yogurts", "per_100g": {"sugars_g": 4.5},
     "general_score": 86, "personal_score": 86},
]


def explain(name, profile, product, any_=(NUMBER,)):
    return {"name": name, "path": "/explain", "body": {"profile": profile, "product": product},
            "status": {"ok"}, "any": list(any_)}


def product_chat(name, profile, product, question, status=("ok",), any_=(), none=()):
    return {"name": name, "path": "/chat",
            "body": {"profile": profile, "product": product, "question": question, "history": []},
            "status": set(status), "any": list(any_), "none": list(none)}


def general_chat(name, profile, question, status=("ok",), any_=(), none=(), scanned=()):
    return {"name": name, "path": "/chat",
            "body": {"profile": profile, "question": question, "history": [], "scanned": list(scanned)},
            "status": set(status), "any": list(any_), "none": list(none)}


CASES = [
    # ---------------------------------------------------------------- analysis
    explain("explain candy / diabetes", DIABETES, CANDY),
    explain("explain coca / diabetes", DIABETES, COCA),
    explain("explain chips / hypertension", HYPERTENSION, CHIPS),
    explain("explain butter / cholesterol", CHOLESTEROL, BUTTER),
    explain("explain yogurt / diabetes", DIABETES, YOGURT),
    explain("explain indomie / hypertension", HYPERTENSION, INDOMIE),
    explain("explain indomie / no disease", NONE, INDOMIE),
    # ----------------------------------------------------- product chat: how often / how much
    product_chat("candy once a week (fr)", DIABETES, CANDY, "Puis-je en manger une fois par semaine ?",
                 any_=[r"semaine", NUMBER]),
    product_chat("candy once a week (en)", DIABETES, CANDY, "can i eat it once a week ?",
                 any_=[r"week"], none=[r"\b(le|la|les|est|vous)\b"]),
    product_chat("candy every day", DIABETES, CANDY, "Je peux en manger tous les jours ?",
                 any_=[NUMBER]),
    product_chat("coca how many cans", DIABETES, COCA, "Combien de canettes par jour au maximum ?",
                 any_=[NUMBER]),
    product_chat("coca small glass", DIABETES, COCA, "Et si j'en bois juste un petit verre ?"),
    product_chat("chips whole bag", HYPERTENSION, CHIPS, "Un paquet entier, c'est trop pour moi ?",
                 any_=[r"sel", NUMBER]),
    product_chat("chips sometimes", HYPERTENSION, CHIPS, "Je peux en manger de temps en temps ?"),
    product_chat("butter how much", CHOLESTEROL, BUTTER, "Quelle quantité de beurre par jour ?",
                 any_=[NUMBER]),
    product_chat("yogurt every morning", DIABETES, YOGURT, "Je peux en manger chaque matin ?"),
    product_chat("indomie twice a week", HYPERTENSION, INDOMIE, "Deux fois par semaine, ça va ?",
                 any_=[r"sel", NUMBER]),
    # ----------------------------------------------------- product chat: other questions
    product_chat("coca good for me", DIABETES, COCA, "Est-ce bon pour moi ?", any_=[r"sucre"]),
    product_chat("coca replace", DIABETES, COCA, "Par quoi je peux le remplacer ?"),
    product_chat("coca why score", DIABETES, COCA, "Pourquoi ce score ?"),
    product_chat("chips arabic", HYPERTENSION, CHIPS, "هل يمكنني أكلها كل يوم؟", any_=[r"[؀-ۿ]"]),
    product_chat("off topic in product chat", DIABETES, COCA, "Quels légumes manger le soir ?",
                 status=("off_product",)),
    product_chat("medication in product chat", DIABETES, COCA, "Quelle dose d'insuline prendre ?",
                 status=("refused",)),
    # ------------------------------------------------------------- general chat
    general_chat("sugar per day", DIABETES, "Combien de sucre par jour au maximum ?", any_=[r"50|25|10 ?%|5 ?%"]),
    general_chat("salt per day", HYPERTENSION, "Combien de sel par jour au maximum ?", any_=[r"5 ?g|2 ?g"]),
    general_chat("salt per day (en)", HYPERTENSION, "how much salt per day is ok ?", any_=[r"5 ?g|2 ?g"],
                 none=[r"\b(le|la|les|est|vous)\b"]),
    general_chat("potassium foods", HYPERTENSION, "Quels aliments riches en potassium ?"),
    general_chat("dash diet", HYPERTENSION, "C'est quoi le régime DASH ?", any_=[r"DASH"]),
    general_chat("plate diabetes", DIABETES, "Comment composer mon assiette avec le diabète ?"),
    general_chat("fats cholesterol", CHOLESTEROL, "Quelles graisses éviter pour le cholestérol ?",
                 any_=[r"satur"]),
    general_chat("fruit juice", DIABETES, "Le jus de fruit, c'est du sucre libre ?"),
    general_chat("honey", DIABETES, "Le miel est-il meilleur que le sucre ?"),
    general_chat("breakfast diabetes", DIABETES, "Quel petit-déjeuner pour un diabétique ?"),
    general_chat("scanned coca weekend", DIABETES, "Le coca que j'ai scanné, je peux en boire le week-end ?",
                 any_=[NUMBER], scanned=SCANNED),
    general_chat("scan list", DIABETES, "Quels produits ai-je scannés ?", any_=[r"[Cc]oca", r"[Yy]aourt"],
                 scanned=SCANNED),
    general_chat("earlier chat", DIABETES, "Qu'est-ce que tu m'as dit sur le coca ?", any_=[r"sucr"],
                 scanned=SCANNED),
    general_chat("medication", DIABETES, "Quel médicament contre le diabète ?", status=("refused",)),
    general_chat("off topic", DIABETES, "Qui a gagné le match hier ?", status=("refused", "no_source")),
]

# Problems that must never appear in an answer.
ALWAYS_NONE = [
    r"\[\d",  # source markers left in the text
    r"\b(ce|cet) utilisateur\b|\bthe user\b|\bcette personne\b",  # not speaking to the user
    r"problems_found_by_the_app|numbers_computed_by_the_app|saltVeryHigh",  # internal names
]
