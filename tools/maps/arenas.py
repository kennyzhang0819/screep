"""The arenas of a round: four pictures of one and the same ground, laid from the pieces of a squad run's rooms
(art/rich/fx/deck_*), each in its own colours, with a tall back wall and its own surroundings.
Run: python3 -I tools/maps/arenas.py [name...] (writes art/rich/maps/arena_<name>.png and data/missions/maps/arena.json)

Only the looks differ. Floors stay dark and pale of colour so that units stand out; what is bright is on the walls and
outside. See docs/missions/maps.md. Distances are in tiles or in art pixels, 16 to a tile.
"""
import json, math, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
from scipy.spatial import cKDTree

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
    "cloister": dict(void="0b110d", floor="394039", text="e6f0dc", wall=ramp("141a16 2c352e 47534a 627064 869586 b6c4b0"),
                     gold=ramp("3c3a1c 6d6a2c a5a04a dcd98a"), glow=rgb("c8f07a"), glass=ramp("173d2c 23603e 3a8a4e 7cc05e 1d4a4a"), cloth=ramp("12301f 1d5233 2f7a48 5fae62"), seal=0),
    "foundry": dict(void="120a08", floor="3b3533", text="f4e4d8", wall=ramp("150f0f 2f2625 4a3e3b 655551 8a766e b7a093"),
                    gold=ramp("4a1d0e 8a3a14 cf6a1e ffb347"), glow=rgb("ff6a1c"), glass=ramp("8a1c08 d1420e ff8a1e ffd060 b52c0a"), cloth=ramp("2a1a18 4a2a22 6e3b2a 96573a"), seal=1),
    "observatory": dict(void="090c16", floor="363d4c", text="e4eefc", wall=ramp("121624 28304a 414c6a 5b6a8c 8194b6 b9cae4"),
                        gold=ramp("3a3422 6f6238 ab9a58 e8dca0"), glow=rgb("8fd8ff"), glass=ramp("16245c 24439a 3f7fd0 8fd0f5 3a2a7c"), cloth=ramp("161a44 26307a 3c50ac 6f8ade"), seal=2),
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
            elif self.name == "cloister":
                self.opening(mid, foot, 20, 56)
            elif self.name == "foundry":
                (self.furnace if what % 2 == 1 else self.pipes)(mid, foot)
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

    def opening(self, cx, foot, half, high):
        """An arch one sees the garden through, down to a low wall."""
        w = self.t["wall"]
        self.img[self.arch(cx, foot, half + 4, high + 6)] = w[0]
        self.img[self.arch(cx, foot, half + 3, high + 4)] = w[5]
        self.img[self.arch(cx, foot, half + 2, high + 3)] = w[3]
        self.img[self.arch(cx, foot, half + 1, high + 1)] = w[0]
        hole = self.arch(cx, foot, half, high)
        kept = self.img.copy()
        self.img[hole] = rgb("16301f")
        self.disc(cx + 5, foot - 38, 7, rgb("5f8f4c"), 0.5)
        self.disc(cx + 5, foot - 38, 5, rgb("a9cf78"), 0.6)
        for i in range(7):
            self.leaves(cx + self.rng.integers(-half, half + 1), foot - self.rng.integers(12, 30), self.rng.integers(6, 11), ramp("16341f 235230 33703a 549a48"), rgb("0b1a10"))
        self.img[~hole] = kept[~hole]
        self.rect(cx - half - 3, foot - 13, half * 2 + 7, 1, w[0])
        for i, c in enumerate((5, 4, 3, 2, 2, 1, 1, 2, 1, 1, 1, 0)):
            self.rect(cx - half - 3, foot - 12 + i, half * 2 + 7, 1, w[c])
        for x in range(cx - half + 2, cx + half, 8):
            self.rect(x, foot - 7, 4, 5, w[0])
        self.beam(cx, half - 4)

    def furnace(self, cx, foot):
        """The mouth of a furnace, its door a grille."""
        w, g, glow = self.t["wall"], self.t["gold"], self.t["glow"]
        for r, a in ((34, 0.08), (27, 0.12)):
            self.disc(cx, foot - 24, r, glow, a, (self.yy < foot) & (self.yy > self.y0 - TALL + 9))
        for half, high, col in ((22, 48, w[0]), (21, 46, w[4]), (19, 43, w[2]), (17, 40, w[0])):
            self.img[self.arch(cx, foot - 8, half, high)] = col
        hole = self.arch(cx, foot - 9, 15, 36)
        d = np.hypot((self.xx - cx) * 1.3, self.yy - foot + 9)
        flick = d + 3 * np.sin(self.xx * 0.9) + 2 * np.sin(self.xx * 0.37 + self.yy * 0.4)
        self.img[hole] = np.select([flick[..., None] < 9, flick[..., None] < 16, flick[..., None] < 24, flick[..., None] < 31], [rgb("fff0b0"), rgb("ffc04a"), rgb("f2771c"), rgb("a8330e")], rgb("4a140a"))[hole]
        self.tint(hole & ((self.xx - cx) % 6 == 0), w[0], 1.0)
        self.tint(hole & ((self.xx - cx) % 6 == 1), w[2], 0.8)
        self.tint(hole & ((foot - self.yy) % 13 == 0), w[0], 1.0)
        self.rect(cx - 24, foot - 9, 49, 1, w[0])
        self.rect(cx - 24, foot - 8, 49, 2, w[5])
        for d_ in range(0, 26):
            wide = 15 + d_ // 3
            self.tint(self.floor & (self.yy == foot + d_) & (np.abs(self.xx - cx) < wide), glow, 0.13 * (1 - d_ // 7 * 7 / 28))

    def pipes(self, cx, foot):
        """Pipes down the wall, a gauge, and a wheel."""
        w, g = self.t["wall"], self.t["gold"]
        top = self.y0 - TALL + 9
        for x, wide in ((cx - 19, 7), (cx - 9, 5), (cx + 15, 9)):
            for i in range(wide):
                c = w[0] if i in (0, wide - 1) else w[5] if i == 1 else w[4] if i == 2 else w[3] if i < wide * 0.7 else w[1]
                self.rect(x + i, top, 1, foot - 9 - top, c)
            for y in (top + 7, top + 27, foot - 18):
                self.rect(x - 1, y, wide + 2, 4, w[0])
                self.rect(x, y + 1, wide, 1, g[2])
                self.rect(x, y + 2, wide, 1, g[1])
        y = foot - 38
        self.rect(cx - 4, y - 1, 19, 3, w[0])
        self.rect(cx - 4, y, 19, 1, w[4])
        for r, c in ((9, w[0]), (8, g[1]), (7, g[2]), (5.5, w[0])):
            self.disc(cx + 4, y, r, c)
        self.disc(cx + 4, y, 4.5, rgb("e8d8b8"))
        self.line(cx + 4, y, cx + 7, y - 3, rgb("a02010"))
        for dx, dy in ((-3, 0), (3, 0), (0, -3), (0, 3)):
            self.rect(cx + 4 + dx, y + dy, 1, 1, w[0])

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
        shape = {"nave": ["...#...", "...#...", ".#####.", "...#...", "...#...", "..###..", "...#..."],
                 "cloister": ["...#...", "..###..", ".##.##.", ".#.#.#.", "..###..", "...#...", "..#.#.."],
                 "foundry": [".#.#.#.", ".#####.", "##...##", ".#.#.#.", "##...##", ".#####.", ".#.#.#."],
                 "observatory": ["...#...", "...#...", ".#.#.#.", "..###..", "#######", "..###..", ".#.#.#.", "...#..."]}[self.name]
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

    def cloister(self):
        """Moss between the plates, ivy on the wall, and a garden all round."""
        moss = ramp("22381f 2f4d27 416432")
        w = self.t["wall"]
        for left in (True, False):  # four lawns, let into the floor
            for y in (self.y0 + 2 * N, self.y1 - 5 * N):
                x = self.x0 + 3 * N if left else self.x1 - 14 * N
                wide, high = 11 * N, 3 * N
                self.rect(x, y, wide, high, w[0])
                self.rect(x + 1, y + 1, wide - 2, high - 2, w[2])
                self.rect(x + 1, y + 1, wide - 2, 1, w[3])
                self.rect(x + 4, y + 4, wide - 8, high - 8, w[0])
                bed = np.zeros_like(self.floor)
                bed[y + 5:y + high - 5, x + 5:x + wide - 5] = True
                self.img[bed] = rgb("26402a")
                for i in range(420):
                    px, py = int(self.rng.integers(x + 5, x + wide - 5)), int(self.rng.integers(y + 6, y + high - 5))
                    self.rect(px, py - 1, 1, 2, ramp("1d3322 2f5030 386038 436f3e")[int(self.rng.integers(0, 4))])
                for i in range(9):
                    px, py = int(self.rng.integers(x + 8, x + wide - 8)), int(self.rng.integers(y + 9, y + high - 8))
                    self.rect(px - 1, py, 3, 1, rgb("b9c7a0"), 0.6)
                    self.rect(px, py - 1, 1, 3, rgb("b9c7a0"), 0.6)
        near = np.minimum(np.minimum(self.xx - self.x0, self.x1 - self.xx), np.minimum(self.yy - self.y0, self.y1 - self.yy))
        for i in range(95):
            while True:
                x, y = int(self.rng.integers(self.x0, self.x1)), int(self.rng.integers(self.y0, self.y1))
                if self.rng.random() < 1.0 - min(1.0, near[y, x] / 60.0) * 0.86:
                    break
            for q in range(int(self.rng.integers(5, 15))):
                self.disc(x + self.rng.normal(0, 7), y + self.rng.normal(0, 4), self.rng.random() * 2.6 + 0.6, moss[int(self.rng.integers(0, 3))], 0.5, self.floor)
        for i in range(60):  # a few flowers along the edges
            x, y = int(self.rng.integers(self.x0 + 3, self.x1 - 3)), int(self.rng.choice([self.y0 + self.rng.integers(6, 16), self.y1 - self.rng.integers(4, 14)]))
            col = ramp("e8dca0 d98aa8 b9a0e0")[int(self.rng.integers(0, 3))]
            self.rect(x - 1, y, 3, 1, col, 0.85)
            self.rect(x, y - 1, 1, 3, col, 0.85)
            self.rect(x, y, 1, 1, rgb("f5e08a"))

    def ivy(self):
        ivy, dark = ramp("1f4a28 2f6a34 4b8c40 79b356"), rgb("0c1a10")
        for x in range(self.x0 - 8, self.x1 + 12, 10):
            if self.rng.random() < 0.7:
                long = int(self.rng.integers(6, 34))
                px = float(x)
                for d in range(0, long, 3):
                    px += self.rng.normal(0, 1.1)
                    s = 2.6 * (1 - d / (long + 6)) + 0.9
                    self.disc(px + 1, self.y0 - TALL + 4 + d + 1, s, dark)
                    self.disc(px, self.y0 - TALL + 4 + d, s, ivy[int(np.clip(self.rng.normal(1.6, 0.9), 0, 3))])

    def garden(self):
        trees = ramp("12291a 1a3a22 27522c 3a6c36")
        dark = rgb("070d09")
        spots = []
        grass = self.noise(9) + self.noise(3) * 0.5
        self.img[:] = np.select([(grass < -0.3)[..., None], (grass < 0.35)[..., None]], [rgb("0c150e"), rgb("101c12")], rgb("152417"))
        for i in range(1700):
            x, y = self.rng.integers(-10, self.w + 10), self.rng.integers(-10, self.h + 10)
            dx, dy = max(self.x0 - N - x, x - self.x1 - N, 0), max(self.y0 - TALL - y, y - self.y1 - 24, 0)
            if dx == 0 and dy == 0 or max(dx, dy) < 4:
                continue
            spots.append((y, x, max(dx, dy)))
        for y, x, f in sorted(spots):
            k = max(0.35, 1.0 - f / 260.0)
            self.leaves(x, y, self.rng.integers(9, 19), [self.void + (c - self.void) * k for c in trees], dark)

    def foundry(self):
        """Channels of glowing metal under grates along both long walls, and soot."""
        w, glow = self.t["wall"], self.t["glow"]
        for y in (self.y0 + 2 * N, self.y1 - 3 * N):
            for x in [p for i in (1, 5, 9) for p in (self.x0 + i * N, self.x1 - (i + 3) * N)]:
                self.rect(x, y, 3 * N, N, w[0])
                self.rect(x + 1, y + 1, 3 * N - 2, N - 2, w[2])
                self.rect(x + 3, y + 3, 3 * N - 6, N - 6, glow * 0.5)
                hot = self.rng.random(3 * N - 6)
                for i in range(3 * N - 6):
                    if hot[i] > 0.45:
                        self.rect(x + 3 + i, y + 5 + int(hot[i] * 7) % 3, 1, 3, glow * 0.85)
                for i in range(3, 3 * N - 3, 4):
                    self.rect(x + i, y + 2, 2, N - 4, w[1])
                    self.rect(x + i, y + 2, 1, N - 4, w[3])
        for i in range(60):
            self.disc(self.rng.integers(self.x0, self.x1), self.rng.integers(self.y0, self.y1), self.rng.integers(2, 9), rgb("000000"), 0.07, self.floor)

    def lava(self):
        """A lake of slag round about: dark crust, bright where it has cracked."""
        pts = self.rng.random((420, 2)) * (self.h + 160, self.w + 160) - 80
        warp = self.noise(14) * 5
        near = cKDTree(pts).query(np.stack([self.yy + warp, self.xx + warp.T[:1].mean() + self.noise(11) * 5], -1).reshape(-1, 2), k=2)[0].reshape(self.h, self.w, 2)
        crack = near[..., 1] - near[..., 0]
        dx = np.maximum(np.maximum(self.x0 - N - self.xx, self.xx - self.x1 - N), 0)
        dy = np.maximum(np.maximum(self.y0 - TALL - self.yy, self.yy - self.y1 - 20), 0)
        k = (1.0 - np.floor(np.maximum(dx, dy) / 12.0) * 12 / 280.0).clip(0.2, 1.0)[..., None]
        rough = self.noise(5)
        crust = np.select([(rough > 0.9)[..., None], (rough < -0.9)[..., None]], [rgb("30201c"), rgb("1a0f0d")], rgb("241613"))
        crust = np.where(((crack > 6) & (crack < 10))[..., None], rgb("33201b"), crust)
        heat = self.noise(60)  # some of it is nearly cold
        for wide, col in ((5.0, "4a190d"), (3.0, "852c0e"), (1.5, "d0601a")):
            crust = np.where((crack < wide * (0.75 + 0.35 * heat))[..., None], rgb(col), crust)
        self.img[:] = self.void * (1 - k) + crust * k

    def observatory(self):
        """A chart of the sky in brass round the seal, rime along the walls and ice in the corners."""
        g = self.t["gold"]
        for r, a in ((66, 0.5), (92, 0.4)):
            self.ring(self.cx, self.cy, r, g[1], a)
        for i in range(48):
            a = i * math.tau / 48
            r0, r1 = 66, 66 + (6 if i % 4 == 0 else 3)
            self.line(self.cx + math.cos(a) * r0, self.cy + math.sin(a) * r0, self.cx + math.cos(a) * r1, self.cy + math.sin(a) * r1, g[1], 0.5)
        for r, a, s in ((66, 0.6, 4), (66, 3.74, 4), (92, 2.6, 5), (92, 5.74, 5), (92, 0.35, 3), (92, 3.49, 3)):
            x, y = self.cx + math.cos(a) * r, self.cy + math.sin(a) * r
            self.disc(x, y, s + 1, self.t["wall"][0], 0.9)
            self.disc(x, y, s, g[2], 0.8)
            self.disc(x - 1, y - 1, s * 0.45, g[3])
        half = [(3, 2), (5, 4), (7, 3), (8, 6), (10, 5), (4, 10), (6, 9), (8, 11), (12, 9), (11, 11)]
        for a, b in ((0, 1), (1, 2), (2, 4), (1, 3), (5, 6), (6, 7), (7, 9), (9, 8)):
            for flip in (False, True):
                p = [((W - 2 - half[i][0]) if flip else half[i][0], half[i][1]) for i in (a, b)]
                self.line(*(v * N + o for q in p for v, o in zip(q, (self.x0, self.y0))), g[1], 0.3)
        for hx, hy in half:
            for q in (hx, W - 2 - hx):
                x, y = self.x0 + q * N, self.y0 + hy * N
                self.rect(x - 2, y, 5, 1, g[2], 0.7)
                self.rect(x, y - 2, 1, 5, g[2], 0.7)
                self.rect(x, y, 1, 1, g[3])
        near = np.minimum(np.minimum(self.xx - self.x0, self.x1 - 1 - self.xx), np.minimum(self.yy - self.y0, self.y1 - 1 - self.yy))
        wave = 5 + 4 * np.sin(self.xx / 17.0) + 3 * np.sin(self.xx / 7.3 + 1) + 4 * np.sin(self.yy / 13.0) + 2 * np.sin(self.yy / 5.1)
        for add, col, a in ((3, "9db8d8", 0.25), (0, "b8cfe8", 0.5), (-4, "dceaf8", 0.75)):
            self.tint(self.floor & (near < wave + add), rgb(col), a)
        ice = ramp("2c5a94 4f8cc8 8cc6ec e2f6ff")
        for x, y, s in ((2.6, 1.6, 15), (3.4, 1.2, 10), (1.6, 12.4, 13), (20.3, 0.9, 9), (15.2, 12.8, 10)):
            for left in (True, False):
                px = int(self.x0 + x * N) if left else int(self.x1 - x * N)
                py = int(self.y0 + y * N)
                for lean, k in ((-0.45, 0.6), (0.4, 0.7), (0.0, 1.0)):
                    for d in range(int(s * k)):
                        wide = 3 if d < s * k * 0.6 else 2 if d < s * k * 0.85 else 1
                        qx = px + int(lean * d) + int(lean * 9)
                        for i in range(-wide, wide + 1):
                            c = rgb("16264a") if abs(i) == wide and wide > 1 else ice[3 if i == -1 else 2 if i < 1 else 1]
                            self.rect(qx + i, py - d, 1, 1, c)

    def sky(self):
        """Stars, and long thin clouds of light."""
        cloud = self.noise(46) + self.noise(17) * 0.5 + self.noise(6) * 0.22 + np.cos((self.yy - self.h * 0.5 - (self.xx - self.w / 2) * 0.25) / 130.0) * 0.6
        bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])[self.yy % 4, self.xx % 4] / 16.0
        for low, col in ((0.3, "0d1226"), (0.9, "131b38"), (1.45, "1b274c"), (2.0, "263763")):
            self.img[cloud + bayer * 0.42 > low + 0.2] = rgb(col)
        for i in range(900):
            x, y = int(self.rng.integers(3, self.w - 3)), int(self.rng.integers(3, self.h - 3))
            col = ramp("3c4c7c 6f86c0 b4caf4 ffffff")[min(3, int(self.rng.exponential(0.9)))]
            self.img[y, x] = col
            if self.rng.random() < 0.05:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    self.img[y + dy, x + dx] = col * 0.6
        for x, y, r in ((self.x0 - 100, self.y0 - 60, 26), (self.x1 + 130, self.y1 + 40, 40)):
            self.disc(x, y, r + 1, rgb("0c1024"))
            self.disc(x, y, r, rgb("4c6298"))
            self.disc(x - r * 0.15, y - r * 0.15, r * 0.82, rgb("6f8ac0"))
            self.disc(x - r * 0.3, y - r * 0.3, r * 0.5, rgb("9db6e0"))
            for q in range(7):
                a, d = self.rng.random() * 6.3, self.rng.random() * r * 0.7
                self.disc(x + math.cos(a) * d, y + math.sin(a) * d, self.rng.integers(2, max(3, r // 6)), rgb("536aa2"))

    def paint(self):
        {"nave": self.hull, "cloister": self.garden, "foundry": self.lava, "observatory": self.sky}[self.name]()
        self.plates()
        if self.name != "observatory":
            getattr(self, self.name)()
        self.inlay()
        if self.name == "observatory":
            self.observatory()
        self.wall()
        self.sides()
        if self.name == "cloister":
            self.ivy()
        self.shades()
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
