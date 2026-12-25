"""The Gardener's town: a miner, a pump, four houses and four halls, all planted. They stand wall to wall
(town_stoker.cropped). See docs/missions/commanders.md."""
import math
from core import Fig, rnd
from kit import stroke, plate
from forge import oval
import plants as pl
from army_homes import limb, leaves, bloom, pod_bud, BARK, LEAF, PETAL, WINE, POLLEN
from town_stoker import town

TAU = 2 * math.pi
wave = lambda t, ph=0.0: math.sin(TAU * (t + ph))


def earth(f, n, y, ry):
    f.paint({q: ("soil", max(1, min(4, round(2.8 - 0.3 * (q[1] - y) + (0.8 if rnd(q[0], q[1], 5) > 0.8 else 0))))) for q in oval(n / 2.0, y, n / 2.0 - 2, ry)})


def kerb(f, n, y, t, flowers=True):
    """Roots woven round the front of a bed."""
    x, w = n / 2.0, n / 2.0 - 2
    m = 4 if n < 40 else 5
    for i in range(m):
        a, b = -w + 2 * w * i / m, -w + 2 * w * (i + 1) / m
        lie = lambda u: y + 3.5 * math.sqrt(max(0.0, 1 - (u / w) ** 2))
        limb(f, [(x + a, lie(a)), (x + (a + b) / 2, lie((a + b) / 2) - 1.5), (x + b, lie(b))], (1.2, n / 14.0, 1.0), 2.8)
    if flowers:
        bloom(f, 5, y + 1, 3.0, t, 5); bloom(f, n - 6, y + 1, 3.0, t, 5)


def motes(f, x, y, h, w, t, n=4):
    for k in range(n):
        q = (t + k / float(n)) % 1.0
        f.dot(POLLEN, 5 if q < 0.6 else 3, (round(x - w + 2 * w * k / max(1, n - 1) + wave(q)), round(y - h * q)))


def pane(f, cells, x, y, t):
    """Light behind an opening in the bark."""
    f.paint({q: (POLLEN, max(1, min(5, round(5.6 - 0.45 * math.hypot(q[0] - x, (q[1] - y) * 0.8) + 0.4 * wave(t))))) for q in cells})


def root_mole(t):
    """A root that noses out ore."""
    f = Fig()
    up = wave(t)
    earth(f, 16, 12.5, 2.6)
    for i, h in ((2, 4), (5, 6), (8, 3)):
        f.paint({(8 + i // 2 + j, 13 - y): ("copper", 5 if j == 0 else 3) for y in range(h) for j in (0, 1)})
    limb(f, [(2, 13), (3, 5), (7, 1 + up), (11, 4 + up), (11, 8 + up)], (2.2, 2.0, 1.8, 1.4, 0.5), 2.8)
    plate(f, 4, 4, -150, 5, 3.6, LEAF, 0, 3.0); plate(f, 6, 1 + up, -60, 5.5, 3.6, LEAF, 0, 3.2)
    bloom(f, 4, 11, 3.0, t, 5)
    return f


def sap_tap(t):
    """A trunk with a tap in it, and a leaf that catches what runs out."""
    f = Fig()
    for b, h in ((-10, 29), (9, 29), (-3, 30)):
        limb(f, [(12, 21), (12 + b * 0.6, 26), (12 + b, h)], (3.6, 2.2, 0.7), 2.6)
    limb(f, [(12, 28), (11, 14), (13, 2)], (6.0, 5.2, 4.8), 2.6)
    f.paint({q: (BARK, 5 if (math.hypot((q[0] - 13) / 1.6, q[1] - 0) % 1.6) < 0.8 else 3) for q in oval(13, 0, 5.4, 2.4)})
    stroke(f, [(14, 12), (21, 13)], (1.5, 1.1), BARK, 3.4, 1, 0)
    f.paint({(21 + i, y): ("oil", 5 if (y - round(t * 8)) % 4 < 2 else 3) for i in (0, 1) for y in range(14, 25)})
    for s in (-1, 1):
        plate(f, 22, 28, -90 + s * 58, 10, 6, LEAF, s * -3, 3.0)
    f.paint({q: ("oil", 4 if (q[0] + round(t * 8)) % 5 < 2 else 3) for q in oval(22, 25, 6, 1.9)})
    leaves(f, 7, 2, 5.5, 4.5, 8, t, 3, 7); bloom(f, 8, 20, 3.4, t, 5)
    return f


def twin_bed(t):
    f = Fig()
    earth(f, 32, 24, 5.0)
    o = 0.5 + 0.5 * wave(t)
    pod_bud(f, 9.5, 26, 21, 0.1 + 0.5 * o, t); pod_bud(f, 22.5, 26, 21, 0.6 - 0.5 * o, t)
    motes(f, 16, 14, 16, 7, t); kerb(f, 32, 25, t)
    return f


def thorn_ring(t):
    """A blade of a leaf stood in a ring of thorns."""
    f = Fig()
    earth(f, 32, 24, 5.0)
    for k in range(7):
        a = math.pi + math.pi * k / 6
        X, Y = 16 + 12.5 * math.cos(a), 24 + 3 * math.sin(a)
        pl.thorn(f, X, Y, -90 + (k - 3) * 9, 17, 4.6, BARK, (k - 3) * 0.8)
    plate(f, 16, 21, -90 + 2 * wave(t), 27, 9, LEAF, 0, 3.0, True, 0.0, 0.5)
    f.dot(POLLEN, 5, *[(16, y) for y in range(-1, 17) if (y + round(t * 8)) % 8 < 3])
    limb(f, [(10, 21), (16, 20), (22, 21)], (1.6, 2.0, 1.6), 3.0); bloom(f, 16, 21, 3.4, t, 5)
    for x, d in ((4, -100), (28, -80), (9, -94), (23, -86)):
        pl.thorn(f, x, 28, d, 11, 4.0, BARK)
    kerb(f, 32, 26, t, False)
    return f


def cap(f, x, y, rx, ry, t):
    """A mushroom's: rose, with golden spots."""
    f.paint({q: (PETAL, max(1, min(5, round(3.0 - 2.2 * (q[1] - y + ry * 0.5) / ry + 0.8 * (q[0] - x) / rx)))) for q in oval(x, y, rx, ry, lambda X, Y: Y <= y)})
    f.paint({(X, round(y) + 1): (PETAL, 1) for X in range(round(x - rx) + 2, round(x + rx) - 1)})
    for u, v in ((-0.55, 0.3), (0.0, 0.62), (0.5, 0.35), (0.12, 0.2)):
        f.paint({q: (POLLEN, 5 if wave(t, u) > -0.3 else 4) for q in oval(x + u * rx, y - v * ry, max(1.0, rx * 0.13), 1.0)}, False)


def spore_house(t):
    f = Fig()
    earth(f, 32, 26, 4.0)
    for x, h, w in ((7, 15, 2.4), (26, 13, 2.2)):
        limb(f, [(x, 28), (x, h)], (w, w * 0.8), 3.0); cap(f, x, h, 5.4, 6, t)
    limb(f, [(16, 29), (16, 12)], (6.4, 5.0), 3.0)
    pane(f, oval(16, 23, 3.2, 5.0), 16, 24, t)
    cap(f, 16, 11, 13, 16, t); motes(f, 16, 12, 16, 9, t, 5)
    kerb(f, 32, 26, t)
    return f


def old_grove(t):
    """Three old ones grown together, a lens of amber held between them."""
    f = Fig()
    for s in (-1, 1):
        limb(f, [(16 + s * 9, 29), (16 + s * 12, 16), (16 + s * 8, 3), (16 + s * 2, -2)], (4.0, 3.4, 2.6, 1.0), 2.6 + 0.2 * s)
        limb(f, [(16 + s * 9, 24), (16 + s * 13, 29)], (2.4, 0.8), 2.8, (0.8, LEAF))
    leaves(f, 9, 3, 4.0, 3.6, 8, t, 2, 7); leaves(f, 23, 2, 4.0, 3.6, 8, t, 4, 7); leaves(f, 16, -1, 5, 2.6, 7, t, 6, 6.5, -0.3)
    f.paint({q: (BARK, 4 if q[1] < 15 else 2) for q in oval(16, 15, 7.6, 7.6)}); pane(f, oval(16, 15, 6.2, 6.2), 15, 13, t)
    f.dot(POLLEN, 5, (13, 11), (14, 11), (13, 12))
    for s in (-1, 1):
        limb(f, [(16 + s * 9, 20), (16 + s * 6, 23), (16 + s * 1, 23)], (1.8, 1.5, 0.6), 3.2)
    kerb(f, 32, 26, t)
    return f


def rain_bowl(t):
    """A flower as wide as a pond that keeps the rain for everybody round it."""
    f = Fig()
    x = 24
    for k in range(9):
        a = math.pi + math.pi * k / 8
        plate(f, x + 12 * math.cos(a), 25 + 4 * math.sin(a), -90 + (k - 4) * 7, 22 - 0.5 * (k - 4) ** 2, 9, PETAL if k % 2 else WINE, (k - 4) * 0.8, 2.6, True, 0.0, 0.5)
    f.paint({q: (PETAL, 2) for q in oval(x, 26, 19, 7.4)})
    f.paint({q: ("oil", 5 if b > 1.1 else 4 if b > 0.2 else 3) for q in oval(x, 26, 17, 6.0) for b in [math.sin(math.hypot(q[0] - x, (q[1] - 26) * 2.6) * 0.8 - TAU * t) + 0.3]})
    for i in range(5):
        k = (t + i * 0.37) % 1.0
        f.dot("oil", 5, (12 + i * 6, round(-8 + 32 * k)), (12 + i * 6, round(-9 + 32 * k)))
    for k in (0, 6, 1, 5, 2, 4, 3):
        u = (k - 3) / 3.0
        plate(f, x + 14 * u, 29 - 2 * u * u, 90 - u * 46, 12, 10, PETAL, u * -3, 3.0, True, 0.0, 0.5)
    kerb(f, 48, 41, t)
    return f


def graft_tree(t):
    """One trunk, three kinds of branch: what grows round it comes up better."""
    f = Fig()
    x = 24
    for b in (-20, 20, -10, 11):
        limb(f, [(x, 34), (x + b * 0.55, 40), (x + b, 46)], (5.0, 3.0, 0.9), 2.6, (0.88, LEAF))
    for s, h in ((-1, 6), (1, 4)):
        limb(f, [(x, 30), (x + s * 9, 22), (x + s * 14, h)], (4.4, 3.4, 1.6), 2.6)
    limb(f, [(x, 42), (x - 2, 24), (x, 0)], (6.4, 5.0, 2.0), 2.7)
    leaves(f, 10, 5, 8.5, 9, 18, t, 2, 9); bloom(f, 9, 3, 5.4, t, 7)
    leaves(f, 38, 4, 8.0, 8, 15, t, 5, 9)
    for X, Y in ((35, 3), (41, 6), (37, 11)):
        f.paint({q: (POLLEN, 5 if q[1] < Y else 3) for q in oval(X, Y + 0.6 * wave(t, X * 0.1), 2.6, 2.8)})
    bloom(f, x, -2, 9.0, t, 9, WINE); bloom(f, x, -2, 6.0, t, 7, PETAL, 20)
    for i in range(3):  # where they were bound together
        stroke(f, [(x - 6 + i, 21 + i * 3), (x, 23 + i * 3), (x + 7 - i, 19 + i * 3)], (0.9, 1.0, 0.9), LEAF, 3.2, 0.8, 0)
    motes(f, x, 30, 34, 14, t, 5)
    bloom(f, 10, 44, 3.2, t, 5); bloom(f, 38, 44, 3.2, t, 5)
    return f


def seedbed(t):
    f = Fig()
    x = 24
    earth(f, 48, 37, 7.5)
    for k in range(7):
        a = math.pi + math.pi * k / 6
        X, Y = x + 21 * math.cos(a), 36 + 6 * math.sin(a)
        limb(f, [(X, Y + 2), (X + math.cos(a), Y - 5), (X - 3 * math.cos(a), Y - 11)], (2.4, 1.8, 0.6), 2.3, (0.8, LEAF))
    o = 0.5 - 0.5 * math.cos(TAU * t)
    pod_bud(f, 10, 35, 21, 0.1 * o, t); pod_bud(f, 38, 35, 23, 0.16 * o, t); pod_bud(f, x, 40, 37, 0.22 + 0.55 * o, t)
    motes(f, x, 12, 20, 10, t); kerb(f, 48, 40, t)
    return f


def bower(t):
    """Two old trees grown into an arch, and what they know dripping into a pool."""
    f = Fig()
    x = 24
    leaves(f, x, 5, 14, 7, 26, t, 8, 9, 0.9)
    f.paint({q: (POLLEN, 5 if b > 0.9 else 4 if b > 0 else 3 if b > -0.9 else 2) for q in oval(x, 41, 13, 4.2) for b in [math.sin((q[0] - x) * 0.5 + t * TAU) + 0.7 * math.sin(q[1] * 1.3 - t * TAU)]})
    for s, dk in ((-1, 0.4), (1, 0.0)):
        for b, h in ((21, 45), (11, 45), (17, 46)):
            limb(f, [(x + s * 16, 31), (x + s * (b * 0.5 + 8), 39), (x + s * b, h)], (3.6, 2.6, 0.8), 2.6 - dk, (0.86, LEAF))
        limb(f, [(x + s * 18, 38), (x + s * 20, 22), (x + s * 14, 8), (x + s * 3, 1)], (3.4, 3.0, 2.6, 1.0), 2.2 - dk)
        limb(f, [(x + s * 15, 39), (x + s * 14, 26), (x + s * 18, 14), (x + s * 10, 3), (x - s, -2)], (3.8, 3.2, 3.0, 2.2, 0.8), 2.9 - dk)
    leaves(f, x - 11, 4, 6.5, 5, 13, t, 5, 8.5, 0.2); leaves(f, x + 11, 3, 6.5, 5, 13, t, 6, 8.5, 0.0); leaves(f, x, -2, 8.5, 3.6, 13, t, 7, 8, -0.3)
    for k, (dx, L) in enumerate(((-9, 13), (-4, 8), (5, 9), (10, 14))):
        q = [(x + dx, 4), (x + dx + 0.8 * wave(t, k * 0.2), 4 + L * 0.6), (x + dx + 1.4 * wave(t, k * 0.2), 4 + L)]
        stroke(f, q, (0.8, 0.7, 0.6), LEAF, 2.6, 0.5, 0); bloom(f, q[-1][0], q[-1][1], 3.6, t, 5)
    bloom(f, x, 2, 8.0, t, 8)
    k = (t * 2) % 1.0
    f.dot(POLLEN, 5, *[(x, round(12 + 27 * k) + j) for j in (0, 1, 2)])
    return f


KINDS = ["root_mole", "sap_tap", "twin_bed", "thorn_ring", "spore_house", "old_grove", "rain_bowl", "graft_tree", "seedbed", "bower"]


def build():
    import missions  # its ramps: copper ore, oil and soil
    town([(k, n, globals()[k]) for k, n in zip(KINDS, (16, 32, 32, 32, 32, 32, 48, 48, 48, 48))])
