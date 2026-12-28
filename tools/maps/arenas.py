"""The arenas of a round: pictures of one and the same ground. The nave is laid from the pieces of a squad run's
rooms (art/rich/fx/deck_*); the clearings in a wood (WOODS) share its brushes, but are built of their own things.
Run: python3 -I tools/maps/arenas.py [name...] (writes art/rich/maps/arena_<name>.png, what goes on beyond it for ever, arena_<name>_far.png,
and data/missions/maps/arena.json)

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
FRONT = 24  # tiles from either end to the front of that side's plots, where its line is: EDGE + COLS * PLOT in sim/rounds_defs.gd
PAD = 16  # and of surroundings on every side
TALL = 72  # art pixels the back wall is high
BAY = 4 * N  # from one pillar of it to the next
# What is far from the land repeats, picture and all beyond it alike, so that one goes over into the other.
GAP = (47, 25)  # art pixels from one tree of a wood to the next
TREES = (24, 32)  # trees after which a wood repeats; an even number of rows
HULL = (64, 48)  # tiles after which the hull repeats
SHADE = 0.3  # how much light the trees get there


def rgb(s):
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], float)


def ramp(s):
    return [rgb(c) for c in s.split()]


THEMES = {
    "nave": dict(void="100e0d", floor="423c36", text="f2ede6", wall=ramp("1a1614 37302b 544b43 6f6459 93867a c0b3a3"),
                 gold=ramp("4e3018 87581f c08a32 ecc868"), glow=rgb("ff9a3c"), glass=ramp("7a1f1c b5381f e07a2a f5c35a 8c2a3a"), cloth=ramp("3d1013 701a1d 9c2a28 c9483a"), seal=0),
    "grove": dict(void="0a100b", floor="3d382b", text="e6f0dc", wall=ramp("15130e 2e2a20 4a4434 6b634c 8f876a b9b393"),
                  gold=ramp("3c3a1c 6d6a2c a5a04a dcd98a"), glow=rgb("d8f08a"), glass=ramp("173d2c 23603e 3a8a4e 7cc05e 1d4a4a"), cloth=ramp("12301f 1d5233 2f7a48 5fae62"), seal=0),
    "snow": dict(void="0b1018"),
    "autumn": dict(void="120c0a"),
}

# The clearings in a wood. `rim` creeps in over the earth from the edges; `heart` is what lies in the middle and `mark`
# what the lines are made of, both flat enough to walk on. The rest are the colours of the brushes below.
WOODS = {
    "grove": dict(earth="362f24 443c2d 3d3629", rim="22301d 293a22 304528 3a5230", seam="2f3020",
                  bush="17321f 245030 367040 569250 86b866", shade="0a120b", moss="3f5c33", stone="14130f 37382f 55574a 77796a 9a9c8a", berry="c8503a",
                  litter="blades", flowers="e8dca0 d98aa8 b9a0e0 e07a5a", heart="stones", mark="toadstool", tree="oak", crown=("13291a 1f4427 2f6036 4a8446 74ab58",), bark="17110c 33261a 4b3826 654d34 83684a"),
    "snow": dict(earth="2f343d 3b414c 353b45", rim="4a5868 556577 617386 74879a", seam="3d4754",
                 bush="1b2f3a 2c4a52 5b7a8a 9db6c6 dce9f2", shade="0a1018", moss="b9cbd8", stone="11151c 333b47 525d6b 8a9aa9 dfeaf2", berry="b8383a",
                 litter="drifts", flowers="", heart="pond", mark="crystal", tree="fir", crown=("0c1a20 17323b 23494f 33656a", "5f7589 8ea6b8 c3d4df"), bark="100c0a 2a2019 3d2f25 54422f 6b5540"),
    "autumn": dict(earth="33291f 41352a 3a2f25", rim="4a2f1a 57371c 653f1e 7a4c22", seam="3c2a1c",
                   bush="3d1f12 6b3114 9a4d1a c4782a e8ac4a", shade="140b07", moss="9a5a24", stone="14110f 3a352f 58524a 787066 9c9486", berry="8c2230",
                   litter="fallen", flowers="", heart="stump", mark="pumpkin", tree="birch", crown=("4a2010 7d3a14 b0621c d8932e f3c45a", "4a2010 7d3a14 b0621c d8932e f3c45a", "3d160e 6e2414 a03a1c c85a2a e88a48"), bark="2a2420 8f867a b9b0a2 d8d0c0 ece6d8"),
}


class Arena:
    def __init__(self, name):
        self.t = t = THEMES[name]
        self.name = name
        self.rng = np.random.default_rng({"snow": 5, "autumn": 23}.get(name, 11))
        self.h, self.w = (H + 2 * PAD) * N, (W + 2 * PAD) * N
        self.yy, self.xx = np.mgrid[0:self.h, 0:self.w]
        self.x0, self.x1 = (PAD + 1) * N, (PAD + W - 1) * N  # the floor
        self.y0, self.y1 = (PAD + 1) * N, (PAD + H - 1) * N
        self.cx, self.cy = self.w // 2, (self.y0 + self.y1) // 2
        self.floor = (self.xx >= self.x0) & (self.xx < self.x1) & (self.yy >= self.y0) & (self.yy < self.y1)
        self.void = rgb(t["void"])
        self.wood = WOODS.get(name)
        self.img = np.zeros((self.h, self.w, 3)) + self.void
        self.wild = np.random.default_rng(self.rng.bit_generator.seed_seq.entropy + 1000)  # for what repeats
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
        part = self.img[max(0, y):max(0, y + h), max(0, x):max(0, x + w)]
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
        """Brass let into the floor: the line nobody sets up beyond, for each side, and the seal in the middle."""
        g = self.t["gold"]
        line = (PAD + FRONT) * N
        for x in (line, self.w - 1 - line):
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
        """A squad run's hull round about, darker with distance, and then the same for ever."""
        plan = self.wild.integers(0, 6, HULL[::-1])
        bright = ndi.gaussian_filter(self.wild.standard_normal(HULL[::-1]), 2.5, mode="wrap")
        bright = np.digitize(bright / bright.std(), (-0.6, 0.6)) * 0.14 + 0.26  # broad patches, some darker than others
        lights = self.wild.random(HULL[::-1]) < 0.012
        near = self.void + (self.t["wall"][3] - self.void) * 0.2
        self.far = np.zeros_like(self.img) + self.void
        for land in (False, True):
            kept = self.img
            if not land:
                self.img = self.far
            for ty in range(self.h // N):
                for tx in range(self.w // N):
                    f = max(PAD - tx, tx - PAD - W + 1, PAD - ty, ty - PAD - H + 1, 0) if land else 99
                    r = int(self.rng.integers(0, 6)) if f <= 9 else 0
                    cell = (ty % HULL[1], tx % HULL[0])
                    if f > 5:
                        r = int(plan[cell])
                    k = max(bright[cell], (1.0 - min(f, 10) / 10.0) ** 2)
                    x, y = tx * N, ty * N
                    self.rect(x, y, N, N, self.void + (near - self.void) * k * (0.8 + 0.2 * (r % 3)))
                    self.lay("deck_wall", "sky", [0, 0, 0, 1, 2, 3][r], x, y, k=0.8 if f < 6 else 0.65)
                    if f > 5 and lights[cell]:
                        self.rect(x + 6, y + 6, 4, 4, self.void * 0.6)
                        self.rect(x + 7, y + 7, 2, 2, self.void + (self.t["glow"] - self.void) * 0.45)
            self.img = kept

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

    # --- the clearings ---

    def clearing(self):
        """Trodden earth, with what grows or lies round it creeping in from the edges, and something old in the middle."""
        k = self.wood
        ground, over = ramp(k["earth"]), ramp(k["rim"])
        near = np.minimum(np.minimum(self.xx - self.x0, self.x1 - self.xx), np.minimum(self.yy - self.y0, self.y1 - self.yy)).astype(float)
        a, b = self.noise(20), self.noise(4)
        earth = np.select([(b < -0.9)[..., None], (b > 1.0)[..., None]], [ground[0], ground[1]], ground[2])
        earth = np.where((a > 0.7)[..., None], earth * 0.93, earth)
        green = 30 - near + a * 17 + b * 5
        grass = np.select([(b < -0.7)[..., None], (b < 0.6)[..., None], (b < 1.5)[..., None]], over[:3], over[3])
        col = np.where((green > 0)[..., None], grass, np.where((green > -4)[..., None], rgb(k["seam"]), earth))
        # The ground runs on under the wood and is lost in its shade.
        out = np.hypot(np.maximum(0, np.maximum(self.x0 - self.xx, self.xx - self.x1)), np.maximum(0, np.maximum(self.y0 - self.yy, self.yy - self.y1)))
        lit = np.where(self.floor, 1.0, np.clip(1.0 - out / 130.0, 0.24, 1.0))[..., None]
        b = ndi.gaussian_filter(self.wild.standard_normal((TREES[1] * GAP[1], TREES[0] * GAP[0])), 4, mode="wrap")
        b = np.tile(b / b.std(), (2, 2))[:self.h, :self.w]
        grass = np.select([(b < -0.7)[..., None], (b < 0.6)[..., None], (b < 1.5)[..., None]], over[:3], over[3])
        self.far = self.void + (grass - self.void) * lit.min()
        self.img[:] = np.where((out > 110)[..., None], self.far, self.void + (col - self.void) * lit)
        getattr(self, k["litter"])(green)
        getattr(self, k["heart"])()
        # The line nobody sets up beyond, for each side.
        for x in self.both((PAD + FRONT) * N):
            for y in range(self.y0 + 14, self.y1 - 6, 14):
                px = x + int(self.rng.integers(-2, 3))
                if math.hypot(px - self.cx, y - self.cy) >= 62:  # what is in the middle is there
                    getattr(self, k["mark"])(px, y)

    def blades(self, green):
        """Grass, pebbles, fallen leaves and flowers."""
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
    def drifts(self, green):
        """Snow blown into ripples, and what sparkles or sticks out of it."""
        for i in range(700):
            x, y = int(self.rng.integers(self.x0 + 4, self.x1 - 10)), int(self.rng.integers(self.y0 + 4, self.y1 - 2))
            if green[y, x] > 2:
                if i % 3:
                    w = int(self.rng.integers(3, 8))
                    self.rect(x, y, w, 1, rgb("8296a8"), 0.55)
                    self.rect(x + 1, y + 1, w, 1, rgb("3f4c5b"), 0.5)
                elif i % 2:
                    self.rect(x, y, 1, 1, rgb("dfeaf2"))
                else:
                    self.rect(x, y - 3, 1, 4, rgb("4a4238"))
                    self.rect(x + 1, y - 2, 1, 1, rgb("4a4238"))
            elif i % 3 == 0:
                self.rect(x, y, 2, 1, rgb("56606d"))
                self.rect(x, y + 1, 2, 1, rgb("22272f"))
            elif i % 5 == 0:  # a dusting
                self.disc(x, y, self.rng.integers(1, 4), rgb("4a5868"), 0.5, self.floor)

    def fallen(self, green):
        """Leaves everywhere, thick at the edges and a few in the middle."""
        cols = ramp("8a4a1c a8621f c4782a 7a2f1c 94702a")
        for i in range(2600):
            x, y = int(self.rng.integers(self.x0 + 2, self.x1 - 3)), int(self.rng.integers(self.y0 + 3, self.y1 - 2))
            if green[y, x] < -4 and i % 7:
                continue
            c = cols[int(self.rng.integers(0, 5))] * (0.75 if green[y, x] < 0 else 0.9)
            self.rect(x, y + 1, 3, 1, rgb("1e140d"), 0.5)
            self.rect(x, y, 2, 1, c)
            self.rect(x + (i % 2), y - 1, 1, 1, c * 1.15)

    def stones(self):
        """A ring of stones, sunk and worn, with a few plates of whatever stood here."""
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

    def pond(self):
        """A pond frozen over: dark ice with cracks, and snow blown over its edge."""
        d = np.hypot((self.xx - self.cx) / 1.04, self.yy - self.cy) + self.noise(11) * 2.6
        depth = self.noise(9)
        self.tint(d < 54, rgb("8296a8"), 1.0)
        self.tint(d < 52, rgb("1c2a38"), 1.0)
        for rim, col in ((50.5, "4d6d84"), (49, "35516a"), (43, "2d465d"), (34, "273d53")):
            self.tint(d < rim, rgb(col), 1.0)
        self.tint((d < 45) & (depth > 0.9), rgb("35516a"), 0.8)
        ice = d < 49
        for i in range(9):  # cracks
            a = i * math.tau / 9 + self.rng.normal(0, 0.2)
            x, y = self.cx + self.rng.normal(0, 5), self.cy + self.rng.normal(0, 5)
            for q in range(int(self.rng.integers(22, 46))):
                a += self.rng.normal(0, 0.16)
                x, y = x + math.cos(a), y + math.sin(a)
                self.disc(x, y, 0.5, rgb("7fa3ba"), 0.6, ice)
                self.disc(x + 1, y + 1, 0.5, rgb("172431"), 0.5, ice)
        for i in range(14):  # light on it
            x, y, w = self.cx + int(self.rng.normal(0, 20)), self.cy + int(self.rng.normal(0, 20)), int(self.rng.integers(4, 12))
            for q in range(w):
                self.disc(x + q, y - q, 0.5, rgb("a9cbdc"), 0.35, ice)

    def stump(self):
        """What is left of a tree as old as the wood: its rings, sawn flat with the ground."""
        wob = self.noise(14) * 1.6
        dx, dy = self.xx - self.cx, self.yy - self.cy
        d, a = np.hypot(dx, dy) + wob, np.arctan2(dy, dx)
        root = 49 + 4.5 * np.maximum(0, np.sin(a * 7 + 0.6))
        self.tint(d < root + 2, rgb("17100b"), 0.75)
        self.tint(d < root, rgb("3a2819"), 1.0)
        self.tint((d < root) & (np.sin(a * 60 + d) > 0.3), rgb("4b3523"), 1.0)
        self.tint(d < 45, rgb("21160e"), 1.0)
        self.tint(d < 44, rgb("5c462e"), 1.0)
        self.tint((d < 44) & ((d + self.noise(20) * 1.5) % 5 < 1.3), rgb("4a3623"), 1.0)
        self.tint((d < 44) & (d > 38), rgb("3a2819"), 0.3)
        self.tint(d < 9, rgb("4a3623"), 0.7)
        for i in range(6):  # it has split
            t = i * math.tau / 6 + self.rng.normal(0, 0.25)
            for q in range(int(self.rng.integers(6, 20)), 44):
                self.disc(self.cx + math.cos(t) * q, self.cy + math.sin(t) * q, 0.5 + q / 60.0, rgb("2a1c12"), 0.8)
        for i in range(70):
            t, q = self.rng.random() * math.tau, 26 + self.rng.random() * 32
            x, y = int(self.cx + math.cos(t) * q), int(self.cy + math.sin(t) * q)
            self.rect(x, y, 2, 1, ramp("8a4a1c a8621f c4782a 7a2f1c")[i % 4])
            self.rect(x + i % 2, y - 1, 1, 1, ramp("8a4a1c a8621f c4782a 7a2f1c")[i % 4])

    def toadstool(self, x, y):
        self.rect(x - 1, y, 2, 3, rgb("b9b08c"))
        self.rect(x - 3, y - 2, 6, 2, rgb("8a3b2a"))
        self.rect(x - 2, y - 3, 4, 1, rgb("b2553a"))
        self.rect(x - 1, y - 2, 1, 1, rgb("e8dcc0"))

    def crystal(self, x, y):
        """A splinter of ice standing in the snow."""
        self.rect(x - 3, y + 2, 7, 1, rgb("141a22"), 0.6)
        for q, (wide, col) in enumerate(((1, "e6f6ff"), (1, "bfe4f5"), (2, "8cc6e0"), (3, "5fa0c4"), (3, "4681a8"), (2, "35648a"))):
            self.rect(x - wide // 2, y - 4 + q, wide, 1, rgb(col))
        self.rect(x + 2, y, 1, 2, rgb("8cc6e0"))

    def pumpkin(self, x, y):
        self.rect(x - 3, y + 2, 7, 1, rgb("17100b"), 0.6)
        self.rect(x - 3, y - 1, 7, 3, rgb("a8501a"))
        self.rect(x - 2, y - 2, 5, 1, rgb("d0752a"))
        self.rect(x - 2, y - 1, 1, 2, rgb("e09040"))
        self.rect(x, y - 1, 1, 3, rgb("7a3512"))
        self.rect(x + 2, y - 1, 1, 3, rgb("8a3f15"))
        self.rect(x, y - 3, 1, 1, rgb("5a6a30"))

    def flower(self, x, y):
        col = ramp(self.wood["flowers"])[int(self.rng.integers(0, 4))]
        self.rect(x, y + 1, 1, 3, rgb("4a6b3a"))
        self.rect(x - 1, y, 3, 1, col)
        self.rect(x, y - 1, 1, 3, col)
        self.rect(x, y, 1, 1, rgb("f5e08a"))

    def stone(self, x, y, r, flat=False):
        c = ramp(self.wood["stone"])
        k = 0.82 if flat else 1.0
        self.disc(x, y + 1, r + 1, c[0], 0.8)
        self.disc(x, y, r, c[1] * k)
        self.disc(x - 0.5, y - 1, r - 1, c[2] * k)
        self.disc(x - r * 0.25, y - r * 0.35, r * 0.55, c[3] * k)
        if not flat:
            self.disc(x - r * 0.4, y - r * 0.5, r * 0.25, c[4])
        for q in range(int(r)):
            a = self.rng.random() * math.pi
            self.disc(x + math.cos(a) * r * 0.8, y + math.sin(a) * r * 0.7, 1, rgb(self.wood["moss"]))

    def bush(self, x, y, r, k=1.0, berries=False):
        dark = rgb(self.wood["shade"])
        self.disc(x + 1, y + r * 0.35, r * 0.95, dark, 0.7)
        self.leaves(x, y, r, [c * k for c in ramp(self.wood["bush"])], dark)
        if berries:
            for i in range(6):
                a, d = self.rng.random() * math.tau, self.rng.random() * r * 0.8
                self.rect(int(x + math.cos(a) * d), int(y + math.sin(a) * d * 0.7), 2, 2, rgb(self.wood["berry"]))

    # --- the wood, seen from above and from the south, as the units are ---

    def piece(self, draw):
        """What `draw(x, foot)` paints, cut out: its colours, where it is, and where its foot is in it."""
        kept, key = self.img, np.array((255.0, 0.0, 255.0))
        self.img = np.zeros_like(kept) + key
        draw(300, 300)
        there = (self.img != key).any(axis=2)
        rim = ndi.binary_dilation(there) & ~there  # a dark line round it parts it from what is behind
        self.img[rim] = self.void * 0.6
        there |= rim
        ys, xs = np.where(there)
        box = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
        got = (self.img[box], there[box], 300 - xs.min(), 300 - ys.min())
        self.img = kept
        return got

    def stand(self, got, x, foot, k=1.0):
        """Puts a piece with its foot at a place, `k` how much of the light it gets."""
        cols, there, fx, fy = got
        x, y = int(x) - fx, int(foot) - fy
        a, b = max(0, -y), max(0, -x)
        part = self.img[max(0, y):max(0, y + cols.shape[0]), max(0, x):max(0, x + cols.shape[1])]
        cols, there = cols[a:a + part.shape[0], b:b + part.shape[1]], there[a:a + part.shape[0], b:b + part.shape[1]]
        part[there] = self.void + (cols[there] - self.void) * k

    def bole(self, x, foot, high, half, scars=False):
        """The short piece of a trunk one sees under the crown."""
        c = ramp(self.wood["bark"])
        for q in range(high):
            wide = half + max(0, 4 - q) // 2
            for dx in range(-wide, wide + 1):
                t = (dx + wide) / (2 * wide + 1)
                i = 0 if abs(dx) == wide else 4 if 0.15 < t < 0.35 else 3 if t < 0.5 else 2 if t < 0.75 else 1
                if q > high - 6:
                    i = max(0, i - 2)  # in the shade of the crown
                self.rect(x + dx, foot - q + (1 if abs(dx) < wide - 1 and q == 0 else 0), 1, 1, c[i])
            if scars and self.rng.random() < 0.3:
                self.rect(x - half + int(self.rng.integers(0, half + 1)), foot - q, half, 1, rgb("1c1714"))

    def crown(self, x, y, r, cols):
        """A crown as a dome of leaves in clumps: the upper ones are in the light, those under them in their shade."""
        dark = cols[0] * 0.45
        for q in range(26):  # its underside
            a = q * math.tau / 26
            self.disc(x + math.cos(a) * r * 0.72, y + 3 + math.sin(a) * r * 0.62, r * 0.3, dark)
        self.disc(x, y + 2, r * 0.85, dark)
        clumps = []
        for ring, n in ((0.74, 9), (0.42, 6), (0.0, 1)):
            for q in range(n):
                a = q * math.tau / n + self.rng.normal(0, 0.18)
                clumps.append((math.sin(a) * ring - (1 - ring) * 0.28, math.cos(a) * ring))
        for v, h in sorted(clumps, reverse=True):  # from the near edge up to the top
            k = float(np.clip(0.86 - v * 0.34 - h * 0.12, 0.5, 1.12))
            self.leaves(x + h * r, y + v * r * 0.86, r * 0.42, [np.minimum(255, c * k) for c in cols], dark)

    def oak(self, x, foot):
        r = int(self.rng.integers(17, 30))
        self.bole(x, foot, 20, int(self.rng.integers(4, 6)))
        self.crown(x, foot - 14 - int(r * 0.8), r, ramp(self.wood["crown"][0]))

    def birch(self, x, foot):
        r = int(self.rng.integers(13, 23))
        for dx in ((-4, 4) if self.rng.random() < 0.4 else (0,)):
            self.bole(x + dx, foot - abs(dx) // 3, 26, 2, True)
        self.crown(x, foot - 20 - int(r * 0.8), r, ramp(self.wood["crown"][int(self.rng.integers(0, len(self.wood["crown"])))]))

    def fir(self, x, foot):
        """Skirts of boughs one over the other, each a cone seen from above, with snow lying on it."""
        green, white = ramp(self.wood["crown"][0]), ramp(self.wood["crown"][1])
        high = int(self.rng.integers(44, 74))
        self.bole(x, foot, 9, 2)
        n = int(self.rng.integers(5, 7))
        for i in range(n):
            wide = high * 0.4 * (1.0 - i / (n + 0.4)) + 2.0
            low = foot - 9 - i * (high - 14) / n
            tall = high / n * 1.55
            ends = self.rng.normal(0, 0.9, 80)
            for dx in range(-int(wide), int(wide) + 1):
                t = dx / wide
                bottom = low + math.sqrt(max(0.0, 1 - t * t)) * wide * 0.36 + ends[(dx + 40) // 2] + (1.5 if dx % 4 == 0 else 0)
                upper = low - (1 - abs(t)) * tall
                for y in range(int(upper), int(bottom) + 1):
                    v = (y - upper) / max(1.0, bottom - upper)
                    side = t + self.rng.normal(0, 0.1)
                    if v > 0.86:
                        c = green[0]
                    elif v < 0.4 - 0.25 * t + 0.16 * math.sin(dx * 1.7 + i * 2.1) or v < 0.72 and self.rng.random() < 0.1:
                        c = white[2 if side < -0.1 else 1 if side < 0.45 else 0]
                    else:
                        c = green[3 if side < -0.35 else 2 if side < 0.3 else 1]
                    self.rect(x + dx, y, 1, 1, c)
                self.rect(x + dx, int(bottom) + 1, 1, 1, green[0] * 0.5)

    def around(self):
        """What closes the clearing in: bushes and boulders at its edge, and the wood behind them on every side. Whatever
        stands farther south is in front."""
        trees = [self.piece(getattr(self, self.wood["tree"])) for q in range(14)]
        tall, half = max(t[3] for t in trees), max(max(t[2], t[0].shape[1] - t[2]) for t in trees)
        things = []  # foot, x, what paints it
        shadow = lambda x, foot: [self.disc(x + 6, foot + 1, q, rgb("000000"), 0.25) for q in (17, 12)]
        gap_x, gap_y = GAP
        wood = self.wild.integers((-12, -8, 0, 0), (13, 9, 10, len(trees)), (TREES[1], TREES[0], 4))
        off = lambda x, foot: math.hypot(max(0, self.x0 - half - x, x - self.x1 - half), max(0, self.y0 - 4 - foot, foot - tall - self.y1))
        deep = lambda x, foot: off(x, foot) > 145  # no tree that is nearer reaches the end of the picture
        for row, foot in enumerate(range(6, self.h + tall, gap_y)):
            for x in range(-10 + row % 2 * gap_x // 2, self.w + 20, gap_x):
                far = deep(x, foot)
                px, py = x + int(self.rng.integers(-12, 13)), foot + int(self.rng.integers(-8, 9))
                if self.rng.random() < 0.1:
                    continue
                if py > self.y0 - 4 and py - tall < self.y1 + 3 and self.x0 - half - 3 < px < self.x1 + half + 3:
                    continue
                k = max(SHADE, round((0.95 - off(px, py) / 190.0) * 12) / 12)  # few steps, for the palette
                t = trees[int(self.rng.integers(0, len(trees)))]
                if far:
                    continue
                things.append((py, px, lambda x, y, t=t, k=k: self.stand(t, x, y, k)))
                shadow(px, py)
        beyond = []  # the wood alone, as if there were no clearing
        for row in range(-2, (self.h + tall) // gap_y + 2):
            for col in range(-2, self.w // gap_x + 3):
                x, foot = -10 + row % 2 * gap_x // 2 + col * gap_x, 6 + row * gap_y
                dx, dy, grows, t = (int(q) for q in wood[row % TREES[1], col % TREES[0]])
                if grows:
                    tree = (foot + dy, x + dx, lambda x, y, t=trees[t]: self.stand(t, x, y, SHADE))
                    beyond.append(tree)
                    if deep(x, foot):
                        things.append(tree)
                        shadow(x + dx, foot + dy)
        self.img, land = self.far, self.img
        for foot, x, paint in beyond:
            shadow(x, foot)
        for foot, x, paint in sorted(beyond, key=lambda t: (t[0], t[1])):
            paint(x, foot)
        self.img = land
        bush = lambda r, k, b: lambda x, y: self.bush(x, y - r * 0.6, r, k, b)
        for x in range(self.x0 - 14, self.x1 + 20, 15):
            for y, k in ((self.y0 - 1, 0.95), (self.y1 + 13, 0.9)):
                if self.rng.random() < 0.82:
                    things.append((y + int(self.rng.integers(-3, 3)), x + int(self.rng.integers(-6, 7)), bush(int(self.rng.integers(6, 12)), k, self.rng.random() < 0.2)))
        for y in range(self.y0 + 4, self.y1 + 12, 11):
            for x in (self.x0 - 9, self.x1 + 9):
                if self.rng.random() < 0.75:
                    things.append((y, x + int(self.rng.integers(-4, 5)), bush(int(self.rng.integers(7, 12)), 0.9, self.rng.random() < 0.2)))
                else:
                    things.append((y, x, lambda x, y, r=int(self.rng.integers(6, 10)): self.stone(x, y - r, r)))
        for x in (self.x0 + 100, self.x1 - 150, self.x0 + 410):
            things.append((self.y0 + 1, x, lambda x, y: (self.stone(x, y - 6, 9), self.stone(x + 12, y - 2, 5))))
        for k, a in ((6, 0.26), (14, 0.15), (26, 0.1)):  # the shade of the trees on the south edge of the wood
            self.tint(self.floor & (self.yy - self.y0 < k + self.noise(9) * 5), rgb("000000"), a)
        for foot, x, paint in sorted(things, key=lambda t: (t[0], t[1])):
            paint(x, foot)
        for x in (self.x0 + 8, self.x1 - 8):  # nobody walks on the corner cells
            self.stone(x, self.y0 + 9, 9)
            self.stone(x, self.y1 - 9, 9)

    def paint(self):
        steps = {
            "nave": ("hull", "plates", "nave", "inlay", "wall", "sides", "shades"),
        }
        for step in ("clearing", "around") if self.wood else steps[self.name]:
            getattr(self, step)()
        # Both in one, so that they get the same colours.
        w, h = (TREES[0] * GAP[0], TREES[1] * GAP[1]) if self.wood else (HULL[0] * N, HULL[1] * N)
        out = np.clip(np.round(np.concatenate((self.img, self.far))), 0, 255).astype(np.uint8)
        out = Image.fromarray(out).quantize(256, dither=Image.Dither.NONE)
        path = os.path.join(ROOT, "art", "rich", "maps", "arena_%s%s.png")
        out.crop((0, 0, self.w, self.h)).save(path % (self.name, ""), optimize=True)
        out.crop((0, self.h, w, self.h + h)).save(path % (self.name, "_far"), optimize=True)


def cells():
    """The ground of all: every cell but the four corners."""
    rows = ["".join("0" if 1 <= x <= W - 2 and 1 <= y <= H - 2 and not (x in (1, W - 2) and y in (1, H - 2)) else "#" for x in range(W)) for y in range(H)]
    with open(os.path.join(ROOT, "data", "missions", "maps", "arena.json"), "w") as f:
        f.write('{\n"note": "written by tools/maps/arenas.py: change that and run it",\n"size": [%d, %d], "pad": %d, "front": %d,\n"ground": [\n%s\n]\n}\n' % (W, H, PAD, FRONT, ",\n".join('"%s"' % r for r in rows)))


if __name__ == "__main__":
    cells()
    for name in sys.argv[1:] or THEMES:
        Arena(name).paint()
        print(name)
