"""What grows and lies on the mission maps: dead trees, pines, scrub, rock, old bones, and the Wound's blight.
A backdrop: flat tones, darker than troops, lit from the upper left. Ground shadows are the map painter's.
See docs/rich-style.md."""
import math
import core, land  # land registers its ramps
from core import Fig, PACK, rnd

core.RAMPS.update({
    "oldbone": ["#29211f", "#493d37", "#6c5d50", "#8e7d6a", "#ad9c84", "#cbbb9e"],
    "deadcap": ["#20272d", "#3d4a51", "#617276", "#8b9d9a", "#b3c2b4", "#d9e4cc"],
    "glass":   ["#0c0e18", "#1b2135", "#2b3653", "#435477", "#7f8fe0", "#b9f0ff"],
    "sac":     ["#1d0d24", "#3c1a44", "#632a63", "#934480", "#cc74a4", "#f6c0cf"],
})
TAU = 2 * math.pi
wave = lambda t, ph=0.0: math.sin(TAU * (t + ph))
R = lambda v: math.floor(v + 0.5)


# --- the two tools everything is made with -------------------------------------------------------------
def path(pts, per=2.5):
    """Points along a smooth curve through `pts`."""
    p = [pts[0]] + list(pts) + [pts[-1]]
    out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1:i + 3]
        n = max(2, int(math.dist(b, c) * per))
        for j in range(n):
            t = j / n
            out.append(tuple(0.5 * (2 * b[m] + (c[m] - a[m]) * t + (2 * a[m] - 5 * b[m] + 4 * c[m] - d[m]) * t * t
                                    + (3 * b[m] - a[m] - 3 * c[m] + d[m]) * t ** 3) for m in (0, 1)))
    return out + [tuple(pts[-1])]


def grown(f, pts, w0, w1, ramp, base=2, grain=0, seed=1, rim=True, ring=0, ease=1.0, floor=99):
    """A tapering stem from w0 to w1 wide in three flat tones, its upper left side lit. `grain`: how much of it
    has lines running along it; `ring`: a dark line across every so many pixels."""
    q = path(pts)
    cells, near, arc = {}, {}, 0.0
    for i, (x, y) in enumerate(q):
        k = i / (len(q) - 1.0)
        r = (w0 + (w1 - w0) * k ** ease) / 2.0
        a, b = q[max(0, i - 1)], q[min(len(q) - 1, i + 1)]
        tx, ty = b[0] - a[0], b[1] - a[1]
        m = math.hypot(tx, ty) or 1.0
        nx, ny = -ty / m, tx / m
        if nx * -0.75 + ny * -0.65 < 0:
            nx, ny = -nx, -ny
        arc += m / 2
        if r < 0.8:
            c = (R(x), R(y))
            if c[1] <= floor:
                cells.setdefault(c, (ramp, max(1, base + (1 if rnd(int(arc) // 3, seed, 3) > 0.6 else 0))))
                near.setdefault(c, 0)
            continue
        for yy in range(int(y - r - 1), int(y + r + 2)):
            for xx in range(int(x - r - 1), int(x + r + 2)):
                d = math.hypot(xx - x, yy - y)
                if d > r or d >= near.get((xx, yy), 99) or yy > floor:
                    continue
                near[xx, yy] = d
                side = ((xx - x) * nx + (yy - y) * ny) / r
                s = base + (1 if side > 0.25 else -1 if side < -0.4 else 0)
                if grain and r > 1.4:
                    g = rnd(R(side * r) + 40, int(arc + 2 * R(side * r)) // 4, seed)
                    s += -1 if g < grain else 1 if g > 1 - grain * 0.4 else 0
                if ring and int(arc) % ring == 0:
                    s -= 1
                cells[xx, yy] = (ramp, max(1, min(5, s)))
    f.paint(cells, rim)
    return cells


def facet(f, ramp, step, *pts, rim=False):
    """A flat face: a filled polygon of one tone."""
    cells = {}
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    for y in range(math.floor(min(ys)), math.ceil(max(ys)) + 1):
        for x in range(math.floor(min(xs)), math.ceil(max(xs)) + 1):
            on, near = False, False
            for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
                if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax:
                    on = not on
                l2 = (bx - ax) ** 2 + (by - ay) ** 2 or 1.0
                t = max(0.0, min(1.0, ((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / l2))
                near = near or math.hypot(ax + t * (bx - ax) - x, ay + t * (by - ay) - y) < 0.45
            if on or near:
                cells[x, y] = (ramp, step)
    f.paint(cells, rim)
    return cells


def seam(f, ramp, step, *pts):
    """A one-pixel line, only on what is already drawn."""
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        n = max(1, math.ceil(max(abs(bx - ax), abs(by - ay))))
        for i in range(n + 1):
            q = (R(ax + (bx - ax) * i / n), R(ay + (by - ay) * i / n))
            if q in f.px:
                f.px[q] = (ramp, step)


def crack(f, ramp, *pts):
    """A dark line with a lit lip under it to the right."""
    seam(f, ramp, 3, *[(x + 1, y + 1) for x, y in pts])
    seam(f, ramp, 0, *pts)


def chips(f, ramp, seed, amount=0.1):
    """Pits and flecks, two pixels wide, so no face is blank."""
    for (x, y), c in list(f.px.items()):
        if isinstance(c, tuple) and c[0] == ramp and 0 < c[1] < 5:
            g = rnd(x // 2, y, seed)
            if g < amount and c[1] > 1:
                f.px[x, y] = (ramp, c[1] - 1)
            elif g > 1 - amount * 0.5 and c[1] < 4:
                f.px[x, y] = (ramp, c[1] + 1)


def moss(f, *pts):
    """Tufts of moss: (x, y, width), hanging a little."""
    for x, y, w in pts:
        for i in range(w):
            f.dot("moss", 3 if i < w - 1 else 2, (x + i, y))
            if rnd(x + i, y, 4) > 0.4:
                f.dot("moss", 2 if i % 2 else 1, (x + i, y + 1))


# --- trees ----------------------------------------------------------------------------------------------
def twigs(f, seed, *lines):
    for i, (w, *pts) in enumerate(lines):
        grown(f, pts, w, 1, "bark", 2, 0.2, seed + i)


def dead_tree_a():
    f = Fig()
    twigs(f, 3,
          (2, (17, 11), (20, 3), (19, -4), (22, -10)),
          (1, (20, 1), (24, -3), (24, -7)),
          (4, (16, 14), (9, 8), (6, 2), (7, -5)),
          (1, (9, 8), (4, 8), (0, 4)),
          (1, (6, 2), (2, -1), (1, -5)),
          (1, (6, -1), (10, -4), (10, -8)),
          (3, (18, 13), (24, 7), (28, 5), (31, -1)),
          (1, (24, 7), (25, 1), (28, -3)),
          (1, (28, 5), (32, 6), (34, 4)))
    for pts in (((14, 26), (10, 29), (5, 31)), ((19, 26), (23, 30), (27, 31)), ((17, 27), (18, 30), (20, 31))):
        grown(f, pts, 5, 1.6, "bark", 2, 0.2, 9, floor=31)
    grown(f, [(16, 31), (15, 23), (17.5, 14), (15, 6), (14.5, -1), (12.5, -7), (13.5, -12)], 8, 1, "bark", 2, 0.24, 5, floor=31, ease=0.75)
    f.limb([(20, 20), (23, 18)], "bark", 2, 1)  # a limb long gone
    f.dot("bark", 4, (23, 17), (24, 18))
    f.g(14, 19, [" 33 ", "3001", "3001", "2001", " 11 "], "bark")
    for x, y in ((3, 9), (1, -4), (8, -4), (24, -6), (28, -2), (31, 1), (22, -8), (10, -6)):  # the last leaves
        f.g(x, y, ["33", "2."] if (x + y) % 2 else ["3.", "22"], "rust")
    return f


def dead_tree_b():
    f = Fig()
    twigs(f, 23,
          (3, (13, 13), (19, 7), (25, 5), (29, 7)),
          (1, (21, 6), (24, 0), (23, -4)),
          (1, (25, 5), (29, 2), (30, -1)),
          (2, (13, 10), (7, 6), (3, 6), (0, 2)),
          (1, (6, 6), (4, 1), (6, -3)),
          (1, (12, 2), (16, -2), (16, -6)))
    for pts in (((12, 23), (8, 26), (3, 27)), ((16, 23), (19, 26), (24, 27))):
        grown(f, pts, 5, 1.6, "bark", 2, 0.2, 7, floor=27)
    grown(f, [(14, 27), (15, 20), (12.5, 12), (13, 5), (10.5, 0), (11.5, -7)], 8, 1, "bark", 2, 0.24, 6, floor=27, ease=0.8)
    crack(f, "bark", (14, 16), (13, 19), (14, 22))
    # a lantern nobody lights, on two links of chain
    f.dot("rust", 3, (26, 7), (26, 9)); f.dot("rust", 1, (26, 8))
    f.g(23, 10, ["  34  ", " 2334 ", "233344", " 1a02 ", " 2a03 ", " 1002 ", " 2233 "], "ash", "ash", rim=True)
    return f


def dead_tree_c():
    f = Fig()
    twigs(f, 43,
          (2, (12, 11), (18, 8), (23, 9), (28, 7)),
          (2, (13, 7), (19, 3), (25, 3), (30, 0)),
          (1, (20, 9), (24, 13), (28, 14)),
          (1, (24, 3), (28, 4), (31, 4)),
          (1, (17, 1), (19, -4), (23, -7)),
          (1, (10, 13), (7, 9), (8, 6)))
    for pts in (((8, 20), (5, 22), (1, 23)), ((11, 20), (15, 22), (20, 23))):
        grown(f, pts, 4, 1.6, "bark", 2, 0.2, 7, floor=23)
    grown(f, [(9, 23), (8.5, 17), (11, 10), (14, 4), (19, 0), (26, -2)], 7, 1, "bark", 2, 0.24, 8, floor=23, ease=0.7)
    return f


def tier(f, cx, y, wl, wr, h, seed):
    """One skirt of boughs: a peak at (cx, y), its ends hanging lowest, torn along the bottom."""
    cells = {}
    for dx in range(-wl, wr + 1):
        a, w = abs(dx), float(wl if dx < 0 else wr)
        u = a / w
        top = y + R(h * 0.72 * u ** 0.85)
        tooth = (0, 2, 1)[(dx + seed) % 3] + (1 if rnd((dx + seed) // 3, seed) > 0.5 else 0)
        low = y + R(h * (0.62 + 0.3 * u)) + tooth - (4 if rnd((dx + 40) // 3, seed, 8) < 0.3 and 1 < a < w * 0.6 else 0)
        for yy in range(top, max(top, low) + 1):
            s = 3 if yy == top and dx < wr * 0.3 else 2
            if yy >= low - 1 or (dx > wr * 0.35 and yy > top):
                s = 1
            elif yy > top + 1 and (a - yy + y) % 5 == 0:
                s = 3 if dx < 0 else 1
            cells[cx + dx, yy] = ("needle", s)
    f.paint(cells)


def pine(n, h, w, count, seed, lean=0):
    f = Fig()
    c, foot = n // 2 - 1, n - 1
    top = foot - h + 1
    grown(f, [(c + 0.5, foot), (c + 0.5 + lean, top + 4)], max(3, w // 4), 1, "bark", 2, 0.25, seed, floor=foot)
    f.dot("bark", 2, (c - 2, foot)); f.dot("bark", 1, (c + 3, foot))
    step = (h - 10.0) / count
    for i in reversed(range(count)):
        k = (i + 1.0) / count
        r = 2 + (w / 2.0 - 2) * k ** 0.9
        wl, wr = R(r * (0.84 + 0.3 * rnd(i, seed, 1))), R(r * (0.84 + 0.3 * rnd(i, seed, 2)))
        tier(f, c + R(lean * (1 - k)) + (i % 2), R(top + 1 + i * step), wl, wr, R(step * 1.4 + 1), seed + i)
    f.dot("needle", 3, (c + lean, top + 1)); f.dot("needle", 2, (c + lean, top))
    return f


def stump():
    f = Fig()
    for pts in (((5, 12), (3, 14), (0, 15)), ((10, 12), (13, 14), (15, 15)), ((8, 12), (8, 15))):
        grown(f, pts, 4, 1.6, "bark", 2, 0.2, 4, floor=15)
    grown(f, [(7.5, 15), (7.5, 8)], 10, 9, "bark", 2, 0.26, 3, floor=15)
    f.g(3, -2, [  # split, not sawn: one long splinter still stands
        " 4        ",
        " 43       ",
        " 432      ",
        " 4332     ",
        " 43322  3 ",
        "3433213 32",
        "3443323321",
        "3344433321",
        "2333332211",
    ], "bark")
    f.dot("bark", 1, (6, 4), (6, 5), (7, 6), (10, 5))
    crack(f, "bark", (8, 8), (7, 11), (8, 13))
    moss(f, (2, 13, 3), (9, 6, 2))
    return f


def log():
    f = Fig()
    grown(f, [(8, 19), (6, 14), (3, 12)], 2, 1, "bark", 2, 0, 3)
    grown(f, [(19, 20), (22, 15), (21, 12)], 2, 1, "bark", 2, 0, 4)
    grown(f, [(22, 16), (26, 14)], 1, 1, "bark", 2, 0, 4)
    grown(f, [(2, 25), (10, 23.6), (22, 22)], 6, 8, "bark", 2, 0.26, 12, floor=27)
    f.g(20, 17, ["  333  ", " 34443 ", "3432334", "3421123", "3432312", "3344331", "2343432", " 23332 ", "  222  "], "bark", rim=True)
    seam(f, "bark", 0, (20, 22), (23, 21), (25, 24))
    f.g(0, 22, ["4  ", "33 ", " 23", "223", " 1 "], "bark")
    crack(f, "bark", (8, 23), (12, 24), (15, 23))
    moss(f, (5, 21, 4), (13, 19, 5))
    return f


# --- scrub and grass ------------------------------------------------------------------------------------
def bush(n, h, seed, canes):
    """A low tangle: a dark heart, dead leaves in clumps over it, thorny canes arching out of it."""
    f = Fig()
    c, foot = (n - 1) / 2.0, n - 1
    half = n / 2.0 - 2
    for i in range(canes):
        u = -1 + 2.0 * (i + 0.5) / canes
        tip = (c + u * (half + 3), foot - h - 3 + 8 * u * u + 3 * rnd(i, seed))
        grown(f, [(c + u * half * 0.3, foot - h * 0.3), (c + u * half * 0.75, foot - h * 0.8), tip], 1, 1, "bark", 3, 0, seed + i)
        f.dot("bark", 3, (R(tip[0]) + (-1 if u > 0 else 1), R(tip[1]) + 3))
    heart = {}
    for y in range(foot - h, foot + 1):
        for x in range(0, n):
            v = ((foot - y) / float(h) - 0.42) / 0.55
            if abs(x - c) + 1.3 * rnd(x // 2, y // 2, seed) < half * math.sqrt(max(0, 1 - v * v)) + 0.6:
                heart[x, y] = ("bark", 1)
    f.paint(heart)
    clumps = []
    for j, y in enumerate(range(foot - h + 1, foot - 1, 3)):  # clumps, the lower ones in front
        for i, x in enumerate(range((j % 2) * 2, n, 4)):
            q = (x + R(rnd(i, j, seed)), y + R(1.2 * rnd(i, j, seed + 1)))
            if q in heart:
                clumps.append((q, i + j))
    for (x, y), i in clumps:
        lit = (x - c) / half + (y - foot + h * 0.5) / (h * 0.5) < 0.1
        rows = [" 34.", "2332", ".21."] if lit else [" 23.", "1221", ".11."]
        f.g(x - 2, y - 1, rows if i % 2 else [r[::-1] for r in rows], "withered")
    for m in (-1, 1):  # bare canes at the foot
        grown(f, [(c + m, foot), (c + m * half * 0.45, foot - 2), (c + m * half * 0.7, foot - h * 0.45)], 1, 1, "bark", 3, 0, 3, floor=foot, rim=False)
    return f


def bush_a():
    f = bush(20, 14, 5, 6)
    for x, y in ((5, 11), (13, 9), (9, 14), (15, 15)):
        f.dot("red", 2, (x, y)); f.dot("red", 1, (x + 1, y), (x, y + 1))
    return f


def bush_b():
    f = bush(16, 10, 11, 5)
    for x, y in ((4, 10), (10, 9)):
        f.dot("red", 2, (x, y)); f.dot("red", 1, (x + 1, y))
    return f


def blades(rows, foot, t, ramp="withered", amp=1.3):
    """Grass: (foot x, tip x, tip y, tone) a blade, the tips swaying in turn."""
    f = Fig()
    for i, (x, tx, ty, s) in enumerate(rows):
        dx = amp * wave(t, -0.05 * tx) * (foot - ty) / 12.0
        pts = path([(x, foot), (x + (tx - x) * 0.3 + dx * 0.25, (foot + ty) / 2.0), (tx + dx, ty)])
        for j, (px, py) in enumerate(pts):
            k = j / (len(pts) - 1.0)
            f.dot(ramp, max(1, s - (1 if k < 0.35 else 0)) + (1 if k > 0.85 else 0), (R(px), R(py)))
    return f


def grass_a(k):
    return blades(((3, 0, 6, 1), (8, 11, 5, 1), (5, 4, 0, 1), (4, 1, 2, 2), (7, 9, 1, 2), (6, 6, -2, 2), (5, 3, 4, 3), (7, 11, 8, 3), (3, 0, 9, 3), (6, 8, 4, 3)), 11, k / 4.0)


def grass_b(k):
    return blades(((3, 1, 7, 1), (7, 10, 6, 1), (6, 7, 3, 2), (4, 3, 4, 2), (8, 11, 9, 2), (5, 5, 6, 3), (3, 0, 9, 3), (7, 9, 8, 3)), 11, k / 4.0)


def reeds(k):
    t = k / 4.0
    f = blades(((4, 0, 6, 1), (11, 15, 5, 2), (7, 5, 7, 2), (9, 13, 9, 3), (5, 2, 10, 3)), 15, t, "moss")
    for i, (x, tx, ty, s) in enumerate(((5, 3, 0, 2), (10, 12, -1, 2), (7, 7, -5, 3), (9, 10, 4, 3))):
        dx = 1.2 * wave(t, -0.05 * tx) * (15 - ty) / 16.0
        for px, py in path([(x, 15), (x + (tx - x) * 0.4 + dx * 0.3, 8), (tx + dx, ty)]):
            f.dot("moss", s, (R(px), R(py)))
        hx = R(tx + dx)
        f.g(hx - 1, ty, [" 3", "33", "32", "32", "21"], "bark", rim=True)
        f.dot("moss", s, (hx, ty - 1))
    return f


# --- rock -----------------------------------------------------------------------------------------------
def ridge(f, *pts):
    """The lit edge between two faces, worn through in places."""
    seam(f, "rock", 4, *pts)
    for a, b in zip(pts, pts[1:]):
        seam(f, "rock", 5, a, (a[0] + (b[0] - a[0]) * 0.4, a[1] + (b[1] - a[1]) * 0.4))


def boulder_a():
    f = Fig()
    facet(f, "rock", 3, (0, 31), (0, 25), (3, 18), (6, 12), (9, 17), (10, 25), (6, 31))
    facet(f, "rock", 2, (6, 31), (10, 25), (9, 17), (15, 15), (21, 14), (23, 22), (20, 31))
    facet(f, "rock", 1, (20, 31), (23, 22), (21, 14), (27, 11), (28, 18), (31, 23), (31, 31))
    facet(f, "rock", 4, (6, 12), (12, 7), (17, 9), (15, 15), (9, 17))
    facet(f, "rock", 3, (17, 9), (23, 6), (27, 11), (21, 14), (15, 15))
    chips(f, "rock", 3, 0.08)
    seam(f, "rock", 1, (17, 9), (15, 15))
    ridge(f, (6, 12), (12, 7)); ridge(f, (9, 17), (15, 15)); ridge(f, (18, 9), (23, 6)); seam(f, "rock", 4, (9, 18), (10, 24))
    seam(f, "rock", 2, (22, 15), (24, 22), (21, 30)); seam(f, "rock", 3, (15, 15), (21, 14))
    crack(f, "rock", (15, 16), (14, 20), (17, 23), (16, 27))
    crack(f, "rock", (26, 14), (25, 18), (28, 22))
    crack(f, "rock", (2, 22), (5, 24), (4, 27))
    facet(f, "rock", 2, (9, 31), (11, 27), (17, 26), (20, 31), rim=True)  # a slab fallen from it
    facet(f, "rock", 4, (11, 27), (17, 26), (16, 28), (10, 29))
    moss(f, (8, 14, 4), (19, 9, 5), (0, 29, 4), (22, 30, 5))
    return f


def boulder_b():
    f = Fig()
    facet(f, "rock", 3, (0, 23), (1, 17), (5, 12), (9, 15), (9, 23))
    facet(f, "rock", 2, (9, 23), (9, 15), (16, 12), (18, 18), (17, 23))
    facet(f, "rock", 1, (17, 23), (18, 18), (16, 12), (18, 9), (20, 15), (23, 18), (23, 23))
    facet(f, "rock", 4, (5, 12), (7, 7), (14, 5), (18, 9), (16, 12), (9, 15))
    chips(f, "rock", 8, 0.08)
    ridge(f, (7, 7), (14, 5)); ridge(f, (9, 15), (16, 12)); seam(f, "rock", 4, (9, 16), (9, 21))
    seam(f, "rock", 2, (17, 13), (19, 18), (18, 22))
    crack(f, "rock", (11, 7), (11, 10), (13, 13), (12, 17), (14, 20))
    crack(f, "rock", (3, 16), (5, 18), (4, 20))
    moss(f, (13, 7, 3), (0, 21, 4), (18, 22, 4))
    return f


def boulder_c():
    f = Fig()
    facet(f, "rock", 3, (0, 15), (1, 10), (5, 8), (6, 11), (5, 15))
    facet(f, "rock", 2, (5, 15), (6, 11), (11, 9), (12, 12), (11, 15))
    facet(f, "rock", 1, (11, 15), (12, 12), (11, 9), (12, 7), (13, 10), (15, 12), (15, 15))
    facet(f, "rock", 4, (3, 9), (7, 4), (12, 6), (11, 9), (6, 11))
    ridge(f, (4, 8), (7, 4)); ridge(f, (6, 11), (11, 9))
    crack(f, "rock", (8, 11), (9, 13))
    f.dot("rock", 3, (8, 6), (9, 6), (6, 9)); f.dot("rock", 2, (2, 12), (3, 12), (13, 13), (14, 13))
    moss(f, (0, 14, 3))
    return f


def needle(f, foot, xl, xm, xr, tip, ty, seed, cracks=()):
    """A standing splinter of rock: a lit left face, a front, a dark right one, a slanted break at the top and a
    shoulder where a piece has gone."""
    h = foot - ty
    a, b, c = (tip - 3, ty + 4), (tip + 1, ty), (tip + 3, ty + 5)
    y = R(ty + h * 0.45)
    lx, rx = R(a[0] + (xl - a[0]) * 0.55), R(c[0] + (xr - c[0]) * 0.5)
    mx = tip + (xm - tip) * 0.5
    facet(f, "rock", 2, (xl, foot), (lx - 1, y), (lx + 1, y - 2), a, b, c, (rx, y - 3), (rx + 2, y), (xr, foot), rim=True)
    facet(f, "rock", 3, (xl, foot), (lx - 1, y), (lx + 1, y - 2), a, (tip, ty + 5), (mx, y), (xm - 1, foot))
    facet(f, "rock", 4, a, b, (tip, ty + 5))
    facet(f, "rock", 1, c, (rx, y - 3), (rx + 2, y), (xr, foot), (R(xm + (xr - xm) * 0.45), foot), (R(mx + (rx - mx) * 0.6), y), (tip + 2, ty + 6))
    chips(f, "rock", seed, 0.05)
    ridge(f, a, (lx + 1, y - 2)); ridge(f, (lx - 1, y), (R((lx + xl) / 2), R((y + foot) / 2)))
    seam(f, "rock", 4, (tip, ty + 6), (R(mx), y))
    for q in cracks:
        crack(f, "rock", *q)


def spire_a():
    f = Fig()
    needle(f, 27, 16, 21, 26, 21, 0, 2, (((19, 11), (22, 13), (24, 12)),))
    needle(f, 27, 5, 13, 21, 12, -18, 1, (((9, -4), (12, -2), (15, -4)), ((8, 8), (12, 6), (13, 11), (17, 12)), ((13, 12), (12, 18), (14, 22))))
    needle(f, 27, 1, 5, 11, 5, 10, 3, (((3, 20), (6, 18)),))
    moss(f, (2, 26, 5), (17, 26, 4), (10, -8, 2))
    return f


def spire_b():
    f = Fig()
    needle(f, 23, 2, 6, 12, 5, 4, 2, (((3, 14), (7, 16)),))
    needle(f, 23, 7, 14, 22, 15, -8, 1, (((12, 3), (15, 5), (18, 3)), ((10, 14), (14, 12), (16, 16), (19, 16))))
    moss(f, (3, 22, 4), (15, 22, 5))
    return f


# --- bones ----------------------------------------------------------------------------------------------
def ribs():
    f = Fig()
    for x, h, r in ((11, 20, 6), (19, 25, 8), (36, 15, 6)):  # the far side
        grown(f, [(x, 45), (x - 2, 45 - h * 0.6), (x + r * 0.4, 46 - h), (x + r, 48 - h)], 3, 1, "oldbone", 1, 0, x)
    for x in range(3, 44, 5):  # the spine, sunk in the ground
        f.g(x, 43 - (x % 2), [" 34 ", "2333", "1232", " 121"], "oldbone", rim=True)
    for x, h, r in ((6, 19, 8), (14, 27, 11), (23, 30, 13), (39, 19, 7)):
        grown(f, [(x, 47), (x - 3, 47 - h * 0.55), (x + r * 0.35, 48 - h), (x + r, 49 - h * 0.86)], 5, 1.2, "oldbone", 3, 0.12, x, ring=9, floor=47)
    grown(f, [(32, 47), (29.5, 40), (30, 35)], 5, 4, "oldbone", 3, 0.12, 31, ring=9, floor=47)  # snapped
    f.g(28, 32, ["   4", "4 34", "3433"], "oldbone")
    return f


def horn_skull():
    f = Fig()
    grown(f, [(7, 17), (2, 14), (-1, 8), (1, 2)], 5, 1.2, "oldbone", 2, 0, 3, ring=4)  # the far horn
    f.g(8, 23, [  # the jaw, dropped open
        "33              ",
        "2333   3 3  3 4 ",
        " 2333333333333  ",
        "  12222222222   ",
        "    1111111     ",
    ], "oldbone", rim=True)
    f.g(5, 12, [
        "    344443            ",
        "  33444444433         ",
        " 3344444444443        ",
        " 33444430003444433    ",
        "2333333000034444444433",
        "2333333000023444444443",
        "22333333000233333300 4",
        " 2223332333222233300 3",
        "  112222212233333333 3",
        "   1112210122222222233",
        "      1  2 32 32 32 2 ",
        "           2  2  2    ",
    ], "oldbone", rim=True)
    f.dot("oldbone", 5, (10, 13), (11, 13), (18, 16), (19, 16))
    grown(f, [(8, 15), (6, 8), (9, 1), (18, -1)], 6, 1.2, "oldbone", 3, 0, 5, ring=4)
    crack(f, "oldbone", (15, 13), (17, 15))
    return f


# --- strange growth -------------------------------------------------------------------------------------
def mushrooms(k):
    f = Fig()
    g = (0, 1, 2, 1)[k]
    for x0, x1, y in ((11, 12, 8), (3, 3, 9), (7, 7, 5)):
        grown(f, [(x0, 15), (x1, y)], 2, 2, "deadcap", 2, 0, x0, floor=15)
    f.g(9, 5, ["  33  ", " 3443 ", "334433", "211112"], "deadcap", rim=True)
    f.g(0, 7, ["  33 ", " 3443", "33433", "21112"], "deadcap", rim=True)
    f.g(3, 0, ["   333   ", "  34443  ", " 3444433 ", "334433333", "233333322", " 1111111 "], "deadcap", rim=True)
    f.g(10, 11, [" 33 ", "3443", "2112", " 22 ", " 21 "], "deadcap", rim=True)
    f.dot("deadcap", 3 + g, (6, 2), (7, 2), (9, 3), (2, 9), (11, 7), (12, 7))
    f.dot("deadcap", 1 + g, *[(x, 5) for x in range(5, 10)], (2, 10), (3, 10), (11, 8), (12, 8))
    return f


def thorn(f, pts, w, foot, seed):
    c = grown(f, pts, w, 1, "blight", 2, 0.16, seed, floor=foot, ring=6)
    for (x, y), v in c.items():  # a thin lit edge
        if (x - 1, y) not in c and v[1] >= 2 and rnd(y // 5, seed) > 0.2:
            f.px[x, y] = ("blight", 4)


def blight_spike_a():
    f = Fig()
    thorn(f, [(18, 27), (22, 16), (26, 9), (27, 1)], 6, 27, 1)
    thorn(f, [(7, 27), (4, 19), (4, 12), (0, 6)], 5, 27, 3)
    thorn(f, [(12, 27), (10, 13), (13, 1), (19, -6)], 9, 27, 2)
    thorn(f, [(16, 27), (17, 20), (15, 14)], 4, 27, 8)
    thorn(f, [(22, 27), (25, 23), (26, 18)], 4, 27, 4)
    f.g(3, 24, ["  23    34   223  ", " 23332 2333 23332 ", "122222221222222221", "111221122111221121"], "blight", rim=True)
    return f


def blight_spike_b():
    f = Fig()
    thorn(f, [(12, 19), (15, 12), (19, 7)], 5, 19, 1)
    thorn(f, [(4, 19), (2, 14), (0, 9)], 3, 19, 3)
    thorn(f, [(8, 19), (6, 9), (8, 2), (12, -2)], 6, 19, 5)
    f.g(2, 17, ["  23   223   ", "1222212222221", "1121122111211"], "blight", rim=True)
    return f


def blight_sac(k):
    f = Fig()
    g = wave(k / 6.0)
    for pts in (((9, 16), (4, 19), (1, 23)), ((15, 16), (20, 19), (23, 23)), ((11, 18), (9, 23)), ((14, 18), (16, 23))):
        grown(f, pts, 4, 1.4, "blight", 2, 0.2, 5, floor=23)
    rx, ry = 7.6 + 0.5 * g, 8.2 + 0.5 * g
    cx, cy = 11.5, 11 - 0.4 * g
    cells = {}
    for y in range(0, 23):
        for x in range(0, 24):
            u, v = (x - cx) / rx, (y - cy) / ry
            d = u * u + v * v
            if d <= 1:
                s = 3 if u + v < -0.75 else 1 if u + v > 0.75 or d > 0.86 else 2
                e = math.hypot(x - cx - 0.5, y - cy - 1.5)  # the light in it
                if e < 2.0 + 0.6 * g:
                    s = 4
                elif e < 3.6 + 0.8 * g:
                    s = 3
                cells[x, y] = ("sac", s)
    f.paint(cells)
    f.dot("sac", 5, (12, 12)); f.dot("sac", 5 if g > 0.3 else 4, (12, 13), (11, 12))
    f.dot("sac", 4, (7, 6), (8, 5), (6, 7))
    for pts in (((9, 3), (7, 8), (5, 12), (7, 17)), ((13, 3), (16, 7), (17, 12), (15, 17))):  # veins hold it down
        seam(f, "blight", 2, *pts)
        seam(f, "blight", 4, *[(x - 1, y) for x, y in pts[:2]])
    f.g(8, 0, ["  4   ", " 23 3 ", " 2222 ", "122221"], "blight", rim=True)
    f.g(6, 17, ["2  32  2  3", "22222222223", "11221112211"], "blight", rim=True)
    return f


def crystal_shard():
    f = Fig()
    facet(f, "glass", 2, (8, 15), (10, 8), (13, 5), (13, 9), (11, 15), rim=True)
    facet(f, "glass", 1, (11, 15), (13, 6), (13, 9), (12, 15))
    facet(f, "glass", 2, (3, 15), (4, 5), (7, -2), (10, 4), (9, 15), rim=True)
    facet(f, "glass", 3, (3, 15), (4, 5), (7, -2), (6, 6), (6, 15))
    facet(f, "glass", 1, (8, 5), (10, 4), (9, 15), (8, 15))
    seam(f, "glass", 0, (6, 8), (9, 10))
    f.dot("glass", 4, (6, 0), (6, 1), (5, 2), (5, 5), (11, 8)); f.dot("glass", 5, (5, 3), (5, 4))
    f.g(0, 13, ["  2 ", " 233", "1222"], "rock", rim=True); f.g(10, 13, ["  3 ", "2332", "12221"], "rock", rim=True)
    return f


def build():
    one = lambda kind, n, cell, fig: PACK.add(kind, n, cell, {"idle": [fig]})
    many = lambda kind, n, cell, k, fn: PACK.add(kind, n, cell, {"idle": [fn(i) for i in range(k)]})
    one("dead_tree_a", 32, 62, dead_tree_a())
    one("dead_tree_b", 28, 52, dead_tree_b())
    one("dead_tree_c", 24, 46, dead_tree_c())
    one("pine_a", 28, 68, pine(28, 46, 24, 6, 2, 1))
    one("pine_b", 24, 50, pine(24, 34, 20, 5, 7, -1))
    one("pine_c", 18, 34, pine(18, 24, 15, 4, 4))
    one("stump", 16, 24, stump())
    one("log", 28, 34, log())
    one("bush_a", 20, 28, bush_a())
    one("bush_b", 16, 24, bush_b())
    many("grass_a", 12, 24, 4, grass_a)
    many("grass_b", 12, 22, 4, grass_b)
    many("reeds", 16, 34, 4, reeds)
    one("boulder_a", 32, 38, boulder_a())
    one("boulder_b", 24, 30, boulder_b())
    one("boulder_c", 16, 22, boulder_c())
    one("spire_a", 28, 68, spire_a())
    one("spire_b", 24, 44, spire_b())
    one("ribs", 48, 58, ribs())
    one("horn_skull", 28, 36, horn_skull())
    many("mushrooms", 16, 24, 4, mushrooms)
    one("blight_spike_a", 28, 46, blight_spike_a())
    one("blight_spike_b", 20, 30, blight_spike_b())
    many("blight_sac", 24, 32, 6, blight_sac)
    one("crystal_shard", 16, 24, crystal_shard())
