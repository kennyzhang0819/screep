"""The people of the deep, who come up on the beach, stills at the size they have in the game (docs/images/the-deep.png). One face for
all of them: a blunt fish's head with no nose, a round brass eye with its pupil at the front edge, a thick pale underlip that stands out,
two slits of gill, and behind them a frill like an ear. Rose skin, a pearl belly, red-violet fins, wet brass. Not in build.py yet.

python -I tools/pixel/rich/deep.py out.png                       the board
python -I tools/pixel/rich/deep.py out.png guard,sea_trident 16     a row of them, so many times their size
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw
import core
import orcs
from orcs import patch, still, swung, moved, tube
from zombie_brush import Place, Sheet, Zed, back, fill, line, part, ragged, scaled, smooth

core.RAMPS.update({
    "d_skin": ["#210c1a", "#4f1e38", "#8a3650", "#c65c6a", "#ee9484", "#ffd4b8"],
    "d_belly": ["#38242f", "#86666f", "#bd9f9c", "#e4d0c4", "#f8ecdf", "#ffffff"],
    "d_fin": ["#1d0819", "#451039", "#76215a", "#aa417c", "#da7aa3", "#fac2d2"],
    "d_brass": ["#20140b", "#4c3317", "#825c25", "#b88c3a", "#e6c566", "#fff4b8"],
    "d_verd": ["#10201d", "#22453e", "#3e7062", "#669f88", "#9ccbb0", "#d8f0da"],
    "d_shell": ["#2c1a24", "#6b4650", "#a1787a", "#cfaa9d", "#efd8c4", "#fff8ec"],
    "d_coral": ["#3a1210", "#8a2f22", "#cc5434", "#f08a58", "#ffc49a", "#fff0dc"],
    "d_kelp": ["#15110b", "#322a15", "#544821", "#7f6d32", "#ad9850", "#dccc8a"],
})
SHELL = "d_shell"
SKIN, BELLY, FIN, BRASS, VERD, KELP, BONE = "d_skin", "d_belly", "d_fin", "d_brass", "d_verd", "d_kelp", "bone"


def face(*crest):
    """Sixteen by ten, the same for every small one; `crest` lies over its first rows and those above (G fin, M brass, S kelp, a bone)."""
    c = patch(
        "    22333444   ",
        " GH 2323344344 ",
        "HIJ22333QR#445 ",
        " HIJ2323PQ##455",
        "HIJI22333PP#345",
        " HIJ1H2H3333345",
        "  HI1H2H3000000",
        "   I11H2HBCDDDE",
        "     11BBCCDDDD",
        "       BBCCDD  ", ramps=(SKIN, BELLY, FIN, BRASS, KELP, BONE))
    c.px.update({(x, y - 3): v for (x, y), v in patch(*crest, ramps=(SKIN, BELLY, FIN, BRASS, KELP, BONE)).px.items()})
    return c


def tideman():
    """In a lunge, the trident levelled."""
    c = Zed()
    c.stamp(patch("  122 ", "  1223", "  122 ", " HIJ2 ", "HHIJJK", ramps=(SKIN, BELLY, FIN)), (15, 21))  # far foot
    c.stamp(patch(" 22333 ", " 12233 ", " 1223  ", "1223   ", "HI23J  ", "HHIJJJK", ramps=(SKIN, BELLY, FIN)), (3, 20))
    c.stamp(patch("1222 ", " 12233", "   2233", ramps=(SKIN,)), (15, 13))
    c.stamp(patch(  # a back of scales, a pearl belly, a belt of brass, kelp
        "   233344    ",
        "  23243444   ",
        " 2324234CDD  ",
        " 1232323CDDE ",
        " 12323 2CCDDE",
        "  12132BCCDD ",
        "  1NOPPOQPO  ",
        "   TUVTVUWV  ",
        "   T VU V UW ", ramps=(SKIN, BELLY, FIN, BRASS, KELP)), (3, 12))
    c.stamp(face("      H  J  ", "    H IJ KJ ", "    IIJJKJ  "), (5, 2))
    # the trident
    for x in range(1, 32):
        c.px[x, 17] = (BRASS, 4 if x % 5 else 2)
    c.stamp(patch(
        "  CDDDEEF",
        " CD   D  ",
        " C       ",
        "CDDEEEDEEF",
        " B    D  ",
        " BC      ",
        "  BCCDDE ",
        "      C  ", ramps=(SKIN, BRASS)), (31, 14))
    c.stamp(patch("344", "234", "122", ramps=(SKIN,)), (20, 16))
    c.stamp(patch(  # the near arm, a fin on its elbow
        "  2334   ",
        " 223344  ",
        " 122334  ",
        "H 12233  ",
        "HI 1223344",
        " HI 122334",
        "     12233", ramps=(SKIN, BELLY, FIN)), (3, 13))
    return c


# --- the Sea King. The ground is row 100 ----------------------------------------------------------------

O = Place()


def strip(points, widths, a=-1.0, b=1.0, n=8):
    """The outline of a band along a bent body, from `a` to `b` of its half width (1 is on its outer side)."""
    P = smooth(points, n, False)
    m, L, R = len(P) - 1, [], []
    for i, (x, y) in enumerate(P):
        t = i / m * (len(widths) - 1)
        k = min(int(t), len(widths) - 2)
        r = (widths[k] + (widths[k + 1] - widths[k]) * (t - k)) / 2
        (ax, ay), (bx, by) = P[max(0, i - 1)], P[min(m, i + 1)]
        d = math.dist((ax, ay), (bx, by)) or 1
        nx, ny = (by - ay) / d * r, -(bx - ax) / d * r
        L.append((x + nx * b, y + ny * b)); R.append((x + nx * a, y + ny * a))
    return L, R


def scales(c, pts, w=5.0, h=3.4, ramp=SKIN, seed=0):
    """Scales over what there is of `ramp`, like shingles, each lit at its root; here and there one is gone."""
    for x, y in fill(pts):
        v = c.px.get((x, y))
        if not isinstance(v, tuple) or v[0] != ramp or v[1] < 1:
            continue
        j = math.floor(y / h)
        u = x / w + (j % 2) * .5
        fu, fv = u % 1 - .5, y / h % 1
        rim = .5 + .5 * math.sqrt(max(0, 1 - (2 * fu) ** 2))
        k = core.rnd(math.floor(u) + 50, j + 50, seed)
        s = v[1] + (-1 if fv > rim - .12 or abs(fu) > .42 else 1 if fv < .4 and abs(fu) < .26 and k > .35 else 0) - (k < .07)
        c.px[x, y] = (ramp, max(1, min(5, s)))


def barnacles(c, *spots):
    """Little cones of chalk, open at the top."""
    for x, y, r in spots:
        c.slab(O, [(x - r - .6, y + r), (x - r * .55, y - r * .8), (x + r * .55, y - r * .8), (x + r + .6, y + r)], BELLY, 3, ((x + .4, y - r), (x + .4, y + r)), 2)
        c.dots(BELLY, 0, (x, y - r * .8)); c.dots(BELLY, 5, (x - 1, y - r * .8))


def fan(c, X, root, rays, ramp=FIN, step=3, tips=True):
    """A fin: skin between spines, notched at the edge. `rays`: degrees and length of every spine."""
    P = [(root[0] + math.cos(math.radians(d)) * l, root[1] + math.sin(math.radians(d)) * l) for d, l in rays]
    edge = [P[0]]
    for a, b in zip(P, P[1:]):
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        edge += [(m[0] + (root[0] - m[0]) * .2, m[1] + (root[1] - m[1]) * .2), b]
    c.slab(X, [root] + edge, ramp, step - 1)
    for i, q in enumerate(P):
        c.stroke(X, [root, q], ramp, step + 1)
        off = (root[0] + .9, root[1] + .9)
        c.stroke(X, [off, (q[0] * .8 + root[0] * .2 + .9, q[1] * .8 + root[1] * .2 + .9)], ramp, step - 2)
        if tips:
            c.dots(ramp, 5, X(q))


def bronze(c, X, pts, step=3, fold=None, seed=0, green=.45, rivets=()):
    """Old bronze, green where water stands on it."""
    c.slab(X, pts, BRASS, step, fold)
    own = back(X)
    lo, hi = min(p[1] for p in pts), max(p[1] for p in pts)
    for q in fill([X(p) for p in pts]):
        u, v = own(*q)
        k = (v - lo) / max(1, hi - lo) + .7 * (core.rnd(math.floor(u / 2.4) + 60, math.floor(v / 2) + 60, seed) - .5)
        if c.px[q][0] == BRASS and k > 1 - green:
            c.px[q] = (VERD, max(1, c.px[q][1]))
    for p in rivets:
        x, y = (round(v) for v in X(p))
        c.px[x, y] = (BRASS, 5); c.px[x + 1, y + 1] = (BRASS, 0)


def frond(c, X, pts, w, step=3):
    """A strand of kelp with bladders on it."""
    c.spine(X, pts, w, 1.4, KELP, step, step + 1)
    P = smooth(pts, 6, False)
    for i in range(3, len(P) - 2, 5):
        x, y = (round(v) for v in X(P[i]))
        c.dots(KELP, 5, (x, y)); c.dots(KELP, 1, (x + 1, y + 1))


def fork(c, X, ahead, behind, k=1.0):
    """The trident along its own x, its hands at 0."""
    bronze(c, X, [(-behind, -2), (ahead, -2), (ahead, 2), (-behind, 2)], 3, None, 5, .25)
    for u in range(-behind + 4, ahead - 6, 7):
        c.stroke(X, [(u, -2), (u + 2, 2)], BRASS, 1)
    c.spine(X, [(-behind + 1, 0), (-behind - 6, 0)], 5, 1.4, BRASS, 3, 4)
    for v in (-12, 12):
        c.spine(X, [(ahead - 3, v * .1), (ahead + 1, v * .62), (ahead + 7, v), (ahead + 15, v * 1.02), (ahead + 24, v)], 6.4, 4.6, BRASS, 2, 4)
        c.slab(X, [(ahead + 18, v - 4.6), (ahead + 32, v), (ahead + 18, v + 4.6), (ahead + 22, v)], BRASS, 4, ((ahead + 14, v), (ahead + 34, v)))
    c.spine(X, [(ahead, 0), (ahead + 26 * k, 0)], 5 * k, 4 * k, BRASS, 3, 4)
    c.slab(X, [(ahead + 21 * k, -5 * k), (ahead + 37 * k, 0), (ahead + 21 * k, 5 * k), (ahead + 25 * k, 0)], BRASS, 4, ((ahead + 20 * k, 0), (ahead + 40 * k, 0)))
    bronze(c, X, [(ahead - 6, -5), (ahead + 2, -6), (ahead + 5, 0), (ahead + 2, 6), (ahead - 6, 5)], 3, ((ahead - 6, 0), (ahead + 5, 0)), 3, .4, ((ahead - 2, -2),))
    c.dots("d_skin", 4, X((ahead - 1, 1))); c.dots("d_skin", 5, X((ahead - 1, 0)))


def king_head(c, X):
    """The family's face, large, the neck at 0."""
    # the frill behind the gills
    fan(c, X, (-5, 1), ((222, 17), (200, 21), (180, 20), (160, 18), (138, 14)))
    # underlip and throat
    c.flesh(X, [([(-6, 3), (4, 6), (14, 5.4), (22, 4.6), (25, 7), (23.6, 12), (15, 15.4), (3, 14.6), (-7, 9)], BELLY, 6, 0),
                ([(9, 6), (20, 4.4), (27, 6), (26, 10.6), (15, 12)], BELLY, 3.4, 4)], base=3, seed=5, size=2.6, grain=.25)
    c.flesh(X, [
        ([(-9, 6), (-12, -4), (-9, -12), (0, -16.4), (10, -15), (18, -9.6), (22.6, -3), (23.4, 2), (20, 5.4), (8, 7), (-3, 8)], SKIN, 9, 0),
        ([(-2, -12), (8, -14.4), (16, -10.6), (18, -7.4), (9, -8.4), (0, -8)], SKIN, 3.4, 3),
        ([(4, -1), (14, -1), (22.4, 1), (22, 4.6), (12, 6), (4, 5)], SKIN, 3.4, 2.4),
    ], base=2.7, seed=7, size=2.4, grain=.3)
    c.stroke(X, [(2, 7.6), (9, 6.2), (16, 6), (22.6, 4.6)], SKIN, 0)
    c.stroke(X, [(2, 7.6), (1, 9)], SKIN, 0)
    for u, l in ((-6.4, 9), (-3, 10), (.4, 8)):  # gills
        c.stroke(X, [(u + 1.4, -3), (u, 1), (u + 1, l - 2)], FIN, 1); c.stroke(X, [(u + 2.6, -2), (u + 1.2, 1), (u + 2.2, l - 3)], SKIN, 4)
    c.slab(X, [(7, 6.6), (16, 6), (22, 4.6), (27, 5.4), (28, 8.6), (24, 11.6), (12, 12), (7, 10)], BELLY, 3, ((7, 9.4), (28, 8)))  # the lip
    c.dots(BELLY, 2, X((12, 9)), X((16, 10)), X((20, 9)))
    # the eye: a ring of brass, the pupil at its front edge
    x, y = (round(v) for v in X((11.4, -3.4)))
    ring = ["  ###  ", " #455# ", "#45WW##", "#45W###", "#34####", " #34## ", "  ###  "]
    for j, r in enumerate(ring):
        for i, ch in enumerate(r):
            if ch != " ":
                c.px[x + i - 3, y + j - 3] = core.WHITE if ch == "W" else core.INK if ch == "#" and 2 < i < 6 and 2 < j < 6 else (SKIN, 0) if ch == "#" else (BRASS, int(ch))
    # a brow like a rock over it
    c.slab(X, [(2, -11), (8, -13), (15, -10.6), (19, -6.4), (17.6, -5), (12, -7.8), (4, -8.4)], SKIN, 3, ((3, -9.6), (19, -6)))
    c.stroke(X, [(4, -7.8), (12, -7.2), (18, -4.6)], SKIN, 0)
    # spots, a scar, the wrinkles of age
    for u, v in ((-6, -9), (-3, -12), (-8, -5), (2, -13), (-1, -6), (17, 1), (13, 2)):
        a, b = (round(q) for q in X((u, v)))
        c.dots(SKIN, 1, (a, b), (a + 1, b)); c.dots(SKIN, 5, (a, b - 1))
    c.crack(X, (6, 0), (9, 1.4), (13, 1)); c.crack(X, (18, -4), (20, -1.6))
    c.crack(X, (12, 10), (17, 11), (21, 9.6)); c.crack(X, (2, 10.6), (6, 12))
    # a beard of kelp and feelers
    for i, (u, v, l, b) in enumerate(((-3, 14, 15, -3), (1.6, 15.6, 20, 2), (6, 16.4, 17, -2), (10.4, 16, 12, 3))):
        frond(c, X, [(u, v - 2), (u + b * .5 + 1, v + l * .5), (u + b, v + l)], 5, 2 + i % 2 + (i == 2))
    c.spine(X, [(20, 11), (22, 16), (20, 21), (23, 25)], 3, 1, SKIN, 3, 5)
    c.spine(X, [(17, 12), (18, 18), (16, 23)], 3, 1, SKIN, 3, 4)
    # a band of bronze, and coral grown out of it
    for a, b, t, w in (((-7, -11), (-14, -22), (-21, -27), 5), ((-2, -13), (-4, -26), (-9, -35), 5.6), ((4, -14), (8, -26), (6, -36), 5.4), ((9, -13), (17, -21), (22, -23), 4.4)):
        c.spine(X, [a, b, t], w, 1.8, "d_coral", 3, 5)
    for a, b in (((-12, -20), (-19, -18)), ((-4, -25), (2, -31)), ((-3, -21), (-10, -23)), ((7.6, -24), (14, -30)), ((14, -19), (15, -26))):
        c.spine(X, [a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 - .6), b], 3.4, 1.4, "d_coral", 3, 5)
    bronze(c, X, [(-11, -8.6), (-7, -14), (2, -17), (11, -15.4), (13.6, -11.6), (3, -12.6), (-6, -9)], 3, ((2, -18), (0, -10)), 9, .5, ((-6, -11), (3, -14.6), (9, -13.6)))


def sea_king():
    """Risen on his tail, the trident levelled in both hands."""
    c = Zed()
    T, W = [(58, 58), (64, 79), (46, 87.6), (24, 88), (9, 75)], [48, 44, 25, 17, 9]
    # the fluke
    tail_ = Zed()
    fan(tail_, O, (10, 77), ((172, 14), (196, 21), (222, 27), (244, 21), (262, 15)))
    fan(tail_, O, (10, 77), ((262, 15), (284, 24), (302, 28), (322, 20), (340, 12)), step=3)
    L, R = strip(T, W)
    tail_.flesh(O, [(L + R[::-1], SKIN, 12, 0)], seed=61, base=2.5, grain=.2)
    scales(tail_, L + R[::-1], 5.4, 3.6, seed=3)
    # plates of pearl along its outer side, one over the other to the tip
    A, B = strip(T, W, .42, 1.08)
    n = len(A)
    for i in range(n - 4, 0, -3):
        j = min(n - 1, i + 3)
        tail_.slab(O, [B[i], A[i], A[j], B[j]], BELLY, 3 if i < n * .6 else 2, None, 9)
    for x, y in ((19, 78), (27, 78.6)):  # rings of bronze round its end
        bronze(tail_, Place((x, y), 6), [(-2, -1), (2, -1), (2, 17.6), (-2, 17.6)], 3, ((0, -1), (0, 18)), 4, .4)
    c.stamp(tail_)
    # the far arm
    far = Zed()
    far.flesh(O, [(tube((76, 38), (88, 52), 14, 12), SKIN, 7, 0)], seed=51)
    far.flesh(O, [(tube((88, 52), (101, 51), 13, 10), SKIN, 6, 2)], seed=52)
    fan(far, O, (86, 55), ((60, 8), (88, 12), (112, 13), (140, 9)))
    bronze(far, O, [(90, 46), (97, 45), (98, 57), (91, 58)], 3, ((94, 45), (94, 58)), 2, .5)
    c.stamp(far.dimmer())
    body = Zed()
    fan(body, O, (42, 42), ((150, 14), (172, 21), (194, 25), (216, 28), (238, 30), (258, 30)))  # the fin of his back
    body.flesh(O, [
        ([(37, 74), (30, 56), (33, 36), (46, 19), (66, 13), (82, 22), (89, 40), (88, 60), (80, 76), (58, 82)], SKIN, 18, 0),
        ([(58, 32), (74, 25), (87, 35), (89, 48), (78, 55), (60, 49)], BELLY, 9, 6),
        ([(54, 57), (68, 50), (84, 52), (91, 62), (84, 76), (66, 82), (54, 76)], BELLY, 12, 7),
    ], seed=9, grain=.25)
    scales(body, [(30, 80), (26, 40), (44, 12), (74, 10), (66, 30), (56, 46), (54, 82)], 5.4, 3.6, seed=8)
    body.crack(O, (64, 53), (72, 51), (82, 52)); body.crack(O, (62, 66), (70, 68), (80, 66)); body.crack(O, (64, 73), (72, 75), (80, 72))
    body.crack(O, (68, 40), (74, 43), (80, 42)); body.dots(BELLY, 0, (81, 60), (82, 60)); body.dots(BELLY, 1, (81, 59), (81, 61))
    body.stitch(O, [(66, 57), (72, 61), (74, 66)], KELP, 3, 1.6)
    for u, v in ((60, 60), (77, 57), (68, 71), (76, 71), (71, 36), (79, 47)):
        body.dots(SKIN, 3, (u, v), (u + 1, v)); body.dots(SKIN, 4, (u, v - 1))
    # a girdle of bronze over a skirt of kelp
    for i, u in enumerate((44, 51, 58, 65, 72, 78)):
        frond(body, O, [(u, 78), (u - 1 + i % 2 * 2, 84), (u - 3 + i % 3 * 2, 88 + (i * 5) % 7)], 6, 2 + i % 2)
    bronze(body, O, [(33, 68), (48, 76), (66, 78), (84, 70), (86, 77), (68, 86), (47, 84), (34, 75)], 3, ((34, 72), (86, 74)), 6, .4, ((41, 75), (49, 80), (58, 81)))
    body.slab(O, [(70, 74), (76, 71), (82, 73), (84, 80), (77, 87), (70, 83)], BELLY, 3, ((76, 71), (77, 87)))  # a scallop for a clasp
    for a in ((71, 76), (74, 73), (78, 73), (82, 76)):
        body.stroke(O, [a, (77, 86)], SKIN, 3)
    c.stamp(body)
    X = Place((82, 58), -12)
    f = Zed()
    fork(f, X, 27, 58, 1.0)
    c.stamp(f)
    hand = Zed()
    fist(hand, (101, 53), -14)
    c.stamp(hand.dimmer())
    h = Zed()
    king_head(h, scaled(Place((0, 0), 2), .92))
    c.stamp(h, (84, 25))
    arm = Zed()
    arm.flesh(O, [(tube((54, 37), (42, 58), 22, 16), SKIN, 9, 0), ([(44, 42), (54, 40), (56, 50), (48, 58), (38, 56), (38, 48)], SKIN, 6, 3)], seed=21)
    scales(arm, [(40, 38), (52, 38), (44, 62), (32, 60)], 4.6, 3.2, seed=2)
    fan(arm, O, (42, 60), ((92, 10), (118, 15), (142, 17), (166, 14), (188, 9)))
    arm.flesh(O, [(tube((42, 58), (62, 66), 16, 12), SKIN, 8, 0)], seed=23)
    Y = Place((42, 58), math.degrees(math.atan2(8, 20)))
    bronze(arm, Y, [(4, -8), (17, -7), (18, 7), (5, 8.6)], 3, ((4, 0), (18, 0)), 7, .5, ((7, -5), (15, -4), (8, 5), (15, 4)))
    arm.stroke(Y, [(10.6, -8), (11.4, 8)], BRASS, 1)
    # his shoulder in a great shell, its ribs running to the hinge
    H, rim = (58, 21), [(38, 36), (39, 41), (44, 41), (46, 45), (51, 43), (55, 46), (58, 42), (63, 42), (64, 37), (68, 34)]
    arm.slab(O, [(54, 19), (45, 22), (38, 30)] + rim + [(67, 27), (62, 21)], SHELL, 3, ((56, 18), (50, 46)))
    ribs = [(40, 27), (38, 33), (39, 41), (46, 45), (55, 46), (63, 42), (68, 34), (66, 27)]
    for i, (a, b) in enumerate(zip(ribs, ribs[1:])):  # each rib light on its crown, a dark groove before the next, growth rings across
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        mine = fill([H, a, b])
        for q in mine:
            if arm.px.get(q, ("", 0))[0] == SHELL and arm.px[q][1] > 0:
                far_ = math.dist(q, H) / max(1, math.dist(m, H))
                arm.px[q] = (SHELL, (2, 3, 3, 4, 4, 3, 3)[i] - (.52 < far_ < .6 or .8 < far_ < .87))
        arm.stroke(O, [(H[0] * .4 + b[0] * .6, H[1] * .4 + b[1] * .6), b], SHELL, 1)
        arm.stroke(O, [(H[0] * .7 + b[0] * .3, H[1] * .7 + b[1] * .3), (H[0] * .4 + b[0] * .6, H[1] * .4 + b[1] * .6)], SHELL, 2)
    arm.slab(O, [(54, 17), (61, 18), (62, 22), (54, 22)], SHELL, 3)
    arm.stroke(O, [(62, 20), (70, 26), (78, 40)], KELP, 4); arm.stroke(O, [(62, 21), (70, 27), (78, 41)], KELP, 2)
    barnacles(arm, (43, 32, 2), (47, 27, 1.6), (61, 38, 1.6))
    c.stamp(arm)
    hand = Zed()
    fist(hand, (62, 63), 6)
    c.stamp(hand)
    barnacles(c, (44, 72, 1.6), (39, 84, 2), (34, 82, 1.5), (66, 90, 1.8), (50, 86, 1.5))
    return c


def fist(c, at, deg):
    """A webbed fist round a shaft, the back of the hand to the left."""
    X = Place(at, deg)
    c.slab(X, [(-8, -7), (0, -8), (4, -5), (4, 6), (-1, 8), (-8, 5)], SKIN, 3, ((-3, -8), (-5, 8)))
    for i in range(4):
        v = -7.4 + i * 3.8
        c.slab(X, [(-1, v), (5, v), (6.6, v + 1.6), (5.6, v + 3.8), (-1, v + 3.8)], SKIN, 4 - (i > 1) - (i > 2))
        c.dots(FIN, 4, X((6, v + 2)))


# --- the others ------------------------------------------------------------------------------------------

def brass_eye(c, x, y):
    """The family's eye at the size of the small ones."""
    c.px.update({(x + i, y + j): v for (i, j), v in patch(" 345", "3445", "345##", "34###", " 33#", ramps=(BRASS,)).px.items()})
    c.px[x + 3, y + 1] = core.WHITE
    c.px[x + 4, y + 1] = core.INK
    c.px[x + 3, y] = (BRASS, 5)


def crab():
    """Side on: a dome of shell with a wall's worth of claw ahead of it."""
    c = Zed()
    legs = lambda out, dx, k: [(out.spine(O, [(x + dx, 29), (x + dx + b * 1.3, 30), (x + dx + b * 2.1, 33), (x + dx + b * 2.1, 38)], 5, 1.8, FIN, 2 + k, 3 + k), out.dots(BONE, 3 + k, (x + dx + b * 2.1, 38))) for x, b in ((9, -3.4), (17, -2), (25, 2), (32, 3.4))]
    far = Zed()
    legs(far, 4, 0)
    c.stamp(far.dimmer())
    small = Zed()  # the small claw, on the far side
    small.spine(O, [(36, 26), (42, 28), (46, 25)], 5, 4, SKIN, 3, 3)
    small.slab(O, [(43, 24), (49, 20), (55, 22), (50, 24), (56, 26), (49, 29), (44, 28)], SKIN, 3, ((43, 25), (56, 24)))
    c.stamp(small.dimmer())
    legs(c, 0, 1)
    c.flesh(O, [([(5, 24), (12, 20), (30, 20), (41, 23), (42, 28), (34, 32), (14, 32), (6, 29)], BELLY, 6, 0)], seed=4, size=2.4)
    for x in (12, 19, 26, 33):
        c.stroke(O, [(x, 25), (x + 1, 31)], BELLY, 1)
    c.slab(O, [(35, 23), (43, 22), (45, 25), (41, 28), (35, 27)], BELLY, 4, ((35, 26), (45, 25)))  # the lip
    # the shell in three plates, each over the next
    for pts, st in (([(30, 10), (38, 13), (43, 20), (42, 23), (32, 23), (28, 16)], 3), ([(16, 7), (26, 6), (33, 11), (35, 23), (15, 24), (12, 15)], 3), ([(4, 20), (7, 12), (16, 8), (20, 14), (20, 25), (7, 25), (3, 23)], 2)):
        c.flesh(O, [(pts, SKIN, 9, 0)], seed=st + round(pts[0][0]), size=2.4, base=2.5, grain=.35)
    c.crack(O, (13, 12), (16, 16), (14, 20)); c.crack(O, (24, 9), (22, 13), (25, 17)); c.crack(O, (35, 14), (34, 18))
    for i, (x, y) in enumerate(((5, 13), (11, 8), (18, 5), (26, 5), (33, 9))):  # thorns along its ridge
        c.spine(O, [(x + 1.6, y + 3), (x, y), (x - 1.6, y - 4 + i % 2)], 4.4, 1, BELLY, 3, 5)
    bronze(c, O, [(18, 14), (28, 12), (31, 18), (28, 22), (19, 22)], 3, ((22, 12), (24, 23)), 3, .45, ((20, 16), (28, 14), (21, 20), (28, 20)))  # a ship's plate, nailed over a break
    barnacles(c, (9, 17, 1.8), (13, 23, 1.4), (31, 21, 1.4))
    c.spine(O, [(37, 17), (38, 12), (39, 8)], 4, 3, SKIN, 3, 4)  # his eye on its stalk
    brass_eye(c, 37, 3)
    # the great claw
    for a, b, w in (((31, 27), (38, 32), 5), ((38, 32), (46, 27), 6)):  # two joints of an arm
        c.flesh(O, [(tube(a, b, w, w), FIN, 3, 0)], seed=3, base=2.6)
    claw = Zed()
    claw.spine(O, [(52, 25), (59, 28), (66, 26), (70, 20)], 9, 2, SKIN, 2, 3)  # the finger that moves, under it
    claw.spine(O, [(66, 26), (70, 20), (70, 18)], 4, 1.4, BELLY, 3, 5)
    claw.flesh(O, [([(42, 27), (41, 18), (46, 11), (54, 8), (63, 9), (70, 14), (72, 20), (66, 17), (59, 18), (56, 22), (56, 28), (49, 31)], SKIN, 8, 0)], seed=12, size=2.4, base=2.8, grain=.35)
    claw.spine(O, [(64, 11), (70, 14), (72, 21)], 5, 1.6, BELLY, 3, 5)
    claw.stroke(O, [(57, 20), (62, 17), (67, 18)], SKIN, 1)
    for x, y, r_ in ((47, 12, 1.8), (53, 9, 1.6), (59, 9.4, 1.3)):  # knobs along its back, worn flat
        claw.slab(O, [(x - r_, y + 1), (x - r_ * .6, y - r_), (x + r_ * .6, y - r_), (x + r_, y + 1)], BELLY, 3, None, 2)
    claw.crack(O, (50, 14), (53, 18), (51, 22), (53, 26)); claw.crack(O, (58, 12), (61, 14))
    for x, y in ((47, 16), (55, 12), (47, 23), (62, 12)):
        claw.dots(SKIN, 5, (x, y)); claw.dots(SKIN, 1, (x + 1, y + 1))
    bronze(claw, O, [(40, 20), (45, 18), (48, 30), (42, 31)], 3, ((43, 18), (45, 31)), 8, .5, ((43, 22), (45, 27)))
    c.stamp(claw, (-1, 1))
    return c


def jelly():
    """Swimming to the right: the bell leans into its way, all that hangs from it trails behind."""
    c = Zed()
    X = Place((22, 13), 58)
    # long threads that sting, and thick arms like wet cloth
    for i, (v, l, b) in enumerate(((-7, 25, 3), (-4, 30, -2), (0, 27, 3), (4, 31, -3), (7, 24, 2))):
        a, m, e = X((v, 4)), X((v * .9 + b, 4 + l * .5)), X((v * .7 - b * .4, 4 + l * .82))
        c.spine(O, [a, (m[0], m[1] + 1), (e[0], e[1] + 4)], 3, 1.6, FIN, 3, 5)
    for v, l, b, r in ((-3.4, 17, 2, BELLY), (3, 15, -2, SKIN), (0, 20, 1, BELLY)):
        c.spine(X, [(v, 2), (v + b, 2 + l * .35), (v - b, 2 + l * .7), (v + b * .6, 2 + l)], 6, 2, r, 3, 4)
    c.flesh(X, [([(-12, 3), (-12.6, -3), (-8, -11), (0, -14), (8, -11), (12.6, -3), (12, 3), (6, 1.4), (0, 3), (-6, 1.4)], SKIN, 10, 0),
                ([(-9, -4), (-5, -10), (1, -12), (5, -10), (1, -5), (-4, -3)], SKIN, 4, 3)], seed=5, size=2.4, base=2.9, grain=.2, hi=5)
    for a, b, d in (((-7, -10), (-10, -4), (-10, 1)), ((-2.4, -13), (-4, -5), (-3.4, 1)), ((3, -13), (4, -5), (3.4, 1)), ((8, -10), (10, -4), (10, 1))):  # the bell's folds
        c.stroke(X, smooth([a, b, d], 4, False), FIN, 2)
    for u, v in ((-6.6, -6), (0, -8.6), (6.6, -7), (-7, -1), (7.4, -1.6)):  # lights in it
        x, y = (round(q) for q in X((u, v)))
        c.px.update({(x, y): (BRASS, 5), (x + 1, y): (BRASS, 4), (x, y + 1): (BRASS, 4), (x + 1, y + 1): (BRASS, 3)})
    for i in range(7):  # a frill of pearl round the rim
        u = -11.4 + i * 3.8
        c.slab(X, [(u - 2.2, 0), (u + 2.2, 0), (u + 1.6, 4), (u, 5.4), (u - 1.6, 4)], BELLY, 3 + i % 2)
    x, y = (round(q) for q in X((-2.6, -4)))
    brass_eye(c, x, y - 2)
    return c


def puffer():
    """Blown up to bursting, and hot inside."""
    c = Zed()
    fan(c, O, (6, 17), ((150, 6), (176, 9), (200, 10), (224, 7)))
    fan(c, O, (15, 6), ((222, 6), (248, 9), (274, 9), (300, 6)))
    for d, r in ((200, 14), (226, 14.4), (252, 14.6), (278, 14.4), (304, 13.6), (162, 14), (138, 13)):  # thorns that stand on end
        a = math.radians(d)
        x, y = 16 + math.cos(a) * (r - 7), 17 + math.sin(a) * (r - 7)
        c.spine(O, [(x, y), (16 + math.cos(a) * (r + 2.6), 17 + math.sin(a) * (r + 2.6))], 4, 1, BONE, 3, 5)
    c.flesh(O, [([(4, 17), (6, 9), (13, 4.6), (21, 5), (28, 10), (31, 16), (29, 23), (22, 29), (13, 29), (6, 25)], SKIN, 12, 0),
                ([(7, 22), (15, 21), (26, 20), (30, 20), (28, 25), (21, 29.4), (13, 29.4), (8, 26)], BELLY, 7, 2)], seed=6, size=2.4, grain=.3)
    # the hide has come apart over what glows in it
    for pts in ([(8, 13), (11, 15), (10, 18), (13, 20)], [(14, 7), (15, 11), (18, 12), (17, 16)], [(11, 15), (15, 14), (17, 16), (19, 19)]):
        c.seam(O, pts, "fire", 5, 3)
        c.change({(x, y + 1) for a, b in zip(pts, pts[1:]) for x, y in line(a, b)}, -1)
    for x, y in ((9, 9), (19, 8), (6, 20), (14, 24), (20, 26), (25, 24)):
        c.spine(O, [(x + 1, y + 1), (x - 1, y - 2)], 3, 1, BONE, 3, 5)
    c.slab(O, [(24, 19), (29, 18), (32, 18.4), (32, 20.4), (29, 22), (25, 21.6)], BELLY, 3, ((24, 21), (33, 20)))
    c.stroke(O, [(22, 18), (27, 17.4), (31, 17)], SKIN, 0)
    brass_eye(c, 23, 10)
    c.stroke(O, [(22, 8), (25, 8), (29, 10)], SKIN, 0)
    fan(c, O, (16, 20), ((110, 6), (138, 8), (166, 8), (194, 6)))
    for x in (13, 21):  # stubs of feet
        c.slab(O, [(x - 2, 28), (x + 2, 28), (x + 5, 32), (x - 2, 32)], FIN, 3, ((x, 28), (x + 2, 32)))
    return c


def siren():
    """Bent over the shell she sings into, wrapped in her own fins."""
    c = Zed()
    c.stamp(patch(  # what trails behind her, wet, on the ground
        "    HHI        ",
        "   HIIJJ       ",
        "  HIIJJIJ      ",
        " HIHIJIIJJ     ",
        "HIIHHIIJIJJK   ",
        "IJIIHHIIJJIJJK ", ramps=(SKIN, BELLY, FIN)), (0, 27))
    c.stamp(patch(  # a long back, a pale front with its ribs, the fins wrapped round
        "      2334    ",
        "    2233444   ",
        "   122334CDD  ",
        "  1222332CDDE ",
        "  H122333BCD  ",
        " HIJ12233CDDE ",
        " HIJJ1223BCD  ",
        "HIIJJK123CDD  ",
        "HIIJJJK2BCDDE ",
        "HHIIJJJKNOPQ  ",
        " HIIJIJJJKIJJ ",
        " HHIIJIJJJKIJK",
        "  HIIJHIJJJIJK",
        "  HHIIJHIIJJJK",
        "   HIIJJHIIJJK", ramps=(SKIN, BELLY, FIN, BRASS)), (5, 14))
    c.stamp(face(  # kelp for hair, down over her frill
        "      TUVUW     ",
        "    TUUVVUVW    ",
        "   TUVUUVVVW    "), (7, 5))
    for i, (x, l, b) in enumerate(((8, 16, -3), (11, 18, -2), (5, 12, -4))):
        frond(c, O, [(x, 7), (x + b * .4 - 1, 7 + l * .5), (x + b, 7 + l)], 3.4, 2 + i % 2)
    # the shell she sings into: a whorl, opening ahead
    shell = Zed()
    shell.slab(O, [(23, 15), (28, 12), (35, 8), (40, 8), (42, 13), (40, 19), (34, 20), (27, 18)], SHELL, 3, ((23, 16), (42, 14)))
    for a, b in (((27, 13), (28, 18)), ((31, 11), (33, 19))):
        shell.stroke(O, [a, b], SHELL, 1); shell.stroke(O, [(a[0] + 1, a[1]), (b[0] + 1, b[1])], SHELL, 5)
    shell.slab(O, [(38, 9), (41, 9), (42, 13), (40, 18), (37, 17), (36, 13)], SKIN, 2, ((38, 8), (39, 18)))
    for x, y in ((30, 9), (35, 6)):
        shell.spine(O, [(x, y + 3), (x - .6, y)], 3, 1, SHELL, 4, 5)
    c.stamp(shell, (-1, -1))
    c.stamp(patch("334", "233", "122", ramps=(SKIN,)), (32, 17))
    c.stamp(patch(  # a thin arm with long fingers under it
        "  223        ",
        " 1223    33  ",
        "H 1223  2334 ",
        "HI 12233334  ",
        " HI 122233   ",
        "      11     ", ramps=(SKIN, BELLY, FIN)), (15, 17))
    return c


ALL = {"sea_trident": tideman, "sea_puffer": puffer, "sea_siren": siren, "sea_jelly": jelly, "sea_crab": crab, "sea_king": sea_king}
MADE = {}


def picture(k):
    if k not in MADE:
        if k in ALL:
            im = still(ALL[k]())
        else:
            im = Image.open(os.path.join(core.OUT, k + ".png")).convert("RGBA")
        MADE[k] = im.crop(im.getbbox())
    return MADE[k]


def row(names, z, bg=(52, 53, 48, 255)):
    ims = [picture(k) for k in names]
    c, x = Image.new("RGBA", (sum(i.width + 4 for i in ims) + 4, max(i.height for i in ims) + 4), bg), 4
    for i in ims:
        c.alpha_composite(i, (x, c.height - 2 - i.height)); x += i.width + 4
    return c.resize((c.width * z, c.height * z), 0)


def flat(w, h, at):
    """A piece of the beach, over the water."""
    im = Image.open(os.path.join(core.OUT, "maps", "arena_strand.png")).convert("RGBA")
    sea = Image.new("RGBA", im.size, (24, 70, 78, 255))
    sea.alpha_composite(im)
    return sea.crop((at[0], at[1], at[0] + w, at[1] + h))


def stand(c, k, x, y, flip=False, up=0):
    """On the ground, or `up` over its shadow."""
    im = picture(k)
    im = im.transpose(Image.FLIP_LEFT_RIGHT) if flip else im
    w = im.crop((0, im.height * 2 // 3, im.width, im.height)).getbbox()
    dark = Image.new("RGBA", c.size)
    ImageDraw.Draw(dark).ellipse((x + w[0] + up / 3, y - 3 + up / 8, x + w[2] - up / 3, y + 2 - up / 8), fill=(8, 10, 10, 120))
    c.alpha_composite(dark)
    c.alpha_composite(im, (x, y - im.height + 1 - up))


FLOATS = {"sea_jelly": 9}


def board(path):
    import deep_sketches as sk
    top = ["guard", "titan", "orc_warlord"] + list(ALL)
    w = sum(picture(k).width + 8 for k in top) + 8
    a, x = flat(w, 142, (290, 330) if w < 560 else (max(0, 592 - w // 2), 300)), 8
    for k in top:
        stand(a, k, x, 131, up=FLOATS.get(k, 0)); x += picture(k).width + 8
    W = w * 4
    b = flat(600, 270, (300, 330))
    foes = [("titan", 24, 150), ("titan", 10, 250), ("guard", 128, 118), ("guard", 140, 146), ("wolf", 150, 172), ("guard", 122, 200), ("raider", 130, 232), ("guard", 150, 254)]
    crowd = foes + [("sea_trident", 190, 112), ("sea_crab", 176, 150), ("sea_trident", 196, 176), ("sea_trident", 180, 208), ("sea_puffer", 196, 240), ("sea_trident", 250, 98), ("sea_puffer", 252, 134), ("sea_jelly", 262, 176),
                    ("sea_trident", 246, 206), ("sea_crab", 244, 250), ("sea_siren", 306, 112), ("sea_jelly", 330, 80), ("sea_trident", 318, 152), ("sea_siren", 318, 212), ("sea_jelly", 330, 254), ("sea_king", 372, 196)]
    for k, x, y in sorted(crowd, key=lambda q: q[2]):
        stand(b, k, x, y, k in ALL, FLOATS.get(k, 0))
    out = Image.new("RGBA", (max(W, 2260), a.height * 4 + 8 + b.height * 2), (30, 32, 32, 255))
    out.paste(a.resize((a.width * 4, a.height * 4), 0), (0, 0))
    low, left = a.height * 4 + 8, b.width * 2 + 8
    out.paste(b.resize((b.width * 2, b.height * 2), 0), (0, low))
    ImageDraw.Draw(out).rectangle((left, low, out.width, out.height), fill=(150, 140, 120, 255))
    chosen = (sk.KINGS[0], sk.TIDEMEN[0])
    ims = [sk.picture(f(), (124, 34, 24, 255) if f in chosen else (24, 18, 16, 255)) for f in sk.KINGS + sk.TIDEMEN]  # the chosen in red
    x, y = left + 8, low + 240
    for i, im in enumerate(ims):
        z = 2
        j = im.resize((im.width * z, im.height * z), 0)
        if x + j.width > out.width - 4:
            x, y = left + 8, y + (244 if i < 7 else 52)
        out.alpha_composite(j, (x, y - j.height)); x += j.width + 8
    out.convert("RGB").save(path, optimize=True)


if __name__ == "__main__":
    if len(sys.argv) == 2:
        board(sys.argv[1])
        sys.exit()
    row(sys.argv[2].split(","), int(sys.argv[3])).save(sys.argv[1])
