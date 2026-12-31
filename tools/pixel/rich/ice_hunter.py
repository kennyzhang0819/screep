"""The Lamp Hunter, boss of the snow, drawn at the size he has in the game: what lives under the ice and hauls itself out on two arms, with a
lamp before its face that others walk toward in the storm. Every part is drawn from the same points in every pose: the trunk turns about the
hind end, an arm bends as one piece of space (`limb` of the Rhino), the lamp swings on its stalk. The pose with nothing in it is the still
the owner approved. His materials are those of all his kin (ice.py)."""
import functools, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from beast_rhino_relief import ease, limb, turn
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
GROUND = 97
K = .87  # drawn on a larger sheet than he is; tufts, cracks and claws keep their own size
RISE = 13


class Here:
    """Where what is drawn goes: `to` moves it from its place in the still, None leaves it there."""
    to = None

    def __call__(self, p):
        q = (p[0] * K, p[1] * K)
        return self.to(q) if self.to else q

    def spot(self, x, y):
        """The same for a pixel of the still."""
        if not self.to:
            return x, y
        q = self.to((x, y))
        return round(q[0]), round(q[1])


X = Here()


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
        x, y = X.spot(round(x0 + (x1 - x0) * rnd(i, seed, 1)), round(y0 + (y1 - y0) * rnd(i, seed, 2)))
        if all(c.px.get((x + a, y + b), ("", 0))[0] == on and c.px[x + a, y + b][1] > 0 for a in (0, 1) for b in (0, 1)):
            c.dots(ramp, to, (x, y)); c.dots(ramp, to - 1, (x + 1, y))
            if i % 2: c.dots(ramp, to - 2, (x + 1, y + 1))


def ray(c, root, tip, w, bend, step):
    m = ((root[0] + tip[0]) / 2 + bend, (root[1] + tip[1]) / 2)
    c.spine(X, [root, m, tip], w, 1, HIDE, step, step + 1)


def fluke(c, far=False):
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


def tail(c):
    c.flesh(X, [([(28, 88), (14, 94), (8, 90), (8, 82), (1, 82), (-3, 92), (2, 104), (14, 110), (30, 110)], HIDE, 8, 0)], base=2.3)
    folds(c, [(0, 88), (4, 91), (8, 89)], [(-1, 96), (5, 97), (10, 94)], [(5, 105), (10, 101), (14, 95)], [(15, 109), (18, 102), (20, 93)])


def trunk(c):
    c.flesh(W, [
        ([(12, 98), (18, 84), (30, 74), (46, 74), (52, 90), (46, 108), (28, 111), (14, 109)], HIDE, 14, 0),
        ([(22, 84), (30, 60), (46, 42), (68, 38), (82, 54), (78, 78), (62, 86), (44, 98), (28, 98)], HIDE, 20, 3),
        ([(66, 84), (72, 72), (80, 60), (96, 56), (102, 68), (94, 78), (78, 85)], BELLY, 11, 6),
        ([(36, 56), (46, 34), (60, 24), (78, 26), (92, 42), (86, 62), (66, 72), (46, 70)], HIDE, 16, 8),
    ], base=2.4, gain=3.0, grain=.3)
    for L in ([(24, 88), (30, 97), (28, 108)], [(33, 88), (40, 97), (39, 108)]):
        c.crack(W, *smooth(L, 5, False))
    for L in ([(68, 86), (78, 80), (97, 66)], [(66, 80), (74, 77), (92, 60)]):
        c.crack(W, *smooth(L, 5, False))
    speckle(c, (12, 84, 40, 108), ICE, 16, 5, 4, HIDE)


def haunch(c):
    """The hind leg, short and folded, on a webbed foot."""
    c.flesh(X, [([(34, 99), (44, 100), (50, 104), (53, 110), (42, 111), (32, 110)], HIDE, 5, 0),
                ([(18, 92), (28, 84), (40, 86), (48, 96), (46, 106), (34, 111), (20, 108)], HIDE, 12, 3)], base=2.7, gain=3.1, grain=.25)
    folds(c, [(40, 90), (43, 97), (41, 104)], [(35, 89), (38, 95)])
    for u in (39, 46):
        c.stroke(X, [(u, 105), (u + 3, 110)], HIDE, 1)
        c.spine(X, [(u + 3, 107), (u + 7, 108), (u + 8, 112)], 3, 1, BN, 3, 5)
    speckle(c, (20, 88, 44, 106), ICE, 12, 12, 4, HIDE)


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


def fringe(c):
    """The locks that hang over the shoulder."""
    for i, (x, y, l, s) in enumerate(((46, 62, 13, 2), (51, 56, 17, 2), (57, 51, 13, 3), (63, 48, 18, 3), (69, 46, 13, 3), (75, 45, 17, 4), (81, 46, 12, 4), (87, 48, 14, 4))):
        c.tuft(W, (x, y), 114 - i * 3 + 14 * (rnd(i, 2, 7) - .5), l, 7.5, FUR, s, .12 if i % 2 else -.06, 2)
        c.tuft(W, (x - 2, y - 4), 126 - i * 3, l * .7, 6, FUR, min(4, s + 1), .1, 1)


def chips(c, box, seed):
    """Ice that has been struck: bright nicks with a dark side."""
    x0, y0, x1, y1 = (v * K for v in box)
    for i in range(30):
        x, y = X.spot(round(x0 + (x1 - x0) * rnd(i, seed, 1)), round(y0 + (y1 - y0) * rnd(i, seed, 2)))
        if all(c.px.get((x + a, y + b), ("", 0))[0] == ICE and c.px[x + a, y + b][1] > 1 for a in (0, 1, 2) for b in (0, 1)):
            t = c.px[x, y][1]
            c.dots(ICE, min(5, t + 1), (x, y), (x + 1, y)); c.dots(ICE, t - 1, (x + 1, y + 1), (x + 2, y + 1))


def crust(c, plates, cracks):
    for pts, s, f in plates:
        c.slab(W, pts, ICE, s, f)
    for q in cracks:
        c.crack(W, *q)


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
    for q, w in (([(60, 84), (52, 80), (48, 70)], 8), ([(61, 91), (55, 90), (50, 84)], 6)):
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


def lamp(c, flare=0):
    c.spine(X, [(94, 30), (93, 14), (104, 1), (120, 0), (130, 12)], 5.4, 1.8, HIDE, 2, 4)
    for x, y, d in ((94, 21, 190), (95, 13, 200), (100, 5, 222), (108, 0, 245)):
        c.tuft(X, (x, y), d, 7, 4, FUR, 3, .2)
    c.flesh(X, [([(124, 17), (130, 13), (136, 17), (138, 25), (133, 32), (125, 31), (121, 24)], LAMP, 7, 0)], base=2.5, gain=2.4, hi=4)
    c.slab(X, [(126, 10), (133, 11), (137, 16), (136, 20), (133, 17), (130, 18), (127, 17), (124, 21), (121, 19), (122, 15)], HIDE, 3)
    c.slab(X, [(128, 21), (133, 20), (135, 24), (133, 29), (130, 30), (129, 26)], LAMP, 5, dark=0)
    if flare:
        g = 1 + .22 * flare
        c.slab(X, [(131 + (x - 131) * g, 25 + (y - 25) * g) for x, y in ((128, 21), (133, 20), (135, 24), (133, 29), (130, 30), (129, 26))], LAMP, 5, dark=0)
    c.seam(X, [(124, 20), (123, 25), (126, 30)], LAMP, 2, 1); c.seam(X, [(127, 19), (126, 24), (128, 30)], LAMP, 3, 1)
    for x, l, b in ((125, 8, -2), (129, 13, 1), (134, 9, 2)):
        c.spine(X, [(x, 31), (x + b, 31 + l * .5), (x, 31 + l)], 2, .8, LAMP, 2, 4)


def lit(c, at, far, o):
    """What the lamp falls on turns warm: bone near it, and the wet edges of the hide. `o`: where the head is, so that the light does not crawl on it."""
    for (x, y), (r, s) in list(c.px.items()):
        if r in WARM and s >= (3 if r == BN else 4) and math.dist((x, y), at) < far * (1 if r == BN else .9) + 5 * rnd((x - o[0]) // 3, (y - o[1]) // 2, 6):
            c.px[x, y] = (WARM[r], s)


# Joints, in pixels of the still.
HIP, NECK, STALK, LIGHT_AT = (26, 86), (80, 36), (88, 17), (119.19, 11.31)
NEAR = ((73, 28), (64, 65), (73, 87))
FAR = ((91, 32), (94.5, 62), (103, 85))
STAND = dict(by=(0, 0), tilt=0, near=(0, 0, 0), far=(0, 0, 0), head=(0, 0, 0), swing=0, flare=0, drag=0, fan=0)


@functools.lru_cache(None)
def drawn(fn, joint=(0, 0), deg=0, *a):
    """A part turned about a joint, once for each angle; it is stamped where the joint goes."""
    c = Zed()
    X.to = (lambda q: turn(q, joint, deg)) if deg else None
    fn(c, *a)
    X.to = None
    return c


def hunter(**pose):
    """`by`: how far his trunk is moved, `tilt`: how it is turned about the hind end; `near`, `far`: how far a hand is ahead of its place, how
    high it is lifted and how it is turned; `head`: moved and turned with his neck, `swing`: how far the lamp swings ahead, `flare`: how bright
    it burns, `drag`: how far the hind end lags, `fan`: how his tail is turned."""
    p = dict(STAND, **pose)
    c, tilt, by = Zed(), p["tilt"], p["by"]
    hip = (HIP[0] + by[0], HIP[1] + by[1])
    body = lambda q: (lambda t: (t[0] + by[0], t[1] + by[1]))(turn(q, HIP, tilt))

    def arm_(fn, off, joints, foot):
        a = Zed()
        if tilt or any(by) or any(foot):
            T = limb(body, *joints, foot[:2], foot[2])
            X.to = lambda q: T((q[0] + off, q[1]))
            fn(a)
            X.to = None
            return a
        a.stamp(drawn(fn), (off, 0))
        return a
    c.stamp(arm_(far_arm, 11, FAR, p["far"]).dimmer())
    back = (p["drag"], 0)
    root = (3.48, 76.56)
    c.stamp(drawn(fluke, root, p["fan"], True), back)
    c.stamp(drawn(tail), back)
    trunk_ = drawn(trunk, HIP, tilt)
    c.stamp(trunk_, by)
    c.stamp(drawn(fluke, root, p["fan"]), back)
    c.stamp(drawn(haunch), back)
    c.stamp(drawn(mantle, HIP, tilt), by)
    near = arm_(arm, 10, NEAR, p["near"])
    ring = {(x + a, y + b) for x, y in near.px for a in (0, 1, 2, 3) for b in (0, 1)} - set(near.px)
    for q in ring:
        if q in c.px and q[1] < 92:
            c.px[q] = (HIDE, 0)
    c.stamp(near)
    c.stamp(drawn(fringe, HIP, tilt), by, dark=2)
    # head and lamp: the neck goes with the trunk, the head turns on it
    n = body(NECK)
    h = (round(n[0] - NECK[0] + p["head"][0]), round(n[1] - NECK[1] + p["head"][1]))
    seat = (6, round(2 - RISE * K))
    joint = (NECK[0] - seat[0], NECK[1] - seat[1])
    at = (seat[0] + h[0], seat[1] + h[1])
    deg = p["head"][2]
    c.stamp(drawn(head, joint, deg), at)
    root = (STALK[0] - seat[0], STALK[1] - seat[1])
    sway = lambda q: turn(turn(q, root, -p["swing"] * ease((q[0] - root[0]) / 26)), joint, deg)
    spot = sway((LIGHT_AT[0] - seat[0], LIGHT_AT[1] - seat[1]))
    lit(c, (spot[0] + at[0], spot[1] + at[1]), 33 + 9 * p["flare"], h)
    l = Zed()
    X.to = sway if p["swing"] or deg else None
    lamp(l, p["flare"])
    X.to = None
    c.stamp(l, at)
    for q in [q for q in c.px if q[1] > GROUND]:  # what sinks as he comes down is behind the ground
        del c.px[q]
    return c


# --- what he does ---------------------------------------------------------------------------------------

def stride(k, reach, up, down=.62):
    """A hand at k of its stride: set down ahead, it stays there while he hauls himself past it, then it is swung forward with hanging claws."""
    k %= 1.0
    if k < down:
        return round(reach * (1 - 2 * k / down)), 0, 0
    q = (k - down) / (1 - down)
    return round(-reach * math.cos(math.pi * q)), round(up * math.sin(math.pi * q) ** .8), 6 * round(26 * math.sin(math.pi * q) / 6)


def haul(i, n=12):
    k = i / n
    w = lambda lag=0.0, f=1: math.sin(2 * math.pi * (f * k - lag))
    fore = stride(k + .1, 11, 13)
    aft = stride(k + .6, 10, 11)
    return dict(by=(round(1.6 * w(.05, 2)), (3, 3, 2, 1, 1, 2)[i % 6]), tilt=3 * round(.9 * w(.12, 2)), near=fore, far=(aft[0] - 2, aft[1], aft[2]),
                head=(0, (0, 0, -1, 0, 1, 1)[i % 6], 0), swing=2 * round(4.5 * w(.3, 2)), drag=(0, -1, -2, -2, -1, 0)[i % 6], fan=3 * round(1.6 * w(.25)))


def poses():
    g = dict
    breath, late = (0, 0, 1, 1, 2, 2, 1, 1), (0, 0, 0, 1, 1, 2, 2, 1)
    up = g(by=(12, -3), tilt=-24, near=(22, 46, -48), far=(24, 54, -54), head=(1, -5, 0), swing=-14, flare=1, fan=6)
    half = g(by=(6, -1), tilt=-12, near=(14, 25, -24), far=(14, 28, -24), head=(0, -2, 0), swing=-8, fan=3)
    down = g(by=(9, 8), tilt=9, near=(20, 0, 0), far=(16, 0, 0), head=(0, 2, -6), swing=16, fan=-3)
    return {
        "idle": [g(by=(0, breath[i]), head=(0, late[i] - breath[i], 0), swing=2 * (0, 1, 1, 1, 0, -1, -1, -1)[i], fan=(0, 0, 3, 3, 3, 3, 0, 0)[i]) for i in range(8)],
        "walk": [haul(i) for i in range(12)],
        "lift": [g(by=(-2, 2), tilt=-3, near=(3, 6, -6), swing=-4), g(half, by=(3, 0), tilt=-9, near=(12, 22, -18), far=(6, 14, -12)), half, g(up, by=(10, -2), tilt=-21, near=(20, 38, -42), far=(21, 44, -48), swing=-10, flare=0)],
        "wind": [up, g(up, by=(11, -4), tilt=-27, near=(18, 52, -60), far=(20, 60, -66), swing=-18, flare=2)],
        "hit": [g(by=(13, 1), tilt=-6, near=(30, 24, -18), far=(24, 24, -18), head=(0, 1, 0), swing=6, flare=2), g(down, flare=1), g(down, by=(9, 9), swing=8)],
        "rest": [g(down, by=(8, 7), tilt=6, swing=-6), g(by=(5, 4), tilt=3, near=(10, 0, 0), far=(8, 0, 0), swing=-4), g(by=(2, 2), near=(4, 3, 0), swing=2)],
        # the lamp flares, he goes up on his hind end, and all of him comes down on both arms
        "cast": [g(by=(-2, 4), tilt=0, swing=-6, flare=1), g(half, by=(5, 0), tilt=-15, near=(16, 32, -30), far=(16, 36, -36), swing=-12, flare=2),
                 g(up, flare=3), g(up, by=(11, -5), tilt=-30, near=(18, 56, -66), far=(20, 64, -66), swing=-18, flare=3),
                 g(down, by=(10, 9), swing=18, flare=2), g(down, by=(10, 10), swing=6, flare=1), g(by=(5, 5), tilt=3, near=(12, 0, 0), far=(9, 0, 0), swing=-8), g(by=(1, 2), near=(4, 2, 0), swing=3)],
    }


def frame(pose):
    return dict(hunter(**pose).px)


def clips(only=None):
    """All his frames, on all the cores there are."""
    from concurrent.futures import ProcessPoolExecutor
    its = {k: v for k, v in poses().items() if not only or k in only}
    with ProcessPoolExecutor() as pool:
        done = iter(list(pool.map(frame, [q for v in its.values() for q in v])))
    return {k: [Zed(next(done)) for _ in v] for k, v in its.items()}
