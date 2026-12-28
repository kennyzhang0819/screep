"""The Rhino: an old bull roofed in bone, with a club for a tail and somebody's spear still in its back.
Its back, skull, club, rag and every lock of the ruff are drawn once and only moved, by whole pixels (a slope lifts
whole columns), so nothing on it ever changes. See docs/rich-style.md."""
import functools, math
import core, sizes
from core import Fig, INK, PACK, RAMPS
from beast_rhino_relief import Relief, fold, horn, limb, scute, shade, spline, trace, turn, ease

RAMPS.update({
    "rhino_hide": ["#21161a", "#4a3633", "#75594b", "#a08168", "#cbab88", "#efd9b2"],
    "rhino_scute": ["#2b1a17", "#6f4e36", "#a88154", "#d6b47d", "#f3dfae", "#fff9e4"],
    "rhino_ochre": ["#2a1713", "#5b3520", "#91592c", "#c58a45", "#e8bd78", "#fdeab8"],
    "rhino_ruff": ["#1a1014", "#3a2024", "#5c2f29", "#8a452c", "#c26a38", "#f0a25a"],
    "rhino_rust": ["#34110f", "#6e2518", "#ab4320", "#e07030", "#fba95a", "#ffe0a8"],
    "rhino_shag": ["#2a0c1c", "#5c1a2d", "#972d3a", "#cf4f48", "#f2946c", "#ffd9ac"],
})
HIDE, SCUTE, OCHRE, RUFF, SHAG = "rhino_hide", "rhino_scute", "rhino_ochre", "rhino_ruff", "rhino_shag"

N, GROWN = 48, 1.5  # the canvas, and what the view paces its walk by


def Z(p):
    """From the drawing's own measure to pixels."""
    return (p[0] * 0.85 - 1.5, N - 0.6 - (46.4 - p[1]) * 0.85)


HIP, KNEE, HOCK = Z((16, 25)), Z((22, 32)), Z((15, 41))
SHOULDER, ELBOW, WRIST = Z((41, 22)), Z((37.5, 32)), Z((40, 41))
NECK, RUMP = Z((50, 21)), Z((7, 23))
FAR = (6, -1)

HIND = [(7, 21), (14, 17), (23, 20), (27, 27), (25, 33), (20.5, 38), (20, 41.5), (23, 44), (23, 46.4), (9, 46.4), (9, 43), (10.5, 39), (10, 35), (6.5, 31), (5, 26)]
FORE = [(35, 11), (43, 10), (50, 17), (51, 26), (47, 33), (45.5, 38), (46, 42), (48.5, 44), (48.5, 46.4), (34, 46.4), (34, 43), (35.5, 39), (34.5, 34), (32, 28), (31, 19)]


def along(x, y, deg, L, W):
    """Places on a piece that points `deg` from its root: u along it (0..1), v across it."""
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    return lambda u, v: (x + c * L * u - s * W * v, y + s * L * u + c * W * v)


def scale(f, x, y, L, W, deg, ramp, hi=4, chipped=False):
    P = along(x, y, deg, L, W)
    pts = [P(-0.1, 0.36), P(-0.05, -0.42), P(0.5, -0.54), P(1.0, -0.06), P(0.68, 0.42), P(0.3, 0.52)]
    if chipped:
        pts[3:4] = [P(0.86, -0.34), P(0.72, -0.05), P(0.92, 0.1)]
    scute(f, pts, ramp, (P(-0.1, -0.02), P(1, -0.04)), hi, 2, Z)
    if L >= 12:  # the great ones show their years
        for u in (0.36, 0.66):
            fold(f, trace([Z(P(u, -0.38)), Z(P(u + 0.12, 0)), Z(P(u - 0.03, 0.4))]))


def still(draw):
    """A part drawn once, as its pixels."""
    f = Fig()
    draw(f)
    return dict(f.px)


@functools.lru_cache(None)
def back():
    """Shag, spines, spear and roof."""
    def draw(f):
        for x, y, L in ((10, 25, 4), (13, 26, 6), (17, 26, 5), (21, 25, 7), (24, 22, 5), (28, 20, 6), (32, 21, 5), (36, 24, 7), (40, 25, 6), (43, 26, 9), (46, 25, 7)):
            scute(f, [(x - 2, y - 6), (x + 2.2, y - 6), (x + 1.6, y), (x - 1.6, y + L), (x - 2, y)], SHAG, ((x - 2.2, y + L), (x + 1, y - 7)), 3, 2, Z, edge=None)
        for x, y, L, W, deg in ((12, 12, 6.5, 5, 200), (18.5, 9.5, 9, 6.5, 207), (25.5, 7, 12, 7.5, 214), (37, 4, 14, 8, 230), (44.5, 6, 11, 7, 240)):
            P = along(x, y, deg, L, W)
            scute(f, [P(-0.25, -0.5), P(-0.25, 0.5), P(0.3, 0.42), P(1, 0.1), P(0.4, -0.3)], "bone", (P(-0.3, 0), P(1, 0.1)), 3, 2, Z, edge=4)
            q = Z(P(0.93, 0.1))
            f.dot("bone", 5, (round(q[0]), round(q[1])))
        shaft = trace([Z(SPEAR[0]), Z(SPEAR[1])])
        f.paint({**{(x + 1, y): ("wood", 2) for x, y in shaft}, **{q: ("wood", 4) for q in shaft}})
        x, y = shaft[-1]
        f.dot("wood", 5, (x, y)); f.dot("wood", 4, (x + 1, y - 1))
        # Every course goes from the rump forward, so each scute lies on the one behind it.
        for hi, course in ((3, ((10.5, 25.5, 5, 4.5, 116, 1), (17, 27, 8, 6.5, 128, 0), (22.5, 25, 5.5, 4.5, 145, 1), (40, 27, 6, 5, 146, 0), (47.5, 27, 10, 8, 130, 1))),
                           (4, ((10.5, 18, 6, 6, 120, 0), (21.5, 20, 13.5, 10.5, 146, 1), (27, 18, 6, 5.5, 164, 0), (33, 18, 7.5, 6, 170, 1), (43.5, 19.5, 14, 11, 158, 0), (50, 19, 8, 8, 146, 1))),
                           (4, ((14, 12.5, 6, 5.5, 140, 1), (22, 11.5, 9.5, 7.5, 157, 0), (28, 9.5, 7, 6, 164, 1), (37.5, 9, 13, 9, 167, 0), (43.5, 9, 7, 7, 170, 1), (50.5, 12, 10, 8, 158, 0)))):
            for i, (x, y, L, W, deg, ochre) in enumerate(course):
                scale(f, x, y, L, W, deg, OCHRE if ochre else SCUTE, hi, i == 2)
    return still(draw)


SPEAR = ((31, 13), (32.5, -11))


@functools.lru_cache(None)
def torso():
    r = Relief().add([(5, 25), (7, 17), (14, 11), (23, 8), (31, 4), (39, 3), (47, 6), (54, 14), (54, 26), (49, 33), (40, 36), (28, 36.5), (18, 35), (9, 32)], HIDE, 12, 0, Z)
    return r, [trace(spline([Z(p) for p in L], False)) for L in ([(27, 24), (29.5, 29), (28, 35)], [(31.5, 25), (33, 29), (32, 34)])]


@functools.lru_cache(None)
def skull(tilt):
    """The head and its horns, tilted about the neck."""
    def H(p):
        return turn(Z(p), NECK, tilt)

    def at(p):
        q = H(p)
        return round(q[0]), round(q[1])

    def draw(f):
        r = Relief()
        r.add([(50, 14), (56, 13), (61, 16), (66, 20), (71, 21.5), (75.5, 24), (79, 28), (80.5, 32), (79.5, 37.5), (76.5, 34.5), (72, 34), (67, 35.5), (61, 36.5), (56, 36), (51, 31), (48.5, 22)], HIDE, 7, 0, H)
        r.add([(50, 23), (56, 22), (60, 27), (59, 33), (53, 33)], HIDE, 5, 2.5, H)
        r.add([(62, 21), (71, 22), (76, 25), (79.5, 29.5), (79.5, 34), (73, 31.5), (64, 30)], HIDE, 5, 1.5, H)
        r.paint(f)
        for L, by in (([(77.5, 34), (73, 32), (64, 33)], -2), ([(60, 27), (62.5, 29), (62, 33)], -1), ([(51, 26), (54, 30), (58, 31)], -1)):
            fold(f, trace(spline([H(p) for p in L], False)), by)
        scute(f, [(56, 21), (51, 20), (49, 13), (52, 10), (57, 11), (62, 15), (68, 20), (66, 23), (61, 21)], SCUTE, ((49, 15.5), (67, 21)), 4, 3, H)
        scute(f, [(52.5, 16), (49, 11), (49, 6.5), (53, 9), (55, 14)], HIDE, ((49, 7), (54, 16)), 3, 2, H, edge=4)
        horn(f, [(61, 17), (64.5, 13), (65, 7)], (5.5, 3.5, 1), "bone", H, 3)
        horn(f, [(67.5, 23.5), (75, 19), (79.5, 9), (79, -2)], (10.5, 8.5, 5.5, 1), "bone", H, 7)
        x, y = at((58, 23))
        f.ink(INK, *[(x + i, y - 1) for i in range(-1, 4)], (x - 1, y), (x + 2, y), (x + 3, y), (x, y + 1), (x + 1, y + 1), (x + 2, y + 1))
        f.dot("beast_amber", 3, (x, y)); f.dot("beast_amber", 4, (x + 1, y))
        x, y = at((76.8, 28.4))
        f.ink(INK, (x, y), (x - 1, y), (x - 1, y - 1))
    return still(draw)


# The ruff, throat first: root, point, width.
LOCKS = ((58, 34, 56, 41.5, 5), (54, 32, 49.5, 40.5, 6), (50, 30, 44, 39, 7), (50, 25, 41, 33, 7), (49, 20, 39, 26, 7.5), (49, 15, 39, 19, 7.5), (50, 10.5, 40, 12, 7), (52, 8, 43, 5, 6))


@functools.lru_cache(None)
def lock(i):
    x, y, tx, ty, w = LOCKS[i]
    P = along(x, y, math.degrees(math.atan2(ty - y, tx - x)), math.dist((x, y), (tx, ty)), w)

    def draw(f):
        scute(f, [P(-0.2, -0.5), P(-0.2, 0.5), P(0.45, 0.42), P(0.72, 0.5), P(0.66, 0.16), P(1, 0), P(0.6, -0.42)], RUFF, (P(0, 0), P(1, 0)), 3, 2, Z, edge=4)
        for u in (0.55, 0.75, 0.92):
            q = Z(P(u, 0))
            f.dot("rhino_rust", 3 if u < 0.9 else 4, (round(q[0]), round(q[1])))
    return still(draw)


@functools.lru_cache(None)
def rag():
    """A strip torn in two, tied under the splinter."""
    x, y = SPEAR[1]

    def draw(f):
        scute(f, [(x, y + 4), (x, y + 8), (x - 5, y + 9), (x - 11, y + 12.5), (x - 9, y + 9), (x - 5, y + 6)], "red", ((x + 1, y + 6), (x - 11, y + 11)), 2, 1, Z, edge=3, drop=0)
        scute(f, [(x, y + 2.5), (x, y + 6.5), (x - 6, y + 6.5), (x - 11, y + 5), (x - 16, y + 6.5), (x - 13, y + 3), (x - 7, y + 3)], "red", ((x + 1, y + 4.5), (x - 16, y + 5.5)), 3, 2, Z, edge=4, drop=0)
    return still(draw)


# The tail from the rump on: where each ring sits, then the club.
RINGS = ((6, 21.5), (3, 24), (0.5, 27.5))
CLUB = (-1, 32)


@functools.lru_cache(None)
def ring(i):
    x, y = RINGS[i]
    return still(lambda f: scute(f, [(x + 2, y - 2), (x + 2, y + 3), (x - 3, y + 2), (x - 2, y - 2)], OCHRE, ((x + 3, y + 1), (x - 4, y + 1)), 4, 2, Z))


@functools.lru_cache(None)
def club():
    def draw(f):
        for pts in ([(-4, 30), (-10, 28), (-5, 33)], [(-4, 34), (-7, 39), (-1, 36)], [(0, 34), (3, 38), (3, 32)]):
            scute(f, pts, "bone", (pts[0], pts[1]), 5, 3, Z)
        scute(f, [(-2, 28.5), (2, 30), (3, 33), (0, 36.5), (-4, 36), (-6, 32.5)], SCUTE, ((-6, 33), (3, 32)), 4, 2, Z)
    return still(draw)


def nails(f, T, x0, x1, dark):
    for i in range(3):
        x, y = (round(v) for v in T((x0 + (x1 - x0) * i / 2, 45.7)))
        f.dot("bone", 4 - dark, (x, y - 1), (x + 1, y)); f.dot("bone", 3 - dark, (x, y)); f.dot("bone", 5 - dark - (i < 2), (x + 1, y - 1))


class Pose:
    """All in whole pixels but `slope`. `at`: the body's move. `slope`: how much higher the shoulders stand than the
    hips, `bow`: how much the middle of the back is raised over both. `feet`: near hind, near fore, far hind, far fore as
    (x, lift, turn) from where each stands. `head`: (dx, dy, tilt), of few tilts. `tail`: turn of its rings and of the
    club. `ruff`: how far the tips of the locks have swung, (x, y). `flap`: the clock of the rag."""

    def __init__(self, at=(0, 0), slope=0, bow=0, feet=((0, 0, 0),) * 4, head=(0, 0, 0), tail=(0, 0), ruff=(0, 0), flap=0.0):
        self.at, self.slope, self.bow, self.feet, self.head, self.tail, self.ruff, self.flap = at, slope, bow, feet, head, tail, ruff, flap

    def rise(self, x):
        u = (x - HIP[0]) / (SHOULDER[0] - HIP[0])
        return self.slope * u + self.bow * max(0.0, 1 - (2 * u - 1) ** 2)

    def B(self, p):
        return (p[0] + self.at[0], p[1] + self.at[1] - self.rise(p[0]))

    def column(self, q):
        """The same for a pixel of a part that is drawn already."""
        return (q[0] + self.at[0], q[1] + self.at[1] - round(self.rise(q[0])))


def draw(p):
    f = Fig()
    B = p.B
    neck = tuple(round(v) for v in B(NECK))
    off = (neck[0] - round(NECK[0]) + p.head[0], neck[1] - round(NECK[1]) + p.head[1])

    def nape(q):
        """The skin between body and head bends with both."""
        k = ease((q[0] - NECK[0] + 8) / 8)
        a, b = B(q), turn(q, NECK, p.head[2])
        return (a[0] + (b[0] + off[0] - a[0]) * k, a[1] + (b[1] + off[1] - a[1]) * k)

    def lay(px, dx, dy):
        f.paint({(x + dx, y + dy): c for (x, y), c in px.items()})

    # the tail
    def swung(q, deg):
        a = turn(Z(q), RUMP, deg)
        b = B(RUMP)
        return (a[0] + b[0] - RUMP[0], a[1] + b[1] - RUMP[1])
    spots = [swung(q, p.tail[0] * (0.4 + 0.3 * i)) for i, q in enumerate(RINGS)] + [swung(CLUB, p.tail[1])]
    Relief().add([B(Z((10, 20)))] + [(x + 1.5, y - 2) for x, y in spots[:3]] + [spots[3], (spots[2][0] + 2.5, spots[2][1] + 1)] + [B(Z((9, 29)))], HIDE, 4).paint(f)
    for i, (x, y) in enumerate(spots):
        a = Z((RINGS + (CLUB,))[i])
        lay(ring(i) if i < 3 else club(), round(x - a[0]), round(y - a[1]))

    legs = [limb(B, *((SHOULDER, ELBOW, WRIST) if i % 2 else (HIP, KNEE, HOCK)), foot[:2], foot[2]) for i, foot in enumerate(p.feet)]
    near = [lambda q, T=T: T(Z(q)) for T in legs[:2]]
    far = [lambda q, T=T: tuple(a + b for a, b in zip(T(Z(q)), FAR)) for T in legs[2:]]
    for T, shape, x in zip(far, (HIND, FORE), (10, 36)):
        Relief(1).add(shape, HIDE, 5, 0, T).paint(f)
        fold(f, trace([T((x, 41)), T((x + 5, 42)), T((x + 10, 41))]))
        nails(f, T, x + 5, x + 11, 1)

    r, folds = torso()
    r = r.moved(p.column)
    r.add([(40, 7), (47, 7), (53, 12), (58, 20), (57, 31), (50, 34), (45, 31), (41, 22)], HIDE, 8, 1, lambda q: nape(Z(q)))
    H, F = near
    r.add(HIND, HIDE, 6, 3, H, 1)
    r.add([(9, 20), (17, 18), (24, 23), (25, 30), (18, 33), (10, 29)], HIDE, 7, 4, H, 1)
    r.add(FORE, HIDE, 6, 5, F, 2)
    r.add([(33, 27), (40, 28), (42, 34), (38, 38), (34.5, 36)], HIDE, 4.5, 6, F, 2)
    r.paint(f)
    for L in folds:
        fold(f, [p.column(q) for q in L])
    for T, lines in ((H, ([(9, 36), (14, 38), (20, 37)], [(11, 41), (15, 42), (20, 41)])), (F, ([(35, 37), (40, 38), (45, 36)], [(35.5, 41), (40, 42), (45, 41)]))):
        for L in lines:
            fold(f, trace(spline([T(q) for q in L], False)))
    nails(f, H, 13, 20, 0)
    nails(f, F, 38, 45, 0)

    px = {p.column(q): c for q, c in back().items()}
    shade(f, {(x + a, y + 1) for x, y in px for a in (-1, 0)} - set(px), -1)
    f.paint(px)
    # the rag trails in a wave that starts at the shaft
    top = Z(SPEAR[1])
    dx, dy = (a - b for a, b in zip(p.column((round(top[0]), round(top[1]))), (round(top[0]), round(top[1]))))
    f.paint({(x + dx, y + dy + round(1.4 * min(1, (top[0] - x) / 7) * math.sin(2 * math.pi * p.flap - (top[0] - x) * 0.5))): c for (x, y), c in rag().items()})

    for i, (x, y, tx, ty, w) in enumerate(LOCKS):
        root, tip = Z((x, y)), Z((tx, ty))
        a = nape(root)
        dx, dy, L = round(a[0] - root[0]), round(a[1] - root[1]), math.dist(root, tip)
        if abs(tx - x) > abs(ty - y):  # it lies: its columns rise and fall
            px = {(u + dx, v + dy + round(p.ruff[1] * ease((root[0] - u) / L))): c for (u, v), c in lock(i).items()}
        else:  # it hangs: its rows swing
            px = {(u + dx + round(p.ruff[0] * ease((v - root[1]) / L)), v + dy): c for (u, v), c in lock(i).items()}
        f.paint(px)
    lay(skull(p.head[2]), *off)
    return f


# How far a foot carries, in pixels: what the ground does under it (view/anim.gd, `gait`: a stride is 16 / 0.62 * k).
STRIDE = 16 / 0.62 * GROWN


def step(q, on, lift, turned=16):
    """A foot at `q` of its stride: it stands for the share `on`, then swings forward."""
    q %= 1.0
    A = STRIDE * on / 2
    if q < on:
        return (round(A - 2 * A * q / on), 0, 0)
    s = (q - on) / (1 - on)
    x = round(-A + 2 * A * ease(s))
    if s > 0.92:
        return (x, 0, 0)
    return (x, max(2, round(lift * math.sin(math.pi * min(1, s * 1.08)) ** 0.8)), turned if s < 0.35 else 0 if s < 0.6 else -10)


def walk(n=12):
    """A heavy trot: the legs work in pairs across, and the trunk sinks on each pair as it carries."""
    out = []
    for i in range(n):
        k = i / n
        s = math.sin(4 * math.pi * k - 0.9)  # down at mid stance, twice a stride
        late = math.sin(4 * math.pi * k - 2.3)
        roll = math.sin(2 * math.pi * k)
        out.append(draw(Pose(at=(0, round(0.9 * s)), slope=round(0.8 * math.sin(4 * math.pi * k + 0.6)), feet=tuple(step(k + a, 0.44, 5) for a in (0, 0.5, 0.5, 0)),
                             head=(0, round(1.1 * late), 0), tail=(10 * roll, 16 * math.sin(2 * math.pi * k - 1.0)), ruff=(-1.6 * late, 1.8 * late), flap=2 * k)))
    return out


def run(n=8):
    """The charge: a gallop with the horn levelled. The hind pair drives, the back opens, the fore pair takes the weight."""
    out = []
    for i in range(n):
        k = i / n
        s = math.sin(2 * math.pi * k)
        late = math.sin(2 * math.pi * k - 1.1)
        out.append(draw(Pose(at=(0, round(-2 - 1.5 * math.cos(2 * math.pi * k))), slope=round(4 * s), bow=round(2 * math.cos(2 * math.pi * k)),
                             feet=(step(k, 0.4, 7), step(k + 0.5, 0.4, 8), step(k + 0.9, 0.4, 7), step(k + 0.4, 0.4, 8)),
                             head=(1, round(1.2 * late) - 1, 12), tail=(38 + 14 * late, 52 + 18 * math.sin(2 * math.pi * k - 1.8)), ruff=(-3 - 1.5 * s, -2.5 + 2 * late), flap=2 * k)))
    return out


def idle(n=8):
    """It breathes: the weight sinks into the legs, the head follows a moment later."""
    out = []
    for i in range(n):
        k = i / n
        down = 1 if 2 <= i <= 5 else 0
        sway = math.sin(2 * math.pi * k)
        out.append(draw(Pose(at=(0, down), head=(0, (1 if 3 <= i <= 6 else 0) - down, 0), tail=(5 * sway, 9 * math.sin(2 * math.pi * k - 0.9)),
                             ruff=(0.9 * math.sin(2 * math.pi * k - 1.2), 1.1 * math.sin(2 * math.pi * k - 0.6)), flap=k)))
    return out


def gore():
    """Weight back and head down; then through the enemy, and the horn ripped up with all that is behind it."""
    return {
        "wind": [draw(Pose((-2, 1), 0, 0, ((0, 0, 0), (1, 3, 0), (0, 0, 0), (0, 0, 0)), (0, 0, 12), (14, 10), (1, -1), 0.1)),
                 draw(Pose((-5, 1), -1, 1, ((-1, 0, 0), (-3, 2, 14), (-2, 0, 0), (1, 0, 0)), (-2, -2, 20), (28, 34), (2, -2), 0.25))],
        "hit": [draw(Pose((5, 0), -1, 0, ((-2, 0, 0), (9, 1, 0), (1, 1, 14), (7, 0, 0)), (3, -2, 20), (8, 30), (-3, 2), 0.45)),
                draw(Pose((9, 0), 5, -1, ((1, 0, 0), (12, 2, -10), (5, 0, 0), (11, 3, -10)), (3, 0, -14), (-14, -10), (-2, 4), 0.6)),
                draw(Pose((10, 0), 10, -1, ((2, 0, 0), (13, 8, 16), (7, 0, 0), (15, 10, 16)), (1, -1, -26), (-20, -34), (2, 3), 0.75))],
        "rest": [draw(Pose((7, 0), 5, 0, ((2, 0, 0), (10, 3, 0), (6, 0, 0), (12, 4, 0)), (0, 0, -14), (-8, -20), (2, -2), 0.9)),
                 draw(Pose((4, 1), 0, 0, ((2, 0, 0), (5, 0, 0), (4, 0, 0), (5, 0, 0)), (0, 1, 0), (6, 4), (-1, -1), 1.05))],
    }


def build():
    A = dict(idle=idle(), walk=walk(), run=run(), **gore())
    xs = [x for figs in A.values() for g in figs for q in g.px for x in q]
    cell = N + 2 * (2 + max(-min(xs), max(xs) - N + 1))
    # It is drawn at the size it has in the game, so nothing resizes it.
    was = sizes.SIZE.pop("rhino")
    tip = Z((79, -2))
    PACK.add("rhino", N, cell, A, (round(tip[0]) + 1, round(tip[1]) + 1))
    sizes.SIZE["rhino"] = was
    PACK.kinds["rhino"]["info"].update(k=GROWN, up=5)  # the bars hang over the spear, which stands 3 out of the canvas
