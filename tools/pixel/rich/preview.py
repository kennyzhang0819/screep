"""Contact sheets of a module's art, for looking at while drawing.

python -I tools/pixel/rich/preview.py MODULE out.png              every kind's first frame, large
python -I tools/pixel/rich/preview.py MODULE out.png kind,kind    every frame of those kinds, one row each
python -I tools/pixel/rich/preview.py fx:MODULE out.png [sheet]   effect sheets (MODULE is `common` for the shared ones)
Add bg=light for a white board. Needs no build first.
"""
import importlib, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw
import core, fx


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("bg=")]
    bg = (236, 236, 240) if "bg=light" in sys.argv else (46, 50, 64)
    ink = (30, 30, 40) if bg[0] > 128 else (225, 225, 235)
    name, out = args[0], args[1]
    if name.startswith("fx:"):
        name = name[3:]
        (fx if name == "common" else importlib.import_module(name)).build_fx()
        keys = args[2].split(",") if len(args) > 2 else list(fx.SHEETS)
        ims = [(k, fx.SHEETS[k][0]) for k in keys]
        z = 2
        W = min(2400, max(im.width for _, im in ims) * z + 8)
        c = Image.new("RGB", (W, sum(im.height * z + 18 for _, im in ims)), bg)
        d, y = ImageDraw.Draw(c), 0
        for k, im in ims:
            b = im.resize((im.width * z, im.height * z), 0)
            c.paste(b, (4, y + 14), b)
            d.text((4, y + 2), k, fill=ink)
            y += b.height + 18
        c.save(out)
        return
    importlib.import_module(name).build()
    P = core.PACK.kinds
    if len(args) > 2:
        z, rows = 2, [(k, P[k]) for k in args[2].split(",")]
        c = Image.new("RGB", (max(len(r["frames"]) * r["info"]["cell"] for _, r in rows) * z + 90, sum(r["info"]["cell"] for _, r in rows) * z), bg)
        d, y = ImageDraw.Draw(c), 0
        for k, r in rows:
            b = r["sheet"].resize((r["sheet"].width * z, r["sheet"].height * z), 0)
            c.paste(b, (90, y), b)
            d.text((4, y + b.height // 2), k, fill=ink)
            y += b.height
    else:
        z = 5
        s = max(max(q["frames"][0].getbbox()[2] - q["frames"][0].getbbox()[0], q["frames"][0].getbbox()[3] - q["frames"][0].getbbox()[1]) for q in P.values()) + 4
        cols = max(1, min(len(P), 1600 // (s * z)))
        c = Image.new("RGB", (cols * s * z, -(-len(P) // cols) * (s * z + 16)), bg)
        d = ImageDraw.Draw(c)
        for i, (k, q) in enumerate(P.items()):
            f = q["frames"][0]
            f = f.crop(f.getbbox()).resize([v * z for v in f.crop(f.getbbox()).size], 0)
            x, y = i % cols * s * z, i // cols * (s * z + 16)
            c.paste(f, (x + (s * z - f.width) // 2, y + s * z - f.height), f)
            d.text((x + 6, y + s * z + 2), k, fill=ink)
    c.save(out)
    print(out, c.size)


main()
