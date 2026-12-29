"""The Mega Beast: what rises out of a dead pack, grown together of all that fell. A wolf's head under a bull's horns, a lion's
mane, a snapper's shell, one whole wing and one torn one, a scorpion's tail, and ribs that stand open over the fire that moves it.
See docs/rich-style.md.

Drawn at the size it has in the game. Its flesh is one relief per limb, so a muscle runs over the joint; shell, horns, ribs,
claws and hair are pieces of the Titan's brushes, drawn once and stamped where a pose wants them."""
import functools, math
import beasts, core
from beast_rhino_relief import Relief, fold, spline, trace
from beast_titan_brush import Place, Sheet, inside, line, smooth
from core import Fig, PACK, rnd

core.RAMPS.update({
    "mega_hide": ["#190f17", "#3b2830", "#624648", "#90695b", "#c1977a", "#ecca9e"],
    "mega_mane": ["#1d0610", "#4d0f1c", "#8c1f26", "#c93d2b", "#f27a35", "#ffc266"],
    "mega_web": ["#22121a", "#4c2730", "#7d3f41", "#ad6150", "#d68c63", "#f1c28a"],
    "mega_scale": ["#22120f", "#4e2a20", "#7d4a31", "#ad7145", "#d8a266", "#f6d79c"],
    "mega_fire": ["#5a0f10", "#b3261a", "#f05a1e", "#ff9f2e", "#ffe06a", "#fffbd8"],
})
HIDE, MANE, WEB, FIRE, SCALE, SHELL, BONE = "mega_hide", "mega_mane", "mega_web", "mega_fire", "mega_scale", "beast_shell", "bone"
N, CELL, GROUND, MIDDLE = 104, 280, 128, 78  # the canvas, a frame, and where the ground and its middle are in what follows
TURN = 6
SIZES = (("mega_beast", .6), ("mega_beast_2", .8), ("mega_beast_3", 1.0))  # it is drawn in, by its points (view/extras/mega.gd)
HIP, FAR_HIP, SHOULDER, FAR_SHOULDER = (42, 74), (56, 73), (92, 70), (107, 69)
NECK, TAIL, WING, FAR_WING = (104, 50), (26, 64), (76, 42), (86, 42)
UPPER, FORE, THIGH, SHIN = 24, 24, 25, 22


K = 1.0  # the size that is being drawn: all is reckoned in the pixels of the largest, and each piece is made smaller as it is laid
MADE = []


class Hide(Sheet):
    """A sheet whose pieces are laid K times as big."""

    def _x(self, X):
        return lambda p: tuple(v * K for v in X(p))

    def slab(self, X, *a, **k):
        super().slab(self._x(X), *a, **k)

    def flat(self, X, *a):
        super().flat(self._x(X), *a)

    def stroke(self, X, *a):
        super().stroke(self._x(X), *a)

    def seam(self, X, *a):
        super().seam(self._x(X), *a)

    def crack(self, X, *a):
        super().crack(self._x(X), *a)

    def tuft(self, X, *a):
        super().tuft(self._x(X), *a)

    def spine(self, X, pts, w0, w1, *a):
        super().spine(self._x(X), pts, max(1.2, w0 * K), max(.8, w1 * K), *a)

    def rows_of_letters(self, X, *a, **k):
        super().rows_of_letters(self._x(X), *a, **k)

    def vein(self, X, pts, by=-1):
        """A line over what is there, and nowhere else."""
        P = [self._x(X)(p) for p in pts]
        for q in {q for a, b in zip(P, P[1:]) for q in line(a, b)}:
            if q in self.px:
                self.px[q] = (self.px[q][0], max(1, min(5, self.px[q][1] + by)))

    def put(self, other, at=(0, 0), dark=9):
        self.stamp(other, (at[0] * K, at[1] * K), dark)


def part(draw):
    """A part drawn once for every way it is asked for."""
    @functools.lru_cache(None)
    def made(*a):
        s = Hide()
        draw(s, *a)
        return s
    MADE.append(made)
    return made


def turned(deg, by=TURN):
    return by * round(deg / by)


def flesh(c, forms, ramp=HIDE, dark=9, folds=()):
    """Muscles that flow into each other: [(outline, how round, how high)]."""
    r, f = Relief(), Fig()
    big = lambda pts: [(x * K, y * K) for x, y in pts]
    for pts, R, z in forms:
        r.add(big(pts), ramp, R * K, z * K)
    r.paint(f)
    for L in folds:
        fold(f, trace(spline(big(L), False)))
    c.lay(dict(f.px), dark)


def local(tilt):
    """The trunk's place about the hip, for what is drawn as it stands: the hip is at 0."""
    turn = Place((0, 0), tilt)
    return lambda p: turn((p[0] - HIP[0], p[1] - HIP[1]))


# --- the trunk ----------------------------------------------------------------------------------

RIBS = ((59, 58, 84), (66, 56, 88), (73, 55, 90), (80, 56, 88))


@part
def trunk(c, tilt):
    x = local(tilt)
    to = lambda pts: [x(p) for p in pts]
    flesh(c, [
        (to([(22, 60), (30, 46), (48, 40), (70, 36), (90, 30), (106, 34), (116, 48), (118, 66), (110, 82), (94, 90), (74, 93), (56, 88), (40, 84), (26, 76)]), 17, 0),
        (to([(94, 46), (110, 42), (119, 54), (118, 70), (108, 80), (97, 72)]), 11, 6),
        (to([(26, 58), (40, 48), (54, 54), (56, 72), (44, 84), (29, 76)]), 11, 5),
    ], folds=[to(L) for L in ([(99, 58), (104, 68), (102, 80)], [(109, 52), (114, 62), (112, 74)], [(48, 80), (56, 84), (66, 90)])])
    # the flank stands open: fire behind the ribs
    c.slab(x, [(55, 62), (62, 55), (76, 52), (86, 56), (88, 72), (82, 86), (70, 89), (58, 82), (54, 72)], HIDE, 1)
    c.slab(x, [(58, 66), (64, 59), (76, 57), (83, 62), (84, 74), (77, 83), (66, 83), (59, 76)], FIRE, 2, dark=1)
    c.slab(x, [(62, 68), (68, 62), (77, 62), (80, 69), (77, 78), (68, 79)], FIRE, 3, dark=0)
    c.slab(x, [(66, 69), (71, 65), (76, 68), (75, 74), (69, 76)], FIRE, 5, dark=0)
    for i, (px, a, b) in enumerate(RIBS):
        c.spine(x, [(px - 2, a - 3), (px + 4, a + 10), (px + 3, b - 12), (px - 3, b)], 4.4, 1.6, BONE, 3, 3)
    # torn edges of skin over the ribs' ends, sewn
    for p, d, l in (((57, 57), 60, 8), ((64, 52), 75, 8), ((71, 50), 82, 9), ((79, 50), 95, 8), ((86, 54), 120, 9)):
        c.tuft(x, p, d, l, 6, HIDE, 3)
    for p, d, l in (((58, 87), 290, 7), ((65, 91), 285, 7), ((73, 92), 275, 7), ((81, 89), 255, 8), ((88, 80), 215, 9)):
        c.tuft(x, p, d, l, 6, HIDE, 2)


# Shell: the plates lie on each other from the rump forward. Root line, how far it hangs, its spike.
PLATES = (([(20, 62), (24, 50), (32, 43), (38, 50), (37, 62), (30, 69), (22, 69)], ((24, 48), (31, 69)), 2, ((26, 50), 236, 13)),
          ([(29, 48), (38, 38), (48, 36), (53, 46), (50, 58), (43, 65), (34, 61)], ((40, 36), (43, 65)), 3, ((38, 42), 244, 17)),
          ([(43, 40), (53, 32), (64, 31), (69, 41), (66, 53), (58, 59), (48, 54)], ((55, 31), (58, 59)), 4, ((53, 36), 250, 20)),
          ([(59, 35), (69, 27), (81, 27), (86, 37), (82, 47), (73, 52), (63, 47)], ((71, 26), (73, 52)), 4, ((69, 32), 256, 17)))


@part
def shell(c, tilt):
    x = local(tilt)
    for pts, crease, step, (p, d, l) in PLATES:
        a = math.radians(d)
        q = lambda k, s=0: (p[0] + math.cos(a) * l * k - math.sin(a) * s, p[1] + math.sin(a) * l * k + math.cos(a) * s)
        c.spine(x, [q(-.2), q(.45, 1.6), q(1, -1)], 6.5, 1, BONE, 3)
        c.slab(x, pts, SHELL, step, crease)
        mid = (sum(u for u, _ in pts) / len(pts), sum(v for _, v in pts) / len(pts))
        for k in (.8, .58):  # the rings it grew by
            ring = [(mid[0] + (u - mid[0]) * k, mid[1] + (v - mid[1]) * k) for u, v in pts]
            c.stroke(x, ring[4:7] + ring[:1], SHELL, max(1, step - 2))
    c.crack(x, (58, 38), (62, 42), (60, 47)); c.crack(x, (36, 47), (40, 50), (39, 55)); c.crack(x, (75, 31), (78, 36), (76, 40))
    # moss of dried blood and hair along their front edge
    for p, d, l in (((38, 60), 105, 7), ((52, 56), 100, 8), ((68, 50), 100, 7), ((46, 63), 95, 6)):
        c.tuft(x, p, d, l, 4, MANE, 2)


# --- wings: the shoulder at 0, `up` how far it is raised, in degrees -----------------------------

FINGERS = ((56, 196), (62, 216), (60, 238), (48, 262))
ELBOW, WRIST = (-14, -20), (-8, -44)


@part
def wing(c, up, torn):
    x = Place((0, 0), up)
    tips = []
    for i, (l, d) in enumerate(FINGERS):
        l *= (1, .72, .95, .6)[i] if torn else 1
        a = math.radians(d)
        tips.append((WRIST[0] + math.cos(a) * l, WRIST[1] + math.sin(a) * l))
    # the skin between them, fold by fold, bitten along its edge; a torn wing has lost some of it
    if not torn:
        t = tips[0]
        e = lambda k, inn: (t[0] + (-22 - t[0]) * k + 9 * inn, t[1] + (8 - t[1]) * k - 14 * inn)
        c.slab(x, [(0, 0), ELBOW, WRIST, t, e(.16, .5), e(.24, .1), e(.4, .75), e(.47, .3), e(.62, .8), e(.7, .4), e(.84, .5), (-22, 8)], WEB, 2, (WRIST, (-30, 0)))
        for a, b in ((.24, (-9, -36)), (.47, (-12, -27)), (.7, (-13, -17))):
            c.vein(x, [b, ((b[0] + e(a, .1)[0]) / 2, (b[1] + e(a, .1)[1]) / 2 - 2), e(a, .1)], 1)
            c.vein(x, [(b[0], b[1] + 1), ((b[0] + e(a, .1)[0]) / 2, (b[1] + e(a, .1)[1]) / 2 - 1), (e(a, .1)[0], e(a, .1)[1] + 1)], -1)
    for i in range(3):
        if torn and i == 1:
            continue
        a, b = tips[i], tips[i + 1]
        m = lambda k, inn: (a[0] + (b[0] - a[0]) * k + (WRIST[0] - (a[0] + b[0]) / 2) * inn, a[1] + (b[1] - a[1]) * k + (WRIST[1] - (a[1] + b[1]) / 2) * inn)
        hurt = .22 if torn else 0
        c.slab(x, [WRIST, a, m(.2, .2 + hurt), m(.32, .08 + hurt), m(.5, .27 + hurt), m(.64, .1), m(.8, .24), b], WEB, 3 if i % 2 else 2, (WRIST, m(.5, .1)))
        for k in (.3, .66):
            c.vein(x, [WRIST, m(k, .45), m(k, .12)])
    for i, t in enumerate(tips):
        k = ((WRIST[0] + t[0]) / 2 + 1, (WRIST[1] + t[1]) / 2 - 4)
        c.spine(x, [WRIST, k, t], 3.4, 1.1, BONE, 2, 4)
    if not torn:
        c.slab(x, [(-34, -26), (-29, -29), (-25, -26), (-27, -21), (-32, -21)], HIDE, 3, dark=1)  # a patch
        for q in ((-35, -24), (-31, -30), (-24, -28), (-26, -20), (-32, -20)):
            c.dots(BONE, 3, tuple(v * K for v in x(q)))
    # the arm: a strong muscle at the shoulder, a lean one to the wrist, and plates over it
    flesh(c, [([x(p) for p in q], R, z) for q, R, z in (
        ([(-12, 8), (9, 7), (10, -5), (2, -15), (-9, -24), (-16, -23), (-17, -16), (-14, -4)], 7, 2),
        ([(-1, 4), (8, 2), (5, -8), (-6, -19), (-9, -14)], 4, 5),
        ([(-17, -25), (-10, -18), (-5, -25), (-5, -34), (-6, -45), (-10, -45), (-13, -36)], 4, 1))],
        folds=[[x(p) for p in L] for L in ([(-12, -14), (-4, -6), (0, 2)], [(-12, -24), (-9, -32), (-8, -40)])])
    c.spine(x, [(-13, -20), (-20, -21), (-25, -27)], 6, 1, BONE, 3)  # a spur at the elbow
    c.spine(x, [WRIST, (0, -49), (6, -46)], 5, 1, BONE, 4)
    c.spine(x, [WRIST, (-6, -53), (0, -59)], 4.4, 1, BONE, 4)


# --- the tail: a chain of plates with a blade of bone --------------------------------------------

@part
def link(c, i, deg):
    r = 8.6 - i * .72
    x = Place((0, 0), deg)
    c.slab(x, [(-r * .8, -r), (r * .65, -r * .82), (r * .8, 0), (r * .5, r * .8), (-r * .7, r * .72), (-r * 1.0, 0)], SHELL if i % 3 else HIDE, 3 + (i % 3 == 1), ((-r, r * .05), (r, 0)))
    if i % 2:
        c.spine(x, [(0, -r * .8), (-r * .5, -r * 1.35), (-r * .3, -r * 1.75)], r * .55, .8, BONE, 3)


@part
def sting(c, deg):
    x = Place((0, 0), deg)
    c.spine(x, [(0, 3), (9, 6), (17, 1), (20, -8)], 6, 1, BONE, 3)
    c.slab(x, [(-6, -5), (3, -7), (9, -3), (9, 4), (2, 7), (-5, 5)], SHELL, 3, ((-6, 0), (9, 0)))
    c.spine(x, [(4, -5), (13, -10), (22, -9), (29, -2)], 8, 1, BONE, 4)
    c.seam(x, [(-2, 0), (2, 1), (6, 0)], FIRE, 5, 3)


def tail(c, at, bend, swing):
    """From `at` back and over: `bend` how much it curls, `swing` degrees its end is ahead."""
    p, d = at, 200
    spots = []
    for i in range(9):
        spots.append((p, d))
        a = math.radians(d)
        l = 9.6 - i * .55
        p = (p[0] + math.cos(a) * l, p[1] + math.sin(a) * l)
        d += (6 + i * 3.4) * bend + swing * (i / 9)
    c.put(sting(turned(d + 8)), p)
    for i, (q, a) in reversed(list(enumerate(spots))):
        c.put(link(i, turned(a + 180)), q)


# --- the mane: rows of hair, those behind first ---------------------------------------------------

LOCKS = (  # root, way, length, width, how light
    (-20, -14, 214, 19, 7, 2), (-22, -6, 198, 20, 7, 2), (-21, 2, 184, 20, 7, 2), (-19, 10, 168, 20, 7, 2), (-16, 18, 150, 20, 7, 1), (-10, 25, 132, 20, 7, 1), (-3, 31, 112, 19, 7, 1), (5, 34, 98, 17, 7, 1),
    (-14, -21, 230, 18, 7, 3), (-16, -13, 212, 19, 7, 3), (-17, -5, 196, 19, 7, 3), (-16, 3, 182, 19, 7, 2), (-14, 11, 164, 19, 7, 3), (-10, 18, 146, 19, 7, 2), (-4, 25, 124, 18, 7, 2), (3, 29, 106, 17, 7, 2), (10, 29, 92, 14, 6, 2),
    (-6, -25, 244, 16, 6, 4), (-9, -17, 226, 17, 7, 3), (-11, -9, 208, 18, 7, 4), (-11, -1, 192, 18, 7, 3), (-10, 7, 174, 18, 7, 4), (-7, 14, 154, 18, 7, 3), (-2, 20, 132, 17, 7, 3), (5, 24, 110, 15, 6, 3), (12, 23, 94, 13, 6, 3),
    (2, -22, 252, 13, 6, 4), (-2, -14, 232, 14, 6, 4), (-4, -6, 212, 15, 6, 4), (-5, 2, 190, 15, 6, 4), (-3, 9, 168, 15, 6, 4), (1, 15, 144, 14, 6, 4), (7, 18, 118, 12, 6, 3))


@part
def lock(c, i):
    _, _, d, l, w, s = LOCKS[i]
    x = Place()
    c.tuft(x, (0, 0), d, l, w, MANE, s, .12 if i % 2 else -.1)
    a = math.radians(d)
    n = (-math.sin(a), math.cos(a))
    c.vein(x, [(math.cos(a) * l * .1 + n[0] * w * .2, math.sin(a) * l * .1 + n[1] * w * .2), (math.cos(a) * l * .7, math.sin(a) * l * .7)])  # a strand
    for k in (.84, .95):  # the ends glow
        c.vein(x, [(math.cos(a) * l * k, math.sin(a) * l * k), (math.cos(a) * l * (k + .08), math.sin(a) * l * (k + .08))], 1)


def mane(c, at, tilt, blow):
    """`blow(i)`: how far, in pixels back, the tips have swung."""
    x = Place((0, 0), tilt)
    c.put(under(tilt), at)
    for i, (px, py, d, *_ ) in enumerate(LOCKS):
        q, b = x((px, py)), blow(i)
        a = math.radians(d)
        reach = max(1, abs(math.sin(a)) * LOCKS[i][3])
        s = lock(i).rows(lambda y: -b * K * min(1, abs(y) / reach / K) ** 1.3) if abs(math.sin(a)) > .5 else lock(i).columns(lambda u: b * K * .7 * min(1, abs(u) / 14 / K) ** 1.3)
        c.put(s, (at[0] + q[0], at[1] + q[1]), 2)


@part
def under(c, tilt):
    c.flat(Place((0, 0), tilt), smooth([(-20, -16), (-10, -25), (6, -24), (14, -10), (16, 14), (10, 30), (-4, 30), (-16, 18), (-22, 2)]), MANE, 1)


# --- the head: the neck is at 0 -------------------------------------------------------------------

@part
def skull(c, tilt):
    x = Place((0, 0), tilt)
    to = lambda pts: [x(p) for p in pts]
    c.spine(x, [(2, -10), (-7, -17), (-16, -18)], 8, 1, HIDE, 2, 3)  # an ear, laid back
    flesh(c, [
        (to([(-7, -11), (5, -17), (15, -14), (22, -9), (31, -7), (38, -3), (40, 2), (38, 7), (27, 9), (14, 12), (3, 13), (-7, 6)]), 8, 0),
        (to([(-1, -5), (8, -5), (13, 2), (11, 11), (2, 13), (-6, 5)]), 6, 5),
        (to([(20, -6), (32, -6), (39, -2), (40, 4), (30, 6), (19, 4)]), 5.5, 3),
        (to([(5, -11), (15, -11), (22, -5), (18, -2), (8, -4)]), 4, 6),
    ], folds=[to(L) for L in ([(21, -2), (27, 0), (34, -1)], [(18, 3), (25, 4), (32, 3)], [(20, 6), (27, 7), (34, 6)], [(13, 1), (15, 6), (12, 11)], [(3, 1), (6, 6), (3, 11)])])
    for q, d, l, step in (((-6, 2), 170, 9, 2), ((-4, 8), 150, 10, 2), ((1, 12), 128, 9, 2), ((-4, -5), 195, 9, 3), ((1, 0), 172, 8, 3), ((1, 6), 150, 9, 3), ((6, 10), 128, 8, 3), ((7, 3), 160, 7, 4)):
        c.tuft(x, q, d, l, 5, HIDE, step, .1)
    # a mask of bone over brow and nose
    c.slab(x, [(3, -17), (13, -18), (21, -12), (23, -7), (14, -8), (5, -10)], BONE, 3, ((4, -12), (24, -8)))
    c.slab(x, [(20, -12), (29, -10), (38, -6), (40, -2), (30, -4), (22, -6)], BONE, 3, ((20, -8), (40, -3)))
    c.crack(x, (25, -10), (27, -8), (25, -6)); c.crack(x, (9, -16), (11, -13), (9, -11)); c.crack(x, (33, -8), (32, -5))
    c.slab(x, [(35, -2), (40, -3), (43, 0), (42, 4), (37, 4)], HIDE, 1, dark=1)  # the nose
    c.stroke(x, [(38, 0), (40, 1)], HIDE, 0)
    # the eye in its hollow
    c.flat(x, [(9, -8), (16, -8), (22, -4), (18, -1), (11, -3)], HIDE, 0)
    c.slab(x, [(12, -6), (16, -6), (19, -4), (17, -3), (13, -4)], FIRE, 4, dark=0)
    c.stroke(x, [(15, -5), (16, -5)], FIRE, 5)
    for q in ((21, -3), (23, -1)):  # what runs from it
        c.dots(FIRE, 2, tuple(v * K for v in x(q)))
    c.stroke(x, [(15, 9), (26, 8), (38, 7)], HIDE, 0)
    for u, l, w in ((35, 10, 4.4), (30, 5, 3.2), (26, 7, 3.6), (22, 4, 3), (18, 5, 3)):
        c.spine(x, [(u, 6), (u + .8, 6 + l * .6), (u - .8, 6 + l)], w, .8, BONE, 4)


@part
def horns(c, tilt, near):
    x = Place((0, 0), tilt)
    if near:
        c.spine(x, [(6, -12), (-6, -22), (-6, -36), (8, -44), (24, -42), (31, -33)], 11, 1.4, BONE, 2, 5)
        for k in ((1, -19, -5, -15), (-6, -27, -1, -29), (-3, -37, 1, -33), (7, -43, 7, -37), (15, -44, 14, -39)):
            c.stroke(x, [k[:2], k[2:]], BONE, 1)
        c.spine(x, [(14, -14), (15, -22), (22, -27)], 5, 1, BONE, 3)
    else:
        c.spine(x, [(12, -14), (6, -26), (10, -38), (24, -44), (38, -40)], 9, 1.2, BONE, 1, 4)


@part
def jaw(c, deg):
    """Hinged at 0."""
    x = Place((0, 0), deg)
    to = lambda pts: [x(p) for p in pts]
    for u, l, w in ((29, 10, 4), (24, 5, 3), (19, 6, 3), (14, 4, 3)):
        c.spine(x, [(u, 1), (u + 1, 1 - l * .6), (u, 1 - l)], w, .8, BONE, 3)
    flesh(c, [(to([(-5, -4), (4, 0), (16, 0), (30, -1), (34, 2), (32, 7), (22, 9), (8, 9), (-3, 6)]), 5, 0)])
    c.slab(x, [(24, 3), (33, 2), (32, 8), (25, 10), (22, 7)], BONE, 2, ((22, 5), (34, 5)))
    for p, d, l in (((20, 8), 105, 8), ((14, 9), 100, 10), ((8, 9), 105, 9), ((2, 8), 110, 9)):
        c.tuft(x, p, d, l, 5, MANE, 3)


@part
def maw(c, tilt, wide):
    x = Place((0, 0), tilt)
    y = 9 + wide * .42
    c.slab(x, [(4, 4), (18, 6), (34, 6), (31, 6 + wide * .5), (18, y + 4), (6, y)], "beast_maw", 1)
    c.slab(x, [(7, 7), (17, 8), (24, 9), (20, y), (10, y)], FIRE, 2, dark=0); c.slab(x, [(8, 8), (15, 9), (16, y - 1), (10, y - 1)], FIRE, 4, dark=0)
    c.slab(x, [(12, y - 1), (22, y - 2), (29, y - 4), (31, y - 2), (22, y + 2), (13, y + 3)], "beast_maw", 3, dark=0)


def head(c, at, tilt, gape, part_of):
    if part_of == "far":
        c.put(horns(tilt, False).dimmer(), at)
        return
    hinge = Place(at, tilt)((6, 8))
    if gape:
        c.put(maw(tilt, gape), at)
    c.put(jaw(tilt + gape), hinge)
    c.put(skull(tilt), at)
    c.put(horns(tilt, True), at)


# --- the limbs ------------------------------------------------------------------------------------

def angle(a, b):
    """Degrees that turn a part that hangs down from a so that it ends at b."""
    return turned(math.degrees(math.atan2(a[0] - b[0], b[1] - a[1])), 3)


@part
def paw(c, deg):
    """The wrist at 0, the sole at 11: four toes with claws."""
    x = Place((0, 0), deg)
    flesh(c, [([x(p) for p in q], R, z) for q, R, z in (([(-8, -4), (7, -5), (13, 3), (15, 10), (-9, 11), (-11, 4)], 7, 0), ([(-9, 3), (-2, 2), (0, 11), (-10, 11)], 4, 1), ([(-3, 2), (4, 1), (6, 11), (-3, 11)], 4, 2), ([(4, 1), (11, 2), (14, 11), (4, 11)], 4, 3))])
    for u, l in ((-8, 7), (-1, 8), (6, 9), (12, 9)):
        c.spine(x, [(u - 1, 6), (u + l * .6, 7), (u + l, 12)], 4, .8, BONE, 3)


@part
def foreleg(c, up, down, near):
    """The shoulder at 0; to the elbow at `up`, on to the wrist at `down`."""
    a = Place((0, 0), up)
    b = Place(a((0, UPPER)), down)
    A, B = (lambda pts: [a(p) for p in pts]), (lambda pts: [b(p) for p in pts])
    flesh(c, [
        (A([(-13, -14), (0, -19), (12, -12), (14, 2), (9, 16), (5, UPPER + 4), (-6, UPPER + 5), (-11, 14), (-15, 0)]), 11, 3),
        (A([(-2, -12), (9, -9), (11, 4), (5, 14), (-2, 8)]), 8, 7),
        (B([(-9, -7), (0, -10), (8, -4), (9, 6), (6, 16), (6, FORE + 2), (-6, FORE + 2), (-6, 14), (-9, 4)]), 7, 2),
        (B([(1, -3), (7, 0), (6, 12), (2, 17), (-1, 8)]), 5, 4),
    ], folds=[A([(-6, -8), (-3, 4), (-5, 14)]), B([(-3, 2), (-1, 10), (-2, 18)])])
    # greaves of shell down the front, a spur at the elbow
    c.spine(b, [(-7, -4), (-15, -7), (-20, -14)], 6, 1, BONE, 3)
    c.slab(b, [(3, 12), (8, 10), (11, 15), (8, 21), (5, 27), (1, 20)], SHELL, 3, ((8, 9), (4, 27)))
    c.slab(b, [(1, 2), (6, -4), (12, 1), (12, 8), (8, 18), (2, 11)], SHELL, 4, ((7, -5), (7, 19)))
    c.crack(b, (6, 1), (9, 4), (7, 8))
    # hair from the shoulder down over the elbow
    for px, py, d, l, s in ((-13, 6, 105, 11, 1), (-12, 13, 100, 12, 2), (-8, 18, 100, 13, 2), (-3, 21, 98, 11, 2)):
        c.tuft(a, (px, py), d, l, 7, MANE, s)


@part
def hindleg(c, up, down):
    """The hip at 0; to the knee at `up`, on to the hock at `down`: a haunch in scales."""
    a = Place((0, 0), up)
    b = Place(a((0, THIGH)), down)
    A, B = (lambda pts: [a(p) for p in pts]), (lambda pts: [b(p) for p in pts])
    flesh(c, [
        (A([(-14, -14), (0, -20), (14, -12), (16, 4), (10, 18), (6, THIGH + 5), (-6, THIGH + 3), (-13, 14), (-17, 0)]), 12, 3),
        (A([(-4, -12), (8, -10), (11, 4), (6, 18), (-1, 12)]), 8, 6),
        (B([(-8, -7), (2, -9), (9, -3), (7, 8), (4, 14), (5, SHIN + 3), (-5, SHIN + 3), (-6, 12), (-10, 3)]), 6.5, 2),
    ], folds=[A([(-9, -6), (-7, 6), (-9, 14)]), A([(10, -8), (13, 2), (9, 12)]), B([(-2, 0), (0, 8), (-1, 16)])])
    # scales from the rump to the knee, each over the one below it
    haunch = smooth([(-14, -12), (0, -18), (13, -11), (14, 3), (9, 16), (3, 22), (-6, 20), (-12, 12), (-15, 0)])
    for j in reversed(range(9)):
        for i in range(-3, 4):
            u, v = i * 6.4 + (3.2 if j % 2 else 0), -17 + j * 4.7
            if inside(haunch, u, v + 1):
                lit = .55 + u / 28 - v / 30 + (rnd(i, j, 7) - .5) * .4
                c.slab(a, [(u - 3.6, v - 3), (u + 3.4, v - 3), (u + 3.6, v + 1), (u + .4, v + 4.6), (u - 3.4, v + 1.4)], SCALE, 1 + (lit > .1) + (lit > .5) + (lit > .95), dark=1)
    c.slab(b, [(2, 2), (8, 0), (10, 7), (6, 19), (1, 11)], SHELL, 3, ((7, -1), (6, 20)))
    c.slab(b, [(-2, -8), (4, -14), (12, -11), (15, -3), (10, 7), (3, 4)], SHELL, 4, ((8, -14), (8, 8)))
    c.spine(b, [(10, -7), (17, -11), (20, -19)], 5.5, 1, BONE, 4)
    c.crack(b, (4, -9), (7, -6), (5, -2))


@part
def hoof(c, deg):
    """The hock at 0, the toes at 14 ahead: long toes with great claws."""
    x = Place((0, 0), deg)
    flesh(c, [([x(p) for p in q], R, z) for q, R, z in (([(-6, -5), (4, -5), (8, 4), (16, 8), (18, 14), (-2, 14), (-4, 7), (-8, 1)], 5.5, 0), ([(2, 5), (9, 5), (12, 14), (1, 14)], 4, 2), ([(8, 6), (15, 8), (18, 14), (8, 14)], 3.6, 3))])
    c.spine(x, [(-6, 0), (-11, 3), (-12, 9)], 4.4, 1, BONE, 3)
    for u, l in ((1, 8), (8, 9), (14, 9)):
        c.spine(x, [(u, 9), (u + l * .6, 10), (u + l, 15)], 4, .8, BONE, 3)


def within(a, b, far):
    """b, or as near to it as a limb from a is long."""
    k = min(1, far / max(.01, math.dist(a, b)))
    return (a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k)


def fore(c, sh, wrist, toe, near):
    wrist = within(sh, wrist, UPPER + FORE - .5)
    el = beasts.ik(sh, wrist, UPPER, FORE, -1)
    out = Hide()
    out.put(paw(turned(toe)), wrist)
    out.put(foreleg(angle(sh, el), angle(el, wrist), near), sh)
    c.put(out if near else out.dimmer())


def hind(c, hip, hock, toe, near):
    hock = within(hip, hock, THIGH + SHIN - .5)
    kn = beasts.ik(hip, hock, THIGH, SHIN, 1)
    out = Hide()
    out.put(hoof(turned(toe)), hock)
    out.put(hindleg(angle(hip, kn), angle(kn, hock)), hip)
    c.put(out if near else out.dimmer())


# --- the poses ------------------------------------------------------------------------------------

STAND = dict(by=(0, 0), tilt=0, near=(94, 117, 0), far=(116, 115, 0), feet=((36, 114, 0), (60, 112, 0)), head=(0, 0, 0), gape=9, wings=(-18, -18), curl=1.0, swing=0.0, t=0.0, blow=0.0)


def draw(**pose):
    p = dict(STAND, **pose)
    c, tilt = Hide(), p["tilt"]
    hip = (HIP[0] + p["by"][0], HIP[1] + p["by"][1])
    x = local(tilt)
    at = lambda q: (hip[0] + x(q)[0], hip[1] + x(q)[1])
    wind = lambda lag: math.sin(2 * math.pi * (p["t"] - lag))
    nk = at(NECK)
    nk = (nk[0] + p["head"][0], nk[1] + p["head"][1])
    ht = turned(p["head"][2])
    c.put(wing(turned(p["wings"][1] + 30), True).dimmer(), at(FAR_WING))
    fore(c, at(FAR_SHOULDER), p["far"][:2], p["far"][2], False)
    hind(c, at(FAR_HIP), p["feet"][1][:2], p["feet"][1][2], False)
    tail(c, at(TAIL), p["curl"], p["swing"])
    c.put(trunk(tilt), hip)
    c.put(shell(tilt), hip)
    hind(c, at(HIP), p["feet"][0][:2], p["feet"][0][2], True)
    c.put(wing(turned(p["wings"][0]), False), at(WING))
    head(c, nk, ht, p["gape"], "far")
    fore(c, at(SHOULDER), p["near"][:2], p["near"][2], True)
    mane(c, nk, turned((tilt + ht) / 2), lambda i: p["blow"] + 1.1 * wind(i * .07))
    head(c, nk, ht, p["gape"], "near")
    f = Fig()
    n = canvas()
    f.paint({(u - round(MIDDLE * K) + n // 2, v - round(GROUND * K) + n): s for (u, v), s in c.px.items() if v < GROUND * K}, False)
    return f


def stride(k, reach, up, down=.6):
    """One limb's stride at k: how far ahead of its middle it is, how high, and how far through its swing (0 on the ground)."""
    k %= 1.0
    if k < down:
        return reach * (1 - 2 * k / down), 0, 0
    q = (k - down) / (1 - down)
    return -reach * math.cos(math.pi * q), up * math.sin(math.pi * q), q


def idle(i, n=8):
    """A slow breath, the wings and the mane after it."""
    k = i / n
    up = lambda lag: -.5 - 1.1 * math.sin(2 * math.pi * (k - lag))
    return draw(by=(0, up(0)), head=(0, up(.15) - up(0), 0), t=k, wings=(-18 + 4 * math.sin(2 * math.pi * (k - .2)), -18 + 4 * math.sin(2 * math.pi * (k - .3))), swing=5 * math.sin(2 * math.pi * k))


def walk(i, n=10):
    """A prowl: the hind foot of a side comes down, then the paw before it."""
    k = i / n
    paws, feet = [], []
    for x, y, lag in ((93, 117, 0), (114, 115, .5)):
        u, h, q = stride(k + lag, 14, 11)
        paws.append((x + u, y - h, 34 * math.sin(math.pi * q) if q else 0))
    for x, y, lag in ((37, 114, .75), (59, 112, .25)):
        u, h, q = stride(k + lag, 13, 9)
        toe = 30 * math.cos(math.pi * q * .5) ** 2 if q else 0
        feet.append((x + u, y - h - 12 * math.sin(math.radians(toe)), toe))
    sink = 1.6 * math.cos(4 * math.pi * (k - .1))
    return draw(by=(0, sink - 1), near=paws[0], far=paws[1], feet=feet, head=(1, 2 + 1.6 * math.cos(4 * math.pi * (k - .24)) - sink, 0), t=k * 2, blow=1.5 + math.cos(4 * math.pi * k),
                wings=(-24 + 5 * math.cos(4 * math.pi * (k - .15)), -24 + 5 * math.cos(4 * math.pi * (k - .25))), swing=9 * math.sin(2 * math.pi * k))


def run(i, n=6):
    """Its charge: a bound, both paws, then both hind feet, horns down."""
    k = i / n
    c, s = math.cos(2 * math.pi * k), math.sin(2 * math.pi * k)
    lift = lambda v, h: max(0, v) * h
    paws = [(100 + 24 * c + dx, 117 - dy - lift(-s, 20), 40 * max(0, -s) - 18 * max(0, c)) for dx, dy in ((0, 0), (15, 2))]
    feet = [(43 - 20 * c + dx, 114 - dy - lift(s, 16), 34 * max(0, s)) for dx, dy in ((0, 0), (17, 2))]
    return draw(by=(3, -3 - 3 * s), tilt=6 * round(-1.4 * c), near=paws[0], far=paws[1], feet=feet, head=(4, 8 + 3 * s, 14), gape=14, t=k, blow=6 + c, wings=(-50 + 10 * s, -50 + 10 * s), curl=.7, swing=-14 - 6 * c)


CUT = 126  # below this the ground hides it


def risen(d, **pose):
    """The same `d` deeper: what is under the ground is not seen."""
    f = draw(**pose)
    n = canvas()
    low = n - round((GROUND - CUT) * K)
    f.px = {(x, y + round(d * K)): v for (x, y), v in f.px.items() if y + round(d * K) < low}
    return f


def frames():
    planted = ((32, 114, 0), (57, 112, 0))
    roar = dict(by=(-2, 1), tilt=-6, feet=planted, near=(97, 117, 0), far=(120, 115, 0), gape=33, curl=1.15)
    return {
        "idle": [idle(i) for i in range(8)],
        "walk": [walk(i) for i in range(10)],
        "run": [run(i) for i in range(6)],
        "wind": [
            draw(by=(-3, 2), tilt=-6, near=(100, 104, 20), feet=planted, head=(-3, -2, -6), gape=14, wings=(0, 0), t=.2, blow=-1, swing=8),
            draw(by=(-6, 0), tilt=-18, near=(112, 78, -40), far=(131, 82, -40), feet=planted, head=(-5, -3, -18), gape=26, wings=(0, -6), t=.3, blow=3, swing=18, curl=1.1),
            draw(by=(-7, -1), tilt=-24, near=(113, 64, -58), far=(133, 68, -58), feet=planted, head=(-6, -3, -24), gape=32, wings=(6, 0), t=.35, blow=4, swing=22, curl=1.1),
        ],
        "hit": [
            draw(by=(3, 0), tilt=-6, near=(136, 74, -80), far=(146, 84, -70), feet=planted, head=(4, 0, 0), gape=32, wings=(-12, -12), t=.4, blow=7, swing=-6, curl=.85),
            draw(by=(9, 6), tilt=12, near=(133, 116, -18), far=(147, 113, -18), feet=planted, head=(5, 4, 14), gape=18, wings=(-42, -42), t=.5, blow=-5, swing=-16, curl=.8),
            draw(by=(8, 5), tilt=12, near=(131, 117, -6), far=(146, 115, -6), feet=planted, head=(4, 4, 12), gape=4, wings=(-48, -48), t=.6, blow=-3, swing=-10, curl=.85),
        ],
        "rest": [
            draw(by=(6, 4), tilt=6, near=(122, 117, 0), far=(138, 115, 0), feet=((35, 114, 0), (59, 112, 0)), head=(3, 3, 6), gape=8, wings=(-36, -36), t=.7, blow=1, swing=-2),
            draw(by=(3, 1), near=(106, 110, 24), far=(126, 115, 0), feet=((36, 114, 0), (60, 112, 0)), head=(1, 1, 0), wings=(-24, -24), t=.85, blow=1),
        ],
        "roar": [
            draw(by=(-2, 4), tilt=0, near=(97, 117, 0), far=(120, 115, 0), feet=planted, head=(-4, 8, 18), gape=4, wings=(-42, -42), t=.1, blow=-3, curl=.9),
            draw(**dict(roar, head=(-2, -5, -20), wings=(-6, -12), t=.25, blow=5, swing=12)),
            draw(**dict(roar, head=(-1, -7, -26), wings=(6, 0), t=.4, blow=8, swing=16)),
            draw(**dict(roar, head=(0, -6, -26), wings=(0, -6), t=.55, blow=6, swing=13)),
            draw(**dict(roar, head=(-1, -7, -24), wings=(6, 0), t=.7, blow=8, swing=16)),
            draw(**dict(roar, head=(-1, -3, -12), gape=16, wings=(0, 0), t=.85, blow=3, swing=6)),
        ],
        "rise": [
            risen(96, head=(0, -6, -24), gape=20, wings=(-54, -54), blow=-3, near=(96, 112, 0), far=(118, 110, 0)),
            risen(78, tilt=-12, near=(118, 48, -50), far=(134, 60, -40), feet=planted, head=(0, -6, -26), gape=30, wings=(-54, -54), blow=-4),
            risen(60, tilt=-18, near=(128, 66, -30), far=(142, 74, -30), feet=planted, head=(0, -6, -26), gape=33, wings=(-48, -48), blow=-5, swing=-8),
            risen(42, tilt=-24, near=(127, 84, -10), far=(141, 90, -10), feet=planted, head=(1, -6, -24), gape=33, wings=(-36, -36), blow=-5, swing=-8),
            risen(24, tilt=-24, near=(122, 100, 0), far=(138, 104, 0), feet=planted, head=(1, -4, -20), gape=26, wings=(-18, -18), blow=-4),
            risen(10, tilt=-18, near=(114, 112, 0), far=(133, 113, 0), feet=planted, head=(0, 0, -6), gape=14, wings=(6, 0), blow=0, swing=8),
            risen(0, by=(-1, 5), tilt=-6, near=(102, 117, 0), far=(124, 115, 0), feet=planted, head=(-2, 6, 14), gape=6, wings=(-12, -12), blow=4),
        ],
        "die": [
            draw(by=(-3, -2), tilt=-12, near=(108, 92, -20), far=(126, 100, -10), feet=planted, head=(-4, -6, -26), gape=33, wings=(6, 0), blow=5, swing=14),
            draw(by=(0, 6), tilt=0, near=(104, 117, 0), far=(124, 115, 0), feet=((35, 114, 0), (59, 112, 0)), head=(-2, -2, -12), gape=28, wings=(6, 0), blow=3),
            draw(by=(3, 16), tilt=6, near=(108, 117, 10), far=(127, 115, 10), feet=((34, 114, 0), (59, 112, 0)), head=(0, 6, 8), gape=16, wings=(-30, -24), blow=-4, curl=.8),
            draw(by=(5, 27), tilt=12, near=(113, 117, 14), far=(131, 115, 14), feet=((31, 114, 0), (57, 112, 0)), head=(1, 9, 16), gape=8, wings=(-54, -48), blow=-6, curl=.55, swing=-10),
            draw(by=(5, 33), tilt=6, near=(116, 117, 14), far=(133, 115, 14), feet=((29, 114, 0), (56, 112, 0)), head=(2, 12, 18), gape=6, wings=(-66, -60), blow=-2, curl=.25, swing=-14),
            draw(by=(5, 35), tilt=6, near=(116, 117, 14), far=(133, 115, 14), feet=((29, 114, 0), (56, 112, 0)), head=(2, 14, 20), gape=2, wings=(-72, -66), blow=0, curl=.1, swing=-14),
        ],
    }


def face():
    """The head alone, for the screen."""
    c = Hide()
    at = (24, 50)
    head(c, at, 0, 24, "far")
    mane(c, at, 0, lambda i: 0)
    head(c, at, 0, 24, "near")
    f = Fig()
    f.paint({(u, v): s for (u, v), s in c.px.items() if 0 <= u < 60 and 0 <= v < 60}, False)
    return f


def canvas():
    return 2 * round(N * K / 2)


def build():
    global K
    for name, K in SIZES:
        for made in MADE:
            made.cache_clear()
        n = canvas()
        PACK.add("chimera", n, 2 * round(CELL * K / 2), frames(), (round((140 - MIDDLE) * K) + n // 2, round(30 * K)))
        it = PACK.kinds[name] = PACK.kinds.pop("chimera")
        it["info"]["k"] = round(1.9 * K, 2)
    K = .7
    for made in MADE:
        made.cache_clear()
    PACK.add("mega_face", 60, 90, {"idle": [face()]})
    K = 1.0
