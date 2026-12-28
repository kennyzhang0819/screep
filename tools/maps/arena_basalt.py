"""A shelf of cooled lava between basalt columns: they stand up behind it like the pipes of an organ and go down before it
into a lake that still glows. See tools/maps/relief.py.
"""
import math
import numpy as np
import relief as R
from relief import rgb, ramp, mix

FLOOR = ramp("252225 2c292b 322e30 393437")
TOPS = ramp("1b181a 262226 332e32 423c40 544c4f 6a6062")
SIDES = ramp("0b090b 151215 201c20 2e292d 3f383c 564c4e")
FIRE = ramp("1b1012 34130f 6a1d11 a8321a dd5a1c f59a35 ffd980")
BRIM = ramp("6b551f 94782a b89a34 d8bf4a f2e07a")
ACROSS, DOWN = 47, 40


def ground(a, far, spots):
    f = R.Field(a, far)
    cell = R.cells(a, "columns", spots)
    pick, gap = f.middle(cell), cell[1][f.at]  # a column is of one height
    own = np.random.default_rng(5).random(len(spots))[cell[0][f.at]]
    base, lump = f.noise("base", 44), f.noise("lump", 12)
    z = (base * 26 + lump * 7)[pick] + own * 12 - 2
    spring = np.zeros(z.shape, bool)
    if not far:
        up, down, side = f.up[pick], f.down[pick], np.maximum(f.left, f.right)[pick]
        # Behind the floor they stand in groups like the pipes of an organ, the tallest in the middle, and lava falls between two.
        x = np.abs(f.xx[pick] - a.cx)
        apart = (a.x1 - a.x0) / 4.6
        group = np.abs((x + apart / 2) % apart - apart / 2) / (apart / 2)
        high = 34 + 62 * np.clip(1.1 - group, 0, 1) - x / (a.x1 - a.x0) * 36
        north = np.minimum(up * 1.5, high) + (own - 0.5) * 20
        beside = np.clip(side * 0.7, 0, 30) + (own - 0.5) * 24 + lump[pick] * 5
        south = -np.clip(down * 0.9, 0, 60) + (own - 0.5) * 10 + lump[pick] * 3
        t = np.clip((down + 20) / 60, 0, 1)
        near = np.where(up > 0, np.maximum(np.maximum(north, 6), np.where(side > 0, beside, 0)), np.where(side > 0, np.maximum(beside, 5) * (1 - t) + south * t, np.minimum(south, -5)))
        w = f.wild[pick]
        z = near * (1 - w) + z * w
        z = np.where((f.out <= 0) | (f.out[pick] < np.where(down > 0, 14, 5)), 0, z)  # none that the south edge would cut
        spring = (group * apart / 2 > apart / 2 - 14) & (up > 8) & (side <= -30) & (up < 90)
    z = np.round(z / 5) * 5
    molten = z <= -20
    z = np.where(molten, -24, z)
    z = np.where(spring, np.where(f.up[pick] > 34, 40, 0), z)
    z = f.clear(z, 22, pick)
    if not far:
        for x, y in R.corners(a):
            z = np.where((np.abs(f.xx[pick] - x) <= 11) & (np.abs(f.yy[pick] - y) <= 11), 10, z)
    f.look(z)
    b, m = f.of(f.noise("fine", 5)), f.of(own)
    img = R.step(m * 1.9 + f.of(z) / 24.0 + 1.2 + b * 0.25, TOPS)
    g = f.of(gap)
    img = np.where((g < 1.0)[..., None], TOPS[0], np.where((g < 2.2)[..., None], np.minimum(255, img * 1.28), img))
    side = R.step(2.1 - f.turn * 1.8 + (m - 0.5) * 0.9 + (f.rise > 34) * 0.4, SIDES)
    side = np.where(((f.rise + (m * 9).astype(int)) % 13 == 0)[..., None], side * 0.7, side)
    img = np.where(f.face[..., None], side, img)
    img, hot = lava(a, f, img, f.of(molten | spring), b)
    glow = np.clip(1 - (f.rise + 24) / 30.0, 0, 1) * f.face * ~hot
    if not far:
        fall = np.hypot(np.maximum(0, apart / 2 - np.abs((np.abs(a.xx - a.cx) + apart / 2) % apart - apart / 2) - 10), np.maximum(0, a.yy - a.y0) * 1.4)
        glow = np.maximum(glow, np.clip(0.75 - fall / 34, 0, 1) * ((a.yy > a.y0 - 90) & (np.abs(a.xx - a.cx) < (a.x1 - a.x0) / 2 - 10) & ~a.floor & ~hot))
    img = img + (rgb("e0561c") - img) * (np.round(glow * 5) / 5 * 0.6)[..., None]
    mix(img, f.lip & ~hot, rgb("c0b2ac"), 0.35)
    mix(img, f.edge, rgb("060405"), 0.65)
    mix(img, f.foot & ~hot, rgb("060405"), 0.5)
    mix(img, f.of(f.shadow(z, 44, 1.0)) & ~f.face & ~hot, rgb("060405"), 0.45)
    return f, img, hot


def lava(a, f, img, on, b):
    """What still runs: open streams, and plates of crust that part over it. Down a side it falls in strands."""
    pid, crack, _ = R.cells(a, "crust", R.strewn(a.wild, 56, 58, 0.48))
    pid, crack = f.of(pid[f.at]), f.of(crack[f.at])
    heat = f.of(f.noise("heat", 24, 1.6)) + f.of(f.noise("lump", 12)) * 0.35
    plate = 0.6 + (pid * 7 % 5) * 0.2 + np.maximum(0, heat) * 0.9 + (crack > 4) * -0.45
    seam = np.clip(1.0 + heat * 1.3, 0.35, 3.2)
    hot = np.where(crack < seam, 3.7 + np.clip(heat, -1.2, 1.5) * 1.2, np.where(crack < seam + 1.3, 2.4 + np.clip(heat, -1, 1) * 0.8, plate))
    hot = np.where(heat > 1.6, 4.2 + b * 0.5, hot)
    strand = f.of(f.noise("strand", 1.4)) * 0.2 + np.sin(f.xx[R.M:-R.M, R.M:-R.M] * 0.9 + b * 0.6) * 0.8 + 5.1
    hot = np.where(f.face, strand, hot)
    img = np.where(on[..., None], R.step(hot, FIRE), img)
    return img, on


def paint(a):
    a.keep = BRIM
    spots = R.strewn(a.wild, ACROSS, DOWN, 0.13)
    out = []
    for far in (True, False):
        f, img, lake = ground(a, far, spots)
        k = f.of(f.light(0.36))
        shown = R.lit(img, np.where(lake, np.maximum(k, 0.36), k), a.void)
        if not far:
            floor(a, f, shown)
        out.append(shown)
    a.far, a.img = out


def floor(a, f, img):
    b, n, m = f.of(f.noise("fine", 5)), f.of(f.noise("ropes", 26)), f.of(f.noise("ropes2", 60))
    near = f.within[R.M:-R.M, R.M:-R.M]
    # Lava that ran and froze: folds, one behind the other.
    ropy = f.of(f.noise("ropy", 34)) > -0.1
    fold = (n * 1.7 + m * 3.2 + b * 0.1) % 1.0
    col = R.step(1.4 + m * 0.6 + np.where(ropy, (fold - 0.5) * 0.9, 0) + b * 0.35, FLOOR)
    col = np.where((ropy & (fold < 0.07))[..., None], FLOOR[0] * 0.9, col)
    rim = 34 - near + n * 15 + b * 3
    col = np.where((rim > 0)[..., None], img, np.where((rim > -3)[..., None], rgb("1b1819"), col))
    img[a.floor] = col[a.floor]
    heart(a, img, b)
    for x in a.both(a.front):
        for y in range(a.y0 + 14, a.y1 - 6, 14):
            px = x + int(a.rng.integers(-2, 3))
            if math.hypot(px - a.cx, y - a.cy) >= 62:
                brimstone(img, px, y)


def brimstone(img, x, y):
    img[y + 2, x - 3:x + 4] *= 0.5
    for q, half, col in ((3, 0, 4), (2, 1, 3), (1, 2, 2), (0, 3, 1), (-1, 3, 0)):
        img[y - q, x - half:x + half + 1] = BRIM[col]
    img[y - 2:y + 1, x - 1] = BRIM[4]


def heart(a, img, b):
    """Where it once welled up: rings of rope lava round a plug, all cold."""
    dx, dy = a.xx + 0.5 - a.cx, a.yy + 0.5 - a.cy
    d, t = np.hypot(dx, dy) + b * 1.2, np.arctan2(dy, dx)
    mix(img, d < 55, rgb("171314"), 0.8)
    ringed = (d + 3.0 * np.sin(t * 5 + d * 0.1)) % 7
    img[:] = np.where((d < 53)[..., None], R.step(np.where(ringed < 1.2, 0, np.where(ringed < 3.4, 2.4, 1.5)) + (d > 44) * 0.8, ramp("1b1718 2a2526 383132 48403f")), img)
    crack = np.abs(np.sin(t * 3.5 + np.sin(d * 0.16) * 0.7)) * d
    mix(img, (d < 46) & (d > 14) & (crack < 2.4), rgb("120e0f"), 1.0)
    mix(img, (d < 44) & (d > 16) & (crack < 1.0), rgb("7a2c16"), 1.0)
    mix(img, d < 14, rgb("241f20"), 1.0)
    mix(img, d < 11, rgb("3c3435"), 1.0)
