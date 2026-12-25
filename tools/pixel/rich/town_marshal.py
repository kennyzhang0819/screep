"""Five buildings of the Marshal's town: his miner, three houses that put troops on the reels, and the great foundry.
Gunmetal, gold trim, a little red. They stand wall to wall, so nothing sticks out sideways. See docs/rich-style.md."""
import math
import core
from core import Fig, PACK
from missions import wave, wall, steps, flame
from annexes import row, trim, disc


# --- pieces ------------------------------------------------------------------------------------------
def slab(f, x0, x1, y0, y1, ramp, steps_):
    """A flat block: one step a row, the last one going on to the foot."""
    f.paint({(x, y): (ramp, steps_[min(y - y0, len(steps_) - 1)]) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)})


def drum(f, x0, x1, y0, y1, ramp):
    """An upright round wall in flat bands: lit left of the middle, dark to the right."""
    w = x1 - x0 + 1.0
    band = lambda q: 2 if q < 0.12 else 4 if q < 0.42 else 3 if q < 0.76 else 2
    f.paint({(x, y): (ramp, band((x - x0 + 0.5) / w)) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)})


def hoop(f, x0, x1, y):
    """A gold band round a drum."""
    trim(f, x0, x1, y)
    q = x0 + round((x1 - x0) * 0.25)
    f.dot("gold", 5, (q, y), (q + 1, y))


# --- one tile ------------------------------------------------------------------------------------------
def drill_rig(k):
    f = Fig()
    # the hole
    row(f, "iron", 1, 3, 9, 13); row(f, "iron", 0, 2, 9, 14); row(f, "iron", 0, 3, 9, 15)
    f.dot("copper", 3, (2, 15), (9, 15))
    # the bit: grooves that climb round a fat cone
    slab(f, 4, 8, 3, 5, "steel", (3,))
    cells = {}
    for j, h in enumerate((3, 3, 3, 2, 2, 2, 1, 1, 0)):
        for i in range(-h, h + 1):
            cells[6 + i, 4 + (2 <= k < 6) + j] = ("steel", 2 if (2 * j + i - k) % 8 < 3 else 4 if i == h and h else 5)
    f.paint(cells)
    # two legs and the beam across them
    for x in (0, 14):
        f.paint({(x + i, y): ("steel", 4 - 2 * i) for i in (0, 1) for y in range(2, 16)})
    slab(f, 0, 15, -2, 1, "steel", (5, 3, 3, 2))
    slab(f, 4, 8, 2, 3, "gold", (4, 2))
    # the motor over the bit
    slab(f, 2, 9, -6, -2, "steel", (5, 4, 3, 3, 3))
    trim(f, 2, 9, -3)
    f.dot("cyan", 4, (12, -1), (13, -1)); f.dot("cyan", 3, (12, 0), (13, 0))
    # the tray, heaped
    f.g(10, 6, [
        "  34  ",
        " 3453 ",
        " 23334",
        "342234",
        "443123",
        "333234",
    ], "copper", rim=True)
    f.g(10, 12, ["444444", "233332", "222222", "111111"], "steel", rim=True)
    return f


# --- two by two ----------------------------------------------------------------------------------------
def bolt(f, x, y):
    """A bolt stuck in the board at (x, y), its feathers up and to the right."""
    f.paint({(x + i + j, y - i): ("iron", 1) for i in range(4) for j in (0, 1)}, rim=False)
    f.g(x + 4, y - 6, [".33", "343", "33."], "cyan", rim=True)


def archer_range(k):
    f = Fig()
    steps(f, 0, 31, 31, 1)
    slab(f, 1, 30, 2, 29, "iron", (1,))
    # the board: a ring to every two pixels and a half
    cx, cy = 12.5, 17.5
    for r, ramp, s in ((12.2, "gold", 4), (10.2, "red", 3), (7.6, "bone", 4), (5.2, "red", 3), (2.6, "gold", 4)):
        f.paint({(x, y): (ramp, s - (x - cx + y - cy > r * 0.9)) for x in range(0, 26) for y in range(4, 31) if math.hypot(x - cx, y - cy) <= r}, rim=r > 12)
    bolt(f, 5, 15)
    bolt(f, 15, 25)
    # one more strikes, shakes, and is pulled out
    if k == 2:
        bolt(f, 15, 14)
    elif 3 <= k < 7:
        bolt(f, 12, 17 + (0, 1, 0, 0)[k - 3])
    # the rack
    for x in (25, 29):
        f.paint({(x + i, y): ("wood", 4 - i) for i in (0, 1) for y in range(13, 27)})
        f.g(x, 8, ["34"] * 5, "cyan", rim=True)
        f.g(x, 26, ["45", "34", "3."], "steel", rim=True)
    for y in (16, 22):
        slab(f, 25, 30, y, y + 1, "gold", (4, 2))
    # its posts
    for x in (0, 31):
        f.paint({(x, y): ("steel", 4 if x == 0 else 2) for y in range(2, 30)}, rim=False)
    # the awning: ribbed plate
    cells = {}
    for y in range(-8, 4):
        d = max(0, -1 - y)
        for x in range(d, 32 - d):
            cells[x, y] = ("steel", 5 if y == -8 else 2 if x % 6 == 3 and 4 < x < 28 else 4 if y < -2 else 3)
    f.paint(cells)
    trim(f, 0, 31, 2)
    return f


def infirmary(k):
    f = Fig()
    steps(f, 0, 31, 31, 1)
    wall(f, 1, 4, 30, 29, "steel", 0, 0, 3)
    # a low round roof
    cells = {}
    for y in range(-8, 3):
        d = (7, 4, 2, 1, 1)[y + 8] if y < -3 else 0
        for x in range(d, 32 - d):
            cells[x, y] = ("steel", 5 if y == -8 else 4 if y < -3 else 3)
    f.paint(cells)
    # the cross
    slab(f, 1, 19, 9, 28, "white", (4,))
    row(f, "white", 2, 1, 19, 28)
    f.paint({(x, y): ("red", 3) for x in range(3, 18) for y in range(12, 27) if 8 <= x <= 12 or 17 <= y <= 21})
    f.dot("red", 2, *[(x, y) for x, y in [(x, 26) for x in range(8, 13)] + [(x, 21) for x in (3, 4, 5, 6, 7, 13, 14, 15, 16, 17)]])
    # the awning
    for x in range(32):
        light = (x // 4) % 2 == 0
        for j in range(8 + (x % 4 in (1, 2))):
            f.put(x, 1 + j, "white" if light else "steel", (4 if light else 3) - (j > 6))
    trim(f, 0, 31, -1)
    # the flask and its drip
    f.paint({(x, y): ("iron", 1) for x in range(21, 30) for y in range(11, 29)})
    f.paint({(x, y): ("steel", 4 - (x > 30)) for x in (30, 31) for y in range(9, 30)}, rim=False)
    f.limb([(24, 10), (24, 12)], "gold", 2, 0)
    glass, top = {}, (2, 3, 3, 4, 4, 5, 4, 3)[k]
    for j, h in enumerate((2, 2, 3, 4, 4, 4, 4, 3, 2)):
        for x in range(25 - h, 25 + h):
            full = j >= top
            glass[x, 12 + j] = ("cyan", 4 if j == top else 3 if x < 26 else 2) if full else ("white", 1)
    f.paint(glass)
    f.dot("white", 5, (22, 15), (22, 16), (23, 14))
    f.dot("gold", 4, (24, 21)); f.dot("gold", 2, (25, 21))
    if k % 4 < 3:  # two drops to a loop, into the dish
        f.dot("cyan", 5, (24, 22 + k % 4)); f.dot("cyan", 4, (24, 23 + k % 4))
    f.g(21, 26, ["cdddddcb", "34444432", " 233332 "], "steel", "cyan", rim=True)
    return f


def fire_hall(k):
    f = Fig()
    steps(f, 0, 31, 31, 1)
    wall(f, 8, 2, 23, 29, "steel", 0, 0, 3)
    # pipes to the nozzle
    for m in (0, 1):
        X = lambda x: 31 - x if m else x
        for a, b in (((X(5), 4), (X(5), 1)), ((X(5), 1), (X(15), 1))):
            f.limb([a, b], "steel", 3, 0)
    f.g(12, -2, [" 344443 ", "hiiiiiih", "ghhhhhhg", " 233332 ", " 233332 ", "34444443", "23333332"], "steel", "steel", "gold", rim=True)
    flame(f, 15.5, -2, k, 8, 6)
    # the tanks
    for x0 in (0, 22):
        x1 = x0 + 9
        drum(f, x0, x1, 6, 29, "steel")
        f.g(x0, 3, ["  345433  ", " 34544333 ", "3445443332"], "steel", rim=True)
        hoop(f, x0, x1, 9); hoop(f, x0, x1, 25)
        f.g(x0 + 2, 14, ["  34  ", " 3443 ", "344433", "233332", " 2332 ", "  22  "], "red", rim=True)
    # the door
    door = {}
    for y in range(9, 30):
        for x in range(9, 23):
            d = math.hypot(x - 15.5, min(0, y - 15.5))
            if d <= 6.9:
                door[x, y] = ("gold", 4 if x < 16 else 3) if d > 5.2 else ("fire", 1)
    f.paint(door)
    flame(f, 15.5, 27, k, 9, 13)
    slab(f, 9, 22, 28, 29, "gold", (4, 2))
    return f


def oil_pump(k):
    f = Fig()
    down = (0, 1, 3, 5, 6, 5, 3, 1)[k]
    steps(f, 0, 31, 31, 1)
    # the piston: a bright rod under a broad head
    f.paint({(x, y): ("steel", (3, 5, 5, 4, 4, 3, 2, 2)[x - 12]) for x in range(12, 20) for y in range(-6 + down, 4)})
    slab(f, 10, 21, -8 + down, -5 + down, "steel", (5, 4, 3, 2))
    # the housing
    slab(f, 0, 31, 2, 29, "steel", (5, 4, 4, 3))
    f.paint({(x, y): ("steel", 2) for x in (30, 31) for y in range(5, 30)}, rim=False)
    # the collar
    slab(f, 10, 21, 2, 7, "gold", (5, 4, 4, 3, 3, 2))
    # a tall glass each side, the oil in it going with the piston
    for x0 in (2, 22):
        for grow, ramp in ((1, "iron"), (0, "oil")):
            cells = {}
            for y in range(6 - grow, 20 + grow):
                for x in range(x0 - grow, x0 + 8 + grow):
                    if min(x - x0, x0 + 7 - x) + min(y - 6, 19 - y) < 1 - grow:
                        continue
                    top = 7 + down
                    cells[x, y] = ("iron", 1) if grow or y < top else ("oil", 4 if y == top else 3 if x < x0 + 3 else 2)
            f.paint(cells, rim=False)
    # the spout
    slab(f, 12, 19, 11, 14, "gold", (4, 3, 3, 2))
    # the trough, full
    slab(f, 1, 30, 22, 29, "steel", (5, 3, 3, 3, 3, 3, 3, 2))
    f.paint({(x, y): ("oil", 1 if y == 23 else 3 if y == 24 else 2) for x in range(3, 29) for y in range(23, 27)})
    f.dot("oil", 4, *[(x, 24) for x in (5, 6, 7, 8, 22, 23, 24)])
    slab(f, 13, 18, 15, 24, "steel", (4, 3, 3, 3, 3, 3, 3, 3, 3, 2))
    return f


# --- three by three ------------------------------------------------------------------------------------
HEAT = (5, 5, 4, 4, 3, 3, 2, 2)


def smelter(k):
    f = Fig()
    steps(f, 0, 47, 47, 1)
    # the hall behind
    wall(f, 8, 6, 39, 45, "iron", 0, 0, 2)
    # a stack at each side
    for x0 in (0, 37):
        x1 = x0 + 10
        drum(f, x0 + 1, x1 - 1, -9, 45, "steel")
        slab(f, x0, x1, -13, -9, "steel", (5, 4, 3, 3, 2))
        hoop(f, x0 + 1, x1 - 1, -7)
        hoop(f, x0 + 1, x1 - 1, 30)
        slab(f, x0, x1, 40, 45, "steel", (5, 4, 3, 3, 2))
        f.g(x0 + 3, 15, ["11111", "1ccc1", "1ddd1", "1ddd1", "1ccc1", "1ccc1", "1bbb1", "11111"], "iron", "cyan")
    # the crucible, hung between them
    slab(f, 9, 38, 5, 9, "gold", (4, 3, 3, 2, 2))
    half = lambda y: 15 if y < 8 else 15 - (y - 8) * 0.42 if y < 19 else 10.4 - (y - 18) * 1.3
    cells = {}
    for y in range(-3, 24):
        for x in range(8, 40):
            u = (x - 23.5) / half(y)
            if abs(u) <= 1:
                cells[x, y] = ("steel", 2 if u < -0.86 else 4 if u < -0.25 else 3 if u < 0.5 else 2)
    f.paint(cells)
    glow = 1 if k % 8 < 4 else 0
    for y in range(-8, 3):
        for x in range(8, 40):
            d = (abs((x - 23.5) / 15.7) ** 2.6 + abs((y + 3) / 5.2) ** 2.6) ** (1 / 2.6)
            if d <= 1:
                f.put(x, y, "gold" if d > 0.82 else "copper", (4 if y < -2 or x < 20 else 3) if d > 0.82 else 2 if y < -5 else 5 if d < 0.34 + 0.12 * glow else 4 if d < 0.62 + 0.06 * glow else 3)
    trim(f, 9, 38, 8)  # the hoop it hangs by
    f.dot("gold", 5, *[(x, 8) for x in range(12, 38, 5)])
    # the spout, the stream, the trough
    f.g(19, 14, ["  hiiiih  ", " hiiiiihh ", " hi    hh ", " hi    hg ", " gh    gg "], "iron", "iron", "gold", rim=True)
    for y in range(16, 35):
        for x in range(21, 27):
            edge = x in (21, 26)
            f.put(x, y, "copper", 3 if edge else 5 if (y - 2 * k + (x == 22) + (x == 25)) % 8 < 5 else 4)
    slab(f, 6, 41, 33, 36, "steel", (4, 3, 2, 2))
    for x in range(8, 40):
        f.put(x, 34, "copper", 5 if abs(x - 23.5) < 4 else 4); f.put(x, 35, "copper", 3)
    # four moulds that fill in turn
    for i in range(4):
        x, s = 5 + i * 10, HEAT[(k - 2 * i) % 8]
        slab(f, x, x + 7, 38, 45, "steel", (5, 4, 3, 3, 3, 3, 2))
        f.paint({(x + a, y): ("copper", s if y < 42 else max(1, s - 1)) for a in range(1, 7) for y in range(39, 44)}, rim=False)
        f.dot("copper", min(5, s + 1), (x + 1, 39), (x + 2, 39))
    return f


def build():
    PACK.dress = dict(core.HUMAN_DRESS)
    for kind, fn, n, cell, tip in (("drill_rig", drill_rig, 16, 40, (5, 14)), ("archer_range", archer_range, 32, 56, (12, 17)),
                                   ("infirmary", infirmary, 32, 56, (10, 19)), ("fire_hall", fire_hall, 32, 56, (15, -4)),
                                   ("oil_pump", oil_pump, 32, 56, (15, 2)),
                                   ("smelter", smelter, 48, 80, (24, 20))):
        PACK.add(kind, n, cell, {"idle": [fn(k) for k in range(8)]}, tip)
