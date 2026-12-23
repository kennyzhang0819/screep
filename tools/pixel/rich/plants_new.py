"""New troops of the Plants pack: the fern thrower, the sun strider, the seed vault, the thorn assassin and
the watching seed. Built from the same petals, vines and bark as plants.py."""
import math
import core, fx
from core import Fig, Tool, rnd
from rig import AIMS
from plants import (petal, thorn, vine, curve, lay, sw, lit, bark, stride, specks, crescent, add, made,
                    BARK, OAK, HUSK, MOSS, FERN, AMBER, RUNE, WINE)

core.RAMPS.update({
    "pnew_frond": ["#16260f", "#32551c", "#5b8a26", "#95bd35", "#d0e661", "#f8fab4"],
    "pnew_birch": ["#3a2220", "#7f4d3a", "#bd8459", "#e9bd88", "#fde6ba", "#fffcea"],
    "pnew_reed":  ["#1f2412", "#424d22", "#6d7a34", "#a0a94c", "#d3d47c", "#f6f2c0"],
    "pnew_dead":  ["#19141a", "#332a33", "#55474c", "#7f6b63", "#aa937e", "#d8c5a6"],
    "pnew_rust":  ["#2a1310", "#5c2a1c", "#934a26", "#c8763a", "#eaac62", "#fadc9f"],
    "pnew_void":  ["#061c20", "#0b3438", "#14706c", "#38c4a2", "#a2f6d0", "#f4fff6"],
})
FROND, BIRCH, REED, DEAD, RUST, VOID = ("pnew_" + k for k in ("frond", "birch", "reed", "dead", "rust", "void"))


def step(k, base, ph, reach, high):
    x, up = stride(k, base, ph, reach, high)
    return x, round(up)


def frond(f, pts, L, ramp, dark=0.0, gap=2, stem=None):
    """A fern frond: a rib through `pts` with leaflets each side, long by the root and short at the tip."""
    line = curve(pts, 12)
    n = len(line) - 1
    walk, last, cells, web = 0.0, 0.0, {}, {}
    for i in range(1, n + 1):
        (x0, y0), (x1, y1) = line[i - 1], line[i]
        walk += math.hypot(x1 - x0, y1 - y0)
        u = i / n
        if walk - last >= gap and u > 0.06:
            last = walk
            a = math.atan2(y1 - y0, x1 - x0)
            for s in (-1, 1):
                l = L * (1.0 - u) ** 0.7 * (0.75 + 0.25 * min(1.0, u * 5)) + 0.8
                b = a + s * math.radians(66)
                up = -math.sin(b)
                for j in range(1, round(l) + 1):
                    q = (round(x1 + math.cos(b) * j - math.cos(a) * j * 0.15), round(y1 + math.sin(b) * j + 0.03 * j * j))
                    v = 2.9 + 0.9 * up + (0.7 if j >= l - 1 else 0) - dark + 0.5 * u
                    cells[q] = (ramp, max(1, min(5, round(v))))
                    if j <= l * 0.55:
                        for g in (-1, 1):
                            web.setdefault((round(q[0] + math.cos(a) * g), round(q[1] + math.sin(a) * g)), (ramp, max(1, round(1.7 + 0.5 * up - dark * 0.7))))
    for i, (x, y) in enumerate(line):
        cells[round(x), round(y)] = (stem or ramp, max(1, min(4, round((2 if stem is None else 3) - dark * 0.6 + (1.4 if i > n * 0.8 else 0)))))
    f.paint({**web, **cells})


# =================================================================================================
# GLAIVE FERN: a runner under a cape of fronds, a leaf of amber strapped to her arm to throw
# =================================================================================================
GLAIVE = Tool([
    "..de......",
    "...dde....",
    "....cdee..",
    ".....cdde.",
    ".....hcdee",
    "....4hjcde",
    "...34ijcde",
    "....2hicde",
    ".....hcdde",
    ".....bcdd.",
    "....bcdd..",
    "...bcc....",
    "..bc......",
], ["leather", AMBER, FROND], (5, 6))


def glaive_ferns():
    HEAD = [
        "  bcdd    ",
        " bcddeed  ",
        "bccdeeddde",
        "bcdcdcbbdde",
        "bccbb##b##b",
        "bbch3#i4#i",
        " bh2333344",
        "  12h34h3 ",
        "   12333  ",
    ]
    CREST = [
        " cdd ",
        "c  ed",
        "d d e",
        "c dde",
        "bc   ",
        " bc  ",
        "  c  ",
    ]
    CHEST = [
        " bcdd ",
        "bcdeed",
        "abhide",
        " bchd ",
        " abcd ",
        "  ghi ",
    ]

    def leg(f, hx, hy, foot, dark):
        fx_, lift = foot
        fy = 18 - lift
        kx, ky = (hx + fx_) / 2 + 1.8 + lift * 0.3, (hy + fy) / 2 - 0.6 - lift * 0.3
        vine(f, [(hx, hy), (kx, ky)], 2.7, 2.2, BIRCH, dark, straight=True)
        vine(f, [(kx, ky), (fx_, fy)], 2.2, 1.6, FROND, dark + 0.5, straight=True)
        f.dot(BIRCH, 4 - round(dark), (round(fx_) + 1, fy)); f.dot(BIRCH, 3 - round(dark), (round(fx_), fy)); f.dot(BIRCH, 5 - round(dark), (round(fx_) + 2, fy))

    def draw(feet=((6, 0), (12, 0)), d=(0, 0), hand=(14, 11), deg=0, far=(5, 12), t=0.0, flow=0.0, show=True, head=(0, 0), behind=False):
        f = Fig()
        x, y = d[0], d[1] - 2
        hx, hy = 7 + x + head[0], -2 + y + head[1]
        # The cape: long fronds from the shoulders, tips curling up as she runs.
        for i, (ex, ey, L, dk) in enumerate(((-9, 5, 3.4, 1.0), (-8, 11, 4.0, 0.5), (-4, 16, 4.2, 0.1))):
            w = sw(t, i * 0.17, 1.4)
            lx, ly = ex + x - flow * (0.25 + 0.1 * i), ey + y + w - flow * (0.25 + 0.25 * i)
            frond(f, [(9 + x, 7 + y), (4 + x - flow * 0.1, 6.5 + i * 2.4 + y + w * 0.3 - flow * 0.12 * i), (lx, ly), (lx - 1.5, ly - 2.0)], L, FROND, dk)
        if show and behind:
            f.paint(GLAIVE.at((hand[0] + x, hand[1] + y), deg))
        vine(f, [(12 + x, 8 + y), ((12 + far[0]) / 2 + x + 1, (8 + far[1]) / 2 + y + 1.4), (far[0] + x, far[1] + y)], 2.2, 1.7, BIRCH, 1.0)
        leg(f, 11 + x, 12.5 + y, feet[1], 1); leg(f, 9 + x, 12.5 + y, feet[0], 0)
        for i, (qx, dg, L, dk) in enumerate(((9, 128, 6, 0.4), (12, 58, 5.5, 0.4), (10.5, 92, 6, -0.2))):
            petal(f, qx + x, 11.5 + y, dg + sw(t, i * 0.23, 7) + flow * 1.6, L, 3.6, WINE if i == 2 else FROND, rib=True, dark=dk)
        f.g(8 + x, 7 + y, CHEST, WINE, FROND, AMBER, rim=True)
        # Two young fronds, still coiled, stand from her brow.
        f.g(hx - 1 - round(flow * 0.12), hy - 5 + round(sw(t, 0.2, 0.6)), CREST, WINE, FROND, rim=True)
        f.g(hx + 3 - round(flow * 0.12), hy - 6 + round(sw(t, 0.45, 0.6)), CREST, WINE, FROND, rim=True)
        f.g(hx, hy, HEAD, BIRCH, FROND, AMBER, rim=True)
        petal(f, hx + 2, hy + 4, 168 + sw(t, 0.1, 7) - flow * 0.6, 7, 3.4, FROND, dark=0.4)
        vine(f, [(9 + x, 8.5 + y), ((9 + hand[0]) / 2 + x - 0.6, (8.5 + hand[1]) / 2 + y + 1.4), (hand[0] + x, hand[1] + y)], 2.4, 1.9, BIRCH, 0)
        if show and not behind:
            f.paint(GLAIVE.at((hand[0] + x, hand[1] + y), deg))
        petal(f, 9.5 + x, 7.5 + y, 195 - flow * 0.5, 5, 3.6, FROND, rib=True, dark=-0.3)
        return f
    bob = (0, 0, -1, -1)
    go = lambda i: (step(i / 8, 8, 0.0, 4.6, 3.4), step(i / 8, 10, 0.5, 4.6, 3.4))
    A = {
        "idle": [draw(t=i / 4, d=(0, (0, 0, 1, 1)[i]), hand=(15, 12), deg=16 + sw(i / 4, 0, 4)) for i in range(4)],
        "walk": [draw(feet=go(i), d=(1, bob[i % 4]), t=i / 8, flow=9 + 2 * sw(i / 8), hand=(15 + sw(i / 8), 12), deg=24 + 6 * sw(i / 8), far=(5 - sw(i / 8, 0, 2), 12)) for i in range(8)],
        "wind": [draw(d=(-1, 0), feet=((5, 0), (13, 0)), hand=(5, 7), deg=-110, far=(17, 9), t=0.1, flow=-3),
                 draw(d=(-2, 1), feet=((4, 0), (14, 0)), hand=(1, 6), deg=-165, far=(18, 7), t=0.2, flow=-6, behind=True)],
        "hit": [draw(d=(1, -2), feet=((4, 1), (15, 2)), hand=(13, 0), deg=-55, far=(14, 10), t=0.4, flow=8),
                draw(d=(3, 0), feet=((2, 0), (17, 0)), hand=(19, 6), show=False, far=(3, 10), t=0.55, flow=16, head=(1, 0)),
                draw(d=(3, 1), feet=((2, 0), (17, 0)), hand=(17, 12), show=False, far=(3, 8), t=0.7, flow=12, head=(1, 1))],
        "rest": [draw(d=(2, 1), feet=((4, 0), (15, 0)), hand=(13, 13), show=False, far=(4, 11), t=0.85, flow=6),
                 draw(d=(1, 0), feet=((5, 0), (13, 0)), hand=(14, 12), deg=24, t=0.95, flow=2)],
    }
    A["hold"] = A["idle"][:2]
    add("glaive_fern", 20, 64, A, (19, 3))


# =================================================================================================
# SUN REED: a strider as tall as the trees, all leg, a burning sunflower for a head
# =================================================================================================
def reed(f, a, b, w, dark=0.0, joints=3, bow=0.0):
    """One length of a jointed reed: a pale ring and a dark line at every knuckle."""
    L = math.hypot(b[0] - a[0], b[1] - a[1])
    nx, ny = -(b[1] - a[1]) / L, (b[0] - a[0]) / L
    vine(f, [a, ((a[0] + b[0]) / 2 + nx * bow, (a[1] + b[1]) / 2 + ny * bow), b], w, w * 0.8, REED, dark)
    for i in range(1, joints + 1):
        u = i / (joints + 1.0)
        k = bow * 4 * u * (1 - u)
        x, y = a[0] + (b[0] - a[0]) * u + nx * k, a[1] + (b[1] - a[1]) * u + ny * k
        r = w / 2 + 0.1
        for s in (-1, 0, 1):
            X, Y = round(x + nx * r * s), round(y + ny * r * s)
            f.put(X, Y, REED, max(1, (5 if s != 1 else 4) - round(dark)))
            q = (round(X + (b[0] - a[0]) / L), round(Y + (b[1] - a[1]) / L))
            if q in f.px:
                f.put(q[0], q[1], REED, 1)


def sun_reeds():
    def sun(f, x, y, aim, t, flare, glow):
        """The head: a disc seen half from the side, facing `aim`. flare: petals spread and burn."""
        a = math.radians(aim)
        ax, ay = math.cos(a), math.sin(a)
        put = lambda u, v, s=0.8: (x + u * s * ax - v * ay, y + u * s * ay + v * ax)
        for ring, (n, L, W, ramp, dk, turn) in enumerate(((10, 13.5, 6.4, "fire", 0.9, 4), (9, 11.0, 6.8, "gold", -0.1, 20))):
            for i in sorted(range(n), key=lambda i: math.cos(math.radians(i * 360.0 / n + turn))):
                q = math.radians(i * 360.0 / n + turn + sw(t, i * 0.21 + ring * 0.3, 4))
                l = L * (0.8 + 0.28 * flare) * (1.0 + 0.1 * math.sin(2 * math.pi * (t * 2 + i * 0.37)))
                px, py = put(math.cos(q) * l, math.sin(q) * l)
                px, py = px - ax * (1.6 - 3.0 * (1 - flare)), py - ay * (1.6 - 3.0 * (1 - flare))
                petal(f, x, y, math.degrees(math.atan2(py - y, px - x)), max(3.0, math.hypot(px - x, py - y)), W, ramp, dark=dk, fat=0.8)
        # The dark seed disc and the lens standing out of it.
        cells = {}
        for Y in range(int(y) - 7, int(y) + 8):
            for X in range(int(x) - 7, int(x) + 8):
                dx, dy = X - x, Y - y
                u, v = (dx * ax + dy * ay) / 0.7, -dx * ay + dy * ax
                r = math.hypot(u, v)
                if r <= 5.6:
                    s = 1 if (X + Y) % 2 else 3 if v * ax < 0 else 2
                    cells[X, Y] = (BARK, s) if r > 3.6 else (AMBER, 1)
        f.paint(cells)
        cx, cy = x + ax * 1.6, y + ay * 1.6
        cells = {}
        for Y in range(int(cy) - 6, int(cy) + 7):
            for X in range(int(cx) - 6, int(cx) + 7):
                dx, dy = X - cx, Y - cy
                u, v = (dx * ax + dy * ay) / 0.8, -dx * ay + dy * ax
                r = math.hypot(u, v) / (3.3 + 0.6 * glow)
                if r <= 1.0:
                    s = 5 if r < 0.35 + 0.35 * glow else 4 if r < 0.72 + 0.2 * glow else 3
                    cells[X, Y] = (AMBER, s)
        f.paint(cells)
        if glow < 0.5:
            f.dot(AMBER, 5, (round(cx - 1), round(cy - 1)))
        return cx + ax * 2.5, cy + ay * 2.5

    def leg(f, hip, side, base, ph, k, x, y, dark):
        fx_, lift = step(k, base, ph, 5.5, 11.0)
        hx, hy = hip[0] + x, hip[1] + y
        fy = 42 - lift
        kx, ky = hx + side * 5.5 + (fx_ - base) * 0.35, hy - 2.5 - lift * 0.55
        ax, ay = fx_ - side * 0.8 + (1.5 if lift else 0) * -side, fy - 9 + lift * 0.15
        reed(f, (hx, hy), (kx, ky), 3.4, dark, 1)
        reed(f, (kx, ky), (ax, ay), 2.9, dark, 3, bow=-side * 1.6)
        reed(f, (ax, ay), (fx_, fy - 1), 2.2, dark, 0)
        for q in (-3.2, 3.2):
            vine(f, [(fx_, fy - 2.4), (fx_ + q * 0.6, fy - 1.6), (fx_ + q * (0.6 if lift else 1.0), fy + (1.0 if lift else 0))], 1.8, 1.0, REED, dark + 0.3, tip="bone")
        # A sheath leaf at the knee and a thorn on the ankle.
        petal(f, kx, ky + 0.5, 90 + side * 34 - lift * side, 8, 3.6, FERN, rib=True, dark=dark + 0.1)
        thorn(f, kx, ky, -90 + side * 26, 4.5, 2.2, BARK, dark=dark - 0.6)
        thorn(f, ax, ay, 90 + side * 120, 3, 1.6, "bone", dark=dark)

    PLATES = (
        (6, 3, ["   3444  ", " 33444455", "2334445h5", "2233344h4", "1222333h3", " 1112222 "]),
        (13, 0, ["   344445  ", " 334444455 ", "23344455h55", "223334444h4", "122233333h3", " 111222222 "]),
        (21, 3, ["  34445 ", "33444455", "2334445h", "1223334h", " 112223 "]),
    )

    def draw(aim=14.0, back=0.0, d=(0, 0), k=None, t=0.0, flare=0.55, glow=0.0, neck=0.0, spit=0):
        f = Fig()
        x, y = d
        lag = sw(t, -0.15, 0.8)
        leg(f, (15, 9), -1, 10.5, 0.5, k, x, y, 1.6); leg(f, (22, 9), 1, 29.0, 0.0, k, x, y, 1.6)
        # Roots and seed lanterns hang from the belly.
        for i, (px, L) in enumerate(((12, 7), (15, 11), (19, 8), (22, 10))):
            vine(f, [(px + x, 11 + y), (px + x + lag * 0.4, 11 + L * 0.6 + y), (px + x + lag * (1 + i % 2), 11 + L + y)], 1.6, 1.0, BARK, 0.7)
            if i % 2:
                bx, by = round(px + x + lag * 2), round(11 + L + y)
                f.g(bx - 1, by, [" h ", "hji", "ghh", " g "], BARK, FERN, AMBER, rim=True)
        # The neck, a green stalk drawn back like a heron's, the head carried before it.
        a = math.radians(aim)
        hx, hy = 35 + x + neck - back * math.cos(a), -7 + y + abs(neck) * 0.2 - back * math.sin(a) + aim * 0.03
        petal(f, 11 + x, 6 + y, 196 + sw(t, 0.0, 4), 13, 6, FERN, rib=True, dark=0.7, bend=2.5)
        petal(f, 11 + x, 5 + y, 214 + sw(t, 0.2, 4), 12, 5.5, FERN, rib=True, dark=0.2, bend=2.5)

        def body(q):
            q.ball(18, 7, 11.0, 5.6, BARK, bark)
            for px, py, rows in PLATES[::-1]:
                q.g(px, py, rows, BARK, FERN, AMBER, rim=True)
            for px, py in ((8, 10), (12, 11), (16, 11), (20, 11), (24, 10)):
                q.dot(AMBER, lit(t, px * 0.07), (px, py)); q.dot(AMBER, 3, (px + 1, py))
            q.dot(MOSS, 4, (15, 0), (16, 0), (17, 0), (8, 3), (9, 3)); q.dot(MOSS, 3, (14, 1), (17, 1), (18, 1), (7, 4), (9, 4), (16, 2), (10, 4)); q.dot(MOSS, 2, (15, 2), (8, 5))
            for px, dg, L in ((9, -128, 5), (14, -112, 6), (20, -100, 5)):
                thorn(q, px, 3 if px < 12 else 1, dg, L, 2.6, "bone")
        lay(f, x, y, body)
        vine(f, [(24 + x, 6 + y), (29.5 + x + neck * 0.3, 5.5 + y), (29 + x + neck * 0.5, -1.5 + y), (hx - math.cos(a) * 1.5, hy - math.sin(a) * 1.5)], 4.4, 3.0, FERN, 0.1)
        petal(f, 29 + x + neck * 0.4, 1 + y, 165 + sw(t, 0.4, 5), 7, 3.6, FERN, rib=True)
        tip = sun(f, hx, hy, aim, t, flare, glow)
        if spit:
            for j in range(spit):
                u = 2.0 + j
                w = max(0, round(2.4 - j * 0.35))
                for v in range(-w, w + 1):
                    X, Y = round(tip[0] + math.cos(a) * (u - 2) - v * math.sin(a)), round(tip[1] + math.sin(a) * (u - 2) + v * math.cos(a))
                    f.put(X, Y, AMBER, 5 if abs(v) < 2 else 4)
        leg(f, (8, 10), -1, -1.0, 0.0, k, x, y, 0); leg(f, (28, 10), 1, 41.0, 0.5, k, x, y, 0)
        specks(f, AMBER, t, ((33, -17), (41, -14), (27, -13)), 6.0)
        return f, tip
    A = {
        "idle": [draw(d=(0, (0, 0, 1, 1, 1, 0)[i]), t=i / 6, neck=sw(i / 6, 0, 0.7), aim=14 + sw(i / 6, 0.1, 3))[0] for i in range(6)],
        "walk": [draw(d=(0, (1, 0, -1, 0)[i % 4]), k=i / 8, t=i / 8, neck=1 + sw(i / 8 * 2, 0, 1.0), aim=14 + sw(i / 8 * 2, 0.2, 4))[0] for i in range(8)],
    }
    tips = []
    for i, aim in enumerate(AIMS):
        tips.append(draw(aim, glow=1.0, flare=1.0)[1])
        A["wind@%d" % i] = [draw(aim * 0.7, back=1.5, t=0.1, flare=0.15, glow=0.3, neck=-2)[0], draw(aim * 0.9, back=3.0, d=(0, 1), t=0.2, flare=0.0, glow=0.9, neck=-3)[0]]
        A["hit@%d" % i] = [draw(aim, back=-1.5, d=(1, 0), t=0.4, flare=1.35, glow=1.0, neck=2, spit=7)[0], draw(aim, back=0.5, t=0.5, flare=1.2, glow=1.0, neck=1, spit=4)[0], draw(aim, back=0.5, t=0.65, flare=0.95, glow=0.5)[0]]
    A["rest"] = [draw(20, t=0.8, flare=0.7, glow=0.2)[0], draw(16, t=0.95, flare=0.6)[0]]
    A["hold"] = [draw(6, t=0.0, flare=0.7, glow=0.3)[0], draw(6, d=(0, 1), t=0.5, flare=0.75, glow=0.4)[0]]
    add("sun_reed", 44, 128, A, tips)


# =================================================================================================
# BURSTPOD: a vault of bark on rolling roots, jaws shut round a ball of light
# =================================================================================================
def light_ball(px, cx, cy, r, t, ramp=RUNE):
    """The caged light: a white heart, swirls turning in it, a crown of short rays."""
    for y in range(int(cy - r - 1), int(cy + r + 2)):
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            dx, dy = x - cx, y - cy
            d = math.hypot(dx, dy) / r
            if d > 1.0:
                continue
            a = math.atan2(dy, dx) - 2 * math.pi * t
            s = 5 if d < 0.42 else 4 if d < 0.74 else 3
            if d > 0.42 and math.sin(3 * a + d * 5.0) > 0.45:
                s = max(2, s - 1)
            if d > 0.55 and math.sin(3 * a + d * 5.0) < -0.8:
                s = 5
            px[x, y] = (ramp, s)


def burstpods():
    top, low, cx = -3, 21, 12.0

    def gap(y):
        """The split: closed at the crown and the root, wide at the waist."""
        return 13.4, 0.4 + 4.4 * max(0.0, math.sin(math.pi * (y - top) / (low - top + 1.0))) ** 1.5

    def wrinkle(x, y):
        # Walnut folds, running down the shell from its crown.
        u = (x - cx) / max(2.0, 12.4 * math.sqrt(max(0.02, 1 - ((y - 9.5) / 12.4) ** 2)))
        q = math.sin(u * 7.5 + 0.8 * math.sin(y * 0.75 + x * 0.3))
        return -1.8 if q < -0.74 else 0.9 if q > 0.55 else 0.0

    def half(back, dark):
        q = Fig()

        def side(x, y):
            m, w = gap(y)
            return x < m - w if back else x > m + w
        q.ball(cx, 9.5, 13.0, 12.4, BARK, wrinkle, clip=side)
        rim = {}
        glow = 3 if not dark else 1
        for y in range(top, low + 1):
            xs = [x for (x, Y) in q.px if Y == y]
            if xs:
                e, s = (max(xs), 1) if back else (min(xs), -1)
                rim[e, y] = (RUNE, glow) if 4 < y < 17 and not dark else (HUSK, 2)
                rim[e - s, y] = (HUSK, 5 if y < 5 else 4 if y < 13 else 3)
                rim[e - 2 * s, y] = (HUSK, 2 if y < 13 else 1)
        q.px.update({p: c for p, c in rim.items() if p in q.px})
        if back:
            for px, py in ((3, 7), (3, 8), (4, 9), (4, 10), (3, 11), (2, 9), (3, 12), (4, 13), (5, 7), (5, 8)):
                q.dot(RUNE, 2 if dark else 4, (px, py))
            q.dot(MOSS, 4, (6, 0), (7, 0), (8, -1), (9, -1)); q.dot(MOSS, 3, (5, 1), (6, 1), (8, 0), (9, 0), (10, -1), (4, 3), (5, 2)); q.dot(MOSS, 2, (4, 2), (7, 1), (10, 0), (3, 4))
        else:
            q.dot(MOSS, 4, (16, -1), (17, 0), (18, 0)); q.dot(MOSS, 3, (17, 1), (18, 1), (19, 1), (20, 2)); q.dot(MOSS, 2, (20, 3), (19, 2))
            for px, py in ((22, 7), (22, 8), (21, 9), (22, 10), (23, 10), (22, 12), (22, 13)):
                q.dot(RUNE, 2 if dark else 3, (px, py))
        return q

    def lean(x, y, back, k):
        """Where a point of a half goes as the shell opens: the crown moves most."""
        u = max(0.0, (low - y) / float(low - top))
        return x + (-7.0 if back else 6.0) * k * u, y + (2.6 if back else 4.0) * k * u

    def open_up(q, back, k):
        out = {}
        for (x, y), c in q.px.items():
            X, Y = lean(x, y, back, k)
            out[round(X), round(Y)] = c
        for (x, y) in list(out):
            for dx, dy in ((0, 1), (1, 0)):
                if (x + dx, y + dy) not in out and (x + 2 * dx, y + 2 * dy) in out:
                    out[x + dx, y + dy] = out[x, y]
        return out

    def draw(d=(0, 0), k=None, t=0.0, gape=0.0, ball=(13.4, 9.0, 6.0), free=False):
        f = Fig()
        x, y = d
        # Rolling roots: a far row and a near row, each a beat behind the next.
        for i in range(5):
            base = 3.0 + i * 5.0
            fx_, lift = step(k, base, i * 0.2, 2.6, 3.0)
            vine(f, [(6 + i * 3.4 + x, 18 + y), ((6 + i * 3.4 + fx_) / 2 + (1 if i > 2 else -1), 20 + y * 0.5 - lift * 0.4), (fx_, 24 - lift)], 3.0, 2.0, OAK, 1.4, tip="bone")
        # The hollow, seen where the halves part.
        a = {}
        for Y in range(0, 20):
            m, w = gap(Y)
            l, h = lean(m - w - 2, Y, True, gape), lean(m + w + 2, Y, False, gape)
            for X in range(round(l[0]), round(h[0]) + 1):
                yy = round(max(l[1], h[1]) + 1.0 + 4.0 * gape * math.sin(math.pi * (X - l[0]) / max(1.0, h[0] - l[0])))
                if yy > 19:
                    continue
                a[X, yy] = (OAK, 1) if ball is None else (RUNE, 2 if (X + yy) % 2 and Y > 3 else 1)
        lay(f, x, y, lambda q: q.px.update(a))
        shine = {}
        if ball:
            light_ball(shine, ball[0] + x, ball[1] + y, ball[2], t)
        else:
            for px_, py_ in ((12, 14), (14, 16), (15, 13), (11, 17)):
                f.dot(RUNE, 2, (px_ + x, py_ + y))
        if not free:
            f.paint(shine, False)
        for back in (True, False):
            f.paint({(X + x, Y + y): c for (X, Y), c in open_up(half(back, ball is None), back, gape).items()})
        # Teeth across the gap: the cage.
        for py, back, L, cant in ((2, True, 3.0, 38), (3, False, 3.0, 38), (14, True, 3.4, -40), (15, False, 3.2, -40)):
            m, w = gap(py)
            X, Y = lean(m + (-w - 0.8 if back else w + 0.8), py, back, gape)
            thorn(f, X + x, Y + y, (cant - 34 * gape) if back else (180 - cant + 34 * gape), L, 2.4, "bone", bend=1.0 if back else -1.0)
        for tx, ty, dg, L in ((-0.5, 8, 188, 4), (1, 3, -152, 5), (4.5, -1, -132, 5.5), (9, -3, -112, 4.5)):
            X, Y = lean(tx, ty, True, gape)
            thorn(f, X + x, Y + y, dg - 20 * gape, L, 3.0, BARK, bend=-1.0, dark=-0.6)
        for i in range(5):
            base = 0.5 + i * 5.7
            fx_, lift = step(k, base, i * 0.2 + 0.5, 3.0, 3.6)
            hx = 4 + i * 4.2 + x
            vine(f, [(hx, 18.5 + y), ((hx + fx_) / 2 + (1.4 if i > 1 else -1.4), 20 + y * 0.5 - lift * 0.6), (fx_, 24 - lift)], 3.8, 2.4, BARK, 0.1, tip="bone")
        if free:
            # On its way out it stretches toward where it is going, light still clinging to the hollow.
            for j in range(4):
                X, Y = 14 + (ball[0] - 14) * j / 4.0, 14 + (ball[1] - 14) * j / 4.0
                light_ball(shine, X + x, Y + y, 1.6 + j * 0.9, t)
            light_ball(shine, ball[0] + x, ball[1] + y, ball[2], t)
            f.paint(shine)
        return f
    rock = (0, 1, 1, 0, 0, 1, 1, 0)
    A = {
        "idle": [draw(t=i / 6, d=(0, (0, 0, 0, 1, 1, 1)[i]), gape=0.05 * (1 + sw(i / 6))) for i in range(6)],
        "walk": [draw(k=i / 8, t=i / 8, d=(0, -rock[i]), gape=0.03) for i in range(8)],
        "wind": [draw(t=0.1, gape=0.4, ball=(13, 7.5, 7.0)), draw(t=0.25, d=(-1, 1), gape=1.0, ball=(13, 4, 8.0))],
        "hit": [draw(t=0.4, d=(-1, 0), gape=1.2, ball=(25, 3, 6.6), free=True), draw(t=0.6, d=(-2, 1), gape=1.15, ball=None), draw(t=0.8, d=(-1, 0), gape=0.8, ball=None)],
        "rest": [draw(t=0.9, gape=0.45, ball=None), draw(t=1.0, gape=0.1, ball=None)],
    }
    add("burstpod", 26, 76, A, (25, 3))


# =================================================================================================
# NIGHTTHORN: a hood, a rag of dead leaves, and one blade longer than it is tall
# =================================================================================================
def great_thorn(L=29, W=7.6, bow=6.5):
    """The blade: a black thorn, curved like a moon, light running along its edge."""
    px = {}
    for x in range(-1, L + 1):
        u = max(0.0, x / float(L))
        mid = bow * (u * u) - bow * 0.55 * u
        w = W * (0.42 + 1.1 * u) * (1.0 - u ** 3.2) if u < 1 else 0
        w = max(1.0, min(W, w))
        top, bot = mid - w * 0.55, mid + w * 0.45
        a, b = math.floor(top + 0.5), math.floor(bot + 0.5)
        for y in range(a, b + 1):
            s = 5 if y == b else 4 if y == b - 1 else 1 if y > a else 2
            if y == b - 2 and (x % 5) < 3:
                s = 3
            px[x + 5, y] = (VOID, s)
        if x > 3 and x % 6 == 4 and u < 0.8:
            px[x + 5, a - 1] = (VOID, 2); px[x + 4, a - 1] = (VOID, 3); px[x + 4, a - 2] = (VOID, 3)
    # Runes cut in the flat, the grip bound in root.
    for x in (8, 13, 18):
        u = x / float(L)
        y = round(bow * (u * u) - bow * 0.55 * u - 1)
        if px.get((x + 5, y)):
            px[x + 5, y] = (VOID, 4)
    for x in range(-2, 5):
        for y in (0, 1):
            px[x, y] = (BARK, 4 - y - (x % 2))
    for y in (-2, -1, 2, 3):
        px[4, y] = ("bone", 4 if y < 1 else 2)
    return made(px, (0, 0.5), (L + 3, 0))


def nightthorns():
    BLADE = great_thorn()
    HOOD = [
        " 33       ",
        "2 334     ",
        "  2234    ",
        "  12344   ",
        "  1223445 ",
        " 112233445",
        " 1122####4",
        " 112######",
        " 112#e##e#",
        "  112#c##c",
        "  1122##3 ",
        "   11223  ",
    ]

    def leg(f, hx, hy, foot, dark):
        fx_, lift = foot
        fy = 18 - lift
        kx, ky = (hx + fx_) / 2 + 2.2, (hy + fy) / 2 - 0.8 - lift * 0.3
        vine(f, [(hx, hy), (kx, ky)], 2.2, 1.8, OAK, dark, straight=True)
        vine(f, [(kx, ky), (fx_ - 0.8, fy - 2), (fx_, fy)], 1.8, 1.2, OAK, dark - 0.4, straight=True)
        f.dot("bone", 4 - round(dark), (round(fx_) + 1, fy)); f.dot("bone", 3 - round(dark), (round(fx_), fy))

    def draw(feet=((6, 0), (13, 0)), d=(0, 0), hand=(8, 11), deg=-118, far=(13, 12), t=0.0, flow=0.0, head=(0, 0), behind=True):
        f = Fig()
        x, y = d
        if behind:
            f.paint(BLADE.at((hand[0] + x, hand[1] + y), deg))
        # The cloak: leaves long dead, ragged, a few still rust red.
        for i, (qy, dg, L, W, r, dk) in enumerate(((4.5, 164, 12, 4.0, DEAD, 1.4), (5, 148, 15, 4.4, RUST, 1.0), (5.5, 132, 16, 4.6, DEAD, 0.9), (6, 117, 14, 4.4, DEAD, 0.5))):
            petal(f, 9 + x, qy + y, dg + flow * (1.0 - 0.1 * i) + sw(t, i * 0.17, 6), L, W, r, bend=-1.5 - flow * 0.04, rib=True, dark=dk)
        leg(f, 11 + x, 10.5 + y, feet[1], 1); leg(f, 9.5 + x, 10.5 + y, feet[0], 0)
        vine(f, [(12 + x, 6 + y), ((12 + far[0]) / 2 + x + 1, (6 + far[1]) / 2 + y + 1.5), (far[0] + x, far[1] + y)], 2.0, 1.4, OAK, 0.6, tip="bone")
        for i, (qx, dg, L, r, dk) in enumerate(((8.5, 122, 6.8, DEAD, 0.7), (12.5, 66, 4.8, DEAD, 0.8), (10.5, 97, 6.4, RUST, 0.3))):
            petal(f, qx + x, 10 + y, dg + sw(t, i * 0.23, 7) + flow * 0.7, L, 3.6, r, rib=True, dark=dk)
        f.g(8 + x, 4 + y, [" 2344 ", "233445", "12h344", "1233h4", " 12h3 ", " 1233 ", "  223 "], DEAD, FERN, VOID, rim=True)
        hx, hy = 5 + x + head[0], -8 + y + head[1]
        petal(f, hx + 4, hy + 10, 166 + flow * 0.5 + sw(t, 0.3, 6), 11, 3.4, RUST, rib=True, dark=0.6, bend=-2)
        f.g(hx, hy, HOOD, DEAD, VOID, VOID, rim=True)
        f.dot(VOID, lit(t), (hx + 5, hy + 8), (hx + 8, hy + 8))
        if not behind:
            f.paint(BLADE.at((hand[0] + x, hand[1] + y), deg))
        sx, sy = 9 + x, 6 + y
        vine(f, [(sx, sy), ((sx + hand[0] + x) / 2 - 0.8, (sy + hand[1] + y) / 2 + 1.4), (hand[0] + x, hand[1] + y)], 2.4, 1.8, OAK, -0.1, tip="bone")
        petal(f, 10 + x, 4.5 + y, 190 + flow * 0.4, 6.5, 4.0, DEAD, rib=True, dark=0.0)
        return f
    go = lambda i: (step(i / 8, 8, 0.0, 4.4, 2.6), step(i / 8, 10.5, 0.5, 4.4, 2.6))
    A = {
        "idle": [draw(t=i / 4, d=(0, (0, 0, 1, 1)[i]), deg=-118 + sw(i / 4, 0, 2)) for i in range(4)],
        "walk": [draw(feet=go(i), d=(1, (1, 0, 0, 1)[i % 4]), t=i / 8, flow=14 + 4 * sw(i / 8), hand=(7, 11), deg=-150 + 4 * sw(i / 8), far=(14 + sw(i / 8), 12), head=(1, 1)) for i in range(8)],
        "wind": [draw(d=(-1, 0), hand=(6, 10), deg=-140, far=(15, 9), t=0.05, flow=-4),
                 draw(d=(-2, 1), feet=((4, 0), (14, 0)), hand=(3, 9), deg=-165, far=(16, 8), t=0.1, flow=-8, head=(0, 1)),
                 draw(d=(-3, 2), feet=((3, 0), (15, 0)), hand=(1, 11), deg=-192, far=(17, 7), t=0.2, flow=-12, head=(1, 1)),
                 draw(d=(-3, 3), feet=((2, 0), (15, 0)), hand=(0, 12), deg=-200, far=(17, 8), t=0.25, flow=-14, head=(1, 1))],
        "hit": [draw(d=(1, -3), feet=((5, 2), (15, 3)), hand=(12, 3), deg=-70, far=(6, 10), t=0.4, flow=18, behind=False),
                draw(d=(4, 1), feet=((1, 0), (19, 0)), hand=(18, 9), deg=4, far=(3, 8), t=0.6, flow=34, head=(1, 0), behind=False),
                draw(d=(4, 2), feet=((1, 0), (19, 0)), hand=(15, 14), deg=52, far=(3, 6), t=0.8, flow=28, head=(1, 1), behind=False)],
        "rest": [draw(d=(4, 3), feet=((1, 0), (18, 0)), hand=(13, 14), deg=62, far=(4, 9), t=0.9, flow=16, head=(1, 1), behind=False),
                 draw(d=(2, 1), feet=((4, 0), (15, 0)), hand=(12, 12), deg=10, far=(8, 13), t=0.95, flow=8, behind=False),
                 draw(d=(1, 0), feet=((5, 0), (14, 0)), hand=(9, 10), deg=-70, t=1.0, flow=3)],
    }
    add("nightthorn", 20, 104, A, (22, 8))


# =================================================================================================
# WATCHPOD: a seed that looks back
# =================================================================================================
def watchpods():
    SHUT = [
        "   345   ",
        "  34455  ",
        " 23####5 ",
        "23#ghhg#5",
        "23#hi##h#",
        "12#hi##i#",
        "12#ghiig#",
        " 12####3 ",
        "  12233  ",
        "   123   ",
    ]
    WIDE = [
        "   4555   ",
        "  4####5  ",
        " 4#gghh#5 ",
        "4#ghiijh#5",
        "3#hi##Wi#4",
        "3#hi##ji#4",
        "2#ghijjh#3",
        " 2#gghh#3 ",
        "  2####3  ",
        "   1222   ",
    ]

    def draw(t, spin=0.0, d=(0, 0), tilt=0.0):
        """A winged seed: three vanes turn on a stalk over one lidded eye."""
        f = Fig()
        x, y = d
        hx, hy = 6.5 + x + tilt * 0.12, 1.0 + y
        vane = []
        for i in range(3):
            q = 2 * math.pi * (spin + i / 3.0)
            vane.append((math.sin(q), math.cos(q), i))
        for near in (False, True):
            if near:
                vine(f, [(6.5 + x, 5 + y), (hx, hy - 0.5)], 1.8, 1.4, HUSK, 0.2)
            for sn, cs, i in vane:
                if (sn >= 0) == near:
                    dx, dy = cs * 11.0, sn * 3.4 + dx_tilt(cs, tilt) - 1.0
                    petal(f, hx, hy, math.degrees(math.atan2(dy, dx)), max(3.0, math.hypot(dx, dy)), 4.2, FROND, dark=-0.2 if near else 0.9, fat=1.5, rib=True)
        for i, (px, dg) in enumerate(((4.5, 128), (8.5, 60))):
            petal(f, px + x, 11 + y, dg + sw(t, i * 0.4, 8) + tilt * 0.5, 4.5, 2.8, FERN, dark=0.2)
        vine(f, [(6.5 + x, 11 + y), (6.2 + x - tilt * 0.05, 14 + y), (6 + x + sw(t, 0, 1.2) - tilt * 0.12, 16.5 + y)], 1.4, 1.0, HUSK, 0.6, tip=AMBER)
        f.g(2 + x, 3 + y, SHUT, HUSK, FERN, AMBER, rim=True)
        f.dot(AMBER, lit(t), (5 + x, 7 + y), (5 + x, 8 + y))
        return f

    def dx_tilt(cs, tilt):
        return cs * tilt * 0.16

    def wide(t, d=(0, 0)):
        f = Fig()
        x, y = d
        cx, cy = 6.5 + x, 6.5 + y
        for i in range(8):
            petal(f, cx, cy, i * 45 + 22 + sw(t, i * 0.25, 4), 12.5, 4.6, FROND, dark=0.6)
        for i in range(8):
            petal(f, cx, cy, i * 45 + sw(t, i * 0.25 + 0.3, 4), 10.0 + sw(t, i * 0.5, 0.6), 5.2, WINE if i % 2 else "pink", dark=-0.2)
        f.g(2 + x, 2 + y, WIDE, HUSK, FERN, AMBER, rim=True)
        f.dot(AMBER, lit(t), (5 + x, 5 + y), (6 + x, 5 + y), (5 + x, 6 + y))
        for i in range(4):
            a = 2 * math.pi * (t / 4 + i / 4.0)
            f.dot(AMBER, 5 if (i + int(t * 8)) % 2 else 4, (round(cx + 14 * math.cos(a)), round(cy + 14 * math.sin(a))))
        return f
    bob = (0, 0, 1, 1, 1, 0, 0, 0)
    A = {
        "idle": [draw(i / 8, i / 12, (0, bob[i])) for i in range(8)],
        "walk": [draw(i / 8, i / 12, (0, bob[i]), tilt=16) for i in range(8)],
        "s_idle": [wide(i / 8, (0, bob[i])) for i in range(8)],
    }
    add("watchpod", 14, 48, A, (8, 6))


FAMILIES = (glaive_ferns, sun_reeds, burstpods, nightthorns, watchpods)


def build():
    for fn in FAMILIES:
        fn()


# =================================================================================================
# EFFECTS
# =================================================================================================
def build_fx():
    # The thrown glaive, eight turns of it.
    t = Tool.__new__(Tool)
    t.px, t.grip, t.tip, t.grip2 = GLAIVE.px, (6, 6), None, None
    fx.sheet("spin_plants_new", 23, [[fx.lined(t.at((11, 11), a * 45)) for a in range(8)]], names=["glaive"])
    # The sun strider's lance of light, three frames in nine directions.
    lance = [Tool(r, ["fire", "gold", AMBER], ((len(r[1]) - 1) / 2.0, 2)) for r in (
        ["..2.3..hh....", "23.hhiiiijj..", "3hiijjjjjjjjj", ".2.hhiiiijj..", "....3..hh...."],
        [".2...3.hhh...", ".3hhiiiijjj..", "2hiijjjjjjjjj", "3..hhiiijjj..", "..2..3.hh...."])]
    fx.sheet("shot_plants_new", 25, [[lance[(0, 1, 0)[i]].at((12, 12), deg) for i in range(3)] for deg in fx.DIRS], names=["sunlance"], dirs=9)
    # The burst pod's ball of light, a loop.
    c, m, n, row = 21, 10, 8, []
    for i in range(n):
        px = {}
        u = i / float(n)
        light_ball(px, m, m, 6.6 + 0.5 * math.sin(2 * math.pi * u), u / 3.0)
        for j in range(6):
            a = 2 * math.pi * (j / 6.0 + u / 3.0)
            L = 8.6 + 1.2 * math.sin(2 * math.pi * (u + j * 0.5))
            for r in (L - 1, L):
                px.setdefault((round(m + r * math.cos(a)), round(m + r * math.sin(a))), (RUNE, 4 if r < L else 3))
        row.append(px)
    fx.sheet("ball_plants", c, [row], names=["light"])
    # The great thorn's cut: a black moon with a burning edge.
    c, m, R, W, back = 105, 52, 38, 15.0, 22
    rows = []
    for deg in fx.DIRS:
        a = math.radians(deg)
        cx, cy = m - back * math.cos(a), m - back * math.sin(a)
        row = []
        for k in range(6):
            px = {}
            crescent(px, cx, cy, R, W, a - math.radians(112), a + math.radians(72), k, VOID)
            for q, (r_, s) in list(px.items()):
                px[q] = (r_, {5: 5, 4: 2, 3: 1, 2: 3}[s])
            # The heart of the cut stays dark; dead leaves come off its edge.
            for i in range(9):
                q = a + math.radians(-60 + 120 * rnd(i, deg + 100, R)) + 0.1 * k
                dd = R - 2 + (2.0 + 2.2 * rnd(i, R, 7)) * k
                X, Y = round(cx + dd * math.cos(q)), round(cy + dd * math.sin(q) + 0.18 * k * k)
                if k == 0 or (k == 5 and i % 2):
                    continue
                r_ = RUST if i % 3 == 0 else DEAD if i % 3 == 1 else VOID
                px[X, Y] = (r_, 5)
                if k < 5:
                    px[X + 1, Y] = (r_, 4); px[X, Y + 1] = (r_, 3)
                if k < 3:
                    px[X + 1, Y - 1] = (r_, 4); px[X - 1, Y + 1] = (r_, 2)
            row.append(px)
        rows.append(row)
    fx.sheet("cut_plants_new", c, rows, names=["thorn"], dirs=9)
