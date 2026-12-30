"""The Bloater and the Gravecaller, drawn at the size they have in the game with the brushes of the giants (zombie_brush.py)."""
import math
import core
from core import PACK
from zombie_brush import *

core.RAMPS.update({"z_pus": ["#371808", "#77370d", "#bd6a16", "#eaa02f", "#ffd268", "#fff3c0"],
                    "z_robe": ["#140d1f", "#261a38", "#3d2b56", "#594279", "#7f65a0", "#b39ac9"]})
ROBE, ACID, SOUL = "z_robe", "z_pus", "zn_soul"
core.RAMPS.setdefault(SOUL, ["#26103f", "#5a1f96", "#a044e6", "#d98cff", "#f6d4ff", "#ffffff"])


def turned(deg, by=6):
    return by * round(deg / by)


# --- the bloater: ground at 30, middle at 16 ------------------------------------------------------

B_N, B_CELL, B_GROUND, B_MIDDLE = 24, 66, 30, 15


@part
def sack(c, s, lit):
    """The belly, `s` how far it is blown up. Its root is at 0: it hangs ahead and down over the knees, tied up with strips of
    shroud, and it has split, and shines through."""
    x = Place()
    k = 1 + s * .09
    P = lambda *q: [(u * k, v * k) for u, v in q]
    c.flesh(x, [(P((-8, -8), (-3, -12), (4, -11), (8, -6), (12, -1), (13, 5), (9, 10), (2, 11), (-4, 8), (-9, 6), (-10, -1)), HIDE, 10, 0),
                (P((0, -5), (6, -6), (12, -1), (13, 5), (9, 10), (2, 11), (-3, 7), (-4, 1)), PALE, 8, 4)], seed=3, size=2.4)
    c.patch(x, P((-9, -4), (-4, -9), (0, -8), (-3, -2), (-9, 1)), BRUISE, 0, .6, 2)
    c.meat(x, P((-9, 2), (-5, 1), (-4, 6), (-8, 6)), 80, 2)
    for pts in (P((1, -5), (5, -6.4), (7, -2), (10, 1), (8.6, 4.6), (5, 3), (3, -1)), P((-3, 1), (1, -.6), (3, 4), (8, 5.6), (7, 10), (1, 9)), P((9.6, 4), (12, 3), (11.6, 6), (9.4, 8))):
        cells = c.patch(x, pts, ACID, 0, .7, 5)
        for q in cells:
            deep = sum((q[0] + a, q[1] + b) in cells for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            far = deep == 4 and all((q[0] + a, q[1] + b) in cells for a, b in ((1, 1), (-1, -1), (1, -1), (-1, 1)))
            c.px[q] = (ACID, min(5, 3 if deep < 4 else 3 + lit + (far > 0)))
    for a, m, b in (P((-10, -3), (1, 0), (10, 9)), P((-6, 7), (3, 4.4), (13, 1))):
        L = smooth([a, m, b], 5, False)
        for u, v in L:
            c.stroke(x, [(u, v), (u, v + 1.4)], SHROUD, 3)
        c.stroke(x, L, SHROUD, 4)
        c.stroke(x, [(u, v + 2) for u, v in L], HIDE, 1)
    c.stitch(x, P((-6, -10), (-1, -7), (1, -3)), gap=2.4, long=1.2)
    for u, v in P((-7, -7), (6, -9), (8, -7)):  # boils
        c.slab(x, [(u - 1.4, v), (u, v - 1.8), (u + 1.6, v), (u + .4, v + 1.4)], ACID, 3 + lit)


@part
def noggin(c, tilt, open_):
    """Small, thrown back by what is under it."""
    x = Place((0, 0), tilt)
    if open_:
        c.slab(x, [(1, -1), (7, -1), (7, 3), (2, 3)], ACID, 4)
    c.flesh(x, [([(-3, 1), (2, 1 + open_), (7, open_), (8, 2 + open_), (5, 4 + open_), (-1, 4 + open_)], HIDE, 2.4, 0)], seed=5, size=2, base=2.4)
    c.flesh(x, [([(-3, 0), (-4, -4), (-1, -7), (4, -7.4), (7, -5), (7, -2), (6, 0), (0, 1)], HIDE, 5, 0)], seed=7, size=2, base=2.4)
    # the skull has burst already
    for u, v, w in ((-3, -6, 4), (-1, -5, 4), (0, -4, 3)):
        c.stroke(x, [(u, v), (u + w, v - 1)], ACID, 3)
    c.dots(ACID, 5, x((0, -6)), x((1, -6))); c.dots(ACID, 4, x((-2, -4)), x((-3, -2)))
    c.eye(x, (4, -5), "zombie")
    c.dots(BONE, 4, x((4, 0)), x((6, 0)))
    c.dots(ACID, 4, x((7, 1 + open_)), x((7, 2 + open_)))
    c.dots(ACID, 3, x((7, 3 + open_)))


@part
def limp(c, deg, i):
    """An arm, hung from 0."""
    x = Place((0, 0), deg)
    c.slab(x, [(-2, -1), (2, -1.4), (2.4, 5), (1.6, 9), (-1.2, 9), (-2.4, 4)], (HIDE, HIDE)[i], 3 - i, ((0, -1), (0, 9)))
    c.slab(x, [(-2.4, 5), (2, 4.6), (2, 6.6), (-2, 7)], SHROUD, 3 - i)
    for a in (-1.4, .2, 1.6):
        c.stroke(x, [(a, 9), (a + .8, 11.4)], HIDE, 3 - i); c.dots(BONE, 4 - i, x((a + 1, 12)))


@part
def stump(c, i):
    """A foot, sole at 0."""
    x = Place()
    c.slab(x, [(-3, -7), (2, -7), (3, -3), (5, 0), (-4, 0), (-4, -3)], HIDE, 3 - i)
    c.dots(BONE, 4 - i, (2, 0), (4, 0)); c.dots(HIDE, 1, (3, 0))
    c.slab(x, [(-4, -5), (3, -5), (3, -3), (-4, -3)], SHROUD, 2)


@part
def boils(c, lit):
    """His back, come up in blisters: they are what one sees of him in a crowd."""
    x = Place()
    c.flesh(x, [([(-7, 8), (-9, 0), (-5, -8), (2, -10), (6, -4), (4, 8)], BRUISE, 7, 0)], seed=15, size=2.2)
    for u, v, w in ((-7.6, 2, 2.6), (-5.6, -5, 3.2), (0, -9.4, 2.8)):
        c.slab(x, [(u - w, v + 1), (u - w * .6, v - w * .8), (u + w * .4, v - w), (u + w, v), (u + w * .5, v + w * .8), (u - w * .5, v + w)], ACID, 3)
        c.dots(ACID, 4 + (lit > 0), (u, v), (u - 1, v), (u, v - 1))
        c.dots(ACID, 5, (u, v - w * .5))


def bloat(d=(0, 0), s=0, lit=0, head=(0, 0, 0), open_=0, arms=(28, -30), feet=((9, 0), (17, 0)), roll=0):
    """`s`: how far it is blown up, `roll`: how far its belly has swung ahead."""
    c = Zed()
    x, y = 13 + d[0], 17 + d[1]
    c.stamp(limp(turned(arms[1]), 1), (x + 6, y - 8))
    c.stamp(stump(1), (feet[1][0], B_GROUND - feet[1][1]))
    c.stamp(boils(lit), (x - 5, y - 6))
    c.stamp(noggin(turned(head[2]), open_), (x + 3 + head[0], y - 10 - s // 2 + head[1]))
    c.stamp(stump(0), (feet[0][0], B_GROUND - feet[0][1]))
    c.stamp(sack(s, lit), (x + roll, y))
    c.stamp(limp(turned(arms[0]), 0), (x - 6, y - 7))
    return figure(c, B_MIDDLE, B_GROUND, B_N)


# --- the gravecaller: ground at 34, middle at 14 ---------------------------------------------------

C_N, C_CELL, C_GROUND, C_MIDDLE = 22, 84, 34, 14


@part
def robe(c, sway, step):
    """From the shoulders at (12, 13) to the floor: a cope of dusk, open over bones and a stole."""
    l = lambda u, v: (u + sway * max(0, v - 13) / 20, v)
    x = lambda p: l(*p)
    c.slab(x, ragged([(7, 14), (2, 24), (-3, 34), (6, 34), (10, 24)], .9, 3, 2), ROBE, 1)
    c.slab(x, [(8, 13), (15, 13), (18, 20), (18, 27), (21, 33.4), (17, 32.4), (14, 34), (10, 32.6), (6, 34), (4, 32.6), (6, 24), (6, 17)], ROBE, 2, ((13, 13), (12, 34)))
    for a, b in (((9, 19), (7, 32)), ((11, 21), (11, 32)), ((16, 24), (18, 32))):
        c.stroke(x, [a, b], ROBE, 1); c.stroke(x, [(a[0] + 1, a[1] + 1), (b[0] + 1, b[1] - 1)], ROBE, 4)
    # ribs, where the cope is open
    c.slab(x, [(12, 15), (17, 15), (18, 21), (13, 22)], HOLE, 1)
    for v in (16, 18, 20):
        c.stroke(x, [(13, v), (17, v)], BONE, 4 if v < 20 else 3)
    c.slab(x, [(12, 22), (16, 22), (17, 30), (15, 31), (13, 30)], SHROUD, 4)
    c.stroke(x, [(14.6, 24), (14.8, 28)], "red", 2); c.stroke(x, [(13, 25.4), (16, 25.4)], "red", 2)
    c.stroke(x, [(6, 23), (12, 24), (18, 22)], BELL, 4)


VERTEBRAE = ((0, 17, 196, 4), (1, 13, 214, 5), (4, 10, 234, 6), (8, 8, 254, 5.4), (12, 8, 272, 4))


@part
def hump(c, glow):
    """His back has come through the cope: spine, and the skin that is left on it."""
    x = Place()
    for i, (u, v, a, l) in enumerate(VERTEBRAE):
        a = math.radians(a)
        c.spine(x, [(u + 1.4, v + 1.4), (u + l * math.cos(a), v + l * math.sin(a))], 3, 1, BONE, 3, 5)
    c.slab(x, [(0, 20), (0, 13), (5, 9), (12, 9), (17, 13), (16, 18), (8, 20)], ROBE, 3, ((9, 8), (8, 20)))
    c.slab(x, ragged([(0, 17), (3, 11), (9, 9), (12, 11), (7, 13), (4, 18)], .7, 2.4, 3), MEAT, 3)
    c.stroke(x, [(2, 15), (5, 12), (10, 11)], MEAT, 4)


@part
def light(c, h):
    """What gathers over the hump while he calls."""
    c.dots(SOUL, 5, (0, 0)); c.dots(SOUL, 4, (0, -1), (-1, 0) if h % 2 else (1, 0))
    if h > 1:
        c.dots(SOUL, 3, (0, -2))


@part
def mask(c, tilt, open_):
    """A long dead face in a cowl; a jaw of bare bone."""
    x = Place((0, 0), tilt)
    c.slab(x, [(-6, 3), (-7, -4), (-3, -9), (3, -10), (6, -7), (3, -4), (2, 4), (-2, 6)], ROBE, 3, ((-1, -10), (-3, 6)))
    c.slab(x, [(1, 2 + open_), (6, 2 + open_), (7, 4 + open_), (4, 6 + open_), (1, 5 + open_)], BONE, 3)
    c.slab(x, [(0, -6), (4, -8), (8, -6), (9, -2), (7, 2), (3, 2.6), (0, -1)], HIDE, 4, ((0, -2), (9, -3)))
    c.dots(HIDE, 1, x((3, 0)), x((4, 1)), x((2, -1)), x((4, 0)))
    c.eye(x, (5, -4), "zombie")
    c.dots(HOLE, 0, x((8, 0))); c.dots(BONE, 4, x((4, 3)), x((6, 3)))
    c.slab(x, [(-1, -7), (4, -10), (9, -8), (9, -6), (4, -7.6), (0, -5)], BELL, 4)


@part
def crook(c, deg, glow):
    """Gripped at 0: a spine of somebody long, a bell-cage of bone at its head with a soul in it."""
    x = Place((0, 0), deg)
    c.stroke(x, [(0, 17), (0, -9)], BONE, 2); c.stroke(x, [(1, 17), (1, -9)], BONE, 3)
    for v in range(-8, 17, 3):
        c.dots(BONE, 4, x((-1, v)), x((1, v))); c.dots(BONE, 1, x((0, v + 1)))
    x = Place(x((0, 4)), deg)
    c.spine(x, [(0, -12), (-3, -17), (0, -23), (6, -24), (10, -20), (9, -16)], 2.6, 1.2, BONE, 3, 5)
    c.spine(x, [(-2, -20), (-6, -22)], 1.8, .8, BONE, 3, 4); c.spine(x, [(3, -23.6), (3, -27.4)], 1.8, .8, BONE, 3, 5)
    c.slab(x, [(2.4, -20), (6, -20.4), (7.4, -16.6), (5, -12.4), (1.6, -14)], SOUL, 2 + min(1, glow))
    c.slab(x, [(3.4, -18), (5.4, -18.4), (6, -16.4), (4.4, -14.4), (3, -15.6)], SOUL, 4 + (glow > 1), dark=0)
    c.stroke(x, [(-1, -8), (2, -8)], BELL, 4); c.tuft(x, (-1, -8), 100, 7, 3, "red", 2)


@part
def sleeve(c, deg, i):
    """An arm of bone in a wide sleeve, hung from 0, the hand at 11."""
    x = Place((0, 0), deg)
    c.spine(x, [(0, 4), (0, 11)], 2, 1.8, HIDE, 3 - i, 4 - i)
    for a in (-1.6, 0, 1.6):
        c.stroke(x, [(a * .6, 11), (a, 13.6)], BONE, 4 - i)
    c.slab(x, [(-2, -2), (2, -2), (4, 6), (1, 8), (-3, 9)], ROBE, 3 - i, ((0, -2), (0, 9)))
    c.stroke(x, [(-3, 8.6), (4, 5.8)], BELL, 3 - i)


def call(d=(0, 0), hand=(24, 19), deg=0, glow=0, t=0.0, sway=0, arm2=28, head=(0, 0, 0), open_=0, step=0):
    c = Zed()
    dx, dy = d
    q = (hand[0], hand[1])
    c.stamp(robe(sway, step), (dx, 0))
    c.stamp(crook(turned(deg, 3), glow), q)
    c.stamp(hump(0), d)
    for i, (u, v, a, l) in enumerate(VERTEBRAE[1:4]):
        if glow > i:
            c.stamp(light(1 + (int(t * 8 + i) % 2)), (u + l * math.cos(math.radians(a)) + dx, v + l * math.sin(math.radians(a)) - 2 + dy), 0)
    s = (14 + dx, 15 + dy)
    a = turned(math.degrees(math.atan2(s[0] - q[0], q[1] - s[1])))
    end = Place((0, 0), a)((0, 11))
    c.stamp(sleeve(a, 1), (q[0] - end[0], q[1] - end[1]))
    c.stamp(mask(turned(head[2]), open_), (15 + dx + head[0], 12 + dy + head[1]))
    c.stamp(sleeve(turned(arm2), 0), (8 + dx, 16 + dy))
    return figure(c, C_MIDDLE, C_GROUND, C_N)


def lifted(k, reach, up, down=.55):
    k %= 1.0
    if k < down:
        return reach * (1 - 2 * k / down), 0
    q = (k - down) / (1 - down)
    return -reach * math.cos(math.pi * q), up * math.sin(math.pi * q)


def bloater():
    def step(i):
        """From one leg to the other, the belly a beat behind."""
        k = i / 8
        a, b = lifted(k, 4, 3), lifted(k + .5, 4, 3)
        return bloat(d=(0, (1, 0, -1, 0)[i % 4]), feet=((9 + a[0], a[1]), (17 + b[0], b[1])), roll=round(wave(k * 2, .3)), arms=(24 + 20 * wave(k), -26 + 16 * wave(k)), head=(0, (0, 1, 0, 0)[i % 4], 0))
    return {
        "idle": [bloat(d=(0, (0, 0, 1, 1, 1, 0)[i]), roll=0, head=(0, (0, 0, 0, 1, 1, 0)[i] - (0, 0, 1, 1, 1, 0)[i] + 0, 0), arms=(28 + 6 * wave(i / 6), -30)) for i in range(6)],
        "walk": [step(i) for i in range(8)],
        "wind": [bloat(d=(-1, 0), s=1, lit=1, head=(-1, 0, -12), open_=1, arms=(50, -50)), bloat(d=(-1, -1), s=2, lit=1, head=(-1, 0, -18), open_=2, arms=(70, -74)), bloat(d=(0, -2), s=3, lit=2, head=(-1, 0, -24), open_=2, arms=(92, -96))],
        "hit": [bloat(d=(2, -1), s=3, lit=2, head=(1, 0, 0), open_=2, arms=(-40, -90), roll=1), bloat(d=(2, 0), s=2, lit=1, head=(1, 0, 12), open_=2, arms=(-50, -80), roll=1), bloat(d=(1, 0), s=1, lit=1, head=(0, 0, 6), open_=1, arms=(-20, -60))],
        "rest": [bloat(d=(1, 0), s=0, arms=(10, -44)), bloat()],
    }


def caller():
    def step(i):
        """The crook is set down, passed, and lifted on again."""
        k = i / 8
        u, h = lifted(k, 3, 2)
        b = (0, 0, -1, -1)[i % 4]
        return call(d=(0, b), hand=(24 + u, 18 - h), deg=3 * wave(k, .25), t=k, sway=round(-1.5 - 1.2 * wave(k * 2, .2)), arm2=28 - 16 * wave(k), head=(0, (0, 1, 0, 0)[i % 4], 0))
    return {
        "idle": [call(d=(0, (0, 0, 1, 1, 1, 0)[i]), t=i / 6, sway=(0, 0, 0, 1, 1, 0)[i], arm2=28 + 6 * wave(i / 6)) for i in range(6)],
        "walk": [step(i) for i in range(8)],
        "wind": [call(d=(-1, 0), hand=(23, 14), deg=-6, glow=1, t=.1, arm2=-20, open_=1), call(d=(-1, -1), hand=(22, 10), deg=-12, glow=2, t=.2, arm2=-70, open_=1, head=(0, 0, -6)), call(d=(-1, -1), hand=(21, 8), deg=-15, glow=3, t=.35, arm2=-110, open_=2, head=(0, 0, -12), sway=-1)],
        "hit": [call(d=(2, 1), hand=(27, 16), deg=18, glow=3, t=.5, arm2=-80, open_=2, sway=-3, head=(1, 0, 0)), call(d=(2, 1), hand=(27, 17), deg=15, glow=3, t=.6, arm2=-70, open_=2, sway=-2, head=(1, 1, 0)), call(d=(1, 1), hand=(26, 18), deg=9, glow=2, t=.75, arm2=-40, open_=1, sway=1)],
        "rest": [call(d=(1, 0), hand=(25, 19), deg=3, glow=1, t=.9, arm2=0), call(t=1.0)],
    }


def bust(t):
    """The gravecaller for the HUD, on the grid of the commanders' faces (portraits.py)."""
    c, x = Zed(), Place()
    up = round(.6 * wave(t))
    for u, v, a, l in ((2, 23, 200, 6), (4, 17, 218, 8), (8, 12, 236, 9), (13, 9, 254, 7)):
        a = math.radians(a)
        c.spine(x, [(u + 2, v + 2 + up), (u + l * math.cos(a), v + l * math.sin(a) + up)], 4.4, 1.2, BONE, 3, 5)
    c.slab(x, ragged([(-1, 34), (-1, 19), (6, 13), (18, 12), (28, 22), (32, 34)], .8, 3, 2), ROBE, 2, ((12, 12), (10, 34)))
    c.slab(x, ragged([(0, 24), (3, 17), (9, 13), (13, 14), (11, 18), (6, 21), (3, 27)], 1, 2.6, 3), MEAT, 3)
    for a, b in (((5, 24), (3, 33)), ((11, 23), (10, 33)), ((26, 25), (28, 33))):
        c.stroke(x, [a, b], ROBE, 1); c.stroke(x, [(a[0] + 1, a[1]), (b[0] + 1, b[1])], ROBE, 4)
    c.slab(x, [(14, 26), (25, 26), (26, 34), (14, 34)], HOLE, 1)
    for v in (27.4, 30, 32.6):
        c.spine(x, [(14, v), (20, v - 1), (26, v)], 1.6, 1.4, BONE, 3, 3)
    c.stroke(x, [(4, 25), (13, 26), (18, 30)], BELL, 4)
    # the cowl, and what is left of a face in it
    c.slab(x, [(9, 25), (7, 14), (11, 6), (19, 3), (27, 6), (27, 9), (19, 9), (15, 14), (15, 24), (13, 28)], ROBE, 3, ((17, 3), (11, 26)))
    c.slab(x, [(16, 22), (26, 22), (28, 25), (24, 29), (17, 27)], BONE, 3)
    c.flesh(x, [([(14, 10), (18, 7), (25, 8), (29, 12), (30, 17), (27, 21), (19, 22), (15, 18)], HIDE, 6, 0), ([(19, 11), (25, 10), (29, 12), (28, 14), (20, 14)], HIDE, 2.6, 4)], base=2.9, seed=4, size=2.4)
    c.meat(x, [(17, 17), (22, 17), (23, 20), (18, 21)], 20, 2)
    c.eye(x, (23, 14)); c.dots(HOLE, 0, (29, 18), (29, 19), (28, 19))
    for i in range(4):
        c.slab(x, [(18 + i * 2.6, 20.6), (19.6 + i * 2.6, 20.6), (19.6 + i * 2.6, 23.4), (18.2 + i * 2.6, 23.4)], BONE, 4)
    c.slab(x, [(13, 11), (19, 6.4), (28, 8), (29, 11), (20, 9.6), (14, 14)], BELL, 4, ((20, 6), (19, 12)))
    c.dots(SOUL, 4, (25, 8), (25, 9)); c.dots(SOUL, 5, (26, 8))
    f = core.Fig()
    f.paint({q: v for q, v in c.px.items() if q[1] < 32}, False)
    im = f.render(52, 10)
    im.paste((0, 0, 0, 0), (0, 42, 52, 52))  # no outline under the bust: the frame is there
    return im


def build():
    # added under names sizes.py does not know, so that nothing resizes them
    PACK.add("swollen", B_N, B_CELL, bloater(), (12, 12))
    PACK.add("cantor", C_N, C_CELL, caller(), (37 - C_MIDDLE + C_N // 2, -2 - C_GROUND + C_N))
    for kind, name, k in (("bloater", "swollen", .94), ("caller", "cantor", .92)):
        PACK.kinds[kind] = PACK.kinds.pop(name)
        PACK.kinds[kind]["info"]["k"] = k
    PACK.add("face_zombies", 32, 52, {"idle": [bust(k / 6) for k in range(6)]}, (16, 16))
