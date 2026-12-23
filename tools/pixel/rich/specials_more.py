"""The Specials: the rest of the units that belong to no faction. See docs/rich-style.md.

The family's look (marble, gold, opal) comes from specials.py.
"""
import math
import core, fx
from core import Fig, Tool, PACK, INK, rnd
from icons import icon
from specials import marble, slab, band, opal, legs, glimmer, loop, vein, gait

TAU = 2 * math.pi


def clampi(v, a, b):
    return max(a, min(b, round(v)))


def spot(f, x, y, ramp, s):
    f.put(round(x), round(y), ramp, s)


# =================================================================================================
# REWIND CLOCK: a gothic tower clock that got down off its shelf, a night-dark dial and a pendulum
# =================================================================================================
def rewind_clock():
    def draw(k=None, t=0.0, d=(0, 0), hand=0.0, spin=0.0, lean=0.0):
        """hand: where the long hand points, in turns. spin: how hard the dial is glowing, 0 to 1."""
        f = Fig()
        x, y = d
        legs(f, (6 + x, 12 + x), 14 + y, 19, k, 2.6, 2.4, far=1)
        L = round(lean)
        # Side spires, then the tower with its steep gable.
        for sx, dk in ((2, 0.0), (16, 1.0)):
            slab(f, [(sx + x + L * 0.5, 2 + y), (sx + 2.6 + x + L * 0.5, 2 + y), (sx + 2.6 + x, 14.5 + y), (sx + x, 14.5 + y)], 4, dark=dk, veins=0)
            for j, w in enumerate((0, 0, 1, 1)):
                for i in range(-w, w + 1):
                    f.put(round(sx + 1 + x + L * 0.5) + i, round(-2 + y) + j, "gold", clampi(4.4 - j * 0.6 - (i > 0) - dk, 1, 5))
        slab(f, [(4 + x, 0 + y), (9.5 + x + L, -7 + y), (15.6 + x, 0 + y), (15.6 + x, 15.5 + y), (4 + x, 15.5 + y)], 2, hi=5)
        # Gold along the gable, a finial on top.
        for j in range(7):
            f.put(round(9.5 + x + L * (1 - j / 7) - 0.86 * j) - 1, -7 + j + round(y), "gold", 4 if j % 3 else 5)
            f.put(round(9.5 + x + L * (1 - j / 7) + 0.86 * j) + 1, -7 + j + round(y), "gold", 3 if j % 3 else 2)
        f.g(round(9.5 + x + L) - 1, -11 + round(y), [".5.", "454", ".3.", ".2."], "gold", rim=True)
        band(f, 3 + x, 16 + x, 14 + y, 2, 0.0)
        # The dial.
        cx, cy = 9.5 + x, 4.5 + y
        f.ball(cx, cy, 5.9, 5.9, "gold", lo=2, hi=5)
        cells = {}
        for Y in range(-2, 12):
            for X in range(3, 17):
                dx, dy = X + round(x) - cx, Y + round(y) - cy
                r = math.hypot(dx, dy)
                if r > 4.75:
                    continue
                s = 0 if r < 3.4 else 1
                ramp = "marble_dark"
                if spin and r < 0.6 + 4.6 * spin:
                    a = (math.atan2(dy, dx) / TAU + r * 0.12 - hand) % 1.0
                    ramp, s = ("sp_rose" if a < 0.5 else "sp_sea"), clampi(4.6 - r * 0.45 * (1.4 - spin), 2, 5)
                cells[X + round(x), Y + round(y)] = (ramp, s)
        f.paint(cells, False)
        for i in range(12 if not spin else 4):
            a = i * TAU / (12 if not spin else 4)
            f.put(round(cx + 4.3 * math.cos(a)), round(cy + 4.3 * math.sin(a)), "opal" if i % 3 == 0 else "marble", 4 if i % 3 == 0 else 2)
        for a, r, s in ((hand / 12 + 0.6, 2.4, 3), (hand, 3.6, 5)):
            ax, ay = math.cos(TAU * (a - 0.25)), math.sin(TAU * (a - 0.25))
            for i in range(int(r * 2) + 1):
                f.put(round(cx + ax * i / 2), round(cy + ay * i / 2), "opal" if s == 5 else "sp_sea", 5 if s == 5 else 4)
        f.put(round(cx), round(cy), "gold", 5)
        # The pendulum's case.
        px, py = round(6 + x), round(11 + y)
        f.paint({(px + i, py + j): ("marble_dark", 0 if j < 2 else 1) for i in range(8) for j in range(3)}, True)
        sw = math.sin(TAU * (t if k is None else k))
        bx = round(cx + 2.4 * sw)
        f.dot("gold", 2, (round((cx + bx) / 2), py))
        f.dot("gold", 5, (bx, py + 1)); f.dot("gold", 3, (bx + 1, py + 1)); f.dot("gold", 3, (bx, py + 2)); f.dot("gold", 2, (bx + 1, py + 2))
        return f

    A = {"idle": [draw(t=i / 8, hand=0.08 * (i // 2), d=(0, 1 if i in (3, 4) else 0)) for i in range(8)],
         "walk": [draw(k=i / 8, hand=i / 8, d=(0, (0, 0, -1, -1)[i % 4]), lean=(0, 1, 1, 0, 0, -1, -1, 0)[i]) for i in range(8)],
         "wind": [draw(t=0.1, hand=0.8, spin=0.25, lean=-1), draw(t=0.2, hand=0.55, spin=0.55, lean=-1), draw(t=0.3, hand=0.2, spin=0.8, lean=-1)],
         "hit": [draw(t=0.5, hand=0.9, spin=1.0, d=(0, -1)), draw(t=0.7, hand=0.6, spin=1.0, d=(0, -2), lean=1), draw(t=0.9, hand=0.3, spin=1.0, d=(0, -1), lean=1)],
         "rest": [draw(t=0.1, hand=0.1, spin=0.6), draw(t=0.3, hand=0.05, spin=0.3)]}
    PACK.add("rewind_clock", 20, 44, A, (9, 4))


# =================================================================================================
# LAST BELL: a marble bell slung from a gold yoke between two pillars that walk
# =================================================================================================
CRACK = [(0.5, 3), (-1.5, 5.5), (0.8, 8), (-1.8, 10.5), (0.4, 13), (-0.8, 16)]


def bell_half(v):
    """Half the bell's width at `v`, 0 crown to 1 lip."""
    if v < 0.16:
        return 2.0 + 2.6 * math.sqrt(v / 0.16)
    return 4.6 + 1.0 * (v - 0.16) + 3.2 * max(0.0, (v - 0.55) / 0.45) ** 2


def last_bell(kind="last_bell", spent=False, ringing=False):
    body, dark = ("marble_dark", "marble_dark") if spent else ("marble", "marble")

    def draw(k=None, t=0.0, d=(0, 0), swing=0.0, glow=0.0):
        f = Fig()
        x, y = d
        # The far pillar's stride and the near one's.
        feet = []
        for i, hx in enumerate((1.5, 23.5)):
            dx, up = gait(k, 0.5 * i, 2.6, 2.6)
            feet.append((hx + dx, 25 - round(up)))
        for i, hx in enumerate((1.5, 23.5)):
            fx_, fy = feet[i]
            top = 2 + y
            slab(f, [(hx - 2 + x, top), (hx + 2.4 + x, top), (fx_ + 2.4, fy - 2.5), (fx_ - 2, fy - 2.5)], 3 + i, dark=0.8 * i, hi=5 - i)
            X = round(fx_)
            f.paint({(X + j, fy - h): ("gold", clampi(4 - h - 0.5 * (j > 0) - i, 1, 5)) for j in range(-3, 4) for h in (0, 1) if not (h and abs(j) == 3)}, True)
            band(f, hx - 2.5 + x, hx + 2.5 + x, 9 + y, 2, 0.0)
            # A spire on each.
            for j, w in enumerate((0, 0, 1, 1, 2)):
                for q in range(-w, w + 1):
                    f.put(round(hx + x) + q, round(-5 + y) + j, "gold", clampi(4.6 - 0.5 * j - (q > 0) - i * 0.6, 1, 5))
        # The yoke: an arch from pillar to pillar.
        cells = {}
        for X in range(2, 24):
            u = (X - 12.5) / 11.0
            for j in range(3):
                cells[round(X + x), round(1.5 - 5.5 * math.sqrt(max(0.0, 1 - u * u)) + y) + j] = ("gold", clampi(4.4 - j * 1.1 - 0.5 * u, 1, 5))
        f.paint(cells)
        # The bell, turned about its pin.
        px, py, H = 12.5 + x, -2.0 + y, 17.0
        a = math.radians(swing)
        ca, sa = math.cos(a), math.sin(a)

        def world(lx, ly):
            return px + lx * ca - ly * sa, py + lx * sa + ly * ca
        # Clapper first: it hangs out below the lip and lags.
        cxl, cyl = world(-swing * 0.1, H + 2.6)
        if spent:
            f.ball(cxl, cyl, 2.2, 2.2, "marble_dark", lo=0, hi=3)
        else:
            opal(f, cxl, cyl, 1.9 + 0.5 * glow, t, setting=glow < 0.5)
        cells = {}
        tex = vein(5, 0.9)
        for Y in range(-8, 28):
            for X in range(-12, 38):
                dx, dy = X - px, Y - py
                lx, ly = dx * ca + dy * sa, -dx * sa + dy * ca
                v = ly / H
                if v < 0 or v > 1:
                    continue
                w = bell_half(v)
                if abs(lx) > w:
                    continue
                u = lx / w
                s = 4.3 - 2.0 * (u + 0.35) ** 2 * (1.5 if u > -0.35 else 1.1) - 0.5 * v + tex(round(lx), round(ly))
                ramp = body
                if v > 0.86:
                    ramp, s = "gold", 4.5 - 2.2 * abs(u + 0.3) - (1.3 if v > 0.95 else 0)
                elif 0.24 < v < 0.31 or v < 0.07:
                    ramp, s = "gold", 4.2 - 2.0 * abs(u + 0.3)
                elif glow and v > 0.3:
                    g = glow * (1.2 - abs(v - 0.62) * 1.6)
                    if g > 0.35 + 0.25 * abs(u):
                        ramp, s = ("sp_rose" if math.sin(lx * 0.9 + t * TAU) > 0 else "opal"), 3.4 + g
                if spent and ramp == "gold":
                    s -= 1.0
                cells[X, Y] = (ramp, clampi(s, 1, 5))
        f.paint(cells)
        # A ring of drops in relief round its waist, lit while it still can ring.
        for i in range(-1, 2):
            for h in range(2):
                X, Y = world(i * 3.0, H * 0.56 + h)
                if spent:
                    f.put(round(X), round(Y), "marble_dark", 1)
                else:
                    f.put(round(X), round(Y), "sp_rose" if (i + int(t * 6)) % 2 else "sp_sea", 4 - h)
        if spent:
            for (ax, ay), (bx, by) in zip(CRACK, CRACK[1:]):
                n = 6
                for i in range(n + 1):
                    X, Y = world(ax + (bx - ax) * i / n, ay + (by - ay) * i / n)
                    f.ink(INK, (round(X), round(Y)))
                    if ay > 6:
                        f.ink(INK, (round(X) + 1, round(Y)))
                    f.put(round(X) - 1, round(Y), "marble_dark", 4)
            # A piece is out of the lip.
            for q in ((0, 16), (1, 16), (0, 15), (1, 17), (0, 17), (-1, 17), (2, 17), (2, 16)):
                X, Y = world(q[0] - 0.5, q[1])
                f.px.pop((round(X), round(Y)), None)
        else:
            X, Y = world(-2.6, H * 0.36)
            f.dot("marble", 5, (round(X), round(Y)), (round(X), round(Y) + 1), (round(X), round(Y) + 2))
        # The pin it turns on.
        f.g(round(px) - 2, round(py) - 2, [".45.", "4553", "3432", ".22."], "gold", rim=True)
        return f

    still = 0.0 if spent else 1.0
    A = {"idle": [draw(t=i / 8, swing=still * 3.0 * math.sin(TAU * i / 8)) for i in range(8)],
         "walk": [draw(k=i / 8, t=i / 8, d=(0, (0, 0, -1, -1)[i % 4]), swing=(3 + 4 * still) * math.sin(TAU * i / 8)) for i in range(8)]}
    if ringing:
        # In full swing for as long as it lasts, blazing.
        wave = [30.0 * math.sin(TAU * i / 6 + 0.3) for i in range(6)]
        A = {"idle": [draw(t=i / 6, swing=q, glow=1.0) for i, q in enumerate(wave)],
             "walk": [draw(k=i / 6, t=i / 6, swing=q, glow=1.0) for i, q in enumerate(wave)]}
        PACK.add(kind, 26, 60, A, (12, 12))
        return
    swings = {"wind": [(-12, 0.2), (-24, 0.4), (-30, 0.6)], "hit": [(4, 0.9), (30, 1.0), (24, 1.0)], "rest": [(-18, 0.9), (12, 0.7), (-6, 0.4)]}
    for name, fr in swings.items():
        A[name] = [draw(t=i / 3, swing=s, glow=0.0 if spent and name != "hit" else g) for i, (s, g) in enumerate(fr)]
    PACK.add(kind, 26, 60, A, (12, 12))


# =================================================================================================
# LODESTONE: a great horseshoe of marble with gold poles, an opal hung between them on nothing
# =================================================================================================
def lodestone():
    def draw(t=0.0):
        f = Fig()
        cx, cy, R, r = 12.5, 11.5, 12.6, 5.4
        # The mound it is sunk in.
        for x, y, w, h, s in ((4, 24, 4.5, 2.6, 1), (21, 24, 4.6, 2.8, 2), (12.5, 25, 7, 2.2, 3)):
            f.ball(x, y, w, h, "marble_dark", lo=1, hi=3, clip=lambda X, Y: Y < 26)
        cells = {}
        tex = vein(1, 1.1)
        for Y in range(-6, 26):
            for X in range(-2, 28):
                dx, dy = X - cx, Y - cy
                q = math.hypot(dx, dy) if dy > 0 else abs(dx)
                lean = 0.0 if dy > 0 else dy * 0.12 # the arms close in a little toward the poles
                q += -lean * 0.9
                if not r <= q <= R or Y < -5:
                    continue
                m = (q - r) / (R - r)
                side = -1 if dx < 0 else 1
                nx = (m * 2 - 1) * side if dy <= 0 else (m * 2 - 1) * dx / max(0.1, q)
                ny = 0 if dy <= 0 else (m * 2 - 1) * dy / max(0.1, q)
                s = 3.6 - 1.1 * nx - 1.4 * ny - 1.4 * (m * 2 - 1) ** 2 * 0.6 + tex(X, Y)
                ramp = "marble"
                if Y < 1:
                    ramp, s = "gold", 3.9 - 1.5 * nx - 0.5 * (Y == 0) + (0.8 if Y == -5 else 0)
                elif Y in (2, 3) and Y == 2:
                    ramp, s = "gold", 2.0 - 0.6 * nx
                cells[X, Y] = (ramp, clampi(s, 1, 5))
        f.paint(cells)
        # Runes cut down each arm and round the bend, that light one after another toward the poles.
        path = [(3.6, 5), (3.4, 9), (4.4, 13.4), (7.2, 17.4), (12, 20), (17, 18), (20.4, 14), (21.6, 9.6), (21.4, 5)]
        marks = (((0, 0), (1, 1), (0, 2)), ((1, 0), (0, 1), (1, 2)), ((0, 0), (0, 1), (1, 1), (1, 2)), ((1, 0), (0, 1), (0, 2)))
        for i, (x, y) in enumerate(path):
            near = 1 - abs(i - 4) / 4.0
            u = (t + near) % 1.0
            for (qx, qy) in marks[i % 4]:
                f.put(round(x) + qx, round(y) + qy - 1, "sp_rose" if i % 2 else "sp_sea", 5 if u < 0.2 else 4 if u < 0.45 else 1)
        # Old iron it has pulled to itself, and never let go of.
        f.g(-3, 9, ["34.", ".23", "343", ".12"], "steel", rim=True)
        f.g(25, 13, ["3.4", "234", ".23"], "steel", rim=True)
        f.g(-2, 17, ["..4", "343", "12."], "iron", rim=True)
        f.g(22, 20, ["343.", ".234"], "iron", rim=True)
        # The stone between the poles, and light leaping to it.
        bob = 1.2 * math.sin(TAU * t)
        ox, oy = 12.5, 2.0 + bob
        for s in (-1, 1):
            for i in range(5):
                if (i + int(t * 8) + (s > 0)) % 3 == 0:
                    continue
                f.put(round(ox + s * (3.2 + i * 0.7)), round(-2 + (oy + 2) * (1 - i / 5.0) + (1 if (i + int(t * 8)) % 2 else -1) * 0.7), "sp_sea" if i % 2 else "opal", 4)
        opal(f, ox, oy, 3.0, t, setting=False)
        for i in range(3):
            a = TAU * (t + i / 3)
            spot(f, ox + 4.6 * math.cos(a), oy + 1.8 * math.sin(a), "gold", 5 if math.sin(a) > 0 else 3)
        return f
    PACK.add("lodestone", 26, 56, {"idle": loop(10, draw)}, (12, 2))


# =================================================================================================
# FATE DIE: a marble die on little gold claws; it has an eye until it has shown a number
# =================================================================================================
PIPS = {1: [(1, 1)], 2: [(0, 0), (2, 2)], 3: [(0, 0), (1, 1), (2, 2)], 4: [(0, 0), (2, 0), (0, 2), (2, 2)],
        5: [(0, 0), (2, 0), (1, 1), (0, 2), (2, 2)], 6: [(0, 0), (2, 0), (0, 1), (2, 1), (0, 2), (2, 2)]}


def fate_die():
    def draw(face, k=None, t=0.0, d=(0, 0), squash=0, blink=False, flare=0.0):
        f = Fig()
        x, y = d
        legs(f, (3.5 + x, 6.5 + x, 10.5 + x, 13.5 + x), 13 + y, 17, k, 2.0, 2.0, w=1, foot=False)
        for i, hx in enumerate((3.5, 6.5, 10.5, 13.5)):
            dx, up = gait(k, 0.5 * (i % 2) + 0.12 * (i // 2), 2.0, 2.0)
            X, Y = round(hx + x + dx), 17 - round(up)
            f.paint({(X - 1, Y): ("gold", 2), (X, Y): ("gold", 4), (X + 1, Y): ("gold", 5), (X + 1, Y - 1): ("gold", 3), (X, Y - 1): ("gold", 4)}, True)
        x0, y0, S = 1 + round(x), 1 + round(y) + squash, 13
        H = S - squash
        # Its side and top, then its face.
        cells = {}
        for j in range(H):
            for i in range(3):
                if j + 2 - i >= 1:
                    cells[x0 + S + i, y0 + j - i] = ("marble", 2 if i < 2 else 1)
        for j in range(3):
            for i in range(S - 1):
                cells[x0 + i + j + 1, y0 - 1 - j] = ("marble", 4 if j == 0 else 5)
        cells.pop((x0 + S + 2, y0 + H - 3), None)
        f.paint(cells)
        tex = vein(7, 1.0)
        cells = {}
        for j in range(H):
            for i in range(S):
                if (i in (0, S - 1)) and (j in (0, H - 1)):
                    continue
                s = 4 - (1 if j > H - 3 else 0) + tex(i + 3, j)
                if i == 0:
                    s = 5
                if j == H - 1:
                    s = 2
                cells[x0 + i, y0 + j] = ("marble", clampi(s, 1, 5))
                if j == 0 or i == S - 1:
                    cells[x0 + i, y0 + j] = ("gold", 4 if j == 0 and i < 9 else 3 if j == 0 else 2)
        f.paint(cells, False)
        for q in ((1, 0), (0, 1), (S - 2, 0), (S - 1, 1), (0, H - 2), (1, H - 1), (S - 1, H - 2), (S - 2, H - 1)):
            f.put(x0 + q[0], y0 + q[1], "gold", 4 if q[1] < 3 else 3)
        for q in ((1, 1), (S - 2, 1), (1, H - 2), (S - 2, H - 2)):
            f.put(x0 + q[0], y0 + q[1], "gold", 5 if q[1] < 3 else 3)
        if face == 0:
            cx, cy = x0 + 6, y0 + H // 2
            if blink:
                f.paint({(cx + i, cy + (1 if abs(i) < 3 else 0)): ("opal", 0) for i in range(-4, 5)}, False)
            else:
                for i in range(-4, 5):
                    h = (0, 1, 2, 2, 2, 2, 2, 1, 0)[i + 4]
                    for j in range(-h, h + 1):
                        f.put(cx + i, cy + j, "opal", 0 if abs(j) == h or abs(i) == 4 else 4)
                look = (0, 0, 1, 1, 0, -1)[int(t * 6) % 6]
                for j in range(-1, 2):
                    for i in range(-1, 2):
                        f.put(cx + look + i, cy + j, "sp_rose" if i + j < 0 else "sp_sea", 3)
                f.ink(INK, (cx + look, cy))
                f.put(cx + look - 1, cy - 1, "opal", 5)
            return f
        for (i, j) in PIPS[face]:
            px, py = x0 + 1 + i * 4, y0 + 1 + round(j * 4 * (H - 1) / 12)
            ring = 2 if face == 1 else 1
            for a in range(-ring, ring + 1):
                for b in range(-ring, ring + 1):
                    if ring == 2 and abs(a) + abs(b) > 3:
                        continue
                    f.put(px + 1 + a, py + 1 + b, "opal", 0)
            if ring == 2:
                f.dot("sp_rose", 3 if flare < 0.3 else 5, (px, py + 1), (px + 1, py), (px + 1, py + 1))
                f.dot("sp_sea", 2 if flare < 0.3 else 4, (px + 2, py + 1), (px + 1, py + 2))
            elif flare > 0.3:
                f.put(px + 1, py + 1, "sp_rose" if (i + j) % 2 else "sp_sea", 4 if flare > 0.5 else 3)
        return f

    def walk(face):
        return [draw(face, k=i / 8, t=i / 8, d=(0, (0, 0, -1, -1)[i % 4])) for i in range(8)]
    PACK.add("fate_die", 18, 40, {"idle": [draw(0, t=i / 8, d=(0, 1 if i in (3, 4) else 0), blink=i == 6) for i in range(8)], "walk": walk(0)}, (8, 6))
    for n in range(1, 7):
        PACK.add("fate_die_%d" % n, 18, 40, {"idle": [draw(n, t=i / 6, d=(0, 1 if i in (2, 3) else 0), flare=(0, 0, 0, 0.4, 0.6, 0.4)[i]) for i in range(6)], "walk": walk(n)}, (8, 6))
    PACK.add("fate_die_roll", 18, 40, {"idle": [ghost()], "walk": [ghost()] * 8, "roll": [tumble(i / 16) for i in range(16)]}, (8, 6))


def ghost():
    """The spot of light left on the floor while the die is in the air."""
    f = Fig()
    for i in range(-3, 4):
        f.put(8 + i, 17, "sp_rose" if i % 2 else "sp_sea", 3)
    return f


FACES = {(2, 1): 1, (2, -1): 6, (0, 1): 3, (0, -1): 4, (1, 1): 2, (1, -1): 5}


def tumble(t, h=6.2):
    """The die turning in the air, seen square on: each pixel looks in along z and finds the face it meets."""
    a, b = TAU * t * 1.0 + 0.4, TAU * t * 2.0 + 0.7
    ca, sa, cb, sb = math.cos(a), math.sin(a), math.cos(b), math.sin(b)
    # Turned about x, then about z.
    rows = ((cb, -sb * ca, sb * sa), (sb, cb * ca, -cb * sa), (0.0, sa, ca))
    f = Fig()
    cells, seen = {}, {}
    for Y in range(-6, 24):
        for X in range(-8, 26):
            p = (X - 8.0, Y - 9.0, 40.0)
            o = [sum(rows[i][j] * p[i] for i in range(3)) for j in range(3)]
            v = [-rows[2][j] for j in range(3)]
            near, far, axis = -1e9, 1e9, 0
            for j in range(3):
                if abs(v[j]) < 1e-6:
                    if abs(o[j]) > h:
                        near = 1e9
                    continue
                t0, t1 = sorted(((-h - o[j]) / v[j], (h - o[j]) / v[j]))
                if t0 > near:
                    near, axis = t0, j
                far = min(far, t1)
            if near > far or near > 1e8:
                continue
            q = [o[j] + v[j] * near for j in range(3)]
            side = 1 if q[axis] > 0 else -1
            n = [rows[i][axis] * side for i in range(3)]
            u, w = [q[j] for j in range(3) if j != axis]
            s = 3.3 - 1.3 * n[1] - 0.5 * n[0] + 0.7 * n[2]
            ramp = "marble"
            e = max(abs(u), abs(w))
            if e > h - 0.9:
                s += 0.8
            if min(abs(u), abs(w)) > h - 1.7:
                ramp = "gold"
            for (i, j) in PIPS[FACES[axis, side]]:
                if math.hypot(u - (i - 1) * 3.6, w - (j - 1) * 3.6) < 1.45:
                    ramp, s = "opal", 0
            seen[X, Y] = (axis, side)
            cells[X, Y] = (ramp, clampi(s, 0 if ramp == "opal" else 1, 5))
    for (X, Y), c in list(cells.items()):
        if seen.get((X + 1, Y), seen[X, Y]) != seen[X, Y] or seen.get((X, Y + 1), seen[X, Y]) != seen[X, Y]:
            cells[X, Y] = ("gold", 3)
    f.paint(cells)
    return f


# =================================================================================================
# ICONS
# =================================================================================================
def rewind(f):  # a dial, and an arrow that goes round it the wrong way
    f.g(1, 1, [
        "...cc.........",
        "..ccd.eeee....",
        ".bcddeeeeeed..",
        "bcccddd..eeed.",
        ".bbbc...4..eed",
        "..ab..j34.4.dd",
        "......j333..dd",
        "cb....jjj4..dd",
        "dc...433334.dd",
        "ddc...4.4..dcc",
        ".ddc......dcc.",
        "..dddccccddc..",
        "...bdddddcb...",
        ".....bbbb.....",
    ], "marble", "sp_sea", "gold")


def last_toll(f):  # a bell in full swing, and the light it throws
    f.g(1, 1, [
        "....n..ii.....",
        ".n....gjji..n.",
        "...n.g3443....",
        ".....344443..n",
        "m...2344443...",
        "....23444432..",
        ".n..23445432..",
        "...123444432.n",
        "m..1234454432.",
        "..123444444432",
        ".fghiijjjjiihg",
        "..fgghhhhhhgg.",
        "n....fmnnl..n.",
        "......lmn.....",
    ], "marble", "sp_sea", "gold", "sp_rose")


# =================================================================================================
# EFFECT SHEETS
# =================================================================================================
def plaque(face, s):
    """A die's face held up large, `s` its size: 1 as it stays."""
    px, half, c = {}, 10.5 * s, 14.0
    for y in range(29):
        for x in range(29):
            dx, dy = abs(x - c), abs(y - c)
            if max(dx, dy) > half or dx + dy > half * 2 - 2:
                continue
            e = max(dx, dy)
            if e > half - 2 or dx + dy > half * 2 - 4:
                px[x, y] = ("gold", 5 if y < c - half + 1.2 else 4 if x < c or y < c else 2)
            else:
                px[x, y] = ("marble", 5 if y < c - half + 4 else 4 if y < c + half - 4 else 3)
    for (i, j) in PIPS[face]:
        ux, uy = c + (i - 1) * 5.4 * s, c + (j - 1) * 5.4 * s
        r = (3.6 if face == 1 else 2.35) * s
        for y in range(29):
            for x in range(29):
                q = math.hypot(x - ux, y - uy)
                if q <= r:
                    px[x, y] = ("sp_rose", 4 if x + y < ux + uy - 1 else 3) if face == 1 and q < r - 1.6 else ("opal", 1 if q < r - 1.2 and x + y < ux + uy else 0)
    return fx.lined(px)


def orb(t):
    """A small storm rolled into a ball."""
    px, c = {}, 17.0
    for y in range(35):
        for x in range(35):
            dx, dy = x - c, y - c
            r = math.hypot(dx, dy)
            a = math.atan2(dy, dx)
            edge = 9.5 + 1.2 * math.sin(a * 5 + TAU * t) + 0.8 * math.sin(a * 3 - TAU * t * 2)
            if r <= edge:
                w = math.sin(a * 2 + r * 0.55 - TAU * t)
                px[x, y] = ("sp_rose" if w > 0.2 else "sp_sea", clampi(4.6 - r * 0.34 + 0.6 * w, 0, 5)) if r > 3 else ("opal", 5)
    for i in range(4):
        a, x, y = TAU * (i / 4 + t * 0.5), 0.0, 0.0
        r = 10.0
        for j in range(6):
            r += 1.0
            a += 0.16 * (1 if (j + int(t * 6)) % 2 else -1)
            px[round(c + r * math.cos(a)), round(c + r * math.sin(a))] = ("opal", 5 if j < 3 else 4)
    return px


RUNES = [["b.b", ".b.", "b.b", "b.b", ".b."], [".b.", "bbb", ".b.", ".b.", "b.b"], ["bb.", "b.b", "bb.", "b..", "bbb"], ["b..", "bb.", "b.b", ".bb", "..b"], [".b.", "b.b", ".b.", "b.b", ".b."], ["b.b", "bbb", ".b.", "bb.", ".bb"]]


def rune(i, lit):
    px = {}
    for y, row in enumerate(RUNES[i]):
        for x, ch in enumerate(row):
            if ch == "b":
                px[x + 2, y + 1] = ("sp_rose" if (i + y) % 2 else "sp_sea", (2, 4, 5)[lit])
    return px


def halo(t):
    """A hoop of gold light over a head, a spark running round it."""
    px = {}
    for i in range(40):
        a = TAU * i / 40
        x, y = round(10 + 6.6 * math.cos(a)), round(6 + 2.4 * math.sin(a))
        k = (i / 40 - t) % 1.0
        px[x, y] = ("gold", 5 if k < 0.12 else 4 if math.sin(a) > -0.2 else 3)
        if math.sin(a) > 0.3:
            px[x, y + 1] = ("gold", 2)
    a = TAU * t
    x, y = round(10 + 6.6 * math.cos(a)), round(6 + 2.4 * math.sin(a))
    for q in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
        px[x + q[0], y + q[1]] = ("opal", 5)
    return px


def build():
    rewind_clock()
    last_bell()
    last_bell("last_bell_ring", ringing=True)
    last_bell("last_bell_spent", True)
    lodestone()
    fate_die()
    icon("icon_rewind", rewind)
    icon("icon_last_toll", last_toll)


def build_fx():
    fx.sheet("fate_face", 29, [[plaque(n, s) for s in (0.45, 0.8, 1.14, 1.0)] for n in range(1, 7)], names=["1", "2", "3", "4", "5", "6"])
    fx.sheet("fate_orb", 35, [[orb(i / 8) for i in range(8)]], names=["orb"])
    fx.sheet("lode_rune", 7, [[rune(i, k) for k in range(3)] for i in range(6)], names=["a", "b", "c", "d", "e", "f"])
    fx.sheet("bell_halo", 21, [[halo(i / 8) for i in range(8)]], names=["halo"])
