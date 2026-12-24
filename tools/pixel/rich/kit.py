"""Brushes for heads and other parts drawn straight at their final size, not resized after (docs/rich-style.md, Sizes).
A head is a brow, an eye far back under it, a cheek, a furrowed snout and a jaw: forms that taper, never a lump with an eye on it.
Put them on a figure of their own and hand that to beasts.native()."""
import math
from core import INK, rnd


def spline(pts, n=16):
    p = [pts[0]] + list(pts) + [pts[-1]]
    out = []
    for i in range(1, len(p) - 2):
        for j in range(n):
            k = j / n
            out.append(tuple(0.5 * (2 * p[i][c] + (p[i + 1][c] - p[i - 1][c]) * k + (2 * p[i - 1][c] - 5 * p[i][c] + 4 * p[i + 1][c] - p[i + 2][c]) * k * k
                                    + (3 * p[i][c] - p[i - 1][c] - 3 * p[i + 1][c] + p[i + 2][c]) * k ** 3) for c in (0, 1)))
    return out + [tuple(pts[-1])]


def eased(w):
    """Half widths along a form, eased from one to the next."""
    if callable(w):
        return w

    def fn(u):
        x = u * (len(w) - 1)
        i = min(int(x), len(w) - 2)
        k = x - i
        return w[i] + (w[i + 1] - w[i]) * k * k * (3 - 2 * k)
    return fn


def stroke(f, pts, w, ramp, base=2.5, lift=1.5, along=0.6, ridge=None, tex=None, rim=True, tip=None, edge=None):
    """A tapering form along a curve, lit from above. `w`: half widths along it. `ridge`: where across it (-1..1) it is
    folded. `tip`: (from where, ramp). `edge`: (side, ramp, step), a lit rim. `tex(x, y, u, v)`: shade by place."""
    line, near, wide = spline(pts), {}, eased(w)
    n = len(line) - 1
    for i, (x, y) in enumerate(line):
        a, b = line[max(0, i - 1)], line[min(n, i + 1)]
        L = math.hypot(b[0] - a[0], b[1] - a[1]) or 1
        nx, ny, r = -(b[1] - a[1]) / L, (b[0] - a[0]) / L, max(0.45, wide(i / n))
        for Y in range(math.floor(y - r) - 1, math.ceil(y + r) + 2):
            for X in range(math.floor(x - r) - 1, math.ceil(x + r) + 2):
                d = math.hypot(X - x, Y - y)
                if d <= r + 0.12 and d / r < near.get((X, Y), (9,))[0]:
                    near[X, Y] = (d / r, ((X - x) * nx + (Y - y) * ny) / r, nx, ny, i / n, r)
    cells = {}
    for (X, Y), (_, v, nx, ny, u, r) in near.items():
        s = base + lift * (0.25 * nx * v - ny * v) * (1.0 if r > 1 else 0.5) + along * (u - 0.4)
        if ridge is not None:
            s += 0.55 if ((v - ridge) * -ny if abs(ny) > 0.15 else (v - ridge) * nx) > 0 else -0.65
        s += tex(X, Y, u, v) if tex else 0
        stuff = ramp
        if tip and u > tip[0]:
            stuff, s = tip[1], s + 0.8
        if edge and v * edge[0] > 1 - 1.5 / max(r, 1.2) and r > 0.8:
            stuff, s = edge[1], edge[2] + along * (u - 0.5)
        cells[X, Y] = (stuff, max(1, min(5, round(s))))
    f.paint(cells, rim)


def plate(f, x, y, deg, L, W, ramp, bend=0.0, base=2.3, edge=True, ridge=0.0, fat=0.36):
    """A blade from its root to a point, folded along its middle: shell, horn, a lock of hair."""
    a = math.radians(deg)
    ca, sa = math.cos(a), math.sin(a)
    pts = [(x + u * L * ca - bend * u * u * sa, y + u * L * sa + bend * u * u * ca) for u in (0, 0.25, 0.5, 0.75, 1)]
    stroke(f, pts, lambda u: W / 2 * ((0.55 + 0.45 * math.sin(math.pi / 2 * u / fat)) if u < fat else ((1 - u) / (1 - fat)) ** 0.8), ramp, base, 0.7, 1.8, ridge,
           edge=(-1 if ca > 0 else 1, ramp, 4.4) if edge else None)


def tuft(f, x, y, d0, d1, n, L, w, ramp, base, seed=0, bend=0, t=0.0):
    """Locks fanned from a point, stirring as `t` goes round."""
    for i in range(n):
        q = rnd(i, seed, 41)
        d = d0 + (d1 - d0) * i / max(1, n - 1)
        a = math.radians(d)
        plate(f, x + 2 * math.cos(a), y + 2 * math.sin(a), d + (q - 0.5) * 8 + 4 * math.sin(2 * math.pi * t + i * 1.3), L * (0.8 + 0.4 * q), w, ramp, bend, base + (q - 0.5) * 0.8, False, 0.1, 0.45)


def fang(f, x, y, dx, dy, w=1.0, dark=0.0, ramp="bone"):
    stroke(f, [(x, y), (x + dx * 0.5 + 0.3, y + dy * 0.5), (x + dx, y + dy)], (w, w * 0.6, 0.3), ramp, 3.4 - dark, 0.9, 1.2, rim=False)


def carve(f, pts, ramps):
    """A furrow in what is there already: a darker line with a lit lower lip."""
    done = {(round(x), round(y)) for x, y in spline(pts, 14)}
    for q in done:
        c = f.px.get(q)
        if isinstance(c, tuple) and c[0] in ramps and c[1] > 0:
            f.px[q] = (c[0], max(1, c[1] - 1))
    for x, y in done:
        c = f.px.get((x, y + 1))
        if (x, y + 1) not in done and isinstance(c, tuple) and c[0] in ramps and 0 < c[1] < 4:
            f.px[x, y + 1] = (c[0], c[1] + 1)


def socket(f, x, y, rx, ry, look=(0, 0), lamp="beast_amber"):
    """An eye far back in its hole: dark round it, one coal."""
    f.paint({(X, Y): INK for X in range(int(x - rx - 1), int(x + rx + 2)) for Y in range(int(y - ry - 1), int(y + ry + 2)) if math.hypot((X - x) / rx, (Y - y) / ry) <= 1.02}, False)
    X, Y = round(x + look[0]), round(y + look[1])
    f.dot(lamp, 5, (X, Y)); f.dot(lamp, 4, (X - 1, Y))
