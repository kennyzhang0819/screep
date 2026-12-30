"""Kept for later (docs/zombie-designs.md). The third act's own zombies: Hexer, Rotter, Hurler, Shrieker, Doorman, and two things that stand, a Grave and a Totem
(and a Leech, whom nobody sends yet).
Drawn at their final size with the brushes of the giants (zombie_brush.py); all have the family's face (docs/rich-style.md).
On sand, purple, bone and dark green stand out; the one accent of each is never green, which is poison's,
but for the Rotter, who spits it."""
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import beasts, core
from core import PACK
from zombie_brush import *

core.RAMPS.update({
    "za_hex": ["#2a0a22", "#64154a", "#a82a72", "#e0559a", "#ff9cc6", "#ffe2ee"],
    "za_blood": ["#22070e", "#560f1e", "#96202c", "#cf3f3c", "#f0836a", "#ffd0b4"],
    "za_wail": ["#13203a", "#28467a", "#4a7db8", "#86b9e6", "#c4e4fb", "#ffffff"],
    "za_ward": ["#1b1040", "#3f2a8c", "#6a50cc", "#9c86f2", "#cfc2ff", "#f6f2ff"],
    "za_door": ["#140b0d", "#2f1b19", "#4f3024", "#744932", "#9c6c46", "#c89c6c"],
    "za_bile": ["#16240c", "#3d6112", "#6fa31a", "#a9dc34", "#dcfb7c", "#fbffd8"],
    "za_robe": ["#140d1f", "#261a38", "#3d2b56", "#594279", "#7f65a0", "#b39ac9"],
})
HEX, BLOOD, WAIL, WARD, DOOR, ROBE, BILE = "za_hex", "za_blood", "za_wail", "za_ward", "za_door", "za_robe", "za_bile"
O = Place()


def pt(p, a, l):
    return (p[0] + l * math.cos(math.radians(a)), p[1] + l * math.sin(math.radians(a)))


def outline(P, W):
    """A limb's outline from the points of its middle and its widths there."""
    L, R = [], []
    for i, p in enumerate(P):
        a, b = P[max(0, i - 1)], P[min(len(P) - 1, i + 1)]
        d, w = math.dist(a, b) or 1, W[i] / 2
        n = (-(b[1] - a[1]) / d * w, (b[0] - a[0]) / d * w)
        L.append((p[0] + n[0], p[1] + n[1])); R.append((p[0] - n[0], p[1] - n[1]))
    return L + R[::-1]


def limb(c, a, b, e, w, ramp, step=3, seed=1, wrist=.56):
    """An arm or a leg a-b-e: a knotted upper half, a knob of bone at the joint, a forearm of cord."""
    X = Place(a)
    a, b, e = (0, 0), (b[0] - a[0], b[1] - a[1]), (e[0] - a[0], e[1] - a[1])

    def half(p, q, prof, bend):
        d, m = math.dist(p, q) or 1, len(prof) - 1
        n = (-(q[1] - p[1]) / d, (q[0] - p[0]) / d)
        k = [bend * math.sin(math.pi * i / m) for i in range(m + 1)]
        return outline([(p[0] + (q[0] - p[0]) * i / m + n[0] * k[i], p[1] + (q[1] - p[1]) * i / m + n[1] * k[i]) for i in range(m + 1)], [w * v for v in prof])
    c.flesh(X, [(half(b, e, (.78, 1.12, .9, wrist, wrist), -w * .1), ramp, w * .5, 0), (half(a, b, (1.0, 1.32, 1.12, .74), w * .12), ramp, w * .6, 1.4)], seed=seed, size=2.3, base=step - .4)
    if w > 5:
        t = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        k = min(w, 8)
        c.slab(X, [pt(b, t - 70, k * .42), pt(b, t - 10, k * .5), pt(b, t + 50, k * .3), pt(b, t + 190, k * .2)], BONE, 3)


def paw(c, p, a, k, ramp, step=3, nails=1.0, spread=1.0):
    """A hand at p, fingers toward a."""
    for d in (-38, -13, 12, 37):
        m = pt(p, a + d * spread, 4.4 * k); e = pt(m, a + d * .4 * spread + 14, 3.6 * k)
        c.spine(O, [p, m, e], 2.5 * k, 1.7 * k, ramp, step, step)
        c.spine(O, [e, pt(e, a + d * .3 + 30, 2.6 * k * nails)], 1.6 * k, .8, BONE, 3, 5)
    c.slab(O, [pt(p, a + q, 2.4 * k) for q in range(0, 360, 60)], ramp, step)


def foot(c, x, ground, ramp, k=1.0, step=3):
    c.slab(O, [(x - 4 * k, ground), (x - 4 * k, ground - 4 * k), (x + 1 * k, ground - 5 * k), (x + 6 * k, ground - 2 * k), (x + 7 * k, ground)], ramp, step)
    for u in (3.4, 5.6):
        c.dots(BONE, 4, (x + u * k, ground))


def corpse(c, p, deg, ramp=BRUISE, step=3):
    """One of the small ones, limp: the hip at p, its head toward deg."""
    n = pt(p, deg, 8)
    for a, r in ((160, HIDE), (205, HIDE)):
        k = pt(p, deg + a, 5); c.spine(O, [p, k, pt(k, deg + a + 24, 5)], 2.8, 2.2, r, 2, 3)
    c.spine(O, [p, n], 5, 6, ramp, step, step)
    for a in (110, -120):
        k = pt(n, deg + a, 4.4); c.spine(O, [n, k, pt(k, deg + a * .6, 4.6)], 2.4, 2, HIDE, 3, 4)
    h = pt(n, deg, 4)
    c.slab(O, [pt(h, q, 4.2) for q in range(20, 380, 45)], FRESH, 3)
    c.eye(O, (h[0], h[1] - 1), "zombie")


def stride(k, reach, up, down=.6):
    """One foot at k: how far ahead of its middle, and how high."""
    k %= 1.0
    if k < down:
        return reach * (1 - 2 * k / down), 0
    q = (k - down) / (1 - down)
    return -reach * math.cos(math.pi * q), up * math.sin(math.pi * q)


def leg(c, hip, x, lift, ground, w, ramp, step, seed, k=1.0):
    """A leg from the hip to a foot at x, its knee ahead."""
    a = (x, ground - 2 * k - lift)
    l = math.dist(hip, a) / 2
    knee = beasts.ik(hip, a, max(l + .3, w * 1.1), max(l + .3, w * 1.1), 1)
    limb(c, hip, knee, a, w, ramp, step, seed)
    foot(c, x + 1, ground - lift, ramp, k, round(step))


# --- the hexer: ground 40 -------------------------------------------------------------------------------------------

@part
def hexer_robe(c):
    c.slab(O, ragged([(7, 20), (4, 30), (0, 40), (22, 40), (20, 30), (18, 20)], 1, 3, 1), ROBE, 1)
    for x0, y, w, r, s in ((3, 33, 17, SHROUD, 2), (4, 28, 15, ROBE, 3), (6, 23, 12, SHROUD, 3)):
        c.slab(O, ragged([(x0, y - 4), (x0 + w, y - 4), (x0 + w + 2, y + 4), (x0 + w * .7, y + 7), (x0 + w * .4, y + 3.6), (x0 + 1, y + 7), (x0 - 2, y + 3)], .8, 2.6, y), r, s)
    c.stroke(O, [(6, 24), (12, 26), (19, 24)], HEX, 3); c.dots(HEX, 4, (12, 27), (12, 28), (9, 26))


@part
def hexer_head(c):
    zombie_head(c, Place((14, 21), 6), .78, "zombie_3", 3)
    for u, l in ((9, 9), (11.4, 12), (13, 8)):  # hair like wet string
        c.spine(O, [(u, 14), (u - 2, 14 + l * .5), (u - .6, 14 + l)], 1.8, 1, SHROUD, 3, 2)
    c.slab(O, [(3, 13.4), (9, 10), (22, 8.6), (29, 10.4), (24, 12.6), (12, 14.4)], ROBE, 2, ((4, 12), (28, 10)))
    c.slab(O, [(9, 11), (10, 4), (7, -3), (1, -8), (9, -7), (15, -2), (18, 4), (20, 9.6)], ROBE, 3, ((8, -7), (15, 11)))
    c.stroke(O, [(9.4, 9.6), (15, 9.4), (19.4, 8)], HEX, 3); c.stroke(O, [(9.4, 10.6), (15, 10.4), (19.6, 9)], HEX, 2)
    c.stitch(O, [(10, 2), (14, 1), (16, 4)], gap=2.6, long=1.2)


@part
def doll(c):
    """Hung at 0 by its threads."""
    c.slab(O, [(-2, 6), (2, 6), (2.6, 11), (1.6, 14.4), (0, 12), (-1.6, 14.4), (-2.6, 11)], SHROUD, 4)
    c.slab(O, [(-2, 2.6), (2, 2.6), (2.6, 6), (-2.4, 6)], SHROUD, 4); c.dots(HOLE, 0, (1, 4)); c.dots(HEX, 5, (0, 8), (4, 7), (-4, 9)); c.stroke(O, [(3, 7), (1, 8)], IRON, 5); c.stroke(O, [(-3, 9), (-1, 9)], IRON, 5)


def hexer(d=(0, 0), nod=0, far=(13, -4), hand=(25, 25), swing=0.0, sway=0.0):
    """A crone under a hat too big for her, with a doll of whom she means hung from her fingers by its threads. `far`: how far her
    raised hand is from its shoulder; `hand`: the one with the doll; `swing`: of the doll; `sway`: of her rags."""
    c = Zed()
    limb(c, (17 + d[0], 21 + d[1]), (17 + d[0] + far[0] * .54, 21 + d[1] + far[1] * .4 + 5), (17 + d[0] + far[0], 21 + d[1] + far[1]), 4.6, HIDE, 2.4, 3); paw(c, (17 + d[0] + far[0], 21 + d[1] + far[1]), -50, .8, HIDE, 2, 1.4)
    c.stamp(hexer_robe().rows(lambda y: d[0] + sway * max(0, (y - 22) / 18)), (0, 0))
    c.stamp(hexer_head(), (d[0], d[1] + nod))
    h = (hand[0] + d[0], hand[1] + d[1])
    limb(c, (10 + d[0], 23 + d[1]), ((10 + h[0]) / 2 - 2, h[1] + 4), h, 5, HIDE, 3, 4); paw(c, h, 10, .9, HIDE, 3, 1.5)
    to = (h[0] + 7 + swing, h[1])
    for u in (3, 6, 9):
        c.stroke(O, [(h[0] + u - 2, h[1]), (to[0], to[1] + 4)], HEX, 4)
    c.stamp(doll().rows(lambda y: swing * y / 14), to)
    return c


def hexer_clips():
    def step(i):
        """She glides; only her rags and what hangs from her know that she walks."""
        k = i / 8
        return hexer((round(.7 * wave(k)), (0, -1, -1, 0)[i % 4]), (0, 0, 1, 0)[i % 4], (13, -4 + wave(k)), (25, 25 + .8 * wave(k, .2)), -2 + 2 * wave(k * 2, .1), -1.6 - 1.4 * wave(k * 2))
    return {"idle": [hexer((0, (0, 0, 1, 1, 1, 0)[i]), (0, 0, 0, 0, 1, 0)[i], (13 + .8 * wave(i / 6), -4 + 1.4 * wave(i / 6, .2)), (25, 25), 1.4 * wave(i / 6, .1), .8 * wave(i / 6, .3)) for i in range(6)],
            "walk": [step(i) for i in range(8)],
            "wind": [hexer((-1, 0), 0, (9, -12), (22, 24), -1, -1), hexer((-2, 0), -1, (5, -16), (21, 21), -2, -2)],
            "hit": [hexer((2, 0), 1, (17, -3), (27, 20), 3, 2), hexer((2, 1), 1, (18, -2), (27, 19), 1, 1), hexer((2, 1), 0, (17, -3), (27, 19), -1, 0)],
            # held as long as she has somebody: one hand hauls on the thread, the doll dances before her eyes
            "loop": [hexer((2, (0, 1, 1, 1, 0, 0)[i]), (0, 0, 1, 1, 0, 0)[i], (17 - 1.6 * max(0, wave(i / 6)), -3 + wave(i / 6, .25)), (26, 18 + 1.2 * wave(i / 6, .3)), 3 * wave(i / 6), 1.6 * wave(i / 6, .2)) for i in range(6)],
            "rest": [hexer((1, 0), 0, (15, -4), (26, 22), 1, .6), hexer()]}



# --- the leech: ground 42 --------------------------------------------------------------------------------------------

@part
def leech_body(c):
    # lean, bent, every rib to be counted
    c.flesh(O, [([(6, 28), (4, 18), (8, 10), (16, 9), (21, 14), (20, 22), (16, 29), (9, 31)], PALE, 8, 0), ([(5, 20), (6, 12), (13, 8), (19, 11), (14, 16), (9, 21)], BRUISE, 5, 3)], seed=3, size=2.3)
    for v in (18, 21, 24):
        c.spine(O, [(9, v + 1), (14, v + 1.6), (19, v - 1)], 1.8, 1.2, BONE, 2, 3)
    c.slab(O, ragged([(6, 27), (17, 27), (19, 34), (14, 33), (11, 37), (5, 34)], .8, 2.4, 3), DOOR, 3); c.stroke(O, [(6, 28), (17, 28)], IRON, 4)


@part
def leech_head(c):
    zombie_head(c, Place((19, 13), 8), .74, "zombie_3", 6)
    c.slab(O, [(12, 5), (15, 1), (22, 0), (25, 3), (20, 3), (15, 7)], DOOR, 3)  # a barber's cap


@part
def bladder(c):
    """What he took, its veins full, on a strap."""
    c.flesh(O, [([(12, 19), (17, 17), (23, 20), (25, 27), (21, 33), (14, 32), (10, 26)], BLOOD, 7, 0)], seed=8, size=2.2, base=3)
    c.stroke(O, [(14, 20), (15, 25), (13, 29)], BLOOD, 1); c.stroke(O, [(15, 25), (19, 27), (20, 31)], BLOOD, 1); c.stroke(O, [(19, 27), (22, 24)], BLOOD, 1); c.dots(BLOOD, 5, (17, 20), (18, 20), (17, 21))
    c.stroke(O, [(11, 21), (17, 30)], SHROUD, 4); c.stroke(O, [(12, 21), (18, 30)], SHROUD, 2)


@part
def needle(c, deg):
    """The wrist at 0."""
    x = Place((0, 0), deg)
    c.slab(x, [(-2, -3), (4, -4), (7, -1), (5, 3), (-1, 3)], IRON, 3); c.stroke(x, [(0, -1), (5, -2)], IRON, 5)
    c.spine(x, [(5, -.4), (15, 0), (25, 3)], 3, 1, BONE, 4, 5); c.dots(BLOOD, 3, x((24, 3)), x((25, 4)), x((23, 3)), x((22, 2)))


def leech(d=(0, 0), nod=0, feet=((8, 0), (19, 0)), far=(31, 30), hand=(31, 14), deg=0, slosh=0):
    """He takes what others live on: an arm that has become a needle, and a bladder of what he took slung under it."""
    c = Zed()
    X = Place(d)
    limb(c, X((18, 17)), ((X((18, 17))[0] + far[0]) / 2 + 2, (X((18, 17))[1] + far[1]) / 2 - 1), far, 4.6, PALE, 2.2, 5); paw(c, far, 60, .8, PALE, 2)
    leg(c, X((15, 27)), feet[1][0], feet[1][1], 42, 5, PALE, 2.2, 6, .8)
    leg(c, X((10, 27)), feet[0][0], feet[0][1], 42, 5.4, PALE, 3, 7, .8)
    c.stamp(leech_body(), d); c.stamp(leech_head(), (d[0], d[1] + nod)); c.stamp(bladder(), (d[0], d[1] + slosh))
    h = X(hand)
    m = Place(h, deg)
    c.spine(O, [X((22, 22 + slosh)), X((28, 26 + slosh)), ((X((28, 26))[0] + m((4, 4))[0]) / 2 + 2, m((4, 4))[1] + 5), m((4, 4))], 2.4, 2, BLOOD, 3, 3)
    limb(c, X((13, 14)), ((X((13, 14))[0] + h[0]) / 2, (X((13, 14))[1] + h[1]) / 2 + 3), h, 6, PALE, 3, 9)
    c.stamp(needle(deg), h)
    return c


def leech_clips():
    def step(i):
        k = i / 8
        a, b = stride(k, 4.6, 3), stride(k + .5, 4.6, 3)
        drop = (1, 1, 0, -1)[i % 4]
        return leech((1, drop), (0, 1, 0, 0)[i % 4], ((10 + a[0], a[1]), (17 + b[0], b[1])), (30 - 3 * wave(k), 30), (31 + 1.4 * wave(k), 14), 6 * round(wave(k * 2, .2)), (0, 1, 1, 0)[i % 4])
    return {"idle": [leech((0, (0, 0, 1, 1, 1, 0)[i]), (0, 0, 0, 0, 1, 0)[i], far=(31, 30 + wave(i / 6)), hand=(31, 14 + .8 * wave(i / 6, .2)), slosh=(0, 0, 0, 1, 1, 0)[i]) for i in range(6)], "walk": [step(i) for i in range(8)]}



# --- the rotter: ground 40 ------------------------------------------------------------------------------------------

@part
def rotter_body(c):
    """A back bent double, holes in it with something green behind."""
    c.flesh(O, [([(3, 26), (3, 16), (9, 9), (18, 9), (23, 14), (22, 22), (16, 28), (8, 29)], HIDE, 8, 0), ([(3, 17), (8, 9), (16, 8), (19, 12), (11, 17), (6, 21)], BRUISE, 5, 3)], seed=13, size=2.3)
    for pts in ([(6, 14), (10, 12), (11, 16), (7, 18)], [(12, 21), (16, 20), (16, 24), (12, 25)], [(5, 22), (8, 21), (8, 25)]):
        cells = c.patch(O, pts, HOLE, 0, .5, 3)
        for q in cells:
            if (q[0], q[1] - 1) in cells and (q[0] - 1, q[1]) in cells:
                c.px[q] = (BILE, 3)
    c.stitch(O, [(5, 15), (10, 9.6), (16, 10)])
    c.slab(O, ragged([(5, 25), (17, 25), (19, 33), (14, 31), (10, 36), (4, 32)], .8, 2.4, 6), SHROUD, 3); c.stroke(O, [(5, 26), (17, 26)], DOOR, 3)


@part
def rotter_head(c, tilt):
    zombie_head(c, Place((0, 0), tilt), .76, "zombie_3", 4)
    x = Place((0, 0), tilt)
    for u, l in ((-3, 6), (-1, 9)):
        c.spine(x, [(u, -8), (u - 4, -6), (u - 4, -6 + l)], 1.8, .9, SHROUD, 3, 2)


@part
def pouch(c, full):
    """His throat, hung before his chest: what he spits comes from here. `full`: how far it has filled."""
    k = 1 + .14 * full
    c.flesh(O, [([(u * k, v * k) for u, v in ((-5, -2), (0, -4), (5, -2), (7, 4), (5, 10), (0, 12), (-5, 9), (-7, 3))], BILE, 6, 0)], seed=5, size=2.2, base=2.7 + .3 * full)
    c.stroke(O, [(-3, -2), (-4, 4), (-1, 9)], BILE, 1); c.stroke(O, [(3, -2), (3, 3), (5, 7)], BILE, 1); c.stroke(O, [(3, 3), (0, 6)], BILE, 2)
    c.dots(BILE, 5, (-1, 0), (0, 0), (-1, 1))


def rotter(d=(0, 0), nod=(0, 0), tilt=6, feet=((8, 0), (18, 0)), full=0, near=(24, 30), far=(29, 27), drip=0, spit=0):
    """He has rotted from the throat out, and shares it. `spit`: how far what he spits is from his lips."""
    c = Zed()
    X = Place(d)
    a = X((18, 15)); limb(c, a, ((a[0] + far[0]) / 2 + 2, (a[1] + far[1]) / 2), far, 4.4, HIDE, 2.2, 5); paw(c, far, 60, .75, HIDE, 2)
    leg(c, X((15, 26)), feet[1][0], feet[1][1], 40, 5, HIDE, 2.2, 6, .85)
    leg(c, X((9, 26)), feet[0][0], feet[0][1], 40, 5.4, HIDE, 3, 7, .85)
    c.stamp(rotter_body(), d)
    h = (22 + d[0] + nod[0], 14 + d[1] + nod[1])
    c.stamp(pouch(full), (h[0] + 2, h[1] + 4))
    c.stamp(rotter_head(tilt), h)
    a = X((11, 15)); limb(c, a, ((a[0] + near[0]) / 2 - 2, (a[1] + near[1]) / 2 + 2), near, 5, HIDE, 3, 8); paw(c, near, 70, .8, HIDE, 3)
    m = Place(h, tilt)((9, 1.6))
    for i in range(drip):
        c.dots(BILE, 4 - i % 2, (m[0], m[1] + 1 + i))
    if spit:
        for u, v, s in ((0, 0, 5), (1, 0, 4), (0, 1, 4), (1, 1, 3), (-2, 1, 3), (-3, 0, 4), (3, -1, 4), (2, 2, 3)):
            c.dots(BILE, s, (m[0] + spit + u, m[1] + v))
    return c


def rotter_clips():
    def step(i):
        k = i / 8
        a, b = stride(k, 4.4, 3), stride(k + .5, 4.4, 3)
        drop = (1, 1, 0, -1)[i % 4]
        return rotter((1, drop), (0, (0, 1, 0, 0)[i % 4]), 6, ((9 + a[0], a[1]), (17 + b[0], b[1])), 0, (24 - 3 * wave(k), 30 + drop), (29 + 3 * wave(k), 27 + drop), (0, 1, 2, 3)[i % 4])
    return {"idle": [rotter((0, (0, 0, 1, 1, 1, 0)[i]), (0, (0, 0, 0, 0, 1, 0)[i]), near=(24, 30 + wave(i / 6)), far=(29, 27 + wave(i / 6, .2)), drip=(0, 1, 2, 3, 1, 0)[i]) for i in range(6)],
            "walk": [step(i) for i in range(8)],
            "wind": [rotter((-1, 0), (-1, -1), 0, full=1, near=(19, 29), far=(24, 27)), rotter((-2, 0), (-3, -3), -18, full=2, near=(17, 27), far=(22, 25))],
            "hit": [rotter((2, 1), (3, 1), 12, ((7, 0), (20, 0)), 1, (18, 32), (24, 30), 0, 5), rotter((2, 1), (3, 2), 18, ((7, 0), (20, 0)), 0, (18, 32), (24, 30), 2, 12), rotter((2, 1), (2, 2), 12, ((7, 0), (20, 0)), 0, (20, 31), (26, 29), 4)],
            "rest": [rotter((1, 0), (1, 1), 12, drip=3), rotter(drip=1)]}


# --- the hurler: ground 66 ---------------------------------------------------------------------------------------------

@part
def hurler_body(c):
    c.flesh(O, [
        ([(10, 50), (6, 38), (9, 24), (18, 15), (32, 14), (42, 22), (44, 36), (40, 50), (28, 57), (15, 57)], HIDE, 15, 0),
        ([(20, 42), (32, 38), (43, 42), (40, 52), (28, 58), (18, 54)], PALE, 9, 6),
        ([(8, 34), (10, 22), (20, 14), (34, 14), (36, 22), (24, 28), (14, 38)], BRUISE, 9, 7)], seed=11)
    c.ribs(O, [(28, 30), (40, 27), (43, 37), (32, 41)], [[(28, 33), (36, 30), (43, 31)], [(30, 37), (37, 35), (43, 35.6)]], 2.4, 4)
    c.stitch(O, [(20, 44), (30, 41), (42, 43)]); c.meat(O, [(8, 44), (17, 42), (20, 52), (12, 55)], 70, 3); c.sores(O, (34, 50), (26, 34))
    c.stitch(O, [(12, 30), (22, 27), (35, 21)])
    c.chain([(8, 50), (20, 54), (32, 54), (42, 48)], IRON)


@part
def hurler_rags(c):
    c.slab(O, ragged([(20, 53), (34, 53), (36, 62), (30, 60), (26, 66), (19, 61)], 1, 3, 4), ROBE, 3); c.slab(O, ragged([(12, 53), (20, 54), (19, 61), (12, 62)], .8, 3, 2), SHROUD, 2)


@part
def hurler_head(c):
    zombie_head(c, Place((38, 25), 4), 1.0, "zombie_4", 5, crown=.6)
    c.patch(O, [(35, 13), (40, 12), (42, 15), (37, 17)], BRUISE, 0, .4, 2)


@part
def hurler_fist(c, deg, full):
    """The wrist at 0, the fingers up, round one of his own if it is `full`."""
    x = Place((0, 0), deg)
    if full:
        corpse(c, x((-3, -8)), -160 + deg)
    c.plate(x, [(-6, 0), (5, -1), (5, 4), (-6, 5)], 3, None, .4, 3, ((-3, 2), (2, 1)))
    for u, s in ((-7, 2), (-3, 3), (1, 3), (5, 4)):
        c.spine(x, [(u, -4), (u - 1.4, -10), (u + 1.6, -13.4)], 4.4, 3.2, HIDE, s, s); c.slab(x, [(u + .4, -15), (u + 3, -14), (u + 2, -11.6)], BONE, 4)


def hurler(d=(0, 0), nod=0, feet=((13, 0), (41, 0)), far=(56, 26), hand=(4, -3), elbow=(6, 14), deg=0, full=True, sway=0.0):
    """All of him has gone into one arm; in its hand is one of his own, folded up to be thrown."""
    c = Zed()
    X = Place(d)
    s = X((38, 26))
    limb(c, s, ((s[0] + far[0]) / 2 + 3, (s[1] + far[1]) / 2 + 8), far, 7, HIDE, 2.2, 3); paw(c, far, -20, 1.1, HIDE, 2)
    leg(c, X((34, 46)), feet[1][0], feet[1][1], 66, 10, HIDE, 2.2, 4, 1.3)
    c.stamp(hurler_body(), d)
    c.stamp(hurler_rags().rows(lambda y: sway * max(0, (y - 53) / 12)), d)
    leg(c, X((18, 48)), feet[0][0], feet[0][1], 66, 11, HIDE, 3, 6, 1.4)
    c.stamp(hurler_head(), (d[0], d[1] + nod))
    a, h = X((22, 25)), X(hand)
    e = min((beasts.ik(a, h, 19.4, 17.2, bend) for bend in (-1, 1)), key=lambda q: math.dist(q, X(elbow)))
    limb(c, a, e, h, 17, HIDE, 3.2, 3, .62)
    c.stamp(hurler_fist(deg, full), X(hand))
    return c


W = ((11, 0), (46, 0))  # his feet, set wide for a blow


def hurler_clips():
    def step(i):
        k = i / 10
        a, b = stride(k, 6.5, 4), stride(k + .5, 6.5, 4)
        drop = (2, 2, 1, 0, -1)[i % 5]
        lag = (0, 1, 1, 0, 0)[i % 5]
        return hurler((round(1.2 * wave(k)), drop), lag, ((15 + a[0], a[1]), (39 + b[0], b[1])), (55 - 4 * wave(k), 27 + drop), (4 + 1.4 * wave(k, .1), -3 + lag), (6, 14 + lag), 6 * round(.8 * wave(k * 2, .2)), sway=-1.6 * wave(k * 2, .1))
    return {"idle": [hurler((0, (0, 0, 1, 1, 1, 1, 0, 0)[i]), (0, 0, 0, 0, 1, 0, 0, 0)[i], far=(56, 26 + 1.4 * wave(i / 8, .1)), hand=(4 + wave(i / 8, .2), -3 + .6 * wave(i / 8)), sway=.8 * wave(i / 8, .2)) for i in range(8)], "walk": [step(i) for i in range(10)],
            # near by, whom he holds is his club
            "wind": [hurler((-2, 1), 0, hand=(-4, 3), elbow=(4, 18), deg=-24, far=(54, 22), sway=-1), hurler((-4, 0), -1, hand=(-8, 12), elbow=(4, 26), deg=-60, far=(52, 18), sway=-2)],
            "hit": [hurler((3, 0), 0, W, (52, 34), (34, -8), (26, 4), 48, sway=2), hurler((6, 3), 2, W, (46, 42), (51, 40), (44, 22), 132, sway=2), hurler((6, 3), 1, W, (46, 42), (50, 38), (44, 22), 126, sway=-1)],
            "rest": [hurler((4, 2), 1, W, (50, 36), (44, 14), (36, 12), 72), hurler((1, 1), 0, far=(54, 28), hand=(18, -9), elbow=(10, 8), deg=18)],
            # the throw: back, over, let go; then he bends for the next
            "call": [hurler((-3, 1), 0, hand=(-6, 8), elbow=(4, 22), deg=-42, far=(56, 20), sway=-1), hurler((-5, 0), -1, hand=(-8, 14), elbow=(4, 28), deg=-66, far=(54, 14), sway=-2),
                     hurler((2, -1), 0, W, (50, 34), (30, -10), (22, 6), 30, sway=2), hurler((6, 2), 1, W, (46, 44), (52, 14), (40, 14), 84, False, 3),
                     hurler((6, 3), 2, W, (46, 44), (50, 34), (44, 20), 120, False, 1), hurler((4, 6), 3, W, (46, 46), (38, 48), (40, 32), 170, False),
                     hurler((3, 6), 3, W, (48, 44), (30, 50), (34, 36), 186, True), hurler((0, 2), 1, far=(54, 30), hand=(-6, 10), elbow=(6, 24), deg=-36)]}



# --- the shrieker: hangs in the air, its lowest rag at 40 --------------------------------------------------------------

@part
def shrieker_shroud(c):
    for pts, r, s in (([(14, 16), (6, 26), (-4, 34), (-12, 36), (-2, 40), (6, 36), (12, 42), (16, 34), (24, 38), (23, 26), (22, 16)], SHROUD, 2),
                      ([(14, 16), (9, 26), (1, 33), (8, 33), (13, 39), (16, 31), (21, 33), (22, 17)], SHROUD, 4)):
        c.slab(O, ragged(pts, .9, 3, s), r, s, ((14, 16), (6, 38)))
    for a, b in (((15, 20), (9, 32)), ((18, 20), (15, 34))):
        c.stroke(O, [a, b], SHROUD, 2)
    c.ribs(O, [(13, 19), (21, 18), (21, 26), (14, 27)], [[(13, 21), (18, 20), (22, 21)], [(13, 24), (18, 23), (21, 24)]], 1.6, 3)


@part
def shrieker_head(c, cries):
    zombie_head(c, Place((14, 16), -6), .92, "zombie_4", 8, False)
    if cries:
        c.slab(O, [(20, 14), (23, 13), (25, 15), (24.4, 19), (21.6, 19.4), (20, 17)], HOLE, 1)  # small, round, open
    c.slab(O, [(9, 2), (13, -1), (20, -.6), (23, 2), (16, 2.6), (11, 7)], ROBE, 3)


def shrieker(d=(0, 0), t=0.0, trail=0.0, cries=False, ring=0):
    """What is left of one who died crying out: a face between two long hands, hair, a shroud with nobody in it. It hangs in the
    air. `trail`: how far all that is loose is blown back; `ring`: how far the cry has come."""
    c = Zed()
    c.stamp(shrieker_shroud().rows(lambda y: (1.6 * wave(t, y / 40) - trail) * max(0, (y - 18) / 20)), d)
    X = Place(d)
    for v, l, a in ((2, 22, 186), (5, 27, 178), (8, 22, 170), (11, 26, 162), (0, 15, 198)):  # hair
        a += 5 * wave(t, v * .06) + trail * 2
        p = X((14, v)); m = pt(p, a, l * .5)
        c.spine(O, [p, (m[0], m[1] - 2 + 1.4 * wave(t, .2 + v * .05)), pt(p, a - 6, l)], 4, 1, ROBE, 2 + (v % 2), 4)
    c.stamp(shrieker_head(cries), d)
    limb(c, X((15, 22)), X((23, 28)), X((25, 19)), 3.6, HIDE, 2.4, 4); limb(c, X((12, 21)), X((12, 31)), X((18, 21)), 4, HIDE, 3, 5)
    for u in (0, 1.8, 3.6):  # one hand laid along the cheek
        c.spine(O, [X((15.4 + u * .6, 22)), X((12.4 + u, 18)), X((12 + u, 13.6))], 1.8, 1.2, HIDE, 4, 4); c.dots(BONE, 5, X((12 + u, 13)))
    for i in range(3 if ring else 0):
        for q in range(-34, 35, 5):
            c.dots(WAIL, 5 - i, pt(X((25, 16)), q, 3 + 4 * i + ring))
    return c


def shrieker_clips():
    return {"idle": [shrieker((0, round(1.4 * wave(i / 8))), i / 8) for i in range(8)], "walk": [shrieker((1, round(1.2 * wave(i / 8))), i / 8, 5) for i in range(8)],
            "wind": [shrieker((-1, -1), .2, -1), shrieker((-3, -3), .35, -3)],
            "hit": [shrieker((2, 0), .5, 6, True, 1), shrieker((2, 0), .6, 7, True, 3), shrieker((1, 0), .7, 6, True, 5)],
            "loop": [shrieker((1 + i % 2, 0), i / 4, 7, True, 1 + i) for i in range(4)],
            "rest": [shrieker((0, 0), .85, 3), shrieker(t=1.0)]}



# --- the doorman: ground 38 -----------------------------------------------------------------------------------------

@part
def bearer_body(c):
    c.flesh(O, [([(4, 30), (2, 20), (6, 12), (14, 11), (19, 17), (18, 28), (11, 32)], HIDE, 8, 0), ([(3, 20), (6, 12), (13, 11), (12, 16), (6, 22)], BRUISE, 5, 3)], seed=5, size=2.3)
    c.meat(O, [(3, 24), (8, 22), (10, 28), (5, 30)], 60, 2); c.stitch(O, [(6, 16), (12, 17), (16, 14)], gap=2.6, long=1.2)
    c.slab(O, ragged([(4, 28), (15, 28), (16, 35), (10, 33), (4, 36)], .8, 2.4, 3), ROBE, 3); c.chain([(3, 28), (9, 30), (16, 28)], RUST, 4, 3.6)


@part
def bearer_head(c):
    zombie_head(c, Place((9, 13), 4), .78, "zombie_3", 7)
    c.slab(O, [(2, 6), (4, 1), (10, -1), (15, 1), (16, 4), (9, 3.4), (5, 8)], IRON, 3, ((9, -1), (6, 7))); c.stroke(O, [(5, 7), (9, 3), (16, 3.4)], IRON, 5)


@part
def door(c):
    """Seen a little from its edge, his fingers round it."""
    c.slab(O, [(18, 36), (18, 7), (21, -1), (27, -6), (30, -5), (24, 1), (21, 8), (21, 38)], DOOR, 1)
    c.slab(O, [(20, 38), (20, 8), (23, 0), (29, -6), (34, -1), (36, 7), (36, 37)], DOOR, 3)
    for u, v in ((24, 0), (28, -4), (32, -1)):
        c.stroke(O, [(u, v), (u, 37)], DOOR, 1); c.stroke(O, [(u + 1, v + 1), (u + 1, 36)], DOOR, 4)
    for v in (7, 28):
        c.plate(O, [(20, v), (35.6, v), (35.6, v + 4), (20, v + 4)], 3, None, .3, v, ((22, v + 1), (27, v + 1), (33, v + 1)))
    c.slab(O, [(26, 13), (30, 13), (30, 22), (26, 22)], HOLE, 1); c.stroke(O, [(28, 13), (28, 22)], IRON, 4); c.stroke(O, [(26, 17), (30, 17)], IRON, 4)
    c.crack(O, (34, 24), (31, 26), (33, 31), (30, 35)); c.sores(O, (22, 24), (33, 14), ramp=HOLE)
    for v in (3, 13, 20, 26, 35):  # nails, driven through toward whoever comes
        c.spine(O, [(35, v), (41, v - .6)], 3, 1, IRON, 3, 5)
    for v in (15, 17.4, 19.8, 22.2):
        c.spine(O, [(17, v), (20.6, v - .4), (22.6, v + .2)], 2.4, 1.8, FRESH, 3, 4)


def doorman(d=(0, 0), nod=0, feet=((6, 0), (15, 0)), shield=(0, 0)):
    """The door of a church that is no more, carried before him: of him one sees eye, fingers and feet."""
    c = Zed()
    X = Place(d)
    leg(c, X((12, 26)), feet[1][0], feet[1][1], 38, 5, HIDE, 2.4, 3, .9)
    c.stamp(bearer_body(), d)
    leg(c, X((7, 28)), feet[0][0], feet[0][1], 38, 5.4, HIDE, 3, 6, .9)
    c.stamp(bearer_head(), (d[0], d[1] + nod))
    c.stamp(door(), shield)
    limb(c, X((9, 15)), ((X((9, 15))[0] + 17 + shield[0]) / 2 - 3, 22 + shield[1]), (17 + shield[0], 19 + shield[1]), 5.4, HIDE, 3, 8)
    return c


def doorman_clips():
    def step(i):
        """The door is lifted, set down ahead, and he follows it."""
        k = i / 8
        a, b = stride(k, 3.8, 3), stride(k + .5, 3.8, 3)
        return doorman((0, (1, 0, 0, 1)[i % 4]), (0, 0, 1, 0)[i % 4], ((6 + a[0], a[1]), (14 + b[0], b[1])), ((0, 1, 2, 1)[i % 4], (0, -2, -1, 0)[i % 4]))
    return {"idle": [doorman((0, (0, 0, 1, 1, 1, 0)[i]), (0, 0, 0, 0, 1, 0)[i], shield=(0, 0)) for i in range(6)], "walk": [step(i) for i in range(8)],
            "wind": [doorman((-1, 0), 0, shield=(-1, 0)), doorman((-3, 1), 1, ((4, 0), (13, 0)), (-3, 0))],
            "hit": [doorman((3, 0), 0, ((3, 0), (18, 0)), (6, -2)), doorman((4, 1), 1, ((3, 0), (19, 0)), (7, 0)), doorman((3, 1), 1, ((3, 0), (19, 0)), (6, 0))],
            "rest": [doorman((2, 0), 0, ((4, 0), (17, 0)), (3, 0)), doorman()]}



# --- the grave: ground 34 ------------------------------------------------------------------------------------------------

def mound(c, open_):
    c.slab(O, ragged([(-2, 34), (2, 27), (10, 22), (24, 20), (38, 23), (46, 29), (50, 34)], .8, 3, 2), SOIL, 3)
    c.slab(O, ragged([(0, 34), (6, 30), (20, 28), (38, 29), (48, 34)], .8, 3, 5), SOIL, 2, dark=0)
    hole = [(12, 28), (17, 24.6), (30, 24), (38, 27), (36, 31), (24, 33), (14, 31.6)]
    c.slab(O, ragged(hole, .8, 3, 7), HOLE, 1)
    if open_:
        c.slab(O, ragged([(17, 28.6), (24, 26.4), (33, 28), (30, 31), (20, 31)], .6, 3, 8), ROBE, 4, dark=0); c.slab(O, [(21, 28.6), (27, 27.8), (29, 29.4), (23, 30.2)], WARD, 4, dark=0)
    for u, v, w, r in ((3, 30, 2.4, GRAVE), (43, 30, 2.6, GRAVE), (8, 33, 1.8, BONE), (40, 26, 1.8, BONE)):
        c.slab(O, [(u - w, v), (u, v - w), (u + w, v), (u, v + w * .8)], r, 3, dark=1)


def climber(c, k):
    """One comes up out of the hole: k from 0, only his crown, to 1, over its edge."""
    u, v = 24 + 5 * k, 33 - 15 * k
    c.slab(O, ragged([(u - 5, v + 2), (u + 3, v + 1), (u + 4, v + 12), (u - 5, v + 13)], .6, 2.6, 3), ROBE, 3)
    limb(c, (u - 3, v + 4), (u - 9, v + 5), (u - 10, v + 9 - 4 * k), 3.6, HIDE, 3, 3); paw(c, (u - 10, v + 9 - 4 * k), 60, .6, HIDE, 3)
    limb(c, (u + 2, v + 4), (u + 8, v + 3), (u + 11, v + 7 - 3 * k), 3.6, HIDE, 3, 4); paw(c, (u + 11, v + 7 - 3 * k), 40, .6, HIDE, 3)
    zombie_head(c, Place((u, v + 1), 4), .62, "zombie", 5)
    c.slab(O, [(u - 5, v), (u - 5, v - 6), (u - 1, v - 9), (u + 4, v - 8.6), (u + 5, v - 6), (u, v - 5.6), (u - 2, v + 1)], ROBE, 3)


def grave(broken=False, t=0.0, up=-1.0):
    """It gives back whoever is in it, again and again. Broken: the stone split, the hole fallen in and dark."""
    c = Zed()
    if not broken:
        c.tomb(O, (22, 26), 22, 34, -3, "arch", 3, "")
        c.stroke(O, [(20, -2), (21, 13)], GRAVE, 1); c.stroke(O, [(15, 3), (26, 2.4)], GRAVE, 1)
        c.crack(O, (31, -2), (28, 3), (30, 8), (27, 13)); c.chain([(10, 10), (17, 16), (26, 16), (34, 9)], RUST)
        c.shelf(O, (12, 14), 8, -4); c.shelf(O, (11, 19), 6, -4, step=2)
        for u in (14, 20, 30):
            c.tuft(O, (u, 25), 262 + u, 6, 3, MOSS, 2 + (u == 20))
    else:
        c.tomb(O, (15, 27), 13, 17, -16, "broken", 2, ""); c.tomb(O, (33, 28), 12, 12, 24, "broken", 3, "")
        c.crack(O, (31, 18), (34, 22), (32, 26))
    mound(c, not broken)
    if up >= 0:
        climber(c, up)
        c.slab(O, ragged([(8, 35), (13, 31), (24, 33), (35, 31), (41, 35)], .6, 3, 9), SOIL, 3)
    elif not broken:
        a, b = (17 + 1.6 * wave(t), 17 + 1.4 * wave(t, .2)), (36 + 1.4 * wave(t, .4), 21 + 1.6 * wave(t, .6))
        limb(c, (18, 31), (13, 25), a, 4.4, HIDE, 3, 3); paw(c, a, -70, .8, HIDE, 3)
        limb(c, (31, 31), (37, 27), b, 4.2, HIDE, 2.4, 4); paw(c, b, -30, .75, HIDE, 3)
        zombie_head(c, Place((24, 31 + round(.6 * wave(t, .3))), -8), .6, "zombie", 5)
        c.slab(O, ragged([(10, 34), (14, 31), (24, 33), (34, 31.4), (40, 34)], .6, 3, 9), SOIL, 3)
    else:
        c.slab(O, [(20, 30), (28, 29), (31, 31), (22, 32)], GRAVE, 2); c.spine(O, [(12, 33), (17, 30), (22, 31)], 2, 1.6, BONE, 3, 3)
    for q in [q for q in c.px if q[1] > 34]:
        del c.px[q]
    return c


# --- the totem: ground 52 --------------------------------------------------------------------------------------------------

def totem(broken=False, t=0.0):
    """Three of them on one stake, who still keep watch: what stands near is under their eyes. Broken: the stake snapped, the
    light gone, the eyes shut."""
    c = Zed()
    def eyes(name):
        return name if not broken else "socket"
    c.slab(O, ragged([(4, 52), (7, 47), (16, 45), (25, 47), (29, 52)], .8, 3, 2), SOIL, 3)
    for u, v in ((6, 51), (25, 51), (15, 50)):
        c.slab(O, [(u - 3, v + 1), (u - 1, v - 2), (u + 3, v - 1), (u + 3, v + 1)], BONE, 3)
    if broken:
        c.spine(O, [(16, 49), (15, 40), (16, 33)], 5, 4, WOOD, 3, 3); c.slab(O, [(14, 34), (15, 28), (16.4, 31), (18, 27), (18, 34)], WOOD, 4)
        c.spine(O, [(20, 47), (31, 44), (42, 46)], 5, 4, WOOD, 2, 3)
        for p, k, s in (((30, 50), .8, 3), ((6, 49), .66, 5)):
            zombie_head(c, Place(p, 40 if k > .7 else -50), k, "socket", s, False)
        for a, b in (((36, 44), (45, 35)), ((38, 46), (50, 41))):
            c.spine(O, [a, ((a[0] + b[0]) / 2 + 2, (a[1] + b[1]) / 2 - 3), b], 3, 1.2, BONE, 2, 3)
        c.stroke(O, [(12, 42), (19, 41)], ROBE, 3)
        return c
    # bones bound to it like the arms of a candlestick, a light on every tip
    c.spine(O, [(16, 50), (15, 24), (16, -8)], 6, 4, WOOD, 3, 3)
    for side in (-1, 1):
        for v, l, h in ((2, 13, 12), (22, 11, 9)):
            c.spine(O, [(16, v + 4), (16 + side * l * .7, v + 3), (16 + side * l, v - h)], 4, 1.4, BONE, 3 if side > 0 else 2, 4)
            c.dots(WARD, 5, (16 + side * l, v - h - 2)); c.dots(WARD, 4, (16 + side * l, v - h - 3), (16 + side * l - 1, v - h - 2), (16 + side * l + 1, v - h - 2)); c.dots(WARD, 3, (16 + side * l, v - h - 4), *(((16 + side * l, v - h - 5),) if wave(t, .2 * (side + 1) + v * .02) > .3 else ()))
    for (p, k, s, n, t) in (((13, 46), 1.0, 3, "zombie_4", 4), ((14, 30), .86, 5, "zombie_3", -4), ((14, 15), .74, 7, "zombie_3", 6)):
        zombie_head(c, Place(p, t), k, eyes(n), s)
        c.stroke(O, [(p[0] - 5 * k, p[1] - 12.6 * k), (p[0] + 9 * k, p[1] - 12.4 * k)], WARD, 4); c.stroke(O, [(p[0] - 5 * k, p[1] - 11.6 * k), (p[0] + 9.6 * k, p[1] - 11.4 * k)], WARD, 2)
    c.slab(O, ragged([(9, 44), (24, 44), (25, 48), (20, 47), (17, 50), (9, 48)], .6, 2.4, 3), ROBE, 3)
    c.chain([(8, 33), (14, 36), (22, 34)], IRON, 4, 3.6)
    c.slab(O, [(12, -2), (14, -9), (16, -14), (18, -9), (20, -2)], WARD, 3); c.slab(O, [(14.4, -4), (16, -10 - round(wave(t))), (17.6, -4)], WARD, 5, dark=0)
    return c


CLIPS = {"hexer": hexer_clips, "rotter": rotter_clips, "leech": leech_clips, "hurler": hurler_clips, "shrieker": shrieker_clips, "doorman": doorman_clips,
         "grave": lambda: {"idle": [grave(t=i / 8) for i in range(8)], "call": [grave(up=k) for k in (0, .15, .3, .45, .6, .75, .9, 1)], "broken": [grave(True)]}, "totem": lambda: {"idle": [totem(t=i / 8) for i in range(8)], "broken": [totem(True)]}}
#: canvas, cell, ground, the middle of what stands on it, where shots leave or the blow lands, the pace of its gait
GRID = {"hexer": (22, 120, 40, 12, (35, 18), .92), "rotter": (24, 100, 40, 14, (34, 14), .94), "leech": (22, 130, 42, 14, (54, 17), .92), "hurler": (46, 190, 66, 26, (66, 62), 1.3),
        "shrieker": (24, 130, 42, 14, (28, 16), 1.0), "doorman": (25, 110, 38, 17, (43, 24), 1.0), "grave": (40, 90, 34, 24, (24, 20), 1), "totem": (26, 120, 52, 16, (16, -8), 1)}


def frames(kind):
    n, _, ground, middle = GRID[kind][:4]
    return {name: [figure(c, middle, ground, n) for c in clip] for name, clip in CLIPS[kind]().items()}


def build():
    # added under names sizes.py does not know, so that nothing resizes them
    for kind, (n, cell, ground, middle, tip, k) in GRID.items():
        if kind == "leech":
            continue
        PACK.add("third_" + kind, n, cell + (cell - n) % 2, frames(kind), (tip[0] - middle + n // 2, tip[1] - ground + n))
        it = PACK.kinds["zombie_" + kind] = PACK.kinds.pop("third_" + kind)
        it["info"]["k"] = k
