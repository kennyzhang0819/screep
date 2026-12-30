"""The people of the deep, who come up on the beach, stills at the size they have in the game (docs/images/the-deep.png). One face for
all of them: a blunt fish's head, a heavy brow over a small amber eye, slits of gill, an underjaw that stands out with a tooth or two over
the lip, a crest of spines laid back. A hide like old wine, plates of shell worn grey, wet brass and green bronze; round each a bubble of
water (`film`). Tideman and Sea King are right; the others still have their first look. Not in build.py yet.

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
    "d_skin": ["#11070f", "#2f1427", "#54253f", "#7f3e53", "#ab6761", "#dcaa8e"],  # a hide like old wine, nearly black in its folds
    "d_belly": ["#1d191f", "#4c464c", "#7e7776", "#aca498", "#d6cdb9", "#f6f0de"],  # shell and pearl, worn grey by the sea
    "d_fin": ["#10060f", "#2d0f29", "#501d43", "#7c395f", "#ae6c86", "#deaeb0"],
    "d_brass": ["#1b120b", "#432f17", "#735524", "#a67f36", "#d8b75c", "#fbe9a8"],
    "d_verd": ["#0f1e1b", "#1f403a", "#386659", "#5b9079", "#8fbfa2", "#d0ead2"],
    "d_coral": ["#3a1210", "#7c2a22", "#b84a34", "#e07a50", "#f8b48c", "#ffe6d0"],
    "d_eye": ["#3a1c06", "#8a4a0a", "#d8861a", "#ffc23c", "#ffe98a", "#fffbe0"],
    "d_crust": ["#15110f", "#393029", "#5f5347", "#8b7c69", "#b8a78c", "#e4d7b9"],  # old crab: grey-brown, dull
    "d_glass": ["#262436", "#56546c", "#8c8ca2", "#bdc0cd", "#e4e8ea", "#ffffff"],
    "d_glow": ["#1a0c2e", "#3c1a5e", "#672f92", "#9c58c4", "#d29bec", "#f8e6ff"],
    "d_pale": ["#1d1a20", "#454049", "#75706f", "#a7a096", "#d3ccb8", "#f5efdc"],
    "d_film": ["#17343a", "#3c767c", "#74aeb0", "#aed8d4", "#e2f7f2", "#ffffff"],  # water, cold
    "d_kelp": ["#15110b", "#322a15", "#544821", "#7f6d32", "#ad9850", "#dccc8a"],
})
SHELL, EYE, CRUST, GLASS, GLOW, PALE = "d_belly", "d_eye", "d_crust", "d_glass", "d_glow", "d_pale"
SKIN, BELLY, FIN, BRASS, VERD, KELP, BONE = "d_skin", "d_belly", "d_fin", "d_brass", "d_verd", "d_kelp", "bone"


def face(*crest):
    """Sixteen by ten, the same for every small one: a brow over an amber eye, slits of gill, an underjaw that stands out with one tooth.
    `crest` lies over its first rows and those above (G fin, M brass, S eye, a bone)."""
    ramps = (SKIN, BELLY, FIN, BRASS, EYE, BONE)
    c = patch(
        "    2223334      ",
        "   12232334444   ",
        "   1223333444444 ",
        "   12223000000044",
        "   1222300VW#4445",
        "   102023300#3344",
        "   1020231333335 ",
        "    102022000000 ",
        "     11223333e34 ",
        "     1BC223333e44",
        "      BCCD2233344",
        "       BCCDCD22  ", ramps=ramps)
    c.px.update({(x, y - 3): v for (x, y), v in patch(*crest, ramps=ramps).px.items()})
    return c


def tideman():
    """In a lunge behind his trident, in plates off the sea floor: shoulder, back and shin."""
    c = Zed()
    c.stamp(patch("  122  ", "  1223 ", "  CDE  ", "  BCD  ", "  122  ", " HIJ2  ", "HHIJJJK", ramps=(SKIN, BELLY, FIN)), (15, 25))  # far leg
    c.stamp(patch(" 22333  ", " 122333 ", "  CDDE  ", " BCDE   ", " BCD    ", " 1223   ", "HI23J   ", "HHIJJJK ", ramps=(SKIN, BELLY, FIN)), (3, 24))
    c.stamp(patch("1222  ", " 12233 ", "   2233", "    122", ramps=(SKIN,)), (18, 16))
    c.stamp(patch(  # plates down his back, each over the next, a dark front, a belt
        "      BCDDE     ",
        "    ABCDDDE33   ",
        "   ABCDDDEA2334 ",
        "  AAABCDDE12334 ",
        " ABCDDDEA112333 ",
        "  AAABCDEA12233 ",
        " ABCDDDEA112233 ",
        "  AAABCDEA1122  ",
        "    MNOPOPPOPOP ",
        "    2221H122222 ",
        "     1 GH1GH122 ", ramps=(SKIN, BELLY, FIN, BRASS)), (1, 14))
    c.stamp(patch(  # and stand off it in a ridge
        "   CDE ",
        " BCDDE ",
        "AABCDDE",
        " BCDDEE",
        "AABCDDE",
        " BCDDE ",
        " ABCDE ",
        "   BCD ", ramps=(SKIN, BELLY)), (-1, 16))
    c.stamp(face(  # spines that lie back
        "    HIJ         ",
        " HIJ  HIJJ      ",
        "GHHIJJJIJK      ",
        "HI GHIIJ        ",
        "GHIJJHI         ",
        "  GHHI          ",
        " HIJJ           ",
        "   GH           "), (7, 4))
    for x in range(0, 41):  # the trident
        c.px[x, 21 - x // 14] = (BRASS, 4 if x % 6 else 1)
        c.px.setdefault((x, 22 - x // 14), (BRASS, 0))
    c.stamp(patch(
        "  CDDDDEEF ",
        " CD    C   ",
        " D         ",
        "CDDEEEEDEEEF",
        " C      C  ",
        " CD        ",
        "  BCCCDDE  ",
        "       C   ", ramps=(SKIN, BRASS)), (40, 15))
    c.stamp(patch("3344", "2334", "1223", ramps=(SKIN,)), (24, 18))
    c.stamp(patch(  # the near arm under a ribbed shell
        "   23    ",
        "  2233   ",
        "  12233  ",
        "GH 1223   ",
        " HI1223 344",
        "  HI12233344",
        "    112 1233", ramps=(SKIN, BELLY, FIN)), (3, 16))
    c.stamp(patch(
        "  CDEE  ",
        " CDEDEE ",
        "BCDCEDEE",
        "BCDCDDED",
        " B CB DC", ramps=(SKIN, BELLY)), (3, 13))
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
    """The family's face, large, the neck at 0: a rock of a brow, an amber eye under it, an underjaw that stands out, feelers for a beard."""
    for d, l in ((236, 17), (218, 24), (202, 25), (186, 24), (168, 18)):  # spines laid back, skin between them
        a = math.radians(d)
        c.spine(X, [(-4, -4), (-4 + math.cos(a) * l * .6, -4 + math.sin(a) * l * .6), (-4 + math.cos(a + .12) * l, -4 + math.sin(a + .12) * l)], 6.4, 1, FIN, 2, 5)
    c.flesh(X, [([(-8, 4), (4, 7), (14, 7.6), (24, 6), (27, 9), (25, 15), (15, 19), (1, 17), (-9, 10)], SKIN, 7, 0),
                ([(12, 8), (22, 7), (27, 9), (24, 14), (15, 15)], SKIN, 4, 3)], base=2.35, seed=5, size=2.4, grain=.25)
    c.flesh(X, [
        ([(-12, 7), (-14, -4), (-9, -13), (2, -16), (12, -14), (18, -9), (21, -3), (24, 3), (22, 6.4), (8, 8), (-4, 9)], SKIN, 9, 0),
        ([(2, -2), (12, -1), (23, 2), (22, 6), (10, 7.4), (2, 6)], SKIN, 3.4, 2.6),
    ], base=2.45, seed=7, size=2.4, grain=.25)
    c.slab(X, [(-1, -9), (8, -14), (17, -12), (24, -7), (22, -4), (13, -5.6), (3, -5)], SKIN, 3, ((0, -7), (23, -5)))  # the brow
    c.stroke(X, [(2, -4.4), (13, -4.6), (22, -3)], SKIN, 0); c.stroke(X, [(3, -3.6), (13, -3.6)], SKIN, 0)
    x, y = (round(v) for v in X((11, -2.4)))
    for i, j, k in ((0, 0, 3), (1, 0, 4), (2, 0, 5), (0, 1, 2), (1, 1, 3), (2, 1, 4), (3, 0, 4)):
        c.px[x + i, y + j] = (EYE, k)
    for q in ((3, 1), (4, 0), (4, 1), (5, 0)):
        c.px[x + q[0], y + q[1]] = core.INK
    for i in range(-1, 5):
        c.px[x + i, y + 2] = (SKIN, 1)
    c.stroke(X, [(0, 9), (9, 8.4), (17, 8), (24, 6.6)], SKIN, 0); c.stroke(X, [(-1, 10), (-2, 12)], SKIN, 0)
    c.spine(X, [(20, 10), (21.4, 6), (21, 3)], 3.4, 1.2, BONE, 3, 5)
    for u, l in ((-8, 9), (-4.6, 10), (-1.4, 9)):  # gills
        c.stroke(X, [(u + 1.4, -2), (u, 2), (u + 1, l - 2)], SKIN, 0); c.stroke(X, [(u + 2.8, -1), (u + 1.4, 2), (u + 2.4, l - 3)], SKIN, 4)
    c.crack(X, (4, 1), (8, 3), (13, 2.6)); c.crack(X, (15, 12), (20, 12.6), (23, 11)); c.crack(X, (4, -11), (8, -11.6))
    # a beard of feelers, each hanging by itself
    for i, (u, v, l, b) in enumerate(((-3, 15, 23, -5), (3, 17, 32, -2), (9, 17.6, 27, 2), (15, 17, 34, 3), (20, 14, 22, 6))):
        c.spine(X, [(u, v - 3), (u + b * .2 - 1, v + l * .4), (u + b, v + l * .75), (u + b * 1.2 + 3, v + l)], 5.6, 1.4, SKIN if i % 2 else FIN, 2 + i % 2, 4)
    bronze(c, X, [(-13, -7), (-9, -13), (1, -17), (10, -15.6), (12, -12), (2, -12.6), (-7, -8.6)], 3, ((0, -18), (0, -10)), 9, .5, ((-7, -11), (2, -15)))
    for a, b, w in (((-5, -14), (-10, -21), 4), ((0, -16), (-2, -24), 4.4), ((5, -16), (6, -22), 3.6)):  # a little coral on the crown
        c.spine(X, [a, ((a[0] + b[0]) / 2 + 1, (a[1] + b[1]) / 2), b], w, 2, "d_coral", 2, 4)


def roll(c, pts, seed, cut=0):
    """A turn of the tail: hide in scales, dark below."""
    c.flesh(O, [(pts, SKIN, 10, 0)], seed=seed, base=2.35, grain=.2)
    scales(c, pts, 6, 3.8, seed=seed)


def shell(c, H, rim, crown, seed=0):
    """Half a great scallop: ribs that run from the hinge H to the rim, rings of growth across them, chipped at the edge."""
    c.slab(O, crown + rim, SHELL, 2)
    for i, (a, b) in enumerate(zip(rim, rim[1:])):
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        for q in fill([H, a, b]):
            if c.px.get(q, ("", 0))[0] == SHELL and c.px[q][1] > 0:
                k = math.dist(q, H) / max(1, math.dist(m, H))
                c.px[q] = (SHELL, max(1, (4 if i % 2 else 2) + (i > len(rim) * .6) - (.5 < k < .57 or .76 < k < .82) - (core.rnd(q[0] // 2, q[1] // 2, seed) < .08)))
        c.stroke(O, [(H[0] * .5 + b[0] * .5, H[1] * .5 + b[1] * .5), b], SHELL, 1)


def sea_king():
    """Coiled for the blow: the trident drawn back over his head, the free hand ahead."""
    c = Zed()
    tail_ = Zed()  # the end of the tail comes round behind him
    fan(tail_, O, (-10, 70), ((196, 12), (218, 18), (240, 23), (262, 18)))
    fan(tail_, O, (-10, 70), ((262, 18), (284, 24), (304, 24), (326, 16)))
    L, R = strip([(16, 93), (-1, 92.6), (-11, 83), (-10, 69)], [15, 13, 9, 6])
    tail_.flesh(O, [(L + R[::-1], SKIN, 6, 0)], seed=60, base=2.4, grain=.2)
    scales(tail_, L + R[::-1], 5, 3.4, seed=2)
    c.stamp(tail_)
    far = Zed()
    far.flesh(O, [(tube((80, 34), (95, 50), 16, 13), SKIN, 8, 0)], seed=51, base=2.6)
    far.flesh(O, [(tube((95, 50), (108, 40), 13, 9), SKIN, 6, 2)], seed=52, base=2.7)
    fan(far, O, (95, 52), ((70, 9), (96, 13), (122, 13), (150, 9)))
    bronze(far, O, [(98, 42), (103, 38), (109, 45), (104, 50)], 3, ((100, 40), (106, 48)), 2, .5)
    for i, (a, b, d) in enumerate((((108, 38), (111, 31), (109, 25)), ((111, 37), (117, 32), (119, 27)), ((112, 40), (120, 38), (125, 34)), ((110, 43), (117, 45), (122, 43)))):  # an open hand, webbed, clawed
        far.spine(O, [a, b, d], 5, 2.4, SKIN, 2 + (i < 3), 4)
        far.dots(BONE, 4, d); far.dots(BONE, 3, (d[0], d[1] + 1))
    far.slab(O, [(105, 36), (110, 34), (114, 38), (113, 43), (107, 45), (104, 41)], SKIN, 3, ((106, 35), (110, 45)))
    c.stamp(far)
    base = [(12, 100), (5, 95), (10, 87), (32, 82), (62, 81.4), (82, 84), (90, 90), (88, 97), (78, 100)]
    roll(c, base, 61)
    under = fill(smooth(base, 6))
    for i, (x, r_) in enumerate(((21, 9), (37, 10.6), (54, 10.6), (70, 9), (83, 6.4))):  # long plates he slides on, each over the one behind it
        top = 98.6 - 6.4 * math.sin(math.pi * (i + .9) / 5.8)
        plate_ = Zed()
        plate_.slab(O, smooth([(x - r_, 101), (x - r_ - .6, top + 3), (x - r_ * .5, top + .6), (x + r_ * .5, top), (x + r_ + .6, top + 3), (x + r_, 101)], 4), SHELL, 2 + (1 <= i <= 3), ((x, top - 2), (x + 2, 101)))
        c.lay({q: v for q, v in plate_.px.items() if q in under}, 9)
        c.stroke(O, [(x - r_ + 3, top + 4), (x + r_ - 4, top + 3.4)], SHELL, 1)
    barnacles(c, (15, 92, 2), (20, 95, 1.6), (85, 92, 2), (40, 92, 1.4))
    roll(c, [(26, 88), (24, 80), (36, 74), (58, 72), (75, 76), (79, 83), (69, 89.6), (38, 91)], 62)
    body = Zed()
    body.flesh(O, [
        ([(41, 82), (37, 66), (30, 53), (27, 40), (33, 28), (46, 20), (62, 17), (78, 20), (88, 29), (91, 42), (86, 54), (76, 66), (74, 82)], SKIN, 17, 0),
        ([(56, 26), (74, 20), (88, 29), (91, 42), (82, 51), (62, 50), (54, 40)], SKIN, 9, 6),
    ], seed=9, base=2.35, grain=.25)
    scales(body, [(24, 84), (24, 20), (50, 14), (52, 40), (50, 60), (52, 84)], 5.6, 3.8, seed=8)
    for i, (y, a, b, sag) in enumerate(((75, 52, 73, 4), (69.4, 50, 75, 4.4), (63, 50, 80, 5), (56, 52, 85, 5.6))):  # a waist in bands, like a lobster's, each over the next below
        up_, lo = [], []
        for k in range(7):
            u = a + (b - a) * k / 6
            f_ = math.sin(math.pi * (.12 + .8 * k / 6))
            up_.append((u, y - 4 + sag * f_ - (k == 6) * 1)); lo.append((u, y + 2.4 + sag * f_ - (k == 0) * 2 + (k % 2) * .8))
        body.slab(O, up_ + lo[::-1], SHELL, 3, ((a, y + sag * .7), (b, y + sag * .5)))
        body.stroke(O, [(u, v - .6) for u, v in lo[1:-1]], SHELL, 1)
        for u in (a + 6, a + 13, a + 20):
            body.dots(SHELL, 1, (u + i, y + sag))
    # one great breastplate, green where the sea stood on it
    bronze(body, O, [(50, 28), (64, 21), (80, 22), (90, 31), (93, 43), (87, 55), (74, 60), (58, 56), (50, 44)], 3, ((70, 20), (74, 61)), 6, .42, ((56, 31), (66, 26), (54, 44), (62, 54), (75, 56), (86, 50)))
    body.stroke(O, smooth([(56, 42), (68, 47), (80, 46), (91, 42)], 5, False), BRASS, 1); body.stroke(O, smooth([(56, 41), (68, 46), (80, 45), (90, 41)], 5, False), BRASS, 5)
    body.crack(O, (78, 26), (81, 31), (79, 35), (83, 38))
    body.slab(O, [(70, 30), (76, 27), (80, 32), (77, 38), (71, 37)], BRASS, 2, ((72, 28), (78, 38))); body.dots(EYE, 3, (75, 32)); body.dots(EYE, 2, (75, 33), (74, 32))
    barnacles(body, (59, 50, 1.8), (84, 47, 1.5))
    c.stamp(body)
    neck_ = Zed()
    neck_.flesh(O, [([(60, 28), (62, 16), (72, 9), (86, 10), (92, 20), (88, 30), (74, 32)], SKIN, 8, 0)], seed=14, base=2.3)
    scales(neck_, [(56, 6), (80, 6), (78, 34), (56, 34)], 5, 3.4, seed=12)
    c.stamp(neck_)
    f = Zed()
    fork(f, Place((20, -14), 8), 80, 30, 1.0)
    c.stamp(f)
    h = Zed()
    king_head(h, scaled(Place((0, 0), 0), .82))
    c.stamp(h, (85, 21))
    arm = Zed()  # bent for the throw: the shoulder lifted, the elbow back, the hand over it
    arm.flesh(O, [(tube((44, 29), (9, 25), 25, 18), SKIN, 10, 0), ([(18, 17), (32, 16), (42, 24), (34, 35), (18, 33)], SKIN, 6, 3)], seed=21, base=2.5)
    arm.crack(O, (24, 34), (29, 31), (35, 34)); arm.crack(O, (19, 20), (26, 19))
    fan(arm, O, (7, 27), ((112, 12), (138, 17), (164, 17), (190, 12)))
    arm.flesh(O, [(tube((8, 25), (19, -8), 18, 11), SKIN, 8, 0)], seed=23, base=2.6)
    F = Place((8, 25), -71.6)  # along the forearm
    bronze(arm, F, [(9, -9), (26, -7), (27, 6.6), (9, 9)], 3, ((8, 0), (28, 0)), 7, .45, ((12, -6), (23, -5), (12, 6), (23, 4)))
    arm.stroke(F, [(17.6, -8), (17.6, 7)], BRASS, 1)
    shell(arm, (54, 13), [(31, 19), (27, 27), (30, 34), (36, 36), (39, 41), (45, 41), (50, 45), (55, 41), (60, 38), (62, 31)], [(62, 19), (58, 11), (50, 10), (40, 12)], 4)
    arm.slab(O, [(50, 9), (59, 10), (61, 16), (51, 16)], SHELL, 3)
    barnacles(arm, (37, 20, 2.2), (42, 16, 1.7), (33, 26, 1.6), (56, 34, 1.8))
    c.stamp(arm)
    hand = Zed()
    fist(hand, (20, -14), 8)
    c.stamp(hand)
    return c


def fist(c, at, deg):
    """A webbed fist round a shaft, the back of the hand to the left."""
    X = Place(at, deg)
    c.slab(X, [(-8, -7), (0, -8), (4, -5), (4, 6), (-1, 8), (-8, 5)], SKIN, 3, ((-3, -8), (-5, 8)))
    for i in range(4):
        v = -7.4 + i * 3.8
        c.slab(X, [(-1, v), (5, v), (6.6, v + 1.6), (5.6, v + 3.8), (-1, v + 3.8)], SKIN, 4 - (i > 1) - (i > 2))
        c.dots(FIN, 4, X((6, v + 2)))


# --- the others: each in a main material of its own ---------------------------------------------------------

def glower(c, x, y, ramp=SKIN, w=5):
    """The family's eye at the size of the small ones: two pixels of amber and a pupil under a brow. (x, y) is its first lit pixel."""
    for i in range(-1, w):
        c.px[x + i, y - 1] = (ramp, 0)
    c.px.update({(x - 1, y): (ramp, 0), (x, y): (EYE, 3), (x + 1, y): (EYE, 4), (x + 2, y): core.INK, (x, y + 1): (ramp, 1), (x + 1, y + 1): (EYE, 2), (x + 2, y + 1): (ramp, 0)})


def crab():
    """Side on: a wall of old crust and bronze, one great claw ahead, on dark legs that carry it."""
    c = Zed()
    def leg(out, hip, knee, foot, k):
        out.flesh(O, [(tube(hip, knee, 7, 6), SKIN, 4, 0)], seed=5, base=2.1 + k)
        out.spine(O, [knee, ((knee[0] * .5 + foot[0] * .5) + (1 if foot[0] > knee[0] else -1), (knee[1] + foot[1]) / 2 - 1), foot], 6.4, 1.8, SKIN, 2 + k, 3)
        out.slab(O, [(knee[0] - 3, knee[1] - 3), (knee[0] + 2, knee[1] - 4), (knee[0] + 3.4, knee[1] + 1), (knee[0], knee[1] + 3), (knee[0] - 3.4, knee[1] + 1)], CRUST, 2 + round(k))
        out.dots(BONE, 3 + round(k), foot)
    far = Zed()
    for a in (((15, 31), (12, 30), (9, 43)), ((24, 31), (25, 33), (22, 43)), ((33, 31), (36, 31), (39, 43))):
        leg(far, *a, 0)
    c.stamp(far.dimmer())
    c.flesh(O, [([(4, 27), (12, 23), (30, 23), (41, 26), (42, 31), (34, 35), (14, 35), (5, 32)], SKIN, 6, 0)], seed=4, size=2.4, base=2)
    for x in (13, 20, 27, 34):
        c.stroke(O, [(x, 28), (x + 1, 34)], SKIN, 0)
    # the shell in three plates, each over the next
    for pts, st in (([(30, 13), (38, 16), (44, 23), (43, 27), (32, 27), (28, 19)], 2.7), ([(16, 9), (26, 8), (34, 13), (36, 27), (15, 28), (12, 18)], 2.8), ([(3, 24), (6, 15), (16, 10), (20, 17), (20, 29), (6, 29), (2, 27)], 2.4)):
        c.flesh(O, [(pts, CRUST, 9, 0)], seed=round(st * 10), size=2.6, base=st, grain=.5)
    c.crack(O, (12, 15), (15, 19), (13, 24)); c.crack(O, (24, 11), (22, 15), (25, 20)); c.crack(O, (36, 18), (34, 23)); c.crack(O, (6, 24), (10, 26), (15, 25))
    for i, (x, y) in enumerate(((5, 16), (11, 11), (18, 8), (26, 8), (34, 12))):  # thorns along its ridge, blunt with age
        c.spine(O, [(x + 1.6, y + 3), (x, y), (x - 1.8, y - 4 + i % 2)], 5, 1.4, CRUST, 3, 5)
    bronze(c, O, [(17, 17), (28, 15), (32, 21), (29, 26), (18, 27)], 3, ((22, 15), (24, 27)), 3, .45, ((20, 19), (28, 17), (21, 24), (28, 24)))  # a ship's plate, nailed over a break
    bronze(c, O, [(3, 25), (9, 24), (10, 29), (4, 30)], 2, None, 5, .5, ((6, 26),))
    barnacles(c, (9, 20, 2), (12, 23, 1.5), (33, 24, 1.6), (38, 21, 1.5))
    c.slab(O, [(36, 27), (44, 26), (47, 29), (43, 33), (36, 32)], SKIN, 2, ((36, 30), (47, 29))); c.stroke(O, [(37, 28), (45, 28)], SKIN, 0); c.dots(BONE, 4, (43, 27), (43, 28))
    c.slab(O, [(35, 18), (41, 15), (46, 19), (44, 23), (37, 24)], SKIN, 2, ((36, 21), (46, 20)))  # a face sunk under the rim
    c.slab(O, [(33, 15), (39, 12), (46, 16), (47, 19), (41, 17), (35, 19)], CRUST, 4, ((35, 17), (47, 18)))
    glower(c, 41, 20, SKIN, 4)
    for a in (((9, 31), (3, 30), (0, 43)), ((19, 32), (17, 32), (14, 43)), ((29, 32), (31, 32), (32, 43))):
        leg(c, *a, .4)
    for a, b, w in (((35, 31), (43, 35), 7), ((43, 35), (50, 30), 8)):
        c.flesh(O, [(tube(a, b, w, w), SKIN, 4, 0)], seed=3, base=2.4)
    claw = Zed()
    claw.spine(O, [(55, 30), (62, 33), (69, 31), (73, 25)], 10, 2, CRUST, 2, 3)  # the finger that moves, under it
    claw.spine(O, [(68, 31.4), (73, 26), (73.4, 23)], 5, 1.4, SHELL, 3, 5)
    claw.flesh(O, [([(45, 32), (43, 22), (48, 14), (57, 10), (66, 11), (73, 17), (75, 24), (69, 21), (62, 22), (59, 26), (59, 33), (52, 36)], CRUST, 9, 0)], seed=12, size=2.6, base=2.7, grain=.5)
    claw.spine(O, [(67, 13.6), (73, 17), (75, 25)], 6, 1.6, SHELL, 3, 5)
    claw.stroke(O, [(60, 24), (65, 21), (70, 22)], CRUST, 1)
    for x, y, r_ in ((49, 14, 2), (55, 11, 1.8), (61, 11, 1.5)):  # knobs along its back, worn flat
        claw.slab(O, [(x - r_, y + 1), (x - r_ * .6, y - r_), (x + r_ * .6, y - r_), (x + r_, y + 1)], SHELL, 3, None, 2)
    claw.crack(O, (52, 17), (56, 21), (54, 25), (56, 30)); claw.crack(O, (61, 15), (64, 17)); claw.crack(O, (48, 24), (51, 27))
    bronze(claw, O, [(42, 24), (47, 22), (51, 35), (45, 37)], 3, ((45, 22), (48, 36)), 8, .5, ((45, 27), (48, 33)))
    barnacles(claw, (54, 32, 1.7), (58, 15, 1.4))
    c.stamp(claw)
    return c


def jelly():
    """Swimming to the right: the bell leans into its way, pale and see-through, and something violet burns in it."""
    c = Zed()
    X = Place((22, 13), 58)
    for i, (v, l, b) in enumerate(((-7, 25, 3), (-4, 30, -2), (0, 27, 3), (4, 31, -3), (7, 24, 2))):  # threads that sting
        a, m, e = X((v, 4)), X((v * .9 + b, 4 + l * .5)), X((v * .7 - b * .4, 4 + l * .82))
        c.spine(O, [a, (m[0], m[1] + 1), (e[0], e[1] + 4)], 3, 1.6, GLOW, 2, 4)
    for v, l, b in ((-3.4, 17, 2), (3, 15, -2), (0, 20, 1)):
        c.spine(X, [(v, 2), (v + b, 2 + l * .35), (v - b, 2 + l * .7), (v + b * .6, 2 + l)], 4.2, 1.6, GLASS, 1, 3)
    dome = [(-12, 3), (-12.6, -3), (-8, -11), (0, -14), (8, -11), (12.6, -3), (12, 3), (6, 1.4), (0, 3), (-6, 1.4)]
    c.flesh(X, [(dome, GLASS, 7, 0)], seed=5, size=2.6, base=2.2, grain=.15, hi=5)
    # what is inside shows through, darkest in the middle: a heart with four lobes
    own = back(X)
    for q in fill(smooth([X(p) for p in dome], 5)):
        u, v = own(*q)
        d = min(math.hypot((u - a) / 2.7, (v - b) / 3.3) for a, b in ((-7, -4), (-3.4, -8.4), (0, -3.4)))
        if c.px.get(q, (0, 0))[1] > 0 and d < 1:
            c.px[q] = (GLOW, 4 if d < .35 else 3 if d < .62 else 2)
        elif d < 1.3 and c.px.get(q, (0, 0))[1] > 0:
            c.px[q] = (GLASS, 2)
    for a, b, d in (((-7, -10), (-10, -4), (-10, 1)), ((-2.4, -13), (-3, -9), (-3, -1)), ((3, -13), (3.4, -9), (3, -1)), ((8, -10), (10, -4), (10, 1))):  # the bell's folds
        c.stroke(X, smooth([a, b, d], 4, False), GLASS, 2)
    for u, v in ((9, -6), (7.6, -9), (5, -11.4), (10.6, -3)):  # where the light slides off
        x, y = (round(q) for q in X((u, v)))
        c.dots(GLASS, 5, (x, y), (x, y - 1))
    for i in range(7):  # a frill round the rim
        u = -11.4 + i * 3.8
        c.slab(X, [(u - 2.2, 0), (u + 2.2, 0), (u + 1.6, 4), (u, 5.4), (u - 1.6, 4)], GLASS, 2 + i % 2)
    x, y = (round(q) for q in X((5.6, -6)))
    c.slab(O, [(x - 5, y - 3), (x + 1, y - 4), (x + 4, y - 1), (x + 3, y + 3), (x - 3, y + 3)], GLOW, 1, None, 2)
    glower(c, x - 1, y, GLOW, 4)
    return c


def puffer():
    """A black thing blown up to bursting, and hot inside."""
    c = Zed()
    fan(c, O, (6, 17), ((150, 6), (176, 9), (200, 10), (224, 7)))
    fan(c, O, (15, 6), ((222, 6), (248, 9), (274, 9), (300, 6)))
    for d, r in ((200, 14), (226, 14.4), (252, 14.6), (278, 14.4), (304, 13.6), (162, 14), (138, 13)):  # thorns that stand on end
        a = math.radians(d)
        c.spine(O, [(16 + math.cos(a) * (r - 7), 17 + math.sin(a) * (r - 7)), (16 + math.cos(a) * (r + 3), 17 + math.sin(a) * (r + 3))], 4.6, 1, SHELL, 2, 5)
    c.flesh(O, [([(4, 17), (6, 9), (13, 4.6), (21, 5), (28, 10), (31, 16), (29, 23), (22, 29), (13, 29), (6, 25)], SKIN, 12, 0)], seed=6, size=2.4, grain=.35, base=1.75, gain=2.5)
    # the hide has come apart over what glows in it
    for pts in ([(5, 15), (9, 16), (11, 19), (9, 24), (12, 28)], [(12, 6), (14, 10), (18, 11), (17, 16), (20, 19), (18, 25), (21, 28)], [(11, 19), (15, 18), (17, 16)], [(18, 11), (21, 9)], [(20, 19), (23, 21)]):
        c.change({(x + a, y + b) for p, q in zip(pts, pts[1:]) for x, y in line(p, q) for a, b in ((1, 0), (-1, 0), (0, 1))}, -1)
        c.seam(O, pts, "fire", 5, 2)
    for x, y in ((17, 16), (11, 19), (18, 11), (20, 19)):  # hottest where they meet
        c.dots("fire", 5, (x, y), (x + 1, y)); c.dots("fire", 3, (x, y + 1), (x + 1, y + 1))
    for x, y in ((8, 10), (7, 21), (14, 22), (24, 26), (22, 14)):
        c.spine(O, [(x + 1, y + 1), (x - 1, y - 2)], 3, 1, SHELL, 2, 4)
    c.flesh(O, [([(20, 20), (27, 19), (33, 19), (35, 22), (32, 26), (24, 26)], SKIN, 4, 0)], seed=8, base=2.3)  # the underjaw
    c.stroke(O, [(20, 20), (27, 19), (33, 18.6)], SKIN, 0)
    for x in (27, 30, 33):
        c.px[x, 18] = (BONE, 4); c.px[x, 17] = (BONE, 5 if x < 33 else 3)
    c.slab(O, [(20, 9), (26, 8), (31, 12), (31, 14), (26, 12), (21, 12)], SKIN, 3, ((20, 11), (32, 13)))
    glower(c, 25, 13, SKIN, 5)
    fan(c, O, (16, 21), ((110, 6), (138, 8), (166, 8), (194, 6)))
    for x in (13, 21):  # stubs of feet
        c.slab(O, [(x - 2, 28), (x + 2, 28), (x + 5, 32), (x - 2, 32)], SKIN, 2, ((x, 28), (x + 2, 32)))
    return c


def siren():
    """Tall and starved, all kelp and pearl; what one sees of her face is one eye and a jaw. She sings into a whorl of shell."""
    c = Zed()
    # a train of kelp over the ground, then the long thin body
    for i, (x, y, l) in enumerate(((10, 30, 9), (13, 32, 12), (17, 33, 13))):
        c.spine(O, [(x + 4, y - 4), (x, y + 3), (x - l * .5, 43 - i % 2), (x - l, 43)], 6, 1.4, KELP, 1 + i % 2, 4)
    c.flesh(O, [([(17, 16), (22, 15), (25, 20), (23, 27), (24, 34), (22, 40), (14, 41), (15, 33), (17, 27), (15, 20)], PALE, 5, 0)], seed=4, size=2.2, base=2.5, grain=.2)
    for y in (19, 21, 23, 25):  # her ribs
        c.stroke(O, [(18, y), (21, y + 1), (24, y)], PALE, 1); c.stroke(O, [(20, y - 1), (23, y - 1)], PALE, 4)
    # a skirt of kelp, bound with pearls
    for i, (x, l) in enumerate(((13, 14), (16, 16), (19, 15), (22, 16), (25, 12))):
        frond(c, O, [(x + 1, 28), (x + (i - 2) * .7, 28 + l * .5), (x + (i - 2) * 1.6 - 1, min(43.4, 28 + l))], 5.4, 1 + i % 2)
    for i in range(6):
        x, y = 14 + i * 2.2, 27.6 + (i % 5 > 0) * .9
        c.px[round(x), round(y)] = (SHELL, 5); c.px[round(x), round(y) + 1] = (SHELL, 3)
    # the head: long, hollow, bent over what she plays
    h = patch(
        "    3344445  ",
        "   233444555 ",
        "   2333344455",
        "   1000VW#044",
        "   1331V04454",
        "    23333444 ",
        "    12330000 ",
        "     1233445 ",
        "      123344 ", ramps=(PALE, BELLY, FIN, BRASS, EYE, BONE))
    c.flesh(O, [(tube((19, 17), (18, 10), 6, 5), PALE, 3, 0)], seed=6, base=2.2)
    c.stamp(h, (14, 3))
    for i, (a, b, d) in enumerate((((17, 2), (11, 12), (7, 27)), ((18, 1), (13, 14), (11, 31)), ((19, 1), (15, 10), (14, 22)), ((21, 1), (19, 6), (17, 15)), ((23, 2), (24.6, 4), (24, 5)))):  # hair like weed, over half of it
        frond(c, O, [a, b, d], 4.6 if i < 3 else 3.4, 1 + i % 2)
    c.spine(O, [(12, 5), (17, 1), (25, 2)], 2.6, 1.4, KELP, 1, 3)
    for x, y in ((15, 1), (19, 0), (23, 0)):  # pearls in it
        c.px[x, y] = (SHELL, 5); c.px[x, y + 1] = (SHELL, 3); c.px[x + 1, y] = (SHELL, 4)
    horn = Zed()  # a whorl of shell, opening ahead
    horn.slab(O, [(26, 11), (31, 8), (38, 4), (44, 4), (46, 10), (43, 16), (36, 16), (30, 14)], SHELL, 3, ((26, 12), (46, 9)))
    for a, b in (((30, 9), (31, 14)), ((34, 7), (36, 16))):
        horn.stroke(O, [a, b], SHELL, 1); horn.stroke(O, [(a[0] + 1, a[1]), (b[0] + 1, b[1])], SHELL, 5)
    horn.slab(O, [(42, 5), (45, 5), (46, 10), (44, 15), (41, 13), (40, 9)], SKIN, 1, ((42, 4), (43, 15)))
    for x, y in ((33, 5), (38, 2)):
        horn.spine(O, [(x, y + 3), (x - .6, y)], 3, 1, SHELL, 4, 5)
    c.stamp(horn)
    c.flesh(O, [(tube((23, 19), (31, 22), 4, 3), PALE, 2.4, 0)], seed=8, base=2.7); c.flesh(O, [(tube((31, 22), (36, 16), 3.4, 3), PALE, 2.4, 0)], seed=9, base=2.9)
    for k in range(3):  # long fingers round it
        c.stroke(O, [(35 + k * 2, 17), (36 + k * 2, 14)], PALE, 4); c.dots(PALE, 2, (35 + k * 2, 18))
    for i, (x, l) in enumerate(((24, 6), (28, 7), (31, 5))):
        c.spine(O, [(x, 20 + i), (x - 1, 21 + i + l)], 2.4, 1.2, KELP, 2 + i % 2, 4)
    return c


# the middle of the body and how far the film stands off it: what is thrown out ahead (trident, hand, claw) goes through
BUBBLE = {"sea_trident": (13, 16, 18, 20), "sea_king": (47, 48, 69, 62), "sea_puffer": (17, 17, 20, 19), "sea_siren": (18, 21, 17, 25), "sea_jelly": (20, 18, 21, 21), "sea_crab": (28, 24, 34, 24)}


def film(rx, ry):
    """The shield of all of them, for any size: a skin of water one pixel thin (two on giants), brightest ahead and above where the
    glint sits, thin behind, gone in places below. Pixels with how strong they are, about (0, 0)."""
    out, big = {}, max(rx, ry) > 34
    for y in range(-ry - 1, ry + 2):
        for x in range(-rx - 1, rx + 2):
            d = math.hypot(x / (rx + .4), y / (ry + .4))
            if d > 1:
                continue
            edge = (1 - d) * min(rx, ry)
            a = math.degrees(math.atan2(y / ry, x / rx))  # 0 ahead, -90 above
            face_ = (math.cos(math.radians(a + 38)) + 1) / 2
            if edge < (2 if big else 1):
                if 60 < a < 150 and core.rnd(int(a / 9), 3) > .62:
                    continue
                out[x, y] = ("d_film", 1 + round(3 * face_), .95 if face_ > .5 else .7)
            elif edge < (5 if big else 2.6) and -72 < a < -8:  # the glint, a second line inside the edge
                out[x, y] = ("d_film", 5 if -52 < a < -22 else 4, .9)
            elif edge < (5 if big else 2.4) and 128 < a < 158:
                out[x, y] = ("d_film", 3, .5)
            else:
                out[x, y] = ("d_film", 3, .07 + .10 * max(0, 1 - edge / (min(rx, ry) * .4)))
    n = max(2, round(min(rx, ry) / 9))  # a spot of light behind the glint
    for i in range(n):
        for j in range(max(1, n // 2)):
            out[round(rx * .28) + i, round(-ry * .74) + j] = ("d_film", 5, .9)
    return out


def in_bubble(k):
    """A picture of one with his shield up, and how far its corner has moved."""
    c = ALL[k]()
    f = {q: v for q, v in c.px.items()}
    cx, cy, rx, ry = BUBBLE[k]
    x0, y0 = min(min(x for x, _ in f) - 1, cx - rx - 1), min(min(y for _, y in f) - 1, cy - ry - 1)
    x1, y1 = max(max(x for x, _ in f) + 2, cx + rx + 2), max(max(y for _, y in f) + 2, cy + ry + 2)
    g = core.Fig()
    g.paint({(x - x0, y - y0): v for (x, y), v in f.items()}, False)
    n = max(x1 - x0, y1 - y0)
    im = g.render(n, 0)
    over = Image.new("RGBA", im.size)
    for (x, y), (ramp, step, a) in film(rx, ry).items():
        if 0 <= x + cx - x0 < n and 0 <= y + cy - y0 < n:
            over.putpixel((x + cx - x0, y + cy - y0), core.rgb(core.RAMPS[ramp][min(5, step)])[:3] + (round(255 * a),))
    im.alpha_composite(over)
    low = max(y for _, y in f) + 1 - y0
    return im.crop((0, 0, x1 - x0, y1 - y0)), y1 - y0 - 1 - low


ALL = {"sea_trident": tideman, "sea_puffer": puffer, "sea_siren": siren, "sea_jelly": jelly, "sea_crab": crab, "sea_king": sea_king}
MADE = {}


def picture(k):
    if k not in MADE:
        if k.endswith("+"):
            MADE[k] = in_bubble(k[:-1])[0]
            return MADE[k]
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
    under = in_bubble(k[:-1])[1] if k.endswith("+") else 0  # so far does the film reach below the feet
    im = im.transpose(Image.FLIP_LEFT_RIGHT) if flip else im
    w = im.crop((0, im.height * 2 // 3, im.width, im.height)).getbbox()
    dark = Image.new("RGBA", c.size)
    ImageDraw.Draw(dark).ellipse((x + w[0] + up / 3, y - 3 + up / 8, x + w[2] - up / 3, y + 2 - up / 8), fill=(8, 10, 10, 120))
    c.alpha_composite(dark)
    c.alpha_composite(im, (x, y - im.height + 1 - up + under))


FLOATS = {"sea_jelly": 9}


LANES = (["guard", "orc_grunt", "sea_trident", "sea_trident+", "sea_puffer", "sea_puffer+", "sea_siren", "sea_siren+", "sea_jelly", "sea_jelly+", "sea_crab", "sea_crab+"],
         ["titan", "orc_warlord", "sea_king", "sea_king+"])
ORCS = [("orc_warlord", 50, 176), ("orc_boar", 74, 236), ("orc_drum", 34, 268), ("orc_shaman", 92, 80), ("orc_spear", 158, 82), ("orc_spear", 138, 262), ("orc_grunt", 212, 104), ("orc_grunt", 228, 132), ("orc_grunt", 220, 162), ("orc_grunt", 236, 192), ("orc_grunt", 222, 222), ("orc_grunt", 210, 252)]
DEEP = [("sea_king", 500, 180), ("sea_crab+", 330, 100), ("sea_crab", 322, 212), ("sea_trident", 316, 130), ("sea_trident+", 324, 160), ("sea_trident", 322, 250), ("sea_puffer+", 422, 96), ("sea_puffer", 412, 264), ("sea_jelly", 420, 136), ("sea_jelly+", 420, 216), ("sea_siren", 480, 256), ("sea_siren+", 560, 262)]


def board(path):
    lanes = []
    for names, h in zip(LANES, (62, 146)):
        w = sum(picture(k).width + 8 for k in names) + 8
        a, x = flat(w, h, (592 - w // 2, 345)), 8
        for k in names:
            stand(a, k, x, h - 11, False, FLOATS.get(k.strip("+"), 0)); x += picture(k).width + 8
        lanes.append(a.resize((a.width * 4, a.height * 4), 0))
    b = flat(692, 282, (246, 330))
    for k, x, y in sorted(ORCS + DEEP, key=lambda q: q[2]):
        stand(b, k, x, y, k.strip("+") in ALL, FLOATS.get(k.strip("+"), 0))
    lanes.append(b.resize((b.width * 2, b.height * 2), 0))
    out = Image.new("RGBA", (max(max(i.width for i in lanes[:2]), 0), sum(i.height + 8 for i in lanes) - 8), (30, 32, 32, 255))
    y = 0
    for i in lanes:
        out.paste(i, (0, y)); y += i.height + 8
    out.convert("RGB").save(path, optimize=True)


if __name__ == "__main__":
    if len(sys.argv) == 2:
        board(sys.argv[1])
        sys.exit()
    row(sys.argv[2].split(","), int(sys.argv[3])).save(sys.argv[1])
