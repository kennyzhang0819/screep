"""The commanders themselves, for the page where one is picked and for the HUD: busts on a grid of 32 pixels, drawn at that
size and never shrunk to it, so each is a few bold shapes and one thing nobody else has. They look to the right like
everybody and stir a little. All must share this grid: they stand side by side (docs/rounds.md).
The Fence and the Gardener, whom nothing shows any more, are still the old busts of 64."""
import math
import core
from core import Fig, INK, PACK, rnd
from forge import panel, area, oval, run, seam, rivets, stripe, shade, pane
from kit import stroke, plate
import army_marshal as AM
import army_shepherd as AS
import army_stoker as AT
import army_architect as AA
import army_fence as AF

TAU = 2 * math.pi
wave = lambda t, ph=0.0: math.sin(TAU * (t + ph))


def cut(f, n=32):
    """The frame hides what is under the bust."""
    for q in [q for q in f.px if q[1] >= n]:
        dict.pop(f._px, q)
    return f


def bar(f, ramp, step, x0, x1, *ys):
    f.dot(ramp, step, *[(x, y) for x in range(x0, x1 + 1) for y in ys])


def marshal(t):
    f = Fig()
    P, L, G, C, W = AM.INKS
    # the plume, a brush as long as his arm
    stroke(f, [(26, 6), (20, 1), (12, 1), (5, 7), (3, 15), (5, 22 + 0.6 * wave(t))], (1.2, 2.6, 3.4, 3.7, 3.2, 1.2), C, 2.9, 1.4, -0.4, tex=lambda x, y, u, v: -1.0 if (u * 21) % 4 < 1 else 0)
    # coat, belts, epaulettes
    panel(f, [(3, 32), (6, 27), (26, 27), (30, 32)], C, 2.8, 1.0, -0.4)
    f.dot(W, 4, (13, 29), (14, 30), (15, 31), (21, 29), (20, 30), (19, 31)); f.dot(G, 5, (17, 30)); f.dot(G, 3, (17, 31))
    for x in (2, 24):
        f.paint({(x + i, 27 + j): (G, 4 - j + (i > 3)) for i in range(7) for j in range(3)}); f.dot(G, 2, *[(x + i, 30) for i in range(0, 7, 2)]); f.dot(G, 3, *[(x + i, 30) for i in range(1, 7, 2)])
    # the helmet: dome, brow, one slit of light
    panel(f, [(9, 11), (11, 6), (16, 4), (22, 5), (26, 9), (28, 14), (27, 21), (24, 25), (11, 25), (9, 20)], P, 3.1, 1.7, -0.9)
    f.dot(P, 1, *[(14, y) for y in range(17, 25)]); f.dot(P, 5, (18, 7), (19, 7), (23, 9))
    panel(f, [(9, 11), (28, 11), (30, 13), (9, 13)], G, 3.4, 1.4, -0.6)
    f.paint({(x, y): (L, 0) for x in range(13, 30) for y in range(14, 17)}); f.paint({(x, y): (L, 0) for x in range(21, 25) for y in range(17, 24)})
    bar(f, L, 4 if wave(t) > -0.4 else 3, 16, 28, 15, 16); bar(f, L, 5, 23, 27, 15); f.dot(L, 3, *[(x, y) for x in (22, 23) for y in range(17, 21)]); f.dot(L, 2, (22, 21), (23, 21))
    panel(f, [(9, 24), (26, 24), (27, 26), (8, 26)], G, 3.0, 1.2, -0.5)
    return cut(f)


def shepherd(t):
    f = Fig()
    WOOL, BONE, CORD = AS.WOOL, AS.BONE, AS.CORD
    # a ragged fleece
    panel(f, [(2, 32), (5, 26), (12, 23), (23, 23), (28, 27), (31, 32)], WOOL, 2.3, 1.2, -0.6)
    for k, (x, y) in enumerate(((3, 28), (7, 25), (25, 25), (28, 28), (11, 28), (22, 28))):
        plate(f, x, y, 150 if x < 16 else 30, 7, 4, WOOL, 2 if x < 16 else -2, 2.5 + 0.2 * (k % 2))
    stroke(f, [(8, 23), (15, 27), (23, 24)], (1.1, 1.2, 0.8), CORD, 3.2, 0.8, 0)
    f.ball(15, 29 + 0.4 * wave(t), 2.3, 2.3, "gold", lo=2, hi=5)
    # skull, long to the right
    panel(f, [(13, 8), (18, 8), (23, 11), (30, 17), (30, 19), (25, 20), (14, 20), (11, 15)], BONE, 3.7, 0.8, -1.0)
    panel(f, [(14, 20), (24, 20), (27, 21), (22, 23), (16, 23)], BONE, 2.6, 0.8, -0.6)
    f.ink(INK, *[(x, 20) for x in range(18, 28)]); f.dot(BONE, 5, (20, 20), (23, 20), (26, 20)); f.ink(INK, (29, 17))
    f.ink(INK, *[(x, y) for x in range(16, 20) for y in range(12, 16)], (15, 13), (15, 14)); f.dot("beast_amber", 5 if wave(t) > -0.5 else 4, (17, 14), (18, 14)); f.dot("beast_amber", 3, (17, 13))
    f.dot("red", 2, (22, 12), (22, 13), (22, 14), (24, 13), (24, 14), (24, 15))
    # the horn, one great curl
    f.paint({q: (BONE, 1) for q in oval(8, 12, 4, 5)})
    stroke(f, [(15, 7), (10, 3), (4, 5), (2, 12), (5, 18), (10, 18), (12, 14), (9, 11)], (2.4, 3.2, 3.2, 3.0, 2.7, 2.2, 1.6, 0.8), BONE, 2.7, 1.4, 0.2, tex=lambda x, y, u, v: -1.1 if (u * 26) % 3 < 0.9 else 0)
    return cut(f)


def stoker(t):
    f = Fig()
    IRON, RED, MELT, STEEL = AT.IRON, AT.RED, AT.MELT, AT.STEEL
    # two stacks, smoking
    for x, h, ph in ((3, 7, 0.0), (8, 4, 0.4)):
        for i in range(2):
            k = (t + ph + i / 2.0) % 1.0
            f.ball(x + 1 - 2 * k, h - 2 - 6 * k, 1.5 + math.sin(math.pi * k), 1.4 + 0.9 * math.sin(math.pi * k), "smoke", lo=2, hi=4, rim=False)
        panel(f, [(x - 1, h), (x + 2, h), (x + 2, 27), (x - 1, 27)], IRON, 2.7, 1.4, 0); f.paint({(x + i, h + j): (RED, 4 - j) for i in range(-1, 3) for j in range(2)})
    # shell on his shoulders, fire at the collar
    panel(f, [(10, 26), (26, 26), (26, 32), (10, 32)], IRON, 2.0, 0.8, 0)
    plate(f, 13, 28, 168, 13, 8, RED, 2, 2.7); plate(f, 22, 28, 12, 10, 8, RED, -2, 3.0)
    bar(f, MELT, 5, 13, 22, 30); bar(f, MELT, 3, 14, 21, 31)
    # helm
    panel(f, [(10, 11), (13, 7), (24, 7), (28, 12), (28, 22), (24, 27), (14, 27), (10, 22)], IRON, 2.6, 1.2, -0.6)
    # crest: five plates like a cockerel's comb
    for k in range(5):
        a = math.radians(-165 + k * 31)
        plate(f, 17 + 3 * math.cos(a), 11 + 3 * math.sin(a), -165 + k * 31, 10.5 - abs(k - 2) * 0.4, 6.4, RED, 0.8, 2.5 + 0.25 * k)
    panel(f, [(11, 11), (28, 11), (29, 13), (11, 13)], STEEL, 3.2, 1.0, -0.5)
    hole = {(x, y) for x in range(14, 29) for y in range(14, 23)}
    f.paint({q: (MELT, max(2, min(5, round(2.4 + (q[1] - 14) * 0.24 + 0.6 * math.sin(q[0] + TAU * t))))) for q in hole})
    for x in (16, 19, 22, 25):
        f.dot(IRON, 1, *[(x, y) for y in range(14, 23)])
    panel(f, [(13, 23), (28, 23), (25, 26), (15, 26)], STEEL, 3.0, 1.2, -0.7)
    f.ball(11, 18, 2.6, 2.6, STEEL, lo=1, hi=5); f.dot(MELT, 5, (11, 18), (11, 17)); f.dot(MELT, 4, (10, 18), (12, 18))
    return cut(f)


def architect(t):
    f = Fig()
    GOLD, NIGHT, GLASS, ROSE = AA.GOLD, AA.NIGHT, AA.GLASS, AA.ROSE
    # a sun behind the head: broad rays, every third one night
    for k in range(11):
        a = 152 + k * 22 + 1.2 * wave(t, k * 0.1)
        plate(f, 17 + 8 * math.cos(math.radians(a)), 14 + 8 * math.sin(math.radians(a)), a, 10, 5, NIGHT if k % 3 == 1 else GOLD, 0, 3.0 - 0.5 * math.sin(math.radians(a)), False, 0, 0.4)
    # robe and collar
    panel(f, [(2, 32), (7, 27), (26, 27), (31, 32)], NIGHT, 2.5, 1.2, -0.5)
    for k in range(5):
        a = 150 - k * 30
        plate(f, 18 + 2 * math.cos(math.radians(a)), 24, a, 9.5, 5, GOLD, 0, 2.6 + 0.2 * k, False)
    # hood
    stroke(f, [(9, 25), (7, 16), (10, 8), (17, 4), (24, 7)], (2.0, 2.8, 2.9, 2.6, 1.3), NIGHT, 2.9, 1.4, 0.1)
    # the mask: an almond of gold, folded, no eyes, a light in the fold
    half = {8: 3, 9: 5, 10: 6, 11: 6, 12: 7, 13: 7, 14: 7, 15: 7, 16: 7, 17: 7, 18: 6, 19: 6, 20: 5, 21: 4, 22: 4, 23: 3, 24: 2, 25: 1}
    f.paint({(x, y): (GOLD, max(1, min(5, round((2.7 if x < 20 else 4.1) - (y - 14) * 0.05 + (x - 19) * 0.04)))) for y, w in half.items() for x in range(19 - w, 19 + w + 1)})
    f.dot(GOLD, 1, *[(x, 15) for x in range(13, 18)], (12, 14), (22, 15), (23, 15), (24, 14)); f.dot(GOLD, 1, (17, 21), (18, 21))
    k = 5 if wave(t) > -0.3 else 4
    f.dot(GLASS, k, *[(20, y) for y in range(15, 24)]); f.dot(ROSE, 4, *[(21, y) for y in range(17, 21)])
    f.paint({(20 + i, 9 + j): (GLASS if i <= 0 else ROSE, 5 if i + j < 0 else 3) for i in range(-2, 3) for j in range(-4, 5) if abs(i) * 2 + abs(j) <= 4})
    return cut(f)


def night_agent(t):
    f = Fig()
    COAT, SUIT, GOLD, VIO = "cloth_dark", "dusk", "gold", "purple"
    # a spark of what he does to minds
    for x, y, ph in ((3, 15, 0.0), (30, 24, 0.5)):
        on = wave(t, ph) > -0.2
        f.dot(VIO, 5 if on else 3, (x, y))
        if on:
            f.dot(VIO, 3, (x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))
    # coat, collar up
    panel(f, [(2, 32), (6, 27), (25, 27), (30, 32)], COAT, 3.0, 1.2, -0.5); f.dot(GOLD, 4, (22, 30))
    # masked face, a strip of skin
    panel(f, [(11, 10), (25, 10), (27, 15), (25, 22), (21, 26), (13, 25), (11, 19)], SUIT, 3.0, 1.5, -0.6)
    f.dot("skin", 3, *[(x, 18) for x in range(15, 25)]); f.dot("skin", 4, (25, 17), (26, 17), (25, 18))
    for y in (21, 23):
        f.dot(SUIT, 1, *[(x, y) for x in range(19, 23)])
    panel(f, [(5, 17), (9, 16), (14, 23), (17, 30), (8, 31), (5, 25)], COAT, 3.5, 1.4, -0.8)
    # the visor
    f.paint({(x, y): (COAT, 1) for x in range(12, 28) for y in range(12, 18)} )
    f.paint({(x, y): (VIO, max(2, min(5, round(5.4 - abs(x - 23) * 0.42 - abs(y - 14.5) * 0.5 + 0.3 * wave(t))))) for x in range(15, 28) for y in range(13, 17)}, False)
    f.dot("white", 5, (23, 14), (24, 14))
    f.ball(11, 15, 2.4, 3.0, GOLD, lo=2, hi=5); f.dot(COAT, 1, (11, 15), (11, 14)); f.dot(GOLD, 4, (12, 19), (13, 20), (14, 21), (15, 21), (16, 21))
    # the hat
    panel(f, [(9, 8), (10, 2), (14, 0), (17, 1), (21, 0), (25, 3), (26, 8)], COAT, 3.4, 1.6, -0.9); f.dot(COAT, 1, (17, 2), (17, 3), (16, 4))
    f.paint({(x, y): (GOLD, (5 if x > 19 else 4) if y == 6 else 3) for x in range(9, 27) for y in (6, 7)})
    stroke(f, [(2, 11), (9, 9), (18, 9), (26, 9), (31, 10)], (0.6, 1.5, 1.7, 1.5, 0.6), COAT, 3.6, 1.4, 0.3)
    return cut(f)


def copyvine(t):
    f = Fig()
    LEAF, WOOD, GOLD, GLASS, ROSE = "plant_fern", "plant_bark", "plant_amber", "ice", "plant_wine"
    # leaves behind, a stem in front
    for k, a in enumerate((128, 162, 196, 230)):
        plate(f, 14 + 6 * math.cos(math.radians(a)), 15 + 6 * math.sin(math.radians(a)), a + 2 * wave(t, k * 0.2), 12, 6, LEAF, -1.5, 2.2 + 0.2 * k)
    panel(f, [(4, 32), (9, 28), (24, 28), (29, 32)], WOOD, 2.6, 1.2, -0.4)
    stroke(f, [(17, 33), (18, 28), (17, 22)], (3.2, 2.6, 2.4), LEAF, 2.8, 1.2, 0)
    plate(f, 14, 30, 196, 11, 6, LEAF, 2, 2.8); plate(f, 20, 30, -14, 11, 6, LEAF, -2, 3.1)
    # petals, few and fat
    for k in range(10):
        a = k * 36 + 18 + 1.5 * wave(t)
        plate(f, 17 + 6.5 * math.cos(math.radians(a)), 15 + 6.5 * math.sin(math.radians(a)), a, 7.2, 6, GOLD, 0, 3.0 - 0.6 * math.sin(math.radians(a)), False, 0, 0.5)
    # its heart is a mirror, and the face in it a made one
    f.paint({q: (GOLD, 2 if q[1] > 15 else 3) for q in oval(17, 15, 7.6, 7.6)})
    f.paint({(x, y): (GLASS, max(2, min(4, round(3.4 - (y - 15) * 0.14)))) for x, y in oval(17, 15, 6.4, 6.4)})
    f.dot(GLASS, 5, (12, 14), (13, 13), (14, 12), (15, 11), (16, 10), (13, 15), (14, 14))
    for x in (16, 20):
        f.dot(GLASS, 0, (x, 14), (x, 15), (x, 16))
    f.dot(GLASS, 0, (16, 19), (17, 19), (18, 19), (19, 19), (20, 18))
    # a bud on its brow
    for a, b in ((-125, 2.4), (-55, 3.4), (-90, 2.9)):
        plate(f, 17, 7, a, 8, 5.6, ROSE, 0, b, False, 0, 0.5)
    stroke(f, [(24, 24), (30, 22), (30, 17), (27, 17)], (1.0, 0.9, 0.8, 0.6), LEAF, 3.4, 0.8, 0)
    return cut(f)


def grease_monk(t):
    f = Fig()
    HOOD, SKIN, BEARD, BRASS, IRON = "cloth_drab", "skin", "ginger", "gold", "mech"
    # the boiler on his back
    panel(f, [(3, 2), (6, 2), (6, 9), (3, 9)], IRON, 2.8, 1.2, 0); f.paint({(x, y): (BRASS, 5 - y) for x in range(2, 8) for y in (1, 2)})
    panel(f, [(0, 9), (9, 9), (10, 28), (0, 28)], IRON, 2.8, 1.6, -0.4)
    for y in (11, 23):
        f.paint({(x, y + j): (BRASS, 4 - j) for x in range(-1, 11) for j in range(2)})
    f.ball(4, 18, 3.2, 3.2, BRASS, lo=2, hi=4); f.paint({q: ("fire", 5 if q[1] > 17 + wave(t) * 0.8 else 3) for q in oval(4, 18, 2.2, 2.2)}, False)
    # habit
    panel(f, [(3, 32), (7, 26), (26, 26), (30, 32)], HOOD, 2.8, 1.2, -0.5)
    stroke(f, [(8, 16), (8, 23), (14, 28)], (2.0, 3.0, 2.4), HOOD, 3.0, 1.4, 0.2)
    # the head, bald on top
    f.ball(18, 12, 8.6, 9.4, SKIN, lo=2, hi=5)
    f.ball(10, 14, 1.9, 2.4, SKIN, lo=2, hi=4); f.ball(27, 15, 2.6, 2.2, SKIN, lo=2, hi=4)
    f.dot("smoke", 1, (15, 5), (16, 5), (14, 6), (21, 4))
    stroke(f, [(10, 7), (9, 10), (11, 12)], (1.2, 1.7, 1.0), BEARD, 2.8, 1.0, 0)
    # goggles
    f.dot("leather", 1, *[(x, 11) for x in range(10, 15)]); f.dot("leather", 2, *[(x, 10) for x in range(10, 15)])
    for x in (18, 25):
        f.ball(x, 11, 3.0, 3.0, BRASS, lo=2, hi=4); f.paint({q: ("fire", 5 if q[0] + q[1] < x + 11 + wave(t) else 4) for q in oval(x, 11, 1.9, 1.9)}, False)
    f.dot(BEARD, 4, *[(x, 7) for x in range(16, 21)], *[(x, 7) for x in range(23, 27)]); f.dot(BEARD, 2, (16, 8), (20, 8))
    # a beard of five big locks under a moustache
    for k in (0, 4, 1, 3, 2):
        a = 146 - k * 28
        plate(f, 19 + 4 * math.cos(math.radians(a)), 19 + 1.5 * math.sin(math.radians(a)), a + 1.5 * wave(t, k * 0.2), 12.5 - abs(k - 2) * 0.6, 7, BEARD, 0, 2.5 + 0.28 * k)
    stroke(f, [(13, 19), (19, 17), (27, 19)], (1.2, 2.1, 1.0), BEARD, 3.6, 1.0, 0.1)
    return cut(f)


def dragon(t):
    f = Fig()
    HIDE, BELLY, HORN = "red", "orange", "bone"
    # neck: hide behind, plates before
    stroke(f, [(6, 35), (8, 26), (13, 18)], (7.5, 6.5, 5.5), HIDE, 2.5, 1.3, 0.1)
    panel(f, [(12, 24), (18, 23), (19, 32), (13, 32)], BELLY, 3.4, 1.0, -0.4)
    for y in (26, 29):
        f.dot(BELLY, 1, *[(x, y) for x in range(13, 19)])
    for x, y in ((3, 27), (5, 21)):
        plate(f, x, y, 200, 6, 4.6, HORN, 0, 3.0, False)
    # horns swept back
    stroke(f, [(13, 8), (8, 4), (2, 5), (-1, 2)], (1.8, 1.7, 1.2, 0.5), HORN, 2.5, 1.2, 0.3)
    stroke(f, [(16, 7), (13, 2), (7, -1)], (2.1, 1.7, 0.5), HORN, 3.2, 1.2, 0.3)
    # jaw, fire, teeth
    panel(f, [(12, 18), (17, 21), (27, 21), (29, 19), (27, 24), (17, 25), (12, 22)], HIDE, 2.3, 0.8, -0.5)
    f.paint({(x, y): ("fire", max(2, min(5, round(5.6 - (x - 16) * 0.22 + 0.5 * wave(t))))) for x in range(16, 29) for y in range(17, 21) if x + y < 47})
    # skull: a wedge with a heavy brow
    panel(f, [(9, 11), (12, 7), (18, 7), (23, 11), (29, 12), (31, 15), (30, 17), (15, 17), (9, 18)], HIDE, 3.0, 0.8, -1.3)
    f.ink(INK, (29, 13)); f.dot(HIDE, 5, (28, 12), (29, 12), (24, 11), (25, 12))
    for x in (18, 22, 26):
        f.dot(HORN, 5, (x, 18), (x + 1, 18), (x, 19)); f.dot(HORN, 4, (x, 20))
    # the eye under the brow
    f.dot(HIDE, 1, *[(x, 10) for x in range(16, 21)], (21, 11)); f.ink(INK, (16, 11), (17, 11), (20, 12), (16, 12)); f.dot("beast_amber", 5, (18, 11), (19, 11), (19, 12)); f.dot("beast_amber", 4, (17, 12)); f.ink(INK, (18, 12))
    # frill
    for k, a in enumerate((190, 166, 140)):
        plate(f, 11, 14 + k * 3, a + 2 * wave(t, k * 0.2), 7, 4.6, HIDE, 1, 2.6 + 0.3 * k)
    plate(f, 23, 11, -68, 5, 3.4, HORN, -0.6, 3.6, False)
    return cut(f)


def mole(t):
    f = Fig()
    FUR, HAT, NOSE, BRASS = "stone", "leather", "pink", "gold"
    # shoulders and a red waistcoat
    panel(f, [(0, 32), (3, 25), (10, 21), (24, 24), (30, 32)], FUR, 2.2, 1.0, -0.6)
    panel(f, [(11, 32), (13, 27), (26, 27), (29, 32)], "red", 3.0, 1.0, -0.5); f.dot(BRASS, 5, (21, 29), (21, 31))
    # head, running out to the nose
    f.ball(14, 15, 10, 9.5, FUR, lo=2, hi=4)
    panel(f, [(13, 13), (22, 14), (28, 17), (28, 20), (20, 24), (12, 24)], FUR, 3.4, 0.8, -1.2)
    f.dot(FUR, 1, *[(x, 22) for x in range(18, 25)], (17, 21)); f.paint({(x, y): ("bone", 5 if y < 24 else 4) for x in (22, 23, 24) for y in (22, 23, 24)}); f.dot("bone", 1, (23, 23), (23, 24))
    f.ball(29, 17 + 0.4 * wave(t), 2.9, 2.7, NOSE, lo=2, hi=4); f.dot("white", 5, (29, 15))
    # spectacles
    f.dot(BRASS, 3, *[(x, 13) for x in range(6, 13)])
    for x in (15, 22):
        f.ball(x, 14, 3.3, 3.3, BRASS, lo=2, hi=4); f.paint({q: ("ice", 5 if q[0] + q[1] < x + 13 else 3) for q in oval(x, 14, 2.3, 2.3)}, False); f.ink(INK, (x + 1, 14), (x + 1, 15), (x, 15))
    # a miner's hat with its lamp lit
    panel(f, [(5, 9), (6, 4), (10, 0), (17, 0), (22, 4), (23, 9)], HAT, 3.0, 1.6, -0.9); f.dot(HAT, 1, *[(13, y) for y in range(1, 8)])
    stroke(f, [(1, 11), (8, 9), (19, 9), (27, 11)], (0.7, 1.5, 1.7, 0.7), HAT, 3.4, 1.2, 0.3)
    f.ball(22, 5, 3.3, 3.3, BRASS, lo=2, hi=4); f.paint({q: ("fire", 5 if wave(t) > -0.4 or q[0] < 23 else 4) for q in oval(22.5, 5, 2.2, 2.2)}, False)
    # a paw of big claws
    f.ball(5, 29, 4.6, 3.8, FUR, lo=2, hi=4)
    for k in range(3):
        plate(f, 3 + k * 3, 27 + k * 0.5, -98 + k * 16, 7, 3.6, "bone", 0.5, 3.4, False)
    return cut(f)


def duplicator(t):
    f = Fig()
    STONE, GOLD, GLASS = "marble", "gold", "opal"
    # its own likeness a step behind
    panel(f, [(1, 32), (3, 14), (8, 7), (14, 7), (14, 32)], "marble_dark", 2.8, 1.0, -0.6); stroke(f, [(4, 15), (0, 14), (0, 10)], (1.2, 1.2, 0.8), "leather", 3, 1, 0)
    # shoulders and an arch for a head
    panel(f, [(4, 32), (7, 28), (28, 28), (31, 32)], STONE, 3.2, 1.2, -0.6)
    panel(f, [(8, 27), (8, 12), (11, 7), (15, 4), (21, 4), (25, 7), (28, 12), (28, 27)], STONE, 3.6, 1.2, -0.7)
    f.paint({(x, y): (GOLD, 4 if y == 26 else 2) for x in range(7, 30) for y in (26, 27)})
    for s in (-1, 1):
        stroke(f, [(18 + s * 9, 13), (18 + s * 13, 12), (18 + s * 13, 8), (18 + s * 10, 8)], (1.3, 1.4, 1.2, 0.7), GOLD, 3.3, 1.0, 0.1)
    for a in (-145, -35, -90):
        plate(f, 18, 5, a, 6.5, 4.6, GOLD, 0, 3.3, False, 0, 0.45)
    # the mirror: two halves of one face
    f.paint({q: (GOLD, 4 if q[1] < 13 else 3 if q[1] < 19 else 2) for q in oval(18, 15.5, 8.4, 10.2)})
    pool = oval(18, 15.5, 6.9, 8.7)
    split = lambda y: 18 + round(0.9 * math.sin(y * 0.6 + TAU * t))
    f.paint({(x, y): (GLASS, 3 if x < split(y) else 5 if x == split(y) else 2) for x, y in pool})
    for s in (-1, 1):
        f.dot(GLASS, 0, (18 + s * 2, 14), (18 + s * 3, 14), (18 + s * 4, 13), (18 + s * 5, 12), (18 + s * 3, 15), (18 + s * 4, 15), (18 + s * 5, 14), (18 + s * 5, 13), (18 + s * 4, 14)); f.dot("white", 5, (18 + s * 4, 14))
    f.dot(GLASS, 0, (15, 20), (16, 21), (17, 21), (18, 21), (19, 21), (20, 21), (21, 20))
    f.dot("white", 5, (13, 12), (14, 10), (14, 9))
    return cut(f)


def iron_sergeant(t):
    f = Fig()
    IRON, DARK, GOLD, RED = "mech", "mech_dark", "gold", "red"
    # his colours on a pole
    f.paint({(x, y): (IRON, 5 - x + 4) for x in (5, 6) for y in range(1, 30)}); f.dot(GOLD, 5, (5, 0), (6, 0)); f.dot(GOLD, 3, (5, 1), (6, 1))
    d = [round(0.7 * wave(t, -k * 0.2)) for k in range(6)]
    f.paint({(x, y + d[4 - x]): (RED, (3, 4, 3, 2, 3)[x] if y < 11 else 2) for x in range(0, 5) for y in range(2, 13 - (x == 0) - (x == 2) * 2)})
    f.dot(GOLD, 4, (2, 4 + d[2]), (2, 5 + d[2]), (2, 6 + d[2]), (2, 7 + d[2]), (1, 5 + d[2]), (3, 5 + d[2]))
    # shoulders, one with three stripes; a gun barrel past the jaw
    panel(f, [(22, 24), (32, 23), (32, 28), (22, 29)], DARK, 3.2, 0.6, -1.2); f.paint({(x, y): (GOLD, 4 if y < 26 else 2) for x in (28, 29) for y in range(23, 30)})
    panel(f, [(8, 32), (11, 26), (24, 26), (27, 32)], IRON, 2.8, 1.2, -0.5)
    f.ball(7, 29, 6.6, 5.4, IRON, lo=2, hi=5)
    for y in (27, 29):
        f.dot(GOLD, 4, (4, y), (5, y + 1), (6, y + 2), (7, y + 2), (8, y + 1), (9, y))
    # the great helm
    panel(f, [(10, 13), (11, 6), (15, 3), (21, 3), (26, 6), (28, 13)], IRON, 3.2, 1.6, -1.0)
    panel(f, [(17, 1), (20, 1), (21, 12), (17, 12)], DARK, 3.2, 1.0, -0.4); f.dot(GOLD, 4, (19, 3), (19, 6), (19, 9))
    f.paint({(x, y): (DARK, 0) for x in range(13, 29) for y in range(14, 19)})
    f.paint({(x, y): ("fire", max(2, min(5, round(5.5 - abs(x - 23) * 0.4 + 0.4 * wave(t))))) for x in range(15, 29) for y in (15, 16, 17)}, False)
    panel(f, [(9, 11), (28, 10), (31, 12), (31, 13), (9, 13)], GOLD, 3.4, 1.2, -0.5); f.dot(GOLD, 1, (13, 12), (18, 12), (23, 12))
    panel(f, [(10, 19), (28, 19), (30, 22), (27, 26), (14, 26), (10, 23)], IRON, 3.1, 1.6, -0.9)
    for x in (19, 22, 25):
        f.ink(INK, *[(x, y) for y in range(21, 25)]); f.dot(IRON, 5, *[(x + 1, y) for y in range(21, 25)])
    f.ball(12, 19, 2.6, 2.6, DARK, lo=1, hi=4); f.dot(GOLD, 5, (12, 18)); f.dot(GOLD, 3, (12, 19), (11, 18), (11, 19))
    return cut(f)


def brood_matron(t):
    f = Fig()
    SHELL, FLESH, HORN, EGG, FACE = "stone", "red", "bone", "plant_amber", "plant_husk"
    # eggs on her back
    panel(f, [(-1, 32), (0, 21), (7, 19), (16, 25), (22, 32)], FLESH, 2.2, 0.8, -0.4)
    for k, (x, y) in enumerate(((3, 22), (2, 29), (8, 28))):
        f.ball(x, y + 0.4 * wave(t, k * 0.33), 3.6, 3.6, EGG, lo=2, hi=5); f.dot(FLESH, 2, (x, y), (x + 1, y + 1))
    # neck and shell
    stroke(f, [(14, 32), (15, 26), (17, 21)], (5, 4.4, 4), FLESH, 2.7, 1.2, 0)
    plate(f, 14, 30, 178, 7, 6, SHELL, 0, 3.0); plate(f, 18, 30, 4, 12, 7, SHELL, 0, 3.2)
    # crest: red skin, five spines
    fan = {(x, y) for x, y in oval(16, 14, 9.0, 9.0) if x < 18 and y < 17}
    f.paint({(x, y): (FLESH, 3 if y < 10 else 2) for x, y in fan})
    for k in range(5):
        a = 184 + k * 25 + 1.5 * wave(t, k * 0.1)
        plate(f, 16 + 5 * math.cos(math.radians(a)), 14 + 5 * math.sin(math.radians(a)), a, 12, 3.0, HORN, 0, 3.1 + 0.15 * k, False)
    # an old face: brow, snout, jaw
    f.ball(18, 14, 6.8, 6.6, FACE, lo=3, hi=5)
    panel(f, [(17, 12), (24, 13), (28, 17), (28, 19), (17, 19)], FACE, 3.7, 0.7, -1.0)
    panel(f, [(14, 19), (28, 20), (28, 23), (23, 25), (16, 24)], FACE, 3.0, 0.7, -0.7)
    f.ink(INK, *[(x, 20) for x in range(18, 29)], (27, 17))
    f.dot(HORN, 5, (21, 19), (21, 18), (25, 19), (25, 18), (23, 21), (27, 21))
    f.dot(FACE, 1, *[(x, 12) for x in range(18, 24)], (24, 13)); f.ink(INK, (19, 13), (20, 13), (23, 14), (19, 14), (22, 14)); f.dot("beast_amber", 5, (21, 13), (22, 13), (21, 14)); f.dot("beast_amber", 4, (20, 14))
    f.dot(FACE, 2, (16, 16), (17, 17), (15, 15))
    # horns on the brow, an ear
    stroke(f, [(20, 10), (22, 5), (27, 2)], (1.7, 1.4, 0.4), HORN, 3.4, 1.1, 0.4); stroke(f, [(24, 12), (27, 9), (31, 8)], (1.2, 0.9, 0.4), HORN, 3.6, 0.8, 0.4)
    plate(f, 13, 16, 160, 7, 4.6, FACE, -0.8, 3.0); f.dot("gold", 4, (8, 20), (9, 20)); f.dot("gold", 2, (8, 21), (9, 21))
    return cut(f)


def fence(t):
    f = Fig()
    H, HD, BR, RED, LAMP = "hide", "hide_dark", "oldbrass", "scarf", "lamplight"
    # coat and its lapels
    px = panel(f, [(3, 64), (8, 55), (20, 49), (48, 49), (58, 54), (63, 64)], H, 2.7, 1.2, -0.5)
    seam(f, (34, 50), (36, 64), only=px); f.dot(BR, 4, (39, 57), (39, 62)); f.dot(BR, 5, (40, 57), (40, 62))
    panel(f, [(9, 57), (20, 47), (31, 62), (16, 63)], HD, 3.0, 1.2, -0.6); panel(f, [(34, 62), (47, 48), (57, 57), (49, 63)], HD, 3.2, 1.0, -0.6)
    # a face with most of it in the hat's shadow
    face = panel(f, [(23, 24), (49, 24), (51, 29), (56, 36), (54, 39), (50, 40), (48, 46), (27, 46), (23, 38)], "skin", 3.2, 1.4, -0.2)
    shade(f, [q for q in face if q[1] < 31], -1); shade(f, [q for q in face if q[1] < 28], -1)
    f.dot("skin", 1, *run((50, 40), (54, 40))); f.dot("skin", 2, *run((34, 35), (32, 40)))
    # hair and a moustache that has been looked after
    panel(f, [(20, 23), (31, 23), (31, 31), (29, 38), (26, 41), (22, 37), (20, 31)], "hair", 2.4, 1.0, -0.6)
    for x, y0, y1 in ((23, 26, 36), (26, 25, 38), (29, 25, 33)):
        shade(f, run((x, y0), (x + 1, y1)), 1)
    stroke(f, [(51, 41), (45, 40), (38, 42), (33, 39)], (1.0, 1.9, 1.5, 0.5), "hair", 3.2, 1.0, 0)
    # the lens: whatever he looks at has a price
    f.paint({q: (BR, 5 if q[1] < 31 else 3) for q in oval(44, 33, 5.6, 5.6)}); f.paint({q: (LAMP, 5 if (q[0] - 44) + (q[1] - 33) < -1 + wave(t) else 4 if (q[0] - 44) + (q[1] - 33) < 3 else 3) for q in oval(44, 33, 4.0, 4.0)})
    f.dot(BR, 4, *run((39, 36), (28, 47)))
    # scarf to the chin, its ends flying
    for k, (y, L) in enumerate(((49, 15), (54, 12))):
        w = [(17 - i * 3, y + 1.6 * math.sin(TAU * t + i * 0.8) * i * 0.3) for i in range(5)]
        stroke(f, w, (2.8, 2.9, 2.6, 2.3, 1.4), RED, 2.6 + k * 0.3, 1.2, 0.2)
    stroke(f, [(17, 45), (30, 51), (45, 50), (53, 45)], (3.4, 4.6, 4.6, 3.0), RED, 3.0, 1.5, 0.2, tex=lambda x, y, u, v: -0.9 if abs(v - 0.2) < 0.16 else 0)
    stroke(f, [(19, 50), (32, 56), (47, 54)], (2.4, 3.0, 2.2), RED, 2.6, 1.3, 0.2)
    # the hat
    px = panel(f, [(17, 19), (18, 6), (24, 2), (33, 5), (43, 1), (49, 6), (51, 18)], H, 2.9, 1.4, -0.9)
    seam(f, (33, 6), (32, 14), only=px)
    panel(f, [(16, 14), (51, 13), (52, 18), (16, 19)], RED, 3.0, 1.2, -0.5); f.g(41, 12, ["ghi", "hij", "hih", "ghi", " h "], H, LAMP, BR)
    stroke(f, [(1, 24), (12, 21), (30, 22), (50, 20), (64, 23)], (0.8, 2.8, 3.3, 2.8, 0.8), H, 3.0, 1.5, 0.3)
    return cut(f, 64)


def gardener(t):
    f = Fig()
    BARK, LEAF, PETAL, WINE, POLLEN = "plant_bark", "plant_fern", "plant_rose", "plant_wine", "plant_amber"
    # collar of ferns
    for row, (n, L, W, y, b) in enumerate(((9, 22, 9, 58, 2.1), (7, 18, 9, 55, 2.9))):
        for k in range(n):
            a = 176 - k * 172 / (n - 1.0)
            plate(f, 33 + 9 * math.cos(math.radians(a)), y + 3 * math.sin(math.radians(a)), a + (8 if a > 90 else -8) * (1 - row * 0.4) + 1.5 * wave(t, k * 0.13), L, W, LEAF, -4 if a > 90 else 4, b + 0.1 * k)
    stroke(f, [(26, 62), (33, 54), (38, 44)], (9, 8.4, 8), BARK, 2.4, 1.4, 0)
    # the head: a stump, hollow, with a light in it
    head = panel(f, [(20, 22), (27, 17), (45, 17), (53, 23), (54, 36), (49, 46), (42, 51), (28, 50), (20, 42)], BARK, 2.9, 1.5, -0.7)
    for x in (24, 29, 48, 51):
        line = [(x + round(1.4 * math.sin(y * 0.4 + x)), y) for y in range(19, 49)]
        shade(f, line, -1, head); shade(f, [(a + 1, b) for a, b in line], 1, head)
    hollow = {(x, y) for x, y in oval(40, 35, 10.0, 10.6)}
    f.paint({q: ("plant_bark", 0) for q in hollow})
    f.paint({q: (POLLEN, max(1, min(5, round(5.4 - 4.2 * (math.hypot((q[0] - 41) / 6.4, (q[1] - 36) / 7.2) - 0.1 * wave(t)))))) for q in oval(41, 36, 6.4, 7.2)}, False)
    for k in range(5):  # pollen drifting out of it
        u = (t + k / 5.0) % 1.0
        f.dot(POLLEN, 5 if k % 2 else 4, (round(47 + 14 * u + 2 * math.sin(k * 2 + 6 * u)), round(34 - 16 * u + 4 * math.sin(k))))
    plate(f, 30, 25, -4, 25, 7, LEAF, 4, 3.1)  # a brow of moss
    # a rose for a hat, petals over petals
    for row, (n, r, L, W, b, a0, a1) in enumerate(((9, 12, 20, 13, 2.3, 196, 344), (7, 8, 16, 12, 2.8, 204, 336), (5, 4, 12, 10, 3.2, 215, 325))):
        for k in range(n):
            a = a0 + (a1 - a0) * k / (n - 1.0) + 1.5 * wave(t, 0.2 * row)
            q = (36 + r * 1.35 * math.cos(math.radians(a)), 19 + r * 0.55 * math.sin(math.radians(a)))
            plate(f, q[0], q[1], a, L, W, WINE if row == 0 and k % 2 else PETAL, 0, b + 0.08 * k, True, 0.0, 0.5)
    f.ball(36, 13, 4.4, 3.4, POLLEN, lo=2, hi=5)
    for k in range(6):
        a = TAU * k / 6
        f.dot(POLLEN, 5, (round(36 + 5.6 * math.cos(a)), round(12.5 + 4 * math.sin(a))))
    plate(f, 17, 20, 162, 14, 6.4, LEAF, 3, 2.9); plate(f, 55, 20, 22, 12, 6, LEAF, -3, 3.0)
    return cut(f, 64)


FACES = {"marshal": marshal, "shepherd": shepherd, "fence": fence, "stoker": stoker, "architect": architect, "gardener": gardener,
         "night_agent": night_agent, "copyvine": copyvine, "grease_monk": grease_monk, "dragon": dragon, "mole": mole, "duplicator": duplicator, "iron_sergeant": iron_sergeant, "brood_matron": brood_matron}


OLD = ("fence", "gardener")


def build():
    import plants, icons  # their ramps
    for who, draw in FACES.items():
        n, off = (64, 20) if who in OLD else (32, 10)
        cell, frames = n + 2 * off, []
        for k in range(6):
            im = draw(k / 6.0).render(cell, off)
            im.paste((0, 0, 0, 0), (0, n + off, cell, cell))  # no outline under the bust: the frame is there
            frames.append(im)
        PACK.add("face_" + who, n, cell, {"idle": frames}, (n // 2, n // 2))


KINDS = ["face_" + who for who in FACES]
