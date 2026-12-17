"""The JSON shapes the app sends and receives (checked by Pydantic).

Privacy (cahier, objective O5): the app sends only what the AI needs:
diseases, allergies, diets, language and the product. Never a name,
an email or a user id: there is simply no field for them.
"""

from typing import Literal

from pydantic import BaseModel, Field

# The three diseases of the project (cahier des charges, section 4.1).
Disease = Literal["diabetes", "hypertension", "cholesterol"]
Language = Literal["fr", "en", "ar"]

# ok        = a normal answer, with at least one source
# refused   = diagnosis, medication, dose or out-of-scope question (BF15)
# no_source = no relevant passage in the knowledge base: we say so
#             instead of inventing an answer (reliability requirement)
# unsafe    = every suggestion contained one of the user's allergens (BF16)
# off_product = in a product's chat, a question that is not about that
#             product: the app points to the general chat instead
Status = Literal["ok", "refused", "no_source", "unsafe", "off_product"]


# ------------------------------------------------------------- requests


class HealthProfile(BaseModel):
    diseases: list[Disease] = []
    # Allergen names used by the app ("peanuts", "milk"…) or free text ("kiwi").
    allergies: list[str] = []
    # "halal", "vegetarian", "vegan", "gluten_free", "lactose_intolerant".
    diets: list[str] = []
    language: Language = "fr"


class ProductData(BaseModel):
    """A scanned product, or a photographed ingredient list (only
    `ingredients` filled). The scores were computed ON THE PHONE by coded
    rules: the server only explains them, it never changes them."""

    name: str = ""
    brand: str = ""
    category: str = ""
    nutriscore: str | None = None
    serving_size: str = Field("", max_length=100)  # as written on the pack: "1 bag (30 g)"
    serving_g: float | None = Field(None, gt=0, le=2000)  # the same portion in g or ml
    per_100g: dict[str, float | None] = {}
    additives: list[str] = []
    allergens: list[str] = []
    ingredients: str = Field("", max_length=4000)
    general_score: int | None = None
    personal_score: int | None = None
    conflicts: list[str] = []


class ChatTurn(BaseModel):
    role: Literal["user", "assistant"]
    text: str = Field(max_length=2000)


class ExplainRequest(BaseModel):
    profile: HealthProfile
    product: ProductData


class ScannedProduct(BaseModel):
    """A product the user scanned before, for the general chat: what the
    app knows about it, and the last messages of that product's own chat."""

    name: str = Field("", max_length=200)
    brand: str = Field("", max_length=200)
    category: str = Field("", max_length=200)
    serving_size: str = Field("", max_length=100)
    serving_g: float | None = Field(None, gt=0, le=2000)
    per_100g: dict[str, float | None] = {}
    general_score: int | None = None
    personal_score: int | None = None
    chat: list[ChatTurn] = Field(default=[], max_length=6)


class ChatRequest(BaseModel):
    profile: HealthProfile
    question: str = Field(min_length=1, max_length=1000)
    history: list[ChatTurn] = []
    # Product chat: the product on the screen. The chat answers about it only.
    product: ProductData | None = None
    # General chat: the user's recent scans (newest first), so the user can
    # ask about them ("the yogurt I scanned yesterday").
    scanned: list[ScannedProduct] = Field(default=[], max_length=15)


class AlternativesRequest(BaseModel):
    profile: HealthProfile
    product: ProductData


class Targets(BaseModel):
    kcal: float
    protein: float
    carbs: float
    fat: float


class MealPlanRequest(BaseModel):
    profile: HealthProfile
    targets: Targets


# ------------------------------------------------------------ responses


class Source(BaseModel):
    """A reference document that the answer is based on (BF12)."""

    title: str
    organisation: str
    date: str
    url: str = ""


class AiAnswer(BaseModel):
    """Every answer has a status, a text and its sources."""

    status: Status
    text: str
    sources: list[Source] = []


class ExplainResponse(AiAnswer):
    positives: list[str] = []
    cautions: list[str] = []


class ChatResponse(AiAnswer):
    pass


class Alternative(BaseModel):
    name: str
    why: str = ""


class AlternativesResponse(AiAnswer):
    alternatives: list[Alternative] = []


class Meal(BaseModel):
    meal: Literal["breakfast", "lunch", "snack", "dinner"]
    foods: list[str]
    kcal: float = 0
    protein: float = 0
    carbs: float = 0
    fat: float = 0


class MealPlanResponse(AiAnswer):
    title: str = ""
    meals: list[Meal] = []
