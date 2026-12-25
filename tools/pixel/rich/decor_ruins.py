"""What the dead left on the mission maps: graves, statues, the fallen nave, iron railings, candles and lamps.
A backdrop: darker and duller than a troop, bright only where something burns. See docs/rich-style.md."""
import math
import core
from core import Fig, PACK, rnd
import land  # its ramps

core.RAMPS.update({
    "ruin_iron": ["#141318", "#25242c", "#3a3a45", "#55565f", "#787a80", "#a5a6a2"],
    "ruin_red":  ["#210c14", "#43151f", "#69212a", "#8a3033", "#a94c43", "#c97d62"],
    "ruin_gold": ["#33200f", "#5e3d1b", "#8b6228", "#b58a3e", "#d3b063", "#eed796"],
    "ruin_wax":  ["#40302b", "#75614f", "#a08a6c", "#c4ae88", "#ded0a8", "#f4ecd0"],
})
TAU = 2 * math.pi
FRAMES = 6
wave = lambda t, ph=0.0: math.sin(TAU * (t + ph))


# --- stone ---------------------------------------------------------------------------------------------
def ashlar(f, cells, foot, w=8, h=5, seed=0, base=3, top=2, ramp="paving"):
    """Old masonry over `cells`, coursed up from row `foot`: blocks of a few tones, worn joints, lit from the upper
    left. Where nothing stands above a cell its upper face shows, `top` rows deep."""
    cells = set(cells)
    out = {}
    for x, y in cells:
        row, q = divmod(foot - y, h)
        col, p = divmod(x + row % 2 * (w // 2) + int(rnd(seed, row) * 3), w)
        r = rnd(seed, row, col, 3)
        s = base - (1 if r < 0.3 else 0)
        if q == 0 or p == 0:
            s = 1 if rnd(x // 2, y // 2, seed) < 0.75 else 2
        elif q == h - 1 and r > 0.5 and p < w - 2:
            s = base + 1
        elif rnd(x // 2, y, seed + 9) < 0.07:
            s -= 1
        if (x - 1, y) not in cells and q:
            s = base + 1
        elif (x + 1, y) not in cells:
            s = min(s, base - 1)
        for d in range(top):
            if (x, y - d - 1) not in cells:
                s = 4 if rnd(x // 3, d, seed) < 0.8 else 3
                break
        else:
            if top and (x, y - top - 1) not in cells:
                s = 1 if rnd(x // 2, seed, 4) < 0.6 else 2
        out[x, y] = (ramp, max(1, min(5, s)))
    f.paint(out)


def area(x0, x1, top, y1):
    """Every cell from top(x) down to y1."""
    return {(x, y) for x in range(x0, x1 + 1) for y in range(top(x), y1 + 1)}


def jag(pts):
    """A broken edge through (x, y) steps: level runs, as cut stone breaks along its joints."""
    def top(x):
        y = pts[0][1]
        for a, b in pts:
            if x >= a:
                y = b
        return y
    return top


def block(f, x, y, w, h, top=2, tone=3, seed=0):
    """One cut stone: x its left side, y its bottom row."""
    cells = {}
    for j in range(h + top):
        for i in range(w):
            yy = y - h - top + 1 + j
            if j < top:
                s = 4 if tone > 2 else 3
            else:
                s = tone - (1 if i == w - 1 or j == h + top - 1 else 0) + (1 if i == 0 and j == top else 0)
                if rnd(i // 2, j, seed) < 0.1:
                    s -= 1
            cells[x + i, yy] = ("paving", max(1, s))
    f.paint(cells)


def moss(f, seed, much=0.3, spots=()):
    """Moss on what faces the sky and along the foot, in tufts; and round each (x, y, r) of `spots`."""
    px = f.px
    foot = max(y for _, y in px)
    for (x, y), c in list(px.items()):
        if not isinstance(c, tuple) or c[0] != "paving" or c[1] == 0:
            continue
        up = (x, y - 1) not in px or (x, y - 2) not in px and rnd(x, seed) < 0.5
        low = y >= foot - 1 - (rnd(x // 2, seed, 2) < 0.4)
        near = any(math.hypot(x - a, (y - b) * 1.2) <= r + rnd(x, y, seed) - 0.5 for a, b, r in spots)
        if near and rnd(x, y, seed, 6) < 0.72 or (up or low) and rnd((x + 40) // 3, (y + 40) // 6, seed) < much:
            px[x, y] = ("moss", max(1, min(3, c[1])))


def crack(f, *pts):
    """A crack through the points: a dark line with a lit lip here and there on its right."""
    for a, b in zip(pts, pts[1:]):
        n = max(abs(b[0] - a[0]), abs(b[1] - a[1]), 1)
        for i in range(n + 1):
            x, y = round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n)
            if (x, y) in f.px:
                f.put(x, y, "paving", 1)
                if (x + y) % 3 == 0 and (x + 1, y) in f.px:
                    f.put(x + 1, y, "paving", 4)


def lean(rows, k):
    """An ASCII patch leaning right by `k` columns a row, its foot staying put."""
    n = len(rows)
    by = [round(k * (n - 1 - j)) for j in range(n)]
    m = -min(0, min(by))
    return [" " * (b + m) + r for b, r in zip(by, rows)]


def slab(f, x0, x1, y, h, top=1, tone=3):
    """A moulded course: its upper face lit, its front, a dark line under."""
    for x in range(x0, x1 + 1):
        for j in range(h):
            s = 4 if j < top else tone if j < h - 1 or h == top + 1 else tone - 1
            if j >= top and (x == x1 or rnd(x // 2, y + j, 5) < 0.14):
                s -= 1
            if j >= top and (x - x0) % 9 == 8 and x1 - x0 > 12:
                s = 1
            f.put(x, y + j, "paving", max(1, s))


# --- the graves ----------------------------------------------------------------------------------------
def grave_a():
    f = Fig()
    f.g(2, 0, [
        "    4444    ",
        "  44454433  ",
        " 4433333332 ",
        " 4331111321 ",
        "443133331321",
        "443134431321",
        "443133331321",
        "433311113321",
        "433333333321",
        "431131113321",
        "433333333221",
        "431113113321",
        "433333333321",
    ], "paving")
    slab(f, 0, 15, 13, 3)
    moss(f, 3, 0.35, [(3, 11, 2.0)])
    return [f]


def grave_b():
    f = Fig()
    f.g(-1, -3, lean([
        "     4443     ",
        "     4332     ",
        "   44433244   ",
        "  44 432 332  ",
        "  4  432  32  ",
        "44444434444443",
        "43331333133332",
        "22223332322221",
        "  4  432  32  ",
        "  44 432 332  ",
        "   34432322   ",
        "     432      ",
        "     412      ",
        "     432      ",
        "     432      ",
        "     432      ",
        "     432      ",
    ], 0.17), "paving")
    f.g(1, 12, ["  4444444   ", " 433323332  ", "44332333221 ", "33232232211 "], "paving", rim=True)
    moss(f, 8, 0.3, [(4, 13, 2.0)])
    return [f]


def grave_c():
    f = Fig()
    f.g(3, 0, [
        "444         ",
        "433         ",
        "43344       ",
        "43322  4    ",
        "4333444     ",
        "43333224    ",
        "433333344   ",
        "431133322444",
        "433333333321",
        "431311311321",
        "433333333321",
        "431131133321",
        "433333333321",
    ], "paving")
    f.cut((10, 3))
    slab(f, 1, 16, 13, 3)
    # the rest of it, lying at the foot
    f.g(9, 9, ["  4444  ", " 443334 ", "44311332", "43333332", "33333322", "2222222 "], "paving", rim=True)
    f.shift(-1, 0)
    moss(f, 5, 0.35, [(3, 11, 1.8)])
    return [f]


def grave_d():
    f = Fig()
    # the chest, open and black
    f.g(0, 3, [
        "4444444444444444",
        "4111111111111113",
        "4111111111111113",
        "4111111111111113",
        "4444444444444443",
        "4333333333333321",
        "4222222222222221",
        "4321333113331321",
        "4321331331331321",
        "4321331331331321",
        "4321333113331321",
        "4333333333333321",
        "4444444444444442",
    ], "paving")
    for x in range(1, 15):
        for y in (4, 5, 6):
            f.ink("#17151d", (x, y))
    # the lid, slewed across it and dipping over the right end
    cells = {}
    for i in range(14):
        y = -1 + round(i * 0.42)
        for j in range(7):
            s = 4 if j == 0 or i == 0 and j < 5 else 3 if j < 5 else 2 if j == 5 else 1
            if j in (2, 3) and 3 <= i <= 10:
                s = 1 if j == 2 or i in (3, 10) else s
            cells[4 + i - j // 3, y + j] = ("paving", s)
    f.paint(cells)
    moss(f, 6, 0.25, [(2, 14, 1.8)])
    return [f]


def tomb():
    f = Fig()
    slab(f, 0, 31, 27, 5, 2)
    # the chest with its row of niches
    for y in range(15, 27):
        for x in range(3, 29):
            f.put(x, y, "paving", 4 if x == 3 else 2 if x == 28 else 3)
    for i in range(5):
        f.g(5 + i * 5, 17, ["  2  ", " 212 ", "21112", "21112", "21112", "21112", "21112", "44444"][:8] if i != 3 else ["  2  ", " 212 ", "21112", "21312", "21332", "23322", "21112", "44444"], "paving")
    f.dot("paving", 2, *[(x, 26) for x in range(3, 29)])
    # the lid
    for x in range(1, 31):
        for y in range(9, 16):
            if y < 12 and (x - 1 < 12 - y or 30 - x < 12 - y):
                continue
            f.put(x, y, "paving", 4 if y < 13 else 3 if y == 13 else 1 if y == 15 else 2)
    moss(f, 11, 0.3, [(29, 25, 2.5), (3, 24, 1.8)])
    # who lies on it: head on a pillow, hands together, a long robe
    f.g(3, 1, [
        "              4           ",
        "   444       443          ",
        "  44433      4432      44 ",
        "  43333     444332     443",
        "  43332 4444433332444444332",
        "  33322 4333333333333333332",
        "44433244332333332233233233 ",
        "43333333322222222222222222 ",
        "2222222222222222222222222  ",
    ], "paving", rim=True)
    crack(f, (24, 13), (23, 16), (24, 19), (22, 22))
    return [f]


def obelisk():
    f = Fig()
    slab(f, 1, 18, 16, 4, 2)
    slab(f, 3, 16, 12, 4, 1)
    for y in range(-18, 12):
        v = (y + 18) / 29.0
        if y < -13:
            half = 0.6 + (y + 18) * 0.75
        else:
            half = 3.7 + 2.0 * (y + 13) / 24.0
        a, b = round(9.5 - half), round(9.5 + half)
        side = b - max(1, round(half * 0.55))
        for x in range(a, b + 1):
            s = 4 if x == a else 1 if x > side else 3
            if x > side and rnd(x, y // 2, 3) < 0.3:
                s = 2
            if y < -13:
                s = 4 if x <= side else 2
            if y == -13:
                s = 2 if x <= side else 1
            f.put(x, y, "paving", s)
    # what is cut in it: a sun with a tail, and lines of a script nobody reads
    f.g(6, -10, [" 11 ", "1441", "1441", " 11 ", " 1  ", " 1  "], "paving")
    for j, row in enumerate(["11 1", "    ", "1 11", "1   ", "    ", "111 ", "  1 ", "    ", "1 11", "    ", "11 1", "1   "]):
        f.g(6, -3 + j, [row], "paving")
    f.dot("rust", 2, *[(x, 11) for x in range(4, 14)]); f.dot("rust", 1, *[(x, 11) for x in range(14, 16)]); f.dot("rust", 3, (4, 11), (5, 11))
    f.cut((4, -2), (4, -1)); f.dot("paving", 2, (5, -1), (5, -2), (5, 0))
    crack(f, (12, -7), (10, -5), (11, -3))
    moss(f, 4, 0.3, [(5, 9, 2.4), (16, 13, 2)])
    return [f]


# --- the saint -----------------------------------------------------------------------------------------
def plinth(f, seed):
    slab(f, 1, 22, 20, 4, 2)
    ashlar(f, area(4, 19, lambda x: 12, 19), 20, 20, 9, seed, top=0)
    f.g(7, 13, ["2222222222", "2331133114", "2313313314", "2331133134", "2444444444"], "paving")
    slab(f, 3, 20, 9, 3, 2)


FOLDS = (4, 4, 3, 2, 3, 3, 4, 3, 1, 3, 4, 3, 2, 3, 2, 1, 2, 2)


def robe(f, y0, y1, cut=None):
    cells = {}
    for y in range(y0, y1 + 1):
        v = (y - y0) / float(y1 - y0)
        half = 4.6 + 2.2 * v
        for x in range(math.ceil(11.5 - half), math.floor(11.5 + half) + 1):
            if cut and y < cut(x):
                continue
            u = (x - 11.5) / half
            s = FOLDS[max(0, min(len(FOLDS) - 1, int((u + 1) / 2 * len(FOLDS))))]
            cells[x, y] = ("paving", s)
    f.paint(cells)


def saint_a():
    f = Fig()
    plinth(f, 2)
    robe(f, -8, 8)
    # the hood with nothing to be seen in it, a mantle open over the robe, one hand at the breast
    f.g(4, -20, [
        "      44       ",
        "     4443      ",
        "    444333     ",
        "    433333     ",
        "   44311132    ",
        "   43111112    ",
        "   43111112    ",
        "   43111112    ",
        "   44311132    ",
        "  4444222332   ",
        " 444333123332  ",
        " 4433331233332 ",
        "443333312333332",
        "443323312332332",
        "4433244433223  ",
        "44321433331    ",
        "4332122231     ",
        "433214431      ",
        " 33214321      ",
        " 43211432      ",
        " 3321          ",
        "  21           ",
    ], "paving", rim=True)
    # the arm held out, and the lamp that went out
    f.g(15, -9, ["444  ", "33344", "33333", " 2222"], "paving", rim=True)
    f.g(17, -5, ["  3  ", " 343 ", "34443", "4b1b2", "4b1b2", "4b1b2", "34432", " 222 "], "ruin_iron", "paving", rim=True)
    crack(f, (13, 0), (12, 3), (13, 6))
    moss(f, 7, 0.25, [(4, 18, 2.4), (18, 21, 2)])
    return [f]


def saint_b():
    f = Fig()
    plinth(f, 2)
    top = jag([(0, -3), (6, -4), (8, -6), (10, -5), (12, -2), (14, -3), (16, 0)])
    robe(f, -8, 8, top)
    for x in range(5, 18):  # the break, pale and rough
        ys = [y for (a, y) in f.px if a == x]
        if ys and min(ys) < 6:
            f.dot("paving", 4, (x, min(ys)), (x, min(ys) + 1)); f.dot("paving", 1 if x % 4 else 2, (x, min(ys) + 2))
    f.dot("paving", 5, (8, -6), (9, -6), (14, -3))
    # what is left of the girdle and its end
    f.g(6, 2, ["444444433", "222222221"], "paving"); f.dot("paving", 4, (9, 4), (9, 5), (9, 6)); f.dot("paving", 1, (10, 4), (10, 5), (10, 6))
    # the hood lying in the grass, and a stone off the mantle
    f.g(12, 15, ["     4444  ", "  44443333 ", " 444311133 ", "44431#1113 ", "4333###112 ", "4333311122 ", " 333332221 ", "  2222222  "], "paving", rim=True)
    block(f, 0, 23, 6, 3, 2, 3, 4)
    crack(f, (8, 11), (7, 14), (8, 17))
    moss(f, 9, 0.35, [(5, 16, 2.4)])
    return [f]


# --- the nave ------------------------------------------------------------------------------------------
def arc_cells(cx, spring, half, rise, thick):
    """A pointed arch: {(x, y): (how far into the ring from the inside, angle along it)}, both halves."""
    R = (rise * rise + half * half) / (2.0 * half)
    out = {}
    for y in range(int(spring - rise - thick * 2), spring + 1):
        for x in range(int(cx - half - thick) - 1, int(cx + half + thick) + 2):
            m = 1 if x > cx else -1
            c = cx - m * (R - half)
            d = math.hypot(x - c, y - spring)
            if R < d <= R + thick:
                out[x, y] = (d - R, math.atan2(spring - y, abs(x - c)) * (R + thick / 2.0), m)
    return out


def tracery(f, *bars):
    """Bars of window stone two wide, all of one piece: lit on the left and on top, dark on the right and under."""
    cells = set()
    for pts in bars:
        for a, b in zip(pts, pts[1:]):
            n = max(1, int(max(abs(b[0] - a[0]), abs(b[1] - a[1])) * 2))
            for i in range(n + 1):
                x, y = math.floor(a[0] + (b[0] - a[0]) * i / n), math.floor(a[1] + (b[1] - a[1]) * i / n)
                cells |= {(x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)}
    f.paint({(x, y): ("paving", 4 if (x - 1, y) not in cells or (x, y - 1) not in cells else 2) for x, y in cells})


def arch():
    f = Fig()
    cx, spring = 23.5, 25
    ring = arc_cells(cx, spring, 13.5, 20, 5)
    # what is left of the wall over the arch: tall on the left, nearly gone on the right
    top = jag([(1, 14), (3, 6), (6, 1), (10, 3), (14, -1), (19, 1), (21, -2), (26, 0), (29, 5), (33, 11), (38, 16), (42, 21), (46, 24)])
    R = (20 * 20 + 13.5 * 13.5) / 27.0
    hole = lambda x, y: abs(x - cx) < 14 and (y > spring or math.hypot(abs(x - cx) + R - 13.5, y - spring) <= R)
    # tracery first, so the arch lies over its ends: one light whole, the other fallen, half the rose with it
    lig = lambda c, m, a0, a1: [(c + m * (-7.5 + 14 * math.cos(a0 + (a1 - a0) * i / 8.0)), 32 - 14 * math.sin(a0 + (a1 - a0) * i / 8.0)) for i in range(9)]
    rose = [(23 + 5 * math.cos(a), 12.5 + 5 * math.sin(a)) for a in (TAU * (0.02 + 0.0175 * i) for i in range(41))]
    tracery(f, [(23, 45), (23, 18)], lig(16, 1, 0, 1.0), lig(17, -1, 0, 1.0), rose, lig(30, 1, 0, 0.85))
    wall = {q for q in area(1, 46, top, 47) if not hole(*q)}
    # buttress feet
    wall |= {(x, y) for x in (-1, 0) for y in range(36, 48)} | {(x, y) for x in (47, 48) for y in range(38, 48)}
    ashlar(f, wall, 47, 8, 5, 12)
    # the ring of the arch, stone by stone
    cells = {}
    for (x, y), (d, a, m) in ring.items():
        if (x, y) not in wall and (y < -3 or x > 30 and y < 12):
            continue
        s = 4 if m < 0 else 3
        j = a % 5.2
        if j < 0.9:
            s = 1
        elif d < 1:
            s = 2 if m < 0 else 4
        elif d > 4:
            s = 2
        cells[x, y] = ("paving", s)
    f.paint(cells)
    # the shafts that carry it, with their capitals and feet
    for x0, m in ((6, 0), (38, 1)):
        for y in range(27, 45):
            for i, s in enumerate((4, 3, 1, 4, 3)):
                f.put(x0 + i - m, y, "paving", max(1, s - m))
        f.g(x0 - 1 - m, 24, ["4444444", "3323322", " 21212 "], "paving", rim=True)
        f.g(x0 - 1 - m, 43, [" 34443 ", "3333332", "4444444", "3323322", "2222221"], "paving", rim=True)
    # fallen bits of it
    block(f, 29, 47, 5, 2, 2, 3, 2); block(f, 26, 47, 3, 1, 1, 2, 1)
    crack(f, (41, 26), (43, 30), (42, 34)); crack(f, (4, 9), (5, 14), (3, 18))
    moss(f, 21, 0.33, [(3, 40, 3), (44, 28, 2.4), (8, 7, 2), (45, 45, 3)])
    return [f]


def lancet(cx, half, y0, y1):
    """The hole of a narrow pointed window, y0 its tip."""
    out = set()
    for y in range(y0, y1 + 1):
        h = min(half, 0.6 + (y - y0) ** 0.75 * 0.95)
        out |= {(x, y) for x in range(math.ceil(cx - h), math.floor(cx + h) + 1)}
    return out


def wall_a():
    f = Fig()
    hole = lancet(19.5, 4.5, 12, 30)
    top = jag([(0, 16), (2, 11), (5, 6), (9, 4), (14, 7), (18, 4), (24, 5), (27, 9), (30, 14), (34, 19), (37, 25)])
    cells = area(1, 38, top, 39)
    ashlar(f, cells - hole, 39, 8, 5, 31)
    # a dressed frame round the window, its sill, and half a mullion
    frame = {q for q in lancet(19.5, 6.5, 9, 30) if q not in hole and q in cells}
    f.paint({(x, y): ("paving", 1 if (y + (x > 19) * 2) % 5 == 0 else 4 if x < 19.5 else 3) for x, y in frame})
    f.dot("paving", 1, *[(x, y) for (x, y) in hole if (x - 1, y) not in hole and y > 13])
    f.dot("paving", 2, *[(x, y) for (x, y) in hole if (x - 2, y) not in hole and (x - 1, y) in hole and y > 15])
    f.g(12, 30, ["4444444444444444", "3332333233323332", "1111111111111111"], "paving", rim=True)
    for y in range(23, 30):
        f.dot("paving", 4, (20, y)); f.dot("paving", 2, (21, y))
    f.dot("paving", 5, (20, 23))
    slab(f, 0, 39, 36, 4, 1)
    crack(f, (31, 16), (30, 20), (32, 24), (31, 28))
    block(f, 34, 39, 6, 3, 2, 3, 7)
    moss(f, 33, 0.33, [(4, 32, 3), (8, 7, 2), (35, 28, 2.2)])
    return [f]


def wall_b():
    f = Fig()
    top = jag([(0, 22), (2, 17), (6, 13), (12, 15), (16, 12), (20, 17), (24, 20), (28, 25)])
    ashlar(f, area(1, 30, top, 31), 31, 8, 5, 41)
    block(f, 25, 31, 6, 3, 2, 3, 3); block(f, 21, 31, 4, 2, 1, 2, 5)
    crack(f, (9, 15), (10, 19), (8, 23), (9, 26))
    moss(f, 44, 0.36, [(3, 28, 2.6), (18, 15, 2)])
    return [f]


def wall_c():
    f = Fig()
    # the wall that runs back from the corner, in shade
    dark = {(x, y) for x in range(15, 23) for y in range({15: -3, 16: -3, 17: -1, 18: -1, 19: 4, 20: 4, 21: 9, 22: 9}[x], 24 - (x - 14) // 2)}
    ashlar(f, dark, 23, 6, 5, 52, base=2, top=2)
    top = jag([(0, 16), (3, 10), (6, 4), (9, -1), (12, -4)])
    ashlar(f, area(0, 14, top, 23), 23, 8, 5, 51)
    # long and short cornerstones
    for i in range(5):
        w = 6 if i % 2 else 4
        y = 19 - i * 5
        for yy in range(y, y + 5):
            for x in range(15 - w, 15):
                if yy > top(x) + 2:
                    f.put(x, yy, "paving", 1 if yy == y + 4 or x == 15 - w else 4 if yy == y or x == 16 - w else 3)
    block(f, 0, 23, 5, 2, 2, 3, 8)
    moss(f, 55, 0.35, [(5, 19, 2.2), (20, 17, 2)])
    return [f]


# --- pillars -------------------------------------------------------------------------------------------
SHAFT = (4, 4, 3, 1, 4, 3, 3, 1, 2, 2)


def shaft(f, y0, y1, top=None):
    for y in range(y0, y1 + 1):
        for i, s in enumerate(SHAFT):
            x = 3 + i
            if top and y < top(x):
                continue
            if (y1 - y) % 8 == 7:
                s = max(1, s - 1)
            f.put(x, y, "paving", s)


def pillar_foot(f):
    f.g(1, 10, ["  3443443322  ", " 444444443332 ", " 222222222221 ", "44444444444443", "33333233332332", "22222222222221"], "paving")


def pillar_a():
    f = Fig()
    shaft(f, -12, 10)
    pillar_foot(f)
    f.g(0, -18, [
        "  4444544444    ",
        "4444444444 443  ",
        "4333233332333322",
        "2222222222222211",
        " 43 432 332 321 ",
        " 3443344333321  ",
        "  33233233221   ",
        "   2222222211   ",
    ], "paving", rim=True)
    crack(f, (5, -4), (7, -1), (6, 3))
    moss(f, 61, 0.35, [(4, 8, 2), (12, -16, 1.8)])
    return [f]


def pillar_b():
    f = Fig()
    shaft(f, 0, 10, jag([(0, 3), (5, 1), (7, 0), (9, 3), (11, 6)]))
    for x in range(3, 13):
        y = min(b for a, b in f.px if a == x)
        f.dot("paving", 4, (x, y), (x, y + 1)); f.dot("paving", 1 if x % 3 else 2, (x, y + 2))
    f.dot("paving", 5, (6, 1), (8, 0))
    pillar_foot(f)
    block(f, 11, 15, 5, 3, 2, 3, 2)
    moss(f, 64, 0.35, [(3, 11, 2)])
    return [f]


def drum(f, x, y, w, r, tilt=0.0):
    """A length of column lying across, its near end to the left; y its lowest row."""
    cells = {}
    for i in range(w):
        for j in range(2 * r + 1):
            v = j / (2.0 * r)
            s = (4, 4, 1, 4, 3, 3, 1, 3, 2, 2, 1, 2, 1)[min(12, int(v * 13))]
            cells[x + r // 2 + i, round(y - 2 * r + j + tilt * i)] = ("paving", s if i < w - 1 else max(1, s - 1))
    for j in range(2 * r + 1):
        for i in range(-r, r + 1):
            d = math.hypot(i / (r * 0.55), (j - r) / (r + 0.3))
            if d <= 1:
                cells[x + r // 2 + i, y - 2 * r + j] = ("paving", 4 if d > 0.72 else 3 if d > 0.3 else 1)
    f.paint(cells)


def pillar_c():
    f = Fig()
    # the capital it lost, then the drums, the nearest last
    f.g(21, 16, ["  44 ", " 4432", "44332", "43322", "43232", "43322", "43232", "33221", " 3221", "  21 "], "paving", rim=True)
    drum(f, 13, 25, 7, 4, 0.12)
    drum(f, 1, 27, 9, 5, -0.12)
    block(f, 13, 27, 4, 1, 1, 3, 3)
    moss(f, 66, 0.35, [(7, 18, 2), (17, 19, 1.6)])
    return [f]


def rubble_a():
    f = Fig()
    block(f, 6, 11, 7, 4, 2, 2, 1); block(f, 13, 14, 5, 3, 2, 2, 2)
    block(f, 1, 16, 6, 4, 2, 3, 3); block(f, 8, 15, 7, 3, 3, 3, 4)
    # a tilted one, and a length of moulding among them
    f.g(13, 13, lean(["444444", "433332", "433132", "433332", "222221"], 0.4), "paving", rim=True)
    f.g(4, 16, ["4444444 ", "33333332", "11111111", "43434342"], "paving", rim=True)
    block(f, 0, 19, 3, 1, 1, 2, 7); f.g(13, 18, ["44", "32"], "paving", rim=True)
    moss(f, 71, 0.3)
    return [f]


def rubble_b():
    f = Fig()
    block(f, 4, 10, 6, 3, 2, 2, 1)
    block(f, 0, 13, 6, 3, 2, 3, 2)
    f.g(6, 8, lean(["444444", "433332", "433132", "433332", "433332", "222221"], 0.35), "paving", rim=True)
    f.dot("paving", 3, (13, 13)); f.dot("paving", 4, (13, 12))
    moss(f, 74, 0.3)
    return [f]


# --- what burns ----------------------------------------------------------------------------------------
def taper(f, x, y, k, h=3, ph=0):
    """A candle's flame, foot at (x, y): one wide, it bends and stretches, with a flick at its side."""
    t = (k + ph) / float(FRAMES)
    top = h + (1 if wave(t) > 0.4 else 0)
    sway = round(0.8 * wave(t, 0.2))
    for j in range(top):
        f.put(x + (sway if j == top - 1 else 0), y - j, "glow", 5 if j == 0 else 4 if j < top - 1 else 3)


def lamp(k):
    f = Fig()
    t = k / float(FRAMES)
    # foot and post
    for y in range(0, 10):
        f.dot("ruin_iron", 4, (7, y)); f.dot("ruin_iron", 2, (8, y))
    f.g(4, 9, ["  4432  ", "  2221  ", "  4332  ", "  4332  ", " 443322 ", "44433322", "22222221"], "ruin_iron")
    f.g(5, 2, ["344432", " 2221 "], "ruin_iron")
    f.dot("rust", 3, (7, 7), (7, 12)); f.dot("rust", 2, (8, 6), (8, 13), (6, 14))
    # the arms under the head
    f.g(3, -4, ["4        2", "34      32", " 34    32 ", "  344332  "], "ruin_iron", rim=True)
    # the head: glass between ribs under a pointed cap
    f.g(3, -16, [
        "    43    ",
        "    43    ",
        "   4432   ",
        "  443322  ",
        " 44333222 ",
        "3322222211",
        " 3bccccb2 ",
        " 3bccccb2 ",
        " 3bccccb2 ",
        " 3bccccb2 ",
        "  3bccb2  ",
        "  333222  ",
    ], "ruin_iron", "glow", rim=True)
    sway = round(0.7 * wave(t))
    tall = 4 if wave(t, 0.15) > -0.3 else 3
    for j in range(tall):
        y = -6 - j
        f.dot("glow", 5 if j < 3 else 4, (7 + (sway if j > 1 else 0), y))
        if j < 3:
            f.dot("glow", 5 if j == 1 else 4, (8 + (sway if j > 1 else 0), y))
    f.dot("glow", 4, (6, -7 - k % 2), (9, -8 + k % 3 // 2))
    return f


def wayside(k):
    f = Fig()
    f.g(4, 16, ["  444443   ", " 43333332  ", "4433233321 ", "2222222211 "], "paving")
    for y in range(8, 17):
        f.dot("paving", 4, (7, y)); f.dot("paving", 3, (8, y), (9, y), (10, y)); f.dot("paving", 2, (11, y)); f.dot("paving", 1, (12, y))
    f.dot("paving", 1, (8, 11), (9, 12), (10, 11), (9, 14))
    # the niche under its gable
    f.g(2, -6, [
        "       44       ",
        "      4433      ",
        "     443332     ",
        "    44333332    ",
        "   4433113332   ",
        "  443311113332  ",
        " 44331111113322 ",
        "2433111111113321",
        " 43311111111332 ",
        " 43311111111332 ",
        " 43311111111332 ",
        " 43311111111332 ",
        " 43311111111332 ",
        "4444444444444433",
        "2222222222222221",
    ], "paving", rim=True)
    # three candles, and the light they throw on the stone
    for x, y in ((6, 0), (7, -1), (12, -1), (13, 0), (6, 4), (13, 4), (6, 3), (13, 2)):
        f.dot("glow", 1, (x, y))
    lit = k % FRAMES in (1, 2, 4)
    f.dot("glow", 2 if lit else 1, (8, -1), (11, -1), (9, -2), (10, -2))
    for x, h, ph in ((7, 2, 0), (9, 4, 2), (12, 1, 4)):
        for j in range(h):
            f.dot("ruin_wax", 4 if j == h - 1 else 3, (x, 6 - j))
        taper(f, x, 6 - h, k, 3, ph)
    f.dot("ruin_wax", 3, (10, 6), (6, 6)); f.dot("ruin_wax", 2, (7, 7), (12, 7), (12, 8))
    moss(f, 81, 0.3, [(6, 17, 1.6)])
    return f


def candles(k):
    f = Fig()
    f.g(-1, 9, ["   222222222  ", " 222332223322 ", "  1222222221  "], "ruin_wax")
    for x, w, h, y, ph in ((5, 2, 8, 9, 1), (1, 2, 4, 10, 0), (9, 2, 5, 10, 3), (4, 1, 1, 11, 4), (7, 1, 2, 11, 5)):
        f.paint({(x + i, y - j): ("ruin_wax", (3 if i == 0 else 1) if j < h - 1 else 4 - i) for i in range(w) for j in range(h)})
        taper(f, x, y - h, k, 3 if w > 1 else 2, ph)
    f.dot("ruin_wax", 3, (6, 4), (10, 7), (2, 8))
    return f


# --- iron ----------------------------------------------------------------------------------------------
def spear(f, x, y0, y1, dark=0):
    for y in range(y0 + 3, y1 + 1):
        f.put(x, y, "ruin_iron", 4 - dark if y % 5 else 3)
    f.g(x - 1, y0, [" 4 ", "343", " 3 "], "ruin_iron")


def tiled(f, n, cell):
    """The figure as an image cut at its canvas sides, so no outline falls between one length and the next."""
    im = f.render(cell, (cell - n) // 2)
    a = (cell - n) // 2
    for y in range(cell):
        for x in range(cell):
            q = (x - a, y - a)
            # no line on the shaded side of a bar either: the gaps must stay open
            shut = q in f.px or any((q[0] + i, q[1] + j) in f.px for i, j in ((1, 0), (0, 1), (0, -1)))
            if not a <= x < a + n or not shut:
                im.putpixel((x, y), (0, 0, 0, 0))
    return im


def rails(f, x0, x1, y, step=3):
    for x in range(x0, x1 + 1):
        f.put(x, y, "ruin_iron", step + (x % 8 == 2)); f.put(x, y + 1, "ruin_iron", 1)


def fence_a():
    f = Fig()
    for i, x in enumerate((1, 5, 9, 13)):
        spear(f, x, 2 if i % 2 else 3, 15)
    rails(f, 0, 15, 6); rails(f, 0, 15, 12)
    f.dot("rust", 3, (4, 6), (9, 10), (13, 14)); f.dot("rust", 2, (5, 13), (6, 6), (12, 12), (1, 9), (15, 12))
    return [tiled(f, 16, 32)]


def fence_b():
    f = Fig()
    spear(f, 1, 3, 15)
    rails(f, 0, 5, 12); rails(f, 0, 3, 6)
    f.limb([(4, 7), (5, 9), (5, 10)], "ruin_iron", 1, 0)
    f.limb([(4, 15), (6, 9), (9, 5)], "ruin_iron", 1, 0)
    f.dot("ruin_iron", 4, (10, 4), (10, 3), (9, 4), (11, 2), (11, 3))
    f.limb([(9, 15), (9, 12)], "ruin_iron", 1, 0)
    f.dot("rust", 3, (9, 11))
    spear(f, 13, 4, 15)
    rails(f, 12, 15, 12); rails(f, 13, 15, 6)
    f.dot("rust", 3, (3, 6), (12, 12), (13, 9)); f.dot("rust", 2, (1, 10), (5, 12), (14, 13), (6, 9))
    return [tiled(f, 16, 32)]


def gate():
    f = Fig()
    for x0, s in ((0, 91), (24, 95)):
        ashlar(f, area(x0 + 1, x0 + 6, lambda x: 2, 29), 29, 12, 5, s, top=0)
        slab(f, x0 - 1, x0 + 8, 28, 4, 1)
        slab(f, x0 - 1, x0 + 8, 0, 3, 2)
        f.g(x0 + 1, -8, ["  44  ", " 4433 ", " 4332 ", " 3321 ", "  32  ", " 4433 ", "444332", "333221"], "paving", rim=True)
        f.g(x0 + 2, 8, [" 11 ", "1331", " 11 ", " 1  ", " 1  "], "paving")
    # the leaf, dropped on its lower hinge and swung towards us
    drop = lambda x: round((x - 8) * 0.34)
    for i, x in enumerate((9, 13, 17)):
        spear(f, x, 2 + drop(x) + (0, -2, 0)[i], 27 + drop(x) - (1 if i == 2 else 0))
    for x in range(8, 19):
        for y in (8, 17, 25):
            f.put(x, y + drop(x), "ruin_iron", 4 if x % 4 else 3); f.put(x, y + 1 + drop(x), "ruin_iron", 1)
    f.dot("rust", 3, (7, 8), (7, 25), (8, 8), (13, 20), (17, 15)); f.dot("rust", 2, (8, 25), (13, 23), (13, 24), (9, 14), (17, 26))
    # hinges left bare on the other post
    f.dot("rust", 3, (24, 9), (23, 9), (24, 24), (23, 24)); f.dot("rust", 1, (24, 10), (24, 25))
    crack(f, (28, 13), (27, 17), (29, 21))
    moss(f, 92, 0.33, [(2, 24, 2), (30, 4, 1.8)])
    return [f]


# --- cloth ---------------------------------------------------------------------------------------------
def banner(k):
    f = Fig()
    t = k / float(FRAMES)
    for y in range(-16, 18):
        f.dot("bark", 4 if y % 7 else 2, (3, y)); f.dot("bark", 2, (4, y))
    f.g(1, 16, [" 4444 ", "443332", "322221"], "paving", rim=True)
    f.shift(0, 1)
    f.g(2, -19, [" 4 ", "343", "343", " 3 "], "ruin_gold", rim=True)
    # the cloth, from a bar; the wind goes down it
    hem = [24, 27, 23, 22, 26, 28, 25, 20, 23, 26, 27, 22, 19]
    cells = {}
    for i in range(13):
        for j in range(hem[i]):
            u = wave(t, -j * 0.035 - i * 0.03)
            sway = round((j / 27.0) ** 1.3 * 1.7 * u)
            fold = wave(t, -i * 0.13 - j * 0.02)
            s = 4 if fold > 0.8 else 2 if fold < -0.45 else 3
            if j == 0 or i == 12:
                s = 2
            if j >= hem[i] - 2:
                s = 1
            q = (6 + i + sway, -12 + j)
            cells[q] = ("ruin_red", s)
            if j == 2 and i % 2 == 0 or j == 1:
                cells[q] = ("ruin_gold", 2 if j == 1 else 1)
            # the device: a ring with rays, a drop under it
            dx, dy = i - 6, j - 11
            d = math.hypot(dx, dy)
            ray = d > 3.6 and d < 5.8 and (dx == 0 or dy == 0 or abs(dx) == abs(dy))
            if 1.7 < d < 3.2 or ray or dx == 0 and dy in (7, 8, 9):
                cells[q] = ("ruin_gold", max(2, min(4, s)))
    for i, j in ((10, 17), (10, 18), (11, 18), (2, 19), (2, 20)):  # moth holes
        cells = {q: c for q, c in cells.items() if q != (6 + i, -12 + j)}
    f.paint(cells)
    f.limb([(1, -13), (19, -13)], "bark", 2, 0)
    f.dot("ruin_gold", 3, (0, -13), (20, -13))
    return f


def urn():
    f = Fig()
    f.g(0, -4, [
        "     44     ",
        "    4433    ",
        "   443322   ",
        "  44444432  ",
        "  22222211  ",
        "   433332   ",
        "444433332222",
        "4 44333322 2",
        "4 41311312 2",
        "344311313221",
        "  33333322  ",
        "   333221   ",
        "    4322    ",
        "   444332   ",
        "  44333322  ",
        "  22222211  ",
    ], "paving")
    moss(f, 97, 0.25, [(8, 0, 1.2)])
    return [f]


def bench():
    f = Fig()
    for x in (2, 17):
        f.g(x, 15, ["43332", " 4332", " 4332", " 4332", "43332", "44432", "33221"], "paving")
    f.dot("paving", 1, *[(x, 15) for x in range(3, 21)])
    slab(f, 0, 23, 10, 6, 3)
    f.dot("paving", 3, (4, 11), (5, 11), (13, 10), (14, 10), (18, 12)); f.dot("paving", 5, (1, 10), (2, 10))
    f.cut((23, 10), (22, 10), (23, 11))
    crack(f, (15, 10), (14, 12), (15, 15))
    f.shift(0, 2)
    moss(f, 99, 0.3, [(20, 13, 1.8)])
    return [f]


def build():
    burn = lambda fn: [fn(k) for k in range(FRAMES)]
    for kind, n, cell, figs in (
            ("grave_a", 16, 32, grave_a()), ("grave_b", 16, 32, grave_b()), ("grave_c", 16, 32, grave_c()), ("grave_d", 16, 32, grave_d()),
            ("tomb", 32, 48, tomb()), ("obelisk", 20, 64, obelisk()), ("saint_a", 24, 68, saint_a()), ("saint_b", 24, 48, saint_b()),
            ("arch", 48, 68, arch()), ("wall_a", 40, 56, wall_a()), ("wall_b", 32, 48, wall_b()), ("wall_c", 24, 48, wall_c()),
            ("pillar_a", 16, 60, pillar_a()), ("pillar_b", 16, 32, pillar_b()), ("pillar_c", 28, 44, pillar_c()),
            ("rubble_a", 20, 36, rubble_a()), ("rubble_b", 14, 28, rubble_b()),
            ("lamp", 16, 56, burn(lamp)), ("wayside", 20, 44, burn(wayside)), ("candles", 12, 32, burn(candles)),
            ("fence_a", 16, 32, fence_a()), ("fence_b", 16, 32, fence_b()), ("gate", 32, 60, gate()),
            ("banner", 20, 68, burn(banner)), ("urn", 12, 32, urn()), ("bench", 24, 40, bench())):
        PACK.add(kind, n, cell, {"idle": figs})
