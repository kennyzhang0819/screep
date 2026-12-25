"""The Stoker's army: machines built like insects and crabs, each with a fire inside. Black iron joints, burnt-orange
shells laid over one another, and molten light wherever two of them part. No wheels but the one that rolls itself, no
turrets: every one has a shape and a gait of its own. See docs/missions/commanders.md."""
import math
import core
from core import Fig, Tool, INK, PACK, rnd
from kit import stroke, spline, plate
from forge import oval, run, shade
from army import centred
from machines import add
from rig import AIMS

core.RAMPS.update({
    "ferrum": ["#0c0e13", "#1e222b", "#353b47", "#555d6b", "#868f9c", "#ccd3d8"],
    "enamel": ["#35110b", "#742612", "#b8471a", "#e8772a", "#ffae5a", "#ffe6b8"],
    "melt":   ["#5c1a07", "#bd440b", "#f78d1b", "#ffcb3c", "#fff290", "#ffffee"],
    "edge":   ["#1b1f27", "#4a5260", "#7d8794", "#adb6bf", "#dde3e6", "#ffffff"],
})
IRON, RED, MELT, STEEL = "ferrum", "enamel", "melt", "edge"
TAU = 2 * math.pi
wave = lambda t, ph=0.0: math.sin(TAU * (t + ph))


# --- what they are made of -----------------------------------------------------------------------------------
def shell(f, x, y, deg, L, W, bend=0.0, base=2.7, hot=True, t=0.0, ramp=RED):
    """One plate of the back: folded, its upper rim lit, a line of fire where it grows out from under the next."""
    plate(f, x, y, deg, L, W, ramp, bend, base)
    if hot:
        a = math.radians(deg)
        for k, s in ((1.4, 5 if wave(t, x * 0.07) > -0.2 else 4), (2.8, 3)):
            q = (round(x + k * math.cos(a)), round(y + k * math.sin(a)))
            if q in f.px:
                f.dot(MELT, s, q)


def melt(f, x, y, rx, ry, t=0.0, rim=True):
    """The fire itself, whitest in the middle."""
    k = 0.10 * wave(t)
    f.paint({q: (MELT, max(1, min(5, round(5.5 - 3.6 * (math.hypot((q[0] - x) / rx, (q[1] - y) / ry) - k))))) for q in oval(x, y, rx, ry)}, rim)


def slit(f, x, y, w, t=0.0):
    """All the face any of them has."""
    f.paint({(x + i, y + j): (MELT, 0) for i in range(-1, w + 1) for j in (-1, 0, 1)}, False)
    f.dot(MELT, 4, *[(x + i, y) for i in range(w)]); f.dot(MELT, 5, *[(x + i, y) for i in range(1, w) if wave(t, i * 0.1) > -0.6])


def leg(f, hip, foot, rise, w=1.6, dark=0.0, cap=True, lean=0.55):
    """A jointed iron leg, its knee high and well out, tapering to a spike."""
    k = (hip[0] + (foot[0] - hip[0]) * lean, min(hip[1], foot[1]) - rise)
    stroke(f, [hip, k], (w * 0.8, w), IRON, 2.6 - dark, 1.2, 0.2)
    side = 1 if foot[0] >= hip[0] else -1
    m = (k[0] + (foot[0] - k[0]) * 0.75 + side * w * 0.5, k[1] + (foot[1] - k[1]) * 0.5)
    stroke(f, [k, m, foot], (w * 0.95, w * 0.62, 0.35), IRON, 3.0 - dark, 1.2, 0.3, tip=(0.78, STEEL))
    if cap:
        a = math.degrees(math.atan2(m[1] - k[1], m[0] - k[0]))
        plate(f, k[0] - w * 0.9 * math.cos(math.radians(a)), k[1] - w * 0.9 * math.sin(math.radians(a)), a, w * 4.6, w * 2.3, RED, 0, 2.9 - dark)
        f.dot(MELT, 5 if dark < 0.5 else 3, (round(k[0]), round(k[1])))


def step(i, ph, n=8, stride=3.0, lift=3.0):
    """Where a foot is in its stride at frame i: (along, up)."""
    q = (i / n + ph) % 1.0
    if q < 0.5:
        return stride * (1 - 4 * q), 0.0
    s = (q - 0.5) * 2
    return stride * (2 * s - 1), lift * math.sin(math.pi * s)


def claw(f, x, y, deg, L, W, gape=0.3, dark=0.0):
    """Two curved jaws on one hinge, steel along the inside."""
    for s in (1, -1):
        d = deg + s * (8 + 34 * gape)
        a = math.radians(d)
        plate(f, x, y, d, L, W, RED, -s * L * 0.28, 2.8 - dark)
        b = math.radians(d)
        for k in (0.35, 0.55, 0.75):
            q = (x + k * L * math.cos(b) + s * L * 0.28 * k * k * math.sin(b), y + k * L * math.sin(b) - s * L * 0.28 * k * k * math.cos(b))
            f.dot(STEEL, 5, (round(q[0] + s * W * 0.32 * math.sin(b)), round(q[1] - s * W * 0.32 * math.cos(b))))


# --- the tick: digs, hauls, builds ---------------------------------------------------------------------------
def tick(t=0.0, d=(0, 0), i=None, bite=0.2, dip=0):
    f = Fig()
    x, y = d
    G = 15
    feet = ((1, 0.5), (7.5, 0.0), (13, 0.5))
    for n, (fx, ph) in enumerate(feet):
        dx, up = step(i, ph + 0.5, stride=1.6, lift=2) if i is not None else (0, 0)
        leg(f, (5.5 + n * 2 + x, 10 + y), (fx + 1 + dx, G - up), 2.4, 0.8, 1, False)
    claw(f, 11 + x, 10 + y + dip, 10 + dip * 9, 5.4, 2.6, bite, 0.6)
    f.ball(7.5 + x, 9.5 + y, 5.2, 3.4, IRON, lo=1, hi=3)
    melt(f, 6 + x, 9.6 + y, 2.2, 1.4, t, False)
    shell(f, 9.5 + x, 7.6 + y, 187, 9, 6.2, 1.5, 2.7, False)
    shell(f, 12.5 + x, 8 + y, 200, 8, 5.6, 1.5, 3.1, True, t)
    slit(f, 11 + x, 9 + y, 2, t)
    for n, (fx, ph) in enumerate(feet):
        dx, up = step(i, ph, stride=1.6, lift=2) if i is not None else (0, 0)
        leg(f, (5 + n * 2.6 + x, 11 + y), (fx + dx, G - up), 1.8, 0.9, 0, False)
    claw(f, 11.5 + x, 11 + y + dip, 14 + dip * 9, 6, 3, bite)
    return f


def ticks():
    A = {"idle": [tick(k / 4.0, (0, (0, 0, 1, 1)[k])) for k in range(4)], "walk": [tick(k / 8.0, (0, (0, -1, 0, 0)[k % 4]), k) for k in range(8)],
         "loop": [tick(k / 7.0, (a, 0), None, g, p) for k, (a, g, p) in enumerate(((-1, 0.9, -1), (-2, 1.1, -2), (-2, 1.1, -2), (1, 0.9, 1), (2, 0.0, 3), (2, 0.1, 3), (0, 0.4, 1)))]}
    return A, (16, 11), {}


# --- the ant lion: two jaws over a pit -----------------------------------------------------------------------
def antlion(t=0.0, d=(0, 0), gape=1.0, i=None, buried=False):
    f = Fig()
    x, y = d[0], d[1] + (4 if buried else 0)
    G = 17
    if not buried:
        for n, (fx, ph) in enumerate(((2, 0.0), (18, 0.5), (6, 0.5), (14, 0.0))):
            dx, up = step(i, ph, stride=1.6, lift=2) if i is not None else (0, 0)
            leg(f, (10 + (fx - 10) * 0.35 + x, 13 + y), (fx + dx, G - up), 1.8, 0.9, 1 if n < 2 else 0, False)
    # jaws: tusks as long as the rest of it, saw-edged inside
    for near in (0, 1):
        for s in (-1, 1):
            if (s > 0) != bool(near):
                continue
            a = 10 + s * 3.4 + x
            top = (a + s * (1.0 + 5.4 * gape), 2 + y + 3.5 * (1 - gape))
            mid = (a + s * (3.2 + 2.6 * gape), 8 + y)
            stroke(f, [(a, 13 + y), mid, top], (2.3, 1.9, 0.4), RED, 2.6 + 0.5 * near, 1.3, 0.7)
            for k in (0.4, 0.6, 0.8):
                line = spline([(a, 13 + y), mid, top])
                q = line[int(k * (len(line) - 1))]
                f.dot(STEEL, 5, (round(q[0] - s * 2.2), round(q[1]))); f.dot(STEEL, 3, (round(q[0] - s * 1.2), round(q[1])))
    melt(f, 10 + x, 12.5 + y, 3.4, 2.6, t)
    shell(f, 14.5 + x, 14 + y, 180, 9.5, 4.2, 0, 2.8, False)
    f.dot(MELT, 5 if wave(t) > -0.2 else 4, (9 + x, 12 + y), (10 + x, 12 + y), (11 + x, 12 + y))
    if buried:
        for n in range(11):
            f.ball(0.5 + n * 1.9 + d[0], G + 0.4 + (n % 2) * 0.5, 1.7, 1.4, "wood", lo=1, hi=3)
    return f


def antlions():
    A = {"idle": [antlion(k / 4.0, (0, (0, 0, 1, 1)[k]), 0.85) for k in range(4)], "walk": [antlion(k / 8.0, (0, (0, -1, 0, 0)[k % 4]), 0.6, k) for k in range(8)],
         "s_idle": [antlion(k / 4.0, (0, 0), 1.0 + 0.06 * wave(k / 4.0), None, True) for k in range(4)], "s_wind": [antlion(0.1, (0, 0), 1.25, None, True)],
         "s_hit": [antlion(0.4, (0, -1), -0.25, None, True), antlion(0.6, (0, -1), -0.2, None, True), antlion(0.8, (0, 0), 0.3, None, True)], "s_rest": [antlion(0.9, (0, 0), 0.6, None, True)],
         "s_hold": [antlion(0.0, (0, 0), 1.0, None, True)], "wind": [antlion(0.1, (0, 0), 1.2)], "hit": [antlion(0.4, (0, -1), -0.25), antlion(0.6, (0, 0), -0.1), antlion(0.8, (0, 0), 0.4)]}
    return A, (10, 3), {"s_tip": (10, 6)}


# --- the pillbug: curls up and rolls, burning -----------------------------------------------------------------
SNOUT = Tool([
    "...344.....",
    "..34555h45.",
    "f2344444hed",
    "f2233333gdc",
    "..12222f12.",
    "...111.....",
], [IRON, MELT, RED], (1, 2.5), tip=(11, 2.5))


def pillbug(f, t, rock, layer, siege):
    x, y = rock
    cx, cy = 14 + x, 13 + y
    if layer == 0:
        # the plates, eleven of them, each lying over the next all the way round, their edges a saw's
        f.paint({q: (RED, 2) for q in oval(cx, cy, 11.4, 11.4)})
        for n in range(11):
            a = TAU * n / 11 - TAU * t / 11
            px, py = cx + 9.0 * math.cos(a), cy + 9.0 * math.sin(a)
            shell(f, px, py, math.degrees(a) + 76, 10.5, 8.4, 2.6, 2.6 + 0.8 * -math.sin(a + 0.4), False)
        f.paint({q: (IRON, 1 if math.hypot(q[0] - cx, q[1] - cy) > 6 else 2) for q in oval(cx, cy, 7.4, 7.4)})
        melt(f, cx, cy, 5.2, 5.2, t)
        for n in range(3):  # the spokes that hold it, going round
            a = TAU * n / 3 - TAU * t / 11
            f.dot(IRON, 1, *run((cx, cy), (cx + 6 * math.cos(a), cy + 6 * math.sin(a))))
        return
    f.ball(cx, cy, 3.0, 3.0, IRON, lo=1, hi=4); f.dot(STEEL, 5, (round(cx), round(cy) - 1), (round(cx) - 1, round(cy) - 1))


# --- the borer: a centipede with a drill for a head ------------------------------------------------------------
def auger(k):
    rows = []
    for j in range(11):
        w = 17 - abs(j - 5) * 3
        rows.append("".join("0123454321"[(i * 2 + j * 3 - k * 3) % 10] if i < w - 1 else "0" for i in range(max(1, w))).replace("0", "1"))
    return Tool(rows, [STEEL], (0, 5), tip=(17, 5))


AUGERS = [auger(k) for k in range(4)]


def borer(t=0.0, i=None, d=(0, 0), out=0.0, spin=0, rear=0.0):
    f = Fig()
    G = 28
    N = 6
    P = []
    for n in range(N):
        up = 2.0 * math.sin(TAU * ((i or 0) / 8.0 - n * 0.19)) if i is not None else 1.1 * math.sin(n * 1.7) + 0.4 * wave(t, -n * 0.15)
        P.append((4 + n * 8.0 + d[0] + (out * 0.5 if n == N - 1 else 0), 18.5 - up + d[1]))
    for side, dark in ((1, 1.0), (0, 0.0)):
        for n, (x, y) in enumerate(P):
            ph = n * 0.19 + 0.5 * side
            dx, lift = step(i, ph, stride=2.8, lift=2.6) if i is not None else (0, 0)
            leg(f, (x + side, y + 2), (x - 4.6 + side * 2 + dx, G - lift), 0.4, 1.0, dark, False, 0.85)
        if side:
            hx, hy = P[-1]
            f.paint(AUGERS[spin % 4].at((hx + 6 + out, hy + 1), 0))
            for n, (x, y) in enumerate(P):   # bellies, and fire between them
                f.ball(x, y + 1.4, 4.6, 3.6, IRON, lo=1, hi=3)
                if n < N - 1:
                    a, b = P[n + 1]
                    melt(f, (x + a) / 2 + 0.6, (y + b) / 2, 1.7, 3.4, t + n * 0.17, False)
    for n, (x, y) in enumerate(P):
        # an arch of two plates to every ring
        big = 1.0 + 0.14 * (n == N - 1) - 0.12 * (n == 0)
        shell(f, x + 3.6, y + 3.4, 238, 12 * big, 6.4, 3.4, 2.4, False)
        shell(f, x + 4.4, y - 0.2, 196, 10.5 * big, 8.6 * big, 2.0, 3.0, True, t)
    hx, hy = P[-1]
    # a collar of steel round the drill, and the glow it runs in
    stroke(f, [(hx + 5, hy - 5), (hx + 6.6, hy + 1), (hx + 5, hy + 6)], (1.5, 1.8, 1.4), STEEL, 3.0, 1.2, 0)
    f.dot(MELT, 5, (round(hx + 7), round(hy)), (round(hx + 7), round(hy + 1))); f.dot(MELT, 4, (round(hx + 7), round(hy - 1)), (round(hx + 7), round(hy + 2)))
    return f


def borers():
    A = {"idle": [borer(k / 4.0) for k in range(4)], "walk": [borer(k / 8.0, k, spin=k) for k in range(8)]}
    tips = []
    for n, aim in enumerate(AIMS):
        tips.append((64, 19))
        A["hold@%d" % n] = [borer(0.0, spin=1)]
        A["hit@%d" % n] = [borer(0.4, None, (1, 0), 5, 1), borer(0.6, None, (2, 0), 4, 2), borer(0.8, None, (1, 0), 1, 3)]
    return A, tips[2], {"tips": tips}


# --- the scorpion: its tail is the gun -------------------------------------------------------------------------
STING = Tool([
    "....hii.......44..",
    "..hiij34455hi4445.",
    ".ghiij34444hi44555",
    "gghhii23333gh3344e",
    "gghhii22333gh3334d",
    ".fgghh12222fg2334d",
    "..ffgg.1111fg122..",
    "....ff........1...",
], [IRON, MELT, RED], (4, 4), tip=(18, 4))


def scorpion(f, t, rock, layer, siege):
    x, y = rock
    G = 42
    if layer == 0:
        for n, (hx, fx) in enumerate(((14, 7), (20, 21), (27, 33))):
            dx, up = step(int(t * 8), n * 0.33 + 0.5, stride=2.4, lift=2.4) if t else (0, 0)
            leg(f, (hx + 2 + x, 31 + y), (fx + 3 + dx, G - up), 6, 1.6, 1)
        # far claw
        if siege:
            stroke(f, [(33 + x, 30 + y), (41 + x, 28 + y), (45, 35)], (2.0, 1.7, 1.3), IRON, 1.8, 1, 0); claw(f, 45, 34, 86, 9, 5, 0.1, 1.0)
        else:
            stroke(f, [(33 + x, 29 + y), (39 + x, 24 + y), (44 + x, 25 + y)], (2.0, 1.7, 1.3), IRON, 1.8, 1, 0); claw(f, 43 + x, 25 + y, -6, 11, 6, 0.35, 1.0)
        # the tail: up and over, a plate to every joint
        T = [(9 + x, 30 + y), (-1 + x, 20 + y), (1 + x, 8 + y), (12 + x, 2 + y), (22 + x, 6 + y)] if not siege else [(9 + x, 30 + y), (4 + x, 21 + y), (9 + x, 12 + y), (17 + x, 9 + y), (22 + x, 8 + y)]
        line = spline(T, 12)
        stroke(f, T, (3.2, 2.8, 2.5, 2.2, 2.0), IRON, 2.0, 1.2, 0)
        for n in range(6):
            a, b = line[int(n * (len(line) - 7) / 6.0)], line[int(n * (len(line) - 7) / 6.0) + 6]
            dg = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
            shell(f, a[0], a[1], dg, 9.4 - n * 0.4, 8.2 - n * 0.5, 0, 2.8, True, t)
        return
    # body: four plates over a low iron belly, fire along the joint
    stroke(f, [(8 + x, 31 + y), (20 + x, 33 + y), (33 + x, 30 + y)], (4.4, 5.4, 4.0), IRON, 1.9, 1.3, 0.2)
    for n in range(8):
        f.dot(MELT, 5 if (n + int(t * 8)) % 3 == 0 else 4 if n % 2 else 3, (11 + n * 3 + x, 34 + y))
    for n, (a, b) in enumerate(((13, 29), (20, 28), (27, 27.6), (34, 28))):
        shell(f, a + x, b + y, 186, 12.5, 9.5, 2.5, 2.6 + 0.15 * n, True, t)
    slit(f, 32 + x, 29 + y, 4, t)
    for n, (hx, fx) in enumerate(((12, 3), (19, 17), (27, 30))):
        dx, up = step(int(t * 8), n * 0.33, stride=2.4, lift=2.4) if t else (0, 0)
        leg(f, (hx + x, 33 + y), (fx + dx - (3 if siege and n == 0 else 0), G - up), 6, 1.9, 0)
    if siege:
        stroke(f, [(32 + x, 32 + y), (38 + x, 29 + y), (40, 36)], (2.4, 2.0, 1.6), IRON, 2.8, 1.2, 0); claw(f, 40, 35, 92, 9, 5.6, 0.1)
    else:
        stroke(f, [(32 + x, 32 + y), (39 + x, 29 + y), (43 + x, 31 + y)], (2.4, 2.0, 1.6), IRON, 2.8, 1.2, 0); claw(f, 42 + x, 31 + y, 6, 13, 7, 0.35)


# --- the mantis: two guns folded like arms -----------------------------------------------------------------------
REAPER = Tool([
    "..hhii................",
    ".hhiijj34.4..4..4..4..",
    "hhiijj3455555555555545",
    "gghhii2344444444444434e",
    "gghhii2333333333333323d",
    ".fgghh12.2..2..2..2...",
    "..ffgg................",
], [IRON, MELT, RED], (3, 3), tip=(22, 3.5))


def mantis(t=0.0, i=None, d=(0, 0), arms=((0, 104), (0, 112)), back=(0, 0), crouch=0):
    """arms: for the far and the near gun, how far it is thrown forward (0 folded as in prayer, 1 out) and its angle."""
    f = Fig()
    x, y = d[0], d[1] + crouch
    G = 50
    F = ((5, 0.0), (36, 0.5), (12, 0.5), (43, 0.0))

    def foot(n):
        dx, up = step(i, F[n][1], stride=4.4, lift=4) if i is not None else (0, 0)
        return F[n][0] + dx, G - up

    def arm(k, far):
        out, deg = arms[k]
        r = math.radians(deg)
        sh = (27 + x - far * 1, 17 + y)
        e = (35 + 2 * out + 2 * far + x - back[k] * math.cos(r), 12 + 5 * out - 2 * far + y - back[k] * math.sin(r))
        stroke(f, [sh, ((sh[0] + e[0]) / 2 + 1, (sh[1] + e[1]) / 2 + 2.5), e], (2.2 - 0.4 * far, 2.0, 1.7), IRON, 2.9 - far, 1.2, 0)
        q = REAPER.at(e, deg)
        f.paint({p: (c[0], max(1, c[1] - 1)) if far and isinstance(c, tuple) and c[1] > 0 else c for p, c in q.items()})
        plate(f, sh[0] - 1, sh[1] - 2, 20, 9, 5.5, RED, 1, 3.0 - far)
    leg(f, (18 + x, 33 + y), foot(0), 7, 1.4, 1); leg(f, (25 + x, 32 + y), foot(1), 8, 1.4, 1)
    # the abdomen: a boat of plates with its stern in the air
    A = [(24, 32), (16, 33), (8, 29), (1, 20)]
    stroke(f, [(a + x, b + y) for a, b in A], (3.2, 4.2, 3.4, 0.8), IRON, 1.9, 1.3, 0)
    for n in range(8):
        f.dot(MELT, 5 if (n + int(t * 6)) % 3 == 0 else 3, (9 + n * 2 + x, 35 - (n < 2) + y))
    for n, (a, b, g, L, W) in enumerate(((5, 25, 234, 11, 5.5), (9.5, 28.5, 222, 12, 7.5), (15, 31, 208, 12.5, 9), (21, 31.5, 194, 12.5, 9.5))):
        shell(f, a + x, b + y, g, L, W, 1.5, 2.6 + n * 0.14, True, t)
    arm(0, 1)
    # the stem of its body, and the head that turns on it
    stroke(f, [(23 + x, 32 + y), (25 + x, 24 + y), (27 + x, 15 + y)], (3.0, 2.2, 2.0), IRON, 2.6, 1.4, 0)
    f.dot(MELT, 5, (26 + x, 23 + y), (26 + x, 24 + y)); f.dot(MELT, 4, (25 + x, 26 + y), (27 + x, 21 + y))
    shell(f, 26.5 + x, 24 + y, 116, 10, 7, 2, 2.7, True, t); shell(f, 28 + x, 16 + y, 112, 11, 7.6, 2, 3.0, True, t)
    for b, L, dk in ((-162, 16, 0.7), (-146, 14, 0.0)):
        plate(f, 28 + x, 8 + y, b, L, 3.4, RED, -2.5, 2.9 - dk)
    stroke(f, [(26 + x, 9 + y), (31 + x, 9 + y), (37 + x, 12.5 + y)], (3.0, 3.2, 0.7), IRON, 2.9, 1.4, 0.4)
    plate(f, 35 + x, 8.4 + y, 184, 11, 5, RED, 1, 3.2)
    slit(f, 31 + x, 10 + y, 4, t)
    leg(f, (20 + x, 34 + y), foot(2), 6, 1.7, 0); leg(f, (27 + x, 33 + y), foot(3), 7, 1.7, 0)
    arm(1, 0)
    return f


def mantises():
    A = {"idle": [mantis(k / 4.0, None, (0, (0, 0, 1, 1)[k])) for k in range(4)],
         "walk": [mantis(k / 8.0, k, (0, (0, -1, -1, 0)[k % 4]), ((0, 104 + 5 * wave(k / 8.0)), (0, 112 - 5 * wave(k / 8.0)))) for k in range(8)]}
    tips = []
    for n, aim in enumerate(AIMS):
        tips.append(REAPER.turn(REAPER.tip, (37, 17), aim))
        a = ((1, aim), (1, aim))
        A["wind@%d" % n] = [mantis(0.1, None, (0, 0), ((0.5, 60 + aim * 0.4), (0.4, 70 + aim * 0.4)))]
        A["hold@%d" % n] = [mantis(0.0, None, (0, 0), a, (0, 0), 1)]
        A["hit@%d" % n] = [mantis(0.4, None, (-1, 0), a, (0, 4), 1), mantis(0.6, None, (-1, 0), a, (4, 1), 1), mantis(0.8, None, (0, 0), a, (1, 0), 1)]
    return A, tips[2], {"tips": tips}


# --- the firefly: wing cases, and a lantern full of bombs ----------------------------------------------------------
def firefly(t=0.0, d=(0, 0), beat=0, drop=None):
    f = Fig()
    x, y = d[0], d[1] + round(1.2 * wave(t))
    # wings, a blur of steel behind the raised cases
    for s, dk in ((1, 1.0), (0, 0.0)):
        for n in range(3):
            a = -118 - n * 15 + (14 if beat % 2 else -10) + s * 26
            r = math.radians(a)
            stroke(f, [(26 + x + s * 2, 16 + y), (26 + x + 13 * math.cos(r), 16 + y + 13 * math.sin(r)), (26 + x + 25 * math.cos(r), 16 + y + 25 * math.sin(r))], (0.8, 2.6, 0.5), STEEL, 3.4 - dk - n * 0.5, 0.8, 0.4)
    # the lantern: six rings of melt in an iron cage, tail down
    L = [(23, 18), (16, 23), (10, 30), (8, 38)]
    stroke(f, [(a + x, b + y) for a, b in L], (5.2, 7.2, 6.4, 2.0), MELT, 3.4 + 0.5 * wave(t, 0.2), 1.5, 0.2)
    line = spline([(a + x, b + y) for a, b in L])
    for n in range(6):
        k = int((0.12 + 0.15 * n) * len(line))
        (ax, ay), (bx, by) = line[k - 1], line[min(len(line) - 1, k + 1)]
        g = math.atan2(by - ay, bx - ax)
        w = (6.4, 7.6, 7.8, 7.0, 5.4, 3.2)[n]
        nx, ny = -math.sin(g), math.cos(g)
        c = line[k]
        stroke(f, [(c[0] - nx * w, c[1] - ny * w), (c[0] + math.cos(g) * 1.6, c[1] + math.sin(g) * 1.6), (c[0] + nx * w, c[1] + ny * w)], (0.9, 0.7, 0.9), IRON, 2.8, 1.0, 0)
    if drop is not None:
        for n in range(3):
            q = (5 + n * 4 + x - n, 42 + y + drop * 6 + n * 3)
            f.ball(q[0], q[1], 2.1, 2.4, IRON, lo=1, hi=4); f.dot(MELT, 5, (round(q[0]), round(q[1])))
    # legs folded under
    for n in range(3):
        a = 25 + n * 4 + x
        stroke(f, [(a, 22 + y), (a - 3, 27 + y), (a + 1, 30 + y + n % 2)], (1.1, 0.9, 0.4), IRON, 2.6, 1.0, 0.2)
    f.ball(28 + x, 18 + y, 7.0, 5.4, IRON, lo=1, hi=4)
    # the cases thrown up and open
    plate(f, 27 + x, 14 + y, -146, 27, 10.5, RED, -7, 2.3); plate(f, 29 + x, 15 + y, -166, 27, 11.5, RED, -6, 2.9)
    shell(f, 34 + x, 15 + y, 184, 14, 10, 2, 3.0, True, t)
    # head and feelers
    stroke(f, [(33 + x, 17 + y), (38 + x, 18 + y), (42 + x, 21 + y)], (3.8, 3.4, 0.8), IRON, 2.8, 1.4, 0.4)
    slit(f, 36 + x, 18 + y, 4, t)
    for a, b in (((38, 14), (46, 6)), ((40, 15), (49, 10))):
        stroke(f, [(a[0] + x, a[1] + y), ((a[0] + b[0]) / 2 + x, (a[1] + b[1]) / 2 - 2 + y), (b[0] + x, b[1] + y)], (0.7, 0.6, 0.5), IRON, 3.0, 0.8, 0.2); f.dot(MELT, 5, (b[0] + x, b[1] + y))
    return f


def fireflies():
    A = {"idle": [firefly(k / 4.0, beat=k) for k in range(4)], "walk": [firefly(k / 4.0, beat=k) for k in range(4)], "wind": [firefly(0.1)],
         "hit": [firefly(0.3, (0, -1), 0, 0.0), firefly(0.5, (0, -1), 1, 0.5), firefly(0.8, (0, 0), 0, 1.0)]}
    A["s_idle"], A["s_hit"], A["s_wind"], A["s_rest"] = A["idle"], A["hit"], A["wind"], [firefly(0.9, (0, 0), 1)]
    return A, (8, 42), {"s_tip": (8, 42)}


# --- the hammerclaw ------------------------------------------------------------------------------------------------
def fist(f, w, deg, gape, big=1.0):
    """The great claw: a thick lower jaw, a thumb hinged on it, teeth like a gear's."""
    a = math.radians(deg)
    ux, uy = math.cos(a), math.sin(a)
    root = (w[0] - 2 * ux, w[1] - 2 * uy)
    plate(f, root[0] - 3 * uy, root[1] + 3 * ux, deg + 10, 27 * big, 15 * big, RED, -4, 2.5)
    plate(f, root[0] - 5 * uy + 3 * ux, root[1] + 5 * ux + 3 * uy, deg + 16, 15 * big, 9 * big, RED, -2, 3.2)
    plate(f, root[0] + 4 * uy, root[1] - 4 * ux, deg - 16 - 46 * gape, 24 * big, 9.5 * big, RED, 7, 3.1)
    for k in range(4):
        u = (9 + k * 4) * big
        f.dot(STEEL, 5, (round(root[0] + u * ux + 0.4 * uy), round(root[1] + u * uy - 0.4 * ux))); f.dot(STEEL, 3, (round(root[0] + u * ux - 0.7 * uy), round(root[1] + u * uy + 0.7 * ux)))
    f.ball(w[0], w[1], 3.8 * big, 3.8 * big, IRON, lo=1, hi=5); f.dot(STEEL, 5, (round(w[0]), round(w[1]) - 1)); f.dot(IRON, 0, (round(w[0]), round(w[1]) + 1))


def crab(t=0.0, i=None, d=(0, 0), hand=(63, 29), deg=-70, gape=0.18, elbow=(60, 46)):
    """hand: where the wrist of the great claw is, deg: which way it points."""
    f = Fig()
    x, y = d
    G = 62
    F = ((2, 0.0), (14, 0.5), (44, 0.0), (55, 0.5))
    for n, (fx, ph) in enumerate(F):
        dx, lift = step(i, ph + 0.5, stride=4, lift=4) if i is not None else (0, 0)
        leg(f, ((16, 22, 36, 42)[n] + x, 42 + y), (fx + (4 if n < 2 else -4) + dx, G - lift), 9, 1.9, 1, True, 0.62)
    # the small claw, held up behind its face
    stroke(f, [(43 + x, 38 + y), (50 + x, 33 + y), (49 + x, 25 + y)], (2.4, 2.0, 1.6), IRON, 2.0, 1.1, 0); claw(f, 49 + x, 26 + y, -84, 13, 6.5, 0.35, 0.7)
    # belly, and the grin of fire under the shell
    stroke(f, [(12 + x, 41 + y), (28 + x, 46 + y), (45 + x, 41 + y)], (4.5, 6.4, 4.5), IRON, 1.8, 1.3, 0.1)
    for n in range(14):
        a = 11 + n * 2.5 + x
        b = 42 + 1.6 * math.sin(math.pi * n / 13.0) + y
        f.dot(MELT, 5 if (n + int(t * 8)) % 3 == 0 else 4, (round(a), round(b)), (round(a) + 1, round(b))); f.dot(MELT, 3, (round(a), round(b) + 1))
    # the shell: a low dome of plates spread from its middle, two rows, the front row over the back
    for n in range(9):
        k = n / 8.0
        a = 190 + 160 * k
        q = (28.5 + 9 * math.cos(math.radians(a)) + x, 40 + 7 * math.sin(math.radians(a)) + y)
        shell(f, q[0], q[1], a, 17 - 3 * abs(k - 0.5), 11, 0, 2.1 + 0.9 * k, True, t)
    for n in range(7):
        k = n / 6.0
        q = (28.5 - 17 + 34 * k + x, 41 - 4 * math.sin(math.pi * k) + y)
        shell(f, q[0], q[1], 262 + 16 * k, 13, 8.6, 0, 2.6 + 0.7 * k, True, t)
    stroke(f, [(9 + x, 41 + y), (28 + x, 38.4 + y), (48 + x, 41 + y)], (1.2, 1.7, 1.2), STEEL, 2.6, 1.2, 0.3)
    # eyes on stalks
    for a, h in ((38, 13), (42, 12)):
        stroke(f, [(a + x, 37 + y), (a + 1.4 + x, 33 + y), (a + 1 + x, 37 - h + y)], (0.9, 0.8, 0.8), IRON, 2.9, 1.0, 0)
        f.paint({(round(a + 1 + x) + u, round(36 - h + y) + v): (MELT, 5 if (u, v) in ((0, 0), (1, 0)) else 4) for u in (0, 1) for v in (-1, 0, 1)})
    for n, (fx, ph) in enumerate(F):
        dx, lift = step(i, ph, stride=4, lift=4) if i is not None else (0, 0)
        leg(f, ((14, 21, 37, 44)[n] + x, 45 + y), (fx - (3 if n < 2 else -3) + dx, G - lift), 8, 2.2, 0, True, 0.62)
    # the great claw, as big as the rest of it
    e, w = (elbow[0] + x, elbow[1] + y), (hand[0] + x, hand[1] + y)
    stroke(f, [(45 + x, 42 + y), ((45 + elbow[0]) / 2 + x, elbow[1] + 2 + y), e], (3.4, 3.3, 3.0), IRON, 2.8, 1.3, 0)
    stroke(f, [e, w], (3.0, 3.2), IRON, 3.0, 1.3, 0)
    g = math.degrees(math.atan2(w[1] - e[1], w[0] - e[0]))
    shell(f, e[0] - 3 * math.cos(math.radians(g)), e[1] - 3 * math.sin(math.radians(g)), g, 15, 9, 0, 3.0, True, t)
    fist(f, w, deg, gape)
    return f


def crabs():
    A = {"idle": [crab(k / 4.0, None, (0, (0, 0, 1, 1)[k]), gape=0.18 + 0.05 * wave(k / 4.0)) for k in range(4)], "walk": [crab(k / 8.0, k, (0, (0, -1, -1, 0)[k % 4]), (63 + wave(k / 8.0), 29)) for k in range(8)],
         "wind": [crab(0.1, None, (-1, 0), (60, 22), -96, 0.35, (62, 42)), crab(0.2, None, (-2, 1), (55, 16), -122, 0.5, (62, 38))],
         "hit": [crab(0.4, None, (1, 0), (72, 26), -30, 0.3, (62, 38)), crab(0.6, None, (3, 1), (74, 46), 18, 0.05, (63, 44)), crab(0.8, None, (3, 2), (74, 48), 22, 0.0, (63, 46))],
         "rest": [crab(0.9, None, (2, 1), (72, 42), -8, 0.1, (62, 46)), crab(1.0, None, (0, 0), (67, 34), -46, 0.15, (61, 46))]}
    return A, (92, 52), {}


# --- the Crucible ----------------------------------------------------------------------------------------------------
def crucible(t=0.0, i=None, d=(0, 0), tip=0.0, gout=0.0):
    """A cauldron of molten iron as big as a house, carried on eight legs, slopping over. `tip`: how far it is tilted."""
    f = Fig()
    x, y = d
    G = 86
    c = (50 + x, 46 + y)
    th = math.radians(tip)
    R = lambda u, v: (c[0] + u * math.cos(th) - v * math.sin(th), c[1] + u * math.sin(th) + v * math.cos(th))
    # foot, phase, where it is fixed to the bowl, where its knee stands
    legs = ((2, 0.0, (-26, 0), (-42, -30)), (30, 0.5, (-13, 22), (-31, 12)), (70, 0.0, (13, 22), (31, 12)), (98, 0.5, (26, 0), (42, -30)))

    def big(n, side):
        fx, ph, hip, knee = legs[n]
        s = 1 if fx > 50 else -1
        dx, lift = step(i, ph + 0.5 * side, stride=5, lift=5) if i is not None else (0, 0)
        a = R(hip[0] * (0.85 if side else 1), hip[1])
        k = (c[0] + knee[0] * (0.78 if side else 1), c[1] + knee[1] + (7 if side else 0) - lift * 0.4)
        foot = (fx - s * (9 if side else 0) + dx, G - lift - (2 if side else 0))
        w, dk = (2.1, 1.0) if side else (2.6, 0.0)
        stroke(f, [a, ((a[0] + k[0]) / 2 + s * 3, (a[1] + k[1]) / 2 + 2), k], (w * 0.8, w, w), IRON, 2.6 - dk, 1.3, 0)
        m = (k[0] + (foot[0] - k[0]) * 0.55 + s * 4, k[1] + (foot[1] - k[1]) * 0.45)
        stroke(f, [k, m, foot], (w * 0.95, w * 0.8, 0.5), IRON, 2.9 - dk, 1.3, 0.2, tip=(0.84, STEEL))
        g = math.degrees(math.atan2(m[1] - k[1], m[0] - k[0]))
        L = 20 if abs(knee[1]) > 20 else 15
        plate(f, k[0] - 5 * math.cos(math.radians(g)), k[1] - 5 * math.sin(math.radians(g)), g, L, w * 3.3, RED, 0, 2.7 - dk)
        plate(f, k[0] - 3 * math.cos(math.radians(g)) - s * 1.5, k[1] - 3 * math.sin(math.radians(g)), g - s * 14, L * 0.6, w * 2.6, RED, 0, 3.2 - dk)
        f.dot(MELT, 5 if not side else 3, (round(k[0]), round(k[1])), (round(k[0]), round(k[1]) + 1))
    for n in range(4):
        big(n, 1)
    # the bowl, cracked, and the cracks are bright
    cells = {}
    for Y in range(int(c[1] - 34), int(c[1] + 36)):
        for X in range(int(c[0] - 38), int(c[0] + 39)):
            u, v = (X - c[0]) * math.cos(th) + (Y - c[1]) * math.sin(th), -(X - c[0]) * math.sin(th) + (Y - c[1]) * math.cos(th)
            if v < -10 or (u / 30.0) ** 2 + ((v + 10) / 34.0) ** 2 > 1:
                continue
            s = 2.6 + 0.9 * u / 30.0 - 0.7 * (v / 24.0)
            k = abs(((u * 0.7 + 5 * math.sin(v * 0.35 + 1.3)) % 13) - 6.5)
            j = abs(((v * 0.8 + 3 * math.sin(u * 0.3)) % 11) - 5.5)
            hot = min(k, j) < 0.55 and rnd(int(u) // 5 + 9, int(v) // 5 + 9, 3) < 0.62
            cells[X, Y] = (MELT, 5 if wave(t, u * 0.03 + v * 0.05) > 0.2 else 4) if hot else (IRON, max(1, min(4, round(s))))
    f.paint(cells)
    # two bands of orange plates round it, laid over one another
    for v, w, L, W, n_ in ((9, 19, 13, 10, 6), (-3, 26, 13, 10, 8)):
        for n in range(n_):
            u = -w + n * w * 2 / (n_ - 1.0)
            q = R(u, v - 0.010 * u * u)
            shell(f, q[0], q[1], 90 + tip - u * 1.1, L, W, 0, 2.3 + 0.9 * n / n_, True, t)
    # the rim, and what is in it
    top = {}
    for X in range(int(c[0] - 38), int(c[0] + 39)):
        for Y in range(int(c[1] - 36), int(c[1] + 22)):
            u, v = (X - c[0]) * math.cos(th) + (Y - c[1]) * math.sin(th), -(X - c[0]) * math.sin(th) + (Y - c[1]) * math.cos(th) + 12
            e = math.hypot(u / 33.0, v / 5.6)
            if e <= 1:
                if e > 0.86:
                    top[X, Y] = (STEEL, max(1, min(5, round(3 + 1.3 * u / 33 - 1.4 * v / 5.6))))
                else:
                    b = math.sin(u * 0.36 + t * TAU) + 0.8 * math.sin(v * 1.1 - t * TAU + u * 0.17)
                    top[X, Y] = (MELT, 5 if b > 1.1 else 4 if b > 0.2 else 3 if b > -0.9 else 2)
    f.paint(top)
    # slopping over: runs down its side
    for n, (u, L) in enumerate(((-21, 9), (-5, 15), (7, 7), (22, 12))):
        for j in range(int(L + 3 * wave(t, n * 0.27))):
            q = R(u + 0.6 * math.sin(j * 0.5), -7 + j)
            X, Y = round(q[0]), round(q[1])
            f.paint({(X, Y): (MELT, 5 if j < L - 3 else 4), (X + 1, Y): (MELT, 4), (X - 1, Y): (MELT, 3)}, j == 0)
    for n in range(3):  # bubbles and sparks
        k = (t + n / 3.0) % 1.0
        q = R(-14 + n * 13, -13 - 13 * k)
        f.ball(q[0], q[1], 2.2 * (1 - k) + 0.5, 2.2 * (1 - k) + 0.5, MELT, lo=3, hi=5, rim=False)
    if gout:
        a = R(34, -12)
        stroke(f, [a, (a[0] + 9 * gout, a[1] - 5), (a[0] + 20 * gout, a[1] + 1), (a[0] + 27 * gout, a[1] + 13)], (2.5, 4.4, 3.8, 1.0), MELT, 4.0, 1.2, 0.2)
        for n in range(6):
            f.dot(MELT, 5, (round(a[0] + 8 + rnd(n, 2) * 24 * gout), round(a[1] - 9 + rnd(n, 5) * 16)))
    for n in (0, 3, 1, 2):
        big(n, 0)
    return f


def crucibles():
    A = {"idle": [crucible(k / 6.0) for k in range(6)], "walk": [crucible(k / 8.0, k, (0, (0, -1, -1, 0)[k % 4]), 1.6 * wave(k / 8.0)) for k in range(8)]}
    tips = []
    for n, aim in enumerate(AIMS):
        tips.append((88, 40))
        A["hold@%d" % n] = [crucible(0.0, None, (0, 0), 6)]
        A["hit@%d" % n] = [crucible(0.2, None, (1, 0), 20, 0.6), crucible(0.4, None, (2, 0), 26, 1.0), crucible(0.7, None, (1, 0), 12, 0.0)]
    return A, tips[2], {"tips": tips}


OWN = {"tick": "tick", "borer": "borer"}  # those nobody else has go by their own names


def build():
    from machines import aimed
    for kind, n, cell, made, cx in (("tick", 18, 54, ticks(), 7.5), ("snapmine", 20, 52, antlions(), 10), ("buggy", 27, 85, aimed(pillbug, (14, 13), SNOUT, kick=1), 14), ("borer", 34, 126, borers(), 26),
                                    ("howitzer", 44, 140, aimed(scorpion, (22, 6), STING, kick=4, extra="siege"), 20), ("walker", 52, 146, mantises(), 24), ("bomber", 44, 132, fireflies(), 25), ("mammoth", 64, 216, crabs(), 29),
                                    ("war_engine", 88, 232, crucibles(), 50)):
        add(OWN.get(kind, "stoker_" + kind), n, cell, centred(made, n, cx))


KINDS = [OWN.get(k, "stoker_" + k) for k in ("tick", "snapmine", "buggy", "borer", "howitzer", "walker", "bomber", "mammoth", "war_engine")]
