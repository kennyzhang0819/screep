"""The arenas of a round: four pictures of one and the same ground. The nave is laid from the pieces of a squad run's
rooms (art/rich/fx/deck_*); the others share its brushes, but each is built of its own things.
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
W, H = 46, 15  # tiles of the land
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
    "foundry": dict(void="0f0d0c", floor="3b3734", text="f4e4d8", wall=ramp("150f0f 2f2625 4a3e3b 655551 8a766e b7a093"),
                    gold=ramp("4a1d0e 8a3a14 cf6a1e ffb347"), glow=rgb("ff6a1c"), glass=ramp("8a1c08 d1420e ff8a1e ffd060 b52c0a"), cloth=ramp("2a1a18 4a2a22 6e3b2a 96573a"), seal=1),
    "orbit": dict(void="07080f", floor="323543", text="e4eefc", wall=ramp("0d0f1a 252838 3d4258 5a6180 8790b0 c3cbe4"),
                  gold=ramp("123a4a 1f7088 46b4cc a8f0f8"), glow=rgb("7fe6f5"), glass=ramp("16245c 24439a 3f7fd0 8fd0f5 3a2a7c"), cloth=ramp("161a44 26307a 3c50ac 6f8ade"), seal=2),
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

    def line(self, x0, y0, x1, y1, col, a=1.0):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for x, y in {(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)) for i in range(n + 1)}:
            self.img[y, x] = self.img[y, x] * (1 - a) + np.asarray(col) * a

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
        for x in self.both(self.x0 + 15 * N):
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
        for x in self.both(self.x0 + 15 * N):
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

    # --- the foundry ---

    def works(self):
        """The hall round about: a squad run's hull with great wheels and pipes standing still in the dark."""
        self.hull()
        dim = [self.void + (c - self.void) * 0.42 for c in self.t["wall"]]
        for x, y, r in ((self.x0 - 120, self.y0 + 40, 58), (self.x0 - 60, self.y1 + 70, 40), (self.x1 + 110, self.y1 - 10, 62), (self.x1 + 40, self.y1 + 84, 34), (self.cx - 150, self.y1 + 100, 46), (self.cx + 90, self.y1 + 92, 38)):
            self.wheel(x, y, r, dim)
        for y in (self.y1 + 62, self.y1 + 78, self.y0 - 118):
            for d, c in enumerate((0, 3, 4, 3, 2, 2, 1, 1, 0)):
                self.rect(0, y + d, self.w, 1, dim[c])
            for x in range(20, self.w, 96):
                self.rect(x, y - 2, 7, 13, dim[0])
                self.rect(x + 1, y - 1, 5, 11, dim[3])

    def wheel(self, x, y, r, c):
        yy, xx = self.yy - y, self.xx - x
        d, a = np.hypot(yy, xx), np.arctan2(yy, xx)
        teeth = np.cos(a * max(8, r // 3)) > 0
        rim = d < np.where(teeth, r, r - 5)
        m = rim & (d > r * 0.62) | (d < r * 0.24) | rim & (np.abs(np.sin(a * 2.5)) * d < 4)
        self.img[ndi.binary_dilation(m, iterations=1)] = c[0]
        self.img[m] = c[2]
        self.img[m & ~np.roll(np.roll(m, 1, 0), 1, 1)] = c[4]
        self.disc(x, y, r * 0.1, c[0])

    def foundry(self):
        """Grates over embers, chequered plate along the edges, soot."""
        w, glow = self.t["wall"], self.t["glow"]
        for y in (self.y0 + 2 * N, self.y1 - 3 * N):
            for x in [p for i in (1, 5, 9) for p in (self.x0 + i * N, self.x1 - (i + 3) * N)]:
                self.rect(x, y, 3 * N, N, w[0])
                self.rect(x + 1, y + 1, 3 * N - 2, N - 2, w[2])
                self.rect(x + 3, y + 3, 3 * N - 6, N - 6, glow * 0.38)
                hot = self.rng.random(3 * N - 6)
                for i in range(3 * N - 6):
                    if hot[i] > 0.55:
                        self.rect(x + 3 + i, y + 5 + int(hot[i] * 7) % 3, 1, 3, glow * 0.7)
                for i in range(3, 3 * N - 3, 4):
                    self.rect(x + i, y + 2, 2, N - 4, w[1])
                    self.rect(x + i, y + 2, 1, N - 4, w[3])
        for i in range(60):
            self.disc(self.rng.integers(self.x0, self.x1), self.rng.integers(self.y0, self.y1), self.rng.integers(2, 9), rgb("000000"), 0.07, self.floor)

    def stripes(self, x, y, wide, high):
        part = (slice(y, y + high), slice(x, x + wide))
        on = ((self.xx[part] + self.yy[part]) // 5) % 2 == 0
        self.img[part] = np.where(on[..., None], rgb("b0832c"), rgb("201c18"))

    def machines(self):
        """Along the back no wall but machines of all heights: smelters, tanks, stacks and wheels, joined by pipes."""
        w, g, glow = self.t["wall"], self.t["gold"], self.t["glow"]
        foot, lo, hi = self.y0, self.x0 - N, self.x1 + N
        back = [self.void + (c - self.void) * 0.6 for c in w]
        self.rect(lo, foot - 50, hi - lo, 50, back[1])
        for x in range(lo, hi, 24):
            self.rect(x, foot - 50, 1, 50, back[0])
            self.rect(x + 1, foot - 50, 1, 50, back[2])
        self.rect(lo, foot - 51, hi - lo, 1, w[0])
        self.rect(lo, foot - 50, hi - lo, 2, back[4])
        for i, dx in enumerate((-318, -196, 176, 300)):
            self.stack(self.cx + dx, foot, 84 + i % 2 * 16)
        for x in (self.cx - 256, self.cx + 236):
            self.wheel(x, foot - 34, 27, w)
            self.wheel(x + 33, foot - 22, 15, [w[0], g[0], g[1], g[1], g[2], g[3]])
        for y in (foot - 45, foot - 18):  # pipes behind the big things
            for d, c in enumerate((0, 4, 5, 4, 3, 2, 1, 0)):
                self.rect(lo, y + d, hi - lo, 1, w[c])
            for x in range(lo + 30, hi, 58):
                self.rect(x, y - 2, 6, 12, w[0])
                self.rect(x + 1, y - 1, 4, 10, g[1])
                self.rect(x + 1, y - 1, 1, 10, g[2])
        for x in (self.cx - 130, self.cx + 130):
            self.smelter(x, foot, 26, 62)
        self.smelter(self.cx, foot, 38, 78)
        for x, half, high in ((self.cx - 78, 17, 58), (self.cx + 78, 17, 58), (self.cx - 330, 20, 50), (self.cx + 336, 20, 50), (self.cx - 172, 11, 44), (self.cx + 206, 13, 66)):
            self.tank(x, foot, half, high)
        self.rect(lo, foot - 5, hi - lo, 1, w[0])
        self.stripes(lo, foot - 4, hi - lo, 4)
        self.rect(lo, foot, hi - lo, 1, w[0])

    def tank(self, x, foot, half, high):
        w, g = self.t["wall"], self.t["gold"]
        for dx in range(-half, half + 1):
            t = (dx + half) / (2 * half)
            dome = int((1 - math.sqrt(max(0.0, 1 - (2 * t - 1) ** 2))) * 9)
            c = w[0] if abs(dx) == half else w[2] if t < 0.12 else w[5] if t < 0.2 else w[4] if t < 0.36 else w[3] if t < 0.6 else w[2] if t < 0.85 else w[1]
            self.rect(x + dx, foot - high + dome, 1, high - dome, c)
            self.rect(x + dx, foot - high + dome - 1, 1, 1, w[0])
        for y in (foot - high + 14, foot - high // 2, foot - 12):
            self.rect(x - half - 1, y, 2 * half + 3, 5, w[0])
            self.rect(x - half, y + 1, 2 * half + 1, 1, g[2])
            self.rect(x - half, y + 2, 2 * half + 1, 2, g[1])
            for q in range(x - half + 3, x + half, 6):
                self.rect(q, y + 2, 1, 1, g[3])
        y = foot - high + 26
        for r_, c in ((7, w[0]), (6, g[1]), (5, g[2]), (4, w[0]), (3.4, rgb("e8d8b8"))):
            self.disc(x, y, r_, c)
        self.line(x, y, x + 2, y - 2, rgb("a02010"))

    def stack(self, x, foot, high):
        """A chimney, banded, with a little smoke."""
        w = self.t["wall"]
        for i in range(7):
            self.disc(x + 4 + i * 5 + math.sin(i) * 3, foot - high - 6 - i * 6, 5 + i * 1.6, self.void + (rgb("5a5048") - self.void) * (0.6 - i * 0.07), 0.8)
        for dx in range(-8, 9):
            c = w[0] if abs(dx) == 8 else w[4] if -6 <= dx < -3 else w[3] if dx < 0 else w[2] if dx < 5 else w[1]
            self.rect(x + dx, foot - high, 1, high, c)
        for y in range(foot - high + 10, foot - 10, 18):
            self.rect(x - 8, y, 17, 1, w[0])
            self.rect(x - 7, y + 1, 15, 1, w[4])
        self.rect(x - 10, foot - high - 1, 21, 6, w[0])
        self.rect(x - 9, foot - high, 19, 2, w[5])
        self.rect(x - 9, foot - high + 2, 19, 2, w[3])

    def smelter(self, x, foot, half, high):
        """A great kiln with sloping shoulders and a grille over the fire."""
        w, g, glow = self.t["wall"], self.t["gold"], self.t["glow"]
        for y in range(foot - high, foot):
            d = y - (foot - high)
            wide = min(half, half // 2 + d // 2)
            for i, c in ((0, 0), (1, 5), (3, 4), (6, 3), (12, 2)):
                if wide > i:
                    self.rect(x - wide + i, y, 2 * (wide - i) + 1 - (i * 0), 1, w[c])
            self.rect(x + wide - 8, y, 8, 1, w[1])
            self.rect(x + wide, y, 1, 1, w[0])
            if d % 11 == 10:
                self.rect(x - wide + 1, y, 2 * wide - 1, 1, w[0])
        self.rect(x - half // 2 - 2, foot - high - 3, half + 5, 5, w[0])
        self.rect(x - half // 2 - 1, foot - high - 2, half + 3, 2, g[2])
        r_ = half * 0.62
        cy = foot - 14 - int(r_ * 0.6)
        mouth = ((np.hypot(self.xx - x, self.yy - cy) < r_) | (np.abs(self.xx - x) < r_) & (self.yy >= cy)) & (self.yy < foot - 8) & (self.yy > foot - high)
        for grow, c in ((4, w[0]), (3, g[2]), (2, g[1]), (1, w[0])):
            self.img[ndi.binary_dilation(mouth, iterations=grow) & (self.yy < foot - 6)] = c
        d = np.hypot((self.xx - x) * 1.2, self.yy - foot + 8) / r_ + 0.12 * np.sin(self.xx * 0.9) + 0.1 * np.sin(self.xx * 0.4 + self.yy * 0.5)
        self.img[mouth] = np.select([d[..., None] < 0.45, d[..., None] < 0.85, d[..., None] < 1.25, d[..., None] < 1.6], [rgb("ffe9a0"), rgb("ffb63e"), rgb("dd6a1a"), rgb("8f2c0e")], rgb("42130a"))[mouth]
        self.tint(mouth & (np.abs(self.xx - x) % 7 == 3), w[0], 1.0)
        self.tint(mouth & ((foot - self.yy) % 12 == 2), w[0], 1.0)
        for d_ in range(0, 28):
            wide = r_ + d_ // 3
            self.tint(self.floor & (self.yy == foot + d_) & (np.abs(self.xx - x) < wide), glow, 0.12 * (1 - d_ // 7 * 7 / 30))

    def girders(self):
        """Steel beams for sides, and toward us a walk with a rail over struts."""
        w, g = self.t["wall"], self.t["gold"]
        for x in (self.x0 - N, self.x1):
            for i, c in enumerate((0, 4, 5, 3, 2, 1, 1, 1, 1, 1, 2, 3, 4, 3, 2, 0)):
                self.rect(x + i, self.y0, 1, self.y1 - self.y0, w[c])
            for y in range(self.y0, self.y1 - 10, 16):
                self.line(x + 4, y, x + 11, y + 15, w[4])
                self.line(x + 11, y, x + 4, y + 15, w[3])
                self.rect(x + 1, y, 14, 1, w[0])
        foot, lo, hi = self.y1, self.x0 - N, self.x1 + N
        self.rect(lo, foot, hi - lo, 1, w[0])
        self.stripes(lo, foot + 1, hi - lo, 4)
        for d, c in enumerate((0, 5, 4, 3, 2, 2, 1, 0)):
            self.rect(lo, foot + 5 + d, hi - lo, 1, w[c])
        for x in range(lo + 6, hi, 12):
            self.rect(x, foot + 9, 2, 1, w[5])
        for x in range(lo + 16, hi - 8, 64):
            for d in range(13, 46):
                k = 1.0 - (d - 13) // 8 * 8 / 40.0
                for i, c in enumerate((0, 4, 3, 3, 2, 1, 0)):
                    self.rect(x + i, foot + d, 1, 1, w[c], k)
            for q in range(24):
                for side in (-1, 1):
                    self.rect(x + 3 + side * (4 + q), foot + 37 - q, 1, 3, w[2], 0.8)
        for x in (lo + 8, hi - 8):
            for y in (self.y0 - 4, self.y1 + 4):
                self.disc(x, y, 12, w[0])
                self.disc(x, y, 11, w[3])
                self.disc(x - 1, y - 1, 9, w[4])
                self.disc(x, y, 8, w[2])
                for i in range(6):
                    self.disc(x + math.cos(i * math.tau / 6) * 5.5, y + math.sin(i * math.tau / 6) * 5.5, 1, g[2])

    # --- the orbit ---

    def planet(self):
        """Stars, and the world the platform hangs over: its lit edge behind us, its clouds under us."""
        for i in range(1300):
            x, y = int(self.rng.integers(3, self.w - 3)), int(self.rng.integers(3, self.h - 3))
            self.img[y, x] = ramp("33385a 6870a0 b4bcec ffffff")[min(3, int(self.rng.exponential(0.9)))]
        px, py, r_ = self.cx + 60, self.y0 + 380, 490
        dx, dy = self.xx - px, self.yy - py
        d = np.hypot(dx, dy)
        bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])[self.yy % 4, self.xx % 4] / 16.0
        for wide, col in ((26, "121a38"), (16, "1b2c58"), (8, "2c5288"), (3, "68a8d8")):
            self.img[(d < r_ + wide) & (d + bayer * 6 < r_ + wide)] = rgb(col)
        ball = d < r_
        # Bands and storms, darker away from the light, which comes from above on the left.
        warp = self.noise(26) * 16 + self.noise(9) * 5
        band = np.sin((dy + dx * 0.22 + warp) / 23.0) + 0.55 * np.sin((dy + dx * 0.22 + warp * 0.6) / 9.5 + 2)
        lit = 1.0 - ((dx * 0.35 + dy * 0.94) / r_ + 1) * 0.5
        tone = np.floor((band * 0.55 + 1.6) + bayer * 0.45).clip(0, 3).astype(int)
        cols = np.array(ramp("20213f 2c3058 3e4474 5a6092"))[tone]
        k = (np.floor((lit * 1.15 + bayer * 0.1) * 8) / 8).clip(0.14, 1.0)[..., None]
        self.img[ball] = (self.void * (1 - k) + cols * k)[ball]
        edge = ball & (d > r_ - 5)
        self.img[edge] = (self.img * 0.55 + rgb("8fc8ee") * 0.45 * k)[edge]
        for x, y, q in ((self.x0 - 96, self.y0 - 40, 15), (self.x1 + 150, self.y0 + 30, 24)):  # its moons
            self.disc(x, y, q, rgb("3c4262"))
            self.disc(x - q * 0.18, y - q * 0.18, q * 0.8, rgb("646c94"))
            self.disc(x - q * 0.34, y - q * 0.34, q * 0.45, rgb("949cc4"))
            for i in range(4):
                a, e = self.rng.random() * 6.3, self.rng.random() * q * 0.6
                self.disc(x + math.cos(a) * e, y + math.sin(a) * e, max(1, q // 8), rgb("4a5074"))

    def orbit(self):
        """Six-sided plates of dark metal with light in some of the seams, and the chart of an orbit in the middle."""
        w, g = self.t["wall"], self.t["gold"]
        x, y = np.abs(self.xx + 0.5 - self.cx), self.yy - self.y0 + 0.0
        s = 15.0  # half of a plate across
        rows = s * 1.7321
        q1x, q1y = np.round(x / (2 * s)), np.round(y / (2 * rows))
        a = np.stack([q1x * 2 * s, q1y * 2 * rows])
        b = np.stack([(np.floor(x / (2 * s)) + 0.5) * 2 * s, (np.floor(y / (2 * rows)) + 0.5) * 2 * rows])
        first = np.hypot(x - a[0], y - a[1]) < np.hypot(x - b[0], y - b[1])
        mid = np.where(first, a, b)
        hx, hy = np.abs(x - mid[0]), np.abs(y - mid[1])
        rim = s - np.maximum(hx, hx * 0.5 + hy * 0.866)
        key = (mid[0] * 7.3 + mid[1] * 13.7).astype(int)
        base = rgb(self.t["floor"])
        col = base * np.array([1.0, 0.95, 1.05, 0.98, 0.91])[key % 5][..., None]
        col = np.where((rim < 1.0)[..., None], base * 0.55, np.where(((rim < 2.0) & (y < mid[1]))[..., None], base * 1.22, col))
        col = np.where(((key % 11 == 0) & (rim > 3.5) & (rim < 4.8))[..., None], base * 0.74, col)
        col = np.where(((key % 13 == 0) & (np.hypot(hx, hy) < 4) & ((self.yy % 2) == 0))[..., None], base * 0.65, col)
        col = np.where(((key % 17 == 0) & (rim < 1.0))[..., None], g[1] * 0.75, col)
        self.img[self.floor] = col[self.floor]
        for r_, c, al in ((94, g[0], 0.9), (72, g[1], 0.6), (54, w[0], 0.9), (52, g[1], 0.9), (50, w[0], 0.9)):
            self.ring(self.cx, self.cy, r_, c, al)
        self.disc(self.cx, self.cy, 49, base * 0.8)
        self.lay("deck_seal", "seal", 2, self.cx - 48, self.cy - 48)
        for i in range(60):
            t = i * math.tau / 60
            far = 78 if i % 5 == 0 else 75
            self.line(self.cx + math.cos(t) * 72, self.cy + math.sin(t) * 72, self.cx + math.cos(t) * far, self.cy + math.sin(t) * far, g[1], 0.6)
        for r_, t, q in ((72, 0.6, 4), (72, 3.74, 4), (94, 2.6, 5), (94, 5.74, 5)):
            px, py = self.cx + math.cos(t) * r_, self.cy + math.sin(t) * r_
            self.disc(px, py, q + 1, w[0])
            self.disc(px, py, q, g[1])
            self.disc(px - 1, py - 1, q * 0.5, g[2])
        for px in self.both(self.x0 + 15 * N):
            self.rect(px - 2, self.y0 + 4, 5, self.y1 - self.y0 - 8, w[0], 0.7)
            self.rect(px - 1, self.y0 + 6, 3, self.y1 - self.y0 - 12, g[1], 0.35)
            self.rect(px, self.y0 + 6, 1, self.y1 - self.y0 - 12, g[2], 0.75)

    def rim(self):
        """The platform's edge: a low rail of light between pylons behind, and engines burning under the front."""
        w, g, glow = self.t["wall"], self.t["gold"], self.t["glow"]
        lo, hi, top, foot = self.x0 - N, self.x1 + N, self.y0, self.y1
        for d, c in enumerate((0, 5, 4, 3, 2, 2, 1, 0)):
            self.rect(lo + 6, top - 8 + d, hi - lo - 12, 1, w[c])
        for x in (lo, self.x1):
            for i, c in enumerate((0, 5, 4, 3, 3, 2, 2, 2, 2, 2, 2, 3, 1, 0, 2, 0)):
                self.rect(x + (i if x == lo else N - 1 - i), top - 4, 1, foot - top + 8, w[c])
            for y in range(top + 10, foot - 6, 22):
                self.rect(x + 6, y, 4, 10, w[0])
                self.rect(x + 7, y + 1, 2, 8, g[2])
        for y, a in ((top - 17, 0.9), (top - 13, 0.5)):  # the rail behind
            self.rect(lo + 8, y - 1, hi - lo - 16, 3, g[1], a * 0.4)
            self.rect(lo + 8, y, hi - lo - 16, 1, g[3], a)
        for x in sorted({q for i in range(6) for q in self.both(self.x0 + i * 63 - 4)}):
            high = 40 if round(abs(x - self.cx) / 63) % 2 else 28
            for i, c in enumerate((0, 3, 5, 4, 2, 1, 0)):
                self.rect(x - 3 + i, top - high, 1, high - 3, w[c])
            self.rect(x - 6, top - 8, 13, 6, w[0])
            self.rect(x - 5, top - 7, 11, 2, w[4])
            self.rect(x - 5, top - 5, 11, 2, w[2])
            for q, al in ((9, 0.1), (6, 0.16)):
                self.disc(x, top - high - 2, q, glow, al)
            self.disc(x, top - high - 2, 4, w[0])
            self.disc(x, top - high - 2, 3, g[2])
            self.disc(x - 1, top - high - 3, 1, rgb("ffffff"))
        for side in (-1, 1):  # two dishes that listen
            x, y = self.cx + side * 205, top - 34
            self.rect(x - 2, y + 6, 5, 24, w[0])
            self.rect(x - 1, y + 6, 2, 24, w[4])
            self.disc(x, y, 17, w[0])
            self.disc(x, y, 16, w[3])
            self.disc(x + side * 2, y - 2, 13, w[1])
            self.disc(x + side * 3, y - 3, 10, w[2])
            self.line(x, y, x + side * 12, y - 12, w[5])
            self.disc(x + side * 12, y - 12, 2, g[3])
        for d, c in enumerate((0, 5, 4, 3, 1, 0, 3, 3, 2, 2, 2, 2, 1, 1, 0)):
            self.rect(lo + max(0, d - 6), foot + d, hi - lo - 2 * max(0, d - 6), 1, w[c])
        for x in range(lo + 12, hi - 8, 16):
            self.rect(x, foot + 8, 8, 2, w[0])
            if (x // 16) % 3 == 0:
                self.rect(x + 1, foot + 8, 6, 1, g[2])
        for x in sorted({q for i in range(5) for q in self.both(self.cx - i * 78)}):
            for d in range(15, 30):
                wide = 12 + (d - 15) // 3
                for i in range(-wide, wide + 1):
                    c = w[0] if abs(i) == wide else w[4] if i < -wide * 0.4 else w[2] if i < wide * 0.4 else w[1]
                    self.rect(x + i, foot + d, 1, 1, c)
            self.rect(x - 16, foot + 30, 33, 1, w[0])
            for d in range(31, 58):
                wide = int(13 * (1 - (d - 31) / 30.0))
                self.rect(x - wide, foot + d, wide * 2 + 1, 1, g[1], 0.6)
                if wide > 4:
                    self.rect(x - wide // 2, foot + d, wide | 1, 1, g[3], 0.8)
        for x in (self.x0 + 8, self.x1 - 8):  # crystals in their sockets on the corner cells
            for y in (top + 10, foot - 6):
                self.disc(x, y, 8, w[0])
                self.disc(x, y, 7, w[3])
                self.disc(x, y, 5, w[0])
                for d in range(20):
                    wide = 4 if d < 12 else 3 if d < 15 else 2 if d < 18 else 1
                    for i in range(-wide, wide + 1):
                        c = rgb("12324a") if abs(i) == wide else ramp("2f86a8 62c4dc c8f8ff")[2 if i == -1 else 1 if i < 1 else 0]
                        self.rect(x + i, y - d, 1, 1, c)

    def paint(self):
        steps = {
            "nave": ("hull", "plates", "nave", "inlay", "wall", "sides", "shades"),
            "grove": ("forest", "grove", "thicket"),
            "foundry": ("works", "plates", "foundry", "inlay", "machines", "girders", "shades"),
            "orbit": ("planet", "orbit", "rim"),
        }
        for step in steps[self.name]:
            getattr(self, step)()
        out = np.clip(np.round(self.img), 0, 255).astype(np.uint8)
        path = os.path.join(ROOT, "art", "rich", "maps", "arena_%s.png" % self.name)
        Image.fromarray(out).quantize(256, dither=Image.Dither.NONE).save(path, optimize=True)


def cells():
    """The ground of all four: every cell but the four corners."""
    rows = ["".join("0" if 1 <= x <= W - 2 and 1 <= y <= H - 2 and not (x in (1, W - 2) and y in (1, H - 2)) else "#" for x in range(W)) for y in range(H)]
    with open(os.path.join(ROOT, "data", "missions", "maps", "arena.json"), "w") as f:
        f.write('{\n"note": "written by tools/maps/arenas.py: change that and run it",\n"size": [%d, %d], "pad": %d,\n"ground": [\n%s\n]\n}\n' % (W, H, PAD, ",\n".join('"%s"' % r for r in rows)))


if __name__ == "__main__":
    cells()
    for name in sys.argv[1:] or THEMES:
        Arena(name).paint()
        print(name)
