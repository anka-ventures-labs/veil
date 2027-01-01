#!/usr/bin/env python3
# /// script
# requires-python = ">=3.11"
# dependencies = ["fonttools==4.60.1"]
# ///
"""Draws the name of the game: "Ghost" in Noto Serif Display, its o the scope of a rifle.

    uv run tools/title.py

Writes ui/ghost.svg (title page and name card, `logo` in ui/ink.gd) and puts the
same drawing into the loading page (tools/web/shell.html), so that one turns into
the other without a jump.
"""
import re
from pathlib import Path
from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parent.parent
RING, POST = 62, 26          # how thick, in thousandths of the letter size
GROW, ROOM = 1.04, 40        # a ring looks smaller than an o; and its posts need air
OUT, IN = 1.27, .42          # the posts, from and to, in radii
DOT = 34
# Left, top, width and height of the picture from the start of the line, and the
# same in `logo` (ui/ink.gd).
BOX = (40, -780, 2764, 890)
PAPER, RED = "#fff1d2", "#e0452f"


def name() -> str:
    font = TTFont(ROOT / "fonts/NotoSerifDisplay-Regular.ttf")
    glyphs, cmap = font.getGlyphSet(), font.getBestCmap()
    x, letters, scope = 0, "", ""
    for c in "Ghost":
        g = glyphs[cmap[ord(c)]]
        if c != "o":
            pen = SVGPathPen(glyphs, ntos=lambda v: str(round(v)))
            g.draw(TransformPen(pen, (1, 0, 0, -1, x, 0)))
            letters += pen.getCommands()
            x += g.width
            continue
        b = BoundsPen(glyphs)
        g.draw(b)
        left, low, right, high = b.bounds
        cx, cy, r = round(x + (left + right) / 2 + ROOM), round(-(low + high) / 2), (high - low) / 2 * GROW
        a, z = round(r * OUT), round(r * IN)
        posts = f"M{cx - a} {cy}H{cx - z}M{cx + z} {cy}H{cx + a}M{cx} {cy - a}V{cy - z}M{cx} {cy + z}V{cy + a}"
        scope = (f'<g fill="none" stroke="{PAPER}"><circle cx="{cx}" cy="{cy}" r="{round(r - RING / 2)}" stroke-width="{RING}"/>'
                 f'<path stroke-width="{POST}" d="{posts}"/></g><circle cx="{cx}" cy="{cy}" r="{DOT}" fill="{RED}"/>')
        x += g.width + 2 * ROOM
    return f'<path fill="{PAPER}" d="{letters}"/>{scope}'


drawing = name()
view = " ".join(map(str, BOX))
(ROOT / "ui/ghost.svg").write_text(
    f'<svg xmlns="http://www.w3.org/2000/svg" width="{BOX[2] // 2}" height="{BOX[3] // 2}" viewBox="{view}">{drawing}</svg>\n')
page = ROOT / "tools/web/shell.html"
text, n = re.subn(r'<svg class="name".*?</svg>', lambda _: f'<svg class="name" viewBox="{view}" aria-hidden="true">{drawing}</svg>', page.read_text())
assert n == 1, "the loading page has no place for it"
page.write_text(text)
