"""Asks the user-style questions (user_questions.py) and prints every answer.

    .venv\\Scripts\\python.exe eval\\run_users.py [server address] [first] [last]
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from questions import ALWAYS_NONE  # noqa: E402,F401  (used by problems())
from run_eval import api_key, post, problems  # noqa: E402
from user_questions import USER_CASES  # noqa: E402


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8")
    url = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:8000"
    key, bad, total = api_key(), 0, 0.0
    first, last = (int(a) for a in sys.argv[2:4]) if len(sys.argv) > 3 else (1, len(USER_CASES))
    cases = USER_CASES[first - 1:last]
    for case in cases:
        answer, seconds = post(url, key, case["path"], case["body"])
        found = problems(case, answer)
        bad += bool(found)
        total += seconds
        print(f"{'BAD' if found else 'OK '} {seconds:4.1f}s  {case['name']}  {'; '.join(found)}")
        titles = ", ".join(s["title"][:40] for s in answer.get("sources", []))
        print(f"      [{answer.get('status')}] {answer.get('text', '')}  <{titles}>", flush=True)
    print(f"\nTOTAL: {len(cases) - bad}/{len(cases)}, average {total / len(cases):.1f}s")


if __name__ == "__main__":
    main()
