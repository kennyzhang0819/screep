"""The Battle Bus: a chapel keep on two rose windows for wheels, with a gallery its Archers stand in, a bell in its
tower, the army's great standard over their heads and a plough for a prow. Hull, tower and wheels are drawn once and only moved.
view/extras/humans_more.gd stands the riders at `deck`, and lays `rail`, the battlement they stand behind, over them."""
import math
from core import RAMPS
from unit_ground_brush import Iron, add, cloth, once, wheel

N, GROWN = 60, 1.4  # the canvas, and what the view paces its rolling by
DECK = 25  # the row the parapet starts at
WHEELS, R = ((7, 49), (47, 49)), 10
BAYS = (2, 13, 24, 35)  # where the merlons stand: a rider between each two
FINIAL = [" j ", "iji", " h "]


@once
def hull():
    s = Iron()
    # the far parapet, that the riders have behind them
    s.plate([(0, 21), (50, 21), (50, 28), (0, 28)], "mech_dark", 1)
    # the wall of the keep, and the frame it rolls on
    s.plate([(-3, 27), (52, 27), (53, 33), (53, 45), (-3, 45)], "mech", 2)
    s.plate([(-3, 45), (53, 45), (51, 52), (0, 52)], "mech_dark", 2)
    for x in (4, 14, 37, 47):
        s.plate([(x, 29), (x + 3, 29), (x + 3, 44), (x, 44)], "mech", 3)
        s.dots("mech_pale", 3, *[(x + 2, y) for y in range(32, 40)])
    # mudguards
    for cx, cy in WHEELS:
        arc = lambda r, a, b: [(cx + r * math.cos(math.radians(d)), cy + r * math.sin(math.radians(d))) for d in range(a, b, 6)]
        s.plate(arc(14, 188, 354) + arc(11, 188, 354)[::-1], "mech", 3)
        s.trim(*arc(14, 200, 342), step=3)
        s.rivets(*[(cx + 12.4 * math.cos(math.radians(d)), cy + 12.4 * math.sin(math.radians(d))) for d in (205, 235, 270, 305, 335)])
    # the shrine between the wheels
    s.plate([(18, 35), (22, 30), (27, 26), (32, 30), (36, 35), (36, 53), (33, 56), (21, 56), (18, 53)], "mech", 3)
    s.plate([(20, 36), (27, 29), (34, 36), (34, 53), (20, 53)], "gold", 3)
    s.plate([(21, 37), (27, 31), (33, 37), (33, 52), (21, 52)], "mech_dark", 1)
    for x, y in ((21.6, 39), (25.5, 35), (29.4, 39)):
        s.light([(x, y + 1), (x + 1.5, y - 1.5), (x + 3, y + 1), (x + 3, 51), (x, 51)], "fire")
    return s


@once
def tower():
    """Belfry and spire at the stern, with the stack behind it."""
    s = Iron()
    s.plate([(-10, 14), (-7, 14), (-7, 42), (-10, 42)], "mech_dark", 3)
    for y in (16, 23, 30, 37):
        s.trim((-10, y), (-8, y), step=3)
    s.plate([(-7, 22), (3, 22), (3, 45), (-7, 45)], "mech", 3)
    s.plate([(-7, 9), (3, 9), (3, 23), (-7, 23)], "mech", 3)
    s.plate([(-5, 13), (-2, 10), (1, 13), (1, 21), (-5, 21)], "mech_dark", 1)
    s.plate([(-8, 6), (4, 6), (4, 9), (-8, 9)], "mech_pale", 2)
    s.trim((-8, 9), (4, 9))
    s.plate([(-7, 6), (-2, -7), (3, 6)], "mech", 3, fold=((-2, -7), (-1, 6)))
    for y, w in ((3, 4), (-1, 3)):
        s.dots("gold", 4, (-2 - w, y), (-2 + w, y))
    s.letters(-3, -11, FINIAL)
    s.trim((-7, 23), (3, 23))
    s.light([(-4, 31), (-2, 28), (0, 31), (0, 38), (-4, 38)], "fire", top=4)
    return s


@once
def bell():
    s = Iron()
    s.letters(0, 0, ["  h  ", " ghi ", " ghij", "gghij", "ffghh", "  j  "])
    return s


@once
def prow():
    """The gatehouse of the driver, and the plough under it."""
    s = Iron()
    s.plate([(49, 25), (51, 19), (57, 19), (61, 27), (61, 39), (49, 39)], "mech", 3, fold=((54, 19), (56, 39)))
    s.trim((49, 26), (60, 26))
    s.plate([(53, 28), (61, 28), (62, 33), (53, 33)], "mech_dark", 1)
    s.light([(54, 29), (61, 29), (61.4, 32), (54, 32)], "fire", low=3)
    s.letters(52, 15, FINIAL)
    s.plate([(51, 38), (59, 37), (62, 45), (68, 57), (53, 57)], "mech_dark", 1)
    for a, b in ((52, 53), (54.5, 57), (57, 61), (59, 65)):
        s.plate([(a, 38), (a + 2, 38), (b + 3, 57), (b, 57)], "mech", 3 + (a > 55))
    s.plate([(51, 37), (60, 37), (61, 40), (51, 40)], "mech_pale", 2)
    s.plate([(54, 47), (63, 47), (64, 50), (55, 50)], "mech_pale", 2)
    s.rivets((53, 38), (57, 38), (56, 48), (60, 48))
    s.trim((53, 57), (68, 57))
    return s


@once
def rail():
    """The battlement: a parapet with a merlon on every buttress."""
    s = Iron()
    s.plate([(2, 25), (48, 25), (48, 31), (2, 31)], "mech", 3)
    s.trim((3, 31), (48, 31))
    for x in BAYS:
        s.plate([(x + 1, 24), (x + 3.5, 21), (x + 6, 24), (x + 6, 31), (x + 1, 31)], "mech_pale", 3)
        s.dots("gold", 4, (x + 3, 26), (x + 3, 27), (x + 4, 27)); s.dots("gold", 5, (x + 4, 26))
    return s


BELL = [(7, 4)] + [(x, y) for y in (5, 6, 7) for x in (6, 7, 8)] + [(x, 8) for x in range(5, 10)] + [(7, 10)]


def frame(t=0.0, roll=0.0, rock=0, ring=0.0, drag=0.0):
    s = Iron()
    for x, y in WHEELS:
        s.stamp(wheel(R - 1, roll).dimmer().dimmer(), (x + 5, y - 1))
    up = Iron()
    up.plate([(26, -6), (28, -6), (28, 28), (26, 28)], "mech_dark", 3)
    up.stamp(cloth(15, 17, t, mark=BELL, drag=drag, tails=3), (20, -4))
    up.plate([(18, -6), (36, -6), (36, -4), (18, -4)], "gold", 3)
    up.letters(26, -10, FINIAL)
    up.stamp(hull())
    up.stamp(tower())
    up.stamp(bell().rows(lambda y: ring * y / 3), (-4, 12))
    up.stamp(prow())
    up.stamp(rail())
    s.stamp(up, (0, rock))
    for x, y in WHEELS:
        s.stamp(wheel(R, roll), (x, y))
    return s


def build():
    rocks = {"idle": [0] * 4 + [1] * 4, "walk": [0, 0, -1, -1, 0, 0, 0, 0, -1, -1, 0, 0]}
    A = {
        "idle": [frame(i / 8, 0, rocks["idle"][i], math.sin(i / 8 * math.tau)) for i in range(8)],
        "walk": [frame(i / 6, i / 12 * 4 / 6, rocks["walk"][i], 2 * math.sin(i / 6 * math.tau), 4) for i in range(12)],
        "rail": [rail()],
    }
    add("battle_bus", GROWN, N, A, (56, 24), deck=DECK, rocks=rocks, stack_tip=(-9, 12))
