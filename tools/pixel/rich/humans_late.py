"""The Arbalest, the Drop Beacon and the Barricader, and the structures that only the last two and the Ambulance set up: a rocket
tower, a repair post and a barricade. All but the soldier at their final size out of cut plates (unit_ground_brush.py): every part is
drawn once and stamped, only wheels and the drum of the winch turn."""
import math
import fx
from core import HUMAN_DRESS, PACK, Tool
from beast_titan_brush import Place
from humans import face, hardhat, patches, soldier
from humans_more import POCKETGUN
from icons import icon
from rig import gun
from unit_ground_brush import Iron, add, cloth, once, wheel

HERE = Place()

# --- Arbalest ---
A_N, TILT = 40, -9  # its canvas, and how far the stock points up


@once
def tyre(turn):
    return wheel(8, turn, 8, "gold", 2.4, 16, 0.5, 2.8, 3, 4)


@once
def drum(turn):
    """What draws the string: a toothed drum with a hot core."""
    return wheel(4.6, turn, 4, "fire", 1.8, 8, 0.55, 2.0, 4, 4)


@once
def frame():
    """A trestle of plate between the wheels, its trail behind."""
    s = Iron()
    s.plate([(-3, 34), (6, 22), (11, 21), (12, 25), (3, 35.6), (-3, 35.6)], "mech_dark", 3, fold=((-3, 34.6), (11, 22)))
    s.plate([(7, 27), (13, 18), (23, 18), (30, 27), (28, 31), (9, 31)], "mech", 3, fold=((8, 28), (29, 28)))
    s.plate([(13, 18), (17, 14), (21, 14), (23, 18), (21, 24), (15, 24)], "mech_pale", 3, fold=((17, 14), (17, 24)))
    s.light([(16, 19), (18, 17), (20, 19), (20, 22.4), (16, 22.4)], "fire", low=2)
    s.trim((9, 31), (28, 31)); s.trim((13, 18), (23, 18))
    s.rivets((10, 28), (14, 29), (22, 29), (26, 28))
    return s


@once
def stock(heat):
    """The beam the bolt runs on, bound in gold, with a split along it that glows."""
    s = Iron()
    X = Place((18, 15), TILT)
    s.plate([(-17, -2.4), (-12, -3.6), (17, -3), (20, -1.6), (20, 1.4), (16, 2.6), (-12, 3.4), (-17, 2.2)], "mech", 3, X=X, fold=((-17, 0.4), (20, 0.2)))
    s.stroke(X, ((-11, -1), (19, -1)), "fire", 2 + heat)
    for x in (-13, -5, 3, 11):
        s.plate([(x, -3.8), (x + 2, -3.8), (x + 2, 3.6), (x, 3.6)], "gold", 3, X=X)
    s.plate([(-20, -4.6), (-15, -4.2), (-14, 0), (-15.4, 4.6), (-20.6, 5), (-19, 0)], "mech_dark", 3, X=X, fold=((-20, 0), (-14, 0)))
    return s


@once
def limbs(bent):
    """The bow stands upright at the head of the stock: two leaves of steel over a darker pair, gold at the tips."""
    s = Iron()
    X = Place((18, 15), TILT)
    b = bent * 3.4
    for side in (-1, 1):
        s.spine(X, ((17, side * 1), (19 - b * 0.2, side * 9), (15 - b * 0.7, side * 16), (10 - b, side * 20)), 5.4, 2.6, "mech_dark", 2, 3)
        s.spine(X, ((18.6, side * 1), (20.8 - b * 0.2, side * 8.4), (17 - b * 0.6, side * 14.6)), 3.4, 1.8, "mech_pale", 3, 4)
        for u, v in ((19.4, 6), (17.4, 11.6)):
            s.stroke(X, ((u - 2 - b * 0.3, side * v), (u + 1.6 - b * 0.3, side * v)), "gold", 4)
        s.plate([(8 - b, side * 19), (11 - b, side * 18), (12 - b, side * 21), (9 - b, side * 23)], "gold", 4, X=X)
    s.plate([(14, -4.4), (19, -5), (22.4, -2), (22.4, 1.8), (19, 4.8), (14, 4.2)], "mech_pale", 3, X=X, fold=((14, 0), (22.4, 0)))
    s.light([(16.4, -2), (19, -2.4), (20.4, 0), (19, 2.2), (16.4, 2)], "red", X=X, low=3)
    return s


@once
def string(nut, bent):
    s = Iron()
    X = Place((18, 15), TILT)
    b = bent * 3.4
    for side in (-1, 1):
        s.stroke(X, ((9.6 - b, side * 20), (nut, -1)), "ice", 4)
    return s


@once
def bolt(nut, hot):
    s = Iron()
    X = Place((18, 15), TILT)
    s.plate([(nut, -2.4), (nut + 16, -2.2), (nut + 16, 0), (nut, 0.2)], "wood", 4, X=X)
    s.plate([(nut - 1, -5), (nut + 4, -2.2), (nut - 1, -1.6)], "red", 4, X=X)
    s.plate([(nut + 15, -4.4), (nut + 24, -1.2), (nut + 15, 1.8), (nut + 17, -1.2)], "mech_pale", 4, X=X, fold=((nut + 15, -1.2), (nut + 24, -1.2)))
    if hot:
        s.stroke(X, ((nut + 17, -1.2), (nut + 22, -1.2)), "fire", 4)
    return s


@once
def seal(t):
    return cloth(5, 9, t, "red", ((2, 3), (1, 4), (2, 4), (3, 4), (2, 5)), 2)


def arbalest(turn=0.0, nut=None, bent=1.0, winch=0.0, heat=0, dy=0, back=0, t=0.0):
    """`nut`: where the bolt lies on the stock, None once it is gone; `bent`: how far the bow is drawn."""
    s = Iron()
    at = (-back, dy)
    s.stamp(tyre(turn).dimmer().dimmer(), (29 - back, 31))
    s.stamp(tyre(turn).dimmer().dimmer(), (12 - back, 30))
    s.stamp(string(-10 + (1 - bent) * 18, bent), at)
    s.stamp(limbs(bent), at)
    s.stamp(frame(), at)
    s.stamp(stock(heat), at)
    if nut is not None:
        s.stamp(bolt(nut, heat > 1), at)
    s.stamp(drum(winch), (6 - back, 20 + dy))
    s.stamp(seal(t), (22 - back, 20 + dy))
    s.stamp(tyre(turn), (25 - back, 31))
    s.stamp(tyre(turn), (8 - back, 31))
    return s


# --- Drop Beacon ---
B_N = 34


@once
def plinth():
    s = Iron()
    for side, x in ((-1, 6), (1, 28)):  # claws that hold it to the ground
        s.plate([(17 + side * 5, 25), (17 + side * 9, 26), (17 + side * 15, 31), (17 + side * 16, 34), (17 + side * 11, 34), (17 + side * 6, 31)], "mech_dark", 3 if side < 0 else 2, fold=((17 + side * 5, 28), (17 + side * 15, 33)))
        s.dots("gold", 4, (17 + side * 11, 29), (17 + side * 12, 30))
    s.plate([(7, 34), (9, 27), (25, 27), (27, 34)], "mech", 3, fold=((17, 27), (17, 34)))
    for i in range(5):  # a hazard band
        s.plate([(9 + i * 3.4, 32.6), (10.6 + i * 3.4, 32.6), (11.6 + i * 3.4, 30), (10 + i * 3.4, 30)], "gold", 4)
    s.plate([(11, 27), (12.4, 21), (21.6, 21), (23, 27)], "mech_pale", 3, fold=((17, 21), (17, 27)))
    s.rivets((12, 25), (22, 25))
    return s


@once
def mast(lit):
    """A narrow window of light up the middle, a lattice on either side."""
    s = Iron()
    s.plate([(13, 22), (14, 5), (17, 0), (20, 5), (21, 22)], "mech", 3, fold=((17, 0), (17, 22)))
    s.light([(15.4, 20), (15.6, 8), (17, 4), (18.4, 8), (18.6, 20)], "fire", top=4 + (lit > 0), low=2 + (lit > 1))
    for y in (9, 13, 17):
        s.stroke(HERE, ((14, y), (20, y)), "mech_dark", 2)
    for side in (-1, 1):
        s.plate([(17 + side * 3.4, 21), (17 + side * 7, 21), (17 + side * 4.6, 7), (17 + side * 3, 6)], "mech_dark", 3 if side < 0 else 2)
        s.trim((17 + side * 6.6, 20.6), (17 + side * 4.6, 8))
    return s


@once
def dish(deg):
    """The ear it calls with, turned up to the sky ahead."""
    s = Iron()
    X = Place((18, -1), deg)
    s.plate([(-3, 6), (1.6, 6), (3, 1), (-3.6, 1)], "mech_dark", 3, X=X)
    s.plate([(-9.6, -5), (-7, 0.4), (-2, 3), (3, 2.6), (8, -0.6), (10, -6), (6.4, -3.4), (0, -2), (-6, -2.8)], "mech_pale", 3, X=X, fold=((-9, -2), (9, -2.4)))
    s.plate([(-9.6, -5), (-6, -2.8), (0, -2), (6.4, -3.4), (10, -6), (5, -5.6), (0, -5), (-5, -5)], "mech_dark", 2, X=X)
    s.trim((-9.6, -5), (-5, -5), (0, -5), (5, -5.6), (10, -6), X=X)
    s.spine(X, ((0.2, -3), (0.2, -8), (0.4, -12)), 2.0, 1.2, "mech", 3, 5)
    return s


@once
def lamp(lit):
    s = Iron()
    s.light([(-2, 0), (0.4, -2.6), (2.8, 0), (0.4, 2.6)], "red", top=4 + (lit > 0), low=2 + lit)
    return s


def beacon(lit=0, deg=24, t=0.0):
    s = Iron()
    s.stamp(plinth())
    s.stamp(dish(deg))
    s.stamp(mast(lit))
    a = math.radians(deg)
    s.stamp(lamp(lit), (18 + 0.4 + 12.6 * math.sin(a), -1 - 12.6 * math.cos(a)))
    s.stamp(seal(t), (15, 23))
    return s


# --- structures ---

@once
def rocket_tower(gone):
    """Six rockets in a rack that leans at the sky, on one thick leg. `gone`: how many have left."""
    s = Iron()
    s.plate([(3, 22), (5, 18), (17, 18), (20, 22)], "mech_dark", 3, fold=((11, 18), (11, 22)))
    s.plate([(7, 19), (8, 11), (14, 11), (15, 19)], "mech", 3, fold=((11, 11), (11, 19)))
    s.trim((5, 19), (18, 19))
    X = Place((10, 9), -28)
    s.plate([(-9, -7), (8, -7), (10, -5), (10, 5), (8, 7), (-9, 7), (-11, 4), (-11, -4)], "mech", 3, X=X, fold=((-11, 0), (10, 0)))
    for y in (-7, 5):
        s.plate([(-7, y), (6, y), (6, y + 2), (-7, y + 2)], "mech_pale", 3, X=X)
    s.plate([(7, -6.4), (11, -6.4), (11, 6.4), (7, 6.4)], "mech_dark", 1, X=X)
    n = 0
    for i in range(2):
        for j in range(3):
            y, x = -4.4 + j * 4.2, 9 + i * 0.1
            if i == 0:
                n += 1
                if n > gone:
                    s.plate([(7.6, y - 1.8), (11.6, y - 1.8), (14.8, y), (11.6, y + 1.8), (7.6, y + 1.8)], "red", 3, X=X)
                    s.dots("gold", 5, X((14, y)))
                    s.stroke(X, ((9, y - 1), (9, y + 1)), "bone", 4)
                else:
                    s.dots("fire", 4, X((8.6, y)))
    s.light([(-6, -2), (-2, -2), (-2, 2), (-6, 2)], "fire", X=X, low=3)
    return s


@once
def repair_post(level):
    """A tank of light with a cross in it, on a foot, and two taps that give it out."""
    s = Iron()
    s.plate([(2, 23), (5, 19), (19, 19), (22, 23)], "mech_dark", 3, fold=((12, 19), (12, 23)))
    s.trim((4, 21.4), (20, 21.4))
    for side in (-1, 1):
        s.spine(HERE, ((12 + side * 6, 8), (12 + side * 10, 7), (12 + side * 10.4, 12)), 2.8, 2.2, "mech_pale", 3, 4)
        s.light([(12 + side * 10.4 - 1.6, 12.4), (12 + side * 10.4 + 1.6, 12.4), (12 + side * 10.4, 16 + (level > 1))], "cyan", low=4)
    s.plate([(5, 20), (4, 3), (20, 3), (19, 20)], "mech", 3, fold=((12, 3), (12, 20)))
    for y in range(4, 19):
        for x in range(6, 19):
            top = 7 - level + round(0.7 * math.sin(x + level))
            s.dots("cyan", 1 if y < top else 5 if y == top else 2 if (x * 3 + y + level) % 7 else 4, (x, y))
    for x, y in [(x, y) for x in (11, 12, 13) for y in range(7, 17)] + [(x, y) for x in range(8, 17) for y in (10, 11, 12)]:
        s.dots("white", 5 if x < 13 and y < 16 else 4, (x, y))
    for x in (8, 9, 10, 14, 15, 16):
        s.dots("cyan", 1, (x, 13))
    for x in (5, 18.6):
        s.plate([(x - 0.6, 3), (x + 1, 3), (x + 1, 20), (x - 0.6, 20)], "gold", 3)
    s.plate([(4, 4), (6, 0), (18, 0), (20, 4)], "mech_pale", 3, fold=((12, 0), (12, 4)))
    s.plate([(9, 0.4), (10, -3), (14, -3), (15, 0.4)], "gold", 4)
    return s


@once
def barricade():
    """A wall across the way, seen a little from above: plates shoulder to shoulder, stakes toward the enemy, sandbags behind."""
    s = Iron()
    for x, y in ((3, 4), (2.4, 11), (2, 18), (2.4, 25)):  # sandbags
        s.plate([(x - 3, y + 3), (x - 2, y), (x + 4, y - 0.6), (x + 6, y + 2), (x + 5, y + 5.4), (x - 1.6, y + 5.6)], "cloth_drab", 3, fold=((x - 3, y + 3), (x + 6, y + 2.6)))
    for i, y in enumerate((-3, 6.4, 15.8)):
        s.plate([(7, y + 3), (12, y), (17, y + 2), (17, y + 14.6), (12, y + 16), (7, y + 14)], "mech" if i % 2 else "mech_pale", 3, fold=((12, y), (12, y + 16)))
        for k in range(2):  # hazard chevrons on the side they come from
            s.plate([(12.8, y + 4.4 + k * 5), (16.8, y + 3 + k * 5), (16.8, y + 5.2 + k * 5), (12.8, y + 6.8 + k * 5)], "gold", 4)
        s.rivets((9, y + 5), (9, y + 12))
        s.trim((7, y + 3), (12, y), (17, y + 2), ramp="mech_pale", step=4)
    for y in (4, 13.4, 22.8, 30):
        s.spine(HERE, ((14, y - 1), (19, y - 1.6), (25.6, y - 4.4)), 3.4, 0.9, "mech_dark", 3, 5)
        s.dots("mech_pale", 5, (25, round(y - 4.4)))
    return s


def board(f, dx, dy, p):
    """A barricade folded on his back, taller than he is."""
    f.g(-3 + dx, -1 + dy, [
        "  deee ",
        " cdhide",
        " cdiide",
        " chiidd",
        " cidded",
        " cdddhd",
        " cddhid",
        " cdhiid",
        " chiidd",
        " ciddcd",
        " cdddcd",
        " bcddcd",
        "  bccd ",
    ], "mech", "mech", "gold", rim=True)
    f.dot("leather", 3, (4 + dx, 9 + dy), (5 + dx, 10 + dy), (6 + dx, 11 + dy))


BOLT = [
    ["hi.............  ", ".hij.........de  ", "3bccdccdccdccdef ", "3abbccbccbccbdeef", "2aabbabbabbabcde ", ".ghi.........cd  ", "gh.............  "],
    ["ij.............  ", ".hij.........de  ", "3bcccdccdccdcdef ", "3abbbccbccbccdeef", "2aabbbabbabbacde ", ".ghi.........cd  ", "gh.............  "],
]


def build_fx():
    """The bolt of the Arbalest: a beam of wood shod with steel, glowing at the head."""
    c, m, rows = 33, 16, []
    tools = [Tool(r, ["mech", "wood", "red"], (8, 3)) for r in BOLT]
    for deg in fx.DIRS:
        rows.append([fx.lined(q.at((m, m), deg)) for q in tools])
    fx.sheet("shot_late", c, rows, names=["bolt"], dirs=9)


def i_rise(f):  # a dial that goes up: three bars, each taller, and an arrow over them
    for x, h, s in ((1, 4, 2), (6, 7, 3), (11, 10, 4)):
        f.box(x, 14 - h, x + 2, 14, "fire", 1, s)
    f.g(1, 1, ["     e   ", "    dee  ", "   dcdee ", "     d   ", "    cd   ", "  bcc    "], "gold", "gold")


def i_calls(f):  # a pod on its way down to a mark
    f.g(4, 0, ["..h..h..", "..i..i..", "..h..h..", ".bcddde.", "bcchhdde", "bcciidde", ".bchhde.", "..abcd.."], "mech", "mech", "fire")
    f.g(1, 9, ["  cdee  eddc  ", " c          d ", "c     44     d", " b    44    c ", "  bbcc  ccbb  "], "gold", "red")


def build():
    icon("icon_rise", i_rise)
    icon("icon_calls", i_calls)
    PACK.dress = HUMAN_DRESS
    h = soldier("cloth_drab", "gold", patches(face(), hardhat("gold", "fire")), POCKETGUN, leg="cloth_dark", back=board, cell=60)
    A, tip, m = gun(h, one=True, kick=1, grip=(13, 11))
    tips = m.pop("tips")
    PACK.add("barricader", h.geo["n"], 60, A, tip, aims=[[round(x + 0.5 - h.geo["n"] / 2, 1), round(y + 0.5 - h.geo["n"] / 2, 1)] for x, y in tips])
    PACK.dress = {}
    load = lambda k, w: dict(nut=-9 if k >= 0.4 else None, bent=min(1.0, k), winch=w)
    add("arbalest", 1.4, A_N, {
        "idle": [arbalest(nut=-9, heat=1, t=i / 4) for i in range(4)],
        "walk": [arbalest(turn=i / 8, nut=-9, heat=1, dy=(0, 0, 1, 0, 0, 0, 1, 0)[i], t=i / 8) for i in range(8)],
        "wind": [arbalest(heat=(1, 1, 1, 2, 2, 2)[i], t=i / 6, **load((0.0, 0.25, 0.5, 0.75, 0.9, 1.0)[i], -i / 8)) for i in range(6)],
        "hit": [arbalest(nut=10, bent=0.0, heat=2, back=3), arbalest(bent=0.0, heat=2, back=2, t=0.3), arbalest(bent=0.0, heat=1, back=1, t=0.6)],
        "hold": [arbalest(nut=-9, heat=2, t=i / 4) for i in range(4)],
    }, (40, 9), drum_tip=(6, 20))
    add("drop_beacon", 1.0, B_N, {
        "idle": [beacon((0, 0, 1, 2, 1, 0)[i], 24, i / 6) for i in range(6)],
        "hit": [beacon(2, d, 0.5) for d in (14, 30, 24)],
    }, (24, -12))
    add("rocket", 1.0, 22, {"idle": [rocket_tower(0)], "hit": [rocket_tower(1), rocket_tower(2), rocket_tower(3)]}, (20, 1))
    add("repair", 1.0, 24, {"idle": [repair_post(i) for i in (0, 1, 2, 3, 2, 1)]}, (12, 4))
    add("barricade", 1.0, 30, {"idle": [barricade()]}, (16, 14))


if __name__ == "__main__":
    build()
