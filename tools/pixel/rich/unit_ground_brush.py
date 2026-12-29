"""Brushes of the Rover, the Battle Bus and the Thunderer: cut plates with a lit edge, seams and rivets, gold trim, windows,
cloth and wheels, all at their final size. A part is a Sheet that is drawn once and then stamped, so only the pose changes."""
import functools, math
import sizes
from beast_titan_brush import Place, Sheet, fill, line
from core import Fig, PACK

HERE = Place()


class Iron(Sheet):
    """Pixels are {(x, y): (ramp, step)}. `X` is where a part's own coordinates lie (a Place)."""

    def plate(self, pts, ramp="mech", step=3, X=HERE, fold=None, dark=9):
        self.slab(X, pts, ramp, step, fold, dark)

    def by(self, cells, by):
        for q in cells:
            c = self.px.get(q)
            if c and c[1] > 0:
                self.px[q] = (c[0], max(1, min(5, c[1] + by)))

    def seam(self, *pts, X=HERE):
        """A joint between two plates: a dark line, and the next plate's edge lit beside it."""
        P = [X(p) for p in pts]
        cut = {q for a, b in zip(P, P[1:]) for q in line(a, b)}
        wide = abs(P[-1][0] - P[0][0]) >= abs(P[-1][1] - P[0][1])
        self.by(cut, -2)
        self.by({(x, y + 1) if wide else (x + 1, y) for x, y in cut} - cut, 1)

    def rivets(self, *pts, X=HERE):
        for x, y in (tuple(round(v) for v in X(p)) for p in pts):
            self.by([(x, y)], 2)
            self.by([(x, y + 1)], -1)

    def trim(self, *pts, X=HERE, ramp="gold", step=4, beat=4):
        """A bead of metal along an edge, a bright link every few pixels, with its shadow under it."""
        P = [X(p) for p in pts]
        Q = list(dict.fromkeys(q for a, b in zip(P, P[1:]) for q in line(a, b)))
        self.by({(x, y + 1) for x, y in Q} - set(Q), -1)
        for i, q in enumerate(Q):
            self.px[q] = (ramp, step + (i % beat == 1) - (i % beat == beat - 1))

    def light(self, pts, ramp, X=HERE, top=5, low=2):
        """A pane with fire behind it, hottest at the heart."""
        cells = fill([X(p) for p in pts], 4)
        if not cells:
            return
        cx, cy = (sum(q[i] for q in cells) / len(cells) for i in (0, 1))
        r = max(math.dist(q, (cx, cy)) for q in cells) + 0.5
        self.lay({q: (ramp, max(low, round(top - (top - low) * math.dist(q, (cx, cy)) / r))) for q in cells}, 9)

    def letters(self, x, y, rows, ramps=("mech", "fire", "gold"), X=HERE, dark=9):
        self.rows_of_letters(X, (x, y), rows, *ramps, dark=dark)

    def fig(self):
        f = Fig()
        f.paint(self.px, False)
        return f


def once(fn):
    """A part that is drawn once and kept."""
    return functools.lru_cache(None)(fn)


def cloth(w, h, t, ramp="red", mark=(), tails=2, drag=0.0, hem="gold", sway=1.0):
    """A cloth hanging from its top row at (0, 0): every row moves as a whole, more to the foot. `drag` blows it back."""
    s = Iron()
    for y in range(h):
        k = y / max(1, h - 1)
        by = round(math.sin(2 * math.pi * t - y * 0.45) * k * sway - drag * k ** 1.4)
        for x in range(w):
            if y >= h - 2 and tails and abs(((x + 0.5) * tails / w) % 1 - 0.5) > (0.42 if y == h - 2 else 0.2):
                continue
            fold = math.sin(2 * math.pi * t - y * 0.45 + x * 0.9)
            s.px[x + by, y] = (ramp, (1 if x == 0 else 4 if x == w - 2 else 3 if x > w / 3 else 2) - (fold < -0.75 and 0 < x < w - 1)) if y or not hem else (hem, 4)
        for i, j in mark:
            if j == y:
                s.px[i + by, y] = ("gold", 4)
    return s


@functools.lru_cache(None)
def wheel(r, turn, spokes=6, light="fire", hub=2.6, studs=12, wide=0.5, rim=3.2, tread=3, shine=3):
    """A rose window that rolls: a studded tyre, a steel rim lit from above, and fire between its spokes. Its middle is (0, 0)."""
    votes, px = 7, {}
    m = math.ceil(r + 1)
    for y in range(-m, m + 1):
        for x in range(-m, m + 1):
            got = {}
            for i in range(votes):
                for j in range(votes):
                    u, v = x + (i - 3) / votes, y + (j - 3) / votes
                    d, a = math.hypot(u, v), (math.atan2(v, u) / math.tau - turn) % 1.0
                    up = -v / max(0.1, d)
                    lit = 1 if up > 0.45 else -1 if up < -0.5 else 0
                    q = abs((a * spokes) % 1 - 0.5) * 2  # 1 on a spoke, 0 between two
                    if d > r + 0.5:
                        c = None
                    elif d > r - 1.6:
                        c = ("mech_dark", (tread if (a * studs) % 1 < wide else 1) + max(0, lit))
                    elif d > r - rim:
                        c = ("mech", shine + lit)
                    elif d < hub * 0.5:
                        c = (light, 5)
                    elif d < hub:
                        c = ("gold", 3 + max(0, lit))
                    elif (1 - q) * math.pi / spokes * d < 1.0:
                        c = ("mech_pale", 2 + lit)
                    else:
                        c = (light, 2) if d < hub + 1.3 else ("mech_dark", 1)
                    got[c] = got.get(c, 0) + 1
            best = max(got, key=lambda k: (got[k], str(k)))
            if best:
                px[x, y] = best
    return Iron(px)


def add(kind, k, n, anims, tip, **more):
    """Puts a kind into the pack as it is: it is drawn at the size it has in the game, so nothing resizes it."""
    figs = {name: [s.fig() for s in frames] for name, frames in anims.items()}
    xs = [v for frames in figs.values() for f in frames for q in f.px for v in q]
    cell = n + 2 * (2 + max(0, -min(xs), max(xs) - n + 1))
    was = sizes.SIZE.pop(kind, None)
    PACK.add(kind, n, cell, figs, tip, **more)
    if was is not None:
        sizes.SIZE[kind] = was
    PACK.kinds[kind]["info"]["k"] = k
