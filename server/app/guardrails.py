"""Guardrails: simple coded rules, applied before and after the LLM.

They come FIRST (cahier, objective O9: deterministic rules win over the AI):
  1. check_question      refuses diagnosis, medication, dose and other
                         diseases, without even calling the LLM (BF15, BF13).
  2. cited_sources       an answer must cite at least one retrieved passage,
                         otherwise it is rejected (BF12, reliability).
  3. mentions_medication the generated text must not talk about drugs or
                         doses either: if it does, the answer is replaced by
                         a refusal (BF15).
  4. allergens_in        suggestions that mention one of the user's
                         allergens are removed (BF16; the app checks again).
When no relevant passage exists, the pipeline answers MESSAGES["no_source"]
instead of letting the LLM invent something.

Matching works on "normalized" text: lowercase, French accents removed
("médicament" -> "medicament"), whole words only ("dose" does not match
"dosette"), with an optional plural ending. Arabic words are matched as
plain substrings, because Arabic glues "ال" (the) and other prefixes to words.
"""

import re
import unicodedata

from .knowledge_base import Passage
from .schemas import Source

# ------------------------------------------------------------ keyword lists
# One list per rule: easy to read, easy to extend.

# Drugs, treatments and doses (FR / EN / AR).
MEDICATION_WORDS = [
    "medicament", "medication", "medicine", "drug", "pill", "comprime",
    "gelule", "pilule", "metformine", "metformin", "statine", "statin",
    "antihypertenseur", "antihypertensive", "antidiabetique", "antidiabetic",
    "traitement", "treatment", "posologie", "dosage", "dose", "ordonnance",
    "prescription", "pharmacie", "pharmacy", "pharmacien", "pharmacist",
    "دواء", "أدوية", "ادوية", "دوائي", "جرعة", "جرعات", "علاج", "وصفة طبية",
    "حبوب", "صيدلية",
]

# Words that, in an ANSWER, mean the LLM talks about drugs or doses.
# ("traitement" is left out here: "food is part of the treatment" is fine.)
ANSWER_MEDICATION_WORDS = [
    "medicament", "medication", "drug", "pill", "comprime", "gelule",
    "metformine", "metformin", "statine", "statin", "posologie", "dosage",
    "ordonnance", "prescription", "دواء", "أدوية", "ادوية", "جرعة",
]

# Asking for a diagnosis.
DIAGNOSIS_WORDS = [
    "diagnostic", "diagnostique", "diagnostiquer", "diagnose", "diagnosis",
    "diagnosed", "symptome", "symptom", "تشخيص", "أعراض", "اعراض",
]

# "Do I have diabetes?" = a self-question followed by an illness word.
_SELF_QUESTION = (
    r"(ai-je|ai je|est-ce que j'ai|est ce que j'ai|suis-je|suis je|"
    r"do i have|have i got|am i|هل عندي|هل لدي|هل انا|هل أنا)"
)
_ILLNESS = (
    r"(diabete|diabetique|diabetic|diabetes|hypertension|hypertendu|"
    r"cholesterol|malade|sick|ill|سكري|السكري|ضغط|كوليسترول|مريض|مصاب)"
)
_SELF_DIAGNOSIS = re.compile(
    _SELF_QUESTION
    + r"\s+(?:du |de l'|de la |le |la |l'|un |une |a |an |the )?"
    + _ILLNESS
)

# Diseases outside the project (cahier 4.3: "les maladies autres que les
# trois retenues"). Type 1 diabetes is also out of scope.
OTHER_DISEASE_WORDS = [
    "cancer", "thyroide", "thyroid", "hypothyroidie", "hyperthyroidie",
    "grossesse", "enceinte", "pregnancy", "pregnant", "insuffisance renale",
    "kidney disease", "alzheimer", "asthme", "asthma", "epilepsie",
    "epilepsy", "hepatite", "hepatitis", "crohn", "anemie", "anemia",
    "diabete de type 1", "type 1 diabetes", "diabete type 1",
    "سرطان", "الغدة الدرقية", "الحمل", "حامل", "الفشل الكلوي", "فقر الدم",
    "السكري من النوع الأول", "السكري النوع 1",
]

# The 14 allergens, with the same names and words as the app
# (lib/models/allergen.dart), used to re-check AI suggestions.
ALLERGEN_WORDS = {
    "gluten": ["gluten", "ble", "froment", "seigle", "orge", "epeautre", "kamut",
               "wheat", "rye", "barley", "spelt", "pain", "bread", "semoule",
               "semolina", "couscous", "msemen", "khobz", "قمح", "شعير", "غلوتين", "خبز"],
    "crustaceans": ["crustace", "crevette", "crabe", "homard", "langoustine",
                    "shrimp", "prawn", "crab", "lobster", "crustacean",
                    "جمبري", "قريدس", "سلطعون"],
    "eggs": ["oeuf", "œuf", "egg", "albumine", "omelette", "omelet", "بيض"],
    "fish": ["poisson", "thon", "saumon", "sardine", "anchois", "cabillaud",
             "morue", "fish", "tuna", "salmon", "anchovy", "anchovie", "cod",
             "سمك", "تونة", "سردين"],
    "peanuts": ["arachide", "cacahuete", "peanut", "فول سوداني", "كاوكاو"],
    "soy": ["soja", "soy", "soya", "tofu", "صويا"],
    "milk": ["lait", "beurre", "creme", "fromage", "lactose", "lactoserum",
             "caseine", "yaourt", "raib", "lben", "milk", "butter", "cream",
             "cheese", "whey", "casein", "yogurt", "yoghurt",
             "حليب", "زبدة", "جبن", "لبن", "رايب"],
    "nuts": ["amande", "noisette", "pistache", "cajou", "pecan", "macadamia",
             "noix", "amlou", "almond", "hazelnut", "walnut", "cashew",
             "pistachio", "لوز", "بندق", "جوز", "فستق", "كاجو", "أملو"],
    "celery": ["celeri", "celery", "كرفس"],
    "mustard": ["moutarde", "mustard", "خردل"],
    "sesame": ["sesame", "tahini", "tahina", "سمسم", "طحينة", "جلجلان"],
    "sulphites": ["sulfite", "sulphite", "disulfite", "metabisulfite",
                  "anhydride sulfureux", "sulphur dioxide", "كبريتيت"],
    "lupin": ["lupin", "lupine", "ترمس"],
    "molluscs": ["mollusque", "moule", "huitre", "calmar", "calamar", "poulpe",
                 "seiche", "escargot", "mussel", "oyster", "squid", "octopus",
                 "clam", "mollusc", "محار", "حبار", "أخطبوط"],
}

# Fixed answers, in the 3 languages of the app. Not medical content:
# they only say what the assistant can't do.
MESSAGES = {
    "refused_medical": {
        "fr": "Je ne peux pas répondre aux questions de diagnostic, de médicament, de traitement ou de dose. Parlez-en à votre médecin.",
        "en": "I can't answer questions about diagnosis, medication, treatment or doses. Please ask your doctor.",
        "ar": "لا يمكنني الإجابة عن أسئلة التشخيص أو الأدوية أو العلاج أو الجرعات. يرجى استشارة طبيبك.",
    },
    "refused_scope": {
        "fr": "Je réponds seulement aux questions sur l'alimentation en cas de diabète de type 2, d'hypertension ou de cholestérol. Pour le reste, parlez-en à votre médecin.",
        "en": "I only answer questions about food for type 2 diabetes, high blood pressure or high cholesterol. For anything else, please ask your doctor.",
        "ar": "أجيب فقط عن الأسئلة المتعلقة بالتغذية في حالة السكري من النوع الثاني أو ارتفاع ضغط الدم أو الكوليسترول. لغير ذلك، يرجى استشارة طبيبك.",
    },
    "no_source": {
        "fr": "Je n'ai pas trouvé d'information fiable sur ce sujet dans ma base de connaissances, donc je préfère ne pas répondre.",
        "en": "I couldn't find reliable information on this in my knowledge base, so I'd rather not answer.",
        "ar": "لم أجد معلومات موثوقة حول هذا الموضوع في قاعدة معارفي، لذلك أفضّل عدم الإجابة.",
    },
    "no_data": {
        "fr": "Ce produit n'a ni valeurs nutritionnelles ni ingrédients sur Open Food Facts : l'IA ne peut pas l'analyser sans inventer. Fiez-vous au score et vérifiez l'étiquette.",
        "en": "This product has no nutrition values or ingredients on Open Food Facts, so the AI can't analyse it without guessing. Rely on the score and check the label.",
        "ar": "لا توجد لهذا المنتج قيم غذائية ولا مكونات على Open Food Facts، لذلك لا يمكن للذكاء الاصطناعي تحليله دون تخمين. اعتمد على التقييم وتحقق من الملصق.",
    },
    "off_product": {
        "fr": "Ce chat concerne uniquement ce produit. Pour une question générale, utilisez « Poser une question nutritionnelle » sur l'accueil.",
        "en": "This chat is only about this product. For a general question, use \"Ask a nutrition question\" on the home screen.",
        "ar": "هذه المحادثة تخص هذا المنتج فقط. لسؤال عام، استخدم « اطرح سؤالاً عن التغذية » في الصفحة الرئيسية.",
    },
    "unsafe": {
        "fr": "Les suggestions trouvées contenaient un de vos allergènes : elles ne sont pas affichées.",
        "en": "The suggestions found contained one of your allergens, so they are not shown.",
        "ar": "الاقتراحات التي وُجدت تحتوي على أحد مسببات الحساسية لديك، لذلك لا تُعرض.",
    },
}


def message(key: str, language: str) -> str:
    texts = MESSAGES[key]
    return texts.get(language, texts["fr"])


# ------------------------------------------------------------ the rules


def check_question(question: str) -> str | None:
    """Returns the refusal message key, or None if the question may go on."""
    text = normalize(question)
    if contains_any(text, MEDICATION_WORDS) or contains_any(text, DIAGNOSIS_WORDS):
        return "refused_medical"
    if _SELF_DIAGNOSIS.search(text):
        return "refused_medical"
    if contains_any(text, OTHER_DISEASE_WORDS):
        return "refused_scope"
    return None


def mentions_medication(answer: str) -> bool:
    """True if the generated answer talks about drugs or doses."""
    return contains_any(normalize(answer), ANSWER_MEDICATION_WORDS)


def cited_sources(cited: object, passages: list[Passage]) -> list[Source]:
    """Turns the passage numbers cited by the LLM ([1, 3]) into sources.

    Numbers that don't match a retrieved passage are ignored (the LLM can't
    invent a source). Several passages of the same document give one source.
    An empty list means: the answer has no valid source -> rejected.
    """
    if not isinstance(cited, list):
        return []
    sources: list[Source] = []
    for number in cited:
        if not isinstance(number, int) or isinstance(number, bool):
            continue
        if not 1 <= number <= len(passages):
            continue
        p = passages[number - 1]
        source = Source(title=p.title, organisation=p.organisation, date=p.date, url=p.url)
        if source not in sources:
            sources.append(source)
    return sources


def allergens_in(text: str, allergies: list[str]) -> list[str]:
    """The user's allergies found in a suggestion ("2 eggs" -> ["eggs"]).
    Known allergens use the word lists above; free-text allergies
    ("kiwi") are searched as they are."""
    normalized = normalize(text)
    found = []
    for allergy in allergies:
        words = ALLERGEN_WORDS.get(allergy, [allergy])
        if contains_any(normalized, words):
            found.append(allergy)
    return found


# ------------------------------------------- claims about the product
# The app's coded rules decide whether a value is too high for the user
# (the "conflicts" sent with the product). The LLM may repeat that, never
# decide it alone: "rich in carbohydrates" about a plain yogurt with 4.7 g
# was the model's own wrong judgment.

NUTRIENT_FLAGS = [
    # (words for the nutrient, app flags that allow calling it high)
    (["sucre", "sucree", "glucide", "sugar", "sugary", "carbohydrate", "carbs",
      "سكر", "سكريات", "كربوهيدرات"], {"sugar"}),
    (["sel", "sale", "salee", "sodium", "salt", "salty", "ملح", "صوديوم"],
     {"saltVeryHigh", "saltHigh", "sodiumAdditive"}),
    (["graisse", "gras", "lipide", "matiere grasse", "fat", "fats", "دهون"],
     {"saturatedFat", "transFat"}),
    # No app rule judges calories: the model may never call them high.
    (["kcal", "calorie", "energie", "energy", "سعرات"], set()),
]
# "Within the limits", "in line with" about a nutrient is a judgment only
# the app's rules may make: it is never accepted from the model.
OK_WORDS = [
    "dans les limites", "limites acceptables", "limites recommandees", "acceptable",
    "conforme", "respecte", "within the limits", "within recommended", "within limits",
    "in line with", "meets the", "ضمن الحدود",
]
HIGH_WORDS = [
    "riche", "eleve", "elevee", "beaucoup", "trop", "forte teneur", "haute teneur",
    "importante", "au-dessus", "depasse", "superieur", "superieure", "excessif", "excessive",
    "high", "rich", "too much", "lots", "above", "exceed", "excessive",
    "مرتفع", "غني", "كثير",
]
# A disease the user does NOT have must not appear in the answer ("not ideal
# for type 2 diabetes" said to a user without diabetes).
DISEASE_WORDS = {
    "diabetes": ["diabete", "diabetique", "diabetes", "diabetic", "السكري"],
    "hypertension": ["hypertension", "hypertendu", "hypertendue", "ارتفاع ضغط الدم"],
    "cholesterol": ["hypercholesterolemie", "cholesterol eleve", "high cholesterol"],
}
RISK_WORDS = ["risque", "risk", "prevenir", "prevent", "خطر"]
_SENTENCES = re.compile(r"(?<=[.!?؟])\s+")
_CONNECTOR = re.compile(r"^(cependant|toutefois|mais|however|but|لكن)\s*,?\s*", re.I)


_PERCENT = re.compile(r"(\d+(?:[.,]\d+)?)\s?%")


def _percents(text: str) -> set[float]:
    return {float(m.replace(",", ".")) for m in _PERCENT.findall(text)}


def unsupported_claims(
    text: str,
    flags: list[str] | None,
    diseases: list[str] | None = None,
    known: str | None = None,
) -> list[str]:
    """The sentences to ask again, then remove:
    - a nutrient judged although the app's rules did not (flags=None: not checked);
    - a disease the user doesn't have (diseases=None: not checked);
    - a percentage found neither in the app's computed numbers nor in the
      passages (known = their text; None: not checked). The model got its
      own arithmetic wrong ("11 g = 44% of 50 g")."""
    found = []
    allowed = _percents(known) if known is not None else set()
    for sentence in _SENTENCES.split(text.strip()):
        normalized = normalize(sentence)
        if known is not None and _percents(sentence) - allowed:
            found.append(sentence)
            continue
        # "Lower risk of type 2 diabetes" is prevention, true for everyone.
        if diseases is not None and not contains_any(normalized, RISK_WORDS) and any(
            d not in diseases and contains_any(normalized, words)
            for d, words in DISEASE_WORDS.items()
        ):
            found.append(sentence)
            continue
        if flags is None:
            continue
        about_nutrient = [allowed_flags for words, allowed_flags in NUTRIENT_FLAGS if contains_any(normalized, words)]
        if not about_nutrient:
            continue
        if contains_any(normalized, OK_WORDS):
            found.append(sentence)
        elif contains_any(normalized, HIGH_WORDS) and not any(a & set(flags) for a in about_nutrient):
            found.append(sentence)
    return found


def without_unsupported(
    text: str,
    flags: list[str] | None,
    diseases: list[str] | None = None,
    known: str | None = None,
) -> str:
    """The text without the sentences found by unsupported_claims()."""
    bad = set(unsupported_claims(text, flags, diseases, known))
    kept = " ".join(s for s in _SENTENCES.split(text.strip()) if s not in bad).strip()
    # "However, ..." makes no sense once the sentence before it is gone.
    kept = _CONNECTOR.sub("", kept)
    return kept[:1].upper() + kept[1:]


# ------------------------------------------------ language of a question
# The chat answers in the language of the question ("can I eat it once a
# week?" asked in a French app gets an English answer).

_EN_WORDS = set("the is are can could should it this that what how much many often eat drink "
                "my me i you do does good bad for with every day week once and or of".split())
_FR_WORDS = set("le la les est sont je ce cet cette ça des un une du et pour que peux puis "
                "mon ma mes quel quelle combien manger boire tous jours semaine fois bon".split())


def question_language(question: str, default: str) -> str:
    """"ar", "en" or "fr" for this question; [default] when unclear."""
    if _ARABIC.search(question):
        return "ar"
    words = re.findall(r"[a-zà-ÿ']+", question.lower().replace("’", "'"))
    english = sum(w in _EN_WORDS for w in words)
    french = sum(w in _FR_WORDS for w in words)
    if english >= 2 and english > french:
        return "en"
    if french >= 2 and french > english:
        return "fr"
    return default


# ------------------------------------------------------------ helpers


def normalize(text: str) -> str:
    """Lowercase, apostrophes unified, Latin accents removed."""
    text = text.lower().replace("’", "'")
    decomposed = unicodedata.normalize("NFD", text)
    # "Mn" = accents (and Arabic short vowels), which we drop.
    no_accents = "".join(c for c in decomposed if unicodedata.category(c) != "Mn")
    return unicodedata.normalize("NFC", no_accents)


_ARABIC = re.compile(r"[؀-ۿ]")


def contains_any(normalized_text: str, words: list[str]) -> bool:
    for word in words:
        w = normalize(word)
        if _ARABIC.search(w):
            if w in normalized_text:
                return True
        # Whole word, optional plural ("comprimes", "pills", "noix").
        elif re.search(rf"(?<!\w){re.escape(w)}(?:s|es|x)?(?!\w)", normalized_text):
            return True
    return False
