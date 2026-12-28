"""Brushes of the Dragon: forms along a curve, folded blades laid over them like shingles, bevelled plates.
Whatever bends is drawn from two poses: where it is now, and how it lay when it was designed (`rest`). Light, plates
and seams come from the second, so a limb that moves keeps every plate, tone and marking it has."""
import math
from core import Fig, INK, RAMPS, rnd
from kit import spline

LX, LY = 0.42, -0.91  # the light, from above and a little ahead
K = 0.865  # numbers are written on a larger ground than the finished pixels

_turn = None  # (cos, sin, joint, where the joint goes)


class turned:
    """Everything drawn inside is turned about a joint as one stiff thing, its light with it."""

    def __init__(self, deg, joint, to=None):
        a = math.radians(deg)
        self.t = (math.cos(a), math.sin(a), joint, to or joint)

    def __enter__(self):
        global _turn
        _turn = self.t

    def __exit__(self, *_):
        global _turn
        _turn = None


def place(p):
    """A written place in finished pixels."""
    if _turn:
        c, s, j, to = _turn
        x, y = p[0] - j[0], p[1] - j[1]
        p = (to[0] + x * c - y * s, to[1] + x * s + y * c)
    return (p[0] * K, p[1] * K)


def at(p):
    q = place(p)
    return (math.floor(q[0] + 0.5), math.floor(q[1] + 0.5))


def add(a, b, k=1.0):
    return (a[0] + b[0] * k, a[1] + b[1] * k)


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1])


def mix(a, b, k):
    return (a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k)


def polar(p, deg, L):
    a = math.radians(deg)
    return (p[0] + L * math.cos(a), p[1] + L * math.sin(a))


def heading(a, b):
    return math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))


def bow(a, b, k):
    """The middle of a line bowed sideways by k of its length."""
    return ((a[0] + b[0]) / 2 - (b[1] - a[1]) * k, (a[1] + b[1]) / 2 + (b[0] - a[0]) * k)


def bez(a, b, c, n=24):
    return [(a[0] * (1 - k) ** 2 + 2 * b[0] * k * (1 - k) + c[0] * k * k, a[1] * (1 - k) ** 2 + 2 * b[1] * k * (1 - k) + c[1] * k * k) for k in (i / n for i in range(n + 1))]


def widths(w):
    if callable(w):
        return w
    if not isinstance(w, (tuple, list)):
        return lambda u: w

    def fn(u):
        x = max(0.0, min(1.0, u)) * (len(w) - 1)
        i = min(int(x), len(w) - 2)
        k = x - i
        return w[i] + (w[i + 1] - w[i]) * k * k * (3 - 2 * k)
    return fn


def lengths(ln):
    out = [0.0]
    for a, b in zip(ln, ln[1:]):
        out.append(out[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
    return out


def tangent(ln, i):
    a, b = ln[max(0, i - 1)], ln[min(len(ln) - 1, i + 1)]
    L = math.hypot(b[0] - a[0], b[1] - a[1]) or 1
    return (b[0] - a[0]) / L, (b[1] - a[1]) / L


def lay(f, cells, line="soft"):
    """Lays cells over a figure. What is just beside them goes darker (`soft`, `one`) or to an outline (`hard`);
    `line` may be a function of the place."""
    px, done = f._px, set()
    for (x, y), c in cells.items() if line else ():
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if q in px and q not in cells and q not in done:
                done.add(q)
                o, how = px[q], line(*q) if callable(line) else line
                if how and isinstance(o, tuple):
                    dict.__setitem__(px, q, (c[0] if isinstance(c, tuple) else o[0], 0) if how == "hard" else (o[0], max(1, o[1] - (2 if how == "soft" else 1))))
    dict.update(px, cells)


class Spot:
    __slots__ = ("x", "y", "u", "s", "v", "w", "nx", "ny", "r", "b")


def sweep(f, pts, w, shade, line="soft", n=16, clip=None, cap=True, rest=None):
    """A form along a curve. `shade(p)` gives (ramp, step) for a place on it: u 0..1 and s pixels along, v -1..1 and
    w pixels across, r half its width, b how it faces the light. `cap` False cuts the ends straight."""
    ln, wide = spline([place(p) for p in pts], n), widths(w)
    was = spline([(p[0] * K, p[1] * K) for p in rest or pts], n)
    N, arc, near = len(ln) - 1, lengths(was), {}
    for i, (x, y) in enumerate(ln):
        tx, ty = tangent(ln, i)
        r = max(0.45, wide(arc[i] / (arc[-1] or 1)) * K)
        for Y in range(math.floor(y - r) - 1, math.ceil(y + r) + 2):
            for X in range(math.floor(x - r) - 1, math.ceil(x + r) + 2):
                d = math.hypot(X - x, Y - y)
                if d <= r + 0.12 and d / r < near.get((X, Y), (9,))[0]:
                    near[X, Y] = (d / r, i, -ty, tx, r)
    cells = {}
    for (X, Y), (_, i, nx, ny, r) in near.items():
        if clip and (X, Y) not in clip:
            continue
        p = Spot()
        out = (X - ln[i][0]) * ny - (Y - ln[i][1]) * nx if i in (0, N) else 0.0
        if not cap and abs(out) > 0.6:
            continue
        tx, ty = tangent(was, i)
        p.x, p.y, p.r, p.nx, p.ny = X, Y, r, -ty, tx
        p.u, p.s = arc[i] / (arc[-1] or 1), arc[i] + out
        p.w = (X - ln[i][0]) * nx + (Y - ln[i][1]) * ny
        p.v = max(-1.0, min(1.0, p.w / r))
        p.b = 0.75 * p.v * (p.nx * LX + p.ny * LY) + 0.35 * math.sqrt(max(0.0, 1 - p.v * p.v)) - 0.1
        c = shade(p)
        if c:
            cells[X, Y] = (c[0], max(1, min(5, int(round(c[1])))))
    lay(f, cells, line)


def fill(pts):
    """Whole pixels inside a polygon."""
    out, ys = set(), [p[1] for p in pts]
    for y in range(math.floor(min(ys)), math.ceil(max(ys)) + 1):
        xs = []
        for (ax, ay), (bx, by) in zip(pts, list(pts[1:]) + [pts[0]]):
            if (ay <= y) != (by <= y):
                xs.append(ax + (y - ay) * (bx - ax) / (by - ay))
        xs.sort()
        for a, b in zip(xs[::2], xs[1::2]):
            out.update((x, y) for x in range(math.ceil(a - 0.25), math.floor(b + 0.25) + 1))
    return out


def slab(f, pts, ramp, tone=3, line="soft", bevel=True, edge=None, lite=1, dark=1):
    """A flat plate, its upper and leading edges light, the others dark or trimmed with `edge`."""
    q, cells = fill([place(p) for p in pts]), {}
    c, s = _turn[:2] if _turn else (1.0, 0.0)
    side = lambda x, y: (round(x * c - y * s), round(x * s + y * c))
    up, front, down, back = side(0, -1), side(1, 0), side(0, 1), side(-1, 0)
    for x, y in q:
        r, t = ramp, tone
        if bevel:
            u, a, d, b = ((x + e[0], y + e[1]) not in q for e in (up, front, down, back))
            t += lite if u or a and not d else -dark if d or b else 0
            if edge and (d or a) and not u:
                r, t = edge, 4 if a else 3
        cells[x, y] = (r, max(1, min(5, int(round(t)))))
    lay(f, cells, line)


def blade(a, deg, L, bend):
    ca, sa = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    return [(a[0] + u * L * ca - bend * L * u * u * sa, a[1] + u * L * sa + bend * L * u * u * ca) for u in (0, .25, .5, .75, 1)]


def shard(f, a, deg, L, W, ramp, tone=3.0, bend=0.0, line="soft", fat=0.35, clip=None, butt=0.6, lay_=None):
    """A folded blade from its root to a sharp point, light on the side of the light: scute, spike, tooth. `lay_` is
    the way it pointed at rest."""
    def wide(u):
        return W / 2 * ((butt + (1 - butt) * math.sin(math.pi / 2 * u / fat)) if u < fat else ((1 - u) / (1 - fat)) ** 0.85)

    def shade(p):
        side = p.v * (p.nx * LX + p.ny * LY)
        return (ramp, max(1, tone + (0.75 if side > 0.02 else -0.85) + 0.9 * (p.u - 0.45) + (0.6 if side > 0.55 and p.r > 1.6 else 0)))
    sweep(f, blade(a, deg, L, bend), wide, shade, line, 10, clip, rest=blade(a, deg if lay_ is None else lay_, L, bend))


def horn(f, a, deg, L, W, ramp, tone=3.0, bend=0.3, rings=False, line="hard", lay_=None):
    """A horn or claw that tapers evenly to its point."""
    def shade(p):
        return (ramp, max(1, tone - 0.7 + 1.7 * p.b + 1.5 * p.u - (1.2 if rings and p.u < 0.62 and p.s % 4 < 1 else 0)))
    sweep(f, blade(a, deg, L, bend), lambda u: W / 2 * (1 - u) + 0.3, shade, line, rest=blade(a, deg if lay_ is None else lay_, L, bend))


def shingle(f, pts, w, L, W, ramp, v0=-0.9, v1=0.9, out=1, u0=0.0, u1=1.0, base=2.7, k=1.7, over=1, seed=0, step=0.55, rest=None):
    """Rows of scutes over a form that is there already, pointing along it (out=1) or back (-1), each row over the
    next. They may stand `over` pixels out of it, which makes its outline ragged."""
    ln, was = spline(pts, 24), spline(rest or pts, 24)
    arc, wide, LL, WW = lengths(was), widths(w), widths(L), widths(W)
    body = set(f._px)
    for _ in range(over):
        body |= {(x + a, y + b) for x, y in body for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))}
    rows, s = [], arc[-1] * u0
    while s < arc[-1] * u1:
        rows.append(s)
        s += LL(s / arc[-1]) * step
    for i, s in list(enumerate(rows))[:: -1 if out > 0 else 1]:
        j, u = min(range(len(arc)), key=lambda q: abs(arc[q] - s)), s / arc[-1]
        (tx, ty), (ox, oy) = tangent(ln, j), tangent(was, j)
        r, ww, back = wide(u), WW(u), 0 if out > 0 else 180
        n = max(1, round((v1 - v0) * r / (ww * 0.8)))
        for c in sorted(range(n + 1), key=lambda c: -abs(c / n - 0.5)):
            v = v0 + (v1 - v0) * (c + (0.5 if i % 2 else 0.0)) / n
            if v > v1 + 0.02:
                continue
            q = rnd(i, c, seed)
            d = back + (q - .5) * 10
            light = 0.75 * v * (-oy * LX + ox * LY) + 0.35 * math.sqrt(max(0, 1 - v * v)) - 0.1
            shard(f, (ln[j][0] - ty * v * r, ln[j][1] + tx * v * r), math.degrees(math.atan2(ty, tx)) + d, LL(u) * (0.9 + 0.25 * q), ww * 1.1,
                  ramp, base + k * light + (q - 0.5) * 0.5, 0.0, "soft", 0.42, body, 0.75, math.degrees(math.atan2(oy, ox)) + d)


def scratch(f, a, b, ramp, step):
    """A thin line in what is there already."""
    (x0, y0), (x1, y1) = at(a), at(b)
    n = max(1, abs(x1 - x0), abs(y1 - y0))
    for i in range(n + 1):
        q = (round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n))
        if isinstance(f._px.get(q), tuple) and f._px[q][1] > 0:
            dict.__setitem__(f._px, q, (ramp, step))
