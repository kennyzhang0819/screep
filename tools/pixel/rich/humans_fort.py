"""The Guard Tower, the Rigger, the Saboteur and the Minelayer, and the mine it leaves behind: all at their final size out of parts
drawn once and stamped (unit_ground_brush.py), so that only the pose changes; limbs bend, wheels turn."""
import functools, math
import fx, sizes
from beast_titan_brush import Place
from core import Tool
from unit_ground_brush import Iron, add, cloth, once

HERE = Place()
DARK, WHITE = ("cloth_dark", 0), ("mech_pale", 5)
wave = lambda t, ph=0.0: math.sin(math.tau * (t + ph))


def limb(s, pts, ramp, w=2, dark=0, dim=9):
    """A sleeve or a trouser leg along its joints, as thick all the way, lit on its upper side."""
    cells = {}
    for a, b in zip(pts, pts[1:]):
        n = max(1, int(max(abs(b[0] - a[0]), abs(b[1] - a[1])) * 2))
        for i in range(n + 1):
            x, y = (a[q] + (b[q] - a[q]) * i / n for q in (0, 1))
            x0, y0 = math.floor(x - (w - 1) / 2 + 0.5), math.floor(y - (w - 1) / 2 + 0.5)
            for j in range(w):
                for k in range(w):
                    step = 3 - dark + (j == 0 and k > 0) - (k == 0 and j == w - 1)
                    q = (x0 + k, y0 + j)
                    cells[q] = (ramp, max(1, step, cells.get(q, (0, 0))[1]))
    s.lay(cells, dim)


def bent(a, b, up, down, side=1):
    """Where the joint between two bones of these lengths lies."""
    d = max(0.1, math.dist(a, b))
    d1 = min(d, up + down - 0.01)
    k = (up * up - down * down + d1 * d1) / (2 * d1)
    h = math.sqrt(max(0.0, up * up - k * k)) * side
    ux, uy = (b[0] - a[0]) / d, (b[1] - a[1]) / d
    return (a[0] + ux * k + uy * h, a[1] + uy * k - ux * h)


def letters(rows, *ramps):
    s = Iron()
    s.letters(0, 0, rows, ramps)
    return s


def step_of(k, long, high):
    """Where a foot is at `k` of its stride: back along the ground, then forward through the air."""
    k %= 1.0
    if k < 0.5:
        return long * (1 - 4 * k), 0
    u = (k - 0.5) * 2
    return long * (2 * u - 1), round(high * math.sin(math.pi * u))


# --- Guard Tower ---
T_N = 32


@once
def footing():
    """Courses of dressed stone, wider to the ground."""
    s = Iron()
    for y, x0, x1, cuts in ((28, 2, 29, (8, 15, 22)), (25, 4, 27, (11, 19))):
        xs = [x0, *cuts, x1 + 1]
        for i, (a, b) in enumerate(zip(xs, xs[1:])):
            s.plate([(a, y), (b - 0.5, y), (b - 0.5, y + 3.4), (a - (i == 0), y + 3.4)], "cloth", 3 if i < len(xs) - 2 else 2)
    s.dots("cloth", 1, (6, 30), (12, 29), (19, 30), (25, 29), (8, 27), (23, 26))
    s.dots("cloth", 4, (10, 28), (17, 29), (14, 25))
    return s


@once
def shaft():
    s = Iron()
    # buttresses, stepped, each under a gold cap
    for m in (-1, 1):
        X = lambda x: 15.5 + m * x
        s.plate([(X(6), 12), (X(9), 15), (X(9), 18), (X(12.4), 22), (X(12.4), 27), (X(6), 27)], "mech", 3 if m < 0 else 2, fold=((X(9.6), 13), (X(9.6), 27)))
        s.trim((X(9), 15), (X(8), 14)); s.trim((X(12), 21), (X(10), 19))
    # below, dark timber between iron bands
    s.plate([(8, 14), (23, 14), (23, 26), (8, 26)], "wood", 2)
    for x in range(10, 23, 3):
        s.by([(x, y) for y in range(14, 26)], -1)
        s.by([(x + 1, y) for y in range(14, 26) if (y * 7 + x) % 5], 1)
    s.plate([(7, 14), (24, 14), (24, 16), (7, 16)], "mech", 3)
    s.plate([(8, 21), (23, 21), (23, 23), (8, 23)], "mech_dark", 3)
    s.rivets((9, 14), (13, 14), (18, 14), (22, 14), (9, 21), (22, 21))
    # a low door in the timber
    s.plate([(12, 27), (12, 21), (15.5, 17.4), (19, 21), (19, 27)], "mech_pale", 2)
    s.plate([(13.4, 27), (13.4, 21.4), (15.5, 19), (17.6, 21.4), (17.6, 27)], "mech_dark", 1)
    s.dots("gold", 4, (17, 24))
    # above, riveted plate
    s.plate([(9, 3), (22, 3), (23, 14), (8, 14)], "mech", 3, fold=((18, 3), (19, 14)))
    s.seam((9, 9), (12, 9)); s.seam((19, 8), (22, 8))
    s.rivets((10, 6), (10, 12), (21, 6), (21, 11))
    return s


@once
def lancet():
    """One tall window with a lamp behind it, in a pale frame that comes to a point."""
    return letters(["   d   ", "  cmc  ", " cmnmc ", " bmnmc ", " bnonc ", " bnonc ", " bnonc ", " bnonc ", " bmnmc ", " bmmmc ", "bcccccc"],
                   "mech_dark", "mech_pale", "gold", "fire")


@once
def crown():
    """The platform on its brackets, and the battlement with a slit in every merlon."""
    s = Iron()
    for x, m in ((8, -1), (13, -1), (18, 1), (23, 1)):
        s.plate([(x - 1.2, 1), (x + 1.2, 1), (x + 1.2 - m * 0.8, 6), (x - 1.2 - m * 0.8, 6)], "wood", 3)
    s.plate([(4, -2), (27, -2), (26, 2), (5, 2)], "mech", 3)
    s.trim((5, 2), (26, 2))
    for i, x in enumerate((3, 10, 17, 24)):
        s.plate([(x, -1), (x, -5), (x + 1.6, -6.6), (x + 2.4, -6.6), (x + 4, -5), (x + 4, -1)], "mech_pale" if i < 3 else "mech", 2 if i < 3 else 3)
        s.dots("cloth_dark", 0, (x + 2, -4), (x + 2, -3))
    return s


@once
def staff():
    s = Iron()
    s.dots("wood", 4, *[(5, y) for y in range(-20, -4)])
    s.dots("wood", 2, *[(6, y) for y in range(-20, -4)])
    s.dots("gold", 4, (5, -21), (6, -21), (4, -21), (5, -6), (6, -6)); s.dots("gold", 5, (5, -22))
    return s


@once
def pennant(i):
    """A long red tongue that streams back from the staff."""
    s = Iron()
    for x in range(11):
        y = round(1.3 * wave(i / 6, x * 0.11) * min(1, x / 4))
        high = 5 - x // 3
        for j in range(high):
            s.dots("red", 4 if j == 0 else 2 if j == high - 1 else 3, (-x, y + j + x // 6))
    s.dots("gold", 4, (0, 0), (0, 1), (0, 2), (0, 3), (0, 4))
    return s


@once
def arbalest(pull, turn):
    """A repeating crossbow on a pivot, level: a box of bolts over the stock, the bow at its head. (0, 0) is the pivot."""
    s = Iron()
    b = pull * 2.4
    s.plate([(-11, -2), (-6, -2.4), (14, -2.4), (14, 2), (-3, 2.4), (-7, 3), (-11, 5), (-13, 4)], "mech", 3, fold=((-12, 0.6), (14, 0.6)))
    for m in (-1, 1):  # string, then bow
        s.stroke(HERE, ((11 - b, m * 8), (10 - pull * 9, -1)), "ice", 5 if m < 0 else 4)
    for m in (-1, 1):
        s.spine(HERE, ((14, m * 1), (16 - b * 0.2, m * 5), (12 - b, m * 9)), 3.2, 1.8, "mech_pale", 3 if m < 0 else 2, 4)
        s.dots("gold", 4, (12 - b, m * 9), (11 - b, m * 9), (15 - b * 0.2, m * 5), (16 - b * 0.2, m * 5))
    s.plate([(12, -2.6), (17, -2.2), (19, 0), (17, 2.2), (12, 2.6)], "mech_dark", 3)
    for x in (-6, 4, 11):
        s.plate([(x, -2.6), (x + 1.4, -2.6), (x + 1.4, 2.6), (x, 2.6)], "gold", 3)
    # the box, open at the side: bolts lie in it, and sink as they go
    s.plate([(-5, -10), (5, -10), (5, -2), (-5, -2)], "wood", 3)
    s.plate([(-3.4, -9), (3.4, -9), (3.4, -3), (-3.4, -3)], "mech_dark", 1)
    for i in range(3):
        y = -8 + i * 2 + round(turn * 2) % 2
        s.dots("wood", 5, *[(x, y) for x in range(-3, 2)]); s.dots("mech_pale", 5, (2, y), (3, y))
    s.trim((-5, -10), (5, -10))
    return s


@once
def quarrel(at):
    s = Iron()
    s.stroke(HERE, ((at, -1), (at + 10, -1)), "wood", 5)
    s.letters(at + 10, -2, ["34 ", "3455", "23 "], ("mech_pale",))
    return s


@once
def trestle():
    s = Iron()
    s.plate([(-4, 7), (-1.8, 0), (1.8, 0), (4, 7)], "mech_dark", 3, fold=((0, 0), (0, 7)))
    s.dots("gold", 5, (0, 2))
    return s


@once
def blaze(i):
    s = Iron()
    s.letters(0, -3, [["   n   ", " n o n ", "  noon ", "noooonn", "  noon ", " n o n ", "   n   "], ["  n   ", "n   m ", "  on  ", "nno  m", "  n   ", "n   m "]][i], ("fire",) * 4)
    return s


def tower(t=0, pull=1.0, turn=0.0, back=0, loaded=True, flash=None):
    s = Iron()
    s.stamp(pennant(t), (4, -20))
    s.stamp(staff())
    s.stamp(trestle(), (18, -10))
    s.stamp(arbalest(pull, turn), (18 - back, -13))
    if loaded:
        s.stamp(quarrel(11 - round(pull * 2)), (18 - back, -12))
    s.stamp(footing())
    s.stamp(shaft())
    s.stamp(lancet(), (12, 4))
    s.stamp(crown())
    if flash is not None:
        s.stamp(blaze(flash), (35 - back, -13), 0)
    return s


# --- people ---
def eye(s, x, y):
    s.px[x, y] = s.px[x, y + 1] = WHITE
    s.px[x + 1, y] = s.px[x + 1, y + 1] = DARK


# --- Rigger ---
R_N = 24
WRENCH = Tool([
    "..................3444.",
    "................334445.",
    "...............23344...",
    "g44444444444444334.....",
    "h333333333333333334....",
    "g22222222222222223.....",
    "...............22334...",
    "................222333.",
    "..................2223.",
], ["mech_pale", "gold", "gold"], (3, 4))
TORCH = Tool([
    ".34....",
    "ghh3445",
    "gghh234",
    ".22....",
], ["mech", "gold", "gold"], (1, 2), tip=(7, 1.4))
FLAMES = (  # a pilot light, then the working flame as it licks
    [" m  ", "oonm"],
    ["  mmm   ", "nnnnmm  ", "ooooonnmm", "nnnnmm  ", "  mm    "],
    [" mmm    ", "nnnnnmm ", "ooooonnnmm", "nnnmmm  ", "   m    "],
    ["  mm    ", "nnnmmm  ", "oooooonmm", "nnnnnmm ", " mmm    "],
)


@once
def r_head():
    s = letters([
        "         44 ",
        "       33kl4",
        "  3445 3kkl4",
        " 34455433kk4",
        "2333ghhh5334",
        "2233ghbccdd ",
        "1222gbbccdd ",
        " 122bbbccddd",
        "  1abbbccd  ",
        "    aabbc   ",
    ], "mech", "skin", "gold", "ice")
    eye(s, 8, 6)
    return s


@once
def r_body():
    return letters([
        "   pqrsr   ",
        "  pqqrrss  ",
        " 23344455  ",
        " 233445555 ",
        " 223344455 ",
        " 122333444 ",
        " bcchicddd ",
        " lmmkmmnnm ",
        " klmkllmmm ",
    ], "mech", "leather", "gold", "cloth", "red")


@once
def r_pads():
    return letters([
        "  345  ",
        " 34455 ",
        "3344455",
        "2333444",
        "ghhiihh",
        " 12233 ",
    ], "mech", "gold", "gold")


@once
def r_pack():
    """A gas bottle strapped to a tool chest."""
    return letters([
        "  hi    ",
        " 3455   ",
        "  gh    ",
        " 2344   ",
        "233445  ",
        "ghhiih34",
        "23344533",
        "23344544",
        "233445hi",
        "233445gh",
        "ghhiih34",
        "22334433",
        " 2233 22",
    ], "mech_dark", "gold", "gold")


@once
def r_boot(dark):
    return letters(["2344 ", "233445", "122334"], "mech" if not dark else "mech_dark")


@once
def r_greave(dark):
    return letters(["2345", "2344", "1234"], "mech" if not dark else "mech_dark")


def leg(s, hip, foot, w, cloth, boot, dark, up, down, plate=None):
    """`foot` is the ankle's place. The boot is a stamp on its end."""
    knee = bent(hip, foot, up, down, 1)
    limb(s, [hip, knee, foot], cloth, w, dark)
    if plate:
        k = (knee[0] * 0.55 + foot[0] * 0.45 + 0.5, knee[1] * 0.55 + foot[1] * 0.45)
        s.stamp(plate, (round(k[0] - 1), round(k[1] - 2)))
    s.stamp(boot, (round(foot[0]) - 1, round(foot[1])))


def rigger(feet=((7, 0), (13, 0)), d=(0, 0), wrench=((13, 15), -134, (8, 17)), torch=((20, 15), 0, (15, 18)), flame=0, spark=None, over=False):
    """`feet`: where along the ground and how high; `wrench`, `torch`: the hand that holds it, its turn and the elbow; `over`: the wrench before his head."""
    s = Iron()
    dx, dy = d
    s.stamp(r_pack(), (-2 + dx, 6 + dy))
    th, tdeg = (torch[0][0] + dx, torch[0][1] + dy), torch[1]
    a, c = (3 + dx, 15 + dy), (th[0] - 3, th[1] + 1)  # the hose from the bottle to the torch
    s.lay({q: ("red", 3 if i % 3 else 2) for i, q in enumerate(dict.fromkeys((round(a[0] + (c[0] - a[0]) * i / 30), round(a[1] + (c[1] - a[1]) * i / 30 + 4 * math.sin(math.pi * i / 30))) for i in range(31)))}, 0)
    for foot, hx, dark in ((feet[1], 13, 1), (feet[0], 9, 0)):
        leg(s, (hx + dx * 0.5, 16 + dy), (foot[0] + 1, 21 - foot[1]), 4, "cloth_dark", r_boot(dark), dark, 3, 3, r_greave(dark))
    s.lay(dict(TORCH.at(th, tdeg)), 9)
    tip = TORCH.turn(TORCH.tip, th, tdeg)
    s.lay(dict(Tool(FLAMES[flame], ["ice"] * 4, (0, len(FLAMES[flame]) // 2)).at(tip, tdeg)), 0)
    wh, wdeg = (wrench[0][0] + dx, wrench[0][1] + dy), wrench[1]
    s.stamp(r_body(), (5 + dx, 8 + dy))
    limb(s, [(14 + dx, 12 + dy), (torch[2][0] + dx, torch[2][1] + dy), th], "cloth", 3, 1)  # the far arm, before his chest
    s.letters(round(th[0]) - 1, round(th[1]) - 1, ["cdd", "cdd", "bcc"], ("leather", "leather"))
    if not over:
        s.lay(dict(WRENCH.at(wh, wdeg)), 9)
    s.stamp(r_head(), (6 + dx, dy - 1))
    if over:
        s.lay(dict(WRENCH.at(wh, wdeg)), 9)
    limb(s, [(7 + dx, 12 + dy), (wrench[2][0] + dx, wrench[2][1] + dy), wh], "cloth", 3, 0)
    s.stamp(r_pads(), (3 + dx, 8 + dy))
    s.letters(round(wh[0]) - 1, round(wh[1]) - 1, ["cdd", "cdd", "bcc"], ("leather", "leather"))
    if spark is not None:
        for i in range(5):
            u = (spark / 4 + i * 0.37) % 1
            s.dots("gold" if i % 2 else "fire", 5 if u < 0.5 else 4, (tip[0] + 7 + u * (3 + i % 3), tip[1] + (i - 2) * 1.6 * u + 5 * u * u))
    return s


# --- Saboteur ---
S_N = 20
BOMB = ["  gi  ", " 2334 ", "223553", "112343", "111223", " 1112 "]


@once
def s_hood():
    return letters([
        "   bcdd  ",
        " bccddde ",
        "bccdddddd",
        "bccd00000",
        "abcd000j0",
        "abcc000h0",
        " abbc000 ",
        "  aabbc  ",
    ], "cloth_dark", "cloth", "red")


@once
def s_body():
    """A back bent low, a strap across it, the coat's end in rags."""
    return letters([
        "      ccdde ",
        "   bcccdddee",
        " bccddddhhde",
        "bccddddhgddd",
        "bccddchgddd ",
        "abccchgcdc  ",
        "abbchgccb   ",
        "ghhhighh    ",
        "abbcccbc    ",
        " a bcb b    ",
    ], "cloth_dark", "cloth", "leather")


@once
def s_bag():
    """A satchel with the ends of charges in it, a fuse on each."""
    return letters([
        "p  p  p ",
        " p  p  p",
        "hi hi hi",
        "gh gh gh",
        "gg gg gg",
        "bccddccd",
        "bccmndcc",
        "abclmccb",
        "abbccccb",
        " aabbbb ",
    ], "cloth_dark", "leather", "red", "gold", "bone")


def fuse(s, x, y, i, m=1):
    s.dots("bone", 4, (x, y), (x + m, y - 1))
    s.dots("fire", 5, (x + 2 * m, y - 2)); s.dots("fire", 4, (x + 3 * m, y - 2), (x + 2 * m, y - 3))
    s.dots("fire", 3, *[(x + a * m, y + b) for a, b in (((3, -3), (1, -4)), ((4, -1), (3, -4)), ((1, -3), (4, -3)))[i % 3]])


def saboteur(feet=((4, 0), (11, 0)), d=(0, 0), hand=(18, 15), bomb=True, t=0, tail=0.0, side=1):
    """`side`: which way the fuse of his bomb leans."""
    s = Iron()
    dx, dy = d
    leg(s, (8 + dx, 13 + dy), (feet[1][0], 18 - feet[1][1]), 2, "cloth_dark", s_boot(), 0, 3.4, 3.8)
    cells = {}
    for i in range(9):  # the long point of his hood
        for j in range(3 if i < 4 else 2 if i < 7 else 1):
            cells[11 + dx - i, round(4 + dy + i * 0.1 + wave(tail, -i * 0.09) * i * 0.14) + j] = ("cloth", 4 - j)
    s.stamp(s_bag(), (-3 + dx, 5 + dy))
    s.stamp(s_body(), (2 + dx, 6 + dy))
    s.lay(cells, 9)
    leg(s, (5 + dx, 13 + dy), (feet[0][0], 18 - feet[0][1]), 3, "cloth", s_boot(), 1, 3.4, 3.8)
    s.stamp(s_hood(), (10 + dx, 3 + dy))
    h = (hand[0] + dx, hand[1] + dy)
    sh = (11 + dx, 11 + dy)
    limb(s, [sh, bent(sh, h, 4.4, 4.4, -1), h], "cloth", 2, 0)
    if bomb:
        x, y = round(h[0]) - (3 if side < 0 else 0), round(h[1])
        s.letters(x, y - 4, BOMB, ("mech_dark", "gold", "gold"))
        fuse(s, x + (3 if side > 0 else 2), y - 5, t, side)
    s.letters(round(h[0]) - 1, round(h[1]), ["cd", "bc"], ("leather", "leather"))
    return s


@once
def s_boot():
    return letters(["343 ", "2344"], "leather")


# --- Minelayer ---
M_N = 24
AXLES, WR = ((4, 18), (21, 18)), 5


@functools.lru_cache(None)
def spoked(turn, r=WR, spokes=6):
    """An open wheel: a thin tyre and wire, and the ground seen between."""
    px, m = {}, math.ceil(r + 1)
    for y in range(-m, m + 1):
        for x in range(-m, m + 1):
            got = {}
            for i in range(7):
                for j in range(7):
                    u, v = x + (i - 3) / 7, y + (j - 3) / 7
                    e, a = math.hypot(u, v), (math.atan2(v, u) / math.tau - turn) % 1.0
                    up = -v / max(0.1, e)
                    if e > r + 0.4:
                        c = None
                    elif e > r - 0.7:
                        c = ("mech", 2 + (up > 0.3) - (up < -0.5))
                    elif e < 0.9:
                        c = ("gold", 4)
                    else:
                        c = ("mech_pale", 3) if (1 - abs((a * spokes) % 1 - 0.5) * 2) * math.pi / spokes * e < 0.62 else None
                    got[c] = got.get(c, 0) + 1
            best = max(got, key=lambda k: (got[k], str(k)))
            if best:
                px[x, y] = best
    return Iron(px)


@once
def rack():
    """Mines lying on each other before a post, over a chute with the next one on it."""
    s = Iron()
    s.plate([(-1, 1), (1, 1), (1, 16), (-1, 16)], "mech_dark", 3)
    s.plate([(-4, 14), (4, 13), (6, 15), (-3, 16.4), (-8, 21), (-10, 20)], "mech", 3)
    for i in range(4):
        s.letters(-5, 11 - i * 3, ["  3445   ", "23344hj45", " 1122233 "], ("mech", "red", "red"))
    s.plate([(-11, 18.4), (-6.4, 14), (-5, 15.4), (-9.4, 19.6)], "mech_pale", 3)
    s.dots("red", 4, (-8, 16)); s.dots("red", 3, (-7, 16))
    s.trim((-2, 1), (2, 1), step=3)
    return s


@once
def chassis():
    """Bent tube with an engine slung in it."""
    s = Iron()
    s.spine(HERE, ((4, 18), (10, 19.6), (17, 18.4), (18, 10)), 1.6, 1.6, "mech", 3, 3)
    s.spine(HERE, ((4, 18), (7, 13.4), (13, 13), (18, 11)), 1.8, 1.8, "mech_pale", 3, 3)
    s.spine(HERE, ((17.4, 9), (19.4, 13), (21, 18)), 2.0, 1.4, "mech_pale", 3, 3)
    s.plate([(9, 14), (15, 14), (16, 19), (9, 19)], "mech_dark", 3)
    for y in (15, 17):
        s.dots("mech_dark", 1, *[(x, y) for x in range(10, 15)])
    s.dots("gold", 4, (15, 16), (15, 17)); s.dots("gold", 5, (15, 15))
    s.spine(HERE, ((13, 19), (7, 20.6), (1, 20)), 1.6, 1.8, "mech_dark", 3, 5)
    s.plate([(5, 11), (11, 12), (11, 14), (6, 14)], "leather", 3)
    return s


@once
def popgun():
    return letters(["  34      ", "233444444 ", "123333h445", " 12       "], "mech", "gold", "gold")


@once
def driver():
    return letters([
        "   llm m  ",
        " klmmmnn  ",
        "klmmmmnnn ",
        "0llm0000  ",
        " klm0ijhd ",
        " kkb0ghhde",
        "  abbccdd ",
        "   aabbc  ",
    ], "leather", "skin", "cyan", "hair")


@once
def coat():
    return letters([
        "  llmmm  ",
        " lbcdlmee",
        "llbccddhde"[:10],
        " bccdhddd",
        "abccdhdd ",
        "abbccgcc ",
        "abbbccc  ",
    ], "cloth_dark", "cloth_drab", "leather", "red")


def minelayer(turn=0.0, dy=0, lean=0, back=0, t=0, bumps=(0, 0), flash=None):
    s = Iron()
    s.stamp(spoked(turn + 0.04).dimmer(), (AXLES[0][0] + 5, AXLES[0][1] - 1 - bumps[0]))
    b = Iron()
    b.stamp(rack())
    b.stamp(chassis())
    limb(b, [(9, 13), (14, 13.4), (14.6, 17)], "cloth_dark", 3, 0)
    b.letters(14, 17, ["343 ", "2344"], ("leather",))
    b.stamp(popgun(), (17 - back, 8))
    b.stamp(coat(), (5 + lean // 2, 6))
    b.stamp(driver(), (6 + lean, -1))
    limb(b, [(9 + lean, 9), (12 + lean / 2, 12), (17, 10)], "cloth_drab", 2, 0)
    limb(b, [(17, 10), (17.6, 10)], "leather", 2, 0)
    if flash is not None:
        b.stamp(blaze(flash), (26 - back, 9), 0)
    s.stamp(b, (-(back > 1), dy))
    for (x, y), up in zip(AXLES, bumps):
        s.stamp(spoked(turn), (x, y - up))
    return s


# --- Sergeant ---
G_N = 20
CARBINE = [
    "   34      ",
    "rs3344444h5",
    "qrs2ghh222 ",
    "qp  12     ",
]


def cane(hand, deg):
    """A swagger stick, thin, with a gold knob at one end and a ferrule at the other."""
    s = Iron()
    X = Place(hand, deg)
    s.stroke(X, ((-3, 0), (10, 0)), "wood", 4)
    a, b = X((10, 0)), X((-3, 0))
    s.dots("gold", 4, a, (round(a[0]) + 1, a[1]), (a[0], round(a[1]) + 1)); s.dots("gold", 5, a); s.dots("gold", 3, b)
    return s


@once
def g_head():
    """A high peaked cap with a red band, grey at the temples, and the moustache."""
    s = letters([
        "  344455 ",
        " 233444555",
        "  llmminm ",
        "  11123445",
        "  qbccddd ",
        "  qbccddd ",
        "  qbbccddd",
        "   bbrsssts",
        "    abbcr ",
    ], "cloth_dark", "skin", "gold", "red", "grey")
    eye(s, 5, 4)
    return s


@once
def g_body():
    """Broad in the shoulders; a sash with his medals on it."""
    return letters([
        "  bcccdde ",
        " bccdddmde",
        " bccddmnde",
        " abccmnide",
        " abcmnlhd ",
        "  bmnlicc ",
        "  ffhigff ",
        "  abccbcc ",
    ], "cloth_dark", "cloth", "gold", "red")


@once
def g_roll():
    """The drill book, rolled, and a blanket under it, strapped behind his hip."""
    return letters([
        " cdddee ",
        "bcmcddde",
        "abmccddd",
        "123h3445",
        "012g2334",
    ], "cloth_drab", "bone", "gold", "red")


@once
def g_boot(dark):
    return letters(["343 ", "2344"], "leather") if not dark else letters(["232 ", "1233"], "leather")


def bare_arm(s, sh, hand, dark=0, side=1):
    """A sleeve rolled to the elbow, and the forearm."""
    el = bent(sh, hand, 3.6 - dark, 4.0 - dark, side)
    limb(s, [el, hand], "skin", 2, dark)
    limb(s, [sh, el], "cloth", 3 if not dark else 2, dark)
    s.letters(round(hand[0]) - 1, round(hand[1]), ["cde", "bcd"], ("leather", "skin"))


def sergeant(feet=((5, 0), (10, 0)), d=(0, 0), stick=((6, 13), -142), gun=(14, 13), flash=None):
    s = Iron()
    dx, dy = d
    g = (gun[0] + dx, gun[1] + dy)
    leg(s, (10 + dx, 13 + dy), (feet[1][0] + 1, 18 - feet[1][1]), 3, "cloth_dark", g_boot(1), 0, 2.8, 2.8)
    s.stamp(g_roll(), (-1 + dx, 11 + dy))
    s.letters(g[0] - 2, g[1] - 1, CARBINE, ("mech", "mech", "gold", "mech", "wood"))
    bare_arm(s, (12 + dx, 9 + dy), g, 1, 1)
    leg(s, (7 + dx, 13 + dy), (feet[0][0] + 1, 18 - feet[0][1]), 3, "cloth_dark", g_boot(0), 0, 2.8, 2.8)
    s.stamp(g_body(), (4 + dx, 7 + dy))
    s.stamp(g_head(), (5 + dx, -1 + dy))
    h = (stick[0][0] + dx, stick[0][1] + dy)
    s.stamp(cane(h, stick[1]))
    bare_arm(s, (5 + dx, 9 + dy), h, 0, 1 if h[0] < 9 else -1)
    if flash is not None:
        s.stamp(blaze(flash), (g[0] + 8, g[1]), 0)
    return s


# --- Walking Keep ---
K_N = 60


def courses(s, x0, y0, x1, y1, ramp="cloth", step=2, seed=0):
    """Dressed stone in courses of four, a block here and there lighter or chipped."""
    s.plate([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], ramp, step)
    for j, y in enumerate(range(y0 + 1, y1, 4)):
        s.by([(x, y + 3) for x in range(x0 + 1, x1) if y + 3 < y1], -1)
        for x in range(x0 + 2 + (j % 2) * 4, x1, 8):
            s.by([(x, y + b) for b in range(3) if y + b < y1], -1)
            if (x * 5 + j * 3 + seed) % 7 < 3:
                s.by([(x + a, y + b) for a in range(1, 7 if x + 7 < x1 else 1) for b in range(3) if y + b < y1], 1)


def slit(s, x, y, high=4):
    """A lit loophole in an iron frame."""
    s.plate([(x - 1, y - 1), (x + 2, y - 1), (x + 2, y + high + 1), (x - 1, y + high + 1)], "mech_dark", 2)
    s.dots("fire", 4, *[(x, y + i) for i in range(high)]); s.dots("fire", 3, (x, y), (x, y + high - 1))
    s.dots("mech_dark", 0, *[(x + 1, y + i) for i in range(high)])


def turret(x, y, w, y1, slits=(), dim=0, seed=0):
    """A square tower: stone, iron at its corners, a jutting crown with teeth. (x, y) is the crown's corner, `y1` its foot."""
    s = Iron()
    courses(s, x + 1, y + 6, x + w - 1, y1, "cloth", 2, seed)
    for a in (x + 1, x + w - 3):
        s.plate([(a, y + 6), (a + 2, y + 6), (a + 2, y1), (a, y1)], "mech", 3 if a == x + 1 else 2)
        s.rivets(*[(a + 1, v) for v in range(y + 9, y1 - 1, 5)])
    s.plate([(x, y + 6), (x + w, y + 6), (x + w - 1.6, y + 9), (x + 1.6, y + 9)], "mech_dark", 3)
    s.plate([(x - 1, y + 2), (x + w + 1, y + 2), (x + w + 1, y + 6), (x - 1, y + 6)], "mech", 3)
    n = 3
    for i in range(n):
        a = x - 1 + i * (w - 1) / (n - 1)
        s.plate([(a, y - 1), (a + 3, y - 1), (a + 3, y + 3), (a, y + 3)], "mech", 3 if i < n - 1 else 2)
    s.trim((x - 1, y + 6), (x + w + 1, y + 6))
    for a, b in slits:
        slit(s, a, b)
    return s if not dim else Iron(s.dimmer().px)


@once
def k_back():
    """What stands behind: the two far turrets, the far wall and the chimneys."""
    s = Iron()
    for x, y in ((21, -2), (26, 2)):
        s.plate([(x, y), (x + 3, y), (x + 3, 20), (x, 20)], "mech_dark", 3)
        s.plate([(x - 1, y - 2), (x + 4, y - 2), (x + 4, y + 1), (x - 1, y + 1)], "mech", 2)
        s.trim((x, y + 5), (x + 3, y + 5), step=3)
    s.stamp(turret(11, -1, 9, 22, ((15, 10),), 1, 3))
    s.stamp(turret(35, -9, 11, 22, ((40, 3),), 1, 5))
    return s


@once
def k_keep():
    """The wall between its near turrets with the gate in it, on an iron deck."""
    s = Iron()
    courses(s, 10, 17, 48, 38, "cloth", 3, 1)
    for i, x in enumerate(range(13, 45, 6)):  # the battlement
        s.plate([(x, 12), (x + 3.4, 12), (x + 3.4, 18), (x, 18)], "mech_pale", 2)
    s.plate([(10, 16), (48, 16), (48, 19), (10, 19)], "mech", 3)
    s.trim((11, 19), (47, 19))
    # the gate
    arch = lambda r: [(20 - r, 38), (20 - r, 27 - r * 0.5), (22 - r * 0.5, 23.5 - r), (26, 21.5 - r), (30 + r * 0.5, 23.5 - r), (32 + r, 27 - r * 0.5), (32 + r, 38)]
    s.plate(arch(2), "mech_pale", 2)
    s.light(arch(0), "fire", top=5, low=2)
    for x in (21, 24, 28, 31):
        s.dots("mech_dark", 1, *[(x, y) for y in range(22, 38) if (x, y) in s.px and s.px[x, y][0] == "fire"])
    for y in (27, 32):
        s.dots("mech_dark", 1, *[(x, y) for x in range(20, 33) if s.px[x, y][0] == "fire"])
    s.dots("gold", 4, (26, 20), (25, 21), (26, 21), (27, 21))
    slit(s, 39, 24)
    # the deck
    s.plate([(4, 37), (55, 37), (56, 41), (51, 45), (9, 45), (3, 41)], "mech", 3, fold=((3, 41), (56, 41)))
    s.trim((4, 38), (55, 38))
    for x in (14, 24, 34, 44):
        s.seam((x, 39), (x, 44))
    s.rivets(*[(x, 40) for x in range(8, 54, 5)])
    s.plate([(20, 45), (40, 45), (36, 48), (24, 48)], "mech_dark", 2)
    s.dots("fire", 3, *[(x, 46) for x in range(27, 34, 2)])
    return s


@once
def k_near():
    """The near turrets: the high one astern, the low broad one that has the cannon."""
    s = Iron()
    s.stamp(turret(1, 3, 13, 38, (), 0, 2))
    s.stamp(turret(43, 10, 13, 38, (), 0, 4))
    s.plate([(47, 21), (58, 21), (58, 34), (47, 34)], "mech", 3)
    s.plate([(49, 23), (58, 23), (58, 32), (49, 32)], "mech_dark", 1)
    s.rivets((48, 22), (56, 22), (48, 33), (56, 33))
    return s


@once
def k_gun(heat):
    """The cannon, level: (0, 0) is where it comes out of the wall."""
    s = Iron()
    s.plate([(-6, -3.4), (10, -3), (10, 3), (-6, 3.4)], "mech", 3, fold=((-6, 0.6), (10, 0.6)))
    s.plate([(9, -4), (17, -4), (18, -3), (18, 3), (17, 4), (9, 4)], "mech_dark", 3, fold=((9, 0.6), (18, 0.6)))
    for x in (2, 8, 15):
        s.plate([(x, -4.4), (x + 1.6, -4.4), (x + 1.6, 4.4), (x, 4.4)], "gold", 3)
    s.dots("mech_dark", 0, (18, -2), (18, 2))
    s.dots("fire", 1 + heat, (18, -1), (18, 0), (18, 1))
    for x in (4, 6, 11, 13):
        s.dots("fire", 1 + heat, (x, -1), (x, 0))
    return s


@once
def roar(i):
    """The fire at its mouth, then what is left of it."""
    s = Iron()
    s.letters(0, -5, [[
        "      m      ",
        "  m   n   m  ",
        "   n  n  n   ",
        "    noon m   ",
        "  nnoooonn   ",
        "noooooooooonm",
        "  nnoooonn   ",
        "    noon m   ",
        "   n  n  n   ",
        "  m   n   m  ",
        "      m      ",
    ], [
        "             ",
        "   m     l   ",
        "      m      ",
        "    n    m   ",
        "   nn m    l ",
        "nnnoon m     ",
        "   nn m   m  ",
        "    n        ",
        "      m   l  ",
        "   m         ",
        "        l    ",
    ]][i], ("fire",) * 4)
    return s


def keep_leg(s, hip, ankle, side, dark):
    """A landing strut: thigh and shin of cut plate folded at a hinge, a piston before them, a clawed pad."""
    P = Iron()
    knee = bent(hip, ankle, 11, 18, side)
    turn = lambda a, b: math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
    X = Place(ankle, turn(ankle, knee))
    P.plate([(-1, -3), (5, -2.6), (17, -4), (19, 0), (17, 3.6), (5, 2.6), (-1, 3)], "mech", 3, X=X, fold=((-1, 0), (19, 0)))
    P.plate([(3, -3.4), (5, -3.4), (5, 3.4), (3, 3.4)], "gold", 3, X=X)
    P.seam((11, -3), (11, 3), X=X)
    a, b = Place(ankle, turn(ankle, knee))((8, -side * 3.6)), (hip[0], hip[1] + 3)  # the piston
    P.stroke(HERE, (a, b), "mech_dark", 3); P.stroke(HERE, ((a[0] + 1, a[1]), (b[0] + 1, b[1])), "mech_pale", 4)
    Y = Place(hip, turn(hip, knee))
    P.plate([(-4, -4), (10, -4.4), (14, -2.4), (14, 2.4), (10, 4.4), (-4, 4)], "mech_pale", 2, X=Y, fold=((-4, 0.4), (14, 0.4)))
    P.plate([(1, -4.6), (3, -4.6), (3, 4.6), (1, 4.6)], "gold", 3, X=Y)
    P.rivets((6, -2), (6, 2), X=Y)
    x, y = round(ankle[0]), round(ankle[1])
    P.plate([(x - 4, y - 1), (x + 4, y - 1), (x + 8, y + 3), (x + 8, y + 4.4), (x - 8, y + 4.4), (x - 8, y + 3)], "mech", 3)
    for m in (-6, -1, 4):
        P.plate([(x + m, y + 1.6), (x + m + 2.4, y + 1.6), (x + m + 3, y + 4.4), (x + m - 0.6, y + 4.4)], "mech", 3)
    s.stamp(Iron(P.dimmer().dimmer().px) if dark else P)


def smoke(s, t, x, y):
    """Three puffs, one after another, always on their way up."""
    for i in range(3):
        u = (t + i / 3) % 1.0
        cx, cy = round(x - 5 * u * u), round(y - 2 - 11 * u)
        for b, row in enumerate(PUFF[u > 0.6]):
            for a, ch in enumerate(row):
                if ch != " ":
                    s.px.setdefault((cx + a - 1, cy + b - 1), ("smoke", int(ch)))


PUFF = ([" 33 ", "2343", "1232", " 12 "], [" 2 ", "132", " 1 "])
TOWER_MARK = [(2, 4), (4, 4), (6, 4), (2, 5), (3, 5), (4, 5), (5, 5), (6, 5), (3, 6), (4, 6), (5, 6), (3, 7), (5, 7), (3, 8), (4, 8), (5, 8), (2, 9), (3, 9), (4, 9), (5, 9), (6, 9)]


def keep(t=0.0, k=None, dy=0, dx=0, back=0, heat=1, flash=None):
    """`k`: where in its stride it is; `back`: how far the cannon has slid in."""
    s = Iron()
    dy -= 5
    feet = {}
    for name, x, ph in (("fb", 17, 0.5), ("ff", 43, 0.0), ("nb", 5, 0.0), ("nf", 54, 0.5)):
        go, up = step_of(k + ph, 3.5, 5) if k is not None else (0, 0)
        feet[name] = (x + go, 55 - up - (2 if name[0] == "f" else 0))
    keep_leg(s, (20 + dx, 41 + dy), feet["fb"], -1, True)
    keep_leg(s, (40 + dx, 41 + dy), feet["ff"], 1, True)
    b = Iron()
    smoke(b, t, 22, -5); smoke(b, t + 0.4, 28, -1)
    b.stamp(k_back())
    b.stamp(k_keep())
    b.stamp(k_near())
    b.stamp(cloth(9, 21, t, "red", TOWER_MARK, 2, 0.0, "gold", 1.2), (3, 14))
    g = Iron({q: c for q, c in k_gun(heat).px.items() if q[0] - back >= -6})
    b.stamp(g, (56 - back, 28))
    b.px.update({q: c for q, c in k_near().px.items() if q[0] < 50 and q[1] > 20 and q[0] > 42})
    if flash is not None:
        b.stamp(roar(flash), (76 - back, 28), 0)
    s.stamp(b, (dx, dy))
    keep_leg(s, (11 + dx, 41 + dy), feet["nb"], -1, False)
    keep_leg(s, (48 + dx, 41 + dy), feet["nf"], 1, False)
    return s


# --- the mine ---
MINE = [
    "    2gg3    ",
    "  334gg445  ",
    " 23m3444m45 ",
    "233333334444",
    "abbccbbccbba",
    " 12 1111 21 ",
]


def build_fx():
    row = []
    for on in (0, 1):
        s = Iron()
        s.letters(1, 5, MINE, ("mech", "mech_dark", "red", "gold"))
        s.dots("red", 5 if on else 2, (6, 5)); s.dots("red", 4 if on else 2, (7, 5)); s.dots("red", 3 if on else 1, (6, 6), (7, 6))
        row.append(fx.lined(s.px))
    fx.sheet("mine_fort", 14, [row], names=["mine"])


def build():
    guard = sizes.SIZE.pop("guard")  # a tower is no look of the Guard, whose size its name would find
    add("guard_tower", 1.0, T_N, {
        "idle": [tower(i) for i in range(6)],
        "wind": [tower(i, (0.0, 0.4, 0.8, 1.0)[i], i / 4, loaded=i > 1) for i in range(4)],
        "hit": [tower(1, 0.0, 0.0, 3, False, 0), tower(2, 0.0, 0.3, 2, False, 1), tower(3, 0.0, 0.6, 1, False)],
    }, (38, -12))
    sizes.SIZE["guard"] = guard
    ride = lambda k: dict(feet=tuple((base + x, up) for base, (x, up) in ((9, step_of(k, 4.0, 2.6)), (11, step_of(k + 0.5, 4.0, 2.6)))))
    bob = (0, 0, -1, -1, 0, 0, -1, -1)
    low = ((17, 17), 25, (14, 18))
    add("rigger", 1.0, R_N, {
        "idle": [rigger(), rigger(d=(0, 1))],
        "walk": [rigger(d=(0, bob[i]), torch=((20 + round(0.8 * wave(i / 8)), 15), 0, (15, 18)), **ride(i / 8)) for i in range(8)],
        "wind": [rigger(d=(-1, 0), wrench=((5, 9), -120, (2, 15)), torch=low), rigger(d=(-2, 0), feet=((6, 0), (13, 0)), wrench=((0, 6), -150, (1, 13)), torch=low)],
        "hit": [rigger(d=(1, -1), feet=((7, 0), (15, 0)), wrench=((17, 10), -52, (12, 15)), torch=low, over=True), rigger(d=(2, 0), feet=((6, 0), (16, 0)), wrench=((18, 12), -4, (12, 15)), torch=low, over=True),
                rigger(d=(2, 1), feet=((6, 0), (16, 0)), wrench=((16, 15), 20, (10, 17)), torch=low, over=True)],
        "loop": [rigger(d=(1, (0, 0, 1, 1)[i]), feet=((6, 0), (14, 0)), torch=((20, 13 - (i == 1)), 0, (16, 17)), flame=1 + i % 3, spark=i) for i in range(4)],
    }, (28, 12))
    sneak = lambda k: dict(feet=tuple((base + x, up) for base, (x, up) in ((6, step_of(k, 4.0, 2.0)), (8, step_of(k + 0.5, 4.0, 2.0)))))
    add("saboteur", 1.0, S_N, {
        "idle": [saboteur(d=(0, i // 2), t=i, tail=i / 4) for i in range(4)],
        "walk": [saboteur(d=(0, (0, 1, 1, 0)[i % 4]), t=i, tail=i / 8, hand=(17 + 0.8 * wave(i / 8), 13), **sneak(i / 8)) for i in range(8)],
        "wind": [saboteur(d=(-1, 0), hand=(9, 16), t=1, side=-1), saboteur(d=(-2, 1), hand=(1, 15), t=2, side=-1)],
        "hit": [saboteur(d=(1, 1), feet=((4, 0), (13, 0)), hand=(16, 16), t=0), saboteur(d=(3, 0), feet=((3, 0), (14, 0)), hand=(19, 13), bomb=False), saboteur(d=(2, 0), feet=((4, 0), (13, 0)), hand=(19, 10), bomb=False)],
    }, (20, 11))
    add("minelayer", 1.0, M_N, {
        "idle": [minelayer(dy=(0, 0, 0, 1, 1, 1)[i], t=i * 1.33) for i in range(6)],
        "walk": [minelayer(turn=i / 6 / 6 * 2, dy=(0, -1, 0, 0, -1, 0)[i], lean=1, t=i * 1.33, bumps=((0, 1, 0, 0, 0, 0)[i], (0, 0, 0, 0, 1, 0)[i])) for i in range(6)],
        "wind": [minelayer(lean=1, dy=1)],
        "hit": [minelayer(lean=0, back=2, flash=0), minelayer(back=1, flash=1, t=2), minelayer(t=4)],
    }, (27, 9))

    march = lambda k: dict(feet=tuple((base + x, up) for base, (x, up) in ((6, step_of(k, 3.4, 2.2)), (8, step_of(k + 0.5, 3.4, 2.2)))))
    add("sergeant", 1.0, G_N, {
        "idle": [sergeant(d=(0, i)) for i in (0, 1)],
        "walk": [sergeant(d=(0, bob[i]), stick=((6, 13), -142 + round(4 * wave(i / 8))), **march(i / 8)) for i in range(8)],
        "wind": [sergeant(feet=((4, 0), (11, 0)), gun=(16, 10))],
        "hit": [sergeant(feet=((4, 0), (11, 0)), d=(-1, 0), gun=(15, 10), flash=0), sergeant(feet=((4, 0), (11, 0)), d=(-1, 0), gun=(15, 10), flash=1), sergeant(feet=((4, 0), (11, 0)), gun=(16, 10))],
        "loop": [sergeant(d=(0, i % 2), stick=((13, 8 + 2 * (i % 2)), (-62, -24, -62, -4)[i])) for i in range(4)],
    }, (25, 10))
    add("walking_keep", 1.4, K_N, {
        "idle": [keep(i / 8) for i in range(8)],
        "walk": [keep(i / 12, i / 12, (0, -1, -1, -1, 0, 0)[i % 6]) for i in range(12)],
        "wind": [keep(i / 8, dy=(0, 1, 1, 1)[i], heat=1 + i) for i in range(4)],
        "hit": [keep(0.5, dy=1, dx=-1, back=6, heat=4, flash=0), keep(0.6, dy=1, dx=-1, back=4, heat=3, flash=1), keep(0.75, dy=0, back=2, heat=2)],
    }, (75, 23))


if __name__ == "__main__":
    build()
