"""The Beasts' newer flyers: the Brood Moth and the larvae it throws, the Blightwing and the Bloodsucker.

Wings here are painted flat once (`Wing`: a pattern by span and chord) and then folded through the beat, so
spots, veins and tears stay where they are while the wing foreshortens. See docs/rich-style.md.
"""
import math
import core, fx
from core import Fig, Tool, PACK, rnd
from beasts import along, blade, curve, line, mass, piece, poly, spike, tube, hide, furry, banded, EYE

core.RAMPS.update({
    "moth_wing":  ["#2a2230", "#5d4c58", "#93807f", "#c9b7a4", "#eee1c6", "#fffaea"],
    "moth_dark":  ["#16131f", "#2b2838", "#453f55", "#665e75", "#938a9c", "#cfc6cc"],
    "moth_shell": ["#19171e", "#38343d", "#5d5862", "#8a848b", "#bbb4b3", "#ebe4da"],
    "larva":      ["#4a2416", "#94582c", "#cf9650", "#f0cd86", "#fdedbc", "#ffffff"],
    "blight":     ["#1c141e", "#3b2d38", "#624c58", "#8f757a", "#c2a9a2", "#eddfce"],
    "gristle":    ["#2e1020", "#642840", "#9c4a56", "#cf7f74", "#f0b79a", "#ffe6cc"],
    "corrode":    ["#40140a", "#8c3208", "#d8640e", "#ff9c1e", "#ffd65a", "#fffbd8"],
    "blood":      ["#3a0614", "#82091f", "#cc1a2a", "#ff4a38", "#ff9a70", "#ffeccc"],
    "drake_grey": ["#1b1822", "#38333f", "#5b5460", "#877e84", "#b9afa9", "#ebe3d4"],
    "smoke_glass": ["#1f1a24", "#54423e", "#8a6b50", "#bd9565", "#e4c690", "#fbefcf"],
    "vein_glass": ["#3a1a2c", "#8a4a58", "#c48a8a", "#e8c0b0", "#fbe6d0", "#ffffff"],
})


def inside(pts, x, y):
    c = False
    for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
        if (ay <= y) != (by <= y) and x < ax + (y - ay) * (bx - ax) / (by - ay):
            c = not c
    return c


class Wing:
    """A flat painted wing: `cells` holds (a, b) -> colour, a out along the span and b back along the chord,
    both in pixels at full stretch."""

    def __init__(self, cells):
        self.cells = cells
        self.A = max(a for a, _ in cells)

    def lay(self, f, root, bone, chord, dark=0, rim=True):
        """bone(k): where the leading edge is at k of the span, from the root. chord: where one pixel back goes."""
        out, near = {}, {}
        q = 0.34
        for (a, b), c in self.cells.items():
            for i in (-q, 0, q):
                x0, y0 = bone((a + i) / self.A)
                for j in (-q, 0, q):
                    x, y = root[0] + x0 + (b + j) * chord[0], root[1] + y0 + (b + j) * chord[1]
                    p = (round(x), round(y))
                    d = (x - p[0]) ** 2 + (y - p[1]) ** 2
                    if d < near.get(p, 9):
                        near[p] = d
                        out[p] = (c[0], max(1, c[1] - dark)) if c[1] else c
        f.paint(out, rim)
        return out


# =================================================================================================
# THE BROOD MOTH
# =================================================================================================

def moth_wing(hind=False):
    """Bone-pale fields between dark veins, a torn dark margin with pale crescents, one staring eye. The hind
    wing trails a tail."""
    if hind:
        edge = [(-1, -2), (10, -4), (20, -2), (26, 3), (28, 9), (25, 11), (25, 16), (20, 17), (21, 22), (17, 23), (18, 29), (21, 36), (20, 43), (16, 47), (15, 40), (12, 33), (9, 27), (5, 26), (3, 20), (-1, 14)]
        ends, eye, first, last, L = ((26, 6), (22, 14), (15, 30), (5, 22)), (15, 8, 4.8), 2, 17, 28
    else:
        edge = [(-1, 0), (8, -3), (20, -5), (32, -5), (40, -2), (43, 4), (39, 8), (39, 14), (34, 15), (34, 21), (29, 20), (28, 25), (23, 23), (20, 25), (13, 18), (5, 13), (-1, 10)]
        ends, eye, first, last, L = ((41, 3), (36, 13), (30, 20), (21, 22)), (27, 8, 6.4), 4, 13, 42
    cells = {}

    def near_line(p, a, b):
        dx, dy = b[0] - a[0], b[1] - a[1]
        u = max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / (dx * dx + dy * dy)))
        return math.hypot(p[0] - a[0] - u * dx, p[1] - a[1] - u * dy)
    for b in range(-7, 50):
        for a in range(-1, 46):
            p = (a, b)
            if not inside(edge, a + 0.01, b + 0.01):
                continue
            d = min(near_line(p, edge[i], edge[i + 1]) for i in range(first, last))
            v = min(near_line(p, (0, 3), q) for q in ends)
            e = math.hypot(a - eye[0], b - eye[1])
            r = math.hypot(a, b - 3)
            if e < eye[2]:
                k = e / eye[2]
                c = ("moth_dark", 1) if k > 0.78 or k <= 0.4 else (EYE, 4 if b < eye[1] else 3)
                if math.hypot(a - eye[0] - 1, b - eye[1] + 1) < 0.9:
                    c = ("moth_wing", 5)
            elif d < 1.6 or hind and b > 32:
                c = ("moth_wing", 4) if hind and b > 40 and d > 1.2 else ("moth_dark", 2 if d < 1.6 else 3)
            elif d < 3.4 and (a * 2 - b) % 6 < 3:
                c = ("moth_wing", 4)
            elif d < 4.6:
                c = ("moth_dark", 3)
            elif r < 9:
                c = ("moth_wing", max(1, 2 + int(furry(3)(a, b))))
            elif 11 < r < 13.5:
                c = ("moth_dark", 4 if r < 12.2 else 3)
            else:
                c = ("moth_wing", 4 if v > 1.5 else 3)
            if v < 0.62 and e > eye[2] and d > 1.6:
                c = (c[0], max(1, c[1] - 1))
            cells[p] = c
    # the arm along the leading edge
    for a in range(0, L - 1):
        bow = math.sin(math.pi * min(1.0, a / float(L)) ** 0.9)
        t = round(-3.6 * bow) if hind else round(-0.6 - 4.6 * bow)
        for j in range(1 if hind else 3 if a < 14 else 2 if a < 32 else 1):
            cells[a, t + j] = ("moth_shell", max(1, 4 - j - (a % 7 == 6)))
    return Wing(cells)


class Moth:
    """A leviathan in plate: it does not hurry. Its young hang under it in lit sacs."""
    n, cell = 44, 140
    LEN = 42.0

    def __init__(self):
        self.wing, self.hind = moth_wing(), moth_wing(True)
        self._head = {}

    def flap(self, f, root, th, lag, far):
        s = -1 if far else 1

        def bone(L, th, sweep):
            def at(k):
                a = math.radians(th + lag * k * k)
                return (L * k * (sweep - 0.32 * s * math.cos(a)), L * k * (-0.95 * math.sin(a) + 0.40 * s * math.cos(a)))
            return at
        self.hind.lay(f, (root[0] - 5, root[1] + 3), bone(28.0, th * 0.62 - 6, -0.52), (-0.86, 0.24 if far else 0.42), int(far))
        self.wing.lay(f, root, bone(self.LEN, th, 0.06 if far else -0.10), (-0.95, 0.12 if far else 0.24), int(far))

    def skull(self, gape):
        """A blunt armoured mask: one great lamp of an eye, a bone crest, a pair of sickle jaws."""
        if gape not in self._head:
            def fn(f):
                a = math.radians(gape)
                f.ball(9, 11, 4, 3.4, "red", lo=0, hi=3)
                curve(f, [(8, 12), (11 - 6 * math.sin(a), 18 - gape * 0.05), (15 - 13 * math.sin(a), 19 - gape * 0.02)], 4.2)
                mass(f, [(6.5, 7, 6.6, 6.4), (10, 8.5, 4.6, 4.2)], "moth_shell", None, hi=5)
                curve(f, [(10, 11), (17, 12 + gape * 0.06), (18 - gape * 0.05, 18 - gape * 0.16)], 4.4)
                curve(f, [(8, 2), (2, -2), (-5, -3)], 4.6)
                f.g(7, 1, [" cddd ", "bccdde", " bb  cd"], "moth_shell", "bone", rim=True)
                f.ball(9.5, 7.5, 3.0, 2.8, EYE, lo=2, hi=4)
                f.dot(EYE, 5, (10, 6), (9, 6), (11, 7)); f.dot(EYE, 1, (8, 9), (9, 10))
                f.dot("moth_shell", 1, (3, 6), (4, 7), (4, 8), (3, 10))
            self._head[gape] = piece(fn, (3, 9))
        return self._head[gape]

    def draw(self, k, d=(0, 0), lean=0.0, wing=None, mouth="shut", pods=(1, 1, 1), swing=0.0, heave=0.0):
        """lean: pitch in pixels the head drops. pods: which sacs are full. swing: the sacs thrown forward."""
        f = Fig()
        w = lambda ph, a=1.0: a * math.sin(2 * math.pi * (k - ph))
        th, lag = wing or (34 + 44 * math.cos(2 * math.pi * k), 26 * math.sin(2 * math.pi * k))
        dx, dy = d[0], d[1] - w(0.05, 1.5)
        X = lambda x, y: (x + dx, y + dy + (x - 22) * lean / 20.0)
        self.flap(f, X(30, 15), th, lag, True)
        self.feeler(f, X, k, 1)
        # abdomen, ring on ring, its tip hooked
        curl = w(0.3, 1.2)
        pts = [X(24, 22), X(14, 26 + heave), X(4, 26 + curl * 0.5 + heave), X(-5, 21 + curl)]
        for a, b, wd in ((X(-4, 21 + curl), X(-14, 13 + curl), 4.4), (X(-3, 22 + curl), X(-13, 23 + curl), 3.4)):
            curve(f, [a, ((a[0] + b[0]) / 2 - 2, (a[1] + b[1]) / 2 + 2), b], wd)
        self.sacs(f, X, w, pods, swing, heave)
        rad = (8.6, 8.2, 6.0, 2.6)
        cells = tube(f, pts, rad, "moth_shell", None, hi=5)
        self.rings(f, cells, pts, rad)
        # legs folded under, hooks out
        for i, (x, y) in enumerate(((24, 26), (29, 26), (33, 24))):
            s = w(0.2 * i, 0.8)
            a, b, c = X(x, y), X(x + 4, y + 5), X(x + 2 + s, y + 10)
            tube(f, [a, b, c], (1.6, 1.2, 0.8), "moth_shell", None, 0 if i % 2 else 1)
            spike(f, c, (c[0] + 3, c[1] + 2.5), 1.8)
        # thorax: ruff, then plates over it
        o = (round(dx), round(dy))
        mass(f, [X(28, 19) + (9.4, 9.0), X(33, 20) + (6.0, 7.0)], "moth_wing", furry(5), org=o)
        self.plates(f, X)
        self.flap(f, X(27, 16), th, lag, False)
        self.pauldron(f, X)
        h = X(37, 17)
        f.paint(self.skull(0 if mouth == "shut" else 34).at((round(h[0] - 2), round(h[1] + 3)), lean * 2.0))
        self.feeler(f, X, k, 0)
        return f

    def rings(self, f, cells, pts, rad):
        """Overlapping plates on the back with bone lips, soft hide under them."""
        P = along(pts, rad)
        n = len(P)
        for (x, y), c in cells.items():
            i = min(range(n), key=lambda j: (x - P[j][0]) ** 2 + (y - P[j][1]) ** 2)
            up = (P[i][1] - y) / P[i][2]
            u = (i + (1 - up) * 1.5) % 8
            if up < -0.35:
                f.px[x, y] = ("larva", max(1, c[1] + (0 if u > 2 else -1)))
            elif u < 1.2:
                f.px[x, y] = ("moth_shell", 1)
            elif u < 2.5 and up > -0.1:
                f.px[x, y] = ("bone", 4 if up > 0.35 else 3)
        for j in range(5, n - 2, 8):
            x, y, r, _ = P[j]
            spike(f, (x, y - r + 1), (x - 4, y - r - 5), 4.0)

    def plates(self, f, X):
        for x, y, r in ((24, 16, 5.6), (30, 14.5, 5.8)):
            x, y = X(x, y)
            mass(f, [(x, y, r, r * 0.9)], "moth_shell", None, hi=5, clip=lambda u, v: v < y + 2)

    def pauldron(self, f, X):
        """The plate over the wing's root, scarred, with a bone rim."""
        x, y = X(29, 16)
        x, y = round(x), round(y)
        f.g(x - 6, y - 5, ["   44455   ", " 334444555 ", "23344444455", "22333444444", "12bb333bbcd", " 1abccbba  ", "   abb     "], "moth_shell", "bone", rim=True)
        f.dot("moth_shell", 1, (x + 1, y - 4), (x, y - 3), (x, y - 2), (x + 3, y - 3))

    def sacs(self, f, X, w, pods, swing, heave):
        for i, (x, y, r) in enumerate(((3, 33, 3.0), (11, 35, 3.8), (20, 34, 4.2))):
            s = w(0.15 + 0.1 * i, 1.0) + swing
            a = X(x, y - 5 + heave)
            c = (a[0] + s, a[1] + 7 + heave * 0.5)
            tube(f, [a, (c[0], c[1] - r)], (1.6, 1.0), "gristle", None)
            if not pods[i]:
                # a burst sac: rags on the stalk
                f.g(round(c[0]) - 2, round(c[1] - r), [" 23 ", "2 33", "2  2", "   1"], "gristle")
                continue
            f.ball(c[0], c[1], r, r * 1.28, EYE, lo=2, hi=4)
            # the larva curled inside
            x0, y0 = round(c[0]), round(c[1])
            f.dot(EYE, 1, (x0 - 1, y0 - 2), (x0, y0 - 2), (x0 + 1, y0 - 1), (x0 + 1, y0), (x0 + 1, y0 + 1), (x0, y0 + 2))
            f.dot(EYE, 5, (x0 - round(r) + 1, y0 - 1), (x0 - round(r) + 1, y0), (x0 - 1, y0))
            f.dot("gristle", 3, (x0, y0 + round(r * 1.28)))
            f.dot("gristle", 2, (x0 - round(r) + 1, y0 + 2), (x0 + round(r) - 1, y0 + 2), (x0 - 1, y0 + round(r * 1.28) - 1), (x0 + 1, y0 + round(r * 1.28) - 1))

    def feeler(self, f, X, k, far):
        """A feathered antenna swept back over the head."""
        s = 1.6 * math.sin(2 * math.pi * (k - 0.35))
        b = X(38 + 3 * far, 11)
        e = (b[0] + 5 + 8 * far + s, b[1] - 15 + 4 * far + s * 0.4)
        m = (b[0] - 1 + 3 * far, b[1] - 8)
        pts = []
        for i in range(17):
            u = i / 16.0
            pts.append((b[0] * (1 - u) ** 2 + 2 * m[0] * u * (1 - u) + e[0] * u * u, b[1] * (1 - u) ** 2 + 2 * m[1] * u * (1 - u) + e[1] * u * u))
        c = {}
        for i, (x, y) in enumerate(pts):
            if i > 3 and i % 2 == 0:
                l = 2.8 * math.sin(math.pi * min(1.0, (i - 1) / 16.0)) + 1
                for q in line((x, y), (x + l, y + l * 0.1)):
                    c[q] = ("beast_ochre", 3 - far)
                for q in line((x, y), (x - l * 0.8, y - l * 0.6)):
                    c[q] = ("beast_ochre", 2 - far)
        for x, y in pts:
            c[round(x), round(y)] = ("beast_ochre", 5 - far * 2)
        f.paint(c)


def loom(b):
    """Slow oars of wings; the throw is a heave of the belly that slings a larva off its stalk."""
    D, N = b.draw, 12
    return {
        "idle": [D(i / N) for i in range(N)],
        "walk": [D(i / N, lean=2.5, swing=-1.5) for i in range(N)],
        "wind": [D(0.0, d=(-2, 0), lean=-1.5, wing=(64, 10), swing=-3, heave=-1, mouth="open"), D(0.0, d=(-4, -2), lean=-4, wing=(84, 6), swing=-6, heave=-3, mouth="open")],
        "hit": [D(0.0, d=(2, -1), lean=3, wing=(40, 40), swing=6, heave=2, mouth="open", pods=(1, 1, 0)), D(0.0, d=(4, 1), lean=5, wing=(4, 30), swing=4, heave=2, mouth="open", pods=(1, 1, 0)),
                D(0.0, d=(3, 1), lean=3, wing=(-14, 6), swing=1, heave=1, pods=(1, 1, 0))],
        "rest": [D(0.1, d=(2, 0), lean=1, wing=(4, -20), pods=(1, 1, 0)), D(0.2, d=(1, 0), wing=(30, -26), pods=(1, 1, 0)), D(0.0, wing=(60, -14))],
        "hold": [D(i / N) for i in range(N)],
    }


# =================================================================================================
# THE MOTHLING
# =================================================================================================

class Mothling:
    """What the moth throws: soft body, hard jaws, wings that will never lift it."""
    n, cell = 14, 40

    def draw(self, k=0.0, d=(0, 0), arch=0.0, up=0, gape=0, feet=None, rear=0.0):
        """arch: the back humped. up: wing pose 0 raised, 1 level, 2 down. rear: the head lifted."""
        f = Fig()
        dx, dy = d
        X = lambda x, y: (x + dx, y + dy)
        feet = feet or (0, 0, 0)
        for i, x in enumerate((3, 6, 9)):
            l = feet[i]
            f.dot("moth_shell", 3, (round(x + dx + l), 12), (round(x + dx + l) + 1, 13)); f.dot("moth_shell", 2, (round(x + dx + l * 0.5), 11))
        self.wing(f, X(6, 6 - arch), up, 1)
        mass(f, [X(1.5, 10.5) + (2.2, 2.0), X(4.5, 9 - arch) + (2.9, 2.9), X(8, 8.6 - arch * 0.6 - rear * 0.5) + (3.2, 3.2)], "larva", None, lo=2)
        x, y = X(0, 0)
        for a, b in ((3, 0), (6, 0)):
            for j in range(3):
                f.dot("larva", 1 if j else 2, (round(a + x), round(8 + j + y - arch)))
        self.wing(f, X(5, 6 - arch), up, 0)
        hx, hy = round(9 + dx), round(5 + dy - rear)
        f.g(hx, hy, [" 233 ", "23444", "23#de", "12#cd", " 122 "], "moth_shell", EYE, rim=True)
        if gape:
            f.dot("red", 1, (hx + 3, hy + 4), (hx + 2, hy + 4), (hx + 2, hy + 5)); f.dot("red", 3, (hx + 3, hy + 5), (hx + 4, hy + 4))
            f.dot("bone", 4, (hx + 5, hy + 3), (hx + 3, hy + 6)); f.dot("bone", 5, (hx + 6, hy + 3), (hx + 7, hy + 4), (hx + 4, hy + 7), (hx + 5, hy + 7), (hx + 6, hy + 6))
        else:
            f.dot("bone", 4, (hx + 3, hy + 4), (hx + 4, hy + 4)); f.dot("bone", 5, (hx + 5, hy + 5), (hx + 5, hy + 6), (hx + 3, hy + 5), (hx + 4, hy + 7))
        f.dot("beast_ochre", 4, (hx + 1, hy - 1), (hx, hy - 2), (hx + 3, hy - 1), (hx + 4, hy - 2))
        return f

    def wing(self, f, at, up, far):
        x, y = round(at[0]) + far * 2, round(at[1])
        rows = (["34   ", "2445 ", "a344 ", " a34 ", "  a34", "   23"], ["1344  ", "aa3444", "  a234"], ["   34", " 2344", "2344a", "a3aa "])[up]
        f.g(x - 4, y - (5, 2, 0)[up] + (0 if far else 1), rows, "moth_wing" if not far else "moth_dark", "moth_dark", rim=True)


def scuttle(b):
    D = b.draw
    st = ((1, -1, 1), (0, 0, 0), (-1, 1, -1), (-1, 1, -1), (0, 0, 0), (1, -1, 1))
    return {
        "idle": [D(up=0), D(up=1), D(d=(0, 1), up=0), D(d=(0, 1), up=1)],
        "walk": [D(d=(0, (0, -1, 0)[i % 3]), arch=(0, 1, 0)[i % 3], up=i % 2 * 2, feet=st[i], rear=(0, 0, 1)[i % 3]) for i in range(6)],
        "wind": [D(d=(-1, 0), arch=1, up=0, gape=1, rear=1), D(d=(-3, 0), arch=2, up=0, gape=1, rear=2)],
        "hit": [D(d=(2, -2), up=2, gape=2, rear=1, feet=(-2, -1, 1)), D(d=(5, -1), up=2, gape=2, feet=(-2, -2, 1)), D(d=(4, 0), up=1, gape=0, feet=(-1, -1, 0))],
        "rest": [D(d=(2, 0), up=0), D(d=(1, 0), arch=1, up=1)],
    }


# =================================================================================================
# THE BLIGHTWING
# =================================================================================================

def pane(f, x, y, deg, L, w, ramp, dark=0):
    """A clear insect wing: lit edge, two veins."""
    a = math.radians(deg)
    ca, sa = math.cos(a), math.sin(a)
    cells = {}
    for yy in range(int(y - L - 2), int(y + L + 3)):
        for xx in range(int(x - L - 2), int(x + L + 3)):
            u, v = ((xx - x) * ca + (yy - y) * sa) / L, -(xx - x) * sa + (yy - y) * ca
            if not 0 <= u <= 1:
                continue
            half = w * 0.5 * math.sin(math.pi * (0.06 + 0.9 * u ** 1.25)) + 0.35
            if abs(v) > half:
                continue
            e = half - abs(v)
            s = 5 if e < 0.8 and v * (1 if ca < 0 else -1) > 0 else 2 if e < 0.8 else 3 if abs(v - 0.16 * w * (u - 0.2)) < 0.5 or abs(u - 0.62 - v * 0.03) < 0.02 else 4
            cells[xx, yy] = (ramp, max(1, s - dark - (u < 0.25)))
    f.paint(cells)


def blur(f, at, deg, was, L, w, ramp, dark=0):
    """A wing too quick to see: where it is, over where it was."""
    pane(f, *at, was, L * 0.94, w * 0.8, ramp, dark + 2)
    pane(f, *at, deg, L, w, ramp, dark)


class Blightwing:
    """Half squid, half siege beetle: a ram of pitted shell with a furnace throat."""
    n, cell = 32, 104

    def __init__(self):
        self._c = {}

    def casing(self, f, root, deg, L, dark):
        """One wing case: a long curved plate, ridged, eaten through with rust."""
        def fn(g):
            c = {}
            for y in range(-9, 9):
                for x in range(0, int(L) + 1):
                    u = x / L
                    top, low = -1.0 - 6.6 * math.sin(math.pi * u ** 0.8) ** 0.8, 1.2 + 4.6 * math.sin(math.pi * (0.06 + 0.94 * u) ** 0.8) - 2 * u
                    if not top <= y <= low:
                        continue
                    v = (y - top) / max(1.0, low - top)
                    s = 4.6 - 3.0 * v - (1.2 if abs(v - 0.42) < 0.05 or abs(v - 0.72) < 0.05 else 0) + (0.5 if u < 0.5 else 0)
                    q = rnd(x // 2, (y + 20) // 2, 41)
                    rot = u > 0.55 and v > 0.45 and q > 0.62
                    c[-x, y] = ("bone", 4 if u > 0.3 else 3) if y - top < 1 else ("corrode", 2 if q > 0.85 else 1) if rot else ("blight", max(1, min(5, round(s))))
            g.paint(c)
        if "case" not in self._c:
            self._c["case"] = piece(fn, (0, 0))
        px = {q: (c[0], max(1, c[1] - dark)) if c[1] else c for q, c in self._c["case"].at((round(root[0]), round(root[1])), deg).items()}
        f.paint(px)

    def arm(self, f, a, L, base, k, i, r, dark, pull):
        """A tentacle trailing back, a wave running down it. pull 1 gathers it up like a fist."""
        pts, x, y = [a], a[0], a[1]
        n = 9
        for j in range(1, n + 1):
            u = j / n
            th = math.radians(base + (26 + 20 * u) * math.sin(2 * math.pi * (k - u * 0.75) + i * 1.3) * (1 - 0.5 * pull) + pull * 150 * u * (1 if i % 2 else -1))
            x += L / n * math.cos(th)
            y += L / n * math.sin(th)
            pts.append((x, y))
        rr = [r * (1 - 0.72 * j / n) for j in range(n + 1)]
        tube(f, pts, rr, "gristle", None, dark)
        if not dark:
            for j in range(1, n - 1):
                f.dot("gristle", 5, (round(pts[j][0]), round(pts[j][1] + rr[j] * 0.5)))
                f.dot("blight", 3, (round(pts[j][0]), round(pts[j][1] - rr[j] * 0.8)))
        e = pts[-1]
        f.dot("corrode", 4, (round(e[0]), round(e[1])))

    def draw(self, k, d=(0, 0), lean=0.0, gape=0.35, heat=0.4, case=None, pull=0.0, beat=0, drip=0.0):
        f = Fig()
        w = lambda ph, a=1.0: a * math.sin(2 * math.pi * (k - ph))
        dx, dy = d[0], d[1] + w(0, 1.0)
        X = lambda x, y: (x + dx, y + dy + (x - 14) * lean / 16.0)
        op = 34 + w(0.1, 7) if case is None else case
        # far wing and its case
        arcs = (-106, -146)
        far, near = arcs[beat % 2], arcs[(beat + 1) % 2]
        blur(f, X(18, 8), far + 16, near + 16, 25, 8, "smoke_glass", 1)
        self.casing(f, X(18, 8), op + 26, 20, 1)
        # tentacles
        for i, (x, y, L, b, r, dk) in enumerate(((7, 13, 20, 188, 2.6, 1), (8, 22, 19, 158, 2.6, 1), (5, 15, 25, 180, 3.2, 0), (6, 20, 22, 164, 3.0, 0), (10, 24, 17, 140, 2.6, 0))):
            self.arm(f, X(x, y), L, b, k, i, r, dk, pull)
        o = (round(dx), round(dy))
        # soft underside, gill slits lit from within
        mass(f, [X(12, 20) + (8, 6), X(20, 21) + (8, 6)], "gristle", hide(4), org=o)
        for i in range(4):
            x, y = X(10 + i * 4, 23)
            f.dot("corrode", 4 if (i + int(k * 4)) % 4 else 5, (round(x), round(y)), (round(x) - 1, round(y) + 1)); f.dot("corrode", 2, (round(x) - 1, round(y) + 2), (round(x), round(y) - 1))
        # the shell, plate over plate toward the head
        for i, (x, y, rx, ry) in enumerate(((5.5, 15.5, 6.0, 6.0), (11.5, 14, 7.6, 8.6), (19.0, 13.5, 8.4, 10.0))):
            c = X(x, y)
            low = lambda u: c[1] + ry * 0.62 - 0.07 * (u - c[0]) ** 2
            cells = mass(f, [c + (rx, ry)], "blight", hide(20 + i), hi=5, org=o, clip=lambda u, v: v <= low(u))
            foot = {}
            for u, v in cells:
                foot[u] = max(foot.get(u, -99), v)
            for u, v in foot.items():
                if v > c[1]:
                    f.dot("bone", 4 if (u - o[0]) % 4 else 2, (u, v))
            if i < 2:
                spike(f, (c[0] - 1, c[1] - ry + 1.5), (c[0] - 6, c[1] - ry - 4.5), 4.6)
        # scars and rust in the plate
        x, y = X(19, 16)
        x, y = round(x), round(y)
        f.dot("corrode", 2, (x - 1, y), (x, y), (x, y + 1), (x - 8, y), (x - 8, y + 1), (x - 7, y + 1)); f.dot("corrode", 3, (x - 1, y + 1)); f.dot("blight", 1, (x + 3, y - 5), (x + 2, y - 4), (x + 2, y - 3), (x + 1, y - 2))
        self.maw(f, X(26, 18), gape, heat, drip)
        # brow: a hood of shell, a ram's horn, a row of eyes
        x, y = X(24, 11)
        curve(f, [(x - 1, y - 3), (x + 9, y - 6), (x + 10, y - 15)], 6.6)
        mass(f, [(x, y, 6.4, 5.0), (x + 4, y + 1, 4.4, 3.6)], "blight", None, hi=5, org=o, clip=lambda u, v: v <= y + 2.6 + 0.12 * (u - x))
        x, y = round(x), round(y)
        f.dot("bone", 4, *[(x + i, y + 3) for i in range(-4, 8)]); f.dot("bone", 2, (x - 2, y + 3), (x + 2, y + 3), (x + 6, y + 3))
        for i, j in ((3, -1), (-3, -1)):
            f.dot("blight", 0, *[(x + i + u, y + j + v) for u in range(-1, 4) for v in range(-1, 3) if (u, v) not in ((-1, -1), (3, -1), (-1, 2), (3, 2))])
            f.dot(EYE, 5, (x + i + 1, y + j), (x + i + 2, y + j)); f.dot(EYE, 4, (x + i, y + j), (x + i + 1, y + j + 1)); f.dot(EYE, 3, (x + i + 2, y + j + 1))
        # near wing and case, over the shell
        blur(f, X(16, 8), near - 6, far - 6, 27, 9, "smoke_glass", 0)
        self.casing(f, X(18, 8), op - 6, 23, 0)
        x, y = X(18, 8)
        f.ball(x, y, 2.6, 2.4, "bone", lo=2, hi=5)
        return f

    def maw(self, f, at, gape, heat, drip):
        """A round throat seen from the side: hooks, a ring of teeth, light inside."""
        x, y = at
        ry, rx = 3.6 + 4.2 * gape, 2.8 + 2.2 * gape
        f.ball(x - 0.5, y, rx + 2.8, ry + 2.4, "gristle", lo=1, hi=4)
        for i in range(5):
            f.dot("gristle", 1, (round(x - rx - 1 + (i % 2)), round(y - 4 + i * 2)))
        hot = {}
        for yy in range(int(y - ry - 1), int(y + ry + 2)):
            for xx in range(int(x - rx), int(x + rx + 3)):
                u, v = (xx - x - 1) / rx, (yy - y) / ry
                q = math.sqrt(u * u + v * v)
                if q <= 1:
                    hot[xx, yy] = ("corrode", round(max(0, min(5, 0.4 + 5.2 * heat * (1.25 - q) + (1.2 if q < 0.45 else 0)))))
        f.paint(hot)
        # teeth leaning in, hooked fangs outside them
        for i in range(7):
            t = math.pi * 2 * (i + 0.5) / 7
            c, s = math.cos(t), math.sin(t)
            l = 0.42 + 0.1 * (i % 2)
            spike(f, (x + 1 + rx * c, y + ry * s), (x + 1 + rx * c * (1 - l), y + ry * s * (1 - l)), 2.2, rim=False)
        a = math.radians(14 + 40 * gape)
        for s in (-1, 1):
            o = y + s * (ry + 1)
            curve(f, [(x - 1, o), (x + 8, o + s * (1 + 6 * math.sin(a))), (x + 11 - gape, y + s * (0.5 + 6.5 * gape))], 5.0)
        if drip > 0:
            for j in range(round(2 + 4 * drip)):
                f.dot("corrode", 4 if j % 2 else 3, (round(x + 1), round(y + ry + 1 + j)))
            f.dot("corrode", 5, (round(x + 1), round(y + ry + 2 + 4 * drip)))


def squirt(b):
    D = b.draw
    return {
        "idle": [D(i / 8.0, beat=i % 2, gape=0.3 + 0.12 * math.sin(math.pi * i / 4.0), heat=0.35 + 0.15 * math.sin(math.pi * i / 4.0), drip=(0, 0, 0.3, 0.7, 1.0, 0, 0, 0)[i]) for i in range(8)],
        "walk": [D(i / 8.0, d=(1, 0), lean=1.5, beat=i % 2, gape=0.2, case=26) for i in range(8)],
        "wind": [D(0.1, d=(-2, 0), lean=-1.5, gape=0.7, heat=0.6, case=44, pull=0.5), D(0.2, d=(-5, -1), lean=-3.5, gape=1.0, heat=0.95, case=58, pull=1.0, beat=1)],
        "hit": [D(0.3, d=(4, 0), lean=3, gape=1.2, heat=1.0, case=16), D(0.45, d=(6, 1), lean=4, gape=1.0, heat=0.8, case=10, beat=1, drip=0.4), D(0.6, d=(3, 1), lean=2, gape=0.6, heat=0.5, case=20, drip=0.9)],
        "rest": [D(0.75, d=(1, 0), gape=0.4, heat=0.3, beat=1, drip=0.5), D(0.9, gape=0.3, heat=0.35)],
        "hold": [D(i / 8.0, beat=i % 2, gape=0.55, heat=0.6) for i in range(8)],
    }


# =================================================================================================
# THE BLOODSUCKER
# =================================================================================================

class Mosquito:
    """A drake's skull on a gnat's frame, plated in bone, a lamp of stolen blood swinging under it."""
    n, cell = 32, 132

    def leg(self, f, pts, dark):
        tube(f, pts[:2], (1.7, 1.2), "drake_grey", None, dark)
        tube(f, pts[1:], (1.0, 0.8, 0.6), "drake_grey", None, dark)
        x, y = pts[1]
        f.dot("bone", 5 - dark, (round(x), round(y)), (round(x), round(y) - 1))
        for i in range(1, 5):
            q = (pts[1][0] + (pts[2][0] - pts[1][0]) * i / 5.0, pts[1][1] + (pts[2][1] - pts[1][1]) * i / 5.0)
            if i % 2:
                f.dot("bone", 3 - dark, (round(q[0]), round(q[1])))

    def skull(self, gape):
        """A horned drake's skull, one coal of an eye, its snout drawn out into the beak."""
        def fn(f):
            a = math.radians(24 if gape else 6)
            curve(f, [(6, -2), (9, -8), (7, -13)], 3.2, "drake_grey")
            # lower jaw
            tube(f, [(1, 3), (4 + 5 * math.cos(a), 3 + 5 * math.sin(a)), (6 + 9 * math.cos(a), 3 + 9 * math.sin(a))], (2.0, 1.6, 0.8), "bone", None, 1)
            if gape:
                f.dot("blood", 3, (6, 4), (7, 4), (8, 4), (7, 5), (8, 5), (9, 5)); f.dot("blood", 1, (4, 4), (5, 4))
            tube(f, [(0, 0), (4, 0), (9, 2), (13, 3)], (5.2, 4.8, 2.6, 1.9), "bone", None, hi=5)
            f.g(1, -2, ["0000 ", "00000", " 0000", "  00 "], "drake_grey")
            f.dot("blood", 5, (3, -1), (4, -1)); f.dot("blood", 4, (3, 0), (4, 0), (2, -1)); f.dot("blood", 3, (5, 0), (4, 1))
            f.dot("bone", 1, (9, 0), (10, 1), (6, 3), (-2, 1), (-1, 2), (-3, -1))
            for i in range(4):
                f.dot("bone", 5, (6 + i * 2, 5 - (i < 1))); f.dot("bone", 1, (7 + i * 2, 4))
            curve(f, [(1, -3), (1, -11), (-6, -15)], 4.2, "drake_grey")
        return piece(fn, (0, 0))

    def draw(self, k, d=(0, 0), lean=0.0, tongue=0.0, gape=0, fill=1.0, beat=0, legs=0.0, lash=0.0):
        """tongue: pixels out past the beak. lash: how far its end whips up (-) or down (+). legs: swept back."""
        f = Fig()
        w = lambda ph, a=1.0: a * math.sin(2 * math.pi * (k - ph))
        dx, dy = d[0], d[1] + w(0, 1.0)
        X = lambda x, y: (x + dx, y + dy + (x - 16) * lean / 14.0)
        arc = (-102, -130, -156, -128)
        now, was = arc[beat % 4], arc[(beat - 1) % 4]
        blur(f, X(18, 7), now + 26, was + 26, 28, 8.6, "vein_glass", 1)
        S = legs
        self.leg(f, [X(16, 16), X(4 - S, 8 + w(0.2)), X(-7 - S * 2, 19 + w(0.3)), X(-10 - S * 3, 20 + w(0.35))], 1)
        self.leg(f, [X(21, 18), X(28 - S, 27 + w(0.4)), X(23 - S * 2, 38 + w(0.5)), X(25 - S * 2, 40 + w(0.5))], 1)
        # belly, hung back and down
        sw = w(0.25, 1.2) - S * 0.7
        pts = [X(13, 15), X(6 + sw * 0.4, 21), X(3 + sw, 30 - S * 0.5), X(8 + sw * 1.6, 40 - S)]
        rad = (4.0, 5.4 + 1.8 * fill, 5.0 + 1.6 * fill, 1.0)
        cells = tube(f, pts, rad, "blood", None, hi=4)
        self.bands(f, cells, pts, rad, k, fill)
        spike(f, pts[3], (pts[3][0] + 4, pts[3][1] + 3), 2.4)
        # thorax: a hump under three plates
        o = (round(dx), round(dy))
        mass(f, [X(15, 13) + (8.6, 8.0), X(20, 14.5) + (6.0, 6.4)], "drake_grey", hide(8), hi=5, org=o)
        for j, (x, y, r) in enumerate(((9, 11, 5.0), (15, 8.6, 5.8), (21, 9.6, 5.0))):
            c = X(x, y)
            if j == 0:
                spike(f, (c[0] - 0.5, c[1] - r + 1), (c[0] - 6, c[1] - r - 4), 4.2)
            mass(f, [c + (r, r * 0.95)], "bone", None, hi=5, lo=2, clip=lambda u, v, q=c: v < q[1] + 2.4 - 0.08 * (u - q[0]) ** 2)
        x, y = X(17, 15)
        x, y = round(x), round(y)
        f.dot("blood", 4, (x, y), (x + 1, y), (x - 3, y + 1), (x + 4, y - 1)); f.dot("blood", 2, (x, y + 1), (x + 1, y + 1), (x - 3, y + 2), (x + 4, y)); f.dot("drake_grey", 1, (x - 1, y - 1), (x - 5, y + 2), (x - 4, y + 3))
        # near legs
        self.leg(f, [X(18, 18), X(17 - S, 28 + w(0.1)), X(12 - S * 2, 39 + w(0.2)), X(14 - S * 2, 41 + w(0.2))], 0)
        self.leg(f, [X(22, 17), X(31 - S, 24 + w(0.6)), X(29 - S * 2, 35 + w(0.7)), X(31 - S * 2, 37 + w(0.7))], 0)
        # the beak and what is in it
        nk = X(22, 13)
        h = X(28, 14)
        tube(f, [nk, h], (4.4, 3.8), "gristle", banded(3, 0), org=o)
        g = math.radians(30 + lean * 2)
        t = math.radians(lean * 2 + 8)
        b0 = (h[0] + 11 * math.cos(t) - 3 * math.sin(t), h[1] + 1 + 11 * math.sin(t) + 3 * math.cos(t))
        b1 = (b0[0] + 14 * math.cos(g), b0[1] + 14 * math.sin(g))
        if tongue > 0:
            self.tongue(f, b1, g, tongue, lash, k)
        spike(f, b0, b1, 4.4)
        f.dot("blood", 4, (round(b1[0]), round(b1[1]))); f.dot("blood", 3, (round(b1[0] - math.cos(g) * 1.5), round(b1[1] - math.sin(g) * 1.5)))
        for q in (0.35, 0.6):
            x, y = b0[0] + 13 * q * math.cos(g), b0[1] + 13 * q * math.sin(g)
            f.dot("bone", 3, (round(x - 1), round(y + 2)), (round(x - 2), round(y + 2)))
        f.paint(self.skull(gape).at((round(h[0]), round(h[1] + 1)), lean * 2 + 8))
        # hind leg over the back: the crook that names it
        self.leg(f, [X(15, 16), X(1 - S, 4 + w(0.25)), X(-12 - S * 2, 14 + w(0.35)), X(-15 - S * 3, 14 + w(0.4))], 0)
        blur(f, X(15, 7), now, was, 30, 9.4, "vein_glass", 0)
        f.ball(*X(15, 7), 2.4, 2.2, "bone", lo=2, hi=5)
        return f

    def bands(self, f, cells, pts, rad, k, fill):
        P = along(pts, rad)
        n = len(P)
        for (x, y), c in cells.items():
            i = min(range(n), key=lambda j: (x - P[j][0]) ** 2 + (y - P[j][1]) ** 2)
            a, b = P[max(0, i - 1)], P[min(n - 1, i + 1)]
            t = math.hypot(b[0] - a[0], b[1] - a[1]) or 1.0
            side = ((x - P[i][0]) * (b[1] - a[1]) - (y - P[i][1]) * (b[0] - a[0])) / t / P[i][2]  # + is the back
            u = i % 9
            if side < -0.4 or i > n - 6:
                f.px[x, y] = ("drake_grey", 1 if u == 0 else 4 if u < 3 and side > -0.8 else 3 if u < 6 else 2)
            elif u == 0:
                f.px[x, y] = ("blood", 2)
            elif i > 3:
                # the blood itself, lit from the middle
                m = abs(side - 0.22)
                f.px[x, y] = ("blood", 5 if m < 0.14 and 2 < u < 7 and fill > 0.5 else 4 if m < 0.42 else 3)

    def tongue(self, f, at, g, L, lash, k):
        pts, x, y = [at], at[0], at[1]
        n = 8
        for j in range(1, n + 1):
            u = j / n
            th = g * (1 - u) + math.radians(lash) * u
            x += L / n * math.cos(th)
            y += L / n * math.sin(th)
            pts.append((x, y))
        cells = tube(f, pts, [2.0 - 0.6 * j / n for j in range(n + 1)], "blood", None, hi=4)
        for j in range(1, n, 2):
            f.dot("blood", 5, (round(pts[j][0]), round(pts[j][1] - 0.6)))
        th = math.radians(lash)
        for s in (-1, 1):
            q = th + s * 2.5
            spike(f, (x, y), (x + 6 * math.cos(q), y + 6 * math.sin(q)), 2.6)
        spike(f, (x - math.cos(th), y - math.sin(th)), (x + 6 * math.cos(th), y + 6 * math.sin(th)), 4.0)


def whine(b):
    D = b.draw
    return {
        "idle": [D(i / 8.0, beat=i) for i in range(8)],
        "walk": [D(i / 8.0, d=(1, 0), lean=2, legs=3, beat=i) for i in range(8)],
        "wind": [D(0.0, d=(-2, -1), lean=-3, gape=1, legs=-1, beat=0), D(0.1, d=(-5, -3), lean=-6, gape=1, legs=-2, beat=1)],
        "hit": [D(0.2, d=(1, 0), lean=1, gape=1, tongue=12, lash=-35, legs=2, beat=2), D(0.3, d=(4, 1), lean=2, gape=1, tongue=20, lash=8, legs=4, beat=3), D(0.4, d=(3, 1), lean=2, gape=1, tongue=12, lash=60, legs=3, beat=0)],
        "rest": [D(0.5, d=(1, 0), gape=1, tongue=4, lash=50, legs=1, beat=1), D(0.7, beat=2)],
        "hold": [D(i / 8.0, beat=i, gape=1) for i in range(8)],
    }


# =================================================================================================
# WHAT THEY THROW
# =================================================================================================

SHOTS = {
    # name: (frames, ramps, solid)
    "blight": ([["......2222......", ".b...23bbbc22...", "ab.a23bccddcb2..", "..ab2bcdeeedcb2.", "ab.a2bdeeeeedb3.", ".a..23bdeeedcb2.", "..b..23bcdcb32..", ".....a22bb22....", "..a.....22......"],
                [".......2222.....", "b.a..223bbb22...", ".aab23bcddccb2..", "ab..2bcdeeedcb2.", "..ab2bdeeeeedb3.", ".b..23bdeeedcb2.", "a..a.23bcccb32..", "......2bb222....", ".b...a.22......."],
                [".a...2222.......", "a.b.23bbbc22....", ".b.a3bccddcb2...", "ab.a2bdeeeddcb2.", "..ab2bcdeeeedb3.", "ab..23bceeedcb2.", "....a23bcdcb32..", "..b...22bb22....", ".......222......"]], ["beast_rust", "corrode"], True),
    "lance": ([["...cb.......", "cdd23445....", "bcdeee344455", "cdd12334....", "...cb......."], ["..cb........", "dcd23445....", "cdeedd344455", "dcd12334....", "..cb........"]], ["bone", "blood"], True),
}


def shot_sheet():
    names, rows, m, c = [], [], 13, 27
    for k, (fr, ramps, solid) in SHOTS.items():
        names.append(k)
        tools = [Tool(r, ramps, ((max(len(x) for x in r) - 1) / 2.0, (len(r) - 1) / 2.0)) for r in fr]
        for deg in fx.DIRS:
            row = []
            for i in range(3):
                px = tools[i % len(tools)].at((m, m), deg)
                row.append(fx.lined(px) if solid else px)
            rows.append(row)
    fx.sheet("shot_beasts_air", c, rows, names=names, dirs=9)


LARVA = [
    ["ghi..ghi....", ".hii.hii....", "..hi2hi4.bc.", ".23434344cdk", "1333434433do", "1223232322bn", ".b..b..b.bn."],
    ["............", "...22334.bc.", ".2343434ccdk", "hhii43433cdo", "ghhii2322bbn", ".ghi.b..b.n.", "............"],
]


def spin_sheet():
    """The larva going end over end, wings and legs flailing."""
    t = [Tool(r, ["larva", "moth_shell", "moth_wing", "bone"], (5.5, 3)) for r in LARVA]
    fx.sheet("spin_beasts_air", 23, [[fx.lined(t[a % 4 == 3].at((11, 11), a * 45)) for a in range(8)]], names=["larva"])


def lash_sheet():
    """The mark of the barbed tongue: a stab that tears out the far side."""
    c, m = 45, 22
    grow, fade = (0.4, 0.8, 1.0, 1.0, 1.0, 1.0), (0.0, 0.0, 0.15, 0.4, 0.62, 0.8)
    rows = []
    for deg in fx.DIRS:
        a = math.radians(deg)
        ca, sa = math.cos(a), math.sin(a)
        row = []
        for k in range(6):
            px = {}
            for y in range(c):
                for x in range(c):
                    u, v = (x - m) * ca + (y - m) * sa, -(x - m) * sa + (y - m) * ca
                    s = (u + 17) / 34.0
                    if not fade[k] <= s <= grow[k]:
                        continue
                    v -= 2.6 * math.sin(s * 7.0)
                    w = 2.6 * math.sin(math.pi * s ** 0.8) * (1 - 0.1 * k) + 0.4
                    barb = 0.45 < s < 0.8 and abs(abs(v) - w - (0.8 - s) * 13) < 0.9 and k in (1, 2, 3)
                    if abs(v) > w and not barb:
                        continue
                    if k > 2 and fx.dither(x, y) < (k - 2) * 0.2:
                        continue
                    px[x, y] = ("bone", 5) if barb else ("blood", 5 if abs(v) < w * 0.35 else 4 if abs(v) < w * 0.75 else 2)
            row.append(px)
        rows.append(row)
    fx.sheet("cut_beasts_air", c, rows, names=["lash"], dirs=9)


SEG = 6  # a tongue segment repeats every this many pixels along its heading


def tongue_sheet():
    """The abducting tongue: a length that tiles along its heading, and its barbed end."""
    c, m = 23, 11
    rows = []
    for deg in fx.DIRS:
        row = []
        for i in range(3):
            # a swallow of blood runs back toward the mouth
            px = {}
            for x in range(-1, SEG + 1):
                u = (x + i * 2) % SEG
                fat = u in (2, 3)
                px[x, 0] = ("blood", 0); px[x, 5] = ("blood", 0)
                px[x, 1] = ("blood", 4 if fat else 3); px[x, 2] = ("blood", 5 if fat else 4 if u in (1, 4) else 3)
                px[x, 3] = ("blood", 3 if fat else 2); px[x, 4] = ("blood", 2 if fat else 1)
            row.append(piece(lambda f, p=px: f.px.update(p), ((SEG - 1) / 2.0, 2.5)).at((m, m), deg))
        rows.append(row)
    tip = ([".cd..........", "..cde........", "0..2de.......", "33343cde.....", "4444444cdddee", "33334334ccdd.", "22223bcd.....", "0..2cd.......", "..bcd........", ".bc.........."],
           ["cd...........", ".cde.........", "0.2cde.......", "333344cde....", "44444444cddee", "33333343ccd..", "222233bcd....", "0..2bcd......", ".bcd.........", "bc..........."],
           [".............", "....cddde....", "0..2de..de...", "333434cd..d..", "44444444cdd..", "33334334cc...", "222233bc..c..", "0..2bc..cc...", "....bcccc....", "............."])
    t = [Tool(r, ["blood", "bone"], (4, 4.5)) for r in tip]
    for deg in fx.DIRS:
        rows.append([fx.lined(q.at((m, m), deg)) for q in t])
    fx.sheet("tongue_beasts", c, rows, names=["seg", "tip"], dirs=9, step=SEG)


def build_fx():
    shot_sheet()
    spin_sheet()
    lash_sheet()
    tongue_sheet()


def build(only=None):
    PACK.dress = core.BEAST_DRESS
    for kind, b, anims, tip in (("moth", Moth(), loom, (28, 34)), ("mothling", Mothling(), scuttle, (12, 8)), ("blightwing", Blightwing(), squirt, (30, 19)), ("mosquito", Mosquito(), whine, (50, 28))):
        if only is None or kind in only:
            PACK.add(kind, b.n, b.cell, anims(b), tip)
