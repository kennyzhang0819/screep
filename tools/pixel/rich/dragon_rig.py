"""How the dragons move. The drawing of each still is written down part by part as it is drawn (`cut` in dragon_brush.py); a pose only moves,
turns or bends those pixels and lays them on one another again in the same order. With no pose at all it is the still, to the pixel."""
import math
import numpy as np
import dragon_brush as B
from core import INK, Fig

CODES, BACK = {}, [None]  # colours as numbers, so that numpy can carry them; 0 is nothing


def code(c):
    if c not in CODES:
        CODES[c] = len(BACK)
        BACK.append(c)
    return CODES[c]


# --- affine places: (a, b, c, d, e, f) is x' = a x + b y + c, y' = d x + e y + f ---

ONE = (1.0, 0.0, 0.0, 0.0, 1.0, 0.0)


def move(dx, dy):
    return (1.0, 0.0, dx, 0.0, 1.0, dy)


def turn(deg, at):
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    return (c, -s, at[0] - c * at[0] + s * at[1], s, c, at[1] - s * at[0] - c * at[1])


def then(m, n):
    """First m, then n."""
    a, b, c, d, e, f = m
    A, B_, C, D, E, F_ = n
    return (A * a + B_ * d, A * b + B_ * e, A * c + B_ * f + C, D * a + E * d, D * b + E * e, D * c + E * f + F_)


def put(m, p):
    return (m[0] * p[0] + m[1] * p[1] + m[2], m[3] * p[0] + m[4] * p[1] + m[5])


def back(m):
    a, b, c, d, e, f = m
    k = a * e - b * d
    return (e / k, -b / k, (b * f - e * c) / k, -d / k, a / k, (d * c - a * f) / k)


def only_moves(m):
    return m[0] == m[4] == 1.0 and m[1] == m[3] == 0.0


class Part:
    """Pixels, and what they do to those beside them: marks, either a colour or so many steps darker."""

    def __init__(self, name, own, marks):
        self.name, self.own, self.marks = name, own, marks
        lines = [m for m in marks.values() if m[0] == "="]
        self.line = max(set(lines), key=lines.count) if len(lines) * 2 > len(marks) and lines else None
        self._grid = None

    def grid(self):
        if self._grid is None:
            xs, ys = [q[0] for q in self.own], [q[1] for q in self.own]
            x0, y0 = min(xs) - 1, min(ys) - 1
            g = np.zeros((max(ys) - y0 + 2, max(xs) - x0 + 2), int)
            for (x, y), c in self.own.items():
                g[y - y0, x - x0] = code(c)
            self._grid = g, x0, y0
        return self._grid

    def pull(self, sx, sy):
        """The colours at places of the still."""
        g, x0, y0 = self.grid()
        i, j = np.rint(np.nan_to_num(sx, nan=-1e6)).astype(int) - x0, np.rint(np.nan_to_num(sy, nan=-1e6)).astype(int) - y0
        ok = (i >= 0) & (j >= 0) & (i < g.shape[1]) & (j < g.shape[0])
        out = np.zeros(i.shape, int)
        out[ok] = g[j[ok], i[ok]]
        return out


def fine(x0, y0, x1, y1):
    """Nine places in each pixel of a box."""
    return np.meshgrid(np.arange((x1 - x0) * 3) / 3 + x0 - 1 / 3, np.arange((y1 - y0) * 3) / 3 + y0 - 1 / 3)


def vote(codes, x0, y0, need=4):
    h, w = codes.shape[0] // 3, codes.shape[1] // 3
    v = np.sort(codes.reshape(h, 3, w, 3).transpose(0, 2, 1, 3).reshape(h, w, 9), axis=2)
    out, x0, y0 = {}, int(x0), int(y0)
    for y, x in zip(*np.nonzero((v > 0).sum(axis=2) >= need)):
        few = v[y, x][v[y, x] > 0]
        kinds, n = np.unique(few, return_counts=True)
        mid = v[y, x][4] if v[y, x][4] > 0 else 0
        best = n.max()
        pick = [k for k, m in zip(kinds, n) if m == best]
        out[int(x) + x0, int(y) + y0] = BACK[mid if mid in pick else pick[0]]
    return out


class Rigid:
    def __init__(self, m):
        self.m = m

    def lay(self, part):
        m = self.m
        if only_moves(m):
            dx, dy = round(m[2]), round(m[5])
            return {(x + dx, y + dy): c for (x, y), c in part.own.items()}, {(x + dx, y + dy): k for (x, y), k in part.marks.items()}, dx == dy == 0
        g, gx, gy = part.grid()
        ends = [put(m, p) for p in ((gx, gy), (gx + g.shape[1], gy), (gx, gy + g.shape[0]), (gx + g.shape[1], gy + g.shape[0]))]
        x0, y0 = math.floor(min(p[0] for p in ends)) - 1, math.floor(min(p[1] for p in ends)) - 1
        x1, y1 = math.ceil(max(p[0] for p in ends)) + 2, math.ceil(max(p[1] for p in ends)) + 2
        X, Y = fine(x0, y0, x1, y1)
        a, b, c, d, e, f = back(m)
        return vote(part.pull(a * X + b * Y + c, d * X + e * Y + f), x0, y0), None, False


class Bent:
    """What lies along a line: `was` and `now` are the same line at rest and bent, as many points each; the pixels keep how far they are
    along it and beside it. `m` carries the whole on."""

    def __init__(self, was, now, m=ONE, wide=30):
        self.was, self.now, self.wide = np.array(was, float), np.array([put(m, p) for p in now], float), wide

    def lay(self, part):
        A, N = self.was, self.now
        x0, y0 = np.floor(N.min(axis=0)).astype(int) - self.wide
        x1, y1 = np.ceil(N.max(axis=0)).astype(int) + self.wide
        X, Y = fine(x0, y0, x1, y1)
        def way(L):
            t = np.gradient(L, axis=0)
            return t / np.maximum(1e-6, np.hypot(t[:, 0], t[:, 1]))[:, None]
        ta, tn = way(A), way(N)
        d = (X[..., None] - N[:, 0]) ** 2 + (Y[..., None] - N[:, 1]) ** 2
        i = d.argmin(axis=-1)
        dx, dy = X - N[i, 0], Y - N[i, 1]
        s, v = dx * tn[i, 0] + dy * tn[i, 1], -dx * tn[i, 1] + dy * tn[i, 0]
        return vote(part.pull(A[i, 0] + ta[i, 0] * s - ta[i, 1] * v, A[i, 1] + ta[i, 1] * s + ta[i, 0] * v), x0, y0), None, False


class Mesh:
    """A skin between bones: `was` and `now` are lists of four-cornered patches."""

    def __init__(self, was, now):
        self.was, self.now = was, now

    def lay(self, part):
        pts = [p for q in self.now for p in q]
        x0, y0 = math.floor(min(p[0] for p in pts)) - 2, math.floor(min(p[1] for p in pts)) - 2
        x1, y1 = math.ceil(max(p[0] for p in pts)) + 3, math.ceil(max(p[1] for p in pts)) + 3
        X, Y = fine(x0, y0, x1, y1)
        sx, sy = np.full(X.shape, np.nan), np.full(X.shape, np.nan)
        for q, p in zip(self.was, self.now):
            for tri in ((0, 1, 2), (0, 2, 3)):
                (ax, ay), (bx, by), (cx, cy) = (p[k] for k in tri)
                D = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
                if abs(D) < 1e-6:
                    continue
                u = ((by - cy) * (X - cx) + (cx - bx) * (Y - cy)) / D
                v = ((cy - ay) * (X - cx) + (ax - cx) * (Y - cy)) / D
                w = 1 - u - v
                ok = (u >= -.04) & (v >= -.04) & (w >= -.04)
                A, B_, C = (q[k] for k in tri)
                sx[ok], sy[ok] = (u * A[0] + v * B_[0] + w * C[0])[ok], (u * A[1] + v * B_[1] + w * C[1])[ok]
        return vote(part.pull(sx, sy), x0, y0), None, False


# --- writing a still down ---

class Notes:
    """Follows a figure while it is drawn."""

    def __init__(self, f):
        self.f, self.parts, self.name, self.seen, self.laid = f, [], "first", {}, set()

    def cut(self, name):
        now, own, marks = self.f._px, {}, {}
        for q, c in now.items():
            was = self.seen.get(q)
            if q in self.laid or was is None:
                own[q] = c
            elif was != c:
                marks[q] = ("=", c) if isinstance(was, tuple) and was[1] == 0 else ("-", was[1] - c[1]) if isinstance(c, tuple) and isinstance(was, tuple) and c[0] == was[0] and c[1] > 0 else ("=", c)
        if own:
            self.parts.append(Part(self.name, own, marks))
        self.seen, self.laid, self.name = dict(now), set(), name


def written(draw):
    """The parts of a still, in the order they lie on one another."""
    B.notes = Notes
    try:
        f = draw()
    finally:
        B.notes = None
    f.notes.cut("")
    assert compose(f.notes.parts, {}) == dict(draw()._px), "the parts do not make the still"
    return f.notes.parts


SIDES = ((1, 0), (-1, 0), (0, 1), (0, -1))


def mark(out, q, m):
    c = out.get(q)
    if c is not None and m is not None:
        out[q] = m[1] if m[0] == "=" else (c[0], max(1, min(5, c[1] - m[1]))) if isinstance(c, tuple) and c[1] > 0 else c


def compose(parts, pose, more=None, last=None):
    """`pose`: name of a part -> where it is; one not in it stays. `more`: name -> fn(out), drawn just before that part. None: it is not there."""
    out = {}
    for p in parts:
        if more and p.name in more:
            more[p.name](out)
        if p.name in pose and pose[p.name] is None:
            continue
        own, marks, still = pose[p.name].lay(p) if p.name in pose else (p.own, p.marks, True)
        if marks is not None:
            for q, m in marks.items():
                if q not in own:
                    mark(out, q, m)
        if not still and p.line is not None:
            for x, y in own:
                for dx, dy in SIDES:
                    q = (x + dx, y + dy)
                    if q not in own and (marks is None or q not in marks):
                        mark(out, q, p.line)
        elif not still and marks is None and p.marks:  # a soft edge
            for q in {(x + dx, y + dy) for x, y in own for dx, dy in SIDES} - own.keys():
                mark(out, q, ("-", 1))
        out.update(own)
    if last:
        last(out)
    return out


def curve(pts, n=40):
    """A line through points, evenly walked."""
    ln = np.array(B.spline(list(pts), 24), float)
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(ln, axis=0).T))])
    t = np.linspace(0, s[-1], n)
    return np.stack([np.interp(t, s, ln[:, 0]), np.interp(t, s, ln[:, 1])], axis=1)


def bend(line, degs):
    """The same line with its joints turned: `degs(u)` is how far it has been turned at u of its length, the root staying."""
    line = np.array(line, float)
    d = np.diff(line, axis=0)
    out = [line[0]]
    for i, (x, y) in enumerate(d):
        a = math.radians(degs((i + .5) / len(d)))
        out.append(out[-1] + np.array([x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)]))
    return np.array(out)


def end_of(line, now):
    """Where what sits on the end of a bent line goes."""
    a, b = np.array(line), np.array(now)
    k = max(2, len(a) // 6)
    d = lambda L: math.degrees(math.atan2(*(L[-1] - L[-1 - k])[::-1]))
    m = turn(d(b) - d(a), tuple(a[-1]))
    return then(m, move(*(b[-1] - a[-1])))


class Wing:
    """The bones of a wing as they were drawn: shoulder, elbow, wrist, the tips of its fingers with their bows, and where its skin ends."""

    def __init__(self, name, shoulder, elbow, wrist, tips, rear, root, k=1.0):
        s = lambda p: (p[0] * k, p[1] * k)
        self.name, self.S, self.E, self.W = name, s(shoulder), s(elbow), s(wrist)
        self.tips, self.rear, self.root = [(s(t), b) for t, b in tips], s(rear), s(root)

    def pose(self, arm=0.0, fore=0.0, fan=0.0, close=0.0, base=ONE, parts=("arm", "fore", "claw")):
        """`arm`: turned about the shoulder; `fore`, about the elbow, `fan`, about the wrist, come on top. `close`: the fingers drawn to the first by a share."""
        if not (arm or fore or fan or close):  # it only goes along
            return rigid(["%s.f%d" % (self.name, i) for i in range(len(self.tips))] + ["%s.%s" % (self.name, n) for n in ("web",) + tuple(parts)], base)
        a = then(turn(arm, self.S), base)
        f = then(turn(fore, self.E), a)
        h = then(turn(fan, self.W), f)
        out, first = {}, B.heading(self.W, self.tips[0][0])
        grid = lambda tips, W, rear, root: [B.bez(W, B.bow(W, t, b), t, 6) for t, b in tips] + [[B.mix(root, rear, i / 6) for i in range(7)]]
        fingers = []
        for i, (t, b) in enumerate(self.tips):
            off = (B.heading(self.W, t) - first + 180) % 360 - 180
            fingers.append(then(turn(-off * close, self.W), h))
            out["%s.f%d" % (self.name, i)] = Rigid(fingers[-1])
        was = grid(self.tips, self.W, self.rear, self.root)
        now = [[put(fingers[i], p) for p in ln] for i, ln in enumerate(was[:-1])] + [[put(base, p) for p in was[-1]]]
        old, new = [], []
        for i in range(len(was) - 1):
            for lo, hi in ((j / 4, (j + 1) / 4) for j in range(4)):
                for u in range(6):
                    for src, dst in ((was, old), (now, new)):
                        c = lambda k, u: B.mix(src[i][u], src[i + 1][u], k)
                        dst.append((c(lo, u), c(hi, u), c(hi, u + 1), c(lo, u + 1)))
        out[self.name + ".web"] = Mesh(old, new)
        for n, m in zip(parts, (a, f, f)):
            out["%s.%s" % (self.name, n)] = Rigid(m)
        return out


class Leg:
    def __init__(self, name, hip, knee, toe, k=1.0):
        s = lambda p: (p[0] * k, p[1] * k)
        self.name, self.hip, self.knee, self.toe = name, s(hip), s(knee), s(toe)

    def pose(self, foot=(0, 0), base=ONE, tilt=0.0):
        """The foot is moved by `foot` from its place on the ground, whatever the body (`base`) does; the knee is found between them."""
        H = put(base, self.hip)
        T = (self.toe[0] + foot[0], self.toe[1] + foot[1])
        a, b = math.dist(self.hip, self.knee), math.dist(self.knee, self.toe)
        c = min(max(math.dist(H, T), abs(a - b) + .1), max(a + b - .05, min(a + b, math.dist(self.hip, self.toe))))
        ahead = (self.knee[0] - self.hip[0]) * (self.toe[1] - self.hip[1]) - (self.knee[1] - self.hip[1]) * (self.toe[0] - self.hip[0])
        g = math.degrees(math.acos((a * a + c * c - b * b) / (2 * a * c))) * (-1 if ahead > 0 else 1)
        d = B.heading(H, T)
        thigh = d + g - B.heading(self.hip, self.knee)
        K = (H[0] + a * math.cos(math.radians(d + g)), H[1] + a * math.sin(math.radians(d + g)))
        shin = B.heading(K, T) - B.heading(self.knee, self.toe)
        near = lambda v: 0.0 if abs(v) < .4 else v
        thigh, shin = near((thigh + 180) % 360 - 180), near((shin + 180) % 360 - 180)
        t = then(turn(thigh, self.hip), move(H[0] - self.hip[0], H[1] - self.hip[1]))
        s = then(turn(shin, self.knee), move(K[0] - self.knee[0], K[1] - self.knee[1]))
        f = move(round(foot[0]), round(foot[1]))
        if tilt:
            f = then(turn(tilt, self.toe), f)
        return {self.name + ".thigh": Rigid(t), self.name + ".shin": Rigid(s), self.name + ".foot": Rigid(f)}


def rigid(names, m):
    return {n: Rigid(m) for n in names}


def wave(k, lag=0.0):
    return math.sin(2 * math.pi * (k - lag))


def step(k, reach, up, down=.62):
    """One foot at k of a stride: how far ahead of its place, and how high."""
    k %= 1.0
    if k < down:
        return (reach * (1 - 2 * k / down), 0)
    q = (k - down) / (1 - down)
    return (-reach * math.cos(math.pi * q), -up * math.sin(math.pi * q))


def fig(px, middle, ground, n):
    """The finished picture on its canvas."""
    f = Fig()
    f.paint({(x - middle + n // 2, y - ground + n): c for (x, y), c in px.items()}, False)
    return f
