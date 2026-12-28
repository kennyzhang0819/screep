"""The Dragon: an old war-dragon in black iron, crimson scutes, torn and patched wings, a furnace in its throat.
Drawn at its final size. See docs/rich-style.md and beast_dragon_forms.py."""
import functools, math
import core
from core import PACK, Fig, INK, rnd
from PIL import Image
from beast_dragon_forms import *

core.RAMPS.update({
    "drake_hide":  ["#23080f", "#5a1220", "#962330", "#cf4034", "#f5764a", "#ffc58e"],
    "drake_web":   ["#260a14", "#4a1220", "#7a1f26", "#b33c26", "#e07030", "#ffbe62"],
    "drake_iron":  ["#121019", "#2a2733", "#454152", "#6b6675", "#a39ca3", "#e2d9d0"],
    "drake_belly": ["#1f0d12", "#3f1d1c", "#653329", "#8f5136", "#bd7a4c", "#e9b57a"],
    "drake_bone":  ["#33202a", "#77564f", "#b18e74", "#dcc59f", "#f6e9c9", "#fffdf2"],
    "drake_fire":  ["#4a0d10", "#a3200f", "#ea4a10", "#ff8a1c", "#ffd048", "#fff8c8"],
})
HIDE, WEB, IRON, BELLY, BN, FIRE = "drake_hide", "drake_web", "drake_iron", "drake_belly", "drake_bone", "drake_fire"
N, CELL, GROWN = 76, 218, 1.4
AIMS = (-60, -30, 0, 30, 60)
BEATS = 12  # frames of a wing beat


def flesh(base=2.6, k=2.0):
    return lambda p: (HIDE, base + k * p.b)


def part(fn):
    """A piece drawn once for each pose it is asked for, as pixels to be moved about whole."""
    @functools.lru_cache(None)
    def made(*a, **kw):
        f = Fig()
        fn(f, *a, **kw)
        return dict(f._px)
    return made


# --- wings ---

REST = dict(root=(72, 66), arm=(-138, 26.9), fore=(-74, 29.1), fan=((-105.5, 37.4, -.05), (-138.6, 45.3, -.1), (-167.5, 55.3, -.12), (-193.2, 60.6, -.14)))
FAR = dict(root=(84, 64), arm=(-61, 20.6), fore=(-113, 26.0), fan=((-56, 43.3, .06), (-84, 38.2, -.02), (-123, 33.3, -.06), (-164, 29.1, -.06)))
# How far each joint is turned from there, through a beat: upper arm, forearm, fingers, and how far the fan is open.
STROKE = [(8, 6, 8, 1.0), (0, 0, 0, 1.0), (-14, -26, -10, 1.03), (-30, -58, -30, 1.05), (-44, -84, -54, 1.03), (-52, -98, -74, .96),
          (-50, -88, -84, .82), (-42, -64, -80, .66), (-28, -36, -62, .56), (-12, -10, -38, .58), (2, 8, -14, .72), (8, 12, 2, .88)]


def limb(w, arm, fore, fan, open_):
    """The joints of a wing whose bones keep their lengths."""
    elbow = polar(w["root"], arm, w["arm"][1])
    wrist = polar(elbow, fore, w["fore"][1])
    lead = w["fan"][0][0] + fan
    return elbow, wrist, [(polar(wrist, lead + (d - w["fan"][0][0]) * open_, L), b) for d, L, b in w["fan"]]


@part
def wing(f, arm, fore, fan, open_, far=False):
    w = FAR if far else REST
    root, rear, dim = w["root"], (62, 66) if far else (36, 86), 1 if far else 0
    elbow, wrist, tips = limb(w, w["arm"][0] + arm, w["fore"][0] + fore, fan, open_)
    elbow0, wrist0, tips0 = limb(w, w["arm"][0], w["fore"][0], 0, 1.0)
    fingers = [bez(wrist, bow(wrist, t, b), t) for t, b in tips]
    fingers0 = [bez(wrist0, bow(wrist0, t, b), t) for t, b in tips0]
    P = lambda pts: [place(p) for p in pts]
    hub = place(wrist)
    for i, a in enumerate(fingers):
        last = i == 3
        if last:
            next_ = [mix(rear, root, k / 8) for k in range(9)]
            rim = bez(a[-1], mix(mix(a[-1], rear, .55), mix(wrist, elbow, .5), .34), rear, 14)
            area = fill(P(a + rim[1:] + [root, elbow]))
        else:
            next_ = fingers[i + 1]
            rim = bez(a[-1], mix(mix(a[-1], next_[-1], .5), wrist, .24), next_[-1], 12)
            area = fill(P(a + rim[1:-1] + next_[::-1]))
        # tatters: slits that run in from the rim along the folds
        for m, j in enumerate((3, 5, 8, 10)):
            if j < len(rim) - 1 and rnd(i, m, 21 + dim) > 0.35:
                p, h = rim[j], wrist
                D = math.hypot(p[0] - h[0], p[1] - h[1])
                o, side = mix(p, h, -3 / D), (-(p[1] - h[1]) / D, (p[0] - h[0]) / D)
                area -= fill(P([add(o, side, 2.4), mix(p, h, (3 + 7 * rnd(i, m, 5)) / D), add(o, side, -1.8)]))
        a, next_, rim = P(a), P(next_), P(rim)
        size, folds, cells = math.hypot(a[-1][0] - hub[0], a[-1][1] - hub[1]), 6 if last else 3, {}
        for x, y in area:
            da = min(math.hypot(x - q[0], y - q[1]) for q in a)
            dn = min(math.hypot(x - q[0], y - q[1]) for q in next_)
            k, u = da / (da + dn + 0.01), math.hypot(x - hub[0], y - hub[1]) / size
            tongue = rnd(int(k * folds), i, 3 + dim) * 0.28
            s = 3.2 - 2.0 * k + (1.0 if u > 0.66 + tongue else 0.0) - (0.9 if u < 0.30 + tongue * 0.6 else 0.0)
            if u > 0.22 and k * folds % 1.0 < 1.1 / max(1.2, (da + dn) / folds) and da > 1.5 and dn > 1.5:
                s -= 1.0
            s = max(1, min(5 - dim * 2, int(round(s - 1.3 * dim))))
            if not far and any(q not in area for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))) and min(math.hypot(x - q[0], y - q[1]) for q in rim) < 1.6:
                s = 4 if rnd(int(k * 40), i, 8) > 0.35 else 3
            cells[x, y] = (WEB, s)
        lay(f, cells, None)
    if not far:
        # a leather patch that rides under the last finger, and a hole burnt through between the middle two
        d = heading(wrist, tips[3][0])
        spot = lambda along, across: add(polar(wrist, d, along), polar((0, 0), d - 90, across))
        gap = heading(wrist, tips[1][0]), heading(wrist, tips[2][0])
        x, y = at(polar(wrist, gap[1] + ((gap[0] - gap[1] + 180) % 360 - 180) / 2, 29))
        f.cut(*[(x + i, y + j) for i, j in ((0, -2), (-1, -1), (0, -1), (1, -1), (-2, 0), (-1, 0), (0, 0), (1, 0), (2, 0), (-1, 1), (0, 1), (1, 1), (2, 1), (0, 2), (1, 2))])
        x, y = at(spot(20, 9))
        lay(f, {(x + i - 4, y + j - 4): ("leather", 4 if j < 1 else 2 if j > 7 else 3) for j in range(9) for i in range(9) if 0 < i + j < 16 and (i, j) not in ((0, 8), (8, 0))}, "hard")
        f.dot(BN, 4, *[(x + i, y + j) for i, j in ((-3, -4), (0, -4), (3, -4), (-3, 4), (0, 4), (3, 4), (-4, -2), (-4, 1), (4, -1), (4, 2))])
    for a, a0, (_, _, b) in zip(fingers, fingers0, w["fan"]):
        def shade(p):
            knuckle = min(abs(p.u - .36), abs(p.u - .68))
            return (HIDE if p.u < .5 else BN, 2.6 + 1.8 * p.b + (.9 if knuckle < .03 else -.6 if knuckle < .06 else 0) + (.5 if p.u > .5 else 0) - dim * 1.2)
        sweep(f, a[::6], lambda u: (2.1 if abs(u - .36) < .035 or abs(u - .68) < .035 else 1.5) * (1 - u * .75) + .25, shade, rest=a0[::6])
        shard(f, a[-1], heading(a[-4], a[-1]), 5, 2.6, BN, 3.6 - dim, 0, None, lay_=heading(a0[-4], a0[-1]))
    arm_ = Fig()
    now, was = (root, elbow, wrist), (root, elbow0, wrist0)
    bones = lambda j: ([j[0], mix(j[0], j[1], .5), j[1]], [mix(j[0], j[1], .5), j[1], mix(j[1], j[2], .5), j[2]])
    (up, low), (up0, low0) = bones(now), bones(was)
    sweep(arm_, up, (7.5, 6.4, 3.0), flesh(2.3 - dim), rest=up0)
    sweep(arm_, low, (1.5, 4.4, 3.6, 2.4), flesh(2.7 - dim), rest=low0)
    back = lambda j: [add(j[0], sub(j[0], j[1]), .2)] + bones(j)[0]
    shingle(arm_, back(now), (6, 7.5, 6.4, 3.5), (12, 12, 10, 7), (9, 9, 8, 5), HIDE, u1=.95, base=2.8 - dim, over=0, seed=9, rest=back(was))

    def cuff(p):  # iron on the forearm, a gold band at each end and one between
        if .18 < p.u < .8:
            gold = min(p.u - .18, .8 - p.u, abs(p.u - .49)) * 26 < 1
            return ("gold", 3 - 1.4 * dim + 1.4 * p.b) if gold else (IRON, 2.7 - dim + (2.4 - dim) * p.b)
    sweep(arm_, [elbow, mix(elbow, wrist, .5), wrist], (3.8, 3.5, 3.0) if far else (5.6, 4.6, 3.6), cuff, "hard", rest=[elbow0, mix(elbow0, wrist0, .5), wrist0])
    arm_.dot(IRON, 5 - dim, at(mix(elbow, wrist, .36)), at(mix(elbow, wrist, .66)))
    lay(f, dict(arm_._px), "hard")
    d, d0 = heading(elbow, wrist), heading(elbow0, wrist0)
    horn(f, wrist, d + 30, 13, 5.5, BN, 3.6 - dim, .35, lay_=d0 + 30)
    horn(f, add(wrist, (1, 2)), d + 85, 8, 4, BN, 3.2 - dim, .3, lay_=d0 + 85)


def beat(k, much=1.0):
    """A wing's pose at frame `k` of a beat; `much` less than 1 holds it up and shortens the stroke."""
    a, b, c, o = STROKE[int(k) % BEATS]
    return (round(a * much), round(b * much), round(c * much), round(1 + (o - 1) * much, 2))


def far_beat(k, much=1.0):
    """The far wing makes the same stroke; seen past the body it folds in behind it."""
    a, b, c, o = beat(k, much)
    return (a, round(b * .85), c, o, True)


# --- body ---

TAIL = [(46, 92), (32, 104), (16, 106), (4, 97), (6, 82)]


@part
def tail(f, wave, straight=0):
    """`wave` 0..5: how far the swell of the last beat has run down it."""
    pts = []
    for i, (x, y) in enumerate(TAIL):
        s = math.sin(2 * math.pi * (wave / 6.0 - i * .13))
        pts.append((x - straight * i + (.5 * i * s if i > 2 else 0), y + (0, .6, 1.8, 3.0, 4.2)[i] * s + straight * i * .9))
    wide = (11, 8.5, 6, 4, 2.4)
    ln, was = spline(pts, 20), spline(TAIL, 20)
    arc = lengths(was)
    for i in range(8, -1, -1):  # black iron down its back
        j = min(range(len(arc)), key=lambda q: abs(arc[q] - arc[-1] * (.16 + i * .08)))
        (tx, ty), (ox, oy), u = tangent(ln, j), tangent(was, j), j / len(arc)
        d, d0 = math.degrees(math.atan2(ty, tx)), math.degrees(math.atan2(oy, ox))
        L = (15 - 7 * u) * (1 if i % 2 else .74)
        shard(f, polar(ln[j], d + 90, 8 - 5.5 * u), d + 58, L, L * .62, IRON, 3.2, .1, "hard", lay_=d0 + 58)
    sweep(f, pts, wide, lambda p: (BELLY, 2.7 + 1.6 * p.b + (-1.2 if p.s % 5 < 1 else .5 if p.s % 5 < 2 else 0)) if p.v < -.45 else (HIDE, 2.5 + 2 * p.b), rest=TAIL)
    shingle(f, pts, wide, (13, 11, 9, 7), (10, 8.5, 7, 5), HIDE, -.3, .85, u1=.92, seed=2, rest=TAIL)
    # an iron cap and its cluster of bone, one stiff thing
    x, y = at(pts[-1])
    lay(f, {(x + a, y + b): c for (a, b), c in club().items()}, "hard")


@part
def club(f):
    sweep(f, [(-2, 9), (0, 0)], (3.9, 3.7), lambda p: ("gold", 3 + 1.6 * p.b) if p.u < .2 else (IRON, 2.7 + 2 * p.b), "hard", cap=False)
    for d, L in ((-165, 10), (-15, 9), (-52, 14), (-88, 19), (-125, 14)):
        shard(f, (0, 0), d, L, 5.4, BN, 3.2, .12, "hard")


def shin(f, pts, rad, tilt, dark, toes, L):
    """The leg below its knee, swung as one piece."""
    knee, hock, toe = pts
    with turned(tilt, knee):
        for a in toes[::-1]:
            q = polar(toe, a, L * .6)
            sweep(f, [toe, bow(toe, q, -.2), q], (2.0, 1.7, 1.3), flesh(2.6 - dark))
            horn(f, q, a + 12, L * .85, 3.4, BN, 3.6 - dark, .35)
        shard(f, add(hock, (-1, 0)), heading(knee, hock) + 25, 8, 3.6, BN, 3 - dark, -.2, "hard")
        sweep(f, [knee, mix(knee, hock, .45), hock, toe], (rad[0], rad[1] * 1.3, rad[1] * .8, rad[1] * .8), flesh(2.4 - dark))
        shingle(f, [knee, hock, toe], (rad[1] * 1.2, rad[1], rad[1]), 7, 5.5, HIDE, -.7, .7, u0=.1, u1=.95, base=2.5 - dark, over=0, seed=4)


def thigh(f, hip, knee, r0, r1, dark):
    pts, wide = [hip, bow(hip, knee, .10), knee], (r0, r0 * .92, r1)
    sweep(f, pts, wide, flesh(2.6 - dark))
    shingle(f, [add(hip, sub(hip, knee), .3)] + pts, (r0 * .8,) + wide, (14, 13, 11, 8), (11, 10, 8, 6), HIDE, -.95, .95, u1=.95, base=2.8 - dark, seed=6, step=.5)


@part
def far_legs(f, tilt):
    for hip, knee, hock, toe, r, toes, L in (((56, 92), (70, 101), (62, 113), (70, 119), (9, 5.4, 3), (5, 42, 78), 9), ((90, 80), (95, 91), (101, 95), (106, 95), (6, 4, 2.6), (5, 42, 78), 8)):
        g = Fig()
        shin(g, (knee, hock, toe), r[1:], tilt, 1, toes, L)
        thigh(g, hip, knee, r[0], r[1], 1)
        lay(f, dict(g._px), "hard")


@part
def hind_shin(f, tilt):
    shin(f, ((62, 105), (51, 116), (58, 124)), (6, 3.6), tilt, 0, (5, 42, 78), 9)


@part
def fore_shin(f, tilt):
    shin(f, ((81, 96), (91, 101), (96, 102)), (4.6, 2.9), tilt, 0, (5, 42, 78), 8)


@part
def hind_thigh(f):
    hip, knee = (46, 95), (62, 105)
    thigh(f, hip, knee, 12, 6, 0)

    def cuisse(p):  # three lames wrapped over the front of it, strapped on behind
        if p.v > .62:
            return None
        if p.v > .34:
            return ("leather", 2.6 + 1.5 * p.b) if .50 < p.u < .60 else None
        q = p.u + .10 * (1 - (p.v + .3) ** 2)  # their lower edges bulge toward the knee
        if .30 < q < .98:
            e = (q - .30) / .68 * 3 % 1
            return ("gold", 3.2 + 1.6 * p.b) if e > .76 or p.v > .24 else (IRON, 2.3 + 1.9 * p.b + (.8 if e < .2 else 0))
    sweep(f, [hip, bow(hip, knee, .10), knee], (13, 12.2, 7.6), cuisse, "hard")
    f.dot(IRON, 5, at((57, 95)), at((62, 98)))
    horn(f, (66, 103), -8, 9, 5, BN, 3.4, -.25)


@part
def trunk(f):
    pts, wide = [(36, 96), (52, 90), (68, 80), (84, 72)], (8, 14, 16, 17, 12)

    def torso(p):
        if p.v > .38:
            s = (p.s + (p.v - .38) * 6) % 6.5
            if s < 1.2:
                return (FIRE, 2) if .5 < p.v < .92 else (BELLY, 1)
            return (BELLY, 2.4 + 1.5 * p.b + (.9 if s < 2.4 else -.6 if s > 5.4 else 0))
        return (HIDE, 2.5 + 1.9 * p.b)
    sweep(f, pts, wide, torso)
    shingle(f, pts, wide, 12, 10, HIDE, -.9, .28, -1, .1, .95, seed=5, over=0)


@part
def saddle(f):
    for i, (x, y, L) in enumerate(((46, 84, 17), (55, 79, 19), (64, 73, 21), (75, 67, 22))):
        shard(f, (x + 7, y + 5), 206 + i * 5, L + 2, 13, "gold", 2.8, .2, "hard")
        shard(f, (x + 7, y + 5), 206 + i * 5, L, 10.5, IRON, 3, .2, None)


@part
def pauldron(f):
    thigh(f, (80, 82), (81, 96), 8, 4.6, 0)
    for (x, y), k in (((84, 93), .62), ((82, 87), .8), ((79, 80), 1.0)):
        S = lambda *p: [(x + a * k, y + b * k) for a, b in p]
        slab(f, S((-10, -6), (-4, -11), (5, -10), (11, -4), (9, 4), (3, 6), (0, 10), (-3, 6), (-8, 3)), IRON, 2.9, "hard", edge="gold")
        slab(f, S((-8, 2), (-3, 5), (-2, -4), (-8, -4)), IRON, 2, None, False)
    for p in ((72, 84), (86, 74), (87, 82), (80, 71)):
        x, y = at(p)
        f.dot(IRON, 5, (x, y)); f.dot(IRON, 1, (x, y + 1))
    for a, b in (((82, 75), (78, 82)), ((84, 78), (81, 84))):  # old cuts in the plate
        scratch(f, a, b, IRON, 1); scratch(f, add(a, (1.2, 0)), add(b, (1.2, 0)), IRON, 4)
    x, y = at((74, 73))
    f.g(x, y, [" kll ", "kccdl", "kbcel", "jabcl", " jkk "], "beast_amber", FIRE, "bone", "gold", rim=True)


# --- neck and head ---

NECK = [(80, 73), (93, 64), (99, 52), (97, 41), (102, 35)]
# The bend of the neck for each way it looks; its last point is the joint of the head.
BENDS = {"idle": NECK, "fly": [(80, 73), (94, 65), (101, 54), (102, 44), (108, 39)],
         # to burn what stands below it lowers its head over it
         -60: [(80, 73), (93, 65), (100, 55), (98, 44), (100, 36)], -30: [(80, 73), (93, 64), (102, 55), (103, 46), (107, 42)],
         0: [(80, 73), (93, 61), (102, 53), (110, 52), (114, 57)], 30: [(80, 73), (93, 61), (102, 55), (110, 58), (112, 67)],
         60: [(80, 73), (93, 62), (101, 58), (107, 63), (107, 72)]}


@part
def neck(f, bend, heat=0):
    """`heat` 0 at rest, 1 to 4 while it burns: a swell of fire that climbs the throat behind its plates."""
    pts, wide = BENDS[bend], (16, 12, 8.8, 7.2, 6.6)

    def throat(p):
        if p.v < .1:
            return (HIDE, 2.5 + 2 * p.b)
        s = p.s + (p.v - .1) * 4
        if p.v < .24:
            return (BELLY, 1)
        if s % 6.2 < 2:
            if not heat:
                return (FIRE, 3 if p.v < .62 and s % 6.2 < 1 else 2)
            swell = (int(s // 6.2) + 4 - heat) % 4 == 0
            return (FIRE, (5 if swell else 4) if p.v < .7 and s % 6.2 < 1.1 else 4 if swell else 3)
        return (BELLY, 2.2 + 1.5 * p.b + (.8 if s % 6.2 < 3 else -.6 if s % 6.2 > 5.3 else 0))
    sweep(f, pts, wide, throat, rest=NECK)
    shingle(f, pts, wide, (13, 12, 10, 8), (10, 9, 8, 6.5), HIDE, -.85, 0, -1, .05, 1.0, base=2.8, seed=7, rest=NECK)


@part
def head(f, deg, gape=0):
    """Its joint at (0, 0): a long wedge of a skull under an iron brow, turned `deg` and opened `gape` degrees."""
    with turned(deg, (0, 0)):
        up, lo = -gape * .5, gape * .5

        def hinge(pts, d):
            c, s = math.cos(math.radians(d)), math.sin(math.radians(d))
            return [(3 + (x - 3) * c - (y - 3) * s, 3 + (x - 3) * s + (y - 3) * c) for x, y in pts]
        J, U = lambda *p: hinge(p, lo), lambda *p: hinge(p, up)
        hornlike = dict(ramp=BN, rings=True)
        horn(f, (6, -7), 214, 24, 5.5, tone=2, bend=.5, **hornlike)
        if gape:
            slab(f, U((-1, 0), (21, 2)) + [(16, 5)] + J((20, 4), (-1, 6)), HIDE, 1, None, False)
            slab(f, U((0, 1), (17, 2.5)) + [(13, 5)] + J((15, 4), (0, 5)), FIRE, 3, None, False)
            slab(f, U((0, 2), (12, 3)) + [(10, 5)] + J((10, 4), (0, 4)), FIRE, 4, None, False)
            slab(f, [(2, 2), (8, 3), (9, 6), (3, 7)], FIRE, 5, None, False)
        # lower jaw
        slab(f, J((-4, 0), (6, 3), (14, 4.5), (22, 3), (24, 4.5), (21, 8), (13, 9.5), (4, 9), (-3, 7)), HIDE, 2.6, "hard")
        slab(f, J((2, 6), (12, 7), (22, 5.5), (20, 8), (12, 9.6), (4, 9.4)), BELLY, 3.4, "one")
        horn(f, J((19, 8))[0], 118 + lo, 6, 3.4, BN, 3, -.2)
        for x, L in ((21, 5), (17, 3)):
            shard(f, J((x, 4))[0], -78 + lo, L, 2.8, BN, 4, 0, "hard")
        # skull, muzzle, cheek, furrows
        slab(f, U((-6, 3), (-6, -4), (-1, -9), (7, -9), (13, -6), (20, -5), (26, -4), (29, -1), (28, 3), (22, 2), (14, 3), (7, 6), (1, 7)), HIDE, 2.7, "hard")
        slab(f, U((9, -5), (20, -4), (27, -3), (28, 1), (21, 0), (13, 1), (8, 3)), HIDE, 4, "one", dark=2)
        slab(f, U((-5, 3), (-4, -1), (2, -1), (7, 2), (3, 6)), HIDE, 3)
        for x in (13, 17):
            scratch(f, *U((x, -4), (x - 2, 0)), HIDE, 2)
        # beak plate, iron brow with a gold edge
        slab(f, U((21, -5), (24, -9), (27, -6), (30, -2), (28, 1), (24, -2)), BN, 3.4, "hard")
        f.ink(INK, at(U((26, 1))[0]))
        slab(f, U((-3, -11), (5, -12), (13, -8), (21, -7), (22, -5), (13, -5), (9, -3), (2, -5), (-5, -5)), IRON, 3, "hard", edge="gold")
        shard(f, U((13, -7))[0], 262 + up * .5, 7, 4.5, IRON, 3.4, -.2, "hard")
        f.dot(IRON, 5, at(U((0, -8))[0]), at(U((5, -8))[0]))
        for x, L in ((25, 7), (21, 4), (17, 5), (13, 3)):
            shard(f, U((x, 1.5))[0], 90 + up * .5, L, 3, BN, 4, 0, "hard")
        # cheek frill and the great horn with its ring
        for a, d, L in (((-3, 6), 142, 9), ((-4, 3), 162, 12), ((-4, -2), 182, 14)):
            shard(f, a, d, L, 5, BN, 3, .2, "hard")
        horn(f, (0, -8), 204, 29, 7.5, tone=3.2, bend=.5, **hornlike)
        sweep(f, [polar((0, -8), 210, 6), polar((0, -8), 212, 8)], (4.4, 4.2), lambda p: ("gold", 3.2 + 2 * p.b), "hard", cap=False)
        # the eye: a slit of four pixels along the head, dark round it, whatever its tilt
        x, y = at(U((6, -.5))[0])
        c, s = math.cos(math.radians(deg + up)), math.sin(math.radians(deg + up))
        c, s = c / max(abs(c), abs(s)), s / max(abs(c), abs(s))
        slit = [(round(x + i * c), round(y + i * s)) for i in (-1, 0, 1, 2)]
        f.ink(INK, *{(a + i, b + j) for a, b in slit for i in (-1, 0, 1) for j in (-1, 0, 1)} - set(slit))
        for q, step in zip(slit, (3, 4, 5, 4)):
            f.dot("beast_amber", step, q)


def draw(k, bend="idle", gape=0, heat=0, much=1.0, d=(0, 0), nod=None, legs=0, stiff=False, straight=0):
    """One frame. `k` is the frame of the wing beat; the body rides it, the rest trails behind."""
    f, t = Fig(), k / BEATS
    lift = lambda late: round(3 * much * math.cos(2 * math.pi * (t - .04 - late)))
    dx, dy = d[0], d[1] + lift(0)

    def put(px, x=0, y=0, line="hard"):
        lay(f, {(a + dx + x, b + dy + y): c for (a, b), c in px.items()}, (lambda a, b: line(a - dx, b - dy)) if callable(line) else line)
    near, far = beat(k, much), far_beat(k, much)
    swing = legs + (0 if stiff else round(1.4 * math.sin(2 * math.pi * (t - .18))) * 7)
    put(wing(*far))
    put(tail(int(k / BEATS * 6 + .001) % 6, straight))
    put(far_legs(swing))
    put(trunk())
    put(neck(bend, heat))
    put(saddle())
    put(hind_shin(swing))
    put(hind_thigh(), line=lambda x, y: "hard" if y > 90 * K else "one")
    put(fore_shin(swing))
    put(pauldron(), line=lambda x, y: "hard" if y > 70 * K else "one")
    put(wing(*near))
    deg = 3 if bend == "idle" else 7 if bend == "fly" else round(bend * .65) + 12  # it hovers: whatever it burns is lower than it
    x, y = at(BENDS[bend][-1])
    nx, ny = nod or (0, max(-1, min(1, lift(.12) - lift(0))))
    put(head(deg, gape), x + nx, y + ny)
    a = math.radians(deg)
    mouth = (x + nx + dx + (20 * math.cos(a) - 4 * math.sin(a)) * K, y + ny + dy + (20 * math.sin(a) + 4 * math.cos(a)) * K)
    return f, mouth


SHIFT = (-17, -39)  # from the drawing's ground to the canvas


def build():
    A = {"idle": [draw(k) for k in range(BEATS)],
         "walk": [draw(k, "fly", legs=14, straight=2) for k in range(BEATS)],
         "hit": [draw(0, -30, 14, 1, d=(-4, 0), legs=7, stiff=True), draw(1, 0, 46, 2, d=(-1, -1), stiff=True), draw(3, 30, 40, 3, d=(3, 0), legs=-7, stiff=True)]}
    tips = []
    for i, aim in enumerate(AIMS):
        # it braces: a short stroke, the body pushed back, the head shaking with the blast
        fr = [draw(j * BEATS / 8.0, aim, 46, j % 4 + 1, .45, (-3 - (j % 2), 0), (j % 2, (0, -1, 0, 1)[j % 4]), 7, True) for j in range(8)]
        A["loop@%d" % i] = fr
        tips.append(tuple(sum(q[1][c] for q in fr) / len(fr) + SHIFT[c] for c in (0, 1)))
    frames, index, tops = [], {}, []
    for name, figs in A.items():
        index[name] = [len(frames), len(figs)]
        for f, _ in figs:
            f.shift(*SHIFT)
            frames.append(f.render(CELL, (CELL - N) // 2))
            if name == "idle":
                tops.append(max(0, -min(y for _, y in f.px)))
    # not through PACK.add: that would make it bigger a second time
    sheet = Image.new("RGBA", (CELL * len(frames), CELL))
    for i, im in enumerate(frames):
        sheet.paste(im, (i * CELL, 0))
    box = frames[0].getbbox()
    w, h = box[2] - box[0], box[3] - box[1]
    still = Image.new("RGBA", (max(w, h),) * 2)
    still.paste(frames[0].crop(box), ((max(w, h) - w) // 2, max(w, h) - h))
    mid = lambda p: [round(p[0] + .5 - N / 2, 1), round(p[1] + .5 - N / 2, 1)]
    PACK.kinds["dragon"] = {"still": still, "sheet": sheet, "frames": frames, "n": N,
                            "info": {"n": N, "cell": CELL, "anims": index, "tip": mid(tips[2]), "k": GROWN, "up": round(sum(tops) / len(tops)), "aims": [mid(t) for t in tips]}}
