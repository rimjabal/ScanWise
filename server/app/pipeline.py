"""The RAG pipeline: guardrails -> retrieval -> local LLM -> guardrails.

Each public method handles one endpoint. They all follow the same steps:
  1. refuse at once what is out of scope (no LLM call),
  2. retrieve the passages; none relevant -> "no_source" answer,
  3. ask the LLM to write the answer from those passages,
  4. check the answer: valid sources, no medication, no allergen.
The LLM can make an answer disappear (refusal, no source), never the reverse.
"""

from collections.abc import Callable

from . import guardrails, prompts
from .knowledge_base import KnowledgeBase, Passage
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
        passages = self._search(_product_query(req.product, req.profile), req.profile)
        if not passages:
            return ExplainResponse(status="no_source", text=guardrails.message("no_source", lang))

        data = self.chat_json(prompts.SYSTEM, prompts.explain_prompt(req.profile, req.product, passages))
        summary = _text(data.get("summary"))
        sources = guardrails.cited_sources(data.get("sources"), passages)
        if data.get("answerable") is False or not summary or not sources:
            return ExplainResponse(status="no_source", text=guardrails.message("no_source", lang))

        positives = _texts(data.get("positives"))[:3]
        cautions = _texts(data.get("cautions"))[:3]
        if guardrails.mentions_medication(" ".join([summary, *positives, *cautions])):
            return ExplainResponse(status="refused", text=guardrails.message("refused_medical", lang))
        return ExplainResponse(
            status="ok", text=summary, positives=positives, cautions=cautions, sources=sources
        )

    # --------------------------------------------------------------- /chat

    def chat(self, req: ChatRequest) -> ChatResponse:
        lang = req.profile.language
        refusal = guardrails.check_question(req.question)
        if refusal:
            return ChatResponse(status="refused", text=guardrails.message(refusal, lang))

        query = req.question
        if req.product:
            query += f" {req.product.name} {req.product.category}"
        passages = self._search(query, req.profile)
        if not passages:
            return ChatResponse(status="no_source", text=guardrails.message("no_source", lang))

        data = self.chat_json(
            prompts.SYSTEM,
            prompts.chat_prompt(req.profile, req.question, req.history, req.product, passages),
        )
        if data.get("in_scope") is False:
            return ChatResponse(status="refused", text=guardrails.message("refused_scope", lang))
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

    def _search(self, query: str, profile: HealthProfile) -> list[Passage]:
        return self.kb.search(
            query,
            diseases=profile.diseases,
            language=profile.language,
            top_k=self.top_k,
            min_relevance=self.min_relevance,
        )


def _product_query(product: ProductData, profile: HealthProfile) -> str:
    """Search text for a product: the disease criteria + what it is."""
    parts = [_DISEASE_QUERY[d] for d in profile.diseases]
    parts += [product.name, product.category, product.ingredients[:300]]
    return " ".join(p for p in parts if p).strip() or "alimentation équilibrée healthy eating"


def _text(value: object) -> str:
    return value.strip() if isinstance(value, str) else ""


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
