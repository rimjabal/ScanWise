"""ScanWise AI server: a RAG pipeline (retrieval + local LLM + guardrails).

Flow of every request (see the architecture figure in the cahier des charges):
    1. API (main.py)          receives the question, the health profile, the product
    2. Retrieval              finds the passages of the knowledge base (knowledge_base.py)
    3. Local LLM              writes the answer from those passages only (ollama_client.py)
    4. Guardrails             sources required, refusals, allergies re-checked (guardrails.py)
pipeline.py connects the four steps.
"""
