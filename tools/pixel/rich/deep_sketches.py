"""The black shapes the people of the deep were chosen from: eight Sea Kings and five Tidemen, at the size they have in the game."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from orc_sketches import fist, limb, picture, poly, round_, shape


def head(x, y, k=1.0, crown="coral", beard=True):
    """The family's head as a shape, the neck at (x, y): a blunt fish skull, thick lips, the underlip ahead, a fan of gill behind."""
    p = lambda *q: [(x + u * k, y + v * k) for u, v in q]
    c = round_(*p((-10, 4), (-11, -8), (-3, -16), (8, -15), (17, -9), (22, -3), (23, 2), (18, 5), (22, 7), (21, 12), (12, 15), (-2, 13)))
    c |= poly(*p((-6, -6), (-20, -12), (-17, -5), (-22, 0), (-16, 2), (-18, 8), (-6, 6)))
    if crown == "coral":
        for a, b, t in (((-6, -12), (-12, -24), (-20, -29)), ((-1, -14), (-2, -28), (-8, -37)), ((5, -14), (10, -26), (8, -36)), ((10, -12), (18, -21), (24, -22))):
            c |= limb(p(a, b, t), [5 * k, 4 * k, 1.6 * k])
        for a, b in (((-11, -22), (-18, -19)), ((-2, -26), (4, -32)), ((9, -24), (16, -29))):
            c |= limb(p(a, b), [3 * k, 1.4 * k], 2)
    elif crown == "fin":
        c |= poly(*p((12, -13), (6, -24), (2, -19), (-4, -29), (-7, -21), (-15, -27), (-14, -16), (-21, -16), (-9, -6)))
    if beard:
        for i in range(5):
            u = 2 + i * 4
            c |= limb(p((u, 10), (u + 2, 20), (u - 2 + i % 2 * 5, 30 - i * 2)), [6 * k, 5 * k, 1.4 * k])
    return c


def trident(x, y, deg, ahead, back, k=1.0):
    """Its shaft through (x, y), three barbed points ahead."""
    a = math.radians(deg)
    d, n = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
    at = lambda u, v: (x + d[0] * u + n[0] * v, y + d[1] * u + n[1] * v)
    c = poly(at(-back, -1.8), at(ahead, -1.8), at(ahead, 1.8), at(-back, 1.8))
    c |= poly(at(ahead - 3 * k, -3 * k), at(ahead + 3 * k, -11 * k), at(ahead + 7 * k, -11 * k), at(ahead + 5 * k, -3 * k), at(ahead + 5 * k, 3 * k), at(ahead + 7 * k, 11 * k), at(ahead + 3 * k, 11 * k), at(ahead - 3 * k, 3 * k))
    for v, l in ((-10, 24), (0, 30), (10, 24)):
        c |= poly(at(ahead + 3 * k, (v - 1.6) * k), at(ahead + (l - 8) * k, (v - 1.6) * k), at(ahead + (l - 9) * k, (v - 4) * k), at(ahead + l * k, v * k), at(ahead + (l - 9) * k, (v + 4) * k), at(ahead + (l - 8) * k, (v + 1.6) * k), at(ahead + 3 * k, (v + 1.6) * k))
    return c


def fluke(x, y, deg, k=1.0):
    a = math.radians(deg)
    d, n = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
    at = lambda u, v: (x + k * (d[0] * u + n[0] * v), y + k * (d[1] * u + n[1] * v))
    return poly(at(-3, -4), at(8, -7), at(18, -20), at(21, -14), at(27, -15), at(20, -3), at(24, 3), at(19, 6), at(24, 18), at(17, 15), at(13, 20), at(7, 7), at(-3, 4))


def tail(points, widths):
    return limb(points, widths)


# --- the Sea Kings, ground at 100 -----------------------------------------------------------------------

def k1():
    """Risen on a heavy tail, the trident levelled in both hands."""
    c = tail([(60, 62), (60, 84), (40, 90), (18, 88), (4, 74)], [38, 32, 22, 14, 7]) | fluke(4, 72, -112)
    c |= round_((42, 70), (38, 50), (44, 30), (60, 20), (76, 26), (84, 42), (82, 60), (74, 74), (56, 78))
    c |= limb([(54, 34), (40, 54), (60, 66)], [22, 17, 13]) | limb([(76, 38), (90, 52), (100, 48)], [14, 12, 10]) | trident(80, 57, -14, 32, 46, .95) | fist(62, 65, 7) | fist(100, 51, 6)
    return c | head(82, 28, .82)


def k2():
    """On two legs, striding, the trident over his shoulder to throw."""
    c = round_((26, 70), (22, 48), (32, 28), (50, 18), (68, 26), (74, 44), (70, 64), (56, 76), (36, 76))
    c |= limb([(36, 68), (28, 82), (18, 94)], [22, 16, 11]) | limb([(58, 68), (74, 78), (74, 94)], [20, 16, 11])
    c |= poly((6, 100), (12, 90), (22, 90), (30, 100)) | poly((64, 100), (70, 90), (80, 90), (92, 100))
    c |= limb([(38, 34), (20, 28), (18, 10)], [22, 16, 12]) | fist(18, 7, 7) | trident(18, 6, 8, 62, 22, .9) | limb([(66, 40), (84, 48), (94, 40)], [13, 11, 9])
    return c | head(72, 32, .82, "fin")


def k3():
    """Sitting back on his coil, the trident planted beside him."""
    c = tail([(50, 60), (66, 84), (44, 92), (18, 90), (10, 72), (22, 60)], [40, 30, 22, 18, 12, 5]) | fluke(22, 60, -50, .8)
    c |= round_((32, 68), (28, 48), (36, 28), (52, 20), (68, 26), (76, 44), (72, 62), (56, 74))
    c |= limb([(68, 40), (84, 52), (98, 44)], [14, 12, 10]) | fist(100, 43, 6) | trident(101, 40, -90, 26, 58, .9)
    c |= limb([(44, 36), (30, 56), (46, 70)], [22, 16, 13]) | fist(48, 72, 7)
    return c | head(74, 28, .82)


def k4():
    """A walrus of a man on his knuckles, the trident dragged."""
    c = round_((12, 88), (12, 62), (28, 38), (52, 24), (76, 32), (82, 54), (72, 76), (46, 92), (22, 98))
    c |= limb([(70, 50), (80, 70), (78, 92)], [22, 17, 15]) | fist(82, 93, 9) | tail([(20, 86), (4, 94), (-12, 86)], [26, 14, 6]) | fluke(-12, 84, -140, .8)
    c |= limb([(44, 44), (34, 66), (40, 80)], [22, 16, 13]) | trident(40, 80, 170, 34, 40, .9)
    return c | head(86, 42, .85)


def k5():
    """Reared up on the coil, the trident high in both hands, about to come down."""
    c = tail([(48, 66), (54, 88), (34, 92), (12, 90), (-4, 78)], [36, 30, 20, 13, 6]) | fluke(-4, 76, -120)
    c |= round_((32, 72), (28, 52), (34, 34), (50, 24), (66, 30), (72, 46), (70, 62), (60, 76), (42, 80))
    c |= limb([(44, 38), (34, 18), (48, 4)], [20, 15, 12]) | limb([(64, 36), (74, 20), (68, 2)], [13, 11, 9]) | trident(56, 2, 24, 40, 40, .95) | fist(47, -2, 6) | fist(68, 7, 6)
    return c | head(72, 38, .8, "coral", False)


def k6():
    """On two legs, broad, a shell for a shield, the trident couched."""
    c = round_((24, 72), (18, 50), (26, 28), (46, 16), (66, 22), (76, 42), (74, 62), (62, 78), (36, 80))
    c |= limb([(36, 70), (28, 84), (28, 94)], [22, 17, 13]) | limb([(60, 70), (68, 82), (66, 94)], [20, 16, 12]) | poly((16, 100), (22, 90), (34, 90), (42, 100)) | poly((56, 100), (62, 90), (72, 90), (84, 100))
    c |= round_((80, 40), (92, 34), (102, 46), (104, 64), (96, 80), (84, 78), (80, 60)) | limb([(38, 36), (24, 54), (40, 66)], [22, 17, 13]) | trident(42, 68, -4, 66, 40, .8)
    return c | head(72, 28, .8, "fin")


def k7():
    """Swimming low over the ground, tail behind, the trident far ahead."""
    c = tail([(50, 62), (32, 78), (12, 82), (-10, 70), (-22, 54)], [36, 28, 20, 12, 6]) | fluke(-22, 52, -118)
    c |= round_((36, 70), (36, 50), (50, 36), (68, 32), (82, 42), (84, 58), (72, 72), (52, 80)) | poly((40, 74), (60, 78), (52, 100), (40, 100), (30, 88))
    c |= limb([(58, 48), (56, 72), (76, 80)], [20, 15, 12]) | trident(80, 76, -8, 30, 44, .9) | fist(78, 79, 7) | limb([(80, 52), (94, 66), (102, 72)], [12, 10, 9])
    return c | head(88, 44, .8, "coral", False)


def brow(x, y, k=1.0, back=True):
    """The second head: small, a rock of a brow, a heavy underjaw, feelers that hang clear, a comb of spines laid back."""
    p = lambda *q: [(x + u * k, y + v * k) for u, v in q]
    c = poly(*p((-12, 6), (-13, -6), (-7, -14), (4, -15), (14, -12), (21, -8), (21, -4), (17, -2), (23, 3), (22, 6), (17, 7), (24, 9), (23, 14), (14, 18), (0, 16)))
    if back:
        c |= poly(*p((8, -13), (-6, -26), (-4, -17), (-20, -26), (-14, -14), (-29, -17), (-16, -5), (-26, -2), (-10, 4)))
    for u, l, b in ((2, 26, -4), (8, 30, 2), (14, 25, 6), (20, 17, 6)):
        c |= limb(p((u, 12), (u + b * .3, 12 + l * .5), (u + b, 12 + l)), [6 * k, 5 * k, 1.4 * k])
    return c


def coil(tip=True):
    """Two rolls of tail, one on the other, its end coming round behind him."""
    c = round_((8, 100), (3, 93), (10, 86), (34, 82), (64, 82), (86, 86), (92, 94), (88, 100)) | round_((26, 87), (24, 79), (36, 73), (58, 72), (74, 76), (78, 83), (68, 89), (38, 90))
    return c | (limb([(14, 93), (-2, 92), (-12, 82), (-11, 70)], [15, 12, 8, 5]) | fluke(-11, 70, -80, .9) if tip else set())


def chest(lean=0, up=0):
    """A deep chest in profile, a narrow waist, the neck rising out of the shoulders."""
    q = [(42, 80), (38, 68), (28, 56), (24, 44), (30, 33), (44, 26), (62, 24), (76, 26), (86, 34), (90, 46), (84, 58), (74, 68), (72, 80)]
    return round_(*[(x + lean * (80 - y) / 50, y - up * (80 - y) / 50) for x, y in q])


HAND = ((104, 40), (108, 30), (112, 32), (113, 38), (122, 35), (123, 38), (115, 43), (122, 47), (120, 50), (111, 49), (104, 50))


def k8():
    """The trident level over his head, drawn back to strike, the free hand open ahead."""
    c = coil() | chest(0, 8) | limb([(42, 33), (15, 35), (11, 2)], [26, 20, 14]) | fist(11, -4, 7) | trident(11, -4, 0, 88, 30, .95)
    c |= limb([(80, 34), (95, 50), (107, 41)], [17, 14, 9]) | poly(*[(x + 1, y - 4) for x, y in HAND])
    return c | brow(84, 20, .74)


def k9():
    """Leaning back for the blow, the trident steep behind him."""
    c = coil() | chest(-12) | limb([(32, 40), (6, 34), (4, 8)], [28, 20, 14]) | fist(4, 2, 7) | trident(4, 1, -24, 66, 36, .95)
    c |= limb([(70, 40), (90, 52), (104, 45)], [17, 14, 9]) | poly(*HAND)
    return c | brow(74, 28, .72)


def k10():
    """Leaning into the throw, the trident far back and rising."""
    c = coil() | chest(10) | limb([(50, 40), (22, 46), (6, 26)], [28, 20, 14]) | fist(3, 21, 7) | trident(3, 20, -10, 98, 26, .95)
    c |= limb([(90, 42), (104, 56), (114, 47)], [17, 14, 9]) | poly(*[(x + 8, y + 2) for x, y in HAND])
    return c | brow(94, 33, .7)


def k11():
    """Upright as a pillar, the trident at his side, the hand commanding."""
    c = coil() | chest(0, 6) | limb([(40, 36), (16, 48), (10, 28)], [28, 20, 14]) | fist(10, 24, 7) | trident(10, 24, -86, 22, 66, .95)
    c |= limb([(80, 36), (96, 44), (108, 38)], [17, 14, 9]) | poly((104, 33), (124, 33), (124, 37), (114, 39), (113, 45), (104, 44))
    return c | brow(84, 21, .72)


KINGS = [k8, k9, k10, k11, k1, k2, k3, k5]

TIDEMEN = [
    lambda: shape(  # the trident levelled, a lunge
        "    # #                       ",
        "   #####                      ",
        "  #########                   ",
        " ###########                  ",
        "############                  ",
        " ############            ###  ",
        "  ###########          ####   ",
        "    #######  #         #  ### ",
        "   ###################  ##### ",
        "  ######### ###########  ###  ",
        " #############         ####   ",
        " ##########              ###  ",
        " #########                    ",
        "  #########                   ",
        "  ##########                  ",
        " ####   ####                  ",
        " ###     ###                  ",
        "####     #####                "),
    lambda: shape(  # upright beside him
        "               # # #",
        "               # # #",
        "    # #        # # #",
        "   #####       #####",
        "  #########      #  ",
        " ###########     #  ",
        "############     #  ",
        " ############    #  ",
        "  ###########    #  ",
        "    #######      #  ",
        "   ##############   ",
        "  ########## #####  ",
        " ##########      #  ",
        " ##########      #  ",
        " #########       #  ",
        "  #########      #  ",
        " ####  ####      #  ",
        " ###    ###      #  ",
        "#####   #####    #  "),
    lambda: shape(  # over his head, to throw
        "                       ### ",
        "                     ###   ",
        " ##                 # ####",
        "####################  ### ",
        "###    # #           ###  ",
        " ##   #####            ### ",
        " ### #########             ",
        "  ## ##########            ",
        "  #############            ",
        "    ############           ",
        "     ###########           ",
        "     #######  ##           ",
        "    ############           ",
        "    #########              ",
        "    ########               ",
        "    #########              ",
        "   ####  ####              ",
        "   ###    ###              ",
        "  ####    #####            "),
    lambda: shape(  # crouched behind a shell
        "    # #                  ",
        "   #####                 ",
        "  #########    ##        ",
        " ###########  ####       ",
        "############ ######   ## ",
        " ############ ##### ###  ",
        "  ########### ##########",
        "    ####### ######  ###  ",
        "   ##############     ## ",
        "  ########## ####        ",
        " ##########   ##         ",
        " ##########              ",
        "  #########              ",
        " ###########             ",
        " ####   ####             ",
        "####    #####            "),
    lambda: shape(  # bent, dragging it
        "        # #        ",
        "      ######       ",
        "     ##########    ",
        "    ############   ",
        "   #############   ",
        "   ##############  ",
        "  ##############   ",
        "  ###########  #   ",
        "  ##########  ##   ",
        " ##############    ",
        " ##########        ",
        "# #########        ",
        "############       ",
        "### ##  ####       ",
        "## ###  #####      "),
]

if __name__ == "__main__":
    from PIL import Image
    ims = [picture(f()) for f in KINGS[:4]]
    c, x, y = Image.new("RGBA", (700, 170), (150, 140, 120, 255)), 6, 138
    for i, im in enumerate(ims):
        if x + im.width > 694:
            x, y = 6, y + 140
        c.alpha_composite(im, (x, y - im.height)); x += im.width + 10
    c.resize((2100, 510), 0).save(sys.argv[1])
