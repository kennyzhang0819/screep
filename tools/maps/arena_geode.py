"""The inside of a geode as big as a field: crystals stand round the floor, bands of agate round them, and in the rock on
every side are smaller ones. See tools/maps/relief.py.
"""
import math
import numpy as np
import relief as R
from relief import rgb, ramp, mix

FLOOR = ramp("2a2633 302b3a 35303f 3a3545")
ROCK = ramp("15111c 1e1926 292233 352c42 453a54 594c6a")
BANDS = [(3, "f1e4ee"), (4, "a88ac0"), (6, "6a4590"), (3, "caa6d8"), (7, "4a2f6e"), (2, "e9d3e2"), (5, "8a62ac"), (8, "3b2658"), (3, "b88fb8"), (2, "f1e4ee"), (6, "7a5a86"), (5, "4e3a5c"), (3, "9a86a0"), (6, "3a3040")]
GOLD = ramp("6b4e1c a8812e ecc868")
THICK = sum(b[0] for b in BANDS)
CLEAR = ["2a1746 4a2a78 7345b0 a273da d3adf4 f6e8ff", "3a1440 6a2470 a03f9c cf6fc4 eea6e2 ffe6fa", "20204e 353a86 555fc0 8590e0 b8c2f6 eef2ff"]


def prism(c, x, y, lean, long, wide, cols):
    """One crystal: three faces and a point."""
    ux, uy = math.sin(lean), -math.cos(lean)
    vx, vy = -uy, ux
    at = lambda s, t: (x + ux * s + vx * t, y + uy * s + vy * t)
    body = long * 0.74
    h = wide / 2
    c.poly([at(0, -h), at(body, -h), at(long, -h * 0.1), at(body, h), at(0, h)], cols[2])
    c.poly([at(0, -h), at(body, -h), at(body + wide * 0.18, -h * 0.35), at(0, -h * 0.35)], cols[4])
    c.poly([at(0, h * 0.4), at(body, h * 0.4), at(body, h), at(0, h)], cols[1])
    c.poly([at(body, -h), at(long, -h * 0.1), at(body + wide * 0.18, -h * 0.35)], cols[5])
    c.poly([at(body, h), at(long, -h * 0.1), at(body, h * 0.4)], cols[2])
    c.line([at(2, -h * 0.35), at(body + wide * 0.18, -h * 0.35), at(long, -h * 0.1)], cols[5])
    c.line([at(0, -h), at(body, -h), at(long, -h * 0.1), at(body, h), at(0, h)], cols[0])
    c.line([at(1, -h + 1), at(body - 1, -h + 1)], cols[4])


def cluster(rng, size, cols):
    """Crystals from one root, the long ones in the middle and behind."""
    c = R.Card(int(size * 3), int(size * 2.2))
    x, y = c.w // 2, c.h - 8
    n = int(rng.integers(5, 9))
    lot = []
    for i in range(n):
        lean = (i / (n - 1) - 0.5) * 2.0 + rng.normal(0, 0.12)
        long = size * (1.25 - abs(lean) * 0.55) * rng.uniform(0.75, 1.15)
        lot.append((abs(lean) * -1 + rng.normal(0, 0.3), lean, long))
    for q, lean, long in sorted(lot, reverse=True):
        prism(c, x + lean * size * 0.4, y - 2 + abs(lean) * 2, lean * 0.85, long, max(4, size * rng.uniform(0.2, 0.34)), cols)
    for i in range(n):
        prism(c, x + rng.uniform(-0.55, 0.55) * size, y + rng.uniform(0, 4), rng.uniform(-0.7, 0.7), size * rng.uniform(0.25, 0.45), max(3, size * 0.16), cols)
    c.rim(cols[0] * 0.45)
    return c.cut(x, y)


def ground(a, far, spots):
    f = R.Field(a, far)
    n, fine = f.noise("stone", 46), f.noise("fine", 7)
    blocks = R.cells(a, "blocks", spots)
    pick, own = f.middle(blocks), np.random.default_rng(5).random(len(spots))[blocks[0][f.at]]
    wild = (n + 1.0) * 62  # art pixels into the rock from the edge of a hole
    level = np.where(f.wild >= 1, wild, (f.out - 25 - f.noise("edge", 18) * 7) * (1 - f.wild) + wild * f.wild) + fine * 1.6
    rock = np.round(f.noise("rough", 24)[pick] * 1.7 + own * 2.4) * 5
    wall = 24 + np.clip(np.floor((f.up - 34) / 14) * 7, 0, 35) * (1 - f.wild)
    z = np.where(level > 0, 24, 0)
    z = np.where(level[pick] > THICK, wall + rock, np.minimum(z, wall))
    z = f.clear(z, 32)
    f.look(z)
    level_ = f.of(level)
    # Agate, from the inside out.
    edges = np.cumsum([b[0] for b in BANDS])
    cols = np.array([rgb(b[1]) for b in BANDS])
    i = np.minimum(np.searchsorted(edges, np.maximum(level_, 0)), len(BANDS) - 1)
    img = cols[i] * 0.86
    glint = (f.xx * 12 / R.PW - f.yy * 9 / R.PH + n * 0.33) % 1 * 90  # it is polished
    mix(img, f.of(glint) < 7, rgb("ffffff"), 0.12)
    mix(img, (f.of(glint) > 12) & (f.of(glint) < 15), rgb("ffffff"), 0.1)
    raw = f.of(level[pick] > THICK)
    ids, gap = blocks[0][f.at], f.of(blocks[1][f.at])
    stone = R.step(f.of(rock) * 0.1 + f.of(own) * 1.2 + f.of(fine) * 0.35 + 1.2, ROCK)
    stone = np.where((gap < 1)[..., None], ROCK[0], np.where((gap < 2.4)[..., None], stone * 1.16, stone))
    vein = np.abs(f.of(f.noise("vein", 30))) < 0.035
    stone = np.where((vein & (gap > 1))[..., None], rgb("8a62ac"), stone)
    img = np.where(raw[..., None], stone, img)
    side = R.step(2.0 - f.turn * 1.5 + f.of(fine) * 0.3, ROCK)
    deep = np.clip(f.rise / 24.0, 0, 1)
    druse = R.step(0.7 + deep * 2.4 - f.turn * 1.1 + f.of(fine) * 0.5, ramp(CLEAR[0]) * 0.78)
    img = np.where(f.face[..., None], np.where(raw[..., None], side, druse), img)
    mix(img, f.slope, rgb("0c0812"), 0.12)
    pit = ~f.face & (level_ < 0)
    grit = f.of(f.noise("grit", 1.3))
    img = np.where(pit[..., None], R.step(f.of(fine) * 0.6 + 1.0 + (grit > 1.1) * 1.2, ramp("241a34 32234a 45305f 5a4078")), img)
    mix(img, f.lip, rgb("f0dcf4"), 0.35)
    mix(img, f.edge, rgb("0c0812"), 0.6)
    mix(img, f.foot, rgb("0c0812"), 0.4)
    mix(img, f.of(f.shadow(z, 40, 1.1)) & ~f.face, rgb("0a0614"), 0.42)
    return f, img, level


def paint(a):
    a.keep = GOLD
    rng, wild = a.rng, a.wild
    spots = R.strewn(wild, 34, 28)
    cards = [cluster(wild, s, ramp(CLEAR[[0, 0, 1, 0, 2, 0][i % 6]])) for i, s in enumerate((15, 20, 26, 18, 22, 30, 13, 24, 34, 17, 12, 20))]
    fields = [ground(a, far, spots) for far in (True, False)]
    f, img, level = fields[0]
    things = []
    for x, y in R.strewn(wild, 42, 40, 0.45):
        l = level[int(y) % R.PH + R.M, int(x) % R.PW + R.M]
        if -34 < l < -4:
            things.append((x, y, cards[int(wild.integers(0, len(cards)))]))
    lists = R.beyond(a, things)
    out = []
    for (f, img, level), lot in zip(fields, lists):
        k = f.light(0.3)
        shown = R.lit(img, f.of(k), a.void)
        if not f.far:
            floor(a, f, shown)
            hole = lambda x, y: level[int(np.clip(y, -20, f.h + 90)) + R.M, int(np.clip(x, -60, f.w + 60)) + R.M] < -3
            lot = [t for t in lot if R.off(a, t[0], t[1]) > 60 and hole(t[0], t[1])] + ring(a, cards)
        for x, foot, card in sorted(lot, key=lambda t: (t[1], t[0])):
            if -60 < x < f.w + 60 and -10 < foot < f.h + 90:
                at = foot + R.M, int(x + R.M)
                R.stand(f, shown, card, x, foot, k[at], f.z[at], a.void)
        out.append(shown)
    a.far, a.img = out


def ring(a, cards):
    """Crystals round the floor, on ground nobody walks on."""
    rng, lot = a.rng, []
    small = [c for c in cards if c[3] < 34]
    big = [c for c in cards if c[3] >= 34]
    some = lambda of: of[int(rng.integers(0, len(of)))]
    for x in range(a.x0 - 6, a.x1 + 12, 13):
        for y, of, few in ((a.y0 - 1, small, 0.95), (a.y0 - 12, big, 0.75)):
            if rng.random() < few:
                lot.append((x + int(rng.integers(-5, 6)), y - int(rng.integers(0, 5)), some(of)))
        c = some(small)
        if rng.random() < 0.9:
            lot.append((x + int(rng.integers(-5, 6)), a.y1 + 1 + c[3] + int(rng.integers(0, 3)), c))
    lot += [(x, y + 6, some(small)) for x, y in R.corners(a)]
    for y in range(a.y0 + 8, a.y1 + 34, 13):
        for way, x in ((-1, a.x0), (1, a.x1)):
            c = some(small)
            lot.append((x + way * (c[1].shape[1] // 2 - 4), y + int(rng.integers(-3, 4)), c))
            if rng.random() < 0.55:
                lot.append((x + way * int(rng.integers(30, 40)), y - 6, some(big)))
    return lot


def floor(a, f, img):
    on = a.floor
    b, n = f.of(f.noise("fine", 7)), f.of(f.noise("edge", 18))
    ids, gap, _ = R.cells(a, "blocks", None)
    ids, gap = ids[f.at][f.row, f.col], gap[f.at][f.row, f.col]
    tone = (ids * 7 % 5) * 0.32 + n * 0.35 + 0.8
    col = R.step(tone, FLOOR)
    col = np.where((gap < 0.7)[..., None], FLOOR[0] * 0.78, np.where((gap < 1.7)[..., None], col * 1.05, col))
    near = f.within[R.M:-R.M, R.M:-R.M]
    rim = 26 - near + n * 14 + b * 4
    grit = f.of(f.noise("grit", 1.3))
    druse = R.step(b * 0.5 + 1.0 + np.where(grit > 0.9, 1.3, np.where(grit < -1.0, -1.0, 0)) + rim / 40.0, ramp("2b213d 382b50 463663 57457a 7a64a4"))
    mix(druse, grit > 2.5, rgb("d3adf4"), 0.7)
    col = np.where((rim > 0)[..., None], druse, np.where((rim > -3)[..., None], rgb("241c33"), col))
    img[on] = col[on]
    heart(a, img)
    for x in a.both(a.front):
        for y in range(a.y0 + 14, a.y1 - 6, 14):
            px = x + int(a.rng.integers(-2, 3))
            if math.hypot(px - a.cx, y - a.cy) >= 62:
                cube(img, px, y)


def cube(img, x, y):
    """Fool's gold, which grows as cubes."""
    img[y + 2, x - 3:x + 4] = img[y + 2, x - 3:x + 4] * 0.5
    img[y - 2:y + 2, x - 3:x] = GOLD[1]
    img[y - 2:y + 2, x:x + 3] = GOLD[0]
    for q, half in ((3, 2), (4, 1)):
        img[y - q, x - half - 1:x + half + 1] = GOLD[2]


def heart(a, img):
    """One crystal sawn flat with the ground: a hexagon with the star of its growth."""
    dx, dy = a.xx + 0.5 - a.cx, a.yy + 0.5 - a.cy
    ang = np.arctan2(dy, dx) + math.pi / 6
    d, t = np.hypot(dx, dy), (ang % (math.pi / 3)) - math.pi / 6
    hexa = d * np.cos(t) / math.cos(math.pi / 6) * 1.0
    face = np.floor(ang / (math.pi / 3)).astype(int) % 6
    mix(img, hexa < 55, rgb("120c1c"), 0.7)
    zones = [(52, "7d679a"), (50, "3d2e57"), (45, "4a3868"), (38, "382a50"), (35, "54407a"), (25, "3f305a"), (22, "4c3a6c"), (12, "5d4888"), (9, "382a50")]
    shade = np.array([1.0, 0.92, 0.86, 0.92, 1.02, 1.08])[face]
    for r, col in zones:
        m = hexa < r
        img[m] = (rgb(col) * shade[..., None])[m]
    mix(img, (hexa < 50) & (np.abs(t) > math.pi / 6 - 1.4 / np.maximum(d, 1.4)), rgb("8a74aa"), 0.6)
