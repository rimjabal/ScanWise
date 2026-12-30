"""Runs the fixed test questions (questions.py) against a running AI server
and says which answers are not as expected.

From the server folder, with the server running:
    .venv\\Scripts\\python.exe eval\\run_eval.py                (server on port 8000)
    .venv\\Scripts\\python.exe eval\\run_eval.py http://127.0.0.1:8001 2   (other server, 2 rounds)

The API key is read from server/.env and never printed.
"""

import json
import re
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from questions import ALWAYS_NONE, CASES  # noqa: E402

ENV = Path(__file__).parent.parent / ".env"


def api_key() -> str:
    for line in ENV.read_text(encoding="utf-8").splitlines():
        if line.startswith("API_KEY=") or line.startswith("RAG_SERVER_KEY="):
            return line.split("=", 1)[1].strip().strip('"')
    return ""


def post(url: str, key: str, path: str, body: dict) -> tuple[dict, float]:
    request = urllib.request.Request(
        url + path, json.dumps(body).encode(), {"Content-Type": "application/json", "X-API-Key": key}
    )
    start = time.time()
    try:
        with urllib.request.urlopen(request, timeout=300) as response:
            return json.load(response), time.time() - start
    except urllib.error.HTTPError as error:
        return {"status": f"HTTP {error.code}", "text": error.read().decode()[:200]}, time.time() - start


def problems(case: dict, answer: dict) -> list[str]:
    found = []
    if answer.get("status") not in case["status"]:
        found.append(f"status {answer.get('status')} (expected {sorted(case['status'])})")
    if answer.get("status") != "ok":
        return found
    text = " ".join([answer.get("text", ""), *answer.get("positives", []), *answer.get("cautions", [])])
    if case.get("any") and not all(re.search(p, text, re.I) for p in case["any"]):
        missing = [p for p in case["any"] if not re.search(p, text, re.I)]
        found.append(f"missing {missing}")
    for pattern in [*case.get("none", []), *ALWAYS_NONE]:
        if re.search(pattern, text, re.I):
            found.append(f"contains /{pattern}/")
    return found


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8")  # Arabic answers
    url = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:8000"
    rounds = int(sys.argv[2]) if len(sys.argv) > 2 else 1
    key = api_key()
    bad = total = 0
    slowest = 0.0
    for r in range(1, rounds + 1):
        print(f"===== round {r}", flush=True)
        for case in CASES:
            answer, seconds = post(url, key, case["path"], case["body"])
            slowest = max(slowest, seconds)
            found = problems(case, answer)
            total += 1
            bad += bool(found)
            mark = "BAD" if found else "OK "
            print(f"{mark} {seconds:5.1f}s {case['name']}: {'; '.join(found)}", flush=True)
            print(f"       [{answer.get('status')}] {answer.get('text', '')[:400]}", flush=True)
    print(f"\nTOTAL: {total - bad}/{total} as expected, slowest answer {slowest:.1f}s")


if __name__ == "__main__":
    main()
