"""Ground with heights for the arenas, seen from above and from the south: cliffs show their south side and hide what is
north of them. All that is far from the land is a function of one tile of PW by PH art pixels, so that it repeats.
Used by tools/maps/arena_<name>.py; an arena `a` is an Arena of tools/maps/arenas.py.
"""
import math
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi
from scipy.spatial import cKDTree

PW, PH = 1128, 800  # as TREES times GAP in arenas.py
M = 160  # art pixels of ground reckoned beyond every side of a picture
KEEP = 150  # art pixels from the land where the repeating ground takes over altogether


def rgb(s):
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], float)


def ramp(s):
    return np.array([rgb(c) for c in s.split()])


class Field:
    """One picture's ground: the land and what is round it, or (`far`) the tile alone."""

    def __init__(self, a, far):
        self.a, self.far = a, far
        self.h, self.w = (PH, PW) if far else (a.h, a.w)
        self.yy, self.xx = np.mgrid[-M:self.h + M, -M:self.w + M]
        self.at = (self.yy % PH, self.xx % PW)
        # Art pixels out of the floor: beside, above and below it; and into it, for the floor itself.
        big = np.full(self.yy.shape, 9999.0)
        self.left, self.up = (big, big) if far else ((a.x0 - self.xx).astype(float), (a.y0 - self.yy).astype(float))
        self.right, self.down = (big, big) if far else ((self.xx - a.x1 + 1).astype(float), (self.yy - a.y1 + 1).astype(float))
        side, along = np.maximum(self.left, self.right), np.maximum(self.up, self.down)
        self.out = np.hypot(np.maximum(0, side), np.maximum(0, along))
        self.within = -np.maximum(side, along)
        self.wild = np.clip((self.out - 40) / (KEEP - 40), 0, 1)  # 0 at the land, 1 where the tile is alone
        self.wild = self.wild * self.wild * (3 - 2 * self.wild)

    def noise(self, name, size, wide=1.0):
        """Soft hills of the tile, about `size` art pixels wide: the same in both pictures."""
        kept = self.a.__dict__.setdefault("hills", {})
        if name not in kept:
            n = ndi.gaussian_filter(self.a.wild.standard_normal((PH, PW)), (size, size * wide), mode="wrap")
            kept[name] = n / n.std()
        return kept[name][self.at]

    def light(self, least=0.3, near=0.95, steps=20):
        k = np.clip(near - self.out / 190.0 * (near - least) / 0.65, least, 1)
        return np.where(self.within > 0, 1.0, np.round(k * steps) / steps)

    def shadow(self, z, long=48, fall=1.0):
        """Where something to the north-west keeps the light off."""
        dark = np.zeros(z.shape, bool)
        for k in range(2, long, 2):
            dark |= np.roll(z, (k // 2, k), (0, 1)) > z + k * fall + 1
        return dark

    def clear(self, z, from_, pick=slice(None)):
        """Keeps what stands south of the floor from hiding it: there the ground is at most as high as it is far off. `pick` is `middle` of cells that shall stay whole."""
        if self.far:
            return z
        beside = np.clip((np.maximum(self.left, self.right)[pick] - 26) / 24, 0, 1) * 200
        return np.where(self.down[pick] > 0, np.minimum(z, np.maximum(0, self.down[pick] - from_) + beside), z)

    def look(self, z):
        """Which row of ground every art pixel of the picture shows. `rise` is how high above 0 that point is, `face` says it is on a steep side."""
        z = np.round(z).astype(np.int16)
        low, high = int(z.min()), int(z.max())
        self.z = z
        # Reckoned a little beyond the picture, so that its edge fits what goes on there.
        e = 3
        part = z[:, M - e:e - M]
        rise = np.full((self.h + 2 * e, self.w + 2 * e), low, np.int16)
        for d in range(low + 1, high + 1):
            rise[part[M - e + d:M + e + d + self.h] >= d] = d
        rows, cols = np.mgrid[-e:self.h + e, -e:self.w + e]
        row, col = rows + rise + M, cols + M
        top, fall = z[row, col], (z - np.roll(z, -1, 0))[row, col]
        slope = (top > rise) & (fall < 3)  # a gentle one, which shows what lies on it
        face = (top > rise) & ~slope
        here = lambda v: v[e:-e, e:-e]
        self.rise, self.row, self.col, self.top, self.slope, self.face = (here(v) for v in (rise, row, col, top, slope, face))
        self.turn = here(np.clip((np.roll(row, -2, 1) - np.roll(row, 2, 1)) / 4.0, -1, 1))  # a side toward the light, on the left, or away from it
        self.lip, self.foot = here(~face & np.roll(face, -1, 0)), here(~face & np.roll(face, 1, 0))
        self.edge = here(row - np.roll(row, 1, 0) > 3)  # the upper end of something in front
        return self

    def middle(self, cell):
        """For fields that shall have one value in all of a cell (of `cells`): where its middle is."""
        ids, _, spots = cell
        ids = ids[self.at]
        y = self.yy + (spots[:, 1][ids] - self.at[0] + PH / 2) % PH - PH / 2 + M
        x = self.xx + (spots[:, 0][ids] - self.at[1] + PW / 2) % PW - PW / 2 + M
        return np.clip(np.round(y), 0, self.yy.shape[0] - 1).astype(int), np.clip(np.round(x), 0, self.yy.shape[1] - 1).astype(int)

    def of(self, what):
        """A field of the ground as the picture shows it."""
        return what[self.row, self.col]


def step(i, cols):
    """Colours by a number that may lie between two of them; the nearest is taken, as on hand-made pixels."""
    return cols[np.clip(np.round(i), 0, len(cols) - 1).astype(int)]


def mix(img, mask, col, a):
    img[mask] = img[mask] * (1 - a) + np.asarray(col) * a


def lit(img, k, void):
    return void + (img - void) * k[..., None]


# --- things cut out of card: (colours, where they are, foot x, foot y), as Arena.piece gives them ---

class Card:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.img = np.zeros((h, w, 3))
        self.there = np.zeros((h, w), bool)
        self.yy, self.xx = np.mgrid[0:h, 0:w]

    def poly(self, pts, col, a=1.0):
        im = Image.new("1", (self.w, self.h))
        ImageDraw.Draw(im).polygon([(round(x), round(y)) for x, y in pts], fill=1, outline=1)
        return self.fill(np.array(im), col, a)

    def line(self, pts, col, wide=1, a=1.0):
        im = Image.new("1", (self.w, self.h))
        ImageDraw.Draw(im).line([(round(x), round(y)) for x, y in pts], fill=1, width=wide)
        return self.fill(np.array(im), col, a)

    def fill(self, m, col, a=1.0):
        col = np.asarray(col, float)
        self.img[m] = self.img[m] * (1 - a) + (col[m] if col.ndim == 3 else col) * a
        self.there |= m
        return m

    def rim(self, col):
        edge = ndi.binary_dilation(self.there) & ~self.there
        self.fill(edge, col)

    def cut(self, fx, fy):
        return self.img, self.there, fx, fy


def beyond(a, things):
    """Things of the tile, (x, foot, card), at every place where they are seen in the tile and in the picture of the land: two lists."""
    tile, near = [], []
    for x, foot, card in things:
        x, foot = int(x) % PW, int(foot) % PH
        for i in (-1, 0, 1, 2):
            for j in (-1, 0, 1, 2):
                px, py = x + i * PW, foot + j * PH
                if i < 2 and j < 2:
                    tile.append((px, py, card))
                near.append((px, py, card))
    return tile, near


def spread(m):
    """How far every art pixel is from the nearest of `m`."""
    return ndi.distance_transform_edt(~m)


def fuzz(rng, h, w, size=2.2):
    n = ndi.gaussian_filter(rng.standard_normal((h, w)), size, mode="wrap")
    return n / n.std()


def grown(m, by=1):
    return ndi.binary_dilation(m, np.ones((3, 3)), by)


def corners(a):
    """The four cells of the floor nobody walks on: the middle of each."""
    return [(x, y) for y in (a.y0 + 8, a.y1 - 8) for x in (a.x0 + 8, a.x1 - 8)]


def off(a, x, y):
    return math.hypot(max(0, a.x0 - x, x - a.x1), max(0, a.y0 - y, y - a.y1))


def cells(a, name, spots):
    """Cracks the tile into cells round `spots` (x, y): for every art pixel which one it is in, and how far it is to the crack."""
    kept = a.__dict__.setdefault("hills", {})
    if name not in kept:
        spots = np.asarray(spots, float) % (PW, PH)
        yy, xx = np.mgrid[0:PH, 0:PW]
        d, i = cKDTree(spots, boxsize=(PW, PH)).query(np.stack((xx.ravel(), yy.ravel()), 1) + 0.5, k=2)
        mid = spots[i[:, 0]] - spots[i[:, 1]]
        mid = np.hypot(*(np.mod(mid + (PW / 2, PH / 2), (PW, PH)) - (PW / 2, PH / 2)).T)
        kept[name] = i[:, 0].reshape(PH, PW), ((d[:, 1] ** 2 - d[:, 0] ** 2) / (2 * mid)).reshape(PH, PW), spots
    return kept[name]


def strewn(rng, across, down, wild=0.35):
    """Spots about evenly over the tile, every other row set off by half."""
    gx, gy = PW / across, PH / down
    return [((c + 0.5 * (r % 2) + rng.uniform(-wild, wild)) * gx, (r + rng.uniform(-wild, wild)) * gy) for r in range(down) for c in range(across)]


def stand(f, img, card, x, foot, k=1.0, z=0, void=None, shade=True):
    """Puts a card on the ground, behind whatever is higher and farther south."""
    cols, there, fx, fy = card
    if shade:
        half = there.shape[1] * 0.42
        x0, x1, y0, y1 = max(0, int(x - half)), min(f.w, int(x + half + 6)), max(0, int(foot - z - half * 0.3)), min(f.h, int(foot - z + half * 0.3))
        if x0 < x1 and y0 < y1:
            yy, xx = np.mgrid[y0:y1, x0:x1]
            m = ((xx - x - 3) / half) ** 2 + ((yy - foot + z) / (half * 0.3)) ** 2 < 1
            m &= f.row[y0:y1, x0:x1] - M <= foot + half * 0.3
            img[y0:y1, x0:x1][m] *= 0.55
    x, y = int(x) - fx, int(foot - z) - fy
    a, b = max(0, -y), max(0, -x)
    part = img[max(0, y):max(0, y + there.shape[0]), max(0, x):max(0, x + there.shape[1])]
    if not part.size:
        return
    cut = (slice(a, a + part.shape[0]), slice(b, b + part.shape[1]))
    m = there[cut] & (f.row[max(0, y):max(0, y) + part.shape[0], max(0, x):max(0, x) + part.shape[1]] - M <= foot + 2)
    part[m] = void + (cols[cut][m] - void) * k
