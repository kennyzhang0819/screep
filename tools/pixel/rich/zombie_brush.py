"""What the big zombies are made of: flesh in one relief with torn places, stitches and bare ribs, and what is nailed into it:
graves, boards, chains, plate, bells. On top of the Titan's brushes: every piece is drawn in its part's own coordinates and put
in place by a `Place`, lit from above and ahead whatever way it is turned. See docs/rich-style.md."""
import functools, math
import numpy as np
from scipy.ndimage import distance_transform_edt
import core
from beast_titan_brush import Place, Sheet, fill, line, smooth
from core import rnd

core.RAMPS.update({
    # dead skin in three states, duller than leaf or poison
    "z_hide": ["#111c1b", "#233a37", "#3d5c4a", "#64855a", "#97ae70", "#cfd99c"],
    "z_pale": ["#1f1d2a", "#3f4150", "#6a7074", "#969e90", "#c2c7ad", "#ecebd0"],
    "z_bruise": ["#170f26", "#2f2045", "#503766", "#775488", "#a583ac", "#dac3d6"],
    "z_meat": ["#1f0b18", "#451629", "#7a2738", "#ac4746", "#d98468", "#f5c9a0"],
    "z_hole": ["#0d0812", "#170d1b", "#241327", "#3a1d33", "#5a2c40", "#824250"],
    "z_grow": ["#1b1038", "#38206a", "#5d3a9e", "#8a62cc", "#bb9bec", "#ecdcff"],
    "z_moss": ["#1a1c12", "#363a1c", "#585d28", "#808339", "#adaa58", "#dcd58e"],
    "z_iron": ["#131217", "#292a33", "#454852", "#686c74", "#989b9c", "#d2d2c8"],
    "z_rust": ["#210e0c", "#4b1e14", "#7f351a", "#b45a26", "#dc8c43", "#f6c67c"],
    "z_grave": ["#1b1b22", "#35363d", "#595a5e", "#828280", "#aeaca2", "#dad6c6"],
    "z_wood": ["#1a0f10", "#36211c", "#573829", "#7d5539", "#a87a50", "#d3aa74"],
    "z_soil": ["#150e10", "#2b1d1b", "#46302a", "#664939", "#8a674c", "#b59068"],
    "z_bell": ["#20150f", "#4a3018", "#7b5524", "#ad8133", "#d9b254", "#f8e59a"],
    "z_shroud": ["#1b171d", "#3b343b", "#645a5c", "#91857d", "#bdb09c", "#e6dbc0"],
})
HIDE, FRESH, PALE, BRUISE, MEAT, HOLE, GROW, MOSS = "z_hide", "rot", "z_pale", "z_bruise", "z_meat", "z_hole", "z_grow", "z_moss"
IRON, RUST, GRAVE, WOOD, SOIL, BELL, SHROUD, BONE = "z_iron", "z_rust", "z_grave", "z_wood", "z_soil", "z_bell", "z_shroud", "bone"
SKINS = (HIDE, FRESH, PALE, BRUISE)
LIGHT = (0.40, -0.80, 0.45)


def part(draw):
    """A part drawn once for every way it is asked for."""
    @functools.lru_cache(None)
    def made(*a):
        s = Zed()
        draw(s, *a)
        return s
    return made


def scaled(X, k):
    """The same place for something drawn at another size."""
    return lambda p: X((p[0] * k, p[1] * k))


def back(X):
    """From the picture to the part's own coordinates."""
    (ox, oy), (ax, ay), (bx, by) = X((0, 0)), X((1, 0)), X((0, 1))
    ax, ay, bx, by = ax - ox, ay - oy, bx - ox, by - oy
    d = ax * by - bx * ay
    return lambda x, y: (((x - ox) * by - (y - oy) * bx) / d, ((y - oy) * ax - (x - ox) * ay) / d)


def ragged(pts, amp=1.2, step=3.0, seed=0):
    """An outline torn in and out."""
    out, k = [], 0
    for a, b in zip(pts, pts[1:] + pts[:1]):
        d = math.dist(a, b)
        n = max(1, round(d / step))
        for i in range(n):
            t, w = i / n, amp * (1 if k % 2 else -1) * (0.35 + rnd(k, seed, 3))
            k += 1
            out.append((a[0] + (b[0] - a[0]) * t + (b[1] - a[1]) / (d or 1) * w, a[1] + (b[1] - a[1]) * t - (b[0] - a[0]) / (d or 1) * w))
    return out


class Zed(Sheet):
    def dimmer(self):
        return Zed(Sheet.dimmer(self).px)

    def rows(self, by):
        return Zed(Sheet.rows(self, by).px)

    def columns(self, by):
        return Zed(Sheet.columns(self, by).px)

    def flesh(self, X, forms, base=2.55, gain=2.9, grain=0.5, size=3.2, seed=0, hi=4, dark=9):
        """One body of several forms (outline, ramp, how round, how high) that flow into one another. No form has a line of
        its own: where one stands well over another there is a crease."""
        high, whose = {}, {}
        for i, (pts, ramp, R, z) in enumerate(forms):
            cells = fill(smooth([X(p) for p in pts], 5), 5)
            x0, y0 = min(x for x, _ in cells) - 1, min(y for _, y in cells) - 1
            grid = np.zeros((max(y for _, y in cells) - y0 + 2, max(x for x, _ in cells) - x0 + 2), bool)
            for x, y in cells:
                grid[y - y0, x - x0] = True
            far = distance_transform_edt(grid)
            for x, y in cells:
                t = min(1.0, far[y - y0, x - x0] / R)
                h = z + R * 0.62 * math.sqrt(max(0.0, 1 - (1 - t) ** 2))
                if h >= high.get((x, y), -99):
                    high[x, y], whose[x, y] = h, i
        near = [(a, b, 4 if not (a or b) else 2 if not (a and b) else 1) for a in (-1, 0, 1) for b in (-1, 0, 1)]
        h = {(x, y): sum(w * high.get((x + a, y + b), v - 1.2) for a, b, w in near) / 16 for (x, y), v in high.items()}
        own, out = back(X), {}
        for (x, y), v in h.items():
            gx, gy = ((h.get((x + a, y + b), v - 1.4) - h.get((x - a, y - b), v - 1.4)) / 2 for a, b in ((1, 0), (0, 1)))
            s = (-gx * LIGHT[0] - gy * LIGHT[1] + LIGHT[2]) / math.sqrt(gx * gx + gy * gy + 1)
            over = max(0.0, max(high.get((x + a, y + b), 0) - high[x, y] for a, b in ((0, -1), (0, -2), (1, 0), (-1, 0))))
            u, w = own(x, y)
            j = math.floor(w / (size * .75))
            n = rnd(math.floor((u + j % 2 * size * .5) / size) + 90, j + 90, seed) - .5
            k = base + gain * (s - 0.42) - 0.5 * min(3, over) + grain * 2 * (n if abs(n) > .28 else 0)
            out[x, y] = (forms[whose[x, y]][1], max(1, min(hi, round(k))))
        for (x, y), i in whose.items():
            if any(whose.get((x + a, y + b), i) > i and high[x + a, y + b] > high[x, y] + 1.6 for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out[x, y] = (out[x, y][0], 0)
        self.lay(out, dark)

    def change(self, cells, by):
        for q in cells:
            c = self.px.get(q)
            if isinstance(c, tuple) and c[1] > 0:
                self.px[q] = (c[0], max(1, min(5, c[1] + by)))

    def patch(self, X, pts, ramp, by=0, amp=1.1, seed=0, lip=True, on=None):
        """Another skin, or what is under it, in a torn outline: the upper edge throws a shadow in, the lower one catches light."""
        cells = {q for q in fill([X(p) for p in ragged(pts, amp, 3, seed)]) if isinstance(self.px.get(q), tuple) and self.px[q][1] > 0 and (on is None or self.px[q][0] in on)}
        for x, y in cells:
            top = lip and ((x, y - 1) not in cells or (x - 1, y) not in cells and (x + y) % 2)
            self.px[x, y] = (ramp, 1 if top else max(1, min(5, self.px[x, y][1] + by)))
        if lip:
            self.change({(x, y + 1) for x, y in cells} - cells, 1)
        return cells

    def meat(self, X, pts, deg, seed=0, gap=2.6, by=0):
        """The hide is off: strands of muscle along `deg`, pale where they end."""
        cells = self.patch(X, pts, MEAT, by, 1.4, seed)
        own, a = back(X), math.radians(deg)
        for x, y in cells:
            u, v = own(x, y)
            along, across = u * math.cos(a) + v * math.sin(a), -u * math.sin(a) + v * math.cos(a)
            k = (across + .7 * math.sin(along * .35 + seed)) / gap
            s = self.px[x, y][1]
            if (x, y - 1) in cells:
                self.px[x, y] = (MEAT, max(1, min(4, s + (-1 if k % 1 < .36 else 1 if k % 1 > .74 else 0))))
        return cells

    def ribs(self, X, pts, bones, w=2.6, seed=0):
        """A hole into the dark with ribs across it."""
        cells = self.patch(X, pts, HOLE, -1, 1.2, seed)
        for b in bones:
            self.spine(X, b, w, w * .55, BONE, 3, 3)
        return cells

    def stitch(self, X, pts, thread=SHROUD, gap=3.6, long=2.1):
        """A seam sewn shut."""
        P = smooth(pts, 6, False)
        self.crack(X, *P)
        run = 0.0
        for a, b in zip(P, P[1:]):
            d = math.dist(a, b) or 1
            run += d
            if run >= gap:
                run -= gap
                nx, ny = -(b[1] - a[1]) / d * long, (b[0] - a[0]) / d * long
                L = line(X((b[0] - nx, b[1] - ny)), X((b[0] + nx, b[1] + ny)))
                for i, q in enumerate(L):
                    if q in self.px:
                        self.px[q] = (thread, 4 if i < len(L) - 1 else 2)

    def sores(self, X, *pts, ramp=MEAT):
        for i, p in enumerate(pts):
            x, y = (round(v) for v in X(p))
            for a, b, s in ((0, 0, 1), (1, 0, 2), (0, 1, 3), (1, 1, 3)) + (((2, 0, 3), (2, 1, 2)) if i % 2 else ()):
                if (x + a, y + b) in self.px:
                    self.px[x + a, y + b] = (ramp, s)

    def veins(self, X, *lines, ramp=GROW, step=2):
        for pts in lines:
            P = [X(p) for p in pts]
            for a, b in zip(P, P[1:]):
                for q in line(a, b):
                    if q in self.px and self.px[q][0] in SKINS and self.px[q][1] > 0:
                        self.px[q] = (ramp, max(1, min(4, self.px[q][1] + step - 2)))

    def plate(self, X, pts, step=3, fold=None, rust=0.5, seed=0, rivets=(), ramp=IRON):
        """Iron, eaten by rust from its lower edge."""
        self.slab(X, pts, ramp, step, fold)
        cells = {q for q in fill([X(p) for p in pts])}
        own = back(X)
        lo, hi = min(p[1] for p in pts), max(p[1] for p in pts)
        for x, y in cells:
            u, v = own(x, y)
            k = (v - lo) / max(1, hi - lo)
            if k + .5 * (rnd(math.floor(u / 2.2) + 50, seed, 4) - .5) + .18 * (rnd(math.floor(u / 2) + 50, math.floor(v / 2) + 50, seed) - .5) > 1 - rust:
                self.px[x, y] = (RUST, self.px[x, y][1])
        for p in rivets:
            x, y = (round(v) for v in X(p))
            self.px[x, y] = (ramp, 5); self.px[x + 1, y + 1] = (ramp, 1)

    def board(self, X, a, b, w, step=3, nails=True, ramp=WOOD, split=0):
        """A coffin board from a to b: grain along it, its end broken."""
        d = math.dist(a, b)
        ux, uy = (b[0] - a[0]) / d, (b[1] - a[1]) / d
        at = lambda u, v: (a[0] + ux * u - uy * v, a[1] + uy * u + ux * v)
        h = w / 2
        self.slab(X, [at(0, -h), at(d - 1 - split, -h), at(d, -h * .3), at(d - 2 - split, h * .1), at(d - 1, h), at(0, h)], ramp, step)
        for v, u0, u1 in ((-h * .25, .12, .6), (h * .4, .35, .9)):
            self.stroke(X, [at(d * u0, v), at(d * u1, v)], ramp, step - 1)
        if nails:
            for u in (2.2, d - 4):
                self.dots(IRON, 5, X(at(u, -h * .2)))

    def tomb(self, X, p, w, h, deg=0, top="arch", step=3, mark="cross", moss=0):
        """A gravestone standing on p, its side to us in the dark."""
        Y = lambda q: X(Place(p, deg)(q))
        a = w / 2
        if top == "cross":
            t, s = w * .17, h * .34
            face = [(-t, 0), (-t, -h + s + t), (-a, -h + s + t), (-a, -h + s - t), (-t, -h + s - t), (-t, -h), (t, -h), (t, -h + s - t), (a, -h + s - t), (a, -h + s + t), (t, -h + s + t), (t, 0)]
        elif top == "arch":
            face = [(-a, 0), (-a, -h * .72), (-a * .7, -h * .92), (0, -h), (a * .7, -h * .92), (a, -h * .72), (a, 0)]
        elif top == "broken":
            face = [(-a, 0), (-a, -h), (-a * .5, -h * .97), (-a * .15, -h * .78), (a * .3, -h * .8), (a * .55, -h * .62), (a, -h * .6), (a, 0)]
        else:
            face = [(-a, 0), (-a * .9, -h * .8), (0, -h), (a * .9, -h * .8), (a, 0)]
        self.slab(Y, [(x - 2.2, y + .3) for x, y in face], GRAVE, max(1, step - 2))
        self.slab(Y, face, GRAVE, step, dark=1)
        if mark == "cross":
            self.stroke(Y, [(0, -h * .82), (0, -h * .4)], GRAVE, 1); self.stroke(Y, [(-a * .45, -h * .66), (a * .45, -h * .66)], GRAVE, 1)
        elif mark == "lines":
            for i, k in enumerate((.7, .54, .38)):
                self.stroke(Y, [(-a * .5, -h * k), (a * (.5 - .3 * (i == 1)), -h * k)], GRAVE, step - 2)
        elif mark == "crack":
            self.crack(Y, (-a * .2, -h * .95), (a * .1, -h * .7), (-a * .3, -h * .5), (0, -h * .25))
        for i in range(moss):
            self.tuft(Y, (-a + w * (i + .5) / moss, 0), 270 + 30 * (rnd(i, w, 3) - .5), 3 + 3 * rnd(i, h, 5), 2.6, MOSS, 2 + i % 2, .1)

    def shelf(self, X, p, w, deg=0, ramp=GROW, step=3):
        """A bracket fungus: a cap seen from a little below, gills under it."""
        Y = lambda q: X(Place(p, deg)(q))
        a = w / 2
        self.slab(Y, [(-a, 0), (-a * .7, -w * .26), (0, -w * .36), (a * .75, -w * .24), (a, 0), (a * .3, w * .1), (-a * .5, w * .1)], ramp, step)
        n = max(2, int(w / 2.4))
        for i in range(n):
            u = -a * .7 + 1.4 * a * (i + .5) / n
            self.stroke(Y, [(u, w * .14), (u * .8, w * .26)], BONE if i % 2 else ramp, 2 if i % 2 else 1)

    def turned(self, X, prof, ramp, bands=(), steps=(1, 2, 3, 4, 5, 4, 3, 2), base=0, dark=9):
        """Something round about its own axis (a bell, a lantern's cap): `prof` is [(v, half width)], light stands in upright bands."""
        poly = [(-w, v) for v, w in prof] + [(w, v) for v, w in prof[::-1]]
        cells, own, out = fill([X(p) for p in poly]), back(X), {}
        side = 1 if X((1, 0))[0] >= X((0, 0))[0] else -1
        for x, y in cells:
            u, v = own(x, y)
            for (v0, w0), (v1, w1) in zip(prof, prof[1:]):
                if v <= v1:
                    break
            w = w0 + (w1 - w0) * max(0, min(1, (v - v0) / ((v1 - v0) or 1)))
            k = max(0, min(.999, (side * u / max(.5, w) + 1) / 2))
            s = steps[int(k * len(steps))] + base
            for b0, b1, by in bands:
                if b0 <= v < b1:
                    s += by
            out[x, y] = (ramp, max(1, min(5, s)))
        self.lay(out, dark)

    def chain(self, pts, ramp=IRON, step=4, gap=4.0, lay=9):
        """Links along a line of the picture: one flat, one on edge."""
        path = [q for a, b in zip(pts, pts[1:]) for q in [(a[0] + (b[0] - a[0]) * i / 12, a[1] + (b[1] - a[1]) * i / 12) for i in range(12)]] + [pts[-1]]
        run, n = gap, 0
        for a, b in zip(path, path[1:]):
            d = math.dist(a, b)
            run += d
            if run < gap:
                continue
            run -= gap
            x, y = round(a[0]), round(a[1])
            up = abs(b[1] - a[1]) > abs(b[0] - a[0])
            if n % 2:
                link = {(0, -1): 4, (0, 0): 3, (0, 1): 2, (0, 2): 1} if up else {(-1, 0): 2, (0, 0): 4, (1, 0): 3, (2, 0): 2}
            elif up:
                link = {(-1, -1): 4, (0, -1): 5, (1, -1): 3, (-1, 0): 3, (1, 0): 2, (-1, 1): 3, (1, 1): 2, (-1, 2): 2, (0, 2): 2, (1, 2): 1}
            else:
                link = {(-1, -1): 4, (0, -1): 5, (1, -1): 4, (2, -1): 3, (-1, 0): 3, (2, 0): 2, (-1, 1): 2, (0, 1): 2, (1, 1): 2, (2, 1): 1}
            n += 1
            self.lay({(x + i, y + j): (ramp, max(1, min(5, s + step - 4))) for (i, j), s in link.items()}, lay)

    def nails(self, X, *pts):
        """Coffin nails driven in, their shadow under them."""
        for p in pts:
            x, y = (round(v) for v in X(p))
            self.px[x, y] = (IRON, 5); self.px[x + 1, y] = (IRON, 3); self.px[x, y + 1] = (IRON, 1)

    def eye(self, X, p, name="zombie_big"):
        x, y = (round(v) for v in X(p))
        core.set_eye(self.px, x, y, name)
        self.px.update({q: ("white", 4) for q, v in self.px.items() if v == core.WHITE})


def zombie_head(c, X, k, eye, seed=2, tooth=True, crown=1.0):
    """The face all zombies share, `k` times 17 pixels high, the neck at 0 (docs/rich-style.md, The zombies' face): a round skull,
    high behind the brow; a stub of a nose; one big upright eye under one dark line; hollow cheeks; a short shut mouth with one
    tooth over the lip. `crown`: how high the skull is, for who stands in crowds. Hats, hair, scars and straps go on top of it."""
    x = scaled(X, k)
    c.flesh(x, [
        ([(-4, -1), (-6, -6), (-4.6, -8 - 3.6 * crown), (0, -8 - 6.6 * crown), (5.4, -8 - 6.8 * crown), (9.6, -8 - 4 * crown), (11, -8), (11.4, -5), (12.8, -3.4), (11, -1.8), (10.6, 1), (5, 2), (-2, 2)], FRESH, 7 * k, 0),
        ([(3, -10.6), (8, -11), (11.4, -9.4), (11, -7.6), (4, -8)], FRESH, 2 * k, 1.6 * k),
        ([(9, -5.4), (12, -5), (13, -3.2), (10.6, -1.8), (9, -3)], FRESH, 1.6 * k, 1.4 * k),
    ], seed=seed, size=2.4, base=2.9)
    c.flesh(x, [([(-1, -.6), (4, 1), (11, .6), (12, 2.6), (9.6, 5.4), (4, 5.8), (-1, 3)], FRESH, 3.4 * k, 0)], seed=seed + 1, size=2.4, base=2.5)
    c.stroke(x, [(4, .8), (7, 1.3), (11.6, .7)], FRESH, 0)
    c.change({(round(u), round(v)) for u, v in (x(q) for q in ((1, -3), (2, -2.4), (3, -1.8), (1.4, -2), (2.4, -1.2)))}, -1)  # hollow cheek
    if tooth:
        u, v = (round(q) for q in x((9, 1)))
        for j in range(max(1, round(1.8 * k))):
            for i in range(max(1, round(1.1 * k))):
                c.px[u + i, v - j] = (BONE, 4 if i else 5)
    c.eye(x, (5.4 if k < 1.1 else 5.2, -7.6), eye)


def hang(c, part_, at, sway, drop=22.0):
    """What hangs from `at` swings: every row a little farther than the one over it."""
    c.stamp(part_.rows(lambda y: sway * (max(0, y) / drop) ** 1.3), at)


def figure(c, middle, ground, n):
    """The finished picture as a core.Fig on its canvas."""
    f = core.Fig()
    f.paint({(u - middle + n // 2, v - ground + n): s for (u, v), s in c.px.items()}, False)
    return f


def wave(k, lag=0.0):
    return math.sin(2 * math.pi * (k - lag))
