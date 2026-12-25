"""Older drawings taken into a commander's army: redressed in its materials, under its name. See docs/missions/commanders.md."""
from core import PACK
import sizes


def centred(made, n, cx):
    """Frames moved so that column `cx` of the drawing, the middle of its feet, is the middle of a canvas of n: a body stands
    over its own shadow. Takes and gives (frames, tip, more)."""
    A, tip, m = made
    dx = round((n - 1) / 2.0 - cx)
    done = set()
    for f in (f for figs in A.values() for f in figs):
        if id(f) not in done:
            done.add(id(f))
            f.shift(dx, 0)
    go = lambda p: (p[0] + dx, p[1])
    return A, go(tip), {k: [go(p) for p in v] if k == "tips" else go(v) if k.endswith("tip") else v for k, v in m.items()}


def borrowed(army, wanted, wear, build):
    """Runs a module's `build` and keeps only the kinds wanted, as `<army>_<kind>`, with every ramp in `wear` turned into
    the army's own. `wear` may be a dict for each kind, with "" for the rest."""
    real = PACK.add

    def add(kind, n, cell, anims, tip=(0, 0), **meta):
        if kind not in wanted:
            return
        name = army + "_" + kind
        sizes.SIZE[name], part = sizes.size(kind), sizes.PART.get(kind)
        if part:
            sizes.PART[name] = part
        PACK.dress = {**wear[""], **wear.get(kind, {})} if "" in wear else wear
        real(name, n, cell, anims, tip, **meta)
        PACK.kinds[kind] = PACK.kinds[name]  # a module may add to what it just drew
    PACK.add = add
    try:
        build()
    finally:
        del PACK.add
        for kind in wanted:
            PACK.kinds.pop(kind, None)
        PACK.dress = {}
