"""Four Plants that hold the others together: Dewcup, Bindweed, Sunbloom and the Mother Tree. All drawn at their final
size: every part is made once and stamped, and only the pose changes. No faces; one light each (docs/rich-style.md)."""
import math
import core, fx
from core import PACK, rnd
from beast_titan_brush import Place
from beasts_brood import rope
from plants import AMBER, BARK, HUSK, MOSS, OAK, RUNE
from unit_ground_brush import Iron, once

core.RAMPS.update({
    "pb_mantle": ["#0e2a26", "#1d5546", "#35865c", "#66b873", "#a9e08f", "#eafcc4"],
    "pb_dew":    ["#12375f", "#2a6cb0", "#56aae4", "#9adcf8", "#dcf8ff", "#ffffff"],
    "pb_vine":   ["#17251c", "#2f4a2c", "#52733a", "#83a04c", "#b9cc72", "#e9f0ae"],
    "pb_white":  ["#352c5c", "#7467a6", "#aea3d6", "#dcd6f2", "#f8f5ff", "#ffffff"],
    "pb_violet": ["#24134e", "#46278a", "#6d41bd", "#9a6ce0", "#c8a4f6", "#ecdcff"],
    "pb_coral":  ["#4a1022", "#93233a", "#d44a4c", "#f8806a", "#ffb48c", "#ffe2bc"],
    "pb_flame":  ["#5c2410", "#b0560f", "#ea9420", "#ffc844", "#ffe98a", "#fffbdc"],
    "pb_cloak":  ["#0b2420", "#14443a", "#236a4e", "#3f9560", "#7cc47c", "#c8eea4"],
    "pb_willow": ["#1d1820", "#41363b", "#6b5b55", "#998770", "#c8b793", "#f0e4be"],
    "pb_rind":   ["#17141c", "#322a32", "#514649", "#766860", "#a19179", "#cfc1a0"],
    "pb_weep":   ["#10271f", "#23493a", "#417150", "#74a062", "#b2cc7c", "#ecf4b4"],
    "pb_deep":   ["#0d1f1e", "#193a34", "#2b5945", "#477a52", "#73a065", "#aeca86"],
})
MANTLE, DEW, VINE, PALE, VIOLET, CORAL, FLAME, CLOAK, WILLOW, RIND, WEEP, DEEP = ("pb_" + k for k in ("mantle", "dew", "vine", "white", "violet", "coral", "flame", "cloak", "willow", "rind", "weep", "deep"))
TAU = math.tau
HERE = Place()


def field(fn, at=(0, 0), deg=0.0, reach=14):
    """A part given as a function of its own (u, v), asked at every pixel: turned, it stays as crisp as straight."""
    a = math.radians(deg)
    ca, sa = math.cos(a), math.sin(a)
    out = {}
    for y in range(int(at[1] - reach), int(at[1] + reach) + 1):
        for x in range(int(at[0] - reach), int(at[0] + reach) + 1):
            dx, dy = x - at[0], y - at[1]
            c = fn(dx * ca + dy * sa, -dx * sa + dy * ca)
            if c:
                out[x, y] = (c[0], max(1, min(5, round(c[1]))))
    return Iron(out)


def step_of(k, reach, lift):
    """Where a foot is at `k` of its stride: back along the ground, then up and forward."""
    k %= 1.0
    if k < 0.5:
        return reach * (1 - 4 * k), 0.0
    return reach * (8 * (k - 0.5) / 2 - 1), lift * math.sin(math.pi * (k - 0.5) * 2)


def put(kind, n, anims, tip, **more):
    figs = {name: [s.fig() for s in frames] for name, frames in anims.items()}
    xs = [v for frames in figs.values() for f in frames for q in f.px for v in q]
    cell = n + 2 * (2 + max(0, -min(xs), max(xs) - n + 1))
    PACK.add(kind, n, cell, figs, tip, **more)


# =================================================================================================
# DEWCUP
# =================================================================================================

def leaf(L, W, ramp, bend=0.0, dark=0.0, point=0.62):
    """A broad leaf from its root to the right: a lit upper half, a rib, a vein every few pixels, a pointed end."""
    def fn(u, v):
        k = u / L
        if k < -0.04 or k > 1:
            return None
        v = v - bend * k * k
        half = W / 2 * math.sin(math.pi * min(1.0, max(0.04, k)) ** point) ** 0.8
        if abs(v) > max(0.5, half):
            return None
        if abs(v) < 0.5 and 0.12 < k < 0.8:
            return ramp, 1.6 - dark if W > 3.5 else 3 - dark
        s = 3.6 if v < 0 else 2.6
        if half - abs(v) < 0.9 and v < 0:
            s += 1
        elif W > 4.5 and round(u + abs(v)) % 3 == 0:
            s -= 1
        return ramp, s - dark
    return fn


def scallop(u, wide):
    """Where in its fold of five a place is: -0.5 to 0.5."""
    q = u / wide * 2.5
    return q - round(q)


def cup_rim(u):
    return -5.6 + 1.6 * (1 - (u / 9.4) ** 2)


def cup_front(u, v):
    """A pleated leaf held as a bowl, its root at (0, 0): five folds that run from the stem to a scalloped rim."""
    if v > 0.4:
        return None
    wide = 9.4 * min(1.0, max(0.02, (0.7 - v) / 5.6)) ** 0.62
    if abs(u) > wide:
        return None
    w = scallop(u, wide)
    rim = cup_rim(u) - 1.8 * math.cos(math.pi * w) + 0.9
    if v < rim - 0.5:
        return None
    s = 1.4 if abs(w) > 0.42 else 3 if w < -0.1 else 4 if w < 0.22 else 3
    if v < rim + 0.6:
        s = 5 if abs(w) < 0.3 else 3
    elif v > -1.4:
        s = min(s, 2)
    return MANTLE, s


def cup_back(u, v):
    """The far half of it, whose inside we see."""
    if abs(u) > 8.8:
        return None
    q = u / 8.8 * 2
    w = q - round(q)
    top = -6.4 - 1.6 * max(0, 1 - (u / 8.8) ** 2) - 1.4 * math.cos(math.pi * w)
    if v < top - 0.4 or v > cup_rim(u) + 0.6:
        return None
    return MANTLE, (4 if abs(w) < 0.3 else 3) if v < top + 0.7 else 2 if abs(w) < 0.3 else 1


DROP = [
    "  3444  ",
    " 345543 ",
    "34455443",
    "33444433",
    "23333332",
    " 122332 ",
    "  1223  ",
]


class Dewcup:
    n = 20

    def draw(self, tilt=0.0, bead=(0, 0), d=(0, 0), legs=((6.0, 0), (12.0, 0)), arms=(0, 0), neck=(0, 0)):
        s = Iron()
        dx, dy = d
        root = (9.5 + dx + neck[0], 8 + dy + neck[1])
        for (x, up), far in ((legs[1], 1), (legs[0], 0)):
            s.spine(HERE, ((8.6 + dx, 15 + dy), (x + (0.8 if x > 9 else -0.4), 16.4 - up), (x, 18.6 - up)), 2.8, 1.8, OAK if far else BARK, 2, 3)
            s.dots(OAK if far else BARK, 3 if far else 4, (round(x) + 1, round(18.6 - up)), (round(x) + 2, round(18.6 - up)))
        at = (8 + dx, 13 + dy)
        s.stamp(field(leaf(6.6, 4, MANTLE, dark=1), (at[0], at[1] + 0.6), 196 + arms[0]))
        s.spine(HERE, ((9.2 + dx, 16.4 + dy), (7.2 + dx, 13.6 + dy), (7.8 + dx, 10.8 + dy), root), 2.8, 2.0, VINE, 3, 4)
        s.stamp(field(leaf(7, 4, MANTLE), (at[0] + 1, at[1] + 1), -20 + arms[1]))
        s.stamp(field(cup_back, root, tilt))
        bx, by = Place(root, tilt)((0, -8.4))
        s.letters(round(bx - 3.5 + bead[0]), round(by - 3 + bead[1]), DROP, (DEW,))
        s.stamp(field(cup_front, root, tilt))
        return s

    def anims(self):
        D = self.draw
        legs = lambda i: tuple((round(9 + x, 1), up) for x, up in (step_of(i / 6 + p, 3.2, 2.2) for p in (0, 0.5)))
        return {
            "idle": [D(bead=(0, (0, 0, 0, 1, 1, 1)[i]), arms=((0, 0, 4, 8, 8, 4)[i], (0, 0, -4, -8, -8, -4)[i])) for i in range(6)],
            "walk": [D(tilt=(0, 3, 3, 0, -3, -3)[i], bead=((-1, 0, 1, 1, 0, -1)[i], 0), d=(0, (0, -1, 0)[i % 3]), legs=legs(i), arms=((8, 0, -8, -8, 0, 8)[i], (-8, 0, 8, 8, 0, -8)[i])) for i in range(6)],
            "wind": [D(tilt=-9, d=(-1, 0), arms=(14, -10), neck=(-1, 0)), D(tilt=-16, d=(-1, 1), arms=(24, -20), neck=(-2, 1))],
            "hit": [D(tilt=26, d=(1, 0), arms=(-24, 20), neck=(4, 0)), D(tilt=20, d=(1, 0), arms=(-16, 12), neck=(3, 0)), D(tilt=9, arms=(-6, 4), neck=(1, 0))],
            "loop": [D(tilt=20, d=(1, 0), bead=(0, (0, 0, 1, 1)[i]), arms=(-16, (12, 8, 4, 8)[i]), neck=(3, 0)) for i in range(4)],
        }


# =================================================================================================
# BINDWEED
# =================================================================================================

TRUMPET = [
    "       455  ",
    "     3454b5 ",
    "   2b35bbcb5",
    "1233445babc5",
    "12bbb45bijc5",
    "1233445bijc5",
    " 22bb34babc5",
    "   2233bbc4 ",
    "     2334c4 ",
    "       344  ",
]
SIDE = [
    " 5   5   ",
    "454b454  ",
    "34cb44c44",
    " 3cc3cb4 ",
    "  2c3b3  ",
    "   223   ",
    "    2    ",
]
BUD = ["  4 ", " 4cb", "34cb", "33b ", " 2  "]
HEART = [" 44 44", "344345", "233434", " 2233 ", "  12  "]
TWIST = [
    "   44   ",
    "  2344b ",
    " c1234dc",
    " dcb234d",
    " 3dcb134",
    " 234dcb2",
    " 12344dc",
    " cb1234d",
    " ddcb123",
    " 23ddcb1",
    "  1234dc",
    "   1223 ",
]
CURL = [
    " 443 ",
    "4   3",
    "4 43 ",
    "3    ",
]


class Bindweed:
    n = 22

    def tendril(self, s, pts, L, flip=False, over=False):
        """A thread as long in every pose, with a coil at its end."""
        P = rope(pts, L)
        s.lay({(round(x), round(y)): (VINE, 3 if i < L else 4) for i, (x, y) in enumerate(P)}, 9)
        x, y = round(P[-1][0]), round(P[-1][1])
        rows = [r.ljust(5)[::-1] for r in CURL] if flip else CURL
        s.letters(x - (4 if flip else 0), y - 3, rows, (VINE,))

    def draw(self, d=(0, 0), legs=((5.0, 0), (9.5, 0), (14.0, 0)), sway=0.0, whip=None, head=(0, 0)):
        s = Iron()
        dx, dy = d
        for i in (1, 2, 0):
            x, up = legs[i]
            s.spine(HERE, ((9.6 + dx, 16 + dy), (x * 0.7 + 3, 17.6 - up), (x, 20.4 - up), (x + 1.6, 20.6 - up)), 2.8, 1.4, OAK if i == 1 else VINE, 2, 3)
        # the forked stick
        s.spine(HERE, ((9.5 + dx, 18 + dy), (9 + dx, 9 + dy), (5.4 + dx, 3 + dy), (4.6 + dx, 0 + dy)), 3.0, 2.0, BARK, 3, 4)
        s.spine(HERE, ((9.6 + dx, 10 + dy), (11.6 + dx, 4 + dy), (11.4 + dx, -2.6 + dy)), 2.4, 1.2, BARK, 2, 4)
        self.tendril(s, ((6 + dx, 12 + dy), (2 + dx, 12.5 + dy), (-1.5 + dx, 9.5 + dy + sway)), 8, True)
        self.tendril(s, ((11.6 + dx, 3 + dy), (13.5 + dx, 0 + dy), (17 + dx + sway, -1 + dy)), 6)
        s.letters(5 + dx, 7 + dy, TWIST, (VINE, MOSS))
        s.letters(1 + dx, 13 + dy, HEART, (CLOAK,))
        s.letters(0 + dx, -3 + dy, SIDE, (PALE, VIOLET))
        s.letters(10 + dx + head[0], 3 + dy + head[1], TRUMPET, (PALE, VIOLET, RUNE))
        # the longest tendril, that it whips with
        self.tendril(s, [(x + dx, y + dy) for x, y in whip or ((11, 15), (15, 17), (19.5, 16.4 - sway * 0.4), (23, 13.6 - sway))], 14)
        s.letters(9 + dx, 14 + dy, BUD, (PALE, VIOLET))
        return s

    def anims(self):
        D = self.draw
        def legs(i):
            return tuple((round(b + x, 1), up) for b, (x, up) in zip((5.5, 9.5, 13.5), (step_of(i / 6 + p, 2.4, 2.0) for p in (0, 0.34, 0.67))))
        return {
            "idle": [D(sway=(0, 0.7, 1, 1, 0.4, 0)[i], head=(0, (0, 0, 0, 1, 1, 0)[i])) for i in range(6)],
            "walk": [D(d=(0, (0, -1, 0)[i % 3]), legs=legs(i), sway=math.sin(TAU * i / 6), head=(0, (0, 0, 1)[i % 3])) for i in range(6)],
            "wind": [D(d=(-1, 0), sway=1.4, head=(-1, 0), whip=((11, 15), (15, 18), (19, 17), (21, 14))), D(d=(-2, 1), sway=2.2, head=(-1, -1), whip=((11, 15), (14, 18), (18, 18), (20, 16)))],
            "hit": [D(d=(1, 0), whip=((11, 15), (16, 13), (21, 14), (28, 13)), sway=-1, head=(1, 0)), D(d=(1, 0), whip=((11, 15), (16, 14), (21, 15.4), (27, 15)), sway=-0.6, head=(1, 1)), D(whip=((11, 15), (15, 16.6), (19, 16), (22, 13)), sway=0)],
        }


# =================================================================================================
# SUNBLOOM
# =================================================================================================

def bract(L, W, dark=0, gold=0.78):
    """One pointed bract from its root up: coral, gold at the point, folded down its middle."""
    def fn(u, v):
        k = -v / L
        if k < -0.05 or k > 1:
            return None
        half = W / 2 * (0.7 + 0.3 * math.sin(math.pi / 2 * k / 0.4) if k < 0.4 else ((1 - k) / 0.6) ** 0.7)
        if abs(u) > max(0.5, half):
            return None
        s = 1.9 + 1.7 * k + (0.7 if u > 0.3 else -0.6 if u < -0.6 else 0.2) - dark
        return (FLAME, 3.4 - dark + (0.8 if u > -0.3 else 0)) if k > gold else (CORAL, s)
    return fn


HEAT = [" 4 ", "454", "555", "454", "343"]


class Sunbloom:
    n = 22

    def head(self, at, tilt=0.0, open_=0.0, breathe=0):
        """Rows of bracts one before the other, closed to a flame like a torch lily's, and fire where the front ones part."""
        s = Iron()
        P = Place(at, tilt)
        def row(spots, W, dark, out, gold=0.78):
            for x, y, a, L in spots:
                side = (x > 0) - (x < 0)
                s.stamp(field(bract(L, W, dark, gold), P((x + out * side, y)), tilt + a + open_ * a / 30, 18))
        b = breathe
        row(((-1.2, -1.4, -9, 10.4), (1.4, -1.4, 11, 9.8)), 3.8, 1.0, 0)
        row(((0, -1.4, 0, 12.6),), 4, 0.4, 0)
        row(((-2.8, -0.6, -19, 9.6), (2.8, -0.6, 19, 9.2)), 4, 0.3, b)
        x, y = P((0, -5.4))
        s.letters(round(x) - 1, round(y) - 2, HEAT, (FLAME,))
        row(((-3, 0, -42, 6.6), (3, 0, 42, 6.4)), 3.8, 0.2, b)
        row(((-1.9, 0.4, -16, 6), (1.9, 0.4, 16, 5.8)), 3.6, 0, 0, 2)
        row(((0, 1, 0, 4.4),), 3.6, -0.6, 0, 2)
        return s

    def draw(self, d=(0, 0), legs=((6.0, 0), (13.0, 0)), tilt=0.0, lean=0.0, breathe=0, cloak=0.0, open_=0.0):
        s = Iron()
        dx, dy = d
        for (x, up), far in ((legs[1], 1), (legs[0], 0)):
            s.spine(HERE, ((9.5 + dx, 16 + dy), (x, 18.4 - up), (x + 0.6, 20.6 - up)), 3.4, 2.2, OAK if far else BARK, 2, 3)
            s.dots(OAK if far else BARK, 3 if far else 4, (round(x) + 2, round(20.6 - up)), (round(x) - 1, round(20.6 - up)))
        neck = (10 + dx + lean, 7.4 + dy)
        x, y, c = 9.6 + dx, 11.6 + dy, cloak
        s.stamp(field(leaf(8.6, 4.6, CLOAK, 1.4, 1), (x + 1, y), 40 - c))
        s.stamp(field(leaf(9, 4.6, CLOAK, -1.4, 1), (x - 1, y), 142 + c))
        s.spine(HERE, ((9.6 + dx, 18 + dy), (9.6 + dx, 11 + dy), neck), 3.0, 2.6, VINE, 3, 4)
        s.stamp(field(leaf(7.8, 5, CLOAK, 1.2), (x + 1.4, y + 1.4), 66 - c))
        s.stamp(field(leaf(8, 5.4, CLOAK, -1.2), (x - 1.4, y + 1), 116 + c))
        s.stamp(self.head(neck, tilt, open_, breathe))
        return s

    def anims(self):
        D = self.draw
        legs = lambda i: tuple((round(9.5 + x, 1), up) for x, up in (step_of(i / 6 + p, 3.4, 2.2) for p in (0, 0.5)))
        return {
            "idle": [D(tilt=5, breathe=(0, 0, 0, 1, 1, 1)[i], cloak=(0, 0, 2, 4, 4, 2)[i]) for i in range(6)],
            "walk": [D(d=(0, (0, -1, 0)[i % 3]), legs=legs(i), tilt=(8, 5, 2, 8, 5, 2)[i], cloak=(0, 5, 9, 9, 5, 0)[i]) for i in range(6)],
            "wind": [D(d=(-1, 0), tilt=-10, lean=-1, cloak=8), D(d=(-1, 1), tilt=-20, lean=-2, cloak=14)],
            "hit": [D(d=(1, 0), tilt=36, lean=2.4, cloak=18, open_=9), D(d=(1, 0), tilt=26, lean=1.6, cloak=12, open_=6), D(tilt=14, lean=0.6, cloak=4, open_=2)],
        }


# =================================================================================================
# MOTHER TREE
# =================================================================================================

BLOOM = [" 3 ", "343", " 2 "]
BLOOMS = [" 33 ", "3443", "2432", " 22 "]
SAPLING = [
    "   454   ",
    "  34445  ",
    " 2344544 ",
    " 2333443 ",
    "44223223 ",
    "3421cd   ",
    " 22cd 45 ",
    "   bc443 ",
    "   bcd2  ",
    "   bcd   ",
]
SPROUT = ["45  54", "344443", " 2cc2 ", "  bd  ", "  bd  "]
CAPS = ["  3455  ", " 344455 ", "23434544", "  cde   ", "  bcd 45", "  bcd344", "  bcd cd"]
SHELF = [" 3445", "23344", " bbb "]
# the rings of the crown: half width, height, strands in it, how bright
RINGS = ((29, 1, 17, 2), (27.4, -4.6, 16, 2), (23, -9.6, 13, 3), (17.6, -13.6, 11, 3), (9.4, -16, 6, 4))


def grain(s, ramps):
    """Bark: short upright clusters, darker and lighter."""
    out = dict(s.px)
    for (x, y), (r, k) in s.px.items():
        if r in ramps and 1 < k < 5:
            q = rnd(x, (y + (x * 7) % 5) // 4, 11)
            out[x, y] = (r, max(1, min(4, k - (q < 0.24) + (q > 0.86))))
    s.px = out
    return s


@once
def pillars():
    """The trunk, split like the arch of a door: ribs of bark that part over the light and stand on their roots."""
    s = Iron()
    for pts, w0, w1, ramp, step in (  # the boughs that bear the crown
            (((26, 14), (18, 9), (8, 6)), 5, 3, RIND, 2),
            (((30, 14), (39, 8), (48, 6)), 5, 3, RIND, 2),
            (((26, 18), (17, 14), (12, 7)), 4.4, 2.4, WILLOW, 2),
            (((32, 18), (40, 13), (43, 6)), 4.4, 2.4, WILLOW, 2),
            (((33, 6), (36, 20), (39, 33), (45, 47)), 6, 9, RIND, 2),
            (((22, 6), (19.6, 20), (16, 33), (11, 47)), 6, 9, RIND, 3),
            (((25, 6), (22.6, 18), (19.4, 32), (17, 48)), 6, 9, WILLOW, 3),
            (((31, 6), (33.6, 18), (36.8, 32), (39, 48)), 6, 8, WILLOW, 2),
            (((28, 4), (26.4, 17), (22.4, 31), (22.6, 48)), 5, 3.4, WILLOW, 4),
            (((29.4, 6), (30, 17), (33.8, 31), (33.6, 48)), 4, 3.4, WILLOW, 3),
            (((20, 50), (28, 47.6), (36, 50)), 4, 4, WILLOW, 3)):
        s.spine(HERE, pts, w0, w1, ramp, step, step)
    grain(s, (WILLOW, RIND))
    for x, y in ((13, 34), (16, 41), (40, 35)):  # moss in the hollows
        s.letters(x, y, [" 345", "2344", "1 23"], (MOSS,))
    s.letters(10, 29, SHELF, (HUSK, OAK)); s.letters(9, 33, SHELF, (HUSK, OAK))
    for x, y in ((21, 23), (21, 25), (20, 27), (35, 24), (36, 26)):  # runes cut in it
        s.dots(RUNE, 4, (x, y))
    return s


@once
def spring(t):
    """The light in the arch, whitest where it wells up; what falls through it goes down a step a frame."""
    out = {}
    for y in range(20, 50):
        half = min(6.4, 1 + max(0, y - 21) * 0.36)
        for x in range(math.ceil(28.2 - half), math.floor(28.2 + half) + 1):
            k = 5.0 - 2.0 * (abs(x - 28.2) / half) ** 1.5 - 0.105 * abs(y - 42)
            if (x * 5 + (y - 3 * t)) % 12 < 3 and y < 41:
                k += 1
            out[x, y] = (RUNE, max(1, min(5, round(k))))
    return Iron(out)


class MotherTree:
    n = 56

    def strand(self, s, x, y, L, out, ramp, step, sway, bloom):
        """A hanging spray: a stem, and a leaf to one side and then the other."""
        px, spots = {}, []
        for i in range(L):
            k, shade = i / L, step - (i < L * 0.35) + (i > L * 0.75)
            cx = round(x + out * (1 - math.exp(-i / 3.0)) + sway * k ** 1.5)
            px[cx, y + i] = (ramp, min(5, shade))
            if i < L - 1:
                m = i % 4
                if m < 2:
                    px[cx + 1, y + i] = (ramp, min(5, shade + 1 - m))
                else:
                    px[cx - 1, y + i] = (ramp, max(1, shade - 1))
            if bloom and i == int(L * bloom):
                spots.append((cx, y + i))
        s.lay(px, 2)
        return spots

    def crown(self, sway, back):
        """A round head of sprays laid ring over ring, the locks at its sides long, those before the trunk short."""
        s, spots = Iron(), []
        for ring, (wide, y0, n, step) in enumerate(RINGS[:1] if back else RINGS):
            for j in range(n):
                u = 2 * j / (n - 1) - 1
                q = rnd(j, ring, 5)
                side = max(0, abs(u) - 0.6) / 0.4
                x, y = 28 + u * wide * 0.9, y0 + 5 * u ** 4 + 1.6 * q
                if back:
                    x, y, L = 28 + u * wide * 0.82, y + 2, 9 + 25 * side ** 0.7 + 5 * q
                else:
                    L = (8 + 26 * side ** 0.7, 9 + 14 * side, 9 + 5 * side, 8 + 2 * side, 7)[ring] + 4 * q
                got = self.strand(s, x, round(y), round(L), u * 3, DEEP if back else WEEP, step, sway * (0.8 + 0.6 * q) + math.sin(j * 2.1 + ring) * abs(sway) * 0.3,
                                  0 if back or (j * 3 + ring) % 4 else 0.4 + 0.4 * q)
                spots += [(p, (j + ring) % 3 == 0) for p in got]
        for (x, y), big in spots:
            s.letters(x - 1, y - 1, BLOOMS if big else BLOOM, (DEW,))
        return s

    def foot(self, s, hip, x, up, far):
        ramp = RIND if far else WILLOW
        q = Iron()
        side = 1 if x > 28 else -1
        y = 53.4 - up - far
        q.spine(HERE, (hip, ((hip[0] + x) / 2 + side * 1.6, 48 - up * 0.6), (x, y)), 9 if not far else 7, 6.4 if not far else 5, ramp, 2 if far else 3, 2 if far else 3)
        for a, w in ((-6 * side, 3.4), (1 * side, 4), (7 * side, 4.4)):
            q.spine(HERE, ((x + a * 0.1, y - 2), (x + a * 0.6, y - 1.4), (x + a, 54.8 - up - far)), w, 2.2, ramp, 2 if far else 3, 2 if far else 4)
        s.stamp(grain(q, (ramp,)))

    def arm(self, s, at, a, b, far=False, grown=None):
        """A bough: shoulder, elbow, and a hand of twigs; as long in every pose."""
        q = Iron()
        ramp, d = (RIND, 1) if far else (WILLOW, 0)
        P = Place(at, a)
        el = P((15, 0))
        R = Place(el, b)
        w = R((14, 0))
        for i, (e, l) in enumerate(((-34, 7), (-10, 9), (14, 9), (40, 6))):
            F = Place(w, b + e)
            q.spine(HERE, (R((11, 0)), F((l * 0.5, 0.6)), F((l, -0.6 if i < 2 else 1.4))), 3, 1.2, ramp, 3 - d, 4 - d)
        q.spine(HERE, (at, P((8, -1)), el, R((7, 0.6)), w), 8 - d, 4.6, ramp, 3 - d, 3 - d)
        grain(q, (ramp,))
        s.stamp(q)
        if grown:
            rows, ramps, dx, dy = grown
            x, y = P((9.5, -2.6))
            s.letters(round(x) + dx, round(y) + dy, rows, ramps)
        for k, o in ((0.3, 1), (0.62, -1)):
            x, y = R((14 * k, o * 1.4))
            s.letters(round(x) - 1, round(y) - 1, [" 34", "234", " 1 "], (MOSS,))

    def draw(self, d=(0, 0), feet=((11, 0), (45, 0), (19, 0), (37, 0)), sway=0.0, arm=(16, 64), t=0):
        s = Iron()
        dx, dy = d
        s.stamp(self.crown(sway * 0.7, True), d)
        self.foot(s, (17 + dx, 42 + dy), *feet[2], 1)
        self.foot(s, (40 + dx, 42 + dy), *feet[3], 1)
        s.stamp(spring(t), d)
        s.stamp(pillars(), d)
        self.foot(s, (13 + dx, 44 + dy), *feet[0], 0)
        self.foot(s, (43 + dx, 44 + dy), *feet[1], 0)
        x, up = feet[0]
        s.letters(round(x) - 8, round(45 - up), CAPS, (HUSK, OAK))
        x, up = feet[1]
        s.letters(round(x) + 2, round(45 - up), SPROUT, (WEEP, BARK))
        s.letters(8 + dx, 18 + dy, SAPLING, (WEEP, BARK))
        s.stamp(self.crown(sway, False), d)
        self.arm(s, (36 + dx, 20 + dy), *arm, False, (SPROUT, (WEEP, BARK), -3, -4))
        return s

    def anims(self):
        D = self.draw
        def feet(i):
            return tuple((round(x + a, 1), up) for x, (a, up) in zip((11, 45, 19, 37), (step_of(i / 8 + p, 4.0, 3.4) for p in (0, 0.5, 0.6, 0.1))))
        w = lambda i, n, k, lag=0.0: math.sin(TAU * (i / n - lag)) * k
        return {
            "idle": [D(sway=w(i, 8, 1.8), arm=(16 + round(w(i, 8, 2)), 64 - round(w(i, 8, 3))), t=i % 4) for i in range(8)],
            "walk": [D(d=(0, (0, -1, -1, 0)[i % 4]), feet=feet(i), sway=-1.6 + w(i, 8, 1.6), arm=(18 + round(w(i, 8, 7)), 66 + round(w(i, 8, 12))), t=i % 4) for i in range(8)],
            "wind": [D(d=(-1, 0), sway=2, arm=(-8, 16), t=1), D(d=(-2, 0), sway=3.4, arm=(-46, -70), t=2), D(d=(-3, 1), sway=4, arm=(-76, -128), t=3)],
            "hit": [D(d=(3, 1), sway=-5, arm=(16, 48), t=0), D(d=(3, 1), sway=-3, arm=(28, 70), t=1), D(d=(1, 0), sway=2, arm=(20, 68), t=2)],
        }


BEAD = [" 344 ", "34554", "34555", "23444", " 233 "]
TRAIL = (((-3.6, 0), (-5.2, 0.6), (-7, -0.4)), ((-3.6, 0), (-5.2, -0.6), (-6.4, 0.6)), ((-3.6, 0), (-4.8, 0.8), (-7, 0.4)))  # behind it, a frame each


def drop(deg, spots):
    s = Iron()
    X = Place((8, 8), deg)
    for i, q in enumerate(spots):
        s.dots(DEW, 4 - i, X(q))
    s.letters(6, 6, BEAD, (DEW,))
    return fx.lined(s.px)


VINE_TILE = (
    ["   e     ", "  dde    ", "  3344   ", " 43  34  ", "44    344", "2      dd", "      ccd", "       c "],
    ["  45     ", " 4bb5    ", "  b344   ", " 43  34  ", "44    344", "2      dd", "      ccd", "       c "])


def build_fx():
    fx.sheet("dew_bond", 17, [[drop(deg, q) for q in TRAIL] for deg in fx.DIRS], names=["dew"], dirs=9)
    rows = []
    for tile, ramps in zip(VINE_TILE, ([VINE, CLOAK], [PALE, VIOLET])):
        row = []
        for i in range(3):  # a light that runs along it, three pixels a frame
            px = {(x, y): c for (x, y), c in core.keyed(VINE_TILE[0], [VINE, CLOAK]).items()}
            if tile is not VINE_TILE[0]:
                px = {q: c for q, c in px.items() if not (q[0] < 6 and q[1] < 2)}
                px.update({(x + 1, y): c for (x, y), c in core.keyed([" 44 ", "4bb5", " 34 "], ramps).items()})
            for x, y in list(px):
                if px[x, y][0] == VINE and x == 1 + 3 * i:
                    px[x, y] = (RUNE, 5)
            long = fx.lined({(x + 9 * k, y): c for (x, y), c in px.items() for k in (-1, 0, 1)})
            row.append({(x, y + 1): c for (x, y), c in long.items() if 0 <= x < 9})
        rows.append(row)
    fx.sheet("vine_bond", 9, rows, names=["leaf", "bloom"])


def build():
    for kind, b, tip in (("dewcup", Dewcup(), (17, 6)), ("bindweed", Bindweed(), (21, 9)), ("sunbloom", Sunbloom(), (16, 1)), ("grove_mother", MotherTree(), (62, 44))):
        put(kind, b.n, b.anims(), tip)
