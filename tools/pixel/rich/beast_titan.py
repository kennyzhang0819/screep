"""The Titan: an earth giant on his knuckles who carries the hill he slept under. See docs/rich-style.md.

He is drawn at the size he has in the game. Each part is drawn once and stamped where a pose wants it: the hill, trunk,
shoulder and head in at most three tilts, the limbs' parts at whole steps of TURN degrees. What hangs or stands on him
(roots, beard, turf, banner) swings by moving its rows or columns, so nothing ever changes its size or colours."""
import functools, math
import beasts, core
from beast_titan_brush import Place, Sheet, smooth
from core import Fig, PACK, rnd

core.RAMPS.update({
    "titan_soil": ["#1c1114", "#3a2424", "#5e3b30", "#85573e", "#ab7a52", "#d3a878"],
    "titan_turf": ["#331509", "#6b2f10", "#a8541a", "#d98a2c", "#f3bd55", "#ffe59a"],
    "titan_fur": ["#170d14", "#33202a", "#54363a", "#7a5249", "#a57a62", "#d3ab88"],
    "titan_hide": ["#1f141a", "#462e2e", "#755147", "#a27a62", "#cda684", "#f1d9b4"],
})
FUR, ROCK, SOIL, TURF, HIDE, FIRE = "titan_fur", "beast_shell", "titan_soil", "titan_turf", "titan_hide", "beast_amber"
N, CELL, GROUND, MIDDLE = 74, 164, 91, 48  # the canvas, a frame, and where the ground and his middle are in what follows
TURN = 6
HIP, NEAR, FAR, NECK = (24, 64), (43, 36), (60, 38), (65, 38)  # joints of the trunk, as he stands
NEAR_HIP, FAR_HIP = (23, 66), (38, 65)
UPPER, FORE, THIGH, SHIN = 22.9, 24.8, 13, 12


def part(draw):
    """A part drawn once for every way it is asked for."""
    @functools.lru_cache(None)
    def made(*a):
        s = Sheet()
        draw(s, *a)
        return s
    return made


def turned(deg):
    return TURN * round(deg / TURN)


# --- the back: a piece of the land -------------------------------------------------------------

def local(tilt):
    """The trunk's place about the hip, for what is drawn as he stands: the hip is at 0."""
    turn = Place((0, 0), tilt)
    return lambda p: turn((p[0] - HIP[0], p[1] - HIP[1]))


EDGE = smooth([(3, 47), (6, 38), (13, 28), (25, 17), (38, 10), (52, 9), (60, 15)], 6, False)  # where the turf ends


def clump(i):
    return .5 + .5 * math.sin(i * 1.05) * math.cos(i * .37 + 1)


@part
def hill(c, tilt):
    x = local(tilt)
    # the banner's pole, two standing stones and a sword
    c.stroke(x, [(17, 28), (13, -2)], "wood", 2); c.stroke(x, [(18, 28), (14, -2)], "wood", 4)
    c.stroke(x, [(9, 1), (18, -1)], "wood", 3); c.dots("gold", 4, x((13, -4)), x((13, -5)), x((14, -4)))
    c.slab(x, [(12, 40), (6, 22), (9, 18), (13, 19), (19, 34)], ROCK, 3, ((10, 18), (15, 40)))
    c.slab(x, [(25, 26), (21, 4), (24, -1), (30, 0), (34, 22)], ROCK, 4, ((27, -1), (30, 24)))
    c.stroke(x, [(25, 6), (27, 9), (25, 12), (28, 15)], ROCK, 1)
    c.stroke(x, [(41, 16), (43, 0)], ROCK, 3); c.stroke(x, [(42, 16), (44, 0)], ROCK, 5)
    c.stroke(x, [(40, -1), (47, 0)], "gold", 3); c.stroke(x, [(43, -2), (44, -5)], "wood", 3); c.dots("gold", 4, x((44, -6)))
    # the rock below: four great blocks, dark, so that the shoulder before them stands out
    c.flat(x, smooth([(5, 58), (5, 46), (12, 34), (24, 23), (38, 15), (52, 14), (60, 22), (58, 34), (40, 40), (24, 54), (14, 62)]), ROCK, 1)
    for pts, step, fold in (
        ([(4, 57), (6, 47), (13, 43), (19, 47), (20, 58), (14, 65), (7, 63)], 2, ((12, 43), (11, 65))),
        ([(13, 41), (22, 32), (30, 36), (31, 48), (27, 55), (21, 57), (20, 46)], 3, ((23, 32), (25, 56))),
        ([(26, 31), (36, 24), (42, 32), (38, 43), (32, 47), (31, 35)], 3, ((35, 24), (35, 46))),
        ([(38, 23), (50, 19), (60, 24), (58, 32), (44, 34)], 4, ((49, 19), (48, 36))),
    ):
        c.slab(x, pts, ROCK, step, fold)
    c.crack(x, (8, 52), (11, 55), (10, 60)); c.crack(x, (25, 41), (28, 44), (26, 48))
    c.seam(x, [(16, 53), (21, 50), (25, 51), (31, 45)], FIRE, 5, 2)
    # the soil, with stones and bones in it
    c.slab(x, [(3, 50), (5, 40), (12, 30), (24, 19), (38, 12), (52, 11), (61, 18), (61, 27), (57, 22), (53, 25), (48, 22), (44, 26), (39, 23),
               (35, 29), (31, 26), (27, 32), (24, 31), (21, 37), (17, 35), (14, 43), (10, 41), (8, 49)], SOIL, 3)
    for px, py, w, h, ramp in ((9, 39, 3, 2.4, ROCK), (23, 27, 3.4, 2.6, "bone"), (42, 19, 3.6, 2.8, ROCK), (50, 19, 2.6, 2, "bone"), (57, 20, 3, 2.4, ROCK)):
        c.slab(x, [(px - w, py + .5), (px - w * .3, py - h), (px + w, py - h * .3), (px + w * .7, py + h), (px - w * .6, py + h)], ramp, 3, dark=1)
    c.slab(x, [(3, 46), (6, 38), (13, 28), (25, 18), (38, 11), (52, 10), (61, 17), (59, 20), (52, 14), (39, 15), (27, 22), (16, 31), (9, 39), (5, 47)], SOIL, 1, dark=0)
    c.rows_of_letters(x, (12, 31), ["2344 ", "34445", "344##", "23445", " 2323"], "bone")
    # turf hanging over the edge
    for i, (px, py) in enumerate(EDGE[::2]):
        c.tuft(x, (px, py), 96 + 24 * rnd(i, 1, 1) + (30 if px < 15 else 0), 4 + 7 * clump(i * 2), 4.4, TURF, 2 + (clump(i * 2) > .5), .1)


@part
def blade(c, i, tilt):
    """One tuft of the standing turf."""
    k, (px, py) = clump(i), EDGE[i]
    c.tuft(local(tilt), (px, py + 2), 212 + px * .75 + 40 * (rnd(i, 5, 1) - .5), 3.4 + 6 * k * k + 1.5 * rnd(i, 6, 2), 3 + k, TURF, 2 + (k > .35) + (k > .8 and i % 2), .2)


def turf(c, at, tilt, wind):
    """The standing turf: the upper half of each tuft leans a pixel with the wind, one after the other."""
    x = local(tilt)
    for i, p in enumerate(EDGE):
        b, foot = blade(i, tilt), x((p[0], p[1] + 2))[1]
        lean = round(wind(i)) if clump(i) > .35 else 0
        c.stamp(b.rows(lambda y: lean if y < foot - 4 else 0), at, 2)


@part
def cloth(c):
    """The banner, hung at (0, 0) and flying back."""
    x = Place((-13, 0))
    c.slab(x, [(13, 0), (3, 2), (0, 6), (2, 11), (-2, 17), (3, 16), (5, 20), (8, 15), (11, 18), (14, 13)], "beast_mane", 3, ((8, 0), (5, 21)))
    c.stroke(x, [(10, 5), (6, 9), (10, 13)], "gold", 4)


ROOTS = (((13, 38), ((0, 0), (1, 8), (-1, 16), (2, 25)), 2), ((25, 31), ((0, 0), (2, 8), (-1, 17), (1, 27)), 2.4), ((37, 25), ((0, 0), (-1, 8), (1, 15), (0, 21)), 2))


@part
def root(c, i):
    c.spine(Place(), ROOTS[i][1], ROOTS[i][2], .8, SOIL, 3, 4)


@part
def trunk(c, tilt):
    """Belly and chest: fur, and the furnace behind a cracked breastbone."""
    x = local(tilt)
    c.pelt(x, smooth([(10, 54), (30, 40), (56, 30), (64, 40), (59, 54), (44, 63), (24, 68), (11, 66)]), FUR, lambda u, v: 100, lambda u, v: .2 + u / 70 - (v - 40) / 90, seed=31)
    c.slab(x, [(44, 42), (54, 36), (66, 40), (67, 52), (60, 63), (48, 62)], ROCK, 2, ((57, 36), (56, 63)))
    c.slab(x, [(50, 47), (57, 44), (63, 48), (62, 55), (57, 59), (50, 55)], FIRE, 3)
    c.slab(x, [(53, 50), (57, 47), (60, 50), (59, 54), (54, 55)], FIRE, 5, dark=0)
    for pts in (((50, 48), (47, 45), (47, 42)), ((50, 54), (47, 57), (49, 60)), ((57, 58), (58, 62)), ((62, 52), (66, 53)), ((60, 46), (61, 41))):
        c.seam(x, pts, FIRE, 4, 2)
    c.stroke(x, [(52, 49), (55, 51), (54, 56)], ROCK, 1); c.stroke(x, [(58, 45), (58, 49), (62, 52)], ROCK, 1)


@part
def shoulder(c, tilt):
    """A cracked outcrop in five faces, turf in its cracks. The joint is at 0."""
    x = Place((-1, -4), 0, Place((0, 0), tilt))
    c.slab(x, [(-13, 2), (-6, -2), (-3, 8), (-6, 13), (-12, 9)], ROCK, 2)
    c.slab(x, [(-6, -1), (4, -2), (8, 7), (4, 14), (-5, 12)], ROCK, 3, ((0, -2), (-2, 14)))
    c.slab(x, [(4, -4), (11, -1), (12, 5), (7, 10), (4, 4)], ROCK, 4, ((8, -4), (7, 10)))
    c.slab(x, [(-13, 2), (-10, -6), (-2, -10), (1, -3), (-5, 2)], ROCK, 3, ((-8, -8), (-6, 2)))
    c.slab(x, [(-2, -10), (6, -9), (11, -2), (3, -1), (-2, -3)], ROCK, 5, ((2, -10), (3, 0)))
    c.crack(x, (2, -8), (5, -6), (8, -5)); c.crack(x, (-10, 5), (-8, 7), (-9, 10)); c.crack(x, (0, 8), (2, 10), (1, 12)); c.crack(x, (9, 1), (8, 4))
    for p, d, step in (((-9, -5), 235, 2), ((-6, -7), 255, 3), ((-7, -4), 100, 3)):
        c.tuft(x, p, d, 5.5, 3.2, TURF, step)
    c.seam(x, [(-5, 2), (-4, 6), (-5, 10)], FIRE, 4, 1); c.seam(x, [(3, 0), (5, 5), (7, 10)], FIRE, 5, 2)


# --- the head: a boar-ape under a lintel of stone. The neck is at 0 ----------------------------

@part
def neck(c, tilt):
    c.pelt(Place((0, 0), tilt), [(-9, -10), (4, -10), (6, 4), (0, 8), (-9, 4)], FUR, lambda u, v: 100, lambda u, v: .8 - v / 26, l=9, seed=3)


@part
def skull(c, tilt):
    x = Place((0, 0), tilt)
    c.slab(x, [(-4, -6), (6, -8), (13, -4), (17, 1), (18, 6), (14, 8), (4, 7), (-3, 4)], HIDE, 3, ((2, 2), (18, 2)))
    c.slab(x, [(11, -3), (16, -1), (19, 3), (18, 6), (14, 5), (12, 1)], HIDE, 4, dark=2)
    c.dots(HIDE, 0, x((17, 3)), x((16, 3))); c.dots(HIDE, 1, x((12, 6)), x((13, 7)))
    c.slab(x, [(1, 0), (7, 1), (9, 5), (3, 6)], HIDE, 3, dark=2)
    c.slab(x, [(-8, -5), (-6, -13), (2, -17), (6, -11), (3, -4), (-3, -2)], ROCK, 3, ((-3, -15), (-2, -2)))
    c.slab(x, [(2, -16), (9, -14), (15, -7), (14, -3), (8, -4), (3, -5)], ROCK, 5, ((3, -10), (15, -6)))
    for p, d, l, step in (((-2, -14), 230, 6, 3), ((1, -15), 260, 6, 4), ((4, -15), 290, 5, 3)):
        c.tuft(x, p, d, l, 3, TURF, step)
    c.crack(x, (6, -13), (7, -10), (10, -9), (11, -6)); c.crack(x, (-5, -10), (-2, -8), (-3, -6))
    c.rows_of_letters(x, (5, -3), ["00000000", "000bcdb0", " 000cee0", "   000a "], HIDE, FIRE, dark=0)


@part
def jaw(c, tilt):
    """Hinged at 0."""
    x = Place((0, 0), tilt)
    c.slab(x, [(-3, -3), (6, 0), (14, 0), (15, 4), (11, 8), (3, 8), (-2, 4)], HIDE, 2, ((0, 3), (16, 4)))


@part
def tusks(c, tilt):
    x = Place((0, 0), tilt)
    c.spine(x, [(9, 3), (15, 0), (15, -9)], 4, 1, "bone", 3); c.spine(x, [(4, 4), (10, 4), (12, -4)], 3.4, 1, "bone", 3)


@part
def maw(c, tilt):
    x = Place((0, 0), tilt)
    c.slab(x, [(3, 5), (15, 5), (16, 11), (6, 13)], "beast_maw", 1); c.slab(x, [(5, 12), (13, 11), (12, 14), (6, 15)], "beast_maw", 3, dark=0)


BEARD = ((1, 9), (4, 11), (7, 8), (10, 7))


@part
def strand(c, i):
    l = BEARD[i][1]
    c.spine(Place(), [(0, 0), (-1, l * .5), (1, l)], 2.4, .8, SOIL, 3)


GAPE = 24


def head(c, at, tilt, roar, sway):
    bite = turned(tilt + (GAPE if roar else 0))
    hinge = Place(at, tilt)((3, 8))
    c.stamp(neck(tilt), at)
    c.stamp(jaw(bite), hinge)
    if roar:
        c.stamp(maw(tilt), at)
    for i, (u, l) in enumerate(BEARD):
        c.stamp(strand(i).rows(lambda y: sway * (max(0, y) / 11) ** 1.4), Place(hinge, bite)((u, 6)))
    c.stamp(skull(tilt), at)
    c.stamp(tusks(bite), hinge)


# --- the limbs. Each part hangs down from its joint at 0 ---------------------------------------

@part
def upper(c, deg):
    x, n = Place((0, 0), deg), UPPER
    c.flat(x, smooth([(-8, -6), (6, -7), (9, 3), (7, n + 2), (-6, n + 3), (-9, 5)]), FUR, 1)
    c.pelt(x, [(-8, -4), (8, -5), (8, n), (-7, n)], FUR, lambda u, v: 92 - u * 2, lambda u, v: .45 + u / 14 - v / 60, (1, 4), seed=5)


@part
def forearm(c, deg, near):
    """Drawn from the wrist up, so that the fist stays where it is set down. Slabs lie on it like tiles."""
    n = FORE
    x = Place(Place((0, 0), deg)((0, -n)), deg)
    c.flat(x, smooth([(-6, -4), (4, -5), (9, 2), (9, 9), (6.5, n), (-7, n), (-9.5, n * .5), (-9, 2)]), FUR, 1)
    c.pelt(x, [(-8, -3), (8, -3), (8, n - 9), (-8, n - 9)], FUR, lambda u, v: 95 - u * 2, lambda u, v: .5 + u / 16, seed=11)
    for pts, step, fold in (
        ([(-8, n - 6), (-1, n - 8), (1, n - 2), (-1.5, n + 2), (-8, n + 1), (-9.5, n - 3)], 2, None),
        ([(-1, n - 9), (6, n - 8), (8.5, n - 4), (7, n + 1), (1, n + 2)], 3, ((2, n - 9), (4, n + 2))),
        ([(-10, 4), (-3, 1), (0, 7), (-2, n - 5), (-9.5, n - 5)], 3, ((-5, 1), (-7, n))),
        ([(-3, 0), (6, -2), (10, 3), (10, 8), (5, n - 6), (-1, n - 7)], 4, ((4, -2), (6, n - 5))),
    ):
        c.slab(x, pts, ROCK, step, fold)
    c.crack(x, (3, 1), (5, 4), (4, 7), (7, 8)); c.crack(x, (-8, 7), (-5, 9), (-6, 12)); c.crack(x, (3, n - 6), (5, n - 3))
    c.seam(x, [(-1.5, 3), (-.8, 6), (-2, 9), (0, n - 5)], FIRE, 4, 1)
    if near:
        for p, d in (((-7, 2), 250), ((-4, 0), 275), ((-1, -1), 300)):
            c.tuft(x, p, d, 5, 3, TURF, 3)


@part
def fist(c, deg):
    """The wrist at 0, knuckles down at 13, the thumb ahead: a cuff of fur, a cap of stone over every finger."""
    x = Place((0, 0), deg)
    c.slab(x, [(-8, -2), (6, -3), (9, 3), (9, 9), (5, 13), (-8, 13), (-10, 6)], HIDE, 2)
    fingers = tuple(enumerate(((-9.6, -5.2), (-5.2, -.6), (-.6, 4), (4, 8.4))))
    for i, (a, b) in fingers:
        c.slab(x, [(a, 4), (b, 3), (b + .3, 9), (b - .8, 13), (a + .6, 13), (a - .2, 9)], HIDE, (2, 3, 3, 4)[i], dark=2)
    for i, (a, b) in fingers:
        c.slab(x, [(a + .2, 1.6), (b, .6), (b + .2, 5.4), (a + .2, 6.4)], ROCK, (2, 3, 4, 4)[i])
    c.slab(x, [(5, -4), (10, -1), (12.5, 4), (11.5, 8), (8.4, 7), (7, 3)], HIDE, 3, ((8, -3), (10, 8)))
    for i, u in enumerate((-7, -3, 1, 4.6)):
        c.tuft(x, (u, -5), 96 - u, 6.5, 4.6, FUR, (2, 2, 3, 3)[i], .1)


@part
def thigh(c, deg):
    """A haunch: heavy behind, narrowing to the knee."""
    x = Place((0, 0), deg)
    c.pelt(x, smooth([(-9, -5), (0, -10), (9, -7), (10, 2), (6, THIGH - 3), (-3, THIGH - 3), (-8, 6)]), FUR, lambda u, v: 90 + u * 2, lambda u, v: .5 + u / 18 - v / 60, (1, 4), l=8, w=5, gap=4.6, seed=29)


@part
def shin(c, deg):
    """Drawn from the ankle up: a splinter of stone down its front, a calf that narrows to a shaggy ankle."""
    x = Place(Place((0, 0), deg)((0, -SHIN)), deg)
    c.pelt(x, smooth([(-5, -2), (4, -3), (6, 3), (5, SHIN - 6), (-4, SHIN - 6), (-7, 4)]), FUR, lambda u, v: 90 + u * 2, lambda u, v: .45 + u / 14, l=7, w=4.6, gap=4.2, seed=23)
    c.slab(x, [(1, -4), (6, -7), (9, -2), (8, 4), (5, 10), (2, 5)], ROCK, 3, ((6, -7), (4, 10)))
    c.crack(x, (3, 0), (5, 2), (8, 1))


@part
def foot(c, deg):
    """The ankle at 0, the sole at 7."""
    x = Place((0, 0), deg)
    c.slab(x, [(-7, 1), (2, -2), (8, 2), (11, 7), (-9, 7), (-9.5, 4)], HIDE, 2)
    for i, a in enumerate((-2, 2.6, 7)):
        c.slab(x, [(a - 1, 3), (a + 3, 2.4), (a + 4.6, 7), (a, 7)], HIDE, 3 + (i == 2), dark=2)
        c.dots("bone", 4, x((a + 3.4, 6))); c.dots("bone", 3, x((a + 2.4, 6)))


def angle(a, b):
    """Degrees that turn a part that hangs down from a so that it ends at b."""
    return turned(math.degrees(math.atan2(a[0] - b[0], b[1] - a[1])))


def arm(c, sh, wrist, hand, bend, near):
    el = beasts.ik(sh, wrist, UPPER, FORE, bend)
    out = Sheet()
    out.stamp(upper(angle(sh, el)), sh)
    out.stamp(forearm(angle(el, wrist), near), wrist)
    out.stamp(fist(turned(hand)), wrist)
    c.stamp(out if near else out.dimmer())


def leg(c, hip, ankle, toe, near):
    kn = beasts.ik(hip, ankle, THIGH, SHIN, 1)
    out = Sheet()
    out.stamp(foot(turned(toe)), ankle)
    out.stamp(shin(angle(kn, ankle)), ankle)
    out.stamp(thigh(angle(hip, kn)), hip)
    c.stamp(out if near else out.dimmer())


# --- the poses ---------------------------------------------------------------------------------

STAND = dict(by=(0, 0), tilt=0, near=(50, 77, 0), far=(73, 75, 0), feet=((19, 84, 0), (41, 82, 0)), head=(0, 0, 0), roar=False, bend=(-1, -1), sway=0.0, t=0.0, fly=0.0, shrug=(0, 0))


def draw(**pose):
    """`by`: how far the trunk is moved, `tilt`: how it leans about the hip. near, far, feet: wrists and ankles and their
    turn. `sway`: how far what hangs swings, in pixels ahead at its end. `t`: 0..1, the wind; `fly`: how far the banner's
    end is lifted. `shrug`: how far the near shoulder is."""
    p = dict(STAND, **pose)
    c, tilt = Sheet(), p["tilt"]
    hip = (HIP[0] + p["by"][0], HIP[1] + p["by"][1])
    x = local(tilt)
    at = lambda q: (hip[0] + x(q)[0], hip[1] + x(q)[1])
    wind = lambda lag: math.sin(2 * math.pi * (p["t"] - lag))
    nk = at(NECK)
    nk = (round(nk[0]) + p["head"][0], round(nk[1]) + p["head"][1])
    arm(c, at(FAR), p["far"][:2], p["far"][2], p["bend"][1], False)
    leg(c, at(FAR_HIP), p["feet"][1][:2], p["feet"][1][2], False)
    c.stamp(trunk(tilt), hip)
    leg(c, at(NEAR_HIP), p["feet"][0][:2], p["feet"][0][2], True)
    c.stamp(cloth().columns(lambda u: (-u / 14) * (1.5 * wind(-u * .05) - p["fly"])), at((13, 1)))
    c.stamp(hill(tilt), hip)
    turf(c, (round(hip[0]), round(hip[1])), tilt, lambda i: .95 * wind(i * .04) + p["sway"] * .3)
    for i, (q, _, _) in enumerate(ROOTS):
        c.stamp(root(i).rows(lambda y: (p["sway"] + .8 * wind(.15 + i * .12)) * (max(0, y) / 24) ** 1.3), at(q))
    head(c, nk, p["head"][2], p["roar"], p["sway"] * .8 + .8 * wind(.3))
    near = (at(NEAR)[0] + p["shrug"][0], at(NEAR)[1] + p["shrug"][1])
    arm(c, near, p["near"][:2], p["near"][2], p["bend"][0], True)
    c.stamp(shoulder(tilt), near)
    f = Fig()
    f.paint({(u - MIDDLE + N // 2, v - GROUND + N): s for (u, v), s in c.px.items()}, False)
    return f


def idle(i, n=8):
    """A slow breath: the trunk rises on it, the head a little later."""
    k = i / n
    up = lambda lag: round(-.5 - .75 * math.sin(2 * math.pi * (k - lag)))
    return draw(by=(0, up(0)), head=(0, up(.15) - up(0), 0), t=k)


def step(k, reach, up, down=.6):
    """One limb's stride at k: how far ahead of its middle it is, how high, and how far through its swing (0 on the ground)."""
    k %= 1.0
    if k < down:
        return reach * (1 - 2 * k / down), 0, 0
    s = (k - down) / (1 - down)
    return -reach * math.cos(math.pi * s), up * math.sin(math.pi * s), s


def walk(i, n=12):
    """On his knuckles: a fist comes down and takes the weight, the foot across from it follows."""
    k = i / n
    fists, feet = [], []
    for x, y, lag in ((49, 77, 0), (71, 75, .5)):
        u, h, s = step(k + lag, 11.5, 9)
        fists.append((x + u, y - h, 30 * math.sin(math.pi * s) if s else 0))
    for x, y, lag in ((23, 84, .38), (44, 82, .88)):
        u, h, s = step(k + lag, 10, 6)
        toe = 24 * math.cos(math.pi * s * .5) ** 2 if s else 0
        feet.append((x + u, y - h - 11 * math.sin(math.radians(toe)), toe))
    sink = round(1.1 * math.cos(4 * math.pi * (k - .1)))  # lowest just after a fist lands
    nod = round(1.1 * math.cos(4 * math.pi * (k - .22)))
    return draw(by=(0, sink - 1), near=fists[0], far=fists[1], feet=feet, head=(0, nod - sink, 0), t=k * 2, sway=-1 + 2 * math.sin(2 * math.pi * (k - .1)), fly=1)


def frames():
    back, down = -18, 12
    planted = ((17, 84, 0), (45, 82, 0))
    return {
        "idle": [idle(i) for i in range(8)],
        "walk": [walk(i) for i in range(12)],
        "wind": [
            draw(by=(-1, 1), near=(74, 56, 70), far=(87, 53, 70), feet=planted, head=(0, -2, 0), t=.2, sway=3, fly=-2, shrug=(0, -2)),
            draw(by=(-1, -3), tilt=back, near=(44, -8, 186), far=(68, -10, 186), bend=(1, 1), feet=planted, head=(3, -1, back), roar=True, t=.3, sway=-2, fly=-4, shrug=(-5, -4)),
            draw(by=(-2, -4), tilt=back, near=(42, -10, 186), far=(66, -12, 186), bend=(1, 1), feet=planted, head=(3, -1, back), roar=True, t=.35, sway=1, fly=-1, shrug=(-5, -4)),
        ],
        "hit": [
            draw(by=(3, -1), near=(80, 20, -120), far=(92, 22, -120), bend=(1, 1), feet=planted, head=(1, 1, 0), roar=True, t=.4, sway=-4, fly=5, shrug=(0, -3)),
            draw(by=(7, 4), tilt=down, near=(86, 76, -24), far=(99, 73, -24), feet=planted, head=(-1, 3, 0), roar=True, t=.5, sway=4, fly=8),
            draw(by=(6, 3), tilt=down, near=(86, 76, -24), far=(99, 73, -24), feet=planted, head=(-1, 2, 0), roar=True, t=.6, sway=-2, fly=-3),
        ],
        "rest": [
            draw(by=(5, 2), tilt=down, near=(81, 76, -12), far=(95, 74, -12), feet=planted, head=(-1, 1, 0), t=.7, sway=-3, fly=-2),
            draw(by=(3, 1), near=(66, 72, 6), far=(84, 75, 0), feet=((18, 84, 0), (43, 82, 0)), t=.8, sway=-1),
            draw(by=(1, 0), near=(54, 76, 0), far=(77, 72, 6), t=.9, sway=1),
        ],
    }


def build():
    # added under a name sizes.py does not know, so that nothing resizes him
    PACK.add("barrow", N, CELL, frames(), (92 - MIDDLE + N // 2, N - 1))
    him = PACK.kinds["titan"] = PACK.kinds.pop("barrow")
    him["info"]["k"] = 1.7  # his gait is that of a giant
