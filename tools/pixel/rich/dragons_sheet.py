"""The dragons of the inferno beside units there are, for the owner to judge: docs/images/dragons.png. Nothing of this is in the game yet.

python -I tools/pixel/rich/dragons_sheet.py [out.png]
"""
import importlib, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from PIL import Image, ImageDraw
import dragon_brush as D, dragon_shapes as S

ROOT = os.path.join(HERE, "..", "..", "..")
ART = os.path.join(ROOT, "art", "rich")
MADE = {"Whelp": ("dragon_whelp", "draw"), "Drake": ("dragon_drake", "drake"), "Horned Drake": ("dragon_drake", "horned"), "Wyvern": ("dragon_wyvern", "draw"),
        "Egg Nest": ("dragon_nest", "nest"), "Egg Nest, broken": ("dragon_nest", "broken"), "Boss, heavy": ("dragon_bull", "draw"), "Boss, lean": ("dragon_lean", "draw")}
ROWS = [["Boss, heavy", "Boss, lean"], ["guard", "wolf", "Whelp", "Drake", "Horned Drake"], ["Wyvern", "Egg Nest", "Egg Nest, broken"], ["bat", "titan", "dragon"]]
WIDE = 460  # art pixels


def still(name):
    if name in MADE:
        m, fn = MADE[name]
        return D.finish(getattr(importlib.import_module(m), fn)())
    im = Image.open(os.path.join(ART, name + ".png")).convert("RGBA")
    return im.crop(im.getbbox())


def ground(w, h, y=0):
    """A piece of the arena's floor, without the ring in its middle."""
    fl = Image.open(os.path.join(ART, "maps", "arena_inferno.png")).convert("RGBA")
    out, t = Image.new("RGBA", (w, h)), fl.crop((290, 300, 750, 380 + 260)).crop((0, 0, 230, 340))
    for i in range(0, w, 230):
        for j in range(-(y % 340), h, 340):
            out.paste(t, (i, j))
    return out


def row(names, wide, z, y=0, label=True):
    ims = [still(n) for n in names]
    h, gap = max(i.height for i in ims) + 14, max(4, (wide - sum(i.width for i in ims)) // (len(ims) + 1))
    g, x, at = ground(wide, h, y), gap, []
    for n, im in zip(names, ims):
        g.alpha_composite(im, (x, h - 10 - im.height))
        at.append((n, x))
        x += im.width + gap
    g = g.resize((wide * z, h * z), 0)
    for n, x in at if label else ():
        ImageDraw.Draw(g).text((x * z, (h - 8) * z), n, fill=(214, 206, 196), font_size=16)
    return g


def shapes(fns, chosen, wide, z):
    sets, x, y, tall, out = [f() for f in fns], 6, 0, 0, []
    for f, s in zip(fns, sets):
        x0, x1, y0, y1 = min(p[0] for p in s), max(p[0] for p in s), min(p[1] for p in s), max(p[1] for p in s)
        if x + x1 - x0 > wide:
            x, y, tall = 6, y + tall + 14, 0
        out.append((f, s, x - x0, y + 4 - y0, x, y, x1 - x0, y1 - y0))
        tall, x = max(tall, y1 - y0), x + x1 - x0 + 14
    im = Image.new("RGBA", (wide, y + tall + 14), (150, 146, 150, 255))
    for f, s, dx, dy, *_ in out:
        for a, b in s:
            im.putpixel((a + dx, b + dy), (24, 22, 30, 255))
    im = im.resize((im.width * z, im.height * z), 0)
    for f, s, dx, dy, x, y, w, h in out:
        if f in chosen:
            ImageDraw.Draw(im).rectangle((x * z - 6, y * z + 4, (x + w) * z + 6, (y + h + 7) * z + 4), outline=(200, 110, 30), width=3)
    return im


def main():
    big = [row(r, WIDE, 4, 90 * i) for i, r in enumerate(ROWS)]
    parts = big + [row(["guard", "wolf"] + ["Whelp"] * 4 + ["Drake", "Horned Drake", "Wyvern", "Egg Nest", "titan"], WIDE * 2, 2, 40, False),
                   row(["Whelp", "Boss, heavy", "Boss, lean", "guard", "wolf", "titan", "dragon"], WIDE * 2, 2, 120, False),
                   shapes(S.BOSSES, (S.boss_a, S.boss_f), WIDE * 2, 2), shapes(S.WHELPS, (S.whelp_b,), WIDE, 4)]
    page = Image.new("RGB", (WIDE * 4, sum(p.height + 8 for p in parts) - 8), (20, 18, 20))
    y = 0
    for p in parts:
        page.paste(p.convert("RGB"), (0, y))
        y += p.height + 8
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "docs", "images", "dragons.png")
    page.save(out)
    print(out, page.size)


main()
