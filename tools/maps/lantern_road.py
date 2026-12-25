"""The land of the Lantern Road. Run: python3 -I tools/maps/lantern_road.py [PICTURE.png]   (writes art/rich/maps/ and
data/missions/maps/, and the whole picture where it is told to)

Four high decks stand in a row along the north: home, the chapel, its far half across a bridge, and the Wound. Before
them lie two low ones, the vale and the basin, with a gorge between and a road round the south. The rails go down, up,
over the bridge, down and up again. Every way up is the same flight of stairs, and all of them face us.
Beacons, docks and gates are read from data/missions/lantern_road.json.
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from terrain import *

SIZE = (96, 96)
RAILS = [(22.5, 20.5), (22.5, 47.5), (40.5, 47.5), (40.5, 16.5), (62.5, 16.5), (62.5, 47.5), (82.5, 47.5), (82.5, 17.5)]
PLAN = json.load(open(os.path.join(ROOT, "data", "missions", "lantern_road.json")))
HI, LO = 1, 0


def lay():
    L = Land(SIZE)
    # The low ground: vale, basin, the south road, and the necks that join them.
    L.deck(L.block(2, 31, 50, 63, 3), LO)
    L.deck(L.block(56, 31, 95, 63, 3), LO)
    L.deck(L.block(10, 69, 90, 88, 4), LO)
    for x0, x1 in ((16, 25), (37, 45), (62, 70), (81, 88)):
        L.deck(L.poly((x0, 61), (x1, 61), (x1, 71), (x0, 71)), LO)
    L.pit(L.block(8, 44, 17, 54, 2))
    L.pit(L.block(34, 74, 50, 82, 2))
    # The high ground.
    for x0, x1 in ((2, 29), (33, 50), (56, 69), (72, 95)):
        L.deck(L.block(x0, 5, x1, 32, 3), HI)
    L.deck(L.block(37, 50, 45, 55, 1), HI)  # lookouts by the first and the third beacon
    L.deck(L.block(79, 50, 87, 55, 1), HI)
    L.deck(L.block(70, 70, 86, 78, 2), HI)  # the belfry
    L.span(49, 13, 57, 20, HI)
    L.span(49, 56, 57, 60, LO)
    for x in (8.5, 22.5, 40.5, 62.5, 82.5):
        L.stairs(x, 32)
    L.stairs(41.0, 55, 4)
    L.stairs(83.0, 55, 4)
    L.stairs(78.5, 78)
    L.sores = [[*at, 13.0 if name == "wound" else 3.4] for name, at in PLAN["gates"].items()]
    return L


if __name__ == "__main__":
    L = lay()
    L.settle()
    road = rails_through(RAILS)
    grid = L.cells()
    p = Paint(L)
    p.plates()
    p.edges()
    p.walls()
    p.flights()
    p.light()
    for at in [b["dock"] for b in PLAN["beacons"]] + [RAILS[0]]:
        p.stop(*at)
    p.rails(road)
    img = p.finish()
    L.save("lantern_road", img, road)
    print("cells to walk on %d, rails %.0f tiles" % ((grid >= 0).sum(), np.linalg.norm(np.diff(road, axis=0), axis=1).sum()))
    if len(sys.argv) > 1:
        Image.fromarray(img).save(sys.argv[1])
