"""A sandbank at low tide, and the sea with its rocks on every side. See tools/maps/relief.py. The sea itself is left open in
the picture: view/shaders/sea.gdshader draws it by arena_strand_sea.png, which this writes."""
import math, os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
import relief as R
from relief import rgb, ramp, mix

FLOOR = ramp("2a2d2c 323533 3a3c38 43443e")
SAND = ramp("43433a 524f42 615b48 73694f")
SEAM = rgb("33342f")
STAR = ramp("a07a55 e2bd88")
IRON = ramp("20272a 2f3638 414a4a 525c5a 646e69 5a4638")
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
EDGE = 36  # art pixels from the floor to the water at rest
EBB = 5  # and to where the sand goes on under it; it never draws back so far
SEA = 4  # art pixels to a pixel of arena_strand_sea.png
REST = 32  # what stands there for the water's edge in it: more is that many art pixels out into the sea, less up the sand
SKERRIES = ((0.1, -92, 15), (0.15, -112, 9), (0.72, -96, 12), (0.91, -90, 15), (-0.115, 90, 13), (-0.13, 250, 9), (1.11, 170, 14), (0.34, 520, 12), (0.4, 534, 7), (0.83, 526, 13))  # rocks near by: how far along, how far down from the floor's upper edge, how wide
PALE = ramp("1a2224 333d3e 4c5653 687069 858a7e")
WEED = rgb("2c4a2e")
REED = ramp("131c18 24332a 38493a 52624b 6f7c5f")
ROCK = ramp("0e1417 1a2327 283438 3a484a 52625f 74857a")


def place(a, along):
    return int(a.x0 + (a.x1 - a.x0) * along)


def ground(a, spots):
    f = R.Field(a)
    n, m, fine = f.noise("shoal", 60), f.noise("swell", 22), f.noise("fine", 5)
    crag, own, spot = R.cells(a, "crags", spots)
    pick = f.middle((crag, own, spot))
    crag, own = crag[f.at], own[f.at]
    tall = np.random.default_rng(3).random(len(spots))
    # Rocks stand where the sea floor is high.
    peak = f.noise("peak", 26) * 1.0 + n * 0.5
    wild = f.wild[pick]
    rocky = np.where(wild > 0.45, peak[pick] - 1.75 + (wild - 1) * 0.6, -1)
    z = np.where(rocky > 0, np.round((8 + rocky * 24 + tall[crag] * 14) / 4) * 4, 0)
    for along, down, wide in SKERRIES:
        d = np.hypot((f.xx - place(a, along)) / 1.5, f.yy - a.y0 - down)[pick] / wide
        z = np.where(d < 1, np.round((4 + (1 - d) * wide + tall[crag] * 7) / 3) * 3, z)
    z = f.clear(z, 44)
    f.look(z)
    b = f.of(fine)
    # How far the water's edge is, a little uneven, and the rocks have one of their own.
    shore = f.out - np.maximum(0, f.within) - EDGE + n * 2.2 + m * 1.4
    wet = R.spread(z > 0)
    sea(a, f, shore, wet, n, m)
    grit = f.of(f.noise("grit", 1.1))
    blown = np.sin((f.yy[R.M:-R.M, R.M:-R.M] + f.of(n) * 8 + f.of(m) * 10) / 1.7) > 0.86
    sand = R.step(1.5 + b * 0.25 + f.of(m) * 0.45 + (blown & (b > -0.3)) * 0.7 - (grit < -1.9) * 1.2 + (grit > 2.3) * 1.4, SAND)
    top = R.step(2.0 + b * 0.6 + f.of(z) / 40.0 + (f.of(tall[crag]) - 0.5), ROCK)
    top = np.where((f.of(own) < 0.9)[..., None], ROCK[1], top)
    side = R.step(1.9 - f.turn * 1.4 + b * 0.5, ROCK)
    side = np.where((f.rise < 5)[..., None], ramp("2c4a2e 3d6238")[(f.rise < 3).astype(int)], side)
    img = np.where(f.face[..., None], side, np.where((f.of(z) > 0)[..., None], top, sand))
    mix(img, f.lip, rgb("b8cabb"), 0.4)
    mix(img, f.edge, rgb("04090c"), 0.6)
    a.clear = (f.of(shore) > EBB) & ~f.face & (f.of(z) <= 0)
    return f, img


def sea(a, f, shore, rocks, n, m):
    """Writes what the water goes by, a pixel for SEA by SEA: how far it is to the shore, how far to a rock, how deep it is
    and how the swell bends."""
    here = lambda v: v[R.M:-R.M, R.M:-R.M]
    deep = (1.9 - n * 0.8 + m * 0.3) * f.wild + np.clip(shore / 34.0, 0, 2.6) * (1 - f.wild)
    lots = [here(shore) + REST, here(rocks) * 8, here(deep) * 64 + 32, here(n) * 26 + here(m) * 5 + 128]
    small = [v.reshape(a.h // SEA, SEA, a.w // SEA, SEA).mean((1, 3)) for v in lots]
    out = np.clip(np.round(np.stack(small, 2)), 0, 255).astype(np.uint8)
    out[..., 2:] &= 0xFC  # these may be rough, and make a smaller file
    side = np.concatenate((out[..., :2], out[..., 2:]), 1)
    Image.fromarray(np.dstack((side, np.zeros(side.shape[:2], np.uint8)))).save(os.path.join(ROOT, "art", "rich", "maps", "arena_strand_sea.png"), optimize=True)


def paint(a):
    a.keep = np.concatenate((STAR, IRON))
    spots = R.strewn(a.wild, 66, 54, 0.45)
    f, img = ground(a, spots)
    light = f.light(0.36)
    shown = R.lit(img, f.of(light), a.void)
    floor(a, f, shown)
    lump = lambda r: (R.tussock(a.rng, r, REED), 1.6) if a.rng.random() < 0.45 else (R.boulder(a.rng, r, ROCK if a.rng.random() < 0.75 else PALE, WEED), 0)
    near = R.border(a, lump) + [(x, y + 8, R.boulder(a.rng, 9, PALE), 0) for x, y in R.corners(a)]
    R.put(a, f, shown, light, [], near)
    a.img = shown


def floor(a, f, img):
    b, n, m = f.of(f.noise("fine", 5)), f.of(f.noise("swell", 22)), f.of(f.noise("shoal", 60))
    near = f.within[R.M:-R.M, R.M:-R.M]
    wave = (a.yy + n * 7 + m * 12 + np.sin(a.xx / 11.0 + n) * 1.5) % 7
    col = R.step(1.4 + n * 0.45 + np.where(wave < 1, 0.8, np.where(wave > 5.4, -0.7, 0)) * (b > -0.6), FLOOR)
    R.creep(a, f, img, col, img, SEAM)
    # A few pools the tide has left.
    pool = f.of(f.noise("pools", 13, 1.6)) + b * 0.1 - 2.0 - np.maximum(0, np.abs(near - 34) - 14) * 0.08
    pool -= np.clip(1.6 - np.abs(np.abs(a.xx - a.cx) - (a.cx - a.front)) / 24, 0, 1) + (np.hypot(a.xx - a.cx, a.yy - a.cy) < 90)
    deep = R.step(0.6 + pool * 3.4 + b * 0.2, ramp("2a555a 21464d 1b3a42 172f36"))
    for on, c in ((pool > -0.12, SEAM), (pool > 0, deep), ((pool > 0) & (np.roll(pool, 1, 0) <= 0), rgb("12262b")), ((pool > 0) & (np.roll(pool, -1, 0) <= 0), rgb("5f8d88"))):
        img[:] = np.where((on & a.floor)[..., None], c, img)
    heart(a, img, b)
    R.lines(a, lambda x, y: star(img, x, y))


def star(img, x, y):
    """A starfish."""
    img[y + 2, x - 3:x + 4] *= 0.6
    for r, row in enumerate(("...o...", "...O...", "ooOOOoo", ".oOoOo.", "..OOO..", ".oo.oo.", ".o...o.")):
        for q, ch in enumerate(row):
            if ch != ".":
                img[y - 4 + r, x - 3 + q] = STAR[int(ch == "O")]


def heart(a, img, b):
    """An anchor, half sunk in the wet sand."""
    dx, dy = np.abs(a.xx - a.cx).astype(float), (a.yy - a.cy).astype(float)
    ring = np.abs(np.hypot(dx, dy + 40) - 8)
    arc = np.abs(np.hypot(dx, dy + 8) - 46)
    fluke = (dy > 8) & (dy < 34) & (dx > 28) & (np.abs(dx - 44 + (dy - 8) * 0.1) < (34 - dy) * 0.62) & (dx < 54)
    parts = (dx < 4.5) & (dy > -32) & (dy < 42) | (arc < 4.5 + (dy - 10) * 0.05) & (dy > 6) | (ring < 2.6) | (np.abs(dy + 22) < 4) & (dx < 27) | (np.hypot(dx - 28, dy + 22) < 5) | fluke
    depth = ndi.distance_transform_edt(parts)
    pool = np.hypot(dx, dy) + b * 2 + 3 * np.sin(np.arctan2(dy, a.xx - a.cx) * 5)
    mix(img, pool < 55, rgb("232827"), 0.85)
    mix(img, pool < 52, rgb("23292a"), 0.85)
    mix(img, (pool < 52) & (pool > 50.5), rgb("394343"), 0.7)
    mix(img, ndi.binary_dilation(parts, iterations=2), rgb("0e1719"), 0.8)
    slope = np.gradient(ndi.gaussian_filter(depth, 1))
    lit = -(slope[0] + slope[1]) * 1.1
    img[:] = np.where(parts[..., None], R.step(1.7 - lit * -1.0 + b * 0.3, IRON[:5]), img)
    mix(img, parts & (b > 1.3), IRON[-1], 1.0)
