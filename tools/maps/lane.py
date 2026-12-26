"""The land of a match: one straight deck from base to base. Run: python3 -I tools/maps/lane.py [PICTURE.png]
(writes art/rich/maps/ and data/missions/maps/, and the whole picture where it is told to)

Both halves are the same, seen in a mirror. A gold line across the deck shows how far each side builds, and is read with
the size of the walk from data/missions/lane.json.
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from terrain import *

SIZE = (168, 19)
PLAN = json.load(open(os.path.join(ROOT, "data", "missions", "lane.json")))


def lay():
    L = Land(SIZE)
    L.deck(L.block(1, 1, SIZE[0] - 1, SIZE[1] - 1, 1), 0)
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
    L = lay()
    L.settle()
    grid = L.cells()
    p = Paint(L)
    p.plates()
    p.edges()
    p.walls()
    p.light()
    for x in (PLAN["line"], SIZE[0] - PLAN["line"]):
        line(p, x)
    p.stop(SIZE[0] / 2, SIZE[1] / 2)
    img = p.finish()
    L.save("lane", img)
    print("cells to walk on %d" % (grid >= 0).sum())
    if len(sys.argv) > 1:
        Image.fromarray(img).save(sys.argv[1])
