"""What a unit can be told to do, as icons: one bone-grey tone for all of them, no second colour, each one big plain shape.
Abilities keep their colours, so that what every unit can do stands back behind what only this one can. See
docs/rich-style.md."""
import core
from core import PACK
from beasts import poly
from icons import icon

core.RAMPS["order"] = ["#1a1714", "#4b443c", "#776d61", "#a2978a", "#c6bcac", "#dfd6c6"]
core.RAMPS["frost"] = ["#14202b", "#2f6f8c", "#4fa3bf", "#8ad8ea", "#c8f1fa", "#f2fdff"]


def shape(f, pts, split=None):
    """A flat shape: lit above and left of the line `split` (a function of x and y, above 0 when lit), else in shade."""
    f.paint(poly(pts, lambda x, y: ("order", 4 if split is None or split(x, y) > 0 else 3)))


def arrow(f, x0, x1, y, shaft, head):
    """Lying on row `y`, from x0 to its point at x1; its shaft and its head are so many pixels high to either side."""
    d = 1 if x1 > x0 else -1
    neck = x1 - d * head
    shape(f, [(x0, y - shaft), (neck, y - shaft), (neck, y - head), (x1, y), (neck, y + head), (neck, y + shaft), (x0, y + shaft)], lambda x, y_: y - y_)


def move(f):
    arrow(f, 0.6, 14.6, 7.5, 2.4, 6.6)


def patrol(f):  # there and back
    arrow(f, 0.6, 14.4, 4, 1.4, 4)
    arrow(f, 14.4, 0.6, 11, 1.4, 4)


def stop(f):  # an open hand
    f.g(1, 1, [
        "......44......",
        "...44.44.44...",
        "...44.44.44.33",
        "...44.44.44.33",
        "...44.44.44.33",
        "...44.44.44.33",
        "...44444444433",
        "44.44444444433",
        "44444444444433",
        ".4444444444333",
        "..444444444333",
        "...4444444333.",
        "....44444333..",
        "....44444333..",
    ], "order")


def hold(f):  # a shield
    for y in range(1, 15):
        w = 6 if y < 8 else (6, 6, 5, 4, 3, 2, 1)[y - 8]
        for x in range(8 - w - 1, 8 + w + 1):
            f.put(x, y, "order", 4 if x < 8 else 3)
    f.dot("order", 2, *[(x, 5) for x in range(3, 13)], *[(x, 6) for x in range(3, 13)])
    f.dot("order", 2, *[(x, y) for x in (7, 8) for y in range(3, 12)])


def attack(f):  # a sword
    f.limb([(1.5, 13.5), (5, 10)], "order", 2, 1)
    shape(f, [(10.6, 0.6), (14.6, 0.6), (14.6, 4.6), (8, 11.2), (4, 7.2)], lambda x, y: 15.2 - x - y)
    shape(f, [(1.4, 6.6), (3.4, 4.6), (10.6, 11.8), (8.6, 13.8)], lambda x, y: 8.4 - x)


def rally(f):  # a flag
    f.paint({(x, y): ("order", 4 if x == 3 else 2) for x in (3, 4) for y in range(1, 15)})
    shape(f, [(5, 1), (14.5, 5.2), (5, 9.6)], lambda x, y: 5.4 - y)


def cancel(f):  # a cross
    f.paint({(x, y): ("order", 4 if x + y < 15 else 3) for y in range(1, 15) for x in range(1, 15) if min(abs(x - y), abs(x + y - 15)) <= 2 and max(abs(x - y), abs(x + y - 15)) <= 11})


def scrap(f):  # a sledgehammer
    f.limb([(2, 14), (9, 7)], "order", 2, 1)
    shape(f, [(4.5, 4.5), (8, 1), (14.5, 7.5), (11, 11)], lambda x, y: 9.4 - (x + y) / 1.6)


def load(f):  # a crate and an arrow into it
    f.paint({(x, y): ("order", 2 if y == 8 or x in (1, 14) or y == 14 else 3) for x in range(1, 15) for y in range(8, 15)})
    f.dot("order", 1, *[(x, 9) for x in range(4, 12)])
    shape(f, [(6, 0.6), (10, 0.6), (10, 5), (13, 5), (8, 10.4), (3, 5), (6, 5)], lambda x, y: 8 - x)


def frost(f):  # a snowflake, the one with a colour: a slot of the rounds' shop that stays
    arm = [(d, 0) for d in range(1, 7)] + [(4, -1), (5, -2), (4, 1), (5, 2)]
    slant = [(d, d) for d in range(1, 5)] + [(3, 1), (1, 3)]
    for flip in (lambda x, y: (x, y), lambda x, y: (y, x)):
        for x, y in arm:
            x, y = flip(x, y)
            for sx, sy in ((1, 1), (-1, -1)):
                f.put(7 + x * sx, 7 + y * sy, "frost", 4 if x * sx + y * sy < 0 else 3)
    for x, y in slant:
        for sx in (1, -1):
            for sy in (1, -1):
                f.put(7 + x * sx, 7 + y * sy, "frost", 3 if sy < 0 else 2)
    f.put(7, 7, "frost", 5)


def build():
    for name, fn in (("move", move), ("stop", stop), ("hold", hold), ("patrol", patrol), ("attack", attack), ("rally", rally), ("cancel", cancel), ("scrap", scrap), ("load", load), ("frost", frost)):
        icon("icon_" + name, fn)
