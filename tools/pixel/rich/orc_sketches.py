"""The black shapes the orcs were chosen from: eight Warlords and five Grunts at the size they have in the game."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from beast_titan_brush import fill, smooth


def limb(pts, ws, n=6):
    """A tapering tube along points, as cells."""
    P = smooth(pts, n, False)
    m, L, R = len(P) - 1, [], []
    for i, (x, y) in enumerate(P):
        t = i / m * (len(ws) - 1)
        k = min(int(t), len(ws) - 2)
        r = (ws[k] + (ws[k + 1] - ws[k]) * (t - k)) / 2
        (ax, ay), (bx, by) = P[max(0, i - 1)], P[min(m, i + 1)]
        d = math.dist((ax, ay), (bx, by)) or 1
        nx, ny = -(by - ay) / d * r, (bx - ax) / d * r
        L.append((x + nx, y + ny)); R.append((x - nx, y - ny))
    out = set()
    for i in range(m):
        out |= fill([L[i], L[i + 1], R[i + 1], R[i]], 4)
    return out


def poly(*pts):
    return fill(list(pts), 4)


def round_(*pts):
    return fill(smooth(list(pts), 6), 4)


def head(x, y, k=1.0, crest="knot"):
    """The family's head as a shape, the neck at (x, y): flat skull, brow, pug nose, underjaw with its tusk, ear swept back."""
    p = lambda *q: [(x + u * k, y + v * k) for u, v in q]
    c = poly(*p((-9, 4), (-9, -8), (-5, -14), (3, -16), (12, -13), (16, -10), (16, -8), (13, -6), (18, -2), (17, 0), (13, 1), (14, 3), (20, 4), (21, 8), (17, 13), (8, 14), (-2, 11)))
    c |= poly(*p((15.5, 5), (17, -1), (19.4, -5), (20, 5)))
    c |= poly(*p((0, -3), (-10, -12), (-24, -17), (-14, -6), (-4, 2)))
    if crest == "knot":
        c |= limb(p((-2, -14), (-6, -22), (-15, -25), (-24, -20), (-26, -12)), [4 * k, 8 * k, 8 * k, 6 * k, 1])
    elif crest == "horns":
        c |= limb(p((-2, -12), (0, -24), (12, -29)), [8 * k, 6 * k, 1]) | poly(*p((-10, -7), (-6, -17), (6, -18), (15, -12), (15, -9)))
    elif crest == "mane":
        for a in range(5):
            c |= poly(*p((9 - a * 5, -13 + a * .8), (-2 - a * 5.4, -27 + a * 3), (1 - a * 5, -11 + a)))
    return c


def axe(x, y, deg, l, k=1.0, back=0.0, two=False):
    """Its haft through (x, y), `l` up to the head and `back` below; the edge is ahead."""
    a = math.radians(deg)
    d, n = (math.sin(a), -math.cos(a)), (math.cos(a), math.sin(a))
    at = lambda u, v: (x + n[0] * u + d[0] * v, y + n[1] * u + d[1] * v)
    c = limb([at(0, -back), at(0, l + 6)], [4, 4])
    blade = [(0, l - 4 * k), (7 * k, l - 6 * k), (12 * k, l - 17 * k), (20 * k, l - 9 * k), (22 * k, l + 2 * k), (18 * k, l + 13 * k), (9 * k, l + 5 * k), (0, l + 5 * k)]
    c |= poly(*[at(*q) for q in blade])
    c |= poly(*[at(-u * .9, v) for u, v in blade]) if two else poly(at(0, l - 3 * k), at(-11 * k, l + 1 * k), at(0, l + 4 * k))
    return c


def foot(x, g=100):
    return poly((x - 7, g), (x - 8, g - 5), (x - 5, g - 10), (x + 5, g - 10), (x + 13, g - 4), (x + 14, g))


def trunk(dx=0, belly=0):
    """Shoulders high and far forward, a narrow seat, the belly over the belt."""
    q = [(26, 72), (18, 56), (17, 40), (24, 26), (38, 18), (54, 18), (64, 28), (66, 40), (62 + belly, 52), (62 + belly, 64), (54, 74), (38, 76)]
    return round_(*[(x + dx, y) for x, y in q])


def skirt(x, y):
    return poly((x - 16, y - 4), (x + 18, y - 4), (x + 20, y + 12), (x + 14, y + 8), (x + 10, y + 18), (x + 3, y + 9), (x - 2, y + 17), (x - 7, y + 9), (x - 15, y + 13))


def fist(x, y, r=8):
    return poly((x - r, y - r * .6), (x - r * .4, y - r), (x + r * .6, y - r), (x + r, y - r * .3), (x + r, y + r * .6), (x + r * .3, y + r), (x - r * .8, y + r * .8))


def legs(near, far, dx=0):
    c = foot(near) | foot(far)
    c |= limb([(34 + dx, 68), ((near + 30 + dx) / 2 - 5, 79), (near, 94)], [21, 17, 12])
    return c | limb([(52 + dx, 68), ((far + 52 + dx) / 2 + 6, 78), (far, 94)], [19, 16, 11])


# --- the warlords, ground at 100 -------------------------------------------------------------------

def w1():
    """Leaning on his axe like a king on a staff, held out ahead; the other fist hangs."""
    c = trunk() | skirt(42, 72) | legs(20, 66)
    c |= limb([(58, 36), (76, 50), (94, 46)], [14, 13, 10]) | fist(98, 45, 7) | axe(99, 45, 0, 38, 1.15, 54)
    c |= limb([(30, 34), (12, 50), (16, 68)], [24, 18, 17]) | fist(18, 76, 10)
    return c | head(68, 26, 1.1, "mane")


def w2():
    """Coming on, the axe over his shoulder."""
    c = trunk(4) | skirt(46, 72) | legs(20, 70, 4)
    c |= axe(76, 56, -52, 72, 1.3, 14) | limb([(38, 36), (44, 62), (70, 60)], [24, 18, 14]) | fist(76, 57, 9)
    return c | head(76, 32, 1.1, "mane")


def w3():
    """A great maul dragged behind."""
    c = trunk(12) | skirt(54, 72) | legs(34, 78, 12)
    c |= limb([(40, 36), (20, 50), (14, 66)], [24, 18, 15]) | fist(12, 70, 8) | limb([(18, 66), (-6, 90)], [5, 5])
    c |= poly((-24, 84), (-8, 74), (6, 92), (0, 101), (-18, 101))
    c |= limb([(70, 40), (88, 56), (102, 46)], [14, 13, 12]) | fist(106, 42, 9)
    return c | head(82, 30, 1.1, "horns")


def w4():
    """A cleaver as big as a door ahead of him, held low, edge down."""
    c = trunk(0, 6) | skirt(42, 74) | legs(24, 60)
    c |= limb([(30, 34), (16, 56), (44, 70)], [24, 19, 15]) | fist(50, 70, 9)
    c |= limb([(44, 74), (72, 62)], [5, 5]) | poly((70, 56), (112, 30), (122, 40), (116, 70), (80, 88), (74, 74), (68, 66))
    return c | head(68, 26, 1.1)


def w5():
    """On his knuckles, an iron mace in the far hand, up."""
    c = round_((16, 78), (8, 64), (12, 46), (26, 30), (46, 22), (62, 28), (70, 42), (64, 58), (50, 66), (36, 82))
    c |= foot(18) | foot(38) | limb([(24, 74), (14, 84), (18, 94)], [20, 16, 12]) | limb([(36, 74), (44, 84), (38, 94)], [18, 15, 11])
    c |= limb([(46, 40), (62, 60), (66, 86)], [24, 18, 18]) | fist(70, 91, 11)
    c |= limb([(62, 42), (92, 50), (100, 30)], [13, 13, 11]) | limb([(97, 40), (106, 0)], [5, 5]) | fist(100, 26, 7)
    c |= poly((96, 2), (92, -8), (100, -12), (108, -22), (112, -12), (122, -8), (116, 0), (118, 10), (108, 8), (100, 12))
    return c | head(74, 34, 1.1, "mane")


def w6():
    """A shield torn off a gate ahead, the axe raised behind."""
    c = trunk(8) | skirt(50, 72) | legs(30, 68, 8)
    c |= limb([(38, 34), (12, 36), (6, 14)], [24, 18, 14]) | fist(6, 10, 8) | axe(6, 10, 16, 30, 1.1, 20)
    c |= poly((90, 30), (102, 24), (108, 58), (102, 98), (92, 98), (88, 60)) | limb([(66, 44), (92, 58)], [12, 10])
    return c | head(72, 28, 1.05, "horns")


def w7():
    """Two hands on a two-edged axe held low across him, about to cut upward."""
    c = trunk(4) | skirt(46, 72) | legs(24, 68, 4)
    c |= axe(54, 72, 62, 58, 1.15, 34, True) | limb([(62, 40), (80, 48), (84, 58)], [14, 13, 11]) | fist(84, 57, 7)
    c |= limb([(34, 34), (18, 54), (40, 74)], [24, 18, 15]) | fist(44, 76, 9)
    return c | head(72, 26, 1.1)


def w8():
    """In his stride, the axe in both hands ahead of him, about to fall: the first one's axe, the second one's weight."""
    c = round_((24, 66), (22, 42), (30, 22), (50, 6), (72, 10), (84, 28), (84, 46), (78, 64), (60, 74), (38, 72))
    c |= foot(79) | limb([(52, 63), (76, 72), (79, 94)], [22, 17, 12]) | limb([(41, 64), (30, 80), (19, 92)], [24, 17, 11])
    c |= poly((8, 86), (24, 84), (36, 100), (6, 92)) | limb([(74, 34), (84, 50), (97, 51)], [14, 13, 11]) | fist(97, 51, 8)
    c |= limb([(49, 30), (36, 51), (55, 67)], [26, 18, 14]) | fist(58, 67, 9) | axe(97, 51, 68, 30, 1.2, 54)
    return c | head(83, 25, .82, "mane")


WARLORDS = [w8, w1, w2, w3, w4, w5, w6, w7]


# --- the grunts, ground at 23 ------------------------------------------------------------------------

def shape(*rows):
    return {(i, j) for j, row in enumerate(rows) for i, ch in enumerate(row) if ch != " "}


GRUNTS = [
    lambda: shape(  # the cleaver raised behind his head
        "   ###                    ",
        "  #####    ##             ",
        "  ######  ####            ",
        "  #######  ########       ",
        "   #######  #########     ",
        "    ####### ##########    ",
        "     ##################   ",
        "      ################    ",
        "      ##############  #   ",
        "       ############# ##   ",
        "      ################    ",
        "     ################     ",
        "    #############         ",
        "    ###############       ",
        "    ################      ",
        "    ###############       ",
        "    #############         ",
        "     ###########          ",
        "     ############         ",
        "    ##### ######          ",
        "    ####   ####           ",
        "   ######  ######         "),
    lambda: shape(  # the cleaver ahead, edge down
        "    ##                    ",
        "  #####                   ",
        " ##############           ",
        " #  ############          ",
        "   #############          ",
        "   ##############         ",
        " ################      ## ",
        "   ########### ##   ##### ",
        "    ############# ####### ",
        "    ##########   ######## ",
        "  ############  ########  ",
        " ############# ########   ",
        " ############  ######     ",
        " ################# #      ",
        " ################         ",
        " #############            ",
        "  ###########             ",
        "  ############            ",
        "  ##### ######            ",
        "  ####   ####             ",
        " ######  ######           "),
    lambda: shape(  # a spiked club on the shoulder
        "  # ##                    ",
        " #######  ##              ",
        " ########  ########       ",
        "  ########  #########     ",
        " # ####### ##########     ",
        "    #################     ",
        "      ################    ",
        "      ############## #    ",
        "       #############      ",
        "      ############        ",
        "     ##############       ",
        "    ################      ",
        "    ###############       ",
        "    ##############        ",
        "    #############         ",
        "     ###########          ",
        "     ############         ",
        "     ####  #####          ",
        "     ####   ####          ",
        "    ######  ######        "),
    lambda: shape(  # an axe held up ahead
        "                 ##       ",
        "   ##            ####     ",
        " #####          ######    ",
        " ############## ######    ",
        " # ############# #####    ",
        "   ############  ###      ",
        "   ############# ##       ",
        " ############### ##       ",
        "   ########### ####       ",
        "    ##############        ",
        "    ##########  ##        ",
        "  ############# ##        ",
        " #################        ",
        " #################        ",
        " ##############           ",
        " ############             ",
        "  ###########             ",
        "  ############            ",
        "  ##### ######            ",
        "  ####   ####             ",
        " ######  ######           "),
    lambda: shape(  # a shield of planks ahead, a knife behind
        "    ##                    ",
        "  #####                   ",
        " ##############           ",
        " #  ############          ",
        "   ############# ###      ",
        "   #################      ",
        " ###################      ",
        "   ########### #####      ",
        "    ################      ",
        "  # ################      ",
        " ###################      ",
        " ###################      ",
        " ###################      ",
        "  ##################      ",
        "   ########### #####      ",
        "   #########    ###       ",
        "   ##########             ",
        "  ##### ######            ",
        "  ####   ####             ",
        " ######  ######           "),
]


def picture(cells, colour=(24, 18, 16, 255)):
    from PIL import Image
    x0, y0 = min(x for x, _ in cells), min(y for _, y in cells)
    im = Image.new("RGBA", (max(x for x, _ in cells) - x0 + 1, max(y for _, y in cells) - y0 + 1))
    for x, y in cells:
        im.putpixel((x - x0, y - y0), colour)
    return im


if __name__ == "__main__":
    import sys
    from PIL import Image
    ims = [picture(f()) for f in WARLORDS + GRUNTS]
    c, x, y = Image.new("RGBA", (560, 330), (150, 140, 120, 255)), 6, 128
    for i, im in enumerate(ims):
        if x + im.width > 554:
            x, y = 6, y + 130 if i < 8 else y
        c.alpha_composite(im, (x, y - im.height)); x += im.width + 10
    c.resize((1960, 1155), 0).save(sys.argv[1])
