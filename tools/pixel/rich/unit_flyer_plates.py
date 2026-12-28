"""Drawing tools of the Ambulance and the Bomber: hulls of flat, angular plates. Whatever turns is drawn again from
its corners at one of a few fixed tilts, whatever only moves is moved by whole pixels."""
import math
import core
from core import Fig, INK
from beast_rhino_relief import fill, trace, turn


def same(p):
    return p


def tilt(c, deg, by=(0, 0)):
    """Turned about `c`, then moved."""
    def T(p):
        q = turn(p, c, deg) if deg else p
        return (q[0] + by[0], q[1] + by[1])
    return T


def slab(f, pts, ramp, tone=3, T=same, lit=1, dark=1, fall=0.0, rim=True, trim=None, lo=1, hi=5, lip=None):
    """A flat plate: light along its upper edge, dark along its foot. `fall`: how much darker it gets from top to
    bottom. `trim`: the ramp of a metal lip along the upper edge. `lip`: (ramp, step, (dx, dy)), one along the edge
    that faces that way before it is turned."""
    cells = fill([T(p) for p in pts])
    if not cells:
        return cells
    y0, y1 = min(y for _, y in cells), max(y for _, y in cells)
    out = {}
    for x, y in cells:
        up, down, front = (x, y - 1) not in cells, (x, y + 1) not in cells, (x + 1, y) not in cells
        s = tone - fall * (y - y0) / max(1, y1 - y0) + (lit if up else -dark if down else lit * 0.5 if front else 0)
        out[x, y] = (trim, 4 if front else 3) if trim and up else (ramp, max(lo, min(hi, math.floor(s + 0.5))))
    if lip:
        a, b = T((0, 0)), T(lip[2])
        l = math.dist(a, b)
        dx, dy = (math.floor((v - u) / l * 1.3 + 0.5) for u, v in zip(a, b))
        for x, y in cells:
            if (x + dx, y + dy) not in cells or dx and dy and ((x + dx, y) not in cells and (x, y + dy) not in cells):
                out[x, y] = lip[:2]
    f.paint(out, rim)
    return cells


def seam(f, pts, by=-1, T=same, glint=True):
    """A joint between plates: a darker line in what is there, light on the plate behind it."""
    L = set(trace([T(p) for p in pts]))
    wide = max(x for x, _ in L) - min(x for x, _ in L) > max(y for _, y in L) - min(y for _, y in L)
    for q, k in [(q, by) for q in L] + ([((x, y + 1) if wide else (x + 1, y), 1) for x, y in L] if glint else []):
        c = f._px.get(q)
        if (k < 0 or q not in L) and isinstance(c, tuple) and c[1] > 0:
            dict.__setitem__(f._px, q, (c[0], max(1, min(5, c[1] + k))))


def rod(f, pts, ramp, step, T=same, on=False):
    """A line one pixel wide; `on`: only on what is there."""
    for q in trace([T(p) for p in pts]):
        if not on or q in f.px:
            f.put(*q, ramp, step)


def dots(f, pts, ramp, step, T=same):
    for p in pts:
        q = T(p)
        f.put(math.floor(q[0] + 0.5), math.floor(q[1] + 0.5), ramp, step)


def still(draw):
    f = Fig()
    draw(f)
    return dict(f.px)


def lay(f, px, dx=0, dy=0, rim=True):
    f.paint({(x + dx, y + dy): c for (x, y), c in px.items()}, rim)


def flame(f, at, deg, wide, long, t, ramp):
    """A burning jet out of a nozzle at `at`, blown toward `deg`; `t` is its clock."""
    a = math.radians(deg)
    ca, sa = math.cos(a), math.sin(a)
    R = int(long + wide) + 2
    cells = {}
    for Y in range(round(at[1]) - R, round(at[1]) + R + 1):
        for X in range(round(at[0]) - R, round(at[0]) + R + 1):
            u = (X - at[0]) * ca + (Y - at[1]) * sa
            v = -(X - at[0]) * sa + (Y - at[1]) * ca
            if u < -0.5 or abs(v) > wide / 2:
                continue
            m = 1 - (2 * abs(v) / (wide + 1)) ** 1.6
            reach = long * m * (0.82 + 0.18 * math.sin(2 * math.pi * t + v * 1.9))
            if u <= reach:
                k = u / max(1.0, long)
                cells[X, Y] = (ramp, 5 if k < 0.4 * m else 4 if k < 0.6 * m else 3 if k < 0.8 else 2)
    f.paint(cells, False)


class Lit(Fig):
    """A figure with light over it that gets no outline."""

    def __init__(self):
        super().__init__()
        self.over = {}

    def render(self, cell, off):
        im = super().render(cell, off)
        for (x, y), (ramp, s) in self.over.items():
            if 0 <= x + off < cell and 0 <= y + off < cell:
                im.putpixel((x + off, y + off), core.rgb(core.RAMPS[ramp][max(0, min(5, s))]))
        return im


def own(kind, n, k, anims, tip, **meta):
    """Adds a kind that is drawn at the size it has in the game, so that nothing resizes it; `k` is what the view
    paces its walk by."""
    import sizes
    xs = [v for figs in anims.values() for f in figs for px in (f.px, getattr(f, "over", {}), getattr(f, "under", {})) for q in px for v in q]
    was = sizes.SIZE.pop(kind)
    core.PACK.add(kind, n, n + 2 * (2 + max(-min(xs), max(xs) - n + 1)), anims, tip, **meta)
    sizes.SIZE[kind] = was
    core.PACK.kinds[kind]["info"]["k"] = k


def burst(f, at, deg, size, ramp):
    """Fire out of a muzzle, over everything: a leaf of light with a cross on it."""
    a = math.radians(deg)
    ca, sa = math.cos(a), math.sin(a)
    long, wide = 5 + 4 * size, 1 + 1.4 * size
    for Y in range(-16, 17):
        for X in range(-16, 17):
            u, v = X * ca + Y * sa, abs(-X * sa + Y * ca)
            k = u / long
            if -0.1 <= k <= 1:
                w = wide * (1 - k) * (0.45 + 1.6 * min(0.35, max(0.0, k + 0.1)))
                if v <= w + 0.3:
                    f.over[round(at[0]) + X, round(at[1]) + Y] = (ramp, 5 if v < w * 0.5 and k < 0.7 else 4 if k < 0.8 else 3)
    for i in (-1, 1):
        for j in range(1, 2 + 2 * size):
            f.over[round(at[0] + ca * 1.5 - i * sa * j), round(at[1] + sa * 1.5 + i * ca * j)] = (ramp, 5 if j < 2 * size else 4)
