"""Drafts of the third act's bosses (docs/images/act3-bosses.png), two designs for each kind: stills, built into nothing until
one is chosen. The ground is at 130."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import math
import core
from core import rnd
from zombie_brush import *
from zombie_act3 import BLOOD, DOOR, HEX, O, ROBE, WARD, foot, limb, outline, paw, pt

core.RAMPS.update({
    "zb3_ash": ["#17131c", "#3a3340", "#6a5f66", "#9c8e88", "#cbbda9", "#f2e8d0"],
    "zb3_veil": ["#0c0913", "#1c1628", "#302642", "#4a3a60", "#6c5886", "#a08cb8"],
    "zb3_flay": ["#1f0b18", "#4a182a", "#80303c", "#b4544c", "#dd8d70", "#f7cda6"],
})
ASH, VEIL, FLAY = "zb3_ash", "zb3_veil", "zb3_flay"
G = 130


def big_fist(c, p, ramp, k=1.0, step=3):
    """Knuckles down on the ground at p's height + 14 k."""
    x = Place(p)
    c.flesh(x, [([(-10 * k, -2 * k), (0, -5 * k), (9 * k, -3 * k), (12 * k, 5 * k), (10 * k, 12 * k), (-10 * k, 12 * k), (-12 * k, 5 * k)], ramp, 7 * k, 0)], seed=5, base=step - .6)
    for i, a in enumerate((-11, -5.4, .2, 5.8)):
        c.flesh(x, [([(a * k, 4 * k), ((a + 5.4) * k, 3 * k), ((a + 5.8) * k, 9 * k), ((a + 5) * k, 14 * k), ((a + .8) * k, 14 * k)], ramp, 3.2 * k, 0)], seed=i, base=step - 1 + i * .3)
        c.slab(x, [((a + 1.2) * k, 11.4 * k), ((a + 4.6) * k, 11.2 * k), ((a + 4.6) * k, 14.4 * k), ((a + 1.6) * k, 14.4 * k)], BONE, 2 + i // 2)


# =================================================================================================
# TWINS, first design: the Sundered. One body cut in two and sewn shut: he has three of its arms, she its head and one.
# =================================================================================================

def sundered_heavy():
    c = Zed()
    limb(c, (70, 58), (94, 76), (98, 108), 19, BRUISE, 2.2, 3); big_fist(c, (99, 113), BRUISE, 1.2, 2)
    limb(c, (54, 96), (66, 108), (62, 124), 17, BRUISE, 2.2, 5); foot(c, 64, G, BRUISE, 2, 2)
    c.flesh(O, [
        ([(12, 96), (6, 74), (12, 52), (30, 38), (56, 36), (76, 48), (80, 70), (72, 94), (54, 108), (28, 108)], BRUISE, 26, 0),
        ([(10, 70), (16, 50), (34, 38), (58, 38), (66, 50), (46, 62), (24, 74)], BRUISE, 13, 9),
        ([(36, 82), (58, 76), (76, 84), (70, 100), (52, 110), (36, 104)], PALE, 13, 8)], seed=3, size=3)
    # where she was: a seam from throat to hip, pulled shut over ribs that no longer meet
    c.ribs(O, [(50, 58), (66, 52), (76, 62), (72, 78), (56, 80), (48, 70)], [[(48, 62), (58, 58), (62, 62)], [(48, 69), (58, 66), (62, 70)], [(50, 76), (58, 74), (63, 77)], [(77, 60), (70, 60), (67, 64)], [(77, 68), (70, 68), (67, 72)]], 3, 3)
    for v in (57, 64, 71, 78):
        c.stroke(O, [(58, v + 2), (71, v - 2)], SHROUD, 5)
    c.meat(O, [(14, 78), (28, 74), (34, 90), (24, 100), (14, 94)], 70, 5); c.stitch(O, [(16, 62), (32, 60), (48, 50), (62, 40)], gap=4, long=2.2); c.sores(O, (42, 92), (62, 96), (28, 52))
    for i, (u, v, a) in enumerate(((10, 78, 184), (8, 68, 192), (11, 57, 206), (18, 47, 222), (28, 40, 240), (40, 36, 256))):
        c.spine(O, [(u, v), pt((u, v), a, 7)], 5, 2, BONE, 2, 3)
    c.slab(O, ragged([(34, 102), (60, 102), (64, 118), (54, 114), (48, 124), (38, 114), (32, 120)], 1.2, 4, 4), VEIL, 3); c.chain([(16, 98), (34, 106), (54, 106), (70, 96)], IRON)
    limb(c, (30, 98), (26, 112), (20, 124), 18, BRUISE, 3, 6); foot(c, 24, G, BRUISE, 2.1, 3)
    zombie_head(c, Place((74, 60), 8), 1.12, "zombie_4", 5, crown=.5)
    c.stitch(O, [(68, 48), (76, 50), (80, 44)], gap=3, long=1.6)
    # the arm that was hers, out of his shoulder, and his own
    limb(c, (44, 44), (30, 24), (46, 8), 13, PALE, 3, 4); paw(c, (46, 8), -50, 2, PALE, 3); c.stitch(O, [(36, 42), (42, 36), (50, 40)], gap=3.4, long=2)
    limb(c, (34, 58), (34, 84), (48, 108), 24, BRUISE, 3, 3); big_fist(c, (52, 113), BRUISE, 1.3, 3)
    c.meat(O, [(28, 64), (40, 62), (42, 78), (32, 82)], 90, 6); c.plate(O, [(38, 98), (56, 96), (58, 104), (40, 106)], 3, None, .4, 4, ((42, 101), (52, 100)))
    return c


def sundered_lean():
    c = Zed()
    limb(c, (30, 78), (44, 98), (38, 124), 9, ASH, 2.2, 3, .7); foot(c, 40, G, ASH, 1.5, 2)
    limb(c, (22, 78), (14, 102), (20, 124), 10, ASH, 3, 4, .7); foot(c, 20, G, ASH, 1.6, 3)
    # a body that is one side of a body
    c.flesh(O, [([(14, 80), (12, 56), (16, 38), (26, 30), (36, 34), (38, 50), (36, 70), (32, 84), (20, 86)], ASH, 11, 0)], seed=4)
    c.ribs(O, [(24, 40), (36, 38), (38, 58), (27, 62)], [[(22, 44), (30, 43), (37, 46)], [(22, 50), (30, 49), (37, 52)], [(23, 56), (30, 55), (36, 58)]], 2.6, 5)
    c.stitch(O, [(16, 40), (20, 56), (18, 76)], gap=4, long=2.4); c.meat(O, [(14, 62), (22, 62), (22, 76), (15, 76)], 90, 3)
    c.slab(O, ragged([(10, 78), (38, 76), (42, 98), (36, 94), (32, 110), (24, 98), (16, 112), (12, 98), (4, 104)], 1.3, 4, 5), VEIL, 3, ((26, 76), (22, 110))); c.stroke(O, [(11, 80), (37, 78)], HEX, 3)
    c.slab(O, ragged([(10, 44), (16, 32), (28, 28), (40, 34), (38, 42), (28, 38), (20, 46), (12, 60)], 1.1, 3.4, 6), VEIL, 3)
    # the head of both: far too long behind, sewn along the top
    c.flesh(O, [([(30, 32), (20, 20), (6, 14), (-2, 2), (4, -10), (20, -15), (36, -12), (42, 0), (40, 18)], FRESH, 13, 0)], seed=6)
    zombie_head(c, Place((34, 28), 4), 1.3, "zombie_5", 7)
    c.flesh(O, [([(26, 6), (12, 12), (-1, 3), (4, -9), (20, -14), (34, -11), (40, -4), (34, 0)], FRESH, 10, 3)], seed=8)
    c.stitch(O, [(0, 4), (10, 0), (22, -1), (36, -6)], gap=3.6, long=2.2); c.patch(O, [(6, -6), (16, -12), (22, -9), (14, -3)], BRUISE, 0, .8, 3); c.veins(O, [(8, 8), (14, 5), (20, 8)], [(24, -12), (28, -7), (34, -8)])
    # one arm, and what she does with it
    limb(c, (32, 40), (52, 52), (66, 30), 7.4, ASH, 3, 5); paw(c, (66, 30), -70, 1.5, ASH, 3, 1.6, 1.3)
    for r, s in ((6.4, 2), (4.6, 3), (2.8, 5)):
        c.slab(O, [pt((71, 16), q, r * (1 if q % 90 else 1.4)) for q in range(0, 360, 45)], HEX, s, dark=0)
    for q in (20, 110, 200, 290):
        c.dots(HEX, 4, pt((71, 16), q, 11), pt((71, 16), q + 14, 12))
    c.slab(O, [(26, 28), (38, 27), (39, 31), (27, 32)], IRON, 3)
    return c


def c_eye(x, y, name="zombie_5"):
    px = {(x + i, y + j): (FRESH, 3) for i in range(-3, 8) for j in range(-3, 8)}
    was = dict(px); core.set_eye(px, x, y, name)
    return {q: ("white", 4) if v == core.WHITE else v for q, v in px.items() if v != was[q]}


# =================================================================================================
# TWINS, second design: the Butcher and the Widow, still joined by the red thread they were sewn with.
# =================================================================================================

def butcher():
    c = Zed()
    limb(c, (76, 56), (92, 72), (104, 60), 15, HIDE, 2.2, 3)
    c.spine(O, [(104, 58), (108, 46), (112, 34)], 4, 3, IRON, 3, 4); c.spine(O, [(111, 36), (117, 28), (128, 30), (131, 42), (124, 51), (117, 47)], 5, 1, IRON, 3, 5); paw(c, (104, 58), -60, 1.8, HIDE, 2)
    limb(c, (60, 98), (72, 110), (68, 124), 18, HIDE, 2.2, 5); foot(c, 70, G, HIDE, 2, 2)
    # wide as a door, no neck, a belly in an apron
    c.flesh(O, [([(10, 100), (4, 78), (8, 54), (22, 40), (50, 34), (76, 40), (88, 56), (88, 80), (78, 100), (56, 112), (28, 112)], HIDE, 26, 0),
                ([(8, 70), (10, 52), (26, 40), (50, 36), (60, 46), (40, 58), (20, 72)], HIDE, 12, 9), ([(38, 78), (62, 70), (86, 76), (84, 96), (64, 112), (40, 108)], PALE, 16, 9)], seed=6, size=3)
    c.meat(O, [(12, 74), (26, 72), (30, 90), (18, 96)], 80, 4); c.patch(O, [(34, 42), (52, 38), (60, 46), (44, 54)], BRUISE, 0, 1.2, 3); c.stitch(O, [(34, 42), (42, 54), (58, 48)], gap=4, long=2.2)
    c.slab(O, ragged([(44, 62), (74, 58), (86, 66), (88, 90), (82, 112), (74, 106), (66, 118), (54, 110), (44, 116), (40, 90)], 1.2, 4, 6), SHROUD, 3, ((64, 60), (62, 114)))
    for pts in ([(56, 74), (66, 70), (72, 78), (64, 86), (56, 82)], [(74, 88), (82, 86), (80, 96), (73, 96)], [(48, 96), (56, 94), (54, 102)]):
        c.patch(O, pts, BLOOD, -1, 1, 5, False)
    c.stroke(O, [(44, 62), (58, 50), (72, 58)], DOOR, 3); c.chain([(8, 94), (24, 104), (42, 104)], RUST)
    limb(c, (32, 100), (28, 112), (24, 124), 19, HIDE, 3, 6); foot(c, 26, G, HIDE, 2.1, 3)
    zombie_head(c, Place((72, 48), 6), 1.3, "zombie_5", 5, crown=.3)
    c.slab(O, [(62, 40), (62, 33), (70, 30), (82, 31), (86, 34), (76, 35), (68, 42)], DOOR, 2)
    limb(c, (28, 56), (14, 82), (30, 100), 22, HIDE, 3, 3)
    c.slab(O, [(24, 100), (30, 96), (58, 112), (56, 117)], WOOD, 3); c.slab(O, [(48, 98), (76, 108), (84, 124), (56, 122), (44, 110)], IRON, 4, ((50, 108), (80, 118))); c.stroke(O, [(50, 118), (58, 122), (83, 124)], IRON, 5); c.patch(O, [(66, 112), (80, 116), (82, 123), (68, 121)], BLOOD, 0, 1, 4, False)
    big_fist(c, (32, 100), HIDE, .95, 3)
    return c


def widow():
    c = Zed()
    # a gown that runs out along the ground, tall as two men, a veil over all of it
    c.slab(O, ragged([(26, 40), (12, 70), (0, 104), (-18, 126), (-24, 130), (52, 130), (46, 100), (46, 66), (44, 40)], 1, 5, 2), VEIL, 1)
    c.slab(O, ragged([(28, 44), (18, 76), (12, 104), (4, 130), (58, 130), (50, 104), (46, 74), (44, 44)], 1, 5, 3), VEIL, 3, ((38, 44), (28, 130)))
    for a, b, s in (((30, 60), (16, 126), 1), ((34, 56), (28, 128), 4), ((40, 64), (42, 128), 1), ((44, 70), (52, 126), 4), ((26, 80), (10, 128), 4)):
        c.stroke(O, [a, b], VEIL, s)
    for i in range(9):
        c.tuft(O, (6 + i * 6, 126), 90 + 20 * (rnd(i, 3, 1) - .5), 6, 4, ROBE, 2 + i % 2)
    c.ribs(O, [(32, 42), (44, 40), (45, 56), (34, 58)], [[(32, 45), (38, 44), (45, 47)], [(32, 50), (38, 49), (45, 52)], [(33, 55), (39, 54), (44, 56)]], 2.2, 3)
    c.slab(O, ragged([(27, 60), (47, 58), (48, 63), (28, 65)], .6, 3, 4), BLOOD, 3)
    zombie_head(c, Place((38, 32), 10), 1.12, "zombie_4", 9, False)
    c.spine(O, [(50, 22), (52, 28), (51, 34)], 1.6, 1.2, BLOOD, 3, 2)
    # the veil, drawn back from one eye; a comb of bone holds it
    c.slab(O, ragged([(44, 12), (34, 8), (22, 12), (14, 26), (10, 48), (2, 74), (10, 72), (14, 84), (22, 66), (28, 50), (30, 32), (36, 18)], 1, 4, 5), VEIL, 4, ((26, 10), (14, 80)))
    for a, b in (((26, 16), (14, 66)), ((32, 14), (24, 52))):
        c.stroke(O, [a, b], VEIL, 2)
    for u, a in ((24, -118), (30, -102), (36, -88), (42, -72)):
        c.spine(O, [(u, 11), pt((u, 11), a, 12)], 3, 1, BONE, 3, 5)
    # needles for fingers
    limb(c, (44, 48), (62, 62), (80, 50), 6.4, ASH, 3, 4); limb(c, (30, 50), (44, 72), (66, 72), 7, ASH, 3, 5)
    for p, k in (((80, 50), -14), ((66, 72), 8)):
        for d in (-26, -9, 8, 25):
            m = pt(p, k + d, 9); c.spine(O, [p, m, pt(m, k + d + 18, 14)], 2.6, .9, BONE, 3, 5)
    c.stroke(O, [(94, 40), (84, 62), (92, 78), (76, 90)], BLOOD, 4)
    return c


def tie(c, a, b, kind):
    """What holds the two together."""
    n = 14
    P = [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n + 16 * math.sin(math.pi * i / n)) for i in range(n + 1)]
    if kind == "chain":
        c.chain(P, IRON, 4, 4.6)
    else:
        for k, s in ((0, 2), (1, 4), (2, 3)):
            c.stroke(O, [(x, y + k + 1.6 * math.sin(i * 1.3 + k)) for i, (x, y) in enumerate(P)], BLOOD, s)


def together(left, right, gap, a, b, kind):
    c = Zed()
    c.stamp(left)
    c.stamp(right, (gap, 0))
    tie(c, a, b, kind)
    return c


def sundered():
    return together(sundered_heavy(), sundered_lean(), 138, (66, 100), (168, 31), "chain")


def butcher_and_widow():
    return together(widow(), butcher(), 112, (46, 62), (124, 78), "thread")


# =================================================================================================
# MANY PARTS, first design: the Choir. A hill of a body with three necks; the heart is behind its ribs.
# =================================================================================================

def choir_head(i, dead=False):
    """Its neck starts at 0. Each is a target of its own."""
    c = Zed()
    P, W, k, t = (([(0, 0), (-10, -20), (-6, -42), (10, -56)], (24, 18, 15, 14), 1.3, 4), ([(0, 0), (12, -16), (30, -24), (46, -26)], (24, 18, 15, 14), 1.45, 8), ([(0, 0), (16, 0), (30, 8), (42, 16)], (22, 17, 14, 13), 1.2, 10))[i]
    ramp = (BRUISE, HIDE, PALE)[i]
    if dead:
        P = [(P[0][0], P[0][1]), (P[0][0] + 8, P[0][1] - 9), (P[0][0] + 20, P[0][1] + 2), (P[0][0] + 24, P[0][1] + 20)]; t = 74
    c.flesh(O, [(outline(smooth(P, 5, False), [W[0] + (W[-1] - W[0]) * j / 15 for j in range(16)]), ramp, 8, 0)], seed=i + 3, base=2.6 if not dead else 1.9)
    Q = smooth(P, 5, False)
    for j in range(1, 15, 3):
        a = math.degrees(math.atan2(Q[j + 1][1] - Q[j - 1][1], Q[j + 1][0] - Q[j - 1][0]))
        w = (W[0] + (W[-1] - W[0]) * j / 15) / 2
        c.spine(O, [pt(Q[j], a - 90, w - 1), pt(Q[j], a - 100, w + 5)], 4, 1.4, BONE, 2, 4)
        c.crack(O, pt(Q[j], a - 60, w * .7), Q[j], pt(Q[j], a + 70, w * .8))
    if i == 1:
        c.meat(O, [pt(Q[6], 0, 7), pt(Q[6], 90, 6), pt(Q[6], 180, 7), pt(Q[6], 270, 5)], -20, 4)
    x = Place(P[-1], t)
    zombie_head(c, x, k, "socket" if dead else ("zombie_5" if k > 1.25 else "zombie_4"), i + 5, i != 0)
    y = scaled(x, k)
    if i == 0:  # the eldest, in a cowl
        c.slab(y, ragged([(-8, 4), (-8, -8), (-2, -16), (6, -16.4), (9, -13), (2, -11), (-2, -4), (-3, 6)], .8, 3, 3), ROBE, 3)
    elif i == 1:  # sewn eyes behind, a strap
        c.patch(y, [(-5, -8), (-2, -14), (4, -14.6), (2, -10)], BRUISE, 0, .6, 3); c.stitch(y, [(-6, -5), (0, -8), (4, -14)], gap=3, long=1.6)
    else:  # a child's face, wisps of hair
        for u in (-3, 0, 3):
            c.spine(y, [(u, -14), (u - 4, -18), (u - 9, -17)], 2, .9, VEIL, 3, 4)
    if dead:
        c.patch(y, [(3, -9), (8, -10), (10, -5), (5, -4)], BLOOD, -1, 1, 5)
    return c


def choir_body(open_=False):
    c = Zed()
    for x, r, s in ((22, HIDE, 2), (92, HIDE, 2)):
        limb(c, (x + 6, 96), (x + 14, 110), (x + 10, 124), 17, r, 2, x); foot(c, x + 12, G, r, 2, 2)
    c.flesh(O, [
        ([(6, 112), (0, 90), (8, 64), (28, 46), (56, 40), (84, 48), (104, 68), (110, 94), (102, 114), (76, 124), (34, 124)], BRUISE, 34, 0),
        ([(2, 96), (10, 68), (30, 48), (54, 44), (50, 62), (28, 78), (16, 104)], HIDE, 14, 9),
        ([(28, 118), (34, 102), (60, 98), (88, 102), (98, 114), (76, 125), (42, 125)], PALE, 13, 8)], seed=9, size=3.2)
    c.stitch(O, [(50, 44), (48, 62), (28, 78), (18, 104)], gap=4.4, long=2.6); c.stitch(O, [(34, 104), (60, 99), (90, 103)], gap=4.4, long=2.4)
    c.meat(O, [(8, 88), (20, 82), (26, 100), (14, 108)], 70, 4); c.veins(O, [(40, 120), (50, 114), (62, 118), (76, 112)], [(90, 70), (96, 82), (92, 94)]); c.sores(O, (30, 62), (84, 58), (98, 100), (56, 118))
    for u, v, w, s in ((2, 98, 13, 3), (6, 106, 10, 2), (4, 88, 9, 4)):
        c.shelf(O, (u, v), w, -8, step=s)
    if open_:
        c.slab(O, ragged([(46, 66), (62, 58), (82, 62), (92, 78), (84, 96), (64, 100), (48, 88)], 1.4, 4, 5), HOLE, 1)
        for r, s in ((15, 1), (11, 2), (7.6, 3), (4, 5)):
            c.slab(O, [(70 + r * u, 80 + r * v) for u, v in ((-.2, -.7), (.5, -1.1), (1.1, -.5), (.8, .4), (0, 1.2), (-.8, .4), (-1, -.5))], BLOOD, s, dark=0 if r < 15 else 9)
        c.spine(O, [(72, 66), (76, 58), (84, 56)], 5, 3, BLOOD, 3, 2); c.spine(O, [(64, 68), (58, 60), (50, 62)], 4, 3, BLOOD, 2, 2)
        for v in (66, 76, 86):  # the ribs stand open like a gate
            c.spine(O, [(48, v), (40, v - 6), (34, v - 15)], 4.4, 1.6, BONE, 3, 5); c.spine(O, [(90, v), (99, v - 5), (106, v - 13)], 4.4, 1.6, BONE, 3, 5)
    else:
        c.patch(O, [(46, 66), (62, 58), (82, 62), (92, 78), (84, 96), (64, 100), (48, 88)], HOLE, -1, 1.2, 5)
        for v in (64, 72, 80, 88, 95):
            c.spine(O, [(46 + abs(v - 80) * .2, v + 3), (60, v - 3), (72, v + 1)], 5, 3, BONE, 3, 3); c.spine(O, [(93 - abs(v - 80) * .3, v + 2), (80, v - 3), (68, v + 4)], 5, 3, BONE, 3, 4)
        c.chain([(44, 62), (58, 76), (74, 86), (92, 98)], IRON); c.chain([(94, 62), (80, 76), (62, 88), (46, 98)], IRON); c.plate(O, [(63, 74), (76, 73), (77, 86), (64, 87)], 3, None, .3, 4, ((65, 76), (74, 75), (66, 84), (74, 84))); c.dots(HOLE, 0, (70, 79), (70, 80), (71, 79), (71, 80), (70, 81))
    limb(c, (28, 104), (22, 114), (16, 124), 19, HIDE, 3, 7); foot(c, 20, G, HIDE, 2.2, 3); limb(c, (82, 106), (88, 115), (84, 124), 18, HIDE, 3, 8); foot(c, 86, G, HIDE, 2.1, 3)
    return c


NECKS = ((38, 54), (72, 48), (96, 70))


def choir(open_=False, dead=()):
    c = Zed()
    c.stamp(choir_head(0, 0 in dead), NECKS[0])
    c.stamp(choir_body(open_))
    c.stamp(choir_head(1, 1 in dead), NECKS[1]); c.stamp(choir_head(2, 2 in dead), NECKS[2])
    return c


# =================================================================================================
# MANY PARTS, second design: the Weaver of arms. A small body high on four giant arms; every arm is a target.
# =================================================================================================

def pillar(i, dead=False):
    """An arm as a leg, its shoulder at 0. Dead it is a stump, bound off."""
    c = Zed()
    el, h, r, w, s = (((-26, -26), (-46, 66), HIDE, 17, 2.4), ((28, -28), (52, 64), HIDE, 17, 2.4), ((-20, -6), (-26, 78), PALE, 20, 3), ((26, -4), (34, 78), BRUISE, 20, 3))[i]
    if dead:
        e = (el[0] * .5, el[1] * .4 + 4)
        c.flesh(O, [(outline([(0, 0), (e[0] * .6, e[1] * .6), e], (w, w * 1.1, w * .8)), r, 7, 0)], seed=i + 2)
        t = math.degrees(math.atan2(e[1], e[0]))
        for d, l in ((-34, 9), (-10, 13), (14, 8), (36, 12)):  # torn, not cut
            c.spine(O, [pt(e, t + d * 3, 4), pt(e, t + d, l)], 5, 1.2, MEAT, 2 + (d > 0), 4)
        c.spine(O, [e, pt(e, t + 4, 12)], 4.4, 3, BONE, 3, 4)
        c.stroke(O, [pt((e[0] * .5, e[1] * .5), 80, w * .5), pt((e[0] * .5, e[1] * .5), 260, w * .5)], SHROUD, 4)
        return c
    limb(c, (0, 0), el, h, w, r, s, i + 3, .6)
    m = ((el[0] + h[0]) / 2, (el[1] + h[1]) / 2)
    u = (el[0] * .5, el[1] * .5)
    c.patch(O, [(m[0] - 9, m[1] + 14), (m[0] + 2, m[1] + 10), (m[0] + 9, m[1] + 16), (m[0] + 6, m[1] + 28), (m[0] - 6, m[1] + 26)], (BRUISE, PALE, BRUISE, PALE)[i], 0, 1.2, i)
    c.stitch(O, [(m[0] - 8, m[1] + 13), (m[0], m[1] + 11), (m[0] + 8, m[1] + 15)], gap=3.4, long=1.8)
    c.veins(O, [(m[0] - 2, m[1] - 24), (m[0] + 2, m[1] - 14), (m[0] - 3, m[1] - 4)]); c.sores(O, (m[0] + 4, m[1] - 20), (m[0] - 5, m[1] + 34), (u[0], u[1] + 3))
    for v in (-26, -16, 24):
        c.crack(O, (m[0] - w * .4, m[1] + v), (m[0], m[1] + v + 3), (m[0] + w * .4, m[1] + v + 1))
    if i % 2:
        c.meat(O, [(m[0] - 6, m[1] - 12), (m[0] + 5, m[1] - 12), (m[0] + 5, m[1] + 6), (m[0] - 4, m[1] + 8)], 90, i)
    else:
        c.stitch(O, [(m[0] - 8, m[1] - 8), (m[0], m[1] - 4), (m[0] + 8, m[1] - 8)], gap=3.6, long=2)
    c.plate(O, [(h[0] - 8, h[1] - 12), (h[0] + 8, h[1] - 13), (h[0] + 8, h[1] - 5), (h[0] - 7, h[1] - 4)], 3, None, .4, i, ((h[0] - 5, h[1] - 9), (h[0] + 4, h[1] - 9)))
    for j, d in enumerate((150, 118, 84, 50, 22)):  # a hand spread on the ground
        a = pt(h, d, 9); b = (a[0] + math.cos(math.radians(d)) * 7, 78 if i > 1 else 66 + 6); b = (b[0], h[1] + 9)
        c.spine(O, [h, a, b], 6, 4, r, round(s) - (j < 2), round(s)); c.spine(O, [b, (b[0] + math.cos(math.radians(d)) * 6, b[1] + 2)], 3.6, 1, BONE, 3, 5)
    return c


def weaver_body(open_=False):
    c = Zed()
    c.flesh(O, [([(-24, 6), (-26, -10), (-16, -24), (4, -28), (24, -20), (32, -4), (28, 14), (10, 26), (-12, 24)], ASH, 20, 0), ([(-24, -4), (-14, -22), (6, -26), (16, -18), (-2, -8), (-16, 6)], BRUISE, 9, 7)], seed=4)
    c.stitch(O, [(-20, 4), (-8, -6), (10, -14), (22, -14)], gap=4, long=2.2); c.sores(O, (-14, 10), (18, -4))
    for i, (u, v, a) in enumerate(((-26, -4, 196), (-22, -15, 218), (-12, -24, 240), (0, -28, 262), (12, -26, 284))):
        c.spine(O, [(u, v), pt((u, v), a, 10)], 5, 1.6, BONE, 3, 4)
    if open_:
        c.slab(O, ragged([(-10, 2), (6, -4), (18, 2), (18, 16), (4, 24), (-10, 16)], 1.2, 3, 4), HOLE, 1)
        for r, s in ((9, 2), (6, 3), (3, 5)):
            c.slab(O, [pt((5, 9), q, r * (1 if q % 90 else 1.25)) for q in range(0, 360, 45)], WARD, s, dark=0)
        for v in (0, 8, 16):
            c.spine(O, [(-10, v), (-18, v + 3), (-22, v + 12)], 3.4, 1.4, BONE, 3, 5); c.spine(O, [(18, v), (27, v + 2), (32, v + 11)], 3.4, 1.4, BONE, 3, 5)
    else:
        for k, (p, d) in enumerate((((-16, 16), -30), ((24, 14), 212), ((-8, 24), -62), ((16, 24), 242))):  # small hands folded over it
            limb(c, p, pt(p, d + 60, 8), pt(p, d, 15), 5, (HIDE, PALE, BRUISE, HIDE)[k], 3, k + 2); paw(c, pt(p, d, 15), d, 1.1, (HIDE, PALE, BRUISE, HIDE)[k], 3)
    return c


def weaver_head():
    """Hung out before the arms on a neck too long for it; the body's 0 is its 0."""
    c = Zed()
    c.flesh(O, [(outline([(14, -12), (34, -22), (50, -16), (56, -6)], (15, 12, 10, 10)), ASH, 6, 0)], seed=7)
    for u, v in ((24, -20), (34, -25), (44, -23)):
        c.spine(O, [(u, v + 2), (u - 3, v - 7)], 3.6, 1.2, BONE, 3, 4)
    zombie_head(c, Place((56, 0), 14), 1.25, "zombie_5", 8)
    for u, l in ((50, 16), (53, 22), (56, 14)):
        c.spine(O, [(u, -10), (u - 6, 0), (u - 6, l)], 2.2, .9, VEIL, 3, 2)
    return c


SHOULDERS = ((-14, -10), (20, -12), (-16, 4), (20, 6))


def weaver(open_=False, dead=()):
    c, at = Zed(), (80, 44)
    for i in (0, 1):
        c.stamp(pillar(i, i in dead).dimmer(), (at[0] + SHOULDERS[i][0], at[1] + SHOULDERS[i][1]))
    c.stamp(weaver_body(open_), at)
    for i in (2, 3):
        c.stamp(pillar(i, i in dead), (at[0] + SHOULDERS[i][0], at[1] + SHOULDERS[i][1]))
    c.stamp(weaver_head(), at)
    return c


# =================================================================================================
# PHASES, first design: the Shrouded. First a bundle that walks, then arms tear out of it, then what was in it, flayed.
# =================================================================================================

def bandage(c, pts, n, seed, step=3):
    """An area wound with strips of linen, no two alike."""
    c.slab(O, pts, SHROUD, step - 1)
    y0, y1 = min(p[1] for p in pts), max(p[1] for p in pts)
    inside = fill(pts)
    for i in range(n):
        v = y0 + (y1 - y0) * (i + .5) / n; t = 10 * (rnd(i, seed, 1) - .5); h = (y1 - y0) / n * .62
        x0, x1 = min(p[0] for p in pts) - 2, max(p[0] for p in pts) + 2
        cells = {q: (SHROUD, step + (rnd(i, seed, 2) > .55) - (rnd(i, seed, 2) < .2)) for q in fill([(x0, v - h + t), (x1, v - h - t), (x1, v + h - t), (x0, v + h + t)]) if q in inside}
        out = {}
        for (x, y), s in cells.items():
            edge = (x, y + 1) not in cells
            side = (x - 3, y) not in inside or (x, y + 5) not in inside
            out[x, y] = (SHROUD, max(1, s[1] - edge * 2 - side + ((x, y - 1) not in cells)))
        c.lay(out, 1)


def shrouded(phase):
    c = Zed()
    if phase == 1:
        c.slab(O, ragged([(36, 126), (28, 130), (84, 130), (80, 122)], 1, 3, 3), SHROUD, 2)
        body = smooth([(34, 130), (24, 104), (22, 74), (28, 44), (42, 18), (60, 6), (78, 14), (86, 34), (88, 62), (90, 96), (84, 130)], 4)
        bandage(c, body, 15, 3)
        c.flesh(O, [([(60, 30), (74, 24), (84, 32), (84, 42), (70, 46), (60, 40)], FRESH, 5, 0)], seed=3, base=1.7); c.stamp(Zed(c_eye(73, 31)), dark=0)
        for pts in ([(58, 26), (88, 20), (88, 25), (60, 32)], [(58, 42), (90, 40), (90, 46), (60, 50)]):
            c.slab(O, pts, SHROUD, 4)
        # it strains against it: hands from within
        for p in ((80, 70), (32, 88)):
            for d in (-40, -14, 12, 38):
                a = pt(p, (0 if p[0] > 50 else 180) + d, 9); c.stroke(O, [p, a], SHROUD, 5)
        c.chain([(24, 62), (44, 74), (66, 76), (90, 66)], IRON, 4, 4.6); c.chain([(23, 96), (46, 104), (70, 104), (90, 92)], IRON, 4, 4.6)
        for u, v, l in ((26, 108, 16), (30, 60, 12), (84, 100, 20)):
            c.slab(O, ragged([(u, v), (u + 6, v), (u + 4, v + l), (u - 1, v + l * .8)], .6, 3, u), SHROUD, 4)
        c.patch(O, [(42, 84), (52, 80), (60, 88), (54, 98), (44, 96)], BLOOD, -2, 1.4, 4, False); c.patch(O, [(66, 112), (74, 110), (76, 120)], BLOOD, -2, 1.2, 6, False)
        return c
    if phase == 2:
        limb(c, (70, 50), (100, 44), (116, 66), 14, FLAY, 2.2, 3); paw(c, (116, 66), 50, 2.2, FLAY, 2, 1.5)
        body = smooth([(34, 130), (26, 106), (28, 78), (36, 58), (56, 50), (76, 58), (84, 78), (86, 104), (80, 130)], 4)
        bandage(c, body, 10, 5)
        c.flesh(O, [([(32, 66), (32, 46), (44, 32), (64, 28), (80, 38), (84, 56), (76, 70), (54, 78), (40, 76)], FLAY, 16, 0)], seed=7)
        c.meat(O, [(38, 48), (54, 38), (70, 40), (72, 56), (54, 64), (42, 62)], 20, 5, by=1); c.ribs(O, [(60, 50), (78, 46), (82, 58), (68, 68)], [[(60, 53), (70, 50), (81, 52)], [(62, 59), (72, 56), (82, 58)], [(65, 65), (73, 62), (80, 64)]], 2.6, 4)
        zombie_head(c, Place((72, 34), 4), 1.35, "zombie_5", 6)
        for pts in ([(58, 20), (66, 10), (78, 8), (86, 12), (78, 14), (66, 20), (60, 28)], [(64, 33), (84, 33), (84, 38), (66, 40)]):
            c.slab(O, ragged(pts, .6, 3, 3), SHROUD, 4)
        limb(c, (42, 52), (18, 66), (14, 96), 16, FLAY, 3, 4); paw(c, (14, 96), 80, 2.4, FLAY, 3, 1.5)
        for a, b, l in ((38, 72, 40), (58, 78, 26), (80, 72, 46), (28, 60, 30)):  # what is torn flies
            c.slab(O, ragged([(a, b), (a + 6, b), (a - 4, b + l), (a - 10, b + l * .8)], .8, 4, a), SHROUD, 4)
        c.chain([(30, 100), (44, 110), (52, 126)], IRON, 4, 4.6); c.chain([(86, 92), (92, 108), (90, 128)], IRON, 4, 4.6)
        return c
    # flayed and quick: thin as a mantis, the linen a train behind him, two blades of rib for wings
    for q, l, s in ((-150, 74, 2), (-128, 82, 3), (-108, 74, 2)):
        m = pt((52, 44), q, l * .6); e = pt((52, 44), q - 16, l)
        c.spine(O, [(52, 44), (m[0], m[1] - 6), e], 7, 1.6, BONE, s, 5)
        for k, (d, g) in enumerate(((.35, 26), (.6, 32), (.85, 24))):  # strips of linen still hang on them
            u, v = 52 + (e[0] - 52) * d, 44 + (e[1] - 44) * d - 4 * (1 - d)
            c.slab(O, ragged([(u - 2, v), (u + 3, v - 1), (u - 3, v + g), (u - 7, v + g * .8)], .7, 3, l + k), SHROUD, s + (k == 1))
    c.slab(O, ragged([(44, 78), (30, 96), (14, 112), (-6, 126), (4, 124), (12, 130), (24, 118), (30, 128), (44, 104), (56, 80)], 1.2, 5, 4), SHROUD, 3, ((50, 78), (6, 126)))
    limb(c, (54, 80), (76, 92), (68, 124), 11, FLAY, 2.2, 5, .6); foot(c, 70, G, FLAY, 1.6, 2)
    limb(c, (70, 50), (96, 40), (118, 58), 9, FLAY, 2.2, 6, .6)
    c.flesh(O, [([(44, 86), (42, 68), (44, 48), (56, 36), (72, 38), (76, 52), (66, 68), (62, 86)], FLAY, 11, 0)], seed=5); c.meat(O, [(46, 54), (58, 42), (68, 44), (62, 60), (50, 70)], 60, 4, by=1)
    c.ribs(O, [(58, 48), (74, 46), (72, 62), (60, 68)], [[(56, 51), (66, 48), (76, 51)], [(56, 57), (65, 54), (74, 57)], [(57, 63), (64, 60), (71, 63)]], 2.6, 6)
    for r, s in ((6, 2), (4, 4), (2, 5)):
        c.slab(O, [pt((66, 56), q, r) for q in range(0, 360, 60)], BLOOD, s, dark=0)
    limb(c, (48, 82), (40, 102), (50, 124), 12, FLAY, 3, 7, .6); foot(c, 50, G, FLAY, 1.7, 3)
    zombie_head(c, Place((76, 34), 8), 1.2, "zombie_4", 8)
    c.slab(O, ragged([(66, 20), (72, 14), (82, 14), (74, 19), (68, 28), (52, 36), (44, 48), (46, 34)], .8, 3, 6), SHROUD, 4)
    limb(c, (52, 48), (74, 66), (100, 72), 10, FLAY, 3, 8, .6)
    for p in ((118, 58), (100, 72)):
        for d in (-22, 0, 22):
            m = pt(p, d + 6, 12); c.spine(O, [p, m, pt(m, d + 34, 16)], 4, 1, BONE, 3, 5)
    return c


# =================================================================================================
# PHASES, second design: Legion. A wave of the dead; half of them fall away; what they climbed on was a giant's bones.
# =================================================================================================

def dead(c, p, deg, ramp, step, seed, k=1.5, reach=None):
    """One of the many, large enough to be read: hooded like the plain Zombie, the family's face ahead, sleeves and rags."""
    s = Zed()
    n = pt(p, deg, 6.4 * k)
    cloth = (ROBE, BRUISE, SHROUD, "z_wood")[seed % 4]
    for i in (0, 1):
        a = deg + 180 + (-34 if i else 30) + 40 * (rnd(seed, i, 7) - .5); q = pt(p, a, 4.4 * k)
        s.spine(O, [p, q, pt(q, a + 40 * (rnd(seed, i, 5) - .5), 4.6 * k)], 2.6 * k, 1.8 * k, HIDE, max(1, step - 1), step)
    s.slab(O, ragged([pt(p, deg - 100, 2.8 * k), pt(n, deg - 90, 3 * k), pt(n, deg + 90, 3 * k), pt(p, deg + 100, 2.8 * k), pt(p, deg + 180, 2.6 * k)], .6, 2.6, seed), cloth, step)
    s.crack(O, pt(p, deg - 60, 2), pt(p, deg, 3 * k), pt(n, deg + 40, 1.6))
    for i in (0, 1):
        a = (reach + i * 40 - 20) if reach is not None else deg + (-1 if i else 1) * (40 + 80 * rnd(seed, i, 9)); q = pt(n, a, 4 * k)
        s.spine(O, [n, q], 2.6 * k, 2.4 * k, cloth, step, step); s.spine(O, [q, pt(q, a + 30 * (rnd(seed, i, 11) - .5), 4.6 * k)], 1.9 * k, 1.5 * k, FRESH if step > 1 else HIDE, step, min(4, step + 1))
    h = pt(n, deg, 2.4 * k)
    K = 2.1 * k / 1.5
    f = lambda q: (h[0] + q[0] * K, h[1] + q[1] * K)
    s.slab(O, [f(q) for q in ((-1.6, 1.8), (-1.8, -.8), (-.6, -2), (1, -2), (2, -1), (2.4, .3), (1.8, 1.9), (.4, 2.2))], FRESH, min(3, step + 1) if step > 1 else 1)
    if seed % 5:
        s.slab(O, [f(q) for q in ((-2, 2), (-2.4, -.8), (-1, -2.6), (1, -2.7), (2, -1.8), (.2, -1.3), (-.6, .2), (-1, 2.2))], (ROBE, VEIL, IRON)[seed % 3], step)
    if step > 1:
        s.eye(O, (h[0] + .6, h[1] - .6), "zombie")
    c.lay(s.px, 9)


def crowd(pts, flow, light, seed, gap=15, k=1.5):
    """A shape filled with them; few, large, lit as one mass."""
    c, poly, B = Zed(), smooth(pts, 5), []
    cells = fill(poly); low = max(q[1] for q in poly) - 8; c.lay({q: (HOLE, 1) for q in cells if q[1] < low}, 0)
    x0, x1, y0, y1 = min(p[0] for p in poly), max(p[0] for p in poly), min(p[1] for p in poly), max(p[1] for p in poly)
    j, y = 0, y0
    while y < y1:
        x, i = x0 + (gap / 2 if j % 2 else 0), 0
        while x < x1:
            u, v = x + (rnd(i, j, seed) - .5) * gap * .6, y + (rnd(i, j, seed + 1) - .5) * gap * .5
            if (round(u), round(v)) in cells:
                B.append((light(u, v) + .3 * rnd(i, j, seed + 2), u, v, i * 7 + j))
            x += gap; i += 1
        y += gap * .74; j += 1
    for o, u, v, s in sorted(B):
        dead(c, (u, v), flow(u, v) + 50 * (rnd(s, 4, seed) - .5), (ASH, PALE, ASH, HIDE)[s % 4], max(1, min(4, round(.6 + 3.2 * light(u, v)))), s + seed, k)
    return c


def lit(x0, y0, x1, y1):
    return lambda u, v: max(0, min(1, ((u - x0) * (x1 - x0) + (v - y0) * (y1 - y0)) / ((x1 - x0) ** 2 + (y1 - y0) ** 2)))


def giant(c, bare):
    """The bones under it all: skull, spine, one great arm."""
    def rib(v, w):
        c.spine(O, [(44, v), (60, v - 8), (44 + w, v + 4)], 5, 2.6, BONE, 3, 4)
    limb(c, (72, 44), (104, 34), (122, 8), 12, "bone", 2, 3, .8)
    for d in (-120, -90, -60, -30):
        m = pt((122, 8), d, 10); c.spine(O, [(122, 8), m, pt(m, d + 24, 11)], 5, 2, BONE, 2, 4)
    c.spine(O, [(40, 126), (34, 96), (38, 66), (54, 42), (74, 32)], 13, 10, BONE, 2, 3)
    for i, (u, v) in enumerate(((38, 116), (35, 104), (35, 92), (36, 80), (39, 68), (46, 56), (55, 45))):
        c.spine(O, [(u, v), (u - 11, v - 6)], 5, 1.6, BONE, 3, 4); c.stroke(O, [(u - 5, v + 4), (u + 7, v + 2)], BONE, 1)
    if bare:
        for v, w in ((60, 48), (70, 50), (80, 46), (90, 38)):
            rib(v, w)
        for r, s in ((13, 1), (9, 2), (6, 4), (3, 5)):
            c.slab(O, [pt((66, 78), q, r * (1 if q % 90 else 1.2)) for q in range(0, 360, 40)], WARD, s, dark=0)
        for v, w in ((64, 48), (76, 50), (88, 42)):
            rib(v + 4, w)
    for u, v in ((64, 38), (72, 33)):
        c.spine(O, [(u, v), (u - 5, v - 9)], 5, 1.6, BONE, 3, 4); c.stroke(O, [(u - 2, v - 4), (u + 4, v + 7)], BONE, 1)
    x = scaled(Place((84, 40), 8), 2.1)
    zombie_head(c, Place((84, 40), 8), 2.1, "zombie_5", 4, False)
    for q in list(c.px):  # a skull: the family's shape, bone for skin
        v = c.px[q]
        if isinstance(v, tuple) and v[0] == FRESH:
            c.px[q] = (BONE, max(0, v[1] - (v[1] > 3)))
    c.slab(x, [(4.6, -9), (10, -9.6), (11, -5), (8, -3.4), (4.6, -4.4)], HOLE, 1); c.slab(x, [(6.4, -7.6), (9, -7.8), (9, -5.4), (6.6, -5.2)], WARD, 4, dark=0); c.dots(WARD, 5, x((8, -6.8)), x((8.3, -6.8)))
    c.crack(x, (0, -14), (1.6, -11), (0, -9), (2, -7))
    limb(c, (50, 60), (70, 92), (98, 108), 15, "bone", 3, 5, .8); big_fist(c, (102, 114), "bone", 1.1, 3)


def legion(phase):
    c = Zed()
    if phase == 3:
        giant(c, True)
        c.stamp(crowd([(10, 130), (16, 118), (34, 112), (56, 116), (68, 130)], lambda u, v: -90, lit(20, 134, 60, 108), 5, 14, 1.3))
        for p, d, s in (((36, 60), -120, 3),):
            dead(c, p, d, ASH, 3, s, 1.4, d)
        return c
    if phase == 2:
        giant(c, False)
        c.stamp(crowd([(0, 130), (8, 112), (18, 90), (24, 62), (40, 46), (58, 58), (66, 84), (76, 108), (84, 130)], lambda u, v: -90 + (u - 40) * .8, lit(6, 134, 72, 56), 8))
        for p, d, s in (((60, 34), -60, 2), ((116, 126), -160, 7), ((94, 128), -170, 8), ((14, 66), -150, 6)):
            dead(c, p, d, ASH, 3, s, 1.45, d)
        return c
    c.stamp(crowd([(76, 60), (98, 44), (112, 22), (124, 2), (136, 6), (134, 30), (120, 54), (96, 76)], lambda u, v: -58, lit(80, 84, 134, 0), 3, 13, 1.4))
    for d, s in ((-130, 1), (-100, 2), (-72, 4), (-44, 5), (-14, 7)):
        dead(c, pt((130, 2), d, 6), d, (ASH, PALE, HIDE)[s % 3], 4, s, 1.5, d)
    c.stamp(crowd([(-4, 130), (6, 104), (12, 74), (22, 42), (44, 22), (74, 16), (96, 28), (102, 52), (94, 80), (100, 106), (112, 130)], lambda u, v: -90 + (u - 50) * .7, lit(0, 136, 92, 30), 9))
    # one face for all of them: an eye that is a hole, and a cleft under it
    c.slab(O, ragged([(72, 34), (88, 30), (100, 38), (98, 50), (84, 54), (73, 47)], 1.4, 4, 3), HOLE, 1); c.slab(O, [(82, 38), (91, 37), (93, 45), (85, 47)], WARD, 3, dark=0); c.slab(O, [(86, 40), (90, 40), (90, 44), (87, 44)], WARD, 5, dark=0)
    c.slab(O, ragged([(78, 64), (94, 61), (100, 66), (84, 70)], 1, 3, 5), HOLE, 1)
    for p, d, s in (((106, 122), -30, 3), ((2, 112), -150, 5), ((14, 64), -140, 8), ((46, 20), -100, 6)):
        dead(c, p, d, ASH, 3, s, 1.5, d)
    return c
