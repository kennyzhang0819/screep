"""A sandbank at low tide, and the sea with its rocks on every side. See tools/maps/relief.py."""
import math
import numpy as np
from scipy import ndimage as ndi
import relief as R
from relief import rgb, ramp, mix

FLOOR = ramp("2a2d2c 323533 3a3c38 43443e")
SAND = ramp("43433a 524f42 615b48 73694f")
SEA = ramp("0a2530 0d313c 124350 1a5b66 27777c 3f9a94 6cbfae")
STAR = ramp("a07a55 e2bd88")
IRON = ramp("20272a 2f3638 414a4a 525c5a 646e69 5a4638")
FOAM = ramp("7fb8b0 b9ded2 eef9f0")
SKERRIES = ((0.09, -58, 15), (0.14, -80, 9), (0.71, -62, 12), (0.9, -66, 16))  # rocks near by: how far along, how far out, how wide
ROCK = ramp("0e1417 1a2327 283438 3a484a 52625f 74857a")


def place(a, along):
    return int(a.x0 + (a.x1 - a.x0) * along)


def ground(a, far, spots):
    f = R.Field(a, far)
    n, m, fine = f.noise("shoal", 60), f.noise("swell", 22), f.noise("fine", 5)
    crag, own, spot = R.cells(a, "crags", spots)
    pick = f.middle((crag, own, spot))
    crag, own = crag[f.at], own[f.at]
    tall = np.random.default_rng(3).random(len(spots))
    # Rocks stand where the sea floor is high.
    peak = f.noise("peak", 26) * 1.0 + n * 0.5
    rocky = np.where(f.wild > 0.45, peak - 1.75 + (f.wild - 1) * 0.6, -1)
    z = np.where(rocky > 0, np.round((8 + rocky[pick] * 24 + tall[crag] * 14) / 4) * 4, 0)
    if not far:
        for along, up, wide in SKERRIES:
            d = np.hypot((f.xx - place(a, along)) / 1.5, f.yy - a.y0 - up)[pick] / wide
            z = np.where(d < 1, np.round((4 + (1 - d) * wide + tall[crag] * 7) / 3) * 3, z)
        z = f.clear(z, 20)
    f.look(z)
    wet = R.spread(z > 0)
    depth = 1.9 - n * 1.1 + m * 0.35
    if not far:
        shore = (f.out - np.maximum(0, f.within) + np.clip(m * 9 + n * 7, -14, 8) - 14) / 26.0
        depth = np.minimum(shore, 3.0) * (1 - f.wild) + depth * f.wild
    else:
        shore = np.full(z.shape, 9.0)
    b, d = f.of(fine), f.of(depth)
    sea = R.step(4.4 - d * 1.35 + b * 0.22, SEA)
    # Swell: short crests that lie across the wind.
    phase = (f.yy + n * 26 + m * 7 + np.sin(f.xx * math.tau * 20 / R.PW + n * 3) * 1.6) % (R.PH / 64)
    crest = (phase < 1.2) & (f.noise("gust", 9, 2.6) > 0.35)
    under = (phase >= 1.2) & (phase < 3) & (f.noise("gust", 9, 2.6) > 0.35)
    mix(sea, f.of(crest), FOAM[0], 0.32)
    mix(sea, f.of(under), SEA[0], 0.25)
    # Foam round what sticks out, and lines of surf along the bank.
    ring = f.of(wet)
    ring = ring + b * 1.4 + f.of(m) * 1.5
    mix(sea, ring < 9, SEA[5], 0.35)
    mix(sea, (ring < 3.4) | ((ring > 6.4) & (ring < 7.6)), FOAM[0], 0.75)
    grit = f.of(f.noise("grit", 1.1))
    blown = np.sin((f.yy[R.M:-R.M, R.M:-R.M] + f.of(n) * 8 + f.of(m) * 10) / 1.7) > 0.86
    sand = R.step(1.5 + b * 0.25 + f.of(m) * 0.45 + (blown & (b > -0.3)) * 0.7 - (grit < -1.9) * 1.2 + (grit > 2.3) * 1.4, SAND)
    s = f.of(shore) + b * 0.03
    img = np.where((s < 0)[..., None], sand, sea)
    if not far:
        mix(img, (s > -0.28) & (s < 0), SAND[0] * 0.75, 0.6)
        lace = f.of(f.noise("lace", 3))
        mix(img, (s >= 0) & (s < 0.13), FOAM[1], 0.9)
        mix(img, (s >= 0.13) & (s < 0.5) & (lace > 0.9), FOAM[0], 0.7)
        for at, a_ in ((0.95, 0.6), (1.75, 0.35)):
            mix(img, (np.abs(s + f.of(m) * 0.1 - at) < 0.05 + 0.03 * lace) & (lace > -0.5), FOAM[0], a_)
    top = R.step(2.0 + b * 0.6 + f.of(z) / 40.0 + (f.of(tall[crag]) - 0.5), ROCK)
    top = np.where((f.of(own) < 0.9)[..., None], ROCK[1], top)
    side = R.step(1.9 - f.turn * 1.4 + b * 0.5, ROCK)
    side = np.where((f.rise < 5)[..., None], ramp("2c4a2e 3d6238")[(f.rise < 3).astype(int)], side)
    img = np.where(f.face[..., None], side, np.where((f.of(z) > 0)[..., None], top, img))
    mix(img, f.lip, rgb("b8cabb"), 0.4)
    mix(img, f.edge, rgb("04090c"), 0.6)
    mix(img, f.of(f.shadow(z, 40, 1.0)) & ~f.face, rgb("03121a"), 0.45)
    return f, img


def paint(a):
    a.keep = np.concatenate((STAR, IRON))
    spots = R.strewn(a.wild, 66, 54, 0.45)
    out = []
    for far in (True, False):
        f, img = ground(a, far, spots)
        shown = R.lit(img, f.of(f.light(0.36)), a.void)
        if not far:
            floor(a, f, shown)
        out.append(shown)
    a.far, a.img = out


def boulder(rng, wide):
    """A rock worn round by the sea."""
    c = R.Card(wide * 2 + 8, wide * 2 + 8)
    x, y, lump = c.w // 2, c.h // 2, R.fuzz(rng, wide * 2 + 8, wide * 2 + 8, 2.0)
    d = np.hypot((c.xx - x) / 1.15, c.yy - y) + lump * 0.8
    c.fill(d < wide, R.step(2.9 - (c.xx - x) / wide * 0.9 - (c.yy - y) / wide * 1.7 + lump * 0.35, ROCK))
    c.fill((d < wide) & (c.yy > y + wide * 0.6), rgb("2c4a2e"), 0.6)
    c.rim(rgb("0a1012"))
    return c.cut(x, y + wide - 2)


def floor(a, f, img):
    b, n, m = f.of(f.noise("fine", 5)), f.of(f.noise("swell", 22)), f.of(f.noise("shoal", 60))
    near = f.within[R.M:-R.M, R.M:-R.M]
    wave = (a.yy + n * 7 + m * 12 + np.sin(a.xx / 11.0 + n) * 1.5) % 7
    col = R.step(1.4 + n * 0.45 + np.where(wave < 1, 0.8, np.where(wave > 5.4, -0.7, 0)) * (b > -0.6), FLOOR)
    rim = np.maximum(26 - near + n * 15 + b * 2.5, 10 - near + b)  # the edge is dry all round
    col = np.where((rim > 0)[..., None], img, np.where((rim > -5)[..., None], SAND[0] * 0.72, col))
    # Pools the tide has left, never far into the floor.
    pool = f.of(f.noise("pools", 15, 1.7)) + b * 0.1 - 1.3 - np.maximum(0, near - 30) * 0.06 - np.maximum(0, 28 - near) * 0.03 - np.maximum(0, 14 - near) * 0.2
    pool -= np.clip(1.3 - np.abs(np.abs(a.xx - a.cx) - (a.cx - a.front)) / 30, 0, 1)  # and not where the lines are
    deep = R.step(0.6 + pool * 3.4 + b * 0.2, ramp("2a555a 21464d 1b3a42 172f36"))
    col = np.where((pool > -0.12)[..., None], SAND[0] * 0.6, col)
    col = np.where((pool > 0)[..., None], deep, col)
    col = np.where(((pool > 0) & (np.roll(pool, 1, 0) <= 0))[..., None], rgb("12262b"), col)
    col = np.where(((pool > 0) & (np.roll(pool, -1, 0) <= 0))[..., None], rgb("5f8d88"), col)
    col = np.where(((pool > 0.08) & (wave < 0.8) & (b > 0.5))[..., None], rgb("5b9a96"), col)
    img[a.floor] = col[a.floor]
    heart(a, img, b)
    for x, y in R.corners(a):
        R.stand(f, img, boulder(a.rng, 8), x, y + 7, 0.95, 0, a.void)
    for x in a.both(a.front):
        for y in range(a.y0 + 14, a.y1 - 6, 14):
            px = x + int(a.rng.integers(-2, 3))
            if math.hypot(px - a.cx, y - a.cy) >= 62:
                star(img, px, y)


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
