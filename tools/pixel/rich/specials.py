"""The Specials: living objects of white marble, gold and opal light that belong to no faction. See docs/rich-style.md.

`marble`, `slab`, `band`, `opal`, `legs` and `glimmer` are the family's look; specials_more.py imports them.
"""
import math
import core, fx
from core import Fig, Tool, PACK, INK, rnd
from icons import icon

core.RAMPS.update({
    "sp_rose": ["#3d1846", "#7a2f7c", "#c65fae", "#f09ad0", "#ffd3ec", "#ffffff"],
    "sp_sea":  ["#123a52", "#1f7088", "#45b3c0", "#7fd6d8", "#c8f5ec", "#ffffff"],
})


# =================================================================================================
# THE FAMILY'S LOOK (shared with specials_more.py; keep the signatures)
# =================================================================================================
def vein(seed=0, dark=1.2):
    """A texture for marble: a few thin mauve veins running down through it."""
    def tex(x, y):
        return -dark if abs(math.sin(x * 0.42 + y * 0.6 + 1.5 * math.sin(y * 0.4 + seed) + seed * 1.7)) < 0.1 else 0.0
    return tex


def marble(f, cx, cy, rx, ry, seed=0, ramp="marble", lo=1, hi=5, clip=None, rim=True, veins=1.2):
    """A round body of polished marble: lit from above, veined, one glint high on the lit side."""
    f.ball(cx, cy, rx, ry, ramp, tex=vein(seed, veins), lo=lo, hi=hi, rim=rim, clip=clip)
    if ry >= 4:
        gx, gy = round(cx - rx * 0.36), round(cy - ry * 0.58)
        for q in ((gx, gy), (gx + 1, gy), (gx, gy + 1)):
            if q in f.px and (clip is None or clip(*q)):
                f.put(q[0], q[1], ramp, 5)


def slab(f, pts, seed=0, ramp="marble", lo=1, hi=4, dark=0.0, rim=True, veins=1.2):
    """A cut block of marble with the corners `pts`: light top edge, dark foot and far side."""
    ys = [p[1] for p in pts]
    xs = [p[0] for p in pts]
    y0, y1, x0, x1 = min(ys), max(ys), min(xs), max(xs)
    tex, cells = vein(seed, veins), {}
    for y in range(math.floor(y0), math.ceil(y1) + 1):
        for x in range(math.floor(x0), math.ceil(x1) + 1):
            inside = False
            for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
                if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax:
                    inside = not inside
            if inside:
                cells[x, y] = 0
    for (x, y) in cells:
        s = 3.4 - 1.5 * (y - y0) / max(1.0, y1 - y0) - dark + tex(x, y)
        if (x, y - 1) not in cells:
            s = hi + 0.4 - dark
        elif (x, y + 1) not in cells or (x + 1, y) not in cells:
            s -= 0.9
        elif (x - 1, y) not in cells:
            s += 0.8
        cells[x, y] = (ramp, max(lo, min(hi, round(s))))
    f.paint(cells, rim)


def band(f, x0, x1, y, h=2, bow=1.0, ramp="gold", rim=True):
    """A gold hoop round a body from x0 to x1, its middle hanging `bow` pixels lower than its ends."""
    cells = {}
    for x in range(math.ceil(x0), math.floor(x1) + 1):
        u = (x - x0) / max(1.0, x1 - x0) * 2 - 1
        for j in range(h):
            s = 3.9 - 1.6 * abs(u + 0.35) - 0.9 * j / max(1, h - 1)
            cells[x, round(y + bow * (1 - u * u)) + j] = (ramp, max(1, min(5, round(s + (1 if abs(u + 0.35) < 0.12 and j == 0 else 0)))))
    f.paint(cells, rim)


def opal(f, x, y, r, t=0.0, setting=True, rim=True):
    """An opal lit from within, its rose and sea-green sliding round it as `t` runs 0 to 1; in a gold setting."""
    if setting:
        f.ball(x, y, r + 1.0, r + 1.0, "gold", lo=1, hi=4, rim=rim)
    cells = {}
    for Y in range(math.floor(y - r), math.ceil(y + r) + 1):
        for X in range(math.floor(x - r), math.ceil(x + r) + 1):
            dx, dy = X - x, Y - y
            d = math.hypot(dx, dy) / max(0.5, r)
            if d > 1.02:
                continue
            a = math.sin(math.atan2(dy, dx) + 2 * math.pi * t + d * 2.2)
            v = 3.4 - 1.3 * d + 0.5 * math.sin(2 * math.pi * t)
            cells[X, Y] = ("sp_rose" if a > 0.1 else "sp_sea", max(2, min(4, round(v))))
    f.paint(cells, rim and not setting)
    f.put(round(x - r * 0.3), round(y - r * 0.35), "opal", 5)


def gait(k, phase, reach, lift):
    """How far a foot is from under its hip and how high, `k` 0 to 1 through a stride (None: standing)."""
    if k is None:
        return 0.0, 0.0
    q = (k + phase) % 1.0
    if q < 0.55:
        return reach * (1 - 2 * q / 0.55), 0.0
    s = (q - 0.55) / 0.45
    return reach * (2 * s - 1), lift * math.sin(math.pi * s)


def legs(f, hips, y0, base, k=None, reach=2.4, lift=2.0, w=2, far=0, foot=True, splay=0.0):
    """Little gold legs with marble feet from the hips (x) at height y0 down to row `base`. Legs in turn are
    half a stride apart; `far` ones (the first so many) are in shade."""
    for i, hx in enumerate(hips):
        dx, up = gait(k, 0.5 * (i % 2) + 0.12 * (i // 2), reach, lift)
        dk = 1 if i < far else 0
        out = splay * (hx - sum(hips) / len(hips))
        fx_, fy = hx + dx + out, base - round(up)
        f.limb([(hx, y0), ((hx + fx_) / 2 + 0.8 + up * 0.3, (y0 + fy) / 2 - up * 0.3), (fx_, fy - 1)], "gold", w, dark=dk)
        if foot:
            X = round(fx_)
            f.paint({(X - 1, fy): ("marble", 2 - dk), (X, fy): ("marble", 4 - dk), (X + 1, fy): ("marble", 4 - dk), (X + 2, fy): ("marble", 3 - dk)}, True)


def glimmer(f, t, pts, rise=5.0):
    """Specks of opal light that float up from `pts` and go out, over a loop of `t` 0 to 1."""
    for i, (x, y) in enumerate(pts):
        u = (t + i * 0.381966) % 1.0
        if u < 0.85:
            f.put(round(x + math.sin(u * 5 + i) * 1.2), round(y - rise * u), "sp_rose" if i % 2 else "sp_sea", 4 if u < 0.5 else 2)


def loop(n, fn):
    return [fn(i / n) for i in range(n)]


# =================================================================================================
# HERO EGG: a marble egg in a gold cup on claw feet, a sleeper's light behind the shell
# =================================================================================================
def egg_rx(v):
    """Half the egg's width at height v, -1 top to 1 foot."""
    return math.sqrt(max(0.0, 1 - v * v)) * (1.0 + 0.16 * v)


CRACKS = [ # each a jagged line of points on the shell, in the order they open
    [(20, 7), (18, 5), (17, 8), (15, 6), (15, 3)],
    [(17, 8), (18, 11), (16, 13)],
    [(3, 9), (5, 7), (7, 9), (8, 5), (10, 4)],
    [(15, 3), (12, 2), (10, 4)],
    [(12, 2), (13, -1), (11, -3)],
    [(7, 9), (6, 12), (8, 13)],
]


def hero_egg():
    def draw(t=0.0, crack=0, lean=0.0, glow=0.0):
        f = Fig()
        # The stand: three claw feet under a stem.
        for x, d in ((7, -1), (16, 1)):
            f.limb([(x, 19), (x + d * 3, 20.5), (x + d * 3.4, 23)], "gold", 2, dark=0 if d < 0 else 1)
            f.dot("gold", 4, (x + round(d * 4.4), 23))
        cells = {}
        cx, cy, rx, ry = 11.5, 8.0, 9.2, 11.6
        tex = vein(3, 0.8)
        for y in range(-4, 20):
            v = (y - cy) / ry
            if abs(v) > 1:
                continue
            w = rx * egg_rx(v)
            sx = lean * (18 - y) / 20.0
            for x in range(math.ceil(cx + sx - w), math.floor(cx + sx + w) + 1):
                nx = (x - cx - sx) / rx
                r2 = nx * nx + v * v
                s = 4.6 - 1.5 * v - 0.9 * nx - 2.1 * r2 + tex(x - round(sx), y)
                cells[x, y] = ("marble", max(1, min(4, round(s))))
        f.paint(cells)
        f.dot("marble", 5, (8 + round(lean), 1), (8 + round(lean), 2), (9 + round(lean), 1), (7 + round(lean), 3))
        # Someone sleeps in there: a small bowed head and shoulders, dark against the light behind the shell.
        beat = 0.5 + 0.5 * math.sin(2 * math.pi * t)
        gx, gy = 11.5 + lean * 0.5, 9.0
        for (x, y), c in cells.items():
            d = math.hypot((x - gx) / 5.6, (y - gy) / 6.4)
            lit = 1.02 + 0.12 * beat + glow - d
            if lit > 0.12 and c[1] > 1:
                f.put(x, y, "sp_rose", 4 if lit < 0.42 or (x + y) % 2 and lit < 0.56 else 5 if lit > 0.95 else 4 if lit > 0.7 else 3)
        ox, oy = round(lean * 0.5), (1 if beat < 0.4 else 0)
        for j, row in enumerate(("..##..", ".####.", ".####.", "..###.", ".#####", "######", "######", ".####.")):
            for i, ch in enumerate(row):
                if ch == "#" and j + oy < 9:
                    f.put(9 + i + ox, 5 + j + oy, "sp_rose", 2 if j < 4 or i > 0 and i < 5 else 3)
        off = round(lean * 0.6)
        for line in CRACKS[:(0, 2, 4, 6)[crack]]:
            for a, b in zip(line, line[1:]):
                n = max(abs(b[0] - a[0]), abs(b[1] - a[1]))
                for i in range(n + 1):
                    x, y = round(a[0] + (b[0] - a[0]) * i / n) + off, round(a[1] + (b[1] - a[1]) * i / n)
                    f.put(x, y, "opal", 0)
                    f.put(x + 1, y, "opal", 5 if (i + crack) % 2 or beat > 0.5 else 3)
        # The cup it stands in: a rim with a point each side, and a stone in front.
        for x, s in ((2, 1), (21, -1)):
            f.paint({(x, 13): ("gold", 4), (x, 14): ("gold", 4), (x + s, 14): ("gold", 3), (x, 15): ("gold", 3), (x + s, 15): ("gold", 3), (x + 2 * s, 15): ("gold", 2)})
        band(f, 2, 21, 15, 3, 2.0)
        opal(f, 11.5, 17.5, 1.8, t)
        if crack:
            glimmer(f, t, [(8, 1), (15, 2), (12, -2), (4, 8), (19, 8)][:crack + 2], 6)
        return f
    PACK.add("hero_egg", 24, 48, {"idle": loop(6, draw)}, (12, 8))
    # The same egg one, two and three cracks on; the sim says when (`look`).
    rock = ((0,) * 8, (0, 0, 1, -1, 1, 0, 0, 0), (1, -1, 1.5, -1.5, 1, -1, 0, 0))
    for c in (1, 2, 3):
        PACK.add("hero_egg_%d" % c, 24, 48, {"idle": loop(8, lambda t: draw(t, c, rock[c - 1][int(t * 8)], (0.05, 0.12, 0.25)[c - 1]))}, (12, 8))


# =================================================================================================
# DUPLICATOR: a looking glass on two legs that shows you twice
# =================================================================================================
def duplicator():
    def draw(k=None, t=0.0, d=(0, 0), arms=0.0, wide=0.0, shine=0.0):
        """arms: 0 at its sides to 1 held out ahead. wide: its reflection steps out of the glass."""
        f = Fig()
        x, y = d
        cx, cy = 9.5 + x, 5.5 + y
        legs(f, (7 + x, 12 + x), 14 + y, 19, k, 2.6, 2.4, far=1)
        # The frame, with a crest and two curled ears, then the glass.
        marble(f, cx, cy, 7.2, 9.0, 2, lo=2, hi=5)
        for s in (-1, 1):
            f.g(round(cx + s * 7.4) - 1, round(cy - 5), ["34.", ".43", "322"] if s > 0 else [".43", "34.", "223"], "gold", rim=True)
        f.ball(cx, cy, 5.2, 7.0, "gold", lo=2, hi=4, rim=False)
        cells = {}
        for Y in range(int(cy) - 7, int(cy) + 9):
            for X in range(int(cx) - 5, int(cx) + 6):
                dx, dy = (X - cx) / 4.5, (Y - cy) / 6.4
                if dx * dx + dy * dy > 1:
                    continue
                sl = (X + Y * 0.8 + t * 20.0) % 20.0
                s = 3 if sl < 9 else 2
                r = "sp_sea" if sl < 10 else "sp_rose"
                if 1.5 < sl < 3.0 or shine and abs(dy) < shine:
                    r, s = "opal", 5 if 1.5 < sl < 3.0 else 4
                if dy > 0.72 or dx < -0.8:
                    s -= 1
                cells[X, Y] = (r, max(1, s))
        f.paint(cells)
        # One pair of eyes, and the same pair again a little beside it.
        ex, ey = round(cx), round(cy) - 1
        for off, c in ((round(2 + wide), ("opal", 4)), (0, INK)):
            for q in (ex - 2 + off, ex + 1 + off):
                f.ink(c, (q, ey - (1 if c != INK else 0)), (q, ey + (0 if c != INK else 1)))
            if c == INK:
                f.ink(c, (ex - 2, ey), (ex + 1, ey))
        f.g(round(cx) - 2, round(cy) - 11, ["..5..", ".343.", "33e32", ".232."], "gold", "sp_rose", rim=True)
        band(f, 5 + x, 14 + x, 12 + y, 2, 1.4)
        f.limb([(15 + x, 9 + y), (17.5 + x + arms, 10 + y - 3 * arms), (18.5 + x + 2 * arms, 7 + y - 4 * arms)], "marble", 2, dark=0 if arms else 1)
        # The hands, open: what it is shown it gives back.
        hx, hy = 3.5 + x - 1.5 * arms, 11 + y - 5 * arms
        f.limb([(5 + x, 9 + y), (2.4 + x - arms, 11 + y - 2 * arms), (hx, hy)], "marble", 2)
        f.dot("marble", 5, (round(hx), round(hy) - 1)); f.dot("marble", 3, (round(hx) + 1, round(hy) - 1))
        return f
    bob = (0, 0, -1, -1)
    A = {"idle": loop(6, lambda t: draw(t=t, d=(0, 1 if 0.3 < t < 0.8 else 0))),
         "walk": [draw(k=i / 8, t=i / 8, d=(0, bob[i % 4])) for i in range(8)],
         "wind": [draw(t=0.2, arms=0.5, wide=1), draw(t=0.4, arms=1.0, wide=2, shine=0.3)],
         "hit": [draw(t=0.5, arms=1.0, wide=3, shine=0.6), draw(t=0.6, arms=1.0, wide=3, shine=1.0), draw(t=0.7, arms=1.0, wide=2, shine=1.0)]}
    PACK.add("duplicator", 20, 40, A, (10, 6))


# =================================================================================================
# KEYSTONE: the wedge from the top of an arch, up on its feet, looking for its place
# =================================================================================================
def keystone():
    def draw(k=None, t=0.0, d=(0, 0), blink=False):
        f = Fig()
        x, y = d
        legs(f, (6.5 + x, 9.5 + x, 14.5 + x, 17.5 + x), 17 + y, 23, k, 2.4, 2.2, w=2, far=0)
        # Wide shoulders and a narrow foot: the stone that holds all the others.
        slab(f, [(-1 + x, 0 + y), (24.5 + x, 0 + y), (20 + x, 18.5 + y), (3.5 + x, 18.5 + y)], 2, hi=5, dark=0.1)
        # Its edges cut back, and a groove down each side where its neighbours sat.
        for j in range(3, 18):
            u = j / 18.5
            a, b = math.ceil(-1 + 4.5 * u) + 2, math.floor(24.5 - 4.5 * u) - 3
            f.put(a + x, j + y, "marble", 1); f.put(a + 1 + x, j + y, "marble", 4)
            f.put(b + x, j + y, "marble", 1); f.put(b - 1 + x, j + y, "marble", 2)
        for i in range(2, 22):
            f.put(i + x, 3 + y, "marble", 1)
        for X, s in ((-1, 1), (24, -1)):
            for j, w in enumerate((5, 4, 3, 2, 1)):
                for i in range(w):
                    f.put(X + x + s * i, y + j, "gold", 0 if i == w - 1 else (5 if j == 0 else 4 - j // 2) - (0 if s > 0 else 1))
        # Its face: one heavy brow over two lit eyes, and a stone set where a mouth would be.
        slab(f, [(5 + x, 5 + y), (19.5 + x, 5 + y), (18.5 + x, 8 + y), (13 + x, 9 + y), (11 + x, 9 + y), (6 + x, 8 + y)], 9, dark=-0.3, hi=5, veins=0)
        for ex in (6, 14):
            f.paint({(ex + i + x, 8 + j + y): ("marble_dark", 0) for i in range(4) for j in range(3)}, False)
            if not blink:
                for i, (r, s) in enumerate((("sp_sea", 3), ("opal", 5), ("opal", 5), ("sp_rose", 3))):
                    f.put(ex + i + x, 9 + y, r, s)
                f.put(ex + 1 + x, 10 + y, "sp_sea", 2); f.put(ex + 2 + x, 10 + y, "sp_rose", 2)
        opal(f, 11.5 + x, 14 + y, 1.9, t)
        return f
    A = {"idle": loop(6, lambda t: draw(t=t, d=(0, 1 if 0.4 < t < 0.9 else 0), blink=0.6 < t < 0.8)),
         "walk": [draw(k=i / 8, t=i / 8, d=(0, (0, -1, -1, 0)[i % 4])) for i in range(8)]}
    PACK.add("keystone", 24, 48, A, (12, 12))


# =================================================================================================
# WHETSTONE: a grinding wheel in a gold frame, turning over as it trots
# =================================================================================================
def whetstone():
    def draw(k=None, t=0.0, d=(0, 0), sparks=0.0):
        f = Fig()
        x, y = d
        cx, cy = 8.5 + x, 5 + y
        a = 2 * math.pi * t
        legs(f, (4 + x, 12.5 + x), 12 + y, 17, k, 2.6, 2.2, far=1)
        f.ball(cx + 1.2, cy, 6.6, 7.5, "marble_dark", lo=2, hi=4)
        f.ball(cx - 0.8, cy, 7.0, 7.5, "marble", lo=2, hi=5)
        # Teeth on the rim and veins on the face, that run round with it.
        for i in range(6):
            b = a + i * math.pi / 3
            for r, s in ((6.4, 1), (5.4, 2)):
                q = (round(cx - 0.8 + r * math.cos(b)), round(cy + r * math.sin(b)))
                if q in f.px:
                    f.put(q[0], q[1], "marble", s)
        f.ball(cx - 0.8, cy, 3.3, 3.3, "gold", lo=2, hi=4)
        opal(f, cx - 0.8, cy, 1.7, t, setting=False)
        # The trough it turns in, brimming with light.
        f.g(round(cx) - 8, round(cy) + 5, [
            "4c.........c43",
            "34ccdccdcddc32",
            ".333333333321.",
            "..22222222211.",
        ], "gold", "sp_sea", rim=True)
        # The crank.
        hx, hy = cx - 0.8 + 5.4 * math.cos(a), cy + 5.4 * math.sin(a)
        f.limb([(cx - 0.8, cy), (hx, hy)], "gold", 1)
        f.g(round(hx) - 1, round(hy) - 1, ["45", "34"], "gold", rim=True)
        for i in range(int(sparks * 12)):
            u = (t * 3 + i * 0.618) % 1.0
            b = -0.9 + 1.0 * rnd(i, 3)
            f.put(round(cx + 6.5 + 9 * u * math.cos(b)), round(cy - 1 + 8 * u * math.sin(b) + 7 * u * u), ("sp_rose", "gold", "opal")[i % 3], 5 if u < 0.5 else 4)
        return f
    A = {"idle": loop(8, lambda t: draw(t=t / 6, d=(0, 1 if 0.4 < t < 0.9 else 0))),
         "walk": [draw(k=i / 8, t=i / 8, d=(0, (0, 0, -1, -1)[i % 4])) for i in range(8)],
         "wind": [draw(t=0.2, sparks=0.4), draw(t=0.45, sparks=0.8)],
         "hit": [draw(t=0.6, sparks=1.0), draw(t=0.8, sparks=1.0), draw(t=0.95, sparks=1.0)]}
    PACK.add("whetstone", 18, 40, A, (15, 7))


# =================================================================================================
# SCAPEGOAT: a marble goat hung with everyone's troubles
# =================================================================================================
def scapegoat():
    def horn(f, x, y, R=5.0, dark=0):
        """A great ringed horn: a full turn and more, coiling in on itself."""
        near = {}
        for i in range(60):
            u = i / 59.0
            a = -0.55 - u * 7.0
            r = R * (1 - 0.72 * u)
            px, py, w = x + r * math.cos(a), y + r * math.sin(a), 1.75 - 1.15 * u
            for Y in range(math.floor(py - w), math.ceil(py + w) + 1):
                for X in range(math.floor(px - w), math.ceil(px + w) + 1):
                    if math.hypot(X - px, Y - py) <= w:
                        near[X, Y] = ("gold", max(1, min(5, round(3.4 - 0.9 * (Y - py) / w - 0.4 * (Y - y) / R - dark - (1.3 if int(u * 17) % 3 == 2 else 0)))))
        f.paint(near)

    def draw(k=None, t=0.0, d=(0, 0), head=(0, 0)):
        f = Fig()
        x, y = d

        def leg(hx, ph, dark):
            dx, up = gait(k, ph, 2.8, 2.6)
            fy = 23 - round(up)
            f.limb([(hx + x, 14 + y), (hx + dx * 0.4 + x - 0.8, (15 + fy) / 2 + y * 0.5), (hx + dx + x, fy - 1)], "marble", 3, dark=dark)
            X = round(hx + dx + x)
            f.paint({(X + i, fy - j): ("gold", max(1, (4, 3, 2)[i + 1] - dark + j)) for i in (-1, 0, 1) for j in (0, 1)}, True)
        leg(5, 0.5, 1); leg(14, 0.0, 1)
        wag = round(math.sin(2 * math.pi * t))
        f.g(-3 + x, 5 + y + wag, [".34", "344", "233", ".12"], "marble", rim=True)
        marble(f, 7.5 + x, 11 + y, 8.6, 5.8, 6)
        marble(f, 14 + x, 10.5 + y, 4.8, 5.8, 8, veins=0)
        leg(2, 0.0, 0); leg(12, 0.5, 0)
        # One gold girth, and other people's troubles hung from it, each with its own small light.
        band(f, 2 + x, 12 + x, 10 + y, 2, 1.0)
        f.box(6 + x, 4 + y, 8 + x, 10 + y, "gold", 2, 4)
        sway = math.sin(2 * math.pi * (t if k is None else k))
        for i, (tx, ty) in enumerate(((3, 14), (7, 15), (11, 14))):
            X, Y = round(tx + x + sway * 0.8), ty + round(y)
            f.dot("gold", 3, (round((tx + x + X) / 2), Y - 2)); f.dot("gold", 1, (X, Y - 1))
            f.g(X - 1, Y, ["abb", "bcb", ".b."] if (i + int(t * 6)) % 3 else ["bcc", "cdc", ".c."], "gold", ("sp_sea", "sp_rose", "sp_sea")[i], rim=True)
        opal(f, 7 + x, 6 + y, 1.6, t)
        # The neck, then the head, low and patient beside its horn.
        hx, hy = round(18 + x + head[0]), round(5 + y + head[1])
        f.limb([(14 + x, 9 + y), (hx - 0.5, hy + 1)], "marble", 6)
        horn(f, hx + 1.5, hy - 5, 4.0, 1)
        f.g(hx - 2, hy - 4, [
            "..34444...",
            ".34444443.",
            "2344444433",
            "23344##433",
            ".2333#b433",
            "..23344433",
            "...1233#2.",
            ".....211..",
        ], "marble", "sp_rose", rim=True)
        f.put(hx + 4, hy, "opal", 5)
        f.put(hx + 4, hy + (1 if t < 0.5 else 2), "sp_sea", 4)
        horn(f, hx - 2.5, hy - 2.5, 5.4)
        for j, w in enumerate((3, 2, 1)):
            for i in range(w):
                f.put(hx + 3 + i, hy + 4 + j, "gold", 4 - j)
        return f
    A = {"idle": loop(6, lambda t: draw(t=t, head=(0, (0, 0, 1, 1, 1, 0)[int(t * 6)]))),
         "walk": [draw(k=i / 8, t=i / 8, d=(0, (0, 0, -1, -1)[i % 4]), head=(0, (0, 1, 1, 0)[i % 4])) for i in range(8)]}
    PACK.add("scapegoat", 24, 56, A, (8, 4))


# =================================================================================================
# ICONS
# =================================================================================================
def duplicate(f):  # one figure, and the same again made of light
    f.g(1, 1, [
        "........dd....",
        ".......dccd...",
        "...44..dbbd...",
        "..3445.ccdccc.",
        "..2334dcddcccc",
        "..3344.cdddccb",
        ".344433dcddccb",
        "24444433dddc.b",
        "24344423.ddc.b",
        "2.3443.2.dcc..",
        "2.3443.2.d.c..",
        "..34.3...d.c..",
        "..23.2...c.b..",
        ".hiiiihhiiihh.",
    ], "marble", "sp_sea", "gold")


def wall_in(f):  # a wedge coming down into the gap left for it
    f.g(1, 1, [
        "....h....h....",
        "...hih..hih...",
        "....i....i....",
        "..............",
        "..5555555555..",
        "..4444444443..",
        "3..34cddc33..3",
        "44..3dWWd3..44",
        "4442.cddc.2333",
        "44432.33.12333",
        "444331..122333",
        "33333122123332",
        "33332122122332",
        "22221111112221",
    ], "marble", "sp_rose", "gold")


def hone(f):  # an edge laid to the wheel, and the light that flies off it
    f.g(1, 1, [
        "..........j..5",
        ".....d.....454",
        "...d...j..454.",
        ".......d.454..",
        ".j..d...454...",
        "...j.d.454.d..",
        ".hiiih.44..j..",
        "h54443hd......",
        "i44hh43i.d....",
        "i4hjjh3i......",
        "i4hjih2i...d..",
        "i43hh22h......",
        "h33222hg......",
        ".hhihhg.......",
    ], "marble", "sp_rose", "gold")


# =================================================================================================
# EFFECTS
# =================================================================================================
def block(t):
    """The wall block a Keystone leaves: one tile of floor, and some height over that."""
    f = Fig()
    tex = vein(4)
    for y in range(4, 26):
        for x in range(4, 20):
            if y < 11:
                c = 4 + (1 if y == 5 and x < 14 else 0) + tex(x, y) * 0.8
            else:
                c = 2 + (1 if x < 6 else 0) - (1 if y > 22 or x > 17 else 0)
            f.put(x, y, "marble", max(1, round(c)))
    # Courses of cut stone either side, and the wedge between them.
    for x in list(range(4, 9)) + list(range(15, 20)):
        f.put(x, 18, "marble", 1)
        f.put(x, 19, "marble", 3)
    slab(f, [(5.5, 11.5), (18.5, 11.5), (15.5, 26), (8.5, 26)], 2, hi=5, dark=-0.5, veins=0)
    f.dot("marble_dark", 1, (8, 17), (9, 18), (10, 18), (13, 18), (14, 18), (15, 17))
    for x in range(8, 16):
        f.put(x, 15, "marble", 2)
    opal(f, 11.5, 21.5, 1.7, t)
    # Gold along the top's edges, thick at the corners.
    for x in range(4, 20):
        f.put(x, 4, "gold", 5 if x < 12 else 4)
        f.put(x, 11, "gold", 4 if x < 14 else 3)
        f.put(x, 12, "gold", 1)
    for y in range(4, 12):
        f.put(4, y, "gold", 4)
        f.put(19, y, "gold", 3)
    for x, y in ((5, 5), (18, 5), (5, 10), (18, 10), (4, 13), (19, 13), (4, 25), (5, 25), (18, 25), (19, 25), (4, 24), (19, 24)):
        f.put(x, y, "gold", 4 if x < 10 else 3)
    return fx.lined(f.px)


def egg_burst(k, n=10):
    """The shell flies open: light first, then the pieces, over a 72 px cell; `k` counts the frames."""
    u, px, c = k / (n - 1), {}, 36
    R = 8 + 24 * (1 - (1 - u) ** 2)
    for y in range(72):
        for x in range(72):
            d = math.hypot(x - c, (y - c) * 1.05)
            if u < 0.35 and d < 15 - 14 * u:
                px[x, y] = ("opal", 5) if d < 11 - 14 * u else ("sp_rose", 4)
            elif abs(d - R) < 2.6 * (1 - u) and fx.dither(x, y) > u * 0.9:
                px[x, y] = ("sp_sea" if math.sin(math.atan2(y - c, x - c) * 3 + 6 * u) > 0 else "sp_rose", 5 if u < 0.4 else 4 if u < 0.7 else 3)
    # Rays between the pieces.
    for i in range(9):
        a = i * math.tau / 9 + 0.3
        if u < 0.6:
            for q in range(int(10 + 10 * u), int(16 + 26 * u * (0.7 + 0.5 * rnd(i, 4)))):
                px[round(c + q * math.cos(a)), round(c + q * math.sin(a))] = ("opal", 5 if q % 3 else 4)
    f = Fig()
    f.px = px
    for i in range(13):
        a = -math.pi * (0.02 + 0.96 * i / 12) + 0.25 * (rnd(i, 1) - 0.5)
        v = 24 + 12 * rnd(i, 2)
        x, y = c + (6 + v * u) * math.cos(a), c + (6 + v * u) * math.sin(a) + 26 * u * u
        s = (4.2 + 2.2 * rnd(i, 3)) * (1 - 0.7 * u)
        w = a + 5 * u * (1 if i % 2 else -1)
        if s > 0.8:
            pts = [(x + s * m * math.cos(w + q), y + s * m * math.sin(w + q)) for q, m in ((0, 1.2), (2.0, 1.0), (4.1, 1.1))]
            slab(f, pts, i, hi=5, veins=0)
    return f.px


def crumble(k, n=8):
    """A Special used up: its marble slides down into a heap of dust with the light going up out of it. 40 px cell."""
    u, f = k / (n - 1), Fig()
    for i in range(26):
        x0, y0 = 11 + 18 * rnd(i, 1), 8 + 22 * rnd(i, 2)
        fall = min(1.0, max(0.0, u * 1.7 - 0.5 * (y0 - 8) / 22))
        x, y = x0 + (x0 - 20) * 0.5 * fall, y0 + (32 - y0) * fall * fall
        s = (2.4 + 1.6 * rnd(i, 3)) * (1 - 0.7 * u)
        if s < 0.9 or u > 0.8 and i % 2:
            f.put(round(x), round(y), "marble" if i % 4 else "gold", 3)
            continue
        slab(f, [(x - s, y - s * 0.6), (x + s * 0.6, y - s), (x + s, y + s * 0.5), (x - s * 0.4, y + s)], i, "marble" if i % 5 else "gold", hi=5, veins=0)
    for i in range(14):
        v = (u * 1.3 + 0.12 * rnd(i, 7))
        if 0.1 < v < 1.1:
            f.put(round(20 + 16 * (rnd(i, 5) - 0.5) + 2 * math.sin(v * 6 + i)), round(26 - 24 * v * (0.6 + 0.5 * rnd(i, 6))), "sp_rose" if i % 2 else "sp_sea", 5 if v < 0.6 else 3)
    return f.px


def build():
    hero_egg()
    duplicator()
    keystone()
    whetstone()
    scapegoat()
    for name, fn in (("duplicate", duplicate), ("wall_in", wall_in), ("hone", hone)):
        icon("icon_" + name, fn)


def build_fx():
    fx.sheet("keystone_block", 28, [[{(x + 2, y): c for (x, y), c in block(i / 6).items()} for i in range(6)]], names=["block"])
    fx.sheet("egg_burst", 72, [[egg_burst(k) for k in range(10)]], names=["burst"])
    fx.sheet("crumble_specials", 40, [[crumble(k) for k in range(8)]], names=["marble"])
