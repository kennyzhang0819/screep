"""The commanders themselves, for the page where one is picked: busts 64 pixels square, each in what his army wears,
stirring a little. They look to the right like everybody. See docs/missions/commanders.md."""
import math
import core
from core import Fig, INK, PACK, rnd
from forge import panel, area, oval, run, seam, rivets, stripe, shade, pane
from kit import stroke, spline, plate, fang, socket, carve
import army_marshal as AM
import army_shepherd as AS
import army_stoker as AT
import army_architect as AA
import army_fence as AF

TAU = 2 * math.pi
wave = lambda t, ph=0.0: math.sin(TAU * (t + ph))


def cut(f):
    """The frame hides what is under the bust."""
    for q in [q for q in f.px if q[1] > 63]:
        dict.pop(f._px, q)
    return f


def marshal(t):
    f = Fig()
    P, L, G, C, W = AM.INKS
    # the plume, a horsehair brush as long as his arm
    pts = [(52, 13), (44, 3), (30, -1), (16, 4), (7, 16), (5, 31), (9 + wave(t), 45)]
    stroke(f, pts, (1.6, 4.6, 6.6, 7.4, 7.0, 5.6, 2.2), C, 2.9, 1.5, -0.4, tex=lambda x, y, u, v: -1.0 if (u * 44) % 5 < 1.2 else 0.5 if (u * 44) % 5 < 2.6 else 0)
    # greatcoat, epaulettes, the white belts
    px = panel(f, [(3, 64), (7, 57), (18, 52), (50, 52), (59, 56), (63, 64)], C, 2.8, 1.2, -0.5)
    stripe(f, px, (22, 50), (42, 66), 5, W); stripe(f, px, (46, 50), (28, 66), 5, W)
    f.g(31, 57, [" hi ", "hiij", "ghih", " gh "], P, L, G)
    for x0, dk in ((50, 0.6), (1, 0.0)):
        f.paint({q: (G, max(1, min(5, round(3.4 - dk - (q[1] - 56) * 0.5 + (q[0] - x0) * 0.08)))) for q in oval(x0 + 6.5, 56, 7.2, 3.8)})
        for i in range(7):
            f.dot(G, 4 if i % 2 else 2, *[(x0 + i * 2, y) for y in range(59, 64)])
    # gorget
    panel(f, [(18, 48), (51, 48), (54, 54), (15, 54)], G, 3.0, 1.4, -0.7)
    # the helmet
    px = panel(f, [(17, 22), (21, 13), (31, 8), (42, 9), (51, 16), (56, 26), (55, 39), (49, 49), (22, 49), (17, 38)], P, 3.1, 1.7, -0.9)
    seam(f, (27, 9), (24, 22), only=px); seam(f, (43, 9), (45, 22), only=px); seam(f, (28, 31), (27, 48), only=px); seam(f, (18, 35), (39, 35), only=px)
    rivets(f, (20, 32), (20, 39), (23, 45), (32, 40), (35, 45), (53, 38), (51, 44), (34, 13), (37, 13), (24, 17))
    panel(f, [(19, 22), (56, 22), (60, 27), (19, 27)], G, 3.2, 1.2, -0.7)
    f.dot(G, 5, *[(x, 23) for x in range(38, 56)])
    slit = {(x, y) for x in range(26, 59) for y in range(28, 34)} | {(x, y) for x in range(42, 49) for y in range(34, 48)}
    f.paint({q: (L, 0) for q in slit})
    k = 5 if wave(t) > -0.4 else 4
    for y, s in ((30, 4), (31, k), (32, 3)):
        f.dot(L, s, *[(x, y) for x in range(31, 57)])
    f.dot(L, 5, *[(x, y) for x in range(46, 54) for y in (30, 31)]); f.dot(L, 3, *[(x, y) for x in range(44, 47) for y in range(35, 40)]); f.dot(L, 2, *[(x, y) for x in (44, 45) for y in range(40, 44)])
    return cut(f)


def shepherd(t):
    f = Fig()
    WOOL, BONE, CORD, COAL = AS.WOOL, AS.BONE, AS.CORD, AS.COAL
    # the crook over his shoulder, its lamp behind his head
    stroke(f, [(9, 66), (8, 40), (7, 16), (10, 5), (18, 3), (22, 9), (19, 14)], (1.6, 1.6, 1.5, 1.7, 1.7, 1.5, 0.8), BONE, 2.4, 1.1, 0.2)
    AS.coat(f, [(2, 62, 60, 62, 15, 168, 22, 15, 2.4, 1.8, 0), (8, 54, 54, 53, 13, 176, 12, 14, 2.4, 2.4, 0)], t)
    AS.coals(f, 34, 59, 8, 6.5, t, 5)
    AS.coat(f, [(10, 47, 48, 46, 11, 186, 30, 13, 2.3, 2.9, 1), (14, 40, 40, 38, 8, 196, 84, 12, 2.2, 3.1, 1)], t, (0, 0), 7)
    stroke(f, [(14, 47), (28, 55), (47, 50)], (1.8, 2.1, 1.4), CORD, 3, 1.1, 0)
    AS.bell(f, 27, 54, 2, t, True); AS.bell(f, 38, 53, 2, t + 0.3, True)
    AS.ram_horn(f, 25, 21, 15, 1.2, 1.1)
    AS.mask(f, 29, 24, 1.85, 13)
    AS.ram_horn(f, 20, 25, 17.5, 0.0, 1.15)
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
    return cut(f)


def stoker(t):
    f = Fig()
    IRON, RED, MELT, STEEL = AT.IRON, AT.RED, AT.MELT, AT.STEEL
    # chimneys on his back, breathing
    for x, h, ph in ((8, 12, 0.0), (17, 6, 0.4)):
        for i in range(3):
            k = (t + ph + i / 3.0) % 1.0
            f.ball(x + 2 - 6 * k * k, h - 3 - 14 * k, 2.4 + 2.2 * math.sin(math.pi * k), 2.2 + 1.8 * math.sin(math.pi * k), "smoke", lo=2, hi=4, rim=False)
        panel(f, [(x - 1, h), (x + 5, h), (x + 6, 50), (x - 2, 50)], IRON, 2.6, 1.2, 0); panel(f, [(x - 2, h - 1), (x + 6, h - 1), (x + 6, h + 3), (x - 2, h + 3)], RED, 3.0, 1.2, -0.5)
        f.dot(MELT, 4 if wave(t, ph) > 0 else 3, *[(x + i, h - 2) for i in range(5)])
    # shoulders of shell, fire along the joints
    stroke(f, [(6, 62), (30, 56), (58, 62)], (8, 11, 8), IRON, 2.0, 1.2, 0)
    for k, (x, y, a, L, W) in enumerate(((22, 52, 164, 25, 14), (20, 57, 172, 24, 13), (44, 52, 14, 24, 13), (46, 57, 8, 22, 12))):
        plate(f, x, y, a, L, W, RED, 3 if a > 90 else -3, 2.6 + 0.2 * k)
    f.dot(MELT, 5, *[(x, 60 + (x % 5 == 0)) for x in range(24, 43)]); f.dot(MELT, 3, *[(x, 61) for x in range(26, 41)])
    # the helm: an iron pot under a crest of plates, bars for a face, and a furnace behind them
    f.paint({q: (IRON, max(1, min(5, round(2.7 + 0.05 * (q[0] - 34) - 0.05 * (q[1] - 30))))) for q in oval(34, 30, 20, 21.5)})
    for k in range(6):
        a = -168 + k * 27
        r = math.radians(a)
        plate(f, 33 + 10 * math.cos(r), 26 + 10 * math.sin(r), a, 17 - abs(k - 2.5), 13, RED, 1.5, 2.3 + 0.22 * k)
    panel(f, [(21, 25), (52, 22), (57, 26), (57, 30), (21, 31)], STEEL, 2.9, 1.2, -0.6)
    rivets(f, (25, 28), (33, 27), (41, 26), (49, 25))
    hole = area([(27, 32), (55, 30), (56, 41), (50, 48), (30, 48)])
    f.paint({q: (MELT, max(1, min(5, round(2.2 + (q[1] - 31) * 0.17 + 0.8 * math.sin(q[0] * 0.6 + q[1] * 0.4 + TAU * t))))) for q in hole})
    for x in (31, 36, 41, 46, 51):
        f.paint({(x + i, y): (IRON, (4, 2)[i]) for i in range(2) for y in range(31, 49) if (x + i, y) in hole})
    panel(f, [(26, 47), (52, 47), (48, 54), (30, 54)], STEEL, 2.6, 1.2, -0.7)
    f.ball(22, 37, 5.2, 5.2, STEEL, lo=1, hi=5); f.ball(22, 37, 2.4, 2.4, MELT, lo=3, hi=5)
    return cut(f)


def architect(t):
    f = Fig()
    GOLD, NIGHT, GLASS, ROSE = AA.GOLD, AA.NIGHT, AA.GLASS, AA.ROSE
    # a sun of feathers behind the head
    for row, (L, W, r, b) in enumerate(((22, 8, 15, 2.2), (15, 7, 13, 2.9))):
        for k in range(15):
            a = 150 + 14.6 * k + (7.3 if row else 0) + 1.5 * wave(t, k * 0.1)
            q = (33 + r * math.cos(math.radians(a)), 27 + r * math.sin(math.radians(a)))
            AA.leaf(f, q[0], q[1], a, L, W, 1.0, b + 0.5 * math.sin(math.radians(a)) * -0.8, NIGHT if row == 0 and k % 3 == 1 else GOLD)
    # robe, collar of petals
    stroke(f, [(4, 66), (20, 56), (34, 53), (48, 56), (62, 66)], (7, 9, 10, 9, 7), NIGHT, 2.5, 1.4, 0)
    for k in range(7):
        a = 150 - k * 20
        AA.leaf(f, 33 + 6 * math.cos(math.radians(a)), 47 + 3 * math.sin(math.radians(a)), a + (6 if a > 90 else -6), 21 - abs(k - 3) * 0.6, 9.5, 0, 2.5 + 0.13 * k)
    # hood
    stroke(f, [(20, 48), (15, 32), (21, 15), (36, 9), (49, 15)], (4.5, 5.4, 5.6, 5.0, 2.4), NIGHT, 2.8, 1.5, 0.1)
    # the mask: a smooth almond of gold, folded down its middle, no eyes in it, only the light behind the seam
    px = {q for q in oval(37, 30, 13.5, 18.5) if q[1] < 30 or abs(q[0] - 37 - (q[1] - 30) * 0.06) < 13.5 * (1 - ((q[1] - 30) / 21.0) ** 1.7)}
    f.paint({(x, y): (GOLD, max(1, min(5, round((2.6 if x < 41 else 4.0) + (x - 37) * 0.05 - (y - 30) * 0.035 + (0.8 if x == 41 else 0))))) for x, y in px})
    for a, b in (((27, 27), (39, 31)), ((43, 31), (50, 28))):  # closed lids, engraved
        shade(f, run(a, b), -2); shade(f, [(x, y + 1) for x, y in run(a, b)], 1)
    k = 5 if wave(t) > -0.3 else 4
    f.dot(GLASS, k, *[(41, y) for y in range(33, 47)]); f.dot(GLASS, 3, *[(40, y) for y in range(35, 45)]); f.dot(ROSE, 4, *[(42, y) for y in range(35, 44)])
    shade(f, run((34, 42), (39, 43)), -1)
    AA.gem(f, 40, 17, 14, 7.4, -90, t)
    for s in (-1, 1):
        AA.leaf(f, 40 + s * 4, 21, -90 + s * 52, 12, 4.6, s * 2, 3.2)
    AA.leaf(f, 22, 44, -96, 21, 7, 3, 3.0)
    return cut(f)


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
    return cut(f)


def glow(f, ramp, cells, mid, r, t=0.0, top=5.4):
    """Light brightest at `mid`, fading over `r`."""
    f.paint({q: (ramp, max(1, min(5, round(top - 4.0 * math.hypot(q[0] - mid[0], q[1] - mid[1]) / r + 0.4 * wave(t))))) for q in cells}, False)


def night_agent(t):
    f = Fig()
    COAT, SUIT, GOLD, VIO = "cloth_dark", "dusk", "gold", "purple"
    # what he does to minds hangs in the air behind him
    for k in range(5):
        a = TAU * (k / 5.0 + 0.04 * wave(t, k * 0.2))
        x, y = round(27 + 26 * math.cos(a)), round(24 + 20 * math.sin(a))
        f.dot(VIO, 3, (x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)); f.dot(VIO, 5, (x, y))
    # shoulders, a coat with its collar up
    px = panel(f, [(2, 64), (6, 56), (18, 50), (50, 50), (60, 56), (63, 64)], COAT, 3.0, 1.4, -0.6)
    seam(f, (40, 52), (43, 64), only=px); f.dot(GOLD, 4, (47, 57), (48, 62)); f.dot(GOLD, 2, (47, 58), (48, 63))
    panel(f, [(10, 35), (17, 33), (26, 46), (34, 60), (21, 63), (11, 52)], COAT, 3.3, 1.6, -0.9)
    # the face, thin, half of it mask
    face = panel(f, [(22, 19), (46, 19), (50, 26), (55, 32), (51, 35), (49, 44), (42, 49), (30, 48), (23, 38)], "skin", 3.1, 1.6, -0.3)
    shade(f, [q for q in face if q[1] < 24], -1); shade(f, [q for q in face if q[0] < 29], -1)
    panel(f, [(23, 36), (34, 37), (51, 35), (52, 41), (47, 49), (38, 53), (27, 50)], SUIT, 2.9, 1.6, -0.7)
    for y in (41, 44, 47):
        shade(f, run((40, y), (47, y)), -1)
    panel(f, [(20, 24), (27, 24), (27, 37), (21, 37)], "hair", 2.2, 0.8, -0.5)
    # a visor with one violet lamp in it
    panel(f, [(23, 23), (52, 22), (56, 25), (55, 31), (49, 34), (25, 32)], COAT, 2.4, 1.0, -0.8)
    slit = area([(33, 25), (52, 24), (54, 26), (53, 30), (48, 31), (34, 30)])
    glow(f, VIO, slit, (47, 27), 12, t)
    f.dot(VIO, 5, *[(x, 27) for x in range(43, 51)]); f.dot("white", 5, (47, 26), (48, 26), (47, 27), (48, 27))
    # headset
    f.ball(23, 29, 5.0, 6.0, GOLD, lo=1, hi=5); f.ball(23, 29, 2.5, 3.2, COAT, lo=1, hi=3); f.dot(VIO, 5 if wave(t) > 0 else 3, (23, 29), (24, 29))
    stroke(f, [(23, 34), (28, 42), (38, 44)], (0.9, 0.8, 1.2), GOLD, 3.0, 0.8, 0)
    # the hat: brim low, a gold band
    px = panel(f, [(18, 17), (20, 5), (27, 1), (36, 4), (45, 2), (51, 8), (52, 17)], COAT, 3.2, 1.8, -1.0)
    stroke(f, [(35, 4), (33, 10), (34, 14)], (0.6, 0.8, 0.5), COAT, 1.4, 0.3, 0, rim=False)
    panel(f, [(17, 13), (52, 12), (53, 17), (17, 18)], GOLD, 3.0, 1.5, -0.7)
    stroke(f, [(5, 23), (16, 20), (34, 20), (52, 19), (63, 22)], (0.8, 2.6, 3.0, 2.6, 0.9), COAT, 3.3, 1.7, 0.4)
    return cut(f)


def copyvine(t):
    f = Fig()
    LEAF, WOOD, GOLD, GLASS, ROSE = "plant_fern", "plant_bark", "plant_amber", "ice", "plant_wine"
    # leaves for a mane
    for k in range(9):
        a = 118 + k * 21
        plate(f, 27 + 8 * math.cos(math.radians(a)), 30 + 8 * math.sin(math.radians(a)), a + 2.5 * wave(t, k * 0.13), 25 - (k % 2) * 5, 10, LEAF, -3 if k < 5 else 3, 2.0 + 0.1 * k)
    # shoulders of twisted vine
    for k, pts in enumerate(([(3, 66), (14, 57), (30, 58), (44, 66)], [(12, 66), (30, 54), (48, 57), (61, 66)], [(22, 66), (30, 57), (36, 44)], [(42, 66), (36, 56), (30, 44)])):
        stroke(f, pts, (4.6, 5.2, 4.6), LEAF if k % 2 else WOOD, 2.6 + 0.1 * k, 1.5, 0.2, tex=lambda x, y, u, v: -0.8 if (u * 30) % 6 < 1 else 0)
    plate(f, 16, 58, 200, 14, 8, LEAF, 3, 2.9); plate(f, 50, 57, -18, 13, 7, LEAF, -3, 3.1)
    # a flower whose heart is a mirror
    for k in range(13):
        a = k * 360 / 13.0 + 1.5 * wave(t)
        plate(f, 34 + 12 * math.cos(math.radians(a)), 28 + 12 * math.sin(math.radians(a)), a, 12, 9, GOLD, 0, 2.7 - 0.7 * math.sin(math.radians(a)), True, 0, 0.5)
    f.paint({q: (GOLD, 4 if q[1] < 28 else 2) for q in oval(35, 28, 14.4, 14.4)})
    glass = oval(35, 28, 12.0, 12.0)
    f.paint({(x, y): (GLASS, max(1, min(5, round(3.0 - (x - 35) * 0.05 - (y - 28) * 0.1)))) for x, y in glass})
    # in it, whoever looks: a face of its own making
    d = round(wave(t))
    for q in glass:
        if (q[0] + q[1] - 50 - 2 * d) in (0, 1, 2, 3, 8, 9):
            f.px[q] = (GLASS, 5)
    for x in (33, 42):
        f.paint({q: ("ice", 0) for q in oval(x, 27, 2.0, 3.2)}, False); f.dot("white", 5, (x + 1, 25))
    f.dot("ice", 1, *run((33, 34), (36, 36)), *run((36, 36), (42, 33)))
    # a bud on its brow, a tendril feeling ahead
    for a, b in ((-122, 2.3), (-62, 3.2), (-92, 2.8)):
        plate(f, 32, 15, a, 15, 9, ROSE, 0, b, True, 0, 0.5)
    stroke(f, [(47, 44), (57, 42), (60, 33), (55, 30), (53, 34)], (1.7, 1.5, 1.2, 1.0, 0.6), LEAF, 3.2, 1.2, 0)
    return cut(f)


def grease_monk(t):
    f = Fig()
    HOOD, SKIN, BEARD, BRASS, IRON = "cloth_drab", "skin", "ginger", "gold", "mech"
    # the boiler on his back, and its stack
    panel(f, [(7, 2), (13, 2), (13, 18), (7, 18)], IRON, 2.6, 1.6, 0); panel(f, [(5, 1), (15, 1), (15, 5), (5, 5)], BRASS, 3.0, 1.4, -0.6)
    px = panel(f, [(1, 20), (5, 14), (18, 14), (24, 20), (24, 56), (1, 56)], IRON, 2.8, 1.8, -0.4)
    for y in (22, 46):
        panel(f, [(0, y), (24, y), (24, y + 4), (0, y + 4)], BRASS, 3.0, 1.5, -0.6); rivets(f, (4, y + 2), (10, y + 2), (16, y + 2))
    fire = oval(9, 35, 5.4, 5.4)
    f.paint({q: (BRASS, 3 if q[1] < 35 else 2) for q in oval(9, 35, 7.2, 7.2)}); glow(f, "fire", fire, (9, 37), 6, t)
    for x in (7, 11):
        f.dot(IRON, 1, *[(x, y) for y in range(30, 41)])
    # habit and hood thrown back
    px = panel(f, [(6, 64), (12, 53), (24, 47), (50, 49), (59, 55), (63, 64)], HOOD, 2.8, 1.4, -0.6)
    for a, b in (((20, 52), (17, 64)), ((52, 54), (55, 64))):
        seam(f, a, b, only=px)
    stroke(f, [(15, 30), (15, 44), (24, 54), (40, 57)], (5.0, 7.0, 6.4, 4.0), HOOD, 3.0, 1.7, 0.2)
    # a broad head, bald on top, oil on it
    f.ball(36, 24, 16.5, 17.5, SKIN, lo=2, hi=5)
    f.ball(20, 29, 3.6, 4.8, SKIN, lo=1, hi=4)
    f.dot(SKIN, 1, (20, 28), (20, 29), (21, 30))
    panel(f, [(47, 24), (55, 27), (58, 32), (54, 35), (46, 34)], SKIN, 3.2, 1.0, -1.0)
    f.dot("hh_oil" if "hh_oil" in core.RAMPS else "smoke", 2, *run((28, 11), (33, 9)), (30, 12), (31, 12), *run((25, 22), (26, 25)))
    # tonsure and a beard like a forge
    stroke(f, [(20, 14), (17, 21), (22, 26)], (2.6, 3.6, 2.4), BEARD, 2.6, 1.3, 0)
    for k in range(8):
        a = 158 - k * 19
        plate(f, 38 + 11 * math.cos(math.radians(a)), 36 + 5 * math.sin(math.radians(a)), a + 2 * wave(t, k * 0.1), 23 - abs(k - 4) * 1.4, 10, BEARD, -3 if a > 90 else 3, 2.2 + 0.18 * k)
    stroke(f, [(29, 36), (40, 35), (54, 38)], (2.6, 3.6, 1.8), BEARD, 3.4, 1.3, 0.2)
    # welding goggles, pushed down
    stroke(f, [(20, 21), (34, 21), (52, 22)], (1.6, 1.8, 1.6), "leather", 2.2, 1.0, 0)
    for x, r in ((37, 6.0), (50, 4.6)):
        f.paint({q: (BRASS, 4 if q[1] < 23 else 2) for q in oval(x, 23, r, 6.0)}); glow(f, "fire", oval(x, 23, r - 1.8, 4.2), (x + 1, 24), 6, t); f.dot("white", 5, (x - 1, 21), (x, 21))
    stroke(f, [(29, 15), (38, 13), (45, 16)], (0.8, 1.8, 1.2), BEARD, 3.4, 1.0, 0); stroke(f, [(47, 16), (54, 16)], (1.4, 0.9), BEARD, 3.6, 1.0, 0)
    return cut(f)


def dragon(t):
    f = Fig()
    HIDE, BELLY, HORN = "red", "orange", "bone"
    # a wing behind
    for k, (x, y) in enumerate(((0, 4), (3, 20), (6, 34))):
        panel(f, [(26, 44), (x, y), (x + 7, y + 17)], "orange", 1.9 + 0.2 * k, 0.8, -0.5); stroke(f, [(26, 44), (12 + k, 26 + k * 6), (x, y)], (2.2, 1.5, 0.7), HIDE, 2.4, 1.0, 0)
    # neck, plates down its throat
    scales = lambda x, y, u, v: -0.9 if (x + (y // 3 % 2) * 2) % 5 == 0 and y % 3 else 0.4 if y % 3 == 0 else 0
    stroke(f, [(14, 70), (18, 52), (25, 38), (32, 27)], (17, 14, 11.5, 10), HIDE, 2.6, 1.5, 0.1, tex=scales)
    stroke(f, [(34, 68), (33, 54), (36, 43)], (7.5, 6.4, 4.0), BELLY, 3.2, 1.3, 0, tex=lambda x, y, u, v: -1.4 if y % 5 == 0 else 0)
    for x, y, a, L in ((4, 56, 196, 13), (7, 45, 204, 14), (12, 34, 210, 14)):
        plate(f, x + 3, y, a, L, 8, HORN, -2, 2.8)
    # lower jaw and the fire behind the teeth
    stroke(f, [(28, 36), (40, 43), (54, 42)], (6.0, 4.4, 1.8), HIDE, 2.2, 1.2, 0.2)
    glow(f, "fire", area([(35, 33), (59, 33), (56, 40), (40, 40)]), (38, 37), 20, t)
    for x in (42, 47, 52):
        fang(f, x, 40, 0.5, -4.5, 1.2, 0.4)
    # skull: brow, long snout, nostril
    f.ball(31, 25, 13, 12, HIDE, tex=lambda x, y: -0.6 if (x * 2 + y * 3) % 11 == 0 else 0, lo=1, hi=4)
    stroke(f, [(28, 25), (41, 25), (53, 28), (61, 31)], (9.5, 7.2, 5.4, 4.0), HIDE, 2.9, 1.7, 0.3)
    stroke(f, [(34, 18), (44, 20), (55, 24)], (2.0, 1.8, 1.0), HIDE, 4.2, 0.8, 0, rim=False)
    f.ink(INK, (59, 28), (60, 28), (60, 29)); shade(f, run((57, 26), (61, 26)), 1)
    for x, L in ((41, 6), (47, 5), (53, 5), (58, 4)):
        fang(f, x, 33, 0.6, L, 1.3)
    stroke(f, [(32, 20), (38, 19), (45, 23)], (1.6, 2.6, 1.0), HIDE, 2.0, 1.4, 0)
    socket(f, 39, 24, 4.0, 2.4, (1, 0)); f.dot("beast_amber", 4, (38, 24), (41, 24)); f.dot("beast_amber", 5, (39, 24), (40, 23)); f.ink(INK, (40, 24), (40, 25))
    # horns, swept back, and the frill at the cheek
    for k, (x, y, a) in enumerate(((20, 33, 172), (22, 38, 158), (26, 42, 140))):
        plate(f, x, y, a + 2 * wave(t, k * 0.2), 14 - k, 7, HIDE, 2, 2.6 + 0.2 * k)
    for pts, w, b in (([(27, 15), (17, 10), (6, 13), (1, 7)], (3.6, 3.2, 2.0, 0.5), 2.4), ([(33, 14), (27, 5), (17, 1), (10, -4)], (4.0, 3.4, 2.2, 0.5), 3.0)):
        stroke(f, pts, w, HORN, b, 1.5, 0.5, tex=lambda x, y, u, v: -0.9 if (u * 32) % 4 < 1 else 0)
    plate(f, 47, 21, -72, 8, 5, HORN, -1, 3.2)
    return cut(f)


def mole(t):
    f = Fig()
    FUR, HAT, NOSE, BRASS = "stone", "leather", "pink", "gold"
    nap = lambda x, y, u=0, v=0: -0.8 if rnd(x // 2, y // 3, 5) < 0.2 else 0.6 if rnd(x // 2, y // 3, 5) > 0.82 else 0
    # a body that is all shoulders, in a waistcoat
    stroke(f, [(2, 60), (20, 50), (44, 56), (60, 70)], (14, 17, 15, 10), FUR, 2.3, 1.4, 0, tex=nap)
    panel(f, [(14, 64), (22, 53), (36, 56), (52, 54), (60, 64)], "red", 2.6, 1.2, -0.6)
    f.dot(BRASS, 5, (40, 59), (41, 63)); f.dot(BRASS, 3, (41, 59), (42, 63))
    # head: a dome that runs out into the snout
    f.ball(28, 31, 21, 18.5, FUR, tex=nap, lo=1, hi=4)
    stroke(f, [(28, 34), (42, 36), (54, 37)], (15, 10.5, 6.2), FUR, 2.9, 1.7, 0.4, tex=nap)
    # nose, pink and wet, and the teeth under it
    stroke(f, [(38, 45), (46, 46), (54, 43)], (1.0, 1.6, 0.9), "flesh" if "flesh" in core.RAMPS else NOSE, 1.6, 0.6, 0)
    panel(f, [(47, 43), (53, 43), (53, 50), (47, 50)], "bone", 4.0, 0.8, -0.8); f.dot("bone", 1, *[(50, y) for y in range(44, 50)])
    f.ball(58, 36 + 0.5 * wave(t), 5.6, 5.2, NOSE, lo=1, hi=5); f.dot(NOSE, 1, (60, 37), (61, 37), (57, 39)); f.dot(NOSE, 5, (58, 33), (59, 33))
    for y0, y1 in ((38, 35), (40, 41), (42, 46)):
        f.dot("bone", 3, *run((48, y0), (39, y1 + round(wave(t)))))
    # small round spectacles he does not see through
    f.dot(BRASS, 3, *run((12, 27), (28, 29)))
    for x, r in ((34, 7.0), (48, 5.2)):
        f.paint({q: (BRASS, 4 if q[1] < 29 else 2) for q in oval(x, 29, r, 6.6)}); f.paint({(a, b): ("ice", max(1, min(5, round(2.6 - (a - x) * 0.2 - (b - 29) * 0.25)))) for a, b in oval(x, 29, r - 1.7, 5.0)})
        f.dot("white", 5, (x - 2, 26), (x - 1, 26), (x - 2, 27)); f.ink(INK, (x + 1, 30), (x + 2, 30), (x + 1, 31), (x + 2, 31))
    # a miner's hat, its lamp lit
    px = panel(f, [(10, 19), (12, 8), (21, 1), (35, 1), (44, 8), (47, 18)], HAT, 3.0, 1.7, -1.0)
    seam(f, (28, 1), (27, 17), only=px); rivets(f, (15, 14), (21, 15), (34, 15))
    stroke(f, [(3, 22), (18, 19), (38, 19), (55, 22)], (1.2, 2.9, 3.2, 1.4), HAT, 3.1, 1.6, 0.3)
    for q, c in (((49, 10), 3), ((58, 6), 2), ((59, 14), 2)):
        f.dot("fire", c + (wave(t) > 0), q, (q[0] + 1, q[1]))
    f.ball(45, 11, 6.0, 6.0, BRASS, lo=1, hi=5); glow(f, "fire", oval(46, 11, 4.2, 4.2), (47, 11), 6, t, 5.8)
    # one paw, all claw
    f.ball(9, 58, 9, 8, FUR, tex=nap, lo=1, hi=4)
    for k in range(4):
        plate(f, 6 + k * 4, 56 + k, -100 + k * 20, 14, 5, "bone", 1, 3.0)
    return cut(f)


def duplicator(t):
    f = Fig()
    STONE, GOLD, GLASS = "marble", "gold", "opal"
    # its own likeness a step behind it
    for dx, ramp, by in ((-9, "marble_dark", -0.2), (0, STONE, 0.0)):
        o = lambda pts: [(x + dx, y + (4 if dx else 0)) for x, y in pts]
        gold = GOLD if not dx else "leather"
        panel(f, o([(4, 68), (11, 56), (24, 51), (46, 51), (58, 56), (64, 68)]), ramp, 3.0 + by, 1.6, -0.7)
        panel(f, o([(17, 51), (52, 51), (55, 57), (15, 57)]), gold, 3.0, 1.6, -0.8)
        # an arch for a head
        px = panel(f, o([(15, 53), (14, 26), (19, 14), (28, 7), (35, 5), (42, 7), (51, 14), (56, 26), (55, 53)]), ramp, 3.4 + by, 1.8, -0.8)
        for a, b in (((15, 34), (20, 34)), ((50, 34), (56, 34)), ((20, 13), (25, 18)), ((50, 13), (46, 18))):
            seam(f, *o([a, b]), only=px)
        for s in (-1, 1):  # volutes and a finial
            stroke(f, o([(35 + s * 17, 24), (35 + s * 25, 22), (35 + s * 26, 14), (35 + s * 21, 13), (35 + s * 21, 17)]), (2.4, 2.4, 2.0, 1.6, 0.8), gold, 3.0, 1.4, 0.2)
        plate(f, 35 + dx, 9 + (4 if dx else 0), -90, 13, 10, gold, 0, 3.0, True, 0, 0.45)
        for s in (-1, 1):
            plate(f, 35 + dx + s * 3, 9 + (4 if dx else 0), -90 + s * 52, 10, 6, gold, s * 2, 2.9)
    # the mirror
    rim = oval(35, 31, 16.0, 20.0)
    f.paint({(x, y): (GOLD, max(1, min(5, round(3.2 - (y - 31) * 0.09 + (x - 35) * 0.03)))) for x, y in rim})
    pool = oval(35, 31, 13.2, 17.2)
    f.paint({(x, y): (GLASS, 1 if y > 43 else 2) for x, y in pool})
    # one half of the face is rose, the other its reflection
    half = lambda y: 35 + 1.6 * math.sin(y * 0.35 + TAU * t)
    for x, y in pool:
        if x < half(y):
            f.px[x, y] = (GLASS, 3 if (x + y) % 17 > 2 else 4)
    for x, y in pool:
        if abs(x - half(y)) < 0.8:
            f.px[x, y] = (GLASS, 5)
    for s in (-1, 1):
        lid = area([(35 + s * 3, 29), (35 + s * 10, 25), (35 + s * 10, 30), (35 + s * 5, 32)])
        f.paint({q: (GLASS, 0) for q in lid}, False); f.dot(GLASS, 5, (35 + s * 6, 29), (35 + s * 7, 29), (35 + s * 7, 28), (35 + s * 6, 30))
    f.dot(GLASS, 0, *run((30, 40), (35, 42)), *run((35, 42), (40, 40)))
    f.dot("white", 5, *run((25, 25), (30, 17)), *run((26, 25), (31, 17)), (24, 28), (24, 29))
    return cut(f)


def iron_sergeant(t):
    f = Fig()
    IRON, DARK, GOLD, RED = "mech", "mech_dark", "gold", "red"
    # colours on a pole, a gun over the shoulder
    panel(f, [(9, 0), (12, 0), (12, 60), (9, 60)], IRON, 3.0, 1.6, 0)
    w = [round(1.4 * wave(t, -k * 0.12)) for k in range(12)]
    f.paint({(x, y + w[8 - x if x < 9 else 0]): (RED, max(1, min(5, round(3.0 + 0.9 * math.sin(x * 0.9 + TAU * t) - (y - 3) * 0.04)))) for x in range(-2, 9) for y in range(3, 25 - (3 if x < 1 else 0))})
    f.dot(GOLD, 4, *[(4, y) for y in range(8, 19)], *[(x, 12) for x in range(1, 8)]); f.ball(10.5, 0, 2.6, 2.6, GOLD, lo=2, hi=5)
    for y0, y1, x1, ramp in ((41, 53, 66, DARK),):
        panel(f, [(38, y0 + 1), (x1, y0 - 1), (x1, y1 - 1), (38, y1 + 1)], ramp, 3.0, 0.8, -1.4)
    panel(f, [(52, 38), (57, 38), (57, 54), (52, 54)], GOLD, 3.0, 1.2, -1.2)
    f.dot("fire", 4 if wave(t) > 0 else 3, *[(x, 47) for x in range(44, 50)])
    # breastplate and pauldrons
    px = panel(f, [(8, 68), (13, 54), (24, 49), (46, 50), (54, 57), (57, 68)], IRON, 2.8, 1.5, -0.6)
    seam(f, (36, 52), (37, 64), only=px); stripe(f, px, (18, 52), (34, 68), 4, GOLD)
    f.paint({(x, y): (IRON, max(1, min(5, round(3.6 - (y - 48) * 0.16 + (x - 14) * 0.04)))) for x, y in oval(14, 57, 13, 11)}); f.paint({q: (GOLD, 4 if q[1] < 57 else 2) for q in oval(14, 57, 13, 11) - oval(14, 55, 12.6, 11)})
    rivets(f, (8, 53), (14, 51), (20, 54))
    for k, y in enumerate((55, 58, 61)):  # three stripes
        f.dot(GOLD, 5 - k, *run((9, y), (14, y + 3)), *run((14, y + 3), (19, y)))
    # a great helm, brow heavy, jaw like a dozer blade
    px = panel(f, [(20, 26), (22, 13), (30, 6), (42, 6), (51, 12), (55, 25), (55, 36), (20, 38)], IRON, 3.1, 1.9, -1.1)
    panel(f, [(34, 2), (40, 2), (42, 24), (33, 24)], DARK, 3.2, 1.2, -0.6); f.dot(GOLD, 4, *[(37, y) for y in range(4, 23, 3)])
    rivets(f, (25, 16), (24, 22), (29, 11), (46, 12), (50, 18))
    slot = area([(28, 27), (56, 26), (56, 33), (30, 34)])
    f.paint({q: (DARK, 0) for q in slot}); glow(f, "fire", {q for q in slot if 28 < q[1] < 32}, (47, 30), 17, t)
    f.dot("fire", 5, *[(x, 30) for x in range(43, 52)]); f.dot("white", 5, (46, 30), (47, 30))
    panel(f, [(19, 22), (54, 20), (60, 25), (59, 28), (19, 28)], GOLD, 3.0, 1.5, -0.8); rivets(f, (24, 25), (32, 25), (40, 24), (48, 24))
    jaw = panel(f, [(22, 34), (57, 33), (60, 42), (53, 51), (31, 51), (22, 44)], IRON, 3.0, 1.8, -1.0)
    for x in (38, 42, 46, 50):
        f.dot(DARK, 0, *[(x, y) for y in range(38, 47)]); f.dot(IRON, 5, *[(x + 1, y) for y in range(38, 47)])
    f.ball(26, 38, 5.0, 5.0, DARK, lo=1, hi=4); f.ball(26, 38, 2.4, 2.4, GOLD, lo=2, hi=5)
    return cut(f)


def brood_matron(t):
    f = Fig()
    SHELL, FLESH, HORN, EGG, FACE = "stone", "red", "bone", "plant_amber", "plant_husk"
    # her brood on her back, stirring
    stroke(f, [(0, 50), (14, 48), (30, 56), (44, 68)], (15, 17, 15, 9), FLESH, 2.0, 1.2, 0)
    for k, (x, y, r) in enumerate(((5, 41, 8), (3, 56, 8), (18, 55, 8.5))):
        f.ball(x, y + 0.5 * wave(t, k * 0.3), r, r, EGG, lo=1, hi=5)
        f.dot(FLESH, 2, *run((x - 2, y + 1), (x + 1, y - 1)), *run((x - 1, y + 2), (x + 3, y))); f.dot(FLESH, 1, (x + 2, y + 1))
    # neck and gorget of shell
    stroke(f, [(26, 66), (30, 52), (35, 40)], (12, 10, 8), FLESH, 2.5, 1.4, 0, tex=lambda x, y, u, v: -1.1 if (u * 22) % 4 < 1 else 0)
    for x, y, a, L in ((24, 58, 168, 18), (30, 60, 100, 13), (40, 58, 20, 20), (42, 52, -4, 15)):
        plate(f, x, y, a, L, 12, SHELL, -3 if a > 90 else 3, 2.9)
    # the crest: skin between spines
    for k in range(7):
        a = 178 + k * 19 + 2 * wave(t, k * 0.08)
        ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
        b = a + 19
        q = lambda d, r: (33 + r * math.cos(math.radians(d)), 28 + r * math.sin(math.radians(d)))
        if k < 6:
            panel(f, [q(a, 8), q(a, 24), q(a + 9, 21), q(b, 24), q(b, 8)], FLESH, 2.6 + 0.2 * k, 0.6, -0.8)
    for k in range(7):
        a = 178 + k * 19 + 2 * wave(t, k * 0.08)
        x, y = 33 + 12 * math.cos(math.radians(a)), 28 + 12 * math.sin(math.radians(a))
        plate(f, x, y, a, 19, 5.4, HORN, 0, 2.5 + 0.15 * k)
    # an old face, all brow and jaw
    f.ball(37, 29, 14, 13.5, FACE, lo=2, hi=5)
    stroke(f, [(31, 38), (42, 44), (54, 43)], (7.0, 6.6, 3.8), FACE, 2.8, 1.4, 0.2)
    stroke(f, [(43, 28), (51, 32), (56, 36)], (6.0, 4.8, 2.6), FACE, 3.2, 1.5, 0.2)
    f.ink(INK, (56, 36), (55, 37), *run((38, 40), (46, 41)), *run((46, 41), (56, 39)), *run((38, 41), (46, 42)))
    for x, y, d in ((43, 42, -5), (48, 42, -7), (53, 41, -5)):
        fang(f, x, y, 0.4, d, 1.5)
    for x in (45, 51):
        fang(f, x, 40, 0.2, 3.5, 1.1)
    carve(f, [(29, 31), (32, 37), (37, 41)], (FACE,)); carve(f, [(40, 34), (43, 37), (49, 38)], (FACE,)); carve(f, [(33, 21), (38, 19), (43, 20)], (FACE,)); carve(f, [(31, 47), (38, 50), (47, 50)], (FACE,))
    stroke(f, [(34, 23), (42, 24), (51, 29)], (1.4, 3.2, 1.6), FACE, 2.6, 1.8, 0)
    socket(f, 43, 29, 4.2, 2.4, (1, 0)); f.dot("beast_amber", 5, (44, 29), (43, 29)); f.dot("beast_amber", 3, (42, 29), (43, 30), (44, 30)); f.ink(INK, (45, 29))
    # horns on the brow, a ring in the ear
    stroke(f, [(40, 19), (44, 11), (52, 7), (58, 1)], (3.0, 2.6, 1.7, 0.4), HORN, 3.0, 1.4, 0.4); stroke(f, [(48, 24), (53, 19), (60, 17)], (2.0, 1.6, 0.4), HORN, 3.2, 1.2, 0.4)
    plate(f, 27, 32, 158, 16, 8, FACE, -2, 2.7); f.dot("gold", 4, (15, 40), (16, 41), (17, 40)); f.dot("gold", 2, (15, 41), (17, 41), (16, 42))
    return cut(f)


FACES = {"marshal": marshal, "shepherd": shepherd, "fence": fence, "stoker": stoker, "architect": architect, "gardener": gardener,
         "night_agent": night_agent, "copyvine": copyvine, "grease_monk": grease_monk, "dragon": dragon, "mole": mole, "duplicator": duplicator, "iron_sergeant": iron_sergeant, "brood_matron": brood_matron}


def build():
    import plants, icons, humans_heroes  # their ramps
    for who, draw in FACES.items():
        frames = []
        for k in range(6):
            im = draw(k / 6.0).render(104, 20)
            im.paste((0, 0, 0, 0), (0, 84, 104, 104))  # no outline under the bust: the frame is there
            frames.append(im)
        PACK.add("face_" + who, 64, 104, {"idle": frames}, (32, 32))


KINDS = ["face_" + who for who in FACES]
