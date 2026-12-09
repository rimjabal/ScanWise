# -*- coding: utf-8 -*-
"""Regenerate every diagram in EMSI course UML style (29 diagrams).

Usage: python docs/conception/generate_coo_style.py [filter]

Output: docs/conception/coo_style/<NAME>.png + <NAME>.svg
Includes all sequences (10), all activities (5) and the 14 other core diagrams.
"""

from __future__ import annotations

import sys
from pathlib import Path

from diagrams_a import DIAGRAMS_A
from diagrams_b import DIAGRAMS_B
from diagrams_c import DIAGRAMS_C

ROOT = Path(__file__).resolve().parent
OUT = ROOT / "coo_style"

DIAGRAMS = {**DIAGRAMS_A, **DIAGRAMS_B, **DIAGRAMS_C}


def main() -> int:
    only = sys.argv[1:] or None
    failed: list[str] = []
    made = 0
    for name, builder in DIAGRAMS.items():
        if only and not any(part in name for part in only):
            continue
        try:
            canvas = builder()
            png = canvas.save(OUT, name)
            made += 1
            print(f"OK   {name} -> {png.name}")
        except Exception as exc:  # noqa: BLE001 - report and continue
            failed.append(name)
            print(f"FAIL {name}: {exc}")
    print(f"\n{len(DIAGRAMS)} sources, {made} rendus, {len(failed)} échecs.")
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
