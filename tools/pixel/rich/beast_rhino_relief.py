"""The Rhino's drawing tools: one body is one relief, whose muscles flow into each other, so no joint gets a ring;
scutes, horns and locks are crisp folded pieces that are drawn once and then only moved by whole pixels."""
import math
from core import Fig, INK, rnd

LIGHT = (0.42, -0.80, 0.43)  # from above and a little ahead


def same(p):
    return p


def spline(pts, closed=True, n=6):
    m, out = len(pts), []
    for i in range(m if closed else m - 1):
        a, b, c, d = ((pts[(i + j) % m] if closed else pts[max(0, min(m - 1, i + j))]) for j in (-1, 0, 1, 2))
        for j in range(n):
            k = j / n
            out.append(tuple(0.5 * (2 * b[q] + (c[q] - a[q]) * k + (2 * a[q] - 5 * b[q] + 4 * c[q] - d[q]) * k * k + (3 * b[q] - a[q] - 3 * c[q] + d[q]) * k ** 3) for q in (0, 1)))
    return out if closed else out + [tuple(pts[-1])]


def fill(pts):
    """Pixels whose middle lies in the polygon."""
    out = set()
    edges = list(zip(pts, pts[1:] + pts[:1]))
    for y in range(math.floor(min(p[1] for p in pts)), math.ceil(max(p[1] for p in pts)) + 1):
        xs = sorted(ax + (y - ay) * (bx - ax) / (by - ay) for (ax, ay), (bx, by) in edges if (ay <= y) != (by <= y))
        for a, b in zip(xs[::2], xs[1::2]):
            out |= {(x, y) for x in range(math.ceil(a - 0.25), math.floor(b + 0.25) + 1)}
    return out


def trace(pts):
    """The pixels along a line through points."""
    out = []
    for a, b in zip(pts, pts[1:]):
        n = max(1, math.ceil(max(abs(b[0] - a[0]), abs(b[1] - a[1]))))
        for i in range(n + 1):
            q = (round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n))
            if not out or out[-1] != q:
                out.append(q)
    return out


class Relief:
    """Forms at heights over one another: add() them, then paint() the whole."""

    def __init__(self, dark=0):
        self.h, self.mat, self.dark, self.own = {}, {}, dark, {}

    def add(self, pts, ramp, R, z=0.0, T=same, own=0):
        """`own`: whose it is; where a later owner lies over an earlier one, paint() draws a line."""
        cells = fill(spline([T(p) for p in pts]))
        rim = list({(x + a, y + b) for x, y in cells for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))} - cells)
        for x, y in cells:
            t = min(1.0, min(math.hypot(x - a, y - b) for a, b in rim) / R)
            self.put((x, y), z + R * 0.62 * math.sqrt(max(0.0, 1 - (1 - t) ** 2)), ramp, own)
        return self

    def put(self, q, h, ramp, own=0):
        if h >= self.h.get(q, -99):
            self.h[q], self.mat[q], self.own[q] = h, ramp, own

    def moved(self, to):
        """The same relief with every pixel carried by `to`."""
        r = Relief(self.dark)
        for q, h in self.h.items():
            r.put(to(q), h, self.mat[q], self.own[q])
        return r

    def paint(self, f, base=2.7, gain=2.6, hi=4, rim=True):
        near = [(a, b, 4 if not (a or b) else 2 if not (a and b) else 1) for a in (-1, 0, 1) for b in (-1, 0, 1)]
        h = {(x, y): sum(w * self.h.get((x + a, y + b), v - 1.2) for a, b, w in near) / 16.0 for (x, y), v in self.h.items()}
        cells = {}
        for (x, y), v in h.items():
            gx, gy = ((h.get((x + a, y + b), v - 1.5) - h.get((x - a, y - b), v - 1.5)) / 2 for a, b in ((1, 0), (0, 1)))
            s = (-gx * LIGHT[0] - gy * LIGHT[1] + LIGHT[2]) / math.sqrt(gx * gx + gy * gy + 1)
            under = max(0.0, max(h.get((x + a, y + b), v) - v for a, b in ((0, -1), (0, -2), (1, 0), (-1, 0))))
            k = base + gain * (s - 0.42) - 0.45 * min(3, under) - self.dark
            cells[x, y] = (self.mat[x, y], max(1, min(hi - self.dark, round(k))))
        for (x, y), who in self.own.items():
            if who and any(self.own.get((x + a, y + b), 0) > who for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                cells[x, y] = (self.mat[x, y], 0)
        f.paint(cells, rim)
        return cells


def shade(f, cells, by):
    for q in cells:
        c = f._px.get(q)
        if isinstance(c, tuple) and c[1] > 0:
            dict.__setitem__(f._px, q, (c[0], max(1, min(5, c[1] + by))))


def fold(f, line, by=-1):
    """A wrinkle along pixels: darker, lit beside it where the light falls in."""
    wide = abs(line[-1][0] - line[0][0]) > abs(line[-1][1] - line[0][1])
    shade(f, set(line), by)
    for x, y in set(line):
        q = (x, y + 1) if wide else (x + 1, y)
        c = f._px.get(q)
        if q not in line and isinstance(c, tuple) and 0 < c[1] < 4:
            shade(f, (q,), 1)


def scute(f, pts, ramp, ridge, hi=4, lo=2, T=same, edge=5, drop=1):
    """A folded piece: light on one side of its ridge (two points), darker on the other, its top edge lit, a shadow
    on what it lies on."""
    cells = fill([T(p) for p in pts])
    if drop:
        shade(f, ({(x - 1, y + 1) for x, y in cells} | {(x, y + 1) for x, y in cells}) - cells, -1)
    (ax, ay), (bx, by) = T(ridge[0]), T(ridge[1])
    up = 1 if (by - ay) * LIGHT[0] - (bx - ax) * LIGHT[1] > 0 else -1
    out = {(x, y): (ramp, hi if ((x - ax) * (by - ay) - (y - ay) * (bx - ax)) * up > 0 else lo) for x, y in cells}
    for x, y in cells:
        if edge is not None and (x, y - 1) not in cells and out[x, y][1] >= hi:
            out[x, y] = (ramp, edge)
        elif (x, y + 1) not in cells:
            out[x, y] = (ramp, max(1, out[x, y][1] - 1))
    f.paint(out)
    return cells


def horn(f, pts, w, ramp="bone", T=same, rings=0):
    """A tapering horn along a curve: lit in front, dark behind, ringed towards its root."""
    L = spline([T(p) for p in pts], False, 14)
    n, best = len(L) - 1, {}
    for i, (x, y) in enumerate(L):
        a, b = L[max(0, i - 1)], L[min(n, i + 1)]
        l = math.hypot(b[0] - a[0], b[1] - a[1]) or 1
        nx, ny, u = -(b[1] - a[1]) / l, (b[0] - a[0]) / l, i / n
        j = min(int(u * (len(w) - 1)), len(w) - 2)
        r = max(0.5, (w[j] + (w[j + 1] - w[j]) * (u * (len(w) - 1) - j)) / 2)
        for Y in range(math.floor(y - r) - 1, math.ceil(y + r) + 2):
            for X in range(math.floor(x - r) - 1, math.ceil(x + r) + 2):
                d = math.hypot(X - x, Y - y) / r
                if d <= 1 + 0.1 / r and d < best.get((X, Y), (9,))[0]:
                    best[X, Y] = (d, ((X - x) * nx + (Y - y) * ny) / r, u, r)
    best = {q: v for q, v in best.items() if sum((q[0] + a, q[1] + b) in best for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 1}
    out = {}
    for q, (_, v, u, r) in best.items():
        s = 2 + 3 * u + (0.9 if v > 0.25 else -1.0 if v < -0.35 else 0) * (1 if r > 0.8 else 0.4)
        if rings and 0.03 < u < 0.62 and (u * rings) % 1 < 0.3:
            s -= 1.1
        out[q] = (ramp, max(1, min(5, round(s))))
    f.paint(out)


def turn(p, c, deg):
    a = math.radians(deg)
    x, y = p[0] - c[0], p[1] - c[1]
    return (c[0] + x * math.cos(a) - y * math.sin(a), c[1] + x * math.sin(a) + y * math.cos(a))


def ease(k):
    k = max(0.0, min(1.0, k))
    return k * k * (3 - 2 * k)


def limb(B, hip, knee, ankle, foot, flex):
    """A leg as warped space: above the hip it rides on the body `B`, below it bends at knee and ankle, so that the
    foot stands `foot` (x, lift) from its place, turned by `flex`."""
    H, A = B(hip), (ankle[0] + foot[0], ankle[1] - foot[1])
    l1, l2 = math.dist(hip, knee), math.dist(knee, ankle)
    side = 1 if (knee[0] - hip[0]) * (ankle[1] - hip[1]) > (knee[1] - hip[1]) * (ankle[0] - hip[0]) else -1
    dx, dy = A[0] - H[0], A[1] - H[1]
    D = max(0.01, math.hypot(dx, dy))
    k = max(1.0, D / (l1 + l2 - 0.05))
    m = ((l1 * k) ** 2 - (l2 * k) ** 2 + D * D) / (2 * D)
    h = math.sqrt(max(0.0, (l1 * k) ** 2 - m * m)) * side
    K = (H[0] + dx / D * m + dy / D * h, H[1] + dy / D * m - dx / D * h)

    def bone(p, o, O, deg):
        return turn((O[0] + p[0] - o[0], O[1] + p[1] - o[1]), O, deg)

    def angle(p, q, P, Q):
        return (math.degrees(math.atan2(Q[1] - P[1], Q[0] - P[0]) - math.atan2(q[1] - p[1], q[0] - p[0])) + 180) % 360 - 180
    t1, t2 = angle(hip, knee, H, K), angle(knee, ankle, K, A)

    def T(p):
        q = B(p)
        for at, over, to in ((hip[1] - 4, 7.0, bone(p, hip, H, t1)), (knee[1] - 2.5, 5.0, bone(p, knee, K, t2)), (ankle[1] - 2.5, 2.5, bone(p, ankle, A, flex))):
            w = ease((p[1] - at) / over)
            q = (q[0] + (to[0] - q[0]) * w, q[1] + (to[1] - q[1]) * w)
        return q
    return T
