"""The Brood Hive, a hut of hide and bone that beasts are born in, and the eggs it lays. Drawn at their final size out of cut
plates (unit_ground_brush.py): every part is drawn once and stamped."""
import math
import beasts  # its materials
from core import PACK
from beast_titan_brush import Place, fill
from icons import icon
from unit_ground_brush import Iron, add, once

HIDE, RUST, SHELL, MAW, LAMP = "beast_umber", "beast_rust", "beast_shell", "beast_maw", "beast_amber"
N = 36
X = 17.5


def scale(s, x, y, w, h, ramp, step, lean=0.0):
    """One flap of hide: broad at the top, a blunt tongue below, a light edge and a stitch."""
    s.plate([(x - w, y), (x + w, y), (x + w * 0.92 + lean, y + h * 0.62), (x + lean * 1.4, y + h), (x - w * 0.92 + lean, y + h * 0.62)], ramp, step, fold=((x, y), (x + lean * 1.4, y + h)))


@once
def dome():
    """Three rows of flaps, the upper over the lower, like the roof of a hut."""
    s = Iron()
    s.plate([(2, 34), (3, 24), (7, 14), (13, 7), (22, 7), (28, 14), (32, 24), (33, 34)], HIDE, 1)
    for x, d in ((5.5, -1.2), (12, -0.5), (23, 0.5), (29.5, 1.2)):
        scale(s, x, 22, 4.2, 12, HIDE, 3 if x < 20 else 2, d)
    for x, d in ((8, -1.2), (14.4, -0.4), (20.8, 0.4), (27, 1.2)):
        scale(s, x, 14.6, 3.9, 11, RUST, 3 if x < 20 else 2, d)
    for x, d in ((11.5, -1.2), (17.5, 0), (23.5, 1.2)):
        scale(s, x, 7, 3.7, 10, HIDE, 4 if x < 20 else 3, d)
    # plates of shell over one shoulder and at the other's foot, laced on
    s.plate([(3.4, 21), (6, 13.6), (10.4, 12), (11.6, 17), (8.6, 22.6)], SHELL, 4, fold=((10.4, 12), (5.4, 22)))
    s.plate([(2.2, 28.6), (4, 20.6), (8.6, 20.4), (9.4, 26), (6, 30.4)], SHELL, 3, fold=((8.6, 20.4), (3.6, 30)))
    s.plate([(26.6, 26.6), (29, 20.8), (32.4, 23), (33, 30), (28.8, 31.4)], SHELL, 2, fold=((29, 20.8), (31, 31)))
    s.dots("gold", 4, (6, 16), (9, 14), (5, 23), (30, 23)); s.dots("gold", 3, (6, 17), (9, 15), (5, 24), (30, 24))
    for y in (17, 18, 19, 20):  # stitches down the seam
        s.dots("beast_sand", 4 if y % 2 else 3, (24 + y % 2, y))
    return s


@once
def ribs():
    """Four tusks that hold it, and cross over its roof."""
    s = Iron()
    for a, b in ((((0.5, 34), (0.4, 22), (6, 10), (15, 1), (23, -8)), 3.8), (((34.5, 34), (34.6, 22), (29, 10), (20, 1), (12, -8)), 3.8)):
        s.spine(Place(), a, b, 1.4, "bone", 3, 5)
    for p, q in (((3, 15), (6, 17)), ((29, 17), (32, 15)), ((11, 5), (13, 8)), ((22, 8), (24, 5))):
        s.trim(p, q, ramp="beast_wine", step=3, beat=2)
    return s


@once
def door(hot):
    """An arch with the warmth of the brood behind it, and the back of an egg in it."""
    s = Iron()
    s.plate([(8, 34), (8, 25), (12, 19.4), (17.5, 17), (23, 19.4), (27, 25), (27, 34)], "beast_wine", 2, fold=((17.5, 17), (17.5, 34)))
    s.light([(10.4, 34), (10.4, 26), (13.4, 21.6), (17.5, 19.8), (21.6, 21.6), (24.6, 26), (24.6, 34)], "fire", top=4 + hot // 2, low=2)
    s.stamp(egg_at(0, hot), (13, 25), 4)
    for x in (11.4, 14.6, 20.6, 23.8):  # fangs over it
        s.spine(Place(), ((x, 19.6 + abs(x - 17.5) * 0.5), (x + (17.5 - x) * 0.12, 24 + abs(x - 17.5) * 0.42)), 2.2, 0.8, "bone", 3, 5)
    return s


@once
def sill():
    """Bones and straw at its foot."""
    s = Iron()
    for x0, w in ((-6, 14), (27, 15)):
        for i in range(w):
            s.dots("beast_sand", 2 + (i * 7 % 3), (x0 + i, 34 + (i * 5 % 2)))
            if i % 3 == 0:
                s.dots("beast_sand", 4, (x0 + i, 33))
    return s


@once
def sac(hot):
    """What hangs in the crossing of the tusks: it fills with light as an egg is on its way."""
    s = Iron()
    s.plate([(12.4, 9), (11.6, 4), (14, 0), (17.5, -1.6), (21, 0), (23.4, 4), (22.6, 9), (17.5, 12)], LAMP, 3)
    s.light([(13.6, 8.4), (13, 4), (15, 1), (17.5, 0), (20, 1), (22, 4), (21.2, 8.4), (17.5, 10.6)], LAMP, top=4 + (hot > 0), low=2 + (hot > 1))
    s.stroke(Place(), ((13, 7), (16, 4), (16, 0)), RUST, 2)
    s.stroke(Place(), ((22, 7), (19, 5), (19.4, 1)), RUST, 2)
    return s


SPOTS = ((2, 5), (6, 3), (5, 8), (3, 9), (7, 7))


@once
def egg_at(crack, hot=0):
    """A leathery egg, 9 by 12; `crack` 0 to 3: how far it has come open."""
    s = Iron()
    rows = (3, 5, 7, 7, 9, 9, 9, 9, 9, 7, 7, 5)
    for y, w in enumerate(rows):
        for i in range(w):
            x = 4 - w // 2 + i
            lit = 4 - (x - 1.5) * 0.28 - max(0, y - 3) * 0.24 - (0.9 if i == 0 or i == w - 1 else 0)
            s.dots(RUST, max(1, min(5, round(lit))), (x, y))
    s.by(SPOTS, -1)
    s.dots(RUST, 5, (3, 2), (3, 3), (2, 4))
    lines = ([], [(4, 5), (5, 6), (4, 7)], [(4, 3), (5, 4), (4, 5), (5, 6), (4, 7), (3, 8), (6, 6)], [(3, 1), (4, 2), (4, 3), (5, 4), (4, 5), (5, 6), (4, 7), (3, 8), (6, 6), (7, 5), (2, 7), (1, 6), (5, 9)])[crack]
    s.dots(LAMP, 4 if crack < 3 else 5, *lines)
    if crack == 3:
        s.dots(LAMP, 4, (3, 3), (5, 5), (3, 6), (4, 9), (6, 5))
    return s


@once
def cradle():
    s = Iron()
    for i in range(13):
        s.dots("beast_sand", (3, 2, 4)[i % 3], (i, 12 + (i % 4 == 1)))
        if i % 2 == 0:
            s.dots("beast_sand", 2 + i % 3, (i, 11 if 1 < i < 11 else 12))
    s.spine(Place(), ((0.5, 13), (-0.4, 10.6), (0.8, 8.2)), 2, 0.8, "bone", 3, 5)
    s.spine(Place(), ((12, 13), (13, 10.6), (11.8, 8.2)), 2, 0.8, "bone", 3, 5)
    return s


def hive(t):
    s = Iron()
    beat = (0, 0, 1, 2, 2, 1, 1, 0)[t]
    rise = 1 if t in (2, 3, 4, 5) else 0
    s.stamp(sill())
    s.stamp(egg_at(0), (-6, 23))
    s.stamp(egg_at(1 if t in (3, 4) else 0), (32, 23))
    s.stamp(dome())
    s.stamp(door(1 + (beat > 0)))
    s.stamp(sac(beat), (0, -rise))
    s.stamp(ribs())
    return s


def small(crack, lean=0, up=0):
    s = Iron()
    e = Iron(egg_at(crack).px).rows(lambda y: lean * (11 - y) / 9)
    s.stamp(e, (2, 1 - up))
    s.stamp(cradle())
    return s


def i_lays(f):  # an egg in straw, about to open
    f.paint({(x + 3, y + 1): c for (x, y), c in egg_at(2).px.items()})
    for x in range(1, 15):
        f.dot("beast_sand", 2 + x % 3, (x, 13 + x % 2)); f.dot("beast_sand", 4, (x, 12 if x in (1, 2, 13, 14) else 14))


def build():
    icon("icon_lays", i_lays)
    add("brood_hive", 1.0, N, {"idle": [hive(i) for i in range(8)]}, (X, 8), sac_tip=(X, 1), door_tip=(X, 29))
    lean = (1, -1)
    add("hive_egg", 1.0, 14, {"idle": [small(0) for _ in range(2)], "wind": [small(i // 2, lean[i % 2] * (1 + (i > 3))) for i in range(8)]}, (6, 6))


if __name__ == "__main__":
    build()
