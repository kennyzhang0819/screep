"""The small kin of the snow's boss (snow_boss.py), stills at their final size: hunters from under the ice. They share wet hide, bone,
ice and an ember; each has a head and an outline of its own."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from zombie_brush import *
from core import Fig
from snow_boss import BELLY, BN, FUR, HIDE, ICE, LAMP

RAMPS = (HIDE, BN, ICE, LAMP, FUR, BELLY)
X = Place()

# A long skull with a crest swept back, a blade of ice for an arm.
PICKER = [
    "                    ij     ",
    "                     ij    ",
    "   d                 hij   ",
    "   cd bcddd          hhij  ",
    "    cbcdeeddc        ghij  ",
    "  dcccd0000ddc       ghij  ",
    "   bbccd0mocddc      ghi   ",
    "   1abccbbbccdd     fghi   ",
    "  p122abcbbabcc    fghi    ",
    " qrs123322110a    2fgi     ",
    " qrst0123333344d 2344      ",
    "pqrs210112223330123440     ",
    " pqr344310uvwx0123442      ",
    " 1p1234420uvwx1234421      ",
    " 10012344320vw1222210      ",
    " 0 0k12343300uv00  c       ",
    "   1l2123430uw  cd         ",
    "   13k012220v10            ",
    "   134310 123441           ",
    "   02442  0123441          ",
    "    1232    1233           ",
    "   12331   12340           ",
    "   2344cd  2344cd          ",
]
# All jaw: a round head without a mask, two teeth standing up out of the lip, and the lamp.
LAMPLING = [
    "        23444            ",
    "      123   344          ",
    "      12       3         ",
    "     12         3        ",
    "    2333        33       ",
    "  12344433     lmml      ",
    "  1bcdeed44   lmoonl     ",
    " 123cdee0003  lmoonm     ",
    " 12230mo0234  klnmml     ",
    " 1k2230033344  k lk      ",
    " 1lk122233333    k       ",
    " 0k1l10000d00d           ",
    "  001k2333d333d          ",
    "   0112uvwwwx43          ",
    " 34001uvvwwwwv0          ",
    "3 12310uuuvvu0           ",
    "  123441000023344cd      ",
    "  01233440 012233  d     ",
    "   01233uvw0  c d        ",
    "    12440 2344           ",
    "    1233  1233           ",
    "   2344cd2344cd          ",
]


def dots(rows):
    f = Fig()
    f.g(0, 0, rows, *RAMPS)
    return f


def picture(f):
    if isinstance(f, Zed):
        g = Fig()
        dict.update(g._px, f.px)
        f = g
    im = f.render(140, 40)
    return im.crop(im.getbbox())


def foot(c, x, y, w, step=3):
    c.slab(X, [(x, y - 4), (x + w * .6, y - 5), (x + w, y - 1), (x + w, y + 1), (x - 1, y + 1)], HIDE, step)
    for i in (.35, .75):
        c.dots(BN, 4, (x + w * i, y), (x + w * i + 1, y)); c.dots(BN, 3, (x + w * i + 1, y + 1))


def speckle(c, x0, y0, x1, y1, n):
    for i in range(n):
        x, y = round(x0 + (x1 - x0) * rnd(i, 7, 1)), round(y0 + (y1 - y0) * rnd(i, 7, 2))
        if c.px.get((x, y), ("", 0))[0] == HIDE and c.px.get((x + 1, y), ("", 0))[0] == HIDE:
            c.dots(ICE, 4, (x, y)); c.dots(ICE, 3, (x + 1, y))


def charger():
    """A bull seal with a wall of bone for a face, and ice packed on that."""
    c = Zed()
    far = Zed()
    far.flesh(X, [([(27, 16), (34, 16), (35, 24), (33, 32), (29, 32), (28, 24)], HIDE, 4, 0), ([(13, 18), (20, 19), (19, 26), (21, 32), (17, 32), (14, 26)], HIDE, 4, 0)], base=2.4)
    foot(far, 29, 32, 7); foot(far, 16, 32, 7)
    c.stamp(far.dimmer())
    c.flesh(X, [([(8, 24), (3, 22), (-2, 16), (-4, 9), (0, 11), (5, 16), (11, 17)], HIDE, 4, 0)], base=2.6)
    c.slab(X, [(-4, 11), (-8, 4), (-3, 6), (0, 2), (1, 8), (4, 7), (0, 13)], BELLY, 3)
    c.stroke(X, [(-3, 10), (-7, 5)], HIDE, 3); c.stroke(X, [(-1, 10), (0, 4)], HIDE, 3)
    c.flesh(X, [
        ([(1, 20), (4, 12), (12, 9), (23, 12), (23, 23), (13, 25), (5, 25)], HIDE, 8, 0),
        ([(9, 23), (20, 21), (31, 20), (30, 25), (18, 27)], BELLY, 4, 1),
        ([(14, 14), (19, 4), (29, 1), (37, 7), (37, 19), (29, 24), (19, 22)], HIDE, 10, 4)], base=2.6, gain=3.1, grain=.3)
    for u in (13, 17, 21):
        c.crack(X, (u, 23), (u + 1, 26))
    c.crack(X, *smooth([(10, 12), (13, 18), (12, 26)], 5, False)); c.crack(X, *smooth([(15, 13), (18, 19), (17, 27)], 5, False))
    c.flesh(X, [([(1, 16), (9, 14), (14, 20), (12, 26), (7, 28), (2, 24)], HIDE, 7, 1), ([(3, 24), (11, 23), (10, 28), (12, 34), (5, 34), (4, 29)], HIDE, 4, 1)], base=3.0, gain=3.1, grain=.2)
    foot(c, 4, 34, 9)
    speckle(c, 2, 14, 13, 26, 9)
    c.flesh(X, [([(21, 11), (30, 9), (35, 17), (32, 25), (25, 26), (20, 19)], HIDE, 8, 2), ([(24, 22), (31, 22), (30, 28), (32, 34), (24, 34), (25, 28)], HIDE, 4, 0)], base=2.8, gain=3.2, grain=.2)
    c.spine(X, [(27, 27), (22, 26), (19, 22)], 4, 1, ICE, 3, 5)
    c.slab(X, [(23, 26), (27, 24), (29, 27), (28, 31), (24, 31)], ICE, 3); c.slab(X, [(28, 25), (32, 24), (34, 28), (32, 31), (29, 30)], ICE, 4)
    c.seam(X, [(24, 14), (23, 17), (26, 20), (25, 23)], LAMP, 4, 1)
    foot(c, 23, 34, 11)
    for i in range(26):
        x, row = 13 + (i % 9) * 2.6, i // 9
        top = 11 - 9 * math.sin(max(0, min(1, (x - 10) / 18)) * 1.57) + (max(0, x - 31) * .6)
        c.tuft(X, (x + 3, top + 7 - row * 3.4), 172 - (x - 13) * 2.4 + 24 * (rnd(i, 3, 1) - .5) + row * 14, 6.5 + 2 * rnd(i, 5, 1), 3.6, FUR, 2 + row - (rnd(i, 6, 1) > .7), .15, 1)
    c.flesh(X, [([(30, 8), (38, 11), (46, 13), (47, 22), (40, 21), (33, 21)], HIDE, 6, 0)], base=2.6, gain=3.1, grain=.2)
    for u in (36, 39):
        c.crack(X, (u, 11), (u + 1, 15), (u, 20))
    for i, (u, v) in enumerate(((32, 9), (35, 10), (38, 11))):
        c.tuft(X, (u + 3, v + 1), 160 + i * 6, 7, 3.6, FUR, 4 - i % 2, .15, 1)
    h = Zed()
    h.flesh(X, [([(33, 14), (39, 11), (45, 16), (46, 26), (41, 30), (34, 27)], HIDE, 6, 0)], base=2.6, gain=3, grain=.2)
    h.stroke(X, [(38, 26), (42, 27), (46, 26)], HIDE, 0)
    h.slab(X, [(33, 8), (40, 5), (47, 8), (52, 15), (53, 23), (49, 28), (46, 24), (45, 17), (40, 14), (34, 14)], BN, 3, ((40, 5), (51, 27)))
    h.slab(X, [(45, 6), (51, 10), (55, 17), (55, 24), (51, 28), (50, 20), (48, 13)], ICE, 4, ((46, 7), (54, 26)))
    h.spine(X, [(49, 11), (54, 9), (57, 5)], 4.4, 1, ICE, 3, 5); h.spine(X, [(53, 19), (57, 18), (60, 15)], 4, 1, ICE, 3, 5)
    h.spine(X, [(36, 10), (32, 6), (27, 6)], 4, 1, BN, 3, 5)
    h.crack(X, (41, 7), (43, 10), (42, 13)); h.crack(X, (47, 16), (48, 20), (47, 23))
    h.rows_of_letters(X, (38, 16), ["00000 ", "00mo00", " 0000 "], HIDE, ICE, FUR, LAMP, dark=0)
    h.crack(X, (42, 23), (41, 25), (43, 26)); h.crack(X, (39, 13), (43, 14))
    for x in (34, 37, 40):
        h.seam(X, [(x + 1, 21), (x, 23), (x, 26)], LAMP, 3, 2)
    speckle(h, 34, 20, 46, 26, 8)
    h.spine(X, [(43, 29), (47, 30), (48, 26)], 2.6, 1, BN, 4, 5)
    c.stamp(h, (9, 2))
    return c


def flyer(down=True):
    """A ray that left the water: two great fins that beat, a head flat as a wedge, the ember in its tail."""
    c = Zed()

    def fin(front, back, tip, rim, dark, way=1):
        # a sheet of skin: thick at its leading edge, thin and torn at the other
        f = Zed()
        lead = smooth([front, ((front[0] + tip[0]) / 2 + 4, (front[1] + tip[1]) / 2 - 2 * way), tip], 6, False)
        f.slab(X, lead + rim + [back], HIDE, 2 - dark)
        f.slab(X, [(x - 2.4, y + 3 * way) for x, y in lead[2:-3]] + [((x + back[0]) / 2, (y + back[1]) / 2) for x, y in rim] + [(back[0] + 2, back[1] - 2 * way)], BELLY, 3 - dark, dark=0)
        for x, y in rim[::2]:
            f.stroke(X, [((front[0] + back[0]) / 2, (front[1] + back[1]) / 2), (x, y)], HIDE, 3 - dark)
            f.dots(ICE, 4 - dark, (x, y))
        f.spine(X, lead[::3] + [tip], 4.4, 1.4, HIDE, 3 - dark, 4 - dark)
        f.dots(ICE, 5 - dark, tip)
        return f
    if down:
        c.stamp(fin((31, 19), (20, 20), (37, 36), [(32, 33), (30, 29), (26, 29), (24, 25)], 1, -1))
    else:
        c.stamp(fin((30, 16), (18, 17), (31, -5), [(26, 1), (24, 6), (20, 6), (20, 11)], 1))
    c.spine(X, [(17, 19), (7, 20), (-1, 17), (-7, 19)], 5, 1.4, HIDE, 2, 4)
    c.rows_of_letters(X, (-11, 17), [" lm ", "lnol", "lmnl", " kl "], HIDE, ICE, FUR, LAMP)
    c.flesh(X, [([(10, 18), (18, 14), (28, 14), (33, 18), (28, 23), (17, 23)], HIDE, 5, 0), ([(14, 22), (22, 21), (31, 20), (28, 25), (19, 25)], BELLY, 3, 1)], base=2.8, gain=3, grain=.2)
    if not down:
        c.stamp(fin((28, 18), (12, 20), (4, -9), [(4, -1), (1, 1), (3, 6), (-1, 9), (3, 12), (1, 16), (6, 17)], 0))
    for i in range(3):
        c.seam(X, [(21.4 + i * 3, 18), (20 + i * 3, 20), (21 + i * 3, 22)], LAMP, 4, 2)
    c.rows_of_letters(X, (29, 13), [
        "  cd         ",
        " bcddd       ",
        "123bcddddc   ",
        "12330mocdddd ",
        "1223300bbccdd",
        " 011222200a0 ",
        "  0112333344 ",
        "   uuvvwd0   ",
    ], *RAMPS)
    # lobes that steer food to the mouth, and a keel
    c.spine(X, [(31, 21), (37, 24), (42, 22)], 3.4, 1.2, HIDE, 3, 5)
    if down:
        c.stamp(fin((28, 23), (10, 20), (9, 43), [(8, 37), (4, 35), (6, 31), (0, 29), (4, 26), (1, 22), (6, 21)], 0, -1))
        return c
    c.slab(X, [(17, 24), (24, 24), (18, 30), (15, 31)], HIDE, 3, ((22, 24), (16, 31)))
    c.dots(ICE, 5, (15, 31)); c.dots(ICE, 4, (16, 30))
    return c


def nest(broken=False):
    """A hole in the ice, what they caught frozen in at its edge, and a lamp that something below holds up."""
    c = Zed()
    # the far edge, then the water
    for pts, s in (([(4, 34), (8, 25), (15, 24), (18, 34)], 2), ([(17, 34), (20, 22), (29, 24), (30, 34)], 2), ([(29, 34), (34, 26), (43, 27), (46, 35)], 3)):
        if broken:
            pts = [(x, y if y > 32 else y + 6) for x, y in pts]
        c.slab(X, pts, ICE, s, (pts[1], pts[3]))
    c.slab(X, [(4, 36), (12, 32), (38, 32), (48, 36), (42, 42), (10, 42)], "s_hide", 1)
    c.stroke(X, [(14, 36), (22, 36)], ICE, 2); c.stroke(X, [(30, 38), (39, 38)], ICE, 1)
    if not broken:
        c.spine(X, [(24, 39), (20, 26), (22, 12), (32, 4), (42, 8), (44, 14)], 8, 2.4, HIDE, 2, 4)
        for x, y, d in ((20, 27, 190), (19, 20, 195), (21, 13, 210), (26, 6, 235), (33, 3, 260)):
            c.spine(X, [(x, y), (x + 5 * math.cos(math.radians(d)), y + 5 * math.sin(math.radians(d)))], 3.4, 1, BN, 3, 5)
        c.seam(X, [(23, 33), (22, 28), (23, 22)], LAMP, 4, 1)
        c.flesh(X, [([(39, 18), (44, 14), (50, 18), (51, 25), (46, 31), (40, 28), (38, 23)], LAMP, 7, 0)], base=2.6, gain=2.4)
        c.slab(X, [(44, 19), (48, 19), (49, 25), (45, 28), (42, 24)], LAMP, 5, dark=0)
        c.slab(X, [(40, 12), (47, 12), (51, 18), (47, 17), (43, 18), (38, 19)], HIDE, 3)
        for x, l in ((41, 6), (45, 9), (49, 6)):
            c.spine(X, [(x, 28), (x - 1, 29 + l * .5), (x, 29 + l)], 2, 1, LAMP, 2, 4)
    else:
        c.spine(X, [(24, 40), (21, 31), (24, 24)], 8, 5, HIDE, 2, 3)
        c.slab(X, [(19, 26), (20, 21), (23, 24), (25, 19), (27, 23), (29, 21), (28, 27), (24, 28)], HIDE, 3)
        c.slab(X, [(21, 25), (24, 23), (27, 25), (25, 27)], LAMP, 1, dark=0)
        c.spine(X, [(34, 40), (42, 33), (52, 36), (58, 42)], 5, 2, HIDE, 2, 3)
        c.flesh(X, [([(56, 38), (62, 37), (66, 42), (63, 47), (56, 46)], LAMP, 5, 0)], base=1.6, gain=1.6, hi=2)
        c.crack(X, (59, 39), (61, 42), (60, 45))
    # the catch: a guard, standing in the ice as it found him
    P = Place((8, 42), -24 if broken else -5)
    c.slab(P, [(-8, 4), (-9, -14), (-4, -23), (4, -22), (9, -12), (8, 4)], ICE, 3, ((-3, -23), (-1, 4)))
    x, y = P((-4, -17))
    c.rows_of_letters(X, (x, y), [" 1212  ", "123231 ", "1100000", " 1bb0b0", " 0bbbb ", "  FGG0 ".replace("G", "g"), " FggggF", " Fgfgbb", " FggFF ", " FfFf  "], "hair", "skin", "mech_dark", dark=0)
    c.stroke(P, [(5, -18), (6, -10)], ICE, 5); c.stroke(P, [(-6, -14), (-5, -6)], ICE, 5)
    if broken:
        c.crack(P, (-8, -9), (-3, -7), (0, -10), (4, -6), (8, -8)); c.crack(P, (0, -10), (-1, -16), (2, -22)); c.crack(P, (-3, -7), (-5, 1))
    # the near edge: floes pushed up from below, no two alike
    for i, (pts, s) in enumerate((
            ([(-4, 46), (-7, 38), (0, 37), (6, 41), (8, 48), (0, 49)], 3), ([(6, 48), (8, 40), (15, 38), (20, 42), (19, 50), (10, 51)], 4),
            ([(18, 50), (20, 43), (28, 41), (33, 44), (31, 51), (22, 52)], 3), ([(30, 51), (33, 41), (40, 34), (44, 36), (43, 46), (38, 51)], 4),
            ([(42, 49), (43, 41), (50, 37), (54, 40), (52, 47), (46, 50)], 3))):
        c.slab(X, pts, ICE, s, (pts[1], pts[4]))
        c.crack(X, (pts[2][0], pts[2][1] + 2), (pts[2][0] + 1, pts[2][1] + 5), (pts[2][0] - 1, pts[2][1] + 7))
    for x, y in ((-6, 48), (3, 50), (14, 52), (26, 53), (36, 52), (48, 50)):
        c.tuft(X, (x + 4, y), 178, 9, 3, FUR, 4, 0, 1)
    if not broken:
        for (x, y), (ramp, s) in list(c.px.items()):
            if ramp == ICE and s >= 4 and math.dist((x, y), (45, 24)) < 19 + 5 * rnd(x // 3, y // 2, 2):
                c.px[x, y] = ("s_bone_w", s)
    return c


KIN = {"picker": lambda: dots(PICKER), "lampling": lambda: dots(LAMPLING), "charger": charger, "flyer": flyer, "flyer_up": lambda: flyer(False), "nest": nest, "nest_broken": lambda: nest(True)}


def still(name):
    return picture(KIN[name]())


if __name__ == "__main__":
    for k in KIN:
        still(k).save(os.path.join(sys.argv[1], k + ".png"))
