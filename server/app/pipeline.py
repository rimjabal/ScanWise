"""The RAG pipeline: guardrails -> retrieval -> local LLM -> guardrails.

Each public method handles one endpoint. They all follow the same steps:
  1. refuse at once what is out of scope (no LLM call),
  2. retrieve the passages; none relevant -> "no_source" answer,
  3. ask the LLM to write the answer from those passages,
  4. check the answer: valid sources, no medication, no allergen.
The LLM can make an answer disappear (refusal, no source), never the reverse.
"""

import re
from collections.abc import Callable

from . import guardrails, prompts
from .portions import portion_facts
from .knowledge_base import KnowledgeBase, Passage
from .ollama_client import LlmError
from .schemas import (
    AlternativesRequest,
    AlternativesResponse,
    Alternative,
    ChatRequest,
    ChatResponse,
    ExplainRequest,
    ExplainResponse,
    HealthProfile,
    Meal,
    MealPlanRequest,
    MealPlanResponse,
    ProductData,
)

# What the LLM client must offer: chat_json(system, prompt, temperature) -> dict.
ChatJson = Callable[..., dict]

# Words added to the search so that the passages match the user's diseases
# (the nutrition criteria of table 3 of the cahier des charges).
_DISEASE_QUERY = {
    "diabetes": "diabète type 2 sucres glucides index glycémique fibres diabetes sugar carbohydrates",
    "hypertension": "hypertension sel sodium potassium salt blood pressure DASH",
    "cholesterol": "cholestérol graisses saturées graisses trans fibres cholesterol saturated fat",
}

# The meal plan is asked again if it contains an allergen (max 2 more times).
MEAL_PLAN_ATTEMPTS = 3


class RagPipeline:
    def __init__(self, kb: KnowledgeBase, chat_json: ChatJson, top_k: int, min_relevance: float):
        self.kb = kb
        self.chat_json = chat_json
        self.top_k = top_k
        self.min_relevance = min_relevance

    # ------------------------------------------------------------ /explain

    def explain(self, req: ExplainRequest) -> ExplainResponse:
        lang = req.profile.language
        # Nothing to explain: no value and no ingredient. Asked anyway, the
        # model invented numbers ("11.5 g of carbohydrates per serving").
        if not _has_data(req.product):
            return ExplainResponse(status="no_source", text=guardrails.message("no_data", lang))
        passages = self._search(_product_query(req.product, req.profile), req.profile)
        if not passages:
            return ExplainResponse(status="no_source", text=guardrails.message("no_source", lang))

        flags = req.product.conflicts
        diseases = list(req.profile.diseases)
        known = _known_numbers(passages, req.product)
        data = self._ask(
            prompts.explain_prompt(req.profile, req.product, passages),
            lambda d: d.get("answerable") is False
            or bool(
                _text(d.get("summary"))
                and guardrails.cited_sources(d.get("sources"), passages)
                and not _claims(d, flags, diseases, known, "summary", "positives", "cautions")
            ),
            retry_hint=prompts.CLAIMS_HINT,
        )
        # Still a "too high" the app didn't find? That sentence is removed.
        summary = guardrails.without_unsupported(_text(data.get("summary")), flags, diseases, known)
        if not summary and data.get("answerable") is not False:
            # Every sentence was a judgment the app didn't make: one last
            # try, asking only for the values and what the passages say.
            data = self._ask(
                prompts.explain_prompt(req.profile, req.product, passages) + "\n" + prompts.NEUTRAL_HINT,
                lambda d: bool(guardrails.without_unsupported(_text(d.get("summary")), flags, diseases, known)),
            )
            summary = guardrails.without_unsupported(_text(data.get("summary")), flags, diseases, known)
        sources = guardrails.cited_sources(data.get("sources"), passages)
        if data.get("answerable") is False or not summary or not sources:
            return ExplainResponse(status="no_source", text=guardrails.message("no_source", lang))

        positives = [p for p in _texts(data.get("positives")) if not guardrails.unsupported_claims(p, flags, diseases, known)][:3]
        cautions = [c for c in _texts(data.get("cautions")) if not guardrails.unsupported_claims(c, flags, diseases, known)][:3]
        if guardrails.mentions_medication(" ".join([summary, *positives, *cautions])):
            return ExplainResponse(status="refused", text=guardrails.message("refused_medical", lang))
        return ExplainResponse(
            status="ok", text=summary, positives=positives, cautions=cautions, sources=sources
        )

    # --------------------------------------------------------------- /chat

    def chat(self, req: ChatRequest) -> ChatResponse:
        # Answer in the language of the question, whatever the app's language.
        lang = guardrails.question_language(req.question, req.profile.language)
        req = req.model_copy(update={"profile": req.profile.model_copy(update={"language": lang})})
        refusal = guardrails.check_question(req.question)
        if refusal:
            return ChatResponse(status="refused", text=guardrails.message(refusal, lang))
        if req.product:
            return self._product_chat(req)
        return self._general_chat(req)

    def _product_chat(self, req: ChatRequest) -> ChatResponse:
        """The chat of one product: answers are about that product only."""
        lang = req.profile.language
        # The disease criteria too: "can I drink it?" then finds the
        # passages about this product's sugars, salt or fats.
        query = " ".join([req.question, _topic_query(req.question), _product_query(req.product, req.profile)])
        passages = self._search(query, req.profile)
        if not passages:
            return ChatResponse(status="no_source", text=guardrails.message("no_source", lang))

        if not self._about_product(req):
            return ChatResponse(status="off_product", text=guardrails.message("off_product", lang))
        flags = req.product.conflicts
        diseases = list(req.profile.diseases)
        known = _known_numbers(passages, req.product)
        data = self._ask(
            prompts.product_chat_prompt(req.profile, req.question, req.history, req.product, passages),
            lambda d: _decided(d, "in_scope", "answerable")
            or bool(
                _text(d.get("answer"))
                and guardrails.cited_sources(d.get("sources"), passages)
                and not _claims(d, flags, diseases, known, "answer")
            ),
            retry_hint=prompts.CLAIMS_HINT,
        )
        if data.get("in_scope") is False:
            return ChatResponse(status="refused", text=guardrails.message("refused_scope", lang))
        data["answer"] = guardrails.without_unsupported(_text(data.get("answer")), flags, diseases, known)
        return self._checked_answer(data, passages, lang)

    def _about_product(self, req: ChatRequest) -> bool:
        """Is the question about the product of this chat? When unsure (no
        clear answer from the model), we answer about the product."""
        try:
            data = self.chat_json(
                prompts.SYSTEM_CLASSIFY,
                prompts.about_product_prompt(req.product, req.question, req.history),
                temperature=0.0,
            )
        except LlmError:
            return True
        return data.get("about_product") is not False

    def _general_chat(self, req: ChatRequest) -> ChatResponse:
        """The general chat. It also knows the user's recent scans and what
        was said in their chats, so the user can ask about them."""
        lang = req.profile.language
        mentioned = [p for p in req.scanned if _mentions(req.question, p.name, p.brand)]
        query = " ".join([req.question, _topic_query(req.question), *(f"{p.name} {p.category}" for p in mentioned)])
        if mentioned:
            query += " " + " ".join(_DISEASE_QUERY[d] for d in req.profile.diseases)
        passages = self._search(query, req.profile)
        if not passages and not req.scanned:
            return ChatResponse(status="no_source", text=guardrails.message("no_source", lang))

        # Only the percentages are checked here (the scans carry no flags).
        known = _known_numbers(passages, *req.scanned)
        data = self._ask(
            prompts.general_chat_prompt(req.profile, req.question, req.history, req.scanned, passages),
            lambda d: _decided(d, "in_scope", "answerable")
            or (
                bool(_text(d.get("answer")))
                and (d.get("from_scan_list") is True or bool(guardrails.cited_sources(d.get("sources"), passages)))
                and not _claims(d, None, None, known, "answer")
            ),
            retry_hint=prompts.NUMBERS_HINT,
        )
        if data.get("in_scope") is False:
            return ChatResponse(status="refused", text=guardrails.message("refused_scope", lang))
        data["answer"] = guardrails.without_unsupported(_text(data.get("answer")), None, None, known)
        answer = _text(data.get("answer"))
        if data.get("from_scan_list") is True and answer and data.get("answerable") is not False:
            # About the user's own list (names, scores): no passage needed,
            # but still no medication talk.
            if guardrails.mentions_medication(answer):
                return ChatResponse(status="refused", text=guardrails.message("refused_medical", lang))
            sources = guardrails.cited_sources(data.get("sources"), passages)
            return ChatResponse(status="ok", text=answer, sources=sources)
        return self._checked_answer(data, passages, lang)

    def _checked_answer(self, data: dict, passages: list[Passage], lang: str) -> ChatResponse:
        """A normal chat answer: it must cite a passage and avoid medication."""
        answer = _text(data.get("answer"))
        sources = guardrails.cited_sources(data.get("sources"), passages)
        if data.get("answerable") is False or not answer or not sources:
            return ChatResponse(status="no_source", text=guardrails.message("no_source", lang))
        if guardrails.mentions_medication(answer):
            return ChatResponse(status="refused", text=guardrails.message("refused_medical", lang))
        return ChatResponse(status="ok", text=answer, sources=sources)

    # ------------------------------------------------------- /alternatives

    def alternatives(self, req: AlternativesRequest) -> AlternativesResponse:
        lang = req.profile.language
        query = "aliments recommandés alternatives healthier foods " + _product_query(req.product, req.profile)
        passages = self._search(query, req.profile)
        if not passages:
            return AlternativesResponse(status="no_source", text=guardrails.message("no_source", lang))

        data = self.chat_json(
            prompts.SYSTEM, prompts.alternatives_prompt(req.profile, req.product, passages)
        )
        sources = guardrails.cited_sources(data.get("sources"), passages)
        ideas = [
            Alternative(name=_text(a.get("name")), why=_text(a.get("why")))
            for a in data.get("alternatives") or []
            if isinstance(a, dict) and _text(a.get("name"))
        ]
        if data.get("answerable") is False or not ideas or not sources:
            return AlternativesResponse(status="no_source", text=guardrails.message("no_source", lang))

        # Guardrail: suggestions with an allergen or a drug are removed.
        safe = [
            idea
            for idea in ideas
            if not guardrails.allergens_in(f"{idea.name} {idea.why}", req.profile.allergies)
            and not guardrails.mentions_medication(f"{idea.name} {idea.why}")
        ]
        if not safe:
            return AlternativesResponse(status="unsafe", text=guardrails.message("unsafe", lang))
        return AlternativesResponse(status="ok", text="", alternatives=safe[:3], sources=sources)

    # ---------------------------------------------------------- /meal-plan

    def meal_plan(self, req: MealPlanRequest) -> MealPlanResponse:
        lang = req.profile.language
        query = "plan de repas journée petit-déjeuner déjeuner dîner meal plan " + " ".join(
            _DISEASE_QUERY[d] for d in req.profile.diseases
        )
        passages = self._search(query, req.profile)
        if not passages:
            return MealPlanResponse(status="no_source", text=guardrails.message("no_source", lang))

        prompt = prompts.meal_plan_prompt(req.profile, req.targets, passages)
        for _ in range(MEAL_PLAN_ATTEMPTS):
            # A higher temperature gives a different plan at each attempt.
            data = self.chat_json(prompts.SYSTEM, prompt, temperature=0.8)
            sources = guardrails.cited_sources(data.get("sources"), passages)
            meals = _meals(data.get("meals"))
            if data.get("answerable") is False or not meals or not sources:
                return MealPlanResponse(status="no_source", text=guardrails.message("no_source", lang))
            foods = " ; ".join(food for meal in meals for food in meal.foods)
            if guardrails.mentions_medication(foods):
                continue
            if not guardrails.allergens_in(foods, req.profile.allergies):
                return MealPlanResponse(
                    status="ok",
                    text="",
                    title=_text(data.get("title")),
                    meals=meals,
                    sources=sources,
                )
        return MealPlanResponse(status="unsafe", text=guardrails.message("unsafe", lang))

    # ------------------------------------------------------------ helpers

    def _ask(self, prompt: str, good: Callable[[dict], bool], retry_hint: str = "") -> dict:
        """Asks the LLM; asks once more if the answer is unusable (broken
        JSON, no answer, no valid source). A small model sometimes forgets
        the format: one more try fixes most of those cases."""
        try:
            data = self.chat_json(prompts.SYSTEM, prompt)
        except LlmError:
            data = None
        if data is not None and good(data):
            return data
        retry = f"{prompt}\n{retry_hint}" if retry_hint else prompt
        return self.chat_json(prompts.SYSTEM, retry, temperature=0.0)

    def _search(self, query: str, profile: HealthProfile) -> list[Passage]:
        return self.kb.search(
            query,
            diseases=profile.diseases,
            language=profile.language,
            top_k=self.top_k,
            min_relevance=self.min_relevance,
        )


# Search words for the values a product has. Without them, a product with
# an unknown name ("Indomie goût crevette") and a user with no disease found
# no passage at all, so no analysis.
_NUTRIENT_QUERY = {
    "salt_g": "sel sodium salt",
    "sodium_g": "sel sodium salt",
    "saturated_fat_g": "graisses saturées saturated fat",
    "fat_g": "graisses lipides fat",
    "sugars_g": "sucres libres sugars",
    "carbohydrates_g": "glucides carbohydrates fibres",
}


# Search words for the kind of question: "once a week?" finds the passages
# on daily limits and portions, not only those on the product's nutrient.
_TOPIC_QUERY = [
    (["fois", "semaine", "jour", "jours", "quotidien", "souvent", "parfois", "combien", "quantite",
      "portion", "verre", "once", "week", "daily", "every", "often", "sometimes", "much", "many",
      "glass", "serving", "مرة", "يوم", "أسبوع", "كمية"],
     "daily limit intake per day portion serving size occasional treat limite quotidienne portion"),
    (["remplacer", "alternative", "plutot", "place", "instead", "replace", "swap", "بدل", "بديل"],
     "healthier choices instead replace with whole grains vegetables fruits legumes"),
    (["matin", "midi", "soir", "repas", "petit-dejeuner", "diner", "gouter", "breakfast", "lunch",
      "dinner", "snack", "meal", "فطور", "عشاء", "وجبة"],
     "meal planning plate method healthy meals snacks"),
    (["boire", "boisson", "drink", "beverage", "soda", "jus", "juice", "مشروب"],
     "sugar-sweetened beverages drinks water free sugars"),
    (["poids", "maigrir", "weight", "lose", "وزن"],
     "healthy weight energy intake calories"),
]


def _topic_query(question: str) -> str:
    """Extra search words for the kind of question asked."""
    normalized = guardrails.normalize(question)
    return " ".join(
        words for triggers, words in _TOPIC_QUERY if guardrails.contains_any(normalized, triggers)
    )


def _has_data(product: ProductData) -> bool:
    """True when there is something real to explain."""
    values = [v for v in product.per_100g.values() if v is not None]
    return bool(values or product.ingredients.strip())


def _product_query(product: ProductData, profile: HealthProfile) -> str:
    """Search text for a product: the disease criteria, what it is and the
    nutrients it contains."""
    parts = [_DISEASE_QUERY[d] for d in profile.diseases]
    parts += [product.name, product.category]
    parts += [
        words for key, words in _NUTRIENT_QUERY.items() if product.per_100g.get(key) is not None
    ]
    parts.append(product.ingredients[:300])
    return " ".join(p for p in parts if p).strip() or "alimentation équilibrée healthy eating"


def _known_numbers(passages: list[Passage], *products) -> str:
    """The text the answer's percentages may come from: the passages and
    the numbers the code computed for the products."""
    facts = [line for product in products for line in portion_facts(product)]
    return " ".join([*(p.text for p in passages), *facts])


def _claims(
    data: dict, flags: list[str] | None, diseases: list[str] | None, known: str | None, *fields: str
) -> list[str]:
    """Unsupported "too high" sentences in these fields of the LLM answer."""
    found = []
    for field in fields:
        value = data.get(field)
        for text in value if isinstance(value, list) else [value]:
            found += guardrails.unsupported_claims(_text(text), flags, diseases, known)
    return found


def _decided(data: dict, *flags: str) -> bool:
    """True when the LLM clearly said no (out of scope, not about the
    product, no answer): that is a real decision, not a broken answer."""
    return any(data.get(flag) is False for flag in flags)


def _mentions(question: str, *names: str) -> bool:
    """True if the question names this product: one of its words (4 letters
    or more) appears in the question. "coca" finds "Coca-Cola original"."""
    words = set(re.findall(r"\w{4,}", guardrails.normalize(question)))
    return any(
        word in words for name in names for word in re.findall(r"\w{4,}", guardrails.normalize(name))
    )


def _text(value: object) -> str:
    """A text value of the LLM answer, without passage markers like "[1]"
    (the sources are shown apart, under the answer)."""
    if not isinstance(value, str):
        return ""
    return re.sub(r"\s*\[\d+(?:\s*,\s*\d+)*\]", "", value).strip()


def _texts(value: object) -> list[str]:
    if not isinstance(value, list):
        return []
    return [t for t in (_text(v) for v in value) if t]


def _meals(value: object) -> list[Meal]:
    """Keeps the well-formed meals of the LLM answer."""
    meals = []
    for item in value if isinstance(value, list) else []:
        try:
            meal = Meal.model_validate(item)
        except ValueError:
            continue
        if meal.foods:
            meals.append(meal)
    return meals
