"""The Architect's town: a miner, a pump, four houses and four halls, gold leaf opened round glass. They stand wall to
wall (town_stoker.cropped). See docs/missions/commanders.md."""
import math
from core import Fig, rnd
from kit import stroke
from forge import oval
import army_architect as ar
import army_homes as ho
from town_stoker import town, lay

TAU = 2 * math.pi
wave = lambda t, ph=0.0: math.sin(TAU * (t + ph))
GOLD, NIGHT, GLASS, ROSE = ar.GOLD, ar.NIGHT, ar.GLASS, ar.ROSE


def bowl(f, n, t):
    """The open flower every building of his stands in."""
    x, y = n // 2, n - 3
    k = n / 32.0
    ho.lotus(f, x, y, ((5, 70, 12 * k, 7 * k, 2.3, NIGHT, 10.5 * k), (5, 60, 10.5 * k, 7 * k, 2.8, GOLD, 9.5 * k), (3, 34, 7.5 * k, 6.4 * k, 3.2, GOLD, 5 * k)), t)
    f.dot(GLASS, 5, (x, y), (x, y + 1))


def horns(f, n, top, t, dark=0.0):
    """Two leaves that rise at the sides and lean over."""
    x = n / 2.0
    for s, dk in ((-1, 0.4), (1, 0.0)):
        w = x - 4
        stroke(f, [(x + s * (w - 3), n - 5), (x + s * w, n * 0.55), (x + s * (w - 1), n * 0.2), (x + s * (w - 6), top)], (1.8, n / 13.0, n / 16.0, 0.4), GOLD, 2.8 - dk - dark, 1.5, 0.5)


def lens(f, x, y, r, t):
    cells = {}
    for q in oval(x, y, r, r):
        u, v = (q[0] - x) / r, (q[1] - y) / r
        w = u * 0.8 + v * 0.6 + 0.2 * wave(t)
        cells[q] = (GOLD, 4 if v < 0 else 2) if math.hypot(u, v) > 1 - 1.3 / r else (ROSE, 3) if w < -0.45 else (GLASS, 2) if w < -0.1 else (GLASS, 3) if w < 0.25 else (GLASS, 4) if w < 0.6 else (GLASS, 5)
    f.paint(cells)
    f.dot(GLASS, 5, (round(x - r * 0.35), round(y - r * 0.45)), (round(x - r * 0.35) + 1, round(y - r * 0.45)))


def sun_sieve(t):
    f = Fig()
    lens(f, 8, 2, 4.6, t)
    for i in range(3):
        k = (t + i / 3.0) % 1.0
        f.dot(GLASS if i % 2 else ROSE, 5, (8 + i - 1, round(6 + 6 * k)))
    for i, h in ((-3, 3), (0, 4), (3, 3)):
        f.paint({(8 + i + j, 13 - y): ("copper", 5 if j == 0 else 3) for y in range(h) for j in (0, 1)})
    for s in (-1, 1):
        ar.leaf(f, 8 + s * 3, 13, -90 + s * 34, 11, 4.6, s * -4, 2.9)
    ho.lotus(f, 8, 14, ((3, 62, 6, 4.4, 3.0, GOLD, 4),), t)
    return f


def dew_still(t):
    """A drop drawn up out of the ground, hanging in its leaves."""
    f = Fig()
    horns(f, 32, -4, t)
    for i in range(4):
        k = (t + i / 4.0) % 1.0
        f.dot("oil", 5 if k < 0.6 else 4, (16, round(26 - 12 * k)), (16, round(25 - 12 * k)))
    y = 9 + wave(t)
    cells = {}
    for Y in range(-4, 20):
        w = 6.6 * math.sqrt(max(0.0, 1 - ((Y - y - 2) / 6.6) ** 2)) if Y > y else max(0.0, 6.4 * (Y - y + 10) / 10.0)
        for X in range(8, 25):
            if abs(X - 16) <= w and w > 0.4:
                cells[X, Y] = ("oil", max(1, min(5, round(3.2 - 0.32 * (X - 16) * 0.6 - 0.2 * (Y - y)))))
    f.paint(cells); f.dot("oil", 5, (13, round(y)), (13, round(y) + 1), (14, round(y) - 1))
    f.paint({q: ("oil", 4 if (q[0] + round(t * 8)) % 7 < 3 else 3) for q in oval(16, 26, 9, 2.4)})
    bowl(f, 32, t)
    return f


def mirror_court(t):
    """Two crescents turning about a splinter."""
    f = Fig()
    horns(f, 32, -6, t, 0.4)
    a0 = TAU * t / 2.0
    for s in (0, 1):
        for ramp, r, w in ((NIGHT, 7.0, 1.6), (GOLD, 9.4, 2.4)):
            pts = [(16 + r * math.cos(a0 + s * math.pi + a), 12 + r * math.sin(a0 + s * math.pi + a)) for a in (-1.05, -0.5, 0, 0.5, 1.05)]
            stroke(f, pts, (0.4, w * 0.8, w, w * 0.8, 0.4), ramp, 3.0, 1.4, 0)
    ar.gem(f, 16, 12, 11, 5.0, -90, t)
    bowl(f, 32, t)
    return f


def prism_bed(t):
    """Crystals coming up in a row, the tallest nearly ripe."""
    f = Fig()
    for s in (-1, 1):
        ar.leaf(f, 16 + s * 9, 27, -90 + s * 14, 22, 7, s * -3, 2.6, NIGHT)
    for x, y, L, W, ph in ((8, 15, 18, 6.0, 0.3), (24, 14, 20, 6.4, 0.6), (16, 9, 30, 9.0, 0.0)):
        ar.gem(f, x, y, L, W, -90, t + ph)
    bowl(f, 32, t)
    return f


def halo_shrine(t):
    f = Fig()
    n = 12
    for row, (L, W, r, b) in enumerate(((8.5, 5.0, 6.0, 2.4), (5.5, 4.4, 5.0, 3.1))):
        for k in range(n):
            a = 360.0 * (k + 0.5 * row) / n + 15 * t * (1 - 2 * row) * 2
            ar.leaf(f, 16 + r * math.cos(math.radians(a)), 9 + r * math.sin(math.radians(a)), a, L + 0.8 * wave(t), W, 1.2, b - 0.6 * math.sin(math.radians(a)), NIGHT if k % 3 == 2 else GOLD)
    lens(f, 16, 9, 6.0, t)
    bowl(f, 32, t)
    return f


def ring_dock(t):
    """A gate of rings that the great ones come through."""
    f = Fig()
    x, y = 16, 11
    f.paint({q: (NIGHT, 2 if (q[0] * 3 + q[1] * 5 + round(t * 8)) % 11 else 5) for q in oval(x, y, 11, 11)})
    ho.rung(f, x, y, 9.5, 0.5, 60 * wave(t / 2.0) + 20, "back", t, NIGHT, 3, 3.4)
    ar.gem(f, x, y, 15, 6.0, -90, t)
    ho.rung(f, x, y, 9.5, 0.5, 60 * wave(t / 2.0) + 20, "front", t, NIGHT, 3, 3.6)
    f.paint({q: (GOLD, max(1, min(5, round(3.2 + 0.05 * (q[0] - x) - 0.13 * (q[1] - y) + (1 if math.hypot(q[0] - x, q[1] - y) > 12.6 else 0))))) for q in oval(x, y, 14, 14) - oval(x, y, 10.6, 10.6)})
    for k in range(8):
        a = TAU * k / 8
        f.dot(GLASS if (k + round(t * 8)) % 4 else ROSE, 5, (round(x + 12.3 * math.cos(a)), round(y + 12.3 * math.sin(a))))
    bowl(f, 32, t)
    return f


def sundial(t):
    """It tells the miners round it that it is still early."""
    f = Fig()
    x, y = 24, 24
    f.paint({q: (GOLD, max(1, min(5, round(3.0 + 0.04 * (q[0] - x) - 0.10 * (q[1] - y))))) for q in oval(x, y + 2, 21, 13)})
    f.paint({q: (NIGHT, max(2, min(4, round(3.0 - 0.10 * (q[1] - y))))) for q in oval(x, y, 18, 10.4)})
    for k in range(12):
        a = TAU * k / 12
        lit = k == round(t * 12) % 12
        f.paint({q: (GLASS if lit else GOLD, 5 if lit else 4) for q in oval(x + 15 * math.cos(a), y + 8.4 * math.sin(a), 1.3, 1.1)})
    a = TAU * t
    stroke(f, [(x, y), (x + 13 * math.cos(a), y + 7 * math.sin(a))], (1.6, 0.6), GLASS, 4.4, 0.4, 0, rim=False)
    for s in (-1, 1):
        ar.leaf(f, x + s * 2, y + 2, -90 + s * 14, 25, 8, s * -3, 2.7 + 0.3 * s)
    ar.gem(f, x, 3, 25, 8.4, -90, t)
    bowl(f, 48, t)
    return f


def lattice(t):
    """A net of light in a frame of leaves: what is woven through it holds better."""
    f = Fig()
    pts = [(24, -8), (10, 1), (38, 1), (16, 12), (32, 12), (7, 20), (24, 22), (41, 20), (13, 32), (35, 32)]
    links = ((0, 1), (0, 2), (1, 3), (2, 4), (3, 4), (1, 5), (2, 7), (3, 6), (4, 6), (5, 3), (7, 4), (5, 8), (7, 9), (6, 8), (6, 9))
    horns(f, 48, -9, t, 0.3)
    for i, (a, b) in enumerate(links):
        p, q = pts[a], pts[b]
        for j in range(33):
            k = j / 32.0
            f.put(round(p[0] + (q[0] - p[0]) * k), round(p[1] + (q[1] - p[1]) * k), ROSE if i % 2 else GLASS, 5 if abs(k - (t + i * 0.23) % 1.0) < 0.12 else 3)
    for i, (x, y) in enumerate(pts):
        ar.gem(f, x, y + round(0.8 * wave(t, i * 0.17)), 9 + 3 * (i in (0, 6)), 4.8 + (i in (0, 6)), -90, t + i * 0.13)
    bowl(f, 48, t)
    return f


def loom(t):
    f = Fig()
    x = 24
    bow = lambda v: 19.0 * math.sqrt(max(0.0, 1 - ((v - 13) / 25.0) ** 2))
    for s in (-1, 1):
        stroke(f, [(x + s * bow(v) * 0.86, v - 3) for v in (36, 24, 12, 0, -7)], (1.6, 2.8, 3.2, 2.0, 0.5), NIGHT, 2.6, 1.4, 0.4)
    for k in range(9):
        y = -5 + k * 4
        w = bow(y) - 1
        for X in range(round(x - w), round(x + w) + 1):
            near = abs((((X - x + w) / (2 * w) - t * (1 if k % 2 else -1)) % 1.0) - 0.5)
            f.put(X, y, (ROSE, GLASS, GLASS)[k % 3], 5 if near < 0.1 else 4 if near < 0.22 else 3)
    L = 9 + 15 * min(1.0, t * 1.3)
    for s in (-1, 1):
        ar.leaf(f, x + s * 2, 17, -90 + s * (74 + 10 * wave(t)), 5 + 9 * min(1.0, t * 1.2), 6.4, s * 2.5, 3.0)
    ar.gem(f, x, 12, L, L * 0.42, -90, t * 2)
    for s, dk in ((-1, 0.3), (1, 0.0)):
        stroke(f, [(x + s * bow(v), v) for v in (38, 27, 13, 0, -10)], (2.2, 3.6, 4.0, 2.8, 0.5), GOLD, 2.8 - dk, 1.5, 0.5)
        for v in (30, 19, 8):
            ar.leaf(f, x + s * (bow(v) - 1), v + 3, -90 - s * (4 + (19 - v) * 0.8), 11, 5.6, s * -1.5, 3.3 - dk)
    bowl(f, 48, t)
    return f


def orrery(t):
    """The whole plan, turning, small enough to correct."""
    f = Fig()
    x, y = 24, 13
    rings = ((20.0, 0.36, 14, GOLD, 4), (15.0, 0.46, -36, NIGHT, 4))
    ar.ribbon(f, [(x, 44), (x - 1, 34), (x, 24)], (3.0, 2.0, 2.2), GOLD, 2.8)
    for r, q, d, ramp, w in rings:
        ho.rung(f, x, y, r, q, d, "back", t, ramp, w)
    ends = []
    for r, q, d, ph in ((20.0, 0.36, 14, 0.0), (15.0, 0.46, -36, 0.45), (20.0, 0.36, 14, 0.55)):
        a, b = TAU * (t + ph), math.radians(d)
        p, s = (r - 1.5) * math.cos(a), (r - 1.5) * q * math.sin(a)
        ends.append((math.sin(a) > 0, x + p * math.cos(b) - s * math.sin(b), y + p * math.sin(b) + s * math.cos(b), ph))
    for near, X, Y, ph in ends:
        if not near:
            ar.gem(f, X, Y, 8, 4.8, -90, t + ph, 1)
    lens(f, x, y, 9.0, t)
    for r, q, d, ramp, w in rings:
        ho.rung(f, x, y, r, q, d, "front", t, ramp, w)
    for near, X, Y, ph in ends:
        if near:
            ar.gem(f, X, Y, 10, 5.6, -90, t + ph)
    bowl(f, 48, t)
    return f


KINDS = ["sun_sieve", "dew_still", "mirror_court", "prism_bed", "halo_shrine", "ring_dock", "sundial", "lattice", "loom", "orrery"]


def build():
    import missions  # its ramps: copper ore and oil
    town([(k, n, globals()[k]) for k, n in zip(KINDS, (16, 32, 32, 32, 32, 32, 48, 48, 48, 48))])
