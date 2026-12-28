"""The Seed Gate: a winged seed as tall as a house. Its husks part on a doorway of roots, and out of the light steps
a Thornblade. Husks, door and wings are the same parts shut and open, only turned. See docs/rich-style.md."""
import math
from plants import AMBER, BARK, FERN, HUSK, IRON, MOSS, OAK, RUNE, WINE, petal, sw, vine
from beast_rhino_relief import scute
from plants_air import Air, motes, shine
from unit_flyer_plates import dots, own, rod, slab, tilt

N = 42
X, BASE = 21, 36  # the hinges of the husks


def husk(f, side, open_, dy, back=False):
    """Half the pod: scales that lie over one another like a cone's, turned out about the foot by `open_` degrees."""
    T0 = tilt((0, 0), side * open_, (X + side * 1.0, BASE + dy))
    T = lambda p: T0((p[0] * side, p[1]))
    d = 1 if back else 0
    H, K = (OAK, BARK) if back else (HUSK, BARK)
    c = lambda pts, ramp, ridge, hi=4, lo=3: scute(f, pts, ramp, ridge, hi - d, lo - d, T, edge=5 - d)
    c([(-0.6, 0), (-0.6, -38), (3, -31), (7.6, -24), (11, -16), (11, -8), (8.4, -2), (6, 0)], K, ((0, -38), (6, -4)), 3, 2)
    c([(-0.6, -6), (-0.6, -38), (2.4, -32), (5.6, -26), (6.6, -17), (5, -8)], H, ((0, -38), (3, -8)))
    c([(-0.6, -30), (-0.6, -38), (2.4, -32), (4.4, -28.4), (1.6, -28)], WINE, ((0, -38), (1.6, -28)))
    c([(4, -3), (4.6, -14), (7.4, -26), (11, -17), (11.4, -8), (8, -2)], H, ((7.4, -26), (7.4, -4)))
    c([(5.6, -20), (7.4, -26), (10, -19.4), (7.6, -18.4)], WINE, ((7.4, -26), (7.6, -18)))
    c([(-0.6, 0), (-0.6, -13), (3, -21), (6.4, -13), (6.4, 0)], H, ((3, -21), (3, 0)))
    c([(0.8, -15.6), (3, -21), (5.4, -15.6), (3, -14)], WINE, ((3, -21), (3, -14)))
    for v in ((3, -17), (3, -11), (-0.2, -26), (8, -15)):  # grain
        rod(f, [v, (v[0] + 0.4, v[1] + 7)], H, 2 - d, T, on=True)
    c([(5.6, 0), (6.6, -8), (9.6, -14), (12, -8), (9, -1)], K, ((9.6, -14), (8, 0)), 4, 2)
    c([(0.6, 0), (1, -5), (3.6, -10), (6.4, -5), (6, 0)], K, ((3.6, -10), (3.6, 0)), 4, 2)
    if not back:
        dots(f, [(2.4, -26), (2.6, -24), (8, -16), (8, -14), (8, -12)], RUNE, 5, T)
        dots(f, [(3.4, -5), (3.4, -3)], AMBER, 4, T)


THORNBLADE = [
    " n   n     5",
    " mn nm    54",
    "  mmm    543",
    "  bcdd  543 ",
    " abcdde543  ",
    " abccd543   ",
    "  aab543    ",
    "00233fgg    ",
    "0123433f    ",
    "0112343     ",
    "0 12332     ",
    "  12221     ",
    "  01 01     ",
    "  12 12     ",
    " 012 012    ",
]


def door(f, dy, t, who, lit):
    """An arch of roots with day behind it."""
    y0, y1 = 9 + dy, BASE - 1 + dy
    cells = {}
    for y in range(y0, y1 + 1):
        half = min(8.0, 1.2 + 2.1 * math.sqrt(max(0, y - y0) * 1.6))
        for x in range(math.ceil(X + 0.5 - half), math.floor(X + 0.5 + half)):
            r = math.hypot((x - X) / 8.0, (y - 23 - dy) / 15.0)
            swirl = 0.5 * math.sin(math.atan2(y - 22 - dy, x - X) * 3 + r * 8 - 2 * math.pi * t)
            cells[x, y] = (RUNE, max(2, min(5, round(5.4 - 2.7 * r + swirl))))
    f.paint(cells)
    if who is not None:
        f.g(X - 5, BASE - 19 + dy + who, THORNBLADE, FERN, HUSK, OAK, "bone", rim=True)
    for s in (-1, 1):
        vine(f, [(X + s * 6, BASE + dy), (X + s * 9.4, 27 + dy), (X + s * 8, 17 + dy), (X + s * 3, 11 + dy), (X - s * 2, 8 + dy)], 3.4, 2, OAK if s < 0 else BARK, 0)
        for x, y in ((8.6, 30), (9, 25), (7.6, 18)):
            f.dot(RUNE, 5 if lit else 4, (round(X + s * x), y + dy))


def wing(f, side, deg, dy, L, W, dark=0):
    """One of the seed's wings: a long strap of leaf, stiff at the root, worn red at its end."""
    a = math.radians(-90 + side * deg)
    at = (X + side * 2, 9 + dy)
    petal(f, *at, math.degrees(a), L, W, FERN, bend=side * 5, rib=(MOSS, 4), dark=dark, fat=0.8, hi=4)
    n = {q: (WINE, c[1]) for q, c in f.px.items() if c[0] in (FERN, MOSS) and (q[0] - at[0]) * math.cos(a) + (q[1] - at[1]) * math.sin(a) > L * 0.66 and (q[0] - X) * side > 0}
    f.paint(n, False)


def roots(f, dy, t, lag):
    for i, (x, L, w) in enumerate(((-6, 7, 2), (-3, 10, 2.4), (0.5, 13, 2.8), (4, 9, 2.2), (7, 6, 1.8))):
        s = sw(t, i * 0.17, 1.2) - lag * L / 10
        vine(f, [(X + x, BASE + 1 + dy), (X + x * 1.15 + s * 0.4, BASE + 1 + L * 0.5 + dy), (X + x * 1.1 + s, BASE + 1 + L + dy)], w, 1, BARK if i % 2 else OAK, 0, tip="gold")


def lamp(f, dy, t, lag):
    """What it finds its way by, carried ahead on a tendril."""
    s = round(sw(t, 0.3, 0.8) - lag * 0.4)
    vine(f, [(X + 5, 39 + dy), (X + 13, 44 + dy), (X + 21, 43 + dy), (X + 23, 37 + dy), (X + 18, 35 + dy)], 2.6, 1.2, HUSK, 0)
    f.g(X + 15 + s, 37 + dy, ["  3  ", " 234 ", "2bdc3", "2dee4", "2dee4", "2bdc3", " 234 ", "  3  "], "gold", AMBER, rim=True)


def frame(open_=0.0, t=0.0, dy=0, beat=0.0, lag=0.0, who=None, spread=0.0):
    f = Air()
    for s, d in ((1, 1), (-1, 1)):
        wing(f, s, 24 + beat * 0.6 + spread * 0.8, dy, 25, 7, 0.8)
    for s in (1, -1):
        wing(f, s, 50 + beat + spread, dy, 28, 8)
    roots(f, dy, t, lag)
    lamp(f, dy, t, lag)
    for s in (1, -1):
        husk(f, s, 5 + open_ * 1.25, dy, True)
    door(f, dy, t, who, open_ > 0)
    for s in (1, -1):
        husk(f, s, open_, dy)
    if not open_:  # the light between the husks
        for y in range(10, 34):
            f.dot(RUNE, 5 if sw(t, y / 24) > 0.3 else 3, (X, y + dy))
    # the cup the husks turn in
    slab(f, [(12, 35 + dy), (30, 35 + dy), (28, 39 + dy), (24, 41 + dy), (18, 41 + dy), (14, 39 + dy)], BARK, 3, fall=1.4)
    rod(f, [(13, 36 + dy), (29, 36 + dy)], "gold", 3)
    for i, a in enumerate((190, 215, -35, -10)):
        petal(f, X + 0.5 + (i - 1.5) * 4, 38 + dy, a, 7, 4, FERN, rib=True, dark=0.2 * (i % 2))
    if open_ > 20:  # what falls through the door
        shine(f.under, X, 40 + dy, 5, 9, 12, RUNE, t, 0.7)
        motes(f.over, RUNE, t, [(X - 13, 14 + dy), (X + 14, 12 + dy), (X - 10, 4 + dy), (X + 9, 6 + dy)], 8)
    return f


def lean(f):
    """In flight it leans on the air: whole rows move, the higher the farther."""
    px = f.px
    f.under, f.over, f.px = ({(x + round((BASE - y) * 0.16), y): c for (x, y), c in p.items()} for p in (f.under, f.over, px))
    return f


WIDE = 42  # how far the husks open


def build():
    def f(open_, t, dy=0, beat=0.0, lag=0.0, who=None):
        return frame(open_, t, dy, beat, lag, who, 16 * open_ / WIDE)
    swing = lambda i, n, k, lag=0.0: round(sw(i / n, -lag, k))
    own("seed_gate", N, 1.25, {
        "idle": [f(0, i / 12, swing(i, 12, 1), swing(i, 12, 3, 0.25)) for i in range(12)],
        "walk": [lean(f(0, i / 8, swing(i, 8, 1.2), -2 + swing(i, 8, 9, 0.25), 2.4)) for i in range(8)],
        # it lets one out (view/squad_view.gd, `CALL`): open, somebody steps up and is gone, shut
        "call": [f(o, i / 11, 0, 0, 0, who) for i, (o, who) in enumerate(((7, None), (20, None), (33, 3), (WIDE, 1), (WIDE, 0), (WIDE, 1), (WIDE, None), (WIDE, None), (34, None), (21, None), (8, None)))],
        "set": [f(o, i / 6) for i, o in enumerate((5, 13, 22, 31, 38, 42))],
        "s_idle": [f(WIDE, i / 12, swing(i, 12, 1), swing(i, 12, 3, 0.25), 0, 0) for i in range(12)],
    }, (X + 17, 41), s_tip=(X, 24))
