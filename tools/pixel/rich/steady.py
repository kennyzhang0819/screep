"""Says whose art changes from frame to frame: a part should keep its size, number and colours, and only move.

python -I tools/pixel/rich/steady.py [kind,kind]    the built kinds, the least steady first (all, or those named)

For the worst frame of every animation against `idle`: how much of the colours they share, and its area in parts of
idle's. It only points at what to look at (preview.py): a flash, an explosion or a body gone underground scores low too.
"""
import glob, json, os, sys
from collections import Counter
from PIL import Image

ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "art", "rich")


def frames(kind, info):
    """Colours and area of every frame, by animation."""
    sheet, c, out = Image.open(os.path.join(ART, kind + "_sheet.png")).convert("RGBA"), info["cell"], {}
    for name, (at, n) in info["anims"].items():
        for i in range(at, at + n):
            b = sheet.crop((i * c, 0, i * c + c, c)).tobytes()
            px = [b[q:q + 3] for q in range(0, len(b), 4) if b[q + 3]]
            out.setdefault(name, []).append((Counter(px), len(px)))
    return out


def worst(all_):
    rest = sum((c for c, _ in all_["idle"]), Counter())
    whole, area = sum(rest.values()), sum(n for _, n in all_["idle"]) / len(all_["idle"])
    out = []
    for name, figs in all_.items():
        for i, (c, n) in enumerate(figs):
            out.append((sum(min(c[q] / max(1, n), rest[q] / whole) for q in c), n / area, "%s %d" % (name, i)))
    return sorted(out)


def main():
    named = sys.argv[1].split(",") if len(sys.argv) > 1 else None
    rows = []
    for f in glob.glob(os.path.join(ART, "*.json")):
        for kind, info in json.load(open(f)).items():
            if "anims" in info and len(info["anims"]) > 1 and (not named or kind in named):
                rows.append((worst(frames(kind, info)), kind))
    for w, kind in sorted(rows):
        seen, best = set(), []
        for same, area, at in w:
            name = at.split()[0].split("@")[0]
            if name not in seen:
                seen.add(name)
                best.append("%s: colours %d%%, area %d%%" % (at, 100 * same, 100 * area))
        print("%-24s %s" % (kind, "; ".join(best[:4])))


main()
