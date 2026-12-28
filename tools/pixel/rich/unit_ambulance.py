"""The Ambulance: a winged rescue ship with a lit door, a medic waiting in it, the chalice on its roof and the lamp
that heals on a boom ahead. Its two jets tilt back when it flies. See docs/rich-style.md."""
import functools, math
from core import Fig, RAMPS
from unit_flyer_plates import Lit, dots, flame, lay, own, rod, seam, slab, still, tilt

RAMPS.update({
    "amb_white": ["#2b2833", "#77788a", "#a9adba", "#d3d6d8", "#f2f0e4", "#ffffff"],
    "amb_glow": ["#6a2a10", "#b8571a", "#ec9a34", "#ffc95c", "#ffe9a0", "#fffbe4"],
})
W, G, S, D, GLOW = "amb_white", "gold", "mech", "mech_dark", "amb_glow"
N = 46


@functools.lru_cache(None)
def hull():
    def draw(f):
        # keel
        slab(f, [(3, 25), (45, 26), (40, 29.5), (31, 32), (13, 32), (6, 29)], S, 3, fall=1.8)
        for x in (18, 26, 34):
            seam(f, [(x, 27), (x, 32)])
        # flank and nose
        slab(f, [(1, 20), (4, 17), (12, 15), (28, 14), (34, 16), (40, 21), (49, 26), (44, 28), (4, 28)], W, 4, fall=1.8)
        slab(f, [(27, 13), (33, 15), (30, 18), (27, 18)], W, 4)
        slab(f, [(38, 21.6), (42, 22), (50, 26.6), (45, 28), (35, 28), (35, 24)], W, 4, fall=1.8)
        slab(f, [(43, 22.6), (50, 26.6), (44, 28.6), (42, 26)], G, 3)
        # the pilot's glass
        slab(f, [(30, 17), (34, 16), (39, 20.4), (41, 23), (33, 23.4), (30, 21)], "cyan", 3, fall=1.6)
        rod(f, [(30, 16), (34, 16), (41, 22)], G, 4)
        dots(f, [(31, 18), (32, 18), (35, 20), (36, 21), (35, 21)], "cyan", 5)
        rod(f, [(33, 17), (34, 23)], G, 3)
        # a gold belt with studs
        rod(f, [(3, 26), (43, 26)], G, 4); rod(f, [(4, 27), (43, 27)], G, 2)
        dots(f, [(x, 26) for x in (6, 32, 37, 42)], G, 5)
        # the bay: a pointed doorway under a low gable
        slab(f, [(12, 28), (12, 15), (19.5, 8.6), (27, 15), (27, 28)], W, 4, fall=1.2)
        rod(f, [(11, 16), (19, 8)], G, 4); rod(f, [(28, 16), (20, 8)], G, 3)
        rod(f, [(12, 16), (19, 9)], G, 2); rod(f, [(27, 16), (20, 9)], G, 2)
        cells = {}
        for y in range(13, 27):
            half = 5 if y >= 16 else (2, 3, 4)[y - 13]
            for x in range(20 - half, 20 + half):
                d = math.hypot((x - 21) / 6, (y - 17) / 8)
                cells[x, y] = (GLOW, 4 if d < 0.5 else 3 if d < 0.9 else 2 if d < 1.25 else 1)
        f.paint(cells)
        for x, y in list(cells):
            for q in ((x - 1, y), (x + 1, y), (x, y - 1)):
                if q not in cells:
                    f.put(*q, G, 5 if q[0] < 20 else 3)
        rod(f, [(12, 27), (27, 27)], G, 5); rod(f, [(12, 28), (27, 28)], G, 2)
    return still(draw)


CHALICE = ["  d   ", "  ed  ", " ceec ", " bddb ", "233444", " 2344 ", "  24  ", " 2344 "]
LAMP = ["   3   ", "  243  ", " 23344 ", "2cdddc4", "2deeed4", "3deeed4", "2deeed4", "2cdddc3", " 22333 ", "  123  ", "   3   "]
LIGHT = (43, 37)
NURSE = [" 4445 ", "344bb5", "3hiA# ", " hii  ", " 444  ", "bc445 ", "bc4445", "bc34hi", "ab34  ", "ab344 ", "aa334 "]


def frame(t=0.0, dy=0, thrust=0, burn=7, wing=0, swing=0, heal=None):
    """`t`: the clock of the jets. `thrust`: how far the jets are turned back. `wing`: how far the wings are laid
    back, `swing`: the lamp, in pixels. `heal`: the clock of its light while it burns for somebody."""
    f = Lit()
    wing_(f, 8, dy - 1, wing, 1)
    nozzle(f, (30, 29 + dy), thrust, burn, t + 0.4, 1)
    lay(f, hull(), 0, dy)
    f.g(17, 16 + dy, NURSE, W, "red", "skin", rim=True)
    f.g(17, dy, CHALICE, G, "red", rim=True)
    wing_(f, 0, dy, wing, 0)
    nozzle(f, (7, 27 + dy), thrust, burn, t, 0)
    # the lamp on its boom
    rod(f, [(38, 28 + dy), (44, 31 + dy)], D, 3); rod(f, [(37, 29 + dy), (43, 32 + dy)], D, 2)
    f.g(40 + swing, 32 + dy, LAMP, G, GLOW, rim=True)
    if heal is not None:
        x, y = LIGHT[0] + swing, LIGHT[1] + dy
        for i in range(8):
            ca, sa = math.cos(i * math.pi / 4), math.sin(i * math.pi / 4)
            r = (5.4, 7.0, 8.6, 7.0)[int(heal * 8 + (i % 2) * 2) % 4] * (1 if i % 2 == 0 else 0.8)
            for j in range(4, int(r) + 1):
                f.over[round(x + j * ca), round(y + j * sa)] = (GLOW, 5 if j < r - 1.6 else 4 if j < r - 0.6 else 3)
        for i in range(3):  # sparks that rise off it
            k = (heal + i / 3) % 1
            f.over[round(x - 3 + 3 * i + math.sin(6.3 * k + i)), round(y - 5 - 9 * k)] = (GLOW, 5 if k < 0.6 else 3)
    return f


# Root, way and length of each feather, the lowest first.
FEATHERS = ((10, 18.4, -178, 9), (10, 16.8, -168, 13.5), (9.6, 14.6, -156, 15.5), (9, 12.4, -143, 16.5), (8.6, 10, -129, 15.5), (8.4, 7.6, -113, 12.5))


def wing_(f, dx, dy, turned, far):
    g = Fig()
    d = 2 if far else 0
    for i, (x, y, deg, L) in enumerate(FEATHERS[2:] if far else FEATHERS):
        T = tilt((10, 18), turned * (1 + i * 0.2), (dx, dy))
        X, Y = T((x, y))
        T = tilt((0, 0), deg + turned * (1 + i * 0.2), (X, Y))
        slab(g, [(0, -2), (L * 0.6, -2.2), (L * 0.92, -1), (L, 0.8), (L * 0.6, 2), (0, 2)], W, 4 - d, T, rim=False, dark=3 - far)
        slab(g, [(L - 5, -2), (L * 0.92, -1), (L, 0.8), (L - 4, 2)], G, 3 - far, T, rim=False)
    T = tilt((10, 18), turned, (dx, dy))
    # short feathers over the roots, then the arm they hang on
    for x, y in ((6.5, 18), (6, 15), (5.6, 12), (6, 9)):
        slab(g, [(x, y - 2), (x + 4, y - 3), (x + 4, y + 2), (x + 1, y + 1.6)], W, 4 - d, T, rim=False, dark=2 - far)
    slab(g, [(9, 21), (9.4, 11), (7.6, 7), (9.4, 5), (12, 8), (12.6, 14), (12.6, 21)], S, 4 - d, T, fall=1)
    rod(g, [(9, 6), (12, 9), (12.4, 19)], G, 4 - d, T)
    lay(f, g.px)


def nozzle(f, at, deg, burn, t, far):
    T = tilt((0, 0), deg, at)
    d = 1 if far else 0
    flame(f, T((0, 9)), 90 + deg, 7, burn, t, "ice")
    slab(f, [(-3, 5), (3, 5), (4.6, 10), (-4.6, 10)], D, 3 - d, T)
    slab(f, [(-5, -3), (-2, -6), (3, -6), (5, -3), (4.5, 5), (-4.5, 5)], S if far else W, 4 - 2 * d, T, fall=1)
    slab(f, [(-5, 3), (5, 3), (4.4, 5.4), (-4.4, 5.4)], G, 3 - d, T)
    if not far:
        slab(f, [(-2.5, -1), (2.5, -1), (2.5, 1), (-2.5, 1)], "cyan", 3, T)


def build():
    turn = lambda i, n, lag=0.0: math.sin(2 * math.pi * (i / n - lag))
    own("ambulance", N, 1.35, {
        "idle": [frame(2 * i / 12, round(0.9 * turn(i, 12)), 0, 7, 3 * round(turn(i, 12, 0.2)), round(0.6 * turn(i, 12, 0.3))) for i in range(12)],
        "walk": [frame(i / 8, round(0.6 * turn(i, 8)), 35, 10, -12 + 3 * round(turn(i, 8, 0.2)), -1 - (i % 8 > 3)) for i in range(8)],
        "loop": [frame(i / 8, 0, 0, 7, 6 + 3 * round(turn(i, 8)), 0, i / 8) for i in range(8)],
    }, LIGHT)
