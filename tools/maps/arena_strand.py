"""A sandbank at low tide with a wrecked man-of-war on it, and the sea with its rocks on every side. See tools/maps/relief.py."""
import math
import numpy as np
from scipy import ndimage as ndi
import relief as R
from relief import rgb, ramp, mix

FLOOR = ramp("2a2d2c 323533 3a3c38 43443e")
SAND = ramp("43433a 524f42 615b48 73694f")
SEA = ramp("0a2530 0d313c 124350 1a5b66 27777c 3f9a94 6cbfae")
STAR = ramp("a07a55 e2bd88")
FOAM = ramp("7fb8b0 b9ded2 eef9f0")
WRECK, LIGHT, OUT = 0.27, 0.79, 46  # how far along the floor they are, and how far out the lighthouse stands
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
    z = np.where(rocky > 0, np.round((8 + rocky[pick] * 36 + tall[crag] * 18) / 6) * 6, 0)
    if not far:
        z = f.clear(z, 20)
    f.look(z)
    wet = R.spread(z > 0)
    depth = 1.9 - n * 1.1 + m * 0.35
    if not far:
        shore = (f.out + np.clip(m * 9 + n * 7, -14, 8) - 14) / 26.0
        shore -= np.exp(-((f.xx - place(a, WRECK)) / 150.0) ** 2) * (f.up > 0) * 0.9  # it lies on sand
        shore = np.where(f.within > 0, -1, shore)
        depth = np.minimum(shore, 3.0) * (1 - f.wild) + depth * f.wild
    else:
        shore = np.full(z.shape, 9.0)
    b, d = f.of(fine), f.of(depth)
    sea = R.step(4.4 - d * 1.35 + b * 0.22, SEA)
    # Swell: short crests that lie across the wind.
    phase = (f.yy + n * 26 + m * 7 + np.sin(f.xx * math.tau * 20 / R.PW + n * 3) * 1.6) % (R.PH / 64)
    crest = (phase < 1.2) & (f.noise("gust", 9, 2.6) > 0.35)
    under = (phase >= 1.2) & (phase < 3) & (f.noise("gust", 9, 2.6) > 0.35)
    mix(sea, f.of(crest), FOAM[0], 0.45)
    mix(sea, f.of(under), SEA[0], 0.35)
    # Foam round what sticks out, and lines of surf along the bank.
    ring = f.of(wet)
    if not far:
        x, y = place(a, LIGHT), a.y0 - OUT
        ring = np.minimum(ring, np.hypot(np.maximum(0, np.abs(a.xx - x) - 42), (a.yy - y + 12) * 1.5) - 22)
    ring = ring + b * 1.4 + f.of(m) * 1.5
    mix(sea, ring < 9, SEA[5], 0.5)
    mix(sea, (ring < 3.4) | ((ring > 6.4) & (ring < 7.6)), FOAM[1], 0.85)
    grit = f.of(f.noise("grit", 1.1))
    blown = np.sin((f.yy[R.M:-R.M, R.M:-R.M] + f.of(n) * 8 + f.of(m) * 10) / 1.7) > 0.86
    sand = R.step(1.5 + b * 0.25 + f.of(m) * 0.45 + (blown & (b > -0.3)) * 0.7 - (grit < -1.9) * 1.2 + (grit > 2.3) * 1.4, SAND)
    s = f.of(shore) + b * 0.03
    img = np.where((s < 0)[..., None], sand, sea)
    if not far:
        mix(img, (s > -0.28) & (s < 0), SAND[0] * 0.75, 0.6)
        lace = f.of(f.noise("lace", 3))
        mix(img, (s >= 0) & (s < 0.13), FOAM[2], 0.95)
        mix(img, (s >= 0.13) & (s < 0.5) & (lace > 0.55), FOAM[1], 0.8)
        for at in (0.95, 1.7):
            mix(img, (np.abs(s + f.of(m) * 0.1 - at) < 0.06 + 0.05 * lace) & (lace > -0.6), FOAM[1], 0.75)
    top = R.step(2.0 + b * 0.6 + f.of(z) / 40.0 + (f.of(tall[crag]) - 0.5), ROCK)
    top = np.where((f.of(own) < 0.9)[..., None], ROCK[1], top)
    side = R.step(1.9 - f.turn * 1.4 + b * 0.5, ROCK)
    side = np.where((f.rise < 5)[..., None], ramp("2c4a2e 3d6238")[(f.rise < 3).astype(int)], side)
    img = np.where(f.face[..., None], side, np.where((f.of(z) > 0)[..., None], top, img))
    mix(img, f.lip, rgb("b8cabb"), 0.4)
    mix(img, f.edge, rgb("04090c"), 0.6)
    mix(img, f.of(f.shadow(z, 40, 1.0)) & ~f.face, rgb("03121a"), 0.45)
    return f, img


def wreck(rng):
    """A man-of-war of oak and iron, broken in the middle, seen a little from above."""
    c = R.Card(400, 220)
    foot, x0, x1 = 196, 34, 372
    oak = ramp("120d0c 241a17 37281f 4d382a 654b37 806247")
    iron = ramp("1a2022 2e3a3a 4a5a56 6f8076 9db09c")
    gold = ramp("4e3018 87581f c08a32 ecc868")
    red = ramp("2d0d12 561519 86242a b23c38")
    xs = np.arange(c.w)
    u = np.clip((xs - x0) / (x1 - x0), 0, 1)
    tilt = u * 9
    rail = foot - 60 - (1 - u) ** 4 * 26 + tilt - np.where(u > 0.72, 16, 0) - np.where(u > 0.86, 14, 0)
    ends = 1 - np.clip((0.09 - u) / 0.09, 0, 1) ** 1.6
    keel = foot - (1 - ends) * 44
    on = (xs >= x0) & (xs <= x1)
    stern = np.clip((c.yy - rail[None, :]) / 60.0, 0, 1) * 16  # it leans out over the water
    ragged = R.fuzz(rng, c.h, c.w)
    gone = np.abs(u - 0.47)[None, :] < 0.078 + ragged * 0.012 - np.abs(c.yy - rail[None, :] - 22) * 0.0007 
    hull = on[None, :] & (c.xx < x1 - stern) & (c.yy >= rail[None, :]) & (c.yy < keel[None, :])
    deck = on[None, :] & (c.yy < rail[None, :]) & (c.yy >= rail[None, :] - 13 * np.minimum(1, ends)[None, :])
    # The far side of the hull, then the hold that lies open.
    c.fill(deck, oak[3])
    c.fill(deck & ((c.yy - np.round(rail)[None, :].astype(int)) % 4 == 0), oak[2])
    c.fill(deck & (c.yy < rail[None, :] - 11), oak[4])
    v = np.clip((c.yy - rail[None, :]) / np.maximum(1, keel - rail)[None, :], 0, 1)
    plank = np.round(c.yy - rail[None, :]).astype(int)
    tone = 3.7 - v * 2.4 + (plank // 5 % 2) * 0.35 + ragged * 0.25
    c.fill(hull, R.step(tone, oak))
    c.fill(hull & (plank % 5 == 4), oak[0])
    c.fill(hull & ((c.xx + plank // 5 * 37) % 97 == 0) & (plank % 5 > 0), oak[1])
    for lo, hi, col in ((0, 1, iron[4]), (1, 3, iron[3]), (3, 4, iron[1]), (19, 20, gold[3]), (20, 22, gold[1]), (22, 23, oak[0])):
        c.fill(hull & (plank >= lo) & (plank < hi), col)
    # Weed and barnacles up to where the tide comes.
    tide = keel[None, :] - 15 + ragged * 3
    c.fill(hull & (c.yy > tide), R.step(1.2 + ragged * 0.7, ramp("14251f 1f3a2c 31523a 4c7048")), 0.8)
    c.fill(hull & (c.yy > tide + 3) & (rng.random((c.h, c.w)) < 0.05), rgb("a9b39a"))
    # Iron straps, rivets and gun ports.
    for x in range(x0 + 34, x1 - 4, 26):
        strap = hull & (np.abs(c.xx - x) < 2)
        c.fill(strap, iron[2])
        c.fill(strap & (c.xx == x - 1), iron[3])
        c.fill(strap & (c.xx == x + 1), iron[0])
    for x in range(x0 + 47, x1 - 8, 26):
        y = int(rail[x]) + 27 + (16 if u[x] > 0.72 else 0) + (14 if u[x] > 0.86 else 0)
        c.fill((np.abs(c.xx - x) < 6) & (np.abs(c.yy - y) < 5), gold[1])
        c.fill((np.abs(c.xx - x) < 5) & (np.abs(c.yy - y) < 4), oak[0])
        c.fill((np.abs(c.xx - x - 4) < 6) & (c.yy == y - 5), iron[3])
        c.fill((np.abs(c.xx - x) < 3) & (np.abs(c.yy - y) < 2), iron[1])
    # The break: a dark hold with bare ribs.
    c.fill(hull & gone, oak[0] * 0.6)
    c.fill(deck & gone, oak[0] * 0.5)
    lo, hi = np.where(gone[foot - 30])[0][[0, -1]]
    for i, x in enumerate(range(lo + 5, hi, 9)):
        long = [58, 66, 49, 62, 40, 57][i % 6]
        for q in range(long):
            bend = math.sin(q / 62 * math.pi) * 4
            c.fill((np.abs(c.xx - x + bend) < 2) & (c.yy == foot - q), oak[4] if q % 9 else oak[3])
            c.there[foot - q, int(x - bend + 2)] = True
            c.img[foot - q, int(x - bend + 2)] = oak[1]
    # The stern castle: windows still lit.
    for x in range(int(x0 + (x1 - x0) * 0.75), x1 - 6, 13):
        y = int(rail[x]) + 14
        lancet = ((np.abs(c.xx - x) <= 3) & (c.yy <= y + 5) & (c.yy >= y - 3)) | ((np.abs(c.xx - x) + (y - 3 - c.yy) <= 3) & (c.yy < y - 3))
        c.fill(R.grown(lancet), gold[1])
        c.fill(lancet, rgb("f2a33c"))
        c.fill(lancet & (np.abs(c.xx - x) < 2) & (c.yy > y - 2), rgb("ffe39a"))
        c.fill(lancet & (c.xx == x), gold[0])
    for x in range(int(x0 + (x1 - x0) * 0.735), x1, 13):  # pinnacles along its rail
        y = int(rail[min(x, x1)]) - 12
        c.fill((np.abs(c.xx - x) <= 1) & (c.yy <= y) & (c.yy > y - 7), iron[2])
        c.fill((c.xx == x) & (c.yy <= y - 7) & (c.yy > y - 13), gold[2])
        c.fill((np.abs(c.xx - x) <= 1) & (c.yy == y - 9), gold[2])
    x, y = x0 + 262, int(rail[x0 + 262])  # and a funnel, for the wind is not all it went by
    flue = (np.abs(c.xx - x) <= 6) & (c.yy < y - 8) & (c.yy > y - 44 - (c.xx - x) * 0.7)
    c.fill(flue, R.step(2.9 - (c.xx - x) / 3.2 + ragged * 0.3, iron))
    for q in (14, 26, 38):
        c.fill(flue & (np.abs(c.yy - y + q) < 2), gold[1])
        c.fill(flue & (c.yy == y - q - 1), gold[2])
    c.fill(flue & (ragged > 1.2), rgb("6b3b22"))
    # Bow: a ram and a figurehead.
    y = int(rail[x0 + 4])
    c.poly([(x0 + 8, y + 2), (x0 - 24, y - 20), (x0 - 22, y - 23), (x0 + 12, y - 6)], oak[4])
    c.line([(x0 - 23, y - 22), (x0 + 12, y - 6)], oak[5])
    c.poly([(x0 + 3, y + 10), (x0 - 8, y + 16), (x0 - 3, y + 24), (x0 + 8, y + 26)], gold[2])
    c.line([(x0 + 3, y + 10), (x0 - 8, y + 16)], gold[3], 2)
    # Masts: one broken off, one with what is left of a sail.
    def mast(x, base, lean, long, wide):
        for q in range(long):
            px = x + lean * q
            c.fill((np.abs(c.xx - px) <= wide) & (c.yy == base - q), oak[3])
            c.fill((np.round(c.xx - px) == -wide) & (c.yy == base - q), oak[5])
            c.fill((np.round(c.xx - px) == wide) & (c.yy == base - q), oak[1])
            if q % 17 < 2:
                c.fill((np.abs(c.xx - px) <= wide) & (c.yy == base - q), iron[2])
        return x + lean * long, base - long
    b1 = x0 + 78
    tx, ty = mast(b1, int(rail[b1]) - 5, -0.12, 104, 2)
    b2 = x0 + 206
    sx, sy = mast(b2, int(rail[b2]) - 5, 0.16, 46, 3)
    c.poly([(sx - 4, sy + 1), (sx - 1, sy - 9), (sx + 1, sy - 3), (sx + 4, sy - 6), (sx + 4, sy + 1)], oak[4])
    for top, half, drop in ((16, 44, 40), (62, 30, 0)):
        cx, cy = b1 - 0.12 * (104 - top), ty + top
        slope = 0.16
        if drop:
            for dx in range(-half + 3, half - 3):
                tear = drop * (0.55 + 0.45 * math.sin(dx * 0.21 + 1.0)) + ragged[60, int(cx + dx)] * 6
                hole = abs(dx - 12) < 5
                for q in range(int(max(4, tear))):
                    if hole and 9 < q < 24:
                        continue
                    fold = math.sin(dx * 0.42 + q * 0.05)
                    y = int(cy + dx * slope + q)
                    c.img[y, int(cx + dx)] = red[int(np.clip(1.6 + fold * 1.1 - q / drop * 0.5, 0, 3))]
                    c.there[y, int(cx + dx)] = True
        c.line([(cx - half, cy - half * slope), (cx + half, cy + half * slope)], oak[1], 4)
        c.line([(cx - half, cy - half * slope - 1), (cx + half, cy + half * slope - 1)], oak[4], 2)
    for x in (b1 - 58, b1 - 30, b1 + 40):  # rigging
        c.line([(tx, ty + 4), (x, rail[x] - 4)], oak[2])
    # A lantern on the stern.
    lx, ly = x1 - 5, int(rail[x1 - 5]) - 12
    c.line([(lx, ly + 13), (lx, ly - 6)], iron[2], 2)
    c.fill((np.abs(c.xx - lx) <= 4) & (np.abs(c.yy - ly + 12) <= 6), gold[1])
    c.fill((np.abs(c.xx - lx) <= 2) & (np.abs(c.yy - ly + 12) <= 4), rgb("ffd070"))
    c.rim(rgb("05090b"))
    return c.cut(200, foot)


def beacon(rng):
    """A lighthouse on its rock, half fallen, with the fire still burning."""
    c = R.Card(150, 230)
    cx, foot = 72, 214
    stone = ramp("13191b 263033 3b474a 55625f 78847c a3ad9f")
    gold = ramp("4e3018 87581f c08a32 ecc868")
    ragged = R.fuzz(rng, c.h, c.w)
    # The rock it stands on.
    yy, xx = c.yy - foot, c.xx - cx
    half = 60 + ragged * 3
    rock = (np.abs(xx) < half * np.sqrt(np.clip(1 - ((yy + 14) / 26.0) ** 2, 0, 1))) & (yy <= 6)
    c.fill(rock, R.step(2.4 - xx / 34.0 - (yy + 22) / 14.0 + ragged * 0.6, ROCK))
    c.fill(rock & (yy > 1 + ragged), ramp("2c4a2e")[0])
    # The tower: eight-sided, narrower toward the top, in courses.
    base, top = foot - 24, foot - 158
    bow = np.round(4 * np.sqrt(np.clip(1 - (xx / 24.0) ** 2, 0, 1))).astype(int)  # one looks down on it: what goes round it hangs in the middle
    t = (base + bow - c.yy) / float(base - top)
    wide = 24 - t * 9 + np.where(t < 0.09, 5, 0)
    tower = (t >= 0) & (t <= 1) & (np.abs(xx) <= wide)
    side = xx / wide
    tone = np.select([side < -0.55, side < 0.1, side < 0.62], [3.6, 4.3, 2.6], 1.6)
    row = (base + bow - c.yy) // 6
    c.fill(tower, R.step(tone + ragged * 0.3 + (row % 3 == 0) * 0.25, stone))
    c.fill(tower & (((base + bow - c.yy) % 6 == 0) | ((c.xx + row * 7) % 14 == 0) & (np.abs(side) < 0.9)), stone[1], 0.55)
    for s in (-0.55, 0.1, 0.62):
        c.fill(tower & (np.abs(side - s) * wide < 0.6), stone[1], 0.5)
    for at in (0.09, 0.42, 0.72):
        y = int(base - at * (base - top))
        w = int(24 - at * 9) + 3
        for q, col in ((-2, stone[5]), (-1, stone[4]), (0, stone[3]), (1, stone[1])):
            c.fill((np.abs(xx) <= w) & (c.yy - bow == y + q), col)
    # Weed at its foot, lancets in it, one of them lit.
    c.fill(tower & (t < 0.12 + ragged * 0.03), ramp("31523a")[0], 0.6)
    for y, fire in ((foot - 52, False), (foot - 98, True), (foot - 134, False)):
        x = cx - 5
        slit = ((np.abs(c.xx - x) <= 3) & (np.abs(c.yy - y) <= 7)) | ((np.abs(c.xx - x) + (y - 7 - c.yy) <= 3) & (c.yy < y - 7) & (c.yy > y - 12))
        c.fill(R.grown(slit), stone[5] if fire else stone[2])
        c.fill(slit, rgb("f2a33c") if fire else stone[0])
        c.fill(slit & (c.xx == x), rgb("ffe39a") if fire else stone[1])
    # The gallery and the lantern, its roof broken open on one side.
    y = top
    for q in range(-1, 8):
        w = 25 - abs(q - 1) * (1 if q < 1 else 1.6)
        c.fill((np.abs(xx) <= w) & (c.yy - bow == y + q), stone[[5, 4, 3, 3, 2, 2, 1, 1, 0][q + 1]])
    for x in range(-22, 23, 6):
        c.fill((np.abs(xx - x) < 1) & (c.yy < y) & (c.yy > y - 8), gold[1])
    c.fill((np.abs(xx) <= 23) & (c.yy == y - 8), gold[2])
    room = (np.abs(xx) <= 13) & (c.yy < y) & (c.yy > y - 26)
    c.fill(room, rgb("5a2c14"))
    for r, col in ((12, "b8551f"), (9, "f08a2c"), (6, "ffc65a"), (3, "fff0b8")):
        c.fill(room & (np.hypot(xx, (yy - (y - foot) + 11) * 0.8) < r), rgb(col))
    for x in (-13, -5, 5, 13):
        c.fill((np.abs(xx - x) < 1) & (c.yy < y) & (c.yy > y - 26), gold[0 if x > 0 else 1])
    for q in range(26):
        w = 17 - q * 0.68
        gap_ = (xx > 3 + ragged) & (q > 4) & (xx > w - 9)
        c.fill((np.abs(xx) <= w) & (c.yy == y - 26 - q) & ~gap_, 0)
        c.fill((np.abs(xx) <= w) & (c.yy == y - 26 - q) & ~gap_, R.step(2.8 - xx / 7.0 + ragged * 0.4, ramp("1a2f31 26484a 38686a 5a918c 8cc0b2")))
    c.fill((np.abs(xx) <= 17) & (np.abs(c.yy - y + 26) < 1), gold[3])
    c.line([(cx, y - 52), (cx, y - 62)], gold[2])
    c.line([(cx - 3, y - 58), (cx + 3, y - 58)], gold[2])
    c.rim(rgb("05090b"))
    return c.cut(cx, foot)


def paint(a):
    a.keep = np.concatenate((STAR, ramp("ffe39a f2a33c 561519 86242a b23c38")))
    spots = R.strewn(a.wild, 66, 54, 0.45)
    out = []
    for far in (True, False):
        f, img = ground(a, far, spots)
        shown = R.lit(img, f.of(f.light(0.36)), a.void)
        if not far:
            floor(a, f, shown)
            R.stand(f, shown, beacon(a.rng), place(a, LIGHT), a.y0 - OUT, 0.95, 0, a.void, False)
            strand(a, f, shown)
        out.append(shown)
    a.far, a.img = out


def strand(a, f, img):
    """The wreck, the sand blown against it, and what was washed out of it."""
    x, foot, rng = place(a, WRECK), a.y0 - 3, a.rng
    m, b = f.of(f.noise("swell", 22)), f.of(f.noise("fine", 5))
    ship = wreck(rng)
    mix(img, (np.abs(a.xx - x - 4) < 172) & (a.yy > foot - 26) & (a.yy < foot), rgb("03121a"), 0.4)
    R.stand(f, img, ship, x, foot, 0.95, 0, a.void, False)
    high = 5 + m * 4 + 9 * np.exp(-((a.xx - x - 170) / 26.0) ** 2) + 7 * np.exp(-((a.xx - x + 130) / 30.0) ** 2) + b
    drift = (np.abs(a.xx - x) < 200) & (a.yy < a.y0) & (a.yy > foot + 2 - high) & (np.hypot((a.xx - x) / 200.0, (foot - a.yy) / 30.0) < 1)
    slope = np.where(a.yy < foot + 4 - high, 2.8, 1.8) + b * 0.4
    img[drift] = R.step(slope, SAND)[drift]
    oak, iron = ramp("120d0c 37281f 654b37 8a6b4a"), ramp("0e1415 2e3a3a 5c6f6a 9db09c")
    for i in range(16):
        px, py = x + int(rng.integers(150, 330)) * (1 if i % 3 else -1), a.y0 - int(rng.integers(3, 15))
        if not a.x0 < px < a.x1:
            continue
        c = R.Card(30, 24)
        if i % 4 == 0:  # a barrel on its side
            c.fill((np.abs(c.xx - 14) <= 7) & (np.abs(c.yy - 15) <= 5 - (np.abs(c.xx - 14) > 5)), R.step(2.8 - (c.yy - 10) / 4.0, oak))
            for q in (10, 18):
                c.fill((c.xx == q) & (np.abs(c.yy - 15) <= 5), iron[2])
        elif i % 4 == 1:  # a chest
            c.fill((np.abs(c.xx - 14) <= 6) & (np.abs(c.yy - 14) <= 6), oak[2])
            c.fill((np.abs(c.xx - 14) <= 6) & (np.abs(c.yy - 9) <= 1), oak[3])
            c.fill(((np.abs(c.xx - 14) == 6) | (c.yy == 20) | (c.yy == 11)) & (np.abs(c.xx - 14) <= 6) & (c.yy >= 8) & (c.yy <= 20), oak[1])
            c.fill((np.abs(c.xx - 14) <= 1) & (np.abs(c.yy - 12) <= 1), rgb("c08a32"))
        else:  # a plank
            up = int(rng.integers(-4, 5))
            c.line([(3, 15 + up), (25, 15 - up)], oak[1], 4)
            c.line([(3, 14 + up), (25, 14 - up)], oak[2 + i % 2], 2)
        c.rim(rgb("05090b"))
        R.stand(f, img, c.cut(14, 20), px, py, 0.92, 0, a.void)


def floor(a, f, img):
    b, n, m = f.of(f.noise("fine", 5)), f.of(f.noise("swell", 22)), f.of(f.noise("shoal", 60))
    near = f.within[R.M:-R.M, R.M:-R.M]
    wave = (a.yy + n * 7 + m * 12 + np.sin(a.xx / 11.0 + n) * 1.5) % 7
    col = R.step(1.4 + n * 0.45 + np.where(wave < 1, 0.8, np.where(wave > 5.4, -0.7, 0)) * (b > -0.6), FLOOR)
    rim = 26 - near + n * 15 + b * 2.5
    col = np.where((rim > 0)[..., None], img, np.where((rim > -5)[..., None], SAND[0] * 0.72, col))
    # Pools the tide has left, never far into the floor.
    pool = f.of(f.noise("pools", 15, 1.7)) + b * 0.1 - 1.2 - np.maximum(0, near - 30) * 0.06 - np.maximum(0, 28 - near) * 0.05
    deep = R.step(0.6 + pool * 3.4 + b * 0.2, ramp("2d676b 22525a 1b404a 16323a"))
    col = np.where((pool > -0.12)[..., None], SAND[0] * 0.6, col)
    col = np.where((pool > 0)[..., None], deep, col)
    col = np.where(((pool > 0) & (np.roll(pool, 1, 0) <= 0))[..., None], rgb("12262b"), col)
    col = np.where(((pool > 0) & (np.roll(pool, -1, 0) <= 0))[..., None], rgb("8fbab0"), col)
    col = np.where(((pool > 0.08) & (wave < 0.8) & (b > 0.5))[..., None], rgb("5b9a96"), col)
    img[a.floor] = col[a.floor]
    heart(a, img, b)
    for x, y in R.corners(a):
        c = R.Card(24, 34)
        for q, r in ((-5, 7), (4, 9), (1, 14)):  # what is left of a pier
            c.fill((np.abs(c.xx - 11 - q) <= 2) & (c.yy > 28 - r) & (c.yy < 28), R.step(2.6 - (c.xx - 11 - q) * 0.8, ramp("1c1512 37281f 4d382a 654b37 806247")))
            c.fill((np.abs(c.xx - 11 - q) <= 2) & (c.yy > 24), rgb("31523a"))
        c.rim(rgb("05090b"))
        R.stand(f, img, c.cut(11, 28), x, y + 5, 0.95, 0, a.void)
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
    """The ship's anchor, half sunk in the wet sand."""
    dx, dy = np.abs(a.xx - a.cx).astype(float), (a.yy - a.cy).astype(float)
    ring = np.abs(np.hypot(dx, dy + 40) - 8)
    arc = np.abs(np.hypot(dx, dy + 8) - 46)
    fluke = (dy > 8) & (dy < 34) & (dx > 28) & (np.abs(dx - 44 + (dy - 8) * 0.1) < (34 - dy) * 0.62) & (dx < 54)
    parts = (dx < 4.5) & (dy > -32) & (dy < 42) | (arc < 4.5 + (dy - 10) * 0.05) & (dy > 6) | (ring < 2.6) | (np.abs(dy + 22) < 4) & (dx < 27) | (np.hypot(dx - 28, dy + 22) < 5) | fluke
    depth = ndi.distance_transform_edt(parts)
    pool = np.hypot(dx, dy) + b * 2 + 3 * np.sin(np.arctan2(dy, a.xx - a.cx) * 5)
    mix(img, pool < 55, rgb("232827"), 0.85)
    mix(img, pool < 52, rgb("1c2f35"), 0.85)
    mix(img, (pool < 52) & (pool > 50.5), rgb("4a6b6a"), 0.8)
    mix(img, ndi.binary_dilation(parts, iterations=2), rgb("0e1719"), 0.8)
    slope = np.gradient(ndi.gaussian_filter(depth, 1))
    lit = -(slope[0] + slope[1]) * 1.1
    img[:] = np.where(parts[..., None], R.step(1.7 - lit * -1.0 + b * 0.3, ramp("1f2625 303a38 455350 5e6e68 7d8d82")), img)
    mix(img, parts & (b > 1.1), rgb("7a4a30"), 0.6)
