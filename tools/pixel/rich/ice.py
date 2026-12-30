"""The hunters from under the ice, the kin of the Lamp Hunter (ice_hunter.py), and all they do, drawn at the size they have in the game
(docs/images/snow-family.png). They share wet blue-black hide, bone, ice and an ember; each has a head and an outline of its own. Every part is
drawn once and only moved, turned or bent; the first frame of `idle` is the still the owner approved, to the pixel.

python -I tools/pixel/rich/ice.py out.png            the board
python -I tools/pixel/rich/ice.py out.png ice_ray    all clips of one
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import core
import ice_hunter
from beast_rhino_relief import limb, turn
from core import Fig
from orcs import step, swung
from zombie_brush import *
from ice_hunter import BELLY, BN, FUR, HIDE, ICE, LAMP  # after the zombies', whose hide has the same name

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


def under(parts, order):
    """What a part needs behind those that lie on it, so that nothing opens when they move: its own edge, two pixels on, a step darker."""
    out = {}
    for i, name in enumerate(order):
        its, over = dict(parts[name]), {q for o in order[i + 1:] for q in parts[o]}
        for _ in range(2):
            for (x, y), (r, s) in list(its.items()):
                for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if q in over and q not in its:
                        its[q] = (r, max(1, s - 1) if r == HIDE else max(1, min(3, s - 1)))
        out[name] = Zed(its)
    return out


def cut(rows, who, order):
    """A figure in letters, cut into its parts by `who(x, y, material)`."""
    parts = {k: {} for k in order}
    for (x, y), c in core.keyed(rows, RAMPS).items():
        parts[who(x, y, c[0] if isinstance(c, tuple) else "")][x, y] = c if isinstance(c, tuple) else (HIDE, 0)
    return under(parts, order)


def put(c, part, d, pivot=None, deg=0):
    p = swung(part, pivot, deg) if deg else part
    c.px.update({(x + d[0], y + d[1]): v for (x, y), v in p.px.items()})


def add(*a):
    return sum(q[0] for q in a), sum(q[1] for q in a)


PICKER_IS = ("far_leg", "near_leg", "body", "head", "arm")


def _picker(x, y, m):
    if y >= 17:
        return "near_leg" if x <= 10 else "far_leg"
    if x >= 15 and (y <= 13 or y == 14 and m == HIDE):
        return "arm"
    if y <= 8 or y == 9 and x >= 5 or y == 10 and x >= 6 or y == 11 and x >= 9:
        return "head"
    return "body"


P_PARTS = cut(PICKER, _picker, PICKER_IS)


def picker(d=(0, 0), head=(0, 0), arm=0, near=(0, 0), far=(0, 0), reach=(0, 0)):
    """`arm`: how far the blade is swung about the shoulder, `reach`: moved with it."""
    c = Zed()
    put(c, P_PARTS["far_leg"], far); put(c, P_PARTS["near_leg"], near)
    put(c, P_PARTS["body"], d)
    put(c, P_PARTS["head"], add(d, head))
    put(c, P_PARTS["arm"], add(d, reach), (15, 12), arm)
    return c


LAMPLING_IS = ("far_leg", "near_leg", "body", "stalk", "head", "arm", "lamp")


def _lampling(x, y, m):
    if y >= 19:
        return "near_leg" if x <= 9 else "far_leg"
    if x >= 12 and 5 <= y <= 11 and (m == LAMP or x >= 16):
        return "lamp"
    if y <= 3 or y == 4 and x >= 13:
        return "stalk"
    if y <= 13 or y <= 12:
        return "head"
    if y >= 16 and x >= 11:
        return "arm"
    return "body"


L_PARTS = cut(LAMPLING, _lampling, LAMPLING_IS)


def lampling(d=(0, 0), head=(0, 0), lamp=(0, 0), arm=0, near=(0, 0), far=(0, 0), flare=0, motes=()):
    """`lamp`: how far it swings, `flare`: how bright it burns, `motes`: sparks about it."""
    c = Zed()
    put(c, L_PARTS["far_leg"], far); put(c, L_PARTS["near_leg"], near)
    put(c, L_PARTS["body"], d)
    top = add(d, head)
    c.px.update({(x + top[0] + round(lamp[0] * max(0, x - 8) / 9), y + top[1]): v for (x, y), v in L_PARTS["stalk"].px.items()})
    put(c, L_PARTS["head"], top)
    put(c, L_PARTS["arm"], d, (11, 17), arm)
    put(c, L_PARTS["lamp"], add(top, lamp))
    x0, y0 = 15 + top[0] + lamp[0], 7 + top[1] + lamp[1]
    for x, y, s in {0: (), 1: ((0, 0, 5), (1, 0, 5), (0, 1, 5), (1, 1, 5)), 2: ((-1, 0, 5), (0, -1, 5), (1, -1, 5), (0, 0, 5), (1, 0, 5), (2, 0, 5), (-1, 1, 5), (0, 1, 5), (1, 1, 5), (0, 2, 4), (1, 2, 4), (2, 1, 4))}[flare]:
        c.px[x0 + x, y0 + y] = (LAMP, s)
    for x, y, s in motes:
        c.px[x0 + x, y0 + y] = (LAMP, s)
    return c


def picture(f):
    if isinstance(f, Zed):
        g = Fig()
        dict.update(g._px, f.px)
        f = g
    im = f.render(260, 60)
    return im.crop(im.getbbox())


def foot(c, X, x, y, w, step=3):
    c.slab(X, [(x, y - 4), (x + w * .6, y - 5), (x + w, y - 1), (x + w, y + 1), (x - 1, y + 1)], HIDE, step)
    for i in (.35, .75):
        c.dots(BN, 4, X((x + w * i, y)), X((x + w * i + 1, y))); c.dots(BN, 3, X((x + w * i + 1, y + 1)))


def speckle(c, x0, y0, x1, y1, n):
    for i in range(n):
        x, y = round(x0 + (x1 - x0) * rnd(i, 7, 1)), round(y0 + (y1 - y0) * rnd(i, 7, 2))
        if c.px.get((x, y), ("", 0))[0] == HIDE and c.px.get((x + 1, y), ("", 0))[0] == HIDE:
            c.dots(ICE, 4, (x, y)); c.dots(ICE, 3, (x + 1, y))


def l_tail(c, X, wag=0):
    T = lambda p: X(turn(p, (8, 20), wag) if wag else p)
    c.flesh(T, [([(8, 24), (3, 22), (-2, 16), (-4, 9), (0, 11), (5, 16), (11, 17)], HIDE, 4, 0)], base=2.6)
    c.slab(T, [(-4, 11), (-8, 4), (-3, 6), (0, 2), (1, 8), (4, 7), (0, 13)], BELLY, 3)
    c.stroke(T, [(-3, 10), (-7, 5)], HIDE, 3); c.stroke(T, [(-1, 10), (0, 4)], HIDE, 3)


def l_trunk(c, X):
    c.flesh(X, [
        ([(1, 20), (4, 12), (12, 9), (23, 12), (23, 23), (13, 25), (5, 25)], HIDE, 8, 0),
        ([(9, 23), (20, 21), (31, 20), (30, 25), (18, 27)], BELLY, 4, 1),
        ([(14, 14), (19, 4), (29, 1), (37, 7), (37, 19), (29, 24), (19, 22)], HIDE, 10, 4)], base=2.6, gain=3.1, grain=.3)
    for u in (13, 17, 21):
        c.crack(X, (u, 23), (u + 1, 26))
    c.crack(X, *smooth([(10, 12), (13, 18), (12, 26)], 5, False)); c.crack(X, *smooth([(15, 13), (18, 19), (17, 27)], 5, False))


def l_fur(c, X):
    for i in range(26):
        x, row = 13 + (i % 9) * 2.6, i // 9
        top = 11 - 9 * math.sin(max(0, min(1, (x - 10) / 18)) * 1.57) + (max(0, x - 31) * .6)
        c.tuft(X, (x + 3, top + 7 - row * 3.4), 172 - (x - 13) * 2.4 + 24 * (rnd(i, 3, 1) - .5) + row * 14, 6.5 + 2 * rnd(i, 5, 1), 3.6, FUR, 2 + row - (rnd(i, 6, 1) > .7), .15, 1)


def l_neck(c, X):
    c.flesh(X, [([(30, 8), (38, 11), (46, 13), (47, 22), (40, 21), (33, 21)], HIDE, 6, 0)], base=2.6, gain=3.1, grain=.2)
    for u in (36, 39):
        c.crack(X, (u, 11), (u + 1, 15), (u, 20))
    for i, (u, v) in enumerate(((32, 9), (35, 10), (38, 11))):
        c.tuft(X, (u + 3, v + 1), 160 + i * 6, 7, 3.6, FUR, 4 - i % 2, .15, 1)


@part
def l_head(h, deg):
    X = (lambda p: turn(p, (33, 15), deg)) if deg else Place()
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


# where each leg is jointed, and how it is drawn
def l_near_hind(c, X):
    c.flesh(X, [([(1, 16), (9, 14), (14, 20), (12, 26), (7, 28), (2, 24)], HIDE, 7, 1), ([(3, 24), (11, 23), (10, 28), (12, 34), (5, 34), (4, 29)], HIDE, 4, 1)], base=3.0, gain=3.1, grain=.2)
    foot(c, X, 4, 34, 9)


def l_near_fore(c, X):
    c.flesh(X, [([(21, 11), (30, 9), (35, 17), (32, 25), (25, 26), (20, 19)], HIDE, 8, 2), ([(24, 22), (31, 22), (30, 28), (32, 34), (24, 34), (25, 28)], HIDE, 4, 0)], base=2.8, gain=3.2, grain=.2)
    c.spine(X, [(27, 27), (22, 26), (19, 22)], 4, 1, ICE, 3, 5)
    c.slab(X, [(23, 26), (27, 24), (29, 27), (28, 31), (24, 31)], ICE, 3); c.slab(X, [(28, 25), (32, 24), (34, 28), (32, 31), (29, 30)], ICE, 4)
    c.seam(X, [(24, 14), (23, 17), (26, 20), (25, 23)], LAMP, 4, 1)
    foot(c, X, 23, 34, 11)


def l_far_fore(c, X):
    c.flesh(X, [([(27, 16), (34, 16), (35, 24), (33, 32), (29, 32), (28, 24)], HIDE, 4, 0)], base=2.4)
    foot(c, X, 29, 32, 7)


def l_far_hind(c, X):
    c.flesh(X, [([(13, 18), (20, 19), (19, 26), (21, 32), (17, 32), (14, 26)], HIDE, 4, 0)], base=2.4)
    foot(c, X, 16, 32, 7)


LEGS = {l_near_hind: ((7, 17), (6, 25), (8, 31)), l_near_fore: ((27, 14), (28.5, 24), (28, 31)), l_far_fore: ((30, 14), (31.5, 23), (31, 29)), l_far_hind: ((16, 17), (16, 25), (18, 29))}


def lancer(d=(0, 0), legs=((0, 0),) * 4, head=(0, 0, 0), wag=0):
    """`legs`: how far ahead and how high the far hind, far fore, near hind and near fore foot is; `head`: moved and turned."""
    c, body = Zed(), lambda p: (p[0] + d[0], p[1] + d[1])

    def leg(on, fn, foot_):
        fn(on, limb(body, *LEGS[fn], (foot_[0], -foot_[1]), 0) if any(foot_) or any(d) else X)
    far = Zed()
    leg(far, l_far_fore, legs[1]); leg(far, l_far_hind, legs[0])
    c.stamp(far.dimmer())
    l_tail(c, body, wag)
    l_trunk(c, body)
    leg(c, l_near_hind, legs[2])
    speckle(c, 2 + d[0], 14 + d[1], 13 + d[0], 26 + d[1], 9)
    leg(c, l_near_fore, legs[3])
    l_fur(c, body)
    l_neck(c, lambda p: (p[0] + d[0] + head[0] * max(0, min(1, (p[0] - 32) / 8)), p[1] + d[1] + head[1] * max(0, min(1, (p[0] - 32) / 8))))
    c.stamp(l_head(head[2]), (9 + d[0] + head[0], 2 + d[1] + head[1]))
    return c


NEAR_FIN = ((28, 23), (10, 20), (9, 43), (8, 37), (4, 35), (6, 31), (0, 29), (4, 26), (1, 22), (6, 21)), ((28, 18), (12, 20), (4, -9), (4, -1), (1, 1), (3, 6), (-1, 9), (3, 12), (1, 16), (6, 17))
FAR_FIN = ((31, 19), (20, 20), (37, 36), (32, 33), (30, 29), (26, 29), (24, 25)), ((30, 16), (18, 17), (31, -5), (26, 1), (24, 6), (20, 6), (20, 11))


def ray(up=0.0, d=(0, 0), tail=0.0, clench=0):
    """A ray that left the water: two great fins that beat, a head flat as a wedge, the ember in its tail. `up`: how far through the beat its
    fins are, 0 down, 1 up; `tail`: how its tail swings, `clench`: its lobes drawn in."""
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

    def at(which):
        front, back, tip, *rim = [(p[0] + (q[0] - p[0]) * up, p[1] + (q[1] - p[1]) * up) for p, q in zip(*which)]
        return front, back, tip, rim
    c.stamp(fin(*at(FAR_FIN), 1, 2 * up - 1))
    c.spine(X, [(17, 19), (7, 20 + tail * .3), (-1, 17 + tail * .8), (-7, 19 + tail)], 5, 1.4, HIDE, 2, 4)
    c.rows_of_letters(X, (-11, 17 + round(tail)), [" lm ", "lnol", "lmnl", " kl "], HIDE, ICE, FUR, LAMP)
    c.flesh(X, [([(10, 18), (18, 14), (28, 14), (33, 18), (28, 23), (17, 23)], HIDE, 5, 0), ([(14, 22), (22, 21), (31, 20), (28, 25), (19, 25)], BELLY, 3, 1)], base=2.8, gain=3, grain=.2)
    if up >= .5:
        c.stamp(fin(*at(NEAR_FIN), 0, 2 * up - 1))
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
    c.spine(X, [(31, 21), (37 - clench, 24), (42 - 2 * clench, 22 + clench)], 3.4, 1.2, HIDE, 3, 5)
    c.slab(X, [(17, 24), (24, 24), (18, 30), (15, 31)], HIDE, 3, ((22, 24), (16, 31)))
    c.dots(ICE, 5, (15, 31)); c.dots(ICE, 4, (16, 30))
    if up < .5:
        c.stamp(fin(*at(NEAR_FIN), 0, 2 * up - 1))
    return Zed({(x + d[0], y + d[1]): v for (x, y), v in c.px.items()}) if any(d) else c


def lantern(broken=False, sway=0.0, glow=0.0):
    """A hole in the ice, what they caught frozen in at its edge, and a lamp that something below holds up. `sway`: how far the
    lamp hangs out, `glow`: how much more it burns."""
    c = Zed()
    S = (lambda p: (p[0] + sway * max(0, (36 - p[1]) / 36) ** 1.4, p[1])) if sway else X
    # the far edge, then the water
    for pts, s in (([(4, 34), (8, 25), (15, 24), (18, 34)], 2), ([(17, 34), (20, 22), (29, 24), (30, 34)], 2), ([(29, 34), (34, 26), (43, 27), (46, 35)], 3)):
        if broken:
            pts = [(x, y if y > 32 else y + 6) for x, y in pts]
        c.slab(X, pts, ICE, s, (pts[1], pts[3]))
    c.slab(X, [(4, 36), (12, 32), (38, 32), (48, 36), (42, 42), (10, 42)], "s_hide", 1)
    c.stroke(X, [(14, 36), (22, 36)], ICE, 2); c.stroke(X, [(30, 38), (39, 38)], ICE, 1)
    if not broken:
        c.spine(S, [(24, 39), (20, 26), (22, 12), (32, 4), (42, 8), (44, 14)], 8, 2.4, HIDE, 2, 4)
        for x, y, d in ((20, 27, 190), (19, 20, 195), (21, 13, 210), (26, 6, 235), (33, 3, 260)):
            c.spine(S, [(x, y), (x + 5 * math.cos(math.radians(d)), y + 5 * math.sin(math.radians(d)))], 3.4, 1, BN, 3, 5)
        c.seam(S, [(23, 33), (22, 28), (23, 22)], LAMP, 4, 1)
        c.flesh(S, [([(39, 18), (44, 14), (50, 18), (51, 25), (46, 31), (40, 28), (38, 23)], LAMP, 7, 0)], base=2.6, gain=2.4)
        c.slab(S, [(46 + (x - 46) * (1 + glow), 23 + (y - 23) * (1 + glow)) for x, y in ((44, 19), (48, 19), (49, 25), (45, 28), (42, 24))], LAMP, 5, dark=0)
        c.slab(S, [(40, 12), (47, 12), (51, 18), (47, 17), (43, 18), (38, 19)], HIDE, 3)
        for x, l in ((41, 6), (45, 9), (49, 6)):
            c.spine(S, [(x, 28), (x - 1, 29 + l * .5), (x, 29 + l)], 2, 1, LAMP, 2, 4)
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
            if ramp == ICE and s >= 4 and math.dist((x, y), (45, 24)) < 19 + 6 * glow + 5 * rnd(x // 3, y // 2, 2):
                c.px[x, y] = ("s_bone_w", s)
    return c


# --- the clips ------------------------------------------------------------------------------------------

W8 = [k / 8 for k in range(8)]


def bob(k):
    """The trunk comes down as a foot lands."""
    return (0, -1, -1, 0)[int(k * 8) % 4]


def picker_clips():
    """The blade goes up behind the head and comes down through whoever stands before him."""
    g = picker
    back, low = dict(near=(-1, 0), far=(1, 0)), dict(near=(-2, 0), far=(3, 0))
    return {
        "idle": [g(), g(d=(0, 1), head=(0, -1)), g(d=(0, 1), reach=(0, -1)), g(head=(0, 1), reach=(0, 1))],
        "walk": [g(d=(0, bob(k)), near=step(k + .1, 4, 2), far=step(k + .6, 4, 2), head=(0, (0, 0, 1, 0)[int(k * 8) % 4]), arm=6 * round(math.sin(2 * math.pi * (k - .1)))) for k in W8],
        "wind": [g(d=(-1, 1), arm=-12, reach=(0, -1), **back), g(d=(-1, 0), arm=-30, reach=(0, -2), **back), g(d=(-2, 0), head=(-1, 1), arm=-36, reach=(0, -3), **back)],
        "hit": [g(d=(2, 0), head=(1, 0), arm=18, reach=(1, 0), **low), g(d=(3, 1), head=(1, 1), arm=72, reach=(1, 1), **low), g(d=(3, 1), head=(1, 1), arm=84, reach=(1, 1), **low)],
        "rest": [g(d=(2, 1), head=(0, 1), arm=66, **low), g(d=(1, 0), arm=24, **back)],
    }


def lampling_clips():
    """He holds his lamp out to them; it flares and somebody walks toward it. `call`: as long as that one is his."""
    g = lampling
    drift = lambda n: [(round(4.4 * math.cos(i * 2.1 + n * .8)), round(4.4 * math.sin(i * 2.1 + n * .8)), 3 + (i + n) % 3) for i in range(3)]
    return {
        "idle": [g(), g(lamp=(1, 0)), g(d=(0, 1), lamp=(1, 0)), g(d=(0, 1), lamp=(0, 1)), g(head=(0, 1)), g(head=(0, 1), lamp=(-1, 0))],
        "walk": [g(d=(0, bob(k)), near=step(k + .1, 3, 2), far=step(k + .6, 3, 2), lamp=(round(1.4 * math.sin(2 * math.pi * (k - .2))), 0), arm=12 * round(math.sin(2 * math.pi * k))) for k in W8],
        "cast": [g(d=(-1, 1), lamp=(-1, 0), arm=18), g(d=(-1, 0), lamp=(-1, -1), arm=-12, flare=1), g(d=(0, 0), lamp=(0, -1), arm=-36, flare=1, motes=drift(0)), g(d=(1, 0), lamp=(1, -1), arm=-48, flare=2, motes=drift(1)),
                 g(d=(1, 0), lamp=(2, 0), arm=-48, flare=2, motes=drift(2)), g(d=(1, 0), lamp=(2, 0), arm=-42, flare=2, motes=drift(3)), g(d=(1, 0), lamp=(1, 0), arm=-36, flare=1, motes=drift(4)), g(lamp=(1, 0), arm=-18, flare=1)],
        "call": [g(d=(1, int(i in (2, 3, 4))), lamp=((1, 2, 2, 1, 0, 0)[i], 0), arm=(-36, -42, -42, -36, -30, -30)[i], flare=(1, 1, 2, 2, 1, 1)[i], motes=drift(i)) for i in range(6)],
    }


def lancer_clips():
    """Low and heavy: he drops the ram, digs in and shoves up from below with all his neck."""
    g = lancer
    trot = lambda k: [step(k + o, 4, 3) for o in (.6, .1, .1, .6)]
    gallop = lambda k: [step(k + o, 8, 5, .45) for o in (.12, .62, 0, .5)]
    set_ = ((-2, 0), (3, 0), (-2, 0), (3, 0))
    return {
        "idle": [g(), g(head=(0, 1, 0)), g(head=(0, 2, 0), wag=6), g(head=(1, 2, 0), wag=6), g(head=(1, 1, 0)), g(head=(0, 1, 0), wag=-6)],
        "walk": [g(d=(0, bob(k)), legs=trot(k), head=(0, (0, 0, 1, 1)[i % 4], 0), wag=6 * round(1.4 * math.sin(2 * math.pi * (k - .2)))) for i, k in enumerate(W8)],
        "run": [g(d=(0, (0, -1, -3, -3, -2, 0, 1, 1)[i]), legs=gallop(k), head=(2, (1, 2, 3, 3, 2, 1, 0, 0)[i], 6), wag=(-12, -12, -18, -18, -12, -6, 0, -6)[i]) for i, k in enumerate(W8)],
        "wind": [g(d=(-1, 1), head=(-1, 1, 6), legs=set_), g(d=(-3, 1), head=(-2, 2, 9), legs=set_, wag=12), g(d=(-4, 1), head=(-3, 2, 9), legs=set_, wag=12)],
        "hit": [g(d=(3, 0), head=(2, 3, 6), legs=set_, wag=-6), g(d=(5, -1), head=(3, -4, -18), legs=set_, wag=-18), g(d=(5, -1), head=(3, -5, -18), legs=set_, wag=-18)],
        "rest": [g(d=(3, 0), head=(1, -2, -6), legs=set_, wag=-6), g(d=(1, 0), head=(0, 1, 0), legs=((-1, 0), (1, 0), (-1, 0), (1, 0)))],
    }


BEAT = (0, .06, .24, .55, .84, 1, .92, .66, .34, .1)  # fins down is where they rest: he hangs there a little longer


def ray_clips():
    g = ray
    rise = lambda u: round(3 * u - 1.5)  # as the fins go down the body goes up
    fly = lambda n=0: [g(u, d=(0, rise(u) + 2 if u else 0), tail=round(2.2 * math.sin(2 * math.pi * (i / 10 + .1 * n)) - 0) if i or n else 0) for i, u in enumerate(BEAT)]
    return {
        "idle": fly(),
        "walk": fly(1),
        "wind": [g(.55, d=(-1, 1), tail=-2, clench=1), g(1, d=(-2, 2), tail=-3, clench=2)],
        "hit": [g(.5, d=(1, 0), tail=2), g(0, d=(2, -3), tail=4), g(0, d=(2, -3), tail=3)],
        "rest": [g(.06, d=(1, -2), tail=1), g(0, d=(0, -1))],
        "hold": fly(2),
    }


def lantern_clips():
    k8 = [2 * math.pi * k / 8 for k in range(8)]
    return {
        "idle": [lantern(sway=round(1.7 * math.sin(k)), glow=.34 * (1 - math.cos(k)) / 2) for k in k8],
        "broken": [lantern(True)],
    }


# kind -> its clips, canvas, the row below its feet, what stands over the middle of the canvas, where its shot leaves or its blow lands, how much slower
# than a soldier it moves. All are drawn at the size they have, so sizes.py knows none of them.
KINDS = {
    "ice_picker": (picker_clips, 20, 23, 9, (27, 15), 1), "ice_lampling": (lampling_clips, 18, 22, 9, (16, 8), 1), "ice_lancer": (lancer_clips, 40, 36, 25, (60, 24), 1.2),
    "ice_ray": (ray_clips, 24, 35, 18, (20, 30), 1.3), "ice_lantern": (lantern_clips, 50, 55, 22, (46, 24), 1.2), "ice_hunter": (ice_hunter.clips, 104, 98, 58, (112, 94), 1.9),
}
HIDES = ("ice_picker", "ice_lancer")  # whom one sees faded until he is detected
STILLS = {"ice_picker": picker, "ice_lampling": lampling, "ice_lancer": lancer, "ice_ray": ray, "ice_lantern": lantern, "ice_hunter": ice_hunter.hunter}


def light(c, kind):
    """The middle of what burns in a frame: where sparks go and from where threads come (`lamp` in view/extras/ice.gd)."""
    hot = [q for q, v in c.px.items() if v == (LAMP, 5)]
    far = (min if kind == "ice_ray" else max)((q[0] for q in hot), default=0)
    near = [q for q in hot if abs(q[0] - far) <= 12]
    return (sum(q[0] for q in near) / len(near), sum(q[1] for q in near) / len(near)) if near else (0, 0)


def glows(c, kind):
    """The pixels of its light in a frame."""
    x, y = light(c, kind)
    return {q for q, v in c.px.items() if isinstance(v, tuple) and v[0] == LAMP and v[1] >= 2 and abs(q[0] - x) <= 9 and abs(q[1] - y) <= 9}


def boxes(spots, at):
    """The same as few boxes [x, y, wide, high] in its cell: what does not fade while nobody detects it (Rich.draw_lights)."""
    left, out = {at(q) for q in spots}, []
    while left:
        x, y = min(left, key=lambda q: (q[1], q[0]))
        w = h = 1
        while (x + w, y) in left:
            w += 1
        while all((x + i, y + h) in left for i in range(w)):
            h += 1
        left -= {(x + i, y + j) for i in range(w) for j in range(h)}
        out.append([x, y, w, h])
    return out


def mask(t):
    """The Lamp Hunter for the HUD, drawn large and plain on the grid of the commanders' faces (portraits.py)."""
    c, w = Zed(), math.sin(2 * math.pi * t)
    up, sway = round(.6 * w), round(1.4 * math.sin(2 * math.pi * (t - .15)))
    H, B = Place((0, up)), Place((0, round(.4 * w)))
    for i, (x, y, d, l) in enumerate(((7, 18, 205, 9), (4, 22, 190, 7), (10, 22, 150, 10), (4, 27, 170, 8), (9, 27, 140, 10), (14, 28, 120, 9), (3, 32, 170, 8), (9, 32, 150, 9), (16, 32, 130, 8))):
        c.tuft(B, (x, y), d, l, 6.4, FUR, 2 + i % 2, .12, 9 if i % 3 == 0 else 2)
    c.flesh(H, [([(9, 19), (18, 21), (28, 19), (30, 24), (26, 29), (16, 30), (9, 27)], HIDE, 6, 0)], base=2.8, gain=3, grain=.2)
    c.stroke(H, [(15, 24), (22, 25), (29, 23)], HIDE, 0)
    for i in range(3):
        c.seam(H, [(9.6 + i * 2.6, 21), (8.8 + i * 2.6, 24), (9.6 + i * 2.6, 27)], LAMP, 4, 2)
    c.slab(H, [(15, 21), (22, 20), (27, 19), (27, 23), (20, 24)], HIDE, 3)
    c.slab(H, [(6, 17), (8, 10), (14, 7), (19, 8), (21, 14), (16, 19), (9, 20)], BN, 3, ((13, 7), (13, 20)))
    c.slab(H, [(18, 8), (24, 12), (29, 18), (30, 22), (26, 21), (20, 17), (17, 13)], BN, 4, ((20, 10), (29, 22)))
    for q, d in (((10, 10), 205), ((8, 15), 188)):
        c.tuft(H, q, d, 9, 4.6, BN, 4, .15, 9)
    c.crack(H, (12, 8), (13, 12), (11, 15)); c.crack(H, (24, 14), (25, 17))
    c.rows_of_letters(H, (14, 14), ["0000000 ", "00nooo00", " 00mno00", "  00000 "], HIDE, ICE, FUR, LAMP, dark=0)
    c.spine(H, [(24, 28), (28, 26), (28, 20)], 3.4, 1, BN, 3, 5); c.spine(H, [(18, 28), (21, 26), (20, 22)], 2.8, 1, BN, 3, 5)
    c.spine(H, [(14, 9), (13, 3), (19, 0), (25 + sway * .5, 1), (28 + sway, 5)], 3.6, 1.6, HIDE, 3, 4)
    L = Place((28 + sway, 9 + up))
    c.flesh(L, [([(-3, -2), (0, -4), (3, -2), (4, 1), (1, 4), (-2, 4), (-4, 1)], LAMP, 4, 0)], base=3, gain=2.4)
    c.slab(L, [(-1, -1), (2, -2), (2, 2), (0, 3)], LAMP, 5, dark=0)
    c.slab(L, [(-3, -2), (-1, -5), (2, -5), (4, -2), (0, -3)], HIDE, 3)
    f = Fig()
    f.paint({q: v for q, v in c.px.items() if q[1] < 32}, False)
    im = f.render(52, 10)
    im.paste((0, 0, 0, 0), (0, 42, 52, 52))  # no outline under the bust: the frame is there
    return im


def build():
    for kind, (clips, n, ground, middle, tip, k) in KINDS.items():
        clips = clips()
        assert dict(clips["idle"][0].px) == dict(STILLS[kind]().px), kind + " does not stand as it was approved"
        at = lambda q: (q[0] - middle + n // 2, q[1] - ground + n)
        spots_ = [at(q) for v in clips.values() for c in v for q in c.px]
        reach = max(max(-min(x, y), x - n + 1, y - n + 1) for x, y in spots_) + 2
        eyes = [[round(v + .5 - n / 2, 1) for v in at(light(c, kind))] for v in clips.values() for c in v] if kind in ("ice_lampling", "ice_hunter") else None
        core.PACK.add(kind, n, n + 2 * reach, {name: [figure(c, middle, ground, n) for c in v] for name, v in clips.items()}, at(tip), **({"eyes": eyes} if eyes else {}),
                      **({"lights": [boxes(glows(c, kind), lambda q: tuple(v + reach for v in at(q))) for v in clips.values() for c in v]} if kind in HIDES else {}))
        if k != 1:
            core.PACK.kinds[kind]["info"]["k"] = k
    core.PACK.add("face_ice", 32, 52, {"idle": [mask(k / 6) for k in range(6)]}, (16, 16))


# --- effects --------------------------------------------------------------------------------------------

def shards(w, stage, seed):
    """Frost at somebody's feet: low crystals that lean away from him on both sides, `stage` 0 to 4, about (0, 0). On a giant there are more of
    them and not much bigger ones, so that one still sees whom they are on."""
    c, h = Zed(), 20 if w < 30 else 26
    n = 3 + round((stage + 1) * (1 + w / 26))
    its = sorted(((rnd(i, seed, 1) - .5) * w, i) for i in range(n))
    for x, i in sorted(its, key=lambda q: abs(q[0])):  # the outer ones before the inner
        side = x / (w / 2)
        l = h * (.12 + .07 * stage) * (.6 + .8 * rnd(i, seed, 2)) * (.5 + .6 * abs(side))
        y = round(2.4 * math.sqrt(max(0, 1 - side * side)) * (1 if i % 3 else -1)) - 2
        c.spine(X, [(x, y), (x + side * l * .3, y - l * .6), (x + side * l * .55, y - l)], max(2, l * .4), 1, ICE, 2 + i % 2, 5)
    for i in range(1 + stage):
        side = 1 if i % 2 else -1
        x = side * w * (.3 + .22 * rnd(i, seed, 5))
        c.tuft(X, (x + 2, round(3 * rnd(i, seed, 6)) - 1), 180, 4 + 3 * rnd(i, seed, 7), 2, FUR, 4, 0, 1)
    return c


CHUNKS = (  # of the ice that shuts round somebody, one unit wide and high, feet at 0: outline, how light, its crease
    ([(-.54, .02), (-.58, -.24), (-.5, -.5), (-.4, -.46), (-.38, -.2), (-.32, 0)], 2, (1, 4)), ([(-.55, -.46), (-.57, -.74), (-.52, -.96), (-.41, -.86), (-.37, -.68), (-.43, -.43)], 3, (2, 5)),
    ([(-.4, -.8), (-.24, -.98), (-.06, -1.02), (-.08, -.92), (-.28, -.76)], 4, (1, 3)), ([(-.08, -1.03), (.17, -1.24), (.3, -.94), (.24, -.86), (.08, -.95), (-.08, -.93)], 5, (1, 4)),
    ([(.24, -.93), (.41, -1.02), (.5, -.82), (.52, -.62), (.43, -.58), (.36, -.76), (.22, -.86)], 4, (1, 4)), ([(.5, -.64), (.56, -.4), (.52, -.18), (.42, -.2), (.42, -.6)], 4, (0, 3)),
    ([(.56, -.24), (.58, 0), (.3, .03), (.34, -.14), (.46, -.22)], 3, (0, 3)), ([(-.4, .03), (-.34, -.18), (-.16, -.24), (-.04, -.12), (-.08, .05)], 3, (2, 4)), ([(-.1, .05), (-.04, -.16), (.12, -.13), (.22, -.22), (.36, -.1), (.34, .04)], 4, (2, 5)))


def glass(w, h):
    """What is between the chunks, laid over whoever is in it half seen through."""
    hull = [(-.5, 0), (-.54, -.24), (-.47, -.6), (-.4, -.8), (-.2, -.98), (.1, -1.04), (.34, -.88), (.5, -.6), (.54, -.2), (.5, 0)]
    c = Zed({q: (ICE, 3) for q in fill([(x * w, y * h) for x, y in hull])})
    for pts, s in (([(-.3, -.2), (-.34, -.7), (-.12, -.9), (-.02, -.5)], 2), ([(.1, -.2), (.02, -.6), (.2, -.8), (.4, -.5), (.34, -.2)], 4)):
        for q in fill([(x * w, y * h) for x, y in pts]):
            c.px[q] = (ICE, s)
    return c


def block(w, h, frame):
    """Ice shut round somebody: chunks at his feet and round him, clear in the middle, so that one sees who is in it. Frames 0 to 2 it closes, 3 to
    5 light runs over it."""
    c = Zed()
    for i, (pts, s, (a, b)) in enumerate(CHUNKS):
        if w > 60 and i in (1, 5):
            pts = [(x, y + .12 if y > -.5 else y) for x, y in pts]
        if frame == 0 and i not in (0, 6, 7, 8) or frame == 1 and i in (2, 3, 4):
            continue
        k = 1.0 if frame != 0 else .7
        k *= .62 if w > 60 and i in (0, 6, 7, 8) else 1
        its = [(x * w, y * h * k) for x, y in pts]
        lit_ = frame >= 3 and i in ((1, 2, 7), (3, 4), (5, 6, 8))[frame - 3]
        c.slab(X, its, ICE, min(5, s + lit_), (its[a], its[b]))
        m = (sum(p[0] for p in its) / len(its), sum(p[1] for p in its) / len(its))
        if w > 30:
            c.crack(X, its[a], (m[0] + 1, m[1] - 1), (m[0], m[1] + h * .05))
    if frame >= 2:  # what glints on the clear part
        n = frame - 2
        for x, y, l in ((-.22, -.72, .14), (-.17, -.74, .07), (.26, -.46, .1)):
            c.stroke(X, [((x + .03 * n) * w, y * h), ((x + .03 * n - l * .6) * w, (y + l) * h)], ICE, 5)
    return c


LUMP = ["      BC    ", "   BCDDDE   ", "ABCDDDDDEEF ", " ABBCDDDDEFF", "   ABBCDDE  ", "      BCD   "], ["     BCD    ", "  BCCDDDDE  ", "ABBCDDDEEEFF", " ABBCCDDDEF ", "    BBCDDE  ", "       BC   "], ["      CD    ", "   BCCDDDE  ", " ABCDDDDDEFF", "ABBBCDDDDEF ", "   ABCCDDE  ", "      BC    "]
BITS = [  # what flies off when ice breaks, in four turns each
    [[" DE ", "CDEF", "BCD "], ["CD ", "CDE", " EF", " F "], [" EF ", "BCDE", " BC "], [" DF", "CDE", "BC ", " B "]],
    [["EF", "CD"], ["DF", "CE"], ["DE", "CF"], ["CF", "DE"]],
    [["CDEF", " BC "], ["C  ", "DE ", " EF"], ["DE", "CF", " D"], [" EF", "CD ", "B  "]],
]


def build_fx():
    import fx
    m, c, rows = 13, 27, []
    for deg in fx.DIRS:
        row = []
        for q in LUMP:
            t = core.Tool(["W"], [], (5.5, 2.5))
            t.px = {(x, y): (ICE, "ABCDEF".index(ch)) for y, r in enumerate(q) for x, ch in enumerate(r) if ch != " "}
            row.append(fx.lined(t.at((m, m), deg)))
        rows.append(row)
    fx.sheet("shot_ice", c, rows, names=["lump"], dirs=9)
    move = lambda z, dx, dy: {(x + dx, y + dy): v for (x, y), v in z.px.items()}
    for name, w in (("s", 22), ("m", 42), ("l", 92)):
        cell = 2 * round(w * .8) + 1  # the feet of whoever is in it are at three quarters of it
        fx.sheet("rime_" + name, cell, [[fx.lined(move(shards(w, k, v), cell // 2, cell * 3 // 4)) for k in range(5)] for v in range(3)], names=["a", "b", "c"])
        fx.sheet("frozen_" + name, cell, [[fx.lined(move(block(w * 1.1, w * 1.08, k), cell // 2, cell * 3 // 4)) for k in range(6)], [fx.lined(move(glass(w * 1.1, w * 1.08), cell // 2, cell * 3 // 4))]], names=["block", "glass"])
    fx.sheet("bits_ice", 7, [[fx.lined({(x + 1, y + 1): (ICE, "ABCDEF".index(ch)) for y, r in enumerate(q) for x, ch in enumerate(r) if ch != " "}) for q in b] for b in BITS], names=["big", "small", "long"])
    glow = []
    for k in range(6):  # rays that turn about a lamp while it holds somebody
        px, R = {}, (6, 7, 8, 9, 8, 7)[k]
        for i in range(6):
            a = 2 * math.pi * (i / 6 + k / 36)
            for u in range(5, R + (i % 2) * 2 + 1):
                px[round(12 + u * math.cos(a)), round(12 + u * math.sin(a))] = (LAMP, 4 if u < 7 else 3 if u < 9 else 2)
        glow.append(px)
    fx.sheet("lamp_ice", 25, [glow], names=["lamp"])


# --- to look at -----------------------------------------------------------------------------------------

if __name__ == "__main__":
    if len(sys.argv) > 2:
        import orcs
        orcs.film(KINDS[sys.argv[2]][0](), 4 if sys.argv[2] != "ice_hunter" else 2, (52, 58, 70, 255), sys.argv[3].split(",") if len(sys.argv) > 3 else None).save(sys.argv[1])
    else:
        import ice_sheet
        ice_sheet.main(sys.argv[1])
