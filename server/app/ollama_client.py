"""Talks to Ollama, which runs the open-source models on the team's machine.

Two models, both served by Ollama (names in .env):
  - the embedding model turns a text into a vector (a list of numbers),
    so that texts with a close meaning get close vectors;
  - the LLM writes the answer. We ask it for JSON only.

Docs: https://github.com/ollama/ollama/blob/main/docs/api.md
"""

import json

import httpx


# Ollama unloads a model after 5 idle minutes; reloading it makes the next
# answer several seconds slower. Keep both models in memory for an hour.
KEEP_ALIVE = "60m"

# Ollama cuts the START of a prompt longer than its context (4096 tokens by
# default): the passages would be lost without any error.
CONTEXT_TOKENS = 8192


class LlmError(Exception):
    """Ollama is down, too slow, or sent something we can't read."""


class OllamaClient:
    def __init__(self, base_url: str, llm_model: str, embed_model: str, timeout: float):
        # On Windows "localhost" tries IPv6 first: 2 s lost on EVERY call.
        self.base_url = base_url.replace("//localhost", "//127.0.0.1")
        self.llm_model = llm_model
        self.embed_model = embed_model
        self.timeout = timeout

    def embed(self, texts: list[str]) -> list[list[float]]:
        """One vector per text (POST /api/embed)."""
        data = self._post("/api/embed", {"model": self.embed_model, "input": texts, "keep_alive": KEEP_ALIVE})
        vectors = data.get("embeddings")
        if not isinstance(vectors, list) or len(vectors) != len(texts):
            raise LlmError("Unexpected answer from the embedding model")
        return vectors

    def chat_json(self, system: str, prompt: str, temperature: float = 0.2) -> dict:
        """Sends one prompt and returns the JSON object written by the LLM.

        temperature: 0 = always the same answer, 1 = more creative.
        """
        data = self._post(
            "/api/chat",
            {
                "model": self.llm_model,
                "messages": [
                    {"role": "system", "content": system},
                    {"role": "user", "content": prompt},
                ],
                "stream": False,
                "think": False,  # qwen3 can "think" first: too slow here
                "format": "json",  # Ollama forces a JSON answer
                "options": {"temperature": temperature, "num_ctx": CONTEXT_TOKENS},
                "keep_alive": KEEP_ALIVE,
            },
        )
        text = (data.get("message") or {}).get("content", "")
        return parse_json_object(text)

    def is_up(self) -> bool:
        """True if Ollama answers (used by GET /health)."""
        try:
            response = httpx.get(f"{self.base_url}/api/tags", timeout=3)
            return response.status_code == 200
        except httpx.HTTPError:
            return False

    def _post(self, path: str, body: dict) -> dict:
        try:
            response = httpx.post(f"{self.base_url}{path}", json=body, timeout=self.timeout)
            response.raise_for_status()
            return response.json()
        except (httpx.HTTPError, ValueError) as error:
            # We never put the user's question in the error message.
            raise LlmError(f"Ollama call {path} failed: {type(error).__name__}") from error


def parse_json_object(text: str) -> dict:
    """Keeps only the {...} part of the text, then decodes it.
    (Extra safety if the model adds text around the JSON.)"""
    start, end = text.find("{"), text.rfind("}")
    if start == -1 or end <= start:
        raise LlmError("The LLM did not answer with JSON")
    try:
        value = json.loads(text[start : end + 1])
    except json.JSONDecodeError as error:
        raise LlmError("The LLM answered with invalid JSON") from error
    if not isinstance(value, dict):
        raise LlmError("The LLM answer is not a JSON object")
    return value
