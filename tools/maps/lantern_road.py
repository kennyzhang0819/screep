"""The land of the Lantern Road. Run: python3 -I tools/maps/lantern_road.py [PICTURE.png]   (writes art/rich/maps/ and
data/missions/maps/, and the whole picture where it is told to)

A base on high ground in the south-west, a vale below it, a chapel hill to the north, a river gorge with a bridge, a
low basin with an old foundry in the east, and the Wound in the north-east. Seams, beacons and docks are read from
data/missions/lantern_road.json, so the ground under them fits.
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from terrain import *

SIZE = (96, 96)
ROAD = [(25.5, 76.5), (43.5, 76.5), (53.5, 70.5), (53.5, 65.0), (49.5, 59.0), (49.5, 33.0), (56.0, 31.5), (76.0, 31.5), (78.0, 38.0),
        (78.5, 50.0), (81.5, 56.5), (87.5, 54.0), (89.5, 47.0), (89.5, 25.0), (84.5, 16.0)]
PLAN = json.load(open(os.path.join(ROOT, "data", "missions", "lantern_road.json")))


def lay():
    L = Land(SIZE, seed=11)
    n1, n2 = noise(L.shape, 200, 101, 2), noise(L.shape, 110, 102, 2)
    ty, tx = L.yy / N - L.pad, L.xx / N - L.pad  # where a pixel is, in tiles

    # The wilds nobody walks: rocky heights to the north and east, wooded steps going down to the south and west.
    L.level[:] = 3.0
    L.level[n1 > 0.3] = 4.0
    L.level[n1 > 0.8] = 5.0
    slope = np.maximum(ty - 86.0, 58.0 - tx * 3.0 - np.abs(ty - 74.0) * 1.2) + n2 * 3.5
    for start, level in ((-1.0, 2.0), (3.0, 1.0), (7.5, 0.0), (12.5, -1.0)):
        L.level[slope > start] = level

    # The ground everything else stands on: the midland in the west, the lowland in the south and the east.
    midland = L.poly([(3.5, 28), (9, 21), (17, 18.5), (25, 21), (31, 19.5), (38, 22), (47, 18.5), (57, 20), (64, 25), (66, 38), (69, 50), (68.5, 62),
                      (69, 74), (65, 82), (56, 84), (46, 83.5), (37, 86), (30, 80), (20, 62), (6, 55), (3, 42)], rough=13)
    lowland = L.poly([(37, 88), (45, 84), (57, 85), (67, 82), (73, 80), (72, 66), (71, 52), (74, 42), (83, 39), (92, 41), (95.5, 50), (94, 62), (95.5, 76),
                      (94, 91), (84, 95), (72, 94), (60, 95.5), (47, 95), (39, 93)], rough=13)
    L.area(lowland, 0)
    L.area(midland, 1)
    arena = L.poly([(68.5, 10), (74, 4.5), (83, 2.5), (92, 5), (95.5, 13), (94.5, 25), (94.5, 42), (85, 42), (84, 30), (74, 28), (69.5, 21)], rough=12)
    L.area(arena, 1)

    # The high ground.
    home = L.poly([(4, 66), (9, 60.5), (18, 59), (27, 60), (34, 64), (36, 71), (35.5, 81), (31, 88), (22, 91), (11, 90), (4.5, 83)], rough=11)
    chapel = L.poly([(34.5, 31), (38, 25), (46, 23), (55, 24), (61, 27), (62, 36), (59, 44), (55, 49), (44, 49.5), (37.5, 47), (34, 40)], rough=11)
    shelf = L.poly([(69, 27), (75, 25.5), (81, 27), (84, 31), (83, 38), (76, 39.5), (69.5, 37.5)], rough=8, soft=9)
    belfry = L.poly([(80, 80), (85, 77), (92, 78.5), (93.5, 86), (89, 91), (82, 90.5), (79, 85)], rough=9)
    for mask in (home, chapel, shelf):
        L.area(mask, 2)
    L.area(belfry, 1)

    # Crags that split the open ground.
    for x, y, rx, ry, level in ((34.5, 54.0, 3.6, 3.0, 3), (9.5, 33.5, 2.6, 2.0, 2), (25.0, 27.0, 2.8, 2.2, 2), (59.5, 73.0, 2.4, 1.9, 2), (41.5, 65.0, 2.4, 2.0, 2),
                                (64.0, 51.0, 2.4, 2.8, 2), (85.5, 65.5, 4.0, 2.4, 1), (76.0, 72.0, 2.2, 2.6, 1), (78.5, 18.5, 2.6, 2.2, 2),
                                (71.8, 12.0, 2.2, 2.4, 3), (93.5, 33.0, 1.8, 3.6, 3)):
        L.crag(x, y, rx, ry, level)

    # The river, out of the heights in the north and down to the drowned land.
    river = L.along([(66, 12), (65.5, 26), (66.5, 38), (70, 48), (71, 58), (70.5, 68), (71.5, 78), (72, 88), (74, 101), (77, 114)], 2.6, 0.9)
    L.wild(L.poly([(67.5, 19), (71.5, 20), (72.5, 29), (67.5, 29.5)], rough=5) & ~L.walk, 2)
    L.wild(river, -0.5)

    # Ways up and down, the bridge, and the ford.
    L.ramp((34.0, 76.5), (41.5, 76.5), 9, 2, 1)
    L.ramp((49.5, 47.5), (49.5, 55.0), 9, 2, 1)
    L.ramp((17.5, 61.0), (17.5, 53.0), 8, 2, 1, 0.5, False)
    L.ramp((36.5, 37.0), (29.5, 37.0), 8, 2, 1, 0.5, False)
    L.ramp((51.0, 80.5), (51.0, 87.5), 8, 1, 0)
    L.ramp((78.0, 37.0), (78.2, 47.0), 9, 2, 0)
    L.ramp((89.5, 39.0), (89.5, 46.0), 8, 1, 0)
    L.ramp((86.0, 79.0), (85.5, 71.0), 7, 1, 0, 0.5, False)
    L.ramp((81.0, 86.0), (75.5, 86.0), 7, 1, 0, 0.5, False)
    L.span((60.0, 31.5), (71.0, 31.5), 8, 2)
    ford = L.poly([(66, 84.5), (77, 84), (77.5, 91.5), (66, 92)], rough=5) & river
    L.area(ford, 0)
    L.ford = ford
    return L


def brook(L):
    """The river's upper course, on the heights it falls from."""
    return L.along([(67.5, -14), (65, -4), (66.5, 4), (66, 13)], 1.7, 2.0) & (L.level >= 3)


def on_road(road, p):
    """The point of the road nearest to `p`."""
    return road[int(np.argmin(np.hypot(road[:, 0] - p[0], road[:, 1] - p[1])))]


def furnish(L, road):
    """What stands on the land: set pieces by hand, then trees, rocks and grass strewn by rule."""
    P = PLAN
    here = lambda a, r: L.keep.append([a[0], a[1], r])
    for x, y in road[::2]:
        here((x, y), 2.3)
    here(P["home"]["core"], 6.5)
    here(P["home"]["works"], 4.5)
    here((27, 78), 5.5)
    for b in P["beacons"]:
        here(b["at"], 3.0)
        here(b["dock"], 3.4)
    for f in P["seams"]:
        for c in f["at"]:
            here((c[0] + 0.5, c[1] + 0.5), 1.5)
    for g in P["gates"].values():
        here(g, 2.6)
    here(P["wound"], 5.0)
    for b in P["bonuses"]:
        here(b["at"], 2.6)
    p = L.put
    # Home: a camp at the end of the line.
    p("buffer", 23.0, 77.2); p("handcar", 20.4, 80.6); p("signal", 28.6, 74.4); p("crate_b", 29.6, 86.4); p("crate_a", 30.9, 86.7); p("barrels", 27.6, 87.0)
    p("sacks", 32.4, 84.6); p("tent", 11.2, 64.0); p("tent", 14.8, 63.2, True); p("brazier", 12.9, 65.4); p("tent", 25.0, 64.2); p("crate_a", 27.4, 64.0); p("cart", 32.6, 68.4)
    for i in range(9):
        p("fence_a" if i not in (3, 6) else "fence_b", 11.5 + i, 89.2)
    # Lamps at the head and the foot of every stair, and along the line.
    for i, (x, y) in enumerate(L.ends):
        if i < 24:
            p("lamp", x, y + 0.12)
    for x, y, f in ((47.0, 78.4, 1), (57.0, 70.4, 0), (46.4, 60.6, 1), (74.0, 28.2, 0), (81.4, 47.6, 1), (92.2, 34.0, 1), (86.6, 27.4, 0)):
        p("lamp", x, y, f)
    p("signal", 46.6, 53.6); p("signal", 72.4, 34.8); p("signal", 86.4, 48.2); p("wayside", 44.4, 80.2); p("wayside", 21.6, 52.4)
    # The vale: a graveyard by the river, a wreck by the road.
    p("wreck_a", 43.2, 62.4); p("log", 58.6, 60.0); p("dead_tree_a", 42.6, 70.8); p("dead_tree_b", 64.6, 70.8)
    p("gate", 57.6, 77.6); p("dead_tree_c", 64.8, 78.4); p("saint_a", 62.4, 78.6); p("obelisk", 55.0, 82.0)
    for i, x in enumerate((54.1, 55.1, 60.1, 61.1, 64.1)):
        p("fence_a" if i != 3 else "fence_b", x, 77.2)
    for i, (x, y) in enumerate(((56.0, 79.6), (59.8, 79.2), (61.2, 80.4), (63.4, 80.8), (56.6, 81.4), (59.2, 81.6), (61.8, 82.2), (54.4, 80.0))):
        p("grave_" + "abcdbcaa"[i], x, y, i % 3 == 0)
    p("tomb", 65.0, 80.0); p("candles", 60.6, 79.0); p("candles", 57.6, 81.8)
    # The chapel on the hill: a nave with its roof gone.
    p("wall_a", 53.6, 36.2); p("wall_a", 58.2, 36.0, True); p("arch", 56.0, 46.6); p("wall_c", 52.0, 38.4); p("wall_c", 60.4, 38.6, True); p("pillar_a", 53.4, 40.2); p("pillar_a", 53.4, 43.4)
    p("pillar_b", 58.8, 40.4); p("pillar_c", 58.4, 43.4); p("tomb", 56.0, 38.4); p("bench", 55.6, 41.6); p("bench", 55.8, 43.8, True); p("rubble_a", 60.0, 45.4); p("rubble_b", 52.4, 46.0); p("candles", 57.4, 38.8)
    p("saint_a", 45.6, 46.8); p("saint_b", 41.8, 45.2); p("banner", 47.0, 42.6); p("pillar_b", 38.2, 44.4); p("wall_b", 37.4, 30.2); p("obelisk", 60.4, 27.2); p("urn", 43.4, 44.0); p("rubble_a", 36.8, 43.0)
    # The hollow in the north-west, with the cellar.
    p("barrels", 9.4, 33.0); p("barrel", 16.8, 31.6); p("crate_b", 8.0, 30.6); p("sacks", 17.6, 33.0); p("ribs", 22.4, 42.6); p("dead_tree_a", 26.6, 45.2); p("dead_tree_b", 6.8, 41.4); p("log", 12.6, 45.8)
    p("mushrooms", 11.4, 47.2); p("mushrooms", 24.6, 36.8); p("stump", 28.0, 31.6); p("horn_skull", 19.6, 23.6); p("dead_tree_c", 31.0, 24.6); p("stump", 15.2, 40.8); p("mushrooms", 7.8, 44.8)
    # The quarry road and the ford.
    p("crane", 46.4, 88.6); p("cart", 55.4, 86.8, True); p("cart", 42.0, 87.8); p("gears", 48.2, 92.6); p("crate_a", 45.0, 90.8); p("rubble_a", 57.0, 93.8); p("wreck_b", 66.8, 93.6)
    # The shelf over the bridge.
    p("crate_b", 80.4, 29.2); p("crate_a", 81.8, 29.6); p("banner", 71.6, 28.0); p("boiler", 80.6, 35.6); p("barrel", 71.8, 36.4)
    # The old foundry in the lowland.
    p("furnace", 76.2, 62.4); p("chimney", 78.8, 61.6); p("boiler", 80.8, 64.2); p("pipes", 77.0, 65.4); p("gears", 82.4, 66.8); p("crane", 75.0, 57.6); p("wreck_b", 92.6, 73.2, True); p("wreck_a", 79.6, 80.0)
    p("pipes", 91.4, 65.6, True); p("chimney", 93.6, 64.8); p("cart", 84.6, 61.8); p("sacks", 75.4, 47.8); p("dead_tree_b", 74.6, 52.4); p("brazier", 78.4, 58.6)
    # The belfry, on its own rise.
    p("wall_a", 83.6, 82.0); p("arch", 87.2, 81.6); p("wall_a", 90.8, 82.2, True); p("wall_c", 82.0, 84.4); p("pillar_a", 92.0, 84.8); p("pillar_b", 83.4, 89.4); p("grave_b", 85.2, 89.6); p("grave_a", 89.6, 89.4); p("grave_c", 91.4, 87.6)
    # The pass, and the ground round the Wound.
    p("pillar_a", 86.8, 37.2); p("pillar_b", 86.8, 33.6); p("pillar_a", 86.8, 30.0); p("rubble_b", 92.0, 38.0); p("pillar_b", 92.4, 30.4); p("banner", 92.6, 26.2)
    p("ribs", 74.0, 24.6); p("horn_skull", 90.8, 21.4); p("blight_sac", 71.6, 17.0); p("blight_sac", 91.6, 10.6); p("blight_sac", 85.4, 6.6); p("blight_sac", 74.0, 7.8); p("crystal_shard", 88.6, 13.6); p("crystal_shard", 76.6, 22.6)

    rng = np.random.default_rng(7)
    surface = ~L.face & ~L.edge & (L.level != -0.5)
    inner = signed(surface & (np.abs(L.level - np.roll(L.level, 3, 0)) < 0.1) & (np.abs(L.level - np.roll(L.level, 3, 1)) < 0.1))
    P1 = noise(L.shape, 60, 301, 2)
    dry = L.walk & ~L.ford
    away = ndi.distance_transform_edt(~L.walk)
    # Thorns round the Wound.
    for x, y in sown(L, L.walk & L.blob(80, 12, 14, 10.5) & (inner > 9), 2.7, 21):
        p(rng.choice(["blight_spike_a", "blight_spike_b", "blight_spike_b"]), x, y, rng.random() < 0.5, 1.0)
    # Woods and crags beyond the edge, thicker close by.
    wild = ~L.walk & ~L.rocks & (inner > 7) & (away > 14) & ~brook(L)
    for x, y in sown(L, wild & (P1 > -0.35), 1.45, 22):
        L.decor.append([str(rng.choice(["pine_a", "pine_b", "pine_c", "pine_b", "dead_tree_c", "dead_tree_b"], p=[.3, .3, .17, .13, .06, .04])), round(x, 2), round(y, 2), bool(rng.random() < 0.5)])
    for x, y in sown(L, wild & (P1 <= -0.35), 2.6, 23):
        L.decor.append([str(rng.choice(["boulder_a", "boulder_b", "boulder_c", "spire_a", "spire_b", "dead_tree_c", "bush_a"])), round(x, 2), round(y, 2), bool(rng.random() < 0.5)])
    for x, y in sown(L, L.rocks & (inner > 5), 1.5, 24):
        L.decor.append([str(rng.choice(["pine_c", "pine_b", "bush_a", "bush_b", "boulder_c", "dead_tree_c", "spire_b"])), round(x, 2), round(y, 2), bool(rng.random() < 0.5)])
    # Stones and scrub at the foot of cliffs, reeds by the water, grass where there is grass.
    for x, y in sown(L, (L.foot > 3) & L.walk, 3.4, 25):
        p(rng.choice(["boulder_b", "boulder_c", "boulder_c", "bush_a", "bush_b", "rubble_b"]), x, y + 0.35, rng.random() < 0.5, 1.2)
    water = L.level == -0.5
    bank = (ndi.distance_transform_edt(~water) < 7) & ~water & ~L.face & ~L.curb & (L.steps == 0)
    for x, y in sown(L, bank, 1.7, 26):
        p("reeds", x, y + 0.1, rng.random() < 0.5, 0.8)
    for x, y in sown(L, dry & (inner > 8) & (L.steps == 0) & (L.level < 2.1), 7.5, 27):
        p(rng.choice(["boulder_c", "bush_b", "bush_a", "stump", "boulder_b"]), x, y, rng.random() < 0.5, 2.2)
    drift = noise(L.shape, 52, 302, 2) > 0.42
    grass = L.walk & (inner > 8) & (L.steps == 0) & (L.mat == M["withered"])
    for gap, where, seed in ((1.15, grass & drift, 28), (6.0, grass & ~drift, 29)):
        for x, y in sown(L, where, gap, seed):
            p(rng.choice(["grass_a", "grass_b", "grass_b"]), x, y, rng.random() < 0.5, 0.7)


def soil(L, road):
    """What the ground is made of."""
    P0 = noise(L.shape, 95, 201, 2)
    P1 = noise(L.shape, 34, 202, 2) + noise(L.shape, 5, 203) * 0.28
    ty, tx = L.yy / N - L.pad, L.xx / N - L.pad
    # Grass thins out toward the east; the wilds are moss and stone.
    dry = (tx - 40) / 50.0 + np.where(ty > 84, 0.3, 0.0)
    grass = P0 + P1 * 0.45 > dry * 0.9 - 0.05
    L.mat[:] = np.where(grass, M["withered"], M["earth"])
    off = ~L.walk & (L.steps == 0)
    L.mat[off & (P1 + P0 * 0.5 > -0.2)] = M["moss"]
    L.mat[off & (P1 + P0 * 0.5 <= -0.2)] = M["rock"]
    L.mat[L.walk & (L.level == 0) & (P0 - P1 * 0.5 > 0.55)] = M["ash"]
    L.mat[L.walk & L.along(road, 2.0, 5.0)] = M["earth"]
    for f in PLAN["seams"]:
        for c in f["at"]:
            L.mat[L.walk & L.blob(c[0] + 0.5, c[1] + 0.7, 1.5, 1.2)] = M["ash"]


def dress(L, road):
    """The picture of it."""
    p = Paint(L)
    p.natural()
    p.seam("withered", "earth")
    p.seam("moss", "rock")
    p.paving(L.walk & (L.level == 2) & L.blob(49.5, 37, 9.5, 8.5, 26), seed=1)
    # Where the dead sleep and where they climb out, the ground has gone black.
    stain = np.zeros(L.shape, bool)
    for c in PLAN["camps"]:
        r = 1.5 + 0.09 * sum(c["mix"].values())
        stain |= L.blob(c["at"][0], c["at"][1] + 0.3, r, r * 0.72, 16)
    p.blight(L.walk & stain, fray=20)
    for name, at in PLAN["gates"].items():
        if name != "wound":
            p.blight(L.walk & L.blob(at[0], at[1], 2.3, 1.7, 14), tuple(at), 2.4, 7, 9)
    p.blight(L.walk & L.blob(80, 12, 15, 11, 30), (79.5, 9.5))
    p.faces()
    p.masonry()
    p.stairs()
    p.water(L.level == -0.5)
    p.water(brook(L))
    p.ford(L.ford)
    p.fall(66, 1.9, 18)
    for at in [b["dock"] for b in PLAN["beacons"]] + [ROAD[0]]:
        p.disc(*on_road(road, at), 2.1)
    p.rails(road)
    p.light()
    p.far()
    return p


if __name__ == "__main__":
    L = lay()
    L.settle()
    road = smooth_road(ROAD, 5.0)
    soil(L, road)
    furnish(L, road)
    grid = L.cells()
    picture = dress(L, road)
    shadows(picture, L.decor)
    img = picture.finish()
    ground = img.copy()
    fixed = [d for d in L.decor if unseen(L, d)]
    bake(L, img, fixed, picture.dim)
    moving = picture.moves()
    moving[(img != ground).any(axis=2)] = 0
    L.decor = [d for d in L.decor if not unseen(L, d)]
    L.save("lantern_road", img, road, moving)
    print("cells to walk on %d, road %.0f tiles, %d decorations painted in, %d drawn by the game" % ((grid >= 0).sum(), np.linalg.norm(np.diff(road, axis=0), axis=1).sum(), len(fixed), len(L.decor)))
    if len(sys.argv) > 1:  # everything in one picture, to look at
        bake(L, img, L.decor, picture.dim)
        Image.fromarray(img).save(sys.argv[1])
