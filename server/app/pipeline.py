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

from . import foods, guardrails, menu, prompts, swaps
from .portions import DAILY_AMOUNTS, LIMITS, portion_facts
from .knowledge_base import KnowledgeBase, Passage
from .ollama_client import LlmError
from .notes import notes_for
from .schemas import (
    AlternativesRequest,
    AlternativesResponse,
    Alternative,
    ChatRequest,
    ChatResponse,
    ExplainRequest,
    ExplainResponse,
    HealthProfile,
    MealPlanRequest,
    MealPlanResponse,
    ProductData,
    ScannedProduct,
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

_GIVES_REASON = re.compile(r"allerg|gluten|lactose|halal|vegan|vegeta|intoleran|حساسية|غلوتين|لاكتوز|نباتي")


def _cited_or_first(data: dict, passages: list[Passage]) -> list[int]:
    """The sources cited by the model, or the first passage."""
    return data.get("sources") if guardrails.cited_sources(data.get("sources"), passages) else [1]


def unmentioned_risks(table: str) -> list[tuple[str, str]]:
    """What the food table warns about, and the words that say it."""
    risks = [("very sugary", r"sucr|sugar|سكر"), ("a sugary drink", r"sucr|sugar|سكر"),
             ("very salty", r"\bsel\b|sale|salt|sodium|ملح|مالح|صوديوم")]
    return [(name, words) for name, words in risks if f"{name}, NOT good" in table]


# "Yes, X is good": wrong for a food the table warns about, even when the
# end of the sentence talks about the salt.
_YES_GOOD = re.compile(r"^\W*(?:oui|yes|نعم)\b.*\b(?:bons?|bonnes?|good|excellente?s?|جيد|جيدة|مفيد|مفيدة)\b")

# "Coca Zero is not better than orange juice": it has no sugar at all.
_ZERO_WRONG = re.compile(r"\b(?:zero|light)\b.*(?:pas mieux|pas meilleur|not better|worse|pire|contient (?:beaucoup|trop|aussi) )")

_NOT_IN_PASSAGES = "the passages do not say this"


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
        has_values = any(v for v in req.product.per_100g.values())
        data = self._ask(
            prompts.explain_prompt(req.profile, req.product, passages),
            lambda d: d.get("answerable") is False
            or bool(
                _text(d.get("summary"))
                and guardrails.cited_sources(d.get("sources"), passages)
                and not _claims(d, flags, diseases, known, "summary", "positives", "cautions")
                # An explanation without one figure of the label is too vague.
                and (not has_values or re.search(r"\d", _text(d.get("summary"))))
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
        if guardrails.is_greeting(req.question):
            return ChatResponse(status="ok", text=guardrails.message("greeting", lang))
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

        if not _short_or_swap(req.question) and not self._about_product(req):
            return ChatResponse(status="off_product", text=guardrails.message("off_product", lang))
        flags = req.product.conflicts
        known = " ".join([_known_numbers(passages, req.product), req.question, *(t.text for t in req.history[-6:])])
        extra = prompts.product_answers(req.product, req.profile, req.question)
        if guardrails.contains_any(guardrails.normalize(req.question), _SWAP_WORDS):
            # "Quoi à la place ?": same work as the button "alternatives".
            swap = self.alternatives(AlternativesRequest(profile=req.profile, product=req.product))
            if swap.status == "ok":
                start = {"en": "Instead, you can choose:", "ar": "بدلا منه يمكنك اختيار:"}.get(lang, "À la place, vous pouvez choisir :")
                listed = "\n".join(f"• {a.name}" + (f" : {a.why}" if a.why else "") for a in swap.alternatives)
                return ChatResponse(status="ok", text=f"{start}\n{listed}", sources=swap.sources)
        known += " " + extra
        data, wrong = self._ask_until_right(
            prompts.product_chat_prompt(req.profile, req.question, req.history, req.product, passages, extra),
            lambda d: _decided(d, "in_scope", "answerable")
            or bool(_text(d.get("answer")) and guardrails.cited_sources(d.get("sources"), passages)),
            lambda d: self._problems(_text(d.get("answer")), req, passages, known, None, flags),
        )
        if data.get("in_scope") is False:
            return ChatResponse(status="refused", text=guardrails.message("refused_scope", lang))
        data["answer"] = guardrails.without(_text(data.get("answer")), wrong)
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
        was said in their chats, but only when the question is about them."""
        profile, lang = req.profile, req.profile.language
        earlier = _earlier_question(req)
        if req.scanned and _LAST_SCAN.search(guardrails.normalize(req.question)):
            return ChatResponse(status="ok", text=_last_scan(req.scanned[0], lang))
        if len(req.scanned) > 1 and _BEST_SCAN.search(guardrails.normalize(req.question)):
            return ChatResponse(status="ok", text=_best_scan(req.scanned, lang))
        asked = guardrails.normalize(req.question)
        compared = [p for p in req.scanned if _mentions(req.question, p.name)]
        if len(compared) > 1 and _COMPARE.search(asked):
            return ChatResponse(status="ok", text=_best_scan(compared, lang))
        meaning, food_names = self._understand(req, follow_up=bool(earlier))
        plain = prompts.from_darija(req.question) if prompts.is_darija(req.question) else ""
        about = f"{earlier} {req.question} {plain}".strip()
        mentioned = [p for p in req.scanned if _mentions(f"{about} {meaning}", p.name, p.brand)]
        scanned = req.scanned if mentioned or _about_scans(req.question) else []
        named = foods.named_in(req.question) or foods.named_in(plain) or foods.named_by_the_model(food_names)

        # Several short searches, not one long one: mixed together, the words
        # "daily limit portion" hid the only word that mattered, "salt".
        everything = f"{about} {meaning}"
        notes, note_queries = notes_for(everything)
        queries = [*note_queries, meaning or about, *_nutrient_queries(everything)]
        if mentioned:
            queries.append(" ".join([*(f"{p.name} {p.category}" for p in mentioned),
                                     *(_DISEASE_QUERY[d] for d in profile.diseases)]))
        elif named or _topic_query(everything):
            words = " ".join([*(f["names"]["en"] for f in named), _topic_query(everything)])
            queries.append(" ".join([words, *(_DISEASE_QUERY[d] for d in profile.diseases)]))
        passages = self._search_all(queries, profile)
        if not passages and not scanned:
            return ChatResponse(status="no_source", text=guardrails.message("no_source", lang))

        if len(named) == 1 and passages and _HOW_MANY.search(asked):
            counted = foods.how_many(named[0], profile)
            if counted:
                sources = guardrails.cited_sources([1], passages)
                return ChatResponse(status="ok", text=counted, sources=sources)

        table = "\n".join(f"- {foods.facts(f, profile)}" for f in named)
        if table:
            table = f"Food table of the app (exact values):\n{table}\n\n"
        if notes:
            table += "Key facts, from the documents (use them first):\n" + "\n".join(f"- {n}" for n in notes) + "\n\n"
        if _wants_ideas(everything):
            table += f"Foods this user may eat (propose ONLY foods of this list):\n{menu.meal_ideas(profile, everything)}\n\n"
        known = " ".join([
            _known_numbers(passages, *scanned), DAILY_AMOUNTS, table, about, *(t.text for t in req.history[-6:]),
        ])
        prompt = prompts.general_chat_prompt(profile, req.question, req.history, scanned, passages, table, meaning)

        forbidden = ", ".join(dict.fromkeys(b for f in named for b in foods.broken_rules(f, profile)))

        def problems(d: dict) -> dict[str, str]:
            # About a scan: numbers and verdict come from the code.
            facts = None if scanned else f"{DAILY_AMOUNTS}\n{table}"
            text = _text(d.get("answer"))
            if forbidden and not _GIVES_REASON.search(guardrails.normalize(text)):
                # "Not recommended for you": but why? An allergy must be said.
                first = guardrails.sentences(text)[:1]
                return {s: f"the first sentence must say it is forbidden because of: {forbidden}" for s in first}
            for reason, words in unmentioned_risks(table):
                first_words = " ".join(guardrails.sentences(text)[:1])
                if not re.search(words, guardrails.normalize(text)) or _YES_GOOD.search(guardrails.normalize(first_words)):
                    # "Yes, olives are good for you", with high blood pressure.
                    first = guardrails.sentences(text)[:1]
                    return {s: f"wrong: the food table says {reason}; the first sentence must say it" for s in first}
            for s in guardrails.sentences(text):
                if _ZERO_WRONG.search(guardrails.normalize(s)):
                    return {s: "wrong: a zero drink has no sugar, so it is better than juice or soda; water is the best"}
            invented = foods.invented_conflicts(text, named, profile)
            if invented:
                return {s: "wrong: the food table says this food is allowed by the diets and allergies" for s in invented}
            found = self._problems(text, req, passages, known, facts)
            if forbidden:
                # The reason comes from the profile, not from the passages:
                # the second reading must not remove it.
                found = {s: why for s, why in found.items()
                         if why != _NOT_IN_PASSAGES or not _GIVES_REASON.search(guardrails.normalize(s))}
            return found

        data, wrong = self._ask_until_right(
            prompt,
            lambda d: _decided(d, "in_scope", "answerable")
            or bool(_text(d.get("answer")))
            and (d.get("from_scan_list") is True or bool(guardrails.cited_sources(d.get("sources"), passages))),
            problems,
        )
        if data.get("in_scope") is False:
            return ChatResponse(status="refused", text=guardrails.message("refused_scope", lang))
        answer = _text(data.get("answer"))
        if answer and guardrails.sentences(answer)[0] in wrong:
            # The main sentence is still wrong after three tries: what is
            # left of the answer could say the opposite. The code answers.
            warnings = [w for w in (foods.warning(f, profile) for f in named) if w]
            if not warnings:
                return ChatResponse(status="no_source", text=guardrails.message("no_source", lang))
            wrong, answer = [], " ".join(warnings)
            data["sources"] = _cited_or_first(data, passages)
        answer = guardrails.without(answer, wrong)
        answer = data["answer"] = foods.in_language(answer, lang)
        if scanned and data.get("from_scan_list") is True and answer and data.get("answerable") is not False:
            # About the user's own list (names, scores): no passage needed,
            # but still no medication talk.
            if guardrails.mentions_medication(answer):
                return ChatResponse(status="refused", text=guardrails.message("refused_medical", lang))
            sources = guardrails.cited_sources(data.get("sources"), passages)
            return ChatResponse(status="ok", text=answer, sources=sources)
        return self._checked_answer(data, passages, lang)

    def _understand(self, req: ChatRequest, follow_up: bool) -> tuple[str, list[str]]:
        """What the question means: (clear English question, foods named). The
        conversation is shown only for a follow-up: otherwise the model mixed
        in the old topic. If this call fails, the question is used as is."""
        try:
            data = self.chat_json(
                prompts.SYSTEM_REWRITE, prompts.rewrite_prompt(req.question, req.history if follow_up else []), temperature=0.0
            )
        except LlmError:
            return "", []
        names = data.get("foods") if isinstance(data.get("foods"), list) else []
        return _text(data.get("question"))[:300], [str(n)[:40] for n in names[:4]]

    def _search_all(self, queries: list[str], profile: HealthProfile) -> list[Passage]:
        """The best passages of several searches, taken in turn."""
        results = [self._search(q, profile) for q in dict.fromkeys(q.strip() for q in queries) if q]
        found: list[Passage] = []
        for rank in range(max((len(r) for r in results), default=0)):
            for result in results:
                if rank < len(result) and all(p.text != result[rank].text for p in found):
                    found.append(result[rank])
        return found[: self.top_k + 1]

    def _problems(
        self, answer: str, req: ChatRequest, passages: list[Passage], known: str, facts: str | None,
        flags: list[str] | None = None,
    ) -> dict[str, str]:
        """The wrong sentences of a chat answer -> why (shown to the model
        when it writes again). Coded checks first; the second reading by
        the model only when they find nothing."""
        if not answer:
            return {}
        profile = req.profile
        found: dict[str, str] = {}
        for s in guardrails.sentences(answer):
            if guardrails.other_script(s):
                found[s] = "it has a word in another alphabet: use only the user's language"
        for s in guardrails.forbidden_suggestions(answer, profile.allergies, profile.diets):
            found[s] = "it proposes a food this user can't eat (allergy or diet)"
        for s in guardrails.wrong_numbers(answer, known):
            found.setdefault(s, "a quantity is not in the passages or data, or a daily intake is given as a food's content")
        diseases = list(profile.diseases) if flags is not None else None
        for s in guardrails.unsupported_claims(answer, flags, diseases, known):
            found.setdefault(s, "it judges a value, or gives a percentage, that the app did not compute")
        if facts is None:
            # A product's chat: every number and judgement is already checked
            # by the code; the second reading only removed right sentences.
            return found
        return found or self._second_reading(answer, req, passages, facts)

    def _second_reading(self, answer: str, req: ChatRequest, passages: list[Passage], facts: str) -> dict[str, str]:
        """The model reads the answer again, sentence by sentence. If this
        check fails, the answer is kept: the coded checks already passed."""
        lines = guardrails.sentences(answer)
        try:
            data = self.chat_json(
                prompts.SYSTEM_CHECK, prompts.check_prompt(req.question, lines, passages, facts), temperature=0.0
            )
        except LlmError:
            return {}
        numbers = data.get("wrong") if isinstance(data.get("wrong"), list) else []
        return {
            lines[n - 1]: _NOT_IN_PASSAGES
            for n in numbers
            if isinstance(n, int) and not isinstance(n, bool) and 1 <= n <= len(lines)
        }

    def _ask_until_right(
        self, prompt: str, usable: Callable[[dict], bool], problems: Callable[[dict], dict[str, str]]
    ) -> tuple[dict, list[str]]:
        """Asks, checks, and asks again with the list of mistakes (2 more
        times at most). Returns the best answer and its wrong sentences,
        which the caller removes."""
        best: tuple[dict, list[str]] | None = None
        hint = ""
        unusable = 0
        for temperature in (0.2, 0.0, 0.5):
            try:
                data = self.chat_json(prompts.SYSTEM, prompt + hint, temperature=temperature)
            except LlmError:
                unusable += 1
                if unusable == 2 and best is None:
                    raise
                continue
            if not usable(data):
                unusable += 1
                best = best or (data, [])
                if unusable == 2:
                    break
                continue
            wrong = problems(data)
            if not wrong:
                return data, []
            first = next(iter(guardrails.sentences(_text(data.get("answer")))), "")
            if first not in wrong and all(why == _NOT_IN_PASSAGES for why in wrong.values()):
                # Only an extra sentence is doubtful: drop it, no need to
                # write everything again (several seconds).
                return data, list(wrong)
            # On a tie the later draft wins: it was written knowing the mistakes.
            if best is None or not best[1] or len(wrong) <= len(best[1]):
                best = (data, list(wrong))
            hint = "\n" + prompts.fix_hint([f'"{s}": {why}' for s, why in wrong.items()])
        if best is None:
            raise LlmError("No usable answer")
        return best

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

        # Replacements of the same use; the model picks their numbers.
        possible = swaps.swaps(req.product, req.profile)
        choices = [swaps.name(s, lang) for s in possible]
        data = self.chat_json(
            prompts.SYSTEM, prompts.alternatives_prompt(req.profile, req.product, passages, choices)
        )
        if choices:
            for a in data.get("alternatives") or []:
                if isinstance(a, dict):
                    n = a.get("number")
                    found = type(n) is int and 1 <= n <= len(choices)
                    a["name"] = choices[n - 1] if found else ""
                    a["why"] = swaps.why(possible[n - 1], lang) if found else ""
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
            and not guardrails.forbidden_suggestions(idea.name, [], req.profile.diets)
            and not guardrails.mentions_medication(f"{idea.name} {idea.why}")
            and not guardrails.other_script(idea.why)
        ]
        safe = list({idea.name: idea for idea in safe}.values())  # each one once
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

        # The LLM chooses among the foods this user may eat; the code sets
        # the grams and computes the calories (menu.py).
        prompt = prompts.meal_plan_prompt(
            req.profile, menu.choices(req.profile), {meal: slots for meal, (slots, _) in menu.MEALS.items()}, passages
        )
        for _ in range(3):
            data = self.chat_json(prompts.SYSTEM, prompt, temperature=0.8)
            meals = menu.build(data, req.profile, req.targets)
            # The choices are already filtered; the plan is still read again
            # with the word lists, and made again if a food slipped through.
            every_food = " , ".join(food for meal in meals for food in meal.foods)
            if not guardrails.forbidden_in(every_food, req.profile.allergies, req.profile.diets):
                break
        else:
            return MealPlanResponse(status="unsafe", text=guardrails.message("unsafe", lang))
        # The menu follows the first passages, cited or not by the model.
        sources = guardrails.cited_sources(data.get("sources"), passages) or guardrails.cited_sources([1], passages)
        title = _text(data.get("title"))
        if guardrails.mentions_medication(title) or guardrails.forbidden_in(
            title, req.profile.allergies, req.profile.diets
        ):
            title = ""
        return MealPlanResponse(status="ok", text="", title=title, meals=meals, sources=sources)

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


# A question that names a nutrient: also search the official daily amount.
_NUTRIENT_WORDS = [
    (["sel", "salt", "sodium", "ملح", "الملح", "صوديوم"], "salt sodium intake for adults, less than 5 g of salt per day"),
    (["sucre", "sucres", "sugar", "sugars", "سكر", "السكر"],
     "free sugars intake, less than 10% of total energy, 50 g per day"),
    (["fibre", "fibres", "fiber", "ألياف", "الألياف"], "dietary fibre intake for adults, at least 25 g per day"),
    (["potassium", "بوتاسيوم", "البوتاسيوم"], "potassium intake and foods rich in potassium, fruits and vegetables"),
    (["gras", "graisse", "graisses", "fat", "fats", "دهون", "الدهون"],
     "saturated fat intake, less than 10% of total energy, unsaturated fats"),
    (["fruit", "fruits", "legume", "legumes", "vegetable", "vegetables", "فواكه", "خضر"],
     "at least 400 g of fruit and vegetables per day"),
]


_IDEA_WORDS = [
    "quoi manger", "manger quoi", "que manger", "idee", "idees", "petit dejeuner", "petit-dejeuner", "repas", "gouter",
    "diner", "dejeuner", "menu", "recette", "what can i eat", "what should i eat", "what to eat", "breakfast",
    "lunch", "dinner", "snack", "meal", "suggest",
]


def _wants_ideas(question: str) -> bool:
    """"Quoi manger ce soir ?", "une idée de goûter"."""
    return guardrails.contains_any(guardrails.normalize(question), _IDEA_WORDS)


def _nutrient_queries(question: str) -> list[str]:
    normalized = guardrails.normalize(question)
    return [query for words, query in _NUTRIENT_WORDS if guardrails.contains_any(normalized, words)][:2]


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
    for p in products:
        facts += [f"{key} {value}" for key, value in p.per_100g.items() if value is not None]
        facts.append(f"100 g ; {p.serving_size} ; scores {p.general_score} {p.personal_score}")
    # The WHO daily limits are always known (portions.py).
    facts += [f"{limit} g a day, {ideal or limit} g a day" for _, limit, ideal, _ in LIMITS.values()]
    return " ; ".join([*(p.text for p in passages), *facts])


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


# Words found in many product names: alone, they don't name a product
# ("quels fruits manger ?" is not about a scanned "jus de fruits").
_COMMON_WORDS = set(
    "fruit fruits sucre sucres lait pain chocolat jus eau huile beurre fromage yaourt biscuit biscuits cereales "
    "legumes bio nature light zero sans avec pour milk bread chocolate juice water butter cheese sugar free salt "
    "goutte taste original gout riz pates poulet viande cafe the noir blanc complet".split()
)
_SCAN_WORDS = [
    "scan", "scanne", "scannee", "scanner", "scanned", "produit", "product", "historique", "history", "mon dernier",
    "ma liste", "my list", "score", "note", "منتج", "منتجات", "مسحت", "مسح",
]


def _mentions(question: str, *names: str) -> bool:
    """True if the question names this product: one of its words (4 letters
    or more) appears in the question. "coca" finds "Coca-Cola original"."""
    words = set(re.findall(r"\w{4,}", guardrails.normalize(question))) - _COMMON_WORDS
    return any(
        word in words for name in names for word in re.findall(r"\w{4,}", guardrails.normalize(name))
    )


_SWAP_WORDS = ["place", "remplacer", "remplace", "alternative", "plutot", "instead", "replace", "swap", "بدل", "بديل",
               "blast", "blasto"]


def _short_or_swap(question: str) -> bool:
    """In a product's chat, "pourquoi 20 ?" or "quoi à la place ?" is about
    the product: no need to ask the model, which sometimes said no."""
    normalized = guardrails.normalize(question)
    return guardrails.contains_any(normalized, _SWAP_WORDS) or (
        len(normalized.split()) <= 3 and guardrails.contains_any(normalized, ["pourquoi", "why", "لماذا", "3lach"])
    )


_LAST_SCAN = re.compile(
    r"^(?:c'?est |c |)(?:quoi |quel est |what (?:is|was) |what's )?(?:mon |ma |my |le )(?:dernier|derniere|last|latest) "
    r"(?:scan|produit|product|scanned product)(?: scanne)?[ ?!.]*$|^اخر منتج|^ما هو اخر منتج"
)


def _last_scan(product: ScannedProduct, language: str) -> str:
    """The user's own list: the code reads it, no model needed."""
    name = f"{product.name} ({product.brand})" if product.brand else product.name
    general, personal = product.general_score, product.personal_score
    texts = {
        "fr": (f"Votre dernier produit scanné est {name}.", f" Score général : {general}/100", f", score personnel : {personal}/100."),
        "en": (f"Your last scanned product is {name}.", f" General score: {general}/100", f", personal score: {personal}/100."),
        "ar": (f"آخر منتج قمت بمسحه هو {name}.", f" النتيجة العامة: {general}/100", f"، النتيجة الشخصية: {personal}/100."),
    }
    first, second, third = texts.get(language, texts["fr"])
    return first + (second + third if general is not None and personal is not None else "")


_COMPARE = re.compile(r"\b(?:compar\w*|ou|or|vs|versus|entre|between|mieux|meilleur|better|difference)\b|مقارن|قارن|افضل|أفضل| او | أو ")
_HOW_MANY = re.compile(r"\b(?:combien|how many|how much|chhal|ch7al|quelle quantite)\b|(?<!\w)(?:كم|شحال)(?!\w)")
_BEST_SCAN = re.compile(
    r"\b(?:meilleur|meilleure|plus haut|best|highest)\b.{0,20}\b(?:score|note|produit|product|scan)\b"
    r"|\b(?:produits?|scans?|products?)\b.{0,30}\b(?:meilleur|meilleure|best)\b|افضل (?:نتيجة|منتج)"
)


def _best_scan(scanned: list[ScannedProduct], language: str) -> str:
    """Comparing scores is arithmetic: the model missed the ties."""
    scored = sorted((p for p in scanned if p.personal_score is not None), key=lambda p: -p.personal_score)
    if not scored:
        return guardrails.message("no_source", language)
    top = scored[0].personal_score
    names = list(dict.fromkeys(p.name for p in scored if p.personal_score == top))
    rest = ", ".join(f"{p.name} {p.personal_score}/100" for p in scored if p.personal_score != top)
    if language == "en":
        text = (f"{names[0]} has your best personal score: {top}/100." if len(names) == 1
                else f"It is a tie: {' and '.join(names)} have the same personal score, {top}/100.")
        text += f" Then: {rest}." if rest else ""
        return text + (" These scores are low: keep them for rare occasions." if top < 25 else "")
    if language == "ar":
        text = (f"أفضل نتيجة شخصية هي {names[0]}: {top}/100." if len(names) == 1
                else f"تعادل: {' و '.join(names)} لهما نفس النتيجة الشخصية {top}/100.")
        return text + (f" ثم: {rest}." if rest else "")
    text = (f"{names[0]} a votre meilleur score personnel : {top}/100." if len(names) == 1
            else f"C'est une égalité : {' et '.join(names)} ont le même score personnel, {top}/100.")
    text += f" Ensuite : {rest}." if rest else ""
    return text + (" Ces scores sont faibles : gardez ces produits pour de rares occasions." if top < 25 else "")


def _about_scans(question: str) -> bool:
    """"My last scan", "which product has the best score?"."""
    return guardrails.contains_any(guardrails.normalize(question), _SCAN_WORDS)


_FOLLOW_UP = re.compile(r"^(?:et|pourquoi|why|and|ok|mais|but|donc|alors|combien|comment|لماذا|و)\b")


def _earlier_question(req: ChatRequest) -> str:
    """The question before, when this one only makes sense with it
    ("pourquoi ?", "et le soir ?")."""
    question = guardrails.normalize(req.question).strip()
    words = question.split()
    if len(words) > 5 or not (len(words) <= 2 or _FOLLOW_UP.match(question)):
        return ""
    return next((t.text for t in reversed(req.history) if t.role == "user"), "")


# The headings of portions.py ("SUGARS:"), which the LLM sometimes copies.
_LABELS = re.compile(r"\b(?:" + "|".join(v[0].upper() for v in LIMITS.values()) + r")\s*:\s*")


def _text(value: object) -> str:
    """A text value of the LLM answer, without passage markers like "[1]"
    (the sources are shown apart, under the answer) and copied headings."""
    if not isinstance(value, str):
        return ""
    text = re.sub(r"\s*\[\d+(?:\s*,\s*\d+)*\]", "", value)
    # "bon pour vous, vous, car": a word written twice.
    text = re.sub(r"\b(\w+), \1(?=,)", r"\1", _LABELS.sub("", text)).strip()
    # The answer speaks to the user, not about them.
    text = re.sub(r"\b(pour|à) (?:cet?|cette|l')\s?(?:utilisateur|utilisatrice|personne)\b", r"\1 vous", text)
    text = re.sub(r"\bfor (?:the|this) (?:user|person)\b", "for you", text)
    # "Vous ne devriez en manger rarement" says the opposite without "que".
    text = re.sub(r"\b(ne (?:devriez|devez|pouvez) (?:en |le |la )?(?:manger|consommer|boire)) (rarement|très rarement)", r"\1 que \2", text)
    text = re.sub(r"\bhypercholest[ée]rose\b", "hypercholestérolémie", text)
    text = re.sub(r"\bUn portion\b", "Une portion", text)
    text = re.sub(r"\bun portion\b", "une portion", text)
    if re.search(r"\b(vous|votre|les|est)\b", text):  # English left in a French answer
        text = re.sub(r"(?:régime |alimentation )?gluten[- ]free", "régime sans gluten", text)
        text = text.replace("régime régime", "régime")
    return text


def _texts(value: object) -> list[str]:
    if not isinstance(value, list):
        return []
    return [t for t in (_text(v) for v in value) if t]
