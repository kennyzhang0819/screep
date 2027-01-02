"""The orcs of the forest, drawn at the size they have in the game (docs/images/orcs.png), and all they do: one face for all of them. A low skull
that runs flat into a heavy brow, a small yellow eye deep under it, a pug nose, a long ear swept back, an underjaw that stands
out past the lip with one tusk, red paint across the cheek.
Every part is drawn once and only moved or turned; the first frame of `idle` is the still the owner approved, to the pixel.

python -I tools/pixel/rich/orcs.py out.png                    the board
python -I tools/pixel/rich/orcs.py out.png guard,orc_grunt 16     a row of them, so many times their size
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw
import beasts
import core
from core import keyed
from zombie_brush import Place, Sheet, Zed, back, figure, fill, line, part, ragged, scaled, smooth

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


def swung(c, pivot, deg):
    """A part turned about `pivot`, pixel by pixel, so that it keeps its size and colours."""
    if not deg:
        return c
    a = math.radians(deg)
    ca, sa, out = math.cos(a), math.sin(a), Zed()
    todo = {(round(pivot[0] + (x - pivot[0]) * ca - (y - pivot[1]) * sa) + i, round(pivot[1] + (x - pivot[0]) * sa + (y - pivot[1]) * ca) + j) for x, y in c.px for i in (-1, 0, 1) for j in (-1, 0, 1)}
    for X, Y in todo:
        votes = {}
        for sy in (-.33, 0, .33):
            for sx in (-.33, 0, .33):
                dx, dy = X + sx - pivot[0], Y + sy - pivot[1]
                v = c.px.get((round(pivot[0] + dx * ca + dy * sa), round(pivot[1] - dx * sa + dy * ca)))
                if v is not None:
                    votes[v] = votes.get(v, 0) + 1
        if sum(votes.values()) >= 4:
            out.px[X, Y] = max(votes, key=lambda k: (votes[k], str(k)))
    return out


def moved(c, dx, dy=0):
    return Zed({(x + dx, y + dy): v for (x, y), v in c.px.items()})


def step(k, reach, up, down=.6):
    """One foot at k of a stride: how far ahead of its place, and how high."""
    k %= 1.0
    if k < down:
        return round(reach * (1 - 2 * k / down)), 0
    q = (k - down) / (1 - down)
    return round(-reach * math.cos(math.pi * q)), -round(up * math.sin(math.pi * q))


def add(a, b):
    return a[0] + b[0], a[1] + b[1]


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


def face(*hair, own=(), mine=IRON, cry=False):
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
    if cry:
        jaw = {q: c.px.pop(q) for q in [q for q in c.px if q[1] >= 7 and q[0] >= 5]}
        c.px.update({(x, y + 1): v for (x, y), v in jaw.items()})
        c.px.update({(x, 7): (PAINT, 1) if 7 < x < 13 else (SKIN, 0) for x in range(6, 14)})
        c = moved(c, -1, -1)
    return c


def grunt(d=(0, 0), head=(0, 0), swing=0, near=(0, 0), far=(0, 0), cry=False):
    """`swing`: how far his forearm and the cleaver are swung about the elbow."""
    c = Zed()
    c.stamp(patch(" 122  ", " BCC  ", "BCCDD ", "BBCDDE", ramps=(SKIN, HIDE)), (13 + far[0], 20 + far[1]))  # far foot
    c.stamp(patch(" 2233  ", " 12233 ", " BCCD  ", "BCCDDE ", "BBCCDDE", ramps=(SKIN, HIDE)), (5 + near[0], 19 + near[1]))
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
        "  N  O N P ", ramps=(SKIN, HIDE, IRON, FUR)), (4 + d[0], 11 + d[1]))
    c.stamp(face(" C CDE   ", "CDCDDEDJ ", " CD  BCI ", "2C       ", cry=cry), (6 + d[0] + head[0], 2 + d[1] + head[1]))
    blade = moved(patch(  # the cleaver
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
        " I          ", ramps=(SKIN, IRON, HIDE)), 17, 4)
    arm = moved(patch(  # the near arm, an iron cap on its shoulder, a bracer of hide
        " CDEE          ",
        "CDDEEF         ",
        "BCCDDE      344",
        "BBBCCD  IJ 2333",
        " 12233 HIJJ2344",
        " 1122332HIJJ122",
        "  1112222HH    ", ramps=(SKIN, IRON, HIDE)), 3, 11)
    cap = Zed({q: v for q, v in arm.px.items() if v[0] == IRON})
    arm = Zed({q: v for q, v in arm.px.items() if v[0] != IRON})
    c.stamp(swung(blade, (6, 15), swing), d)
    c.stamp(cap, d)
    c.stamp(swung(arm, (6, 15), swing), d)
    c.lay({(x + d[0], y + d[1]): v for (x, y), v in cap.px.items()}, 9 if swing else 0)
    return c


def spear_thrower(d=(0, 0), head=(0, 0), arm=0, pull=(0, 0), spear=True, near=(0, 0), far=(0, 0), point=(0, 0), cry=False):
    """Lean and bare, his arm drawn back over his shoulder, the spear over his head. `pull`: hand and spear moved, `arm`: the arm turned about the shoulder."""
    c = Zed()
    c.stamp(patch("  233 ", "   233", "   123", "  1223", "  2333", ramps=(SKIN,)), (15 + far[0], 24 + far[1]))  # far leg, set ahead
    c.stamp(patch("  2233", " 1223 ", " 123  ", "1233  ", "1223  ", "22333 ", ramps=(SKIN,)), (5 + near[0], 23 + near[1]))
    c.stamp(patch("  2333  ", "    2334", "     234", ramps=(SKIN,)), (16 + d[0] + point[0], 17 + d[1] + point[1]))  # the far arm points the way
    c.stamp(patch(  # bare ribs, a strap, a kilt
        "   2334444 ",
        "  22CD34445",
        "  122CD3445",
        "   122CD344",
        "   112CD33 ",
        "   HIJIIJJ ",
        "  BCDCDDCDE",
        "  BCDCBDCDD",
        "  B D  C CB", ramps=(SKIN, HIDE, PAINT)), (5 + d[0], 15 + d[1]))
    c.stamp(face("  ", "        333  ", " H   HHIIIJJKKJ ", " IH IH       ", cry=cry), (6 + d[0] + head[0], 6 + d[1] + head[1]))
    # the spear: a shaft, a leaf of iron, a red rag
    s = Zed()
    for x in range(-3, 27):
        s.px[x, 4 - (x + 3) // 10] = (HIDE, 4 if x % 5 else 2)
    s.stamp(patch("  CCD   ", "CCDDEEF ", "BBCDDEEF", "  BCC   ", ramps=(SKIN, IRON)), (26, -1))
    s.stamp(patch("KJ", "JI", "J ", "IH", " I", ramps=(SKIN, HIDE, PAINT)), (23, 2))
    if spear:  # laid on without a line round it, as it is thin
        c.px.update({(x + d[0] + pull[0], y + d[1] + pull[1]): v for (x, y), v in s.px.items()})
    a = moved(patch(  # the near arm, bent back
        " 3344",
        " 2334",
        " 223 ",
        " CDD ",
        " BCD ",
        " 223 ",
        " 2233  ",
        "  22333",
        "  122334",
        "   12233", ramps=(SKIN, FUR)), 0, 4)
    c.stamp(swung(a, (6, 13), arm), (d[0] + pull[0], d[1] + pull[1]))
    return c


def shaman(d=(0, 0), head=(0, 0), staff=(0, 0), swing=0, foot=(0, 0), cry=False, sparks=()):
    """Old, grey and bent, with a pot of embers on his crook. `staff`: the crook and the arm that holds it moved, `swing`: how far the pot hangs out."""
    c = Zed()
    c.stamp(patch(" 1223", "12233", ramps=(SKIN,)), (15 + foot[0], 24 + foot[1]))
    # the crook, and what hangs from it
    u, v = staff
    for y in range(3, 26):
        c.px[24 + u, y + v] = (HIDE, 3 if y % 4 else 1); c.px[25 + u, y + v] = (HIDE, 4 if y % 4 else 2)
    c.stamp(patch("   CDDE  ", "  CDBBDE ", " CD   CDE", " CD    CD", " D      C", ramps=(SKIN, HIDE)), (23 + u, v - 1))
    c.px[31 + u, 4 + v] = c.px[31 + u + round(swing / 2), 5 + v] = (FUR, 4)
    c.stamp(patch(
        "  CDDE  ",
        " CNOPQD ",
        "BCOQRPDE",
        "BCNPPODE",
        "BBCDDDDE",
        " BBCCDD ", ramps=(SKIN, IRON, HIDE, "fire")), (28 + u + swing, 6 + v))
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
        " H HI IJ HJ J", ramps=(SKIN, FUR, HIDE, PAINT)), (3 + d[0], 12 + d[1]))
    c.stamp(face("     PQQR      ", "   OPPQQRR     ", "  OPPO  PO     ", " NOP           ", "NOP            ",
                 mine="o_grey", cry=cry), (5 + d[0] + head[0], 6 + d[1] + head[1]))
    c.stamp(patch("DE", "CD", "DE", "CD", "HI", "DE", "CD", " C", ramps=(SKIN, "o_grey", PAINT)), (4 + d[0], 12 + d[1]))  # a plait, tied in red
    for x, y in ((7, 17), (9, 18), (11, 18)):  # teeth on a string
        x, y = x + d[0], y + d[1]
        c.px[x, y] = (BONE, 4); c.px[x, y + 1] = (BONE, 3); c.px[x + 1, y] = (BONE, 0)
    c.stamp(patch("  2334    344", " 122334 22334", "  12333333234", "    122222 12", ramps=(SKIN,)), (12 + u, 19 + v))
    c.stamp(patch(" CDEEFF", "CCDDEEF", " CDDEF ", " CDDE  ", "  CDE  ", "  HI   ", "  DE   ", "   D   ", ramps=(SKIN, "o_grey", PAINT)), (12 + d[0] + head[0], 16 + d[1] + head[1]))  # the beard
    for x, y, k in sparks:
        c.px[x + u, y + v] = ("fire", k)
    return c


def boar(c, X, legs=((0, 0),) * 4, head=(0, 0), tail=0):
    """A wedge of black bristles that ends in a snout. Drawn 58 long, put in place and made smaller by `X`. `legs`: how far the far hind, far fore, near hind and near fore hoof is moved."""
    D = lambda ramp, k, *q: c.dots(ramp, k, *[X(p) for p in q])
    far = Zed()
    for (x, y), (u, v) in zip(((15, 32), (35, 32)), legs):
        far.slab(X, [(x - 5, y - 5), (x + 4, y - 5), (x + 2 + u * .6, y + 3 + v * .5), (x + 3 + u, y + 9 + v), (x - 2 + u, y + 9 + v), (x - 1 + u * .6, y + 4 + v * .5)], BOAR, 2)
        far.slab(X, [(x - 2 + u, y + 7 + v), (x + 3 + u, y + 7 + v), (x + 4 + u, y + 10 + v), (x - 2 + u, y + 10 + v)], HAIR, 3)
    c.stamp(far.dimmer())
    D(HAIR, 3, (0 - tail, 29 - tail), (0 - tail, 30 - tail), (-1 - tail, 31 - tail)); c.stroke(X, [(3, 22), (0 - tail * .5, 24), (0 - tail, 28 - tail)], BOAR, 3)
    c.flesh(X, [
        ([(4, 30), (3, 22), (8, 16), (18, 14), (30, 11), (38, 14), (41, 24), (36, 34), (22, 35), (9, 35)], BOAR, 11, 0),
        ([(4, 32), (3, 23), (9, 17), (16, 20), (18, 29), (12, 38), (5, 38)], BOAR, 7, 4),
        ([(25, 32), (24, 21), (31, 15), (38, 21), (38, 32), (33, 40), (28, 40)], BOAR, 7, 4),
    ], seed=9, size=2.2, grain=.3)
    for (x, y), (u, v) in zip(((7, 35), (30, 36)), legs[2:]):
        c.slab(X, [(x - 4, y - 1), (x + 5, y - 2), (x + 2 + u * .6, y + 3 + v * .6), (x + 3.4 + u, y + 6 + v), (x - 2 + u, y + 6 + v), (x - 2 + u * .6, y + 3 + v * .6)], BOAR, 3, ((x, y - 3), (x + 1, y + 6)), 0)
        c.slab(X, [(x - 2 + u, y + 5 + v), (x + 3 + u, y + 5 + v), (x + 4.4 + u, y + 8 + v), (x - 2 + u, y + 8 + v)], HAIR, 3)
    B, X = X, lambda p: (B(p)[0] + head[0], B(p)[1] + head[1])
    D = lambda ramp, k, *q: c.dots(ramp, k, *[X(p) for p in q])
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
    H, X = X, B
    D = lambda ramp, k, *q: c.dots(ramp, k, *[X(p) for p in q])
    for i, (u, v, d, l) in enumerate(((24, 14, 206, 8), (27, 13, 216, 10), (30, 12.6, 226, 11), (33, 13, 238, 11), (36, 14, 250, 9))):
        c.tuft(X, (u, v), d, l, 5, HAIR, 3 + i % 2, .1)
    for i, (u, v) in enumerate(((27, 20), (30, 18), (33, 21), (36, 19), (28, 24), (34, 25), (7, 22), (10, 21), (8, 26), (19, 18), (23, 18), (13, 24), (31, 28))):
        c.tuft(X, (u, v), 130, 5.4, 3.4, BOAR, 2 + i % 3, .08, 1)
    for i, (u, v) in enumerate(((20, 34), (23, 35), (26, 35), (17, 34), (44, 35), (47, 35))):  # a shaggy belly and chin
        c.tuft(H if u > 40 else X, (u, v), 104, 5, 3.4, HAIR, 2 + i % 2, .1)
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


def boar_rider(d=(0, 0), legs=((0, 0),) * 4, snout=(0, 0), tail=0, lean=(0, 0), head=(0, 0), arm=0, cry=False):
    """`d`: the boar's trunk and who sits on it, `snout`: its head beyond that, `lean`: the rider in the saddle, `arm`: his mace about the shoulder."""
    c = Zed()
    k = .87
    boar(c, lambda p: (p[0] * k + 3 + d[0], p[1] * k + 5.6 + d[1]), [((u - d[0]) / k, (v - d[1]) / k) for u, v in legs], snout, tail)
    dx, dy = d
    ex, ey = dx + lean[0], dy + lean[1]
    c.stamp(patch(  # a saddle of fur
        "  DDEEEEFF  ",
        " CDDEDEEDEF ",
        " CCDEDDEDEE ",
        "  C DC DC D ", ramps=(SKIN, FUR)), (13 + dx, 13 + dy))
    # the mace, swung back
    m = Zed()
    for i in range(12):
        m.px[6 - i // 2, 5 - i] = (HIDE, 2 + i % 2); m.px[7 - i // 2, 5 - i] = (HIDE, 4 - i % 2)
    m.stamp(patch(
        "    F     ",
        " F  E  E  ",
        "  CDDEE   ",
        "  CDDDEE  ",
        "EDCCDDDEEF",
        "  BCCDDE  ",
        "  BBCCDD  ",
        " D  C  E  ",
        "    C     ", ramps=(SKIN, IRON)), (-4, -14))
    if arm < 40:
        c.stamp(swung(m, (12, 7), arm), (ex, ey), 9 if arm else 0)
    c.stamp(patch(
        "  CDDEE   ",
        " CDDEEEE  ",
        " CDDDEE34 ",
        " BCDDDE344",
        " BCCDDD334",
        "  BCCDD33 ",
        "  HIIJJJK ", ramps=(SKIN, HIDE, IRON)), (12 + ex, 5 + ey))
    c.stamp(patch(  # the near leg along the flank
        "  2334  ",
        " 223344 ",
        " 1223344",
        "  122334",
        "    1233",
        "    CCDD",
        "    BCDD",
        "    BCDDE ",
        "    BBCDDE", ramps=(SKIN, HIDE)), (14 + dx, 12 + dy))
    c.stamp(face("    OPPQQ      ", "   OPPPQQQR    ", "   NOOPPPQQQ   ", "    HHHIIIJJJ  ", cry=cry), (14 + ex + head[0], ey - 3 + head[1]))
    hx, hy = ex + head[0] - cry, ey + head[1]
    c.spine(O, [(20 + hx, hy - 5), (17 + hx, hy - 9), (18 + hx, hy - 13)], 4, 1, BONE, 3, 5)
    # reins, and the far fist that holds them
    c.stroke(O, [(28 + ex, 13 + ey), (33 + dx, 18 + dy), (42 + dx + snout[0], 28 + dy + snout[1])], FUR, 4)
    c.stamp(patch("334 ", "2334", "1233", ramps=(SKIN,)), (25 + ex, 10 + ey))
    a = moved(patch(  # the near arm up and back, a fist round the haft
        "334    ",
        "2334   ",
        "1223   ",
        " 2233  ",
        " 1223CDE",
        "  12CDDEE",
        "   1BCDD ", ramps=(SKIN, IRON)), 4, 1)
    if arm >= 40:  # it comes down ahead of him
        c.stamp(swung(m, (12, 7), arm), (ex, ey))
    c.stamp(swung(a, (12, 7), arm), (ex, ey))
    return c


def war_drum(d=(0, 0), head=(0, 0), arm=0, tap=0, near=(0, 0), far=(0, 0), cry=False):
    """The fattest of them, with a drum of somebody's hall slung before him; he leans back against its weight. `arm`: the near arm
    and its bone about the shoulder, `tap`: the far bone about the fist; the drum rides on the belly."""
    B = lambda p: (p[0] + d[0], p[1] + d[1])
    at = lambda x, y: (x + d[0], y + d[1])
    c = Zed()
    c.stamp(patch(" 1222 ", " 1223 ", "BBCCD ", "BCCDDE", "BBCDDDE", ramps=(SKIN, HIDE)), (17 + far[0], 36 + far[1]))  # far foot
    c.stamp(patch(" 122333 ", " 122333 ", "  12233 ", " BCCDD  ", "BCCDDEE ", "BCCDDDEE", "BBCCDDDDE", ramps=(SKIN, HIDE)), (4 + near[0], 34 + near[1]))
    # the near side of him: shoulders, a back like a sack, the belly under the drum
    c.flesh(B, [([(4, 34), (1, 28), (2, 21), (6, 16), (13, 15), (19, 18), (22, 26), (21, 34), (13, 37)], SKIN, 9, 0)], seed=12, size=2, grain=.3, base=2.7)
    c.crack(B, (3, 27), (6, 29)); c.crack(B, (3, 31), (7, 33))
    c.stamp(patch("  HHIJJJKKJJIH ", " NOOPOPPOPQPO  ", "NOPOPPOPQOPQPO ", " NOP OPPO PQO  ", " N  O NO  P    ", ramps=(SKIN, HAIR, HIDE, FUR)), at(4, 33))
    # the drum: staves, an iron, a skin laced over its rim
    x = Place(at(29, 37), -8)
    c.turned(x, [(-15, 9.4), (-9, 10.8), (-4, 10), (0, 8)], WOOD_, (), (1, 2, 3, 4, 4, 3, 2))
    for u in (-6.4, -2, 2.6, 6.8):
        c.stroke(x, [(u, -13), (u * 1.12, -7), (u * .9, -1)], WOOD_, 1)
    c.turned(x, [(-4, 10.4), (-2, 9.4)], IRON, (), (1, 3, 3, 4, 5, 3, 2))
    for u in (-6, 0, 6):
        c.dots(IRON, 5, x((u, -3)))
    for q in fill([x(p) for p in ((-3, -11), (1.6, -11.4), (5, -9), (3, -6), (-2, -6))]):
        if c.px[q][1] > 1:
            c.px[q] = (PAINT, c.px[q][1])
    c.turned(x, [(-17.6, 10), (-14.6, 10.4)], DRUM, (), (1, 2, 3, 3, 4, 3, 2))
    for i, u in enumerate((-9.4, -5, -.6, 3.8, 7.4)):
        c.slab(x, [(u - .6, -15), (u + 3, -15), (u + 1.2, -11.6 - i % 2)], DRUM, 2 + (i > 1), None, 2)
    c.slab(x, [(-10, -17.6), (-6, -19.8), (0, -20.6), (6, -19.8), (10, -17.6), (6, -15.8), (0, -15.2), (-6, -15.8)], DRUM, 4)
    c.dots(DRUM, 5, x((2, -18)), x((3, -18)), x((4, -18)), x((3, -17)))
    # the sling, from the far shoulder round to the drum
    c.slab(B, [(5, 17), (8, 15), (22, 30), (20, 33)], HIDE, 3)
    for u, v in ((10, 20), (15, 25)):
        c.dots(IRON, 5, at(u, v))
    c.stamp(face("  HI JJ KJ     ", "   HIJJKJJKJ   ", "    HIIJJJK    ", cry=cry), at(8 + head[0], 8 + head[1]))
    c.stamp(patch(" 344", "2334", "1233", ramps=(SKIN,)), at(20, 17))
    b = Zed()
    club(b, (23, 17), (31, 10))
    c.stamp(swung(b, (23, 17), tap), d, 9)
    b = Zed()
    club(b, (3, 5), (10, -5))
    c.stamp(swung(b, (6, 14), arm), d)
    a = moved(patch(
        "3444  ",
        "23344 ",
        "12233 ",
        " DEEF ",
        " CDDE ",
        " 22334",
        " 122334 ",
        "  122334",
        "  1122333",
        "    12233", ramps=(SKIN, FUR)), 0, 6)
    c.stamp(swung(a, (6, 14), arm), d)
    return c


def club(c, a, b):
    """A thigh bone with its end wrapped in hide."""
    c.spine(O, [a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), b], 2.2, 2.2, BONE, 3, 4)
    x, y = b
    c.stamp(patch(" DDE ", "CDDEE", "CCDDE", "BCCDD", " BCC ", ramps=(SKIN, HIDE)), (x - 2, y - 2))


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


def orc_head(c, X, paint=True, gape=0):
    """The family's face, large, the neck at 0: thirty pixels from the nape to the jaw. `gape`: how far the underjaw hangs."""
    J = lambda p: (X(p)[0], X(p)[1] + gape)
    c.slab(X, [(-1, -5), (-9, -12), (-25, -16), (-20, -9.6), (-21, -6), (-13, -3), (-5, 3)], SKIN, 3, ((0, -2), (-24, -15)))  # the ear
    c.slab(X, [(-4, -4), (-10, -9), (-18, -12), (-14, -6), (-6, -1)], SKIN, 1, None, 0)
    c.flesh(J, [([(-6, 3), (6, 5), (15, 5), (22, 4), (25, 7), (23.6, 12), (16, 15.4), (5, 14.6), (-5, 9)], SKIN, 7, 0),
                ([(12, 6), (20, 5), (24.6, 7), (22, 12.6), (15, 13)], SKIN, 4, 3)], base=2.5, seed=4, size=2.4)  # underjaw
    if gape:
        c.flat(X, [(4, 4), (19, 3), (20, 6 + gape * 1.3), (5, 7 + gape * 1.2)], PAINT, 1)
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
    c.spine(J, [(19.4, 9.4), (21.6, 6), (22, 1.6)], 5, 1.6, BONE, 3, 5)


def lord_head(c, gape=0):
    X = scaled(Q, .82)
    for i in range(11):
        k = i / 10
        u, v = -11 + 20 * k, -5 - 9 * math.sin(math.pi * (.28 + .5 * k))
        bristle(c, X, (u, v), 180 + 78 * k + (i % 3 - 1) * 5, (12 + 5 * math.sin(math.pi * k)) * (1 if i % 2 else .8), 6.4, 2 + i % 2, .5 + .1 * (i % 2))
    orc_head(c, X, True, gape)
    J = lambda p: (X(p)[0], X(p)[1] + gape)
    # folds over the brow and behind the jaw, a white scar through both, warts: skin that has been used
    c.crack(X, (4, -12), (9, -12.6), (13, -11)); c.crack(X, (0, -10), (-3, -6), (-3, -2)); c.crack(X, (-1, 1), (1, 5), (0, 9))
    c.crack(X, (-6, 1), (-4, 4), (-5, 7)); c.crack(J, (13, 9), (17, 10), (20, 9))
    for p in ((-7, -7), (-4, -10), (1, 3), (12, 12), (17, 12.4), (-7, -2)):
        x, y = (round(v) for v in (J if p[1] > 8 else X)(p))
        c.dots(SKIN, 5, (x, y)); c.dots(SKIN, 1, (x + 1, y), (x, y + 1))
    c.stroke(X, [(-1, -8), (2, -3), (1.4, .4)], "skin", 3); c.stroke(X, [(-.6, -5), (3, -6)], "skin", 2)
    c.rows_of_letters(X, (-21, -8), [" 45 ", "4  2", "3  1", " 21 "], IRON)
    c.plate(J, [(4, 8), (9, 7.6), (10, 15), (5, 15)], 3, ((8, 7), (6, 15)), 0, 2, ((6, 10), (7, 13)), IRON)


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


class Here:
    """Where the part that is being drawn stands: turned about its joint, and moved."""
    f = None

    def __call__(self, p):
        return self.f(p) if self.f else p

    def put(self, joint, deg, to, sway=0.0):
        """The part's own `joint` goes to `to`, all of it turned by `deg`. `sway`: how far ahead its lower end hangs."""
        dx, dy = round(to[0] - joint[0]), round(to[1] - joint[1])
        a = math.radians(deg)
        ca, sa = math.cos(a), math.sin(a)

        def f(p):
            x, y = p[0] + sway * max(0, p[1] - 82) / 14, p[1]
            if deg:
                x, y = joint[0] + (x - joint[0]) * ca - (y - joint[1]) * sa, joint[1] + (x - joint[0]) * sa + (y - joint[1]) * ca
            return x + dx, y + dy
        self.f = f


Q = Here()


def spots(c, ramp, k, *pts):
    c.dots(ramp, k, *[Q(p) for p in pts])


def change(c, pts, by):
    c.change({tuple(round(v) for v in Q(p)) for p in pts}, by)


def daub(c, pts, seed, bare, least, darker):
    """Paint, worn off here and there."""
    own = back(Q)
    for q in fill([Q(p) for p in pts]):
        if c.px.get(q, (0, 0))[1] >= least and core.rnd(*[round(v) for v in own(*q)], seed) > bare:
            c.px[q] = (PAINT, max(1, c.px[q][1] - darker))


def far_shin(c):
    c.flesh(Q, [(tube((78, 76), (79, 93), 15, 11), SKIN, 7, 0)], seed=31)
    c.crack(Q, (72, 86), (75, 88), (74, 91))


def far_boot(c):
    lord_boot(c, Place((79, 100), 0, Q), 0)


def far_thigh(c):
    c.flesh(Q, [(tube((52, 63), (78, 73), 21, 16), HIDE, 9, 0)], seed=41, base=2.4)
    c.stitch(Q, [(60, 62), (65, 68), (63, 76)], FUR)
    c.slab(Q, [(75, 67), (83, 65), (90, 71), (89, 80), (81, 84), (74, 77)], BONE, 3, ((81, 65), (81, 84)))  # the kneecap of an ox
    c.crack(Q, (84, 66), (82, 71), (85, 75)); c.stroke(Q, [(74, 76), (81, 79), (90, 76)], HIDE, 3); c.stroke(Q, [(74, 77), (81, 80), (90, 77)], HIDE, 1)
    for u, v in ((83, 72), (79, 77), (86, 74)):
        change(c, {(u, v), (u + 1, v)}, 1); change(c, {(u + 1, v + 1), (u + 2, v + 1)}, -1)


def near_shin(c):
    c.flesh(Q, [(tube((30, 80), (19, 92), 15, 10), SKIN, 7, 0)], seed=30)


def near_boot(c):
    lord_boot(c, lambda p: Place((32, 100), 20, Q)((p[0] - 14, p[1])), 1)


def near_thigh(c):
    c.flesh(Q, [(tube((41, 64), (30, 80), 24, 16), SKIN, 10, 0)], seed=44, base=2.4)
    for k in range(4):  # raw hide wound round the knee with a rope
        c.slab(Q, [(21 - k * .8, 73 + k * 2.6), (39 - k * 1.4, 79.4 + k * 2.6), (38.6 - k * 1.4, 82.4 + k * 2.6), (20.6 - k * .8, 76 + k * 2.6)], (HIDE, FUR)[k % 2], 3 - (k == 3))
    c.crack(Q, (36, 68), (34, 71), (37, 74)); spots(c, SKIN, 5, (43, 72)); spots(c, SKIN, 1, (44, 72), (43, 73))


def lord_trunk(c):
    c.flesh(Q, [
        ([(28, 76), (24, 62), (28, 46), (38, 28), (54, 20), (72, 24), (82, 36), (84, 48), (80, 58), (76, 70), (62, 80), (40, 80)], SKIN, 17, 0),
        ([(58, 38), (70, 32), (82, 38), (84, 48), (76, 56), (60, 52)], SKIN, 8, 7),
        ([(44, 60), (58, 53), (74, 55), (82, 63), (78, 75), (64, 80), (48, 77)], SKIN, 11, 7),
    ], seed=3, grain=.32)
    # the belly: folds, an old wound sewn with gut, paint worn through where it creases
    c.crack(Q, (58, 57), (66, 55), (75, 57)); c.crack(Q, (60, 74), (68, 76), (76, 72)); c.crack(Q, (54, 60), (56, 66), (54, 72))
    spots(c, SKIN, 0, (77, 65), (78, 65), (77, 66)); spots(c, SKIN, 1, (77, 64), (76, 66)); spots(c, SKIN, 4, (78, 67))
    for k, (u, v, l) in enumerate(((61, 60, 13), (66, 58, 15), (71, 58, 13))):
        daub(c, [(u, v), (u + 3, v - .4), (u + 4, v + l * .7), (u + 2.6, v + l), (u + .8, v + l * .7)], 9, .12, 2, k == 0)
    c.stitch(Q, [(47, 66), (53, 63), (58, 66)], FUR, 3, 1.4)
    for p in ((60, 63), (75, 61), (70, 74), (79, 60), (63, 77), (56, 58)):
        spots(c, SKIN, 5, p); spots(c, SKIN, 1, (p[0] + 1, p[1]), (p[0], p[1] + 1))
    # over the breast: a strap of raw hide, and the tusks of three who led before him
    c.slab(Q, [(50, 34), (57, 29), (84, 50), (82, 57)], HIDE, 3, ((54, 31), (83, 54)))
    c.stitch(Q, [(56, 34), (66, 42), (78, 51)], FUR, 4, 1.4)
    for u, v, l in ((62, 42, 9), (69, 47, 11), (76, 52, 9)):
        c.spine(Q, [(u, v), (u + 1.4, v + l * .5), (u + 4.6, v + l)], 4, 1.2, BONE, 3, 4)
        spots(c, FUR, 4, (u - 1, v - 1), (u, v - 1), (u + 1, v - 1)); spots(c, FUR, 2, (u - 1, v), (u + 1, v))


def lord_kilt(c):
    """What hangs from his belt lags behind the step."""
    for i, (u, w, l, d, r) in enumerate(((71, 11, 14, -2, FUR), (50, 11, 18, -4, FUR), (62, 13, 19, -4, HIDE))):
        c.slab(Q, ragged([(u - w / 2, 76), (u + w / 2, 75), (u + w / 2 + d * .6, 76 + l * .7), (u + d, 77 + l), (u - w / 2 + d * .8, 75 + l * .8)], .8, 3, i), r, 2, ((u + 1, 75), (u + d, 77 + l)))
        for k in range(5 if r == FUR else 0):
            c.tuft(Q, (u - w / 2 + 1 + k * w / 5, 77 + (k % 2) * 5), 108 - k, 9, 4.4, r, 3 + (k + i) % 2, .08, 1)
    c.slab(Q, ragged([(53, 78), (60, 78), (58, 88), (50, 97), (49, 91), (46, 92), (50, 85)], .6, 3, 5), PAINT, 2, ((57, 78), (49, 96)))
    c.slab(Q, [(29, 71), (46, 78), (62, 79), (78, 71), (79, 77), (63, 85), (45, 84), (28, 77)], HIDE, 3, ((28, 75), (79, 75)))
    for u, v in ((36, 77), (42, 79.4), (74, 77)):
        spots(c, IRON, 5, (u, v)); spots(c, IRON, 0, (u + 1, v + 1))
    c.plate(Q, [(64, 77), (73, 73), (77, 77), (75, 84), (67, 87), (63, 83)], 3, ((69, 73), (70, 87)), 0, 2, ((66, 79), (73, 76), (68, 84), (74, 82)), IRON)


def mantle(c):
    """The skin of something large over the hump: tufts like shingles."""
    c.pelt(Q, [(22, 66), (22, 50), (28, 34), (38, 20), (52, 12), (66, 13), (76, 20), (76, 32), (64, 36), (52, 44), (44, 56), (36, 72), (24, 74)], FUR,
           lambda u, v: 130 - (u - 28) * .8, lambda u, v: .3 + (58 - v) / 58 + (u - 40) / 200, (1, 4), l=10, w=5.8, gap=5.2, seed=6)
    for k in range(5):
        c.tuft(Q, (24 + k * 3, 68 + (k % 2) * 3), 122 - 4 * k, 11, 6, FUR, 2 + k % 2, .06)
    for k in range(7):
        c.tuft(Q, (70 - k * 4.4, 14 + abs(k - 2.4) * .9), 176 - 3 * k, 10, 6, FUR, 3 + k % 2, .1)


def near_upper(c):
    c.flesh(Q, [(tube((49, 40), (37, 59), 24, 17), SKIN, 10, 0),
                ([(38, 42), (48, 42), (50, 52), (42, 60), (32, 58), (32, 48)], SKIN, 6, 3)], seed=21)
    c.crack(Q, (45, 50), (43, 55), (46, 58)); c.crack(Q, (35, 50), (38, 52)); c.stitch(Q, [(39, 47), (44, 53)], BONE, 2.6, 1.4)


def near_fore(c):
    """A bracer of split bone, bound on."""
    c.flesh(Q, [(tube((36, 60), (53, 76), 17, 13), SKIN, 8, 0)], seed=23)
    c.crack(Q, (33, 61), (37, 64), (35, 67))
    X = Place((36, 60), math.degrees(math.atan2(16, 17)), Q)
    c.slab(X, [(5, -8.6), (18, -7.4), (18, 7), (6, 9)], HIDE, 2, ((5, 0), (18, 0)))
    for k in range(3):  # split bones, bound on
        c.spine(X, [(4, -6 + k * 6), (11, -6.6 + k * 6), (18.6, -5 + k * 5)], 4.2, 2.6, BONE, 3 - (k > 1), 3)
    for u in (7, 14.6):
        c.stroke(X, [(u, -9), (u + .6, 8.6)], FUR, 2); c.stroke(X, [(u + 1, -9), (u + 1.6, 8.4)], FUR, 4)


def pauldron(c):
    """Raw hide in scales under dented iron."""
    for k in range(4):
        u, v = 30 + k * 8, 47 + (0, 2.4, 1.6, -2)[k]
        c.slab(Q, [(u - 1, v - 9), (u + 9, v - 9), (u + 9, v), (u + 4, v + 4.6), (u, v)], HIDE, 3 - (k == 0), ((u + 4, v - 9), (u + 4, v + 4)))
        spots(c, FUR, 5, (u + 4, v)); spots(c, HIDE, 1, (u + 4, v + 1))
    c.plate(Q, [(28, 41), (30, 31), (38, 23), (50, 20), (60, 25), (64, 35), (59, 42), (52, 40), (47, 45), (40, 42), (33, 45)], 3, ((47, 19), (42, 46)), 0, 3, (), IRON)
    c.slab(Q, [(28, 41), (31, 38), (42, 39), (56, 37), (63, 34), (63, 37), (59, 42), (52, 40), (47, 45), (40, 42), (33, 45)], IRON, 2, ((42, 38), (42, 46)), 1)
    c.stroke(Q, [(33, 28), (39, 23), (50, 20), (58, 24)], IRON, 5)
    for u, v in ((32, 41), (39, 40), (48, 41), (57, 38)):
        spots(c, IRON, 5, (u, v)); spots(c, IRON, 0, (u + 1, v + 1))
    for u, v, w in ((42, 26, 3), (56, 28, 2), (47, 34, 3), (54, 35, 2), (36, 32, 2), (50, 24, 1)):  # dents: dark above, a light lip below
        change(c, {(u + k, v) for k in range(w + 1)} | {(u + k, v + 1) for k in range(w)}, -1)
        change(c, {(u + k, v + 2) for k in range(w)}, 1)
    c.stroke(Q, [(46, 20), (45, 29), (47, 37)], IRON, 1); c.stroke(Q, [(47, 21), (46, 29), (48, 37)], IRON, 4)  # where two sheets were beaten together
    for v in (24, 29, 34):
        spots(c, IRON, 5, (44, v))
    c.crack(Q, (54, 22), (52, 26), (55, 29)); c.crack(Q, (39, 34), (42, 37))
    daub(c, [(35, 26), (39, 24), (35, 38), (32, 39)], 5, .2, 1, 1)


def far_upper(c):
    c.flesh(Q, [(tube((74, 42), (82, 58), 14, 12), SKIN, 7, 0)], seed=51)
    c.crack(Q, (80, 50), (83, 53)); c.stitch(Q, [(77, 47), (80, 55)], BONE, 2.6, 1.4)


def far_fore(c):
    c.flesh(Q, [(tube((82, 58), (97, 60), 14, 11), SKIN, 7, 2)], seed=52)
    for k in range(4):
        c.slab(Q, [(84 + k * 2.6, 51), (87 + k * 2.6, 51), (87.4 + k * 2.6, 66), (84.4 + k * 2.6, 66)], (FUR, HIDE)[k % 2], 4 - (k == 3))


# where his joints are as he is drawn
HIP, NECK = (50, 72), (83, 34)
NEAR = ((49, 40), (36, 60), (53, 76))
FAR = ((74, 42), (82, 58), (97, 60))
NEAR_LEG = ((41, 64), (30, 80), (19, 92))
FAR_LEG = ((52, 63), (78, 73), (79, 93))
STAND = dict(by=(0, 0), tilt=0, haft=68, hand=(97, 60), slide=42, near=(19, 92, 0), far=(79, 93, 0), head=(0, 0, 0), gape=0, sway=0, shrug=(0, 0), bend=(1, 1), flex=(1, 1))
UP = -9


def bearing(a, b):
    return math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))


def two_bones(joints, a, b, bend):
    """The turns of a limb of two bones from a to b, and where its middle joint is. `bend`: 1 as it is drawn, -1 the other way."""
    j0, j1, j2 = joints
    side = (j2[0] - j0[0]) * (j1[1] - j0[1]) - (j2[1] - j0[1]) * (j1[0] - j0[0])
    m = beasts.ik(a, b, math.dist(j0, j1), math.dist(j1, j2), (-1 if side > 0 else 1) * bend)
    turn = lambda p, q, r, s: 3 * round((bearing(p, q) - bearing(r, s)) / 3)
    return turn(a, m, j0, j1), turn(m, b, j1, j2), m


def warlord(**pose):
    """In his stride, his weight on the foot ahead, the axe in both hands and about to come down. `by`: his trunk, `tilt`: how it leans,
    `haft`: how the axe is turned, `hand`: the far fist, `slide`: how far down the haft the near one is, `near`, `far`: ankles and their
    turn, `head`: moved and turned, `gape`: the mouth, `sway`: what hangs, `shrug`: the shoulders."""
    p = dict(STAND, **pose)
    c, up = Zed(), Zed()
    by, tilt = p["by"], p["tilt"]
    for joints, foot, bend, parts, far in ((FAR_LEG, p["far"], p["flex"][1], (far_shin, far_boot, far_thigh), True), (NEAR_LEG, p["near"], p["flex"][0], (near_shin, near_boot, near_thigh), False)):
        hip = (joints[0][0] + by[0], joints[0][1] + by[1])
        t0, t1, knee = two_bones(joints, hip, foot[:2], bend)
        leg = Zed()
        for draw, joint, deg, to in zip(parts, (joints[1], joints[2], joints[0]), (t1, foot[2], t0), (knee, foot[:2], hip)):
            Q.put(joint, deg, to)
            draw(leg)
        c.stamp(leg.dimmer() if far else leg)
    trunk = lambda sway=0: Q.put(HIP, tilt, (HIP[0] + by[0], HIP[1] + by[1]), sway)
    trunk()
    add_ = lambda q: (q[0] + p["shrug"][0], q[1] + p["shrug"][1])
    shoulders, neck, armour = (add_(Q(NEAR[0])), add_(Q(FAR[0]))), Q(NECK), add_(Q((47, 34)))
    X = Place(p["hand"], p["haft"])
    grips = (X((0, p["slide"])), p["hand"])
    arm = Zed()
    t0, t1, elbow = two_bones(FAR, shoulders[1], grips[1], p["bend"][1])
    Q.put(FAR[0], t0, shoulders[1]); far_upper(arm)
    Q.put(FAR[1], t1, elbow); far_fore(arm)
    up.stamp(arm.dimmer())
    far_grasp = 6 * round((t1 - 10) / 6)
    body = Zed()
    trunk(); lord_trunk(body)
    up.stamp(body)
    body = Zed()
    trunk(p["sway"]); lord_kilt(body)
    up.stamp(body)
    body = Zed()
    trunk(); mantle(body)
    up.stamp(body)
    axe = Zed()
    great_axe(axe, X)
    up.stamp(axe)
    up.stamp(grasp(far_grasp if t1 else -10), grips[1])
    h = p["head"]
    Q.put((0, 0), h[2], (0, 0))
    top = Zed()
    lord_head(top, p["gape"])
    up.stamp(top, (round(neck[0]) + h[0], round(neck[1]) + h[1]))
    arm = Zed()
    t0, t1, elbow = two_bones(NEAR, shoulders[0], (grips[0][0] - 5.058, grips[0][1] + .267), p["bend"][0])
    Q.put(NEAR[0], t0, shoulders[0]); near_upper(arm)
    Q.put(NEAR[1], t1, elbow); near_fore(arm)
    Q.put((47, 34), tilt, armour); pauldron(arm)
    up.stamp(arm)
    up.stamp(grasp(6 * round((t1 + 8) / 6) if t1 else 8), grips[0])
    Q.f = None
    c.stamp(up, (0, UP))
    return c


# --- the clips of the small ones ----------------------------------------------------------------------------

W8 = [k / 8 for k in range(8)]


def bob(k):
    """The trunk comes down as a foot lands."""
    return (0, -1, -1, 0)[int(k * 8) % 4]


def grunt_clips():
    g = grunt
    back, low = dict(near=(-1, 0), far=(1, 0)), dict(near=(-2, 0), far=(3, 0))
    return {
        "idle": [g(), g(d=(0, 1), head=(0, -1)), g(d=(0, 1)), g(head=(0, 1))],
        "walk": [g(d=(0, bob(k)), near=step(k + .1, 4, 2), far=step(k + .6, 4, 2), swing=round(6 * math.sin(2 * math.pi * k) / 6) * 6) for k in W8],
        "wind": [g(d=(-1, 1), swing=18, **back), g(d=(-1, 0), swing=-84, **back), g(d=(-2, 0), head=(-1, 0), swing=-108, **back)],
        "hit": [g(d=(2, 0), head=(1, 0), swing=-12, **low), g(d=(3, 1), head=(1, 1), swing=30, **low), g(d=(3, 1), head=(1, 1), swing=36, **low)],
        "rest": [g(d=(2, 1), head=(0, 1), swing=30, **low), g(d=(1, 0), swing=12, **back)],
        "call": [g(d=(-1, 1), swing=12), g(d=(-1, 0), swing=-72, cry=True), g(d=(-1, -1), swing=-84, cry=True), g(d=(-1, 0), swing=-78, cry=True),
                 g(d=(-1, -1), swing=-84, cry=True), g(d=(-1, 0), swing=-78, cry=True), g(d=(0, 1), swing=6)],
    }


def spear_clips():
    g = spear_thrower
    wide = dict(near=(-1, 0), far=(2, 0))
    return {
        "idle": [g(), g(d=(0, 1), head=(0, -1)), g(d=(0, 1)), g(head=(0, 1))],
        "walk": [g(d=(0, bob(k)), near=add(step(k + .1, 5, 3), (4, 0)), far=add(step(k + .6, 5, 3), (-4, 0)), point=(round(math.sin(2 * math.pi * k)), 0)) for k in W8],
        "wind": [g(d=(0, 1)), g(d=(-1, 1)), g(d=(-2, 1), pull=(-1, 0), near=(-1, 0)), g(d=(-3, 1), head=(0, -1), pull=(-1, 1), near=(-1, 0), point=(1, -2))],
        "hit": [g(d=(1, 0), arm=66, spear=False, **wide), g(d=(3, 1), arm=162, spear=False, point=(-3, 1), **wide), g(d=(3, 1), head=(1, 1), arm=174, spear=False, point=(-4, 1), **wide)],
        "rest": [g(d=(2, 1), arm=162, spear=False, point=(-2, 1), **wide), g(d=(1, 1), arm=48, spear=False), g(d=(0, 1), pull=(-1, 2))],
        "call": [g(d=(0, 1), pull=(0, 1)), g(d=(-1, 0), pull=(1, -2), cry=True), g(d=(-1, -1), pull=(1, -3), cry=True, point=(1, -3)), g(d=(-1, 0), pull=(1, -2), cry=True, point=(1, -2)),
                 g(d=(-1, -1), pull=(1, -3), cry=True, point=(1, -3)), g(d=(-1, 0), pull=(1, -2), cry=True, point=(1, -2)), g(d=(0, 1))],
    }


def shaman_clips():
    g = shaman
    up = lambda n: [(29 + (i * 5 + n * 2) % 7, 5 - (i * 3 + n * 2) % 9, 5 - (i + n) % 3) for i in range(5)]  # embers that rise
    return {
        "idle": [g(), g(swing=1), g(head=(0, 1)), g(head=(0, 1), swing=-1)],
        "walk": [g(d=(0, bob(k)), staff=(step(k + .3, 2, 2)[0], step(k + .3, 2, 2)[1]), foot=step(k + .1, 4, 2), swing=round(1.4 * math.sin(2 * math.pi * (k - .15)))) for k in W8],
        "wind": [g(staff=(-1, 1)), g(d=(-1, 0), staff=(-1, -2), swing=-1), g(d=(-1, 0), staff=(-2, -4), swing=-2, sparks=up(0))],
        "hit": [g(d=(1, 0), staff=(3, -2), swing=2), g(d=(1, 0), staff=(4, -1), swing=3), g(d=(1, 0), staff=(4, -1), swing=1)],
        "rest": [g(d=(1, 0), staff=(2, 0), swing=-2), g(staff=(1, 0), swing=-1)],
        "cast": [g(staff=(-1, 1)), g(staff=(0, -3), swing=-1, sparks=up(0)), g(d=(-1, -1), staff=(0, -6), sparks=up(1)), g(d=(-1, -1), staff=(0, -7), swing=1, sparks=up(2), cry=True),
                  g(d=(-1, -1), staff=(0, -7), swing=-1, sparks=up(3), cry=True), g(d=(-1, -1), staff=(0, -6), swing=1, sparks=up(4), cry=True), g(staff=(0, -3), sparks=up(5)), g(swing=1)],
        "call": [g(staff=(0, 1)), g(staff=(1, -3), swing=-1, cry=True), g(d=(0, -1), staff=(1, -5), cry=True), g(staff=(1, -4), swing=1, cry=True),
                 g(d=(0, -1), staff=(1, -5), swing=-1, cry=True), g(staff=(1, -4), cry=True), g(staff=(0, -1))],
    }


def drum_clips():
    """He beats it all the time, standing and walking: one bone lands as the other goes up."""
    g = war_drum
    beat = [(0, 0, 0), (30, -12, 0), (96, -18, 1), (36, -6, 0), (0, 24, 0), (-6, 48, 1)]  # near arm, far bone, how far the belly gives
    return {
        "idle": [g(arm=a, tap=t, d=(0, v)) for a, t, v in beat],
        "walk": [g(arm=beat[i % 6][0], tap=beat[i % 6][1], d=(0, (0, -1, 0)[i % 3]), near=step(i / 6 + .1, 3, 2), far=step(i / 6 + .6, 3, 2)) for i in range(6)],
        "call": [g(d=(0, 1), arm=12), g(d=(0, 0), arm=-6, tap=-24, cry=True), g(d=(0, -1), arm=-6, tap=-30, cry=True), g(d=(0, 0), arm=-12, tap=-24, cry=True),
                 g(d=(0, -1), arm=-6, tap=-30, cry=True), g(d=(0, 0), arm=24, tap=12), g(d=(0, 1), arm=6, tap=48)],
    }


def boar_clips():
    g = boar_rider
    trot = lambda k: [step(k + o, 4, 3) for o in (.6, .1, .1, .6)]
    gallop = lambda k: [add(step(k + o, 8, 5, .45), (0, 0)) for o in (.12, .62, 0, .5)]
    set_ = ((-2, 0), (2, 0), (-2, 0), (2, 0))
    return {
        "idle": [g(), g(snout=(0, 1)), g(d=(0, 1), snout=(0, 0), legs=((0, 0),) * 4, tail=1), g(snout=(1, 1), lean=(0, -1), tail=1), g(snout=(0, 1)), g(lean=(0, -1), tail=-1)],
        "walk": [g(d=(0, bob(k)), snout=(0, (0, 0, 1, 1)[i % 4]), legs=trot(k), lean=(0, (0, 0, -1, 0)[i % 4]), tail=(0, 1, 1, 0)[i % 4]) for i, k in enumerate(W8)],
        "run": [g(d=(0, (0, -1, -3, -3, -2, 0, 1, 1)[i]), snout=(1, (3, 3, 2, 2, 2, 3, 4, 4)[i]), legs=gallop(k), lean=(2, (0, -1, -1, 0, 1, 1, 0, 0)[i]), arm=(-18, -18, -12, -12, -18, -24, -24, -24)[i], tail=2) for i, k in enumerate(W8)],
        "wind": [g(d=(-1, 1), snout=(-1, 2), arm=-12, legs=set_), g(d=(-2, 1), snout=(-1, 3), lean=(-1, 0), arm=-24, legs=set_), g(d=(-3, 1), snout=(-1, 4), lean=(-1, 0), arm=-30, legs=set_)],
        "hit": [g(d=(2, 0), snout=(2, 2), lean=(1, 0), arm=66, legs=set_), g(d=(4, -1), snout=(2, -4), lean=(2, 1), arm=120, legs=set_), g(d=(4, -1), snout=(1, -5), lean=(2, 1), arm=132, legs=set_)],
        "rest": [g(d=(3, 0), snout=(1, -2), lean=(1, 1), arm=120, legs=set_), g(d=(1, 0), snout=(0, 1), arm=36)],
        "call": [g(d=(0, 1), snout=(0, 2), arm=-6), g(snout=(0, -2), lean=(0, -1), arm=18, cry=True), g(d=(0, -1), snout=(0, -4), lean=(-1, -1), arm=24, cry=True, tail=2), g(snout=(0, -3), lean=(-1, -1), arm=18, cry=True, tail=1),
                 g(d=(0, -1), snout=(0, -4), lean=(-1, -1), arm=24, cry=True, tail=2), g(snout=(0, -2), lean=(0, -1), arm=18, cry=True), g(d=(0, 1), snout=(0, 1))],
    }


# --- the clips of the Warlord ---------------------------------------------------------------------------

def lord_foot(k, x, ground, reach, up, flat, down=.6):
    """An ankle at k of its stride: it rolls off the toes, swings through and is set down."""
    k %= 1.0
    if k < down:
        q = k / down
        heel = max(0, q - .7) / .3
        return round(x + reach * (1 - 2 * q)), round(ground - 4 * heel), flat + 6 * round(20 * heel / 6)
    q = (k - down) / (1 - down)
    return round(x - reach * math.cos(math.pi * q)), round(ground - 4 * (1 - q) - up * math.sin(math.pi * q)), flat + 6 * round((20 * (1 - q) ** 2 - 12 * math.sin(math.pi * q)) / 6)


def lord_walk(i, n=12):
    k = i / n
    w = lambda lag: math.sin(2 * math.pi * (k - lag))
    drop = (3, 4, 2, 1, 0, 1)[i % 6]  # lowest just after a foot lands
    dx = round(1.4 * w(.1))
    return dict(by=(dx, drop - 1), near=lord_foot(k + .1, 38, 97, 15, 8, -20), far=lord_foot(k + .6, 64, 93, 15, 8, 0),
                   hand=(97 + dx + round(w(.3)), 60 + drop - 2), haft=68 + round(2 * w(.35)), head=(0, (0, -1, 0, 0, 1, 0)[i % 6], 0), sway=round(-1 - 3 * w(.2)))


def lord_poses():
    g = dict
    wide = dict(near=(17, 92, 0), far=(81, 93, 0))
    breath, late = lambda i: (0, 0, 1, 1, 2, 2, 1, 1)[i], (0, 0, 0, 1, 1, 2, 2, 1)
    raised = dict(by=(-5, 0), tilt=-9, haft=-48, hand=(66, -2), slide=13, shrug=(2, -7), head=(1, 0, 6))
    landed = dict(by=(9, 6), tilt=12, haft=114, hand=(110, 74), slide=34, head=(0, 1, -6))
    return {
        "idle": [g(by=(0, breath(i)), hand=(97, 60 + late[i]), head=(0, late[i] - breath(i), 0), sway=(0, 0, 0, 1, 1, 1, 0, 0)[i]) for i in range(8)],
        "walk": [lord_walk(i) for i in range(12)],
        "lift": [g(by=(-1, 2), tilt=-3, haft=44, hand=(95, 50), slide=36, sway=-1, **wide), g(by=(-3, 1), tilt=-6, haft=8, hand=(91, 30), slide=26, head=(0, 0, 3), sway=-2, **wide),
                 g(by=(-4, 0), tilt=-9, haft=-24, hand=(80, 8), slide=17, shrug=(2, -5), head=(1, 0, 6), sway=-2, **wide), g(sway=-1, **raised, **wide)],
        "wind": [g(sway=-1, **raised, **wide), g(sway=1, **dict(raised, by=(-6, 1), haft=-54), **wide)],
        "hit": [g(by=(4, 0), tilt=3, haft=36, hand=(99, 26), slide=26, shrug=(1, -4), sway=-4, **wide), g(sway=6, **landed, **wide), g(sway=2, **dict(landed, by=(9, 7), haft=117), **wide)],
        "rest": [g(sway=-2, **dict(landed, by=(8, 5), tilt=9, haft=108, hand=(107, 74)), **wide), g(by=(5, 3), tilt=6, haft=93, hand=(104, 68), slide=38, sway=-1, **wide), g(by=(2, 1), tilt=3, haft=78, hand=(100, 63), slide=40)],
        # the axe goes up as far as it will and comes down into the ground, all of him behind it
        "cast": [g(by=(-3, 1), tilt=-6, haft=8, hand=(91, 30), slide=26, head=(0, 0, 3), sway=-2, **wide), g(by=(-5, 0), tilt=-9, haft=-36, hand=(74, 2), slide=15, shrug=(2, -6), head=(1, 0, 6), gape=2, sway=-2, **wide),
                 g(sway=-2, gape=3, **dict(raised, by=(-7, 0), haft=-60), **wide), g(sway=-1, gape=3, **dict(raised, by=(-7, -1), haft=-63), **wide),
                 g(sway=6, gape=3, **dict(landed, by=(11, 9), tilt=15, haft=120, hand=(111, 77)), **wide), g(sway=3, gape=2, **dict(landed, by=(11, 10), tilt=15, haft=123, hand=(111, 78)), **wide),
                 g(sway=1, gape=2, **dict(landed, by=(11, 9), tilt=15, haft=120, hand=(111, 77)), **wide), g(sway=-2, **dict(landed, by=(8, 5), tilt=9, haft=108, hand=(107, 74)), **wide)],
        "call": [g(by=(-1, 3), haft=74, hand=(96, 64)), g(by=(-3, 0), tilt=-6, haft=24, hand=(95, 44), slide=28, head=(-1, 0, -6), gape=2, sway=-2),
                 g(by=(-4, -1), tilt=-9, haft=6, hand=(93, 32), slide=24, head=(-2, 0, -9), gape=3, sway=-2), g(by=(-4, 0), tilt=-9, haft=9, hand=(93, 33), slide=24, head=(-2, 0, -9), gape=3, sway=-1),
                 g(by=(-4, -1), tilt=-9, haft=3, hand=(93, 31), slide=24, head=(-2, 0, -9), gape=3), g(by=(-4, 0), tilt=-9, haft=9, hand=(93, 33), slide=24, head=(-2, 0, -9), gape=3, sway=-1), g(by=(-2, 1), tilt=-3, haft=45, hand=(96, 52), slide=36)],
    }


def lord_frame(pose):
    return dict(warlord(**pose).px)


def lord_clips(only=None):
    """All his frames, on all the cores there are: he is many times the work of the others."""
    from concurrent.futures import ProcessPoolExecutor
    poses = {k: v for k, v in lord_poses().items() if not only or k in only}
    with ProcessPoolExecutor() as pool:
        done = iter(list(pool.map(lord_frame, [p for v in poses.values() for p in v])))
    return {k: [Zed(next(done)) for _ in v] for k, v in poses.items()}


# --- into the game --------------------------------------------------------------------------------------

# kind -> its clips, canvas, the ground row, what stands over the middle of the canvas, where its shot leaves or its blow lands, how much slower
# than a soldier it moves. All are drawn at the size they have, so sizes.py knows none of them.
KINDS = {
    "orc_grunt": (grunt_clips, 20, 24, 12, (24, 14), 1), "orc_spear": (spear_clips, 18, 29, 12, (16, 5), 1), "orc_shaman": (shaman_clips, 18, 26, 12, (32, 9), 1),
    "orc_drum": (drum_clips, 36, 41, 17, (30, 18), 1.2), "orc_boar": (boar_clips, 40, 44, 27, (54, 28), 1.25), "orc_warlord": (lord_clips, 78, 101, 52, (125, 96), 1.65),
}


def sight(c):
    """The middle of an orc's eye: where he burns when he is wild (view/extras/orcs.gd)."""
    lit = [q for q, v in c.px.items() if isinstance(v, tuple) and v[0] == EYE]
    if not lit:
        return None
    top = min(lit, key=lambda q: q[1])
    near = [q for q in lit if abs(q[0] - top[0]) < 6 and q[1] - top[1] < 5]
    return sum(q[0] for q in near) / len(near), sum(q[1] for q in near) / len(near)


def mask(t):
    """The Grunt for the HUD, on the grid of the commanders' faces (portraits.py)."""
    c = Zed()
    up = round(.6 * math.sin(2 * math.pi * t))
    X = Place((13, 19 + up))
    B = lambda p: (p[0], p[1] + up * .5)
    c.slab(B, [(-1, 34), (-1, 25), (5, 21), (17, 22), (27, 28), (29, 34)], HIDE, 2, ((12, 21), (10, 34)))
    c.slab(B, [(17, 23), (24, 26), (25, 34), (15, 34)], SKIN, 2)
    for i, (d, l) in enumerate(((196, 9), (214, 12), (232, 14), (250, 13))):
        bristle(c, X, (-5 + i * 2.4, -10 - i * 1.2), d, l, 6.4, 2 + i % 2, 9)
    c.slab(X, [(-8, -11), (-1, -15), (1, -12), (-6, -8)], PAINT, 3)
    orc_head(c, scaled(X, .84))
    c.plate(B, [(-1, 34), (-1, 25), (4, 22), (11, 24), (14, 34)], 3, ((4, 22), (5, 34)), 0, 2, ((3, 27), (10, 27)), IRON)
    f = core.Fig()
    f.paint({q: v for q, v in c.px.items() if q[1] < 32}, False)
    im = f.render(52, 10)
    im.paste((0, 0, 0, 0), (0, 42, 52, 52))  # no outline under the bust: the frame is there
    return im


def build():
    for kind, (clips, n, ground, middle, tip, k) in KINDS.items():
        clips = clips()
        assert dict(clips["idle"][0].px) == dict(ALL[kind]().px), kind + " does not stand as he was approved"
        at = lambda q: (q[0] - middle + n // 2, q[1] - ground + n)
        spots_ = [at(q) for v in clips.values() for c in v for q in c.px]
        reach = max(max(-min(x, y), x - n + 1, y - n + 1) for x, y in spots_) + 2
        eyes, last = [], None
        for c in (c for v in clips.values() for c in v):
            last = sight(c) or last
            eyes.append([round(v + .5 - n / 2, 1) for v in at(last)])
        core.PACK.add(kind, n, n + 2 * reach, {name: [figure(c, middle, ground, n) for c in v] for name, v in clips.items()}, at(tip), eyes=eyes)
        if k != 1:
            core.PACK.kinds[kind]["info"]["k"] = k
    core.PACK.add("face_orcs", 32, 52, {"idle": [mask(k / 6) for k in range(6)]}, (16, 16))


SHOTS = {  # flying right, about their middle
    "spear": ([["       P  BCB  ", "GIJIJJIPPBCDEEF", "      OP  BCB  "], ["      PP  BCB  ", "GIJIJJIPOBCDEEF", "       O  BCB  "]], (IRON, HIDE, PAINT)),
    "ember": ([["  AB   ", "AABCDE ", " ABDEFF", "AABCDE ", "  AB   "], ["   B   ", " ABCDE ", "ABCDEFF", "  BCDE ", " A B   "], [" A B   ", "  BCDE ", "ABCDEFF", " ABCDE ", "   B   "]], ("fire", HIDE)),
}


def blaze(w, h, i, big):
    """A wild one's eye: a hot core, and red tongues that blow back from it over the brow and down along the paint."""
    px, m = {}, (h // 2 + (4 if big else 2), h // 2)
    n = 10 if big else 7
    for j, (slope, long, wide) in enumerate(((-.75, 1.0, 1), (-.25, .7, 1), (.9, .55, 1))):
        l = n * long * (.75 + .35 * math.sin(2 * math.pi * (i / 6 + j * .37)))
        for k in range(round(l) + 1):
            x, y = m[0] - k, m[1] + round(slope * k + .7 * math.sin(2 * math.pi * (i / 6 - k * .16 + j * .3)))
            for e in range((2 if k < l * .6 else 1)):
                px[x, y + e] = ("fire", max(1, 4 - round(3 * k / max(1, l))) - (e and k > 1))
    for a, b, s in ((0, 0, 5), (1, 0, 5), (0, 1, 4), (1, 1, 5), (-1, 0, 4)) + (((2, 0, 5), (2, 1, 4), (0, -1, 4), (1, -1, 5), (-1, 1, 3)) if big else ()):
        px[m[0] + a, m[1] + b] = ("fire", s)
    return px


def build_fx():
    import fx
    names, rows, m, c = [], [], 11, 23
    for name, (looks, ramps) in SHOTS.items():
        names.append(name)
        ramps = ramps if name == "spear" else ramps[:1]
        # Tool reads core's letters, patch() ours
        tools = []
        for q in looks:
            t = core.Tool(["W"], [], ((max(len(x) for x in q) - 1) / 2, (len(q) - 1) / 2))
            t.px = patch(*q, ramps=("bone",) + tuple(ramps)).px
            tools.append(t)
        for deg in fx.DIRS:
            rows.append([fx.lined(tools[i % len(tools)].at((m, m), deg)) if name == "spear" else tools[i % len(tools)].at((m, m), deg) for i in range(3)])
    fx.sheet("shot_orcs", c, rows, names=names, dirs=9)
    fx.sheet("wild", 25, [[blaze(25, 25, i, False) for i in range(6)], [blaze(25, 25, i, True) for i in range(6)]], names=["small", "big"])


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


def film(clips, z=4, bg=(61, 54, 41, 255), only=None):
    """Every clip of a kind in a row of its own, all with their feet on one line."""
    clips = {k: v for k, v in clips.items() if not only or k in only}
    px = [q for v in clips.values() for c in v for q in c.px]
    x0, x1, y0, y1 = min(x for x, _ in px) - 2, max(x for x, _ in px) + 3, min(y for _, y in px) - 2, max(y for _, y in px) + 3
    w, h = x1 - x0, y1 - y0
    out = Image.new("RGBA", (w * max(len(v) for v in clips.values()), h * len(clips)), bg)
    for j, v in enumerate(clips.values()):
        for i, c in enumerate(v):
            f = core.Fig()
            f.paint({(x - x0, y - y0): s for (x, y), s in c.px.items()}, False)
            out.alpha_composite(f.render(max(w, h), 0).crop((0, 0, w, h)), (i * w, j * h))
    return out.resize((out.width * z, out.height * z), 0)


if __name__ == "__main__":
    if len(sys.argv) > 2:
        row(sys.argv[2].split(","), int(sys.argv[3])).save(sys.argv[1])
    else:
        board(sys.argv[1])
