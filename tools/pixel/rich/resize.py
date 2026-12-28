"""Draws a figure again at another size, from its noted strokes (core.Fig.ops). See docs/rich-style.md, Sizes.

Round bodies, limbs, plates and blades are drawn afresh, so a big beast gets more fur and not fatter fur. Patches
written as rows are stretched with their corners smoothed. Eyes, rivets, sparks and thin lines keep their size in
pixels: small detail on a large body is what makes it look large.
"""
import inspect, math
import core
from core import Fig, Px, Stamp, Tool, INK, keyed

PLATED = {"steel", "iron", "stone", "white", "mech", "mech_dark", "mech_pale", "beast_shell", "zb_plate", "marble"}  # stuffs that show seams and rivets
SMALL = 3  # a spot of this many pixels or fewer is a detail, and keeps its size


def centre(v, k):
    return (v + 0.5) * k - 0.5


def back(v, k):
    return (v + 0.5) / k - 0.5


class Sizer:
    """Resizes all the frames of one kind by `k`. A part that is the same in several frames keeps the same pixels in
    each, and parts that move together move together."""

    def __init__(self, k, part=1):
        self.head = Sizer(k * part) if part != 1 else self
        self.k, self.rest, self.tools, self.patches, self.figs = k, {}, {}, {}, {}

    # --- places ---
    def spot(self, x, y, key):
        """The corner of a part: scaled where it was first seen, then moved by the scaled way it has gone."""
        x0, y0 = self.rest.setdefault(key, (x, y))
        k = self.k
        return round(x0 * k) + round((x - x0) * k), round(y0 * k) + round((y - y0) * k)

    # --- patches ---
    def patch(self, px):
        """Pixels stretched from (0, 0): corners are cut the way scale2x does."""
        k = self.k
        if k < 1:
            return self.shrunk(px)
        w, h = max(x for x, _ in px) + 1, max(y for _, y in px) + 1
        at, out = px.get, {}
        for Y in range(round(h * k)):
            sy = min(h - 0.01, (Y + 0.5) * h / round(h * k))
            j = int(sy)
            up = sy - j < 0.5
            for X in range(round(w * k)):
                sx = min(w - 0.01, (X + 0.5) * w / round(w * k))
                i = int(sx)
                c = at((i, j))
                a, b = at((i, j - 1 if up else j + 1)), at((i - 1 if sx - i < 0.5 else i + 1, j))
                if a == b and a != c and at((i, j + 1 if up else j - 1)) != a and at((i + 1 if sx - i < 0.5 else i - 1, j)) != a:
                    c = a
                if c is not None:
                    out[X, Y] = c
        return riveted(out) if k >= 1.25 else out

    def shrunk(self, px):
        """Fewer columns and rows: those most like their neighbour are folded into it."""
        w, h = max(x for x, _ in px) + 1, max(y for _, y in px) + 1
        cols = folds([[px.get((x, y)) for y in range(h)] for x in range(w)], max(1, round(w * self.k)))
        rows = folds([[px.get((x, y)) for x in range(w)] for y in range(h)], max(1, round(h * self.k)))
        out = {}
        for (x, y), c in px.items():
            q = (cols[x], rows[y])
            if q not in out or weight(c) > weight(out[q]):
                out[q] = c
        return out

    def rows(self, rows, ramps):
        key = (tuple(rows), ramps)
        if key not in self.patches:
            px = keyed(rows, ramps)
            self.patches[key] = self.patch(px) if px else {}
        return self.patches[key]

    def lay(self, cells):
        """Loose pixels, as a patch from their own corner."""
        if not cells:
            return {}
        x0, y0 = min(x for x, _ in cells), min(y for _, y in cells)
        X, Y = self.spot(x0, y0, hash(frozenset((x - x0, y - y0) for x, y in cells)))
        return {(X + x, Y + y): c for (x, y), c in self.patch({(x - x0, y - y0): c for (x, y), c in cells.items()}).items()}

    def dots(self, cells, seen):
        """Spots and lines set one by one. Small and thin ones keep their pixels, the rest is a patch."""
        k, out, solid = self.k, {}, {}
        left = dict(cells)
        while left:
            part, todo = {}, [next(iter(left))]
            while todo:
                q = todo.pop()
                if q in left:
                    part[q] = left.pop(q)
                    todo += [(q[0] + i, q[1] + j) for i in (-1, 0, 1) for j in (-1, 0, 1)]
            if len(part) <= SMALL:
                x0, y0 = min(x for x, _ in part), min(y for _, y in part)
                X, Y = self.settle(x0, y0, max(x for x, _ in part) - x0 + 1, max(y for _, y in part) - y0 + 1, seen)
                out.update({(X + x - x0, Y + y - y0): c for (x, y), c in part.items()})
            elif not any((x + 1, y) in part and (x, y + 1) in part and (x + 1, y + 1) in part for x, y in part):
                for (x, y), c in part.items():
                    a = (centre(x, k), centre(y, k))
                    for i, j in ((1, 0), (0, 1), (1, 1), (-1, 1)):
                        if (x + i, y + j) in part and not (i and j and ((x + i, y) in part or (x, y + j) in part)):
                            n = math.ceil(k)
                            for m in range(1, n):
                                u = m / n
                                out[round(a[0] + i * k * u), round(a[1] + j * k * u)] = c if u < 0.5 else part[x + i, y + j]
                for (x, y), c in part.items():
                    out[round(centre(x, k)), round(centre(y, k))] = c
            else:
                solid.update(part)
        return {**self.lay(solid), **out}

    def settle(self, x, y, w, h, seen):
        """Where a small thing of w by h pixels goes: on the same spot of the patch it was on, else in proportion."""
        k = self.k
        for px, py, pw, ph, X, Y in reversed(seen):
            if px <= x < px + pw and py <= y < py + ph:
                return X + round((x - px + w / 2.0) * round(pw * k) / pw - w / 2.0), Y + round((y - py + h / 2.0) * round(ph * k) / ph - h / 2.0)
        return round((x + w / 2.0) * k - w / 2.0), round((y + h / 2.0) * k - h / 2.0)

    # --- things that turn ---
    def tool(self, t):
        if getattr(t, "native", False):
            return t  # drawn at its final size already
        if id(t) not in self.tools:
            if t.eye and self.head is not self:
                self.tools[id(t)] = (self.head.tool(t), t)
                return self.tools[id(t)][0]
            q = Tool.__new__(Tool)
            src = getattr(t, "src", None)
            if src is not None:
                q.px = dict(self.fig(src)._px)
                q.grip = tuple(centre(v, self.k) for v in t.grip)
                put = lambda x, y: (centre(x + 0.5, self.k) - 0.5, centre(y + 0.5, self.k) - 0.5)
            else:
                x0, y0 = min(x for x, _ in t.px), min(y for _, y in t.px)
                w, h = max(x for x, _ in t.px) - x0 + 1, max(y for _, y in t.px) - y0 + 1
                kx, ky = round(w * self.k) / w, round(h * self.k) / h
                X, Y = round(x0 * self.k), round(y0 * self.k)
                q.px = {(X + x, Y + y): c for (x, y), c in self.patch({(x - x0, y - y0): c for (x, y), c in t.px.items()}).items()}
                q.grip = (X + centre(t.grip[0] - x0, kx), Y + centre(t.grip[1] - y0, ky))
                put = lambda x, y: (X + (x - x0 + 1.0) * kx - 1.0, Y + (y - y0 + 1.0) * ky - 1.0)
            eyes = (t.eye,) if t.eye and not isinstance(t.eye[0], tuple) else t.eye
            q.eye = tuple(put(x, y) + (name,) for x, y, name in eyes)
            q.tip = q.grip2 = None
            self.tools[id(t)] = (q, t)  # the old one too, so that its id is not given to another
        return self.tools[id(t)][0]

    # --- a figure ---
    def fig(self, f):
        if id(f) in self.figs:
            return self.figs[id(f)][0]
        g = f.blank()
        g.quiet = 1
        k, seen = self.k, []
        inner = None
        for op in f.ops:
            if op[0] == "part":
                if self.head is self:
                    continue
                if inner:
                    q = self.head.fig(inner)
                    X, Y = round(centre(inner.joint[0], k) - centre(inner.joint[0], self.head.k)), round(centre(inner.joint[1], k) - centre(inner.joint[1], self.head.k))
                    g.paint({(x + X, y + Y): c for (x, y), c in q._px.items()})
                inner = None
                if op[1]:
                    inner = Fig()
                    inner.joint = op[2]
                continue
            if inner:
                inner.ops.append(op)
                continue
            if op[0] == "call":
                _, fn, a, kw, how = op
                b = inspect.signature(fn).bind(g, *a, **kw)
                for name, kind in how.items():
                    if b.arguments.get(name) is not None:
                        b.arguments[name] = self.arg(b.arguments[name], kind)
                fn(*b.args, **b.kwargs)
            elif op[0] == "g":
                _, x, y, rows, ramps, rim = op
                px = self.rows(rows, ramps)
                if px:
                    X, Y = self.spot(x, y, (tuple(rows), ramps))
                    g.paint({(X + i, Y + j): c for (i, j), c in px.items()}, rim)
                    seen.append((x, y, max(len(r.rstrip(" .")) for r in rows), len(rows), X, Y))
            elif op[0] == "paint":
                g.paint(self.stamp(op[1]) if isinstance(op[1], Stamp) else self.lay(op[1]), op[2])
            elif op[0] == "dots":
                dict.update(g._px, self.dots(op[1], seen))
            elif op[0] == "cut":
                for q in self.lay({q: 0 for q in op[1]}):
                    g._px.pop(q, None)
            elif op[0] == "ground":
                g.ground(round((op[1] + 1) * k) - 1)
            elif op[0] == "eye":
                X, Y = self.settle(op[1], op[2], 2, 2, seen)
                g.eye(X, Y, op[3])
        for light in ("under", "over"):
            if hasattr(f, light):
                setattr(g, light, self.dots(getattr(f, light), seen))
        if hasattr(f, "step"):
            g.step = f.step
        self.figs[id(f)] = (g, f)
        return g

    def canvas(self, n, anims, tip, meta):
        """The new canvas, a cell that holds every frame, and the named places on them."""
        k, m = self.k, round(n * self.k)
        far = 0
        for f in (f for figs in anims.values() for f in figs):
            for px in (f._px, getattr(f, "under", {}), getattr(f, "over", {})):
                for x, y in px:
                    far = max(far, m // 2 - x, x + 1 - m // 2, m // 2 - y, y + 1 - m // 2)
        cell = 2 * (int(far) + 2) + m % 2
        there = lambda p: tuple(centre(v, k) + (m - n * k) / 2.0 for v in p)
        out = {}
        for name, v in meta.items():
            if name == "deck":  # a bus: the row its riders stand behind, and how it rocks
                out[name] = round(v * k)
                continue
            if name == "rocks":
                out[name] = {a: [round(q * k) for q in o] for a, o in v.items()}
                continue
            out[name] = there(v) if name.endswith("tip") else [[round(q * k, 1) for q in p] for p in v] if name == "aims" else v
        return m, cell, there(tip), out

    def stamp(self, s):
        a, b, c = s.how
        k = self.k
        if isinstance(a, Tool):
            return self.tool(a).at((centre(b[0], k), centre(b[1], k)), c)
        if isinstance(a, Fig):
            X, Y = self.spot(b, c, ("moved", id(a)))
            return {(x + X, y + Y): q for (x, y), q in self.fig(a)._px.items()}
        return a(self.arg(b, "pts"), self.arg(c, "where"))

    def arg(self, v, kind):
        k = self.k
        if kind == "at":
            return centre(v, k)
        if kind == "pt":
            return tuple(centre(q, k) for q in v)
        if kind == "pts":
            return [tuple(centre(q, k) for q in p) for p in v]
        if kind == "size":
            return v * k
        if kind == "sizes":
            return tuple(q * k for q in v)
        if kind == "width":
            return max(1, round(v * k))
        if kind == "rx":
            return v * k + (k - 1) / 2.0
        if kind == "low":
            return round(v * k)
        if kind == "high":
            return round((v + 1) * k) - 1
        if kind == "by":
            return tuple(round(q * k) for q in v)  # whole pixels: textures count in them
        if kind == "blobs":
            return [(centre(b[0], k), centre(b[1], k), b[2] * k + (k - 1) / 2.0, b[3] * k + (k - 1) / 2.0) for b in v]
        if kind == "ats":
            return [centre(q, k) for q in v]
        if kind == "edge":
            return lambda Y: centre(v(back(Y, k)), k)
        if kind == "look":
            return lambda u, w: v(u / k, w / k)
        if kind == "where":
            def there(X, Y):
                try:
                    return v(back(X, k), back(Y, k))
                except (KeyError, TypeError, IndexError):
                    return v(round(back(X, k)), round(back(Y, k)))
            return there
        raise ValueError(kind)


def riveted(px):
    """Seams and rivets on the flat middles of big plates: at this size a bare one looks like a blown up small one."""
    out = dict(px)
    for (x, y), c in px.items():
        if not isinstance(c, tuple) or c[0] not in PLATED or not 1 < c[1] < 5:
            continue
        if any(px.get((x + i, y + j)) != c for i in (-1, 0, 1) for j in (-1, 0, 1)):
            continue
        u, v = x % 10, y % 7
        if u == 5:
            out[x, y] = (c[0], c[1] - 1)
        elif u in (3, 7) and v == 3:
            out[x, y] = (c[0], c[1] + 1)
        elif u in (3, 7) and v == 4:
            out[x, y] = (c[0], c[1] - 1)
    return out


def weight(c):
    """How much a pixel matters when two become one: ink and glints before flat middles."""
    if not isinstance(c, tuple):
        return 9
    return (6, 2, 1, 0, 3, 5)[c[1]]


def folds(lines, n):
    """For every line, which of the n left it goes to. The cheapest neighbours are folded together, never three in one."""
    groups = [[i] for i in range(len(lines))]

    def cost(a, b):
        return sum((p is None) != (q is None) and 3 or p != q and (1 if isinstance(p, tuple) and isinstance(q, tuple) and p[0] == q[0] else 2) for p, q in zip(a, b))
    while len(groups) > n:
        i = min((i for i in range(len(groups) - 1)), key=lambda i: (len(groups[i]) + len(groups[i + 1]) > 2, cost(lines[groups[i][-1]], lines[groups[i + 1][0]]), abs(i - len(groups) / 2.0)))
        groups[i:i + 2] = [groups[i] + groups[i + 1]]
    return {line: g for g, group in enumerate(groups) for line in group}
