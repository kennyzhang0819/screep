"""A pan of packed earth among low dunes. See tools/maps/relief.py."""
import math
import numpy as np
import relief as R
from relief import rgb, ramp, mix

FLOOR = ramp("2f2a24 37312a 3f3830 473f36")
SEAM = rgb("3a3026")
SAND = ramp("4a382b 5f4937 785d45 8f7253 a58867 b89e7e")
BONE = ramp("574c3e 8a7d68 b5a88e d2c7ac")
STONE = ramp("1f1a15 40372c 625644 7b6e58 96896f")
THORN = ramp("1f1811 3a2e20 554530 6f5b40 877252")
DRY = ramp("241c1a 3e312a 594737 766048")
GREEN = ramp("1d2422 2f3a34 44524a 5f6e61 818d79")


def ground(a):
    f = R.Field(a)
    n, m, big = f.noise("warp", 60, 1.6), f.noise("lump", 24), f.noise("big", 95)
    phase = (f.yy / R.PH * 6 + n * 0.55 + m * 0.03 + f.xx / R.PW * 2) % 1
    up = np.where(phase < 0.72, phase / 0.72, (1 - phase) / 0.28)  # a long side to the wind and a short one in its lee
    high = 24 * np.clip(0.8 + big * 0.45, 0.1, 1.5)
    high = high * np.clip((f.out - 26) / 90, 0, 1)
    z = up * up * (3 - 2 * up) * high
    z = f.clear(z, 6)
    f.look(z)
    light = R.slopes(z, 1.6)
    b = f.of(f.noise("fine", 5))
    ripple = np.sin((f.at[0] / R.PH * 160 + n * 2.6 + m * 0.7) * math.tau * 1.0)
    wind = f.of(ripple > 0.55) & (f.of(light) > -0.12) & (f.of(m) > -0.7)
    lee = f.of(light) < -0.12
    tone = 2.75 + np.clip(f.of(light) * 2.2, -1.2, 1.0) + (f.of(big) * 0.1 + b * 0.28 + wind * 0.4) * ~lee
    img = R.step(tone, SAND)
    return f, img


def shrub(rng, wide):
    c = R.Card(wide * 3, wide * 3)
    x, y = c.w // 2, c.h - 4
    for i in range(int(wide * 1.7)):
        lean = rng.uniform(-1.25, 1.25)
        long = wide * rng.uniform(0.6, 1.1) * (1 - abs(lean) * 0.25)
        at = [(x + math.sin(lean * t) * long * t, y - math.cos(lean * t * 0.8) * long * t) for t in (0, 0.5, 1)]
        c.line(at, DRY[1 + i % 3])
    c.rim(DRY[0] * 0.6)
    return c.cut(x, y)


def urn(rng, high):
    """A plant of our own: a fat ribbed stem that keeps its water, with a crown of a few dull thorns."""
    c = R.Card(high * 2 + 8, high * 2 + 8)
    x, y = c.w // 2, c.h - 5
    for dx, h in ((-high * 0.55, high * 0.55), (high * 0.5, high * 0.7), (0, high)):
        w = h * 0.36
        mid = y - h * 0.5
        d = np.hypot((c.xx - x - dx) / w, (c.yy - mid) / (h * 0.52))
        side = (c.xx - x - dx) / w
        c.fill(d < 1.1, GREEN[0] * 0.5)
        c.fill(d < 1, R.step(2.4 - side * 1.3 - (c.yy - mid) / h * 1.2 + (np.sin(side * 7) > 0.5) * -0.9, GREEN))
        c.fill((np.abs(c.xx - x - dx) <= 1) & (np.abs(c.yy - mid + h * 0.5) <= 1), rgb("a87f74"))
    return c.cut(x, y)


def skull():
    """The skull of something with horns, bleached, half under the sand."""
    rows = ("11...................11", "221.................122", ".221...............122.", ".1322.............2231.", "..13322..23332..22331..", "...133323344433233331..", "....1333444444433331...",
            "......13444444431......", ".......3004440032......", ".......3004440032......", ".......2344444322......", "........23444321.......", "........23434321.......", ".........230321........", ".........123211........")
    c = R.Card(29, 21)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != ".":
                c.img[y + 3, x + 3] = rgb("3a2f24") if ch == "0" else BONE[int(ch) - 1]
                c.there[y + 3, x + 3] = True
    c.rim(rgb("3a2f24"))
    return c.cut(14, 17)


def paint(a):
    a.keep = np.concatenate((BONE, FLOOR))
    rng, wild = a.rng, a.wild
    f, img = ground(a)
    light = f.light(0.56, 0.9, 40)
    img = R.lit(img, f.of(light), a.void)
    floor(a, f, img)
    small = [(shrub(wild, 7), 1.6), (shrub(wild, 9), 1.8), (R.boulder(wild, 4, STONE), 0), (R.boulder(wild, 6, STONE), 0), (shrub(wild, 6), 1.5), (urn(wild, 13), 0)]
    things = [(x, y, *small[int(wild.integers(0, 6))]) for x, y in R.strewn(wild, 11, 9, 0.5) if wild.random() < 0.55]
    near = R.border(a, lambda r: (R.tussock(rng, r, THORN), 1.0) if rng.random() < 0.6 else (R.boulder(rng, r, STONE), 0))
    near += [(x, y + 8, R.boulder(rng, 9, STONE), 0) for x, y in R.corners(a)]
    at = lambda q: a.x0 + (a.x1 - a.x0) * q
    near += [(at(0.2), a.y0 - 30, skull(), 0), (at(0.86), a.y0 - 28, urn(rng, 17), 0), (at(0.44), a.y0 - 36, shrub(rng, 9), 1.8), (at(0.3), a.y1 + 40, shrub(rng, 8), 1.7), (at(0.77), a.y1 + 42, urn(rng, 13), 0)]
    near += [(a.x0 - 34, a.y0 + 90, shrub(rng, 8), 1.7), (a.x0 - 44, a.y1 - 70, shrub(rng, 9), 1.8), (a.x1 + 36, a.y0 + 140, shrub(rng, 8), 1.7)]
    R.put(a, f, img, light, things, near)
    a.img = img


def floor(a, f, img):
    b, n, big = f.of(f.noise("fine", 5)), f.of(f.noise("lump", 24)), f.of(f.noise("big", 95))
    ids, gap, _ = R.cells(a, "mud", R.strewn(a.wild, 76, 54, 0.42))
    ids, gap = f.of(ids[f.at]), f.of(gap[f.at])
    dry = n + b * 0.15 > 1.4  # here and there it has cracked
    col = R.step(1.3 + n * 0.32 + big * 0.2 + b * 0.3 + dry * (ids % 3) * 0.12, FLOOR)
    col = np.where((dry & (gap < 0.8))[..., None], FLOOR[0], col)
    R.creep(a, f, img, col, img * 0.77, SEAM)
    # In the middle a water hole, dry for long.
    dx, dy = a.xx + 0.5 - a.cx, a.yy + 0.5 - a.cy
    d = np.hypot(dx, dy) + n * 3 + b * 0.8
    for r, tone in ((54, FLOOR[3]), (51, FLOOR[2]), (44, FLOOR[1]), (32, FLOOR[0]), (18, FLOOR[0] * 0.88)):
        mix(img, d < r, tone, 1.0)
    mix(img, (d < 50) & (gap < 0.5 + (50 - d) / 40), FLOOR[0] * 0.66, 1.0)
    R.lines(a, lambda x, y: bone(img, x, y))


def bone(img, x, y):
    img[y + 1, x - 2:x + 4] *= 0.6
    img[y, x - 2:x + 3] = BONE[2]
    img[y - 1, [x - 3, x - 2, x + 2, x + 3]] = BONE[3]
    img[y + 1, [x - 3, x - 2, x + 2, x + 3]] = BONE[1]
