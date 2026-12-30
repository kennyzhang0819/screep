"""The Brute: a dead man of the churchyard's own guard, an open helmet and what plate was nailed to him, with a post
out of the yard for a club.
Drawn at the size he has in the game, every part once, like the Hulk (zombie_hulk.py)."""
import math
import beasts
from core import PACK
from zombie_brush import *

N, CELL, GROUND, MIDDLE = 39, 151, 49, 22
TURN = 6
HIP = (17, 34)
NEAR, FAR, NECK = (17, 18), (33, 20), (32, 17)
UPPER, FORE = 11.5, 11.5


def turned(deg):
    return TURN * round(deg / TURN)


def local(tilt):
    turn = Place((0, 0), tilt)
    return lambda p: turn((p[0] - HIP[0], p[1] - HIP[1]))


@part
def trunk(c, tilt):
    x = local(tilt)
    c.flesh(x, [
        ([(6, 36), (4, 26), (6, 16), (14, 9), (26, 9), (35, 15), (38, 25), (36, 35), (28, 41), (12, 41)], HIDE, 11, 0),
        ([(5, 24), (8, 14), (16, 8), (26, 9), (28, 15), (18, 20), (10, 26)], BRUISE, 6, 5),
        ([(20, 30), (30, 26), (38, 30), (35, 39), (26, 42), (18, 39)], PALE, 7, 4),
    ], seed=3, size=2.6)
    c.ribs(x, [(6, 26), (13, 24), (15, 31), (8, 33)], [[(15, 25.5), (6, 28)], [(15, 29), (7, 31.5)]], 1.8, 5)
    c.meat(x, [(5, 34), (12, 33), (14, 38), (8, 40)], 30, 3)
    c.stitch(x, [(9, 13), (12, 17), (18, 18), (24, 14)], gap=3, long=1.3)
    c.stitch(x, [(21, 36), (28, 33), (36, 34)], gap=3, long=1.3)
    c.sores(x, (24, 38), (31, 37))
    # a breastplate, too small and rusted through
    c.plate(x, [(24, 18), (34, 16), (39, 21), (38, 29), (30, 31), (23, 28)], 3, ((31, 16), (32, 31)), .4, 4, ((26, 20), (36, 21), (28, 27)))
    # his spine stands out of a strip of raw muscle
    c.meat(x, [(3, 27), (6, 17), (12, 10), (21, 7), (27, 9), (20, 12), (12, 16), (8, 24)], -45, 6)
    for i, (u, v, a, l) in enumerate(((5, 25, 190, 3), (6, 19, 206, 4), (10, 13, 226, 4.6), (15, 9, 246, 4.6), (21, 7, 262, 4))):
        a = math.radians(a)
        c.spine(x, [(u, v), (u + l * math.cos(a), v + l * math.sin(a))], 3.6, 1.4, BONE, 2, 3)
    c.shelf(x, (4, 32), 6, -10)


@part
def belt(c, tilt):
    x = local(tilt)
    c.chain([x(p) for p in ((6, 36), (14, 39), (24, 40), (35, 37))], RUST, 4, 3.6)


@part
def cloth(c, i):
    w, l, ramp, s = ((7, 9, "red", 2), (5, 7, SHROUD, 2))[i]
    x = Place()
    c.slab(x, [(-w / 2, 0), (w / 2, 0), (w / 2 + .6, l * .8), (w * .15, l), (-w * .1, l * .7), (-w / 2 - .6, l * .95)], ramp, s)
    c.stroke(x, [(-.6, 1), (-1, l * .6)], ramp, s - 1)
    if i == 0:
        c.dots(BELL, 4, (1, 3), (0, 4), (1, 4), (2, 4), (1, 5), (1, 6))


@part
def helm(c, tilt, eye):
    """An iron cap, dented and open at the front, so that all of his face looks out. The neck is at 0."""
    x = Place((0, 0), tilt)
    c.flesh(x, [([(-6, -5), (4, -6), (6, 3), (-3, 6), (-8, 3)], HIDE, 5, 0), ([(-4, -9), (4, -13), (11, -11), (13, -6), (11, -1), (6, 2), (-2, 2)], HIDE, 6, 5),
                ([(4, -9.6), (10, -10), (13.4, -8), (12, -6), (5, -6.4)], HIDE, 2.4, 9)], seed=9, size=2, base=3)
    c.eye(x, (9, -6), eye)
    c.dots(HOLE, 0, x((13, -4)), x((12, -3)))
    c.patch(x, [(2, -5), (7, -4), (8, -1), (3, 0)], MEAT, 0, .4, 2)
    c.plate(x, [(-5, -7), (-5, -11), (0, -15), (6, -15), (11, -11.6), (12, -9.4), (5, -10), (1, -8.4), (0, -3), (-4, -3)], 3, ((1, -16), (0, -4)), .3, 6, ((-3, -9), (6, -12)))
    c.stroke(x, [(-1, -8), (5, -10), (12, -9.4)], IRON, 5)


@part
def jaw(c, tilt):
    x = Place((0, 0), tilt)
    c.flesh(x, [([(-3, -2), (3, 0), (11, -1), (12, 3), (8, 6), (1, 5)], HIDE, 3.4, 0)], seed=5, size=2, base=2.8)
    c.slab(x, [(2, -2), (10, -2.4), (11, 0), (3, 1)], HOLE, 1)
    c.slab(x, [(3, -1.6), (4.6, -1.8), (4.8, 1), (3, 1)], BONE, 3); c.slab(x, [(6.4, -1.6), (7.6, -1.6), (7.8, 1), (6.2, 1)], BONE, 4)
    c.spine(x, [(10, 1), (11, -2), (10.4, -6)], 2.4, 1, BONE, 4, 5)


@part
def upper(c, deg):
    n = UPPER
    x = Place((0, 0), deg)
    c.flesh(x, [([(-6, -4), (4, -6), (7, 1), (5, n + 2), (-4, n + 2), (-7, 5)], HIDE, 6, 0)], seed=21, size=2.4)
    c.meat(x, [(-3, 5), (4, 4), (4, 11), (-3, 11)], 95, 4)


@part
def pauldron(c, tilt):
    """One plate of a boiler, nailed on over the shoulder."""
    x = Place((0, 0), tilt)
    c.plate(x, [(-7, -1), (-5, -7), (2, -9), (8, -5), (8, 2), (3, 5), (-6, 4)], 3, ((-1, -9), (0, 5)), .5, 8, ((-4, -2), (4, -4), (5, 1), (-3, 2)))


@part
def forearm(c, deg):
    n = FORE
    x = Place(Place((0, 0), deg)((0, -n)), deg)
    c.flesh(x, [([(-5, -3), (4, -4), (7, 2), (5, n), (-4, n), (-7, 5)], HIDE, 6, 0)], seed=31, size=2.4, base=2.8)
    c.stitch(x, [(1, -3), (0, 2), (2, 5)], gap=2.6, long=1.2)
    c.plate(x, [(-6, n - 6), (6, n - 7), (6, n - 1), (-5, n)], 3, ((0, n - 7), (0, n)), .45, 5, ((-4, n - 4), (3, n - 5)))


@part
def fist(c, deg):
    """The wrist at 0, closed on the shaft at (1, 5)."""
    x = Place((0, 0), deg)
    c.flesh(x, [([(-5, -1), (4, -2), (7, 3), (6, 8), (-4, 9), (-6, 4)], HIDE, 4, 0)], seed=41, size=2, base=2.4)
    for i, a in enumerate((-5, -1.4, 2.2)):
        c.slab(x, [(a, 3), (a + 3.4, 2.6), (a + 3.4, 8), (a + .4, 8.6)], HIDE, (2, 3, 4)[i], dark=9)
        c.dots(BONE, 3 + (i == 2), x((a + 1, 3.4)), x((a + 2, 3.2)))


@part
def claw(c, deg):
    """The far hand, open."""
    x = Place((0, 0), deg)
    for a in (-30, 0, 30):
        r = math.radians(90 + a)
        k = (math.cos(r) * 6, 1 + math.sin(r) * 6)
        c.spine(x, [(math.cos(r) * 2, 2), k, (k[0] + math.cos(r - .5) * 3, k[1] + math.sin(r - .5) * 3)], 3, 2, HIDE, 3, 3)
        e = (k[0] + math.cos(r - .5) * 3, k[1] + math.sin(r - .5) * 3)
        c.spine(x, [e, (e[0] + math.cos(r - .8) * 2.6, e[1] + math.sin(r - .8) * 2.6)], 1.6, .8, BONE, 4, 5)
    c.flesh(x, [([(-4, -2), (4, -2), (4.6, 3), (-4, 4)], HIDE, 3, 0)], seed=43, size=2)


@part
def club(c, deg):
    """Gripped at 0: a gatepost, its iron still on it, nails driven through."""
    x = Place((0, 0), deg)
    c.slab(x, [(-1.6, 6), (-1.6, -4), (-3.4, -10), (-4.2, -26), (-2, -28), (0, -26.6), (3, -28.4), (4.4, -26), (3.4, -10), (1.6, -4), (1.6, 6)], WOOD, 3, ((-1, 6), (-1, -28)))
    c.stroke(x, [(1, -8), (1.6, -25)], WOOD, 1); c.stroke(x, [(-2, -12), (-2, -22)], WOOD, 2)
    c.slab(x, [(-4, -12), (4, -12), (4, -15), (-4, -15)], IRON, 3); c.slab(x, [(-4.6, -21), (4.8, -21), (4.8, -24.4), (-4.6, -24.4)], IRON, 4)
    for u, v, d in ((4, -18, 1), (4.6, -26, 1), (-4, -17.6, -1), (-4.4, -25.6, -1)):
        c.spine(x, [(u, v), (u + d * 4, v - 1)], 1.8, .8, IRON, 4, 5)
    c.dots("red", 2, x((2, -27)), x((3, -26)), x((2, -26)))


@part
def leg(c, deg, i):
    """From the hip at 0 to the sole at 15."""
    x = Place((0, 0), deg)
    c.flesh(x, [([(-6, -4), (4, -5), (6, 2), (5, 9), (-4, 10), (-7, 3)], HIDE, 5, 0), ([(-5, 7), (3, 6), (6, 11), (8.4, 15), (-6, 15)], HIDE, 4, 2)], seed=81 + i, size=2.4)
    c.plate(x, [(-1, 2), (5, 1), (6, 6), (3, 9), (-1, 7)], 3, ((2, 1), (2, 9)), .4, i, ())
    c.slab(x, [(-5.6, 9), (4, 8), (4.4, 10), (-5.4, 11.4)], SHROUD, 2)
    for a in (2, 5):
        c.slab(x, [(a, 12.6), (a + 2, 12.4), (a + 3.2, 15.3), (a, 15.3)], BONE, 3 + (a > 2))


STAND = dict(by=(0, 0), tilt=0, near=(33, 32, -48), far=(43, 32, -40), feet=((14, 0, 0), (28, 0, 0)), head=(0, 0, 0), gape=6, club=102, bend=(-1, 1), sway=0.0, t=0.0, front=True)


def angle(a, b):
    return turned(math.degrees(math.atan2(a[0] - b[0], b[1] - a[1])))


def draw(eye="zombie", **pose):
    """`club`: how far it is turned from upright; `front`: it is before him, not over his shoulder."""
    p = dict(STAND, **pose)
    c, tilt = Zed(), p["tilt"]
    hip = (HIP[0] + p["by"][0], HIP[1] + p["by"][1])
    x = local(tilt)
    at = lambda q: (hip[0] + x(q)[0], hip[1] + x(q)[1])
    sw = lambda lag: p["sway"] + .5 * wave(p["t"], lag)
    w = p["near"]
    hand = Place(w[:2], turned(w[2]))((1, 5))
    if not p["front"]:
        c.stamp(club(turned(p["club"])), hand)
    sh, f = at(FAR), p["far"]
    el = beasts.ik(sh, f[:2], 10, 10, p["bend"][1])
    far = Zed()
    far.stamp(claw(turned(f[2])), f[:2]); far.stamp(forearm(angle(el, f)), f[:2]); far.stamp(upper(angle(sh, el)), sh)
    c.stamp(far.dimmer())
    a, b = p["feet"]
    c.stamp(leg(turned(b[2]), 1).dimmer(), (b[0], GROUND - 15 - b[1]))
    hang(c, cloth(1), at((14, 38)), sw(.3), 9)
    c.stamp(leg(turned(a[2]), 0), (a[0], GROUND - 15 - a[1]))
    c.stamp(trunk(tilt), hip)
    hang(c, cloth(0), at((25, 39)), sw(0), 9)
    c.stamp(belt(tilt), hip)
    nk = (round(at(NECK)[0]) + p["head"][0], round(at(NECK)[1]) + p["head"][1])
    ht = turned(p["head"][2])
    c.stamp(jaw(turned(ht + p["gape"])), Place(nk, ht)((2, 2)))
    c.stamp(helm(ht, eye), nk)
    if p["front"]:
        c.stamp(club(turned(p["club"])), hand)
    near = at(NEAR)
    el = beasts.ik(near, w[:2], UPPER, FORE, p["bend"][0])
    arm = Zed()
    arm.stamp(upper(angle(near, el)), near); arm.stamp(forearm(angle(el, w)), w[:2]); arm.stamp(fist(turned(w[2])), w[:2])
    c.stamp(arm)
    c.stamp(pauldron(turned(tilt + angle(near, el) * .25)), near)
    return figure(c, MIDDLE, GROUND, N)


def stride(k, reach, up, down=.6):
    k %= 1.0
    if k < down:
        return reach * (1 - 2 * k / down), 0, 0
    q = (k - down) / (1 - down)
    return -reach * math.cos(math.pi * q), up * math.sin(math.pi * q), 18 * math.cos(math.pi * q * .5) ** 2


def frames(eye):
    D = lambda **k: draw(eye, **k)

    def step(i, n=8):
        k = i / n
        feet = []
        for x, lag in ((14, 0), (27, .5)):
            u, h, toe = stride(k + lag, 5, 3)
            feet.append((x + u, h, toe))
        drop = (1, 1, 0, -1)[i % 4]
        return D(by=(.8 * wave(k, .1), drop), feet=feet, near=(33 + 1.6 * wave(k, .1), 31 + drop, -48), far=(42 - 3 * wave(k, .15), 32 + drop, -36), club=102, head=(0, (0, 1, 0, 0)[i % 4], 0), t=k * 2, sway=-1.2 * wave(k * 2, .1))

    def rest(i, n=6):
        k = i / n
        up = round(-.4 - .6 * wave(k))
        return D(by=(0, up), near=(33, 32 + up, -48), far=(43, 32 + .8 * wave(k, .2), -40), head=(0, round(-.4 - .6 * wave(k, .2)) - up, 0), t=k)
    F = dict(feet=((11, 0, 0), (31, 0, 0)))
    return {
        "idle": [rest(i) for i in range(6)],
        "walk": [step(i) for i in range(8)],
        "wind": [D(by=(-1, 1), tilt=-6, near=(16, 30, 20), far=(43, 24, -90), club=-110, front=False, bend=(1, 1), t=.2, sway=-1, **F),
                 D(by=(-2, 0), tilt=-12, near=(18, 7, -120), far=(42, 21, -110), club=-84, front=False, bend=(1, 1), head=(0, 0, -12), gape=24, t=.3, sway=-2, **F),
                 D(by=(-2, -1), tilt=-12, near=(20, 3, -132), far=(42, 20, -110), club=-40, front=False, bend=(1, 1), head=(0, 0, -12), gape=24, t=.4, sway=-1, **F)],
        "hit": [D(by=(2, -1), near=(38, 10, -120), far=(38, 32, -10), club=36, front=True, bend=(1, 1), gape=24, t=.5, sway=-2, **F),
                D(by=(4, 2), tilt=12, near=(43, 28, -60), far=(35, 34, 10), club=126, front=True, bend=(1, 1), head=(0, 1, 6), gape=18, t=.6, sway=2, **F),
                D(by=(4, 2), tilt=12, near=(43, 27, -60), far=(35, 34, 10), club=120, front=True, bend=(1, 1), head=(0, 1, 6), gape=12, t=.7, sway=-1, **F)],
        "rest": [D(by=(3, 1), tilt=6, near=(41, 24, -54), far=(38, 34, -10), club=108, front=True, bend=(1, 1), t=.8, sway=-1, **F),
                 D(by=(1, 1), near=(34, 24, -36), far=(41, 33, -30), club=102, t=.9, sway=1)],
    }


def build():
    # added under names sizes.py does not know, so that nothing resizes him
    for kind, name, eye in (("brute", "sexton", "zombie"), ("thrall_brute", "sexton_thrall", "thrall")):
        PACK.add(name, N, CELL, frames(eye), (68 - MIDDLE + N // 2, N - 2))
        him = PACK.kinds[kind] = PACK.kinds.pop(name)
        him["info"]["k"] = 1.3
