"""Nine of the buildings of the missions, three to a commander, that share the stone, trim and roof of his base. Each has one big emblem and one thing that moves. See docs/rich-style.md."""
import math
import core
from core import Fig, PACK, rnd
from beasts import mass
from missions import TAU, wave, wall, rib, steps
import missions_more  # its ramps


# --- pieces ------------------------------------------------------------------------------------------
def row(f, ramp, step, x0, x1, y):
    f.dot(ramp, step, *[(x, y) for x in range(x0, x1 + 1)])


def trim(f, x0, x1, y, ramp="gold"):
    """The gilt band that runs round a base: a lit row over a dark one."""
    row(f, ramp, 4, x0, x1, y)
    row(f, ramp, 2, x0, x1, y + 1)


def disc(f, cx, cy, r, ramp, lo=1, hi=5):
    """A flat ring or plate, lit on its upper left edge."""
    cells = {}
    for y in range(int(cy - r - 1), int(cy + r + 2)):
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            if math.hypot(x - cx, y - cy) <= r:
                up = -((x - cx) + 1.4 * (y - cy)) / (1.7 * r)
                cells[x, y] = (ramp, max(lo, min(hi, round((lo + hi) / 2.0 + up * (hi - lo) * 0.6))))
    f.paint(cells)


def stones(f, x0, x1, y):
    """The rough stones at the foot of everything the Shepherd builds."""
    for i, x in enumerate(range(x0, x1 - 2, 5)):
        f.g(x, y + i % 2, ["3444", "1233"], "beast_moor", rim=True)


# --- the Marshal ---------------------------------------------------------------------------------------
def drill_yard(k):
    f = Fig()
    a = TAU * (k + 0.5) / 8.0
    steps(f, 0, 31, 31, 2)
    # the standard over it all
    f.limb([(24, 12), (24, -15)], "steel", 2, 0)
    f.g(23, -18, [" ij ", "hiij", " hi "], "iron", "iron", "gold", rim=True)
    f.limb([(18, -13), (31, -13)], "gold", 1, 0)
    for j in range(16):
        for i in range(12):
            d = abs(i - 5.5) - 0.5
            if j > 11 and d < j - 11:
                continue
            fold = wave(k / 8.0, i * 0.09 - j * 0.03)
            if j == 0 or i in (0, 11):
                f.put(19 + i, -12 + j, "gold", 4 if j == 0 or i == 0 else 2)
            elif 4 + d <= j <= 6 + d:
                f.put(19 + i, -12 + j, "gold", 5 if j == 4 + d else 4 if j == 5 + d else 3)
            else:
                f.put(19 + i, -12 + j, "red", 2 if i > 9 or j in (7 + d,) else 4 if fold > 0.9 else 3)
    # the back wall, its battlements, and the sand of the yard
    wall(f, 1, 9, 30, 17, "steel", 4, 0, 3)
    for x in range(0, 31, 7):
        f.g(x, 6, ["3445", "2344", "1233"], "steel", rim=True)
    trim(f, 1, 30, 9)
    for y in range(18, 30):
        for x in range(2, 30):
            f.put(x, y, "leather", 1 if y == 18 else 3 if rnd(x // 3, y, 4) > 0.8 else 2)

    # the dummy: a post, a barrel of plate, a helm with one slit, and arms that swing round it
    def arm(side):
        ca, sa = math.cos(a) * side, math.sin(a) * side
        x, y = 11 + 9.0 * ca, 12 + 2.6 * sa
        f.limb([(11, 12), (x, y)], "wood", 2, 0 if sa > 0 else 1)
        if side > 0:
            w = 4 if abs(sa) > 0.7 else 2
            cells = {}
            for j in range(-6, 7):
                h = w if j < 1 else round(w * (1 - (j / 6.6) ** 2))
                for i in range(-h, h + 1):
                    c = ("gold", 4 if i < 1 else 3) if abs(i) == h or j == -6 else ("red", 3 if i < 1 else 2)
                    if sa < 0 and c[0] == "red":
                        c = ("wood", 2)  # its back
                    elif sa > 0 and abs(i) + abs(j + 1) < (3 if w > 2 else 2):
                        c = ("gold", 5)
                    cells[round(x) + i, round(y) + j] = c
            f.paint(cells)
        else:
            f.limb([(x, y), (x, y + 3)], "iron", 1, 0)
            f.ball(x, y + 5, 2.6, 2.6, "iron", lo=1, hi=5)
    front = 1 if math.sin(a) > 0 else -1
    arm(-front)
    f.limb([(11, 16), (11, 24)], "wood", 3, 0)
    f.g(7, 8, [" 3444443 ", "234555443", "233444433", "hiiijjiih", " 2334432 ", " 2334432 ", "  hiiih  ", "  12332  "], "steel", "steel", "gold", rim=True)
    f.g(8, 0, ["   ij   ", "  3445  ", " 344554 ", "23444543", "2AAAAAA2", " 233443 ", " 223332 "], "steel", "steel", "gold", rim=True)
    arm(front)
    # the low wall in front, with a way in
    for x0, x1 in ((0, 18), (27, 31)):
        wall(f, x0, 25, x1, 29, "steel", 3, 0, 4)
        row(f, "steel", 5, x0, x1, 24)
        trim(f, x0, x1, 25)
    return f


def motor_pool(k):
    f = Fig()
    up = (1, 1, 1, 5, 11, 16, 11, 5)[k]
    steps(f, 0, 31, 31, 2)
    wall(f, 1, 4, 30, 29, "steel", 6, 0, 4)
    # the bay, lamps in its ceiling, the tank
    x0, x1, y0, y1 = 5, 26, 8, 28
    f.box(x0 - 2, y0 - 2, x1 + 2, y1, "gold", lo=2, hi=4)
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            f.put(x, y, "iron", 0 if y < 25 else 1)
    f.g(5, 12, [
        "  3445",
        " 344444",
        "23444d44  ",
        "2334cdd4444444444.45",
        "2333ccd3333333333.34",
        "1hhhhhh1",
        "444444444444",
        "3kll333333344444",
        "3kkl33333333333344",
        "23333333333333333333",
        "1111111111111111111",
        "3443344334433443344",
        "4114411441144114411 4",
        "41i441i441i441i441i 3",
        "2332233223322332233 ",
        "22222222222222222222",
    ], "steel", "cyan", "gold", "red", rim=True)
    # the shutter over it
    for y in range(y0, y0 + up + 1):
        for x in range(x0, x1 + 1):
            j = y0 + up - y
            if j < 3:
                f.put(x, y, "gold" if (x + j) % 6 < 3 else "iron", 4 if (x + j) % 6 < 3 and j == 2 else 3 if (x + j) % 6 < 3 else 1)
            else:
                f.put(x, y, "steel", (4, 3, 2)[(j - 3) % 3] - (x > 20))
    row(f, "iron", 0, x0, x1, y0 + up + 1)
    # the roof, and a crane on it
    f.box(-1, 1, 32, 5, "steel", lo=2, hi=5)
    trim(f, 0, 31, 5)
    f.limb([(24, 0), (24, -15)], "steel", 3, 0)
    f.limb([(2, -13), (31, -13)], "steel", 3, 0)
    for x in range(3, 31, 4):
        f.dot("iron", 1, (x, -13), (x + 1, -12))
    f.box(28, -15, 32, -9, "iron", lo=2, hi=4)
    f.limb([(8, -14), (24, -18)], "gold", 1, 0)
    f.g(21, -8, ["3444443", "3cdde33", "3ccdd33", "3333332", "hiiiihh"], "steel", "cyan", "gold", rim=True)
    y = -10 + (2, 2, 2, 1, 0, 0, 0, 1)[k]
    f.limb([(6, -11), (6, y)], "iron", 1, -1)
    f.g(3, y, [" hiij ", " ghih ", "  ij  ", "  ij  ", "    ij", "ij  ij", "hiiiij", " ghhi "], "iron", "iron", "gold", rim=True)
    return f


def war_room(k):
    f = Fig()
    steps(f, 0, 31, 31, 2)
    # a dish on a mast
    f.limb([(16, 2), (16, -10)], "steel", 2, 0)
    f.g(9, -17, ["45          ", "345         ", "2345     hj ", "23345   hi  ", " 22345 hi   ", " 122344i    ", "  1222344   ", "   11222344 ", "     111223 "], "steel", "steel", "gold", rim=True)
    # the dome in its plates
    f.ball(15.5, 15, 15, 17, "steel", lo=1, hi=4, clip=lambda x, y: y < 16)
    for m in (-1, 1):
        for y in range(-1, 16):
            q = math.sqrt(max(0, 1 - ((y - 15) / 17.0) ** 2))
            f.dot("steel", 1, (round(15.5 + m * 10.5 * q), y))
    f.g(11, -3, ["  hiiiijh ", " ghhiiihhh"], "steel", "steel", "gold", rim=True)
    # its foot: a ring wall with slits
    wall(f, 0, 16, 31, 29, "steel", 7, 0, 4)
    f.box(-1, 14, 32, 17, "steel", lo=2, hi=5)
    trim(f, 0, 31, 18)
    for x in (2, 27):
        f.g(x, 21, ["111", "1d1", "1e1", "1d1", "1c1", "111"], "iron", "cyan")
    # the great dial: rings, a chart, one mark that stays, a hand that goes round
    cx, cy = 15.5, 13.5
    disc(f, cx, cy, 11.6, "gold", 1, 5)
    a = TAU * k / 8.0 - TAU / 4
    for y in range(2, 26):
        for x in range(4, 28):
            d = math.hypot(x - cx, y - cy)
            if d <= 9.4:
                back = ((a - math.atan2(y - cy, x - cx)) % TAU) / TAU
                s = 0 if d > 8.6 else 2 if back < 0.125 else 1
                if 4.6 < d < 5.6:
                    s += 1
                f.put(x, y, "cyan", s)
    for i in range(8):  # the hours
        q = i * TAU / 8
        f.dot("gold", 0, (round(cx + 10.4 * math.cos(q)), round(cy + 10.4 * math.sin(q))))
    f.g(19, 7, ["343", "454", "343", ".3."], "red", rim=True)
    f.limb([(cx, cy), (cx + 7.6 * math.cos(a), cy + 7.6 * math.sin(a))], "cyan", 2, -1)
    f.ball(cx, cy, 2.1, 2.1, "gold", lo=2, hi=5)
    return f


# --- the Shepherd --------------------------------------------------------------------------------------
def milk_den(k):
    f = Fig()
    t = k / 8.0
    s = wave(t)
    # earth and shell at its foot
    mass(f, [(15.5, 30, 17, 8)], "beast_umber", lambda x, y: -0.8 if rnd(x // 3, y // 2, 5) < 0.16 else 0)
    # the comb, full, hung from the ribs
    comb = [(3 * (i % 2) + 6 * j, -13 + 5 * i) for i in range(8) for j in range(-1, 7)]
    cells = {}
    for y in range(-11, 18):
        for x in range(2, 30):
            u, v = (x - 15.5) / (11.2 + 0.5 * s), (y - 2.5 - 0.5 * s) / 12.0
            d = u * u + v * v
            if d > 1:
                continue
            (d0, n), (d1, _) = sorted((math.hypot(x - cx, (y - cy) * 1.1), i) for i, (cx, cy) in enumerate(comb))[:2]
            cx, cy = comb[n]
            lit = 0.5 - 0.42 * (cx - 15.5) / 11 - 0.5 * (cy - 2.5) / 12
            if d1 - d0 < 1.0 or d > 0.9:
                cells[x, y] = ("beast_amber", 1)
            else:
                cells[x, y] = ("beast_amber", min(5, 3 + (lit > 0.5) + (y < cy and x <= cx)))
    f.paint(cells)
    # teats, and what falls from the middle one
    for x, y, h in ((8, 11, 3), (15, 14, 4), (22, 11, 3)):
        f.g(x - 1, y, ["3443", "2343", ".33.", ".23."][:h], "beast_wine", rim=True)
    # the ribs that hold it
    rib(f, (2, 30), (-5, 2), (10, -13), 6)
    rib(f, (29, 30), (36, 2), (21, -13), 6)
    # the cap of shell where it all hangs
    mass(f, [(15.5, -10, 8, 4)], "beast_shell", hi=5)
    mass(f, [(15.5, -13, 5, 3)], "beast_shell", hi=5)
    f.dot("beast_shell", 1, *[(x, -9) for x in (11, 14, 17, 20)])
    # the bowl
    f.g(7, 24, [
        " 3444555544444443 ",
        "3cdddddddddddddcc3",
        "244445554444333332",
        "223334443333332221",
        " 2223333333322211 ",
        "   222222222211   ",
    ], "bone", "beast_amber", rim=True)
    f.dot("beast_rust", 2, *[(x, 27) for x in range(9, 24, 3)])
    y = (18, 18, 19, 21, 0, 0, 0, 0)[k]
    if k == 7:
        f.dot("beast_amber", 4, (15, 18), (16, 18))
    elif y:
        f.g(15, y, ["54", "54", "43"][(k == 0):], "beast_amber")
    elif k in (4, 5):  # it lands
        f.dot("beast_amber", 5, *([(14, 24), (15, 23), (16, 23), (17, 24), (15, 24), (16, 24), (12, 21), (19, 21)] if k == 4 else [(11, 25), (12, 25), (19, 25), (20, 25), (10, 22), (21, 22)]))
    for m, xs in ((3, (1, 2, 3)), (2, (28, 29, 30))):
        f.dot("beast_rust", m, *[(x, y) for x in xs for y in (20, 22)])
    stones(f, -1, 7, 29); stones(f, 25, 33, 29)
    f.px = {q: c for q, c in f.px.items() if q[1] < 32}
    return f


def great_den(k):
    f = Fig()
    # horns as wide as the den
    for m in (-1, 1):
        X = lambda v: 15.5 + m * v
        rib(f, (X(5), 3), (X(21), 6), (X(14), -17), 8)
    # the rock, plate on plate
    mass(f, [(15.5, 18, 16.5, 15), (15.5, 6, 11, 9)], "beast_shell", lambda x, y: 0, hi=4)
    f.px = {q: c for q, c in f.px.items() if q[1] < 32}
    for x, y, w, h in ((8, 1, 6, 4), (23, 1, 6, 4), (15.5, -1, 6, 5), (2, 13, 4.2, 5), (29, 13, 4.2, 5), (2, 23, 4.2, 6), (29, 23, 4.2, 6)):
        mass(f, [(x, y, w, h)], "beast_shell", hi=5)
        f.dot("beast_shell", 1, *[(round(x + i), round(y + h * 0.4)) for i in (-2, 0, 2)])
    # the dark
    for y in range(8, 31):
        for x in range(5, 27):
            d = ((x - 15.5) / 9.0) ** 2 + (max(0, 19 - y) / 10.0) ** 2
            if d <= 1:
                f.put(x, y, "beast_ember", 0 if d < 0.72 or y > 26 else 1)
    # who is in there
    open_ = (2, 2, 2, 2, 1, 0, 0, 1)[k]
    for x, m in ((9, 0), (16, 1)):
        rows = [[], [".....", "ddddc"], [".ddd.", "de1ed", ".ddc."]][open_]
        if rows:
            f.g(x, 19, rows, "beast_ember", "beast_amber")
    # a fringe of hide over the door
    for i in range(20):
        x = 6 + i
        top = 9 + round(((x - 15.5) / 9.5) ** 2 * 5)
        for j in range(3 + (0, 1, 2, 1)[i % 4]):
            f.put(x, top + j, "beast_wine", (4, 3, 3, 2, 2)[j] - (i > 13))
    # tusks on either hand
    for m in (-1, 1):
        X = lambda v: 15.5 + m * v
        rib(f, (X(10.5), 11), (X(15), 29), (X(3), 27), 6)
        f.dot("beast_rust", 3, *[(round(X(v)), y) for v, y in ((9.5, 15), (10.5, 15), (11.5, 15), (12.5, 15))])
    stones(f, -1, 8, 29); stones(f, 24, 33, 29)
    return f


def scent_post(k):
    f = Fig()
    t = k / 8.0
    # a mound, plated
    mass(f, [(13, 28, 14, 7), (12, 22, 9, 6), (24, 29, 8, 4)], "beast_umber", lambda x, y: -0.8 if rnd(x // 3, y // 2, 5) < 0.16 else 0)
    for x, y, w, h in ((4, 25, 5, 3.6), (20, 25, 5, 3.6)):
        mass(f, [(x, y, w, h)], "beast_shell", hi=5)
        f.dot("beast_shell", 1, *[(round(x + i), round(y + 1)) for i in (-2, 0, 2)])
    # the post: drums of bone, each cut with a sign, bound in hide
    for i, (y, w) in enumerate(((17, 8), (9, 7), (1, 7), (-7, 6))):
        x0 = 12 - w // 2
        f.box(x0, y, x0 + w - 1, y + 6, "bone", lo=2, hi=4)
        f.dot("bone", 5, (x0 + 1, y), (x0 + 2, y))
        f.g(x0 - 1, y + 6, ["3" * (w // 2 + 1) + "2" * (w - w // 2 + 1), "2" * (w + 2)], ("beast_wine", "beast_rust")[i % 2], rim=True)
        f.g(9 if w > 6 else 10, y + 1, [["1...1", ".1.1.", "..1..", ".1.1."], ["..1..", ".121.", "1...1", ".1.1."], ["1.1.1", "1.1.1", ".111.", "..1.."], [".1.", "1.1", ".1."]][i], "beast_rust")
    # the arm, and horns to crown it
    f.limb([(12, -8), (28, -9)], "bone", 3, 0)
    f.dot("beast_rust", 2, (17, -9), (17, -8), (17, -7), (22, -9), (22, -8), (22, -7))
    rib(f, (13, -10), (22, -12), (19, -17), 5)
    rib(f, (10, -10), (-3, -10), (0, -18), 6)
    mass(f, [(11.5, -11, 4.5, 3.4)], "beast_shell", hi=5)
    # the censer, and the smoke it leaves behind it
    sw = lambda q: 0.36 * wave(q)
    foot = lambda q, L: (25.5 + L * math.sin(sw(q)), -7 + L * math.cos(sw(q)))
    for i in (4, 3, 2, 1):
        x, y = foot(t - i * 0.09, 17)
        r = (0, 2.6, 2.2, 1.7, 1.2)[i]
        f.ball(x, y - 3.2 * i, r, r * 0.9, "beast_amber", lo=2, hi=4 if i < 3 else 3, rim=False)
    hx, hy = foot(t, 15)
    for j in range(0, 13):
        x, y = foot(t, j)
        f.dot("beast_shell", 4 if j % 2 else 2, (round(x), round(y)))
    f.g(round(hx) - 4, round(hy) - 3, [
        "    4    ",
        "   344   ",
        "  23444  ",
        " 2d3e4e3 ",
        " 1d2e3d2 ",
        "233444443",
        "122333332",
        " 1223321 ",
        "   121   ",
    ], "beast_wine", "beast_amber", rim=True)
    stones(f, -1, 32, 29)
    f.px = {q: c for q, c in f.px.items() if q[1] < 32}
    return f


# --- the Fence -----------------------------------------------------------------------------------------
def roof(f, x0, x1, top, h, rise=0.0, over=0):
    """Wine-red slates: `rise` tilts the whole of it, `over` is how far the foot spreads past the ridge."""
    for i in range(-over, x1 - x0 + 1 + over):
        for j in range(h):
            if i < -over * (j + 1) / h or i > x1 - x0 + over * (j + 1) / h:
                continue
            r = j // 3
            s = 4 - r * 0.5 - 1.2 * i / (x1 - x0) - (1 if j % 3 == 2 else 0) - (0.8 if (i + r * 2) % 5 == 0 else 0)
            f.put(x0 + i, round(top + rise * i) + j, "velvet", max(1, min(5, round(s))))


def clinic(k):
    f = Fig()
    t = k / 8.0
    on = k < 5
    steps(f, 0, 31, 31, 1, "grave")
    # stone below, plaster on crooked beams above
    wall(f, 3, 18, 28, 29, "grave", 4)
    wall(f, 2, 5, 24, 17, "leather", 0, 0, 4)
    for a, b in (((2, 5), (3, 17)), ((24, 5), (23, 17))):
        f.limb([a, b], "wood", 2, 1)
    f.limb([(1, 18), (25, 17)], "wood", 2, 0)
    # bottles in the window
    f.g(5, 8, [
        "ghhhhhhhhhhhhhhg",
        "g55555555555555g",
        "g5b5m5555r55b55g",
        "g5c5m5kk5r5bcb5g",
        "gbccmkllkrsccdcg",
        "gbcdmklmkrsbcccg",
        "gggggggggggggggg",
        " ghhhhhhhhhhhhg ",
    ], "fire", "cyan", "wood", "purple", "red", rim=True)
    # the door, a lamp's light on the step
    f.g(5, 19, [" hiiih ", "h23332h", "h21h12h", "h2hjh2h", "h21h12h", "h23332h", "h233j2h", "h22222h", "h23332h", "h23332h", "h22222h"], "wood", "wood", "gold", rim=True)
    # the still: a great flask over a fire, its brass neck and pipe
    f.limb([(24, 12), (24, 8), (30, 8), (30, 14)], "brass", 2, 0)
    f.ball(23.5, 19.5, 7.4, 7.2, "ice", lo=2, hi=4)
    f.ball(23.5, 19.5, 6.4, 6.2, "red", lo=1, hi=3, rim=False, clip=lambda x, y: y > 18)
    row(f, "red", 4, 18, 29, 18)
    f.dot("ice", 5, (18, 16), (18, 17), (19, 15), (20, 14), (19, 16))
    f.g(21, 12, ["344445", "233344", "122333"], "brass", rim=True)
    for i in range(4):  # what boils in it
        q = (t + i * 0.25) % 1.0
        x, y = round((20, 25, 22, 27)[i] + 0.8 * wave(q)), round(24 - 8 * q)
        f.dot("red", 5, (x, y)); f.dot("red", 4, *(((x + 1, y), (x, y + 1), (x + 1, y + 1)) if q > 0.3 else ()))
    f.g(16, 26, ["122333332221110", "1ccddeedddccb11", "1bccddddccbb111", "122222222222111"], "iron", "fire", rim=True)
    f.dot("fire", 5, *[(18 + (k + i * 4) % 9, 27) for i in range(2)])
    # the roof, and the sign over it
    roof(f, 3, 23, -2, 8, 0.12, 4)
    f.dot("gold", 4, *[(x, round(-2 + 0.12 * (x - 3)) - 1) for x in range(3, 24)])
    f.limb([(8, 0), (9, -5)], "iron", 2, 0); f.limb([(17, 1), (16, -5)], "iron", 2, 0)
    c, w = (("red", 3), 5) if on else (("red", 1), 2)
    for y in range(-18, -3):
        for x in range(5, 20):
            i, j = x - 5, y + 18
            edge = i in (0, 14) or j in (0, 14)
            if edge and (i in (0, 14) and j in (0, 14)):
                continue
            cross = (5 <= i <= 9 and 2 <= j <= 12) or (5 <= j <= 9 and 2 <= i <= 12)
            f.put(x, y, "brass" if edge else "bone" if cross else c[0], (4 if i == 0 or j == 0 else 2) if edge else w if cross else c[1] + (1 if on and (i == 1 or j == 1) else 0))
    return f


def safehouse(k):
    f = Fig()
    slot = (0, 0, 2, 4, 4, 4, 4, 2)[k]
    steps(f, 0, 31, 31, 1, "grave")
    wall(f, 1, 4, 30, 29, "grave", 4)
    # shutters, barred, and a lamp under one of them
    for x in (1, 25):
        f.g(x, 8, ["ghhhhg", "h3434h", "h2323h", "nnmmml", "h3434h", "h2323h", "nnmmml", "h3434h", "h2323h", "ghhhhg"], "wood", "wood", "wood", "iron", rim=True)
    # the door: iron leaves, brass bands, bolts, and a slot to look through
    f.box(8, 7, 23, 29, "brass", lo=2, hi=4)
    for y in range(9, 30):
        for x in range(10, 22):
            f.put(x, y, "iron", (4 if x == 10 else 3 if x < 17 else 2) - (x == 15))
    for y in (10, 19, 27):
        row(f, "gold", 4, 10, 21, y); row(f, "gold", 2, 10, 21, y + 1)
        f.dot("gold", 5, (11, y), (14, y), (17, y), (20, y)); f.dot("gold", 0, (11, y + 1), (14, y + 1), (17, y + 1), (20, y + 1))
    f.g(11, 13, ["3444444443", "2" + "0" * 8 + "2", "2" + "0" * 8 + "2", "2" + "0" * 8 + "2", "1222222221"], "brass", rim=True)
    for x in range(12, 20):
        for y in (14, 15, 16):
            if x < 20 - slot * 2:
                f.put(x, y, "steel", 4 if y == 14 else 3 if y == 15 else 2)
    if slot == 4:
        gx = (0, 0, 0, 13, 13, 16, 16, 0)[k]
        f.dot("wick", 5, (gx, 15), (gx + 1, 15)); f.dot("wick", 3, (gx, 16), (gx + 1, 16), (gx, 14), (gx + 1, 14))
    f.g(18, 22, ["45", "34", "34", "23"], "white", rim=True)
    f.g(3, 21, [" 3 ", "ghh", "ede", "dcd", "ghh"], "iron", "fire", "brass", rim=True)
    f.g(24, 23, ["hiiiiih", "h34343h", "hiihiih", "h23232h", "h12121h", "ghhhhhg"], "wood", "wood", "wood", rim=True)
    # the roof
    roof(f, 5, 26, -6, 11, 0.0, 6)
    trim(f, 5, 26, -7)
    # a padlock the size of a man, for a sign
    f.g(9, -18, [
        "    44443     ",
        "   4455443    ",
        "  444  2343   ",
        "  34    233   ",
        "  34    233   ",
        " hiiiijjjiih  ",
        " hijjjjiiihh  ",
        " hiij###iihh  ",
        " hiii###iihg  ",
        " hhiih#hiihg  ",
        " hhihh#hhhhg  ",
        " hhhhhhhhhgg  ",
        " gghhhhhgggg  ",
    ], "steel", "steel", "gold", rim=True)
    return f


def fixer(k):
    f = Fig()
    steps(f, 0, 31, 31, 1, "grave")
    # the booth: panels below, a dark window over the counter
    wall(f, 3, 12, 28, 29, "leather", 0, 0, 4)
    for x in (3, 27):
        f.limb([(x, 12), (x, 29)], "wood", 2, x // 27)
    for y in range(13, 21):
        for x in range(6, 26):
            f.put(x, y, "wood", 1 if y > 14 else 0)
    f.box(1, 21, 30, 23, "wood", lo=2, hi=4)
    trim(f, 1, 30, 23)
    for x in (6, 13, 20):
        f.g(x, 25, ["ghhhhg", "h3333h", "h2332h", "ghhhhg"], "velvet", "velvet", "wood", rim=True)
    # dice, coins and a lamp on it
    f.g(8, 17, ["4555", "5#54", "55#4", "3443"], "bone", rim=True)
    f.g(20, 18, [" 45 ", "3444", "2333"], "gold", rim=True)
    f.g(14, 14, [" gh ", "gddh", "gedh", " gh "], "iron", "fire", "brass", rim=True)
    # its awning, in the vault's stripes
    for i in range(32):
        n = 5 + (i % 4 in (1, 2))
        for j in range(n):
            f.put(i, 9 + j, "velvet" if (i // 4) % 2 == 0 else "brass", (4, 4, 3, 3, 2, 2)[j])
    # the wheel
    cx, cy, R = 15.5, -4.5, 12.6
    f.limb([(9, 8), (cx, cy)], "wood", 3, 0); f.limb([(22, 8), (cx, cy)], "wood", 3, 1)
    disc(f, cx, cy, R, "brass", 1, 5)
    a0 = TAU / 4 * k / 8.0
    for y in range(-18, 10):
        for x in range(2, 30):
            dx, dy = x - cx, y - cy
            d = math.hypot(dx, dy)
            q = ((math.atan2(dy, dx) - a0) / TAU * 12) % 12
            if d <= 10.2:
                n = int(q) % 3
                line = abs(q - round(q)) * d * TAU / 12 < 0.5
                ramp, s = (("velvet", 3), ("bone", 4), ("iron", 2))[n]
                f.put(x, y, "brass" if line or d < 3.6 else ramp, 1 if line else 3 if d < 3.6 else s - (dx + dy > 9))
    for i in range(12):
        q = a0 + i * TAU / 12
        f.dot("gold", 5, (round(cx + 11.4 * math.cos(q)), round(cy + 11.4 * math.sin(q))))
    f.ball(cx, cy, 2.8, 2.8, "gold", lo=2, hi=5)
    f.g(13, -19, ["3443", "3443", ".33.", ".22."], "red", rim=True)
    # cards against the booth
    f.g(-2, 19, ["4555554", "5455555", "5554555", "5544455", "5444445", "5544455", "5554555", "5555545", "4555554"], "bone", rim=True)
    f.g(27, 20, ["4555554", "5555555", "5551555", "5511155", "5111115", "5111115", "5551555", "5511155", "4555554"], "bone", rim=True)
    f.ink(core.INK, (30, 22), (29, 23), (30, 23), (31, 23), (28, 24), (29, 24), (30, 24), (31, 24), (32, 24), (28, 25), (29, 25), (30, 25), (31, 25), (32, 25), (30, 26), (29, 27), (30, 27), (31, 27))
    f.dot("red", 3, (1, 21), (0, 22), (1, 22), (2, 22), (-1, 23), (0, 23), (1, 23), (2, 23), (3, 23), (0, 24), (1, 24), (2, 24), (1, 25))
    return f


def build():
    each = lambda fn: {"idle": [fn(k) for k in range(8)]}
    PACK.dress = dict(core.HUMAN_DRESS)
    PACK.add("drill_yard", 32, 80, each(drill_yard), (11, 12))
    PACK.add("motor_pool", 32, 80, each(motor_pool), (16, 18))
    PACK.add("war_room", 32, 80, each(war_room), (16, 13))
    for kind, fn, tip in (("milk_den", milk_den, (16, 6)), ("great_den", great_den, (16, 18)), ("scent_post", scent_post, (27, 8)),
                          ("clinic", clinic, (12, -10)), ("safehouse", safehouse, (15, 15)), ("fixer", fixer, (16, -4))):
        PACK.dress = dict(core.BEAST_DRESS) if kind in ("milk_den", "great_den", "scent_post") else {}
        PACK.add(kind, 32, 80, each(fn), tip)
