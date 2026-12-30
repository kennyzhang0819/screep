"""The orcs of the forest, stills at the size they have in the game (docs/images/orcs.png): one face for all of them. A low skull
that runs flat into a heavy brow, a small yellow eye deep under it, a pug nose, a long ear swept back, an underjaw that stands
out past the lip with one tusk, red paint across the cheek. Not in build.py yet.

python -I tools/pixel/rich/orcs.py out.png                    the board
python -I tools/pixel/rich/orcs.py out.png guard,grunt 16     a row of them, so many times their size
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw
import core
from core import keyed
from zombie_brush import Place, Sheet, Zed, fill, line, part, ragged, scaled, smooth

core.RAMPS.update({
    "o_skin": ["#1b1712", "#453c26", "#736840", "#a39658", "#cdbe7e", "#f2e4b0"],
    "o_iron": ["#0f0d10", "#252326", "#3e3b3e", "#5f5c5d", "#94908b", "#dcd8ca"],
    "o_hide": ["#1f110d", "#432518", "#6c3e25", "#96613a", "#bf8d5a", "#e6c28e"],
    "o_hair": ["#0b090f", "#1c1921", "#312c36", "#4d4651", "#756c76", "#aca3a7"],
    "o_paint": ["#28090b", "#5e1414", "#9c241c", "#d0412c", "#ee7752", "#ffc6a0"],
    "o_fur": ["#1b1412", "#45362d", "#6f5c4c", "#9a8570", "#c5b196", "#ecdfc4"],
    "o_boar": ["#17100f", "#362624", "#5a4340", "#80645c", "#ab8d80", "#d9c0ae"],
    "o_snout": ["#1f1211", "#4d302d", "#7d5149", "#a87468", "#cf9f8d", "#efcdb9"],
    "o_wood": ["#1a1110", "#3b2620", "#604030", "#875f43", "#b0875c", "#dcb988"],
    "o_drum": ["#33201a", "#70513c", "#a88560", "#d6b88a", "#f0deb4", "#fff6dc"],
    "o_grey": ["#25211f", "#5c5651", "#8b837a", "#b8b0a3", "#dfd8c9", "#fbf6e8"],
    "o_eye": ["#4a2a08", "#8a5a10", "#d09a20", "#f6cf3c", "#fff08a", "#fffbdc"],
})
SKIN, IRON, HIDE, HAIR, PAINT, FUR, EYE, BONE, BOAR, WOOD_, DRUM = "o_skin", "o_iron", "o_hide", "o_hair", "o_paint", "o_fur", "o_eye", "bone", "o_boar", "o_wood", "o_drum"


KEYS = ("012345", "ABCDEF", "GHIJKL", "MNOPQR", "STUVWX", "abcdef")


def patch(*rows, ramps):
    """Pixels in letters, six to a ramp from its line to its glint; # is ink."""
    keys = {ch: (r, i) for r, b in zip(ramps, KEYS) for i, ch in enumerate(b)}
    s = Zed()
    s.px = {(i, j): core.INK if ch == "#" else keys[ch] for j, row in enumerate(rows) for i, ch in enumerate(row) if ch not in " ."}
    return s


def still(c):
    """The finished picture with its outline, cut to size."""
    f = core.Fig()
    f.paint(dict(c.px), False)
    x0, y0 = min(x for x, _ in c.px) - 1, min(y for _, y in c.px) - 1
    f.shift(-x0, -y0)
    n = max(max(x for x, _ in f.px), max(y for _, y in f.px)) + 3
    im = f.render(n, 0)
    return im.crop(im.getbbox())


# --- the small ones, pixel by pixel. The ground is row 25 ----------------------------------------------

O = Place()


def face(*hair, own=(), mine=IRON):
    """The family's head, 15 by 12, the same for every small orc; `hair` is laid over its first rows (A hair, G paint, M iron or `mine`,
    S bone, a hide), `own` over its last."""
    c = patch(
        "      223444   ",
        "    12233444443",
        "3321 1200000000",
        " 23321 2PQ#0345",
        "  2332 2JJ33455",
        "   12 122JI3X34",
        "     1220JI0X00",
        "      1223J3V44",
        "      112233445",
        "        12233  ", ramps=(SKIN, HAIR, PAINT, EYE, BONE))
    c.px.update({(x, y - 2): v for (x, y), v in patch(*hair, ramps=(SKIN, HAIR, PAINT, mine, BONE, HIDE)).px.items()})
    c.px.update({(x, y + 10 - len(own)): v for (x, y), v in patch(*own, ramps=(SKIN, HAIR, PAINT, IRON, BONE, HIDE)).px.items()})
    return c


def grunt():
    c = Zed()
    c.stamp(patch(" 122  ", " BCC  ", "BCCDD ", "BBCDDE", ramps=(SKIN, HIDE)), (13, 20))  # far foot
    c.stamp(patch(" 2233  ", " 12233 ", " BCCD  ", "BCCDDE ", "BBCCDDE", ramps=(SKIN, HIDE)), (5, 19))
    c.stamp(patch(  # a hide vest, an iron belt, a kilt of fur
        "  CCDDDD   ",
        " BCCDDDEE  ",
        " BCDDDDEE3 ",
        " BCCDDDDE34",
        " BBCCDDDD33",
        " BBCCCDDD2 ",
        " HHIIJIILJ ",
        " NOPOPPOPQ ",
        " NOPNPOPNPO",
        "  N  O N P ", ramps=(SKIN, HIDE, IRON, FUR)), (4, 11))
    c.stamp(face(" C CDE   ", "CDCDDEDJ ", " CD  BCI ", "2C       "), (6, 2))
    c.stamp(patch(  # the cleaver
        "       CDE  ",
        "      CDDEF ",
        "      C#DDEF",
        "     BCDDDEF",
        "     BCDDEF ",
        "    BCCDDEF ",
        "    BCDDEF  ",
        "   BCCDDF   ",
        "   BBCDE    ",
        "   IJ       ",
        "  IJ        ",
        " HI         ",
        " I          ", ramps=(SKIN, IRON, HIDE)), (17, 4))
    c.stamp(patch(  # the near arm, an iron cap on its shoulder, a bracer of hide
        " CDEE          ",
        "CDDEEF         ",
        "BCCDDE      344",
        "BBBCCD  IJ 2333",
        " 12233 HIJJ2344",
        " 1122332HIJJ122",
        "  1112222HH    ", ramps=(SKIN, IRON, HIDE)), (3, 11))
    return c


def spear_thrower():
    """Lean and bare, his arm drawn back over his shoulder, the spear over his head."""
    c = Zed()
    c.stamp(patch("  233 ", "   233", "   123", "  1223", "  2333", ramps=(SKIN,)), (15, 24))  # far leg, set ahead
    c.stamp(patch("  2233", " 1223 ", " 123  ", "1233  ", "1223  ", "22333 ", ramps=(SKIN,)), (5, 23))
    c.stamp(patch("  2333  ", "    2334", "     234", ramps=(SKIN,)), (16, 17))  # the far arm points the way
    c.stamp(patch(  # bare ribs, a strap, a kilt
        "   2334444 ",
        "  22CD34445",
        "  122CD3445",
        "   122CD344",
        "   112CD33 ",
        "   HIJIIJJ ",
        "  BCDCDDCDE",
        "  BCDCBDCDD",
        "  B D  C CB", ramps=(SKIN, HIDE, PAINT)), (5, 15))
    c.stamp(face("  ", "        333  ", " H   HHIIIJJKKJ ", " IH IH       "), (6, 6))
    # the spear: a shaft, a leaf of iron, a red rag
    for x in range(-3, 27):
        c.px[x, 4 - (x + 3) // 10] = (HIDE, 4 if x % 5 else 2)
    c.stamp(patch("  CCD   ", "CCDDEEF ", "BBCDDEEF", "  BCC   ", ramps=(SKIN, IRON)), (26, -1))
    c.stamp(patch("KJ", "JI", "J ", "IH", " I", ramps=(SKIN, HIDE, PAINT)), (23, 2))
    c.stamp(patch(  # the near arm, bent back
        " 3344",
        " 2334",
        " 223 ",
        " CDD ",
        " BCD ",
        " 223 ",
        " 2233  ",
        "  22333",
        "  122334",
        "   12233", ramps=(SKIN, FUR)), (0, 4))
    return c


def shaman():
    """Old, grey and bent, with a pot of embers on his crook."""
    c = Zed()
    c.stamp(patch(" 1223", "12233", ramps=(SKIN,)), (15, 24))
    # the crook, and what hangs from it
    for y in range(3, 26):
        c.px[24, y] = (HIDE, 3 if y % 4 else 1); c.px[25, y] = (HIDE, 4 if y % 4 else 2)
    c.stamp(patch("   CDDE  ", "  CDBBDE ", " CD   CDE", " CD    CD", " D      C", ramps=(SKIN, HIDE)), (23, -1))
    c.px[31, 4] = c.px[31, 5] = (FUR, 4)
    c.stamp(patch(
        "  CDDE  ",
        " CNOPQD ",
        "BCOQRPDE",
        "BCNPPODE",
        "BBCDDDDE",
        " BBCCDD ", ramps=(SKIN, IRON, HIDE, "fire")), (28, 6))
    c.stamp(patch(  # a cope of fur over hides, down to the ground
        "     DDEE    ",
        "   DDEEEEE   ",
        "  CDDEEEEFE  ",
        " CCDDDEEEEE  ",
        " CCDDDDEEEE  ",
        "BCCCDDDDDDD  ",
        "BC CDDC DDC  ",
        "BGGCGGCGGCHI ",
        "BHHHIIIHIIIJ ",
        "BHHIIIJHIIJJ ",
        " HHIIIJHIIJJJ",
        " MMOOMOONNOO ",
        " HHIIIJHIIJJJ",
        " H HI IJ HJ J", ramps=(SKIN, FUR, HIDE, PAINT)), (3, 12))
    c.stamp(face("     PQQR      ", "   OPPQQRR     ", "  OPPO  PO     ", " NOP           ", "NOP            ",
                 mine="o_grey"), (5, 6))
    c.stamp(patch("DE", "CD", "DE", "CD", "HI", "DE", "CD", " C", ramps=(SKIN, "o_grey", PAINT)), (4, 12))  # a plait, tied in red
    for x, y in ((7, 17), (9, 18), (11, 18)):  # teeth on a string
        c.px[x, y] = (BONE, 4); c.px[x, y + 1] = (BONE, 3); c.px[x + 1, y] = (BONE, 0)
    c.stamp(patch("  2334    344", " 122334 22334", "  12333333234", "    122222 12", ramps=(SKIN,)), (12, 19))
    c.stamp(patch(" CDEEFF", "CCDDEEF", " CDDEF ", " CDDE  ", "  CDE  ", "  HI   ", "  DE   ", "   D   ", ramps=(SKIN, "o_grey", PAINT)), (12, 16))  # the beard
    return c


def boar(c, X):
    """A wedge of black bristles that ends in a snout. Drawn 58 long, put in place and made smaller by `X`."""
    D = lambda ramp, k, *q: c.dots(ramp, k, *[X(p) for p in q])
    far = Zed()
    for x, y in ((15, 32), (35, 32)):
        far.slab(X, [(x - 5, y - 5), (x + 4, y - 5), (x + 2, y + 3), (x + 3, y + 9), (x - 2, y + 9), (x - 1, y + 4)], BOAR, 2)
        far.slab(X, [(x - 2, y + 7), (x + 3, y + 7), (x + 4, y + 10), (x - 2, y + 10)], HAIR, 3)
    c.stamp(far.dimmer())
    D(HAIR, 3, (0, 29), (0, 30), (-1, 31)); c.stroke(X, [(3, 22), (0, 24), (0, 28)], BOAR, 3)
    c.flesh(X, [
        ([(4, 30), (3, 22), (8, 16), (18, 14), (30, 11), (38, 14), (41, 24), (36, 34), (22, 35), (9, 35)], BOAR, 11, 0),
        ([(4, 32), (3, 23), (9, 17), (16, 20), (18, 29), (12, 38), (5, 38)], BOAR, 7, 4),
        ([(25, 32), (24, 21), (31, 15), (38, 21), (38, 32), (33, 40), (28, 40)], BOAR, 7, 4),
    ], seed=9, size=2.2, grain=.3)
    for x, y in ((7, 35), (30, 36)):
        c.slab(X, [(x - 4, y - 1), (x + 5, y - 2), (x + 2, y + 3), (x + 3.4, y + 6), (x - 2, y + 6), (x - 2, y + 3)], BOAR, 3, ((x, y - 3), (x + 1, y + 6)), 0)
        c.slab(X, [(x - 2, y + 5), (x + 3, y + 5), (x + 4.4, y + 8), (x - 2, y + 8)], HAIR, 3)
    c.flesh(X, [  # the head: low, a long wedge
        ([(33, 16), (40, 14), (47, 19), (53, 23), (58, 25), (59, 29), (57, 32), (51, 34), (42, 35), (34, 32)], BOAR, 7, 0),
        ([(40, 28), (50, 29), (56, 31), (53, 35), (44, 36), (38, 33)], BOAR, 3, 2),
    ], seed=5, size=2, base=2.9, grain=.3)
    c.slab(X, [(55, 23.6), (59, 24.4), (60.6, 27), (59.4, 30.4), (56, 31.6), (54, 28)], "o_snout", 3, ((56, 24), (57, 32)), 1)
    D("o_snout", 0, (59, 28))
    c.stroke(X, [(44, 32), (50, 32), (55, 32.4)], BOAR, 0)
    c.slab(X, [(38, 15), (45, 16), (53, 21), (55, 25), (49, 24), (41, 21)], IRON, 3, ((43, 16), (53, 24)))  # iron over the brow
    D(IRON, 5, (43, 18), (51, 22.6)); D(PAINT, 3, (47, 18.5), (47, 20), (46, 21)); D(PAINT, 2, (48.4, 20))
    x, y = (round(v) for v in X((45, 25)))
    for i, j, k in ((0, 0, 4), (1, 0, 5), (0, 1, 3)):
        c.px[x + i, y + j] = (EYE, k)
    c.px[x + 2, y] = c.px[x + 1, y + 1] = core.INK
    c.spine(X, [(47, 34), (51.4, 31), (52, 25.6)], 3.6, 1.2, BONE, 3, 5)
    c.slab(X, [(37, 17), (31, 9), (39, 11), (42, 17)], BOAR, 3, ((40, 17), (32, 10)))  # the ear
    for i, (u, v, d, l) in enumerate(((24, 14, 206, 8), (27, 13, 216, 10), (30, 12.6, 226, 11), (33, 13, 238, 11), (36, 14, 250, 9))):
        c.tuft(X, (u, v), d, l, 5, HAIR, 3 + i % 2, .1)
    for i, (u, v) in enumerate(((27, 20), (30, 18), (33, 21), (36, 19), (28, 24), (34, 25), (7, 22), (10, 21), (8, 26), (19, 19), (21, 23))):
        c.tuft(X, (u, v), 130, 5, 3, BOAR, 2 + i % 3, .08, 1)


def boar_rider():
    c = Zed()
    k = .87
    boar(c, lambda p: (p[0] * k + 3, p[1] * k + 5.6))
    c.stamp(patch(  # a saddle of fur
        "  DDEEEEFF  ",
        " CDDEDEEDEF ",
        " CCDEDDEDEE ",
        "  C DC DC D ", ramps=(SKIN, FUR)), (13, 13))
    # the mace, swung back
    for i in range(12):
        c.px[6 - i // 2, 5 - i] = (HIDE, 2 + i % 2); c.px[7 - i // 2, 5 - i] = (HIDE, 4 - i % 2)
    c.stamp(patch(
        "    F     ",
        " F  E  E  ",
        "  CDDEE   ",
        "  CDDDEE  ",
        "EDCCDDDEEF",
        "  BCCDDE  ",
        "  BBCCDD  ",
        " D  C  E  ",
        "    C     ", ramps=(SKIN, IRON)), (-4, -14))
    c.stamp(patch(
        "  CDDEE   ",
        " CDDEEEE  ",
        " CDDDEE34 ",
        " BCDDDE344",
        " BCCDDD334",
        "  BCCDD33 ",
        "  HIIJJJK ", ramps=(SKIN, HIDE, IRON)), (12, 5))
    c.stamp(patch(  # the near leg along the flank
        "  2334  ",
        " 223344 ",
        " 1223344",
        "  122334",
        "    1233",
        "    CCDD",
        "    BCDD",
        "    BCDDE ",
        "    BBCDDE", ramps=(SKIN, HIDE)), (14, 12))
    c.stamp(face("    OPPQQ      ", "   OPPPQQQR    ", "   NOOPPPQQQ   ", "    HHHIIIJJJ  "), (14, -3))
    c.spine(O, [(20, -5), (17, -9), (18, -13)], 4, 1, BONE, 3, 5)
    # reins, and the far fist that holds them
    c.stroke(O, [(28, 13), (33, 18), (42, 28)], FUR, 4)
    c.stamp(patch("334 ", "2334", "1233", ramps=(SKIN,)), (25, 10))
    c.stamp(patch(  # the near arm up and back, a fist round the haft
        "334    ",
        "2334   ",
        "1223   ",
        " 2233  ",
        " 1223CDE",
        "  12CDDEE",
        "   1BCDD ", ramps=(SKIN, IRON)), (4, 1))
    return c


def war_drum():
    """A drum taken from somebody's hall, on a cart; its drummer rides with it."""
    c = Zed()
    wheel(c, 14, 38, 7, 1); wheel(c, 47, 38, 7, 1)
    c.slab(O, [(0, 31), (56, 31), (58, 36), (2, 36)], WOOD_, 2, None)
    for x in (12, 26, 41):
        c.stroke(O, [(x, 31), (x, 36)], WOOD_, 0)
    c.slab(O, [(0, 30), (56, 30), (57, 32), (0, 32)], WOOD_, 4)
    c.spine(O, [(56, 34), (62, 33), (67, 28)], 5, 1, BONE, 3, 5)  # a tusk for a prow
    c.slab(O, [(53, 30), (59, 31), (59, 37), (53, 37)], IRON, 3); c.dots(IRON, 5, (55, 32), (57, 35))
    # the drum: staves, two irons, a skin laced over its rim
    x = Place((40, 30))
    c.turned(x, [(-19, 13), (-12, 15), (-5, 14), (0, 11)], WOOD_, (), (1, 2, 2, 3, 4, 4, 3, 2))
    for u in (-10, -5, .6, 6, 11):
        c.stroke(x, [(u, -18), (u * 1.1, -11), (u * 1.04, -5), (u * .8, -1)], WOOD_, 1)
    c.turned(x, [(-5.4, 14.4), (-2.6, 12.8)], IRON, (), (1, 2, 3, 3, 4, 5, 3, 2))
    for u in (-10, -3, 4, 10):
        c.dots(IRON, 5, x((u, -4))); c.dots(IRON, 0, x((u + 1, -3)))
    for q in fill([x(p) for p in ((-3, -13), (2, -13.6), (7, -11), (5, -7), (0, -6.6), (-4, -9))]):  # painted: a red fist mark
        if c.px[q][1] > 1 and core.rnd(q[0], q[1], 8) > .12:
            c.px[q] = (PAINT, c.px[q][1])
    for u in (-12, -7, -2, 3, 8):
        c.stroke(x, [(u, -17), (u + 2, -6), (u + 4.4, -17)], DRUM, 3)
    c.turned(x, [(-22, 14), (-18, 14.6)], DRUM, (), (1, 2, 2, 3, 3, 4, 3, 2))
    for i, u in enumerate((-13, -8, -3, 2, 7, 11)):
        c.slab(x, [(u - 1, -18.4), (u + 3.4, -18.4), (u + 2, -15.4 - i % 2)], DRUM, 2 + (i > 1), None, 2)
    c.lay({q: (DRUM, 3 if q[0] < 34 or q[1] > 8.4 else 5 if (q[0] - 45) ** 2 / 20 + (q[1] - 7) ** 2 < 1.4 else 4) for q in fill(smooth([x(p) for p in ((-14, -22), (-8, -25), (0, -26), (8, -25), (14, -22), (8, -19.6), (0, -19), (-8, -19.6))], 5))}, 9)
    wheel(c, 12, 38, 8, 0); wheel(c, 44, 38, 8, 0)
    # the drummer
    d = Zed()
    d.stamp(patch("1223 ", "  233", "   33", ramps=(SKIN,)), (17, 14))
    club(d, (21, 17), (31, 4))
    d.stamp(patch(" 2233 233 ", " 1223 1233", " BCD  BCD ", "BCCDDBCCDD", ramps=(SKIN, HIDE)), (5, 26))
    d.stamp(patch(
        "  2334444  ",
        " 22333444E ",
        " 122333DE45",
        " 1223CD3444",
        " 122CD33444",
        "  1CD23344 ",
        "  HIIJIJJK ",
        " NOPOPPOPQ ",
        " NOPNPOPNP ",
        "  N O N P  ", ramps=(SKIN, HIDE, HIDE, FUR)), (4, 16))
    d.stamp(face("  HI JJ KJ     ", "   HIJJKJJKJ   ", "    HIIJJJK    "), (6, 7))
    d.stamp(patch(" 344", "2334", "1223", ramps=(SKIN,)), (19, 17))
    club(d, (3, 5), (10, -7))
    d.stamp(patch(
        "344   ",
        "2334  ",
        "1223  ",
        " DEE  ",
        " CDE  ",
        " 2233 ",
        " 12233",
        "  12233 ",
        "   12333", ramps=(SKIN, FUR)), (0, 4))
    c.stamp(d, (0, 0))
    return c


def club(c, a, b):
    """A thigh bone with its end wrapped in hide."""
    c.spine(O, [a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), b], 2.2, 2.2, BONE, 3, 4)
    x, y = b
    c.stamp(patch(" DDE ", "CDDEE", "CCDDE", "BCCDD", " BCC ", ramps=(SKIN, HIDE)), (x - 2, y - 2))


def wheel(c, x, y, r, far):
    """Planks held by two irons, with a rim beaten round them."""
    out = Zed()
    for v in range(-r, r + 1):
        for u in range(-r, r + 1):
            d = math.hypot(u, v)
            if d <= r + .3:
                if d > r - 1.6:
                    out.px[x + u, y + v] = (IRON, 4 if v < -r * .5 else 3 if v < r * .4 else 2)
                elif d > r - 2.7:
                    out.px[x + u, y + v] = (WOOD_, 0)
                else:
                    out.px[x + u, y + v] = (WOOD_, 1 if (u + 40) % 4 == 0 else 4 if v < -1 else 3)
    out.slab(O, [(x - r + 3, y - 1), (x + r - 3, y - 1), (x + r - 3, y + 1), (x - r + 3, y + 1)], IRON, 3, None, 1)
    out.slab(O, [(x - 2, y - 2), (x + 2, y - 2), (x + 2, y + 2), (x - 2, y + 2)], IRON, 4)
    c.stamp(out.dimmer().dimmer() if far else out)


# --- the Warlord. The ground is row 100 ----------------------------------------------------------------

O = Place()


def bristle(c, X, p, deg, l, w, step=2, red=.55, bend=.14):
    """A stiff lock of black hair, dyed red from `red` of its length on."""
    t = Sheet()
    t.tuft(X, p, deg, l, w, HAIR, step, bend)
    o = X(p)
    for q, (_, k) in t.px.items():
        if math.dist(q, o) > l * red:
            t.px[q] = (PAINT, max(1, k))
    c.lay(t.px, 9)


def orc_head(c, X, paint=True):
    """The family's face, large, the neck at 0: thirty pixels from the nape to the jaw."""
    c.slab(X, [(-1, -5), (-9, -12), (-25, -16), (-20, -9.6), (-21, -6), (-13, -3), (-5, 3)], SKIN, 3, ((0, -2), (-24, -15)))  # the ear
    c.slab(X, [(-4, -4), (-10, -9), (-18, -12), (-14, -6), (-6, -1)], SKIN, 1, None, 0)
    c.flesh(X, [([(-6, 3), (6, 5), (15, 5), (22, 4), (25, 7), (23.6, 12), (16, 15.4), (5, 14.6), (-5, 9)], SKIN, 7, 0),
                ([(12, 6), (20, 5), (24.6, 7), (22, 12.6), (15, 13)], SKIN, 4, 3)], base=2.5, seed=4, size=2.4)  # underjaw
    c.flesh(X, [
        ([(-9, 5), (-12, -4), (-9, -11), (-2, -14), (6, -14), (13, -12), (15, -7), (15, 1), (13, 5), (4, 7), (-4, 7)], SKIN, 8, 0),
        ([(-2, -3), (4, -3.4), (8, 0), (7, 5), (0, 6), (-5, 3)], SKIN, 4, 2.4),
        ([(8, 1), (18, 1), (20, 3.6), (15, 5.4), (8, 5.4)], SKIN, 2.4, 2),
        ([(-1, -12), (8, -14.4), (16, -12.6), (20, -9), (18.6, -6.4), (10, -7), (2, -8)], SKIN, 3.4, 4.4),  # the brow, one ledge over the eye
    ], base=2.7, seed=2, size=2.4)
    c.slab(X, [(13, -5), (17, -5.4), (20, -2.6), (22.4, -1.4), (22, 1.6), (18, 2.6), (13, 1.4)], SKIN, 3, ((13, -2), (22, -1)))  # a pug's nose, tipped up
    c.dots(SKIN, 0, X((20, 1)), X((19, 1))); c.dots(SKIN, 1, X((16, 1)), X((15, 0)), X((15, -1))); c.dots(SKIN, 5, X((20, -2)), X((21, -1)))
    c.stroke(X, [(3, 7), (8, 5.4), (15, 6), (21, 4.4)], SKIN, 0)
    c.stroke(X, [(3, -6.6), (9, -5.4), (17.6, -5.4)], SKIN, 0)
    c.stroke(X, [(9, 3), (12, 2)], SKIN, 1)
    if paint:
        for pts in ([(3, 0), (6.4, 0), (6, 5), (3.6, 9)], [(8.6, 0), (11.4, 0), (11, 3.6), (9, 4)], [(4.6, -14), (8, -14.4), (8, -6.6), (5, -6.6)]):
            for q in fill([X(p) for p in pts]):
                if c.px.get(q, (0, 0))[1] > 0:
                    c.px[q] = (PAINT, max(1, min(4, c.px[q][1])))
    x, y = (round(v) for v in X((8, -5)))
    for i, j, k in ((1, 0, 3), (2, 0, 4), (3, 0, 4), (0, 1, 3), (1, 1, 4), (2, 1, 4), (3, 1, 5), (1, 2, 2), (2, 2, 3), (3, 2, 3)):
        c.px[x + i, y + j] = (EYE, k)
    for i, j in ((3, 1), (4, 0), (4, 1), (4, 2), (3, 2), (5, 0), (5, 1)):
        c.px[x + i, y + j] = core.INK
    for i, j in ((-1, 1), (0, 0), (0, 2), (1, 3), (2, 3), (3, 3), (4, 3)):
        c.px[x + i, y + j] = (SKIN, 1)
    c.spine(X, [(19.4, 9.4), (21.6, 6), (22, 1.6)], 5, 1.6, BONE, 3, 5)


@part
def lord_head(c):
    for i in range(12):
        k = i / 11
        a = Place((0, 0), -96 * (1 - k))
        u, v = -10 + 20 * k, -6 - 8 * math.sin(math.pi * (.28 + .5 * k))
        bristle(c, O, (u, v), 186 + 88 * k + (i % 3 - 1) * 5, (13 + 6 * math.sin(math.pi * k)) * (1 if i % 2 else .8), 6, 2 + i % 2, .5 + .1 * (i % 2))
    orc_head(c, O)
    # an iron ring in the ear, a scar over the skull, a strap nailed to the jaw
    c.rows_of_letters(O, (-20, -7), [" 45 ", "4  2", "3  1", " 21 "], IRON)
    c.crack(O, (-5, -9), (-3, -5), (-4, -2))
    c.plate(O, [(4, 8), (9, 7.6), (10, 15), (5, 15)], 3, ((8, 7), (6, 15)), 0, 2, ((6, 10), (7, 13)), IRON)


@part
def great_axe(c):
    """The haft at 0, upright; its foot at 54, the head round -40."""
    c.slab(O, [(-2, -52), (2, -52), (2, 54), (-2, 54)], HIDE, 3, ((0, -52), (0, 54)))
    for v in range(-20, 50, 3):
        c.dots(HIDE, 1, (-2, v), (-1, v + 1), (0, v + 1), (1, v + 2))
    for v in (-6, 22):
        c.slab(O, [(-3, v), (3, v), (3, v + 5), (-3, v + 5)], IRON, 3); c.dots(IRON, 5, (1, v + 1))
    c.slab(O, [(-3, 49), (3, 49), (2, 55), (0, 58), (-2, 55)], IRON, 2)
    blade = [(1, -46), (8, -47), (12, -60), (20, -56), (25, -47), (26, -37), (23, -27), (17, -20), (12, -22), (9, -33), (1, -34)]
    c.slab(O, blade, IRON, 2, ((4, -48), (16, -20)))
    c.slab(O, [(-1, -46), (-9, -45), (-17, -39), (-9, -37), (-1, -34)], IRON, 3, ((-1, -40), (-17, -39)))
    edge = fill([(20, -57), (25, -48), (26, -37), (23, -27), (17, -20), (16, -22), (20, -30), (21.6, -38), (20.4, -47), (15, -57)])
    for q in edge:
        if c.px.get(q, (0, 0))[1] > 0:
            c.px[q] = (IRON, 5 if (q[0] + 1, q[1]) not in edge else 4 if (q[0] - 1, q[1]) in edge else 1)
    for y0, d in ((-49, 3), (-42, 2), (-31, 4)):  # notches
        x0 = max(x for x, y in edge if y == y0)
        for i in range(d):
            c.px.pop((x0 - i, y0), None)
        c.dots(IRON, 0, (x0 - d, y0)); c.px.pop((x0, y0 + 1), None)
    c.crack(O, (11, -44), (14, -40), (13, -36), (16, -33)); c.crack(O, (12, -54), (15, -50))
    for q in ((7, -42), (10, -39), (9, -36), (14, -28), (16, -44), (-6, -41), (17, -51)):
        c.change({q, (q[0] + 1, q[1])}, 1); c.change({(q[0], q[1] + 1)}, -1)
    for q in fill([(8, -38), (13, -34), (17, -26), (14, -23), (11, -30)]):
        if c.px.get(q, (0, 0))[1] in (1, 2) and core.rnd(q[0] // 2, q[1] // 2, 3) > .4:
            c.px[q] = (PAINT, 2)
    c.slab(O, [(-4, -48), (4, -48), (4, -32), (-4, -32)], IRON, 3, ((0, -48), (0, -32)))
    c.dots(IRON, 5, (-2, -45), (2, -45), (-2, -35), (2, -35)); c.dots(IRON, 0, (-1, -44), (3, -44), (-1, -34), (3, -34))
    for v in (-31, -28, -25):
        c.slab(O, [(-3, v), (3, v - 1), (3, v + 1.6), (-3, v + 2.6)], FUR, 3)


@part
def knuckles(c, near):
    """A fist, seen from outside, the wrist at 0 and to the left; four fingers curled, the thumb over them."""
    c.slab(O, [(-7, -6), (3, -8), (8, -5), (9, 4), (5, 9), (-4, 9), (-8, 4)], SKIN, 2)
    for i in range(4):
        v = -7 + i * 4
        c.slab(O, [(0, v), (7, v), (9, v + 1.6), (8, v + 4), (0, v + 4)], SKIN, 4 - (i > 1) - (i > 2))
        c.dots(BONE, 4, (8, v + 2))
    c.slab(O, [(-6, -6), (0, -8), (4, -5), (3, -2), (-3, -1)], SKIN, 4)


@part
def boot(c, i):
    """A foot in wrapped hide with an iron toe, its sole at 0."""
    c.slab(O, [(-8, -11), (5, -11), (7, -6), (-9, -5)], FUR, 2)
    c.slab(O, [(-9, -7), (5, -8), (12, -4), (14, 0), (-9, 0)], HIDE, 3 - i, ((-9, -3), (12, -3)))
    c.slab(O, [(5, -7), (12, -5), (16, -1), (16, 0), (6, 0)], IRON, 3 - i, ((5, -3), (16, -2)))
    c.dots(IRON, 5, (9, -4)); c.dots(IRON, 1, (10, -3))
    c.stroke(O, [(-9, 0), (15, 0)], HIDE, 1)
    for u in (-6, -2, 2):
        c.stroke(O, [(u, -7), (u + 3, -2)], FUR, 4 - i)
    for k, u in enumerate((-8, -4.6, -1, 2.6, 5.6)):
        c.tuft(O, (u, -13), 98 - 4 * k, 7, 5, FUR, 3 - i + k % 2, .1)


def lord_leg(c, hip, knee, x, i):
    out = Zed()
    a = (x, 90)
    out.flesh(O, [([(knee[0] - 7, knee[1] - 5), (knee[0] + 6, knee[1] - 5), (a[0] + 6, a[1] - 2), (a[0] + 5, a[1] + 2), (a[0] - 6, a[1] + 2), (a[0] - 7, a[1] - 5)], SKIN, 7, 0)], seed=30 + i)
    out.flesh(O, [([(hip[0] - 11, hip[1] - 4), (hip[0] + 9, hip[1] - 6), (knee[0] + 9, knee[1] - 2), (knee[0] + 6, knee[1] + 6), (knee[0] - 6, knee[1] + 6), (knee[0] - 10, knee[1] - 4)], HIDE, 10, 0)], seed=40 + i, base=2.3)
    out.stitch(O, [(hip[0] - 2, hip[1]), (knee[0], knee[1] - 3)], FUR)
    out.stamp(boot(i), (x, 100))
    kx, ky = knee
    out.plate(O, [(kx - 3, ky - 5), (kx + 5, ky - 6), (kx + 10, ky), (kx + 7, ky + 8), (kx - 1, ky + 8), (kx - 5, ky + 1)], 3, ((kx + 2, ky - 6), (kx + 3, ky + 8)), 0, 1, ((kx + 1, ky - 3), (kx + 5, ky + 4)), IRON)
    c.stamp(out.dimmer() if i else out)


@part
def lord_trunk(c):
    c.flesh(O, [
        ([(26, 72), (18, 56), (17, 40), (24, 26), (38, 17), (54, 18), (64, 28), (67, 40), (64, 52), (64, 64), (54, 76), (36, 76)], SKIN, 17, 0),
        ([(44, 32), (56, 28), (67, 34), (68, 44), (60, 50), (46, 47)], SKIN, 8, 7),
        ([(34, 54), (48, 49), (62, 51), (68, 60), (64, 71), (50, 76), (36, 72)], SKIN, 11, 6),
    ], seed=3, grain=.32)
    c.crack(O, (52, 38), (56, 41), (60, 41)); c.crack(O, (55, 35), (58, 38))
    c.crack(O, (48, 66), (54, 68), (61, 66)); c.dots(SKIN, 0, (62, 58), (63, 58)); c.dots(SKIN, 1, (62, 57), (62, 59)); c.dots(SKIN, 4, (63, 60))
    c.stitch(O, [(41, 45), (45, 52), (44, 60)], FUR, 3, 1.8)
    for u, v in ((52, 45), (57, 47), (49, 58), (60, 64), (66, 55), (52, 70), (64, 36), (58, 31)):  # warts
        c.dots(SKIN, 4, (u, v)); c.dots(SKIN, 1, (u + 1, v), (u, v + 1))
    # paint: a hand's three stripes over the belly
    for k in range(3):
        for q in fill([(47 + k * 5, 53 - k * .6), (50 + k * 5, 53 - k), (51 + k * 5, 63 - k), (49 + k * 5, 65 - k)]):
            if c.px[q][1] > 0:
                c.px[q] = (PAINT, max(1, c.px[q][1] - 1))
    # a strap of hide across the breast, holding the mantle
    c.slab(O, [(42, 24), (48, 22), (66, 46), (66, 53)], HIDE, 3, ((45, 23), (66, 49)))
    for u, v in ((49, 29), (55, 37), (61, 45)):
        c.dots(IRON, 5, (u, v)); c.dots(IRON, 3, (u + 1, v), (u, v + 1)); c.dots(IRON, 1, (u + 1, v + 1))


@part
def kilt(c):
    for i, (u, w, l, r) in enumerate(((27, 11, 17, FUR), (58, 11, 16, HIDE), (36, 11, 20, HIDE), (49, 12, 17, FUR))):
        c.slab(O, ragged([(u - w / 2, 70), (u + w / 2, 70), (u + w / 2 + 1, 70 + l * .7), (u + 1, 71 + l), (u - w / 2, 70 + l * .8)], .8, 3, i), r, 2, ((u + 1, 70), (u, 71 + l)))
        for k in range(5):
            c.tuft(O, (u - w / 2 + 1 + k * w / 5, 72 + (k % 2) * 5), 94 - k, 8, 4, r, 2 + (k + i) % 2, .08, 1) if r == FUR else None
    c.slab(O, ragged([(41, 72), (48, 72), (49, 84), (46, 92), (44, 86), (41, 88)], .6, 3, 5), PAINT, 2, ((45, 72), (45, 92)))
    c.slab(O, [(22, 67), (44, 72), (66, 67), (66, 73), (44, 78), (23, 74)], HIDE, 2, ((22, 70), (66, 70)))
    c.slab(O, [(22, 67), (44, 72), (66, 67), (66, 69), (44, 74), (22, 69)], HIDE, 3, None, 0)
    c.plate(O, [(54, 68), (64, 65), (68, 69), (66, 77), (57, 80), (53, 75)], 3, ((59, 66), (60, 80)), 0, 2, ((56, 71), (64, 68), (58, 77), (64, 75)), IRON)
    c.rows_of_letters(O, (43, 71), ["  3444  ", " 344455 ", "23444455", "2300 454", "2300 344", " 233 34 ", "  2323  ", "  1212  "], BONE)
    c.dots(BONE, 0, (46, 74), (47, 74), (46, 75), (47, 75))


@part
def mantle(c):
    """The skin of something large, over the shoulders and down the back: tufts like shingles."""
    c.pelt(O, [(12, 80), (9, 62), (9, 46), (14, 31), (24, 19), (38, 11), (52, 10), (62, 16), (63, 27), (52, 31), (44, 36), (36, 50), (30, 66), (24, 78)], FUR,
           lambda u, v: 128 - (u - 14) * .9 if v < 40 else 100, lambda u, v: .3 + (56 - v) / 58 + (u - 30) / 200, (1, 4), l=10, w=5.8, gap=5.2, seed=6)
    for k in range(6):
        c.tuft(O, (12 + k * 3, 76 + (k % 2) * 2), 104 - 3 * k, 11, 6, FUR, 2 + k % 2, .06)


def lord_arm(c):
    """The near arm: a shoulder of iron, a rope round the muscle, a bracer, iron over the knuckles."""
    c.flesh(O, [([(16, 36), (32, 34), (33, 46), (27, 56), (20, 62), (8, 60), (7, 48)], SKIN, 9, 0),
                ([(8, 48), (18, 42), (25, 48), (21, 57), (11, 59)], SKIN, 6, 4)], seed=21)
    c.crack(O, (24, 50), (22, 54), (24, 57))
    c.flesh(O, [([(6, 54), (20, 53), (25, 61), (23, 74), (10, 75), (4, 65)], SKIN, 8, 0)], seed=23)
    for k in range(3):
        c.slab(O, [(6, 53.6 + k * 2.2), (23, 50 + k * 2.2), (24, 52 + k * 2.2), (6, 55.6 + k * 2.2)], FUR, 4 - (k == 2))
    c.plate(O, [(4, 61), (13, 58), (24, 59), (26, 66), (24, 73), (10, 75), (5, 69)], 3, ((14, 58), (16, 75)), 0, 4, ((7, 64), (22, 62), (10, 72), (22, 71)), IRON)
    c.stroke(O, [(5, 67), (14, 65), (25, 65)], IRON, 1)
    for q in ((9, 62), (18, 61), (12, 69), (19, 68), (16, 72)):
        c.change({q, (q[0] + 1, q[1])}, 1); c.change({(q[0], q[1] + 1)}, -1)
    c.spine(O, [(7, 68), (2, 67), (-1, 63)], 5, 1, IRON, 3, 5)
    c.plate(O, [(9, 42), (22, 45), (38, 40), (37, 48), (30, 52), (20, 53), (9, 50)], 2, ((22, 44), (20, 53)), 0, 5, (), IRON)
    c.plate(O, [(8, 41), (10, 30), (18, 22), (30, 19), (40, 24), (43, 34), (38, 42), (31, 41), (28, 46), (22, 43), (14, 46)], 3, ((26, 18), (22, 46)), 0, 3, (), IRON)
    c.slab(O, [(8, 41), (11, 38), (22, 40), (36, 37), (42, 34), (42, 37), (38, 42), (31, 41), (28, 46), (22, 43), (14, 46)], IRON, 2, ((22, 38), (22, 46)), 1)
    # a second plate, riveted over the crown of the first
    c.plate(O, [(14, 27), (19, 20), (30, 16), (39, 20), (41, 26), (34, 25), (26, 27), (20, 31)], 3, ((29, 16), (24, 31)), 0, 6, ((18, 26), (27, 23), (36, 22)), IRON)
    c.stroke(O, [(18, 21), (30, 17), (38, 20)], IRON, 5)
    for u, v in ((12, 42), (17, 42), (27, 42), (35, 39), (12, 48), (32, 48)):
        c.dots(IRON, 5, (u, v)); c.dots(IRON, 0, (u + 1, v + 1))
    for q in ((13, 34), (29, 30), (34, 28), (28, 35), (37, 32), (33, 36), (12, 38), (24, 49), (16, 49)):  # beaten by hand
        c.change({q, (q[0] + 1, q[1]), (q[0], q[1] - 1)}, 1); c.change({(q[0] + 1, q[1] + 1), (q[0] + 2, q[1] + 1)}, -1)
    c.crack(O, (34, 22), (32, 26), (35, 30), (33, 33))
    for pts in ([(15, 31), (19, 29.6), (17, 38), (14, 39)], [(22, 28), (25.6, 27), (23, 37), (20, 38)]):  # his mark, two strokes of red
        for q in fill(pts):
            if c.px[q][1] > 0 and core.rnd(q[0], q[1], 5) > .1:
                c.px[q] = (PAINT, max(1, c.px[q][1] - 1))
    h = Zed()  # the fist hangs, its fingers ahead and down
    h.slab(O, [(7, 73), (23, 72), (26, 79), (24, 86), (10, 87), (4, 80)], SKIN, 2)
    for k, u in enumerate((6, 10.4, 14.8, 19.2)):
        h.slab(O, [(u, 79), (u + 4.4, 78.6), (u + 4.8, 85), (u + 3.6, 88.6), (u + .6, 88.6), (u - .4, 84)], SKIN, 2 + (k > 0) + (k > 2))
        h.slab(O, [(u, 76), (u + 4.4, 75.4), (u + 4.6, 80), (u + .2, 81)], IRON, 2 + (k > 0) + (k > 2))
    h.slab(O, [(21, 74), (26, 76), (29, 82), (27, 87), (24, 86), (23, 81)], SKIN, 4, ((25, 74), (26, 88)))
    c.stamp(h)


def warlord():
    c = Zed()
    far = Zed()
    far.flesh(O, [([(56, 32), (66, 32), (80, 44), (78, 54), (70, 54), (58, 46)], SKIN, 7, 0)], seed=51)
    far.flesh(O, [([(70, 46), (78, 42), (92, 39), (95, 48), (82, 56), (73, 56)], SKIN, 7, 2)], seed=52)
    far.plate(O, [(78, 42), (89, 38.6), (92, 49), (82, 54)], 2, ((84, 40), (87, 52)), 0, 4, ((81, 44), (88, 47)), IRON)
    c.stamp(far.dimmer())
    c.stamp(great_axe(), (100, 43))
    c.stamp(knuckles(0), (97, 44))
    lord_leg(c, (56, 68), (70, 78), 70, 1)
    lord_leg(c, (34, 68), (27, 79), 21, 0)
    c.stamp(lord_trunk())
    c.stamp(kilt())
    c.stamp(mantle())
    c.stamp(lord_head(), (69, 26))
    arm = Zed()
    lord_arm(arm)
    c.stamp(arm, (9, 0))
    return c


# --- the board --------------------------------------------------------------------------------------------

ALL = {"grunt": grunt, "spear_thrower": spear_thrower, "shaman": shaman, "boar_rider": boar_rider, "war_drum": war_drum, "warlord": warlord}
MADE = {}


def picture(k):
    """An orc, or a unit of the game by its name."""
    if k not in MADE:
        im = still(ALL[k]()) if k in ALL else Image.open(os.path.join(core.OUT, k + ".png")).convert("RGBA")
        MADE[k] = im.crop(im.getbbox())
    return MADE[k]


def floor(w, h, at):
    im = Image.open(os.path.join(core.OUT, "maps", "arena_grove.png")).convert("RGBA")
    return im.crop((at[0], at[1], at[0] + w, at[1] + h))


def stand(c, k, x, y, flip=False):
    """Puts a unit on the ground, its left at x, with a shadow."""
    im = picture(k)
    im = im.transpose(Image.FLIP_LEFT_RIGHT) if flip else im
    w = im.crop((0, im.height * 2 // 3, im.width, im.height)).getbbox()
    dark = Image.new("RGBA", c.size)
    ImageDraw.Draw(dark).ellipse((x + w[0], y - 3, x + w[2], y + 2), fill=(12, 10, 8, 110))
    c.alpha_composite(dark)
    c.alpha_composite(im, (x, y - im.height + 1))


def board(path):
    import orc_sketches as sk
    top = ["guard", "wolf", "titan"] + list(ALL)
    w = sum(picture(k).width + 9 for k in top) + 9
    a = floor(w, 134, (322, 281)); x = 9
    for k in top:
        stand(a, k, x, 125); x += picture(k).width + 9
    W = w * 4
    b = floor(620, 270, (290, 290))
    crowd = (("titan", 40, 150), ("titan", 20, 246), ("guard", 146, 118), ("guard", 158, 142), ("wolf", 170, 166), ("guard", 140, 196), ("raider", 152, 226), ("wolf", 176, 212), ("guard", 168, 250),
             ("war_drum", 380, 70), ("boar_rider", 236, 92), ("spear_thrower", 340, 98), ("grunt", 206, 122), ("grunt", 246, 134), ("spear_thrower", 318, 132), ("shaman", 366, 120),
             ("warlord", 400, 192), ("grunt", 216, 160), ("spear_thrower", 336, 168), ("grunt", 208, 194), ("boar_rider", 250, 194), ("grunt", 222, 226), ("shaman", 350, 214),
             ("spear_thrower", 316, 232), ("boar_rider", 256, 254), ("grunt", 208, 256), ("war_drum", 392, 250))
    for k, x, y in sorted(crowd, key=lambda q: q[2]):
        stand(b, k, x, y, k in ALL)
    out = Image.new("RGBA", (W, a.height * 4 + 8 + b.height * 2), (30, 26, 22, 255))
    out.paste(a.resize((a.width * 4, a.height * 4), 0), (0, 0))
    top_ = a.height * 4 + 8
    out.paste(b.resize((b.width * 2, b.height * 2), 0), (0, top_))
    left = b.width * 2 + 8
    ImageDraw.Draw(out).rectangle((left, top_, W, out.height), fill=(150, 140, 120, 255))
    shapes = [sk.picture(f(), (124, 34, 24, 255) if f in (sk.WARLORDS[0], sk.GRUNTS[1]) else (24, 18, 16, 255)) for f in sk.WARLORDS + sk.GRUNTS]  # the chosen in red
    for part_, y in ((shapes[:4], top_ + 236), (shapes[4:7], top_ + 492), (shapes[7:], top_ + 530)):
        x = left + 14 if len(part_) < 5 else W - 270
        for i, im in enumerate(part_):
            j = im.resize((im.width * 2, im.height * 2), 0)
            if len(part_) == 5:  # the grunts, one over the other
                out.alpha_composite(j, (x + (i % 3) * 86, y - j.height - 60 * (1 - i // 3))); continue
            out.alpha_composite(j, (x, y - j.height)); x += j.width + 24
    out.convert("RGB").save(path, optimize=True)


def row(names, z):
    ims = [picture(k) for k in names]
    c, x = Image.new("RGBA", (sum(i.width + 4 for i in ims) + 4, max(i.height for i in ims) + 4), (61, 54, 41, 255)), 4
    for i in ims:
        c.alpha_composite(i, (x, c.height - 2 - i.height)); x += i.width + 4
    return c.resize((c.width * z, c.height * z), 0)


if __name__ == "__main__":
    if len(sys.argv) > 2:
        row(sys.argv[2].split(","), int(sys.argv[3])).save(sys.argv[1])
    else:
        board(sys.argv[1])
