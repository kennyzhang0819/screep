"""The Gravemaw, the horde's boss: a churchyard that got up and walks, a crypt in its flank and an open grave for a mouth, whose
teeth are headstones and tusks and in which the last ones it ate still reach for the edge. Drawn at the size it has in the game,
every part once, like the Hulk (zombie_hulk.py)."""
import math
import beasts
from core import PACK, rnd
from zombie_brush import *

N, CELL, GROUND, MIDDLE = 99, 249, 129, 58
TURN = 6
HIP = (30, 92)
NEAR, FAR, HINGE = (50, 68), (76, 82), (64, 90)
UPPER, FORE = 24.0, 24.0
FIRE = "fire"


def turned(deg):
    return TURN * round(deg / TURN)


def local(tilt):
    turn = Place((0, 0), tilt)
    return lambda p: turn((p[0] - HIP[0], p[1] - HIP[1]))


# --- the churchyard on its back ------------------------------------------------------------------

@part
def tree(c, tilt):
    """Dead, and somebody has been hanged from it. Its foot is at 0."""
    x = Place((0, 0), tilt)
    c.spine(x, [(-4, 3), (-1, -4), (-3, -16), (2, -27), (0, -36)], 6, 1.6, WOOD, 2, 3)
    for pts, w in ((((-2, -14), (-9, -20), (-12, -29), (-17, -32)), 3), (((-10, -22), (-17, -22), (-21, -26)), 2), (((0, -22), (8, -29), (15, -30), (20, -35)), 3),
                   (((10, -29), (12, -36)), 1.6), (((1, -28), (-5, -34), (-6, -40)), 2), (((14, -30), (20, -28)), 1.6)):
        c.spine(x, pts, w, .9, WOOD, 2, 4)
    c.crack(x, (-2, 0), (-1, -7), (-3, -12))
    c.shelf(x, (3, -9), 7, 4); c.shelf(x, (-5.5, -5), 6, -6, step=2)


@part
def lantern(c):
    """Hung at 0."""
    x = Place()
    c.chain([(0, 0), (0, 7)])
    c.turned(x, [(8, 1), (10, 4), (11, 5)], IRON)
    c.slab(x, [(-3.6, 11), (3.6, 11), (3.6, 18), (-3.6, 18)], FIRE, 4)
    c.slab(x, [(-1.4, 12), (1.6, 12), (1.6, 18), (-1.4, 18)], FIRE, 5, dark=0)
    for u in (-4, 0, 4):
        c.stroke(x, [(u, 11), (u, 18)], IRON, 1)
    c.slab(x, [(-5, 18), (5, 18), (3, 21), (-3, 21)], IRON, 3)


@part
def yard(c, tilt):
    x = local(tilt)
    c.tomb(x, (9, 60), 12, 18, -24, "arch", 2, "lines")
    c.tomb(x, (71, 37), 13, 19, 11, "arch", 4, "cross")
    c.tomb(x, (22, 48), 19, 34, -10, "cross", 4, "")
    c.crack(x, (21, 40), (20, 34), (18, 29)); c.crack(x, (12, 24), (15, 25))
    c.tomb(x, (55, 37), 10, 10, 4, "broken", 3, "")
    # a bit of its fence
    for u, l in ((76, 11), (80, 12), (84, 10)):
        z = Place(x((u, 41 + (u - 76) * .5)), tilt + 10)
        c.stroke(z, [(0, 0), (0, -l)], IRON, 4); c.stroke(z, [(1, 0), (1, -l)], IRON, 1); c.dots(IRON, 5, z((0, -l - 1)))
    c.stroke(x, [(76, 35), (87, 39)], RUST, 3)


EDGE = [(3, 78), (4, 64), (9, 54), (18, 46), (30, 40), (44, 37), (58, 35), (70, 35), (82, 40), (90, 46)]


@part
def soil(c, tilt):
    """The earth they stand in, bones in it, its turf hung over the edge like a mane."""
    x = local(tilt)
    low = [(84, 47), (74, 48), (66, 45), (58, 50), (49, 47), (41, 53), (32, 51), (25, 60), (17, 60), (13, 72), (8, 76)]
    c.slab(x, EDGE + ragged(low, 1.2, 4, 2), SOIL, 3)
    c.slab(x, [(8, 72), (13, 62), (22, 55), (34, 48), (48, 44), (62, 42), (76, 44), (66, 45), (58, 50), (49, 47), (41, 53), (32, 51), (25, 60), (17, 60), (13, 72)], SOIL, 2, dark=0)
    for u, v, w, h, ramp in ((14, 63, 3, 2, GRAVE), (29, 50, 3, 2.2, GRAVE), (63, 41, 3.4, 2.2, GRAVE), (78, 44, 2.6, 2, GRAVE)):
        c.slab(x, [(u - w, v), (u, v - h), (u + w, v - h * .3), (u + w * .6, v + h), (u - w * .7, v + h)], ramp, 3, dark=1)
    c.spine(x, [(34, 46), (40, 45), (45, 42)], 2.4, 2, BONE, 3, 4); c.spine(x, [(19, 57), (22, 53)], 2.2, 2, BONE, 3, 4); c.spine(x, [(52, 45), (57, 47)], 2.2, 1.6, BONE, 3, 3)
    P = smooth(EDGE, 5, False)
    for i, (u, v) in enumerate(P):
        k = .5 + .5 * math.sin(i * 1.3) * math.cos(i * .41)
        c.tuft(x, (u, v - .4), 100 + (40 if u < 14 else 0) + 26 * (rnd(i, 3, 1) - .5), 3.4 + 6 * k, 4, MOSS, 2 + (k > .55), .1)
    for i, (u, v) in enumerate(P):
        if i % 2 == 0:
            c.tuft(x, (u, v + 1), 262 + (u - 40) * .5 + 30 * (rnd(i, 7, 1) - .5), 3 + 3 * rnd(i, 2, 2), 3, MOSS, 3 + (i % 4 == 0), .15)


# --- the body --------------------------------------------------------------------------------------

@part
def trunk(c, tilt):
    x = local(tilt)
    c.flesh(x, [
        ([(4, 92), (2, 72), (8, 56), (24, 44), (48, 38), (72, 38), (84, 50), (82, 72), (80, 96), (72, 114), (50, 121), (24, 119), (9, 108)], HIDE, 26, 0),
        ([(5, 86), (16, 76), (32, 80), (38, 98), (32, 114), (18, 118), (7, 108)], HIDE, 13, 6),
        ([(34, 88), (52, 82), (74, 88), (82, 102), (70, 117), (50, 123), (36, 116)], PALE, 15, 7),
        ([(20, 54), (40, 44), (62, 42), (70, 56), (56, 72), (34, 74), (20, 68)], HIDE, 14, 8),
    ], seed=3, size=3.6)
    c.patch(x, [(38, 50), (54, 45), (68, 49), (66, 62), (50, 68), (38, 62)], BRUISE, 0, 1.2, 2)
    c.stitch(x, [(36, 48), (37, 60), (48, 69), (62, 66), (69, 56)], gap=4.4, long=2.8)
    c.meat(x, [(34, 100), (46, 94), (60, 96), (64, 106), (52, 114), (38, 112)], 15, 3)
    c.ribs(x, [(48, 84), (62, 80), (74, 86), (76, 104), (62, 110), (50, 100)], [[(50, 88), (62, 85), (75, 90)], [(50, 94), (63, 91), (77, 97)], [(52, 100), (64, 98), (76, 104)]], 3.4, 4)
    c.meat(x, [(4, 94), (14, 92), (24, 98), (24, 108), (12, 110)], 60, 9)
    c.veins(x, [(40, 116), (48, 112), (58, 116), (68, 112)], [(26, 72), (30, 78), (28, 86), (34, 92)], [(30, 78), (38, 80)])
    c.sores(x, (29, 104), (22, 86), (68, 74), (74, 78), (35, 70), (44, 118))
    for i, q in enumerate(((3, 78), (2, 85), (6, 72))):
        c.shelf(x, q, (13, 10, 9)[i], -8, step=(3, 2, 4)[i])


@part
def crypt(c, tilt):
    """Built into its flank: an arch of dressed stone, a rusted gate, and a light behind it."""
    x = Place(local(tilt)((21, 88)), tilt - 4)
    arch = [(-12, 12), (-12, -6), (-9, -13), (0, -20), (9, -13), (12, -6), (12, 12)]
    c.slab(x, [(u - 1.6, v + 1) for u, v in arch], GRAVE, 1)
    c.slab(x, arch, GRAVE, 3)
    for a, b in (((-12, 5), (-7, 5)), ((-12, -2), (-7, -2)), ((-10.4, -10), (-6, -7)), ((-5, -17), (-3, -11)), ((5, -17), (3, -11)), ((10.4, -10), (6, -7)), ((7, -2), (12, -2)), ((7, 5), (12, 5))):
        c.stroke(x, [a, b], GRAVE, 1)
    inner = [(-7, 12), (-7, -5), (-4, -10), (0, -14), (4, -10), (7, -5), (7, 12)]
    c.slab(x, inner, HOLE, 1)
    c.slab(x, [(-4, 12), (-4, 2), (0, -5), (4, 2), (4, 12)], FIRE, 2, dark=0)
    c.slab(x, [(-2, 12), (-2, 6), (0, 1), (2, 6), (2, 12)], FIRE, 4, dark=0)
    for u in (-5, -2, 1, 4):
        c.stroke(x, [(u, 12), (u, -8 + abs(u) * .8)], IRON, 3)
    c.stroke(x, [(-7, 0), (7, 0)], RUST, 3); c.stroke(x, [(-7, 8), (7, 8)], RUST, 3)
    c.slab(x, [(-14, 12), (13, 12), (14, 16), (-15, 16)], GRAVE, 4)
    for i, (u, v) in enumerate(((-12, -9), (-8, -15), (9, -14), (12, -6), (-14, 13), (10, 13))):
        c.tuft(x, (u, v), 95, 4 + i % 3 * 2, 3, MOSS, 2 + i % 2)
    c.stitch(x, [(-15, 10), (-16, -5), (-11, -17)], gap=4, long=2)


# --- the mouth ------------------------------------------------------------------------------------------
# Drawn shut about the hinge at 0, ahead is right: the brow turns up from it, the jaw down.

def fang(c, x, u, v, l, w, lean=0.0):
    c.spine(x, [(u, v), (u + lean * .3, v + l * .5), (u + lean, v + l)], w, 1, BONE, 3, 4)


def stone(c, x, u, v, w, l, lean, step=3, up=False):
    """A headstone for a tooth, its crown down (or up)."""
    c.tomb(x, (u, v), w, l, (0 if up else 180) + lean, "arch", step, "cross" if w > 7 else "lines")


@part
def brow(c, tilt):
    """Upper jaw and what it has for a face."""
    x = Place((0, 0), tilt)
    c.flesh(x, [
        ([(-20, -8), (-14, -36), (4, -46), (26, -45), (44, -37), (56, -25), (60, -13), (56, -7), (40, -9), (20, -5), (2, 0), (-12, 4)], HIDE, 18, 6),
        ([(16, -40), (30, -42), (46, -34), (50, -28), (40, -26), (24, -30)], HIDE, 6, 14),
        ([(36, -26), (50, -24), (60, -14), (57, -7), (44, -9), (34, -14)], HIDE, 8, 11),
        ([(-6, -22), (10, -26), (22, -20), (22, -9), (6, -4), (-6, -6)], HIDE, 9, 10),
    ], seed=17, size=3.4)
    c.patch(x, [(-12, -34), (2, -43), (14, -40), (10, -30), (-4, -26)], BRUISE, 0, 1.2, 5)
    c.stitch(x, [(-11, -26), (0, -26), (10, -30), (15, -40)], gap=4.4, long=2.6)
    c.meat(x, [(2, -20), (14, -23), (21, -16), (16, -9), (2, -8)], 12, 6)
    c.patch(x, [(40, -20), (50, -22), (57, -15), (52, -12), (42, -14)], BONE, 0, .8, 7)
    c.dots(HOLE, 0, *[x((u, v)) for u, v in ((53, -17), (54, -17), (54, -16), (55, -16), (53, -16))])
    # the turf goes on over its crown
    P = smooth([(-19, -24), (-14, -35), (-4, -43), (8, -46), (20, -45)], 5, False)
    for i, (u, v) in enumerate(P):
        c.tuft(x, (u, v - .4), 98 + 26 * (rnd(i, 5, 1) - .5), 4 + 6 * abs(math.sin(i * 1.1)), 4, MOSS, 2 + i % 2, .1)
    for i, (u, v) in enumerate(P[::2]):
        c.tuft(x, (u, v + 1), 262 + 30 * (rnd(i, 9, 1) - .5), 3 + 3 * rnd(i, 4, 2), 3, MOSS, 3 + (i % 3 == 0), .15)
    c.crack(x, (24, -9), (30, -13), (33, -20)); c.crack(x, (44, -20), (46, -17), (45, -14)); c.crack(x, (26, -37), (34, -37), (41, -33))
    # one great eye under the brow, two that grew later
    c.slab(x, [(28, -30), (36, -31), (43, -26), (40, -21), (31, -22)], HOLE, 1)
    X, Y = (round(v) for v in x((36, -26)))
    for j, row in enumerate((" 3WWW4", "3WWWrR", "3WWWrr", " 233r ")):
        for i, ch in enumerate(row):
            if ch != " ":
                c.px[X - 3 + i, Y - 2 + j] = {"W": ("white", 4), "r": ("red", 2), "R": ("red", 4)}.get(ch) or (BONE, int(ch))
    c.eye(x, (18, -33)); c.eye(x, (23, -26), "zombie")
    c.sores(x, (10, -34), (-8, -14), (48, -30), (28, -16))
    # gums, with the grave dirt still in them
    c.slab(x, ragged([(4, -6), (20, -9), (40, -12), (57, -10), (57, -5), (40, -5), (20, -2), (4, 1)], .8, 3, 2), MEAT, 3)
    fang(c, x, 9, -2, 6, 4.4); stone(c, x, 16.5, -5, 7, 10, 4, 2)
    fang(c, x, 23.6, -5, 11, 5, 1); stone(c, x, 32, -7, 9, 13, -3, 3)
    fang(c, x, 40.4, -7, 13, 5, 1); stone(c, x, 47.6, -8, 7.6, 11, 6, 4)
    fang(c, x, 55, -7, 21, 6.4, -3)


@part
def jaw(c, tilt):
    x = Place((0, 0), tilt)
    c.flesh(x, [
        ([(-12, -8), (2, -4), (22, 3), (44, 6), (62, 2), (68, 7), (64, 18), (48, 25), (24, 25), (2, 18), (-12, 8)], HIDE, 13, 6),
        ([(40, 8), (56, 5), (67, 8), (63, 18), (50, 23), (40, 18)], HIDE, 7, 10),
        ([(0, 4), (18, 8), (34, 12), (34, 24), (18, 24), (2, 16)], PALE, 9, 8),
    ], seed=23, size=3.2)
    c.plate(x, [(30, 9), (41, 9.6), (42, 26), (31, 26.4)], 3, ((36, 9), (36, 26)), .4, 3, ((32, 12), (39, 12), (32, 21), (39, 21)))
    c.meat(x, [(44, 14), (56, 12), (60, 17), (50, 22)], 0, 2)
    c.stitch(x, [(2, 15), (12, 12), (22, 14), (29, 12)], gap=4, long=2.4)
    c.sores(x, (24, 19), (10, 18), (62, 11))
    for i in range(7):
        c.tuft(x, (4 + i * 8.2, 21 + 3 * math.sin(i * .6 + .4)), 95 + (i % 3) * 5, 5 + i * 5 % 6, 4, MOSS, 2 + i % 2, .1)
    c.slab(x, ragged([(4, -3), (22, 3), (44, 5), (62, 1), (63, 5), (44, 10), (22, 8), (4, 2)], .8, 3, 4), MEAT, 3)
    fang(c, x, 13, 3, -6, 4.4, 1); stone(c, x, 20, 6, 7, 9, 2, 3, True)
    fang(c, x, 28, 7, -11, 5, 2); stone(c, x, 37, 8, 9.4, 11, 6, 4, True)
    fang(c, x, 46.4, 7, -11, 4.6, 2); stone(c, x, 53, 6, 7, 9, -5, 3, True)
    fang(c, x, 61, 4, -20, 6.4, 3)


@part
def gullet(c, up, down):
    """What is between them: rings of gum down to the fire."""
    a, b = Place((0, 0), up), Place((0, 0), down)
    m = Place((0, 0), (up + down) / 2)
    c.slab(a, [a((0, 0))] and [(-6, 2), (2, -4), (30, -8), (52, -9), (50, -2), (10, 4)], MEAT, 1)
    out = [a((50, -8)), a((20, -6)), a((-6, -6)), b((-6, 6)), b((20, 8)), b((56, 8)), m((40, 0))]
    I = Place()
    c.slab(I, out, HOLE, 2)
    for k, ramp, s in ((.92, MEAT, 1), (.78, MEAT, 2), (.68, FIRE, 1), (.58, FIRE, 2), (.46, FIRE, 3), (.32, FIRE, 4), (.18, FIRE, 5)):
        c.slab(I, ragged([(u * k + 2, v * k) for u, v in out], 1.0, 4, round(k * 50)), ramp, s, dark=0)


@part
def grasp(c, i):
    """An arm out of the throat, from its elbow at 0."""
    x = Place((0, 0), (0, -26)[i])
    c.spine(x, [(-7, 2), (5, 0), (15, -2)], 3.6, 2.6, (HIDE, BONE)[i], 2, 3)
    for a in (-44, -16, 12, 40):
        r = math.radians(a)
        c.spine(x, [(15, -2), (15 + 5 * math.cos(r), -2 + 5 * math.sin(r)), (18 + 5 * math.cos(r), -1 + 6 * math.sin(r))], 1.8, 1, (HIDE, BONE)[i], 3, 5)


@part
def scruff(c, tilt):
    """What the mouth is thrust out on: folds of hide and strained muscle, hidden while it is drawn in."""
    x = Place((0, 0), tilt)
    c.flesh(x, [([(-26, -28), (0, -38), (22, -30), (28, -6), (24, 16), (4, 26), (-22, 22), (-32, -2)], HIDE, 16, 0)], seed=71, size=3.4, base=2.3)
    c.meat(x, [(-12, -22), (8, -26), (14, -8), (6, 10), (-10, 12), (-18, -4)], 10, 4)
    for u in (-20, -8, 6):
        c.crack(x, (u, -28), (u - 4, -8), (u, 14))


# --- the limbs --------------------------------------------------------------------------------------------

@part
def upper(c, deg):
    n = UPPER
    x = Place((0, 0), deg)
    c.flesh(x, [
        ([(-10, 0), (9, -2), (12, 12), (9, n + 3), (-9, n + 4), (-12, 12)], HIDE, 11, 0),
        ([(-13, -2), (-12, -12), (0, -18), (12, -14), (17, -2), (12, 12), (8, 22), (-2, 20), (-10, 13)], HIDE, 13, 5),
    ], seed=33, size=3.4)
    c.meat(x, [(-8, 6), (3, 3), (9, 10), (6, 22), (-3, 25), (-9, 16)], 95, 4)
    c.patch(x, [(4, -16), (12, -12), (16, -1), (11, 6), (5, 2)], BRUISE, 0, 1.2, 6)
    c.stitch(x, [(4, -16), (7, -6), (4, 2), (12, 7)], gap=4.4, long=2.6)
    z = Place((-3, -5), deg * .3 - 24)
    c.slab(z, [(-14, -5), (9, -9), (12, -7), (12, 4), (6, 8), (-12, 8), (-15, 3)], GRAVE, 1)
    c.slab(z, [(-14, -7), (4, -10), (10, -8), (11, 2), (5, 5), (2, 3), (-12, 5)], GRAVE, 4)
    c.stroke(z, [(-9, -2), (3, -4)], GRAVE, 1); c.stroke(z, [(-5, -6), (-4, 2)], GRAVE, 1); c.crack(z, (10, -5), (6, -3), (8, 0), (5, 4))
    for u in (-11, -6, 0): c.tuft(z, (u, 5), 95, 5 + u % 3, 3.4, MOSS, 2 + (u == -6), .1)
    c.shelf(x, (-12, 6), 9, -14); c.shelf(x, (-10, 12), 7, -10, step=2)
    c.sores(x, (11, 0), (10, 8), (-4, -8))


@part
def forearm(c, deg):
    """Drawn from the wrist up, a coffin lid strapped to it."""
    n = FORE
    x = Place(Place((0, 0), deg)((0, -n)), deg)
    c.flesh(x, [
        ([(-10, -3), (4, -7), (13, 1), (15, 12), (11, n), (-9, n + 1), (-13, 14)], HIDE, 12, 0),
        ([(3, -5), (12, 1), (14, 12), (10, 22), (4, 18), (1, 6)], PALE, 7, 5),
    ], seed=35, size=3.4)
    c.veins(x, [(6, 0), (8, 8), (6, 15)], [(8, 8), (12, 11)])
    c.slab(x, [(-13.5, 4), (-9, -5), (-1, -5), (4, 4), (2, n - 3), (-10, n - 3)], WOOD, 3)
    for u0, u1, s in ((-8.6, -8, 1), (-3.4, -3.6, 1), (-6, -6, 2), (-1, -1, 2)):
        c.stroke(x, [(u0, -2), (u1, n - 4)], WOOD, s)
    c.stroke(x, [(-5, 1), (-5, 13)], BELL, 4); c.stroke(x, [(-8, 5), (-2, 5)], BELL, 4)
    c.plate(x, [(-13, n - 11), (13.4, n - 12), (13, n - 6), (-12, n - 5)], 3, ((0, n - 12), (0, n - 5)), .4, 5, ((-9, n - 9), (0, n - 9), (9, n - 10)))
    c.stitch(x, [(10, 0), (8, 6), (11, 14)], gap=3.6)


@part
def hand(c, deg):
    """The wrist at 0, the ground at 17: a spade of a hand, a grave digger's."""
    x = Place((0, 0), deg)
    c.flesh(x, [([(-12, -3), (0, -6), (11, -3), (15, 5), (14, 14), (-13, 15), (-15, 6)], HIDE, 9, 0)], seed=41, base=2.3)
    for i, (a, b) in enumerate(((-14.4, -7.4), (-7.4, -.4), (-.4, 6.6), (6.6, 13.6))):
        c.flesh(x, [([(a, 5), (b, 4), (b + .6, 10), (b, 16), (a + .8, 16.6), (a - .6, 11)], HIDE, 4, 0)], base=(2.0, 2.4, 2.7, 3.0)[i], seed=50 + i)
        c.patch(x, [(a + 1.4, 5), (b - 1.2, 4.6), (b - 1.2, 8), (a + 1.6, 8.4)], (MEAT, BONE, MEAT, BONE)[i], 0, .3, i, False)
        c.slab(x, [(a + 1.2, 12.4), (b - .8, 12), (b + 1.8, 17), (a + 2.4, 17.4)], BONE, (2, 3, 3, 4)[i])
    c.flesh(x, [([(8, -4), (15, -1), (20, 7), (18, 14), (13, 12), (10, 4)], HIDE, 4, 0)], base=3.0, seed=61)
    c.slab(x, [(14.6, 9), (19.6, 8), (21, 16.4), (16.4, 16.4)], BONE, 4)
    for u in (-8, -1, 6):
        c.tuft(x, (u, -5), 92 - u, 5, 4, MOSS, 2 + (u > 0), .1)


@part
def hind(c, deg, i):
    """Short, and wide as a gatepost: hung from the hip, the sole at 24."""
    x = Place((0, 0), deg)
    c.flesh(x, [([(-13, -8), (0, -12), (12, -8), (13, 4), (10, 17), (-9, 18), (-13, 6)], (HIDE, BRUISE)[i], 11, 0), ([(-11, 14), (4, 12), (12, 17), (15, 24), (-12, 24)], HIDE, 6, 4)], seed=81 + i)
    c.stitch(x, [(-11, 7), (0, 10), (12, 6)], gap=4)
    c.meat(x, [(0, -6), (8, -4), (8, 4), (1, 5)], 80, i)
    for k, a in enumerate((1, 6, 11)):
        c.slab(x, [(a, 21), (a + 3, 20.4), (a + 4.4, 24.4), (a, 24.4)], BONE, 3 + (k == 2))


# --- the poses ---------------------------------------------------------------------------------------------

STAND = dict(by=(0, 0), tilt=0, near=(55, 111, 0), far=(98, 111, 0), hind=((18, 104, 0), (40, 103, 0)), jaws=(-18, 18), neck=(0, 0), bend=(-1, -1), sway=0.0, t=0.0, reach=(0, 0), shrug=(0, 0))


def angle(a, b):
    return turned(math.degrees(math.atan2(a[0] - b[0], b[1] - a[1])))


def arm(c, sh, w, bend):
    el = beasts.ik(sh, w[:2], UPPER, FORE, bend)
    c.stamp(forearm(angle(el, w)), w[:2])
    c.stamp(hand(turned(w[2])), w[:2])
    c.stamp(upper(angle(sh, el)), sh)


def draw(**pose):
    """`jaws`: how far brow and jaw are turned; `neck`: how far the mouth is thrust out; `reach`: of the arms in the throat."""
    p = dict(STAND, **pose)
    c, tilt = Zed(), p["tilt"]
    hip = (HIP[0] + p["by"][0], HIP[1] + p["by"][1])
    x = local(tilt)
    at = lambda q: (hip[0] + x(q)[0], hip[1] + x(q)[1])
    sw = lambda lag: p["sway"] + 1.0 * wave(p["t"], lag)
    far = Zed()
    arm(far, at(FAR), p["far"], p["bend"][1])
    c.stamp(far.dimmer())
    h = p["hind"]
    c.stamp(hind(turned(h[1][2]), 1).dimmer(), h[1][:2])
    foot = at((38, 48))
    c.stamp(tree(tilt), foot)
    c.stamp(yard(tilt), hip)
    c.stamp(trunk(tilt), hip)
    c.stamp(hind(turned(h[0][2]), 0), h[0][:2])
    c.stamp(crypt(tilt), hip)
    # the mouth
    m = (at(HINGE)[0] + p["neck"][0], at(HINGE)[1] + p["neck"][1])
    up, down = turned(tilt + p["jaws"][0]), turned(tilt + p["jaws"][1])
    if p["neck"][0] > 3:
        c.stamp(scruff(turned(tilt)), ((at(HINGE)[0] + m[0]) / 2, (at(HINGE)[1] + m[1]) / 2 - 6))
    c.stamp(gullet(up, down), m)
    for i, (u, v) in enumerate(((30, -3), (24, 7))):
        c.stamp(grasp(i), (m[0] + u + p["reach"][i], m[1] + v))
    c.stamp(jaw(down), m)
    c.stamp(soil(tilt), hip)
    c.stamp(brow(up), m)
    hang(c, lantern(), (foot[0] + Place((0, 0), tilt)((18, -32))[0], foot[1] + Place((0, 0), tilt)((18, -32))[1]), sw(0) * 1.5, 20)
    near = (at(NEAR)[0] + p["shrug"][0], at(NEAR)[1] + p["shrug"][1])
    a = Zed()
    arm(a, near, p["near"], p["bend"][0])
    c.stamp(a)
    return figure(c, MIDDLE, GROUND, N)


def stride(k, reach, up, down=.66):
    k %= 1.0
    if k < down:
        return reach * (1 - 2 * k / down), 0, 0
    q = (k - down) / (1 - down)
    return -reach * math.cos(math.pi * q), up * math.sin(math.pi * q), 20 * math.sin(math.pi * q)


def idle(i, n=8):
    k = i / n
    up = round(-.6 - wave(k))
    return draw(by=(0, up), neck=(0, round(-.5 - wave(k, .15)) - up), jaws=(-18 - (6 if i in (2, 3, 4) else 0), 18), reach=(2.5 * wave(k * 2, .1), 2 * wave(k * 2, .5)), t=k)


def walk(i, n=12):
    """A hill on the move: hand and foot across from it, and all of it comes down on the hand."""
    k = i / n
    u, h, a = stride(k, 10, 9)
    v, g, b = stride(k + .5, 10, 9)
    e, m, _ = stride(k + .38, 7, 5)
    f, o, _ = stride(k + .88, 7, 5)
    drop = (3, 4, 2, 1, 0, 1)[(i + 4) % 6]
    return draw(by=(1.6 * wave(k, .2), drop - 2), near=(57 + u, 111 - h, a), far=(98 + v, 111 - g, b), hind=((18 + e, 104 - m, 0), (40 + f, 103 - o, 0)),
                neck=(0, (0, 1, 2, 1, 0, 0)[(i + 4) % 6]), jaws=((-18, 18), (-18, 12), (-18, 12), (-18, 18), (-18, 18), (-18, 18))[(i + 4) % 6], reach=(2 * wave(k), 2 * wave(k, .4)), t=k * 2, sway=-2 * wave(k * 2, .1))


def frames():
    """It rears, all throat, and comes down jaws first."""
    S = dict(hind=((16, 104, 0), (42, 103, 0)))
    call = ((-24, 18, 0), (-30, 24, 3), (-36, 30, 7), (-42, 30, 12), (-42, 30, 16), (-36, 30, 12), (-30, 24, 5), (-24, 18, 0))
    return {
        "idle": [idle(i) for i in range(8)],
        "walk": [walk(i) for i in range(12)],
        "wind": [
            draw(by=(-3, 3), near=(56, 111, 0), far=(96, 111, 0), jaws=(-6, 12), neck=(-3, 3), t=.1, sway=2, **S),
            draw(by=(-5, 0), tilt=-12, near=(62, 92, -18), far=(106, 80, -24), jaws=(-18, 24), neck=(-3, -2), t=.2, sway=-4, reach=(3, 2), bend=(1, 1), **S),
            draw(by=(-4, -2), tilt=-18, near=(63, 82, -30), far=(112, 64, -36), jaws=(-24, 36), neck=(-2, -4), t=.3, sway=-2, reach=(9, 7), bend=(1, 1), **S),
        ],
        "hit": [
            draw(by=(8, -2), tilt=-6, near=(88, 88, -18), far=(124, 90, -18), jaws=(-30, 36), neck=(12, -4), t=.4, sway=-6, reach=(10, 8), bend=(1, 1), **S),
            draw(by=(14, 4), tilt=6, near=(82, 111, 0), far=(124, 111, 0), jaws=(-6, 6), neck=(22, 0), t=.5, sway=6, **S),
            draw(by=(13, 3), tilt=6, near=(82, 111, 0), far=(124, 111, 0), jaws=(-6, 12), neck=(20, 0), t=.6, sway=-3, **S),
        ],
        "rest": [
            draw(by=(9, 3), near=(76, 111, 0), far=(116, 111, 0), jaws=(-12, 12), neck=(12, 1), t=.7, sway=-3, **S),
            draw(by=(5, 2), near=(68, 107, 12), far=(110, 111, 0), jaws=(-12, 18), neck=(5, 1), t=.8, sway=2, **S),
            draw(by=(2, 1), near=(60, 111, 0), far=(102, 107, 12), jaws=(-18, 18), neck=(2, 0), t=.9, sway=1),
        ],
        # it opens as wide as it can, and those inside climb over the teeth
        "call": [draw(by=(0, (0, -1, -2, -2, -2, -1, 0, 0)[i]), jaws=(a, b), reach=(r, r * .8), neck=(0, (0, -3, -6, -7, -7, -5, -3, 0)[i]), t=i / 8) for i, (a, b, r) in enumerate(call)],
    }


def build():
    # added under a name sizes.py does not know, so that nothing resizes it; the tip is where its jaws shut
    PACK.add("mausoleum", N, CELL, frames(), (142 - MIDDLE + N // 2, N - 4))
    him = PACK.kinds["gravemaw"] = PACK.kinds.pop("mausoleum")
    him["info"]["k"] = 1.5
