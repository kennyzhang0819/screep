"""Turned down (docs/act3-worlds.md). The sheets of the third act's worlds, on the floor of their arenas: docs/images/later/act3-world-<name>.png.

python -I tools/pixel/rich/later/worlds/sheets.py snow
"""
import importlib, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from brush import core, fig
from PIL import Image, ImageDraw, ImageFont

FLOOR = {"snow": ((59, 65, 76), (97, 115, 134)), "inferno": ((44, 36, 38), (70, 50, 44)), "void": ((59, 65, 76), (44, 36, 38))}
FONT = ImageFont.load_default(18)
GAP, Z, FOOT = 34, 3, 44


def built(kind):
    im = Image.open(os.path.join(core.OUT, kind + ".png")).convert("RGBA")
    return im.crop(im.getbbox())


def sheet(name):
    rows = [[(t, built(d) if isinstance(d, str) else fig(d())) for t, d in r] for r in importlib.import_module(name).ROWS]
    W = max(sum(i.width * Z + GAP for _, i in r) for r in rows) + GAP
    H = [max(i.height for _, i in r) * Z + 30 + FOOT for r in rows]
    page, y = Image.new("RGB", (W, sum(H)), FLOOR[name][0]), 0
    d = ImageDraw.Draw(page)
    for r, h in zip(rows, H):
        x, y = GAP, y + h
        d.rectangle([0, y - FOOT + 4, W, y], fill=FLOOR[name][1])
        for text, i in r:
            big = i.resize((i.width * Z, i.height * Z), 0)
            page.paste(big, (x, y - FOOT - big.height), big)
            d.text((x, y - 31), text, fill=(250, 240, 220), font=FONT)
            x += big.width + GAP
    page.save(os.path.join(core.ROOT, "docs", "images", "later", "act3-world-%s.png" % name))
    print(name, page.size)


for n in sys.argv[1:]:
    sheet(n)
