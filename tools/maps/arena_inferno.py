"""A shelf of cold basalt with slow lava at its sides and corners. See tools/maps/relief.py. The lava is left open in the
picture: view/shaders/lava.gdshader draws it by arena_inferno_lava.png, which this writes."""
import math, os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
import relief as R
from relief import rgb, ramp, mix

FLOOR = ramp("2a2729 312e2f 393536 433e3d")
ASH = ramp("383333 423c3b 4c4543 574f4b")
SEAM = rgb("302c2d")
ROCK = ramp("0f0d0f 1c191b 2a2627 3a3535 4d4644 625957")
EMBER = ramp("5e2114 94361a c25a26")
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LAVA = 4  # art pixels to a pixel of arena_inferno_lava.png
REST = 128  # what stands there for the bank; 4 more is an art pixel out into the lava, 4 less one onto the rock
BANK = 40  # art pixels from the floor to the lava at its sides
ROUND = 66  # how far it comes in along the upper and the lower side from a corner
DROP = 5  # art pixels the lava lies lower than the rock


def ground(a):
    f = R.Field(a)
    f.look(np.zeros(f.yy.shape))
    n, m, b = f.of(f.noise("shoal", 34)), f.of(f.noise("swell", 14)), f.of(f.noise("fine", 5))
    here = lambda v: v[R.M:-R.M, R.M:-R.M]
    side, along, out = here(np.maximum(f.left, f.right)), here(np.maximum(f.up, f.down)), here(f.out)
    # In from the corners it narrows, and in the middle of the long sides there is none.
    deep = np.minimum(out - BANK, side + ROUND * np.clip(along / 40.0, 0, 1)) + n * 9 + m * 3.5 + b * 0.8
    isle = f.of(f.noise("isle", 17))
    pit = (deep > 0) & ~((isle > 1.35) & (deep > 12))
    pit = ndi.binary_opening(ndi.binary_closing(pit, iterations=3), iterations=4) & (out > BANK * 0.6)
    # Its bank toward the south is seen from the side, and hides nothing.
    wall = pit & ~np.roll(pit, DROP, 0)
    ids, gap, _ = R.cells(a, "plates", R.strewn(a.wild, 62, 44, 0.42))
    ids, gap = f.of(ids[f.at]), f.of(gap[f.at])
    tall = np.random.default_rng(5).random(int(ids.max()) + 1)[ids]
    img = R.step(1.7 + (tall - 0.5) * 0.9 + n * 0.2 + b * 0.28, ROCK)
    img = np.where((gap < 0.8)[..., None], ROCK[0], np.where(((gap < 2.0) & (np.roll(gap, 1, 1) < gap))[..., None], ROCK[3], img))
    ash = f.of(f.noise("ash", 26)) + b * 0.12
    mix(img, ash > 1.0, ASH[0], 0.55)
    img = np.where(wall[..., None], R.step(0.9 + b * 0.4 + (ids % 3) * 0.3, ROCK), img)
    lip = ~pit & np.roll(pit, -1, 0)
    mix(img, lip, ROCK[4], 0.8)
    a.clear = pit & ~wall
    write(a, a.clear)
    return f, img


def write(a, open_):
    """Writes how far every place is from the bank, a pixel for LAVA by LAVA."""
    far = np.where(open_, R.spread(~open_), -R.spread(open_))
    small = far.reshape(a.h // LAVA, LAVA, a.w // LAVA, LAVA).mean((1, 3)) * 4 + REST
    Image.fromarray(np.clip(np.round(small), 0, 255).astype(np.uint8)).save(os.path.join(ROOT, "art", "rich", "maps", "arena_inferno_lava.png"), optimize=True)


def columns(rng, wide, glows=False):
    """A clump of basalt columns, each cut off at its own height: its top is seen, and its side toward the south."""
    c = R.Card(wide * 2 + 16, wide * 2 + 34)
    x, y, r = c.w // 2, c.h - wide - 6, 3.4
    spots = []
    for row in range(-6, 7):
        for col in range(-6, 7):
            px, py = (col + 0.5 * (row % 2)) * r * 1.75, row * r * 1.15
            d = math.hypot(px / 1.1, py) / wide
            if d < 0.95:
                spots.append((py, px, (1.0 - d) * wide * 0.8 + rng.uniform(1, 5)))
    for py, px, high in sorted(spots):
        tone = rng.uniform(-0.4, 0.4) + (0.3 if px < 0 else -0.2)
        dx, dy = np.abs(c.xx - x - px), c.yy - y - py
        cap = lambda up: (dx <= r) & (np.abs(dy + up) * 1.25 + dx * 0.5 <= r)
        body = np.zeros(c.there.shape, bool)
        for up in range(int(high) + 1):
            body |= cap(up)
        c.fill(body, R.step(0.9 + tone * 0.6 - (c.xx - x - px) / r * 0.7, ROCK))
        c.fill(cap(high), ROCK[int(np.clip(round(3.1 + tone * 1.6), 2, 4))])
        c.fill(cap(high) & ~np.roll(cap(high), 1, 0), ROCK[5] if tone > 0.2 else ROCK[4])
        c.fill(body & ndi.binary_dilation(~body), ROCK[0])
    if glows:  # fire that is not quite out, low between two of them
        for i in range(int(rng.integers(2, 4))):
            gx, gy = x + int(rng.integers(-wide // 2, wide // 2 + 1)), y + int(rng.integers(0, wide // 2 + 1))
            for q, (ox, oy) in enumerate(((0, 0), (1, 0), (-1, 1), (0, 1))[:int(rng.integers(2, 5))]):
                if 0 <= gy + oy < c.h and c.there[gy + oy, gx + ox]:
                    c.img[gy + oy, gx + ox] = EMBER[2 if q == 0 else 1 if q == 1 else 0]
    c.rim(ROCK[0] * 0.6)
    return c.cut(x, y + int(wide * 0.8))


def paint(a):
    a.keep = np.concatenate((EMBER, FLOOR, ASH))
    rng, wild = a.rng, a.wild
    f, img = ground(a)
    light = f.light(0.4)
    img = R.lit(img, f.of(light), a.void)
    floor(a, f, img)
    dry = lambda x, y: not a.clear[int(np.clip(y, 0, a.h - 1)), int(np.clip(x, 0, a.w - 1))]
    small = [columns(wild, w) for w in (8, 10, 12, 14, 17)] + [R.boulder(wild, w, ROCK) for w in (4, 6)]
    things = [(x, y, small[int(wild.integers(0, len(small)))], 0) for x, y in R.strewn(wild, 13, 11, 0.5) if wild.random() < 0.6]
    things = [t for t in things if all(dry(t[0] + i, t[1] + j) for i in (-9, 0, 9) for j in (-5, 3))]
    near = R.border(a, lambda r: (columns(rng, r, rng.random() < 0.3), 0) if rng.random() < 0.72 else (R.boulder(rng, r, ROCK), 0))
    near += [(x, y + 8, R.boulder(rng, 9, ROCK), 0) for x, y in R.corners(a)]
    at = lambda q: a.x0 + (a.x1 - a.x0) * q
    near += [(at(0.3), a.y0 - 34, columns(rng, 14), 0), (at(0.68), a.y0 - 40, columns(rng, 17), 0), (at(0.46), a.y1 + 50, columns(rng, 11), 0)]
    R.put(a, f, img, light, things, near)
    a.img = img


def floor(a, f, img):
    b, n, big = f.of(f.noise("fine", 5)), f.of(f.noise("lump", 24)), f.of(f.noise("big", 95))
    ids, gap, _ = R.cells(a, "joints", R.strewn(a.wild, 84, 62, 0.3))
    gap = f.of(gap[f.at])
    bare = n + b * 0.15 > 1.3  # here and there its joints show
    col = R.step(1.35 + n * 0.3 + big * 0.2 + b * 0.28, FLOOR)
    col = np.where((bare & (gap < 0.7))[..., None], FLOOR[0], col)
    ash = R.step(1.3 + f.of(f.noise("ash", 26)) * 0.4 + b * 0.35, ASH)
    R.creep(a, f, img, col, ash, SEAM)
    seal(a, f, img, n, b)


def seal(a, f, img, n, b):
    """What closed the vent there once: a round plate, sunk and cold, with two grooves and cracks across them."""
    dx, dy = a.xx + 0.5 - a.cx, a.yy + 0.5 - a.cy
    d, t = np.hypot(dx, dy) + b * 0.5, np.arctan2(dy, dx)
    mix(img, d < 54, FLOOR[0], 0.8)
    mix(img, d < 51, FLOOR[2], 1.0)
    mix(img, d < 34, FLOOR[1], 1.0)
    mix(img, (d < 51) & (b > 0.9), FLOOR[1], 1.0)
    for r in (51, 34, 14):
        mix(img, np.abs(d - r) < 1.1, FLOOR[0] * 0.72, 1.0)
        mix(img, np.abs(d - r - 1.9) < 0.7, FLOOR[3], 0.8)
    for i in range(8):  # marks cut between the grooves
        turn = np.abs((t - i * math.tau / 8 + math.pi) % math.tau - math.pi) * d
        mix(img, (turn < 1.6) & (d > 38) & (d < 47), FLOOR[0] * 0.8, 1.0)
    for i in range(7):  # and what broke it
        c, x, y = i * math.tau / 7 + a.rng.normal(0, 0.25), a.cx + a.rng.normal(0, 4), a.cy + a.rng.normal(0, 4)
        for q in range(int(a.rng.integers(26, 52))):
            c += a.rng.normal(0, 0.17)
            x, y = x + math.cos(c), y + math.sin(c)
            a_ = (slice(int(y), int(y) + 1), slice(int(x), int(x) + 1))
            img[a_] = FLOOR[0] * 0.66
