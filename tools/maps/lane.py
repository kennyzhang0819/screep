"""The land of a match and the shorter one of a round: one straight deck each.
Run: python3 -I tools/maps/lane.py (writes art/rich/maps/ and data/missions/maps/)

Both halves are the same, seen in a mirror. A gold line across the deck shows how far each side builds, and is read with
the size of the walk from data/missions/<name>.json.
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from terrain import *

SIZES = {"lane": (168, 19), "arena": (46, 15)}


def lay(size):
    L = Land(size)
    L.deck(L.block(1, 1, size[0] - 1, size[1] - 1, 1), 0)
    return L


def line(p, x):
    """Where a side's ground ends: a gold strip between two dark ones, over the whole deck."""
    L = p.L
    at = int(L.px((x, 0))[0])
    for dx in range(-3, 3):
        on = L.walk[:, at + dx]
        k = L.yy[:, 0][on]
        p.img[on, at + dx] = WALL[0] if dx in (-3, 2) else np.where(((k // 2) % 2 == 0)[:, None], GOLD[2], GOLD[1])


if __name__ == "__main__":
    for name, size in SIZES.items():
        plan = json.load(open(os.path.join(ROOT, "data", "missions", name + ".json")))
        L = lay(size)
        L.settle()
        grid = L.cells()
        p = Paint(L)
        p.plates()
        p.edges()
        p.walls()
        p.light()
        for x in (plan["line"], size[0] - plan["line"]):
            line(p, x)
        if name == "lane":
            p.stop(size[0] / 2, size[1] / 2)
        L.save(name, p.finish())
        print("%s: cells to walk on %d" % (name, (grid >= 0).sum()))
