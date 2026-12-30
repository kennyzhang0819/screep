"""The Hulk: a giant sewn together out of a churchyard, his own coffin chained to his back and the bell that buried him in his
fist. Drawn at the size he has in the game, every part once, like the Titan (beast_titan.py)."""
import math
import beasts
from core import PACK
from zombie_brush import *

N, CELL, GROUND, MIDDLE = 76, 252, 99, 46
TURN = 6
HIP = (30, 70)  # what is drawn as he stands turns about it
NEAR, FAR, NECK = (38, 31), (61, 33), (57, 27)
UPPER, FORE = 26.0, 27.0
SKULL = 0.86


def turned(deg):
    return TURN * round(deg / TURN)


def local(tilt):
    turn = Place((0, 0), tilt)
    return lambda p: turn((p[0] - HIP[0], p[1] - HIP[1]))


# --- the back ------------------------------------------------------------------------------------

@part
def coffin(c, tilt):
    """Leaning on his back, foot end down, its lid stove in and somebody still in it."""
    x = Place(local(tilt)((12, 34)), tilt - 17)
    box = [(-7, 26), (-11, -14), (-6, -27), (6, -27), (11, -14), (7, 26)]
    c.slab(x, [(u - 3.4, v + 1) for u, v in box], WOOD, 1)
    c.slab(x, box, WOOD, 3)
    for u, v0, v1 in ((-4.4, -25, 24), (.4, -26, 25), (5, -25, 24)):
        c.stroke(x, [(u, v0), (u * .9, v1)], WOOD, 1)
    for u, v0, v1 in ((-7.6, -14, 4), (-2, -20, -8), (3, 6, 20), (7.6, -10, 8), (-2.4, 8, 16)):
        c.stroke(x, [(u, v0), (u, v1)], WOOD, 2)
    c.stroke(x, [(-6, -26), (6, -26)], WOOD, 5); c.stroke(x, [(-6, -26), (-10.4, -14)], WOOD, 4)
    # the hole in the lid
    c.patch(x, [(-6, -20), (1, -23), (6, -17), (5, -6), (0, -2), (-5, -8)], HOLE, -1, 1.3, 4)
    c.plate(x, [(-10, 6), (9.4, 6), (9, 11), (-9.4, 11)], 3, None, .45, 3, ((-7, 8), (0, 8), (6, 8)))
    # brass cross on the lid's foot
    c.stroke(x, [(0, 13), (0, 21)], BELL, 4); c.stroke(x, [(-2, 15), (2, 15)], BELL, 4)


@part
def tenant(c, tilt):
    """The arm and skull of whoever is in the coffin, hung out over its edge. The elbow is at 0."""
    x = Place((0, 0), tilt)
    c.spine(x, [(6, -3), (0, 0), (-3, 9)], 2.6, 2.0, BONE, 3, 3)
    for a in (-6, -3.6, -1.2):
        c.spine(x, [(-3, 9), (a, 12), (a - .4, 15.5)], 1.3, .8, BONE, 3, 4)


@part
def trunk(c, tilt):
    x = local(tilt)
    c.flesh(x, [
        ([(14, 72), (9, 56), (12, 38), (20, 22), (34, 12), (50, 14), (62, 25), (67, 38), (64, 54), (60, 68), (46, 78), (26, 78)], HIDE, 20, 0),
        ([(13, 58), (20, 50), (32, 52), (36, 64), (30, 76), (18, 77), (12, 70)], HIDE, 9, 5),             # haunch
        ([(34, 52), (50, 47), (63, 50), (67, 60), (60, 73), (46, 80), (34, 74), (30, 62)], PALE, 13, 6),   # the belly hangs over the belt
        ([(46, 34), (58, 27), (68, 34), (69, 44), (61, 52), (48, 50), (43, 42)], HIDE, 9, 9),              # breast
        ([(12, 40), (17, 24), (30, 11), (45, 9), (56, 17), (55, 27), (42, 33), (26, 38), (16, 48)], HIDE, 11, 8),  # the hunch
    ], seed=3)
    # sections: a stranger's skin over the hunch, bare muscle down the flank, ribs under it
    c.patch(x, [(26, 13), (40, 8), (50, 11), (48, 20), (38, 26), (29, 24)], BRUISE, 0, .8, 2)
    c.stitch(x, [(27, 13), (28, 23), (38, 27), (48, 21), (51, 12)])
    c.ribs(x, [(15, 44), (22, 38), (32, 40), (34, 50), (28, 57), (17, 56)],
           [[(33, 41), (24, 40), (15, 46)], [(34, 45.5), (25, 45), (15.5, 51)], [(34, 50), (26, 50), (17, 56)]], 2.8, 5)
    c.meat(x, [(9, 56), (16, 57), (25, 58), (29, 66), (22, 70), (11, 68)], 70, 3)
    c.stitch(x, [(36, 57), (46, 53), (56, 55), (64, 53)])
    c.meat(x, [(52, 62), (60, 60), (62, 66), (55, 72), (49, 70)], 20, 8)
    c.meat(x, [(50, 33), (58, 30), (64, 34), (62, 41), (53, 42)], 30, 6)
    c.veins(x, [(40, 60), (44, 63), (43, 68), (47, 73)], [(44, 63), (49, 61)], [(38, 66), (40, 71)])
    c.sores(x, (22, 66), (57, 47), (47, 45), (42, 69), (60, 57))
    c.crack(x, (38, 76), (46, 77), (54, 74)); c.crack(x, (15, 33), (20, 30), (22, 26)); c.crack(x, (52, 24), (55, 20))
    # moss and fungus on what never sees the sun move
    for i, (u, v) in enumerate(((22, 21), (25, 18), (29, 15), (33, 12), (37, 10), (41, 9), (45, 9), (49, 10), (18, 26), (52, 13))):
        c.tuft(x, (u, v + 1), 250 + (u - 30) * 1.2, 3.4 + (i * 5 % 4), 3, MOSS, 2 + i % 3, .15)
    c.shelf(x, (13, 40), 9, -12); c.shelf(x, (11.5, 46), 7, -10, step=2); c.shelf(x, (18, 33.5), 7, -20, step=4)


@part
def harness(c, tilt):
    """Chains that hold the coffin, over the shoulder and round the belly, and a belt of plate."""
    x = local(tilt)
    c.chain([x(p) for p in ((15, 26), (28, 30), (42, 40), (54, 46), (66, 46))])
    c.chain([x(p) for p in ((10, 60), (20, 64), (32, 69), (46, 72), (62, 66))], RUST, 4)
    c.plate(x, [(39, 64), (51, 63), (53, 71), (50, 77), (42, 78), (38, 72)], 3, ((45, 62), (46, 79)), .35, 7, ((41, 66), (50, 65), (42, 75)))
    c.stroke(x, [(45, 66), (45, 74)], BELL, 4); c.stroke(x, [(43, 68), (47, 68)], BELL, 4)


@part
def shroud(c, i):
    """A strip of his winding sheet, hung at 0."""
    w, l, step = ((9, 17, 3), (7, 13, 2), (8, 15, 3))[i]
    x = Place()
    c.slab(x, ragged([(-w / 2, 0), (w / 2, 0), (w / 2 + 1, l * .7), (w * .2, l), (0, l * .75), (-w * .3, l * .95), (-w / 2 - 1, l * .6)], .7, 3, i), SHROUD, step)
    for u in (-w * .2, w * .22):
        c.stroke(x, [(u, 1), (u - .5, l * .6)], SHROUD, step - 1)


# --- the head --------------------------------------------------------------------------------------

@part
def neck(c, tilt):
    x = Place((0, 0), tilt)
    c.flesh(x, [([(-12, -9), (2, -11), (12, -4), (12, 8), (2, 12), (-10, 9)], HIDE, 9, 0)], base=2.1, seed=8)
    c.meat(x, [(-3, -4), (8, -3), (9, 7), (-2, 8)], 25, 2)


@part
def skull(c, tilt):
    """Low brow, no nose left, no lips: a grin. The neck joins at 0."""
    x = scaled(Place((0, 0), tilt), SKULL)
    c.flesh(x, [
        ([(-6, 1), (-7, -9), (-2, -17), (7, -20), (16, -17), (20, -10), (21, -2), (14, 3), (2, 5)], HIDE, 9, 0),
        ([(8, -11), (15, -13.5), (21, -11), (22, -7.5), (15, -7.5), (8, -8)], HIDE, 3, 5),
        ([(1, -6), (8, -7), (11, -2), (7, 3), (1, 2)], HIDE, 4, 4),
    ], seed=12, size=2.6)
    c.patch(x, [(-4, -13), (2, -19), (9, -19.5), (8, -14), (2, -11)], BONE, -1, .6, 3)
    c.crack(x, (1, -18), (3, -15), (1, -13))
    c.stitch(x, [(-6, -8), (0, -9), (5, -12.5), (9, -18)], gap=3.2, long=1.4)
    # what was a nose
    c.dots(HOLE, 0, *[x(p) for p in ((20, -5), (20, -4), (21, -4), (19, -4))])
    c.eye(x, (13, -8))


@part
def teeth(c, tilt):
    """The upper row, set in what is left of his gums."""
    x = scaled(Place((0, 0), tilt), SKULL)
    c.slab(x, [(6, -2), (21, -4), (22, 0), (8, 2)], MEAT, 2)
    for i in range(5):
        u = 7.4 + i * 3.1
        c.slab(x, [(u, -1.6 - i * .3), (u + 2.4, -2 - i * .3), (u + 2.3, 3 - i * .1), (u + .3, 3.2 - i * .1)], BONE, 4 - (i == 0), dark=9)


@part
def jaw(c, tilt):
    """Hinged at 0, held by an iron strap."""
    x = scaled(Place((0, 0), tilt), SKULL)
    c.flesh(x, [([(-4, -4), (3, -2), (9, 4), (20, 3), (22, 7), (19, 13), (8, 14), (0, 9)], HIDE, 5, 0)], seed=5, size=2.6)
    c.slab(x, [(4, 1), (19, 1), (20, 5), (7, 6)], MEAT, 2)
    for i in range(5):
        u = 4.8 + i * 3.1
        c.slab(x, [(u + .3, -.6), (u + 2.1, -.9), (u + 2.5, 4), (u, 4.2)], BONE, 4 - (i == 0), dark=9)
    c.plate(x, [(9, 6), (14, 5.4), (14.6, 14), (10, 15)], 3, None, .5, 2, ((11, 8), (11, 12)))
    c.tuft(x, (4, 11), 95, 6, 3, MOSS, 2); c.tuft(x, (8, 13), 90, 7, 3, MOSS, 3, .1)


@part
def gorge(c, tilt):
    x = scaled(Place((0, 0), tilt), SKULL)
    c.slab(x, [(1, -3), (20, -3), (21, 5), (16, 9), (3, 8)], HOLE, 2)
    c.slab(x, [(6, 5), (15, 5), (17, 8), (8, 9)], MEAT, 3, dark=0)


def head(c, at, tilt, gape):
    x = scaled(Place(at, tilt), SKULL)
    hinge = x((3, 3))
    c.stamp(gorge(tilt), x((0, 0)), 0)
    c.stamp(jaw(turned(tilt + gape)), hinge)
    c.stamp(skull(tilt), at)
    c.stamp(teeth(tilt), at)


# --- the limbs, each hung from its joint at 0 -------------------------------------------------------

@part
def upper(c, deg, tilt):
    n = UPPER
    x = Place((0, 0), deg)
    c.flesh(x, [
        ([(-8, 2), (8, 0), (10, 12), (7, n + 3), (-7, n + 4), (-10, 12)], HIDE, 9, 0),
        ([(-13, -3), (-8, -13), (4, -14), (13, -6), (14, 6), (8, 17), (1, 19), (-8, 13)], HIDE, 11, 4),
        ([(-9, 14), (-2, 12), (2, 20), (-1, n + 2), (-7, n + 2)], HIDE, 5, 4),
    ], seed=21)
    c.meat(x, [(-2, 9), (7, 7), (9, 14), (6, 24), (0, 25), (-3, 17)], 95, 4)
    c.patch(x, [(-11, -4), (-6, -12), (3, -13), (5, -4), (-3, 3), (-10, 4)], BRUISE, 0, 1, 6)
    c.stitch(x, [(-11, 5), (-3, 4), (5, -3), (4, -13)])
    c.sores(x, (9, 1), (-6, 9), (10, -4))
    # a board and a stone nailed on for a pauldron
    z = Place((0, 0), deg * .5 + tilt * .5)
    c.board(z, (-13, -4), (9, -13), 7, 3)
    c.board(z, (-11, 3), (13, -5), 6.4, 4, split=1)
    c.nails(z, (-8, -3), (6, -9))


@part
def forearm(c, deg):
    """Drawn from the wrist up."""
    n = FORE
    x = Place(Place((0, 0), deg)((0, -n)), deg)
    c.flesh(x, [
        ([(-8, -3), (3, -6), (11, 1), (13, 10), (9, n), (-7, n + 1), (-11, 12)], HIDE, 10, 0),
        ([(-10, 2), (-3, -3), (2, 6), (0, 18), (-6, 21), (-11, 12)], HIDE, 6, 4),
        ([(2, -4), (10, 1), (12, 10), (8, 19), (3, 16), (1, 5)], PALE, 6, 5),
    ], seed=31)
    c.stitch(x, [(1, -4), (0, 6), (2, 15), (7, 20)])
    c.meat(x, [(-10, 5), (-4, 3), (-1, 11), (-3, 19), (-8, 18)], 85, 9)
    c.veins(x, [(5, 0), (7, 6), (5, 12)], [(7, 6), (10, 9)])
    # a manacle, too tight for years, and moss under it
    c.plate(x, [(-10, n - 8), (10.5, n - 9), (10, n - 1), (-9, n)], 3, ((0, n - 9), (0, n)), .4, 5, ((-6, n - 6), (1, n - 6), (7, n - 7)))
    for u in (-7, -2, 4):
        c.tuft(x, (u, n - 1), 95 - u, 4, 3, MOSS, 2, .1)


@part
def fist(c, deg):
    """The wrist at 0, closed round the chain at (4, 12)."""
    x = Place((0, 0), deg)
    c.flesh(x, [([(-10, -1), (0, -4), (9, -2), (12, 6), (11, 15), (0, 18), (-10, 15), (-12, 6)], HIDE, 8, 0)], seed=41, base=2.3)
    for i, (a, b) in enumerate(((-11, -5.4), (-5.4, 0), (0, 5.6), (5.6, 11))):
        c.flesh(x, [([(a, 6), (b, 5), (b + .4, 11), (b - .4, 18.4), (a + .8, 18.6), (a - .5, 12)], HIDE, 3.4, 0)], base=(2.0, 2.4, 2.7, 3.0)[i], seed=50 + i, dark=9)
        c.slab(x, [(a + 1, 15.4), (b - .8, 15.2), (b - 1, 19), (a + 1.6, 19)], BONE, (2, 3, 3, 4)[i])
        c.patch(x, [(a + 1.2, 5.6), (b - 1, 5.2), (b - 1, 8.4), (a + 1.4, 8.6)], BONE if i in (1, 3) else MEAT, 0, .3, i, False)
    c.flesh(x, [([(6, -3), (12, 0), (15, 7), (13, 13), (9, 12), (8, 5)], HIDE, 3.4, 0)], base=3.0, seed=61)
    c.slab(x, [(12, 10), (15, 10), (13, 14.4), (11, 13)], BONE, 4)


@part
def far_upper(c, deg):
    n = 18
    x = Place((0, 0), deg)
    c.flesh(x, [([(-7, -5), (4, -7), (8, 1), (6, n), (-4, n + 2), (-7, 7)], HIDE, 7, 0)], seed=71)
    c.meat(x, [(-3, 5), (4, 4), (4, 14), (-2, 15)], 90, 3)


@part
def far_fore(c, deg):
    """Two bones and what still hangs on them."""
    n = 20
    x = Place((0, 0), deg)
    c.spine(x, [(-2, 0), (-3, n * .5), (-1, n)], 3, 2.4, BONE, 2, 3)
    c.spine(x, [(3, 0), (3.6, n * .5), (2, n)], 3, 2.4, BONE, 3, 3)
    c.flesh(x, [([(-6, -5), (5, -5), (7, 2), (5, 9), (1, 7), (-1, 11), (-5, 7)], HIDE, 5, 0)], seed=74)
    c.tuft(x, (-3, 8), 100, 8, 3, MEAT, 2); c.tuft(x, (3, 7), 85, 6, 3, HIDE, 2)


@part
def claw(c, deg, spread):
    """The far hand, open: long fingers, the nails longer."""
    x = Place((0, 0), deg)
    for i, a in enumerate((-34, -12, 10, 34)):
        r = math.radians(90 + a * (1 + spread * .3))
        k = (math.cos(r + .25) * 8, 3 + math.sin(r + .25) * 8)
        e = (k[0] + math.cos(r - .45) * 7, k[1] + math.sin(r - .45) * 7)
        c.spine(x, [(math.cos(r) * 3, 4), k, e], 3.4, 2.4, HIDE, 3, 3)
        c.spine(x, [e, (e[0] + math.cos(r - .9) * 5, e[1] + math.sin(r - .9) * 5)], 2.4, .8, BONE, 3, 5)
    c.flesh(x, [([(-5, -2), (5, -2), (6.5, 4), (4, 8), (-4, 8), (-6, 4)], HIDE, 4, 0)], seed=77)


@part
def leg_top(c, deg, i):
    x = Place((0, 0), deg)
    c.flesh(x, [([(-11, -4), (0, -8), (10, -4), (11, 6), (7, 16), (-5, 17), (-11, 8)], (HIDE, BRUISE)[i], 9, 0)], seed=81 + i)
    c.stitch(x, [(-10, 7), (0, 9), (10, 6)])


@part
def leg_low(c, deg, i):
    """Drawn from the ankle up."""
    n = 13
    x = Place(Place((0, 0), deg)((0, -n)), deg)
    c.flesh(x, [([(-8, -4), (5, -5), (9, 2), (7, n + 2), (-6, n + 2), (-9, 5)], (HIDE, HIDE)[i], 7, 0)], seed=84 + i)
    c.meat(x, [(0, -2), (7, 0), (6, 8), (1, 9)], 90, 5 + i)
    for k, (v, u) in enumerate(((7, -1), (10.5, 1))):
        c.slab(x, [(-8.5, v), (8 + u, v - 1.4), (8 + u, v + 1.6), (-8, v + 3)], SHROUD, 3 - k, dark=9)


@part
def foot(c, deg, i):
    """The ankle at 0, the sole at 8."""
    x = Place((0, 0), deg)
    c.flesh(x, [([(-9, 0), (3, -3), (10, 2), (14, 8), (-10, 8.4), (-11, 5)], HIDE, 6, 0)], seed=88, base=2.4)
    for k, a in enumerate((2, 6.6, 11)):
        c.slab(x, [(a - 1.6, 4), (a + 2, 3.4), (a + 3.4, 8.4), (a - 1.6, 8.4)], HIDE, 3 + (k == 2), dark=2)
        c.slab(x, [(a + 1, 6), (a + 3.4, 6), (a + 4, 8.4), (a + 1, 8.4)], BONE, 3 + (k == 2), dark=9)


# --- the bell ----------------------------------------------------------------------------------------

@part
def bell(c, deg):
    """Hung at 0 from its crown."""
    x = Place((0, 0), deg)
    c.slab(x, [(-2, 26), (3, 26), (4, 33), (0, 35.4), (-3, 33)], IRON, 3)
    c.slab(x, [(-4, -2), (4, -2), (5, 4), (-5, 4)], BELL, 3)
    c.slab(x, [(-1.6, 0), (1.6, 0), (1.6, 2), (-1.6, 2)], HOLE, 1, dark=0)
    c.turned(x, [(3, 6), (5, 9), (9, 10.6), (17, 11.6), (22, 13.6), (26, 16.4), (29, 17)], BELL,
             ((3, 5, 1), (8, 9, -2), (9, 10, 1), (20, 21, -2), (21, 22, 1), (26, 27, -1), (27, 30, 1)), (1, 2, 2, 3, 3, 4, 5, 4, 3, 2))
    # verdigris runs from the bands, a split goes up from the lip
    for u, v, l in ((-7, 9, 7), (-3, 21, 5), (4, 9, 5), (9, 21, 6), (-11, 21, 4)):
        c.stroke(x, [(u, v), (u + .3, v + l)], HIDE, 3)
        c.stroke(x, [(u + 1, v), (u + 1.2, v + l * .6)], HIDE, 2)
    P = [(5, 29.6), (4, 25), (7, 22), (5, 18), (7, 14)]
    c.stroke(x, P, HOLE, 0); c.stroke(x, [(u - 1, v) for u, v in P[:3]], HOLE, 1); c.stroke(x, [(u + 1, v) for u, v in P[:-1]], BELL, 5)
    c.stroke(x, [(-3, 12), (-3, 18)], BELL, 1); c.stroke(x, [(-5, 14), (-1, 14)], BELL, 1)


# --- the poses -----------------------------------------------------------------------------------------

STAND = dict(by=(0, 0), tilt=0, near=(55, 73, -6), far=(88, 52, -112), spread=0, feet=((25, 91, 0), (54, 89, 0)), head=(0, 0, 0), gape=6, bell=(82, 68, -10), slack=5, bend=(-1, 1), sway=0.0, t=0.0, shrug=(0, 0))


def angle(a, b):
    return turned(math.degrees(math.atan2(a[0] - b[0], b[1] - a[1])))


def leg(c, hip, ankle, toe, i):
    kn = beasts.ik(hip, ankle, 12.5, 13, 1)
    out = Zed()
    out.stamp(foot(turned(toe), i), ankle)
    out.stamp(leg_low(angle(kn, ankle), i), ankle)
    out.stamp(leg_top(angle(hip, kn), i), hip)
    c.stamp(out if not i else out.dimmer())


def draw(**pose):
    p = dict(STAND, **pose)
    c, tilt = Zed(), p["tilt"]
    hip = (HIP[0] + p["by"][0], HIP[1] + p["by"][1])
    x = local(tilt)
    at = lambda q: (hip[0] + x(q)[0], hip[1] + x(q)[1])
    sw = lambda lag: p["sway"] + .8 * wave(p["t"], lag)
    c.stamp(coffin(tilt), hip)
    hang(c, tenant(turned(tilt)), at((1, 18)), sw(.2), 14)
    # the far arm, thin and quick
    sh, el_to = at(FAR), p["far"]
    el = beasts.ik(sh, el_to[:2], 18, 20, p["bend"][1])
    far = Zed()
    far.stamp(claw(turned(el_to[2]), p["spread"]), el_to[:2])
    far.stamp(far_fore(angle(el, el_to)), el)
    far.stamp(far_upper(angle(sh, el)), sh)
    c.stamp(far.dimmer())
    leg(c, at((48, 70)), p["feet"][1][:2], p["feet"][1][2], 1)
    hang(c, shroud(1), at((56, 71)), sw(.3))
    leg(c, at((26, 72)), p["feet"][0][:2], p["feet"][0][2], 0)
    c.stamp(trunk(tilt), hip)
    c.stamp(neck(tilt), at(NECK))
    for i, q in ((0, (37, 72)), (2, (48, 75))):
        hang(c, shroud(i), at(q), sw(i * .1))
    c.stamp(harness(tilt), hip)
    nk = (round(at(NECK)[0]) + 4 + p["head"][0], round(at(NECK)[1]) + p["head"][1])
    head(c, nk, turned(p["head"][2]), p["gape"])
    # the bell, then the arm that holds it
    near = (at(NEAR)[0] + p["shrug"][0], at(NEAR)[1] + p["shrug"][1])
    w = p["near"]
    hand = Place(w[:2], turned(w[2]))((3, 13))
    b = p["bell"]
    c.stamp(bell(turned(b[2])), b[:2])
    mid = ((hand[0] + b[0]) / 2, (hand[1] + b[1]) / 2 + p["slack"])
    c.chain([hand, mid, b[:2]])
    out = Zed()
    el = beasts.ik(near, w[:2], UPPER, FORE, p["bend"][0])
    out.stamp(forearm(angle(el, w)), w[:2])
    out.stamp(fist(turned(w[2])), w[:2])
    out.stamp(upper(angle(near, el), tilt), near)
    c.stamp(out)
    return figure(c, MIDDLE, GROUND, N)


def stride(k, reach, up, down=.6):
    """One foot at k: how far ahead of its middle, how high, and how it is turned."""
    k %= 1.0
    if k < down:
        return reach * (1 - 2 * k / down), 0, 0
    q = (k - down) / (1 - down)
    return -reach * math.cos(math.pi * q), up * math.sin(math.pi * q), 22 * math.cos(math.pi * q * .5) ** 2


def walk(i, n=12):
    """He throws his weight from foot to foot; the ground gives him back a jolt, and the bell swings a beat behind."""
    k = i / n
    feet = []
    for x, y, lag in ((26, 91, 0), (52, 89, .5)):
        u, h, toe = stride(k + lag, 10.5, 8)
        feet.append((x + u, y - h - 7 * math.sin(math.radians(toe)), toe))
    drop = (2, 3, 1, 0, -1, 0)[i % 6]  # lowest just after a foot lands
    lean = 1.6 * wave(k, .1)
    swing = wave(k, .3)
    hand = (64 + 2 * swing, 52.6 + drop * .7, -12)
    return draw(by=(lean, drop - 1), near=hand, far=(86 - 4 * wave(k, .15), 54 + drop, -96), feet=feet, head=(0, (0, 0, 1, 1, 0, 0)[i % 6], 0),
                bell=(hand[0] + 9 - 2 * swing, hand[1] + 10, 12 * swing), slack=0, t=k * 2, sway=-1 - 2 * wave(k, .2), gape=(6, 12, 12, 6, 6, 6)[i % 6])


def idle(i, n=8):
    k = i / n
    up = round(-.5 - .8 * wave(k))
    return draw(by=(0, up), head=(0, round(-.5 - .8 * wave(k, .15)) - up, 0), far=(88, 52 + 1.4 * wave(k, .2), -112), near=(55, 73 + up * .5, -6), t=k)


def frames():
    """The bell goes back, right round over his head, and down two bodies ahead of him."""
    back, down = -12, 12
    wide = ((20, 91, 0), (58, 89, 0))
    B = dict(feet=wide, slack=0)
    return {
        "idle": [idle(i) for i in range(8)],
        "walk": [walk(i) for i in range(12)],
        "wind": [
            draw(by=(-2, 2), tilt=-6, near=(44, 74, 12), far=(86, 40, -130), bell=(31, 64, 42), head=(0, 1, -6), t=.1, sway=-3, **B),
            draw(by=(-5, 0), tilt=back, near=(11, 18, 120), far=(84, 34, -140), bell=(-6, 8, 102), bend=(1, 1), head=(2, 0, back), gape=24, spread=1, t=.2, sway=-4, shrug=(-3, -3), **B),
            draw(by=(-4, -2), tilt=back, near=(26, -9, 162), far=(86, 36, -140), bell=(19, -26, 156), bend=(1, 1), head=(2, -1, back), gape=30, spread=1, t=.3, sway=2, shrug=(-2, -6), **B),
        ],
        "hit": [
            draw(by=(3, -1), near=(72, 4, -132), far=(76, 58, -60), bell=(91, -10, -126), bend=(1, 1), head=(1, 0, 0), gape=30, spread=1, t=.4, sway=-5, shrug=(2, -4), **B),
            draw(by=(8, 5), tilt=down, near=(92, 60, -66), far=(66, 62, -30), bell=(119, 68, -18), bend=(1, 1), head=(0, 3, 6), gape=24, t=.5, sway=5, shrug=(3, 0), **B),
            draw(by=(7, 4), tilt=down, near=(91, 58, -60), far=(68, 62, -36), bell=(118, 63, -36), bend=(1, 1), head=(0, 2, 6), gape=18, t=.6, sway=-3, shrug=(3, 0), **B),
        ],
        "rest": [
            draw(by=(6, 3), tilt=6, near=(86, 64, -42), far=(74, 60, -66), bell=(113, 68, -6), head=(0, 2, 0), t=.7, sway=-2, feet=wide, slack=4),
            draw(by=(3, 2), near=(72, 70, -24), far=(82, 56, -90), bell=(101, 68, -12), head=(0, 1, 0), t=.8, sway=1, feet=((23, 91, 0), (56, 89, 0)), slack=5),
            draw(by=(1, 1), near=(62, 72, -12), far=(86, 54, -102), bell=(90, 68, -12), t=.9, slack=5),
        ],
    }


def build():
    # added under a name sizes.py does not know, so that nothing resizes him; the tip is where the bell lands
    PACK.add("gallows", N, CELL, frames(), (122 - MIDDLE + N // 2, N - 1))
    him = PACK.kinds["hulk"] = PACK.kinds.pop("gallows")
    him["info"]["k"] = 1.65  # his gait is that of a giant
