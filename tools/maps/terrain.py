"""Turns a plan of flat shapes into the land of a mission: a picture, and the cells the game walks on.

The land is stone decks, high ones and low ones, over a dark void, joined by stairs and bridges. A map is a height
field at art-pixel size (16 to a tile) and everything else follows from it: a step down toward us shows a wall as tall
as the drop, high ground throws a shadow to the right, and a cell can be walked on when all of it is deck or stairs. So
the picture and the rules never disagree. Floors and walls are laid from the pieces of a squad run (art/rich/fx/deck_*,
view/rich_floor.gd), so both modes are of a piece. See docs/missions/maps.md. Distances are in tiles, y runs down;
`lantern_road.py` is an example.
"""
import json, math, os
import numpy as np
import cv2
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FX = os.path.join(ROOT, "art", "rich", "fx")
OUT_ART = os.path.join(ROOT, "art", "rich", "maps")
OUT_DATA = os.path.join(ROOT, "data", "missions", "maps")

N = 16  # art pixels to a tile
RISE = 32  # art pixels a level is high
VOID = -6.0  # the level of whatever is not land
RUN = 5  # tiles from the head of any stairs to their foot

TURNS = ((1, 0), (2, 1), (1, 1), (1, 2), (0, 1))  # the only slopes anything may run at: 0, 30, 45, 60 and 90 degrees in pixels


def shifted(a, dx, dy, fill):
    """`a` moved by whole pixels; what comes in from outside is `fill`."""
    out = np.full_like(a, fill)
    h, w = a.shape[:2]
    out[max(0, dy):min(h, h + dy), max(0, dx):min(w, w + dx)] = a[max(0, -dy):min(h, h - dy), max(0, -dx):min(w, w - dx)]
    return out


def snapped(a, b):
    """Whether a line from `a` to `b` runs at one of the slopes allowed."""
    dx, dy = abs(b[0] - a[0]), abs(b[1] - a[1])
    return any(abs(dx * q - dy * p) < 1e-6 for p, q in TURNS)


def rails_through(corners):
    """The rails' line through points joined square: every corner is cut the same way, at 30, 45 and 60 degrees."""
    out = [np.array(corners[0], float)]
    for a, b, c in zip(corners, corners[1:], corners[2:]):
        a, b, c = (np.array(p, float) for p in (a, b, c))
        d, e = np.sign(b - a), np.sign(c - b)
        out += [b - d * 4.5, b - d * 2.5 + e, b - d + e * 2.5, b + e * 4.5]
    out.append(np.array(corners[-1], float))
    assert all(snapped(p, q) for p, q in zip(out, out[1:])), out
    return np.array(out)


class Land:
    def __init__(self, size, pad=10):
        self.size, self.pad = size, pad
        s = self.shape = ((size[1] + 2 * pad) * N, (size[0] + 2 * pad) * N)
        self.yy, self.xx = np.mgrid[0:s[0], 0:s[1]]
        self.level = np.full(s, VOID, np.float32)
        self.walk = np.zeros(s, bool)
        self.steps = np.zeros(s, np.int32)  # over 0 on stairs: pixels from their head
        self.curb = np.zeros(s, np.int32)  # over 0 on the low walls down their sides: pixels from the outer edge
        self.bridge = np.zeros(s, bool)
        self.flights = []  # (x of the middle, y of the head, tiles across) of every stairs
        self.sores = []  # [x, y, r]: the ground goes bad round here
        self.decor = []  # [kind, x, y (its foot)]
        self.blocked = set()  # cells a decoration stands on

    # --- shapes ---

    def px(self, p):
        return (np.asarray(p, float) + self.pad) * N

    def poly(self, *points):
        """A mask from corners in whole tiles, joined straight or at 45 degrees only."""
        for a, b in zip(points, points[1:] + points[:1]):
            assert a[0] == b[0] or a[1] == b[1] or abs(a[0] - b[0]) == abs(a[1] - b[1]), (a, b)
        m = np.zeros(self.shape, np.uint8)
        q = self.px(points).astype(np.int32)
        cv2.fillPoly(m, [q], 1)
        m[q[:, 1].max():], m[:, q[:, 0].max():] = 0, 0  # OpenCV fills its last row and column too
        return m > 0

    def block(self, x0, y0, x1, y1, cut=2):
        """A box with its corners cut."""
        return self.poly((x0, y0 + cut), (x0 + cut, y0), (x1 - cut, y0), (x1, y0 + cut), (x1, y1 - cut), (x1 - cut, y1), (x0 + cut, y1), (x0, y1 - cut))

    def deck(self, mask, level):
        self.level[mask] = level
        self.walk[mask] = True

    def pit(self, mask):
        self.level[mask] = VOID
        self.walk[mask] = False

    def stairs(self, x, y, wide=7):
        """One flight, always the same: down toward us from the edge of a high deck at `y`, its middle at `x`."""
        cx, top = self.px((x, y)).astype(int)
        half = int(wide * N / 2)
        on = (slice(top, top + RUN * N), slice(cx - half, cx + half))
        down = self.yy[on] - top
        side = np.minimum(self.xx[on] - (cx - half), cx + half - 1 - self.xx[on])
        self.level[on] = 1.0 - down / (RUN * N)
        self.steps[on] = down + 1
        self.curb[on] = np.where(side < 6, side + 1, 0)
        self.walk[on] = side >= 6
        self.flights.append((x, y, wide))
        for s in (-1, 1):
            self.put("lamp", x + s * (wide / 2 - 0.2), y + RUN + 0.05)

    def span(self, x0, y0, x1, y1, level):
        """A bridge from one deck to another as high."""
        mask = self.poly((x0, y0), (x1, y0), (x1, y1), (x0, y1)) & ~self.walk
        self.deck(mask, level)
        self.bridge |= mask

    def put(self, name, x, y):
        """Stands a decoration with its foot at (x, y); nobody walks through it."""
        self.decor.append([name, round(float(x), 2), round(float(y), 2)])
        self.blocked.add((math.floor(x), math.floor(y - 0.3)))

    # --- what follows from the heights ---

    def settle(self):
        """Works out walls, shadows and edges. Call it once every height is final."""
        h = np.round(self.level * RISE).astype(np.int16)
        self.deep = np.zeros(self.shape, np.int16)  # how far under the edge above a pixel of a wall is
        self.tall = np.zeros(self.shape, np.int16)  # and how tall that wall is
        for k in range(int(h.max() - h.min()), 0, -1):
            up = shifted(h, 0, k, -999) - h
            hit = up >= max(k, 6)  # the slope of stairs is no wall
            self.deep[hit], self.tall[hit] = k, up[hit]
        self.face = self.deep > 0
        # Shadows fall at 30 degrees. Stairs throw theirs as if they were half as long, so that its edge runs at 60.
        up = np.where(self.steps > 0, np.maximum(0, RISE - (self.steps - 1) * 2 * RISE // (RUN * N)), h)
        shade = np.zeros(self.shape, bool)
        for t in range(1, RISE):
            shade |= shifted(up, t, t // 2, -999) - h > t + 2
        self.shade = shade & ~self.face & (self.level > VOID)

    def cells(self):
        """The game's grid: a level in quarters for every cell that can be walked on, -1 for the others."""
        w, hh = self.size
        a = self.pad * N
        cut = lambda x: x[a:a + hh * N, a:a + w * N].reshape(hh, N, w, N).transpose(0, 2, 1, 3).reshape(hh, w, N * N)
        share = cut(self.walk & ~self.face).mean(axis=2)
        grid = np.where(share >= 0.6, np.median(cut(self.level), axis=2), -1.0)
        for x, y in self.blocked:
            grid[y, x] = -1.0
        # Two cells side by side with a step between them: the one with less floor goes.
        for dx, dy in ((1, 0), (0, 1), (1, 1), (1, -1)):
            for y in range(max(0, -dy), hh - max(0, dy)):
                for x in range(w - dx):
                    p, q = (y, x), (y + dy, x + dx)
                    if grid[p] >= 0 and grid[q] >= 0 and abs(grid[p] - grid[q]) > 0.45:
                        grid[p if share[p] < share[q] else q] = -1.0
        lab, n = ndi.label(grid >= 0)
        if n > 1:  # nothing that cannot be reached from the largest piece
            grid[lab != 1 + int(np.argmax(ndi.sum(grid >= 0, lab, range(1, n + 1))))] = -1.0
        self.grid = grid
        return grid

    def save(self, name, picture, road):
        """The picture for the board, a small one for the minimap, and the cells, rails and lights for the game."""
        os.makedirs(OUT_ART, exist_ok=True)
        os.makedirs(OUT_DATA, exist_ok=True)
        Image.fromarray(picture).quantize(256, dither=Image.Dither.NONE).save(os.path.join(OUT_ART, name + ".png"), optimize=True)
        a = self.pad * N
        part = (slice(a + 4, a + self.size[1] * N, N // 2), slice(a + 4, a + self.size[0] * N, N // 2))
        lev = self.level[part]
        small = np.where((lev > VOID)[..., None], ground(lev) * 1.3, np.array(HULL) * 0.6)
        small[self.face[part] & (lev > VOID)] = np.array(WALL[1]) * 0.8
        small[(self.steps[part] > 0) & (np.arange(small.shape[0])[:, None] % 2 == 0)] *= 1.25
        for p, q in zip(road, road[1:]):
            for t in np.linspace(0, 1, int(np.linalg.norm(q - p) * 3) + 2):
                x, y = p + (q - p) * t
                small[int(y * 2), int(x * 2)] = GOLD[2]
        Image.fromarray(np.clip(small, 0, 255).astype(np.uint8)).save(os.path.join(OUT_ART, name + "_mini.png"), optimize=True)
        rows = ["".join("#" if v < 0 else "0123456789"[int(round(v * 4))] for v in r) for r in self.grid]
        with open(os.path.join(OUT_DATA, name + ".json"), "w") as f:
            f.write('{\n"note": "written by tools/maps/%s.py: change that and run it",\n"size": [%d, %d], "pad": %d,\n"ground": [\n%s\n],\n' % (name, *self.size, self.pad, ",\n".join('"%s"' % r for r in rows)))
            f.write('"road": %s,\n' % json.dumps([[round(float(x), 2), round(float(y), 2)] for x, y in road], separators=(",", ":")))
            f.write('"decor": [\n%s\n]\n}\n' % ",\n".join(json.dumps(d, separators=(",", ":")) for d in self.decor))


# --- the colours of a squad run (view/ui.gd, and _tones in view/rich_floor.gd) ---

def _rgb(s):
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], float)


def _mix(a, b, k):
    return a + (b - a) * k


_BG, _LINE, _TRACK, _TEXT, _EDGE = (_rgb(c) for c in ("2b2825", "4d4843", "3b3733", "f2ede6", "6f675e"))
HULL = _BG * 0.65
WALL = [_BG * 0.55, _mix(_BG, _LINE, 0.4), _mix(_LINE, _EDGE, 0.12), _mix(_LINE, _EDGE, 0.62), _mix(_EDGE, _TEXT, 0.16), _mix(_EDGE, _TEXT, 0.45)]
GOLD = [_mix(_rgb(c), WALL[i + 1], 0.35) for i, c in enumerate(("5c3315", "9a5f20", "d49a35", "f5d678"))]
LOW, HIGH = _mix(_TRACK, _TEXT, 0.025), _mix(_TRACK, _TEXT, 0.15)
ROT = _rgb("2a1d38")


def ground(level):
    """The colour of the deck at a level: low, high, or between the two."""
    return LOW + (HIGH - LOW) * np.clip(level, 0, 1)[..., None]


class Pieces:
    """The sheets a squad run's rooms are laid from, in their colours: RGBA, alpha 0 to 1."""

    def __init__(self):
        info = json.load(open(os.path.join(FX, "icons.json")))
        tones = {}
        for pre, col, alphas in (("d", 0 * _TEXT, (0.1, 0.2, 0.36, 0.55)), ("l", _TEXT, (0.035, 0.07, 0.13)), ("s", 0 * _TEXT, (0.12, 0.24, 0.38)),
                                 ("b", _rgb("d99a3c"), (0.1, 0.2, 0.34)), ("o", 0 * _TEXT, (0.16, 0.32)), ("a", _rgb("e8581c"), (0.16, 0.34)), ("n", _rgb("35a860"), (0.22, 0.42))):
            for i, a in enumerate(alphas):
                tones["%s%d" % (pre, i + 1)] = (*col, a)
        tones["o3"], tones["o4"] = (*_TEXT, 0.03), (*_TEXT, 0.07)
        for i, c in enumerate(WALL):
            tones["w%d" % i] = (*c, 1.0)
        for i, c in enumerate(GOLD):
            tones["g%d" % (i + 1)] = (*c, 1.0)
        key = {k: tones[v] for k, v in info["deck_slab"]["tones"].items() if v in tones}
        self.sheets, self.info = {}, info
        for name in ("deck_slab", "deck_wall"):
            raw = np.array(Image.open(os.path.join(FX, name + ".png")).convert("RGBA")).astype(float)
            out = raw / (1, 1, 1, 255)
            for code, tone in key.items():
                out[(raw[..., :3] == _rgb(code)).all(axis=2) & (raw[..., 3] > 0)] = tone
            self.sheets[name] = out

    def get(self, sheet, piece, i=0):
        e = self.info[sheet]
        c = e["cell"]
        row = e["names"].index(piece)
        return self.sheets[sheet][row * c:row * c + c, i * c:i * c + c]


class Paint:
    """The picture in floats, laid from the ground up."""

    def __init__(self, L, seed=5):
        self.L, self.rng, self.lay = L, np.random.default_rng(seed), Pieces()
        self.land = (L.level > VOID) & ~L.face
        self.open = self.land & (L.steps == 0)
        self.img = np.where((L.level > VOID)[..., None], ground(L.level), HULL * 0.62)

    def stamp(self, piece, x, y, mask):
        """Lays a piece with its corner at a pixel, only where `mask` is."""
        h, w = piece.shape[:2]
        part = (slice(y, y + h), slice(x, x + w))
        a = piece[..., 3:] * mask[part][..., None]
        self.img[part] = self.img[part] * (1 - a) + piece[..., :3] * a

    def plates(self):
        """The floor: a run's plates, nearly all swept bare to their seams and rivets, and those gone bad round a sore."""
        rng = self.rng
        for by in range(0, self.L.shape[0], 2 * N):
            for bx in range(0, self.L.shape[1], 2 * N):
                if not self.open[by:by + 2 * N, bx:bx + 2 * N].any():
                    continue
                how = rng.random()
                parts = [(0, 0, 2, 2)] if how < 0.7 else [(0, 0, 2, 1), (0, 1, 2, 1)] if how < 0.84 else [(0, 0, 1, 2), (1, 0, 1, 2)]
                for x, y, w, h in parts:
                    px, py = bx + x * N, by + y * N
                    part = (slice(py, py + h * N), slice(px, px + w * N))
                    on = self.open[part]
                    if rng.random() < self.bad(px / N + w / 2, py / N + h / 2):
                        self.img[part][on] = self.img[part][on] * 0.45 + ROT * 0.55
                    self.img[part][on] *= 1.0 + rng.choice([-0.035, -0.015, 0.0, 0.0, 0.02])
                    piece = self.lay.get("deck_slab", "big" if w == h else "wide" if w > h else "tall", rng.choice([1, 3]) if rng.random() < 0.06 else 0)[:h * N, :w * N].copy()
                    piece[..., 3] *= 0.7
                    if rng.random() < 0.94:
                        piece[3:-3, 3:-3, 3] = 0
                        for x0, y0 in ((4, 4), (w * N - 6, 4), (4, h * N - 6), (w * N - 6, h * N - 6)):
                            piece[y0, x0] = (*_TEXT, 0.13)
                            piece[y0 + 1, x0] = (0, 0, 0, 0.2)
                    self.stamp(piece, px, py, self.open)

    def bad(self, x, y):
        """How likely a plate is to have gone bad: surely at a sore, less and less towards its reach."""
        return max([1.5 - 1.5 * math.hypot(x - self.L.pad - a, y - self.L.pad - b) / r for a, b, r in self.L.sores] + [0.0])

    def walls(self):
        """The walls under the decks. Two cells high over ground: a run's wall with its arches and torches, on a plain foot.
        Over the void the same coping, a row of lit slits, and then the dark."""
        L = self.L
        ys, xs = np.where(L.face)
        deep = L.deep[ys, xs] - 1
        void, bridge = L.level[ys, xs] == VOID, L.bridge[np.maximum(ys - deep - 1, 0), xs]
        col = (xs // N).astype(int)
        # A wall that runs at a slant keeps only its courses and ribs.
        top = np.full(L.shape, -1, np.int32)
        top[ys, xs] = ys - deep
        slant = np.zeros(len(ys), bool)
        for k in (-3, 3):
            other = top[ys, np.clip(xs + k, 0, L.shape[1] - 1)]
            slant |= (other >= 0) & (np.abs(other - (ys - deep)) == 3)
        pick = self.rng.choice([0, 0, 0, 1, 1, 0, 2, 0, 3, 1, 5], L.shape[1] // N + 1)
        art = np.zeros((2 * N, L.shape[1], 4))
        for c in range(L.shape[1] // N):
            piece = self.lay.get("deck_wall", "rib") if c % 4 == 1 else self.lay.get("deck_wall", "face", pick[c])
            art[:N, c * N:c * N + N] = piece
        x = np.arange(L.shape[1])
        rib = (x // N) % 4 == 1
        for d in range(N, 2 * N):  # the plain foot, its ribs under the torches
            t = np.where(rib, np.select([x % N < 4, x % N < 6, x % N > 11, x % N > 9], [WALL[1].mean(), WALL[4].mean(), WALL[1].mean(), WALL[2].mean()], WALL[3].mean()), WALL[1].mean() if (d - N) % 8 != 7 else WALL[0].mean())
            t = np.where(~rib & ((d - N) % 8 != 7) & ((x + (d - N) // 8 * 8) % N == 0), WALL[0].mean(), t)
            art[d, :, :3] = t[:, None] / WALL[1].mean() * WALL[1]
            art[d, :, 3] = 1
        art[2 * N - 2:, :, :3] = WALL[0]
        img = np.zeros((len(ys), 3))
        plain = np.select([deep == 0, deep == 1, deep == 2, deep == 3, deep == 4], [4, 5, 9, 9, 0], np.where((deep - 5) % 9 == 8, 0, np.where(xs % N < 2, 2, 1)))
        gold = np.where(((xs // 2) % 2 == 0)[:, None], GOLD[2], GOLD[1])
        flat = np.where((plain == 9)[:, None], gold, np.array(WALL)[np.minimum(plain, 5)])
        d = np.minimum(deep, 2 * N - 1)
        img[:] = art[d, xs, :3]
        img[slant] = flat[slant]
        # Over the void: coping, slits, dark.
        hull = np.zeros((3 * N, L.shape[1], 3)) + WALL[0]
        for c in range(L.shape[1] // N):
            hull[:, c * N:c * N + N] = WALL[1] * 0.72
            piece = self.lay.get("deck_wall", "hull", [2, 0, 1, 2, 2, 3][self.rng.integers(0, 6)])
            hull[5:5 + 9, c * N:c * N + N] = piece[6:15, :, :3] * piece[6:15, :, 3:] + hull[5:5 + 9, c * N:c * N + N] * (1 - piece[6:15, :, 3:])
        low = deep[void]
        shown = hull[np.minimum(low, 3 * N - 1), xs[void]]
        shown = np.where((low < 5)[:, None], np.where((np.isin(low, (2, 3)) & ~bridge[void])[:, None], np.where(((xs[void] // 2) % 2 == 0)[:, None], WALL[3], WALL[2]), np.array(WALL)[np.select([low == 0, low == 1, low == 4], [4, 5, 0], 3)]), shown)
        dark = HULL * 0.62
        fade = np.clip((np.floor(low / 6.0) - 2) / 5.0, 0, 1)[:, None]
        fade = np.where(bridge[void][:, None], (low >= 13)[:, None] * 1.0, fade)
        img[void] = shown * (1 - fade) + dark * fade
        self.img[ys, xs] = img
        # Torches of the walls shine at night.
        a = L.pad * N
        for c in range(L.shape[1] // N):
            if c % 4 != 1:
                continue
            mid = c * N + 8
            rows = np.where((top[:, mid] >= 0) & (L.deep[:, mid] == 6) & (L.tall[:, mid] >= RISE) & (L.level[:, mid] > VOID) & (top[:, mid] == top[:, mid - 6]) & (top[:, mid] == top[:, mid + 6]))[0]
            for y in rows:
                L.decor.append(["torch", round((mid - a) / N, 2), round((y - a) / N, 2)])

    def flights(self):
        """The stairs: even steps going from the high deck's colour to the low one's, between two walls with a post at each end."""
        L = self.L
        on = self.land & (L.steps > 0) & (L.curb == 0)
        r = (L.steps - 1) % 8
        self.img[on] *= np.select([r < 1, r < 5, r < 6], [1.5, 1.12, 0.5], 0.7)[on][:, None]
        curb = L.curb * self.land
        for k, c in ((1, WALL[0]), (2, WALL[4]), (3, WALL[3]), (4, WALL[2]), (5, None), (6, WALL[0])):
            m = curb == k
            self.img[m] = c if c is not None else np.where((((L.steps[m] - 1) // 2) % 2 == 0)[:, None], GOLD[2], GOLD[1])
        for x, y, wide in L.flights:
            for s in (-1, 1):
                for end in (0, RUN):
                    self.post(x + s * (wide / 2 - 0.19), y + end)

    def post(self, x, y):
        """A square post with a gold stud, the same at every end of every low wall."""
        cx, cy = self.L.px((x, y)).astype(int)
        for dy in range(-6, 8):
            for dx in range(-5, 5):
                edge = dx in (-5, 4) or dy in (-6, 7)
                c = WALL[0] if edge else WALL[1] if dy > 3 else WALL[5] if dy == -5 or dx == -4 else WALL[2] if dx == 3 or dy == 3 else GOLD[3 if dx < 0 else 2] if -2 <= dx <= 1 and -3 <= dy <= 0 else WALL[4]
                self.img[cy + dy, cx + dx] = c

    def edges(self):
        """A low kerb along every edge of a deck: gold where ground lies below, plain over the void."""
        L = self.L
        for level in (0.0, 1.0):
            deck = self.open & (L.level == level)
            under = (L.level < level - 0.3) & (L.level > VOID) if level > 0 else np.zeros(L.shape, bool)
            gone = L.level == VOID
            far = lambda m: ndi.distance_transform_cdt(~m, metric="chessboard") if m.any() else np.full(L.shape, 99)
            a, b = far(under), far(gone)
            k = np.minimum(a, b)
            gold = a <= b
            dash = ((L.xx + L.yy) // 2) % 2 == 0
            for i, c in ((1, WALL[0]), (2, WALL[4]), (3, WALL[3]), (5, WALL[0])):
                self.img[deck & (k == i)] = c
            on = deck & (k == 4)
            self.img[on] = np.where(gold[on][:, None], np.where(dash[on][:, None], GOLD[2], GOLD[1]), WALL[2])

    def light(self):
        """Shadows of the high ground, and the dark line where a wall meets the floor."""
        L = self.L
        self.img[self.land & L.shade] *= 0.7
        for k, by in ((1, 0.55), (2, 0.8), (3, 0.8), (4, 0.9)):
            self.img[self.land & shifted(L.face, 0, k, False)] *= by

    def rails(self, line):
        """Two rails on dark ties. On stairs they run on a smooth bed between the steps."""
        L = self.L
        for a, b in zip(line, line[1:]):
            p, q = L.px(a), L.px(b)
            long = np.linalg.norm(q - p)
            d = (q - p) / long
            lo, hi = np.floor(np.minimum(p, q) - 20).astype(int), np.ceil(np.maximum(p, q) + 20).astype(int)
            part = (slice(lo[1], hi[1]), slice(lo[0], hi[0]))
            rx, ry = L.xx[part] + 0.5 - p[0], L.yy[part] + 0.5 - p[1]
            u, v = rx * d[0] + ry * d[1], ry * d[0] - rx * d[1]
            on = (u >= -0.01) & (u < long) & ~L.face[part]
            img = self.img[part]
            bed = on & (np.abs(v) < 12.5) & (L.steps[part] > 0)
            img[bed] = (ground(L.level[part]) * 0.86)[bed]
            img[bed & (np.abs(v) > 11.5)] = WALL[0]
            n = max(1, round(long / 8.0))
            img[on & (np.abs(v) < 10.6) & (np.abs((u / long * n) % 1.0 - 0.5) * long / n < 1.6)] = WALL[0]
        for near, col in ((3.4, WALL[0]), (2.0, WALL[4])):
            for side in (-6.0, 6.0):
                self.rail(line, side, near, col)

    def rail(self, line, side, wide, col):
        """One rail: the line moved `side` pixels over, its corners where the moved pieces meet."""
        L = self.L
        pts = [L.px(p) for p in line]
        way = [(q - p) / np.linalg.norm(q - p) for p, q in zip(pts, pts[1:])]
        off = [np.array((-d[1], d[0])) * side for d in way]
        out = [pts[0] + off[0]]
        for i in range(1, len(pts) - 1):
            m = off[i - 1] + off[i]
            out.append(pts[i] + m * side * side / max(1e-6, float(m @ off[i])))
        out.append(pts[-1] + off[-1])
        for p, q in zip(out, out[1:]):
            long = np.linalg.norm(q - p)
            d = (q - p) / long
            lo, hi = np.floor(np.minimum(p, q) - 4).astype(int), np.ceil(np.maximum(p, q) + 4).astype(int)
            part = (slice(lo[1], hi[1]), slice(lo[0], hi[0]))
            rx, ry = L.xx[part] + 0.5 - p[0], L.yy[part] + 0.5 - p[1]
            u, v = rx * d[0] + ry * d[1], ry * d[0] - rx * d[1]
            self.img[part][(u >= -1.0) & (u < long + 1.0) & (np.abs(v) < wide / 2) & ~L.face[part]] = col

    def stop(self, x, y):
        """An eight-sided plate with a gold ring, where the Lantern stops."""
        cx, cy = self.L.px((x, y))
        dx, dy = np.abs(self.L.xx + 0.5 - cx), np.abs(self.L.yy + 0.5 - cy)
        q = np.maximum(np.maximum(dx, dy), (dx + dy) / math.sqrt(2))
        for r, c in ((34, WALL[0]), (33, WALL[4]), (32, WALL[3]), (30, WALL[0]), (29, None), (24, GOLD[1]), (23, GOLD[2]), (21.5, None)):
            self.img[q < r] = c if c is not None else ground(self.L.level[q < r]) * 1.1

    def finish(self):
        return np.clip(np.round(self.img), 0, 255).astype(np.uint8)
