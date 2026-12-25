"""The Stoker's town: a miner, a pump, four houses and four halls, all of them beetles that sat down and stayed. They
stand wall to wall: `cropped` keeps every drawing on its own ground. See docs/missions/commanders.md."""
import math
from core import Fig, PACK, rnd
from kit import stroke, plate
from forge import oval, run
import army_stoker as st
import army_homes as ho

TAU = 2 * math.pi
wave = lambda t, ph=0.0: math.sin(TAU * (t + ph))
IRON, RED, MELT, STEEL = st.IRON, st.RED, st.MELT, st.STEEL
OVER = {16: 7, 32: 10, 48: 14}  # how far a drawing may rise over its ground


def cropped(f, n):
    """Only what stands on n by n pixels of ground, and a little over the top."""
    g = Fig()
    g.paint({(x, y): c for (x, y), c in f.px.items() if 1 <= x <= n - 2 and 2 - OVER[n] <= y <= n - 2}, False)
    return g


def lay(f, g, dx, dy, box=None):
    """A figure set into another, cut to `box` (x0, y0, x1, y1)."""
    f.paint({(x + dx, y + dy): c for (x, y), c in g.px.items() if not box or box[0] <= x + dx <= box[2] and box[1] <= y + dy <= box[3]})


def town(kinds, tips=()):
    for kind, n, fn in kinds:
        PACK.add(kind, n, {16: 40, 32: 60, 48: 84}[n], {"idle": [cropped(fn(k / 8.0), n) for k in range(8)]}, (n // 2, 2))


# --- pieces ------------------------------------------------------------------------------------------
def scales(f, x, y, w, n, L, W, t, base=2.5, sag=0.02, lean=1.6):
    """A row of shell plates hanging from an arc."""
    for k in sorted(range(n), key=lambda k: -abs(k - (n - 1) / 2.0)):
        u = -w + 2.0 * w * k / max(1, n - 1)
        st.shell(f, x + u, y + sag * u * u, 90 - u * lean, L, W, 0, base + 0.5 * k / n, True, t)


def den(t, glow=True):
    """The shed every house is: an iron hollow under a roof of plates, a fire on its floor."""
    f = Fig()
    for s in (-1, 1):
        st.leg(f, (16 + s * 9, 14), (16 + s * 13, 30), 3, 2.0, 0.2, True, 0.9)
    f.paint({q: (IRON, 1) for q in oval(16, 21, 12.5, 11.5, lambda x, y: y < 31)})
    if glow:
        f.paint({q: (MELT, max(1, min(4, round(3.8 - 0.3 * abs(q[0] - 16) - 0.8 * (30 - q[1]) + 0.5 * wave(t))))) for q in oval(16, 31, 11, 3.2, lambda x, y: y < 31)})
    return f


def roof(f, t):
    scales(f, 16, 2, 7, 4, 9, 7.5, t, 2.4)
    scales(f, 16, 6.5, 12, 6, 8.5, 7.0, t, 2.8)


# --- miner and pump ------------------------------------------------------------------------------------
def ore_beetle(t):
    f = Fig()
    dip = round(1.2 * wave(t))
    for i, h in ((-4, 4), (0, 6), (4, 5)):
        f.paint({(11 + i // 2 + j, 14 - y): ("copper", 5 if j == 0 else 3) for y in range(h) for j in range(3 - (y > 3))})
    for x in (3, 7):
        st.leg(f, (x + 2, 9), (x, 14), 3, 1.0, 0, False)
    for k in range(3):
        st.shell(f, 9 - k * 2.6, 5 + k * 0.8, 160, 7.5, 6.5, 1.5, 3.2 - 0.3 * k, True, t)
    for s in (-1, 1):
        stroke(f, [(8, 8 + dip), (12, 7 + s * 2 + dip), (14, 9 + s * 0.8 + dip)], (1.3, 1.1, 0.4), STEEL, 3.0, 1, 0.4)
    st.slit(f, 7, 7, 2, t)
    return f


def tar_tick(t):
    """It drinks, and its belly fills."""
    f = Fig()
    full = 0.5 + 0.5 * wave(t)
    f.paint({q: (STEEL, 3 if q[1] < 27 else 2) for q in oval(16, 27, 12.5, 3.6)}); f.paint({q: ("oil", 4 if (q[0] + round(t * 8)) % 6 < 2 else 2) for q in oval(16, 27, 10.5, 2.4)})
    for s in (-1, 1):
        for b in (13, 9):
            st.leg(f, (16 + s * 6, 12), (16 + s * b, 30), 5, 1.4, 0.4 if b == 9 else 0, True, 0.8)
    stroke(f, [(16, 14), (16, 27)], (2.0, 1.0), STEEL, 3.2, 1, 0)
    r = 8.6 + 0.9 * full
    f.paint({q: (IRON, 2) for q in oval(16, 9, r + 1.2, r + 0.6)})
    f.paint({q: ("oil", max(1, min(5, round(2.6 + 0.16 * (q[0] - 16) - 0.2 * (q[1] - 9) + (1 if q[1] > 14 - 9 * full else -1))))) for q in oval(16, 9, r, r - 0.6)})
    for a in (-150, -112, -68, -30):
        st.shell(f, 16 + 3 * math.cos(math.radians(a)), 6 + 3 * math.sin(math.radians(a)), a, 10, 6.6, 0, 2.8, False)
    f.dot("oil", 5, (13, 9), (13, 10), (14, 9))
    return f


# --- houses --------------------------------------------------------------------------------------------
def coil(f, x, y, r, t):
    """A Pillbug, rolled up."""
    cells = {}
    for q in oval(x, y, r, r):
        d, a = math.hypot(q[0] - x, q[1] - y), math.atan2(q[1] - y, q[0] - x)
        gap = ((a / TAU + t / 9.0) * 9 + d * 0.13) % 1.0
        cells[q] = (IRON, 2) if d < r * 0.45 else (IRON, 0) if gap < 0.14 else (RED, max(1, min(5, round(3.2 + 0.12 * (q[0] - x) - 0.2 * (q[1] - y) + (0.8 if gap < 0.4 else 0)))))
    f.paint(cells)
    st.melt(f, x, y, r * 0.26, r * 0.26, t)


def roll_yard(t):
    f = den(t)
    coil(f, 16, 21, 8.6, t); roof(f, t)
    return f


def drill_nest(t):
    f = den(t)
    out = round(1.5 + 1.5 * wave(t))
    y = 21
    f.paint({q: (IRON, max(1, min(4, round(3 - 0.3 * (q[1] - y))))) for q in oval(16, y, 9.6, 8.0)})
    f.paint({q: (STEEL, max(1, min(5, round(3.4 - 0.3 * (q[1] - y))))) for q in oval(16, y, 7.8, 6.8)})
    # the drill, seen from in front
    f.paint({q: (STEEL, 5 if ((math.atan2(q[1] - y, q[0] - 16) / TAU * 3 + math.hypot(q[0] - 16, q[1] - y) * 0.22 - t) % 1.0) < 0.45 else 2) for q in oval(16, y, 6.0, 5.6)})
    st.melt(f, 16, y, 1.6 + 0.3 * out, 1.6 + 0.3 * out, t); roof(f, t)
    return f


def gun_brood(t):
    f = den(t)
    for x, s, ph in ((9, -1, 0.0), (23, 1, 0.5)):
        lift = 1.5 * wave(t, ph)
        stroke(f, [(x, 29), (x - s * 1, 22), (x + s * 1, 18 + lift)], (2.2, 1.8, 1.4), RED, 3.0, 1.3, 0.4)
        stroke(f, [(x + s * 1, 18 + lift), (x - s * 4, 14 + lift)], (2.0, 1.6), IRON, 3.0, 1.2, 0.2); st.melt(f, x - s * 5, 14 + lift, 1.4, 1.4, t)
    lay(f, st.antlion(t, (0, 0), 0.8), 6, 13)
    roof(f, t)
    return f


def great_mould(t):
    """Too big for a roof: a claw as large as a house, still soft from the fire."""
    f = Fig()
    for s in (-1, 1):
        st.leg(f, (16 + s * 9, 22), (16 + s * 13, 30), 5, 2.0, 0.2, True)
    st.fist(f, (16, 21), -90, 0.35 + 0.2 * wave(t), 0.95)
    f.paint({q: (STEEL, max(1, min(5, round(3.2 - 0.5 * (q[1] - 23) + 0.05 * (q[0] - 16))))) for q in oval(16, 24, 13.5, 4.6)})
    ho.pool(f, 16, 23.5, 11.5, 3.2, t)
    scales(f, 16, 24, 11, 6, 7.0, 6.5, t, 2.7, 0.0, 2.0)
    return f


# --- halls ---------------------------------------------------------------------------------------------
def flue(t):
    """A mound of plates with an ember in its throat; copper runs out of three mouths."""
    f = Fig()
    x = 24
    for i in range(4):
        k = (t + i / 4.0) % 1.0
        f.ball(x + 3 * wave(k), 0 - 10 * k, 3.0 * (1 - k) + 0.8, 2.6 * (1 - k) + 0.8, "smoke", lo=2, hi=4, rim=False)
    f.paint({q: (IRON, 2) for q in oval(x, 38, 21, 36, lambda X, Y: Y < 46)})
    ho.pool(f, x, 4, 6.5, 2.6, t)
    for y, w, n, L in ((5, 5, 3, 13), (13, 10, 5, 13), (22, 14, 6, 13), (31, 17, 7, 12)):
        scales(f, x, y, w, n, L, 9.5, t, 2.4 + y * 0.012, 0.012, 1.3)
    for X in (10, 24, 38):
        f.paint({q: (STEEL, 4 if q[1] < 38 else 2) for q in oval(X, 39, 5.0, 5.0)}); f.paint({q: ("copper", 5 if (q[1] - round(t * 8)) % 4 < 2 else 4) for q in oval(X, 39.5, 3.2, 3.4)})
        f.paint({(X + i, y): ("copper", 5 if (y - round(t * 8)) % 4 < 2 else 3) for i in (-1, 0, 1) for y in range(41, 47)})
    return f


def stamp_mill(t):
    """A hammer claw that puts the last edge on whoever leaves the houses round it."""
    f = Fig()
    x = 24
    q = t % 1.0
    h = 0 if q < 0.25 else 10 * min(1.0, (q - 0.25) / 0.5)
    for s in (-1, 1):
        stroke(f, [(x + s * 17, 44), (x + s * 18, 22), (x + s * 14, 4), (x + s * 3, -4)], (4.2, 3.6, 3.2, 1.6), IRON, 2.8, 1.3, 0.2)
        for y, a in ((36, -90), (24, -90 - s * 8), (12, -90 - s * 26)):
            st.shell(f, x + s * 18, y, a, 13, 8.5, s * -1.5, 2.9, True, t)
    y = 27 - h
    stroke(f, [(x, -4), (x, y - 5)], (2.0, 2.0), STEEL, 3.0, 1, 0)
    f.paint({(X, Y): (IRON, max(1, min(5, round(4 - 0.25 * (Y - y + 7) + 0.06 * (X - x))))) for X in range(x - 9, x + 10) for Y in range(round(y - 7), round(y + 4))})
    scales(f, x, y - 7, 6, 3, 9, 7.5, t, 3.0)
    f.paint({(X, round(y) + 4): (STEEL, 5) for X in range(x - 9, x + 10)})
    f.paint({(X, Y): (STEEL, 5 if Y == 36 else 3 if Y < 39 else 2) for Y in range(36, 46) for X in range(x - 12 + (3 if 39 <= Y <= 42 else 0), x + 13 - (3 if 39 <= Y <= 42 else 0))})
    f.paint({(X, Y): (MELT, 5 if q < 0.25 else 4 if q < 0.6 else 3) for X in range(x - 5, x + 6) for Y in range(33, 36)})
    if q < 0.25:
        for i in range(8):
            a = math.pi * (i + 0.5) / 8
            f.dot(MELT, 5, (round(x + (9 + 12 * q) * math.cos(a)), round(34 - (3 + 16 * q) * math.sin(a))))
    return f


def cast_pit(t):
    """A shell let down into the melt and lifted out of it again."""
    f = Fig()
    x, dip = 24, 3.5 * wave(t)
    for s, dk in ((-1, 0.6), (1, 0.2)):
        stroke(f, [(x + s * 18, 34), (x + s * 20, 12), (x + s * 8, -6), (x, -6)], (2.6, 2.6, 2.2, 1.6), IRON, 2.6 - dk, 1.3, 0.2)
        for y in (30, 20, 10):
            st.shell(f, x + s * (19 - (y == 10) * 1), y, -90 - s * (0 if y > 12 else 24), 12, 7.5, s * -1.5, 2.9 - dk, True, t)
    for k in range(9):
        st.shell(f, x + 17 * math.cos(math.pi + math.pi * k / 8), 34 + 5 * math.sin(math.pi + math.pi * k / 8), -90 + (k - 4) * 15, 9, 7.5, 0, 2.3, False)
    f.paint({q: (STEEL, max(1, min(5, round(3 + 0.06 * (q[0] - x) - 0.3 * (q[1] - 35))))) for q in oval(x, 35, 20, 7.0)})
    ho.pool(f, x, 35, 17.6, 5.2, t)
    y = 17 + dip
    f.paint({(x + i, j): (IRON, 3 - i) for i in (0, 1) for j in range(-5, round(y) - 9)})
    cells = {}
    for q in oval(x, y, 11.4, 11.4):
        r, a = math.hypot(q[0] - x, q[1] - y), math.atan2(q[1] - y, q[0] - x)
        if r < 3.4:
            continue
        hot, gap = (q[1] - y) / 11.4, abs(((a / TAU * 10 + r * 0.11) % 1.0) - 0.5) > 0.41
        cells[q] = (MELT, max(3, min(5, round(3.4 + 1.5 * hot + gap)))) if hot > 0.2 + 0.1 * math.sin(q[0] * 1.2) else (MELT, 4) if gap and hot > -0.3 else (RED, max(1, min(5, round(3.3 - 1.4 * hot + 0.07 * (q[0] - x) - 1.4 * gap))))
    f.paint(cells)
    scales(f, x, 37, 17, 8, 9.5, 8.0, t, 2.7, -0.008, 2.2)
    return f


def bellows(t):
    """A lung on legs: it breathes in, breathes out, and the dish of coals lights up."""
    f = Fig()
    out = 0.5 - 0.5 * math.cos(TAU * t)
    blow = max(0.0, wave(t))
    for i, (u, h, w, base) in enumerate(((-3.5, 14, 2.8, 2.6), (3.0, 15, 2.6, 2.4), (0, 21, 3.4, 3.4), (0, 12, 2.0, 5.0))):
        h *= 0.75 + 0.6 * blow
        stroke(f, [(39 + u, 32), (39 + u * 0.9 + 1.4 * wave(t, i * 0.3), 32 - h * 0.55), (39 + u * 0.4 + 1.6 * wave(t, 0.2 + i * 0.3), 32 - h)], (w, w * 0.8, 0.3), MELT, base, 0.4, -0.8, rim=i < 3)
    for s in (-1, 1):
        st.leg(f, (39 + s * 3, 35), (39 + s * 6, 46), 3, 1.6, 0.3, False)
    f.paint({q: (STEEL, max(1, min(5, round(3.8 - 0.6 * (q[1] - 32))))) for q in oval(39, 32, 7.4, 6.0, lambda X, Y: Y >= 32)}); f.dot(MELT, 5, *[(X, 32) for X in range(34, 45, 2)])
    for a, b in ((6, 3), (13, 12), (22, 24)):
        st.leg(f, (a, 36), (b, 46), 6, 2.0, 0.3, True)
    n, span = 7, 26 - 7 * out
    for k in range(n):
        u = k / (n - 1.0)
        cx, r = 4 + (26 - span) * 0.4 + span * u, (8 + 9.5 * math.sin(math.pi * (0.16 + 0.72 * u))) * (1 + 0.08 * out)
        cy = 24 - 2 * math.sin(math.pi * u)
        f.paint({q: (IRON, max(1, min(4, round(2.6 - 0.1 * (q[1] - cy))))) for q in oval(cx + 2.2, cy, 3.0, r * 0.88)})
        f.paint({q: (RED, max(1, min(5, round(3.0 - 2.0 * (q[1] - cy) / r + 0.3 * (q[0] - cx))))) for q in oval(cx, cy, 2.8, r)})
        if out < 0.75:
            f.dot(MELT, 5 - k % 2, *[(round(cx + 3), round(cy + j)) for j in (-6, -2, 2, 6)])
    a = 4 + (26 - span) * 0.4 + span
    stroke(f, [(a + 1, 24), (a + 6, 25)], (3.6, 2.2), STEEL, 3.2, 1.3, 0.2)
    return f


KINDS = ["ore_beetle", "tar_tick", "roll_yard", "drill_nest", "gun_brood", "great_mould", "flue", "stamp_mill", "cast_pit", "bellows"]


def build():
    import missions  # its ramps: copper ore and oil
    town([(k, n, globals()[k]) for k, n in zip(KINDS, (16, 32, 32, 32, 32, 32, 48, 48, 48, 48))])
