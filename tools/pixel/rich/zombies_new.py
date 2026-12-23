"""The horde's specialists: runner, spitter, seer, ghoul and gravecaller, with the acid and the opening grave.

One family: rotten green flesh, purple growths, scraps of the dead empire's cloth and metal, and one
sickly light on each. Limbs and trunks are `mass`; heads are ASCII pieces turned with `Tool`.
"""
import math
import core, fx
from core import Fig, Tool, PACK, INK, rnd
from beasts import Piece, mass, tube, ik, line, spike, curve, skin

core.RAMPS.update({
    "zn_flesh": ["#14251f", "#27493a", "#467349", "#79a657", "#b6d47a", "#edf6b4"],
    "zn_rag":   ["#2a1119", "#54202b", "#86353a", "#b5564a", "#dc8c69", "#f3c79c"],
    "zn_robe":  ["#16111f", "#2c2438", "#473b56", "#675878", "#93839f", "#c6b9c8"],
    "zn_acid":  ["#2c3b0a", "#5f7a0c", "#a0bd18", "#d9ee3a", "#f4ff96", "#ffffee"],
    "zn_shroud": ["#1e1a20", "#40383c", "#675c56", "#918370", "#bfb091", "#e4dabb"],
    "zn_eye":   ["#2c2160", "#6d5bb4", "#ab9ce6", "#d9d1fd", "#f5f1ff", "#ffffff"],
    "zn_soul":  ["#2a0f52", "#5e25a8", "#a044e6", "#d283ff", "#f0c6ff", "#ffffff"],
    "zn_wing":  ["#1d0f33", "#38205c", "#5a3487", "#8453ae", "#b385d2", "#e2c6ee"],
})
SKIN, GROW, RAG, ACID, SOUL, SIGHT = "zn_flesh", "purple", "zn_rag", "zn_acid", "zn_soul", "zn_eye"
TAU = 2 * math.pi


def wave(t, off=0.0):
    return math.sin(TAU * (t + off))


def limb(f, a, b, l1, l2, bend, r, ramp=SKIN, dark=0):
    """A jointed arm or leg from a to b; returns the joint."""
    j = ik(a, b, l1, l2, bend)
    tube(f, [a, j, b], r, ramp, None, dark)
    return j


def claw(f, x, y, deg, n=3, L=2.6, dark=0, fan=26):
    """Talons fanned about `deg`."""
    for i in range(n):
        a = math.radians(deg + (i - (n - 1) / 2.0) * fan)
        px = line((x, y), (x + L * math.cos(a), y + L * math.sin(a)))
        for k, q in enumerate(px):
            f.dot("bone", max(1, (4 if k else 3) - dark), q)


def rags(f, x, y, L, w, t, ramp=RAG, dark=0, drop=0.35, seed=0):
    """A torn strip streaming back from (x, y)."""
    cells = {}
    for i in range(L):
        k = i / max(1.0, L - 1.0)
        mid = y + drop * i + 1.3 * k * math.sin(TAU * t - i * 0.75 + seed)
        h = w * (1.0 - 0.45 * k)
        fold = math.cos(TAU * t - i * 0.75 + seed)
        for j in range(int(math.ceil(h))):
            if k > 0.55 and (i + j + seed) % 3 == 0:
                continue
            s = 3 + (1 if fold > 0.4 else -1 if fold < -0.4 else 0) - (1 if j == int(math.ceil(h)) - 1 else 0)
            cells[round(x - i), round(mid + j)] = (ramp, max(1, min(4, s - dark)))
    f.paint(cells)


def cloth(f, rows, ramp, t=0.0, folds=2.5, torn=3, seed=0, dark=0, skew=0.0, lo=1, hi=4):
    """A robe between edges: rows is [(y, left, right), ...] from the shoulders to the hem, folds running down."""
    cells = {}
    y0, y1 = rows[0][0], rows[-1][0]
    for y in range(math.ceil(y0), int(y1) + 1):
        for (ya, la, ra), (yb, lb, rb) in zip(rows, rows[1:]):
            if ya <= y <= yb:
                k = (y - ya) / max(0.01, yb - ya)
                l, r = la + (lb - la) * k, ra + (rb - ra) * k
                break
        d = (y - y0) / max(1.0, y1 - y0)
        for x in range(math.ceil(l - 0.4), math.floor(r + 0.4) + 1):
            u = (x - l) / max(1.0, r - l)
            col = int(u * 7.99)
            if y > y1 - torn * rnd(col, seed, 4):
                continue
            a = TAU * (u * folds - 0.1 + skew * d) + 0.8 * d * math.sin(TAU * t)
            s = 2.45 + 1.25 * math.cos(a) * (0.35 + 0.65 * d) + 0.7 * (u - 0.35) - 0.6 * d
            if u < 0.1:
                s -= 0.8
            cells[x, y] = (ramp, max(lo, min(hi, round(s)) - dark))
    f.paint(cells)
    return cells


def cyst(f, x, y, r, ramp=GROW, lit=None):
    f.ball(x, y, r, r, ramp, lo=1, hi=4)
    f.dot(ramp, 5, (round(x), round(y - r * 0.45)))
    if lit:
        f.dot(lit, 4, (round(x), round(y)))


# =================================================================================================
# RUNNER: starved, almost on all fours, all reach and teeth
# =================================================================================================

RUN_SHUT = [
    "   334444     ",
    " 23444444455  ",
    "2344444444445 ",
    "12333440004405",
    " 11223#cd#400 ",
    "  1122###3440 ",
    "    1223340445",
    "    12KnKnKnK ",
    "    1gFgFgFg  ",
    "    22mKnKnK  ",
    "     1122333  ",
]
RUN_OPEN = [
    "   334444     ",
    " 23444444455  ",
    "2344444444445 ",
    "12333440004405",
    " 11223#cd#400 ",
    "  1122###3440 ",
    "    1223340445",
    "    12KnKnKnK ",
    "    1gFmFmFmF ",
    "    1gFFFF    ",
    "    22gfFF    ",
    "    122mFmFm  ",
    "     122KnKnK ",
    "      112233  ",
]


class Runner:
    n = 18

    def draw(self, hip, sho, near_f, far_f, near_h, far_h, t=0.0, arch=0.0, deg=0, mouth=0, head=(0, 0), claws=None, under=False):
        """hip and sho: ends of the spine; the four feet, near and far, fore and hind."""
        f = Fig()
        hx, hy = hip
        sx, sy = sho
        # talons reach under the wrist, so the wrist stops short of the ground
        near_f, far_f = (near_f[0], min(near_f[1], 15.4)), (far_f[0], min(far_f[1], 15.0))
        rags(f, hx - 1, hy - 1.0, 10, 4, t, drop=0.2, seed=1, dark=1)
        # far limbs, a tone down
        limb(f, (sx - 1, sy + 1), far_f, 6.4, 6.6, -1, (1.4, 1.1, 0.9), dark=1)
        claw(f, far_f[0], far_f[1], 35, dark=1)
        limb(f, (hx + 1, hy + 1), far_h, 5.4, 6.2, 1, (1.8, 1.2, 0.9), dark=1)
        self.foot(f, far_h, 1)
        # the parasite: quills standing out of the spine, blown back
        for i, (k, L, w) in enumerate(((0.1, 4.0, 2.2), (0.42, 5.4, 2.6), (0.74, 6.8, 3.0))):
            bx = hx + (sx - hx) * k
            by = hy + (sy - hy) * k - 1.4 - arch * (1 - abs(2 * k - 1))
            spike(f, (bx, by), (bx - L * 0.72 - 0.6 * wave(t, i * 0.2), by - L * 0.8), w, GROW, hi=4)
        # trunk: a deep cage of ribs hung from a bony spine, next to no belly
        mid = ((hx + sx) / 2 - 1.0, (hy + sy) / 2 - arch - 0.4)
        mass(f, [(hx, hy, 2.7, 2.5), (mid[0], mid[1], 2.4, 1.7), (sx - 1.6, sy + 0.8, 3.9, 3.7), (sx + 1.2, sy - 0.2, 2.8, 2.7)], SKIN)
        for i in range(3):
            x, y = round(sx - 4.6 + i * 2), round(sy + 0.2)
            f.dot(SKIN, 0, (x, y + 1), (x, y + 2), (x + 1, y + 3))
            f.dot(SKIN, 4, (x + 1, y), (x + 1, y + 1))
        # near hind leg
        limb(f, (hx, hy + 0.6), near_h, 5.4, 6.2, 1, (2.2, 1.35, 1.0))
        self.foot(f, near_h, 0)
        # what is left of a coat, knotted round the hips
        f.g(round(hx) - 2, round(hy) - 2, ["  34", " 223", "1223", "112 "], RAG, rim=True)
        def arm():
            limb(f, (sx - 0.8, sy + 0.8), near_f, 6.4, 6.6, -1, (1.8, 1.25, 1.0))
            claw(f, near_f[0], near_f[1], claws if claws is not None else 30, L=3.0)
        if under:
            arm()
        # head, thrust out ahead of the shoulders
        rows = RUN_OPEN if mouth else RUN_SHUT
        h = Tool(rows, [SKIN, "beast_amber", "red", "bone"], (3, 6))
        f.paint(h.at((sx + 2.0 + head[0], sy - 0.4 + head[1]), deg))
        if not under:
            arm()
        return f

    def foot(self, f, p, dark):
        x, y = round(p[0]), round(p[1])
        f.dot(SKIN, 3 - dark, (x, y), (x + 1, y))
        f.dot("bone", 4 - dark, (x + 2, y))

    def gallop(self, k):
        G = self.n - 1.4
        s = math.cos(TAU * k)                      # 1 stretched out, -1 gathered under
        hip, sho = (3.0 - 2.0 * s, 8.6 - 0.8 * wave(k)), (11.6 + 1.6 * s, 7.6 + 0.9 * wave(k))

        def foot(root, p, reach, up, fwd):
            a = TAU * p
            return (root + fwd + reach * math.cos(a), G + min(0.0, math.sin(a)) * up)
        return self.draw(hip, sho, foot(sho[0], k, 8.0, 5.0, 1.0), foot(sho[0], k + 0.12, 8.0, 5.0, 1.0),
                         foot(hip[0], k + 0.5, 7.0, 4.5, 0.0), foot(hip[0], k + 0.62, 7.0, 4.5, 0.0),
                         t=k, arch=1.4 - 1.6 * s, deg=-4 + 7 * wave(k, 0.1), mouth=s < 0)

    def anims(self):
        G = 16.6
        still = lambda t: self.draw((2.6, 9.2 + 0.3 * wave(t)), (11.2, 7.6 - 0.8 * max(0, wave(t))), (15.5, G), (11.0, G), (1.2, G), (5.0, G), t=t, arch=1.2 + 0.6 * wave(t), deg=(6, 6, -4, 2)[int(t * 4) % 4], mouth=0)
        return {
            "idle": [still(i / 4.0) for i in range(4)],
            "walk": [self.gallop(i / 8.0) for i in range(8)],
            "wind": [self.draw((2.0, 10.2), (9.0, 8.4), (6.5, G), (13.0, G), (0.0, G), (5.0, G), t=0.1, arch=1.8, deg=-8, mouth=1),
                     self.draw((1.0, 11.4), (7.0, 7.6), (4.5, -1.0), (9.0, 2.0), (-1.0, G), (5.0, G), t=0.2, arch=2.2, deg=-20, mouth=1, claws=-110)],
            "hit": [self.draw((5.0, 8.4), (14.0, 6.4), (25.0, 12.5), (27.0, 9.5), (-3.0, G), (1.0, G), t=0.5, arch=0.2, deg=-10, mouth=1, claws=-15, under=True),
                    self.draw((7.0, 8.8), (16.0, 8.4), (25.5, 15.5), (28.0, 14.0), (-1.0, G), (3.5, G), t=0.6, arch=0.0, deg=8, mouth=1, claws=40, under=True),
                    self.draw((6.0, 9.0), (14.6, 8.8), (20.0, G), (21.0, G), (0.0, G), (4.0, G), t=0.75, arch=0.8, deg=14, mouth=0)],
            "rest": [self.draw((4.5, 9.2), (13.0, 8.4), (17.6, G), (15.0, G), (1.0, G), (4.6, G), t=0.85, arch=1.4, deg=8, mouth=0),
                     self.draw((3.2, 9.2), (11.8, 8.0), (16.0, G), (12.0, G), (1.2, G), (5.0, G), t=1.0, arch=1.4, deg=4, mouth=0)],
        }


# =================================================================================================
# SPITTER: a neck like a hose, and what it carries in the bend of it
# =================================================================================================

SPIT_SHUT = [
    "   34444    ",
    "  3444445   ",
    " 234444445  ",
    " 23444444445",
    " 1233#004#0 ",
    " 122#cd#0cd ",
    " 1223##0445 ",
    "  112nKnKnKn",
    "  12gFFFFFd ",
    "  122KnKnKe ",
    "   122333   ",
]
SPIT_OPEN = [
    "   34444    ",
    "  34444455  ",
    " 23444444455",
    " 2344#004#0 ",
    " 123#cd#0cd4",
    " 1223##044Kn",
    "  112KnKnF  ",
    "  12gFFFFcd ",
    "  12gFFFcdee",
    "  122gFFFcd ",
    "   122KgFF  ",
    "    122KnKn ",
    "     112233 ",
]


class Spitter:
    n = 20
    NECK = [(9.0, 8.0), (4.0, 1.5), (6.5, -5.6), (13.0, -4.6)]

    def draw(self, d=(0, 0), feet=((5.0, 0), (10.6, 0)), neck=None, deg=6, sac=3.6, bag=(11.6, 4.0), mouth=0, t=0.0, hand=(14, 15), hand2=(15.5, 14), drip=True):
        f = Fig()
        dx, dy = d
        neck = neck or self.NECK
        ctl = [(x + dx * (0.4 + 0.6 * (i > 0)), y + dy) for i, (x, y) in enumerate(neck)]

        def at(k):
            m = 1 - k
            return tuple(m ** 3 * ctl[0][i] + 3 * m * m * k * ctl[1][i] + 3 * m * k * k * ctl[2][i] + k ** 3 * ctl[3][i] for i in (0, 1))
        pts = [at(i / 8.0) for i in range(9)]
        bx, by = 7.6 + dx, 11.6 + dy
        limb(f, (bx + 3, by - 1.6), (hand2[0] + dx, hand2[1] + dy), 3.8, 3.8, -1, (1.2, 1.0, 0.9), dark=1)
        claw(f, hand2[0] + dx, hand2[1] + dy, 60, L=2.2, dark=1)
        self.leg(f, (bx + 1.8, by + 2.0), feet[1], 1)
        # the parasite rides the back
        for x, y, r in ((3.0, 8.6, 2.5), (1.8, 12.0, 2.0)):
            cyst(f, x + dx, y + dy + 0.3 * wave(t, x), r)
        self.leg(f, (bx - 1.4, by + 2.2), feet[0], 0)
        mass(f, [(bx, by + 0.4, 4.4, 3.9), (bx + 0.9, by - 2.4, 3.6, 3.0)], SKIN)
        # rag skirt under a chain
        f.g(round(bx) - 5, round(by) + 1, [" cdcdcdcd ", " 23333443 ", " 1232334  ", "  1 23 2  "], RAG, "iron", rim=True)
        c = (bag[0] + dx, bag[1] + dy)
        tube(f, pts, (2.9, 2.5, 2.2, 2.0, 2.0, 2.0, 2.0, 2.0, 2.1), SKIN)
        # rings of the windpipe
        for i in range(1, 8):
            p, q = pts[i], pts[min(8, i + 1)]
            ux, uy = q[0] - p[0], q[1] - p[1]
            L = max(0.1, math.hypot(ux, uy))
            nx, ny = -uy / L, ux / L
            for o in (-0.9, 0.0, 0.9):
                f.dot(SKIN, 1 if o > 0 else 2, (round(p[0] + nx * o), round(p[1] + ny * o)))
        self.sac(f, c, sac, t, pts)
        # an iron collar, burst from its hasp
        p = pts[1]
        f.g(round(p[0]) - 3, round(p[1]) - 1, ["23444 ", "12h344", " 1122 "], "iron", RAG, "gold", rim=True)
        h = Tool(SPIT_OPEN if mouth else SPIT_SHUT, [SKIN, ACID, "red", "bone"], (2, 7))
        e = pts[8]
        f.paint(h.at((e[0] + 0.5, e[1] + 0.4), deg if abs(deg) > 11 else 0))
        if drip and not mouth:
            y = int(4 * (t % 1.0))
            f.dot(ACID, 4, (round(e[0] + 9), round(e[1] + 3 + y)))
            f.dot(ACID, 3, (round(e[0] + 9), round(e[1] + 2 + y)))
        limb(f, (bx + 1.0, by - 1.4), (hand[0] + dx, hand[1] + dy), 4.0, 4.0, -1, (1.5, 1.15, 1.0))
        claw(f, hand[0] + dx, hand[1] + dy, 65, L=2.6)
        return f

    def sac(self, f, c, r, t, pts):
        """The throat, let down into a pouch: skin at the jaw, thinner and brighter to its foot."""
        r = r + 0.2 * wave(t)
        chin, mid = pts[8], pts[6]
        blobs = [(c[0], c[1], r, r * 1.05)]
        for k in (0.0, 0.25, 0.5, 0.75):
            q = 1.3 + (r - 1.3) * k ** 0.8
            blobs.append((chin[0] + (c[0] - chin[0]) * k, chin[1] + 1.5 + (c[1] - chin[1] - 1.5) * k, q, q))
            blobs.append((mid[0] + (c[0] - mid[0]) * k, mid[1] + 1.0 + (c[1] - mid[1] - 1.0) * k, q * 0.9, q * 0.9))
        cells = {}
        for y in range(int(min(b[1] - b[3] for b in blobs)) - 1, int(max(b[1] + b[3] for b in blobs)) + 2):
            for x in range(int(min(b[0] - b[2] for b in blobs)) - 1, int(max(b[0] + b[2] for b in blobs)) + 2):
                e = max(1 - math.hypot((x - b[0]) / b[2], (y - b[1]) / b[3]) for b in blobs)
                if e < 0:
                    continue
                q = math.hypot(x - c[0] - r * 0.12, y - c[1] - r * 0.1) / r
                s = 5.4 - 2.9 * q - (0.9 if e < 0.22 else 0.0)
                a = math.atan2(y - c[1], x - c[0])
                if 0.45 < q < 1.0 and abs(math.sin(a * 2.0 + 0.9 + q * 1.2)) < 0.15:
                    s -= 1.4
                if s < 1.7:
                    cells[x, y] = (SKIN, 3 if e > 0.3 else 2)
                else:
                    cells[x, y] = (ACID, max(2, min(5, round(s))))
        f.paint(cells)
        f.dot(ACID, 5, (round(c[0] - r * 0.4), round(c[1] - r * 0.4)), (round(c[0] - r * 0.4) - 1, round(c[1] - r * 0.4) + 1))

    def leg(self, f, hip, foot, dark):
        G = self.n - 1.4
        b = (foot[0], G - foot[1])
        limb(f, hip, b, 3.4, 3.4, 1, (2.0, 1.4, 1.1), dark=dark)
        x, y = round(b[0]), round(b[1])
        f.dot(SKIN, 3 - dark, (x, y), (x + 1, y), (x + 2, y))
        f.dot("bone", 4 - dark, (x + 3, y))

    def anims(self):
        def step(k):
            def foot(p):
                a = TAU * p
                return (7.4 + 4.0 * math.cos(a), max(0.0, -math.sin(a)) * 2.6)
            s = wave(k)
            bob = -1 if int(k * 8) % 4 in (2, 3) else 0
            nod = 1.5 * wave(k, -0.12)
            lag = 0.9 * wave(k, -0.3)
            return self.draw(d=(0, bob), feet=(foot(k), foot(k + 0.5)), t=k, sac=3.6, bag=(11.6 + lag, 4.2 - 0.4 * bob),
                             neck=[(9.0, 8.0), (4.0 - nod * 0.4, 1.5), (6.5 + nod, -5.6 + nod * 0.3), (13.0 + nod, -4.4 + nod * 0.6)], deg=6 + 5 * wave(k, -0.2),
                             hand=(13.5 + 1.8 * s, 15), hand2=(15 - 1.8 * s, 14.4))

        def still(t):
            return self.draw(t=t, sac=3.6 + 0.4 * wave(t), neck=[(9.0, 8.0), (4.0, 1.5 + 0.4 * wave(t)), (6.5, -5.6 + 0.5 * wave(t, 0.1)), (13.0, -4.6 + 0.9 * wave(t, 0.15))], hand=(14, 15 + 0.5 * wave(t)))
        return {
            "idle": [still(i / 4.0) for i in range(4)],
            "walk": [step(i / 8.0) for i in range(8)],
            "wind": [self.draw(d=(-1, 0), sac=4.5, bag=(11.0, 3.4), neck=[(9.0, 8.0), (3.0, 1.5), (3.8, -7.0), (10.5, -6.8)], deg=-2, t=0.1, hand=(13, 14), hand2=(15, 13), drip=False),
                     self.draw(d=(-1, 0), sac=5.4, bag=(11.0, 2.8), neck=[(9.0, 8.0), (1.8, 2.0), (1.6, -7.4), (8.0, -8.2)], deg=-12, t=0.2, hand=(13, 14), hand2=(15, 13), drip=False),
                     self.draw(d=(-2, 0), sac=6.3, bag=(11.0, 2.2), neck=[(9.0, 8.0), (0.0, 3.0), (-1.0, -7.0), (5.6, -9.4)], deg=-22, t=0.3, hand=(13, 14), hand2=(15.5, 13), drip=False)],
            "hit": [self.draw(d=(2, 0), feet=((4, 0), (13, 0)), sac=3.0, bag=(14.6, 4.4), neck=[(9.0, 8.0), (8.6, -1.0), (15.0, -3.6), (20.0, 0.6)], deg=6, mouth=1, t=0.5, hand=(6, 13), hand2=(9, 13)),
                    self.draw(d=(3, 1), feet=((4, 0), (14, 0)), sac=2.2, bag=(14.6, 4.6), neck=[(9.0, 8.0), (11.5, 1.0), (16.0, -0.6), (21.5, 3.6)], deg=16, mouth=1, t=0.6, hand=(4, 12), hand2=(7, 13)),
                    self.draw(d=(2, 1), feet=((4, 0), (13, 0)), sac=1.9, bag=(13.6, 5.8), neck=[(9.0, 8.0), (11.0, 2.0), (14.5, 1.4), (18.5, 6.0)], deg=30, t=0.7, hand=(8, 15), hand2=(10, 14))],
            "rest": [self.draw(d=(1, 1), feet=((5, 0), (12, 0)), sac=2.4, bag=(12.4, 4.4), neck=[(9.0, 8.0), (8.5, 1.0), (11.5, -2.2), (16.6, 0.6)], deg=20, t=0.8, hand=(12, 15), hand2=(14, 14)),
                     self.draw(sac=3.0, neck=[(9.0, 8.0), (5.0, 1.5), (8.0, -4.6), (14.0, -3.0)], deg=12, t=1.0)],
        }


# =================================================================================================
# SEER: the skull has opened like a pod, and what grew in it looks out
# =================================================================================================

class Seer:
    n = 22

    def draw(self, d=(0, 0), eye=(14.0, 2.4), look=(0, 0), wide=1.0, t=0.0, feet=((6.0, 0), (11.0, 0)), hand=(17.0, 14.5), hand2=(19.0, 12.5), sway=0.0, blink=0):
        f = Fig()
        dx, dy = d
        G = self.n - 1
        for i, (x, up) in enumerate(feet):
            f.g(round(x), round(G - 1 - up), [" 334 ", "13344"] if i == 0 else [" 223 ", "12233"], SKIN, rim=True)
        sx, sy = 8.4 + dx, 9.4 + dy
        ex, ey = eye[0] + dx, eye[1] + dy
        self.arm(f, (sx + 3, sy + 1.6), (hand2[0] + dx, hand2[1] + dy), 1)
        # a winding sheet: a hunch, then a long bell to the ground
        cloth(f, [(sy - 2, sx - 3.0, sx + 3.0), (sy, sx - 5.4, sx + 4.6), (sy + 3, sx - 6.0, sx + 4.6), (sy + 7, sx - 5.6 + sway * 0.4, sx + 4.6 + sway * 0.3), (G - 1, sx - 7.6 + sway, sx + 6.6 + sway * 0.7)],
              "zn_shroud", t, folds=2.0, torn=3.0, seed=3, lo=1, hi=4)
        # one cord round it, the end hanging
        for i in range(11):
            q = (round(sx - 5 + i), round(sy + 5 + (i > 6)))
            if f.px.get(q, ("",))[0] == "zn_shroud":
                f.dot(RAG, 2 if i % 3 == 0 else 3, q)
        for x, y, r in ((-4.6, 0.0, 2.2), (-6.0, 3.6, 1.7)):
            cyst(f, sx + x, sy + y, r)
        # the neck has become a stalk
        tube(f, [(sx + 0.5, sy - 0.5), (sx + 1.0, sy - 4.0), (ex - 3.5, ey + 1.5)], (2.4, 1.9, 2.2), GROW)
        # the mouth has opened past its hinge: skull above, jaw below, the eye between them
        R = 4.9
        out = lambda x, y: math.hypot(x - ex, y - ey) > R + 1.4
        up = 0.9 * wide
        mass(f, [(ex - 4.6, ey - 2.6 - up, 5.0, 5.2), (ex - 1.6, ey - 5.6 - up, 5.2, 4.4), (ex + 1.8, ey - 6.0 - up, 3.6, 3.0)], SKIN, clip=out)
        x, y = round(ex), round(ey - 7.4 - up)
        f.g(x - 1, y, ["##4##", "##4##", "0445#"], SKIN)
        f.dot(SKIN, 1, (x - 6, y + 2), (x - 5, y + 3), (x - 5, y + 4), (x - 6, y + 5))
        # the hinge and the jaw
        dn = 0.7 * wide
        jaw = [(ex + r * math.cos(math.radians(a)), ey + dn + r * math.sin(math.radians(a))) for a, r in ((165, 7.0), (130, 7.6), (90, 7.8), (52, 7.6))]
        tube(f, jaw, (1.8, 1.8, 1.6, 1.5), SKIN)
        # gums, and the teeth along both lips
        for a in range(0, 360, 6):
            b = math.radians(a)
            lip = -up if 160 < a < 335 else dn if 25 < a <= 160 else None
            if lip is None:
                continue
            f.dot("red", 1 if a % 60 else 2, (round(ex + (R + 0.8) * math.cos(b)), round(ey + lip * 0.6 + (R + 0.8) * math.sin(b))))
        for a in (40, 66, 92, 118, 196, 222, 248, 274, 300, 324):
            b = math.radians(a)
            q = 0.6 * (-up if a > 160 else dn)
            for r in (R + 0.9, R):
                f.dot("bone", 5 if r > R else 4, (round(ex + r * math.cos(b)), round(ey + q + r * math.sin(b))))
        self.eye(f, ex, ey, look, blink, t)
        self.arm(f, (sx + 0.6, sy + 2.6), (hand[0] + dx, hand[1] + dy), 0)
        return f

    def eye(self, f, x, y, look, blink, t):
        R = 4.9
        cells = {}
        ix, iy = x + 1.5 + look[0], y + 0.2 + look[1]
        for yy in range(int(y - R - 1), int(y + R + 2)):
            for xx in range(int(x - R - 1), int(x + R + 2)):
                u, v = (xx - x) / R, (yy - y) / R
                q = u * u + v * v
                if q > 1.0:
                    continue
                s = 4.7 - 1.7 * max(0.0, v) - 1.3 * max(0.0, q - 0.45) - 0.5 * max(0.0, -u)
                c = (SIGHT, max(2, min(5, round(s))))
                r = math.hypot(xx - ix, yy - iy)
                if r <= 2.9:
                    c = (SOUL, 1 if r > 2.3 else 3 if yy > iy else 2)
                    if abs(xx - ix) < 0.8 and abs(yy - iy) < 2.1:
                        c = INK
                if blink and v < -0.1 + 0.6 * (blink - 1):
                    c = (GROW, 3 if v < -0.5 else 2)
                cells[xx, yy] = c
        f.paint(cells)
        if not blink:
            f.ink(core.WHITE, (round(ix - 1.4), round(iy - 1.6)), (round(ix - 0.4), round(iy - 1.6)))
        f.dot(SOUL, 3, (round(x - 4), round(y + 1)), (round(x - 3), round(y + 2)), (round(x - 4), round(y - 1)))

    def arm(self, f, a, b, dark):
        """A thin bare arm out of a torn cuff."""
        j = limb(f, a, b, 4.6, 5.0, -1, (1.4, 1.1, 0.95), dark=dark)
        claw(f, b[0], b[1], math.degrees(math.atan2(b[1] - j[1], b[0] - j[0])) + 25, L=2.6, dark=dark, fan=30)
        tube(f, [a, (a[0] + (j[0] - a[0]) * 0.7, a[1] + (j[1] - a[1]) * 0.7)], (1.6, 1.7), "zn_shroud", None, 1)

    def anims(self):
        X, Y = 14.0, 2.4

        def step(k):
            def foot(p):
                a = TAU * p
                return (7.6 + 3.8 * math.cos(a), max(0.0, -math.sin(a)) * 1.8)
            b = -1 if int(k * 8) % 4 in (2, 3) else 0
            return self.draw(d=(0, b), feet=(foot(k), foot(k + 0.5)), t=k, sway=1.3 * wave(k, 0.1), eye=(X + 1.3 * wave(k, -0.1), Y + 0.9 * math.cos(2 * TAU * k)),
                             hand=(17 + 0.9 * wave(k), 14.5), hand2=(19 - 0.9 * wave(k), 12.5))
        looks = ((0, 0), (0.6, 0.8), (0.4, -0.8), (-1.4, 0.0), (-1.0, 0.6), (0, 0))
        return {
            "idle": [self.draw(t=i / 6.0, eye=(X + 0.9 * wave(i / 6.0), Y + 0.8 * wave(i / 6.0, 0.25)), look=looks[i], wide=1 + 0.5 * wave(i / 6.0), hand=(17, 14.5 + 0.6 * wave(i / 6.0))) for i in range(6)],
            "walk": [step(i / 8.0) for i in range(8)],
            "wind": [self.draw(d=(-1, 0), eye=(12.6, 1.6), wide=1.6, t=0.1, hand=(17, 10), hand2=(18, 13)),
                     self.draw(d=(-1, 0), eye=(11.4, 1.0), wide=2.4, t=0.2, hand=(19.0, 5.0), hand2=(17.5, 13.5), look=(0.8, 0.4))],
            "hit": [self.draw(d=(1, 0), feet=((5, 0), (12, 0)), eye=(14.6, 1.8), wide=1.6, t=0.4, hand=(22.0, 8.0), hand2=(17, 14), look=(1, 0.6)),
                    self.draw(d=(2, 0), feet=((5, 0), (13, 0)), eye=(15.6, 2.8), wide=0.8, t=0.6, hand=(22.0, 13.0), hand2=(16, 15), look=(1, 1)),
                    self.draw(d=(2, 1), feet=((5, 0), (13, 0)), eye=(15.0, 3.2), wide=0.8, t=0.8, hand=(18.5, 16.5), hand2=(16, 15), look=(0.8, 1.2))],
            "rest": [self.draw(d=(1, 0), eye=(14.4, 2.8), wide=0.7, t=0.9, hand=(18, 15), blink=2), self.draw(t=1.0)],
        }


# =================================================================================================
# GHOUL: half a carcass, carried by wings that are not its own
# =================================================================================================

GHOUL_SHUT = [
    "   2334mn   ",
    "  2344mnnn  ",
    " 23443nnnnn ",
    " 2344mnnnnnn",
    " 1234l##nn# ",
    " 1231k#cmc# ",
    " 122mnkkK#n ",
    "  12lmnnlmk ",
    "   KnKnKnK  ",
    "   gFgFgFg  ",
    "   KmKnKnK  ",
    "    klmmm   ",
]
GHOUL_OPEN = GHOUL_SHUT[:8] + [
    "   KnKnKnK  ",
    "  1gFmFmFm  ",
    "  1gFFFF    ",
    "  12gfFF    ",
    "  1kKmFmFm  ",
    "   kKnKnKn  ",
    "    klmmm   ",
]


class Ghoul:
    n = 24
    BEAT = [(64, 1.0), (52, 1.0), (22, 1.0), (-14, 0.98), (-42, 0.9), (-30, 0.66), (6, 0.56), (42, 0.72)]

    def draw(self, k=0.0, d=(0, 0), lean=0.0, mouth=0, hand=(20, 14), hand2=(22, 12), claws=40, wing=None, legs=0.0, deg=None):
        f = Fig()
        x = (k % 1.0) * 8
        i = int(x)
        a, b = self.BEAT[i % 8], self.BEAT[(i + 1) % 8]
        lift, spread = wing or (a[0] + (b[0] - a[0]) * (x - i), a[1] + (b[1] - a[1]) * (x - i))
        dx, dy = d[0], d[1] + (1 if lift > 40 else -1 if lift < -10 else 0)
        sx, sy = 13 + dx, 9.0 + dy
        hx, hy = 8.8 + dx - lean * 0.06, 15.6 + dy - lean * 0.06
        # far wing
        skin(f, (sx - 1, sy - 1), lift * 0.9 + 8, spread, 20.0, "zn_wing", GROW, (sx - 2, sy + 4), 1, lean=-34, torn=5)
        # legs that no longer do anything, trailing
        s = wave(k, 0.3)
        for o, dark in ((1.6, 1), (-0.6, 0)):
            kn = (hx + o + 0.6 - legs * 1.6 + s * 0.4, hy + 5.0 - legs)
            an = (hx + o - 2.4 - legs * 2.6 - s * 1.0, hy + 9.4 - legs * 2.2)
            tube(f, [(hx + o, hy), kn, an], (2.1, 1.3, 1.0), SKIN, None, dark)
            f.dot(SKIN, 3 - dark, (round(an[0]), round(an[1] + 1)), (round(an[0] + 1), round(an[1] + 2)))
            f.dot("bone", 4 - dark, (round(an[0] + 1), round(an[1] + 3)))
        # far arm
        limb(f, (sx + 1.6, sy + 2.6), (hand2[0] + dx, hand2[1] + dy), 5.0, 5.2, -1, (1.6, 1.2, 1.0), dark=1)
        claw(f, hand2[0] + dx, hand2[1] + dy, claws, L=3.4, dark=1, fan=30)
        # near wing
        root = (sx - 3, sy - 0.5)
        skin(f, root, lift, spread, 23.0, "zn_wing", GROW, (sx - 5, sy + 6), 0, torn=11)
        # trunk: an open cage of ribs, then nothing but spine, then hips
        tube(f, [(sx - 2, sy + 3), (hx, hy)], (1.3, 1.4), "bone", None, 1)
        mass(f, [(hx, hy, 2.7, 2.4)], SKIN)
        mass(f, [(sx - 0.2, sy + 2.6, 4.3, 4.6), (sx + 1.6, sy - 0.8, 3.0, 2.8)], SKIN)
        for y in range(5):
            for x in range(6 - (y == 4)):
                f.dot("red", 0 if (x + y) % 3 else 1, (round(sx - 2 + x), round(sy + 1 + y)))
        for r in range(3):
            y = round(sy + 1 + r * 2)
            f.dot("bone", 4, *[(round(sx - 2 + j), y) for j in range(3)])
            f.dot("bone", 3, *[(round(sx + 1 + j), y + 1) for j in range(3 - (r == 2))])
        # a rag of banner still knotted at the hips
        rags(f, hx + 2, hy - 1, 7, 4, k, drop=0.9, seed=2)
        cyst(f, sx - 3.6, sy - 1.0, 2.3)
        cyst(f, sx - 4.6, sy + 2.2, 1.5)
        h = Tool(GHOUL_OPEN if mouth else GHOUL_SHUT, [SKIN, "beast_amber", "red", "bone"], (2, 8))
        f.paint(h.at((sx + 3.0, sy - 2.2), 0 if deg is None or abs(deg) < 7 else deg))
        # near arm, claws out ahead
        limb(f, (sx - 0.6, sy + 1.4), (hand[0] + dx, hand[1] + dy), 5.6, 6.0, -1, (1.7, 1.25, 1.0))
        claw(f, hand[0] + dx, hand[1] + dy, claws, L=3.8, fan=30)
        return f

    def anims(self):
        fly = lambda k, **kw: self.draw(k, hand=(19.5 + 0.6 * wave(k), 16.5 + 0.8 * wave(k, 0.2)), hand2=(21.5 + 0.6 * wave(k, 0.1), 13 + 0.8 * wave(k, 0.3)), **kw)
        return {
            "idle": [fly(i / 8.0) for i in range(8)],
            "walk": [fly(i / 8.0, d=(1, 0), lean=14, legs=1.0) for i in range(8)],
            "wind": [self.draw(0.0, d=(-1, -1), mouth=1, hand=(15, 1), hand2=(20, 0), claws=-60, wing=(60, 1.0), deg=-8),
                     self.draw(0.0, d=(-2, -3), mouth=1, hand=(11, -3), hand2=(17, -3), claws=-100, wing=(72, 1.0), deg=-16)],
            "hit": [self.draw(0.3, d=(2, 0), mouth=1, hand=(24, 9.5), hand2=(26, 7), claws=5, wing=(20, 1.0), legs=1.2, deg=4),
                    self.draw(0.5, d=(4, 3), mouth=1, hand=(21, 14), hand2=(23, 12), claws=70, wing=(-30, 0.95), legs=1.6, deg=16),
                    self.draw(0.5, d=(4, 3), hand=(16, 18), hand2=(19, 17), claws=115, wing=(-42, 0.9), legs=1.2, deg=14)],
            "rest": [self.draw(0.6, d=(2, 1), hand=(17, 17), hand2=(20, 15), claws=80, wing=(-20, 0.7), legs=0.6, deg=8),
                     self.draw(0.8, d=(1, 0), hand=(19, 15.5), hand2=(21, 13.5), claws=50, wing=(26, 0.65))],
        }


# =================================================================================================
# CALLER: the last priest, with a crown of corpse candles and a crook of bone
# =================================================================================================

CALL_HEAD = [
    " 23333444 ",
    " 234444445",
    " 1233443444",
    " 10###4###0",
    " 12#cd4#cd ",
    "  12##4##4 ",
    "  1224##40 ",
    "   nKnKn  ",
]
CALL_JAW = ["  1nKnKn ", "   12334 ", "    123  "]


#: the crook, upright: its hook opens forward, over a caged light
CROOK_H = 27


def crook(f, hand, deg, glow, t):
    """A staff made of a spine, its top bent over into a hook; the hand holds it 13 from the foot."""
    c = Fig()
    for i in range(CROOK_H):
        y = 13 - i
        w = i % 3
        c.dot("bone", (3, 4, 2)[w], (0, y))
        c.dot("bone", (2, 3, 1)[w], (1, y))
        if w == 1:
            c.dot("bone", 3, (-1, y)); c.dot("bone", 2, (2, y))
    top = 13 - CROOK_H
    curve(c, [(0.5, top + 1), (-1.5, top - 9), (6.0, top - 6.5)], 4.4)
    curve(c, [(5.0, top - 6.4), (9.5, top - 5.0), (7.4, top + 0.4)], 3.4)
    # the parasite has climbed it
    for y, s in ((top + 3, 1), (top + 8, -1)):
        c.ball(0.5 + s, y, 1.6, 1.6, GROW)
    a = math.radians(deg)
    ca, sa = math.cos(a), math.sin(a)
    f.paint(Piece(c.px, (0, 0)).at(hand, deg))
    # the light in the hook
    lx, ly = 3.9, top - 1.4
    q = (hand[0] + lx * ca - ly * sa, hand[1] + lx * sa + ly * ca)
    r = 1.5 + 0.55 * glow + 0.2 * wave(t)
    f.ball(q[0], q[1], r, r, SOUL, lo=3, hi=5)
    f.dot(SOUL, 5, (round(q[0]), round(q[1])))
    if glow:
        n = 6
        for i in range(n):
            b = TAU * (i / float(n) + t * 0.5)
            for j in range(1, 1 + glow):
                f.dot(SOUL, 5 - j, (round(q[0] + (r + 0.8 + j) * math.cos(b)), round(q[1] + (r + 0.8 + j) * math.sin(b))))
    return q


class Caller:
    n = 24

    def draw(self, d=(0, 0), hand=(20.5, 10.0), deg=0, glow=0, t=0.0, feet=((6.0, 0), (11.0, 0)), hand2=(7.5, 17.5), sway=0.0, mouth=0, nod=(0, 0), burst=0):
        f = Fig()
        dx, dy = d
        G = self.n - 1
        for i, (x, up) in enumerate(feet):
            f.g(round(x), round(G - 1 - up), [" 334 ", "13344"] if i == 0 else [" 223 ", "12233"], SKIN, rim=True)
        sx, sy = 9.0 + dx, 6.6 + dy
        H = (hand[0] + dx, hand[1] + dy)
        # the cope trails behind to the floor
        cloth(f, [(sy, sx - 4, sx + 1), (sy + 6, sx - 5.4 + sway * 0.4, sx), (G - 1, sx - 9 + sway * 1.4, sx - 1 + sway)], RAG, t, folds=1.4, torn=4, seed=8, dark=1)
        self.arm(f, (sx + 2.6, sy + 1.2), H, 1)
        # a tall narrow robe
        cloth(f, [(sy, sx - 3, sx + 3.6), (sy + 4, sx - 3.4, sx + 3.2), (sy + 9, sx - 3.6 + sway * 0.4, sx + 3.8 + sway * 0.3), (G - 1, sx - 5.2 + sway, sx + 5.4 + sway * 0.8)], "zn_robe", t, folds=2.0, torn=2.4, seed=5)
        # its stole
        for y in range(round(sy + 3), G - 2):
            k = (y - sy) / (G - sy)
            x = round(sx + 1.6 + 1.2 * k + sway * k * 0.8)
            last = y >= G - 4
            f.dot("gold" if last else "bone", 3 if last or y % 4 else 2, (x, y))
            f.dot("gold" if last else "bone", 4 if last or y % 4 else 2, (x + 1, y))
        # ribs for a collar, fanned behind the head
        for a, L in ((196, 8.6), (232, 11.6)):
            a = math.radians(a)
            bx, by = sx - 2.4, sy + 1.4
            m = (bx + L * 0.62 * math.cos(a - 0.3), by + L * 0.62 * math.sin(a - 0.3))
            tube(f, [(bx, by), m, (bx + L * math.cos(a + 0.2), by + L * math.sin(a + 0.2))], (1.5, 1.3, 0.7), "bone")
        mass(f, [(sx - 1.8, sy + 1.4, 3.4, 2.9), (sx + 2.2, sy + 1.2, 2.6, 2.4)], RAG)
        f.dot("gold", 3, *[(round(sx - 4 + j), round(sy + 3 + (1 if 1 < j < 7 else 0))) for j in range(9) if j % 2])
        hx, hy = round(sx - 2 + nod[0]), round(sy - 9 + nod[1])
        jaw = 1 + (2 if mouth else 0)
        # the parasite hangs from the jaw like a beard
        for i, (x, L) in enumerate(((3.4, 4.6), (8.0, 4.4), (5.8, 7.2))):
            w = wave(t, i * 0.21)
            y = hy + 8 + jaw
            tube(f, [(hx + x, y), (hx + x + 0.7 + w * 0.6, y + L * 0.5), (hx + x - 0.2 + w * 1.3, y + L)], (1.2, 1.0, 0.6), GROW, None, 0 if i == 2 else 1)
        f.g(hx, hy + 7 + jaw, CALL_JAW, SKIN, SOUL, "red", "bone", rim=True)
        if mouth:
            f.g(hx, hy + 8, ["  1gFFFg", "  1gFFF "], SKIN, SOUL, "red", "bone")
        f.g(hx, hy, CALL_HEAD, SKIN, SOUL, "red", "bone", rim=True)
        self.crown(f, hx, hy, t, glow)
        crook(f, H, deg, glow, t)
        X, Y = round(H[0]), round(H[1])
        f.dot(SKIN, 4, (X, Y), (X + 1, Y)); f.dot(SKIN, 3, (X - 1, Y), (X, Y + 1), (X + 1, Y + 1), (X - 1, Y + 1)); f.dot(SKIN, 0, (X - 1, Y + 2), (X, Y + 2), (X + 1, Y + 2), (X + 2, Y + 1), (X + 2, Y))
        self.arm(f, (sx - 0.6, sy + 2.4), (hand2[0] + dx, hand2[1] + dy), 0)
        if burst:
            self.strike(f, H, deg, burst, t)
        return f

    def crown(self, f, x, y, t, glow):
        """A band of old gold and three candles set in the skull, burning violet."""
        for i, (cx, h) in enumerate(((1, 3), (4, 5), (7, 3))):
            up = y - 1
            for j in range(h):
                f.paint({(x + cx, up - j): ("bone", 3), (x + cx + 1, up - j): ("bone", 4)})
            f.dot("bone", 2, (x + cx + (i % 2), up - h + 2))
            top = up - h
            tall = 2 + (int(t * 8 + i * 3) % 3 == 0) + (1 if glow > 1 else 0)
            f.dot(SOUL, 4, (x + cx, top)); f.dot(SOUL, 5, (x + cx + 1, top))
            for j in range(1, tall):
                f.dot(SOUL, 4 if j == 1 else 3, (x + cx + ((j + int(t * 8)) % 2 if j > 1 else 1), top - j))
        f.g(x + 1, y, ["22334445"], "gold", rim=True)

    def arm(self, f, a, b, dark):
        w = (a[0] + (b[0] - a[0]) * 0.5, a[1] + (b[1] - a[1]) * 0.5 + 0.9)
        tube(f, [w, b], (1.0, 0.95), SKIN, None, dark)
        if not dark:
            claw(f, b[0], b[1], math.degrees(math.atan2(b[1] - w[1], b[0] - w[0])) + 5, L=2.8, fan=28)
        tube(f, [a, w], (1.4, 2.0), RAG, None, dark)

    def strike(self, f, H, deg, k, t):
        """Light thrown out where the crook's foot meets the ground."""
        a = math.radians(deg)
        x, y = H[0] - 13 * math.sin(a), H[1] + 13 * math.cos(a)
        y = min(y, self.n - 1)
        for i in range(11):
            b = math.pi + math.pi * i / 10.0
            r0, r1 = ((1, 5), (4, 8), (6, 8))[k - 1]
            r1 -= (i % 2) * 2
            for j in range(r0, r1 + 1):
                f.dot(SOUL, 5 if j < r0 + 2 and k < 3 else 4 if j < r1 else 3, (round(x + j * math.cos(b) * 1.25), round(y + j * math.sin(b) * 0.7)))

    def anims(self):
        def step(k):
            def foot(p):
                a = TAU * p
                return (8.0 + 4.0 * math.cos(a), max(0.0, -math.sin(a)) * 2.0)
            b = -1 if int(k * 8) % 4 in (2, 3) else 0
            # the crook is planted, passed, and lifted on again
            u = wave(k)
            return self.draw(d=(0, b), feet=(foot(k), foot(k + 0.5)), t=k, sway=1.1 * wave(k, 0.1), hand=(20.5 + 1.0 * u, 9.8 - max(0, wave(k, 0.25)) * 1.6 - b), deg=5 * u, hand2=(8.0 - 2.4 * u, 17.2))
        A = lambda **k: self.draw(feet=((5, 0), (13, 0)), **k)
        return {
            "idle": [self.draw(t=i / 4.0, hand2=(7.5, 17.5 + 0.5 * wave(i / 4.0)), d=(0, 1 if i in (1, 2) else 0), hand=(20.5, 10.0 - (1 if i in (1, 2) else 0))) for i in range(4)],
            "walk": [step(i / 8.0) for i in range(8)],
            "wind": [self.draw(d=(-1, 0), hand=(20.0, 7.0), deg=-4, glow=1, t=0.1, hand2=(13, 15), mouth=1),
                     self.draw(d=(-1, -1), hand=(19.0, 3.0), deg=-8, glow=2, t=0.2, hand2=(16, 11), mouth=1),
                     self.draw(d=(-1, -1), hand=(18.0, 0.5), deg=-12, glow=3, t=0.35, hand2=(17, 8), mouth=1, sway=-1)],
            "hit": [A(d=(1, 1), hand=(21.5, 9.0), glow=3, t=0.5, hand2=(16, 14), mouth=1, burst=1, sway=1),
                    A(d=(1, 1), hand=(21.5, 9.0), glow=3, t=0.6, hand2=(16, 15), mouth=1, burst=2, sway=1.4),
                    A(d=(1, 1), hand=(21.5, 9.0), glow=2, t=0.75, hand2=(14, 16), burst=3, sway=0.6)],
            "rest": [self.draw(d=(1, 0), hand=(20.5, 10.0), glow=1, t=0.9, hand2=(11, 17)), self.draw(t=1.0)],
        }


# =================================================================================================
# EFFECTS
# =================================================================================================

def spit_sheet():
    """A gob that wobbles as it tumbles, dragging two drops round it."""
    row, c, m = [], 19, 9
    for k in range(8):
        t = k / 8.0
        a = TAU * t
        lobes = [(0.0, 0.0, 4.0), (2.4 * math.cos(a), 2.4 * math.sin(a), 2.9), (2.8 * math.cos(a + 2.5), 2.8 * math.sin(a + 2.5), 2.2)]
        px = {}
        for y in range(c):
            for x in range(c):
                q = max(1 - math.hypot(x - m - lx, y - m - ly) / r for lx, ly, r in lobes)
                if q > 0:
                    lit = -0.10 * (x - m) - 0.22 * (y - m)
                    px[x, y] = (ACID, max(1, min(5, round(2.2 + 1.9 * q + lit))))
        px[m - 1, m - 2] = px[m - 2, m - 1] = (ACID, 5)
        for q, b in ((7.0, a + 3.6), (6.0, a + 1.4)):
            x, y = round(m + q * math.cos(b)), round(m + q * math.sin(b))
            px[x, y] = (ACID, 4)
            px.setdefault((x + 1, y), (ACID, 3))
        row.append(fx.lined(px))
    fx.sheet("spit_zombies", c, [row], names=["acid"])


def patchy(x, y):
    """Scatter in clumps of two pixels, for things that eat away instead of fading."""
    return 0.7 * rnd(x // 2, y // 2, 31) + 0.3 * rnd(x, y, 32)


def splash_sheet():
    """The gob bursting: tongues thrown up and out, their tips breaking off as drops, then a pool that
    eats itself away."""
    c, m, g, row = 37, 18, 23, []
    tongues = [(-172, 11, 3.0), (-147, 14, 3.4), (-118, 13, 3.2), (-90, 16, 3.8), (-61, 12, 3.2), (-34, 15, 3.4), (-9, 11, 3.0)]
    for k in range(8):
        f = Fig()
        rx, ry = (3.5, 6.5, 9, 10.5, 11, 11, 10.5, 10)[k], (2, 2.8, 3.6, 4.2, 4.4, 4.4, 4.2, 4.0)[k]
        gone = (0, 0, 0, 0, 0.12, 0.34, 0.58, 0.8)[k]
        for y in range(g - 7, g + 8):
            for x in range(m - 15, m + 16):
                u, v = (x - m) / rx, (y - g) / ry
                q = math.hypot(u, v) / (1.0 + 0.13 * math.sin(5 * math.atan2(v, u) + 1))
                if q <= 1 and patchy(x, y) > gone * (0.65 + 0.5 * q):
                    s = 3.5 - 0.22 * k - (1.0 if q > 0.78 and v > 0 else 0) + (1.0 if v < -0.3 and q > 0.55 and k < 5 else 0)
                    f.put(x, y, ACID, max(1, min(5, round(s))))
        out, back = (0.45, 0.85, 1.0, 1.05, 1.0, 0, 0, 0)[k], (0.0, 0.0, 0.2, 0.55, 0.8, 1, 1, 1)[k]
        for i, (deg, L, w) in enumerate(tongues):
            b = math.radians(deg)
            sag = (0, 0, 1.0, 3.5, 8.0, 0, 0, 0)[k]
            at = lambda q: (m + (2 + L * q) * math.cos(b), g - 1 + (2 + L * q) * math.sin(b) * 0.95 + sag * q * q)
            if k > 4:
                continue
            if back < 0.5:
                # the tongue itself, thick at the foot
                spike(f, at(back), at(out), w, ACID, rim=False)
            x, y = at(out)
            r = (0, 1.2, 1.6, 1.5, 1.1)[k]
            if r and y < g + 3:
                f.ball(x, y, r, r, ACID, lo=3, hi=5, rim=False)
        row.append(fx.lined(f.px) if k < 5 else dict(f.px))
    fx.sheet("splash_zombies", c, [row], names=["acid"])


def grave_sheet():
    """The floor breaks, violet light stands up out of it, and two dead arms haul on the edges. The hole's
    middle is 8 pixels under the cell's middle, where the feet of what climbs out of it go."""
    c, m, g, row = 40, 20, 28, []
    rim = [1.0 + 0.16 * math.sin(3 * a + 0.7) + 0.13 * math.sin(7 * a + 2.0) + 0.08 * (rnd(i, 5, 9) - 0.5) for i, a in enumerate([TAU * j / 48 for j in range(48)])]
    size = (0.25, 0.6, 0.9, 1.0, 1.0, 1.0, 1.0, 0.92, 0.7, 0.35)
    light = (3, 9, 17, 21, 22, 21, 17, 10, 4, 0)
    #: how far each hand is up out of the ground, and how far it has fallen outward onto the rim
    left = ((0, 0), (0, 0), (0, 0), (6, 0), (11, 0), (12, 0.35), (8, 1), (6, 1), (3, 1), (0, 0))
    right = ((0, 0), (0, 0), (0, 0), (0, 0), (6, 0), (12, 0), (12, 0.5), (7, 1), (4, 1), (0, 0))
    for k in range(10):
        z = size[k]
        f = Fig()
        rx, ry = 8.6 * z, 4.0 * z

        def edge(x, y):
            u, v = (x - m) / max(0.5, rx), (y - g) / max(0.5, ry)
            return math.hypot(u, v) / rim[int(math.atan2(v, u) / TAU * 48) % 48]
        # cracks running out from it
        for i, deg in enumerate((8, 47, 96, 140, 187, 214, 322)):
            L = (2, 4, 5, 6, 6, 6, 6, 5, 4, 3)[k] * (0.7 + 0.5 * rnd(i, 3))
            x, y, b = m + rx * math.cos(math.radians(deg)), g + ry * math.sin(math.radians(deg)), math.radians(deg)
            for j in range(int(L)):
                x += math.cos(b + 0.7 * math.sin(j * 1.9 + i)); y += 0.55 * math.sin(b + 0.7 * math.sin(j * 1.9 + i))
                f.dot(SOUL, max(1, (4 if 1 <= k <= 6 else 2) - j // 3), (round(x), round(y)))
        # slabs of the floor tipped up round the edge
        for i in range(11):
            a = TAU * (i + 0.3) / 11
            x, y = m + (rx + 1.6) * math.cos(a), g + (ry + 1.2) * math.sin(a)
            w = 1 + int(2.4 * rnd(i, 8) * min(1.0, z + 0.2))
            if k == 0:
                continue
            h = 1 + int(2.0 * rnd(i, 4) + 0.6) if k < 9 else 1
            for yy in range(h + 1):
                for xx in range(-w, w + 1):
                    f.put(round(x) + xx, round(y) - yy, "stone", 3 if yy == h else 1 if yy == 0 else 2)
        # the hole
        for y in range(g - 8, g + 9):
            for x in range(m - 15, m + 16):
                q = edge(x, y)
                if q <= 1:
                    deep = (y - (g - ry)) / max(1.0, 2 * ry)
                    f.put(x, y, SOUL, (1 if q > 0.8 else 2 + round(2.6 * deep)) if k < 8 else 1)
        # the light, in shafts, torn at the top
        for i, (dx, h, w, lean) in enumerate(((-6.4, 0.5, 2.4, -2.0), (6.2, 0.55, 2.4, 2.0), (-3.4, 0.8, 3.2, -1.0), (3.2, 0.74, 3.2, 1.2), (0.0, 1.0, 4.4, 0.0))):
            top = light[k] * h * (0.86 + 0.14 * math.sin(k * 2.1 + i * 1.7))
            if top < 2:
                continue
            for j in range(int(top) + 1):
                v = j / top
                half = w / 2 * (1 - v) ** 0.7 * min(1.0, z)
                y = round(g + 0.4 * ry - j)
                for x in range(math.ceil(m + dx * z + lean * v - half), math.floor(m + dx * z + lean * v + half) + 1):
                    e = abs(x - m - dx * z - lean * v) / max(0.5, half)
                    s = 5 if v < 0.3 and e < 0.7 else 4 if v < 0.62 and e < 0.8 else 3 if v < 0.86 else 2
                    if f.px.get((x, y), ("", 0))[0] != SOUL or f.px[x, y][1] < s or edge(x, y) > 1:
                        f.put(x, y, SOUL, s)
        # two arms
        for side, (up, fall) in ((-1, left[k]), (1, right[k])):
            if up <= 0:
                continue
            bx = m + side * 3.6
            if fall < 0.7:
                hand = (bx + side * (1.0 + 5.0 * fall), g + 1 - up)
                j = (bx + side * (1.6 + 2.4 * fall), g + 1 - up * 0.5)
                turn = -90 + side * (12 + 50 * fall)
            else:
                hand = (m + side * (rx + 2.0), g + 1.5 + 0.5 * side)
                j = (bx + side * 3.0, g - up * 0.62)
                turn = 90 - side * 40
            tube(f, [(bx, g + 1.6), j, hand], (1.7, 1.4, 1.2), SKIN)
            f.ball(hand[0], hand[1], 1.7, 1.6, SKIN)
            claw(f, hand[0], hand[1], turn, n=4, L=3.6, fan=30)
            # the near lip hides where the arm comes from
            for x in range(round(bx) - 3, round(bx) + 4):
                for y in range(g + 2, g + 6):
                    if (x, y) in f.px and edge(x, y) <= 1 and f.px[x, y][0] in (SKIN,) and fall < 0.7:
                        f.put(x, y, SOUL, 4)
        for i in range(9):
            q = (k * 0.11 + rnd(i, 21)) % 1.0
            if 1 <= k <= 8:
                f.dot(SOUL, 5 if q < 0.4 else 4 if q < 0.7 else 3, (round(m + (rnd(i, 22) - 0.5) * 20), round(g - 3 - q * 21)))
        px = dict(f.px)
        if k == 9:
            px = {q: v for q, v in px.items() if patchy(*q) > 0.42}
        row.append(fx.lined(px) if k < 9 else px)
    fx.sheet("grave_open", c, [row], names=["grave"])


def build_fx():
    spit_sheet()
    splash_sheet()
    grave_sheet()


def build(only=None):
    # tips as they stand in the first frame of the blow: jaws, mouth, hand, claws, the light in the crook
    todo = {"runner": (Runner, 64, (28, 12), {}), "spitter": (Spitter, 64, (31, 2), {}), "seer": (Seer, 64, (23, 9), {}),
            "ghoul": (Ghoul, 88, (27, 9), {}), "caller": (Caller, 88, (26, -5), {"foot_tip": (22, 23)})}
    for kind, (cls, cell, tip, more) in todo.items():
        if not only or kind in only:
            PACK.add(kind, cls.n, cell, cls().anims(), tip, **more)
