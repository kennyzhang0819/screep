"""The Beasts' small fry: Carrion Rat, Clutch Spider with her Spiderlings and their eggs, Mind Leech and Maggot. All drawn
at their final size: bodies are patches, moved by whole pixels, and only legs, tails and feelers bend. docs/rich-style.md"""
import math
import core, fx, kit
from core import Fig, Tool, PACK
from beasts import ik, BONE

core.RAMPS.update({
    "bb_rat":   ["#1f1213", "#4b2d27", "#774d3c", "#a57253", "#cf9d74", "#efcb9f"],
    "bb_bare":  ["#3f161b", "#833a3a", "#b7645a", "#dc9280", "#f5c1a6", "#ffe6cf"],
    "bb_husk":  ["#1f0f12", "#4a221e", "#7a3a2a", "#a95a37", "#d3864f", "#f3bd80"],
    "bb_silk":  ["#3b3033", "#7d6b66", "#ab988b", "#d2c2ae", "#eee3cd", "#fffaf0"],
    "bb_egg":   ["#55200a", "#a24a10", "#e0801a", "#ffb332", "#ffdc78", "#fffbd6"],
    "bb_leech": ["#1d090e", "#451420", "#6f1f2b", "#9c3535", "#cd6150", "#ffb193"],
    "bb_grub":  ["#3c2428", "#8b6358", "#b98f78", "#dcbb9b", "#f3dfc0", "#fff8e6"],
})
TAU = 2 * math.pi
RAT, BARE, HUSK, SILK, EGG, LEECH, GRUB = "bb_rat", "bb_bare", "bb_husk", "bb_silk", "bb_egg", "bb_leech", "bb_grub"


def path(pts):
    """The pixels of a bent line, each once, with how far along it they are."""
    out, went = {}, 0.0
    whole = sum(math.dist(a, b) for a, b in zip(pts, pts[1:])) or 1.0
    for a, b in zip(pts, pts[1:]):
        n = max(1, math.ceil(max(abs(b[0] - a[0]), abs(b[1] - a[1]))))
        L = math.dist(a, b)
        for i in range(n + 1):
            q = (math.floor(a[0] + (b[0] - a[0]) * i / n + 0.5), math.floor(a[1] + (b[1] - a[1]) * i / n + 0.5))
            out.setdefault(q, (went + L * i / n) / whole)
        went += L
    return out


def rope(pts, L):
    """A smooth line through `pts`, cut or drawn out to the length L, as points half a pixel apart."""
    line = kit.spline(pts, 12)
    out, left, a = [line[0]], 0.5, line[0]
    for b in line[1:] + [(line[-1][0] + 9 * (line[-1][0] - line[-2][0]), line[-1][1] + 9 * (line[-1][1] - line[-2][1]))]:
        d = math.dist(a, b)
        while d >= left and len(out) < L * 2 + 1:
            a = (a[0] + (b[0] - a[0]) * left / d, a[1] + (b[1] - a[1]) * left / d)
            out.append(a)
            d, left = math.dist(a, b), 0.5
        left, a = left - d, b
    return out


def stride(k, reach, lift, down=0.5):
    """Where a foot is at `k` of its step: on the ground it goes back evenly, then it is brought forward."""
    k %= 1.0
    if k < down:
        return reach * (1 - 2 * k / down), 0
    q = (k - down) / (1 - down)
    return reach * (2 * q - 1), lift * math.sin(math.pi * q)


# =================================================================================================
# CARRION RAT
# =================================================================================================

RAT_BODY = [
    "    n n     ",
    "  n 3m3 n   ",
    "  m333333 n ",
    " 233333333m ",
    " 23ff3232323",
    "2233f3424242",
    "223333424242",
    " 23344333233",
    " 1244444443 ",
    "  133  3441 ",
]
RAT_HEAD = [
    "  cd       ",
    " bcdd      ",
    " bccd      ",
    "  bcb4     ",
    " 24334443  ",
    "23333333333c",
    " 122444443cd",
    "   11111 l ",
    "         l ",
]
RAT_BITE = [
    "  cd       ",
    " bcdd      ",
    " bccd      ",
    "  bcb4     ",
    " 24334443  ",
    "23333333333c",
    " 12g244443cd",
    "  12ffff l ",
    "   14gfg l ",
    "     444l  ",
]


class Rat:
    """Lean and scabbed, its back in a hump and its nose at the floor, dragging somebody's rib by the tail."""
    n, foot, cell = 16, 15, 52

    def leg(self, f, hip, x, up, fore, dark):
        foot = (x, self.foot - up)
        kn = ik(hip, foot, 2.6, 3.4, 1 if not fore else -1)
        px = path([hip, kn, foot])
        f.paint({**{(x, y): (RAT, 4 - 2 * dark) for x, y in px}, **({} if fore else {(x - 1, y): (RAT, 3 - 2 * dark) for (x, y), k in px.items() if k < 0.6})})
        fx_, fy = round(foot[0]), round(foot[1])
        f.dot(BARE, 3 - dark, (fx_, fy)); f.dot(BARE, 4 - dark, (fx_ + 1, fy))

    def tail(self, f, dx, dy, t, lift=0.0):
        """Bare and ringed, and round its end a rib."""
        s = math.sin(TAU * t)
        p = rope([(1 + dx, 9.5 + dy), (-1.5, 12 + dy * 0.5 - lift * 0.6), (-5, 13 - lift * 1.4 + s * 0.6), (-9, 11.5 - lift * 1.6 - s * 0.6)], 10)
        cells = {}
        for i, q in enumerate(p):
            u = i / len(p)
            c = (BARE, 4 if (i // 3) % 2 else 2)
            cells.setdefault((round(q[0]), round(q[1])), c)
            if u < 0.4:
                cells.setdefault((round(q[0]), round(q[1]) + 1), (BARE, c[1] - 1))
        f.paint(cells)
        x, y = round(p[-1][0]), round(p[-1][1])
        f.g(x - 2, min(y - 4, self.foot - 7), ["   ij", "  ii ", " ih  ", " ih  ", " ih  ", " hh  ", "  hh ", "   hg"], "red", "red", BONE, rim=True)

    def draw(self, d=(0, 0), t=0.0, feet=None, head=(0, 0), bite=False, lift=0.0):
        f = Fig()
        dx, dy = d
        hn, hf, fn, ff = feet or ((0, 0), (0, 0), (0, 0), (0, 0))
        self.tail(f, dx, dy, t, lift)
        self.leg(f, (4 + dx, 11 + dy), 5 + hf[0], hf[1], False, 1)
        self.leg(f, (11 + dx, 11.5 + dy), 12 + ff[0], ff[1], True, 1)
        f.g(dx, 3 + dy, RAT_BODY, RAT, "red", "red", BONE, rim=True)
        self.leg(f, (3 + dx, 10.5 + dy), 2 + hn[0], hn[1], False, 0)
        self.leg(f, (9.5 + dx, 11.5 + dy), 9 + fn[0], fn[1], True, 0)
        x, y = 10 + dx + head[0], 5 + dy + head[1]
        f.g(x, y, RAT_BITE if bite else RAT_HEAD, RAT, BARE, "red", BONE, rim=True)
        f.eye(x + 5, y + 4, "beast/red")
        return f

    def anims(self):
        D = self.draw
        walk = []
        for i in range(8):
            k = i / 8.0
            walk.append(D(d=(0, (0, -1, -1, 0, 0, -1, -1, 0)[i]), t=k, head=(0, (0, 1, 1, 0, 0, 1, 1, 0)[i]),
                          feet=[stride(k + o, 2.6, 2.2) for o in (0, 0.5, 0.6, 0.1)]))
        return {
            "idle": [D(t=i / 6.0, head=((0, 0, 1, 1, 0, 0)[i], (0, 0, 0, 1, 1, 0)[i])) for i in range(6)],
            "walk": walk,
            "wind": [D(d=(-1, 0), t=0.2, head=(-1, -1), lift=1), D(d=(-2, 1), t=0.3, head=(-2, -2), bite=True, lift=2)],
            "hit": [D(d=(3, -1), t=0.5, head=(3, 1), bite=True, lift=3), D(d=(3, 0), t=0.6, head=(2, 1), lift=2), D(d=(1, 0), t=0.8, head=(1, 0), lift=1)],
        }


# =================================================================================================
# CLUTCH SPIDER, SPIDERLING, SPIDER EGG
# =================================================================================================

def abdomen(w, h, droop, every):
    """An egg lying down, its point to the rear, with chevrons down it: pixels from its middle."""
    px = {}
    for x in range(-w, w + 1):
        u = (x + w) / (2.0 * w)
        half = h * 2 * (u * 0.96 + 0.02) ** 0.75 * (0.98 - u * 0.96) ** 0.35
        mid = droop * (1 - u) ** 1.5
        for y in range(-int(h) - 2, int(h) + 5):
            v = (y - mid) / max(0.6, half)
            if abs(v) > 1.04:
                continue
            k = (x - abs(y - mid) * 0.8 + 40) % every
            s = 2.9 - 1.1 * v
            s = s - 1.6 if k < 1.5 else s + 0.9 if k < 2.5 else s
            px[x, y] = (HUSK, max(1, min(4, round(s))))
    return px


ABDOMEN = abdomen(9, 5, 1.0, 6)
for x, y in ((-10, 3), (-7, 5), (-3, 6), (-8, -3)):   # hairs
    ABDOMEN[x, y] = (HUSK, 2)
    ABDOMEN[x + 1, y - (y > 0) + (y < 0)] = (HUSK, 2)
CHEST = [
    "    3   3      ",
    "  34444443  3  ",
    " 3433333444444 ",
    "233211123333344",
    "223321111223#cd",
    " 12222111222#dc",
    "   11111111 #c#",
]
FANGS = [" ij ", "  ij", "  ij", "   j"]
CLUTCH_EGG = [" 343 ", "23443", "22143", "21133", " 122 "]
CRADLE = [
    "44          3",
    "344  44   443",
    " 2344344443 3",
    " 3 2333423  2",
    " 2  32 2     ",
    "    2  2     ",
]


class Spider:
    """She carries her young on her back, eggs in a cradle of silk, and walks as if they weighed nothing."""
    n, foot, cell = 24, 23, 60
    # hip, knee and foot as she stands, four a side, from the back
    NEAR = (((8, 16), (-6.5, 9), (-11, 23)), ((12, 14.5), (5, 13), (1, 23)), ((14.5, 14.5), (18, 16), (19, 23)), ((16, 14), (28, 6.5), (32.5, 23)))
    FAR = (((9, 15), (-3, 14), (-5, 23)), ((12, 14), (8, 14), (7, 23)), ((14, 14), (13.5, 15), (13.5, 23)), ((16, 13), (24.5, 8), (26.5, 23)))

    def leg(self, f, at, d, go, dark, i):
        """Up and out to the knee, then long and straight down to a claw."""
        (hx, hy), knee, (x, _) = at
        hip, foot = (hx + d[0], hy + d[1]), (x + go[0], self.foot - dark - go[1])
        kn = ik(hip, foot, math.dist(at[0], knee), math.dist(knee, at[2]), -1 if i < 2 else 1)
        px, L = {}, math.dist(hip, kn) + math.dist(kn, foot)
        for q, u in path([hip, kn, foot]).items():
            light = int(u * L / 3.2) % 2
            for j, c in ((0, 4 if light else 2), (1, 3 if light else 1), (-1, 4 if light else 2)):
                if u < (1.0, 0.62, 0.3)[j]:
                    px[q[0], q[1] + j] = (HUSK, 2 if dark and c == 4 else 1 if dark else c)
        f.paint(px, not dark)

    def draw(self, d=(0, 0), t=0.0, step=None, head=(0, 0), rear=0, fang=0):
        f = Fig()
        dx, dy = d
        go = lambda o: stride(step + o, 3, 3.4, 0.55) if step is not None else (0, 0)
        far = lambda i: self.leg(f, self.FAR[i], d, go((0.5, 0, 0.62, 0.12)[i]), 1, i)
        near = lambda i: self.leg(f, self.NEAR[i], d, go((0, 0.5, 0.12, 0.62)[i]), 0, i)
        for i in range(4):
            far(i)
        near(0); near(3)
        ax, ay = 1 + dx, 11 + dy + rear
        f.paint({(x + ax, y + ay): c for (x, y), c in ABDOMEN.items()})
        for u, v in ((3, -9), (-6, -8), (-2, -11), (-1, -7)):
            f.g(ax + u, ay + v, CLUTCH_EGG, EGG, rim=True)
        f.g(ax - 5, ay - 5, CRADLE, SILK)
        f.dot(EGG, 5, (ax, ay - 10), (ax + 1, ay - 10))
        near(1); near(2)
        hx, hy = 9 + dx + head[0], 9 + dy + head[1]
        f.g(hx, hy, CHEST, HUSK, "red", rim=True)
        f.g(hx + 11, hy + 7 + fang, FANGS, HUSK, HUSK, BONE, rim=True)
        return f

    def anims(self):
        D = self.draw
        return {
            "idle": [D(t=i / 6.0, d=(0, (0, 0, 0, 1, 1, 1)[i]), rear=(0, 0, -1, -1, 0, 0)[i], fang=(0, 0, 0, 0, 1, 0)[i]) for i in range(6)],
            "walk": [D(t=i / 8.0, step=i / 8.0, d=(0, (0, -1, -1, 0)[i % 4]), rear=(0, 0, 1, 1)[i % 4]) for i in range(8)],
            "wind": [D(d=(-1, 0), head=(-1, 0), rear=-1), D(d=(-2, 1), head=(-1, -1), rear=-2, fang=1)],
            "hit": [D(d=(2, 0), head=(1, 0), rear=1, fang=1), D(d=(1, 0), head=(1, 0), fang=1), D()],
        }


LING_BACK = abdomen(4, 2.6, 0.5, 4)
LING = [
    "  4 4  ",
    " 34443 ",
    "3322344",
    "22222cd",
    " 111 #c",
]


class Ling:
    n, foot, cell = 12, 11, 32
    NEAR = (((4, 6), (-2.5, 3.5), (-5, 11)), ((5, 6), (2, 7), (0.5, 11)), ((7, 6), (8.5, 7), (9, 11)), ((8, 5), (13, 2.5), (15, 11)))
    FAR = (((4, 6), (-1.5, 6), (-2.5, 11)), ((6, 6), (4, 7), (3.5, 11)), ((7, 6), (6, 7), (6, 11)), ((8, 5), (11.5, 4), (12, 11)))

    def draw(self, d=(0, 0), step=None):
        f = Fig()
        for i, far in ((0, 1), (1, 1), (2, 1), (3, 1), (0, 0), (3, 0), (1, 0), (2, 0), (None, 0)):
            if i is None:
                f.paint({(x + 1 + d[0], y + 4 + d[1]): c for (x, y), c in LING_BACK.items()})
                f.dot(EGG, 4, (1 + d[0], 3 + d[1]), (2 + d[0], 3 + d[1])); f.dot(EGG, 3, (1 + d[0], 4 + d[1]), (2 + d[0], 4 + d[1]))
                f.dot(BONE, 4, (10 + d[0], 7 + d[1])); f.dot(BONE, 5, (11 + d[0], 8 + d[1]))
                f.g(4 + d[0], 2 + d[1], LING, HUSK, "red", rim=True)
                continue
            (hx, hy), knee, (x, y) = at = (self.FAR if far else self.NEAR)[i]
            go = stride(step + (0, 0.5, 0.15, 0.65)[i] + 0.5 * far, 1.8, 2) if step is not None else (0, 0)
            hip, foot = (hx + d[0], hy + d[1]), (x + go[0], self.foot - go[1])
            kn = ik(hip, foot, math.dist(at[0], knee), math.dist(knee, at[2]), -1 if i < 2 else 1)
            f.paint({q: (HUSK, 1 if far else 4 if u < 0.45 or u > 0.85 else 3) for q, u in path([hip, kn, foot]).items()}, not far)
        return f

    def anims(self):
        D = self.draw
        return {
            "idle": [D(d=(0, (0, 0, 1, 1)[i])) for i in range(4)],
            "walk": [D(step=i / 6.0, d=(0, (0, -1, 0)[i % 3])) for i in range(6)],
            "wind": [D(d=(-1, 0)), D(d=(-2, 1))],
            "hit": [D(d=(3, -1)), D(d=(2, 0)), D(d=(1, 0))],
        }


EGG_ROWS = [
    "    ddd    ",
    "   deddd   ",
    "  dedddcc  ",
    "  ddddddc  ",
    " cddddddccc",
    " cddddddccb",
    " 4ddddddcc4",
    " 34ddddcb43",
    " 2344cbb443",
    " 2334444332",
    " 1223333322",
    "  12222221 ",
]
YOUNG = ["11   ", "11 1 ", "111  ", "11111", "  111"]


class Egg:
    """An egg sunk in a cup of silk and moored to the floor, with something curled up in it."""
    n, foot, cell = 12, 11, 24

    def draw(self, in_=(0, 0)):
        f = Fig()
        for a, b in (((1, 6), (-3, 11)), ((10, 6), (14, 11)), ((2, 9), (0, 11)), ((9, 9), (11, 11))):
            f.dot(SILK, 3, *path([a, b]))
        f.g(0, 0, EGG_ROWS, SILK, EGG)
        for (x, y), c in core.keyed(YOUNG, [HUSK]).items():
            q = (3 + x + in_[0], 3 + y + in_[1])
            if f.px.get(q, ("",))[0] == EGG:
                f.dot(HUSK, 1, q)
        f.dot(SILK, 4, (6, 1), (7, 2), (8, 3), (9, 4))
        return f

    def anims(self):
        return {"idle": [self.draw((0, (0, 0, -1, -1, 0, -1, 0, 0)[i])) for i in range(8)]}


# =================================================================================================
# MIND LEECH
# =================================================================================================

MOUTH = [
    "     hi   ",
    "   345 j  ",
    "  3445a   ",
    " 23344bhj ",
    "223344a   ",
    "223334ahij",
    "223334a   ",
    " 12334bhj ",
    "  1223a   ",
    "   122 j  ",
    "     hi   ",
]


class Leech:
    """A leaf of muscle with a mouth: it humps along on its frilled edge, and what trails from its neck feels for a skull
    to get into."""
    n, foot, cell = 22, 21, 64
    LONG = 26.0
    BARBS = (0.1, 0.21, 0.31, 0.41, 0.51)
    FEELERS = ((0.9, 17, 5, ((2, -5), (0, -11), (-8, -15))), (0.74, 11, 4, ((1, -4), (-3, -7), (-10, -9))), (0.95, 8, 3, ((1, -3), (4, -6), (8, -6))))

    def feeler(self, f, root, t, i, back):
        _, L, lit, way = self.FEELERS[i]
        s = math.sin(TAU * (t + i * 0.3))
        x, y = root
        a, b, c = way
        p = rope([(x, y), (x + a[0] - back * 0.3, y + a[1]), (x + b[0] - back, y + b[1] + s * 0.7), (x + c[0] - back, y + c[1] - s)], L)
        f.paint({(round(a), round(b)): (LEECH, 4 if j % 6 else 5) for j, (a, b) in enumerate(p[:-2])})
        a, b = round(p[-1][0]), round(p[-1][1])
        f.paint({(a, b): (EGG, lit), (a + (1 if i < 2 else -1), b): (EGG, lit)})

    def draw(self, tail=0.5, head=(19, 13), t=0.0, back=0.0):
        """`tail`: x of the end that holds the floor. The hump is as high as leaves the body its length."""
        f = Fig()
        g = self.foot - 4.4
        hx, hy = head
        lo, hi = 0.0, 40.0
        for _ in range(24):
            m = (lo + hi) / 2
            p = self.bend(tail, g, m, hx, hy)
            if sum(math.dist(a, b) for a, b in zip(p, p[1:])) < self.LONG:
                lo = m
            else:
                hi = m
        p = self.bend(tail, g, lo, hx, hy)
        went = [0.0]
        for a, b in zip(p, p[1:]):
            went.append(went[-1] + math.dist(a, b))
        long_ = went[-1]
        near, frame = {}, []
        for i, (x, y) in enumerate(p):
            u = went[i] / long_
            r = 1.0 + 2.2 * math.sin(math.pi * min(1.0, 0.06 + u * 0.8)) ** 0.8   # a leaf: a point behind, broad in the middle
            a, b = p[max(0, i - 1)], p[min(len(p) - 1, i + 1)]
            L = math.dist(a, b) or 1
            tx, ty = (b[0] - a[0]) / L, (b[1] - a[1]) / L
            nx, ny = ty, -tx
            frame.append((u, x, y, nx, ny, tx, ty, r))
            for Y in range(int(y - r) - 3, int(y + r) + 5):
                for X in range(int(x - r) - 3, int(x + r) + 5):
                    if Y > self.foot:
                        continue
                    d, h = math.hypot(X - x, Y - y), (X - x) * nx + (Y - y) * ny
                    if d <= r + (0.15 if h > -0.3 * d else 2.6) and d < near.get((X, Y), (99,))[0]:
                        near[X, Y] = (d, u, h, r)
        px = {}
        for q, (d, u, h, r) in near.items():
            k, v = u * 7 % 1, h / r
            if h < 0 and d > r + 0.1 + 2.3 * math.sin(math.pi * k) ** 0.7:
                continue
            if h < 0 and d > r - 0.9:            # the mantle's frill, a fold between two scallops
                c = 2 if min(k, 1 - k) < 0.17 else 5 if d > r + 0.9 else 4
            elif v > 0.1 and int(u * 7) % 2 and 0.12 < k < 0.8:   # saddles
                c = 1
            elif v > 0.5:
                c = 5 if 0.35 < k < 0.6 else 4
            else:
                c = 3 if v > -0.25 else 2
            px[q] = (LEECH, c)
        at = lambda u: next(w for w in frame if w[0] >= u)
        roots = [at(w[0]) for w in self.FEELERS]
        up = lambda w: (w[1] + w[3] * (w[7] - 0.5), w[2] + w[4] * (w[7] - 0.5))
        self.feeler(f, up(roots[0]), t, 0, back)
        self.feeler(f, up(roots[1]), t, 1, back)
        f.paint(px)
        for u in self.BARBS:
            _, x, y, nx, ny, tx, ty, r = at(u)
            X, Y = round(x + nx * (r + 0.2)), round(y + ny * (r + 0.2))
            for k in range(3):   # laid back towards the tail
                f.dot(BONE, 3 + k, (X + round(k * (nx * 0.9 - tx * 0.7)), Y + round(k * (ny * 0.9 - ty * 0.7))))
        f.g(round(hx) - 2, round(hy) - 5, MOUTH, LEECH, "red", BONE)
        self.feeler(f, up(roots[2]), t, 2, back)
        return f

    def bend(self, tail, g, h, hx, hy):
        m = (tail + hx) / 2 - 1
        return kit.spline([(tail - 2, g + 1), (tail + 1.5, g), (m - 2.5, g - h * 0.75), (m + 1, g - h), (hx - 4, min(hy, g - h * 0.45)), (hx, hy)], 14)

    def anims(self):
        D = self.draw
        return {
            "idle": [D(t=i / 6.0, head=(19 + (0, 0, 1, 1, 1, 0)[i], 13 + (0, 1, 1, 0, 0, 0)[i])) for i in range(6)],
            "walk": [D(tail=-1.5 * math.cos(TAU * i / 8), head=(19.5 + 3 * math.cos(TAU * i / 8), 15.5 - 2.5 * max(0, -math.sin(TAU * i / 8))), t=i / 8.0) for i in range(8)],
            "wind": [D(tail=1, head=(16, 11), t=0.2), D(tail=1, head=(14, 8), t=0.3)],
            "hit": [D(tail=4, head=(29, 11), t=0.5, back=2), D(tail=3, head=(26, 13), t=0.6, back=1), D(head=(21, 14), t=0.8)],
        }


# =================================================================================================
# MAGGOT
# =================================================================================================

SEGS = ([" 33", "144", "133", "122"], [" 444", "1454", "1343", "1333", "1222", " 111"], [" 454", "1444", "1443", "1333", "1333", "1222", " 111"], [" 444", "1454", "1343", "1333", "1222", " 111"])
GRUB_HEAD = [" 33 ", "2443", "1233", " 12 "]


class Maggot:
    n, foot, cell = 12, 11, 36

    def draw(self, ys=(0, 0, 0, 0, 0), xs=(0, 0, 0, 0, 0), jaw=0):
        f = Fig()
        for i, (x, rows) in enumerate(zip((-3, 0, 4, 8), SEGS)):
            y = self.foot + 1 - len(rows) - ys[i]
            f.g(x + xs[i], y, rows, GRUB)
        x, y = 11 + xs[4], self.foot - 4 - ys[4]
        f.g(x + 4, y + 2 - jaw, ["ij"], HUSK, HUSK, BONE); f.g(x + 3, y + 3 + jaw, ["ij"], HUSK, HUSK, BONE)
        f.g(x, y, GRUB_HEAD, HUSK, rim=True)
        f.dot(EGG, 3, (x + 3, y + 1))
        return f

    def anims(self):
        D = self.draw
        wave = lambda k, i: 1 if math.sin(TAU * (k - i * 0.18)) > 0.4 else 0
        return {
            "idle": [D(ys=(0, 0, 0, 0, (0, 0, 1, 1)[i])) for i in range(4)],
            "walk": [D(ys=[wave(k / 6.0, i) for i in range(5)], xs=[round(0.7 * math.cos(TAU * (k / 6.0)) * (i - 2) / 2) for i in range(5)]) for k in range(6)],
            "wind": [D(ys=(0, 0, 1, 1, 1), xs=(0, 0, 0, -1, -1)), D(ys=(0, 0, 1, 2, 3), xs=(0, 0, -1, -2, -2), jaw=1)],
            "hit": [D(xs=(1, 1, 2, 2, 3), jaw=1), D(xs=(1, 1, 1, 2, 2)), D()],
        }


SILK_SHOT = (["  3   344 ", "332 345554", " 23344555 ", "2  23444  "], [" 3    344 ", "  33345554", "332 34555 ", "   23444  "], ["3     344 ", " 33 345554", "  2344555 ", " 32 3444  "])
# silk that has caught on something, and what a leech leaves where it lands
CAUGHT = ([["   4   ", " 4 4 4 ", "  454  ", "4455544", "  454  ", " 4 4 4 ", "   4   "], ["4  4  4", " 4 4 4 ", "  4 4  ", "44   44", "  4 4  ", " 4 4 4 ", "4  4  4"],
           ["3  3  3", " 3   3 ", "       ", "33   33", "       ", " 3   3 ", "3  3  3"], ["2     2", "       ", "       ", "2     2", "       ", "       ", "2     2"]],
          [["       ", "  34   ", " 34543 ", " 24553 ", "  2443 ", "   22  ", "       "], [" 4   3 ", "4 34  4", "  3443 ", " 24 443", "   33  ", "4 2  3 ", "    4  "],
           ["3     4", "  3    ", "     3 ", " 2   3 ", "       ", "3   2  ", "      3"], ["2     3", "       ", "       ", "      2", "       ", " 2     ", "     2 "]])


def build_fx():
    row, m = [], 8
    tools = [Tool(q, [SILK], (4.5, 1.5)) for q in SILK_SHOT]
    for deg in fx.DIRS:
        row.append([fx.lined(t.at((m, m), deg)) for t in tools])
    fx.sheet("silk_brood", 17, row, names=["silk"], dirs=9)
    at = lambda q, ramp: {(x + 2, y + 2): c for (x, y), c in core.keyed(q, [ramp]).items()}
    fx.sheet("bits_brood", 11, [[fx.lined(at(q, r)) for q in qs] for qs, r in zip(CAUGHT, (SILK, LEECH))], names=["caught", "slime"])


def build():
    PACK.dress = core.BEAST_DRESS
    for kind, b, tip in (("carrion_rat", Rat(), (21, 11)), ("clutch_spider", Spider(), (24, 18)), ("spiderling", Ling(), (12, 7)),
                         ("spider_egg", Egg(), (6, 6)), ("mind_leech", Leech(), (25, 13)), ("maggot", Maggot(), (16, 9))):
        PACK.add(kind, b.n, b.cell, b.anims(), tip)
