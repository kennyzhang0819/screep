"""The commanders themselves, for the page where one is picked: busts 64 pixels square, each in what his army wears,
stirring a little. They look to the right like everybody. See docs/missions/commanders.md."""
import math
import core
from core import Fig, INK, PACK, rnd
from forge import panel, area, oval, run, seam, rivets, stripe, shade, pane
from kit import stroke, spline, plate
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


FACES = {"marshal": marshal, "shepherd": shepherd, "fence": fence, "stoker": stoker, "architect": architect, "gardener": gardener}


def build():
    import plants  # its ramps
    for who, draw in FACES.items():
        frames = []
        for k in range(6):
            im = draw(k / 6.0).render(104, 20)
            im.paste((0, 0, 0, 0), (0, 84, 104, 104))  # no outline under the bust: the frame is there
            frames.append(im)
        PACK.add("face_" + who, 64, 104, {"idle": frames}, (32, 32))


KINDS = ["face_" + who for who in FACES]
