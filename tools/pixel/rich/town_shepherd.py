"""The Shepherd's town: five small buildings of bone, hide and rough stone that stand wall to wall. A miner, an oil
pump, and three that put beasts on the reels. Each has one big emblem and one thing that moves. See docs/rich-style.md."""
import math
import core
from core import Fig, PACK
from beasts import mass, spike, tube
from missions import TAU, wave, rib
from annexes import stones
import missions_more  # its ramps


def trimmed(f, n):
    """Nothing past the footprint: these stand wall to wall."""
    f.px = {q: c for q, c in f.px.items() if 0 <= q[0] < n and q[1] < n}
    return f


def oval(cx, cy, rx, ry):
    """Every pixel of an oval as (x, y, distance 0..1)."""
    for y in range(int(cy - ry - 1), int(cy + ry + 2)):
        for x in range(int(cx - rx - 1), int(cx + rx + 2)):
            d = math.hypot((x - cx) / rx, (y - cy) / ry)
            if d <= 1:
                yield x, y, d


# --- the miner -------------------------------------------------------------------------------------------
# 0-5 the grub, A-e its head, F-j ore, K-o jaws, P-t eye.
GRUB = [
    "     ghiih    ",
    "  o ghijjih o ",
    " no ghiijih on",
    " nn gghiihg nn",
    " mnn ghhhg nnm",
    "  mnnbbbbbnnm ",
    "   mbcdddcbm  ",
    "   bcddccq#b  ",
    "   bbccccpbb  ",
    "   3bbbbbbb2  ",
    " bb34444333 bb",
    "  344443333 b ",
    "  233333322   ",
    "   1111111    ",
    "bb344443333 bb",
    " 34444433332 b",
    " 23333333322  ",
    "  111111111   ",
    " 34444433332  ",
    " 34444433332  ",
]


def grub_hole(k):
    f = Fig()
    down = (0, 0, 2, 7, 14, 14, 7, 2)[k]
    # the far rim, and the dark
    for x, y in ((1, 7), (5, 6), (9, 6), (12, 7)):
        f.g(x, y, ["344", "233", "122"], "beast_moor", rim=True)
    f.paint({(x, y): ("beast_ember", 0) for x, y, d in oval(7.5, 10.5, 6.6, 3.2)})
    # who digs
    cells = {(1 + i, -6 + down + j): c for (i, j), c in core.keyed(GRUB, ["beast_cream", "beast_coal", "copper", "bone", "beast_amber"]).items()}
    f.paint({(x, y): c for (x, y), c in cells.items() if y < 12})
    # the near rim, over it
    for x, y in ((-1, 9), (13, 9), (0, 12), (4, 13), (8, 13), (12, 12)):
        f.g(x, y, ["3444", "2334", "1223"], "beast_moor", rim=True)
    # what it has brought up
    f.g(10, 11, [" 34  ", "34453", "23342", "12231"], "copper", rim=True)
    f.g(1, 13, ["45 ", "344", "223"], "copper", rim=True)
    return trimmed(f, 16)


# --- the oil pump ----------------------------------------------------------------------------------------
def bile_pump(k):
    f = Fig()
    s = (0.2, 0.8, 1.0, 0.4, -0.4, -0.9, -1.0, -0.4)[k]
    # the pipe out of its crown
    tube(f, [(11, 1), (13, -6), (25, -6), (27, 0), (27, 6)], (3.4, 2.8, 2.4, 2.4, 2.4), "beast_wine")
    f.dot("beast_wine", 1, *[(x, y) for x in (17, 21) for y in range(-8, -3)])
    # the bladder, a heart with its point in the basin
    cx, cy = 11.5, 9
    rx, ry = 9.4 + 1.3 * s, 11.0 + 1.0 * s
    cells = {}
    for y in range(-4, 26):
        for x in range(-1, 25):
            u, v = (x - cx) / rx, (y - cy) / ry
            if (u / (1.0 - 0.35 * max(0, v))) ** 2 + v * v <= 1:
                cells[x, y] = ("beast_wine", 4 if u + v < -0.75 else 3 if u + 1.2 * v < 0.35 else 2)
    f.paint(cells)
    f.dot("beast_wine", 5, (7, 3), (8, 3), (6, 4), (7, 4), (6, 5))
    # veins, and the two pairs of ribs that hold it
    f.dot("beast_wine", 1, (14, 3), (14, 4), (14, 5), (15, 6), (15, 7), (15, 8), (16, 9), (16, 10), (14, 9), (13, 10), (13, 11))
    for m in (-1, 1):
        X = lambda v: 11.5 + m * v
        rib(f, (X(9.5), 27), (X(13.5), 4), (X(4), -1), 5)
        rib(f, (X(9), 28), (X(9), 18), (X(2), 17), 5)
    # the spout, and what it presses out
    f.g(23, 6, ["344444443", "233333332", " 1222221 "], "bone", rim=True)
    w = (3, 3, 4, 5, 4, 3, 2, 2)[k]
    for y in range(9, 26):
        for i in range(w):
            f.put(27 - w // 2 + i, y, "oil", 4 if i == 0 else 3 if i < w - 1 else 2)
    # the basin
    for x, y, d in oval(15.5, 25, 15.5, 4.4):
        if y > 25 or (x, y) not in f.px:
            f.put(x, y, "beast_moor" if d > 0.86 else "oil", 4 if d > 0.86 else 1 if y < 23 else 2)
    r = (1, 1, 2, 3, 4, 3, 2, 1)[k]
    f.dot("oil", 4, *[(x, 25) for x in range(27 - r, 28 + min(r, 2))])
    for x in range(0, 32, 8):
        f.g(x, 26, ["34444443", "34444433", "23333332", "23333322", "12222221", "11222211"], "beast_moor", rim=True)
    return trimmed(f, 32)


# --- the wolves ------------------------------------------------------------------------------------------
WOLF = [  # 0-5 hide, A-e mane, F-j teeth
    "   4   4       ",
    "   34  34      ",
    "  b344 344     ",
    "  bb34444445   ",
    " bbc234444444  ",
    " bcb2344444444 ",
    "bbcb23444444455",
    "bcbb1234444444#",
    "bbcbb12211111# ",
    " bcbbb1233i3i  ",
    " bbcbbb122223  ",
    "  bbbb  1112   ",
]


def kennel(k):
    f = Fig()
    # a hide thrown over bent bones
    f.box(0, 10, 31, 30, "beast_umber", lo=1, hi=2)
    cells = {}
    for y in range(-3, 11):
        half = 16 if y > 4 else 16 - (5 - y) * 0.9 - max(0, -y) * 1.3
        for x in range(32):
            if abs(x - 15.5) <= half:
                cells[x, y] = ("beast_umber", (4 if y < 0 else 3) - (x > 22) - (y > 6))
    f.paint(cells)
    for x in (7, 23):  # tent bones through it
        f.limb([(x, 9), (x, -4)], "bone", 2, 0)
    for y in (0, 3, 6):  # and a lace down the seam
        f.dot("bone", 4, (14, y), (17, y), (15, y + 1), (16, y + 1))
    # two ways in
    for x0 in (3, 18):
        f.paint({(x, y): ("beast_ember", 0) for x in range(x0, x0 + 11) for y in range(13, 30)})
    for x in (0, 14, 29):  # posts
        f.box(x, 14, x + (3 if x == 14 else 2), 29, "bone", lo=2, hi=4)
    # who lives there
    dy = -1 if k in (2, 3, 4) else 0
    f.g(3, 17 + dy, WOLF, "beast_ash", "beast_coal", "bone", rim=True)
    f.eye(11, 22 + dy, "beast")
    if k != 6:
        for x in (20, 25):
            f.g(x, 20, ["34.", "354"] if k not in (5, 7) else ["...", "343"], "beast_amber")
    # flaps of hide over the doors, and the great bone that carries all
    for x0 in (3, 18):
        for i in range(11):
            h = 4 - min(i, 10 - i, 3) + (3 if i in (0, 10) else 1)
            for j in range(h):
                f.put(x0 + i, 13 + j, "beast_wine", 1 if j == h - 1 else 3 if i < 6 else 2)
    f.g(0, 7, [
        " 444                        444 ",
        "34554                      34443",
        "34444444444444444444444444444443",
        "23333333333333333333333333333332",
        "23332                      23322",
        " 222                        222 "], "bone", rim=True)
    stones(f, 0, 16, 29); stones(f, 15, 34, 29)
    # what they have left of dinner
    f.g(9, 27, ["44         44", "455444444554", " 3433333343 ", "33         33"], "bone", rim=True)
    return trimmed(f, 32)


# --- the puffers -----------------------------------------------------------------------------------------
def puffer_pit(k):
    f = Fig()
    cx, cy = 15.5, 16.5
    f.paint({(x, y): ("beast_umber", 1 if y < 9 else 2) for x, y, d in oval(cx, cy, 14.5, 14)})
    f.dot("beast_umber", 3, *[(x, 27) for x in range(6, 10)], *[(x, 26) for x in range(23, 27)], *[(x, 7) for x in range(14, 18)])
    ring = [(cx + 13.5 * math.cos(a), cy + 12.8 * math.sin(a), i) for i in range(14) for a in ((i + 0.5) * TAU / 14,)]

    def edge(near):
        for x, y, i in sorted(ring, key=lambda q: q[1]):
            if (y > cy) != near:
                continue
            f.g(round(x - 2.6), round(y) - 2, [" 3444 ", "344443", "333332", "233322", " 1221 "], "beast_moor", rim=True)
            if i in (0, 6, 8, 12):  # a tooth between the stones
                m = 1 if x > cx else -1
                spike(f, (x - m, y + 1), (x - 2.0 * m, y - 7), 4)
    edge(False)
    for i, (x, y) in enumerate(((9.5, 12.5), (22.0, 12.5), (15.5, 21.0))):
        puff(f, x, y, 5.3 + 1.0 * wave(k / 8.0, i / 3.0))
    edge(True)
    return trimmed(f, 32)


def puff(f, x, y, r):
    """One puffer: a bladder alight, a cap of hide with three spurs, a small snout to the right."""
    for a in (-2.4, -1.75, -1.1):
        spike(f, (x + (r - 1) * math.cos(a), y + (r - 1) * math.sin(a)), (x + (r + 2.4) * math.cos(a), y + (r + 2.4) * math.sin(a)), 2.4)
    cells = {}
    for i, j, d in oval(x, y, r, r):
        u, v = (i - x) / r, (j - y) / r
        cells[i, j] = ("beast_wine", 3 if u < 0.2 else 2) if v < -0.45 else ("beast_amber", 5 if (u + 0.45) ** 2 + (v + 0.1) ** 2 < 0.06 else 4 if u + v < 0.15 else 3 if u + v < 0.9 else 2)
    f.paint(cells)
    f.g(round(x + 5.3) - 3, round(y) - 1, ["344 ", "3#43", "2332"], "beast_wine", rim=True)


# --- the bees --------------------------------------------------------------------------------------------
def nurse_comb(k):
    f = Fig()
    bees = []
    for h in (0, 1):  # each flies half the way round and takes the other's place
        a = TAU * (k / 16.0 + h / 2.0)
        bees.append((15.5 + 11.4 * math.cos(a), -1.5 + 4 * math.sin(a), math.sin(a), k + h))
    for b in bees:
        if b[2] < 0:
            bee(f, *b)
    # its rings, each thick and round, the widest low down
    for i, (y, w) in enumerate(((-9, 5), (-5, 8.5), (0, 11.5), (5, 13.5), (10, 15), (15, 15.5), (20, 15), (25, 13.5))):
        cells = {}
        for j in range(6):
            half = w - (0.8 if j in (0, 5) else 0)
            for x in range(math.ceil(15.5 - half), math.floor(15.5 + half) + 1):
                u = (x - 15.5) / w
                cells[x, y + j] = ("beast_sand", max(1, min(4, (4, 3, 3, 2, 2, 1)[j] - (u > 0.6) + (j == 1 and u < -0.3))))
        f.paint(cells)
    # the door
    g = wave(k / 8.0)
    for x, y, d in oval(15.5, 17.5, 7.4, 7.4):
        f.put(x, y, "beast_sand", 4 if (x - 15.5) + (y - 17.5) < 0 else 2)
    for x, y, d in oval(15.5, 17.5, 5.4, 5.4):
        q = d - 0.12 * g
        f.put(x, y, "beast_amber", 4 if q < 0.35 else 3 if q < 0.6 else 1 if q < 0.85 else 0)
    for i in range(4):
        f.g(i * 8, 27, [" 344443 ", "34444433", "23333332", "23333322", "12222221"], "beast_moor", rim=True)
    for b in bees:
        if b[2] >= 0:
            bee(f, *b)
    return trimmed(f, 32)


def bee(f, x, y, near, k):
    wings = [" 45  45  ", " 344 45  ", "  34 4   "] if k % 2 else ["         ", "444  444 ", " 3444 4  "]
    rows = [w[:8] for w in wings] + [" dgdgdgg", "ddgdgdgg", " cgcgcg "]
    if near > 0:  # it comes round the front the other way
        rows = [r[::-1] for r in rows]
    f.g(round(x) - 4, round(y) - 3, rows, "ice", "beast_amber", "beast_coal", rim=True)


def build():
    PACK.dress = dict(core.BEAST_DRESS)
    each = lambda fn: {"idle": [fn(k) for k in range(8)]}
    PACK.add("grub_hole", 16, 40, each(grub_hole), (12, 0))
    for kind, fn, tip in (("bile_pump", bile_pump, (12, 10)), ("kennel", kennel, (16, 20)), ("puffer_pit", puffer_pit, (16, 14)),
                          ("nurse_comb", nurse_comb, (16, 17))):
        PACK.add(kind, 32, 56, each(fn), tip)
