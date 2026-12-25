"""Turns a landscape of plateaus, ramps, water and roads into a picture and into the cells the game walks on.

A map is a height field at art-pixel size (16 to a tile). Everything else follows from it: a step down toward us
shows a face as tall as the drop, a step away from us only a rim, high ground throws a shadow to the right, and a
cell can be walked on when nearly all of it is level ground that no face covers. So the picture and the rules never
disagree. See docs/missions/maps.md. Distances are in tiles, y runs down; `lantern_road.py` is an example.
"""
import json, math, os, sys
import cv2
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools", "pixel", "rich"))
import core
import land  # adds the landscape's ramps to core.RAMPS

N = 16  # art pixels to a tile
RISE = 24  # art pixels a level is high
ART = os.path.join(ROOT, "art", "rich")
OUT_ART = os.path.join(ART, "maps")
OUT_DATA = os.path.join(ROOT, "data", "missions", "maps")

MATS = ["earth", "withered", "ash", "paving", "water", "blight", "rock", "moss", "plank", "rust", "plate"]
M = {k: i for i, k in enumerate(MATS)}
core.RAMPS.setdefault("plate", ["#1c1d22", "#2f3137", "#46484f", "#5f6168", "#7d7f84", "#a5a6a8"])
core.RAMPS.setdefault("plank", ["#1d1513", "#34261f", "#50392b", "#6c503a", "#8a6b4c", "#ab8d66"])
HALF = 11  # tones of a ramp once half steps are filled in


def _tones():
    """Every material as 11 tones, half a step apart, so patches of ground can differ softly."""
    out = np.zeros((len(MATS), HALF, 3), np.float32)
    for m, name in enumerate(MATS):
        ramp = np.array([[int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in core.RAMPS[name]], np.float32)
        for h in range(HALF):
            a, b = h // 2, min(5, (h + 1) // 2)
            out[m, h] = (ramp[a] + ramp[b]) / 2
    return np.round(out).astype(np.uint8)


TONES = _tones()


def noise(shape, scale, seed, octaves=1, stretch=(1.0, 1.0)):
    """Smooth noise in about -1..1 whose lumps are `scale` pixels wide (times `stretch` in x and y)."""
    rng = np.random.default_rng(seed)
    out = np.zeros(shape, np.float32)
    amp, total = 1.0, 0.0
    for o in range(octaves):
        sx, sy = max(2.0, scale * stretch[0] / 2 ** o), max(2.0, scale * stretch[1] / 2 ** o)
        small = rng.standard_normal((int(shape[0] / sy) + 4, int(shape[1] / sx) + 4)).astype(np.float32)
        big = cv2.resize(small, None, fx=sx, fy=sy, interpolation=cv2.INTER_CUBIC)
        out += amp * big[int(sy):int(sy) + shape[0], int(sx):int(sx) + shape[1]]
        total += amp * amp
        amp *= 0.5
    return out / (1.6 * math.sqrt(total))


def signed(mask):
    """Pixels to the edge of a mask: above 0 inside, below outside."""
    return ndi.distance_transform_edt(mask).astype(np.float32) - ndi.distance_transform_edt(~mask).astype(np.float32)


def shifted(a, dx, dy, fill):
    """`a` moved by whole pixels; what comes in from outside is `fill`."""
    out = np.full_like(a, fill)
    h, w = a.shape[:2]
    out[max(0, dy):min(h, h + dy), max(0, dx):min(w, w + dx)] = a[max(0, -dy):min(h, h - dy), max(0, -dx):min(w, w - dx)]
    return out


def smooth_road(points, radius):
    """Control points as a line that rounds every corner, a point about every tile."""
    pts = [np.array(p, float) for p in points]
    line = [pts[0]]
    for i in range(1, len(pts) - 1):
        a, b, c = pts[i - 1], pts[i], pts[i + 1]
        r = min(radius, np.linalg.norm(b - a) * 0.5, np.linalg.norm(c - b) * 0.5)
        p, q = b + (a - b) / np.linalg.norm(a - b) * r, b + (c - b) / np.linalg.norm(c - b) * r
        line += [(1 - t) ** 2 * p + 2 * t * (1 - t) * b + t * t * q for t in np.linspace(0, 1, 9)]
    line.append(pts[-1])
    out, left = [line[0]], 0.0
    for a, b in zip(line, line[1:]):
        d = np.linalg.norm(b - a)
        if d < 1e-6:
            continue
        k = 1.0 - left
        while k <= d:
            out.append(a + (b - a) * k / d)
            k += 1.0
        left = d - (k - 1.0)
    if np.linalg.norm(out[-1] - line[-1]) > 0.3:
        out.append(line[-1])
    return np.array(out)


class Land:
    def __init__(self, size, pad=14, seed=1):
        self.size, self.pad, self.seed = size, pad, seed
        self.shape = ((size[1] + 2 * pad) * N, (size[0] + 2 * pad) * N)
        s = self.shape
        self.yy, self.xx = np.mgrid[0:s[0], 0:s[1]].astype(np.float32)
        self.level = np.zeros(s, np.float32)
        self.walk = np.zeros(s, bool)
        self.curb = np.zeros(s, bool)  # the kerbs of ramps and bridges
        self.steps = np.zeros(s, np.float32)  # over 0 on a ramp or a bridge: how far along it, in pixels
        self.across = np.zeros(s, np.float32)  # and how far to its side
        self.sunk, self.breadth, self.reach = np.zeros(s, np.float32), np.zeros(s, np.float32), np.zeros(s, np.float32)
        self.paved = np.zeros(s, bool)
        self.shy = np.zeros(s, bool)  # ramps that go down away from the light side or from us: their risers show
        self.ends = []  # the corners of ramps and bridges, for posts
        self.bridge = np.zeros(s, bool)
        self.masonry = np.zeros(s, bool)  # faces built of stone rather than grown
        self.mat = np.full(s, M["earth"], np.uint8)
        self.decor = []  # [kind, x, y (its foot), flip]
        self.keep = []  # circles [x, y, r] nothing is put on
        self.blocked = set()  # cells a decoration stands on
        self.rocks = np.zeros(s, bool)  # crags in the open
        self.wobble = noise(s, 46, seed + 1, 2) * 0.72 + noise(s, 13, seed + 2) * 0.24 + noise(s, 5, seed + 3) * 0.1

    # --- shapes -----------------------------------------------------------------------------------------
    def px(self, p):
        return ((np.asarray(p, float) + self.pad) * N)

    def poly(self, points, rough=9.0, soft=14.0):
        """A mask from a polygon in tiles, its corners rounded by `soft` pixels and its edge roughened by `rough`."""
        m = np.zeros(self.shape, np.uint8)
        cv2.fillPoly(m, [np.round(self.px(points)).astype(np.int32)], 1)
        if soft:
            d = signed(m > 0)
            d = cv2.GaussianBlur(d, (0, 0), soft)
            m = d > 0
        d = signed(m > 0)
        return d + self.wobble * rough > 0

    def blob(self, x, y, rx, ry=None, rough=10.0):
        """An uneven ellipse."""
        ry = ry or rx
        cx, cy = self.px((x, y))
        d = (1.0 - np.hypot((self.xx - cx) / (rx * N), (self.yy - cy) / (ry * N))) * min(rx, ry) * N
        return d + self.wobble * rough > 0

    def along(self, points, wide, rough=0.0):
        """Everything within `wide` tiles of a line."""
        m = np.zeros(self.shape, np.uint8)
        cv2.polylines(m, [np.round(self.px(points)).astype(np.int32)], False, 1, 1)
        d = ndi.distance_transform_edt(m == 0).astype(np.float32)
        return d - self.wobble * rough < wide * N

    # --- building the land ------------------------------------------------------------------------------
    def wild(self, mask, level):
        self.level[mask] = level
        self.walk[mask] = False

    def crag(self, x, y, rx, ry, level):
        """A rock in the open: a few uneven steps, the higher ones set back from us."""
        rng = np.random.default_rng(self.seed * 131 + int(x * 10))
        body = self.blob(x, y, rx, ry, 14)
        self.rocks |= body
        self.wild(body, level)
        self.wild(self.blob(x + rng.uniform(-0.25, 0.25) * rx, y - 0.22 * ry, rx * rng.uniform(0.55, 0.72), ry * 0.62, 14), level + 0.75)
        if min(rx, ry) > 2.1:
            self.wild(self.blob(x + rng.uniform(-0.35, 0.35) * rx, y - 0.42 * ry, rx * 0.34, ry * 0.32, 12), level + 1.5)

    def area(self, mask, level):
        self.level[mask] = level
        self.walk[mask] = True

    def ramp(self, top, foot, wide, hi, lo, curb=0.4, paved=True):
        """A slope from `top` at level `hi` to `foot` at level `lo`, `wide` tiles across, with a kerb down each side;
        one that is not `paved` is bare earth between the rocks."""
        a, b = self.px(top), self.px(foot)
        d = (b - a) / np.linalg.norm(b - a)
        long = np.linalg.norm(b - a)
        u = (self.xx - a[0]) * d[0] + (self.yy - a[1]) * d[1]
        w = -(self.xx - a[0]) * d[1] + (self.yy - a[1]) * d[0]
        v = np.abs(w)
        if not paved:
            v = v + self.wobble * 9 * np.where(np.abs(u - long / 2) < long / 2 - 3, 1, 0)
        on = (u >= -2) & (u <= long + 2) & (v <= wide * N / 2)
        k = np.clip(u / long, 0, 1)
        self.level[on] = (hi + (lo - hi) * k)[on]
        side = v > (wide / 2 - curb) * N
        self.walk[on] = ~side[on]
        self.curb[on] = side[on] & paved
        self.paved[on] = paved
        self.sunk[on], self.breadth[on], self.reach[on] = k[on], (wide / 2 - curb) * N, long + 5
        self.steps[on] = np.maximum(1.0, u + 3)[on]
        self.across[on] = w[on]
        self.shy[on] = d[0] * 0.5 + d[1] > -0.2
        self.masonry[on] = paved
        side_v = np.array([-d[1], d[0]]) * (wide / 2 - curb / 2)
        if paved:
            self.ends += [tuple(np.asarray(q, float) + s * side_v) for q in (top, foot) for s in (-1, 1)]
        self.keep.append([(top[0] + foot[0]) / 2, (top[1] + foot[1]) / 2, max(wide, long / N) * 0.62])
        return on

    def span(self, a, b, wide, level, curb=0.4):
        """A bridge at one level from `a` to `b`."""
        on = self.ramp(a, b, wide, level, level, curb)
        self.bridge |= on
        return on

    # --- what follows from the heights ------------------------------------------------------------------
    def settle(self):
        """Works out faces, shadows and edges. Call it once every height is final."""
        h = np.round(self.level * RISE).astype(np.int16)
        deep = np.zeros(self.shape, np.int16)  # how far under the edge above a pixel of a face is
        tall = np.zeros(self.shape, np.int16)  # and how tall that face is
        for k in range(int(h.max() - h.min()), 0, -1):
            up = shifted(h, 0, k, -999)
            hit = up - h >= max(k, 6)  # the slope of a ramp is no face
            deep[hit] = k
            tall[hit] = (up - h)[hit]
        self.deep, self.tall = deep, tall
        self.face = deep > 0
        # Shadows fall to the right and a little down; the ground under a face is hidden, so it needs none.
        shade = np.zeros(self.shape, bool)
        for t in range(1, 60):
            up = shifted(h, int(round(t * 0.92)), int(round(t * 0.38)), -999)
            shade |= up - h > t * 0.8 + 2
        self.shade = shade & ~self.face
        big = np.maximum.reduce([shifted(h, dx, dy, -999) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (2, 0), (-2, 0), (0, 2))])
        self.edge = big - h > 7  # just below something higher
        low = {k: h - shifted(h, dx, dy, 999) > 7 for k, dx, dy in (("w", 1, 0), ("n", 0, 1), ("e", -1, 0), ("s", 0, -1))}
        self.lip = low
        self.foot = np.zeros(self.shape, np.int16)  # 1 to 6 below the foot of a face
        for k in range(6, 0, -1):
            self.foot[shifted(self.face, 0, k, False) & ~self.face] = k

    def cells(self):
        """The game's grid: a level in quarters for every cell that can be walked on, -1 for the others."""
        w, hh = self.size
        ok = self.walk & ~self.face & ~self.curb & ~self.edge
        a = self.pad * N
        def cut(x):
            return x[a:a + hh * N, a:a + w * N].reshape(hh, N, w, N).transpose(0, 2, 1, 3).reshape(hh, w, N * N)
        share = cut(ok).mean(axis=2)
        lev = np.median(cut(self.level), axis=2)
        spread = np.ptp(np.where(cut(ok), cut(self.level), lev[..., None]), axis=2)
        grid = np.where((share >= 0.8) & (spread < 0.4), lev, -1.0)
        for x, y in self.blocked:
            if 0 <= x < w and 0 <= y < hh:
                grid[y, x] = -1.0
        # Two cells side by side with a step between them: the one with less floor goes.
        for dx, dy in ((1, 0), (0, 1), (1, 1), (1, -1)):
            for y in range(hh):
                for x in range(w):
                    p, q = x + dx, y + dy
                    if 0 <= p < w and 0 <= q < hh and grid[y, x] >= 0 and grid[q, p] >= 0 and abs(grid[y, x] - grid[q, p]) > 0.4:
                        if share[y, x] < share[q, p]:
                            grid[y, x] = -1.0
                        else:
                            grid[q, p] = -1.0
        # Nothing that cannot be reached from the largest piece.
        lab, n = ndi.label(grid >= 0)
        if n > 1:
            sizes = ndi.sum(grid >= 0, lab, range(1, n + 1))
            grid[lab != 1 + int(np.argmax(sizes))] = -1.0
        self.grid = grid
        return grid

    # --- decorations -------------------------------------------------------------------------------------
    def put(self, name, x, y, flip=False, gap=0.0):
        """Stands a decoration with its foot at (x, y); with `gap`, only where nothing else is that near."""
        if gap and (any(math.hypot(x - k[0], y - k[1]) < k[2] for k in self.keep) or any(abs(x - d[1]) < gap and abs(y - d[2]) < gap for d in self.decor)):
            return False
        self.decor.append([name, round(float(x), 2), round(float(y), 2), bool(flip)])
        cx, cy = math.floor(x), math.floor(y - 0.3)
        self.blocked |= {(cx + dx, cy + dy) for dx, dy in STANDS.get(name, ())}
        return True

    def save(self, name, picture, road, moving):
        """The picture for the board, a small one for the minimap, a mask of what moves (view/shimmer.gd), and the cells,
        rails and decorations for the game."""
        os.makedirs(OUT_ART, exist_ok=True)
        os.makedirs(OUT_DATA, exist_ok=True)
        img = Image.fromarray(picture)
        few = img.quantize(256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE) if len(np.unique(picture.reshape(-1, 3), axis=0)) > 256 else img.quantize(256, dither=Image.Dither.NONE)
        few.save(os.path.join(OUT_ART, name + ".png"), optimize=True)
        Image.fromarray(moving).save(os.path.join(OUT_ART, name + "_moves.png"), optimize=True)
        # The small map: open ground lighter, the higher the lighter, and everything else darker.
        a = self.pad * N
        cut = (slice(a, a + self.size[1] * N), slice(a, a + self.size[0] * N))
        flat = picture[cut].astype(np.float32)
        lift = np.where(self.walk[cut] & ~self.face[cut], 1.25 + 0.22 * self.level[cut], np.where(self.level[cut] == -0.5, 1.5, 0.6))
        small = cv2.resize(flat * lift[..., None], (self.size[0] * 2, self.size[1] * 2), interpolation=cv2.INTER_AREA)
        Image.fromarray(np.clip(small, 0, 255).astype(np.uint8)).save(os.path.join(OUT_ART, name + "_mini.png"), optimize=True)
        rows = ["".join("#" if v < 0 else "0123456789"[int(round(v * 4))] for v in r) for r in self.grid]
        with open(os.path.join(OUT_DATA, name + ".json"), "w") as f:
            f.write('{\n"note": "written by tools/maps/%s.py: change that and run it",\n"size": [%d, %d], "pad": %d,\n"ground": [\n%s\n],\n' % (name, *self.size, self.pad, ",\n".join('"%s"' % r for r in rows)))
            f.write('"road": %s,\n' % json.dumps([[round(float(x), 2), round(float(y), 2)] for x, y in road], separators=(",", ":")))
            f.write('"decor": [\n%s\n]\n}\n' % ",\n".join(json.dumps([d[0], d[1], d[2], int(d[3])], separators=(",", ":")) for d in self.decor))


STANDS = {  # the cells a decoration takes up, from the one its foot is in; those not named can be walked through
    "ribs": ((-1, 0), (0, 0), (1, 0)), "log": ((-1, 0), (0, 0)), "boulder_a": ((-1, 0), (0, 0)), "spire_a": ((-1, 0), (0, 0)), "tomb": ((-1, 0), (0, 0)),
    "arch": ((-2, 0), (1, 0)), "wall_a": ((-1, 0), (0, 0), (1, 0)), "wall_b": ((-1, 0), (0, 0)), "pillar_c": ((-1, 0), (0, 0)), "gate": ((-1, 0), (1, 0)), "bench": ((-1, 0), (0, 0)),
    "cart": ((-1, 0), (0, 0)), "handcar": ((-1, 0), (0, 0)), "wreck_a": ((-1, 0), (0, 0), (1, 0), (0, -1)), "wreck_b": ((-1, 0), (0, 0), (1, 0)), "chimney": ((-1, 0), (0, 0)),
    "boiler": ((-1, 0), (0, 0)), "pipes": ((-1, 0), (0, 0)), "crane": ((-1, 0), (0, 0)), "furnace": ((-1, 0), (0, 0), (1, 0)), "tent": ((-1, 0), (0, 0)), "barrels": ((-1, 0), (0, 0)),
}
for one in ("dead_tree_a dead_tree_b dead_tree_c pine_a pine_b pine_c stump boulder_b boulder_c spire_b horn_skull blight_spike_a blight_sac grave_a grave_b grave_c grave_d obelisk "
            "saint_a saint_b wall_c pillar_a pillar_b rubble_a lamp wayside fence_a fence_b banner urn crate_a crate_b barrel sacks signal buffer gears brazier").split():
    STANDS[one] = ((0, 0),)


# --- painting -------------------------------------------------------------------------------------------
# A picture is a material and a tone (0 to 10, in half steps) per pixel. Light and shade move the tone, so every
# colour on the map comes from the ramps in land.py.

STAMPS = {  # marks on the ground: a digit is that many half steps lighter, a letter darker (a = 1), a dot nothing
    "stroke": ["1111."], "stroke2": [".111111", "11....."], "stroke3": ["aaaa"], "stroke4": ["..aaaaa", "aaa...."], "stroke5": ["11", ".111"], "stroke6": ["aa.", ".aa"],
    "pebble": ["33.", "2bb"], "pebble2": [".43.", "3321", ".ccc"], "pebble3": ["3", "b"], "pebbles": ["3...33", "b..2bb", "..3...", "..b..."],
    "stone": ["..443..", ".44332.", "2333221", "1222111", ".ccccc."], "stone2": [".44.", "4332", "3221", ".cc."],
    "crack": ["b......", ".bb.b..", "...bb..", ".....b."], "crack2": ["....b", "..bb.", "bb..."], "crack3": ["b....b.", ".b..b..", "..bb...", "...b..."],
    "tuft": ["2...2..", ".2.2..2", ".22b22.", "..bb.b."], "tuft2": ["..2..", "2.2.2", ".2b2.", "..b.."], "tuft3": [".2...2...", "..2.22.2.", "2.22b.22.", ".2bb.22b.", "..b...b.."],
    "tuft4": ["2..", ".22", ".b."], "tuft5": ["..2", "22.", ".b."], "clump": ["...33....", "..3223.3.", ".322223.3", "32222b22.", ".2bbbb.b."], "weed": ["3.3", ".3.", "a2a"],
    "bloom": ["5", "2"], "blooms": ["5...5", "2.5.2", "..2.."], "leafs": ["3..", "..3", ".a."], "twig": ["..2...", "bb2bbb", "....b."],
}


def stamps(name):
    rows = STAMPS[name]
    out = [(x, y, int(c) if c.isdigit() else -(ord(c) - 96)) for y, r in enumerate(rows) for x, c in enumerate(r) if c != "."]
    return np.array(out, np.int32)


STAMPED = {k: stamps(k) for k in STAMPS}


class Paint:
    def __init__(self, L):
        self.L = L
        self.tone = np.full(L.shape, 4.0, np.float32)
        self.mat = L.mat.copy()
        self.rng = np.random.default_rng(L.seed + 77)
        self.big = noise(L.shape, 70, L.seed + 31, 2)
        self.mid = noise(L.shape, 26, L.seed + 32, 2)
        self.fine = noise(L.shape, 6, L.seed + 33)
        self.ground = ~L.face
        self.under = np.zeros(L.shape, bool)
        self.veins = np.zeros(L.shape, bool)
        self.falls = np.zeros(L.shape, bool)

    def scatter(self, names, mask, every, seed=0, mat=None, base=4.0):
        """Marks about `every` pixels apart wherever `mask` is; with `mat` they are of that material, on `base`."""
        h, w = self.L.shape
        rng = np.random.default_rng(self.L.seed + 500 + seed)
        ys, xs = np.mgrid[0:h // every, 0:w // every]
        x = (xs * every + rng.integers(0, every, xs.shape)).ravel()
        y = (ys * every + rng.integers(0, every, ys.shape)).ravel()
        ok = mask[np.minimum(y, h - 1), np.minimum(x, w - 1)]
        x, y = x[ok], y[ok]
        pick = rng.integers(0, len(names), len(x))
        for i, name in enumerate(names):
            px, py = x[pick == i], y[pick == i]
            for dx, dy, by in STAMPED[name]:
                qx, qy = px + dx, py + dy
                good = (qx < w) & (qy < h)
                qx, qy = qx[good], qy[good]
                good = mask[qy, qx]
                if mat:
                    self.mat[qy[good], qx[good]] = M[mat]
                    self.tone[qy[good], qx[good]] = base + by
                else:
                    self.tone[qy[good], qx[good]] += by

    # --- kinds of ground ---------------------------------------------------------------------------------
    def natural(self):
        """Bare earth, dead grass, cinders, moss and living rock: patches with ragged edges, then strokes and marks."""
        g, t = self.ground, self.tone
        rag = noise(self.L.shape, 4, self.L.seed + 36) * 0.24
        patch = np.where(self.big + rag > 0.62, 1.0, np.where(self.big + rag < -0.66, -1.0, 0.0))
        for name, base in (("earth", 4.0), ("withered", 4.0), ("ash", 3.0), ("moss", 3.0), ("rock", 4.0)):
            on = g & (self.mat == M[name])
            t[on] = base + patch[on]
        earth, grass, ash, moss, rock = (g & (self.mat == M[k]) for k in ("earth", "withered", "ash", "moss", "rock"))
        thick, thin = self.mid > 0.05, self.mid < -0.35  # marks come in drifts, with bare ground between
        self.scatter(["stroke", "stroke2", "stroke5", "stroke3", "stroke4", "stroke6"], earth & ~thin, 9, 1)
        self.scatter(["pebble", "pebble3", "pebbles", "stroke2"], earth & thick, 19, 2)
        self.scatter(["pebble2", "crack", "crack2", "crack3", "twig", "stone2"], earth, 44, 3)
        self.scatter(["stroke3", "stroke4", "stroke6", "tuft4", "tuft5"], grass, 7, 4)
        self.scatter(["tuft", "tuft2", "tuft3", "tuft4", "tuft5"], grass & ~thin, 9, 5)
        self.scatter(["tuft3", "clump", "weed"], grass & thick, 17, 6)
        self.scatter(["bloom", "blooms", "leafs"], grass & (self.big > 0.25), 30, 7)
        self.scatter(["stroke3", "stroke4", "tuft4", "tuft5", "tuft2"], moss, 8, 8)
        self.scatter(["clump", "tuft3", "tuft"], moss & ~thin, 17, 9)
        self.scatter(["pebble", "pebble3", "stroke", "stroke3", "pebbles"], ash, 7, 10)
        self.scatter(["pebble2", "crack", "stone2"], ash, 30, 11)
        self.scatter(["stroke3", "stroke", "stroke6", "stroke5"], rock, 8, 12)
        self.scatter(["crack", "crack2", "crack3", "pebbles", "stone2"], rock, 21, 13)
        self.scatter(["stone", "pebble2"], rock | earth, 80, 14)

    def seam(self, over, under):
        """Where grass meets bare ground it lies a little higher: a lit rim above, a dark one below."""
        a = self.ground & (self.mat == M[over])
        b = self.ground & (self.mat == M[under])
        self.tone[b & shifted(a, 0, 1, False)] -= 2
        self.tone[b & shifted(a, 1, 0, False)] -= 1
        self.tone[a & shifted(b, 0, 1, False)] += 1

    def paving(self, mask, name="paving", base=4.0, seed=0, lost=0.05):
        """Flagstones of four sizes, some cracked, some gone, more of them towards the edge."""
        L = self.L
        ys, xs = np.where(mask)
        if len(ys) == 0:
            return
        rng = np.random.default_rng(L.seed + 900 + seed)
        inside = signed(mask)
        y0, y1, x0, x1 = ys.min() // N, ys.max() // N + 1, xs.min() // N, xs.max() // N + 1
        used = np.zeros((y1 - y0 + 3, x1 - x0 + 3), bool)
        for cy in range(y1 - y0 + 1):
            for cx in range(x1 - x0 + 1):
                if used[cy, cx]:
                    continue
                w, h = [(2, 2), (2, 1), (1, 2), (1, 1), (2, 1), (1, 1)][rng.integers(0, 6)]
                if used[cy:cy + h, cx:cx + w].any():
                    w, h = 1, 1
                used[cy:cy + h, cx:cx + w] = True
                ax, ay, bx, by = (x0 + cx) * N, (y0 + cy) * N, (x0 + cx + w) * N, (y0 + cy + h) * N
                my, mx = min((ay + by) // 2, L.shape[0] - 1), min((ax + bx) // 2, L.shape[1] - 1)
                d = inside[my, mx]
                if d < 0 or rng.random() < lost + max(0.0, 0.5 - d / 60.0) * 0.8:
                    continue
                part = (slice(ay, by), slice(ax, bx))
                g = self.ground[part] & ~L.curb[part]
                if not g.any():
                    continue
                hh, ww = g.shape
                v = np.full((hh, ww), base + rng.choice([-1.0, 0.0, 0.0, 0.0, 1.0]), np.float32)
                v += np.where(self.mid[part] > 0.8, 1, 0) - np.where(self.mid[part] < -0.9, 1, 0)
                v[0, :] += 2; v[:, 0] += 1; v[-1, :] -= 3; v[:, -1] -= 3; v[-2, :] -= 1
                for (qy, qx) in ((0, 0), (0, ww - 1), (hh - 1, 0), (hh - 1, ww - 1)):
                    v[qy, qx] = 0.0
                if rng.random() < 0.3:  # a crack from one side to another
                    x, y = rng.integers(2, ww - 2), 1
                    while 0 < y < hh - 1 and 0 < x < ww - 1:
                        v[y, x] -= 3
                        if x + 1 < ww:
                            v[y, x + 1] += 1
                        y += 1
                        x += rng.integers(-1, 2)
                if rng.random() < 0.12 and min(hh, ww) >= 32:  # a ring cut into the great ones
                    q = np.hypot(np.arange(ww)[None] - ww / 2 + 0.5, np.arange(hh)[:, None] - hh / 2 + 0.5)
                    v[(q > 9) & (q < 10.6)] -= 2
                    v[(q > 10.6) & (q < 11.6)] += 1
                    v[(q < 4)] -= 1
                self.mat[part][g] = M[name]
                self.tone[part][g] = v[g]
        laid = mask & self.ground & (self.mat == M[name])
        self.scatter(["tuft4", "tuft5", "stroke3", "tuft2"], laid & (self.tone < 3) , 5, 40 + seed, "withered", 3.5)
        self.scatter(["tuft4", "tuft5", "leafs"], laid & (self.mid > 0.3), 15, 41 + seed, "withered", 3.0)
        self.scatter(["crack", "crack2", "pebble3"], laid, 30, 42 + seed)
        gone = mask & self.ground & (self.mat != M[name])
        self.tone[gone] -= 1

    def blight(self, mask, heart=None, reach=16.0, arms=13, fray=13):
        """Ground the Wound has got at: black crust that frays at its edge, with veins branching out from `heart`."""
        L = self.L
        d = signed(mask) + noise(L.shape, 14, L.seed + 71, 2) * fray
        on = (d > 0) & self.ground & (self.mat != M["water"])
        t = np.full(L.shape, 2.0, np.float32) + (self.mid > 0.45) - (self.mid < -0.5) + (self.big > 0.7)
        self.mat[on] = M["blight"]
        self.tone[on] = t[on]
        self.tone[on & (d < 3)] = 0.5
        self.scatter(["crack", "crack2", "crack3", "stroke3", "stroke4"], on, 13, 21)
        self.scatter(["stroke", "stroke6", "pebble3"], on, 15, 22)
        if heart is None:
            return
        rng = np.random.default_rng(L.seed + 73 + int(heart[0] * 10))
        thick, thin = np.zeros(L.shape, np.uint8), np.zeros(L.shape, np.uint8)
        c = L.px(heart)
        todo = [(c + np.array([math.cos(q), math.sin(q) * 0.8]) * min(26, reach * 3), q, reach * N * rng.uniform(0.6, 1.1), 3 if reach > 8 else 1) for q in np.arange(arms) * math.tau / arms + rng.uniform(-0.2, 0.2, arms)]
        while todo:
            at, way, left, w = todo.pop()
            turn = 0.0
            while left > 0:
                turn = turn * 0.6 + rng.normal(0, 0.3)
                out = math.atan2(at[1] - c[1], at[0] - c[0])
                way += turn + 0.10 * math.sin(out - way)
                to = at + np.array([math.cos(way), math.sin(way) * 0.85]) * 7
                cv2.line(thick if w > 1 else thin, tuple(int(v) for v in at), tuple(int(v) for v in to), 1, 2 if w > 2 and left > reach * N * 0.35 else 1)
                if rng.random() < 0.11 and w > 0:
                    todo.append((to, way + rng.choice([-1, 1]) * rng.uniform(0.5, 1.1), left * rng.uniform(0.25, 0.6), w - 1))
                at, left = to, left - 7
        fat = cv2.dilate(thick, np.ones((3, 3), np.uint8)) > 0
        self.tone[on & fat] = 0.5
        self.tone[on & (thin > 0)] = 5
        self.tone[on & (thick > 0)] = 7
        self.tone[on & (thick > 0) & (shifted(thick, 1, 1, 0) == 0)] = 9
        self.veins |= on & ((thick > 0) | (thin > 0))

    def water(self, mask):
        on = mask & self.ground
        self.mat[on] = M["water"]
        d = signed(on)
        lines = noise(self.L.shape, 7, self.L.seed + 81, 1, (5.0, 0.8))
        slow = noise(self.L.shape, 40, self.L.seed + 82, 2)
        fine = noise(self.L.shape, 5, self.L.seed + 84, 1, (3.2, 0.7))
        t = 3.0 + (slow > 0.35) * 1.0 - (slow < -0.55) * 0.5 + 1.0 * (d < 10 + slow * 4) + 1.0 * (d < 4)
        t += 1.5 * (lines > 0.95) + 2.0 * (lines > 1.4) - 1.0 * (fine < -0.8) + 1.0 * (fine > 1.0)
        self.tone[on] = t[on]
        foam = on & (d < 2.2) & (noise(self.L.shape, 5, self.L.seed + 83) > -0.35)
        self.tone[foam] = 8
        self.tone[on & self.under] = 1 + (lines > 0.95)[on & self.under] * 1.5

    def ford(self, mask):
        """Shallows that can be waded: clear water over gravel, bars of stones, a line of slabs to step on."""
        on = mask & self.ground
        rag = noise(self.L.shape, 5, self.L.seed + 86) * 0.3
        bars = noise(self.L.shape, 24, self.L.seed + 85, 2, (1.8, 0.7)) + rag
        lines = noise(self.L.shape, 6, self.L.seed + 87, 1, (4.0, 0.8))
        self.mat[on] = M["water"]
        self.tone[on] = (5.0 + (self.mid > 0.4) - (self.mid < -0.4) + 2.0 * (lines > 0.9) - 1.0 * (lines < -1.0))[on]
        dry = on & (bars > 0.38)
        self.mat[dry] = M["ash"]
        self.tone[dry] = 5
        self.tone[on & ~dry & (bars > 0.3)] = 8
        self.scatter(["pebble", "pebble2", "stone2", "pebbles", "pebble3"], dry, 7, 51)
        self.scatter(["pebble2", "stone2"], on & ~dry, 22, 52, "ash", 5.0)
        d = signed(on)
        self.tone[on & (d < 2.2)] = 8

    # --- faces -------------------------------------------------------------------------------------------
    def rock_wall(self, wide, high, seed):
        """Tones of a cliff: columns of split rock, lit on their left, a new set of them under every ledge."""
        rng = np.random.default_rng(seed)
        x = np.arange(wide)
        out = np.zeros((high, wide), np.float32)
        for top in range(0, high, RISE):
            n = wide // 9 + 4
            cuts = np.cumsum(rng.choice([6, 8, 9, 11, 13, 16, 20], n, p=[.1, .16, .2, .2, .16, .1, .08])) - 24
            lean = rng.uniform(-0.22, 0.22, n)
            own = rng.choice([-1.0, 0.0, 0.0, 0.0, 1.0], n + 1)
            split = rng.integers(3, RISE + 14, n + 1)  # where a column is broken across
            tilt = rng.uniform(-0.45, 0.45, n + 1)
            cap = rng.integers(0, 4, n + 1)
            for d in range(min(RISE, high - top)):
                at = cuts + lean * d + 0.6 * np.sin(d * 0.9 + np.arange(n))
                at = np.maximum.accumulate(np.round(at) + np.arange(n) * 1e-6)
                i = np.searchsorted(at, x, side="right")
                left = np.where(i > 0, x - at[np.maximum(i - 1, 0)], 9).astype(int)
                right = np.where(i < n, at[np.minimum(i, n - 1)] - x, 9).astype(int)
                t = own[i].copy()
                t[left == 0] += 2
                t[left == 1] += 1
                t[right <= 3] -= 1
                t[right <= 1] = -3.5
                f = split[i] + np.round(tilt[i] * left).astype(int)
                t[(d == f) & (right > 1)] = -3
                t[(d == f + 1) & (right > 2)] += 1.5
                t[(d < cap[i]) & (right > 1)] += 1.5
                if d >= RISE - 2:
                    t -= 1
                out[top + d] = t
        return out

    def faces(self):
        """Cliffs: a lip the ground hangs over, blocks of rock, ledges on tall ones, dark at the foot."""
        L, f = self.L, self.L.face
        ys, xs = np.where(f)
        deep, tall = L.deep[ys, xs], L.tall[ys, xs]
        top_y = ys - deep
        tex = self.rock_wall(L.shape[1], 160, L.seed + 41)
        run = noise((1, L.shape[1]), 5, L.seed + 42)[0]  # how far grass hangs over, by column
        t = 4.0 + tex[np.minimum(deep - 1, 159), xs]
        # A wall that faces down left is lit, one that faces down right is not.
        edge = (ys - deep).astype(np.float32)
        img = np.full(L.shape, np.nan, np.float32)
        img[ys, xs] = edge
        slope = np.zeros(len(ys), np.float32)
        for k in (4,):
            a, b = img[ys, np.minimum(xs + k, L.shape[1] - 1)], img[ys, np.maximum(xs - k, 0)]
            s = np.where(np.isnan(a) | np.isnan(b), 0, a - b)
            slope += s
        t += np.where(slope > 2, 1, 0) + np.where(slope > 8, 1, 0) - np.where(slope < -2, 1, 0) - np.where(slope < -8, 1, 0)
        k = deep / np.maximum(1, tall)
        t -= np.where(k > 0.55, 1, 0) + np.where(k > 0.82, 1, 0)
        t[deep <= 1] += 1.5
        t[tall - deep < 2] = np.minimum(t[tall - deep < 2], 1)
        self.mat[ys, xs] = M["rock"]
        self.tone[ys, xs] = t
        # The ground hangs over the edge in tufts.
        over = self.L.mat[np.maximum(top_y, 0), xs]
        hang = np.clip(np.round(run[xs] * 3.4 + 1.6), 0, 6)
        soft = np.isin(over, [M["withered"], M["moss"], M["earth"], M["ash"]]) & (deep <= hang) & ~L.masonry[np.maximum(top_y, 0), xs]
        self.mat[ys[soft], xs[soft]] = over[soft]
        self.tone[ys[soft], xs[soft]] = 5 - (deep[soft] >= hang[soft]) * 2 - (over[soft] == M["earth"])

    def masonry(self):
        """Built walls: courses of stone, a coping, a buttress now and then, blind arches in the tall ones."""
        L = self.L
        ys, xs = np.where(L.face)
        deep, tall = L.deep[ys, xs], L.tall[ys, xs]
        built = L.masonry[np.maximum(ys - deep, 0), xs]
        ys, xs, deep, tall = ys[built], xs[built], deep[built], tall[built]
        # Under a bridge there are arches to look through.
        span = L.bridge[np.maximum(ys - deep, 0), xs] & (tall > 40)
        ax, ay = np.abs((xs + 26) % 60 - 34.0), deep - 13
        bow = np.where(ay < 20, ax < np.sqrt(np.maximum(0, 400 - (20 - np.minimum(ay, 20)) ** 2)) * 1.05, ax < 21)
        hole = span & (ay >= 0) & bow
        rim = span & (ay >= -3) & ~hole & np.where(ay < 20, ax < np.sqrt(np.maximum(0, 529 - (20 - np.minimum(ay, 20)) ** 2)) * 1.05, ax < 24)
        self.ground[ys[hole], xs[hole]] = True
        self.under = np.zeros(L.shape, bool)
        self.under[ys[hole], xs[hole]] = True
        row, col = (deep - 5) // 6, xs + ((deep - 5) // 6 % 2) * 6
        stone = (row * 7919 + col // 12 * 104729) % 97
        t = 4.0 + np.where(stone < 14, -1, np.where(stone > 84, 1, 0))
        t[(deep - 5) % 6 == 0] += 1
        t[(deep - 5) % 6 == 5] -= 2
        t[col % 12 == 0] -= 2
        t[deep <= 4] = 6
        t[deep == 1] = 8
        t[deep == 4] = 3
        t[(deep == 5)] = 1
        k = deep / np.maximum(1, tall)
        t -= np.where(k > 0.6, 1, 0) + np.where(k > 0.85, 1, 0)
        post = xs % 48
        pier = (post < 7) & (deep > 4)
        t[pier] += 1
        t[(post == 0) & (deep > 4)] += 1
        t[(post == 7) & (deep > 4)] -= 2
        # a lancet between two buttresses
        tallish = (tall > 40) & ~span
        ax, ay = np.abs(post - 27.5), deep - 14
        head = np.where(ay < 9, ax < 8.5 - (9 - ay) ** 2 / 10.0, ax < 8.5)
        niche = tallish & (ay >= 0) & head & (tall - deep > 6)
        t[niche] = 2 + (ax[niche] < 3)
        line = tallish & (ay >= -1) & (np.where(ay < 9, np.abs(ax - (9.5 - np.maximum(0, 9 - ay) ** 2 / 10.0)) < 0.8, np.abs(ax - 9.2) < 0.8)) & (tall - deep > 6)
        t[line] = 6
        t[rim] = 6 - (np.floor(np.arctan2(ay[rim] - 20, (xs[rim] + 26) % 60 - 34.0) * 5) % 2)
        t[tall - deep < 2] = 1
        self.mat[ys[~hole], xs[~hole]] = M["paving"]
        self.tone[ys[~hole], xs[~hole]] = t[~hole]

    # --- what people have built ----------------------------------------------------------------------------
    def stairs(self):
        """Broad steps of stone on every ramp, planks on every bridge, kerbs down both sides."""
        L, g = self.L, self.ground
        on = g & (L.steps > 0) & ~L.bridge & ~L.curb
        r, row = L.steps % 10, np.floor(L.steps / 10)
        lay = np.floor((L.across + 400 + (row % 2) * 9) / 26 + (row * 7919 % 13) / 13.0)
        own = ((row * 7919 + lay * 104729) % 89)
        k = L.sunk  # 0 at the top of a slope, 1 at its foot
        t = 5.6 - 3.2 * np.where(L.shy, k, 1 - k) + np.where(own < 14, -0.6, np.where(own > 74, 0.6, 0))
        t += np.where(L.shy, np.where(r < 1.6, 3, np.where(r >= 7, -3.2, 0)), np.where(r >= 8.6, 2.5, np.where(r < 1.4, -1.5, -0.4)))
        t -= (((L.across + 400 + (row % 2) * 9) / 26 + (row * 7919 % 13) / 13.0) % 1.0 < 0.05) * 1.5
        t -= (np.abs(L.across) > L.breadth - 5) * 1.0
        paved = on & L.paved
        self.mat[paved] = M["paving"]
        self.tone[paved] = t[paved]
        ends = np.minimum(L.steps, L.reach - L.steps)
        dirt = paved & (ends < 7 + self.mid * 7 + self.fine * 3)
        self.mat[dirt] = M["earth"]
        self.tone[dirt] = 4
        raw = on & ~L.paved
        ease = np.minimum(1.0, np.minimum(L.steps, L.reach - L.steps) / 16.0)
        groove = (L.steps + self.mid * 9 + self.fine * 2) % 17
        k = np.clip(k + self.mid * 0.09 + self.fine * 0.05, 0, 1)
        t = (0.8 - 2.4 * np.where(L.shy, k, 1 - k)) * ease
        t -= ((groove < 1.4) & (self.big + self.mid > -0.2)) * 1.5
        t += ((groove >= 1.4) & (groove < 2.8) & (self.big + self.mid > -0.2)) * 1.0
        worn = raw & (np.abs(L.across + self.mid * 10) < 30 + self.fine * 5)
        self.mat[worn] = M["earth"]
        self.tone[worn] = 4 + (self.big[worn] > 0.5)
        self.tone[raw] += t[raw]
        self.scatter(["pebble", "pebble2", "pebbles", "stone2"], raw, 17, 31)
        deck = g & L.bridge
        r, row = L.steps % 7, np.floor(L.steps / 7)
        own = (row * 7919) % 83
        t = 4.0 + np.where(own < 20, -1, np.where(own > 62, 1, 0)) + (r < 1) * 1.5 - (r >= 5.8) * 3
        t -= (np.abs(np.abs(L.across) - 46) < 1.2) * 2
        self.mat[deck] = M["plank"]
        self.tone[deck] = t[deck]
        kerb = g & L.curb
        inner = ndi.distance_transform_edt(L.curb)
        t = 6.8 - 2.4 * L.sunk * ~L.bridge - (L.steps % 14 < 1.2) * 3 - (inner < 1.5) * 4 + (inner > 2.5) * 1
        self.mat[kerb] = M["paving"]
        self.tone[kerb] = t[kerb]
        for x, y in L.ends:
            self.post(x, y)

    def post(self, x, y, r=6):
        """A square cap of stone at the corner of a ramp."""
        cx, cy = (self.L.px((x, y))).astype(int)
        for dy in range(-r, r + 5):
            for dx in range(-r, r + 1):
                q = (cy + dy - 2, cx + dx)
                rim = dx in (-r, r) or dy == -r or dy == r + 4
                self.mat[q] = M["paving"]
                self.tone[q] = 0 if rim else (3 - (dx > 2)) if dy > r - 1 else 1 if dy == r - 1 else 9 if dy == -r + 1 or dx == -r + 1 else 6 if max(abs(dx), abs(dy)) > 2 else 4
                self.ground[q] = False

    def rails(self, road):
        """A bed of cinders, ties, and two rails along a line of points."""
        L = self.L
        pts = L.px(road)
        fine, s = [], [0.0]
        for a, b in zip(pts, pts[1:]):
            n = max(1, int(np.linalg.norm(b - a) * 2))
            fine += [a + (b - a) * i / n for i in range(n)]
        fine = np.array(fine)
        gap = np.linalg.norm(np.diff(fine, axis=0), axis=1)
        s = np.concatenate([[0], np.cumsum(gap)])
        line = np.zeros(L.shape, np.uint8)
        cv2.polylines(line, [np.round(pts).astype(np.int32)], False, 1, 44)
        ys, xs = np.where(line > 0)
        ys, xs = ys[self.ground[ys, xs]], xs[self.ground[ys, xs]]
        d, i = cKDTree(fine).query(np.stack([xs + 0.5, ys + 0.5], 1))
        ends = np.minimum(i, len(fine) - 1 - i) > 0
        ys, xs, d, i = ys[ends], xs[ends], d[ends], i[ends]
        j = np.minimum(i + 1, len(fine) - 1)
        dirv = fine[j] - fine[np.maximum(j - 1, 0)]
        dirv /= np.maximum(1e-6, np.linalg.norm(dirv, axis=1))[:, None]
        rel = np.stack([xs + 0.5, ys + 0.5], 1) - fine[i]
        v = -rel[:, 0] * dirv[:, 1] + rel[:, 1] * dirv[:, 0]
        along = s[i]
        bridge = L.bridge[ys, xs]
        stair = (L.steps[ys, xs] > 0) & ~bridge
        bed = (np.abs(v) < 13.5 + self.fine[ys, xs] * 2.2) & ~bridge & ~stair
        self.mat[ys[bed], xs[bed]] = M["ash"]
        speck = np.random.default_rng(5).choice([-1.0, 0.0, 0.0, 1.0, 2.0], len(ys))
        self.tone[ys[bed], xs[bed]] = 4 + speck[bed] - (np.abs(v[bed]) > 11.5) * 1.5
        n = along % 7.0
        tie = (np.abs(v) < 10.5) & (n < 3.2)
        self.mat[ys[tie], xs[tie]] = M["plank"]
        self.tone[ys[tie], xs[tie]] = 4 + (n[tie] < 1.1) * 2 - (n[tie] > 2.2) * 1 - (np.abs(v[tie]) > 9.5) * 1
        lit = dirv[:, 1] * 0.8 - dirv[:, 0]  # which side of a rail the light is on
        for side in (-6.0, 5.0):
            q = v - side
            rail = (q >= 0) & (q < 2.0)
            self.mat[ys[rail], xs[rail]] = M["plate"]
            first = (q < 1.0) == (lit < 0)
            self.tone[ys[rail], xs[rail]] = np.where(first, 9, 6)[rail]
            low = (q >= 2.0) & (q < 3.0)
            self.tone[ys[low], xs[low]] -= 2

    def disc(self, x, y, r, name="paving"):
        """A round platform of cut stone with a brass ring: a turntable, or a stop beside a beacon."""
        cx, cy = self.L.px((x, y))
        q = np.hypot(self.L.xx + 0.5 - cx, self.L.yy + 0.5 - cy)
        ang = np.arctan2(self.L.yy - cy, self.L.xx - cx)
        R = r * N
        on = (q < R) & self.ground
        t = 4.0 + ((np.floor(ang / math.tau * 16) + np.floor(q / 9)) % 2) * 0.6
        t -= (np.abs((ang / math.tau * 16) % 1.0) * q < 5) * 1.5 * (q > 8)
        lean = (self.L.xx - cx + self.L.yy - cy) / np.maximum(q, 1)
        t = np.where(q > R - 1.2, 0, np.where(q > R - 3.4, 5 - lean * 2.2, np.where(q > R - 4.4, 2, t)))
        self.mat[on] = M[name]
        self.tone[on] = t[on]
        ring = on & (q > R * 0.62) & (q < R * 0.62 + 2.2)
        self.mat[ring] = M["rust"]
        self.tone[ring] = (4.6 - lean * 1.6)[ring]

    def fall(self, x, wide, below):
        """Where a river comes over a cliff: water down the face, foam at its foot."""
        L = self.L
        ys, xs = np.where(L.face)
        ok = np.abs(xs - L.px((x, 0))[0]) < wide * N + self.mid[ys, xs] * 5
        ok &= (L.level[ys, xs] == -0.5) & (ys < L.px((0, below))[1])
        ys, xs = ys[ok], xs[ok]
        streak = noise(L.shape, 5, L.seed + 91, 1, (0.7, 7.0))[ys, xs]
        t = 5 + (streak > 0.4) * 1.5 + (streak > 1.0) * 1.5 - (streak < -0.6) * 1.5
        near = L.tall[ys, xs] - L.deep[ys, xs]
        t += (near < 7) * 2 + (L.deep[ys, xs] < 4) * 2
        self.mat[ys, xs] = M["water"]
        self.tone[ys, xs] = t
        self.falls[ys, xs] = True
        cx, cy = int(L.px((x, 0))[0]), int(ys.max())
        spray = self.L.level == -0.5
        spray &= (np.hypot((L.xx - cx) / 1.6, (L.yy - cy) * 1.4) < wide * N * 0.75 + self.fine * 6) & self.ground & (L.yy >= cy)
        self.tone[spray] = 7 + (self.fine[spray] > 0.3) * 2

    # --- light -------------------------------------------------------------------------------------------
    def light(self):
        L, t = self.L, self.tone
        g = self.ground
        t[g & L.shade] -= np.where(self.mat == M["water"], 1.5, 2.5)[g & L.shade]
        t[g & (L.foot > 0) & (L.foot <= 2)] -= 2
        t[g & (L.foot > 2)] -= 1
        t[g & L.edge & (L.foot == 0)] -= 2
        t[g & L.lip["n"]] += 3
        t[g & L.lip["w"]] += 3
        t[g & shifted(L.lip["n"], 0, 1, False)] += 1
        t[g & shifted(L.lip["w"], 1, 0, False)] += 1
        t[g & L.lip["e"]] -= 2
        t[g & L.lip["s"]] += 2
        t[g & shifted(L.lip["s"], 0, -1, False)] += 1

    def far(self):
        """The wilds grow darker the farther they are from where anybody walks."""
        d = ndi.distance_transform_edt(~(self.L.walk | (self.L.level == -0.5))).astype(np.float32) + self.mid * 14
        self.dim = np.ones(self.L.shape, np.float32)
        for at in (46, 92, 146, 210):
            self.tone[d > at] -= 1
            self.dim[d > at] *= 0.87

    def moves(self):
        """What moves, for view/shimmer.gd: 60 water, 120 falling water, 180 veins that glow."""
        out = np.zeros(self.L.shape, np.uint8)
        out[(self.mat == M["water"]) & (self.tone < 7.5) & ~self.under] = 60
        out[self.falls] = 120
        out[self.veins & (self.mat == M["blight"]) & (self.tone > 4)] = 180
        return out

    def finish(self):
        """The picture, in the ramps' own colours."""
        return TONES[self.mat, np.clip(np.round(self.tone), 0, HALF - 1).astype(np.int32)]


# --- what stands on the land ----------------------------------------------------------------------------
_kinds = {}


def kind(name):
    """The manifest entry and the first frame of a decoration."""
    if not _kinds:
        for part in ("decor_land", "decor_ruins", "decor_works"):
            for k, v in json.load(open(os.path.join(ART, part + ".json"))).items():
                _kinds[k] = [v, None]
    if _kinds[name][1] is None:
        i = _kinds[name][0]
        sheet = Image.open(os.path.join(ART, name + "_sheet.png")).convert("RGBA")
        _kinds[name][1] = np.array(sheet.crop((0, 0, i["cell"], i["cell"])))
    return _kinds[name]


def corner(L, name, x, y):
    """The top left pixel of a decoration's frame when its foot stands at (x, y)."""
    i = kind(name)[0]
    f = L.px((x, y))
    return int(round(f[0])) - i["cell"] // 2, int(round(f[1])) - (i["cell"] + i["n"]) // 2 + 1


def shadows(p, decor):
    """Each thing throws its own outline on the ground, to the right and a little down."""
    L = p.L
    dark = np.zeros(L.shape, bool)
    for name, x, y, flip in decor:
        i, im = kind(name)
        a = im[..., 3] > 0
        if flip:
            a = a[:, ::-1]
        ys, xs = np.where(a)
        foot = (i["cell"] + i["n"]) // 2 - 1
        up = foot - ys
        ax, ay = corner(L, name, x, y)
        for more in (0, 0.5):
            qx = np.round(ax + xs + (up + more) * 0.55).astype(int)
            qy = np.round(ay + foot - 1 + (up + more) * 0.2).astype(int)
            ok = (qx >= 0) & (qy >= 0) & (qx < L.shape[1]) & (qy < L.shape[0])
            dark[qy[ok], qx[ok]] = True
            ok &= qy + 1 < L.shape[0]
            dark[qy[ok] + 1, qx[ok]] = True
    dark &= p.ground & ~L.shade
    p.tone[dark] -= 2


def bake(L, img, decor, dim):
    """Pastes decorations into the picture, the farthest first, as dark as the ground they stand on."""
    for name, x, y, flip in sorted(decor, key=lambda d: d[2]):
        im = kind(name)[1]
        im = im[:, ::-1] if flip else im
        ax, ay = corner(L, name, x, y)
        h, w = im.shape[:2]
        x0, y0, x1, y1 = max(ax, 0), max(ay, 0), min(ax + w, L.shape[1]), min(ay + h, L.shape[0])
        if x0 >= x1 or y0 >= y1:
            continue
        cut = im[y0 - ay:y1 - ay, x0 - ax:x1 - ax]
        on = cut[..., 3] > 0
        fy, fx = (np.clip(L.px((x, y))[::-1], 0, np.array(L.shape) - 1)).astype(int)
        img[y0:y1, x0:x1][on] = (cut[..., :3][on] * dim[fy, fx]).astype(np.uint8)


def sown(L, mask, gap, seed):
    """Points in a mask at least `gap` tiles apart, in tiles."""
    rng = np.random.default_rng(L.seed + seed)
    ys, xs = np.where(mask)
    if len(ys) == 0:
        return []
    order = rng.permutation(len(ys))[:60000]
    cell = gap / math.sqrt(2) * N
    taken, out = {}, []
    for k in order:
        x, y = xs[k], ys[k]
        c = (int(x // cell), int(y // cell))
        if any(math.hypot(x - q[0], y - q[1]) < gap * N for dx in range(-2, 3) for dy in range(-2, 3) for q in taken.get((c[0] + dx, c[1] + dy), ())):
            continue
        taken.setdefault(c, []).append((x, y))
        out.append((x / N - L.pad, y / N - L.pad))
    return out


def unseen(L, d):
    """Whether a decoration can be part of the picture: nobody can ever stand where it would hide them."""
    i = kind(d[0])[0]
    if i["anims"]["idle"][1] > 1:
        return False
    half, high = i["n"] / N / 2 + 0.4, i["n"] / N + 1.2
    x0, x1, y0, y1 = int(d[1] - half), int(d[1] + half), int(d[2] - high), int(d[2] + 0.4)
    g = L.grid[max(0, y0):max(0, y1 + 1), max(0, x0):max(0, x1 + 1)]
    return not (g >= 0).any()
