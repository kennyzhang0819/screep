"""The Rover: a hunter on six wheels, built round one long gun. Two rails with the charge between them run out over a low wedge
of a hull; the hooded lens over the breech is what holds its prey, and the longer it holds the hotter the rails.
Every wheel rides on an arm of its own. All parts are drawn once and only moved."""
import math
from unit_ground_brush import Iron, add, once, wheel

N, GROWN = 38, 1.35  # the canvas, and what the view paces its gait by


WHEELS = (-2, 14, 35)
R = 6


@once
def tyre(turn):
    return wheel(R, turn, 4, "cyan", 1.6, 8, 0.6, 2.7, 2, 4)


def strut(a, b):
    """A swing arm from the hull to an axle, with a pin at its root."""
    s = Iron()
    l = math.dist(a, b)
    nx, ny = -(b[1] - a[1]) / l * 1.9, (b[0] - a[0]) / l * 1.9
    s.plate([(a[0] + nx, a[1] + ny), (b[0] + nx, b[1] + ny), (b[0] - nx, b[1] - ny), (a[0] - nx, a[1] - ny)], "mech_pale", 2)
    s.dots("gold", 4, a); s.dots("gold", 5, (a[0], a[1] - 1))
    return s


@once
def hull():
    """A wedge slung between its wheels."""
    s = Iron()
    s.plate([(-6, 18), (3, 17), (5, 26), (-3, 26)], "mech_dark", 3)
    s.light([(-8, 19), (-5, 19), (-4, 24), (-7, 24)], "cyan")
    s.plate([(-10, 14), (-5, 14.4), (5, 17), (3, 20), (-4, 19)], "mech", 3, fold=((-10, 15), (5, 18.4)))
    s.plate([(2, 20), (27, 20), (33, 26), (24, 30), (7, 29)], "mech_dark", 2)
    s.plate([(15, 17), (25, 17), (41, 27), (30, 28), (18, 26)], "mech", 3, fold=((15, 21), (41, 27)))
    s.plate([(20, 17), (24, 17), (30, 24), (28, 28), (24, 28), (26, 24)], "red", 3, fold=((19, 22), (32, 23)))
    s.plate([(2, 17), (14, 17), (20, 22), (16, 27), (6, 28), (7, 22)], "mech_pale", 2, fold=((6, 22), (20, 22)))
    s.trim((6, 28), (16, 27)); s.trim((18, 26), (30, 28), (40, 27))
    s.rivets((6, 19), (10, 19), (14, 19), (33, 24))
    return s


@once
def gun(hot):
    """Two rails with the charge between them, and the breech with its hooded lens."""
    s = Iron()
    s.plate([(9, 0.6), (32, 0.6), (38, 2), (38, 2.4), (9, 2.4)], "mech_pale", 3)
    s.plate([(9, 4.6), (38, 4.6), (38, 5.4), (32, 6.4), (9, 6.4)], "mech", 3)
    for x in range(9, 36):
        s.dots("cyan", 5 if hot == 2 else (5 if (x + hot) % 5 < 2 else 4) if hot else (4 if x % 5 < 2 else 3), (x, 3), (x, 4))
    for x in (14, 21, 28):
        s.plate([(x, 0), (x + 1.6, 0), (x + 1.6, 7), (x, 7)], "gold", 3)
    s.plate([(-6, 1.6), (-3, 0), (7, 0), (10, 1), (10, 7), (-3, 7), (-6, 5)], "mech", 3, fold=((-6, 4), (10, 4)))
    s.seam((1, 1), (2, 7)); s.rivets((-3, 2), (7, 5))
    # the hood
    s.plate([(-7, -5), (0, -4), (4, -5), (8, -2.4), (7, 1), (1, 1), (-2, -1)], "mech_dark", 3, fold=((-7, -4.4), (8, -1.4)))
    s.trim((-6, -5), (0, -4), (4, -5), (7, -3))
    s.light([(5, -2), (9, -2), (9.6, -0.6), (9, 1), (5, 1)], "cyan", low=3)
    return s


@once
def pennon(i):
    """A strip of red that streams from the hood."""
    s = Iron()
    for x in range(9):
        y = round(1.2 * math.sin(math.tau * i / 9 + x * 0.7) * min(1, x / 4))
        for j in range(3 if x < 6 else 2):
            s.dots("red", 4 if j == 0 else 2 if j == 2 or x > 7 else 3, (-x, y + j))
    s.dots("gold", 4, (0, 0), (0, 1), (0, 2)); s.dots("gold", 5, (0, -1))
    return s


@once
def burn(i):
    """What the engine throws out when it drives."""
    s = Iron()
    for x in range((5, 7, 6)[i]):
        for y in range(-2 + (x + i) // 4, 3 - (x + i + 2) // 4):
            s.dots("cyan", max(2, 5 - x // 2 - abs(y)), (-x, y))
    return s


def frame(bumps=(0, 0, 0), hull_y=0, kick=0, hot=0, turn=0.0, wave=0, back=0, drive=None):
    """`bumps`: how far each wheel is thrown up; `hull_y`: how far the hull has sunk between them; `kick`: how far the gun
    has slid back, `hot`: how its rails glow; `wave`: the clock of the pennon."""
    s = Iron()
    axles = [(x, N - 1 - R - b) for x, b in zip(WHEELS, bumps)]
    for x, y in axles:
        s.stamp(tyre(turn).dimmer().dimmer(), (x + 4, y - 1))
    if drive is not None:
        s.stamp(burn(drive), (-9, 21 + hull_y))
    s.stamp(pennon(wave), (0 - kick - back, 6 + hull_y))
    s.stamp(gun(hot), (7 - kick - back, 10 + hull_y))
    s.stamp(hull(), (-back, hull_y))
    for (x, y), root in zip(axles, ((7, 22), (8, 22), (26, 23))):
        s.stamp(strut((root[0] - back, root[1] + hull_y), (x, y)))
    for x, y in axles:
        s.stamp(tyre(turn), (x, y))
    return s


def build():
    up = lambda i, at: 1 if (i - at) % 12 in (0, 1, 2) else 0
    A = {
        "idle": [frame(hull_y=1 if 3 <= i <= 6 else 0, wave=i) for i in range(9)],
        "walk": [frame([up(i, 8), up(i, 5), up(i, 0)], (0, 0, -1, -1, 0, 0, 1, 0, 0, -1, 0, 0)[i], hot=1, turn=i / 12, wave=1.5 * i, drive=i % 3) for i in range(12)],
        "hit": [frame(hull_y=1, kick=5, hot=2, wave=2, back=1), frame(hull_y=1, kick=3, hot=1, wave=4, back=1), frame(kick=1, hot=1, wave=6)],
    }
    add("rover", GROWN, N, A, (45, 13))
