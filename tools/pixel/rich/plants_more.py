"""The Plants pack's second batch of troops: the pit, the gourd crawler, the glass bud, the hush moss, the twins and
what they grow into, and the ember poppy. Built from the petals, vines and bark of plants.py. See docs/rich-style.md."""
import math
import core, fx
from core import Fig, Tool, PACK, INK, rnd
from icons import icon
from rig import AIMS
from plants import (petal, thorn, vine, curve, lay, sw, lit, bark, stride, specks, claw_foot, add,
                    BARK, OAK, HUSK, MOSS, FERN, AMBER, RUNE, WINE, ROSE)

core.RAMPS.update({
    "pmore_maw":   ["#24060f", "#4c0d1e", "#8a1a30", "#c9354a", "#f26d64", "#ffc09a"],
    "pmore_gut":   ["#120409", "#210812", "#380f1e", "#56182a", "#7c2639", "#a83d49"],
    "pmore_gourd": ["#33150e", "#6e3214", "#ad5a1b", "#dd8c2c", "#f6c257", "#fdedA8".lower()],
    "pmore_rind":  ["#1a2312", "#33431c", "#566a27", "#839737", "#b7c558", "#e8ea9c"],
    "pmore_glass": ["#0c2f4c", "#17638c", "#2ba0c4", "#6bdcec", "#c2f8f7", "#ffffff"],
    "pmore_hush":  ["#1a2a26", "#36524a", "#5f8070", "#95b098", "#c9d8ba", "#f4f7e0"],
    "pmore_poppy": ["#430d0c", "#8a1c12", "#cf3a17", "#f56a24", "#ffa55a", "#ffe3b0"],
    "pmore_soot":  ["#120c12", "#241a22", "#3c2d33", "#5a4646", "#80685f", "#ab9180"],
})
MAW, GUT, GOURD, RIND, GLASS, HUSH, POPPY, SOOT = ("pmore_" + k for k in ("maw", "gut", "gourd", "rind", "glass", "hush", "poppy", "soot"))


def step(k, base, ph, reach, high):
    x, up = stride(k, base, ph, reach, high)
    return x, round(up)


# =================================================================================================
# PITCHER PIT: a throat in the floor, a ribbed lip round it, a lid thrown back
# =================================================================================================
def pitcher_pit():
    cx, cy = 14.5, 16.0

    def draw(t=0.0, shut=0.0, lid=0.0, swell=0.0, lick=0.0):
        """shut: how far the lip has drawn together; lid: how far the lid has come down over it."""
        f = Fig()
        rx, ry = 13.0 - 1.5 * shut + swell, 9.2 - 2.2 * shut + swell * 0.7
        # Leaves pressed flat on the floor round it.
        for i, (dg, L) in enumerate(((172, 7), (146, 6.5), (118, 6), (62, 6), (34, 6.5), (8, 7), (-28, 6), (-152, 6))):
            a = math.radians(dg)
            petal(f, cx + rx * 0.82 * math.cos(a), cy + ry * 0.82 * math.sin(a), dg * 0.85 + (13 if dg > 0 else -13) + sw(t, i * 0.2, 2), L, 6.0, FERN if i % 2 else MOSS, rib=True, dark=0.5)
        # The lid, hinged behind.
        if lid < 0.5:
            hy = cy - ry + 1.5
            petal(f, cx, hy, -98 + sw(t, 0.1, 3), 11.5 * (1 - lid * 0.7), 14, FERN, rib=(MAW, 2), dark=0.0, edge=MAW, fat=0.75)
            for qx, qy in ((-3, -5), (2, -7), (4, -4), (-1, -3)):
                f.dot(MAW, 3, (round(cx + qx), round(hy + qy * (1 - lid * 0.7))))
        # The lip: a fat rolled ring, ribbed all round.
        th = 0.36 + 0.1 * shut
        ring, hole = {}, {}
        for y in range(int(cy - ry) - 2, int(cy + ry) + 3):
            for x in range(int(cx - rx) - 2, int(cx + rx) + 3):
                dx, dy = (x - cx) / rx, (y - cy) / ry
                d = math.hypot(dx, dy)
                if d > 1.0:
                    continue
                inner = 1.0 - th
                ix, iy = dx, dy * (1.0 + 1.6 * shut)
                e = math.hypot(ix, iy)
                if e > inner or shut >= 1.0 and abs(dy) > 0.12:
                    a = math.atan2(dy, dx)
                    rib = math.sin(a * 17 + 0.4)
                    roll = (1.0 - d) / th  # 0 at the outer edge, 1 at the throat
                    s = 2.6 - 1.0 * dy + 1.1 * math.sin(math.pi * min(1.0, roll * 0.9 + 0.1)) - (1.3 if rib < -0.45 else 0) - (0.9 if roll > 0.8 else 0)
                    ring[x, y] = (MAW, max(1, min(5, round(s))))
                else:
                    # The far wall falls away into the dark; sap stands at the bottom.
                    v = iy / inner
                    pool = v > 0.12 - 0.05 * math.cos(x * 0.9 + 6.28 * t)
                    if pool:
                        w = math.sin(x * 0.8 + 6.28 * t) + math.sin(x * 0.37 - 6.28 * t + y)
                        hole[x, y] = (AMBER, 1 + (1 if v > 0.35 else 0) + (1 if w > 0.6 else 0) + (1 if w > 1.35 else 0))
                    else:
                        hole[x, y] = (GUT, 3 if v < -0.72 and (x % 3) else 2 if v < -0.45 else 1)
        f.paint(ring)
        f.paint(hole, False)
        # Bubbles, and teeth that point down the throat.
        if shut < 0.5:
            for i, (bx, by) in enumerate(((10, 18), (17, 19), (14, 17), (20, 17))):
                k = (t + i * 0.27) % 1.0
                if k < 0.7:
                    f.dot(AMBER, 5 if k < 0.4 else 4, (bx, by))
                    if 0.2 < k < 0.55:
                        f.dot(AMBER, 5, (bx + 1, by)); f.dot(AMBER, 4, (bx, by - 1))
        n = 9
        for i in range(n):
            a = math.pi + math.pi * (i + 0.5) / n
            X, Y = cx + rx * (1 - th) * math.cos(a), cy + ry * (1 - th) / (1 + 1.6 * shut) * math.sin(a)
            L = (3.0 if i % 2 else 2.2) * (1 - 0.5 * shut)
            for j in range(round(L)):
                f.put(round(X - 0.12 * j * math.cos(a)), round(Y) + j, "bone", 4 - j)
        for i in range(6):
            a = math.pi * (i + 0.5) / 6
            X, Y = cx + rx * (1 - th) * math.cos(a), cy + ry * (1 - th) / (1 + 1.6 * shut) * math.sin(a)
            f.put(round(X), round(Y), "bone", 4); f.put(round(X), round(Y) - 1, "bone", 5)
        if lick:
            for i in range(7):
                a = math.radians(-160 + i * 23)
                r = 5 + lick * 4
                f.dot(AMBER, 5 if i % 2 else 4, (round(cx + r * 1.3 * math.cos(a)), round(cy - 2 + r * math.sin(a))))
        if lid >= 0.5:
            hy = cy - ry + 2.0
            petal(f, cx, hy, 90, 13.5, 17, FERN, rib=(MAW, 2), dark=-0.2, edge=MAW, fat=0.7)
            for qx, qy in ((-4, 4), (3, 3), (4, 7), (-2, 8)):
                f.dot(MAW, 3, (round(cx + qx), round(hy + qy))); f.dot(MAW, 4, (round(cx + qx) + 1, round(hy + qy)))
        return f
    A = {
        "idle": [draw(t=i / 8, swell=0.25 * sw(i / 8)) for i in range(8)],
        "wind": [draw(t=0.2, swell=1.0)],
        "hit": [draw(t=0.3, swell=1.2, lick=1.0), draw(t=0.4, shut=0.55, lid=0.3, swell=0.6), draw(t=0.5, shut=1.0, lid=1.0)],
        "rest": [draw(t=0.6, shut=1.0, lid=1.0, swell=1.0), draw(t=0.7, shut=0.7, lid=0.4), draw(t=0.85, shut=0.25)],
    }
    add("pitcher_pit", 30, 56, A, (15, 15))


# =================================================================================================
# GOURD ROLLER: a great ribbed gourd on crawling roots, with a throat that lets smaller ones roll out
# =================================================================================================
def seed_gourd(px, cx, cy, r, turn, hot=0.0):
    """A small gourd seen from the side as it rolls: dark bands and a glowing crack turn round it."""
    for y in range(int(cy - r - 1), int(cy + r + 2)):
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            dx, dy = (x - cx) / r, (y - cy) / r
            d = math.hypot(dx, dy)
            if d > 1.0:
                continue
            a = (math.atan2(dy, dx) - turn) % (2 * math.pi)
            s = 2.9 - 1.3 * dy + 0.5 * (dx if d < 0.8 else 0) - (0.8 if d > 0.82 else 0)
            band = min(abs((a / (2 * math.pi) * 5 + 0.5) % 1.0 - 0.5), 0.5)
            c = (GOURD, max(1, min(5, round(s - (1.5 if band < 0.11 and d > 0.25 else 0)))))
            if abs(((a + math.pi) % (2 * math.pi)) - math.pi) < 0.42 / max(0.35, d) and 0.18 < d < 0.85:
                c = (AMBER, 5 if d < 0.62 else 4)
            if d < 0.2:
                c = (RIND, 2)
            px[x, y] = c
            if hot and rnd(x, y, 3) < hot:
                px[x, y] = (AMBER, 5)


def gourd_roller():
    BROW = [
        "  3344455 ",
        " 334444455",
        "2334444444",
        "123#######",
        " 12#hjjih#",
        "  1#ghhg# ",
        "   ##### ",
    ]

    def ribs(x, y):
        # Lobes running over the shell from stem to root.
        u = (x - 11.0) / max(3.0, 13.2 * math.sqrt(max(0.03, 1 - ((y - 9.0) / 11.4) ** 2)))
        q = math.sin(math.asin(max(-1, min(1, u))) * 5.6 + 0.5)
        return -1.5 if q < -0.8 else 0.8 if q > 0.6 else -0.4 if rnd(x // 2, y // 2, 5) < 0.14 else 0.0

    def draw(d=(0, 0), k=None, t=0.0, gape=0.25, load=1.0, squat=0.0, out=None):
        f = Fig()
        x, y = d[0], d[1] + squat
        for i in range(4):
            fx_, lift = step(k, 2.0 + i * 7.0, i * 0.25 + 0.12, 2.6, 2.6)
            vine(f, [(5 + i * 5.4 + x, 20 + y), ((5 + i * 5.4 + fx_) / 2 + (1.4 if i > 1 else -1.4), 22 + y * 0.5 - lift * 0.5), (fx_, 27 - lift)], 3.6, 2.2, OAK, 1.2, tip="bone")
        # A tail of vine with its own little fruit.
        s = sw(t, 0, 1.2)
        vine(f, [(1 + x, 15 + y), (-5 + x, 14 + y + s * 0.5), (-9 + x, 9 + y + s), (-6 + x, 5 + y + s), (-3 + x, 7 + y + s)], 3.0, 1.2, RIND, 0.3)
        petal(f, -7 + x, 11 + y + s, 205 + s * 3, 7, 4.4, FERN, rib=True)

        def body(q):
            q.ball(11, 9, 13.2, 11.4, GOURD, ribs, lo=1, hi=4)
            # Green still at the crown, running down between the lobes.
            for (px, py), c in list(q.px.items()):
                if py < 2.5 + 3.0 * abs(math.sin(px * 0.62 + 0.8)):
                    q.px[px, py] = (RIND, c[1])
            # A bark collar bolted round its waist, a rune in every plate.
            for i, (px, py) in enumerate(((-1, 12), (4, 14), (10, 15))):
                q.g(px, py, [" 3444 ", "344455", "23h445", "2hih34", "12h233", " 1222 "], BARK, FERN, AMBER, rim=True)
                q.dot(AMBER, lit(t, i * 0.2), (px + 2, py + 3))
            for i, (tx, ty, dg, L) in enumerate(((1, 3, -140, 5), (5.5, -0.5, -118, 5.5), (17, -0.5, -66, 4.5))):
                thorn(q, tx, ty, dg, L, 3.0, "bone")
        lay(f, x, y, body)
        # Stem and two leaves on the crown.
        vine(f, [(11 + x, -1 + y), (10.5 + x + s * 0.3, -5 + y), (13.5 + x + s * 0.6, -7.5 + y)], 3.6, 2.2, OAK, 0, tex=bark)
        petal(f, 10 + x, -2 + y, 196 + s * 4, 10, 6, FERN, rib=True, bend=-2)
        petal(f, 12 + x, -2 + y, -12 - s * 4, 8, 5, FERN, rib=True, bend=2, dark=0.4)
        # The throat at the front: a bark-lipped barrel, and what waits in it.
        mx, my = 23.0 + x, 13.5 + y
        rr = 6.4 + gape * 1.6
        f.ball(mx - 2.4, my, rr + 0.4, rr + 1.2, RIND, lambda a, b: -1.0 if (b + a // 3) % 3 == 0 else 0.0)
        cells = {}
        for Y in range(int(my - rr) - 1, int(my + rr) + 2):
            for X in range(int(mx - rr) - 1, int(mx + rr) + 3):
                dx, dy = (X - mx - 0.6) / (rr * 0.8), (Y - my) / rr
                e = math.hypot(dx, dy)
                if e <= 1.0:
                    cells[X, Y] = (HUSK, 5 if dy < -0.5 else 4 if dy < 0.2 else 3) if e > 0.74 else (GUT, 1 if e < 0.55 else 3)
        f.paint(cells)
        if load > 0:
            px = {}
            seed_gourd(px, mx + 0.8, my + 0.6, 3.9 * min(1.0, load), 0.6 + (load - 1.0), 0.0)
            f.paint(px, False)
        # One eye over it, under a brow of bark.
        f.g(round(14 + x), round(1 + y - gape * 1.2), BROW, BARK, FERN, AMBER, rim=True)
        f.dot(AMBER, lit(t), (round(20 + x), round(5 + y - gape * 1.2)), (round(21 + x), round(5 + y - gape * 1.2)))
        for i in range(4):
            fx_, lift = step(k, -1.0 + i * 8.6, i * 0.25 + 0.62, 3.0, 3.0)
            hx = 3 + i * 5.6 + x
            vine(f, [(hx, 20.5 + y), ((hx + fx_) / 2 + (1.8 if i > 1 else -1.8), 21.5 + y * 0.5 - lift * 0.6), (fx_, 28 - lift)], 4.6, 2.6, BARK, 0.1, tex=bark, tip="bone")
        if out:
            px = {}
            seed_gourd(px, out[0], out[1], 5.0, out[2])
            f.paint(px)
        return f
    sway = (0, 1, 1, 0, 0, -1, -1, 0)
    A = {
        "idle": [draw(t=i / 6, d=(0, (0, 0, 0, 1, 1, 1)[i])) for i in range(6)],
        "walk": [draw(k=i / 8, t=i / 8, d=(round(sway[i] * 0.6), -(i % 4 in (1, 2)))) for i in range(8)],
        "wind": [draw(t=0.1, d=(-1, 0), squat=1, gape=0.0, load=1.0), draw(t=0.2, d=(-3, 0), squat=2, gape=0.6, load=1.2)],
        "hit": [draw(t=0.3, d=(3, 0), squat=-1, gape=1.4, load=0, out=(33, 21, 0.9)), draw(t=0.4, d=(1, 0), gape=1.3, load=0), draw(t=0.5, d=(-1, 0), squat=1, gape=1.0, load=0)],
        "rest": [draw(t=0.7, squat=1, gape=0.6, load=0), draw(t=0.9, gape=0.3, load=0.6)],
    }
    A["hold"] = A["idle"][:2]
    add("gourd_roller", 30, 76, A, (32, 20))


# =================================================================================================
# GLASS BUD: a crystal that grew instead of a flower, held up in claws of root
# =================================================================================================
FACETS = [
    "    45     ",
    "   3455    ",
    "   3455    ",
    "  334455   ",
    "  334455   ",
    " 23344555  ",
    " 23344455  ",
    "2233444555 ",
    "2233444455 ",
    "12333444455",
    "12233444445",
    "12223344444",
    " 1223344443",
    " 1122334433",
    "  112334333",
    "  11233433 ",
    "   1123332 ",
    "   112233  ",
    "    11222  ",
    "     122   ",
]


def glass_bud():
    def shard(f, x, y, deg, L, W, dark=0.0):
        """A six-sided spike of glass: a lit face, a dark face and a bright ridge between."""
        a = math.radians(deg)
        ca, sa = math.cos(a), math.sin(a)
        cells = {}
        R = int(L) + 3
        for Y in range(int(y) - R, int(y) + R + 1):
            for X in range(int(x) - R, int(x) + R + 1):
                dx, dy = X - x, Y - y
                u, v = (dx * ca + dy * sa) / L, -dx * sa + dy * ca
                if u < 0 or u > 1:
                    continue
                half = W / 2.0 * (0.75 + 0.8 * u if u < 0.35 else (1.0 - u) / 0.65 * 1.03)
                if abs(v) > max(0.5, half):
                    continue
                side = v * (1 if ca >= 0 else -1)
                s = (3.7 if side < -0.2 else 2.0) + 0.7 * u - dark
                if abs(v) < 0.55:
                    s = 4.6 - dark
                cells[X, Y] = (GLASS, max(1, min(5, round(s))))
        f.paint(cells)

    def draw(t=0.0, rise=0.0, open_=0.0, glow=0.0, rays=0):
        f = Fig()
        s = sw(t, 0, 0.8)
        # Roots that clutch the floor.
        for i, (x0, x1, h) in enumerate(((17, 26, 19.5), (7, -2.5, 19.5), (15, 20, 21), (9, 3.5, 21), (12, 12, 21))):
            vine(f, [(x0, 16.5), ((x0 + x1) / 2, h - 1), (x1, 22.5)], 3.6, 1.6, BARK, 1.0 - i * 0.22, tex=bark, tip="bone" if i < 4 else None)
        # Small shards behind, one each side.
        shard(f, 7.5 - open_, 15, -128 - open_ * 10, 11, 5.4, 0.8)
        shard(f, 16.5 + open_, 15, -50 + open_ * 10, 10, 5.0, 0.8)
        for dg, L in ((214, 8), (-34, 8)):
            petal(f, 11.5, 16, dg + s * 3 + (-8 if dg > 0 else 8) * open_, L + 2, 5.5, FERN, rib=True, dark=0.5)
        # The great crystal.
        top = round(-7 - rise * 3 + s * 0.6)
        q = Fig()
        q.g(6, top, FACETS, GLASS)
        if glow:
            for (x, y), c in list(q.px.items()):
                if math.hypot((x - 11.5) / 5.0, (y - top - 10) / 9.0) < glow:
                    q.px[x, y] = (GLASS, min(5, c[1] + 2))
        # A light inside that climbs the ridge.
        for j in range(3):
            yy = top + 16 - round(((t + j / 3.0) % 1.0) * 14)
            q.dot(GLASS, 5, (11, yy), (12, yy)); q.dot(GLASS, 5, (11, yy - 1))
        f.paint(q.px)
        # Claws of husk that hold it, thrown wide when it fires.
        for i, side in enumerate((-1, 1)):
            w = open_ * 4.0
            pts = [(12 + side * 3, 18), (12 + side * (8.5 + w * 0.5), 14), (12 + side * (8 + w), 7), (12 + side * (4.5 + w * 1.3), 3.5 - w * 0.2)]
            vine(f, pts, 4.0, 1.6, HUSK, 0.6 if side > 0 else 0.0, tip="bone")
        f.g(7, 14, ["  3 445 5  ", " 334h4455 4", "2334hi44455", " 233hih444 ", " 1233hh344 ", "  1122333  "], BARK, FERN, AMBER, rim=True)
        f.dot(AMBER, lit(t), (12, 16), (12, 17), (13, 17))
        if rays:
            for i in range(8):
                a = math.radians(i * 45 + 22)
                for r in range(9, 9 + rays):
                    f.put(round(11.5 + r * math.cos(a)), round(top + 8 + r * math.sin(a)), GLASS, 5 if r < 11 else 4)
        specks(f, GLASS, t, ((2, 9), (21, 6), (18, 13)), 7.0)
        return f
    A = {
        "idle": [draw(t=i / 6) for i in range(6)],
        "wind": [draw(t=0.1, rise=0.3, open_=0.3, glow=0.4), draw(t=0.2, rise=0.8, open_=0.7, glow=0.8)],
        "hit": [draw(t=0.3, rise=1.4, open_=1.0, glow=1.2, rays=5), draw(t=0.45, rise=1.0, open_=0.9, glow=0.9, rays=2), draw(t=0.6, rise=0.5, open_=0.6, glow=0.5)],
        "rest": [draw(t=0.8, rise=0.2, open_=0.3, glow=0.2), draw(t=0.95, open_=0.1)],
    }
    A["hold"] = [draw(t=0.0, open_=0.3, glow=0.25), draw(t=0.5, open_=0.35, glow=0.4)]
    add("glass_bud", 24, 60, A, (12, 0), link_tip=(12, 2))


# =================================================================================================
# HUSH MOSS: a drifting cowl of moss, and in it a face with its mouth sewn shut
# =================================================================================================
def hush_moss():
    MASK = [
        "  33445  ",
        " 2344455 ",
        "234444555",
        "23#4445##",
        "2##ij4#ij",
        "123444444",
        "123334445",
        " 1#3#4#4 ",
        " 12#3#4# ",
        "  123334 ",
        "   1223  ",
    ]

    def wing(f, x, y, beat, side, dark):
        """A leaf wing, ragged at its hem; beat -1 down to 1 up."""
        for i, (dg, L, W) in enumerate(((196, 15, 6.5), (172, 13, 6.0), (150, 9.5, 5.0))):
            petal(f, x - i * 0.5, y + i * 1.5, dg + beat * 34 + side * 6, L, W, HUSH if i else MOSS, bend=-3.0 * beat, rib=True, dark=dark + 0.25 * i, fat=0.85)

    def draw(t=0.0, beat=0.0, d=(0, 0), lean=0.0, open_=0.0, head=(0, 0)):
        f = Fig()
        x, y = d
        wing(f, 9 + x, 7 + y, beat, 1, 1.1)
        # Moss hangs from it in long strands that trail behind.
        for i in range(8):
            sx = 3.5 + i * 2.0 + x
            L = (9, 13, 11, 15, 12, 14, 9, 7)[i]
            pts = [(sx, 10 + y), (sx - lean * 0.35 + sw(t, i * 0.13, 0.8), 10 + L * 0.5 + y), (sx - lean + sw(t, i * 0.13 + 0.2, 1.8), 10 + L * (1 - 0.03 * abs(lean)) + y)]
            vine(f, pts, 2.4, 1.0, MOSS if i % 2 else HUSH, 0.9 if i % 2 == 0 else 0.3, tip=RUNE if i in (1, 3, 5) else None)
        # The cowl.
        def cowl(q):
            q.ball(9.5, 6.5, 9.2, 8.6, MOSS, lambda a, b: -1.2 if rnd((a + b // 2) // 2, b // 2, 9) < 0.28 else 0.9 if rnd((a + b // 2) // 2, b // 2, 9) > 0.74 else 0.0, clip=lambda a, b: b < 12)
            for i, a in enumerate(range(1, 19, 2)):
                q.dot(MOSS, 3 if i % 2 else 2, (a, 12), (a, 13 + i % 2)); q.dot(MOSS, 1, (a + 1, 12))
        lay(f, x, y, cowl)
        for dg, L in ((-128, 7), (-104, 6)):
            petal(f, 6 + x, 0 + y, dg + sw(t, L * 0.1, 5) - lean, L, 3.4, HUSH, rib=True)
        hx, hy = round(9 + x + head[0]), round(3 + y + head[1])
        f.g(hx, hy, MASK, HUSK, FERN, RUNE, rim=True)
        f.dot(RUNE, lit(t), (hx + 4, hy + 4), (hx + 8, hy + 4))
        if open_:
            # The stitches part and the spores come out.
            for i in range(5):
                f.dot(HUSH, 5 if i % 2 else 4, (hx + 8 + round(open_ * (2 + i)), hy + 8 + (i * 7) % 4 - 1))
        wing(f, 8 + x, 8 + y, beat * 0.9 + 0.08, -1, 0.0)
        return f
    beats = [math.sin(2 * math.pi * i / 8) for i in range(8)]
    bob = (0, 1, 1, 1, 0, -1, -1, -1)
    A = {
        "idle": [draw(t=i / 8, beat=beats[i] * 0.8, d=(0, bob[i]), lean=1.5) for i in range(8)],
        "walk": [draw(t=i / 8, beat=beats[i], d=(1, bob[i]), lean=6.5, head=(1, 0)) for i in range(8)],
        "wind": [draw(t=0.1, beat=0.9, d=(-2, -1), lean=-1, head=(-1, 0)), draw(t=0.2, beat=1.2, d=(-3, -2), lean=-3, head=(-1, -1))],
        "hit": [draw(t=0.3, beat=-1.1, d=(3, 1), lean=5, head=(2, 1), open_=1.0), draw(t=0.4, beat=-0.8, d=(2, 1), lean=6, head=(2, 1), open_=1.8), draw(t=0.55, beat=-0.2, d=(1, 0), lean=4, head=(1, 0))],
        "rest": [draw(t=0.7, beat=0.4, lean=2), draw(t=0.9, beat=0.1, lean=1.5)],
    }
    add("hush_moss", 22, 64, A, (19, 11))


# =================================================================================================
# TWINBUD: half a flower on two feet, looking for its other half
# =================================================================================================
def twinbud():
    FACE = [
        "  3445 ",
        " 234455",
        "2344445",
        "23##4##",
        "2#ij#ij",
        "123444 ",
        " 12333 ",
    ]

    def draw(d=(0, 0), k=None, t=0.0, hand=(14, 11), far=(12, 12), fan=0.0, orb=0.0, head=(0, 0)):
        f = Fig()
        x, y = d
        for base, ph, dk in ((10.5, 0.5, 1.0), (6.5, 0.0, 0.0)):
            fx_, lift = step(k, base, ph, 3.4, 3.0)
            vine(f, [(8.5 + (base - 8.5) * 0.4 + x, 12.5 + y), ((8.5 + fx_) / 2 + 1.0 + x * 0.5, 14.5 + y * 0.5 - lift * 0.4), (fx_, 16 - lift)], 2.4, 1.7, BARK, dk)
            claw_foot(f, fx_, 16 - lift, BARK, dk, 1.6, (-1.2, 2.4), h=1.6, lift=lift)
        hx, hy = 5 + x + head[0], 1 + y + head[1]
        # Petals on the one side only: the other is a clean, glowing cut.
        for i, (dg, L) in enumerate(((158, 8.5), (188, 9.0), (218, 9.0), (248, 8.5), (278, 7.5))):
            petal(f, hx + 3, hy + 4, dg + sw(t, i * 0.15, 4) - fan * 8, L + fan, 5.0, ROSE, rib=True, dark=0.5 - 0.15 * i)
        vine(f, [(9 + x, 9.5 + y), ((9 + far[0]) / 2 + x, 11.5 + y), (far[0] + x, far[1] + y)], 1.9, 1.3, FERN, 1.0)
        # A bud for a body, a leaf wrapped round it.
        f.ball(8.5 + x, 11 + y, 3.4, 3.4, FERN)
        petal(f, 7 + x, 9 + y, 70 + sw(t, 0.2, 5), 6.5, 4.4, FERN, rib=True, dark=-0.3)
        petal(f, 9 + x, 9 + y, 118 + sw(t, 0.4, 5), 6, 4.0, ROSE, dark=0.2)
        f.g(hx, hy, FACE, HUSK, FERN, AMBER, rim=True)
        f.dot(AMBER, lit(t), (hx + 3, hy + 4), (hx + 6, hy + 4))
        for i, (qx, qy) in enumerate(((4, -1), (5, -1), (6, 0))):
            f.dot(AMBER, 5 if (i + int(t * 6)) % 2 else 3, (hx + qx, hy + qy))
        vine(f, [(8 + x, 10 + y), ((8 + hand[0]) / 2 + x - 0.4, (10 + hand[1]) / 2 + y + 1.2), (hand[0] + x, hand[1] + y)], 2.0, 1.4, FERN, 0, tip=HUSK)
        if orb:
            f.ball(hand[0] + 1.5 + x, hand[1] - 1 + y, orb, orb, ROSE, lo=3, hi=5)
            f.dot(ROSE, 5, (round(hand[0] + 1.5 + x), round(hand[1] - 1 + y)))
        return f
    A = {
        "idle": [draw(t=i / 4, d=(0, (0, 0, 1, 1)[i]), hand=(13, 12)) for i in range(4)],
        "walk": [draw(k=i / 8, t=i / 8, d=(0, (0, 0, -1, -1)[i % 4]), hand=(12.5 + sw(i / 8, 0, 1.6), 12), far=(12 - sw(i / 8, 0, 1.6), 12), fan=0.6) for i in range(8)],
        "wind": [draw(t=0.1, d=(-1, 0), hand=(4, 7), far=(13, 10), orb=1.2), draw(t=0.2, d=(-1, 1), hand=(2, 4), far=(14, 9), orb=2.0, fan=-1)],
        "hit": [draw(t=0.4, d=(1, -1), hand=(16, 7), far=(5, 12), fan=2.0, head=(1, 0)), draw(t=0.5, d=(1, 0), hand=(16, 9), far=(5, 12), fan=1.4), draw(t=0.65, hand=(15, 11), fan=0.6)],
        "rest": [draw(t=0.8, hand=(14, 12)), draw(t=0.95, hand=(13, 12))],
    }
    A["hold"] = A["idle"][:2]
    add("twinbud", 18, 46, A, (17, 6))


# =================================================================================================
# BIGBLOOM: the two of them wound into one, a whole flower at last
# =================================================================================================
def bigbloom():
    FACE = [
        "   34455   ",
        "  3444555  ",
        " 334444455 ",
        "23##444##45",
        "2##ij4##ij4",
        "2#hij4#hij4",
        "12334444445",
        " 1233##4445",
        " 1123h3444 ",
        "  1122333  ",
    ]

    def draw(d=(0, 0), k=None, t=0.0, hands=((25, 13), (3, 14)), orb=2.4, fan=0.0, head=(0, 0), flare=0):
        f = Fig()
        x, y = d
        cx, cy = 14 + x + head[0], 4 + y + head[1]
        for i, (base, ph, dk) in enumerate(((20.0, 0.5, 1.0), (7.0, 0.25, 0.9))):
            fx_, lift = step(k, base, ph, 3.6, 3.6)
            vine(f, [(14 + (base - 14) * 0.4 + x, 18 + y), ((14 + fx_) / 2 + (2 if base > 14 else -2), 21 + y * 0.5 - lift * 0.5), (fx_, 26 - lift)], 4.0, 2.4, OAK, dk, tip="bone")
        vine(f, [(16 + x, 12 + y), (21 + x, 15.5 + y), (hands[1][0] + x if hands[1][0] > 14 else 19 + x, hands[1][1] + y)] if hands[1][0] > 14 else [(12 + x, 12 + y), (6 + x, 15.5 + y), (hands[1][0] + x, hands[1][1] + y)], 3.2, 2.0, BARK, 0.9)
        # Two rings of petals, one from each twin.
        for ring, (n, L, W, ramp, dk) in enumerate(((9, 14.5, 7.4, WINE, 0.5), (8, 11.5, 7.0, ROSE, -0.1))):
            for i in range(n):
                dg = i * 360.0 / n + ring * 22 + sw(t, i * 0.17 + ring * 0.4, 4) + 6 * math.sin(2 * math.pi * t) * ring
                sq = 0.86 + 0.14 * abs(math.cos(math.radians(dg)))
                petal(f, cx, cy, dg, (L + fan * 1.4) * sq, W, ramp, rib=True, dark=dk)

        def body(q):
            # Two stalks wound round each other, sap light where they cross.
            for ph, ramp, dk in ((0.0, BARK, 0.7), (0.5, FERN, 0.0)):
                pts = [(14 + 4.2 * math.sin(2 * math.pi * (u * 1.15 + ph) + 0.5) * (1 - 0.25 * u), 24 - 15 * u) for u in (0, 0.17, 0.33, 0.5, 0.67, 0.83, 1.0)]
                vine(q, pts, 6.0, 4.4, ramp, dk, tex=bark if ramp == BARK else None)
            for px, py in ((14, 20), (13, 16), (15, 12)):
                q.dot(AMBER, lit(t, py * 0.1), (px, py), (px + 1, py)); q.dot(AMBER, 3, (px, py + 1), (px - 1, py))
            for px, dg in ((9, 160), (19, 22)):
                petal(q, px, 18, dg, 7, 5, FERN, rib=True)
        lay(f, x, y, body)
        # Two half masks, one of each twin, and the light in the seam.
        fx0, fy0 = round(cx) - 5, round(cy) - 4
        f.g(fx0, fy0, FACE, HUSK, WINE, AMBER, rim=True)
        for (qx, qy), c in list(f.px.items()):
            if c[0] == HUSK and fx0 <= qx < fx0 + 5 and fy0 <= qy < fy0 + 10 and isinstance(c, tuple):
                f.px[qx, qy] = (BARK, c[1])
        for j in (0, 1, 2, 7, 8, 9):
            f.dot(AMBER, 5 if (j + int(t * 6)) % 3 else 4, (fx0 + 5, fy0 + j))
        for qx in (4, 5, 9, 10):
            f.dot(AMBER, lit(t), (round(cx) - 5 + qx, round(cy)))
        for i, (base, ph) in enumerate(((23.0, 0.0), (3.5, 0.75))):
            fx_, lift = step(k, base, ph, 3.8, 4.0)
            vine(f, [(14 + (base - 14) * 0.6 + x, 21 + y), ((14 + (base - 14) * 0.6 + fx_) / 2 + (2.6 if base > 14 else -2.6), 21 + y * 0.5 - lift * 0.6), (fx_, 26.5 - lift)], 3.8, 2.4, BARK, 0.1, tex=bark, tip="bone")
        h = hands[0]
        vine(f, [(18.5 + x, 14 + y), (22 + x, 17 + y), (h[0] + x, h[1] + y)], 3.2, 2.2, FERN, 0)
        for (qx, qy), r in ((h, orb), (hands[1], orb * 0.8)):
            if r > 0:
                f.ball(qx + x, qy - 2 + y, r, r, ROSE, lo=3, hi=5)
                f.dot(AMBER, 5, (round(qx + x), round(qy - 2 + y)), (round(qx + x) - 1, round(qy - 2 + y)))
                a = 2 * math.pi * t * 2
                f.dot(AMBER, 4, (round(qx + x + (r + 1.6) * math.cos(a)), round(qy - 2 + y + (r + 1.6) * math.sin(a))), (round(qx + x - (r + 1.6) * math.cos(a)), round(qy - 2 + y - (r + 1.6) * math.sin(a))))
        if flare:
            for i in range(7):
                a = math.radians(-50 + i * 17)
                for r in range(4, 4 + flare):
                    f.put(round(h[0] + x + r * math.cos(a)), round(h[1] - 2 + y + r * math.sin(a)), AMBER if i % 2 else ROSE, 5 if r < 6 else 4)
        specks(f, AMBER, t, ((2, 2), (26, -2), (14, -9)), 6.0)
        return f
    A = {
        "idle": [draw(t=i / 6, d=(0, (0, 0, 0, 1, 1, 1)[i]), hands=((24, 14), (2.5, 14))) for i in range(6)],
        "walk": [draw(k=i / 8, t=i / 8, d=(0, (0, 0, -1, -1)[i % 4]), hands=((24 + sw(i / 8), 14), (3 - sw(i / 8), 14))) for i in range(8)],
        "wind": [draw(t=0.1, d=(-1, 0), hands=((18, 6), (0, 9)), orb=3.0, fan=-1.0), draw(t=0.2, d=(-2, 1), hands=((14, 0), (-1, 5)), orb=4.0, fan=-1.8)],
        "hit": [draw(t=0.35, d=(2, -1), hands=((28, 9), (3, 17)), orb=1.0, fan=1.8, head=(1, 0), flare=5), draw(t=0.45, d=(2, 0), hands=((28, 11), (3, 17)), orb=0, fan=1.4, head=(1, 0), flare=2), draw(t=0.6, d=(1, 0), hands=((26, 13), (3, 16)), orb=0.8, fan=0.8)],
        "rest": [draw(t=0.8, hands=((25, 14), (3, 15)), orb=1.4), draw(t=0.95, hands=((24, 14), (3, 14)), orb=2.0)],
    }
    A["hold"] = A["idle"][:2]
    add("bigbloom", 28, 76, A, (29, 7))


# =================================================================================================
# EMBER POPPY: a burning flower on thin legs, all eye, and a wick it points with
# =================================================================================================
def ember_poppy():
    def draw(d=(0, 0), k=None, t=0.0, aim=0.0, flare=0.0, hand=(15, 12), look=(0, 0), spit=0):
        f = Fig()
        x, y = d
        for base, ph, dk in ((11.0, 0.5, 1.0), (6.5, 0.0, 0.0)):
            fx_, lift = step(k, base, ph, 3.8, 3.4)
            vine(f, [(8.5 + x, 12.5 + y), ((8.5 + fx_) / 2 + 1.4 + x * 0.5, 14 + y * 0.5 - lift * 0.5), (fx_, 16 - lift)], 2.4, 1.8, HUSK, dk + 0.4)
            f.dot(HUSK, 4 - round(dk), (round(fx_) + 1, 16 - lift)); f.dot(HUSK, 3 - round(dk), (round(fx_), 16 - lift))
        # A skirt of singed leaves.
        for i, dg in enumerate((136, 92, 50)):
            petal(f, 8.5 + x, 9 + y, dg + sw(t, i * 0.2, 6), 5.4, 4.2, FERN, dark=0.3 - 0.3 * i)
        vine(f, [(8 + x, 11 + y), (8.6 + x, 8 + y), (9 + x + look[0] * 0.5, 4.5 + y)], 2.8, 2.2, FERN, 0)
        # The bloom, half from the side: four broad crumpled petals round a black heart.
        a = math.radians(aim)
        cx, cy = 9.5 + x + look[0], 2.0 + y + look[1]
        for i, (dg, L, W, dk) in enumerate(((180, 9.5, 11, 1.1), (-128, 10.5, 11, 0.5), (118, 8.5, 9.5, 0.9), (-62, 9.0, 9.5, -0.5), (62, 7.5, 8.5, 0.2))):
            petal(f, cx - 0.4, cy, dg + aim * 0.5 + sw(t, i * 0.23, 5), L + flare * 1.6, W, POPPY, dark=dk, fat=1.25)
        f.ball(cx + 0.6 * math.cos(a), cy + 0.6 * math.sin(a), 3.2, 3.2, SOOT, lo=1, hi=2)
        ex, ey = round(cx + 1.4 * math.cos(a)), round(cy + 1.4 * math.sin(a))
        f.g(ex - 1, ey - 1, ["bcd", "cee", "bdd"], SOOT, AMBER)
        f.dot(AMBER, lit(t), (ex, ey), (ex + 1, ey))
        for i in range(6):
            q = 2 * math.pi * (i / 6.0) + 0.3
            f.dot(AMBER, 3 if (i + int(t * 6)) % 3 else 5, (round(cx + 0.6 + 3.9 * math.cos(q)), round(cy + 3.9 * math.sin(q))))
        # The wick: a long stamen with a live coal on its end.
        hx, hy = hand[0] + x, hand[1] + y
        vine(f, [(9.5 + x, 9.5 + y), ((9.5 + hand[0]) / 2 + x, max(9.5, hand[1]) + 1.2 + y), (hx, hy)], 1.8, 1.2, FERN, -0.2)
        f.g(round(hx), round(hy) - 2, [" d ", "dee", "cde", " c "], SOOT, AMBER, rim=True)
        for i in range(2):
            w = (t + i * 0.5) % 1.0
            if w < 0.8:
                f.dot(AMBER if i else POPPY, 4, (round(hx + 1 + sw(w, i * 0.4, 1.0)), round(hy - 3 - 4 * w)))
        if spit:
            for r in range(3, 3 + spit):
                f.put(round(cx + (r + 1.5) * math.cos(a)), round(cy + (r + 1.5) * math.sin(a)), AMBER, 5 if r < 6 else 4)
        return f
    A = {
        "idle": [draw(t=i / 4, d=(0, (0, 0, 1, 1)[i]), hand=(15, 11)) for i in range(4)],
        "walk": [draw(k=i / 8, t=i / 8, d=(0, (0, 0, -1, -1)[i % 4]), hand=(15 + sw(i / 8, 0, 0.8), 11), look=(1, 0)) for i in range(8)],
        "wind": [draw(t=0.1, d=(-1, 0), look=(-1, 0), hand=(13, 12), flare=-0.8), draw(t=0.2, d=(-1, 1), look=(-2, 0), hand=(12, 13), flare=-1.6)],
        "hit": [draw(t=0.4, d=(1, 0), look=(2, 0), hand=(16, 9), flare=1.6, spit=6), draw(t=0.5, d=(1, 0), look=(1, 0), hand=(16, 10), flare=1.2, spit=3), draw(t=0.65, hand=(15, 11), flare=0.6)],
        "rest": [draw(t=0.8, hand=(15, 11), flare=0.2), draw(t=0.95, hand=(15, 11))],
    }
    A["hold"] = A["idle"][:2]
    add("ember_poppy", 18, 48, A, (17, 2), wick_tip=(16, 10))


# --- icons -----------------------------------------------------------------------------------------
def i_hush(f):  # a mouth sewn shut under hanging moss
    f.g(1, 1, [
        "3443443334434.",
        "23423432243332",
        "12.232.123.22.",
        ".2..1...2...1.",
        "....cdddc.....",
        "..cddeeeddc...",
        ".cdee#dd#eedc.",
        ".cd#######ddc.",
        ".bcdd#cc#ddcb.",
        "..bccdddcccb..",
        "....bcccb.....",
        ".1....1.....2.",
        ".2...12..1..1.",
        "..............",
    ], MOSS, ROSE)


def i_twine(f):  # two stems wound into one flower
    for i in range(5):
        petal(f, 7.5, 5, i * 72 - 90, 5.6, 4.6, ROSE, rib=True, rim=True)
    f.ball(7.5, 5, 1.6, 1.6, AMBER, lo=3, hi=5)
    vine(f, [(2, 14), (5, 12.5), (9.5, 11), (6.5, 8.5)], 2.0, 1.6, FERN, 0)
    vine(f, [(13, 14), (10, 12.5), (5.5, 11), (8.5, 8.5)], 2.0, 1.6, HUSK, 0)


def build():
    for fn in (pitcher_pit, gourd_roller, glass_bud, hush_moss, twinbud, bigbloom, ember_poppy):
        fn()
    icon("icon_hush", i_hush)
    icon("icon_twine", i_twine)


# =================================================================================================
# EFFECTS
# =================================================================================================
def build_fx():
    S = {
        "shard": ([["...dd......", "bb.cdeee...", ".bccdddeeee", "bb.bccdd...", "...bb......"], [".b.dd......", "b.ccdeee...", "bbccdddeeee", "b..bccdd...", ".b.bb......"]], [GLASS, GLASS], True),
        "mote": ([["..cd..", "b.ddee", "bcdeee", ".bcdd."], [".bcd..", "..ddee", "bcdeee", "b.cdd."]], [HUSH, HUSH], True),
        "bud": ([["..bcd..", "g.cdde.", ".hcdeee", "g.bcdd.", "..abc.."], [".hbcd..", "..cdde.", "ghcdeee", "..bcdd.", ".habc.."]], [HUSK, ROSE, AMBER], True),
        "heart": ([["..h..cddd..", "h..cddeeed.", ".hcddeWWeed", "hhcddeWWeed", ".hcddeWWeed", "h..cddeeed.", "..h..cddd.."], [".h...cddd..", "..hcddeeed.", "h.cddeWWeed", ".hcddeWWeed", "h.cddeWWeed", "..hcddeeed.", ".h...cddd.."]], [HUSK, ROSE, AMBER], True),
        "ember": ([["b...hh...", ".bchiijj.", "b.chijjjj", ".bchiijj.", "b...hh..."], [".b..hh...", "b.chiijj.", ".bchijjjj", "b.chiijj.", ".b..hh..."]], [SOOT, POPPY, AMBER], False),
    }
    names, rows, m = [], [], 9
    for k, (fr, ramps, solid) in S.items():
        names.append(k)
        tools = [Tool(q, ramps, ((max(len(x) for x in q) - 1) / 2.0, (len(q) - 1) / 2.0)) for q in fr]
        for deg in fx.DIRS:
            row = [tools[(0, 1, 0)[i]].at((m, m), deg) for i in range(3)]
            rows.append([fx.lined(px) if solid else px for px in row])
    fx.sheet("shot_plants_more", 19, rows, names=names, dirs=9)

    # The rolling gourd: twelve steps of a turn.
    row = []
    for i in range(12):
        px = {}
        seed_gourd(px, 8, 8, 6.4, i * 2 * math.pi / 12)
        row.append(fx.lined(px))
    fx.sheet("gourd_roll", 17, [row], names=["gourd"])

    # A tuft of hanging moss, four kinds, longest in its middle, that grows in over four frames.
    rows = []
    for v in range(4):
        row = []
        for k in range(4):
            px = {}
            n = 4 + v % 2
            for i in range(n):
                mid = 1.0 - abs(i - (n - 1) / 2.0) / (n / 2.0)
                L = max(1, round((2 + 7 * mid + 3 * rnd(i, v, 3)) * (0.25 + 0.25 * k)))
                x = 8 - n + i * 2 + round(rnd(i, v, 8) * 0.8)
                for j in range(L):
                    q = x + round(math.sin(j * 0.5 + i + v) * 0.7)
                    c = MOSS if (i + v) % 3 else HUSH
                    px[q, 3 + j] = (c, 4 if j < 2 else 3 if j % 3 else 2)
                    if j < L * 0.45:
                        px[q + 1, 3 + j] = (c, 2 + (j + i) % 2)
                if k == 3 and mid > 0.7:
                    px[x + round(math.sin((L - 1) * 0.5 + i + v) * 0.7), 3 + L] = (RUNE, 4)
            row.append(fx.lined(px))
        rows.append(row)
    fx.sheet("hush_tuft", 17, rows, names=["a", "b", "c", "d"])

    # The mark over a lit zombie: a poppy of flame that turns its petals.
    row = []
    for i in range(8):
        f = Fig()
        t = i / 8.0
        for j in range(5):
            a = j * 72 - 90 + 72 * t
            petal(f, 8, 8, a, 6.4 + sw(t, j * 0.2, 0.7), 4.6, POPPY, rib=(AMBER, 3), dark=-0.3 + 0.12 * j)
        f.ball(8, 8, 1.8, 1.8, AMBER, lo=4, hi=5)
        row.append(fx.lined(f.px))
    fx.sheet("ember_mark", 17, [row], names=["mark"])
