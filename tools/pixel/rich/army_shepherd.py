"""The Shepherd's flock: every beast wears the same things. A black coat of long locks, a carved bone mask, a red cord
with a brass bell, and a coal burning behind its ribs. What animal is under it hardly matters. See docs/missions/commanders.md."""
import math
import core
from core import Fig, Tool, INK, PACK, rnd
from kit import stroke, spline
from forge import panel, area, oval, run, shade, strides, bones
from army import borrowed, centred
from machines import add

core.RAMPS.update({
    "fleece": ["#0b0a12", "#1c1a28", "#322e42", "#4f4a62", "#7a738a", "#b0a9ba"],
    "mask":   ["#33262a", "#78604f", "#b89b78", "#e2cda5", "#f8efd2", "#ffffff"],
    "cord":   ["#2a0712", "#66101f", "#a81f2c", "#e0402f", "#ff8a5c", "#ffd9b0"],
    "coal":   ["#4a1208", "#a53408", "#ee6c10", "#ffae2a", "#ffe26e", "#fffbe0"],
    "chime":  ["#3a1c0e", "#7c4414", "#bf7f22", "#eeb844", "#ffe58c", "#fffbdc"],
})
core.RAMPS["soilb"] = ["#17120f", "#3a2c22", "#5f4b39", "#80684f", "#a88f70", "#d2bd9b"]
WOOL, BONE, CORD, COAL, BELL = "fleece", "mask", "cord", "coal", "chime"
TAU = 2 * math.pi
wave = lambda t, ph=0.0: math.sin(TAU * (t + ph))


# --- what they all wear ------------------------------------------------------------------------------------
def lock(f, x, y, deg, L, w=1.4, base=2.4, bend=0.0, seed=0, t=0.0, tip=None):
    """One lock of the coat; its end stirs as `t` goes round."""
    deg += 5 * wave(t, rnd(seed, 3))
    a = math.radians(deg)
    ca, sa = math.cos(a), math.sin(a)
    wob = (rnd(seed, 1) - 0.5) * L * 0.2
    pts = [(x + u * L * ca - (bend * u * u + wob * math.sin(u * 4)) * sa, y + u * L * sa + (bend * u * u + wob * math.sin(u * 4)) * ca) for u in (0, 0.35, 0.7, 1)]
    stroke(f, pts, (w, w * 0.9, w * 0.55, 0.3), WOOL, base, 1.0, 0.7, rim=rnd(seed, 7) < 0.6, tip=tip)


def coat(f, rows, t=0.0, d=(0, 0), s0=0):
    """Rows of locks, the farthest first: (x0, y0, x1, y1, how many, angle at each end, length, width, tone, bend)."""
    for k, (x0, y0, x1, y1, n, d0, d1, L, w, b, bend) in enumerate(rows):
        for i in range(n):
            u, q = i / max(1, n - 1), rnd(i, k, 11 + s0)
            lock(f, x0 + (x1 - x0) * u + d[0], y0 + (y1 - y0) * u - math.sin(u * math.pi) * abs(x1 - x0) * 0.06 + d[1], d0 + (d1 - d0) * u + (q - 0.5) * 12, L * (0.8 + 0.4 * q), w,
                 b + (0.5 if q > 0.7 else -0.4 if q < 0.25 else 0), bend, i * 13 + k * 77 + s0, t)


def mask(f, x, y, s=1.0, deg=12, jaw=0.0, dark=0, paint=True):
    """A long carved face over whatever is under it: a dome, a hollow with a coal in it, a straight muzzle, teeth. (x, y)
    is the brow; `jaw` opens it. Returns where a point of it lies, for horns and cords."""
    a = math.radians(deg)
    ca, sa = math.cos(a), math.sin(a)
    T = lambda u, v: (x + s * (u * ca - v * sa), y + s * (u * sa + v * ca))
    if jaw is None:
        pass
    elif s > 0.7:
        g = jaw * 5
        stroke(f, [T(1, 5), T(8, 8.2 + g * 0.5), T(15.5, 7.0 + g)], (1.8 * s, 1.4 * s, 0.5), BONE, 2.2 - dark, 1.0, 0.5)
        for i in range(4):
            q = T(9 + i * 1.9, 6.4 + g * (0.55 + i * 0.13))
            f.dot(BONE, 4, (round(q[0]), round(q[1])))
    elif jaw:
        stroke(f, [T(2, 5), T(8, 9), T(14, 10)], (1.2, 0.9, 0.4), BONE, 2.2 - dark, 1.0, 0.5)
    stroke(f, [T(-3, 0), T(3, -0.6), T(8.5, 1.2), T(13.5, 2.8), T(17.5, 4.0)], (4.0 * s, 5.2 * s, 3.5 * s, 2.8 * s, 1.7 * s), BONE, 3.2 - dark, 1.5, 0.4)
    for i in range(0 if jaw is None else 6 if s > 0.7 else 3):
        q = T(7.6 + i * (1.8 if s > 0.7 else 3.4), 5.6)
        f.dot(BONE, 5 if i % 2 == 0 else 1, (round(q[0]), round(q[1])))
    c = T(4.6, 0.8)
    r = max(1.05, 2.1 * s)
    f.paint({(X, Y): INK for X in range(int(c[0] - r - 1), int(c[0] + r + 2)) for Y in range(int(c[1] - r - 1), int(c[1] + r + 2)) if math.hypot((X - c[0]) / 1.15, Y - c[1]) <= r}, False)
    px, py = round(c[0] + 0.4 * s), round(c[1] + 0.3 * s)
    f.dot(COAL, 5, (px, py)); f.dot(COAL, 4, (px - 1, py))
    if s > 1.3:
        f.dot(COAL, 5, (px + 1, py), (px, py - 1)); f.dot(COAL, 3, (px - 2, py), (px - 1, py - 1), (px + 1, py + 1), (px, py + 1))
    n = T(16.2, 2.2)
    f.ink(INK, (round(n[0]), round(n[1])))
    if paint and s > 0.6:  # two strokes of red somebody painted down the cheek
        for u in ((8.4, 10.2) if s > 0.9 else (9.0,)):
            for q in run(T(u, -1.6), T(u + 0.7, 3.8)):
                k = f.px.get(q)
                if isinstance(k, tuple) and k[0] == BONE and k[1] > 1:
                    dict.__setitem__(f._px, q, (CORD, max(2, min(4, k[1] - 1))))
    return T


# The mask at the size of a dog: 0-5 bone, a-e the coal in its eye.
HOUND_MASK = [
    "45  5       ",
    "345 45      ",
    " 344445     ",
    " 344##445   ",
    " 234#de4445 ",
    "  2334444455",
    "  122#3#4# ",
]
HOUND_BITE = HOUND_MASK[:5] + [
    "  233444445 ",
    "  12# # #   ",
    "  1223344   ",
]
LAMB_MASK = [
    " 223      ",
    "2112344   ",
    "21 344##  ",
    " 22344de4 ",
    "   2334445",
    "    1233# ",
]


def curls(f, blobs, t=0.0, hot=0.0):
    """Tight black wool: one curl over another, each lit on top, a coal showing where they part."""
    for i, (x, y, r) in enumerate(blobs):
        c = {}
        for q in oval(x, y, r, r):
            v = (q[1] - y) / r + 0.35 * (x - q[0]) / r
            c[q] = (WOOL, 5 if v < -0.95 else 4 if v < -0.55 else 3 if v < 0.15 else 2 if v < 0.75 else 1)
        f.paint(c)
        f.dot(WOOL, 1, (round(x), round(y)))
    if hot > 0:
        for i, (x, y, r) in enumerate(blobs):
            if rnd(i, 5) < 0.35 + 0.65 * hot:
                k = 5 if hot > 0.7 or wave(t, i * 0.21) > 0.3 else 4 if hot > 0.3 else 3
                f.dot(COAL, k, (round(x + r * 0.7), round(y + r * 0.7))); f.dot(COAL, max(2, k - 1), (round(x + r * 0.7) - 1, round(y + r * 0.7)))


def bell(f, x, y, n=3, t=0.0, big=False):
    """A cord and the bell on it."""
    sw = 1.0 * wave(t, 0.1)
    for i in range(n):
        f.dot(CORD, 4 if i % 3 == 0 else 3, (round(x + sw * i / max(1, n)), round(y + i)))
    X, Y = round(x + sw), round(y + n)
    if big:
        f.g(X - 2, Y, [" 34  ", "2345 ", "23445", "12334", "  2  "], BELL, rim=True)
    else:
        f.paint({(X, Y): (BELL, 5), (X - 1, Y + 1): (BELL, 3), (X, Y + 1): (BELL, 4), (X + 1, Y + 1): (BELL, 3)})


def collar(f, a, m, b, w=1.0):
    stroke(f, [a, m, b], (w, w, w * 0.7), CORD, 3, 1, 0)


def coals(f, x, y, rx, ry, t=0.0, ribs=3):
    """A fire kept behind the ribs."""
    k = 0.12 * wave(t)
    c = {}
    for Y in range(int(y - ry - 1), int(y + ry + 2)):
        for X in range(int(x - rx - 1), int(x + rx + 2)):
            d = math.hypot((X - x) / rx, (Y - y) / ry)
            if d <= 1:
                c[X, Y] = INK if d > 0.86 else (COAL, max(1, min(5, round(5.4 - 4.2 * (d - k)))))
    f.paint(c, True)
    for i in range(ribs):
        q = x - rx * 0.9 + i * 2 * rx * 0.9 / max(1, ribs - 1)
        b = (q - x) / rx
        stroke(f, [(q * 0.6 + x * 0.4, y - ry * 1.1), (q + b * 1.4, y - ry * 0.1), (q * 0.72 + x * 0.28, y + ry * 1.05)], (max(0.6, rx * 0.08), max(0.5, rx * 0.06), 0.35), BONE, 3.3, 1.0, 0.2, rim=False)


def horn(f, pts, w, dark=0.0):
    stroke(f, pts, w, BONE, 3.0 - dark, 1.2, 0.9, tex=lambda x, y, u, v: -0.9 if (u * 13) % 2 < 0.6 else 0)


def ram_horn(f, x, y, r, dark=0.0, turn=1.25):
    """A great curl: back, down, and round to the front again."""
    pts = []
    for i in range(15):
        k = i / 14.0
        a = math.radians(-60 - 360 * turn * k)
        R = r * (1 - 0.62 * k)
        pts.append((x + R * math.cos(a) - r * 0.2, y + R * math.sin(a) * 0.95))
    stroke(f, pts, (r * 0.34, r * 0.36, r * 0.3, r * 0.22, r * 0.12, 0.4), BONE, 3.0 - dark, 1.4, 0.3, tex=lambda X, Y, u, v: -1.0 if (u * r * 2.2) % 2 < 0.7 else 0)


def leg(f, hip, foot, w, dark=0, toes=2, L=None, back=False):
    """A thin leg out of the coat, standing on bone."""
    d = math.hypot(foot[0] - hip[0], foot[1] - hip[1])
    L = L or d * 0.56
    k = bones(hip, (foot[0], foot[1] - 1), max(L, d / 2 + 0.1), max(L, d / 2 + 0.1), -1 if back else 1)
    stroke(f, [hip, k, (foot[0], foot[1] - 1)], (w, w * 0.72, w * 0.5), WOOL, 2.4 - dark, 1.2, 0.1)
    for i in range(toes):
        f.dot(BONE, 4 - round(dark), (round(foot[0]) + i, round(foot[1])))
    f.dot(BONE, 3 - round(dark), (round(foot[0]), round(foot[1]) - 1))


def gait(i, bases, step, G, lift, n=8):
    """Four feet at frame i of a walk: far hind, far fore, near hind, near fore."""
    return strides(i, bases, step, G, lift, n)


# --- the hound ---------------------------------------------------------------------------------------------
def hound(t=0.0, feet=None, d=(0, 0), head=(0, 0), jaw=0.0, deg=12):
    f = Fig()
    x, y = d
    G = 16
    F = feet or ((4, G, 0), (13, G, 0), (6, G, 0), (15, G, 0))
    for i, (L, a) in enumerate(((8, -164), (8, 178), (6, 164))):  # tail
        lock(f, 3.5 + x, 8 + i * 0.8 + y, a, L, 1.1, 1.8 + 0.3 * i, (-1, 0, 1)[i], i + 3, t)
    hips = ((5, 9), (13, 9), (6, 9.5), (14.5, 9))
    for i in (0, 1):
        leg(f, (hips[i][0] + x, hips[i][1] + y), (F[i][0], F[i][1] - F[i][2]), 1.1, 1, back=i % 2 == 0)
    stroke(f, [(4.5 + x, 8.6 + y), (9 + x, 8.4 + y), (14 + x, 7.4 + y)], (2.1, 2.2, 2.7), WOOL, 2.3, 1.6, 0.2)
    k = 5 if wave(t) > -0.2 else 4
    f.dot(COAL, k, (11 + x, 9 + y), (10 + x, 9 + y)); f.dot(COAL, 3, (9 + x, 9 + y), (11 + x, 10 + y), (12 + x, 9 + y)); f.dot(BONE, 3, (10 + x, 8 + y), (12 + x, 8 + y))
    for i in (2, 3):
        leg(f, (hips[i][0] + x, hips[i][1] + y), (F[i][0], F[i][1] - F[i][2]), 1.35, 0, back=i % 2 == 0)
    coat(f, [(6, 6, 13, 5, 4, -172, -150, 6, 1.0, 2.2, -1), (10, 6, 15, 5, 3, -178, -148, 5.5, 1.0, 3.1, -0.6)], t, d)
    hx, hy = round(14 + x + head[0]), round(2 + y + head[1])
    if deg > 15:
        hy += 1
    f.g(hx, hy, HOUND_BITE if jaw else HOUND_MASK, BONE, COAL, rim=True)
    f.dot(CORD, 3, *[(hx - 1 + i, hy + 7 + (i > 0) + (i > 2)) for i in range(4)]); f.dot(CORD, 4, (hx + 1, hy + 8))
    bell(f, hx + 2, hy + 9, 0, t)
    return f


def hounds():
    G = 16
    B = ((4.5, 0.55), (13, 0.05), (5.5, 0.0), (14.5, 0.5))
    run_ = lambda i: gait(i, B, 3.4, G, 3)
    A = {"idle": [hound(i / 4.0, d=(0, (0, 0, 1, 1)[i])) for i in range(4)],
         "walk": [hound(i / 8.0, run_(i), (0, (0, -1, -1, 0, 0, -1, -1, 0)[i]), (0, (0, 0, 1, 0)[i % 4])) for i in range(8)],
         "wind": [hound(0.1, d=(-1, 0), head=(-1, 1), deg=20), hound(0.2, d=(-2, 1), head=(-1, 1), deg=26)],
         "hit": [hound(0.4, ((3, G, 0), (15, G, 2), (5, G, 0), (17, G, 3)), (2, -2), (1, -1), 1, 0), hound(0.6, ((3, G, 0), (17, G, 1), (5, G, 0), (19, G, 1)), (4, -1), (2, 0), 1, 8), hound(0.8, d=(3, 0), head=(1, 1), deg=18)],
         "rest": [hound(0.9, d=(2, 0)), hound(1.0, d=(1, 0))]}
    return A, (22, 7), {}


# --- the lamb: runs up and goes off ------------------------------------------------------------------------
def lamb(t=0.0, feet=None, d=(0, 0), hot=0.0, swell=0.0, head=(0, 0)):
    f = Fig()
    x, y = d
    G = 14
    F = feet or ((5, G, 0), (10, G, 0), (4, G, 0), (9, G, 0))
    for i, (px, up) in enumerate(((F[0][0], F[0][2]), (F[1][0], F[1][2]))):
        f.dot(WOOL, 2, (round(px), G - 1 - up), (round(px), G - 2 - up)); f.dot(BONE, 3, (round(px), G - up), (round(px) + 1, G - up))
    k = 1 + swell * 0.18
    c = (6.5 + x, 7.5 + y)
    curls(f, [(c[0] + a * k, c[1] + b * k, r * (1 + swell * 0.1)) for a, b, r in ((-4, -2, 2.3), (-4.4, 1.4, 2.2), (-1.4, -4, 2.4), (2, -3.6, 2.3), (-2, 3.2, 2.2), (1.6, 3, 2.2), (4, -0.4, 2.2), (-1.4, -0.6, 2.6), (1.6, 0, 2.4))], t, hot)
    for i, (px, up) in enumerate(((F[2][0], F[2][2]), (F[3][0], F[3][2]))):
        f.dot(WOOL, 3, (round(px), G - 1 - up), (round(px), G - 2 - up)); f.dot(BONE, 4, (round(px), G - up), (round(px) + 1, G - up))
    hx, hy = round(8 + x + head[0] + swell * 0.8), round(3 + y + head[1])
    f.g(hx, hy, LAMB_MASK, BONE, COAL, rim=True)
    f.dot(CORD, 3, (hx + 1, hy + 5), (hx + 2, hy + 6), (hx + 3, hy + 6)); f.dot(CORD, 4, (hx + 2, hy + 6))
    bell(f, hx + 3, hy + 7, 0, t)
    return f


def lambs():
    G = 14
    B = ((5, 0.0), (10, 0.5), (4, 0.5), (9, 0.0))
    A = {"idle": [lamb(i / 4.0, d=(0, (0, 0, 1, 1)[i]), hot=0.1) for i in range(4)],
         "walk": [lamb(i / 8.0, gait(i, B, 2.2, G, 2), (0, (0, -2, -2, -1, 0, -2, -2, -1)[i]), 0.2) for i in range(8)],
         "wind": [lamb(0.1, d=(-1, 0), hot=0.5, swell=0.5), lamb(0.2, d=(-1, 0), hot=0.8, swell=1.2)],
         "hit": [lamb(0.4, d=(1, -2), hot=1.0, swell=1.8), lamb(0.6, d=(2, -1), hot=1.0, swell=2.4), lamb(0.8, d=(2, 0), hot=1.0, swell=2.8)]}
    return A, (12, 8), {}


# --- the thornback: bone needles out of a black coat ----------------------------------------------------------
def thornback(t=0.0, feet=None, d=(0, 0), head=(0, 0), up=0.0, spent=0.0):
    """`up`: how far its needles stand; `spent`: how many are gone."""
    f = Fig()
    x, y = d
    G = 21
    F = feet or ((8, G, 0), (18, G, 0), (10, G, 0), (20, G, 0))
    for i in (0, 1):
        leg(f, ((9, 18)[i] + x, 15 + y), (F[i][0], F[i][1] - F[i][2]), 1.4, 1)
    # needles, the far row and then the near one, fanned from the spine
    def needles(row, n, L, dark):
        for i in range(n):
            u = i / (n - 1.0)
            q = rnd(i, row, 9)
            if q < spent:
                continue
            a = math.radians(-172 + 98 * u + 5 * wave(t, q) * (0.3 + up) - 10 * up * (0.5 - u))
            r = L * (0.82 + 0.3 * q) * (0.8 + 0.3 * up)
            bx, by = 5 + 14 * u + x, 13 - 6 * math.sin(math.pi * (0.15 + 0.6 * u)) + y
            ex, ey = bx + r * math.cos(a), by + r * math.sin(a)
            stroke(f, [(bx, by), ((bx + ex) / 2, (by + ey) / 2 - 0.4), (ex, ey)], (0.9, 0.75, 0.35), BONE, 2.9 - dark, 1.0, 1.0, tip=(0.72, CORD) if (i + row) % 2 == 0 else None, rim=True)
    needles(0, 9, 13, 0.9)
    stroke(f, [(5 + x, 15 + y), (11 + x, 13 + y), (18 + x, 12.5 + y), (22 + x, 13 + y)], (3.4, 5.0, 5.2, 3.6), WOOL, 2.2, 1.6, 0.2)
    coals(f, 14 + x, 16 + y, 3.0, 2.4, t, 3)
    needles(1, 10, 11, 0.0)
    for i in (2, 3):
        leg(f, ((10, 20)[i - 2] + x, 15.5 + y), (F[i][0], F[i][1] - F[i][2]), 1.7, 0)
    coat(f, [(5, 14, 22, 12, 9, 150, 96, 6, 1.1, 2.4, 1), (8, 10, 22, 9.5, 7, -176, -150, 6, 1.1, 3.0, 0)], t, d, 5)
    hx, hy = round(20 + x + head[0]), round(8 + y + head[1])
    f.g(hx, hy, HOUND_MASK, BONE, COAL, rim=True)
    f.dot(CORD, 3, *[(hx - 1 + i, hy + 7 + (i > 0) + (i > 2)) for i in range(4)])
    bell(f, hx + 2, hy + 9, 0, t)
    return f


def thornbacks():
    G = 21
    B = ((8, 0.0), (18, 0.5), (10, 0.5), (20, 0.0))
    A = {"idle": [thornback(i / 4.0, d=(0, (0, 0, 1, 1)[i]), head=(0, (0, 0, 0, 1)[i])) for i in range(4)],
         "walk": [thornback(i / 8.0, gait(i, B, 2.6, G, 2), (0, (0, -1, -1, 0, 0, -1, -1, 0)[i])) for i in range(8)],
         "wind": [thornback(0.1, d=(-1, 0), head=(0, 1), up=0.6), thornback(0.2, d=(-1, 1), head=(0, 2), up=1.0)],
         "hit": [thornback(0.4, d=(1, -1), up=1.2, spent=0.35), thornback(0.6, d=(1, 0), up=0.9, spent=0.5), thornback(0.8, up=0.4, spent=0.25)],
         "hold": [thornback(i / 2.0, up=0.7) for i in range(2)]}
    return A, (12, 3), {}


# --- the great ram -----------------------------------------------------------------------------------------
def ram(t=0.0, feet=None, d=(0, 0), head=(0, 0), deg=26, jaw=0.0):
    f = Fig()
    x, y = d
    G = 44
    F = feet or ((13, G, 0), (33, G, 0), (17, G, 0), (37, G, 0))
    hips = ((14, 31), (32, 31), (17, 32), (35, 32))
    for i in (0, 1):
        leg(f, (hips[i][0] + x, hips[i][1] + y), (F[i][0], F[i][1] - F[i][2]), 2.7, 1, 3, back=i % 2 == 0)
    # tail, then the mass of him
    for i in range(3):
        lock(f, 7 + x, 22 + i * 2 + y, 168 - i * 14, 10, 1.6, 1.8 + i * 0.3, 2, i + 40, t)
    stroke(f, [(9 + x, 26 + y), (17 + x, 23 + y), (27 + x, 21 + y), (37 + x, 21 + y)], (8, 10.5, 11.5, 9), WOOL, 1.7, 1.5, 0.2)
    coat(f, [(5, 24, 24, 28, 9, 142, 98, 13, 1.6, 1.7, 1.5), (22, 28, 38, 26, 7, 104, 84, 12, 1.6, 1.8, -1)], t, d)
    coals(f, 25 + x, 28 + y, 6.4, 5.4, t, 5)
    for i in (2, 3):
        leg(f, (hips[i][0] + x, hips[i][1] + y), (F[i][0], F[i][1] - F[i][2]), 3.3, 0, 3, back=i % 2 == 0)
    coat(f, [(4, 19, 20, 21, 9, 166, 112, 14, 1.7, 2.3, 2), (18, 20, 40, 21, 9, 118, 80, 9, 1.6, 2.5, 0), (8, 13, 28, 11, 10, 178, 120, 14, 1.7, 2.8, 2), (20, 10, 40, 12, 10, 200, 112, 11, 1.6, 3.2, 1)], t, d, 3)
    hx, hy = 41 + x + head[0], 15 + y + head[1]
    ram_horn(f, hx - 1.5, hy + 1.5, 9.5, 1.2)
    mask(f, hx, hy, 0.95, deg, jaw)
    ram_horn(f, hx - 3.5, hy + 2.5, 10.5, 0.0)
    collar(f, (33 + x, 24 + y), (38 + x, 30 + y), (44 + x, 29 + y + head[1] * 0.5), 1.0)
    bell(f, 38 + x, 30 + y, 2, t, True); bell(f, 43 + x, 29 + y + head[1] * 0.5, 2, t + 0.3)
    return f


def rams():
    G = 44
    B = ((14, 0.0), (33, 0.5), (17, 0.5), (36, 0.0))
    A = {"idle": [ram(i / 4.0, d=(0, (0, 0, 1, 1)[i]), head=(0, (0, 0, 0, 1)[i])) for i in range(4)],
         "walk": [ram(i / 8.0, gait(i, B, 4.6, G, 4), (0, (0, -1, -1, 0, 0, -1, -1, 0)[i]), (0, (0, 1, 1, 0)[i % 4])) for i in range(8)],
         "wind": [ram(0.1, d=(-2, 0), head=(-2, 3), deg=42), ram(0.2, d=(-3, 1), head=(-3, 6), deg=56)],
         "hit": [ram(0.4, ((11, G, 0), (36, G, 3), (15, G, 0), (41, G, 4)), (3, -1), (3, 2), 40), ram(0.6, ((10, G, 0), (38, G, 0), (14, G, 0), (43, G, 0)), (6, 0), (4, 0), 18, 0.5), ram(0.8, ((12, G, 0), (36, G, 0), (16, G, 0), (41, G, 0)), (4, 0), (2, 0), 20)],
         "rest": [ram(0.9, d=(2, 0), head=(1, 1)), ram(1.0, d=(1, 0))]}
    return A, (55, 24), {}


# --- the raven with the lamp -------------------------------------------------------------------------------
RAVEN_MASK = [
    "  344      ",
    " 34445     ",
    "344##55    ",
    "234de44455 ",
    " 1233444455",
    "   1122 344",
    "         3 ",
]


def raven(t=0.0, flap=0.0, d=(0, 0), glow=0, head=(0, 0), stab=0):
    """`flap`: -1 wings down, 1 wings up."""
    f = Fig()
    x, y = 14 + d[0], 14 + d[1]

    def wing(dark, dx):
        mid = 148 + (flap + 1) * 48  # degrees: down and back, to up and back
        for i in range(8):
            u = i / 7.0
            lock(f, x + dx + 2.5 - 4.5 * u, y - 1.5 + 1.0 * u, mid + 20 - 46 * u, 16 - 7.5 * u, 1.5, (1.9 if dark else 2.7) + (0.7 if i == 0 else 0) - 0.12 * i, 2.5 * flap, i + (50 if dark else 70), 0)
    wing(1, 3)
    for i, a in enumerate((172, 160, 148, 136)):   # tail
        lock(f, x - 4, y + 3 + i * 0.4, a, 10 - i, 1.4, 1.9 + 0.3 * i, 1, i + 20, t)
    stroke(f, [(x - 4, y + 3), (x + 1, y + 2.5), (x + 6, y)], (2.6, 4.2, 3.0), WOOL, 2.3, 1.6, 0.2)
    coat(f, [(x - 3, y + 1, x + 6, y - 1, 6, 150, 110, 5, 1.1, 2.7, 1)], t, (0, 0), 9)
    f.dot(COAL, 5 if wave(t) > 0 else 4, (x + 1, y + 4), (x + 2, y + 4)); f.dot(COAL, 3, (x, y + 4), (x + 1, y + 5)); f.dot(BONE, 3, (x, y + 3), (x + 2, y + 3))
    # claws, and what they carry on the red cord
    sw = 1.2 * wave(t, 0.15)
    f.dot(BONE, 3, (x, y + 7), (x + 3, y + 7)); f.dot(BONE, 4, (x + 1, y + 8), (x + 2, y + 8))
    if not stab:
        X, Y = round(x + 1 + sw), y + 12
        for i in range(3):
            f.dot(CORD, 3 + i % 2, (round(x + 1 + sw * i / 3.0), y + 9 + i))
        f.g(X - 2, Y, [" 343 ", "3bdb4", "2ded4", "2bdb3", " 232 "], BELL, COAL, rim=True)
        f.dot(COAL, 5, (X, Y + 2))
        if glow:
            for i in range(8):
                a = TAU * (i / 8.0 + t * 0.5)
                f.dot(COAL, 5 if i % 2 else 4, (round(X + (4.5 + glow) * math.cos(a)), round(Y + 2 + (4 + glow) * math.sin(a))))
    wing(0, 0)
    f.g(round(x + 5 + head[0]), round(y - 6 + head[1]), RAVEN_MASK, BONE, COAL, rim=True)
    f.dot(CORD, 3, (x + 5, y + 1), (x + 6, y + 2), (x + 7, y + 2))
    return f


def ravens():
    fl = (1.0, 0.45, -0.5, -0.9, -0.2, 0.5)
    A = {"idle": [raven(i / 4.0, (1.0, 0.2, -0.8, 0.0)[i], (0, (0, 1, 0, -1)[i])) for i in range(4)],
         "walk": [raven(i / 6.0, fl[i], (0, (0, 1, 0, -1, -1, 0)[i])) for i in range(6)],
         "loop": [raven(i / 4.0, (1.0, 0.2, -0.8, 0.0)[i], (0, (0, 1, 0, -1)[i]), 1 + i % 2) for i in range(4)],
         "hit": [raven(0.2, 1.0, (-1, -1), stab=1), raven(0.4, -0.8, (4, 2), head=(3, 2), stab=1), raven(0.6, 0.0, (2, 1), stab=1)]}
    return A, (17, 28), {}


# --- the old mammoth ---------------------------------------------------------------------------------------
def mammoth(t=0.0, feet=None, d=(0, 0), head=(0, 0), deg=14, trunk=0.0):
    """`trunk`: 0 hanging, 1 thrown up."""
    f = Fig()
    x, y = d
    G = 60
    F = feet or ((17, G, 0), (43, G, 0), (22, G, 0), (49, G, 0))
    hx, hy = 56 + x + head[0], 22 + y + head[1]

    def pillar(hip, foot, w, dark):
        px, py = foot[0], foot[1] - foot[2]
        stroke(f, [hip, ((hip[0] + px) / 2 + 1, (hip[1] + py) / 2), (px, py - 2)], (w, w * 0.8, w * 0.72), WOOL, 2.2 - dark, 1.2, 0)
        for i in range(4):
            lock(f, hip[0] - w * 0.7 + i * w * 0.5, (hip[1] + py) / 2 - 3 + i % 2 * 2, 96 - i * 4, 9, 1.4, 2.4 - dark, 0, i + round(hip[0]), t)
        for i in range(4):
            f.dot(BONE, 4 - round(dark), (round(px - 3 + i * 2), round(py))); f.dot(BONE, 2, (round(px - 2 + i * 2), round(py)))
    for i in (0, 1):
        pillar(((18, 43)[i] + x, 42 + y), F[i], 5.4, 1)
    # far tusk
    stroke(f, [(hx + 7, hy + 11), (hx + 16, hy + 17), (hx + 27, hy + 13), (hx + 31, hy + 2)], (2.2, 2.3, 1.7, 0.4), BONE, 2.0, 1.2, 0.8)
    for i in range(3):
        lock(f, 6 + x, 34 + i * 2 + y, 128 - i * 8, 15, 1.8, 1.7 + i * 0.3, 2, i + 60, t)
    stroke(f, [(11 + x, 34 + y), (22 + x, 28 + y), (36 + x, 24 + y), (50 + x, 24 + y)], (11, 16, 18, 13), WOOL, 1.6, 1.4, 0.2)
    coat(f, [(3, 36, 26, 42, 12, 128, 94, 15, 1.9, 1.6, 1), (24, 42, 52, 36, 12, 98, 80, 14, 1.9, 1.7, -1)], t, d, 1)
    coals(f, 33 + x, 37 + y, 9, 7.6, t, 6)
    for i in (2, 3):
        pillar(((22, 48)[i - 2] + x, 43 + y), F[i], 6.4, 0)
    coat(f, [(2, 29, 24, 32, 12, 152, 104, 17, 2.0, 2.1, 2), (22, 31, 54, 30, 13, 112, 78, 11, 1.8, 2.3, 0), (5, 20, 26, 14, 11, 168, 116, 18, 2.0, 2.6, 3), (22, 14, 42, 8, 11, 170, 108, 17, 2.0, 2.9, 3), (36, 6, 55, 11, 10, 196, 110, 14, 1.9, 3.2, 2)], t, d, 2)
    # the saddle cloth, with a row of bells, and candles somebody left
    px = panel(f, [(22 + x, 12 + y), (37 + x, 7 + y), (42 + x, 22 + y), (25 + x, 27 + y)], CORD, 2.9, 0.8, -0.8)
    for a, b in (((24, 24), (41, 19)), ((23, 15), (38, 10))):
        for q in run((a[0] + x, a[1] + y), (b[0] + x, b[1] + y)):
            if q in px:
                f.dot(BELL, 4 if q[0] % 2 else 3, q)
    f.dot(BONE, 4, *[(32 + a + x, 16 + b + y) for a, b in ((0, -2), (0, -1), (0, 0), (0, 1), (0, 2), (-2, 0), (-1, 0), (1, 0), (2, 0))])
    for i in range(4):
        bell(f, 27 + i * 4.6 + x, 27 - i * 1.5 + y, 1 + i % 2, t + i * 0.2)
    for i, (a, h) in enumerate(((26, 4), (30, 6), (34, 5))):
        f.dot(BONE, 4, *[(a + x, 9 - i * 1 + y - b) for b in range(h)]); f.dot(BONE, 2, *[(a - 1 + x, 9 - i + y - b) for b in range(h - 1)])
        f.dot(COAL, 5, (a + x, 8 - i - h + y)); f.dot(COAL, 4, (a + x, 7 - i - h + y))
    # trunk, mask, near tusk
    q = lambda u, v: (hx + u, hy + v)
    coat(f, [(50, 8, 58, 10, 5, 176, 128, 12, 1.8, 3.2, 2)], t, d, 7)
    pts = [q(13, 9), q(17, 19), q(15, 29), q(19, 35)]
    if trunk:
        up = [q(13, 7), q(22, 6), q(27, -4), q(23, -13)]
        pts = [(a[0] + (b[0] - a[0]) * trunk, a[1] + (b[1] - a[1]) * trunk) for a, b in zip(pts, up)]
    stroke(f, pts, (4.4, 3.3, 2.4, 1.7), WOOL, 3.0, 1.4, 0.2, tex=lambda X, Y, u, v: -1.1 if (u * 11) % 1 < 0.3 else 0.3)
    stroke(f, [q(-1, 7), q(1, 13), q(5, 17)], (5, 4.5, 2.5), WOOL, 2.4, 1.3, 0)
    mask(f, hx, hy, 1.12, deg + 14, None)
    stroke(f, [q(3, 12), q(12, 21), q(24, 19), q(30, 7)], (2.6, 2.9, 2.2, 0.4), BONE, 3.1, 1.3, 0.6, tex=lambda X, Y, u, v: -0.8 if (u * 9) % 1 < 0.14 and u > 0.2 else 0)
    line = spline([q(3, 12), q(12, 21), q(24, 19), q(30, 7)])
    for k in (0.16, 0.28):
        a = line[int(len(line) * k)]
        f.dot(CORD, 4, *[(round(a[0]) + j // 2, round(a[1]) - 2 + j) for j in range(5)])
    collar(f, (44 + x, 32 + y), (52 + x, 42 + y), (60 + x, 38 + y), 1.3)
    bell(f, 49 + x, 40 + y, 2, t, True); bell(f, 56 + x, 40 + y, 2, t + 0.3, True)
    return f


def mammoths():
    G = 60
    B = ((17, 0.0), (43, 0.5), (22, 0.5), (49, 0.0))
    A = {"idle": [mammoth(i / 4.0, d=(0, (0, 0, 1, 1)[i]), head=(0, (0, 0, 0, 1)[i])) for i in range(4)],
         "walk": [mammoth(i / 8.0, gait(i, B, 4.6, G, 4), (0, (0, -1, -1, 0, 0, -1, -1, 0)[i]), (0, (0, 1, 1, 0)[i % 4])) for i in range(8)],
         "wind": [mammoth(0.1, d=(-1, 0), head=(-1, -2), deg=4, trunk=0.6), mammoth(0.2, ((17, G, 0), (43, G, 5), (22, G, 0), (49, G, 8)), (-3, -3), (-2, -5), -6, 1.0)],
         "hit": [mammoth(0.4, d=(2, 0), head=(2, 3), deg=24, trunk=0.5), mammoth(0.6, d=(3, 2), head=(3, 5), deg=30, trunk=0.0), mammoth(0.8, d=(2, 1), head=(2, 3), deg=24)],
         "rest": [mammoth(0.9, d=(1, 0), head=(1, 1)), mammoth(1.0)]}
    return A, (84, 34), {}


# --- the kid: digs, carries, and lies down to become a building -------------------------------------------------
KID_MASK = [
    "4 5       ",
    "34 5      ",
    " 3445     ",
    " 344##5   ",
    " 23#de445 ",
    "  12334445",
    "    122 3 ",
]


def kid(t=0.0, feet=None, d=(0, 0), head=(0, 0), dust=0):
    f = Fig()
    x, y = d
    G = 15
    F = feet or ((4, G, 0), (11, G, 0), (5, G, 0), (12, G, 0))
    for i in (0, 1):
        leg(f, ((5, 11)[i] + x, 10 + y), (F[i][0], F[i][1] - F[i][2]), 0.9, 1)
    lock(f, 3 + x, 8 + y, -150, 4, 1.0, 2.6, 0, 3, t)
    curls(f, [(a + x, b + y, r) for a, b, r in ((4, 9.4, 2.2), (6.6, 10, 2.2), (9.4, 10, 2.2), (4.6, 7, 2.2), (7.4, 6.8, 2.3), (10.2, 7.2, 2.3))], t, 0.12)
    # a pannier for what it digs
    f.g(3 + x, 5 + y, ["3443 ", "2de3 ", "23332", " 122 "], BELL, COAL, rim=True)
    for i in (2, 3):
        leg(f, ((6, 12)[i - 2] + x, 10 + y), (F[i][0], F[i][1] - F[i][2]), 1.05, 0)
    hx, hy = round(10 + x + head[0]), round(3 + y + head[1])
    f.g(hx, hy, KID_MASK, BONE, COAL, rim=True)
    f.dot(CORD, 3, (hx, hy + 6), (hx + 1, hy + 7), (hx + 2, hy + 7))
    bell(f, hx + 2, hy + 8, 0, t)
    for i in range(dust):
        f.dot("soilb", 3 + i % 2, (18 + i * 2 + x, G - 1 - (i * 5) % 4))
    return f


def kids():
    G = 15
    B = ((4, 0.0), (11, 0.5), (5, 0.5), (12, 0.0))
    A = {"idle": [kid(i / 2.0, d=(0, i)) for i in range(2)],
         "walk": [kid(i / 8.0, gait(i, B, 2.4, G, 2), (0, (0, -1, -1, 0, 0, -1, -1, 0)[i])) for i in range(8)],
         "loop": [kid(0.0, d=(-1, 0), head=(-1, 0)), kid(0.15, d=(-2, 0), head=(-1, -1)), kid(0.3, d=(-2, 0), head=(-1, -1)), kid(0.5, d=(1, 0), head=(1, 2)), kid(0.6, d=(2, 1), head=(1, 4), dust=4), kid(0.7, d=(2, 1), head=(0, 4), dust=3), kid(0.85, d=(0, 0), head=(0, 1), dust=1)]}
    return A, (18, 9), {}


# --- what comes out of the cradle --------------------------------------------------------------------------
def tiny(t=0.0, feet=None, d=(0, 0), head=(0, 0)):
    f = Fig()
    x, y = d
    G = 11
    F = feet or ((3, G, 0), (7, G, 0))
    for px, _, up in F:
        f.dot(WOOL, 2, (round(px), G - 1 - up)); f.dot(BONE, 4, (round(px), G - up), (round(px) + 1, G - up))
    curls(f, [(a + x, b + y, r) for a, b, r in ((2.6, 7.6, 2.0), (5.4, 8, 2.0), (3.4, 5.4, 2.0), (6, 5.6, 2.0))], t, 0.2)
    f.g(round(5 + x + head[0]), round(3 + y + head[1]), ["4 5    ", "3445   ", "34##5  ", "2#e445 ", " 123345"], BONE, COAL, rim=True)
    f.dot(CORD, 3, (6 + x, 9 + y), (7 + x, 9 + y)); f.dot(BELL, 5, (8 + x, 9 + y))
    return f


def tinies():
    G = 11
    B = ((3, 0.0), (7, 0.5))
    st = lambda i, n: strides(i, B, 2.0, G, 2, n)
    A = {"idle": [tiny(i / 4.0, d=(0, (0, 0, 1, 1)[i])) for i in range(4)], "walk": [tiny(i / 6.0, st(i, 6), (0, (0, -1, -1, 0, -1, -1)[i])) for i in range(6)],
         "wind": [tiny(0.1, d=(-1, 0)), tiny(0.2, d=(-2, 1))], "hit": [tiny(0.4, d=(2, -2), head=(1, 0)), tiny(0.6, d=(3, -1), head=(1, 1)), tiny(0.8, d=(2, 0), head=(0, 1))], "rest": [tiny(0.9, d=(1, 0)), tiny(1.0)]}
    return A, (12, 6), {}


# --- the cradle: a chest of ribs on four legs, with a fire in it -----------------------------------------------
def cradle(t=0.0, feet=None, d=(0, 0), wide=0.0, out=None):
    """`wide`: how far the ribs open; `out`: a young one on its way (0..1)."""
    f = Fig()
    x, y = d
    G = 34
    F = feet or ((6, G, 0), (28, G, 0), (10, G, 0), (24, G, 0))
    hips = ((9, 24), (26, 24), (12, 26), (22, 26))
    for i in (0, 1):
        k = (hips[i][0] + (-6 if i == 0 else 6) + x, 19 + y)
        stroke(f, [(hips[i][0] + x, hips[i][1] + y), k, (F[i][0], F[i][1] - F[i][2])], (1.6, 1.5, 0.6), BONE, 2.0, 1.1, 0.4)
    # wool behind, the fire, the young asleep in it
    coat(f, [(5, 22, 30, 22, 11, 172, 8, 9, 1.6, 1.9, 1), (7, 13, 27, 13, 9, 205, 335, 9, 1.5, 2.2, 0)], t, d, 4)
    X, Y, rx, ry = 17 + x, 18 + y, 10.5 + wide, 9.5
    c = {}
    for q in oval(X, Y, rx, ry):
        e = math.hypot((q[0] - X) / rx, (q[1] - Y) / ry)
        c[q] = INK if e > 0.9 else (COAL, max(1, min(5, round(5.2 - 4.0 * (e - 0.1 * wave(t))))))
    f.paint(c)
    for i, (a, b) in enumerate(((-4, 3), (3, 4), (0, -1))):
        curls(f, [(X + a, Y + b, 2.6)], t); f.dot(BONE, 4, (X + a + 2, round(Y + b))); f.dot(BONE, 3, (X + a + 3, round(Y + b) + 1))
    if out is not None:
        m = tiny(t)
        f.paint({(px + round(X - 4 + 12 * out), py + round(Y - 5 + 10 * out)): v for (px, py), v in m.px.items()})
    # the ribs over it, a spine along the top
    for k in (-1, -0.42, 0.42, 1):
        stroke(f, [(X + k * rx * 0.55, Y - ry - 1), (X + k * (rx + 1.0 + wide), Y - 1), (X + k * rx * 0.62, Y + ry + 0.5)], (1.1, 0.9, 0.45), BONE, 3.2, 1.1, 0.0, rim=False)
    stroke(f, [(X - rx * 0.7, Y - ry), (X, Y - ry - 2), (X + rx * 0.8, Y - ry)], (1.6, 2.0, 1.4), BONE, 3.2, 1.2, 0.2, tex=lambda a, b, u, v: -1.0 if (u * 7) % 1 < 0.3 else 0)
    for i in (2, 3):
        k = (hips[i][0] + (-9 if i == 2 else 10) + x, 20 + y)
        stroke(f, [(hips[i][0] + x, hips[i][1] + y), k, (F[i][0] + (-2 if i == 2 else 2), F[i][1] - F[i][2])], (1.9, 1.8, 0.6), BONE, 3.1, 1.2, 0.4)
    f.g(round(23 + x), round(5 + y), HOUND_MASK, BONE, COAL, rim=True)
    for i in range(3):
        bell(f, 11 + i * 6 + x, 27 + (i == 1) + y, 1, t + i * 0.3)
    return f


def cradles():
    G = 34
    B = ((6, 0.0), (28, 0.5), (9, 0.5), (24, 0.0))
    A = {"idle": [cradle(i / 4.0, d=(0, (0, 0, 1, 1)[i])) for i in range(4)],
         "walk": [cradle(i / 8.0, gait(i, B, 3.0, G, 3), (0, (0, -1, -1, 0, 0, -1, -1, 0)[i])) for i in range(8)],
         "wind": [cradle(0.1, d=(0, 1), wide=1.0), cradle(0.2, d=(0, 1), wide=2.2)],
         "hit": [cradle(0.4, d=(0, -1), wide=2.4, out=0.2), cradle(0.6, d=(0, 0), wide=2.0, out=0.6), cradle(0.8, wide=1.0, out=1.0)],
         "hold": [cradle(i / 2.0, wide=0.6) for i in range(2)]}
    return A, (30, 26), {}


# --- the Old Ewe, who throws her lambs ------------------------------------------------------------------------
def ewe(t=0.0, feet=None, d=(0, 0), head=(0, 0), deg=18, jaw=0.0, load=None):
    """`load`: where a lamb she has on her horns is, 0 taking it up, 1 letting go."""
    f = Fig()
    x, y = d
    G = 56
    F = feet or ((15, G, 0), (40, G, 0), (20, G, 0), (45, G, 0))
    hips = ((17, 42), (39, 42), (21, 43), (43, 43))
    for i in (0, 1):
        leg(f, (hips[i][0] + x, hips[i][1] + y), (F[i][0], F[i][1] - F[i][2]), 3.2, 1, 3, back=i % 2 == 0)
    stroke(f, [(11 + x, 34 + y), (22 + x, 29 + y), (36 + x, 27 + y), (46 + x, 27 + y)], (10, 15, 15, 10), WOOL, 1.7, 1.4, 0.2)
    # a fleece nobody ever cut
    B = []
    for r in range(4):
        n = (9, 11, 11, 9)[r]
        for i in range(n):
            u = i / (n - 1.0)
            B.append((7 + 38 * u + (r % 2) * 1.6 + x, 38 - r * 6.4 - 5.5 * math.sin(math.pi * u) + y, 3.9 + 0.5 * rnd(i, r)))
    curls(f, B, t, 0.10)
    coals(f, 29 + x, 39 + y, 8, 5.6, t, 5)
    coat(f, [(8, 40, 23, 45, 8, 120, 92, 9, 1.6, 2.2, 1), (34, 45, 46, 40, 7, 92, 78, 9, 1.6, 2.2, 0)], t, d, 8)
    for i in (2, 3):
        leg(f, (hips[i][0] + x, hips[i][1] + y), (F[i][0], F[i][1] - F[i][2]), 3.8, 0, 3, back=i % 2 == 0)
    hx, hy = 51 + x + head[0], 20 + y + head[1]
    stroke(f, [(42 + x, 26 + y), (47 + x, 23 + y), (hx, hy + 3)], (8, 7, 5), WOOL, 2.6, 1.4, 0.2)
    # four horns: two up like a gate, two down like a yoke
    horn(f, [(hx + 1, hy - 4), (hx + 1, hy - 14), (hx - 5, hy - 24), (hx - 14, hy - 28)], (2.3, 2.0, 1.4, 0.4), 1.0)
    if load is not None:
        m = lamb(t, hot=0.6, swell=0.3)
        f.paint({(px + round(hx - 16 + 26 * load), py + round(hy - 34 + 8 * abs(load - 0.4))): v for (px, py), v in m.px.items()})
    ram_horn(f, hx - 4, hy + 5, 7.5, 0.2, 0.95)
    mask(f, hx, hy, 1.1, deg, jaw)
    horn(f, [(hx - 1, hy - 4), (hx - 3, hy - 14), (hx - 11, hy - 22), (hx - 21, hy - 24)], (2.6, 2.3, 1.5, 0.4))
    f.dot(CORD, 4, *[(round(hx) - 2 + i, round(hy) - 9 + i // 3) for i in range(5)]); bell(f, hx + 1, hy - 8, 4, t)
    bell(f, hx - 12, hy - 20, 5, t + 0.4)
    collar(f, (41 + x, 33 + y), (47 + x, 40 + y), (55 + x, 35 + y + head[1] * 0.4), 1.3)
    bell(f, 45 + x, 39 + y, 1, t, True); bell(f, 51 + x, 38 + y, 2, t + 0.3, True)
    return f


def ewes():
    G = 56
    B = ((16, 0.0), (40, 0.5), (20, 0.5), (44, 0.0))
    A = {"idle": [ewe(i / 4.0, d=(0, (0, 0, 1, 1)[i]), head=(0, (0, 0, 0, 1)[i])) for i in range(4)],
         "walk": [ewe(i / 8.0, gait(i, B, 4.4, G, 4), (0, (0, -1, -1, 0, 0, -1, -1, 0)[i]), (0, (0, 1, 1, 0)[i % 4])) for i in range(8)],
         "wind": [ewe(0.1, d=(-1, 0), head=(-1, 3), deg=34, load=0.0), ewe(0.2, d=(-2, 1), head=(-2, 4), deg=40, load=0.15)],
         "hit": [ewe(0.4, d=(2, -1), head=(2, -3), deg=2, load=0.8), ewe(0.6, d=(3, 0), head=(3, -2), deg=6, jaw=0.6), ewe(0.8, d=(1, 0), deg=12)],
         "rest": [ewe(0.9, d=(1, 0)), ewe(1.0)]}
    return A, (60, 4), {}


# --- the Shepherd himself ----------------------------------------------------------------------------------
def crook(f, hand, deg, t=0.0, glow=0):
    """A crook of bone as tall as he is, a lamp on its cord at the end of it."""
    a = math.radians(deg)
    ux, uy = math.sin(a), -math.cos(a)
    at = lambda u, v=0.0: (hand[0] + ux * u - uy * v, hand[1] + uy * u + ux * v)
    stroke(f, [at(-14), at(0), at(13)], (0.8, 0.85, 0.8), BONE, 3.0, 0.9, 0.3, tex=lambda x, y, u, v: -1 if (u * 9) % 1 < 0.2 else 0)
    stroke(f, [at(13), at(18, 0.5), at(20, 4), at(17, 7), at(14, 5.5)], (0.9, 1.0, 1.0, 0.9, 0.5), BONE, 3.4, 1.0, 0.3)
    X, Y = at(14, 6)
    X, Y = round(X + 0.8 * wave(t)), round(Y)
    f.dot(CORD, 4, (X, Y), (X, Y + 1))
    f.g(X - 2, Y + 2, [" 343 ", "3bdb4", "2ded4", "2bdb3", " 232 "], BELL, COAL, rim=True)
    if glow:
        for i in range(8):
            b = TAU * (i / 8.0 + t * 0.5)
            f.dot(COAL, 5 if i % 2 else 4, (round(X + (4 + glow) * math.cos(b)), round(Y + 4 + (4 + glow) * math.sin(b))))
    f.dot(CORD, 3, *[tuple(round(v) for v in at(2 + i * 0.7, (-1) ** i)) for i in range(4)])


def shepherd(t=0.0, feet=None, d=(0, 0), hand=(23, 20), deg=4, glow=0, lean=0):
    f = Fig()
    x, y = d
    G = 34
    F = feet or ((10, G, 0), (17, G, 0))
    for (px, _, up), dark in ((F[1], 1), (F[0], 0)):
        stroke(f, [(px + 1, 27 + y), (px + 1, G - 2 - up)], (1.4, 1.1), WOOL, 2.2 - dark, 1, 0); f.dot(BONE, 4 - dark, (round(px), G - up), (round(px) + 1, G - up), (round(px) + 2, G - up)); f.dot(BONE, 2, (round(px) + 1, G - 1 - up))
    # far arm
    stroke(f, [(16 + x, 15 + y), (19 + x, 19 + y), (20 + x, 22 + y)], (1.8, 1.5, 1.0), WOOL, 1.7, 1, 0)
    # a cloak of fleeces to the shin
    stroke(f, [(13 + x + lean, 12 + y), (13 + x, 20 + y), (13 + x, 28 + y)], (5, 6.2, 6.6), WOOL, 1.8, 1.4, 0.2)
    coat(f, [(7, 25, 19, 25, 8, 112, 78, 8, 1.4, 1.9, 0), (6, 18, 20, 18, 8, 122, 74, 9, 1.4, 2.4, 0), (6, 12, 20, 12, 8, 142, 60, 8, 1.4, 3.0, 0)], t, (x + lean * 0.5, y), 6)
    coals(f, 15 + x, 21 + y, 2.9, 3.4, t, 3)
    collar(f, (8 + x + lean, 14 + y), (13 + x + lean, 18 + y), (19 + x + lean, 14 + y), 1.0)
    bell(f, 13 + x + lean, 18 + y, 0, t, True)
    hx, hy = 14 + x + lean, 7 + y
    ram_horn(f, hx - 1.2, hy + 1.2, 6.2, 1.2, 1.1)
    mask(f, hx, hy, 0.66, 16)
    ram_horn(f, hx - 2.6, hy + 2.2, 6.6, 0.0, 1.1)
    # near arm on the crook
    X, Y = hand[0] + x, hand[1] + y
    crook(f, (X, Y), deg, t, glow)
    stroke(f, [(10 + x + lean, 15 + y), ((10 + x + X) / 2, max(15 + y, Y) + 2.5), (X, Y)], (2.4, 2.0, 1.2), WOOL, 2.9, 1.2, 0)
    f.dot(BONE, 4, (round(X), round(Y)), (round(X) + 1, round(Y))); f.dot(BONE, 3, (round(X), round(Y) + 1), (round(X) + 1, round(Y) + 1))
    return f


def shepherds():
    G = 34
    W = lambda i: strides(i, ((10, 0.0), (17, 0.5)), 3.2, G, 2)
    A = {"idle": [shepherd(i / 4.0, d=(0, (0, 0, 1, 1)[i])) for i in range(4)],
         "walk": [shepherd(i / 8.0, W(i), (0, (0, -1, -1, 0, 0, -1, -1, 0)[i]), (23 + 1.6 * math.sin(TAU * i / 8), 20), 4 + 6 * math.sin(TAU * i / 8)) for i in range(8)],
         "wind": [shepherd(0.1, d=(-1, 0), hand=(18, 17), deg=-14, glow=1, lean=-1), shepherd(0.2, d=(-1, 0), hand=(15, 15), deg=-26, glow=2, lean=-1)],
         "hit": [shepherd(0.4, ((8, G, 0), (20, G, 0)), (1, 0), (25, 15), 34, 3, 1), shepherd(0.6, ((8, G, 0), (21, G, 0)), (2, 0), (26, 16), 46, 2, 2), shepherd(0.8, ((9, G, 0), (19, G, 0)), (1, 0), (25, 17), 30, 1, 1)],
         "rest": [shepherd(0.9, hand=(24, 19), deg=16), shepherd(1.0)]}
    return A, (36, 6), {}


# --- the spine: a worm that is all backbone ----------------------------------------------------------------
SPINE_MASK = [
    " 4  dee      ",
    "344cdeee     ",
    " 34ccdddee   ",
    "  bccdddddee ",
    "  bbccccddddd",
    "  abb1c1c1c1d",
    "   abbbbbbcb ",
    "     aabbb   ",
]


def spine():
    import beasts_more
    face = beasts_more.WHIP_FACE
    beasts_more.WHIP_FACE = SPINE_MASK
    try:
        b = beasts_more.WhipWorm()
        b.flesh, b.shell, b.eye = BONE, WOOL, COAL
        PACK.dress = {"bone": BONE, "beast_bone": BONE, "leather": "soilb", "beast_shell": "soilb", "beast_amber": COAL, "red": CORD}
        PACK.add("shepherd_whip_worm", b.n, b.cell, b.anims(), (26, 19), s_tip=(22, 7))
    finally:
        beasts_more.WHIP_FACE = face
        PACK.dress = {}


# --- the dead who get up for him: a mask tied on, a cord round the neck ----------------------------------------
def husk():
    from rig import Human, Pose, lunge
    from troops import TROOP
    rags = ["bcdddc", "abccdc", "abdccc", "ab.ccc", "a.b.cb"]

    def head(f, x, y, p):
        f.g(x, y, [
            " 4  5    ",
            " 34 45   ",
            "  34445  ",
            " g344##5 ",
            " gh3#de45",
            "  ghh2#33",
            "  fghhi  ",
        ] if not p.kw.get("jaw") else [
            " 4  5    ",
            " 34 45   ",
            "  34445  ",
            " g344##5 ",
            " gh3#de45",
            "  gh##2#3",
            "  fghhi  ",
        ], BONE, COAL, "rot", rim=True)

    def back(f, dx, dy, p):
        for i in range(5):
            lock(f, 4.5 + i * 0.8 + dx, 7 + i * 0.3 + dy, 150 - i * 10, 6.5, 1.2, 2.0 + i * 0.2, 1, i + 3, p.t)

    def cord(f, dx, dy, p):
        f.dot(CORD, 3, *[(6 + i + dx, 7 + (i > 1) + dy) for i in range(4)]); f.dot(CORD, 4, (8 + dx, 8 + dy))
        bell(f, 9 + dx, 8 + dy, 0, p.t)
    h = Human(dict(TROOP, step=2.4), rags, ["iron", WOOL, "red"], "rot", head, leg=WOOL, boot="rot", glove="rot", back=back, front=cord)
    g = h.geo

    def carry(k, bob):
        s = math.sin(TAU * k)
        d = (1 if s > 0.3 else 0, bob + (1 if s < -0.6 else 0))
        return Pose(d=d, head=(1 if s > 0.5 else 0, 0), hand=(13 + s, 7.5 + d[1] + s * 0.8), hand2=(14 - s, 8.5 + d[1] - s * 0.8))
    st = lambda **k: h.draw(Pose(**k))
    A = {"idle": [st(hand=(12, 9), hand2=(13, 9)), st(d=(0, 1), hand=(12, 10), hand2=(13, 10), t=0.5)],
         "walk": h.walk(carry),
         "wind": [st(d=(-1, 0), hand=(8, 3), hand2=(11, 3), jaw=1, t=0.1), st(d=(-2, 0), head=(-1, 0), hand=(5, 1), hand2=(10, 1), jaw=1, t=0.2)],
         "hit": [st(d=(2, 0), feet=lunge(g, 0.6), head=(1, 0), hand=(14, 4), hand2=(16, 5), jaw=1, t=0.5), st(d=(3, 1), feet=lunge(g, 1.0), head=(1, 1), hand=(16, 9), hand2=(17, 10), t=0.6),
                 st(d=(3, 1), feet=lunge(g, 1.0), head=(1, 1), hand=(14, 12), hand2=(16, 12), t=0.8)],
         "rest": [st(d=(1, 1), feet=lunge(g, 0.4), hand=(12, 11), hand2=(13, 11), t=1.0)]}
    PACK.add("shepherd_thrall", 18, 46, A, (16, 8))


def build():
    for kind, n, cell, made, cx in (("wolf", 18, 54, hounds(), 9.5), ("puffer", 16, 44, lambs(), 7), ("quillback", 23, 63, thornbacks(), 14), ("rhino", 46, 126, rams(), 25), ("nurse", 24, 72, ravens(), 15), ("mammoth", 62, 200, mammoths(), 33),
                                    ("pack_grub", 17, 51, kids(), 8), ("hatchling", 13, 39, tinies(), 5.5), ("nest", 36, 80, cradles(), 17), ("brood_matron", 58, 160, ewes(), 30), ("husk_shepherd", 36, 96, shepherds(), 14)):
        add("shepherd_" + kind, n, cell, centred(made, n, cx))
    husk()
    spine()
    # his base: the same bone and black fleece, the same coals
    import missions
    borrowed("shepherd", ("warren", "brood_pit"), {"leather": WOOL, "soil": WOOL, "stone": WOOL, "grave": WOOL, "beast_shell": WOOL, "steel": WOOL, "iron": WOOL, "bone": BONE, "gold": COAL, "fire": COAL, "orange": COAL,
                                                   "beast_amber": COAL, "red": CORD, "velvet": CORD, "beast_umber": WOOL, "beast_wine": CORD, "beast_rust": CORD}, missions.build)


KINDS = ["shepherd_wolf", "shepherd_puffer", "shepherd_quillback", "shepherd_rhino", "shepherd_nurse", "shepherd_mammoth", "shepherd_pack_grub", "shepherd_hatchling", "shepherd_nest", "shepherd_brood_matron", "shepherd_husk_shepherd", "shepherd_whip_worm", "shepherd_thrall", "shepherd_warren", "shepherd_brood_pit"]
