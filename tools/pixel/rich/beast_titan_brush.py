"""The Titan's brushes. Everything is a small angular piece in a part's own coordinates, put in place by a `Place` (turn and
move) and lit by its edges, so a part can turn and keeps its pieces. Pixels are {(x, y): (ramp, step)}, like core.Fig's."""
import math
from core import keyed, rnd


class Place:
    """Local (0, 0) goes to `at`, turned `deg` clockwise; `up` nests it in another."""

    def __init__(self, at=(0, 0), deg=0.0, up=None):
        a = math.radians(deg)
        self.c, self.s, self.at, self.up = math.cos(a), math.sin(a), at, up

    def __call__(self, p):
        q = (self.at[0] + p[0] * self.c - p[1] * self.s, self.at[1] + p[0] * self.s + p[1] * self.c)
        return self.up(q) if self.up else q


def inside(pts, x, y):
    hit = False
    for (ax, ay), (bx, by) in zip(pts, pts[-1:] + pts[:-1]):
        if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax:
            hit = not hit
    return hit


NINE = [(a, b) for a in (-0.33, 0, 0.33) for b in (-0.33, 0, 0.33)]


def fill(pts, need=5):
    """The pixels a polygon covers by half or more."""
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    return {(x, y) for y in range(math.floor(min(ys)) - 1, math.ceil(max(ys)) + 2) for x in range(math.floor(min(xs)) - 1, math.ceil(max(xs)) + 2)
            if sum(inside(pts, x + a, y + b) for a, b in NINE) >= need}


def smooth(pts, n=4, closed=True):
    """A Catmull-Rom line through points."""
    m, out = len(pts), []
    for i in range(m if closed else m - 1):
        p0, p1, p2, p3 = (pts[(i + d) % m] if closed else pts[max(0, min(m - 1, i + d))] for d in (-1, 0, 1, 2))
        for k in range(n):
            t = k / n
            out.append(tuple(0.5 * (2 * p1[a] + (p2[a] - p0[a]) * t + (2 * p0[a] - 5 * p1[a] + 4 * p2[a] - p3[a]) * t * t
                                    + (3 * p1[a] - p0[a] - 3 * p2[a] + p3[a]) * t ** 3) for a in (0, 1)))
    return out if closed else out + [pts[-1]]


def line(a, b):
    n = max(1, int(max(abs(b[0] - a[0]), abs(b[1] - a[1])) + 0.5))
    return [(round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n)) for i in range(n + 1)]


class Sheet:
    """A picture of parts, or one part to be stamped on another."""

    def __init__(self, px=None):
        self.px = dict(px or {})

    def lay(self, cells, dark=2):
        """Lays a piece on: what it covers darkens round it by `dark` steps (9: to its material's line colour)."""
        if dark:
            for q in {q for x, y in cells for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))}:
                c = self.px.get(q)
                if isinstance(c, tuple) and q not in cells:
                    self.px[q] = (c[0], max(0, c[1] - dark))
        self.px.update(cells)

    def stamp(self, part, at=(0, 0), dark=9):
        dx, dy = round(at[0]), round(at[1])
        self.lay({(x + dx, y + dy): c for (x, y), c in part.px.items()}, dark)

    def dimmer(self):
        return Sheet({q: (r, max(min(1, s), s - 1)) for q, (r, s) in self.px.items()})

    def rows(self, by):
        """Every row moved sideways as a whole, `by(y)` pixels: how what hangs or stands swings."""
        return Sheet({(x + round(by(y)), y): c for (x, y), c in self.px.items()})

    def columns(self, by):
        return Sheet({(x, y + round(by(x))): c for (x, y), c in self.px.items()})

    # --- pieces ---

    def dots(self, ramp, step, *pts):
        for x, y in pts:
            self.px[round(x), round(y)] = (ramp, step)

    def stroke(self, X, pts, ramp, step):
        P = [X(p) for p in pts]
        for a, b in zip(P, P[1:]):
            self.dots(ramp, step, *line(a, b))

    def flat(self, X, pts, ramp, step):
        self.lay({q: (ramp, step) for q in fill([X(p) for p in pts])}, 9)

    def rows_of_letters(self, X, p, rows, *ramps, dark=9):
        x, y = (round(v) for v in X(p))
        self.lay({(x + i, y + j): c for (i, j), c in keyed(rows, ramps).items()}, dark)

    def slab(self, X, pts, ramp, step, fold=None, dark=9):
        """A plate or a stone: a light edge on top, a dark one below and behind. The side of the crease `fold` (a, b)
        away from the light is a step darker; which one that is, is the part's own, so it never flips as the part turns."""
        cells = fill([X(p) for p in pts])
        out = {}
        if fold:
            (ax, ay), (bx, by) = (X(p) for p in fold)
            lit = -(fold[1][1] - fold[0][1]) * 0.45 - (fold[1][0] - fold[0][0])
        for x, y in cells:
            s = step
            if fold and ((bx - ax) * (y - ay) - (by - ay) * (x - ax)) * lit < 0:
                s -= 1
            top, low, back = ((x + i, y + j) not in cells for i, j in ((0, -1), (0, 1), (-1, 0)))
            s += 1 if top and not low else -1 if low or back else 0
            out[x, y] = (ramp, max(1, min(5, s)))
        self.lay(out, dark)

    def spine(self, X, pts, w0, w1, ramp, step=3, tip=5):
        """A tusk, thorn or root along a bent line, from w0 wide to w1, lighter to the point."""
        P = [X(p) for p in smooth(pts, 6, False)]
        n, L, R = len(P), [], []
        for i, p in enumerate(P):
            a, b = P[max(0, i - 1)], P[min(n - 1, i + 1)]
            d, w = math.dist(a, b) or 1, (w0 + (w1 - w0) * i / (n - 1)) / 2
            nx, ny = -(b[1] - a[1]) / d * w, (b[0] - a[0]) / d * w
            L.append((p[0] + nx, p[1] + ny)); R.append((p[0] - nx, p[1] - ny))
        cells = fill(L + R[::-1], 4) | {(round(x), round(y)) for x, y in P}  # never broken, however thin
        out = {}
        for x, y in cells:
            t = min(range(n), key=lambda i: (P[i][0] - x) ** 2 + (P[i][1] - y) ** 2) / (n - 1)
            s = step + (tip - step) * t * t + (1 if (x, y - 1) not in cells else -1 if (x, y + 1) not in cells or (x - 1, y) not in cells else 0)
            out[x, y] = (ramp, max(1, min(5, round(s))))
        self.lay(out, 9)

    def tuft(self, X, p, deg, l, w, ramp, step, bend=0.0, dark=2):
        """A bent wedge of hair or grass, light on its upper side."""
        a, h = math.radians(deg), w / 2
        dx, dy = math.cos(a), math.sin(a)
        nx, ny = -dy, dx
        m = (p[0] + dx * l * .55 + nx * bend * l * .25, p[1] + dy * l * .55 + ny * bend * l * .25)
        t = (p[0] + dx * l + nx * bend * l, p[1] + dy * l + ny * bend * l)
        cells = fill([X(q) for q in ((p[0] - nx * h, p[1] - ny * h), (m[0] - nx * h * .75, m[1] - ny * h * .75), t,
                                     (m[0] + nx * h * .75, m[1] + ny * h * .75), (p[0] + nx * h, p[1] + ny * h))], 4)
        out = {}
        for x, y in cells:
            top, low = (x, y - 1) not in cells, (x, y + 1) not in cells
            s = step + (1 if (top or (x + 1, y) not in cells) and not low else -1 if low or (x - 1, y) not in cells else 0)
            out[x, y] = (ramp, max(1, min(5, s)))
        self.lay(out, dark)

    def pelt(self, X, pts, ramp, flow, light, steps=(1, 3), l=11, w=5.4, gap=5.2, seed=0):
        """Fur over an area: tufts in three sizes that lie on each other like shingles. `flow(x, y)` is their direction,
        `light(x, y)` 0..1 how lit the body is there."""
        x0, y0, x1, y1 = min(p[0] for p in pts), min(p[1] for p in pts), max(p[0] for p in pts), max(p[1] for p in pts)
        fur, T, j, y = Sheet({q: (ramp, 1) for q in fill([X(p) for p in pts])}), [], 0, y0
        while y <= y1:
            x, i = x0 + (gap / 2 if j % 2 else 0), 0
            while x <= x1:
                u, v = x + (rnd(i, j, seed) - .5) * gap * .8, y + (rnd(i, j, seed + 1) - .5) * gap * .6
                if inside(pts, u, v):
                    a = math.radians(flow(u, v))
                    T.append((-u * math.cos(a) - v * math.sin(a), u, v, flow(u, v) + (rnd(i, j, seed + 2) - .5) * 18, rnd(i, j, seed + 3), (i + j) % 2))
                x += gap; i += 1
            y += gap * .85; j += 1
        for _, u, v, d, r, odd in sorted(T):
            s = steps[0] + (steps[1] - steps[0]) * max(0, min(1, light(u, v))) + (r - .5) * .7
            k = (.72, 1, 1.25)[int(r * 2.99)]
            fur.tuft(X, (u, v), d, l * k, w * k, ramp, round(max(1, min(4, s))), .1 if odd else -.06, 1)
        self.lay(fur.px, 9)

    def seam(self, X, pts, ramp, hot=4, cool=2):
        """A crack with light in it, hottest in the middle of its length."""
        P = [X(p) for p in pts]
        Q = list(dict.fromkeys(q for a, b in zip(P, P[1:]) for q in line(a, b)))
        for i, q in enumerate(Q):
            self.px[q] = (ramp, round(cool + (hot - cool) * min(1, 1.7 * (1 - abs(2 * (i + .5) / len(Q) - 1)))))

    def crack(self, X, *pts):
        """A split in stone: a dark line, lit along its lower lip."""
        P = [X(p) for p in pts]
        Q = [q for a, b in zip(P, P[1:]) for q in line(a, b)]
        for x, y in Q:
            c, d = self.px.get((x, y)), self.px.get((x, y + 1))
            if d and d[1] > 1 and (x, y + 1) not in Q:
                self.px[x, y + 1] = (d[0], min(5, d[1] + 1))
            if c:
                self.px[x, y] = (c[0], max(0, c[1] - 2))
