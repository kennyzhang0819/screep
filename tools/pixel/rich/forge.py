"""Brushes for machines and stonework drawn straight at their final size: flat plates with a lit edge, seams, rivets,
stripes. Big things stay flat and are filled with small work, never with shading. See docs/missions/commanders.md."""
import math
from core import INK, rnd


def inside(pts, x, y):
    hit, j = False, len(pts) - 1
    for i in range(len(pts)):
        (xi, yi), (xj, yj) = pts[i], pts[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            hit = not hit
        j = i
    return hit


def area(pts):
    """The pixels of a polygon whose corners are pixels too."""
    x0, x1 = min(p[0] for p in pts), max(p[0] for p in pts)
    y0, y1 = min(p[1] for p in pts), max(p[1] for p in pts)
    out = set()
    for y in range(math.floor(y0), math.ceil(y1) + 1):
        for x in range(math.floor(x0), math.ceil(x1) + 1):
            if inside(pts, x + 0.01, y + 0.01) or inside(pts, x - 0.49, y + 0.01) or inside(pts, x + 0.01, y - 0.49):
                out.add((x, y))
    return out


def panel(f, pts, ramp, base=3.0, gx=0.6, gy=-0.8, edge=True, rim=True, lo=1, hi=5, tex=None, clip=None):
    """A flat plate: `base` in the middle, lighter by `gx` toward the right and by -`gy` toward the top, its upper rim
    lit and its lower one dark. Returns its pixels, for seams and stripes to stay inside."""
    px = area(pts) if not isinstance(pts, set) else pts
    if clip:
        px = {q for q in px if clip(*q)}
    if not px:
        return px
    x0, x1 = min(x for x, _ in px), max(x for x, _ in px)
    y0, y1 = min(y for _, y in px), max(y for _, y in px)
    cells = {}
    for x, y in px:
        u, v = (x - x0) / max(1, x1 - x0) - 0.5, (y - y0) / max(1, y1 - y0) - 0.5
        s = base + gx * u + gy * v
        if edge:
            if (x, y - 1) not in px:
                s += 1.0
            elif (x, y + 1) not in px:
                s -= 1.0
            elif (x + 1, y) not in px:
                s += 0.5
            elif (x - 1, y) not in px:
                s -= 0.7
        if tex:
            s += tex(x, y)
        cells[x, y] = (ramp, max(lo, min(hi, round(s))))
    f.paint(cells, rim)
    return px


def oval(cx, cy, rx, ry, clip=None):
    return {(x, y) for x in range(int(cx - rx - 1), int(cx + rx + 2)) for y in range(int(cy - ry - 1), int(cy + ry + 2))
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0 and (not clip or clip(x, y))}


def run(a, b):
    """The pixels of a line."""
    n = max(1, round(max(abs(b[0] - a[0]), abs(b[1] - a[1]))))
    return [(round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n)) for i in range(n + 1)]


def shade(f, pts, by, only=None):
    for q in pts:
        c = f.px.get(q)
        if isinstance(c, tuple) and c[1] > 0 and (only is None or q in only):
            dict.__setitem__(f._px, q, (c[0], max(1, min(5, c[1] + by))))


def seam(f, *pts, only=None):
    """A joint between two plates: a dark line, and the next plate's edge catching light beside it."""
    line = [q for a, b in zip(pts, pts[1:]) for q in run(a, b)]
    done = set(line)
    shade(f, done, -1, only)
    lit = {(x, y + 1) if abs(pts[-1][0] - pts[0][0]) >= abs(pts[-1][1] - pts[0][1]) else (x + 1, y) for x, y in done} - done
    shade(f, lit, 1, only)


def rivets(f, *at):
    for x, y in at:
        shade(f, [(x, y)], 2)
        shade(f, [(x, y + 1)], -1)


def stripe(f, px, a, b, w, ramp, by=0):
    """Paint laid over the plate `px` in a band `w` wide from a to b: it keeps the plate's light."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    L = math.hypot(dx, dy) or 1.0
    for x, y in px:
        d = ((x - a[0]) * dy - (y - a[1]) * dx) / L
        if -w / 2.0 <= d < w / 2.0:
            c = f.px.get((x, y))
            if isinstance(c, tuple) and c[1] > 0:
                dict.__setitem__(f._px, (x, y), (ramp, max(1, min(5, c[1] + by))))


def pane(f, pts, glow, t=0.0, frame=None):
    """A window or an eye slit with light behind it, brightest along the middle."""
    px = area(pts) if not isinstance(pts, set) else pts
    if frame:
        grown = px | {(x + i, y + j) for x, y in px for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))}
        f.paint({q: (frame, 1 if q[1] < min(y for _, y in px) else 3) for q in grown - px}, True)
    y0, y1 = min(y for _, y in px), max(y for _, y in px)
    cells = {}
    for x, y in px:
        v = abs((y - y0) / max(1, y1 - y0) - 0.55) * 2 if y1 > y0 else 0.3
        cells[x, y] = (glow, max(2, min(5, round(5.2 - 2.2 * v))))
    f.paint(cells, frame is None)


def pennon(f, x, y, w, h, ramp, t=0.0, mark=None, trim=None, tails=2):
    """A hanging cloth, stirring at its foot."""
    cells = {}
    for j in range(h):
        k = j / max(1, h - 1)
        sway = math.sin(2 * math.pi * t + j * 0.5) * k * 1.1
        for i in range(w):
            if j == h - 1 and tails and (i * tails // w) % 1 == 0 and i % 2 == (w // 2) % 2:
                continue
            s = 4 if i == w - 1 else 2 if i == 0 else 3
            cells[round(x + i + sway), y + j] = (trim if trim and (j == 0 or i in (0, w - 1) and w > 4) else ramp, s)
    f.paint(cells)
    if mark:
        for i, j in mark[1]:
            q = (round(x + i + math.sin(2 * math.pi * t + j * 0.5) * (j / max(1, h - 1)) * 1.1), y + j)
            if q in cells:
                f.dot(mark[0], 4, q)


# --- walking and rolling machines: how their frames hang together ------------------------------------------
def bones(hip, foot, L1, L2, fwd=1):
    """Where the knee of a two-bone leg is, bent forward (or back, for a bird's)."""
    dx, dy = foot[0] - hip[0], foot[1] - hip[1]
    d = max(0.5, min(L1 + L2 - 0.1, math.hypot(dx, dy)))
    a = (L1 * L1 - L2 * L2 + d * d) / (2 * d)
    h = math.sqrt(max(0.0, L1 * L1 - a * a)) * fwd
    ux, uy = dx / d, dy / d
    return hip[0] + ux * a + uy * h, hip[1] + uy * a - ux * h


def strides(i, bases, step, ground, lift, n=8):
    """Feet of a walk at frame i: (x, y, lifted)."""
    out = []
    for base, ph in bases:
        q = (i / n + ph) % 1.0
        if q < 0.5:
            out.append((base + step * (1 - 4 * q), ground, 0))
        else:
            s = (q - 0.5) * 2
            out.append((base + step * (2 * s - 1), ground, round(lift * math.sin(math.pi * s))))
    return out


def walker(draw, gun, arm, stand, wide, bases, step, ground, lift, aims, kick=4, two=6, tips_from=1):
    """Frames of a two-legged gun platform. draw(feet, d, arm, deg, back, t) gives a Fig; arm is where the near gun hangs."""
    bob = (1, 0, -1, 0, 1, 0, -1, 0)
    A = {"idle": [draw(stand, (0, 0), arm, 12, 0, 0.0), draw(stand, (0, 1), arm, 12, 0, 0.5)],
         "walk": [draw(strides(i, bases, step, ground, lift), (0, bob[i]), arm, 12 + 4 * math.sin(i / 4.0 * math.pi), 0, i / 8.0) for i in range(8)]}
    tips = []
    for i, aim in enumerate(aims):
        a = math.radians(aim)
        at = lambda k: (arm[0] - k * math.cos(a), arm[1] - k * math.sin(a))
        tips.append(gun.turn(gun.tip, at(0), aim))
        A["hold@%d" % i] = [draw(wide, (0, 0), at(0), aim, 0, 0.0)]
        A["hit@%d" % i] = [draw(wide, (-1, 0), at(kick), aim, 0, 0.4), draw(wide, (-1, 1), at(kick * 0.4), aim, kick * 0.6, 0.6), draw(wide, (0, 0), at(kick * 0.3), aim, 0, 0.8)]
    return A, tips[2], {"tips": tips}
