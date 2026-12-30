"""The orcs of the forest, stills at the size they have in the game (docs/images/orcs.png): one face for all of them. A low skull
that runs flat into a heavy brow, a small yellow eye deep under it, a pug nose, a long ear swept back, an underjaw that stands
out past the lip with one tusk, red paint across the cheek. Not in build.py yet.

python -I tools/pixel/rich/orcs.py out.png                    the board
python -I tools/pixel/rich/orcs.py out.png guard,orc_grunt 16     a row of them, so many times their size
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw
import core
from core import keyed
from zombie_brush import Place, Sheet, Zed, back, fill, line, part, ragged, scaled, smooth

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
    for i, (u, v) in enumerate(((27, 20), (30, 18), (33, 21), (36, 19), (28, 24), (34, 25), (7, 22), (10, 21), (8, 26), (19, 18), (23, 18), (13, 24), (31, 28))):
        c.tuft(X, (u, v), 130, 5.4, 3.4, BOAR, 2 + i % 3, .08, 1)
    for i, (u, v) in enumerate(((20, 34), (23, 35), (26, 35), (17, 34), (44, 35), (47, 35))):  # a shaggy belly and chin
        c.tuft(X, (u, v), 104, 5, 3.4, HAIR, 2 + i % 2, .1)
    # old claw marks over the flank, a strap round the belly with its ring, his master's red on the haunch
    for k in range(3):
        c.stroke(X, [(18.4 + k * 2.6, 22.6), (17 + k * 2.6, 29)], BOAR, 0); c.stroke(X, [(19.6 + k * 2.6, 22.6), (18.2 + k * 2.6, 29)], "o_snout", 4)
    c.slab(X, [(25, 14), (28, 14), (27.6, 25), (25, 36), (22, 36), (24.6, 25)], HIDE, 3, ((26.4, 14), (23.6, 36)))
    for v in (18, 30):
        c.dots(HIDE, 5, X((26, v)))
    x, y = (round(v) for v in X((25, 25)))
    c.lay({(x + a, y + b): (IRON, k) for a, b, k in ((0, -1, 5), (1, -1, 4), (-1, 0, 4), (2, 0, 3), (-1, 1, 3), (2, 1, 2), (0, 2, 3), (1, 2, 2))}, 9)
    for pts in ([(7, 23), (9, 22.6), (8, 30), (6.4, 30)], [(11, 23), (13, 23), (12, 30), (10.4, 30)], [(6, 25.4), (14, 25), (14, 27), (6, 27.4)]):
        for q in fill([X(t) for t in pts]):
            if c.px.get(q, (0, 0))[1] > 0:
                c.px[q] = (PAINT, max(1, min(3, c.px[q][1])))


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
    X = scaled(O, .82)
    for i in range(11):
        k = i / 10
        u, v = -11 + 20 * k, -5 - 9 * math.sin(math.pi * (.28 + .5 * k))
        bristle(c, X, (u, v), 180 + 78 * k + (i % 3 - 1) * 5, (12 + 5 * math.sin(math.pi * k)) * (1 if i % 2 else .8), 6.4, 2 + i % 2, .5 + .1 * (i % 2))
    orc_head(c, X)
    # folds over the brow and behind the jaw, a white scar through both, warts: skin that has been used
    c.crack(X, (4, -12), (9, -12.6), (13, -11)); c.crack(X, (0, -10), (-3, -6), (-3, -2)); c.crack(X, (-1, 1), (1, 5), (0, 9))
    c.crack(X, (-6, 1), (-4, 4), (-5, 7)); c.crack(X, (13, 9), (17, 10), (20, 9))
    for p in ((-7, -7), (-4, -10), (1, 3), (12, 12), (17, 12.4), (-7, -2)):
        x, y = (round(v) for v in X(p))
        c.dots(SKIN, 5, (x, y)); c.dots(SKIN, 1, (x + 1, y), (x, y + 1))
    c.stroke(X, [(-1, -8), (2, -3), (1.4, .4)], "skin", 3); c.stroke(X, [(-.6, -5), (3, -6)], "skin", 2)
    c.rows_of_letters(X, (-21, -8), [" 45 ", "4  2", "3  1", " 21 "], IRON)
    c.plate(X, [(4, 8), (9, 7.6), (10, 15), (5, 15)], 3, ((8, 7), (6, 15)), 0, 2, ((6, 10), (7, 13)), IRON)


def great_axe(c, X):
    """Upright in its own place: the head round (0, -30), the edge ahead, its foot at (0, 60)."""
    D = lambda ramp, k, *q: c.dots(ramp, k, *[X(p) for p in q])
    c.slab(X, [(-2, -40), (2, -40), (2, 54), (-2, 54)], HIDE, 3, ((0, -40), (0, 54)))
    for v in range(-10, 50, 4):
        c.stroke(X, [(-2, v), (2, v + 2)], HIDE, 1)
    c.slab(X, [(-3, 50), (3, 50), (2.6, 57), (0, 61), (-2.6, 57)], IRON, 3)
    c.slab(X, [(1, -36), (8, -37), (12, -50), (20, -46), (25, -37), (26, -27), (23, -17), (17, -10), (12, -12), (9, -23), (1, -24)], IRON, 2, ((4, -38), (16, -10)))
    c.slab(X, [(-1, -36), (-9, -35), (-17, -29), (-9, -27), (-1, -24)], IRON, 3, ((-1, -30), (-17, -29)))
    edge = fill([X(p) for p in ((14, -48), (20, -46), (25, -37), (26, -27), (23, -17), (17, -10), (14, -11.4), (18.6, -18), (21, -27), (20, -36))])
    own = back(X)
    rim = lambda u: 14.6 + 11 * math.sqrt(max(0, 1 - ((u + 28.6) / 21) ** 2))
    for q in edge:
        if c.px.get(q, (0, 0))[1] > 0:
            u, v = own(*q)
            c.px[q] = (IRON, 5 if u > rim(v) - 1.4 else 4 if u > rim(v) - 3.4 else 3)
    for v, d in ((-40, 2.6), (-32, 4), (-20, 3)):  # notches
        for q in fill([X(p) for p in ((27, v - 1.4), (27, v + 1.6), (rim(v) - d, v))], 3):
            c.px.pop(q, None)
    c.crack(X, (11, -34), (14, -30), (13, -26), (16, -23)); c.crack(X, (12, -44), (15, -40)); c.crack(X, (12, -18), (15, -15))
    for p in ((7, -32), (10, -29), (9, -26), (14, -19), (16, -34), (-6, -31)):
        x, y = (round(v) for v in X(p))
        c.change({(x, y), (x + 1, y)}, 1); c.change({(x, y + 1)}, -1)
    for q in fill([X(p) for p in ((8, -28), (13, -24), (18, -16), (15, -13), (11, -20))]):
        if c.px.get(q, (IRON, 0)) in ((IRON, 1), (IRON, 2), (IRON, 3)) and core.rnd(q[0] // 2, q[1] // 2, 3) > .35:
            c.px[q] = (PAINT, 2)
    c.slab(X, [(-4, -38), (4, -38), (4, -22), (-4, -22)], IRON, 3, ((0, -38), (0, -22)))
    D(IRON, 5, (-2, -35), (2, -35), (-2, -25), (2, -25))
    for v in (-20, -17, -14):  # raw hide holds it on
        c.slab(X, [(-3, v), (3, v - 1), (3, v + 1.6), (-3, v + 2.6)], FUR, 3 + (v == -17))
    for k, (u, v) in enumerate(((-3, -14), (-5, -13))):
        c.tuft(X, (u, v), 40 + 20 * k, 11 - 2 * k, 3.4, PAINT, 3 - k, .2)


@part
def grasp(c, deg):
    """A fist round a haft that runs through 0, turned by `deg`: the back of the hand, four fingers across, the thumb."""
    X = Place((0, 0), deg)
    c.slab(X, [(-9, -8), (0, -9), (4, -6), (4, 7), (-1, 9), (-9, 6)], SKIN, 3, ((-3, -9), (-5, 9)))
    for i in range(4):
        v = -8 + i * 4
        c.slab(X, [(-1, v), (5, v), (7, v + 1.6), (6, v + 4), (-1, v + 4)], SKIN, 4 - (i > 1) - (i > 2))
    for i in range(4):
        c.dots(BONE, 4, X((6, -6 + i * 4)))
        c.slab(X, [(-6, -7.4 + i * 3.8), (-2.4, -7.6 + i * 3.8), (-2.4, -4.8 + i * 3.8), (-6, -4.6 + i * 3.8)], IRON, 3 - (i > 1))


def lord_boot(c, X, i):
    """A foot in wrapped hide with an iron toe; the sole at 0."""
    c.slab(X, [(-9, -7), (5, -8), (12, -4), (14, 0), (-9, 0)], HIDE, 3, ((-9, -3), (12, -3)))
    c.slab(X, [(5, -7), (12, -5), (16, -1), (16, 0), (6, 0)], IRON, 3, ((5, -3), (16, -2)))
    c.dots(IRON, 5, X((9, -4))); c.dots(IRON, 1, X((10, -3)))
    c.stroke(X, [(-9, 0), (15, 0)], HIDE, 1)
    for u in (-6, -2, 2):
        c.stroke(X, [(u, -7), (u + 3, -2)], FUR, 4)
    for k, u in enumerate((-8, -4.6, -1, 2.6, 5.6)):
        c.tuft(X, (u, -13), 98 - 4 * k, 7, 5, FUR, 3 + k % 2, .1)


def tube(a, b, wa, wb, bulge=1.12):
    """The outline of a limb from a to b."""
    d = math.dist(a, b)
    ux, uy = (b[0] - a[0]) / d, (b[1] - a[1]) / d
    at = lambda t, w: (a[0] + ux * d * t - uy * w / 2, a[1] + uy * d * t + ux * w / 2)
    m = (wa + wb) / 2 * bulge
    return [at(-.08, wa * .7), at(.15, wa), at(.5, m), at(.9, wb), at(1.06, wb * .7), at(1.06, -wb * .7), at(.9, -wb), at(.5, -m), at(.15, -wa), at(-.08, -wa * .7)]


@part
def far_leg(c):
    """Set down far ahead, the knee bent over the foot: his weight is on it."""
    c.flesh(O, [(tube((78, 76), (79, 93), 15, 11), SKIN, 7, 0)], seed=31)
    c.crack(O, (72, 86), (75, 88), (74, 91))
    c.flesh(O, [(tube((52, 63), (78, 73), 21, 16), HIDE, 9, 0)], seed=41, base=2.4)
    c.stitch(O, [(60, 62), (65, 68), (63, 76)], FUR)
    lord_boot(c, Place((79, 100)), 0)
    c.slab(O, [(75, 67), (83, 65), (90, 71), (89, 80), (81, 84), (74, 77)], BONE, 3, ((81, 65), (81, 84)))  # the kneecap of an ox
    c.crack(O, (84, 66), (82, 71), (85, 75)); c.stroke(O, [(74, 76), (81, 79), (90, 76)], HIDE, 3); c.stroke(O, [(74, 77), (81, 80), (90, 77)], HIDE, 1)
    for u, v in ((83, 72), (79, 77), (86, 74)):
        c.change({(u, v), (u + 1, v)}, 1); c.change({(u + 1, v + 1), (u + 2, v + 1)}, -1)


@part
def near_leg(c):
    """Behind him, pushing off from the toes."""
    c.flesh(O, [(tube((30, 80), (19, 92), 15, 10), SKIN, 7, 0)], seed=30)
    lord_boot(c, lambda p: Place((32, 100), 20)((p[0] - 14, p[1])), 1)
    c.flesh(O, [(tube((41, 64), (30, 80), 24, 16), SKIN, 10, 0)], seed=44, base=2.4)
    for k in range(4):  # raw hide wound round the knee with a rope
        c.slab(O, [(21 - k * .8, 73 + k * 2.6), (39 - k * 1.4, 79.4 + k * 2.6), (38.6 - k * 1.4, 82.4 + k * 2.6), (20.6 - k * .8, 76 + k * 2.6)], (HIDE, FUR)[k % 2], 3 - (k == 3))
    c.crack(O, (36, 68), (34, 71), (37, 74)); c.dots(SKIN, 5, (43, 72)); c.dots(SKIN, 1, (44, 72), (43, 73))


@part
def lord_trunk(c):
    c.flesh(O, [
        ([(28, 76), (24, 62), (28, 46), (38, 28), (54, 20), (72, 24), (82, 36), (84, 48), (80, 58), (76, 70), (62, 80), (40, 80)], SKIN, 17, 0),
        ([(58, 38), (70, 32), (82, 38), (84, 48), (76, 56), (60, 52)], SKIN, 8, 7),
        ([(44, 60), (58, 53), (74, 55), (82, 63), (78, 75), (64, 80), (48, 77)], SKIN, 11, 7),
    ], seed=3, grain=.32)
    # the belly: folds, an old wound sewn with gut, paint worn through where it creases
    c.crack(O, (58, 57), (66, 55), (75, 57)); c.crack(O, (60, 74), (68, 76), (76, 72)); c.crack(O, (54, 60), (56, 66), (54, 72))
    c.dots(SKIN, 0, (77, 65), (78, 65), (77, 66)); c.dots(SKIN, 1, (77, 64), (76, 66)); c.dots(SKIN, 4, (78, 67))
    for k, (u, v, l) in enumerate(((61, 60, 13), (66, 58, 15), (71, 58, 13))):
        for q in fill([(u, v), (u + 3, v - .4), (u + 4, v + l * .7), (u + 2.6, v + l), (u + .8, v + l * .7)]):
            if c.px[q][1] > 1 and core.rnd(q[0], q[1], 9) > .12:
                c.px[q] = (PAINT, max(1, c.px[q][1] - (k == 0)))
    c.stitch(O, [(47, 66), (53, 63), (58, 66)], FUR, 3, 1.4)
    for p in ((60, 63), (75, 61), (70, 74), (79, 60), (63, 77), (56, 58)):
        c.dots(SKIN, 5, p); c.dots(SKIN, 1, (p[0] + 1, p[1]), (p[0], p[1] + 1))
    # over the breast: a strap of raw hide, and the tusks of three who led before him
    c.slab(O, [(50, 34), (57, 29), (84, 50), (82, 57)], HIDE, 3, ((54, 31), (83, 54)))
    c.stitch(O, [(56, 34), (66, 42), (78, 51)], FUR, 4, 1.4)
    for u, v, l in ((62, 42, 9), (69, 47, 11), (76, 52, 9)):
        c.spine(O, [(u, v), (u + 1.4, v + l * .5), (u + 4.6, v + l)], 4, 1.2, BONE, 3, 4)
        c.dots(FUR, 4, (u - 1, v - 1), (u, v - 1), (u + 1, v - 1)); c.dots(FUR, 2, (u - 1, v), (u + 1, v))


@part
def lord_kilt(c):
    """What hangs from his belt lags behind the step."""
    for i, (u, w, l, d, r) in enumerate(((71, 11, 14, -2, FUR), (50, 11, 18, -4, FUR), (62, 13, 19, -4, HIDE))):
        c.slab(O, ragged([(u - w / 2, 76), (u + w / 2, 75), (u + w / 2 + d * .6, 76 + l * .7), (u + d, 77 + l), (u - w / 2 + d * .8, 75 + l * .8)], .8, 3, i), r, 2, ((u + 1, 75), (u + d, 77 + l)))
        for k in range(5 if r == FUR else 0):
            c.tuft(O, (u - w / 2 + 1 + k * w / 5, 77 + (k % 2) * 5), 108 - k, 9, 4.4, r, 3 + (k + i) % 2, .08, 1)
    c.slab(O, ragged([(53, 78), (60, 78), (58, 88), (50, 97), (49, 91), (46, 92), (50, 85)], .6, 3, 5), PAINT, 2, ((57, 78), (49, 96)))
    c.slab(O, [(29, 71), (46, 78), (62, 79), (78, 71), (79, 77), (63, 85), (45, 84), (28, 77)], HIDE, 3, ((28, 75), (79, 75)))
    for u, v in ((36, 77), (42, 79.4), (74, 77)):
        c.dots(IRON, 5, (u, v)); c.dots(IRON, 0, (u + 1, v + 1))
    c.plate(O, [(64, 77), (73, 73), (77, 77), (75, 84), (67, 87), (63, 83)], 3, ((69, 73), (70, 87)), 0, 2, ((66, 79), (73, 76), (68, 84), (74, 82)), IRON)


@part
def mantle(c):
    """The skin of something large over the hump: tufts like shingles."""
    c.pelt(O, [(22, 66), (22, 50), (28, 34), (38, 20), (52, 12), (66, 13), (76, 20), (76, 32), (64, 36), (52, 44), (44, 56), (36, 72), (24, 74)], FUR,
           lambda u, v: 130 - (u - 28) * .8, lambda u, v: .3 + (58 - v) / 58 + (u - 40) / 200, (1, 4), l=10, w=5.8, gap=5.2, seed=6)
    for k in range(5):
        c.tuft(O, (24 + k * 3, 68 + (k % 2) * 3), 122 - 4 * k, 11, 6, FUR, 2 + k % 2, .06)
    for k in range(7):
        c.tuft(O, (70 - k * 4.4, 14 + abs(k - 2.4) * .9), 176 - 3 * k, 10, 6, FUR, 3 + k % 2, .1)


@part
def near_arm(c):
    """Shoulder (50, 38), elbow (36, 60), wrist (53, 76): dented iron, a band of raw hide, bare muscle, rope, a bracer of bone."""
    c.flesh(O, [(tube((49, 40), (37, 59), 24, 17), SKIN, 10, 0),
                ([(38, 42), (48, 42), (50, 52), (42, 60), (32, 58), (32, 48)], SKIN, 6, 3)], seed=21)
    c.crack(O, (45, 50), (43, 55), (46, 58)); c.crack(O, (35, 50), (38, 52)); c.stitch(O, [(39, 47), (44, 53)], BONE, 2.6, 1.4)
    c.flesh(O, [(tube((36, 60), (53, 76), 17, 13), SKIN, 8, 0)], seed=23)
    c.crack(O, (33, 61), (37, 64), (35, 67))
    X = Place((36, 60), math.degrees(math.atan2(16, 17)))
    c.slab(X, [(5, -8.6), (18, -7.4), (18, 7), (6, 9)], HIDE, 2, ((5, 0), (18, 0)))
    for k in range(3):  # split bones, bound on
        c.spine(X, [(4, -6 + k * 6), (11, -6.6 + k * 6), (18.6, -5 + k * 5)], 4.2, 2.6, BONE, 3 - (k > 1), 3)
    for u in (7, 14.6):
        c.stroke(X, [(u, -9), (u + .6, 8.6)], FUR, 2); c.stroke(X, [(u + 1, -9), (u + 1.6, 8.4)], FUR, 4)
    # raw hide in scales under the iron
    for k in range(4):
        u, v = 30 + k * 8, 47 + (0, 2.4, 1.6, -2)[k]
        c.slab(O, [(u - 1, v - 9), (u + 9, v - 9), (u + 9, v), (u + 4, v + 4.6), (u, v)], HIDE, 3 - (k == 0), ((u + 4, v - 9), (u + 4, v + 4)))
        c.dots(FUR, 5, (u + 4, v)); c.dots(HIDE, 1, (u + 4, v + 1))
    c.plate(O, [(28, 41), (30, 31), (38, 23), (50, 20), (60, 25), (64, 35), (59, 42), (52, 40), (47, 45), (40, 42), (33, 45)], 3, ((47, 19), (42, 46)), 0, 3, (), IRON)
    c.slab(O, [(28, 41), (31, 38), (42, 39), (56, 37), (63, 34), (63, 37), (59, 42), (52, 40), (47, 45), (40, 42), (33, 45)], IRON, 2, ((42, 38), (42, 46)), 1)
    c.stroke(O, [(33, 28), (39, 23), (50, 20), (58, 24)], IRON, 5)
    for u, v in ((32, 41), (39, 40), (48, 41), (57, 38)):
        c.dots(IRON, 5, (u, v)); c.dots(IRON, 0, (u + 1, v + 1))
    for u, v, w in ((42, 26, 3), (56, 28, 2), (47, 34, 3), (54, 35, 2), (36, 32, 2), (50, 24, 1)):  # dents: dark above, a light lip below
        c.change({(u + k, v) for k in range(w + 1)} | {(u + k, v + 1) for k in range(w)}, -1)
        c.change({(u + k, v + 2) for k in range(w)}, 1)
    c.stroke(O, [(46, 20), (45, 29), (47, 37)], IRON, 1); c.stroke(O, [(47, 21), (46, 29), (48, 37)], IRON, 4)  # where two sheets were beaten together
    for v in (24, 29, 34):
        c.dots(IRON, 5, (44, v))
    c.crack(O, (54, 22), (52, 26), (55, 29)); c.crack(O, (39, 34), (42, 37))
    for pts in ([(35, 26), (39, 24), (35, 38), (32, 39)],):
        for q in fill(pts):
            if c.px[q][1] > 0 and core.rnd(q[0], q[1], 5) > .2:
                c.px[q] = (PAINT, max(1, c.px[q][1] - 1))


@part
def far_arm(c):
    c.flesh(O, [(tube((74, 42), (82, 58), 14, 12), SKIN, 7, 0)], seed=51)
    c.flesh(O, [(tube((82, 58), (97, 60), 14, 11), SKIN, 7, 2)], seed=52)
    c.crack(O, (80, 50), (83, 53)); c.stitch(O, [(77, 47), (80, 55)], BONE, 2.6, 1.4)
    for k in range(4):
        c.slab(O, [(84 + k * 2.6, 51), (87 + k * 2.6, 51), (87.4 + k * 2.6, 66), (84.4 + k * 2.6, 66)], (FUR, HIDE)[k % 2], 4 - (k == 3))


HAFT, HAND, UP = 68, (97, 60), -9


def warlord():
    """In his stride, his weight on the foot ahead, the axe in both hands and about to come down."""
    c, up = Zed(), Zed()
    c.stamp(far_leg().dimmer())
    c.stamp(near_leg())
    up.stamp(far_arm().dimmer())
    up.stamp(lord_trunk())
    up.stamp(lord_kilt())
    up.stamp(mantle())
    X = Place(HAND, HAFT)
    axe = Zed()
    great_axe(axe, X)
    up.stamp(axe)
    up.stamp(grasp(HAFT - 78), HAND)
    up.stamp(lord_head(), (83, 34))
    up.stamp(near_arm())
    up.stamp(grasp(HAFT - 60), X((0, 42)))
    c.stamp(up, (0, UP))
    return c


# --- the board --------------------------------------------------------------------------------------------

ALL = {"orc_grunt": grunt, "orc_spear": spear_thrower, "orc_shaman": shaman, "orc_drum": war_drum, "orc_boar": boar_rider, "orc_warlord": warlord}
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
             ("orc_drum", 380, 70), ("orc_boar", 236, 92), ("orc_spear", 340, 98), ("orc_grunt", 206, 122), ("orc_grunt", 246, 134), ("orc_spear", 318, 132), ("orc_shaman", 366, 120),
             ("orc_warlord", 400, 192), ("orc_grunt", 216, 160), ("orc_spear", 336, 168), ("orc_grunt", 208, 194), ("orc_boar", 250, 194), ("orc_grunt", 222, 226), ("orc_shaman", 350, 214),
             ("orc_spear", 316, 232), ("orc_boar", 256, 254), ("orc_grunt", 208, 256), ("orc_drum", 392, 250))
    for k, x, y in sorted(crowd, key=lambda q: q[2]):
        stand(b, k, x, y, k in ALL)
    out = Image.new("RGBA", (W, a.height * 4 + 8 + b.height * 2), (30, 26, 22, 255))
    out.paste(a.resize((a.width * 4, a.height * 4), 0), (0, 0))
    top_ = a.height * 4 + 8
    out.paste(b.resize((b.width * 2, b.height * 2), 0), (0, top_))
    left = b.width * 2 + 8
    ImageDraw.Draw(out).rectangle((left, top_, W, out.height), fill=(150, 140, 120, 255))
    shapes = [sk.picture(f(), (124, 34, 24, 255) if f in (sk.WARLORDS[0], sk.GRUNTS[1]) else (24, 18, 16, 255)) for f in sk.WARLORDS + sk.GRUNTS]  # the chosen in red
    for part_, y in ((shapes[:4], top_ + 236), (shapes[4:8], top_ + 476), (shapes[8:], top_ + 530)):
        x = left + 8
        for i, im in enumerate(part_):
            j = im.resize((im.width * 2, im.height * 2), 0)
            if len(part_) == 5:  # the grunts, one over the other
                out.alpha_composite(j, (x + i * 86, y - j.height)); continue
            out.alpha_composite(j, (x, y - j.height)); x += j.width + 10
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
