"""The Fence's town: his miners' windlass, the oil siphon, the gun locker, the still and the counting house. Timber,
brick, red-violet tiles, brass and lamplight, each with one big emblem and one thing that moves. See docs/rich-style.md."""
import math
import core
from core import Fig, PACK
from annexes import disc, roof, row, trim
from missions import TAU, flame, steps, wave

core.RAMPS.update({
    "town_brick": ["#1f1214", "#3f2524", "#5d3731", "#7b4c40", "#9a6853", "#c0917a"],
})


# --- pieces ------------------------------------------------------------------------------------------
def block(f, x0, y0, x1, y1, ramp, mid=3):
    """A flat beam, post or slab: lit along the top and left, dark along the bottom and right."""
    cells = {}
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            up, down = y == y0 or x == x0, y == y1 or x == x1
            cells[x, y] = (ramp, mid + (up and not down) - (down and not up))
    f.paint(cells)


def bricks(f, x0, y0, x1, y1, mid=3):
    """Flat courses three rows high, two of brick and one of joint, staggered."""
    cells = {}
    for y in range(y0, y1 + 1):
        c, j = divmod(y - y0, 3)
        for x in range(x0, x1 + 1):
            joint = j == 2 or (x - x0 + c % 2 * 3) % 6 == 5
            cells[x, y] = ("town_brick", mid - 1 if joint else mid)
    f.paint(cells)


def fill(f, x0, y0, x1, y1, ramp, step):
    for y in range(y0, y1 + 1):
        row(f, ramp, step, x0, x1, y)


# --- the miner -----------------------------------------------------------------------------------------
def windlass(k):
    f = Fig()
    low = (0, 1, 3, 5, 6, 5, 3, 1)[k]
    # the winch stands behind the hole
    block(f, 1, -4, 2, 6, "wood", 2)
    block(f, 12, -4, 13, 6, "wood", 2)
    # a square hole, framed in timber
    block(f, 0, 5, 15, 7, "wood")
    fill(f, 2, 7, 13, 12, "wood", 0)
    f.g(2, 10, [" 22  22  22 ", "221122112211", "111111111111"], "copper")  # ore at the bottom
    # the bucket on its rope
    y = -1 + low
    for j in range(-3, y + 1):
        f.dot("leather", 4, (7, j)); f.dot("leather", 2, (8, j))
    f.g(4, y, [
        "  34    ",
        " 233433 ",
        "23323323",
        "hiiiiihh",
        "bccccbba",
        "bccccbba",
        " bbbbba ",
    ], "copper", "wood", "iron", rim=True)
    # the near beams hide what is down there
    block(f, 0, 6, 1, 15, "wood")
    block(f, 14, 6, 15, 15, "wood")
    block(f, 0, 13, 15, 15, "wood")
    # the drum and its crank
    block(f, 0, -5, 13, -3, "wood")
    for x in (6, 7, 8, 9):
        f.dot("leather", 4, (x, -5), (x, -4)); f.dot("leather", 2, (x, -3))
    c = (-6, -6, -5, -3, -2, -3, -5, -6)[k]
    f.limb([(14, -4), (14, c + 1)], "iron", 1, -1)
    f.g(14, c, ["45", "34"], "iron", rim=True)
    return f


# --- the oil pump --------------------------------------------------------------------------------------
def barrel(f, x, y):
    """A fat barrel 13 wide and 23 high with three brass hoops, full to the brim."""
    cells = {}
    for j in range(23):
        w = 6 if 4 < j < 19 else 5
        for i in range(-w, w + 1):
            hoop = next((h for h in (4, 11, 18) if h <= j < h + 2), None)
            s = 4 if i < -2 else 3 if i < 3 else 2
            if hoop is None and (i + 6) % 4 == 3:
                s -= 1
            cells[x + 6 + i, y + j] = ("gold", s if j == hoop else 1) if hoop is not None else ("wood", s - 1)
    f.paint(cells)
    f.g(x + 1, y - 1, ["  3444443  ", " 3bbbbbbb3 ", "3bcddcbbbb2", " 233333332 "], "wood", "oil", rim=True)


def siphon(k):
    f = Fig()
    a = (0, 3, 4, 3, 0, -3, -4, -3)[k]
    steps(f, 0, 31, 31, 1, "grave")
    # the pipe bent over them, down into each barrel
    f.g(2, -9, [" " + "4" * 26 + " ", "4" + "3" * 26 + "3", "43" + "2" * 24 + "32"], "brass", rim=True)
    for x in (2, 27):
        for y in range(-6, 10):
            f.dot("brass", 4, (x, y)); f.dot("brass", 3, (x + 1, y)); f.dot("brass", 2, (x + 2, y))
    barrel(f, 0, 8)
    barrel(f, 19, 8)
    for x in (2, 27):  # their ends stand in the oil
        for y in (7, 8, 9):
            f.dot("brass", 4, (x, y)); f.dot("brass", 3, (x + 1, y)); f.dot("brass", 2, (x + 2, y))
    # the pump: a brass column and its spout
    block(f, 13, 2, 18, 20, "brass")
    f.dot("brass", 5, *[(14, y) for y in range(4, 19)])
    block(f, 12, 9, 19, 10, "gold")
    f.g(12, 15, ["34444443", "23333332", " 200002 "], "gold", rim=True)
    # the lever, rocking on its pin
    cells = {}
    for x in range(0, 32):
        y = -1 - round(a * (x - 15.5) / 15.5)
        for j in range(3):
            cells[x, y + j] = ("velvet" if x < 6 or x > 25 else "wood", (5, 4, 2)[j])
    f.paint(cells)
    disc(f, 15.5, 0, 3.2, "gold", 2, 5)
    # what it spills, and the tub
    for y in range(18, 25):
        s = (y - k) % 4
        f.dot("oil", (5, 4, 3, 4)[s], (15, y)); f.dot("oil", (4, 3, 3, 3)[s], (16, y))
        f.dot("oil", 2, (14, y), (17, y))
    r = k % 4
    f.g(6, 22, [
        "  4444444444444444  ",
        " 4bbbbbbbbbbbbbbbb3 ",
        "4bccccccccccccccccb3",
        "44bbbbbbbbbbbbbbbb33",
        "35555555555555554443",
        "23333333333333333332",
        " hjjiiiiiiiiiiihhhg ",
        " 233333333333333322 ",
        "  2222222222222222  ",
    ], "iron", "oil", "gold", rim=True)
    f.dot("oil", 4, (13 - r, 24), (12 - r, 24), (18 + r, 24), (19 + r, 24))
    f.dot("oil", 5, (14, 23), (15, 24), (16, 24), (17, 23))
    return f


# --- the heavies' strongroom ---------------------------------------------------------------------------
def gun_locker(k):
    f = Fig()
    lit = (0, 0, 1, 2, 2, 1, 1, 0)[k]
    left = k < 4
    # the cabinet, lined with velvet, the lamp's light on it
    block(f, 5, -6, 26, 30, "iron")
    fill(f, 6, -5, 25, 28, "velvet", 1)
    for y in range(-5, 29):
        for x in range(6, 26):
            d = max(abs(x - 18.5), abs(y + 1), (abs(x - 18.5) + abs(y + 1)) * 0.7)
            if d < 13 + lit:
                f.put(x, y, "velvet", 3 if d < 4 + lit else 2)
    # the harpoon
    block(f, 9, 3, 10, 27, "wood", 4)
    f.g(6, -4, ["   45   ", "   45   ", "  3445  ", "  3445  ", " 344445 ", "34344535", "34 34 35", "3  34  5", "  hijh  "], "steel", "steel", "gold", rim=True)
    f.g(8, 17, ["3443", "2332", "3443", "2332", "3443", "2332"], "leather", rim=True)
    # the breastplate
    f.g(13, 4, [
        " 344  443 ",
        "3444hh4443",
        "3454444432",
        "2345444332",
        "2344hh4332",
        " 344hh332 ",
        " 23444332 ",
        " hiiiiihg ",
        " 23422321 ",
    ], "steel", "steel", "gold", rim=True)
    # the great gun
    f.g(12, 15, [
        "        hj 45",
        "  444444hj445",
        "nn444444hj444",
        "nn333333hi333",
        "nm222222hi222",
        "mm hi   gh 22",
        "m  hh        ",
    ], "steel", "steel", "gold", "wood", rim=True)
    # shells for it, on the floor
    for x in (13, 16, 19, 22):
        f.g(x, 24, ["45", "34", "34", "23"], "gold", rim=True)
    # the lamp
    f.g(16, -5, ["  hi  ", " hiih ", "hiiiih", "ceeeec", " ceec "], "iron", "wick", "brass", rim=True)
    if lit:
        f.dot("wick", 5, (18, 0), (19, 0))
    # the doors, folded back
    for x0 in (0, 26):
        block(f, x0, -4, x0 + 5, 29, "iron", 3)
        block(f, x0 + 1, 4, x0 + 4, 11, "iron", 2)
        block(f, x0 + 1, 17, x0 + 4, 23, "iron", 2)
        for y in (0, 13, 25):
            row(f, "gold", 4, x0, x0 + 5, y); row(f, "gold", 2, x0, x0 + 5, y + 1)
    # the cornice and the foot
    f.g(0, -9, ["4" * 32, "3" * 32, "h" + "j" * 29 + "ih", "g" * 32], "iron", "iron", "brass", rim=True)
    block(f, 0, 29, 31, 31, "grave")
    # the lock, left hanging open
    x = 26 + (not left)
    f.g(x, 16, [" 444 ", " 4 3 ", " 4   "] if left else [" 444 ", " 4 3 ", "   3 "], "white", rim=True)
    f.g(x, 19, ["34444", "33#33", "33#32", "22222"], "gold", rim=True)
    return f


# --- the tricksters' still -----------------------------------------------------------------------------
def still(k):
    f = Fig()
    t = k / 8.0
    steps(f, 0, 31, 31, 1, "grave")
    # the firebox
    bricks(f, 0, 19, 18, 30)
    block(f, 0, 18, 18, 19, "grave", 4)
    fill(f, 4, 23, 14, 30, "town_brick", 0)
    for x in range(5, 14):
        f.dot("fire", 2, (x, 30))
    for x, h, p in ((6, 5, 0), (12, 5, 3), (9, 7, 5)):
        flame(f, x, 30, k + p, 4, h)
    # the belly
    f.ball(9, 10, 9.4, 9.2, "brass", lo=2, hi=4)
    f.dot("brass", 5, (4, 6), (5, 5), (4, 7), (5, 6), (6, 5))
    for x in range(1, 18):
        f.dot("gold", 3 if x < 12 else 2, (x, 12))
    f.dot("gold", 5, (3, 12), (6, 12), (9, 12), (12, 12), (15, 12))
    # its cap and the pipe over
    f.g(4, -4, ["  344443  ", " 34544332 ", "3454443332", "3444433322", " 23333322 ", "  222222  "], "brass", rim=True)
    f.limb([(9, -4), (9, -8), (25, -8), (25, -4)], "brass", 3, 0)
    # the coil
    for i in range(3):
        y = -4 + i * 4
        f.g(20, y, [" 3444444443 ", "345555444332", " 2222222222 "], "brass", rim=True)
    # the jar
    f.g(20, 8, ["  45444442  ", "  34444442  "], "leather", rim=True)
    cells = {}
    for y in range(10, 31):
        a, b = (21, 30) if y in (10, 11, 30) else (19, 31)
        for x in range(a, b + 1):
            glass = x in (a, b) or y == 30 or y < 14
            cells[x, y] = ("ice", 4 if x == a else 3 if x == b or y == 30 else 2) if glass else ("purple", 4 if y == 14 else 3 if x < 28 else 2)
    f.paint(cells)
    f.dot("ice", 5, *[(21, y) for y in range(12, 24)])
    for i in range(5):
        q = (t + i * 0.4) % 1.0
        x, y = (24, 28, 26, 23, 29)[i], round(28 - 13 * q)
        f.dot("purple", 5, (x, y), *(((x + 1, y), (x, y + 1), (x + 1, y + 1)) if i < 3 and y < 28 else ()))
    # a drop from the coil
    y = (9, 9, 10, 11, 12, 13, 0, 0)[k]
    if y:
        f.dot("purple", 5, (25, y), (26, y)); f.dot("purple", 4, (25, y + 1), (26, y + 1))
    return f


# --- the great hall ------------------------------------------------------------------------------------
def counting_house(k):
    f = Fig()
    tilt = (2, 1, 0, -1, -2, -1, 0, 1)[k]  # how far the copper is down
    steps(f, 0, 47, 47, 1, "grave")
    # brick between timbers
    bricks(f, 2, -2, 45, 46, 2)
    for x in (2, 44):
        block(f, x, -2, x + 1, 46, "wood")
    # the roof, patched like all of his
    roof(f, 6, 41, -11, 10, 0.0, 6)
    trim(f, 6, 41, -12)
    block(f, 9, -9, 15, -4, "brass")
    f.dot("brass", 5, (10, -8), (14, -8), (10, -5), (14, -5))
    # the shop front: a beam, two lit windows, a door
    block(f, 0, 27, 47, 29, "wood")
    for x0 in (3, 30):
        block(f, x0, 30, x0 + 14, 45, "wood", 2)
        fill(f, x0 + 1, 31, x0 + 13, 43, "wick", 3)
        fill(f, x0 + 1, 31, x0 + 13, 33, "wick", 4)
        row(f, "wood", 1, x0 + 1, x0 + 13, 44)
    sack = ["  3443  ", "   hh   ", "  3443  ", " 344433 ", "34454433", "34444332", "34443332", " 233322 "]
    f.g(4, 36, sack, "leather", "leather", "velvet", rim=True)
    f.g(36, 36, sack, "leather", "leather", "velvet", rim=True)
    for x, n in ((12, 4), (31, 4)):
        for i in range(n):
            f.g(x, 42 - i * 2, ["3454", "2332"], "gold", rim=True)
    block(f, 18, 30, 29, 46, "wood", 2)
    for x in (20, 24):
        block(f, x, 32, x + 3, 45, "velvet", 3)
    f.dot("gold", 5, (22, 39), (25, 39)); f.dot("gold", 3, (22, 40), (25, 40))
    # the scales: their post stands on the beam
    block(f, 17, 25, 30, 27, "brass")
    block(f, 22, -10, 25, 25, "brass")
    f.g(21, -13, ["  34  ", " 3454 ", "345443", " 2332 "], "gold", rim=True)
    cells = {}
    for x in range(6, 42):
        y = 1 + round(tilt * (23.5 - x) / 15.0)
        for j in range(3):
            cells[x, y + j] = ("brass", (5, 4, 2)[j])
    f.paint(cells)
    disc(f, 23.5, 2, 4.4, "gold", 2, 5)
    disc(f, 23.5, 2, 1.8, "red", 2, 4)
    # what hangs from it
    for cx, dy in ((8, tilt), (39, -tilt)):
        top, pan = 4 + dy, 22 + dy
        if cx == 8:
            for x, y in ((-7, 3), (-2, 3), (3, 3), (-5, 6), (0, 6), (-2, 9)):
                f.g(cx + x, pan - y, ["34445", "23333", "12222"], "copper", rim=True)
        else:
            for x in (-7, 5):
                f.g(cx + x, pan - 3, ["344", "333", "222"], "steel", rim=True)
            f.g(cx - 4, pan - 10, ["  34443  ", "  40003  ", "  40003  ", "  34443  ", " 3454433 ", " 3444332 ", "344444332", "344443332", "344443332", "233332222"], "steel", rim=True)
        n = pan - top
        f.paint({(cx + m * round(8.0 * j / n), top + j): ("gold", 4 if m < 0 else 3) for j in range(n) for m in (-1, 1)})
        f.g(cx - 1, top - 1, ["343", " 2 "], "gold", rim=True)
        f.g(cx - 8, pan, ["4" + "5" * 11 + "44443", " 3" + "4" * 9 + "33332 ", "  2" + "3" * 7 + "2222  ", "    222222222    "], "brass", rim=True)
    return f


def build():
    PACK.dress = {}
    for kind, fn, n, cell, tip in (("windlass", windlass, 16, 40, (8, 4)), ("siphon", siphon, 32, 56, (16, 18)), ("gun_locker", gun_locker, 32, 56, (16, 0)),
                                   ("still", still, 32, 56, (25, 20)), ("counting_house", counting_house, 48, 80, (24, 4))):
        PACK.add(kind, n, cell, {"idle": [fn(k) for k in range(8)]}, tip)
