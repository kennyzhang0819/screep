"""The third act's first boss of the snow, a still at its final size: what lives under the ice and hauls itself out on two arms, with a
lamp before its face that others walk toward in the storm. Made like the Hulk (zombie_hulk.py), every part a piece of its own."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from zombie_brush import *

core.RAMPS.update({
    "s_hide": ["#0b0d1a", "#1a2136", "#2b3854", "#435878", "#6c89a3", "#b4cfd6"],
    "s_belly": ["#1f1a2a", "#413a4f", "#6a6073", "#978a92", "#c4b6ae", "#eadfce"],
    "s_fur": ["#20222f", "#474c60", "#7a8292", "#afb6b9", "#dcdcd0", "#fbf7e6"],
    "s_bone": ["#2c2430", "#6a5b60", "#a08c82", "#d0bfa4", "#f0e6c8", "#fffdf0"],
    "s_ice": ["#1a2436", "#3f5266", "#6f8692", "#a5b9bd", "#d6e2de", "#fbfff6"],
    "s_lamp": ["#3a0a2c", "#8a1a50", "#de3f60", "#ff7f56", "#ffc774", "#fff6d2"],
})
core.RAMPS.update({
    "s_hide_w": ["#0b0d1a", "#2c1c38", "#573150", "#884a62", "#c87872", "#ffc49a"],
    "s_bone_w": ["#2c2430", "#7a4a58", "#c07a72", "#e8a888", "#ffd8ae", "#fff6d2"],
})
WARM = {"s_hide": "s_hide_w", "s_bone": "s_bone_w"}
HIDE, BELLY, FUR, BN, ICE, LAMP = "s_hide", "s_belly", "s_fur", "s_bone", "s_ice", "s_lamp"
K = .87  # drawn on a larger sheet than he is; tufts, cracks and claws keep their own size
RISE = 13


def X(p):
    return (p[0] * K, p[1] * K)


def W(p):
    """What stands higher, the farther it is from the ground: how far he has pushed himself up on his arms."""
    return X((p[0], p[1] - RISE * max(0.0, min(1.0, (102 - p[1]) / 34))))


def spots(c, ramp, step, *pts):
    c.dots(ramp, step, *[X(p) for p in pts])


def folds(c, *lines, by=-1):
    """Creases in a skin: dark, lit on the lower lip."""
    for pts in lines:
        c.crack(X, *smooth(pts, 5, False))


def icicles(c, pts, l=8, w=3, seed=0, deg=90):
    for i, p in enumerate(pts):
        k = l * (.6 + .8 * rnd(i, seed, 1))
        a = math.radians(deg)
        c.spine(X, [p, (p[0] + math.cos(a) * k * .5, p[1] + math.sin(a) * k * .5), (p[0] + math.cos(a) * k, p[1] + math.sin(a) * k)], w, .8, ICE, 2, 5)


def speckle(c, box, ramp, n, seed, to, on):
    """Barnacles of frost: clusters of two or three pixels on a skin."""
    x0, y0, x1, y1 = (v * K for v in box)
    for i in range(n):
        x, y = round(x0 + (x1 - x0) * rnd(i, seed, 1)), round(y0 + (y1 - y0) * rnd(i, seed, 2))
        if all(c.px.get((x + a, y + b), ("", 0))[0] == on and c.px[x + a, y + b][1] > 0 for a in (0, 1) for b in (0, 1)):
            c.dots(ramp, to, (x, y)); c.dots(ramp, to - 1, (x + 1, y))
            if i % 2: c.dots(ramp, to - 2, (x + 1, y + 1))


def ray(c, root, tip, w, bend, step):
    m = ((root[0] + tip[0]) / 2 + bend, (root[1] + tip[1]) / 2)
    c.spine(X, [root, m, tip], w, 1, HIDE, step, step + 1)


@part
def fluke(c, far):
    """The end of the tail: a torn skin between rays."""
    d = -1 if far else 0
    root = (4, 88)
    tips = [(14, 52), (24, 60), (27, 72)] if far else [(13, 49), (0, 45), (-15, 53), (-22, 71), (-17, 86)]
    rim = []
    for i, (p, q) in enumerate(zip(tips, tips[1:])):
        for k, f in ((.3, .1), (.5, .26), (.7, .14)):
            m = (p[0] + (q[0] - p[0]) * k, p[1] + (q[1] - p[1]) * k)
            rim.append((m[0] + (root[0] - m[0]) * f, m[1] + (root[1] - m[1]) * f))
    n = len(tips) - 1
    for i in range(n):
        c.slab(X, [root, tips[i]] + rim[i * 3:i * 3 + 3] + [tips[i + 1]], BELLY, 3 + d, (root, rim[i * 3 + 1]), dark=1)
        m = rim[i * 3 + 1]
        c.stroke(X, [((root[0] + m[0]) / 2, (root[1] + m[1]) / 2), m], BELLY, 2 + d)
    for t in tips:
        m = ((root[0] + t[0]) / 2, (root[1] + t[1]) / 2)
        c.spine(X, [root, (m[0] - (t[1] - root[1]) * -.14, m[1] - (t[0] - root[0]) * .14), t], 2.8, 1, HIDE, 3 + d, 4 + d)
        spots(c, ICE, 5 + d, t); spots(c, ICE, 4 + d, (t[0], t[1] + 1.2), (t[0] + 1.2, t[1] + 1.2))


@part
def tail(c):
    c.flesh(X, [([(28, 88), (14, 94), (8, 90), (8, 82), (1, 82), (-3, 92), (2, 104), (14, 110), (30, 110)], HIDE, 8, 0)], base=2.3)
    folds(c, [(0, 88), (4, 91), (8, 89)], [(-1, 96), (5, 97), (10, 94)], [(5, 105), (10, 101), (14, 95)], [(15, 109), (18, 102), (20, 93)])


@part
def trunk(c):
    c.flesh(W, [
        ([(12, 98), (18, 84), (30, 74), (46, 74), (52, 90), (46, 108), (28, 111), (14, 109)], HIDE, 14, 0),
        ([(22, 84), (30, 60), (46, 42), (68, 38), (82, 54), (78, 82), (62, 98), (42, 103), (28, 98)], HIDE, 20, 3),
        ([(58, 96), (62, 88), (70, 76), (78, 62), (92, 58), (97, 72), (91, 88), (80, 97), (68, 99)], BELLY, 11, 6),
        ([(36, 56), (46, 34), (60, 24), (78, 26), (92, 42), (86, 62), (66, 72), (46, 70)], HIDE, 16, 8),
    ], base=2.4, gain=3.0, grain=.3)
    for L in ([(24, 88), (30, 97), (28, 108)], [(33, 88), (40, 97), (39, 108)]):
        c.crack(W, *smooth(L, 5, False))
    for L in ([(54, 97), (72, 92), (93, 72)], [(60, 101), (76, 97), (95, 79)], [(60, 90), (72, 84), (90, 66)]):
        c.crack(W, *smooth(L, 5, False))
    speckle(c, (12, 84, 40, 108), ICE, 16, 5, 4, HIDE)


@part
def haunch(c):
    """The hind leg, short and folded, on a webbed foot."""
    c.flesh(X, [([(38, 99), (48, 100), (55, 104), (58, 110), (46, 111), (36, 110)], HIDE, 5, 0),
                ([(18, 92), (28, 84), (40, 86), (48, 96), (46, 106), (34, 111), (20, 108)], HIDE, 12, 3)], base=2.7, gain=3.1, grain=.25)
    folds(c, [(40, 90), (43, 97), (41, 104)], [(35, 89), (38, 95)])
    for u in (44, 51):
        c.stroke(X, [(u, 105), (u + 3, 110)], HIDE, 1)
        c.spine(X, [(u + 3, 107), (u + 7, 108), (u + 8, 112)], 3, 1, BN, 3, 5)
    speckle(c, (20, 88, 44, 106), ICE, 12, 12, 4, HIDE)


@part
def mantle(c):
    """Pale fur from the brow over the hump down to the loins."""
    edge = smooth([(13, 84), (22, 62), (33, 43), (47, 28), (62, 20), (78, 22), (92, 33)], 6, False)
    area = smooth([(14, 86), (23, 62), (34, 42), (47, 27), (62, 19), (78, 21), (94, 34), (96, 50), (84, 52), (70, 50), (58, 60), (50, 72), (42, 80), (34, 89), (24, 96)])
    c.pelt(W, area, FUR, lambda u, v: 150 - (u - 14) * .7, lambda u, v: 1.1 - (v - 20 - max(0, 60 - u) * .95) / 34, (1, 4), l=14, w=6.4, gap=5.8, seed=8)
    for i, p in enumerate(edge):
        c.tuft(W, (p[0] + 3, p[1] + 5), 200 + p[0] * .45 + 34 * (rnd(i, 5, 1) - .5), 9 + 6 * rnd(i, 3, 2), 6, FUR, 3 + (rnd(i, 4, 2) > .45) - (p[0] < 30), .22, 1)
    # soaked and frozen through at its lower edge
    for i, (x, y, d, l) in enumerate(((22, 92, 130, 13), (29, 90, 122, 15), (36, 85, 126, 13), (42, 79, 120, 15))):
        c.tuft(W, (x, y - 4), d, l, 6.5, FUR, 2, .1, 2)
        c.tuft(W, (x - 5, y + 2), d - 8, l * .55, 3.6, ICE, 3, .1, 1)


@part
def fringe(c):
    """The locks that hang over the shoulder."""
    for i, (x, y, l, s) in enumerate(((46, 62, 13, 2), (51, 56, 17, 2), (57, 51, 13, 3), (63, 48, 18, 3), (69, 46, 13, 3), (75, 45, 17, 4), (81, 46, 12, 4), (87, 48, 14, 4))):
        c.tuft(W, (x, y), 114 - i * 3 + 14 * (rnd(i, 2, 7) - .5), l, 7.5, FUR, s, .12 if i % 2 else -.06, 2)
        c.tuft(W, (x - 2, y - 4), 126 - i * 3, l * .7, 6, FUR, min(4, s + 1), .1, 1)


def chips(c, box, seed):
    """Ice that has been struck: bright nicks with a dark side."""
    x0, y0, x1, y1 = (v * K for v in box)
    for i in range(30):
        x, y = round(x0 + (x1 - x0) * rnd(i, seed, 1)), round(y0 + (y1 - y0) * rnd(i, seed, 2))
        if all(c.px.get((x + a, y + b), ("", 0))[0] == ICE and c.px[x + a, y + b][1] > 1 for a in (0, 1, 2) for b in (0, 1)):
            t = c.px[x, y][1]
            c.dots(ICE, min(5, t + 1), (x, y), (x + 1, y)); c.dots(ICE, t - 1, (x + 1, y + 1), (x + 2, y + 1))


def crust(c, plates, cracks):
    for pts, s, f in plates:
        c.slab(W, pts, ICE, s, f)
    for q in cracks:
        c.crack(W, *q)


@part
def arm(c):
    """Shoulder at (70, 54), elbow behind at (57, 80), the palm on the ground at (74, 106)."""
    c.flesh(W, [
        ([(53, 80), (60, 73), (72, 75), (80, 88), (83, 102), (78, 108), (66, 107), (58, 96)], HIDE, 11, 0),
        ([(48, 60), (59, 50), (66, 64), (65, 82), (56, 87), (47, 76)], HIDE, 8, 3),
        ([(56, 48), (72, 42), (85, 50), (86, 66), (76, 82), (64, 81), (59, 64)], HIDE, 11, 5),
    ], base=2.6, gain=3.2, grain=.2)
    for L in ([(63, 84), (71, 81), (78, 73)], [(78, 58), (75, 66), (77, 73)], [(71, 60), (69, 68), (71, 76)]):
        c.crack(W, *smooth(L, 5, False))
    # torn once and healed pale; under it the light of the gills goes on
    for a in (0, 5, 10):
        c.stroke(W, [(73 + a * .4, 61 + a * .9), (82 + a * .3, 57 + a * .9)], HIDE, 0)
        c.stroke(W, [(73 + a * .4, 62.2 + a * .9), (82 + a * .3, 58.2 + a * .9)], BELLY, 4)
    c.seam(W, [(63, 58), (60, 64), (62, 70), (59, 77)], LAMP, 4, 1)
    c.seam(W, [(62, 70), (66, 74), (65, 78)], LAMP, 3, 1)
    for x, y, l in ((67, 80, 8), (72, 81, 10), (77, 78, 8)):
        c.tuft(W, (x, y - 6), 100, l, 4.4, FUR, 3, .1)
    speckle(c, (50, 44, 66, 66), ICE, 14, 21, 4, HIDE)
    # what froze on it, broken where it strikes
    for q, w in (([(60, 86), (50, 84), (43, 77)], 8), ([(62, 92), (54, 94), (46, 90)], 7)):
        c.spine(W, q, w, 1, ICE, 2, 5)
    crust(c, (([(56, 83), (62, 79), (66, 86), (64, 96), (58, 93)], 2, ((60, 79), (62, 98))),
              ([(61, 80), (67, 76), (71, 81), (70, 89), (65, 91)], 3, ((67, 76), (67, 92))),
              ([(70, 78), (76, 76), (82, 85), (80, 91), (73, 90)], 4, ((74, 76), (77, 92))),
              ([(62, 92), (69, 88), (73, 94), (71, 101), (64, 101)], 2, ((68, 88), (68, 102))),
              ([(72, 91), (80, 89), (85, 97), (82, 102), (74, 101)], 3, ((78, 89), (79, 102)))),
          (((64, 82), (66, 86)), ((76, 79), (77, 84), (79, 87)), ((76, 94), (78, 98))))
    chips(c, (58, 66, 84, 98), 4)
    hand(c, 64, 103)
    for i in range(8):
        c.tuft(X, (61 + i * 3.1, 95.5 + (i % 2)), 108 - i * 6, 6.5, 4.6, FUR, 2 + (i > 1) + (i > 5), .1)


def hand(c, x, y):
    """Three broad fingers set down side by side, each with a pick for a claw before it."""
    c.flesh(X, [([(x - 4, y - 2), (x + 6, y - 4), (x + 18, y - 2), (x + 21, y + 6), (x - 3, y + 7)], HIDE, 6, 0)], base=2.0)
    for i in range(3):
        u, k = x - 2 + i * 8, i == 1
        c.slab(X, [(u - 1, y + 3), (u, y - 2 - k), (u + 5, y - 4 - k), (u + 9, y - 1 - k), (u + 9.4, y + 4), (u + 6, y + 6.4), (u, y + 6.4)], HIDE, 2 + i, ((u + 4, y - 4), (u + 4.4, y + 6)))
    for i in range(3):
        u, k = x - 2 + i * 8, i == 1
        c.spine(X, [(u + 4, y + 1 - k), (u + 8.4, y + 1.6), (u + 9, y + 8)], 4, 1.2, BN, 3 + (i > 0), 5)


@part
def far_arm(c):
    c.flesh(W, [
        ([(96, 80), (104, 76), (112, 90), (114, 104), (100, 105), (94, 92)], HIDE, 8, 0),
        ([(82, 54), (96, 56), (106, 68), (110, 82), (98, 90), (86, 74)], HIDE, 9, 2),
    ], base=2.5)
    c.spine(W, [(98, 88), (90, 86), (85, 79)], 6, 1, ICE, 2, 5)
    crust(c, (([(94, 83), (101, 79), (106, 86), (103, 95), (97, 93)], 3, ((100, 80), (101, 96))), ([(103, 79), (109, 82), (115, 93), (111, 99), (105, 94)], 4, ((107, 80), (109, 100)))),
          (((98, 85), (101, 88), (100, 92)),))
    hand(c, 98, 100)
    for i in range(6):
        c.tuft(X, (97 + i * 3.4, 92.5 + (i % 2)), 104 - i * 6, 6.5, 4.6, FUR, 2 + (i > 2), .1)


@part
def head(c):
    # barbels under the chin
    for x, l, b in ((100, 13, -2), (107, 17, 1), (114, 12, -1), (120, 9, 1)):
        c.spine(X, [(x, 69), (x + b, 70 + l * .5), (x - 1, 71 + l)], 3, 1.2, BELLY, 2, 5)
    # underjaw, heavier than the face
    c.flesh(X, [([(84, 52), (98, 56), (116, 60), (127, 57), (131, 62), (126, 71), (110, 75), (94, 71), (84, 64)], HIDE, 8, 0)], base=2.5)
    c.patch(X, [(92, 68), (108, 70), (125, 66), (128, 70), (110, 77), (92, 74)], BELLY, 1, .6, 3, False)
    # skull
    c.flesh(X, [
        ([(80, 38), (92, 31), (106, 34), (120, 44), (128, 52), (124, 58), (106, 60), (88, 60)], HIDE, 9, 0),
        ([(86, 48), (95, 47), (100, 54), (97, 64), (87, 65), (82, 57)], HIDE, 6, 3),
        ([(103, 50), (114, 48), (125, 52), (126, 58), (112, 60), (102, 58)], HIDE, 5, 2),
    ], base=2.6, gain=3.1, grain=.3)
    c.stroke(X, [(98, 63), (108, 62), (119, 61), (127, 57)], HIDE, 0)
    folds(c, [(108, 52), (106, 56), (108, 60)], [(114, 51), (112, 55), (114, 58)])
    # gills, with the lamp's blood in them
    for i in range(3):
        L = [(83.5 + i * 4.6, 53 + i), (81.5 + i * 4.6, 58 + i), (83.5 + i * 4.6, 63 + i)]
        c.stroke(X, [(x + 1.2, y) for x, y in L], HIDE, 1)
        c.seam(X, L, LAMP, 3, 1)
    # mask of bone, split over the brow
    c.slab(X, [(80, 36), (84, 28), (92, 25), (102, 28), (108, 36), (101, 41), (90, 43), (83, 42)], BN, 3, ((90, 25), (96, 44)))
    c.slab(X, [(101, 29), (112, 35), (124, 46), (127, 53), (121, 53), (113, 46), (104, 41)], BN, 4, ((106, 35), (125, 53)))
    for p, d in (((85, 31), 200), ((82, 38), 185)):
        c.tuft(X, p, d, 9, 5, BN, 3, .15, 9)
    c.crack(X, (89, 28), (92, 33), (90, 38), (93, 42)); c.crack(X, (112, 38), (114, 42), (118, 44)); c.crack(X, (97, 30), (98, 34))
    spots(c, HIDE, 0, (122, 54), (123, 54), (123, 55))
    c.rows_of_letters(X, (96, 40), ["  00000000 ", " 0000mnoo00", " 000llmno0 ", "   000000  "], HIDE, "s_ice", "s_ice", LAMP, dark=0)
    folds(c, [(88, 47), (93, 50), (100, 50)], [(86, 51), (91, 54)], [(101, 47), (106, 46), (110, 43)])
    for p in ((96, 57), (99, 60), (93, 60), (120, 69), (115, 71), (125, 67)):
        spots(c, HIDE, 1, p); spots(c, HIDE, 5, (p[0], p[1] - 1))
    for x in (97, 102, 107, 112, 117, 122):
        c.stroke(X, [(x, 70), (x + 1, 75)], BELLY, 1); c.stroke(X, [(x + 1, 71), (x + 2, 74)], BELLY, 4)
    speckle(c, (82, 26, 104, 34), ICE, 9, 3, 5, BN)
    c.spine(X, [(121, 66), (127, 61), (126, 50)], 4.6, 1, BN, 3, 5); c.spine(X, [(111, 67), (115, 63), (114, 55)], 3.6, 1, BN, 3, 5)


@part
def lamp(c):
    c.spine(X, [(94, 30), (93, 14), (104, 1), (120, 0), (130, 12)], 5.4, 1.8, HIDE, 2, 4)
    for x, y, d in ((94, 21, 190), (95, 13, 200), (100, 5, 222), (108, 0, 245)):
        c.tuft(X, (x, y), d, 7, 4, FUR, 3, .2)
    c.flesh(X, [([(124, 17), (130, 13), (136, 17), (138, 25), (133, 32), (125, 31), (121, 24)], LAMP, 7, 0)], base=2.5, gain=2.4, hi=4)
    c.slab(X, [(126, 10), (133, 11), (137, 16), (136, 20), (133, 17), (130, 18), (127, 17), (124, 21), (121, 19), (122, 15)], HIDE, 3)
    c.slab(X, [(128, 21), (133, 20), (135, 24), (133, 29), (130, 30), (129, 26)], LAMP, 5, dark=0)
    c.seam(X, [(124, 20), (123, 25), (126, 30)], LAMP, 2, 1); c.seam(X, [(127, 19), (126, 24), (128, 30)], LAMP, 3, 1)
    for x, l, b in ((125, 8, -2), (129, 13, 1), (134, 9, 2)):
        c.spine(X, [(x, 31), (x + b, 31 + l * .5), (x, 31 + l)], 2, .8, LAMP, 2, 4)


def lit(c, at, far):
    """What the lamp falls on turns warm: bone near it, and the wet edges of the hide."""
    for (x, y), (r, s) in list(c.px.items()):
        if r in WARM and s >= (3 if r == BN else 4) and math.dist((x, y), at) < far * (1 if r == BN else .9) + 5 * rnd(x // 3, y // 2, 6):
            c.px[x, y] = (WARM[r], s)


def still():
    c = Zed()
    c.stamp(far_arm().dimmer())
    c.stamp(fluke(True))
    c.stamp(tail())
    c.stamp(trunk())
    c.stamp(fluke(False))
    c.stamp(haunch())
    c.stamp(mantle())
    near = arm()
    ring = {(x + a, y + b) for x, y in near.px for a in (0, 1, 2, 3) for b in (0, 1)} - set(near.px)
    for q in ring:
        if q in c.px and q[1] < 92:
            c.px[q] = (HIDE, 0)
    c.stamp(near)
    c.stamp(fringe(), dark=2)
    c.stamp(head(), (6, 2 - RISE * K))
    lit(c, X((137, 26 - RISE)), 33)
    c.stamp(lamp(), (6, 2 - RISE * K))
    return c


if __name__ == "__main__":
    from core import Fig
    f = Fig()
    dict.update(f._px, still().px)
    im = f.render(260, 50)
    im.crop(im.getbbox()).save(sys.argv[1])
