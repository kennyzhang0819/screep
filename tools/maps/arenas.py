"""The arenas of a round: pictures of one and the same ground. The nave is laid from the pieces of a squad run's
rooms (art/rich/fx/deck_*); the grove shares its brushes, but is built of its own things.
Run: python3 -I tools/maps/arenas.py [name...] (writes art/rich/maps/arena_<name>.png and data/missions/maps/arena.json)

Only the looks differ. Floors stay dark and pale of colour so that units stand out; what is bright is round them. See docs/missions/maps.md. Distances are in tiles or in art pixels, 16 to a tile.
"""
import json, math, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FX = os.path.join(ROOT, "art", "rich", "fx")
N = 16
W, H = 54, 19  # tiles of the land; its middle is MIDDLE in sim/rounds_defs.gd
PAD = 16  # and of surroundings on every side
TALL = 72  # art pixels the back wall is high
BAY = 4 * N  # from one pillar of it to the next


def rgb(s):
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], float)


def ramp(s):
    return [rgb(c) for c in s.split()]


THEMES = {
    "nave": dict(void="100e0d", floor="423c36", text="f2ede6", wall=ramp("1a1614 37302b 544b43 6f6459 93867a c0b3a3"),
                 gold=ramp("4e3018 87581f c08a32 ecc868"), glow=rgb("ff9a3c"), glass=ramp("7a1f1c b5381f e07a2a f5c35a 8c2a3a"), cloth=ramp("3d1013 701a1d 9c2a28 c9483a"), seal=0),
    "grove": dict(void="0a100b", floor="3d382b", text="e6f0dc", wall=ramp("15130e 2e2a20 4a4434 6b634c 8f876a b9b393"),
                  gold=ramp("3c3a1c 6d6a2c a5a04a dcd98a"), glow=rgb("d8f08a"), glass=ramp("173d2c 23603e 3a8a4e 7cc05e 1d4a4a"), cloth=ramp("12301f 1d5233 2f7a48 5fae62"), seal=0),
}


class Arena:
    def __init__(self, name):
        self.t = t = THEMES[name]
        self.name = name
        self.rng = np.random.default_rng(11)
        self.h, self.w = (H + 2 * PAD) * N, (W + 2 * PAD) * N
        self.yy, self.xx = np.mgrid[0:self.h, 0:self.w]
        self.x0, self.x1 = (PAD + 1) * N, (PAD + W - 1) * N  # the floor
        self.y0, self.y1 = (PAD + 1) * N, (PAD + H - 1) * N
        self.cx, self.cy = self.w // 2, (self.y0 + self.y1) // 2
        self.floor = (self.xx >= self.x0) & (self.xx < self.x1) & (self.yy >= self.y0) & (self.yy < self.y1)
        self.void = rgb(t["void"])
        self.img = np.zeros((self.h, self.w, 3)) + self.void
        self.sheets = {}
        self.info = json.load(open(os.path.join(FX, "icons.json")))

    def noise(self, size):
        """Soft hills about `size` art pixels wide, most between -2 and 2."""
        a = ndi.gaussian_filter(self.rng.standard_normal((self.h, self.w)), size, mode="wrap")
        return a / a.std()

    # --- pieces and brushes ---

    def sheet(self, name):
        if name not in self.sheets:
            t = self.t
            text, black = rgb(t["text"]), rgb("000000")
            tones = {}
            for pre, col, alphas in (("d", black, (0.1, 0.2, 0.36, 0.55)), ("l", text, (0.035, 0.07, 0.13)), ("s", black, (0.12, 0.24, 0.38)),
                                     ("b", t["gold"][2], (0.14, 0.28, 0.46)), ("o", black, (0.16, 0.32)), ("a", t["glow"], (0.16, 0.34)), ("n", t["glass"][3], (0.22, 0.42))):
                for i, a in enumerate(alphas):
                    tones["%s%d" % (pre, i + 1)] = (*col, a)
            tones["o3"], tones["o4"] = (*text, 0.03), (*text, 0.07)
            for i, c in enumerate(t["wall"]):
                tones["w%d" % i] = (*c, 1.0)
            for i, c in enumerate(t["gold"]):
                tones["g%d" % (i + 1)] = (*c, 1.0)
            raw = np.array(Image.open(os.path.join(FX, name + ".png")).convert("RGBA")).astype(float)
            out = raw / (1, 1, 1, 255)
            for code, tone in self.info["deck_slab"]["tones"].items():
                if tone in tones:
                    out[(raw[..., :3] == rgb(code)).all(axis=2) & (raw[..., 3] > 0)] = tones[tone]
            self.sheets[name] = out
        return self.sheets[name]

    def lay(self, name, piece, i, x, y, w=None, h=None, k=1.0):
        c = self.info[name]["cell"]
        row = self.info[name]["names"].index(piece)
        self.put(self.sheet(name)[row * c:row * c + (h or c), i * c:i * c + (w or c)], x, y, k)

    def put(self, p, x, y, k=1.0):
        part = self.img[y:y + p.shape[0], x:x + p.shape[1]]
        a = p[:part.shape[0], :part.shape[1], 3:] * k
        part[:] = part * (1 - a) + p[:part.shape[0], :part.shape[1], :3] * a

    def rect(self, x, y, w, h, col, a=1.0):
        part = self.img[max(0, y):y + h, max(0, x):x + w]
        part[:] = part * (1 - a) + np.asarray(col) * a

    def tint(self, mask, col, a):
        self.img[mask] = self.img[mask] * (1 - a) + np.asarray(col) * a

    def both(self, x):
        """A place and its mirror image."""
        return (x, self.w - x)

    def disc(self, x, y, r, col, a=1.0, on=None):
        x0, x1, y0, y1 = max(0, int(x - r - 1)), int(x + r + 2), max(0, int(y - r - 1)), int(y + r + 2)
        part = (slice(y0, y1), slice(x0, x1))
        m = (self.xx[part] - x) ** 2 + (self.yy[part] - y) ** 2 <= r * r
        if on is not None:
            m &= on[part]
        self.img[part][m] = self.img[part][m] * (1 - a) + np.asarray(col) * a

    def ring(self, x, y, r, col, a=1.0, wide=1.0):
        d = np.hypot(self.xx + 0.5 - x, self.yy + 0.5 - y)
        self.tint((np.abs(d - r) < wide / 2 + 0.2) & self.floor, col, a)

    # --- what all have ---

    def plates(self):
        """The floor of a squad run, the same from both sides."""
        t = self.t
        base = rgb(t["floor"])
        laid = [0, 0, 0, 10, 10, 10, 11, 11, 11, 1, 3, 3, 4, 7]
        few = [0, 0, 7, 7, 0, 7, 1, 6, 2, 3, 4, 5]
        cols = (W - 2) // 2
        for by in range((H - 2 + 1) // 2):
            for half in range((cols + 1) // 2):
                how = int(self.rng.integers(0, 20))
                parts = [(0, 0, 2, 2)]
                if by * 2 + 2 > H - 2:
                    parts = [(0, 0, 2, 1)]
                elif how >= 17:
                    parts = [(0, 0, 1, 1), (1, 0, 1, 1), (0, 1, 1, 1), (1, 1, 1, 1)]
                elif how >= 14:
                    parts = [(0, 0, 1, 2), (1, 0, 1, 2)]
                elif how >= 10:
                    parts = [(0, 0, 2, 1), (0, 1, 2, 1)]
                for x, y, w, h in parts:
                    kind = {(2, 2): "big", (2, 1): "wide", (1, 2): "tall", (1, 1): "small"}[(w, h)]
                    pick = laid if kind == "big" else few
                    v = pick[self.rng.integers(0, len(pick))]
                    mark = kind == "big" and self.rng.random() < 0.08
                    m = int(self.rng.integers(0, 6))
                    tone = 1.0 + self.rng.choice([-0.05, -0.025, 0.0, 0.0, 0.03])
                    for bx in {half, cols - 1 - half}:
                        px, py = self.x0 + (bx * 2 + (x if bx == half else 2 - w - x)) * N, self.y0 + (by * 2 + y) * N
                        self.rect(px, py, w * N, h * N, base * tone)
                        if mark:
                            self.lay("deck_seal", "mark", m, px, py, 32, 32)
                        else:
                            self.lay("deck_slab", kind, v, px, py, w * N, h * N)

    def inlay(self):
        """Brass let into the floor: how far each side stands, and the seal in the middle."""
        g = self.t["gold"]
        for x in self.both(self.x0 + 19 * N):
            for dx, col, a in ((-3, g[0], 0.5), (-2, g[1], 0.7), (2, g[1], 0.7), (3, g[0], 0.5)):
                self.rect(x + dx, self.y0 + 5, 1, self.y1 - self.y0 - 10, col, a)
            for y in range(self.y0 + 12, self.y1 - 8, 16):
                for q in range(3):
                    self.rect(x - q, y - 2 + q, 1 + 2 * q if q else 1, 1, g[2], 0.55)
                    self.rect(x - q, y + 2 - q, 1 + 2 * q if q else 1, 1, g[2], 0.55)
        self.disc(self.cx, self.cy, 50, rgb(self.t["floor"]) * 0.9)
        for r, col in ((51, self.t["wall"][0]), (49, g[1]), (47, self.t["wall"][0])):
            self.ring(self.cx, self.cy, r, col, 0.8)
        self.lay("deck_seal", "seal", self.t["seal"], self.cx - 48, self.cy - 48, k=1.0)

    def arch(self, cx, foot, half, high):
        """A pointed arch: its mask, `foot` the row under it."""
        dx = np.abs(self.xx + 0.5 - cx)
        spring = foot - high + half * math.sqrt(3)
        round_ = np.hypot(dx + half, self.yy + 0.5 - spring) <= 2 * half
        return (dx <= half) & (self.yy < foot) & ((self.yy + 0.5 >= spring) | round_)

    def wall(self):
        """The back wall: courses, pillars with torches, and a window, a banner or a niche in every bay."""
        w, g = self.t["wall"], self.t["gold"]
        top, foot = self.y0 - TALL, self.y0
        lo, hi = self.x0 - N, self.x1 + N
        for y in range(top, foot):
            d = y - top
            row = (d - 9) // 7
            x = np.arange(lo, hi)
            if d in (0, 8):
                line = np.tile(w[0], (hi - lo, 1))
            elif d < 5:
                line = np.tile(w[[0, 4, 5, 4, 3][d]], (hi - lo, 1))
            elif d < 8:
                line = np.where(((x // 2) % 2 == 0)[:, None], g[2], g[1]) if d == 6 else np.tile(w[1], (hi - lo, 1))
            elif d >= TALL - 9:
                line = np.tile([w[0], w[4], w[3], w[2], w[2], w[2], w[1], w[1], w[0]][d - TALL + 9], (hi - lo, 1))
            else:
                seam = ((d - 9) % 7 == 6) | ((x + row * 9) % 18 == 0)
                shade = np.array([1.0, 0.94, 1.05, 0.97])[((x + row * 9) // 18 * 7 + row * 5) % 4]
                line = np.where(seam[:, None], w[0] * 1.25, w[1] * shade[:, None] * (1.12 - 0.25 * d / TALL))
            self.img[y, lo:hi] = line
        bays = (self.x1 - self.x0) // BAY
        for b in range(bays):
            mid = self.x0 + b * BAY + BAY // 2
            what = abs(b - bays // 2)
            if what == 0:
                self.rose(mid, foot)
            elif what % 2 == 1:
                self.window(mid, foot - 13, 13, 46)
            else:
                self.niche(mid, foot)
        for b in range(bays + 1):
            self.pillar(self.x0 + b * BAY, top, foot)

    def pillar(self, x, top, foot):
        w, g = self.t["wall"], self.t["gold"]
        for i, c in enumerate((0, 3, 4, 5, 4, 3, 3, 2, 2, 1, 0)):
            self.rect(x - 5 + i, top + 6, 1, foot - top - 6, w[c])
        for y, wide, c in ((top + 4, 8, 0), (top + 5, 8, 5), (top + 6, 8, 4), (top + 7, 7, 2), (top + 8, 6, 0), (foot - 12, 7, 0), (foot - 11, 8, 5), (foot - 10, 8, 4), (foot - 9, 8, 3), (foot - 4, 8, 2), (foot - 1, 8, 0)):
            self.rect(x - wide, y, wide * 2 + 1, 1, w[c])
        self.rect(x - 8, foot - 8, 17, 4, w[3])
        self.rect(x - 8, foot - 3, 17, 2, w[1])
        self.torch(x, top + 31)

    def torch(self, x, y):
        g, glow = self.t["gold"], self.t["glow"]
        for r, a in ((15, 0.07), (10, 0.1), (6, 0.16)):
            self.disc(x, y - 3, r, glow, a)
        self.rect(x - 3, y + 1, 7, 1, g[3])
        self.rect(x - 2, y + 2, 5, 2, g[1])
        self.rect(x - 1, y + 4, 3, 4, g[0])
        for dy, half in ((0, 2), (-1, 2), (-2, 2), (-3, 1), (-4, 1), (-5, 0), (-6, 0)):
            self.rect(x - half, y + dy, half * 2 + 1, 1, glow)
        for dy, half in ((0, 1), (-1, 1), (-2, 0), (-3, 0)):
            self.rect(x - half, y + dy, half * 2 + 1, 1, glow * 0.35 + 255 * 0.65)

    def panes(self, mask, cx, foot, size=6):
        """Stained glass in `mask`: small panes in the theme's colours between lead lines, brighter up high."""
        glass = self.t["glass"]
        u, v = np.floor((np.abs(self.xx - cx)) / size).astype(int), np.floor((foot - self.yy) / size).astype(int)
        pick = (u * 5 + v * 3 + (u * v) % 4) % len(glass)
        lead = ((np.abs(self.xx - cx) % size) < 1) | (((foot - self.yy) % size) < 1)
        col = np.array(glass)[pick]
        self.img[mask] = np.where(lead[..., None], self.t["wall"][0], col * (0.8 + 0.35 * ((foot - self.yy) / 60.0).clip(0, 1))[..., None])[mask]

    def window(self, cx, foot, half, high):
        w = self.t["wall"]
        self.img[self.arch(cx, foot + 1, half + 4, high + 7)] = w[0]
        self.img[self.arch(cx, foot, half + 3, high + 5)] = w[4]
        self.img[self.arch(cx, foot, half + 2, high + 3)] = w[2]
        self.img[self.arch(cx, foot, half + 1, high + 1)] = w[0]
        self.panes(self.arch(cx, foot, half, high), cx, foot)
        self.rect(cx - half - 5, foot, half * 2 + 10, 2, w[5])
        self.rect(cx - half - 5, foot + 2, half * 2 + 10, 1, w[2])
        self.rect(cx - half - 4, foot + 3, half * 2 + 8, 1, w[0])
        self.beam(cx, half)

    def beam(self, cx, half):
        """What falls through a window onto the floor, in two flat steps."""
        for wide, long, a in ((half + 5, 58, 0.05), (half, 44, 0.07)):
            d = self.yy - self.y0
            m = (d >= 0) & (d < long) & (np.abs(self.xx - cx + 0 * d) < wide - 0 * d + d * 0.12)
            self.tint(m & self.floor, self.t["glass"][3], a)

    def rose(self, cx, foot):
        """The bay in the middle: a round window over a closed gate."""
        w, g = self.t["wall"], self.t["gold"]
        cy = foot - 46
        for r, c in ((21, w[0]), (20, w[5]), (19, w[3]), (17, w[0])):
            self.disc(cx, cy, r, c)
        d, a = np.hypot(self.xx - cx, self.yy - cy), np.arctan2(self.yy - cy, self.xx - cx)
        petal = np.floor((a / math.pi + 1) * 8).astype(int) % 16
        glass = np.array(self.t["glass"])[(petal % 2 * 2 + (d > 9) * 1) % 5]
        lead = (np.abs(((a / math.pi + 1) * 8) % 1.0 - 0.5) > 0.42) | (np.abs(d - 9.5) < 0.8)
        m = d < 16
        self.img[m] = np.where(lead[..., None], w[0], glass)[m]
        self.disc(cx, cy, 4, w[0])
        self.disc(cx, cy, 3, g[2])
        self.disc(cx - 1, cy - 1, 1, g[3])
        self.img[self.arch(cx, foot, 12, 22)] = w[0]
        self.img[self.arch(cx, foot, 11, 20)] = w[4]
        gate = self.arch(cx, foot, 9, 17)
        self.img[gate] = w[0] * 0.7
        self.tint(gate & ((self.xx - cx) % 4 == 0), w[3], 1.0)
        self.tint(gate & ((foot - self.yy) % 6 == 0), g[1], 1.0)
        self.beam(cx, 14)

    def niche(self, cx, foot):
        """A long banner between two slits."""
        w, c, g = self.t["wall"], self.t["cloth"], self.t["gold"]
        top = foot - 58
        for x in (cx - 20, cx + 20):
            self.img[self.arch(x, foot - 16, 4, 26)] = w[3]
            self.img[self.arch(x, foot - 16, 3, 24)] = w[0] * 0.8
        self.rect(cx - 13, top - 1, 27, 1, w[0])
        self.rect(cx - 13, top, 27, 2, g[2])
        self.rect(cx - 13, top + 2, 27, 1, g[0])
        for dx in range(-10, 11):
            end = 40 + (4 if abs(dx) > 6 else 0) - (0 if abs(dx) > 3 else 4 - abs(dx))
            fold = [2, 2, 3, 2, 1, 1, 2][(dx + 10) % 7]
            self.rect(cx + dx, top + 3, 1, end, c[fold] if abs(dx) < 10 else c[0])
            if 7 <= abs(dx) <= 8:
                self.rect(cx + dx, top + 3, 1, end - 1, g[1])
            self.rect(cx + dx, top + 3 + end, 1, 1, g[2] if abs(dx) < 10 else w[0])
        self.emblem(cx, top + 21)

    def emblem(self, x, y):
        g = self.t["gold"][3]
        shape = ["...#...", "...#...", ".#####.", "...#...", "...#...", "..###..", "...#..."]
        for r, row in enumerate(shape):
            for q, ch in enumerate(row):
                if ch == "#":
                    self.rect(x - 7 + q * 2, y - 7 + r * 2, 2, 2, g)

    def sides(self):
        """The walls to the left and right seen from above, a gate in the middle of each, and the parapet toward us."""
        w, g = self.t["wall"], self.t["gold"]
        across = [w[0], w[3], w[4], w[4], w[3], w[2], w[2], w[2], w[2], w[2], w[1], w[0], g[1], g[2], g[1], w[0]]
        for i, c in enumerate(across):
            for x in (self.x0 - N + i, self.x1 + N - 1 - i):
                self.rect(x, self.y0, 1, self.y1 - self.y0 + 8, c)
        for y in range(self.y0 + 8, self.y1, 24):
            for x in (self.x0 - N + 1, self.x1 + 5):
                self.rect(x, y, 10, 1, w[0])
                self.rect(x, y + 1, 10, 1, w[4])
        for left in (True, False):
            x = self.x0 - N if left else self.x1
            self.rect(x, self.cy - 26, N, 52, w[0])
            self.rect(x + 1, self.cy - 25, N - 2, 50, w[3])
            self.rect(x + 1, self.cy - 25, N - 2, 1, w[5])
            self.rect(x, self.cy - 20, N, 40, w[0] * 0.75)
            for y in range(self.cy - 18, self.cy + 18, 6):
                self.rect(x + 1, y, N - 2, 1, g[1])
        # The parapet, and the side of the deck under it.
        foot = self.y1
        lo, hi = self.x0 - N, self.x1 + N
        xs = np.arange(lo, hi)
        dash = np.where(((xs // 2) % 2 == 0)[:, None], g[2], g[1])
        for d, c in enumerate((w[0], w[5], w[4], w[3], None, w[0], w[2], w[2], w[1], w[1], w[0])):
            self.img[foot + d, lo:hi] = dash if c is None else c
        for d in range(11, 58):
            k = max(0.0, 1.0 - max(0, d // 4 * 4 - 16) / 40.0)
            seam = (d % 8 == 2) | ((xs + d // 8 * 11) % 22 == 0)
            col = np.where(seam[:, None], w[0] * 0.8, w[1] * 0.72)
            self.img[foot + d, lo:hi] = self.img[foot + d, lo:hi] * (1 - k) + col * k
        for x in range(lo + 8, hi, 32):
            for i, c in enumerate((0, 3, 4, 3, 2, 2, 1, 0)):
                for d in range(11, 34):
                    self.rect(x - 4 + i, foot + d, 1, 1, w[c] * 0.8)
            self.rect(x + 13, foot + 16, 6, 9, w[0])
            self.rect(x + 14, foot + 18, 4, 7, self.t["glow"] * 0.55)
            self.rect(x + 15, foot + 20, 2, 5, self.t["glow"])
        for x in (self.x0 - N // 2, self.x1 + N // 2):
            for y in (self.y0 - 4, self.y1 + 2):
                self.post(x, y, 11)

    def post(self, x, y, r):
        w, g = self.t["wall"], self.t["gold"]
        self.rect(x - r, y - r, r * 2, r * 2, w[0])
        self.rect(x - r + 1, y - r + 1, r * 2 - 2, r * 2 - 2, w[3])
        self.rect(x - r + 1, y - r + 1, r * 2 - 2, 1, w[5])
        self.rect(x - r + 1, y - r + 1, 1, r * 2 - 2, w[5])
        self.rect(x - r + 4, y - r + 4, r * 2 - 8, r * 2 - 8, w[1])
        self.disc(x - 0.5, y - 0.5, r - 6, g[1])
        self.disc(x - 0.5, y - 0.5, r - 7, g[2])
        self.disc(x - 1.5, y - 1.5, 1, g[3])

    def shades(self):
        """Dark along the foot of the walls, and a little toward the corners."""
        d = self.yy - self.y0
        for k, a in ((3, 0.4), (6, 0.2), (10, 0.12)):
            self.tint(self.floor & (d < k), rgb("000000"), a)
        for k, a in ((3, 0.3), (6, 0.14)):
            self.tint(self.floor & (self.xx - self.x0 < k), rgb("000000"), a)
            self.tint(self.floor & (self.x1 - self.xx <= k - 1), rgb("000000"), a)
        far = np.hypot((self.xx - self.cx) / (self.x1 - self.cx), (self.yy - self.cy) / (self.y1 - self.cy))
        dither = (self.xx + self.yy) % 2 == 0
        self.tint(self.floor & (far > 1.12), rgb("000000"), 0.08)
        self.tint(self.floor & (far > 1.02) & dither, rgb("000000"), 0.06)
        # Nobody walks on the four corner cells: a brazier stands there.
        for x in (self.x0 + 8, self.x1 - 8):
            for y in (self.y0 + 8, self.y1 - 8):
                self.brazier(x, y)

    def brazier(self, x, y):
        w, g, glow = self.t["wall"], self.t["gold"], self.t["glow"]
        for r, a in ((26, 0.06), (18, 0.08), (12, 0.1)):
            self.disc(x, y - 3, r, glow, a, self.floor)
        self.disc(x, y + 1, 8, w[0])
        self.disc(x, y, 7, w[4])
        self.disc(x, y, 6, g[1])
        self.disc(x, y, 5, w[0])
        self.disc(x, y, 4, glow * 0.75)
        self.disc(x, y - 1, 3, glow)
        self.disc(x, y - 1, 1.5, glow * 0.35 + 255 * 0.65)

    # --- what each has ---

    def leaves(self, x, y, r, cols, dark):
        """A clump of leaves: many small discs, lit from above on the left."""
        for q in range(int(r * 2.2)):
            a, d = self.rng.random() * math.tau, math.sqrt(self.rng.random()) * r
            px, py = x + math.cos(a) * d, y + math.sin(a) * d * 0.8
            lit = (-(px - x) - (py - y) * 1.6) / r
            i = int(np.clip(1.2 + lit + self.rng.normal(0, 0.45), 0, len(cols) - 1))
            s = 2 + self.rng.random() * 1.6
            self.disc(px + 1, py + 1, s, dark)
            self.disc(px, py, s, cols[i])

    def hull(self):
        """A squad run's hull round about, barer with distance."""
        near = self.void + (self.t["wall"][3] - self.void) * 0.2
        for ty in range(self.h // N):
            for tx in range(self.w // N):
                dx = max(PAD - tx, tx - PAD - W + 1, 0)
                dy = max(PAD - ty - 0, ty - PAD - H + 1, 0)
                f = max(dx, dy)
                if f > 9:
                    continue
                k = (1.0 - f / 10.0) ** 2
                r = int(self.rng.integers(0, 6))
                self.rect(tx * N, ty * N, N, N, self.void + (near - self.void) * k * (0.8 + 0.2 * (r % 3)))
                self.lay("deck_wall", "sky", [0, 0, 0, 1, 2, 3][r] if f < 6 else 4 + r % 2, tx * N, ty * N, k=0.8)

    def nave(self):
        """A runner of worn red cloth from gate to gate."""
        c, g = self.t["cloth"], self.t["gold"]
        y = self.cy
        on = self.floor & (np.abs(self.yy + 0.5 - y) < 15) & (np.hypot(self.xx - self.cx, self.yy - y) > 53)
        self.tint(on, c[1], 0.42)
        self.tint(on & ((self.xx + self.yy) % 8 == 0) & ((self.xx - self.yy) % 8 == 0), c[3], 0.35)
        for d, col, a in ((14.5, c[0], 0.6), (12.5, g[1], 0.5), (11.5, g[0], 0.4)):
            self.tint(on & (np.abs(np.abs(self.yy + 0.5 - y) - d) < 0.6), col, a)
        for i in range(70):  # worn through
            x, dy = self.rng.integers(self.x0, self.x1), self.rng.integers(-14, 14)
            if on[y + dy, x]:
                self.disc(x, y + dy, self.rng.integers(1, 4), rgb(self.t["floor"]) * 0.95, 0.55, on)

    def garden(self):
        """Tree tops from above, darker with distance."""
        trees, dark = ramp("12291a 1a3a22 27522c 3a6c36"), rgb("070d09")
        self.img[:] = np.where((self.noise(9) < 0.2)[..., None], rgb("0c150e"), rgb("121e13"))
        spots = []
        for i in range(1700):
            x, y = self.rng.integers(-10, self.w + 10), self.rng.integers(-10, self.h + 10)
            f = max(self.x0 - N - x, x - self.x1 - N, self.y0 - TALL - y, y - self.y1 - 14)
            if f > 0:
                spots.append((y, x, f))
        for y, x, f in sorted(spots):
            k = max(0.35, 1.0 - f / 260.0)
            self.leaves(x, y, self.rng.integers(9, 19), [self.void + (c - self.void) * k for c in trees], dark)

    # --- the grove ---

    def grove(self):
        """A clearing: trodden earth, grass creeping in from the edges, and an old ring of stones in the middle."""
        near = np.minimum(np.minimum(self.xx - self.x0, self.x1 - self.xx), np.minimum(self.yy - self.y0, self.y1 - self.yy)).astype(float)
        a, b = self.noise(20), self.noise(4)
        earth = np.select([(b < -0.9)[..., None], (b > 1.0)[..., None]], [rgb("362f24"), rgb("443c2d")], rgb("3d3629"))
        earth = np.where((a > 0.7)[..., None], earth * 0.93, earth)
        green = 30 - near + a * 17 + b * 5
        grass = np.select([(b < -0.7)[..., None], (b < 0.6)[..., None], (b < 1.5)[..., None]], [rgb("22301d"), rgb("293a22"), rgb("304528")], rgb("3a5230"))
        col = np.where((green > 0)[..., None], grass, np.where((green > -4)[..., None], rgb("2f3020"), earth))
        self.img[self.floor] = col[self.floor]
        for i in range(900):  # blades, pebbles and fallen leaves
            x, y = int(self.rng.integers(self.x0 + 2, self.x1 - 2)), int(self.rng.integers(self.y0 + 4, self.y1 - 2))
            if green[y, x] > 0:
                c = ramp("3f5c33 4a6b3a 38522e")[i % 3]
                self.rect(x, y - 2, 1, 3, c)
                self.rect(x + 1, y - 1, 1, 2, c * 0.8)
            elif i % 4 == 0:
                self.rect(x, y, 2, 1, rgb("5c5443"))
                self.rect(x, y + 1, 2, 1, rgb("28231a"))
            elif i % 9 == 0:
                self.rect(x, y, 2, 1, ramp("6e5326 7a4426 566030")[i % 3])
        for i in range(90):
            x, y = int(self.rng.integers(self.x0 + 4, self.x1 - 4)), int(self.rng.integers(self.y0 + 8, self.y1 - 4))
            if green[y, x] > 6:
                self.flower(x, y)
        # The ring of stones, sunk and worn, with a few plates of whatever stood here.
        for i in range(26):
            t = i * math.tau / 26
            x, y = self.cx + math.cos(t) * 52, self.cy + math.sin(t) * 52
            if i % 7 != 3:
                self.stone(x, y, 5 + i % 3, flat=True)
        for dx, dy, v in ((-32, -32, 7), (0, -32, 1), (0, 0, 4), (-32, 0, 0), (-16, 32, 2)):
            self.rect(self.cx + dx, self.cy + dy, 32, 32 if dy < 32 else 14, rgb("45443a"), 0.7)
            self.lay("deck_slab", "big", v, self.cx + dx, self.cy + dy, 32, 32 if dy < 32 else 14)
        for i in range(60):
            x, y = self.cx + self.rng.normal(0, 28), self.cy + self.rng.normal(0, 22)
            self.disc(x, y, self.rng.random() * 3 + 1, ramp("293a22 304528 3a5230")[i % 3], 0.8)
        # How far each side stands: toadstools in a row.
        for x in self.both(self.x0 + 19 * N):
            for y in range(self.y0 + 14, self.y1 - 6, 14):
                px = x + int(self.rng.integers(-2, 3))
                self.rect(px - 1, y, 2, 3, rgb("b9b08c"))
                self.rect(px - 3, y - 2, 6, 2, rgb("8a3b2a"))
                self.rect(px - 2, y - 3, 4, 1, rgb("b2553a"))
                self.rect(px - 1, y - 2, 1, 1, rgb("e8dcc0"))

    def flower(self, x, y):
        col = ramp("e8dca0 d98aa8 b9a0e0 e07a5a")[int(self.rng.integers(0, 4))]
        self.rect(x, y + 1, 1, 3, rgb("4a6b3a"))
        self.rect(x - 1, y, 3, 1, col)
        self.rect(x, y - 1, 1, 3, col)
        self.rect(x, y, 1, 1, rgb("f5e08a"))

    def stone(self, x, y, r, flat=False):
        c = ramp("14130f 37382f 55574a 77796a 9a9c8a")
        k = 0.82 if flat else 1.0
        self.disc(x, y + 1, r + 1, c[0], 0.8)
        self.disc(x, y, r, c[1] * k)
        self.disc(x - 0.5, y - 1, r - 1, c[2] * k)
        self.disc(x - r * 0.25, y - r * 0.35, r * 0.55, c[3] * k)
        if not flat:
            self.disc(x - r * 0.4, y - r * 0.5, r * 0.25, c[4])
        for q in range(int(r)):
            a = self.rng.random() * math.pi
            self.disc(x + math.cos(a) * r * 0.8, y + math.sin(a) * r * 0.7, 1, rgb("3f5c33"))

    def trunk(self, x, foot, top, half, k=1.0):
        """A trunk with bark and roots, its upper end lost in leaves."""
        c = [v * k for v in ramp("17110c 33261a 4b3826 654d34 83684a")]
        for y in range(top, foot):
            near = max(0, 10 - (foot - y))
            wide = half + near * near // 14
            for dx in range(-wide, wide + 1):
                t = (dx + wide) / (2 * wide + 1)
                i = 0 if abs(dx) == wide else 4 if 0.18 < t < 0.3 else 3 if t < 0.45 else 2 if t < 0.72 else 1
                if (dx * 3 + int(2 * math.sin(y * 0.35 + dx))) % 7 == 0 and i > 1:
                    i -= 1
                self.rect(x + dx, y, 1, 1, c[i])
        for side in (-1, 1):
            for q in range(9):
                self.rect(x + side * (half + 5 + q), foot - 4 + q // 2, 1, 4 - q // 3, c[2 if q < 5 else 1])
        if half > 6 and self.rng.random() < 0.35:
            y = foot - int(self.rng.integers(18, 46))
            self.disc(x + 1, y, 3, c[0])
            self.disc(x, y, 2, c[1])

    def bush(self, x, y, r, k=1.0, berries=False):
        dark = rgb("0a120b")
        self.disc(x + 1, y + r * 0.35, r * 0.95, dark, 0.7)
        self.leaves(x, y, r, [c * k for c in ramp("17321f 245030 367040 569250 86b866")], dark)
        if berries:
            for i in range(6):
                a, d = self.rng.random() * math.tau, self.rng.random() * r * 0.8
                self.rect(int(x + math.cos(a) * d), int(y + math.sin(a) * d * 0.7), 2, 2, rgb("c8503a"))

    def forest(self):
        """Trees behind the clearing in three rows, each lighter, and thickets on the other sides."""
        self.garden()
        lo, hi, foot = self.x0 - 5 * N, self.x1 + 5 * N, self.y0
        self.rect(lo - 40, foot - 74, hi - lo + 80, 74, rgb("0b140d"))
        for i in range(60):  # light between the trunks
            x, y = self.rng.integers(lo, hi), foot - self.rng.integers(14, 60)
            self.disc(x, y, self.rng.integers(2, 6), rgb("1f3a22"), 0.6)
        for x in range(lo, hi, 21):
            self.trunk(x + int(self.rng.integers(-6, 7)), foot - 12, foot - 80, int(self.rng.integers(2, 5)), 0.45)
        for x in range(lo, hi, 13):
            self.bush(x + self.rng.integers(-4, 5), foot - 15 + self.rng.integers(-4, 4), self.rng.integers(8, 13), 0.5)
        for x in range(lo + 10, hi, 58):
            self.trunk(x + int(self.rng.integers(-12, 13)), foot - 2, foot - 84, int(self.rng.integers(7, 11)))
        for i in range(120):  # the leaves overhead
            x, y = self.rng.integers(lo - 20, hi + 20), foot - 68 - abs(self.rng.normal(0, 14))
            self.leaves(x, y, self.rng.integers(10, 20), ramp("13291a 1f4427 2f6036 4a8446 74ab58"), rgb("08100a"))

    def thicket(self):
        """What closes the clearing in: bushes, boulders and logs instead of walls."""
        foot = self.y0
        for x in range(self.x0 - 30, self.x1 + 40, 17):
            if self.rng.random() < 0.8:
                self.bush(x + self.rng.integers(-5, 6), foot - 3 + self.rng.integers(-3, 2), self.rng.integers(6, 12), 0.95, self.rng.random() < 0.25)
        for x in (self.x0 + 100, self.x1 - 150, self.x0 + 410):
            self.stone(x, foot - 4, 9)
            self.stone(x + 12, foot - 1, 5)
        for y in range(self.y0 - 6, self.y1 + 10, 11):
            for x in (self.x0 - 9, self.x1 + 9):
                what = self.rng.random()
                if what < 0.75:
                    self.bush(x + self.rng.integers(-4, 5), y, self.rng.integers(8, 13), 0.9, what < 0.2)
                else:
                    self.stone(x, y, self.rng.integers(6, 10))
        for x in range(self.x0 - 20, self.x1 + 30, 12):
            self.bush(x + self.rng.integers(-4, 5), self.y1 + 9 + self.rng.integers(-3, 4), self.rng.integers(8, 13), 0.85, self.rng.random() < 0.15)
        for x, wide in ((self.x0 + 130, 46), (self.x1 - 210, 54)):  # fallen logs
            y = self.y1 + 1
            for d, c in enumerate(ramp("17110c 83684a 654d34 5a4430 4b3826 4b3826 33261a 17110c")):
                self.rect(x, y + d, wide, 1, c)
            self.disc(x + wide, y + 3.5, 4, rgb("17110c"))
            self.disc(x + wide, y + 3.5, 3, rgb("a88a62"))
            self.disc(x + wide, y + 3.5, 1, rgb("654d34"))
        for i in range(40):
            self.flower(int(self.rng.integers(self.x0 - 10, self.x1 + 10)), int(self.rng.choice([self.y0 + 2, self.y1 + 6])) + int(self.rng.integers(-3, 4)))
        for k, a in ((5, 0.3), (12, 0.16), (22, 0.1)):
            self.tint(self.floor & (self.yy - self.y0 < k + self.noise(8) * 3), rgb("000000"), a)
        for x in (self.x0 + 8, self.x1 - 8):  # nobody walks on the corner cells
            self.stone(x, self.y0 + 9, 9)
            self.stone(x, self.y1 - 9, 9)

    def paint(self):
        steps = {
            "nave": ("hull", "plates", "nave", "inlay", "wall", "sides", "shades"),
            "grove": ("forest", "grove", "thicket"),
        }
        for step in steps[self.name]:
            getattr(self, step)()
        out = np.clip(np.round(self.img), 0, 255).astype(np.uint8)
        path = os.path.join(ROOT, "art", "rich", "maps", "arena_%s.png" % self.name)
        Image.fromarray(out).quantize(256, dither=Image.Dither.NONE).save(path, optimize=True)


def cells():
    """The ground of all: every cell but the four corners."""
    rows = ["".join("0" if 1 <= x <= W - 2 and 1 <= y <= H - 2 and not (x in (1, W - 2) and y in (1, H - 2)) else "#" for x in range(W)) for y in range(H)]
    with open(os.path.join(ROOT, "data", "missions", "maps", "arena.json"), "w") as f:
        f.write('{\n"note": "written by tools/maps/arenas.py: change that and run it",\n"size": [%d, %d], "pad": %d,\n"ground": [\n%s\n]\n}\n' % (W, H, PAD, ",\n".join('"%s"' % r for r in rows)))


if __name__ == "__main__":
    cells()
    for name in sys.argv[1:] or THEMES:
        Arena(name).paint()
        print(name)
