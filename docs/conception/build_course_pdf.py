# -*- coding: utf-8 -*-
"""Build the course-style deliverable containing 26 UML-style diagrams.

Output: docs/conception/ScanWise_COO_Format_Cours.pdf
Style: white background, black Arial text, blue-grey accents, one diagram per slide.
Includes every sequence (10), every activity (5) and 11 other core diagrams.

Usage: python docs/conception/build_course_pdf.py
"""

from __future__ import annotations

import base64
import html
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent
CHROME = Path(r"C:\Program Files\Google\Chrome\Application\chrome.exe")
OUT = ROOT / "ScanWise_COO_Format_Cours.pdf"
TMP_HTML = ROOT / "ScanWise_COO_Format_Cours.html"

ORDER = [
    ("ACT_00_Acteurs", "4.1 — Recensement des acteurs"),
    ("CTX_01_ContexteStatique", "4.1 — Contexte statique : exigences ↔ acteurs"),
    ("UC_00_VueGlobale", "4.2 — Cas d'utilisation : vue globale"),
    ("SEQ_01_Auth", "5.2 — Séquence système : authentification"),
    ("SEQ_02_ScanProduit", "5.2 — Séquence système : scan d'un produit"),
    ("SEQ_03_ScorePersonnalise", "5.2 — Séquence système : score personnalisé"),
    ("SEQ_04_PhotoOCR", "5.2 — Séquence système : photo des ingrédients"),
    ("SEQ_05_RechercheAliment", "5.2 — Séquence système : recherche d'un aliment"),
    ("SEQ_06_CalculGym", "5.2 — Séquence système : calcul Gym"),
    ("SEQ_07_PlanRepas", "5.2 — Séquence système : plan de repas"),
    ("SEQ_08_SyncHorsLigne", "5.2 — Séquence système : synchronisation"),
    ("SEQ_09_ChatIA", "5.2 — Séquence système : chat RAG"),
    ("SEQ_10_CarteMagasins", "5.2 — Séquence système : carte des magasins"),
    ("ACTV_01_ScanScore", "5.3 — Activité : scan et score"),
    ("ACTV_02_Authentification", "5.3 — Activité : authentification"),
    ("ACTV_03_Synchronisation", "5.3 — Activité : synchronisation"),
    ("ACTV_04_PlanRepas", "5.3 — Activité : plan de repas sûr"),
    ("IO_01_GlobalInteraction", "5.3 — Diagramme global d'interaction"),
    ("CLS_01_ClassesDomaine", "5.4 — Classes de domaine"),
    ("CMP_01_Composants", "6.1 — Composants"),
    ("DEP_01_Deploiement", "6.1 — Déploiement"),
    ("STA_01_Scan", "6.2 — États-transitions : scan"),
    ("OBJ_01_Instantane", "6.2 — Diagramme d'objets"),
    ("PKG_01_Packages", "6.2 — Packages / couches"),
    ("COM_02_CalculerScore", "6.4 — Communication : calcul du score"),
    ("PAT_01_Patterns", "6.5 — Design patterns"),
]

FOLDER = ROOT / "coo_style"


def captions() -> dict[str, str]:
    text = (ROOT / "06_Checklist_Diagrammes.md").read_text(encoding="utf-8")
    pattern = re.compile(r"\[x\] \[([A-Z0-9_]+)\]\([^)]+\)\s*[—-]\s*(.+)")
    return {n: cap.strip() for n, cap in pattern.findall(text)}


def b64(path: Path) -> str:
    return "data:image/png;base64," + base64.b64encode(path.read_bytes()).decode("ascii")


def main() -> int:
    caps = captions()
    parts = ["""<!doctype html><html lang="fr"><head><meta charset="utf-8">
<style>
@page { size: A4 landscape; margin: 12mm 14mm; }
body { font-family: Arial, Helvetica, sans-serif; color:#111; font-size:11px; margin:0; }
h1 { font-size:26px; margin:0; }
h2 { font-size:15px; margin:0 0 6px; border-bottom:2px solid #111; padding-bottom:4px; }
.slide { break-after:page; }
.cover { text-align:center; padding-top:32mm; }
.cover .sub { font-size:16px; margin-top:12px; color:#9EB8C9; }
.cover .meta { margin-top:30mm; line-height:1.9; font-size:12px; }
figure { margin:0; text-align:center; break-inside:avoid; }
figure img { max-width:100%; max-height:145mm; }
.cap { font-size:10px; color:#444; text-align:left; margin-top:4px; }
.blue { color:#9EB8C9; font-weight:bold; }
.note { background:#F4F7F9; border-left:4px solid #9EB8C9; padding:8px 12px; margin-top:10px; }
table { border-collapse:collapse; width:100%; font-size:11px; }
th,td { border:1px solid #9EB8C9; padding:5px 8px; text-align:left; }
th { background:#F4F7F9; }
.foot { position:fixed; bottom:5mm; left:14mm; right:14mm; text-align:right;
        font-size:8px; color:#9EB8C9; }
</style></head><body>
<div class="foot">© 2026 · Rim Jabal · Jaabouk Yassine</div>"""]

    parts.append("""<div class="cover slide">
<h1>ScanWise</h1>
<div class="sub">Conception Orientée Objet · Support de soutenance</div>
<div class="meta">
26 diagrammes UML — format du support EMSI COO<br>
10 séquences · 5 activités/interaction · 11 autres<br>
Référence : EMSI COO.pdf — Pr. Omar EL BEGGAR<br>
3 maladies : diabète · hypertension · cholestérol<br>
Intelligence : moteur RAG open source hébergé par l'équipe<br>
© 2026 · Rim Jabal · Jaabouk Yassine
</div></div>""")

    parts.append("""<div class="slide">
<h2>1. Cycles de vie &nbsp;·&nbsp; 2. Processus &nbsp;·&nbsp; 3. Rappel UML</h2>
<p><b>Approche itérative et incrémentale</b> : chaque itération refait
spécification → conception → implémentation → test. Processus = démarche + langage (UML 2.5.1).</p>
<table><tr><th>Itération</th><th>Incrément ScanWise</th><th>Risque maîtrisé</th></tr>
<tr><td>I0</td><td>Auth + profil (3 maladies)</td><td>Données personnelles</td></tr>
<tr><td>I1</td><td>Scan + score général + score maladie</td><td>Fiabilité du score</td></tr>
<tr><td>I2</td><td>Food, Gym, plan de repas, RAG</td><td>Adéquation nutritionnelle</td></tr>
<tr><td>I3</td><td>Sync hors ligne, carte, multilingue</td><td>Perte de données</td></tr></table>
<div class="note">Notations : &lt;&lt;include&gt;&gt;, &lt;&lt;extend&gt;&gt;, &lt;&lt;component&gt;&gt;,
&lt;&lt;device&gt;&gt;, &lt;&lt;Layer&gt;&gt;, messages numérotés. Tous les diagrammes UML ne sont pas obligatoires.</div>
</div>""")

    for name, title in ORDER:
        png = FOLDER / f"{name}.png"
        if not png.exists():
            print(f"MANQUANT {png}")
            continue
        cap = html.escape(caps.get(name, name))
        parts.append(
            f'<div class="slide"><h2>{html.escape(title)}</h2>'
            f'<figure><img src="{b64(png)}" alt="{html.escape(name)}">'
            f'<figcaption class="cap"><span class="blue">{html.escape(name)}</span> — {cap}'
            f'</figcaption></figure></div>'
        )

    parts.append("</body></html>")

    TMP_HTML.write_text("\n".join(parts), encoding="utf-8")
    if not CHROME.exists():
        print(f"Chrome introuvable : {CHROME}")
        return 1
    cmd = [
        str(CHROME), "--headless=new", "--disable-gpu", "--no-sandbox",
        "--no-pdf-header-footer", "--virtual-time-budget=25000",
        f"--print-to-pdf={OUT}", TMP_HTML.as_uri(),
    ]
    result = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    if result.returncode != 0 or not OUT.exists():
        print(result.stderr[-1500:] or result.stdout[-1500:])
        return 1
    print(f"OK -> {OUT} ({OUT.stat().st_size / 1024 / 1024:.2f} MB)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
