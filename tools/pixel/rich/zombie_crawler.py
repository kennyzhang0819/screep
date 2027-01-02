"""The Crawler, the horde's boss: the dead sewn together end to end, walking on their arms, its hind half coiled up behind and
its front third reared over the field with two arms that end in blades. Drawn at the size it has in the game like the Hulk
(zombie_hulk.py): every part once, for each step of TURN degrees, and then only moved. See docs/rich-style.md."""
import math
import beasts, core
from core import PACK
from zombie_brush import *

core.RAMPS.update({"zc_flesh": ["#1f141a", "#4b3236", "#7f5d54", "#b08d74", "#d6bb96", "#f3e4c2"]})
FLESH = "zc_flesh"
N, CELL, GROUND, MIDDLE = 99, 293, 130, 72
TURN = 6
#: skin of one torso after the other, from the tail on
SKIN = (FLESH, PALE, BRUISE, FLESH, HIDE, PALE, FLESH, BRUISE, PALE, FLESH, BRUISE, FLESH, PALE, FLESH, BRUISE, PALE, FLESH, BRUISE, FLESH)
SEGS = len(SKIN)
GAP = 15.0  # from one torso to the next
#: the hind half, from the tail's tip: along the back row, round, and forward again before it
COIL = [(84, 89), (68, 86), (50, 88), (34, 88), (18, 91), (9, 99), (14, 107), (30, 109), (48, 107), (64, 106), (78, 103)]
REAR = [(92, 94), (101, 77), (105, 58), (105, 38), (109, 18), (122, 4), (139, 1), (151, 10)]
#: where the wrists of its blades are as it waits
NEAR, FAR = (148, 40), (165, 13)


def turned(deg):
    return TURN * round(deg / TURN)


def small(a):
    return (a + 180) % 360 - 180


def pt(p, a, l):
    return (p[0] + l * math.cos(math.radians(a)), p[1] + l * math.sin(math.radians(a)))


class Spine:
    """The line the torsos are strung on: `at(i)` is the place of the i-th and where it is heading."""

    def __init__(self, front):
        self.p = smooth(COIL + list(front), 8, False)
        self.s = [0.0]
        for a, b in zip(self.p, self.p[1:]):
            self.s.append(self.s[-1] + math.dist(a, b))

    def along(self, s):
        s = max(0.0, s)
        for i in range(1, len(self.s)):
            if self.s[i] >= s:
                a, b, t = self.p[i - 1], self.p[i], (s - self.s[i - 1]) / ((self.s[i] - self.s[i - 1]) or 1)
                return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
        a, b = self.p[-2], self.p[-1]
        d, over = math.dist(a, b) or 1, s - self.s[-1]
        return (b[0] + (b[0] - a[0]) / d * over, b[1] + (b[1] - a[1]) / d * over)

    def at(self, i):
        a, b = self.along(i * GAP - 4), self.along(i * GAP + 4)
        return self.along(i * GAP), math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))


# --- a torso. Its middle is at 0, it is heading right; `back` is it heading left, its spine still up ------

@part
def torso(c, i, deg, back):
    turn = Place((0, 0), deg)
    x = (lambda p: turn((p[0], -p[1]))) if back else turn
    w = (7.5, 9.5, 11, 12, 12.5, 13, 13, 13.5, 14, 14.5, 15, 15, 14.8, 14.4, 13.8, 13, 12, 10.6, 9)[i]
    l, ramp = 16, SKIN[i]
    # shoulders ahead, a waist behind, the belly hanging
    c.flesh(x, [
        ([(-l * .72, -w * .55), (-l * .2, -w * .7), (l * .3, -w * .86), (l * .66, -w * .6), (l * .72, 0), (l * .5, w * .7), (0, w * .82), (-l * .5, w * .55), (-l * .78, 0)], ramp, w * .8, 0),
        ([(-l * .1, -w * .68), (l * .34, -w * .84), (l * .62, -w * .5), (l * .56, w * .1), (l * .1, w * .2), (-l * .2, -w * .2)], ramp, w * .45, 4),
        ([(-l * .5, 0), (0, w * .2), (l * .4, w * .3), (l * .3, w * .76), (-l * .1, w * .82), (-l * .5, w * .5)], ramp, w * .4, 3),
    ], seed=i * 5 + 3, size=2.8, base=2.3 if i < 7 else 2.6)
    k = i % 5
    if k == 1:
        c.ribs(x, [(-l * .42, -w * .1), (l * .3, -w * .16), (l * .3, w * .5), (-l * .3, w * .56)], [[(-l * .24 + q * 3.6, -w * .1), (-l * .3 + q * 3.6, w * .24), (-l * .14 + q * 3.6, w * .54)] for q in range(3)], 1.9, i)
    elif k == 2:
        c.meat(x, [(-l * .4, -w * .3), (l * .1, -w * .36), (l * .3, w * .1), (0, w * .5), (-l * .4, w * .4)], 20, i)
    elif k == 3:
        c.stitch(x, [(-l * .3, -w * .6), (0, -w * .1), (-l * .1, w * .6)], gap=3.2, long=1.6)
        c.sores(x, (l * .3, w * .2), (-l * .36, w * .1))
    elif k == 4:
        c.patch(x, [(-l * .2, -w * .6), (l * .4, -w * .7), (l * .44, 0), (0, w * .1)], SKIN[(i + 2) % SEGS], 0, 1, i)
        c.stitch(x, [(-l * .2, -w * .5), (0, w * .1), (l * .44, 0)], gap=3.2, long=1.4)
    else:
        c.veins(x, [(-l * .4, w * .3), (0, w * .4), (l * .4, w * .16)], [(0, w * .4), (l * .2, w * .7)])
        c.sores(x, (-l * .1, 0), (l * .3, w * .4))
    # the seam to the one behind: raw edges drawn together
    for u, s in ((-l * .7, 1), (-l * .62, 3)):
        c.stroke(x, [(u, -w * .56), (u - 1.6, 0), (u + 1, w * .56)], MEAT, s)
    for v in (-.42, -.06, .3):
        c.stroke(x, [(-l * .9, w * v), (-l * .46, w * v)], SHROUD, 4)
    for q, h in ((-.34, 4), (.06, 5.4), (.44, 4.6)):
        c.spine(x, [(l * q, -w * .62), (l * q - 2.6, -w * .72 - h)], 3.4, 1.2, BONE, 2, 4)


@part
def tail(c):
    """The last one's legs, dragged."""
    x = Place()
    c.flesh(x, [([(-8, -4), (4, -6), (14, -3), (22, 3), (24, 8), (18, 8), (10, 4), (-2, 5)], FLESH, 5, 0)], seed=2, size=2.4)
    c.meat(x, [(2, -4), (10, -3), (10, 2), (3, 2)], 10, 3)
    c.slab(x, [(20, 5), (28, 6), (30, 10), (20, 10)], FLESH, 2)


# --- arms, each part hung down from its joint at 0 ---------------------------------------------------------
#: how long upper and forearm are, how thick, how big the hand: of those it walks on, those that clutch, those with blades
KINDS = {"walk": (12.0, 13.0, 7.6, .8), "clutch": (10.0, 11.0, 5.4, .66), "blade": (19.0, 19.0, 9.0, 0)}


def shape(n, w, prof):
    """Outline of a limb of length n whose widths are w * prof."""
    m = len(prof) - 1
    side = [(w * q / 2, n * k / m) for k, q in enumerate(prof)]
    return [(0, -w * .4)] + side + [(-u, v) for u, v in side[::-1]]


@part
def upper(c, kind, deg, i):
    n, _, w, _ = KINDS[kind]
    x, ramp = Place((0, 0), deg), SKIN[i % SEGS]
    c.flesh(x, [(shape(n + 1.5, w, (1.0, 1.36, 1.2, .74)), ramp, w * .6, 0), ([(-w * .5, 0), (w * .1, -1), (w * .3, n * .4), (0, n * .7), (-w * .5, n * .5)], ramp, w * .3, 2.4)], seed=i * 3 + 1, size=2.3, base=2.6)
    if i % 3 == 0:
        c.meat(x, [(-w * .3, n * .2), (w * .4, n * .14), (w * .4, n * .6), (-w * .1, n * .66)], 95, i, 2.2)
    elif i % 3 == 1:
        c.stitch(x, [(-w * .6, n * .5), (0, n * .4), (w * .6, n * .5)], gap=2.6, long=1.3)
    else:
        c.sores(x, (0, n * .3), (1, n * .7))


@part
def fore(c, kind, deg, i):
    """Drawn from the wrist up, a knob of bone at the elbow."""
    _, n, w, _ = KINDS[kind]
    x, ramp = Place(Place((0, 0), deg)((0, -n)), deg), SKIN[i % SEGS]
    c.flesh(x, [(shape(n, w, (.8, 1.14, .92, .6, .56)), ramp, w * .5, 0)], seed=i * 3 + 2, size=2.3, base=2.6)
    c.crack(x, (w * .1, n * .3), (0, n * .6), (w * .1, n * .9))
    c.slab(x, [(-w * .5, -1.6), (-w * .1, -2.6), (w * .24, -.8), (0, 1.8), (-w * .44, 1.6)], BONE, 3)


@part
def palm(c, kind, deg, i):
    """The wrist at 0, the fingers down and ahead."""
    k = KINDS[kind][3]
    x, ramp = Place((0, 0), deg), SKIN[i % SEGS]
    for a in (128, 100, 74, 46):
        m = pt((0, 0), a, 5 * k); e = pt(m, a - 12, 4 * k)
        c.spine(x, [(0, 0), m, e], 2.9 * k, 1.8 * k, ramp, 2 + (a < 90), 3)
        c.dots(BONE, 4, x(pt(e, a - 20, 1.2)), x(pt(e, a - 20, .2)))
    c.slab(x, [(-3.4 * k, -1), (3.2 * k, -1.4), (3.8 * k, 3 * k), (0, 4.4 * k), (-3.6 * k, 3 * k)], ramp, 3)


@part
def blade(c, deg):
    """What is left of a hand: one bone, ground to an edge, bound on with wire. It points down from 0 and curves ahead."""
    x = Place((0, 0), deg)
    c.slab(x, [(-3.4, -2), (3.4, -2), (4.4, 6), (6.4, 15), (10.4, 24), (15.6, 31), (7.4, 27), (1.4, 19), (-2, 9)], BONE, 3, ((-1, -2), (15, 31)))
    c.stroke(x, [(4, 5), (6.2, 15), (10, 24), (14.6, 30)], BONE, 5)
    c.stroke(x, [(-1, 8), (2, 17), (7, 25)], BONE, 1)
    c.dots(MEAT, 2, x((8, 25)), x((9, 26)), x((11, 28)), x((7, 23)))
    for v in (-.6, 2, 4.4):
        c.stroke(x, [(-3.6, v), (4, v - .6)], IRON, 4 if v < 3 else 2)


def angle(a, b):
    return turned(math.degrees(math.atan2(a[0] - b[0], b[1] - a[1])))


def arm(c, kind, i, sh, w, hand, bend):
    lu, lf = KINDS[kind][:2]
    el = beasts.ik(sh, w, lu, lf, bend)
    d = math.dist(sh, w)
    if d > lu + lf:  # out of reach: the hand comes along
        w = (sh[0] + (w[0] - sh[0]) * (lu + lf) / d, sh[1] + (w[1] - sh[1]) * (lu + lf) / d)
    out = Zed()
    out.stamp(blade(turned(hand)) if kind == "blade" else palm(kind, turned(hand), i), w)
    out.stamp(fore(kind, angle(el, w), i), w)
    out.stamp(upper(kind, angle(sh, el), i), sh)
    return out


# --- the head: small, long, bowed, tan as nobody else's, with the family's eye. Where the neck joins is 0 --------------------------------------------------

@part
def head(c, tilt):
    x = Place((0, 0), tilt)
    c.flesh(x, [
        ([(-9, -5), (-3, -11), (6, -11.6), (14, -8), (20, -2), (21, 4), (17, 8.6), (9, 9), (0, 7), (-8, 6)], FLESH, 8, 0),
        ([(3, -9.6), (12, -8), (18.6, -2.4), (16, .4), (7, -3)], FLESH, 3, 5),
        ([(-1, 0), (7, 0), (9, 5), (3, 7), (-2, 5)], FLESH, 4, 3),
    ], seed=2, size=2.4, base=3.6)
    c.patch(x, [(-7, -6), (-2, -10.4), (5, -10.6), (2, -6), (-3, -3)], BRUISE, 0, .6, 2)
    c.stitch(x, [(-8, 0), (-2, -3), (3, -6), (7, -11)], gap=3, long=1.3)
    # three eyes, the family's in front, and a mouth that somebody has sewn shut
    c.eye(x, (2, -8), "zombie"); c.eye(x, (3.4, -1.6), "zombie")
    c.eye(x, (8.4, -5.4), "zombie_4")  # the family's, under its one dark line
    c.dots(HOLE, 0, x((20, 1)), x((19, 2)))
    c.stroke(x, [(20, 5.4), (14, 5), (9, 4.6)], FLESH, 0)
    for u in (11.5, 16):
        c.stroke(x, [(u, 4), (u - .4, 6.4)], SHROUD, 3)
    # hair, what there is
    for u, l in ((-6, 9), (-3, 12), (0, 8)):
        c.spine(x, [(u, 4), (u - 2, 4 + l * .5), (u - 1, 4 + l)], 1.8, .9, WOOD, 2, 1)


# --- the pose ------------------------------------------------------------------------------------------------

@part
def shed(c, k):
    """One of them, let go: curled as it falls (0), on its hands (1), on its feet (2). It stands on 0."""
    x = Place()
    hip, neck, arms, legs = (((-2, -5), (5, -8), ((8, -3), (4, -2)), ((-6, -1), (2, 0))),
                             ((-5, -7), (4, -9), ((8, 0), (3, 0)), ((-9, 0), (-3, 0))),
                             ((-1, -7), (1, -14), ((8, -11), (6, -8)), ((-4, 0), (2, 0))))[k]
    for foot in legs:
        c.spine(x, [hip, ((hip[0] + foot[0]) / 2 + 1.4, (hip[1] + foot[1]) / 2), foot], 3, 2.4, HIDE, 2, 3)
    c.spine(x, [(neck[0], neck[1] + 1), arms[1]], 2.6, 2, HIDE, 2, 3)
    c.spine(x, [hip, neck], 5, 6, BRUISE, 3, 3)
    c.spine(x, [(neck[0], neck[1] + 1), arms[0]], 2.6, 2, HIDE, 3, 4)
    c.slab(x, [(neck[0] - 2.6, neck[1]), (neck[0] - 2.4, neck[1] - 5), (neck[0] + 1, neck[1] - 6.4), (neck[0] + 4.4, neck[1] - 4.6), (neck[0] + 4.4, neck[1] - .6), (neck[0] + 1, neck[1] + .6)], FRESH, 3)
    c.eye(x, (neck[0] + 2, neck[1] - 4), "zombie")


STAND = dict(shed=None, front=REAR, lift=(), feet=None, near=(*NEAR, 6), far=(*FAR, -18), head=(0, 0, 32), clutch=0.0, t=0.0)


def draw(**pose):
    """`front`: the line of what is reared; `lift(i)`: how far torso i is raised; `feet(i, near)`: how far that hand is ahead of
    its place, and how high; near, far: the wrists of the blades and how they are turned; `clutch`: how far the arms of the
    neck stir."""
    p = dict(STAND, **pose)
    line = Spine(p["front"])
    lift = p["lift"] or (lambda i: 0)
    feet = p["feet"] or (lambda i, near: (0, 0))
    S = []
    for i in range(SEGS):
        (u, v), a = line.at(i)
        S.append(((u, v - lift(i)), a))
    c = Zed()
    last = SEGS - 1

    def walks(i):
        return i < 11

    def limb(i, near):
        (u, v), a = S[i]
        left = abs(small(a)) > 100
        sh = (u + (-2 if left else 2), v + (5 if near else 1))
        if walks(i):
            f, h = feet(i, near)
            row = v + lift(i) + (22 if near else 17)  # the ground under it: farther is higher
            return arm(c, "walk", i + (0 if near else 7), sh, (u + (-5 if left else 6) + (0 if near else 5) + (-f if left else f), row - h), (30 if left else -10) - 4 * h * (-1 if left else 1), 1 if left else -1)
        k = p["clutch"] * math.sin(i * 2.1 + (0 if near else 2))
        w = pt(sh, a + 40 + 8 * k, 15 + k)
        return arm(c, "clutch", i + (0 if near else 7), sh, w, a - 40 + 10 * k, 1)

    order = sorted(range(SEGS), key=lambda i: (i > 6, i))  # the back row lies behind the front one
    # the far blade is behind it all
    (u, v), a = S[last - 1]
    c.stamp(arm(c, "blade", 5, pt((u, v), a - 40, 5), p["far"][:2], p["far"][2], -1).dimmer())
    for row in (order[:7], order[7:]):
        for i in row:
            if 0 < i < last:
                c.stamp(limb(i, False).dimmer())
        if row[0] == 0:
            q, a = S[0]
            c.stamp(tail(), (q[0] + 4, q[1] + 1))
        near = Zed()
        for i in row:
            q, a = S[i]
            left = abs(small(a)) > 100
            if i == last:
                continue
            c.stamp(torso(i, turned(a), left), q)
        for i in row:
            if 0 < i < last:
                near.stamp(limb(i, True))
        c.stamp(near)
    q, a = S[last]
    h = p["head"]
    c.stamp(torso(last, turned(a), False), q)
    c.stamp(head(turned(h[2])), (q[0] + 6 + h[0], q[1] + 1 + h[1]))
    (u, v), a = S[last - 1]
    c.stamp(arm(c, "blade", 0, pt((u, v), a + 70, 7), p["near"][:2], p["near"][2], -1))
    if p["shed"]:
        k, u, v = p["shed"]
        c.stamp(shed(k), (u, v))
    return figure(c, MIDDLE, GROUND, N)


BACK = [(89, 93), (94, 75), (94, 55), (92, 35), (95, 15), (107, 1), (125, 0), (138, 9)]
COCKED = [(87, 92), (88, 73), (84, 53), (81, 33), (82, 13), (93, -4), (111, -9), (127, -2)]
OVER = [(93, 92), (101, 74), (105, 54), (108, 34), (118, 16), (135, 9), (153, 13), (166, 24)]
STRUCK = [(95, 92), (106, 78), (118, 65), (131, 55), (146, 51), (160, 57), (170, 69), (176, 83)]


def between(a, b, k):
    return [(p[0] + (q[0] - p[0]) * k, p[1] + (q[1] - p[1]) * k) for p, q in zip(a, b)]


def breath(k, much=1.5):
    """One torso swells after the other, from the tail to the head."""
    return lambda i: round(much * max(0.0, math.sin(2 * math.pi * (k - i * .13))))


def sway(front, dx, dy=0.0):
    """The rear leans, the more the higher it is."""
    n = len(front) - 1
    return [(u + dx * (i / n) ** 1.4, v + dy * (i / n)) for i, (u, v) in enumerate(front)]


def idle(i, n=8):
    k = i / n
    u = wave(k)
    return draw(front=sway(REAR, 2.2 * u, 1.2 * wave(k, .2)), lift=breath(k), near=(NEAR[0] + 2.4 * u, NEAR[1] + 1.6 * wave(k, .25), 6 + 6 * wave(k, .1)), far=(FAR[0] + 2.4 * u, FAR[1] + 1.6 * wave(k, .4), -18), clutch=2 * wave(k, .3), t=k)


def walk(i, n=12):
    """The step runs through it from the tail to the front, hand after hand, and the body rides on it."""
    k = i / n

    def feet(j, near):
        a = (k - j * .17 + (0 if near else .5)) % 1.0
        if a < .62:
            return 5 * (1 - 2 * a / .62), 0
        q = (a - .62) / .38
        return -5 * math.cos(math.pi * q), 5 * math.sin(math.pi * q)
    u = wave(k * 2)
    return draw(front=sway(REAR, 3 + 2 * u, 2 * wave(k * 2, .2)), lift=breath(k, 2.4), feet=feet, near=(NEAR[0] + 3 + 3 * u, NEAR[1] + 1 + 2 * wave(k * 2, .3), 6 + 6 * wave(k, .2)), far=(FAR[0] + 3 + 3 * u, FAR[1] + 1 + 2 * wave(k * 2, .5), -18), clutch=4 * wave(k), t=k)


def frames():
    """It draws itself up and back, blades over its head, and comes down on whoever stands before it."""
    S = 8  # the torso that lets one go
    heave = (1, 3, 5, 4, 2, 1, 0, 0)
    falls = (None, None, (0, 62, 121), (0, 64, 128), (1, 67, 129), (1, 71, 129), (2, 76, 129), (2, 80, 129))
    return {
        "idle": [idle(i) for i in range(8)],
        "walk": [walk(i) for i in range(12)],
        "wind": [
            draw(front=BACK, near=(134, 32, 6), far=(149, 12, -30), head=(0, 0, 26), clutch=4),
            draw(front=between(BACK, COCKED, .7), near=(127, -26, -126), far=(140, -24, -120), head=(0, 0, 20), clutch=-6, lift=breath(.3)),
            draw(front=COCKED, near=(111, -28, -150), far=(127, -27, -144), head=(0, 0, 14), clutch=-10, lift=breath(.5)),
        ],
        "hit": [
            draw(front=OVER, near=(172, -4, -102), far=(182, 3, -96), head=(0, 0, 38), clutch=8),
            draw(front=STRUCK, near=(176, 98, -6), far=(190, 91, -18), head=(-4, -5, 62), clutch=10, lift=breath(.7, 2.4)),
            draw(front=sway(STRUCK, -1, -2), near=(175, 95, -6), far=(189, 88, -18), head=(-4, -5, 62), clutch=6, lift=breath(.8, 2)),
        ],
        "rest": [
            draw(front=between(STRUCK, REAR, .3), near=(168, 80, 0), far=(182, 66, -18), head=(-3, -3, 50), clutch=4),
            draw(front=between(STRUCK, REAR, .65), near=(157, 57, 0), far=(172, 37, -18), head=(-1, -1, 42), clutch=2),
            draw(front=between(STRUCK, REAR, .9), near=(151, 45, 6), far=(167, 20, -18), head=(0, 0, 32)),
        ],
        # it stands up to its full height, then drives both blades into the ground and leans on them
        "cast": [
            draw(front=between(BACK, COCKED, .5), near=(130, -14, -100), far=(144, -14, -100), head=(0, 0, 22), clutch=-4, lift=breath(.1)),
            draw(front=COCKED, near=(111, -28, -150), far=(127, -27, -144), head=(0, 0, 14), clutch=-10, lift=breath(.3)),
            draw(front=sway(COCKED, -4, -3), near=(104, -32, -162), far=(121, -32, -156), head=(0, 0, 8), clutch=-14, lift=breath(.5, 2.4)),
            draw(front=sway(COCKED, -5, -4), near=(103, -33, -168), far=(120, -33, -162), head=(0, 0, 8), clutch=-16, lift=breath(.6, 2.4)),
            draw(front=sway(STRUCK, 2, 4), near=(176, 104, 6), far=(190, 97, 0), head=(-4, -5, 62), clutch=12, lift=breath(.7, 3)),
            draw(front=sway(STRUCK, 1, 5), near=(176, 105, 6), far=(190, 98, 0), head=(-4, -5, 62), clutch=14, lift=breath(.9, 3)),
            draw(front=sway(STRUCK, 1, 4), near=(176, 105, 6), far=(190, 98, 0), head=(-4, -5, 62), clutch=10, lift=breath(1.1, 2.4)),
            draw(front=between(STRUCK, REAR, .15), near=(173, 92, 0), far=(187, 84, -6), head=(-3, -4, 56), clutch=6, lift=breath(1.3)),
        ],
        # one torso heaves, and something that was sewn into it falls out and gets up; the body stays whole
        "call": [draw(front=sway(REAR, -2 * math.sin(math.pi * i / 7)), lift=lambda j, h=heave[i]: round(h * max(0, 1 - abs(j - S) * .4)), shed=falls[i], clutch=5 * wave(i / 8), near=(NEAR[0] - 1, NEAR[1] - 1, 6), far=(FAR[0] - 1, FAR[1] - 1, -18), t=i / 8) for i in range(8)],
    }


def build():
    # added under a name sizes.py does not know, so that nothing resizes it; the tip is where its blow lands
    PACK.add("procession", N, CELL, frames(), (172 - MIDDLE + N // 2, N - 3))
    it = PACK.kinds["crawler"] = PACK.kinds.pop("procession")
    it["info"]["k"] = 1.5  # its gait is that of a giant
