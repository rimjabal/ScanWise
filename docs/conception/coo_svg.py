# -*- coding: utf-8 -*-
"""Tiny SVG drawing toolkit producing UML-style figures for the COO dossier.

Style follows the EMSI COO course support: white background, black strokes,
blue-grey accents, Arial/Arial Narrow lettering. No Mermaid involved.
"""

from __future__ import annotations

import html
import subprocess
from pathlib import Path

CHROME = Path(r"C:\Program Files\Google\Chrome\Application\chrome.exe")

INK = "#111111"
BLUE = "#9EB8C9"      # course blue-grey (0.62, 0.72, 0.80)
PALE = "#F4F7F9"
GREY = "#6B7280"
FONT = "Arial, Helvetica, sans-serif"


def esc(value: object) -> str:
    return html.escape(str(value), quote=True)


def wrap(text: str, max_chars: int) -> list[str]:
    words = str(text).split()
    lines: list[str] = []
    current = ""
    for word in words:
        candidate = word if not current else current + " " + word
        if len(candidate) <= max_chars or not current:
            current = candidate
        else:
            lines.append(current)
            current = word
    if current:
        lines.append(current)
    return lines


DEFS = """
<defs>
  <marker id="ar" viewBox="0 0 10 10" refX="9.5" refY="5"
          markerWidth="7" markerHeight="7" orient="auto-start-reverse">
    <path d="M0,0 L10,5 L0,10 z" fill="#111111"/>
  </marker>
  <marker id="aro" viewBox="0 0 10 10" refX="9.5" refY="5"
          markerWidth="7" markerHeight="7" orient="auto-start-reverse">
    <path d="M0,0 L10,5 L0,10" fill="none" stroke="#111111" stroke-width="1.2"/>
  </marker>
  <marker id="arblue" viewBox="0 0 10 10" refX="9.5" refY="5"
          markerWidth="7" markerHeight="7" orient="auto-start-reverse">
    <path d="M0,0 L10,5 L0,10 z" fill="#9EB8C9"/>
  </marker>
  <marker id="gen" viewBox="0 0 10 10" refX="9.5" refY="5"
          markerWidth="9" markerHeight="9" orient="auto-start-reverse">
    <path d="M0,0 L10,5 L0,10 z" fill="white" stroke="#111111"
          stroke-width="1.2"/>
  </marker>
</defs>
"""


class Canvas:
    def __init__(self, width: int, height: int, title: str = "") -> None:
        self.w = width
        self.h = height
        self.title = title
        self.parts: list[str] = []

    # ---------- primitives ----------

    def raw(self, markup: str) -> None:
        self.parts.append(markup)

    def rect(self, x: float, y: float, w: float, h: float,
             fill: str = "white", stroke: str = INK, sw: float = 1.3,
             rx: float = 0, dash: str | None = None) -> None:
        d = f' stroke-dasharray="{dash}"' if dash else ""
        self.raw(
            f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" '
            f'fill="{fill}" stroke="{stroke}" stroke-width="{sw}"{d}/>'
        )

    def ellipse(self, cx: float, cy: float, rx: float, ry: float,
                fill: str = "white", stroke: str = INK,
                sw: float = 1.3, dash: str | None = None) -> None:
        d = f' stroke-dasharray="{dash}"' if dash else ""
        self.raw(
            f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{fill}" '
            f'stroke="{stroke}" stroke-width="{sw}"{d}/>'
        )

    def circle(self, cx: float, cy: float, r: float,
               fill: str = "white", stroke: str = INK, sw: float = 1.2) -> None:
        self.raw(
            f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{fill}" '
            f'stroke="{stroke}" stroke-width="{sw}"/>'
        )

    def line(self, x1: float, y1: float, x2: float, y2: float,
             stroke: str = INK, sw: float = 1.3, dash: str | None = None,
             arrow: str | None = None) -> None:
        d = f' stroke-dasharray="{dash}"' if dash else ""
        m = f' marker-end="url(#{arrow})"' if arrow else ""
        self.raw(
            f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{stroke}" '
            f'stroke-width="{sw}"{d}{m}/>'
        )

    def poly(self, points: str, fill: str = "white", stroke: str = INK,
             sw: float = 1.3, dash: str | None = None) -> None:
        d = f' stroke-dasharray="{dash}"' if dash else ""
        self.raw(
            f'<polygon points="{points}" fill="{fill}" stroke="{stroke}" '
            f'stroke-width="{sw}"{d}/>'
        )

    def path(self, d: str, fill: str = "none", stroke: str = INK,
             sw: float = 1.3, dash: str | None = None) -> None:
        da = f' stroke-dasharray="{dash}"' if dash else ""
        self.raw(
            f'<path d="{d}" fill="{fill}" stroke="{stroke}" '
            f'stroke-width="{sw}"{da}/>'
        )

    def text(self, x: float, y: float, value: object, size: float = 12,
             bold: bool = False, anchor: str = "middle", color: str = INK,
             italic: bool = False, family: str = FONT) -> None:
        weight = "bold" if bold else "normal"
        style = "italic" if italic else "normal"
        self.raw(
            f'<text x="{x}" y="{y}" font-family="{family}" font-size="{size}" '
            f'font-weight="{weight}" font-style="{style}" fill="{color}" '
            f'text-anchor="{anchor}">{esc(value)}</text>'
        )

    def lines(self, x: float, y: float, values: list[str] | str,
              size: float = 12, leading: float = 14, bold: bool = False,
              anchor: str = "middle", color: str = INK,
              italic: bool = False) -> None:
        vals = [values] if isinstance(values, str) else values
        for i, value in enumerate(vals):
            self.text(x, y + i * leading, value, size, bold, anchor, color, italic)

    # ---------- UML building blocks ----------

    def actor(self, x: float, y: float, label: str, scale: float = 1.0) -> None:
        """Stick actor centered on (x, y); y is the middle of the figure."""
        s = scale
        head_y = y - 30 * s
        self.circle(x, head_y, 9 * s)
        self.line(x, head_y + 9 * s, x, y + 12 * s, sw=1.4)
        self.line(x - 17 * s, y - 8 * s, x + 17 * s, y - 8 * s, sw=1.4)
        self.line(x, y + 12 * s, x - 15 * s, y + 34 * s, sw=1.4)
        self.line(x, y + 12 * s, x + 15 * s, y + 34 * s, sw=1.4)
        self.lines(x, y + 52 * s, wrap(label, 22), size=11, leading=13, bold=True)

    def usecase(self, cx: float, cy: float, label: str,
                w: float = 190, h: float = 62, size: float = 11.5) -> None:
        self.ellipse(cx, cy, w / 2, h / 2)
        rows = wrap(label, max(12, int(w / (size * 0.55))))
        start = cy - (len(rows) - 1) * 7 + 4
        self.lines(cx, start, rows, size=size, leading=14)

    def boundary(self, x: float, y: float, w: float, h: float,
                 label: str, dash: bool = False) -> None:
        self.rect(x, y, w, h, fill="white", dash="6,5" if dash else None, sw=1.4)
        self.rect(x, y, w, 26, fill=PALE, sw=1.0)
        self.rect(x, y, w, 26, fill="none", sw=0)
        self.text(x + w / 2, y + 18, label, size=12.5, bold=True)

    def note(self, x: float, y: float, w: float, h: float,
             values: list[str] | str) -> None:
        fold = 14
        self.path(
            f'M{x},{y} L{x+w-fold},{y} L{x+w},{y+fold} L{x+w},{y+h} '
            f'L{x},{y+h} Z', fill="#FFFDF5", sw=1.2
        )
        self.line(x + w - fold, y, x + w - fold, y + fold, sw=1.1)
        self.line(x + w - fold, y + fold, x + w, y + fold, sw=1.1)
        vals = [values] if isinstance(values, str) else values
        self.lines(x + 10, y + 22, vals, size=10.5, leading=14, anchor="start")

    def class_box(self, x: float, y: float, w: float, h: float, name: str,
                  attrs: list[str] | None = None, methods: list[str] | None = None,
                  stereo: str | None = None, size: float = 11) -> None:
        attrs = attrs or []
        methods = methods or []
        self.rect(x, y, w, h, fill="white", sw=1.3)
        top = 22 if stereo else 20
        if stereo:
            self.rect(x, y, w, 18, fill=PALE, sw=1.0)
            self.text(x + w / 2, y + 13, f"<<{stereo}>>", size=9.5, italic=True)
        self.rect(x, y + (18 if stereo else 0), w, top, fill="none", sw=1.0)
        self.text(x + w / 2, y + (18 if stereo else 0) + 15, name,
                  size=size, bold=True)
        ay = y + (18 if stereo else 0) + top + 15
        for attr in attrs:
            self.text(x + 8, ay, attr, size=9.5, anchor="start")
            ay += 13
        if methods:
            my = ay + 4
            self.line(x, my - 10, x + w, my - 10, sw=1.0)
            for method in methods:
                self.text(x + 8, my + 4, method, size=9.5, anchor="start")
                my += 13

    def object_box(self, x: float, y: float, w: float, h: float, name: str,
                   values: list[str]) -> None:
        self.rect(x, y, w, h, fill="white", sw=1.3)
        self.text(x + w / 2, y + 16, name, size=11, bold=True)
        self.line(x + 12, y + 19, x + w - 12, y + 19, sw=1.0)
        vy = y + 34
        for value in values:
            self.text(x + 8, vy, value, size=9.5, anchor="start")
            vy += 13

    def component(self, x: float, y: float, w: float, h: float,
                  label: str, size: float = 11) -> None:
        self.rect(x + 12, y, w - 12, h, fill="white", sw=1.3)
        self.rect(x, y + 14, 30, 16, fill="white", sw=1.2)
        self.rect(x + 30, y + 14, 10, 16, fill="white", sw=1.2)
        self.lines(x + 12 + (w - 12) / 2, y + h / 2 + 4,
                   wrap(label, max(12, int(w / 6))), size=size, leading=13,
                   bold=True)

    def node(self, x: float, y: float, w: float, h: float,
             label: str, depth: float = 16) -> None:
        """3D deployment node."""
        self.poly(
            f"{x},{y} {x+w},{y} {x+w+depth},{y-depth} "
            f"{x+depth},{y-depth}", fill=PALE, sw=1.3
        )
        self.poly(
            f"{x},{y} {x+depth},{y-depth} {x+depth},{y+h-depth} "
            f"{x},{y+h}", fill="white", sw=1.3
        )
        self.rect(x + depth, y - depth, w, h, fill="white", sw=1.3)
        self.text(x + depth + w / 2, y - depth + 20, label,
                  size=11.5, bold=True)

    def package(self, x: float, y: float, w: float, h: float,
                label: str) -> None:
        self.path(
            f'M{x},{y} L{x+70},{y} L{x+82},{y+14} L{x+w},{y+14} '
            f'L{x+w},{y+h} L{x},{y+h} Z', fill=PALE, sw=1.3
        )
        self.text(x + 12, y + 36, label, size=11, bold=True, anchor="start")

    def lifeline(self, x: float, top: float, bottom: float,
                 name: str, width: float = 120) -> None:
        """UML lifeline: an anonymous instance is labelled ``:Class``."""
        label = name.replace("\n", " ")
        if not label.startswith(":"):
            label = ":" + label
        rows = wrap(label, 17)
        self.rect(x - width / 2, top, width, 36, fill=PALE, sw=1.2)
        start = top + 23 - (len(rows) - 1) * 7
        self.lines(x, start, rows, size=10, bold=True, leading=14)
        self.line(x, top + 36, x, bottom, dash="5,5", sw=1.1)

    def message(self, x1: float, x2: float, y: float, label: str,
                dashed: bool = False, reply: bool = False,
                size: float = 9.5, anchor_x: float | None = None) -> None:
        arrow = "aro" if dashed or reply else "ar"
        self.line(x1, y, x2, y, dash="6,4" if dashed else None,
                  arrow=arrow, sw=1.2)
        mid = (x1 + x2) / 2 if anchor_x is None else anchor_x
        self.text(mid, y - 6, label, size=size, bold=False)

    def activation(self, x: float, y: float, h: float, w: float = 11) -> None:
        self.rect(x - w / 2, y, w, h, fill=PALE, sw=1.0)

    def frame(self, x: float, y: float, w: float, h: float,
              label: str) -> None:
        self.rect(x, y, w, h, fill="none", stroke=GREY, sw=1.1, dash="6,4")
        self.rect(x, y, 62, 18, fill="white", stroke=GREY, sw=1.0)
        self.text(x + 31, y + 13, label, size=9.5, bold=True, color=GREY)

    def rounded(self, x: float, y: float, w: float, h: float,
                label: str, fill: str = "white", size: float = 10.5) -> None:
        self.rect(x, y, w, h, fill=fill, rx=14, sw=1.3)
        self.lines(x + w / 2, y + h / 2 + 4 - (len(wrap(label, 26)) - 1) * 7,
                   wrap(label, 26), size=size, leading=14)

    def diamond(self, cx: float, cy: float, w: float, h: float,
                label: str, size: float = 10) -> None:
        self.poly(
            f"{cx},{cy-h/2} {cx+w/2},{cy} {cx},{cy+h/2} {cx-w/2},{cy}",
            fill=PALE, sw=1.3
        )
        self.lines(cx, cy + 3 - (len(wrap(label, 18)) - 1) * 6,
                   wrap(label, 18), size=size, leading=12)

    def start_marker(self, x: float, y: float) -> None:
        self.circle(x, y, 9, fill=INK, stroke=INK)
        self.circle(x, y, 12, fill="none", stroke=INK, sw=1.0)

    def end_marker(self, x: float, y: float) -> None:
        self.circle(x, y, 11, fill="white", stroke=INK, sw=1.6)
        self.circle(x, y, 6, fill=INK, stroke=INK)

    def state(self, x: float, y: float, w: float, h: float,
              label: str) -> None:
        self.rect(x, y, w, h, fill="white", rx=12, sw=1.3)
        self.text(x + w / 2, y + h / 2 + 4, label, size=11, bold=True)

    def connector(self, x: float, y: float) -> None:
        self.circle(x, y, 4, fill=INK, stroke=INK)

    # ---------- export ----------

    def svg(self) -> str:
        head = (
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" '
            f'height="{self.h}" viewBox="0 0 {self.w} {self.h}">'
            f'<rect width="100%" height="100%" fill="white"/>{DEFS}'
        )
        if self.title:
            self.text(self.w / 2, 24, self.title, size=14, bold=True)
        return head + "".join(self.parts) + "</svg>"

    def save(self, directory: Path, name: str, scale: int = 2) -> Path:
        directory.mkdir(parents=True, exist_ok=True)
        markup = self.svg()
        svg_path = directory / f"{name}.svg"
        svg_path.write_text(markup, encoding="utf-8")
        png = directory / f"{name}.png"
        if not CHROME.exists():
            raise FileNotFoundError(f"Chrome introuvable : {CHROME}")
        cmd = [
            str(CHROME),
            "--headless=new",
            "--disable-gpu",
            "--no-sandbox",
            "--hide-scrollbars",
            "--force-device-scale-factor=" + str(scale),
            f"--window-size={self.w},{self.h}",
            f"--screenshot={png}",
            svg_path.as_uri(),
        ]
        result = subprocess.run(cmd, capture_output=True, text=True, timeout=120)
        if result.returncode != 0 or not png.exists():
            raise RuntimeError(result.stderr[-800:] or result.stdout[-800:])
        return png
