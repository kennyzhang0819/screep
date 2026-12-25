"""The Architect's army: machines of gold that open like flowers round a prism. Curved plates laid like petals or
feathers over an indigo frame, never touching the glass they turn on; no wheels, no turrets, no straight walls, no faces.
See docs/missions/commanders.md."""
import math
import core
from core import Fig, Tool, INK, PACK, rnd
from kit import stroke, spline, plate
from forge import oval, run
from army import centred
from machines import add
from rig import AIMS

core.RAMPS.update({
    "gild":   ["#38180d", "#7d4413", "#c07f1d", "#ecb43a", "#ffe07e", "#fffbe2"],
    "indigo": ["#0f0b22", "#231b48", "#3b3072", "#5a4da0", "#8b80cc", "#cfc8f2"],
    "prism":  ["#0c2a52", "#1668a4", "#27b3da", "#76e9f0", "#cffcf6", "#ffffff"],
    "blush":  ["#4a1246", "#a1307e", "#e4609f", "#ff9fbd", "#ffd6dc", "#ffffff"],
})
GOLD, NIGHT, GLASS, ROSE = "gild", "indigo", "prism", "blush"
TAU = 2 * math.pi
wave = lambda t, ph=0.0: math.sin(TAU * (t + ph))


# --- what they are made of -----------------------------------------------------------------------------------
def leaf(f, x, y, deg, L, W, bend=0.0, base=2.8, ramp=GOLD, fat=0.36):
    """One plate of gold: folded down its middle, its upper edge bright."""
    plate(f, x, y, deg, L, W, ramp, bend, base, True, 0.0, fat)


def gem(f, x, y, L, W, deg=-90, t=0.0, dull=0):
    """A long prism, cut in facets, a warm side and a cool one, a light that climbs it."""
    a = math.radians(deg)
    ux, uy = math.cos(a), math.sin(a)
    cells = {}
    R = int(L / 2 + W) + 2
    for Y in range(int(y) - R, int(y) + R + 1):
        for X in range(int(x) - R, int(x) + R + 1):
            u, v = (X - x) * ux + (Y - y) * uy, -(X - x) * uy + (Y - y) * ux
            w = W / 2.0 * min(1.0, (L / 2.0 - abs(u)) / (L * 0.26) + 0.12)
            if abs(u) > L / 2.0 or abs(v) > w + 0.1:
                continue
            e = v / max(0.6, w)
            ramp, s = (ROSE, 2.4) if e < -0.38 else (GLASS, 4.4) if e < 0.12 else (GLASS, 3) if e < 0.6 else (GLASS, 2)
            if abs(u) > L * 0.24:
                s += 0.8 if u > 0 else -0.6
            if abs((u / L + 0.5) - (t % 1.0)) < 0.10:
                s += 1.0
            cells[X, Y] = (ramp, max(1, min(5, round(s - dull))))
    f.paint(cells)


def ribbon(f, pts, w, ramp=NIGHT, base=2.6, tip=None):
    """The frame: a slim bar that bends. A long straight one is laid in pieces, or it would break up into dots."""
    if len(pts) == 2:
        n = max(1, math.ceil(math.hypot(pts[1][0] - pts[0][0], pts[1][1] - pts[0][1]) / 8.0))
        pts = [(pts[0][0] + (pts[1][0] - pts[0][0]) * k / n, pts[0][1] + (pts[1][1] - pts[0][1]) * k / n) for k in range(n + 1)]
    stroke(f, pts, w, ramp, base, 1.2, 0.3, tip=tip)


def gait(i, ph, n=8, stride=3.0, lift=3.0):
    q = (i / n + ph) % 1.0
    if q < 0.5:
        return stride * (1 - 4 * q), 0.0
    s = (q - 0.5) * 2
    return stride * (2 * s - 1), lift * math.sin(math.pi * s)


def shank(f, hip, foot, knee, w=1.6, dark=0.0, petal=1.0):
    """A leg like a heron's: indigo, a gold sheath over the thigh and another down the shin, standing on a point."""
    ribbon(f, [hip, knee], (w, w * 0.8), NIGHT, 2.5 - dark)
    ribbon(f, [knee, foot], (w * 0.8, max(0.75, w * 0.5), 0.72), GOLD, 2.8 - dark)
    f.dot(GOLD, 4 - round(dark), (round(foot[0]), round(foot[1]))); f.dot(GLASS, 5 - round(dark), (round(foot[0]), round(foot[1]) - 1))
    a = math.degrees(math.atan2(knee[1] - hip[1], knee[0] - hip[0]))
    b = math.degrees(math.atan2(foot[1] - knee[1], foot[0] - knee[0]))
    d = math.hypot(knee[0] - hip[0], knee[1] - hip[1])
    leaf(f, hip[0], hip[1], a, d * 1.15, w * 3.0 * petal, 0, 2.8 - dark)
    leaf(f, knee[0] - 1.5 * math.cos(math.radians(b)), knee[1] - 1.5 * math.sin(math.radians(b)), b, math.hypot(foot[0] - knee[0], foot[1] - knee[1]) * 0.6, w * 2.4 * petal, 0, 3.0 - dark)
    f.dot(GLASS, 5 - round(dark), (round(knee[0]), round(knee[1])))


def rays(f, x, y, deg, k, n=3):
    """What a prism does with its light as it fires."""
    for i in range(n):
        a = math.radians(deg + (i - (n - 1) / 2.0) * 13)
        for j in range(2, 3 + k * 3):
            f.dot((ROSE, GLASS, GOLD)[i % 3], 5 if j < 2 + k * 2 else 4, (round(x + j * math.cos(a)), round(y + j * math.sin(a))))


# --- the seed: gathers and builds ----------------------------------------------------------------------------
def seed(t=0.0, d=(0, 0), open_=0.2, beam=0):
    """A bud that floats; it works by opening and letting its light out."""
    f = Fig()
    x, y = 8 + d[0], 8 + d[1] + round(0.8 * wave(t))
    for s, dk in ((-1, 0.6), (1, 0.0)):
        leaf(f, x + s * 1.0, y + 4, -90 + s * (24 + 46 * open_), 11, 5.4, s * 2.0, 2.4 - dk + (0.6 if s > 0 else 0))
    gem(f, x, y + 0.5, 8, 4.4, -90, t)
    for s in (-1, 1):
        leaf(f, x + s * 1.4, y + 5, -90 + s * (52 + 40 * open_), 9.5, 4.6, s * 2.2, 2.7 + 0.4 * s)
    leaf(f, x, y + 4, 90, 6.5, 3.6, 0, 2.7)
    if beam:
        rays(f, x + 5, y + 4, 40, beam, 3)
    return f


def seeds():
    A = {"idle": [seed(k / 4.0) for k in range(4)], "walk": [seed(k / 4.0, open_=0.05) for k in range(4)],
         "loop": [seed(k / 7.0, (0, 0), o, b) for k, (o, b) in enumerate(((0.3, 0), (0.6, 0), (0.9, 1), (1.0, 2), (1.0, 1), (0.8, 2), (0.5, 0)))]}
    return A, (14, 12), {}


# --- the blade: two crescents and the spark between them ------------------------------------------------------
def crescents(t=0.0, d=(0, 0), deg=0.0, apart=0.0, cut=0):
    """Two sickles of gold that chase each other round a splinter of glass. It has no front until it strikes."""
    f = Fig()
    x, y = 10 + d[0], 11 + d[1] + round(0.8 * wave(t))
    for n in range(2):
        a = math.radians(deg + 180 * n)
        r = 4.0 + apart
        cx, cy = x + r * math.cos(a), y + r * 0.9 * math.sin(a)
        T = lambda u: (x + (8.6 + apart) * math.cos(a + u), y + (8.6 + apart) * 0.92 * math.sin(a + u))
        P = [T(-1.25), T(-0.55), T(0.25), T(1.05)]
        ribbon(f, P, (0.5, 2.3, 2.2, 0.4), GOLD, 2.9 + 0.5 * (n == 0))
        I = [(x + (6.9 + apart) * math.cos(a + u), y + (6.9 + apart) * 0.92 * math.sin(a + u)) for u in (-0.7, -0.1, 0.5)]
        ribbon(f, I, (0.4, 0.8, 0.4), NIGHT, 2.6)
        if cut:
            for k in range(7):
                q = a - 1.3 - k * 0.14
                f.dot(GLASS if k < 4 else ROSE, 5 if k < 3 else 4, (round(x + (9.5 + apart) * math.cos(q)), round(y + (9.5 + apart) * 0.92 * math.sin(q))))
    gem(f, x, y, 8, 4, deg * 0.25 - 90, t)
    return f


def crescent_anims():
    A = {"idle": [crescents(k / 8.0, deg=k * 22.5) for k in range(8)], "walk": [crescents(k / 8.0, deg=k * 45.0) for k in range(8)],
         "wind": [crescents(0.1, (-1, 0), -30, -1.0), crescents(0.2, (-2, 0), -80, -1.8)],
         "hit": [crescents(0.4, (2, 0), 30, 1.5, 1), crescents(0.6, (4, 0), 140, 2.2, 1), crescents(0.8, (3, 0), 250, 1.2, 1)], "rest": [crescents(0.9, (1, 0), 310), crescents(1.0, (0, 0), 350)]}
    return A, (18, 11), {}


# --- the lancer: four legs and a splinter of light -----------------------------------------------------------------
def strider(t=0.0, i=None, d=(0, 0), aim=0, fire=0, back=0.0):
    f = Fig()
    x, y = d
    G = 34
    F = ((1, 0.0, 5), (37, 0.5, 34), (9, 0.5, 1), (30, 0.0, 38))
    H = ((14, 21), (24, 21), (14, 22), (24, 22))

    def put(n, dark):
        dx, up = gait(i, F[n][1], stride=3.4, lift=3.4) if i is not None else (0, 0)
        foot = (F[n][0] + dx, G - up)
        knee = (F[n][2] + dx * 0.5 + x * 0.5, (15 if n < 2 else 13) + y - up * 0.4)
        shank(f, (H[n][0] + x, H[n][1] + y), foot, knee, 1.2 if dark else 1.4, dark, 0.85)
    put(0, 0.9); put(1, 0.9)
    a = math.radians(aim)
    c = (20 + x - back * math.cos(a), 11 + y - back * math.sin(a))
    # a long splinter of glass in a gold bow, a train of feathers behind it
    for k, (g, L) in enumerate(((168, 15), (184, 17), (200, 14))):
        leaf(f, 14 + x, 14 + y, g, L, 5.0, 2 - k, 2.2 + 0.3 * k, NIGHT if k == 1 else GOLD)
    ribbon(f, [(19 + x, 23 + y), (19 + x, 18 + y), (c[0], c[1] + 2)], (3.6, 2.4, 1.8), NIGHT, 2.4)
    gem(f, c[0] + 4 * math.cos(a), c[1] + 4 * math.sin(a), 27, 7.6, aim, t)
    leaf(f, 26 + x, 23 + y, 182, 15, 7.4, -3, 3.0)
    for k, dk in ((1, 0.3), (-1, 0.0)):  # the bow, two horns either side of the glass
        P = [(c[0] - 6 * math.cos(a), c[1] - 6 * math.sin(a))]
        for u, v in ((-2, 5.0), (6, 6.4), (13, 4.0)):
            P.append((c[0] + u * math.cos(a) - k * v * math.sin(a), c[1] + u * math.sin(a) + k * v * math.cos(a)))
        ribbon(f, P, (1.6, 1.7, 1.2, 0.5), GOLD, 3.1 - dk)
    put(2, 0.0); put(3, 0.0)
    if fire:
        rays(f, c[0] + 18 * math.cos(a), c[1] + 18 * math.sin(a), aim, fire)
    return f


def striders():
    A = {"idle": [strider(k / 4.0, None, (0, (0, 0, 1, 1)[k]), -6) for k in range(4)], "walk": [strider(k / 8.0, k, (0, (0, -1, -1, 0)[k % 4]), -4) for k in range(8)]}
    tips = []
    for n, aim in enumerate(AIMS):
        a = math.radians(aim)
        tips.append((20 + 18 * math.cos(a), 11 + 18 * math.sin(a)))
        A["wind@%d" % n] = [strider(0.8, None, (0, 1), aim, 0, 1)]
        A["hit@%d" % n] = [strider(0.4, None, (-1, 0), aim, 3, 3), strider(0.6, None, (-1, 0), aim, 2, 2), strider(0.8, None, (0, 0), aim, 0, 1)]
        A["hold@%d" % n] = [strider(0.0, None, (0, 0), aim)]
    return A, tips[2], {"tips": tips}


# --- the halo: a lens among feathers ----------------------------------------------------------------------------------
def halo(t=0.0, d=(0, 0), open_=0.5, on=0):
    """Eleven gold feathers standing round a lens. They spread when it pours its light out."""
    f = Fig()
    x, y = 16 + d[0], 15 + d[1] + round(0.9 * wave(t))
    n = 11
    for row, (L, W, r, base) in enumerate(((13 + 3 * open_, 5.4, 6.0, 2.3), (8.5 + 2 * open_, 4.8, 5.0, 3.0))):
        for k in range(n):
            a = 360.0 * (k + 0.5 * row) / n + 18 * t * (1 - 2 * row)
            q = (x + r * math.cos(math.radians(a)), y + r * math.sin(math.radians(a)))
            leaf(f, q[0], q[1], a + 14 * (1 - open_) * (1 if row == 0 else -1), L, W, 1.5, base - 0.8 * math.sin(math.radians(a)) * 0.6, GOLD if row == 0 or k % 2 else NIGHT)
    lens = {}
    for q in oval(x, y, 6.4, 6.4):
        u, v = (q[0] - x) / 6.4, (q[1] - y) / 6.4
        e = math.hypot(u, v)
        w = u * 0.8 + v * 0.6 + 0.2 * wave(t)
        lens[q] = (GOLD, 4 if v < 0 else 2) if e > 0.84 else (ROSE, 2) if w < -0.55 else (ROSE, 3) if w < -0.35 else (GLASS, 2) if w < -0.05 else (GLASS, 3) if w < 0.3 else (GLASS, 4) if w < 0.6 else (GLASS, 5)
    f.paint(lens)
    f.dot(GLASS, 5, (round(x) - 2, round(y) - 3), (round(x) - 1, round(y) - 3), (round(x) - 3, round(y) - 2))
    if on:
        for k in range(6):
            a = TAU * (k / 6.0 + t * 0.5)
            f.dot((GLASS, ROSE, GOLD)[k % 3], 5, (round(x + (17 + on) * math.cos(a)), round(y + (16 + on) * math.sin(a))))
    return f


def halos():
    A = {"idle": [halo(k / 4.0, open_=0.35 + 0.1 * wave(k / 4.0)) for k in range(4)], "walk": [halo(k / 4.0, open_=0.15) for k in range(4)], "loop": [halo(k / 4.0, (0, 0), 1.0, 1 + k % 2) for k in range(4)],
         "wind": [halo(0.1, (0, 0), 0.0)], "hit": [halo(0.2, (0, 0), 1.0, 2), halo(0.3, (0, 0), 0.9, 1), halo(0.4, (0, 0), 0.7)], "hold": [halo(0.0, open_=0.5)]}
    return A, (24, 15), {}


# --- the bulwark: a shell that opens into a wall ------------------------------------------------------------------------
def bulwark(t=0.0, i=None, d=(0, 0), open_=0.0, lunge=0.0):
    """Low, broad and slow. Its back is nine plates shut over a prism; raised, they stand round it like a peacock's tail."""
    f = Fig()
    x, y = d
    G = 38
    F = ((3, 0.0), (36, 0.5), (11, 0.5), (30, 0.0))
    H = ((12, 26), (28, 26), (15, 27), (26, 27))

    def put(n, dark):
        dx, up = gait(i, F[n][1], stride=3.0, lift=3.0) if i is not None else (0, 0)
        s = -1 if F[n][0] < 20 else 1
        shank(f, (H[n][0] + x, H[n][1] + y), (F[n][0] + dx, G - up), (F[n][0] - s * 1.5 + dx * 0.5 + x * 0.5, 23 + y - up * 0.5), 2.0 if dark else 2.4, dark, 1.15)
    put(0, 0.9); put(1, 0.9)
    ribbon(f, [(8 + x, 27 + y), (20 + x, 30 + y), (33 + x, 27 + y)], (3.4, 5.2, 3.4), NIGHT, 2.1)
    c = (20 + x, 26 + y)
    gem(f, c[0], c[1] - 8 - 3 * open_, 17, 9, -90, t)
    for row, (n, L, W, base) in enumerate(((9, 23, 9.4, 2.4), (7, 16, 9, 2.9))):
        for k in range(n):
            u = -1 + 2.0 * k / (n - 1)
            shut = -90 + u * 88
            a = shut * (1 - 0.0 * open_)
            r = 3 + 6 * open_
            q = (c[0] + r * math.cos(math.radians(a)) + u * 6 * (1 - open_), c[1] - 1 + r * math.sin(math.radians(a)) * 0.8)
            leaf(f, q[0], q[1], a + (0 if open_ else -u * 14), L * (0.78 + 0.3 * open_), W * (1 - 0.35 * open_), -u * 4 * (1 - open_), base + 0.5 * u, GOLD if (k + row) % 2 == 0 or row else NIGHT)
    if open_ > 0.5:
        gem(f, c[0], c[1] - 9, 13, 7, -90, t)
    # the brow it pushes with
    leaf(f, 26 + x + lunge, 30 + y, 8, 17, 8, -3, 2.7); leaf(f, 25 + x + lunge, 27 + y, -10, 16, 7.4, 3, 3.1)
    f.dot(GLASS, 5, (round(33 + x + lunge), round(27 + y)), (round(34 + x + lunge), round(27 + y))); f.dot(GLASS, 4, (round(32 + x + lunge), round(27 + y)))
    put(2, 0.0); put(3, 0.0)
    return f


def bulwarks():
    A = {"idle": [bulwark(k / 4.0, None, (0, (0, 0, 1, 1)[k])) for k in range(4)], "walk": [bulwark(k / 8.0, k, (0, (0, -1, -1, 0)[k % 4])) for k in range(8)],
         "wind": [bulwark(0.1, None, (-1, 0), 0.4), bulwark(0.2, None, (-2, 1), 0.8, -2)], "hit": [bulwark(0.4, None, (2, 0), 1.0, 3), bulwark(0.6, None, (4, 0), 1.0, 5), bulwark(0.8, None, (3, 0), 0.8, 3)],
         "rest": [bulwark(0.9, None, (1, 0), 0.5), bulwark(1.0, None, (0, 0), 0.2)], "hold": [bulwark(k / 2.0, None, (0, 0), 1.0) for k in range(2)]}
    return A, (42, 27), {}


# --- the heron: three legs as tall as a tower ----------------------------------------------------------------------------
def heron(t=0.0, i=None, d=(0, 0), aim=10, fire=0):
    f = Fig()
    x, y = d
    G = 70
    F = ((6, 0.0, (4, 18)), (44, 0.33, (44, 20)), (25, 0.67, (18, 12)))
    H = ((22, 21), (30, 21), (26, 22))

    def put(n, dark):
        dx, up = gait(i, F[n][1], stride=5.5, lift=6) if i is not None else (0, 0)
        shank(f, (H[n][0] + x, H[n][1] + y), (F[n][0] + dx, G - up), (F[n][2][0] + dx * 0.5 + x, F[n][2][1] + y - up * 0.4), 1.7 if dark else 2.0, dark, 1.0)
    put(0, 0.9); put(1, 0.9)
    # train: long feathers swept behind
    for k, (a, L) in enumerate(((172, 24), (184, 27), (197, 25), (211, 20))):
        leaf(f, 24 + x, 17 + y, a + 2 * wave(t, k * 0.2), L, 6.4, 3 - k, 2.2 + 0.25 * k, NIGHT if k == 1 else GOLD)
    ribbon(f, [(18 + x, 21 + y), (27 + x, 20 + y), (35 + x, 14 + y)], (3.4, 4.6, 2.4), NIGHT, 2.4)
    # breast and neck, and for a head a crescent holding a prism
    leaf(f, 22 + x, 22 + y, -8, 16, 8.6, -3, 2.7); leaf(f, 22 + x, 17 + y, -18, 17, 7.6, 4, 3.1)
    c = (40 + x, 8 + y)
    ribbon(f, [(33 + x, 16 + y), (38 + x, 13 + y), c], (2.2, 1.7, 1.4), NIGHT, 2.6)
    a = math.radians(aim)
    for s, dk in ((1, 0.4), (-1, 0.0)):
        P = [(c[0] - 5 * math.cos(a) - s * 1 * math.sin(a), c[1] - 5 * math.sin(a) + s * 1 * math.cos(a))]
        for u, v in ((-3, 6), (4, 8.4), (12, 5.6)):
            P.append((c[0] + u * math.cos(a) - s * v * math.sin(a), c[1] + u * math.sin(a) + s * v * math.cos(a)))
        ribbon(f, P, (1.4, 2.4, 1.9, 0.4), GOLD, 3.1 - dk)
    gem(f, c[0] + 4 * math.cos(a), c[1] + 4 * math.sin(a), 15, 6.4, aim, t)
    put(2, 0.0)
    if fire:
        rays(f, c[0] + 12 * math.cos(a), c[1] + 12 * math.sin(a), aim, fire)
    return f


def herons():
    A = {"idle": [heron(k / 4.0, None, (0, (0, 0, 1, 1)[k])) for k in range(4)], "walk": [heron(k / 8.0, k, (0, (0, -1, 0, 1)[k % 4])) for k in range(8)]}
    tips = []
    for n, aim in enumerate(AIMS):
        a = math.radians(aim)
        tips.append((40 + 12 * math.cos(a), 8 + 12 * math.sin(a)))
        A["wind@%d" % n] = [heron(0.8, None, (0, 1), aim, 1)]
        A["hit@%d" % n] = [heron(0.4, None, (-1, 0), aim, 3), heron(0.6, None, (-1, 0), aim, 2), heron(0.8, None, (0, 0), aim)]
        A["hold@%d" % n] = [heron(0.0, None, (0, 0), aim)]
    A["hold"] = A["hold@2"]
    return A, tips[2], {"tips": tips}


# --- the dial: rolls as rings, stands as a great lens ----------------------------------------------------------------------
def dial(t=0.0, turn=0.0, d=(0, 0), planted=0.0, fire=0):
    """Three rings, each turning inside the next, a prism at the heart. Moving, the outer one rolls. Planted, the rings
    lie one before another along a line and make a cannon of nothing but light."""
    f = Fig()
    x, y = 24 + d[0], 23 + d[1]
    G = 46

    def hoop(cx, cy, r, squash, deg, w, ramp, teeth=0, half=None, base=2.9):
        a0 = math.radians(deg)
        cells = {}
        n = int(10 * r)
        for k in range(n):
            u = TAU * k / n
            if half == "back" and math.cos(u) > 0 or half == "front" and math.cos(u) <= 0:
                continue
            for j in range(w):
                rr = r - j * 0.85
                p, q = rr * squash * math.cos(u), rr * math.sin(u)
                X, Y = cx + p * math.cos(a0) - q * math.sin(a0), cy + p * math.sin(a0) + q * math.cos(a0)
                s = base - 1.1 * (Y - cy) / r + 0.5 * (X - cx) / r + (0.7 if j == 0 else -0.7 if j == w - 1 else 0) - (0.9 if half == "back" else 0)
                cells[round(X), round(Y)] = (ramp, max(1, min(5, round(s))))
        f.paint(cells)
    if planted < 0.5:
        # ten curved vanes on the rim, like a mill's
        for k in range(10):
            a = 360.0 * k / 10 + turn
            r = math.radians(a)
            leaf(f, x + 15.5 * math.cos(r), y + 15.5 * math.sin(r), a + 52, 12, 6.2, 3, 2.7 - 0.6 * math.sin(r), GOLD if k % 2 else NIGHT)
        hoop(x, y, 17, 1, 0, 4, GOLD)
        hoop(x, y, 12, 0.45 + 0.35 * abs(wave(turn / 360.0)), 30 + turn * 0.5, 2, NIGHT, base=3.2)
        hoop(x, y, 9, 0.6, -50 - turn * 0.7, 2, GOLD, base=3.3)
        gem(f, x, y, 15, 6.6, -90 + turn * 0.3, t)
        return f
    # planted: two claws dug in, the rings strung out along the barrel's line
    ang = -52
    a = math.radians(ang)
    L = lambda u: (x - 4 + u * math.cos(a), y + 13 + u * math.sin(a))
    for s, dk in ((1, 0.8), (-1, 0.0)):
        P = [L(4), (x - 4 + s * 13, y + 9), (x - 4 + s * 17, G)]
        ribbon(f, P, (2.2, 2.6, 0.6), GOLD, 2.8 - dk); leaf(f, P[1][0] - s * 2, P[1][1] - 3, 90 - s * 16, 15, 7, 0, 3.0 - dk)
    for u, r, ramp in ((2, 13, GOLD), (15, 10.5, NIGHT), (27, 8.2, GOLD)):
        c = L(u + (2 if fire else 0) * u / 15.0)
        hoop(c[0], c[1], r, 0.36, ang, 3, ramp, half="back")
    c = L(8)
    gem(f, c[0], c[1], 17, 7.6, ang, t)
    for u in range(18, 40, 2):
        q = L(u)
        k = (u + int(t * 16)) % 6 < 3 or fire
        f.dot(GLASS if u % 4 else ROSE, 5 if k else 3, (round(q[0]), round(q[1]))); f.dot(GLASS, 4 if k else 2, (round(q[0]) + 1, round(q[1])))
    for u, r, ramp in ((2, 13, GOLD), (15, 10.5, NIGHT), (27, 8.2, GOLD)):
        c = L(u + (2 if fire else 0) * u / 15.0)
        hoop(c[0], c[1], r, 0.36, ang, 3, ramp, half="front", base=3.3)
        for k in (-1, 1):
            b = math.radians(ang + 90 * k)
            leaf(f, c[0] + (r - 1) * math.cos(b), c[1] + (r - 1) * math.sin(b), ang + 90 * k + 30 * k, 9, 5, 0, 3.0)
    if fire:
        q = L(40)
        rays(f, q[0], q[1], ang, fire, 5)
    return f


def dials():
    A = {"idle": [dial(k / 4.0, 0) for k in range(4)], "walk": [dial(k / 8.0, k * 36.0 / 4) for k in range(8)], "s_idle": [dial(k / 4.0, 0, (0, 0), 1.0) for k in range(4)], "s_wind": [dial(0.2, 0, (0, 0), 1.0, 1)],
         "s_hit": [dial(0.4, 0, (-1, 1), 1.0, 3), dial(0.6, 0, (-1, 1), 1.0, 2), dial(0.8, 0, (0, 0), 1.0, 1)], "wind": [dial(0.1, 10)], "hit": [dial(0.4, 20), dial(0.6, 30), dial(0.8, 40)], "hold": [dial(0.0)]}
    return A, (42, 16), {"s_tip": (46, 5)}


# --- the barque: a moon with prisms hung in it -------------------------------------------------------------------------------
def barque(t=0.0, d=(0, 0), fire=0):
    f = Fig()
    x, y = d[0], d[1] + round(1.2 * wave(t))
    # far horn of the moon, then the ribs, the prisms, the near side
    ribbon(f, [(4 + x, 12 + y), (12 + x, 28 + y), (30 + x, 35 + y), (52 + x, 28 + y), (66 + x, 8 + y)], (0.6, 4.0, 5.6, 4.0, 0.6), NIGHT, 2.2)
    for k, (a, h) in enumerate(((18, 24), (27, 27), (36, 27), (45, 24))):
        ribbon(f, [(a + x, h + 6 + y), (a - 3 + x, h - 7 + y), (a + 2 + x, h - 17 + y)], (1.3, 1.2, 0.5), GOLD, 2.6)
        gem(f, a + 3.4 + x, h - 6 + 0.8 * wave(t, k * 0.23) + y, 12, 5.2, -90, t + k * 0.2)
    for k, (a, b, g, L, W) in enumerate(((60, 17, 118, 20, 8), (53, 27, 142, 21, 10), (43, 34, 164, 22, 11), (31, 37, 184, 22, 11), (20, 34, 206, 21, 10), (11, 25, 228, 19, 8))):
        leaf(f, a + x, b + y, g, L, W, 3, 2.5 + 0.12 * (5 - k) + (0.25 if k % 2 else 0), GOLD if k != 3 else GOLD)
    for k in range(5):
        q = (16 + k * 9.4 + x, 33 + 4.4 * math.sin(math.pi * (k + 0.6) / 5.2) + y)
        f.dot(GLASS, 5 if (k + int(t * 6)) % 3 == 0 else 4, (round(q[0]), round(q[1])), (round(q[0]) + 1, round(q[1]))); f.dot(NIGHT, 1, (round(q[0]), round(q[1]) + 1), (round(q[0]) + 1, round(q[1]) + 1))
    # prow and stern: horns of the moon, a star on each
    leaf(f, 57 + x, 20 + y, -58, 22, 7.6, -4, 3.1); leaf(f, 12 + x, 20 + y, -124, 19, 7, 4, 2.7)
    for a, b in ((67, 2), (2, 5)):
        f.dot(GLASS, 5, (a + x, b + y), (a + x, b - 1 + y), (a + x, b + 1 + y), (a - 1 + x, b + y), (a + 1 + x, b + y)); f.dot(ROSE, 4, (a + x, b - 2 + y), (a + x, b + 2 + y))
    if fire:
        for k in range(4):
            rays(f, 22 + k * 9 + x, 20 + y, 40, fire, 1)
    return f


def barques():
    A = {"idle": [barque(k / 4.0) for k in range(4)], "walk": [barque(k / 4.0) for k in range(4)], "wind": [barque(0.1, (0, 0), 1)], "hit": [barque(0.3, (0, 0), 3), barque(0.5, (0, 0), 2), barque(0.7, (0, 0), 1)], "hold": [barque(0.0)]}
    return A, (60, 22), {}


# --- the seraph ------------------------------------------------------------------------------------------------------------------
def seraph(t=0.0, d=(0, 0), beat=0.0, fire=0):
    """Six wings, two wheels and a light. The plan everything else was a sketch for."""
    f = Fig()
    x, y = 50 + d[0], 46 + d[1] + round(1.4 * wave(t))

    def wing(s, a0, spread, n, L, W, dark, root):
        for k in range(n):
            u = k / (n - 1.0)
            a = a0 + s * (spread * u) - s * beat * (10 - 5 * u)
            ln = L * (1 - 0.42 * u ** 1.4) * (0.92 + 0.08 * math.cos(k * 2.2))
            leaf(f, x + root[0] * s + s * 1.4 * k * 0.6, y + root[1] + 1.3 * k * 0.5, a, ln, W, s * 5 * (1 - u), 2.2 - dark + 0.16 * k, NIGHT if k % 3 == 2 else GOLD, 0.5)
    # far pair, folded up; then the long pair out; then the short pair down
    for s in (1, -1):
        wing(s, -90 + s * 14, 34, 5, 42, 7.0, 0.5, (3, -6))
    for s in (1, -1):
        wing(s, -90 + s * 62, 44, 7, 50, 8.4, 0.0, (6, 0))
    for s in (1, -1):
        wing(s, 90 - s * 58, -40, 5, 34, 7.0, 0.2, (4, 7))

    def wheel(r, squash, deg, w, ramp, half, base):
        a0 = math.radians(deg)
        cells = {}
        for k in range(int(10 * r)):
            u = TAU * k / int(10 * r)
            if (half == "back") == (math.cos(u) > 0):
                continue
            for j in range(w):
                rr = r - j * 0.85
                p, q = rr * squash * math.cos(u), rr * math.sin(u)
                X, Y = x + p * math.cos(a0) - q * math.sin(a0), y + p * math.sin(a0) + q * math.cos(a0)
                s = base - 1.0 * (Y - y) / r + 0.5 * (X - x) / r + (0.7 if j == 0 else -0.6 if j == w - 1 else 0) - (0.9 if half == "back" else 0)
                eye = j == w // 2 and k % max(1, int(10 * r) // 12) < 3
                cells[round(X), round(Y)] = (GLASS, 5 if (k // 9 + int(t * 8)) % 3 else 4) if eye and half == "front" else (ramp, max(1, min(5, round(s))))
        f.paint(cells)
    wheel(17, 0.42, 34 + 8 * wave(t), 4, GOLD, "back", 3.0); wheel(15, 0.5, -46 + 8 * wave(t, 0.25), 3, NIGHT, "back", 3.2)
    f.paint({q: (GLASS, 5 if math.hypot(q[0] - x, q[1] - y) < 4.5 + wave(t) + fire else 4 if math.hypot(q[0] - x, q[1] - y) < 7 else 3) for q in oval(x, y, 8.4, 8.4)})
    gem(f, x, y, 25, 9.4, -90, t)
    wheel(17, 0.42, 34 + 8 * wave(t), 4, GOLD, "front", 3.2); wheel(15, 0.5, -46 + 8 * wave(t, 0.25), 3, NIGHT, "front", 3.4)
    if fire:
        rays(f, x + 8, y + 2, 14, 3 + fire * 2, 5)
    return f


def seraphs():
    A = {"idle": [seraph(k / 8.0, beat=0.6 * wave(k / 8.0)) for k in range(8)], "walk": [seraph(k / 8.0, beat=1.0 * wave(k / 8.0)) for k in range(8)],
         "wind": [seraph(0.1, beat=1.6, fire=0)], "hit": [seraph(0.2, beat=-1.6, fire=2), seraph(0.3, beat=-1.0, fire=1), seraph(0.4, beat=0.0)], "hold": [seraph(0.0)]}
    return A, (60, 48), {}


OWN = {"seed": "gold_seed"}  # those nobody else has go by their own names


def build():
    for kind, n, cell, made, cx in (("seed", 18, 52, seeds(), 8), ("thornblade", 20, 60, crescent_anims(), 10), ("bramble", 36, 108, striders(), 19.5), ("bulb", 32, 88, halos(), 16), ("ironbark", 40, 124, bulwarks(), 20),
                                    ("sun_reed", 72, 160, herons(), 26), ("howitzer", 48, 136, dials(), 24), ("storm_lotus", 48, 160, barques(), 35), ("canopy_ark", 88, 232, seraphs(), 50)):
        add(OWN.get(kind, "architect_" + kind), n, cell, centred(made, n, cx))


KINDS = [OWN.get(k, "architect_" + k) for k in ("seed", "thornblade", "bramble", "bulb", "ironbark", "sun_reed", "howitzer", "storm_lotus", "canopy_ark")]
