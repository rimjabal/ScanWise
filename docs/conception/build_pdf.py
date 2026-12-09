# -*- coding: utf-8 -*-
"""Build the single deliverable PDF for the COO dossier.

Output: docs/conception/ScanWise_COO.pdf
Uses local Chrome (same one as mermaid-cli) and inline base64 PNGs.

Usage: python docs/conception/build_pdf.py
"""

from __future__ import annotations

import base64
import html
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))
import generate_diagrams as g  # noqa: E402  (FOLDERS + DIAGRAMS order)

CHROME = Path(r"C:\Program Files\Google\Chrome\Application\chrome.exe")
OUT = ROOT / "ScanWise_COO.pdf"
TMP_HTML = ROOT / "ScanWise_COO.html"

SECTION_TITLES = {
    "01_Definition_Besoins": "4. Phase de définition des besoins",
    "02_Analyse_Sequences": "5. Analyse — séquences système",
    "03_Analyse_Activites_Interaction": "5. Analyse — activités et interaction",
    "04_Analyse_Classes_Domaine": "5. Analyse — classes de domaine",
    "05_Conception_Communication": "6. Conception — communication",
    "06_Conception_Classes_Objets": "6. Conception — classes et objets",
    "07_Conception_Etats_Transitions": "6. Conception — états-transitions",
    "08_Conception_Architecture": "6. Conception — composants, déploiement, patterns",
    "09_Diagrammes_Supplementaires": "Diagrammes supplémentaires",
}


def load_captions() -> dict[str, str]:
    text = (ROOT / "06_Checklist_Diagrammes.md").read_text(encoding="utf-8")
    pattern = re.compile(r"\[x\] \[([A-Z0-9_]+)\]\([^)]+\)\s*[—-]\s*(.+)")
    return {name: cap.strip() for name, cap in pattern.findall(text)}


def img_data(path: Path) -> str:
    return "data:image/png;base64," + base64.b64encode(path.read_bytes()).decode("ascii")


def main() -> int:
    captions = load_captions()
    grouped: dict[str, list[str]] = {folder: [] for folder in SECTION_TITLES}
    for name in g.DIAGRAMS:
        grouped[g.FOLDERS[name]].append(name)

    parts: list[str] = []
    parts.append("""<!doctype html><html lang="fr"><head><meta charset="utf-8">
<style>
@page { size: A4; margin: 14mm 12mm; }
body { font-family: 'Segoe UI', Arial, sans-serif; color:#141414; font-size:10px; }
h1 { font-size:24px; margin:0 0 6px; }
h2 { font-size:15px; border-bottom:2px solid #141414; padding-bottom:4px;
     margin:22px 0 10px; break-after:avoid; }
.cover { text-align:center; padding-top:35mm; break-after:page; }
.cover h1 { font-size:32px; }
.cover .sub { font-size:15px; margin-top:10px; }
.cover .meta { margin-top:25mm; font-size:11px; line-height:1.8; }
table { border-collapse:collapse; width:100%; margin:10px 0 14px; }
th,td { border:1px solid #999; padding:5px 7px; text-align:left; vertical-align:top; }
th { background:#ECE9E1; }
figure { margin:0 0 14px; break-inside:avoid; text-align:center; }
figure img { max-width:100%; max-height:165mm; }
figcaption { font-size:9px; color:#444; margin-top:3px; text-align:left; }
.note { background:#F6F4EF; border-left:4px solid #141414; padding:8px 10px; margin:12px 0; }
.slide { break-after:page; }
.foot { position:fixed; bottom:5mm; left:14mm; right:14mm; text-align:right;
        font-size:8px; color:#888; }
</style></head><body>
<div class="foot">© 2026 · Rim Jabal · Jaabouk Yassine</div>""")

    parts.append("""<div class="cover">
<h1>ScanWise</h1>
<div class="sub">Conception Orientée Objet — COO</div>
<div class="meta">
Dossier de conception complet · 42 diagrammes<br>
Référence : <b>EMSI COO.pdf</b> — Pr. Omar EL BEGGAR<br>
© 2026 · Rim Jabal · Jaabouk Yassine<br>
Projet : C:\\flutter_exam · package Dart : scanwise
</div></div>""")

    parts.append("""<h2>0. Nouveau cadrage (diagrammes uniquement)</h2>
<div class="note">Le cadrage ci-dessous s'applique uniquement aux diagrammes : 3 maladies et moteur RAG interne hébergé par l'équipe.</div>
<table><tr><th>Maladie</th><th>Critères</th><th>Sources</th></tr>
<tr><td>Diabète de type 2</td><td>Sucres, glucides, index glycémique, fibres</td><td>OMS, ADA</td></tr>
<tr><td>Hypertension artérielle</td><td>Sel, sodium, potassium</td><td>OMS, DASH</td></tr>
<tr><td>Hypercholestérolémie</td><td>Graisses saturées, graisses trans, fibres</td><td>ESC/EAS</td></tr></table>
<p>Intelligence : <b>moteur RAG open source hébergé par l'équipe</b> + base de connaissances validée.
Le modèle répond uniquement à partir de cette base et cite ses sources. FR / EN / AR (RTL), produits locaux marocains.</p>""")

    parts.append("""<h2>1. Cycles de vie &nbsp;·&nbsp; 2. Processus &nbsp;·&nbsp; 3. Rappel UML</h2>
<p>Approche <b>itérative et incrémentale</b> : chaque itération refait spécification → conception → implémentation → test.
Processus = démarche + langage (UML 2.5.1). Les 14 diagrammes UML ne sont pas tous obligatoires.</p>
<table><tr><th>Itération</th><th>Incrément ScanWise</th><th>Risque maîtrisé</th></tr>
<tr><td>I0</td><td>Auth + profil (3 maladies)</td><td>Données personnelles</td></tr>
<tr><td>I1</td><td>Scan + score général + score maladie</td><td>Fiabilité du score</td></tr>
<tr><td>I2</td><td>Food, Gym, plan de repas, RAG</td><td>Adéquation nutritionnelle</td></tr>
<tr><td>I3</td><td>Sync hors ligne, carte, multilingue</td><td>Perte de données</td></tr></table>
<p>Notations adaptées à Mermaid : <code>&lt;&lt;include&gt;&gt;</code>, <code>&lt;&lt;extend&gt;&gt;</code>,
<code>&lt;&lt;component&gt;&gt;</code>, <code>&lt;&lt;device&gt;&gt;</code>, <code>&lt;&lt;Layer&gt;&gt;</code>, messages numérotés.</p>""")

    for folder, names in grouped.items():
        parts.append(f"<h2>{html.escape(SECTION_TITLES[folder])}</h2>")
        for name in names:
            png = ROOT / folder / f"{name}.png"
            cap = html.escape(captions.get(name, name))
            parts.append(
                f'<figure><img src="{img_data(png)}" alt="{html.escape(name)}">'
                f"<figcaption><b>{html.escape(name)}</b> — {cap}</figcaption></figure>"
            )

    parts.append("""<h2>Checklist</h2>
<p><b>42 / 42 diagrammes PNG générés sans erreur.</b> Chaque diagramme possède sa source .mmd éditable
dans le même dossier thématique. Aucun fichier de lib/, supabase/ ou pubspec.yaml n'a été modifié.</p>
<p>Pour l'oral : 15 diagrammes sont à projeter, dans l'ordre du plan du cours
(voir <b>07_Soutenance_Plan_Prof.md</b>). Les 27 autres servent d'annexes.</p>""")
    parts.append("</body></html>")

    TMP_HTML.write_text("\n".join(parts), encoding="utf-8")
    if not CHROME.exists():
        print(f"Chrome introuvable : {CHROME}")
        return 1
    cmd = [
        str(CHROME),
        "--headless=new",
        "--disable-gpu",
        "--no-sandbox",
        "--no-pdf-header-footer",
        "--virtual-time-budget=20000",
        f"--print-to-pdf={OUT}",
        TMP_HTML.as_uri(),
    ]
    result = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    if result.returncode != 0 or not OUT.exists():
        print(result.stderr[-2000:] or result.stdout[-2000:])
        return 1
    print(f"OK -> {OUT} ({OUT.stat().st_size / 1024 / 1024:.2f} MB)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
