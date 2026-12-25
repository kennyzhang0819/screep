"""What the Stoker, the Architect and the Gardener live in and shoot with: a base, a building that makes troops and one
that teaches them, and the guns of the two machine armies. In each army's own materials (army_stoker.py, army_architect.py,
army_gardener.py), and no more houses than their troops are tanks. See docs/missions/commanders.md."""
import math
import core
from core import Fig, Tool, INK, PACK, rnd
from kit import stroke, spline, plate
from forge import oval, run, shade
from rig import AIMS
import army_stoker as st
import army_architect as ar
import plants as pl
import plants_more
from army import borrowed
import army_gardener as ga

TAU = 2 * math.pi
wave = lambda t, ph=0.0: math.sin(TAU * (t + ph))
IRON, RED, MELT, STEEL = st.IRON, st.RED, st.MELT, st.STEEL
GOLD, NIGHT, GLASS, ROSE = ar.GOLD, ar.NIGHT, ar.GLASS, ar.ROSE
BARK, LEAF, PETAL, WINE, POLLEN = ga.BARK, ga.LEAF, ga.PETAL, "plant_wine", ga.POLLEN


# =================================================================================================
# THE STOKER: buildings that are still beetles
# =================================================================================================
def ember(f, foot, tip, w, t=0.0):
    """A splinter of the fire that never goes out, cut like a crystal."""
    ax, ay = tip[0] - foot[0], tip[1] - foot[1]
    L = math.hypot(ax, ay)
    ux, uy = ax / L, ay / L
    cells = {}
    for y in range(int(min(foot[1], tip[1])) - 2, int(max(foot[1], tip[1])) + 3):
        for x in range(int(min(foot[0], tip[0]) - w) - 1, int(max(foot[0], tip[0]) + w) + 2):
            u = ((x - foot[0]) * ux + (y - foot[1]) * uy) / L
            v = -(x - foot[0]) * uy + (y - foot[1]) * ux
            if not 0 <= u <= 1.02:
                continue
            wide = w / 2.0 * (0.75 + 0.4 * u if u < 0.6 else max(0.12, (1.02 - u) / 0.42))
            if abs(v) > wide:
                continue
            e = v / max(0.6, wide)
            s = 3.0 + (-1.0 if e < -0.3 else 1.3 if e < 0.4 else 0.2) + (0.9 if abs(u - (t % 1.0)) < 0.13 else 0) - (0.9 if u < 0.2 else 0)
            cells[x, y] = (MELT, max(1, min(5, round(s))))
    f.paint(cells)


def pool(f, x, y, rx, ry, t):
    """Molten metal seen from the side, in slow waves."""
    f.paint({q: (MELT, 5 if b > 1.0 else 4 if b > 0.1 else 3 if b > -0.9 else 2)
             for q in oval(x, y, rx, ry) for b in [math.sin((q[0] - x) * 0.55 + t * TAU) + 0.8 * math.sin((q[1] - y) * 1.3 - t * TAU + (q[0] - x) * 0.2)]})


def kiln(t):
    """The base: a beetle as big as a hill, asleep over its own furnace."""
    f = Fig()
    x = 24
    # its horns, that hold the fire up
    for s, dk in ((-1, 0.4), (1, 0.0)):
        stroke(f, [(x + s * 14, 21), (x + s * 21, 8), (x + s * 18, -7), (x + s * 9, -14)], (4.0, 4.2, 2.6, 0.6), RED, 2.7 - dk, 1.5, 0.6)
        for k in range(3):
            plate(f, x + s * (20 - k * 0.5), 12 - k * 7, -90 + s * (24 - k * 24), 8.5, 5.0, RED, 0, 3.1 - dk)
        for q in ((17.2, 2), (16.0, -4), (12.6, -10)):
            f.dot(STEEL, 5, (round(x + s * q[0]), q[1]), (round(x + s * q[0]), q[1] + 1))
    ember(f, (x - 5, 16), (x - 9, 0), 5, t + 0.3); ember(f, (x + 5, 16), (x + 9, -1), 5, t + 0.6)
    ember(f, (x, 18), (x, -14), 9, t)
    # its legs, drawn in to either side
    for s in (-1, 1):
        for n, (hx, fx, rise, dk) in enumerate(((13, 24, 13, 0.7), (15, 20, 9, 0.2), (13, 14, 6, 0.0))):
            st.leg(f, (x + s * hx, 33), (x + s * fx, 46 - (n == 0)), rise, 2.0, dk, True, 0.7)
    # the shell: five rows laid over one another
    f.paint({q: (IRON, 2) for q in oval(x, 32, 19, 16, lambda X, Y: Y < 45)})
    for row, (y, w, n, L, W) in enumerate(((13, 5, 3, 11, 9.5), (18, 10.5, 5, 11, 9.5), (24, 15, 7, 11, 9.5), (31, 18, 8, 11, 9.0))):
        for k in sorted(range(n), key=lambda k: -abs(k - (n - 1) / 2.0)):
            u = -w + k * 2.0 * w / (n - 1)
            st.shell(f, x + u, y + 0.014 * u * u, 90 - u * 1.9, L, W, 0, 2.2 + 0.25 * row + 0.5 * (k / (n - 1.0)), True, t)
    # the mouth, and what runs out of it
    f.paint({q: (STEEL, max(1, min(5, round(3.4 - 0.22 * (q[1] - 36) + 0.10 * (q[0] - x))))) for q in oval(x, 37, 9.6, 9.0, lambda X, Y: Y < 46)})
    f.paint({q: (IRON, 0) for q in oval(x, 37.5, 7.8, 7.4, lambda X, Y: Y < 46)}, False)
    f.paint({q: (MELT, max(1, min(5, round(5.6 - 0.62 * math.hypot(q[0] - x, (q[1] - 42) * 1.1) + 0.5 * wave(t, q[0] * 0.09))))) for q in oval(x, 38.5, 7.0, 6.6, lambda X, Y: Y < 46)}, False)
    for u, h in ((-6, 4), (-2, 5), (2, 5), (6, 4)):  # teeth
        f.g(x + u - 1, 29 + abs(u) // 3, ["454", "343", " 3 "][:h - 2], STEEL, rim=True)
    pool(f, x, 46, 12, 2.6, t)
    for n in range(3):
        k = (t + n / 3.0) % 1.0
        f.dot(MELT, 5 if k < 0.6 else 3, (round(x - 5 + n * 5 + wave(k)), round(33 - 9 * k)))
    return f


def cast_pit(t):
    """Where his machines are cast: a shell let down into the melt and lifted out of it, brighter at the foot."""
    f = Fig()
    x = 16
    dip = 2.6 * wave(t)
    for s, dk in ((-1, 0.7), (1, 0.3)):  # the far arms
        stroke(f, [(x + s * 11, 22), (x + s * 14, 6), (x + s * 5, -4), (x, -3)], (1.6, 1.8, 1.4, 0.9), IRON, 2.4 - dk, 1.2, 0.3)
        plate(f, x + s * 13.6, 11, -90 - s * 4, 13, 6.0, RED, s * -2, 2.9 - dk)
    # the nest of plates round the pit, those behind first
    for k in range(9):
        a = math.pi + math.pi * k / 8.0
        st.shell(f, x + 12.5 * math.cos(a), 23 + 3.4 * math.sin(a), -90 + (k - 4) * 17, 8.5, 6.4, 0, 2.3 + 0.1 * k, False)
    f.paint({q: (STEEL, max(1, min(5, round(3 + 0.10 * (q[0] - x) - 0.5 * (q[1] - 24))))) for q in oval(x, 24, 14.4, 5.4)})
    pool(f, x, 24, 12.6, 4.0, t)
    # the shell on its hook, hottest where it was last in the melt
    y = 11 + dip
    f.dot(IRON, 3, *[(x, j) for j in range(-3, round(y) - 6)]); f.dot(IRON, 1, *[(x + 1, j) for j in range(-3, round(y) - 6, 2)])
    cells = {}
    for q in oval(x, y, 7.6, 7.6):
        r, a = math.hypot(q[0] - x, q[1] - y), math.atan2(q[1] - y, q[0] - x)
        if r < 2.4:
            continue
        hot = (q[1] - y) / 7.6
        seam = abs(((a / TAU * 9 + r * 0.16) % 1.0) - 0.5) > 0.40
        cells[q] = (MELT, max(2, min(5, round(3.2 + 1.6 * hot + (0.6 if seam else 0))))) if hot > 0.12 + 0.10 * math.sin(q[0] * 1.4) else (MELT, 4) if seam and hot > -0.35 else (RED, max(1, min(5, round(3.2 - 1.4 * hot + 0.10 * (q[0] - x) - (1.4 if seam else 0)))))
    f.paint(cells)
    f.dot(STEEL, 5, (x, round(y) - 8)); f.dot(STEEL, 3, (x - 1, round(y) - 7), (x + 1, round(y) - 7))
    # drops, and the near plates of the nest
    k = (t * 2) % 1.0
    f.dot(MELT, 5, (x - 2, round(y + 8 + 5 * k))); f.dot(MELT, 4, (x + 3, round(y + 8 + 5 * ((k + 0.5) % 1.0))))
    for k in sorted(range(7), key=lambda k: -abs(k - 3)):
        u = (k - 3) / 3.0
        st.shell(f, x + 13.5 * u, 26 - 1.5 * u * u, 90 - u * 62, 8.0, 7.0, 0, 2.6 + 0.12 * k, True, t)
    for s in (-1, 1):
        st.leg(f, (x + s * 10, 26), (x + s * 15, 31), 5, 1.4, 0.2, True)
    return f


def bellows(t):
    """A lung on legs. It breathes in, breathes out, and the coals in the dish light up."""
    f = Fig()
    out = 0.5 - 0.5 * math.cos(TAU * t)  # 0 full, 1 squeezed
    blow = max(0.0, wave(t))
    # the dish and its fire, behind the snout
    fx, fy = 26.5, 21
    for s in (-1, 1):
        st.leg(f, (fx + s * 2, 23), (fx + s * 4.5, 31), 2, 1.1, 0.4, False)
    for i, (u, h, w, base) in enumerate(((-2.6, 7, 2.0, 2.6), (2.6, 8, 2.0, 2.4), (0, 12, 2.6, 3.4), (0, 7, 1.4, 5.0))):
        h *= 0.8 + 0.75 * blow
        stroke(f, [(fx + u, fy), (fx + u * 0.9 + 1.2 * wave(t, i * 0.3), fy - h * 0.55), (fx + u * 0.4 + 2.0 * wave(t, 0.2 + i * 0.3), fy - h)], (w, w * 0.8, 0.3), MELT, base, 0.4, -0.8, rim=i < 3)
    f.paint({q: (STEEL, max(1, min(5, round(3.6 - 0.8 * (q[1] - 22) + 0.16 * (q[0] - fx))))) for q in oval(fx, 21, 5.6, 4.0, lambda X, Y: Y >= 21)})
    f.dot(MELT, 5, *[(round(fx) + i, 21) for i in (-3, -1, 0, 2)]); f.dot(MELT, 3, *[(round(fx) + i, 21) for i in (-4, -2, 1, 3, 4)])
    for s in (-1, 0):
        st.leg(f, (9 + s * 4, 25), (6 + s * 5, 31), 4, 1.5, 0.6, True)
    st.leg(f, (15, 25), (18, 31), 4, 1.5, 0.3, True)
    # the lung, ring by ring from the tail
    n = 6
    span = 17.5 - 5.5 * out
    for k in range(n):
        u = k / (n - 1.0)
        cx = 3.5 + (17.5 - span) * 0.45 + span * u
        r = (6.0 + 5.4 * math.sin(math.pi * (0.16 + 0.74 * u))) * (1.0 + 0.10 * out)
        cy = 17.5 - 1.5 * math.sin(math.pi * u)
        f.paint({q: (IRON, max(1, min(4, round(2.6 - 0.16 * (q[1] - cy))))) for q in oval(cx + 1.6, cy, 2.4, r * 0.86)})
        f.paint({q: (RED, max(1, min(5, round(3.0 - 2.0 * (q[1] - cy) / r + 0.35 * (q[0] - cx))))) for q in oval(cx, cy, 2.3, r)})
        if out < 0.75:
            f.dot(MELT, 4 if k % 2 else 5, *[(round(cx + 2.2), round(cy + j)) for j in (-3, 0, 3)])
    # the snout
    a = 3.5 + (17.5 - span) * 0.45 + span
    f.g(round(a) + 1, 14, ["455", "3445", "23344", "12233", " 122"], STEEL, rim=True)
    if blow > 0.25:
        for i in range(3):
            f.dot(MELT, 5 - i % 2, (round(a + 7 + i * 1.6), 16 + (i % 2)))
    return f


SNOUT = Tool([
    "..ghiij.....",
    ".ghiiij4445.",
    "ghhiij33adee",
    "gghiih22adde",
    ".gghhh11222.",
    "..ggh......."], [IRON, MELT, RED], (3, 2.5), tip=(12, 2.5))


def vent(f, layer, t, hot):
    """A barnacle that spits fire: plates standing round a snout."""
    if layer == 0:
        for k in (-1, 1):
            st.leg(f, (9 + k * 4, 14), (9 + k * 9, 18), 3, 1.2, 0.5, False)
        for k in (-1, 1):
            st.shell(f, 9.5 + k * 3.5, 13, -90 + k * 26, 10.5, 7.0, k * -2, 2.4 + 0.2 * k, False)
        st.melt(f, 9.0, 10.0, 4.6, 3.6, t + 0.1 * hot)
        return
    for k in (-1, 1, 0):
        st.shell(f, 9.5 + k * 4.4, 12.4 + 0.6 * abs(k), 90 - k * 42, 7.4, 7.6, 0, 2.7 + 0.2 * k, True, t)


def slag_pot(open_, back=0.0, gout=0):
    """A clam that coughs up slag."""
    f = Fig()
    for k in (-1, 1):
        st.leg(f, (9.5 + k * 5, 14), (9.5 + k * 9.5, 18), 4, 1.3, 0.3, True)
    # the lid, thrown back
    for k in range(3):
        st.shell(f, 7.0 + k * 1.2 - back, 10, -148 + 52 * (1 - open_) + (k - 1) * 24 + 26, 11.0, 7.4, 1.5, 2.4 + 0.3 * k, False)
    st.melt(f, 10, 10.6, 5.6, 2.8)
    if gout:
        for u, h, w in ((11.5, 8, 2.6), (13.0 + gout, 4.5 - gout, 2.2), (15.0 + 2 * gout, 1 - 2 * gout, 1.5)):
            st.melt(f, u, h, w, w)
    for k in (-2, 2, -1, 1, 0):
        st.shell(f, 10 + k * 3.2, 11.0 + 0.5 * abs(k), 90 - k * 27, 8.4, 7.4, 0, 2.6 + 0.14 * k, True)
    return f


# =================================================================================================
# THE ARCHITECT: flowers of gold leaf, each opened round its light
# =================================================================================================
def lotus(f, x, y, rows, t=0.0):
    """Petals laid round a foot, the far ones first: rows of (count, spread, length, width, base shade, ramp, from the middle)."""
    for n, spread, L, W, base, ramp, off in rows:
        for k in sorted(range(n), key=lambda k: -abs(k - (n - 1) / 2.0)):
            u = (k - (n - 1) / 2.0) / max(1.0, (n - 1) / 2.0)
            ar.leaf(f, x + off * u, y + 1.6 * abs(u), -90 + spread * u, L * (1.0 - 0.12 * abs(u)), W, 3.4 * u, base + 0.35 * u, ramp)


def rung(f, x, y, r, squash, deg, half, t=0.0, ramp=NIGHT, w=3, base=3.0):
    """Half of a tilted ring with lights set in it."""
    a0 = math.radians(deg)
    cells = {}
    n = int(10 * r)
    for k in range(n):
        u = TAU * k / n
        if (half == "back") == (math.sin(u) > 0):
            continue
        for j in range(w):
            rr = r - j * 0.85
            p, q = rr * math.cos(u), rr * squash * math.sin(u)
            X, Y = x + p * math.cos(a0) - q * math.sin(a0), y + p * math.sin(a0) + q * math.cos(a0)
            s = base - 0.8 * (Y - y) / r + 0.5 * (X - x) / r + (0.7 if j == 0 else -0.6 if j == w - 1 else 0) - (0.9 if half == "back" else 0)
            eye = half == "front" and j == w // 2 and (k + int(t * n / 6.0)) % (n // 6) < 3
            cells[round(X), round(Y)] = (GLASS, 5) if eye else (ramp, max(1, min(5, round(s))))
    f.paint(cells)


def first_light(t):
    """The base: the first prism he ever hung, in the flower it stands in."""
    f = Fig()
    x = 24
    y = 14 + round(1.2 * wave(t))
    # tall petals behind, that shelter it
    for s, dk in ((-1, 0.5), (1, 0.0)):
        ar.leaf(f, x + s * 8, 38, -90 + s * 21, 45, 10.0, s * -14, 2.5 - dk, GOLD, 0.45)
        ar.leaf(f, x + s * 9, 40, -90 + s * 35, 33, 8.2, s * -11, 2.6 - dk, NIGHT, 0.45)
        ar.leaf(f, x + s * 10, 42, -90 + s * 50, 24, 7.6, s * -8, 3.0 - dk, GOLD, 0.45)
    rung(f, x, y + 4, 17, 0.30, -14 + 5 * wave(t), "back", t)
    ar.gem(f, x, y, 48, 14.5, -90, t)
    for s, dy in ((-1, 0.0), (1, 0.4)):
        ar.gem(f, x + s * 13, y + 12 + round(1.5 * wave(t, dy)), 11, 4.6, -90, t + dy)
    rung(f, x, y + 4, 17, 0.30, -14 + 5 * wave(t), "front", t)
    lotus(f, x, 44, ((7, 80, 16, 8.4, 2.3, NIGHT, 13), (7, 70, 15, 8.4, 2.7, GOLD, 11), (5, 58, 11.5, 8.0, 3.1, GOLD, 8.5)), t)
    f.dot(GLASS, 5, (x, 44), (x - 1, 45), (x + 1, 45)); f.dot(ROSE, 4, (x - 1, 44), (x, 45))
    return f


def loom(t):
    """Two bows strung with light. What hangs between them is being thought up as you look."""
    f = Fig()
    x = 16
    bow = lambda v: 13.4 * math.sqrt(max(0.0, 1.0 - ((v - 9.0) / 17.5) ** 2))  # how far out a bow stands at row v
    for s, dk in ((-1, 0.5), (1, 0.1)):  # the far bows
        stroke(f, [(x + s * bow(v) * 0.86, v - 3) for v in (24, 16, 8, 0, -5)], (1.2, 2.0, 2.2, 1.5, 0.4), NIGHT, 2.6 - dk, 1.4, 0.4)
    # strings, a bright spot running along each
    for k in range(7):
        y = -3 + k * 3.6
        w = bow(y) - 1.0
        for X in range(round(x - w), round(x + w) + 1):
            u = (X - (x - w)) / (2 * w)
            near = abs(((u - t * (1 if k % 2 else -1)) % 1.0) - 0.5)
            f.put(X, round(y), (ROSE, GLASS, GLASS)[k % 3], 5 if near < 0.10 else 4 if near < 0.22 else 3)
    k = t % 1.0
    L = 6 + 11 * min(1.0, k * 1.3)
    for s in (-1, 1):  # what will be its wings
        ar.leaf(f, x + s * 1.5, 11, -90 + s * (78 + 12 * wave(t)), 3 + 7 * min(1.0, k * 1.2), 4.6, s * 2, 3.0)
    ar.gem(f, x, 8, L, L * 0.42, -90, t * 2)
    for s, dk in ((-1, 0.3), (1, 0.0)):
        stroke(f, [(x + s * (bow(v) + 0.6), v) for v in (26, 18, 9, 0, -7)], (1.6, 2.6, 3.0, 2.0, 0.4), GOLD, 2.8 - dk, 1.5, 0.5)
        for v in (18, 9, 1):
            ar.leaf(f, x + s * (bow(v) + 0.4), v + 2, -90 + s * (36 - (18 - v) * 1.4), 8, 4.2, s * -1.5, 3.2 - dk)
    lotus(f, x, 30, ((5, 76, 11, 6.4, 2.3, NIGHT, 9), (5, 64, 9.5, 6.4, 2.9, GOLD, 7.5)), t)
    f.dot(GLASS, 5, (x, 29), (x, 30))
    return f


def orrery(t):
    """The whole plan, turning, small enough to correct."""
    f = Fig()
    x, y = 16, 6
    ar.ribbon(f, [(x, 29), (x - 1, 22), (x, 14)], (2.0, 1.3, 1.6), GOLD, 2.8)
    rings = ((16.0, 0.36, 16, GOLD, 4), (12.0, 0.46, -38, NIGHT, 3))
    for r, q, d, ramp, w in rings:
        rung(f, x, y, r, q, d, "back", t, ramp, w)
    ends = []
    for r, q, d, ph in ((16.0, 0.36, 16, 0.0), (12.0, 0.46, -38, 0.45), (16.0, 0.36, 16, 0.55)):
        a, b = TAU * (t + ph), math.radians(d)
        p, s = (r - 1) * math.cos(a), (r - 1) * q * math.sin(a)
        ends.append((x + p * math.cos(b) - s * math.sin(b), y + p * math.sin(b) + s * math.cos(b), math.sin(a) > 0, ph))
    for X, Y, near, ph in ends:
        if not near:
            ar.gem(f, X, Y, 6, 3.6, -90, t + ph, 1)
    lens = {}
    for q in oval(x, y, 6.6, 6.6):
        e = math.hypot((q[0] - x) / 6.6, (q[1] - y) / 6.6)
        w = (q[0] - x) / 6.6 * 0.8 + (q[1] - y) / 6.6 * 0.6 + 0.2 * wave(t)
        lens[q] = (GOLD, 4 if q[1] < y else 2) if e > 0.86 else (ROSE, 3) if w < -0.4 else (GLASS, 3) if w < 0.1 else (GLASS, 4) if w < 0.5 else (GLASS, 5)
    f.paint(lens)
    f.dot(GLASS, 5, (x - 2, y - 2), (x - 1, y - 3))
    for r, q, d, ramp, w in rings:
        rung(f, x, y, r, q, d, "front", t, ramp, w)
    for X, Y, near, ph in ends:
        if near:
            ar.gem(f, X, Y, 7, 4.2, -90, t + ph)
    lotus(f, x, 29, ((5, 76, 10.5, 6.2, 2.3, NIGHT, 8), (5, 66, 9.5, 6.4, 2.8, GOLD, 7), (3, 36, 7, 5.4, 3.2, GOLD, 3.5)), t)
    return f


BARREL = Tool([
    "....344445..",
    "..344444444.",
    ".22aabcde455",
    "122bacdeee55",
    ".22aabcdd4..",
    "..122333222.",
    "....11222..."], [GOLD, GLASS, ROSE], (4, 3), tip=(12, 3))


def stalk(f, layer, t, hot):
    if layer == 0:
        lotus(f, 9.5, 17, ((5, 74, 7.5, 4.4, 2.3, NIGHT, 5),), t)
        ar.ribbon(f, [(9.5, 17), (9.5, 9)], (1.4, 1.2), NIGHT, 2.8)
        for s in (-1, 1):
            ar.leaf(f, 9.5 + s, 14, -90 + s * 48, 9.5, 4.6, s * -3, 2.7)
        return
    lotus(f, 9.5, 18, ((3, 56, 6.4, 5.4, 2.9, GOLD, 4.5),), t)
    f.dot(GLASS, 5, (9, 17), (10, 17))


def spire(t, hot=0):
    """A bud with lightning in it."""
    f = Fig()
    o = 0.25 + 0.3 * hot
    lotus(f, 9.5, 17, ((5, 74, 7.5, 4.4, 2.3, NIGHT, 5),), t)
    for s in (-1, 1):
        ar.leaf(f, 9.5 + s * 1.5, 15, -90 + s * (22 + 26 * o), 15, 5.6, s * -4.5, 2.5 + 0.2 * s)
    ar.gem(f, 9.5, 4 + round(0.8 * wave(t)), 14, 5.4, -90, t)
    lotus(f, 9.5, 18, ((3, 56, 6.4, 5.4, 2.9, GOLD, 4.5),), t)
    for i in range(3 + hot * 2):
        a = TAU * t + i * 2.4
        q = (9.5 + (6.0 + hot) * math.cos(a), 3 + (4.6 + hot) * math.sin(a))
        f.dot((GLASS, ROSE)[i % 2], 5, (round(q[0]), round(q[1])))
    return f


# =================================================================================================
# THE GARDENER: grown, not built
# =================================================================================================
def grain(x, y, u, v):
    """Long cracks in bark."""
    r = rnd(round(v * 3.2) + 7, int(y) // 5 + round(v * 2), 3)
    return -0.9 if r < 0.28 else 0.7 if r > 0.8 else 0.0


def limb(f, pts, w, base=2.6, tip=None):
    stroke(f, pts, w, BARK, base, 1.4, 0.1, tex=grain, tip=tip)


def leaves(f, x, y, rx, ry, n, t=0.0, seed=0, L=9, dark=0.0):
    """A cloud of leaves laid like tiles, the lower and farther ones first."""
    spots = []
    for k in range(n):
        a, r = k * 2.4 + seed, math.sqrt((k + 0.5) / n)
        spots.append((x + rx * r * math.cos(a), y + ry * r * math.sin(a), a, r))
    for X, Y, a, r in sorted(spots, key=lambda s: -s[1]):
        u, v = (X - x) / rx, (Y - y) / ry
        deg = math.degrees(math.atan2(v + 0.55, u * 1.2)) + 5 * wave(t, X * 0.05 + seed * 0.1)
        plate(f, X, Y - 2, deg, L * (0.85 + 0.3 * rnd(round(a * 9), seed)), L * 0.62, LEAF, 0, 2.7 - 1.1 * v + 0.45 * u - dark, True, 0.0, 0.42)


def bloom(f, x, y, r, t=0.0, n=6, ramp=PETAL, turn=0.0):
    """The Gardener's badge: a rose-red flower with a golden heart."""
    if r < 3.8:
        f.g(round(x) - 2, round(y) - 2, ["44 45", "34545", " 3dc4", "23d34", "32 33"] if r < 3.1 else [" 45 5 ", "344454", " 3de45", "23dd3 ", "33 233", " 2  2 "], ramp, POLLEN, rim=True)
        return
    for k in range(n):
        a = 360.0 * k / n + turn + 4 * wave(t, k * 0.2)
        ra = math.radians(a)
        plate(f, x + 0.4 * math.cos(ra), y + 0.4 * math.sin(ra), a, r, r * 0.86, ramp, 0, 3.1 - 0.8 * math.sin(ra), True, 0.0, 0.6)
    f.paint({q: (POLLEN, 5 if q[1] < y else 3) for q in oval(x, y, r * 0.3, r * 0.3)}, True)


def mother_tree(t):
    """The base: the oldest tree there is, hollow, with the summer kept inside."""
    f = Fig()
    x = 24
    # boughs behind
    for s in (-1, 1):
        limb(f, [(x + s * 4, 20), (x + s * 12, 10), (x + s * 19, 7)], (3.4, 2.4, 1.0), 2.0)
    leaves(f, x, 1, 23, 13, 34, t, 1, 10, 0.9)
    limb(f, [(x - 2, 26), (x - 5, 12), (x - 1, 0)], (6.0, 4.0, 1.2), 2.3)
    limb(f, [(x + 3, 26), (x + 8, 12), (x + 7, 2)], (5.0, 3.4, 1.0), 2.5)
    # roots, the far ones first
    for a, b, h, dk in ((-1, 21, 41, 0.7), (1, 22, 41, 0.5), (-1, 24, 46, 0.2), (1, 24, 46, 0.0), (-1, 12, 47, 0.1), (1, 13, 47, -0.1)):
        limb(f, [(x + a * 5, 30), (x + a * (b * 0.55), h - 6), (x + a * b, h)], (5.0, 3.4, 0.9), 2.6 - dk, (0.88, LEAF))
    f.paint({q: (BARK, max(1, min(4, round(2.7 + 0.09 * (q[0] - x) + grain(q[0], q[1], 0, (q[0] - x) / 11.0) - 0.02 * (q[1] - 30))))) for q in oval(x, 32, 11.5, 14, lambda X, Y: Y < 46)})
    # the hollow
    hole = oval(x, 33, 6.2, 9.4)
    f.paint({q: (BARK, 5 if q[1] < 30 else 4) for q in oval(x, 33, 7.6, 10.8) - hole})
    f.paint({q: (POLLEN, max(1, min(5, round(5.7 - 0.5 * math.hypot((q[0] - x) * 1.2, (q[1] - 35) * 0.8) + 0.4 * wave(t))))) for q in hole}, True)
    for k in range(4):
        q = (t + k * 0.25) % 1.0
        f.dot(POLLEN, 5 if q < 0.7 else 3, (round(x - 5 + k * 3.4 + 1.5 * wave(q)), round(38 - 22 * q)))
    # the crown before it, and its flowers
    leaves(f, x - 12, 3, 12, 8.5, 20, t, 2, 9, 0.0)
    leaves(f, x + 13, 1, 11.5, 8.5, 20, t, 3, 9, -0.1)
    leaves(f, x, -6, 14, 7.5, 24, t, 4, 9, -0.35)
    for bx, by, r, ph in ((x - 15, 2, 6.4, 0.0), (x + 16, -3, 6.0, 0.3), (x - 3, -10, 6.8, 0.6), (x + 6, 6, 5.4, 0.8), (x - 21, 9, 4.0, 0.5), (x + 21, 9, 4.2, 0.2)):
        bloom(f, bx, by, r, t + ph, 7, PETAL, 30 * ph * 6)
    for bx in (x - 10, x + 9):  # moss and small flowers at the foot
        for k in range(3):
            plate(f, bx + k * 2 - 2, 47, -90 + (k - 1) * 34, 6, 3.6, LEAF, 0, 3.0)
    bloom(f, x - 14, 43, 3.2, t, 5); bloom(f, x + 15, 42, 3.4, t + 0.4, 5)
    return f


def pod_bud(f, x, y, h, open_, t):
    """A bud as tall as a man; when it opens there is somebody in it."""
    stroke(f, [(x, y), (x, y - 3)], (1.6, 1.4), LEAF, 2.4, 1.0, 0)
    if open_ > 0.15:
        f.paint({q: (POLLEN, max(2, min(5, round(5.4 - 0.55 * math.hypot(q[0] - x, (q[1] - y + h * 0.55) * 0.8))))) for q in oval(x, y - h * 0.55, h * 0.26, h * 0.40)})
    for s in (-1, 1):
        plate(f, x + s * 0.8, y - 1.5, -90 + s * (10 + 40 * open_), h, h * 0.52, PETAL, s * -h * 0.10 * (1 - open_), 2.6 + 0.35 * s, True, 0.0, 0.42)
    if open_ < 0.5:
        plate(f, x, y - 1.5, -90, h * 0.96, h * 0.50, PETAL, 0, 3.1, True, 0.0, 0.42)
    for s in (-1, 1):
        plate(f, x + s * 0.5, y, -90 + s * 48, h * 0.46, h * 0.30, LEAF, s * 1.5, 2.9 + 0.3 * s)


def seedbed(t):
    """Where his troops come up: a ring of roots round good ground, three buds in it and one of them open."""
    f = Fig()
    x = 16
    f.paint({q: ("soil", max(1, min(3, round(2.4 - 0.35 * (q[1] - 24) + (0.8 if rnd(q[0], q[1], 5) > 0.8 else 0))))) for q in oval(x, 25, 14, 5.0)})
    for k in range(7):  # the far roots
        a = math.pi + math.pi * k / 6.0
        X, Y = x + 14 * math.cos(a), 24 + 4.0 * math.sin(a)
        limb(f, [(X, Y + 1), (X + 0.6 * math.cos(a), Y - 3.5), (X - 1.8 * math.cos(a), Y - 7)], (1.7, 1.3, 0.5), 2.2, (0.8, LEAF))
    o = 0.5 - 0.5 * math.cos(TAU * t)
    pod_bud(f, 5.0, 24, 11, 0.0, t)
    pod_bud(f, 27.5, 24, 13, 0.0, t)
    pod_bud(f, 16, 27, 21, 0.22 + 0.62 * o, t)
    for k in range(3):
        q = (t + k / 3.0) % 1.0
        f.dot(POLLEN, 5 if q < 0.6 else 3, (round(16 - 4 + 4 * k + wave(q)), round(12 - 13 * q)))
    for a, b in ((-15, -8), (-9, -1), (0, 8), (7, 15)):  # the near roots, woven
        m = (a + b) / 2.0
        limb(f, [(x + a, 27.5 - abs(a) * 0.12), (x + m, 31 - abs(m) * 0.12), (x + b, 28.5 - abs(b) * 0.12)], (1.2, 2.2, 1.0), 2.8 + m * 0.02)
    bloom(f, 4, 28, 3.2, t, 5); bloom(f, 28, 27.5, 3.2, t + 0.5, 5)
    return f


def bower(t):
    """Two old trees grown into an arch, and what they know dripping into a pool."""
    f = Fig()
    x = 16
    leaves(f, x, -1, 15, 7.0, 22, t, 8, 8, 0.9)
    f.paint({q: (POLLEN, 5 if b > 0.9 else 4 if b > 0.0 else 3 if b > -0.9 else 2) for q in oval(x, 28.5, 8.6, 2.7) for b in [math.sin((q[0] - x) * 0.7 + t * TAU) + 0.7 * math.sin(q[1] * 1.6 - t * TAU)]})
    for s, dk in ((-1, 0.4), (1, 0.0)):
        for b, h in ((17.0, 29), (7.5, 30), (13.0, 31)):  # roots
            limb(f, [(x + s * 12.0, 20), (x + s * (b * 0.5 + 6.4), 26), (x + s * b, h)], (2.6, 1.9, 0.6), 2.6 - dk, (0.86, LEAF))
        # two stems wound round each other, leaning in
        limb(f, [(x + s * 13.0, 25), (x + s * 14.6, 14), (x + s * 10.0, 5), (x + s * 2.0, 0)], (2.4, 2.0, 1.8, 0.8), 2.2 - dk)
        limb(f, [(x + s * 11.0, 26), (x + s * 10.2, 17), (x + s * 13.6, 9), (x + s * 7.0, 1), (x - s * 1.0, -2)], (2.6, 2.2, 2.0, 1.6, 0.7), 2.9 - dk)
        for v, d in ((20, 30), (12, -10)):
            plate(f, x + s * 14.0, v, -90 + s * (60 + d * 0.5), 6.5, 4.0, LEAF, s * 1.5, 3.0 - dk)
    leaves(f, x - 9, 0, 8.0, 4.6, 11, t, 5, 7.5, 0.2)
    leaves(f, x + 10, -1, 7.5, 4.6, 11, t, 6, 7.5, 0.0)
    leaves(f, x, -5, 9, 4.4, 12, t, 7, 7.5, -0.3)
    for k, (dx, L) in enumerate(((-6, 9), (-2, 5), (3, 6), (7, 10))):  # hanging blossom
        q = [(x + dx, 2), (x + dx + 0.6 * wave(t, k * 0.2), 2 + L * 0.6), (x + dx + 1.2 * wave(t, k * 0.2), 2 + L)]
        stroke(f, q, (0.7, 0.6, 0.5), LEAF, 2.6, 0.5, 0)
        bloom(f, q[-1][0], q[-1][1], 3.0, t + k * 0.2, 5)
    bloom(f, x, -2, 6.6, t, 7)
    k = (t * 2) % 1.0
    f.dot(POLLEN, 5, (x, round(8 + 18 * k)), (x, round(7 + 18 * k)))
    return f


# --- his worker: a bulb on two roots, with leaves for hands -----------------------------------------------------
def sprig(i=None, t=0.0, d=(0, 0), dig=0.0):
    f = Fig()
    x, y = 8.5 + d[0], 17 + d[1]
    bob = 0 if i is None else (0, -1, -1, 0)[i % 4]

    def foot(s, dk):
        q = (0.0, 0.0)
        if i is not None:
            q = st.step(i, 0.0 if s > 0 else 0.5, 8, 2.2, 2.0)
        limb(f, [(x + s * 1.8, y - 5 + bob), (x + s * 2.8 + q[0] * 0.5, y - 3 - q[1] * 0.6), (x + s * 2.2 + q[0], y - q[1])], (1.1, 0.9, 0.6), 2.4 - dk)
        f.dot(BARK, 4 - int(dk), (round(x + s * 2.2 + q[0]) + 1, round(y - q[1])))
    foot(-1, 0.8)
    # the far arm
    limb(f, [(x - 2.5, y - 8 + bob), (x - 4.5, y - 6 + bob), (x - 4.0, y - 4 + bob)], (0.9, 0.7, 0.5), 1.8)
    foot(1, 0.0)
    # the nut, its glow showing through one seam
    f.g(round(x) - 4, round(y) - 10 + bob, [
        "233344544",
        "223344554",
        "122334454",
        "122334444",
        " 1223344 ",
        "  12334  ",
        "    3    "], "hazel", rim=True)
    f.dot(POLLEN, 5, (round(x) + 1, round(y) - 9 + bob), (round(x) + 1, round(y) - 7 + bob)); f.dot(POLLEN, 4, (round(x) + 1, round(y) - 8 + bob), (round(x) + 1, round(y) - 6 + bob))
    # its cap, a leaf and the flower everybody wears
    f.g(round(x) - 5, round(y) - 13 + bob, [
        "   34544   ",
        "  2434354  ",
        " 124243453 ",
        " 13243435  "], BARK, rim=True)
    plate(f, x - 2, y - 12.6 + bob, -158 + 6 * wave(t), 6.0, 3.8, LEAF, 1.0, 3.0)
    bloom(f, x + 1.4, y - 15.2 + bob, 3.0, t, 5)
    # the near arm: a root with a spade of a leaf
    h = (x + 5.0 + 1.5 * dig, y - 6.5 + 3.5 * dig + bob)
    limb(f, [(x + 2.8, y - 8 + bob), (x + 4.6, y - 7.6 + bob), h], (1.0, 0.8, 0.6), 2.9)
    plate(f, h[0], h[1], 20 + 62 * dig, 6.0, 3.8, LEAF, 0, 3.4)
    return f


def sprigs():
    return {"idle": [sprig(t=k / 4.0, d=(0, (0, 0, 1, 1)[k])) for k in range(4)], "walk": [sprig(k, k / 8.0) for k in range(8)],
            "loop": [sprig(t=k / 6.0, d=(round(q * 0.8), round(q * 0.7)), dig=q) for k, q in enumerate((-0.6, -0.9, 0.5, 1.0, 0.8, 0.0))]}


# --- walls that go up and go again: pieces of them, four to choose from ------------------------------------------
def hedge(k):
    """Leaves and thorns as high as a man, and a rose here and there."""
    f = Fig()
    for i in range(3):
        a = -90 + (i - 1) * 26 + (k % 2) * 8
        r = math.radians(a)
        limb(f, [(8 + i * 0.6, 16), (8 + 5 * math.cos(r), 16 + 6 * math.sin(r)), (8 + 9 * math.cos(r + 0.2), 16 + 13 * math.sin(r + 0.2))], (1.4, 1.0, 0.4), 2.3)
    leaves(f, 8, 9, 7.0, 7.5, 13, k / 4.0, 10 + k, 7.5, 0.3)
    leaves(f, 8, 5, 5.5, 4.5, 7, k / 4.0, 20 + k, 7.0, -0.2)
    for x, y, d in ((1.5, 6, 200), (14.5, 8, -20), (6, -1, -110)):
        pl.thorn(f, x, y, d + k * 6, 4.6, 2.0, "bone")
    if k % 2 == 0:
        bloom(f, 6 + k * 2, 6, 3.4, k / 4.0, 5)
    return f


def rampart(k):
    """A leaf of gold stood on its end, light in the gap beside it."""
    f = Fig()
    y = -3 - (k % 2) * 2
    f.paint({(x, j): (GLASS if (x + j // 5) % 5 else ROSE, 5 if (j + k * 3) % 9 < 2 else 4 if x in (7, 8) else 3) for x in range(4, 13) for j in range(y + 5, 15)}, True)
    for s, dk in ((-1, 0.4), (1, 0.0)):
        ar.leaf(f, 8 + s * 4.5, 16, -90 - s * 2, 18 - y * 0.6, 6.2, s * -2.0, 2.8 - dk, GOLD if (k + s) % 3 else NIGHT, 0.4)
    lotus(f, 8, 16, ((3, 50, 7, 5.4, 3.0, GOLD, 4),), 0)
    return f


def aimed_gun(kind, gun, pivot, body, kick=1):
    """A gun that turns, in the clips every turret has."""
    A, tips = {}, []

    def frame(aim, back=0.0, t=0.0, hot=0):
        f = Fig()
        a = math.radians(aim)
        body(f, 0, t, hot)
        hand = (pivot[0] - back * math.cos(a), pivot[1] - back * math.sin(a))
        f.paint(gun.at(hand, aim))
        body(f, 1, t, hot)
        return f, gun.turn(gun.tip, hand, aim)
    for i, aim in enumerate(AIMS):
        tips.append(frame(aim)[1])
        A["hold@%d" % i] = [frame(aim, t=k / 4.0)[0] for k in range(4)]
        A["hit@%d" % i] = [frame(aim, kick, hot=2)[0], frame(aim, kick * 0.5, hot=1)[0], frame(aim, 0.3)[0]]
    A["idle"] = A["hold@2"]
    PACK.add(kind, 20, 48, A, tips[2], aims=[[round(x + 0.5 - 10, 1), round(y + 0.5 - 10, 1)] for x, y in tips])


def build():
    core.RAMPS["hazel"] = ["#2c140f", "#5f3018", "#93531f", "#c98330", "#eeb65a", "#ffe39c"]
    core.RAMPS.setdefault("soil", ["#17120f", "#2c221c", "#443529", "#5f4b39", "#80684f", "#a88f70"])
    loop = lambda draw, n=8: {"idle": [draw(k / n) for k in range(n)]}
    PACK.add("kiln", 48, 92, loop(kiln), (24, -12))
    PACK.add("cast_pit", 32, 72, loop(cast_pit), (16, 8))
    PACK.add("bellows", 32, 68, loop(bellows), (27, 8))
    aimed_gun("stoker_flame", SNOUT, (8.5, 6.5), vent)
    PACK.add("stoker_mortar", 20, 48, {"idle": [slag_pot(0.45)], "hit": [slag_pot(1.0, 1.0, 1), slag_pot(0.9, 0.6, 2), slag_pot(0.6)]}, (13, 3))
    PACK.add("first_light", 48, 92, loop(first_light), (24, -10))
    PACK.add("loom", 32, 72, loop(loom), (16, 8))
    PACK.add("orrery", 32, 72, loop(orrery), (16, 6))
    aimed_gun("architect_laser", BARREL, (9.5, 7), stalk)
    PACK.add("architect_lightning", 20, 48, {"idle": [spire(k / 6.0) for k in range(6)], "hit": [spire(0.1, 2), spire(0.4, 1), spire(0.7)]}, (9.5, 0))
    PACK.add("mother_tree", 48, 96, loop(mother_tree), (24, 30))
    PACK.add("seedbed", 32, 72, loop(seedbed), (16, 12))
    PACK.add("bower", 32, 72, loop(bower), (16, 4))
    PACK.add("sprig", 18, 52, sprigs(), (15, 11))
    PACK.add("gardener_stone", 16, 44, {"idle": [hedge(k) for k in range(4)]}, (8, 8))
    PACK.add("architect_stone", 16, 48, {"idle": [rampart(k) for k in range(4)]}, (8, 8))
    borrowed("gardener", ("glass_bud", "bigbloom"), {"": ga.WEAR[""], "glass_bud": {"pmore_glass": POLLEN, "bone": PETAL}, "bigbloom": {}}, plants_more.build)


KINDS = ["kiln", "cast_pit", "bellows", "stoker_flame", "stoker_mortar", "first_light", "loom", "orrery", "architect_laser", "architect_lightning", "mother_tree", "seedbed", "bower", "sprig", "gardener_stone", "architect_stone", "gardener_glass_bud", "gardener_bigbloom"]
