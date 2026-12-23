"""The Plants pack: an ancient forest that woke and armed itself. Bark plate split by lit sap, carved runes,
crystal thorns, faces in the wood. Bodies are built from vines, petals and hand-drawn faces."""
import math
import core, fx
from core import Fig, Tool, PACK, INK, rnd
from rig import Human, Pose, ARMOR, SMALL, AIMS, swing, cast, lunge, register

core.RAMPS.update({
    "plant_bark":  ["#1e1218", "#3d2426", "#653f2f", "#926340", "#c0935a", "#ecd094"],
    "plant_oak":   ["#17131a", "#2f272d", "#4e4142", "#746255", "#a39076", "#d9cda8"],
    "plant_iron":  ["#141812", "#2c3526", "#4d5a3e", "#78855c", "#adb585", "#e5e8bd"],
    "plant_ash":   ["#22271f", "#485141", "#747e63", "#a6ad88", "#d5d7af", "#faf9df"],
    "plant_husk":  ["#2c1a20", "#61433a", "#9a7253", "#cca578", "#eed6a6", "#fff5da"],
    "plant_moss":  ["#12201f", "#23402f", "#416536", "#72923e", "#b0c059", "#ecec9c"],
    "plant_fern":  ["#0c2227", "#164640", "#287455", "#55a763", "#a2d97c", "#ecfab4"],
    "plant_amber": ["#4a1d0c", "#98400f", "#df7f17", "#ffb92e", "#ffe070", "#fffbd0"],
    "plant_rune":  ["#0b2742", "#125f80", "#1fa6bd", "#5ee2e4", "#b4fbf0", "#ffffff"],
    "plant_wine":  ["#2b0a1c", "#5e1230", "#9e203e", "#dc4350", "#ff8b76", "#ffdcbc"],
    "plant_rose":  ["#3d1030", "#87245c", "#cf4583", "#f886aa", "#ffc2cf", "#fff3ee"],
    "plant_night": ["#120c22", "#271845", "#43287a", "#7046b6", "#ab7fe8", "#e9d2ff"],
})
BARK, OAK, IRON, ASH, HUSK, MOSS, FERN, AMBER, RUNE, WINE, ROSE, NIGHT = ("plant_" + k for k in ("bark", "oak", "iron", "ash", "husk", "moss", "fern", "amber", "rune", "wine", "rose", "night"))


# =================================================================================================
# KIT: petals, thorns, vines, trunks
# =================================================================================================
def sw(t, ph=0.0, k=1.0):
    return math.sin(2 * math.pi * (t + ph)) * k


def lit(t, ph=0.0):
    return 5 if sw(t, ph) > -0.2 else 4


def bark(x, y):
    r = rnd(x + (y // 5) % 2, (y + x % 3) // 4, 3)
    return -1.1 if r < 0.3 else 0.9 if r > 0.8 else 0.0


def leafy(x, y):
    r = rnd((x + y // 2) // 2, y // 2, 13)
    return -1.0 if r < 0.3 else 1.0 if r > 0.72 else 0.0


def petal(f, x, y, deg, L, W, ramp, bend=0.0, rib=None, dark=0, fat=0.7, edge=None, rim=True, hi=5):
    """A leaf or petal from its root at (x, y) toward `deg`, lit from above, with a vein and a bent tip."""
    a = math.radians(deg)
    ca, sa = math.cos(a), math.sin(a)
    cells = {}
    R = int(L + abs(bend) + W) + 2
    for Y in range(int(y) - R, int(y) + R + 1):
        for X in range(int(x) - R, int(x) + R + 1):
            dx, dy = X - x, Y - y
            u = (dx * ca + dy * sa) / L
            if u < -0.02 or u > 1.0:
                continue
            u = max(0.0, u)
            v = -dx * sa + dy * ca - bend * u * u
            half = max(0.0 if u > 0.97 else 0.5, W / 2.0 * math.sin(math.pi * u ** fat))
            if abs(v) > half:
                continue
            side = v / max(0.6, half)
            up = side * (-sa * 0.3 - ca * 0.85)
            s = 2.7 + 1.1 * up + 0.9 * (u - 0.45) - dark
            r = ramp
            if rib and abs(v) < 0.5 and 0.08 < u < 0.85 and W >= 3:
                r, s = rib if isinstance(rib, tuple) else (ramp, s - 1.0)
            elif edge and half - abs(v) < 1.0 and u > 0.3:
                r, s = edge, s + 0.8
            cells[X, Y] = (r, max(1, min(hi, round(s))))
    f.paint(cells, rim)
    return cells


def thorn(f, x, y, deg, L, W, ramp, bend=0.0, dark=0, rim=True):
    """A spike that may curve: widest at its root, a glint at the point."""
    a = math.radians(deg)
    ca, sa = math.cos(a), math.sin(a)
    pts = [(x + u * L * ca - bend * u * u * sa, y + u * L * sa + bend * u * u * ca) for u in (0.0, 0.33, 0.67, 1.0)]
    vine(f, pts, W, 0.9, ramp, dark + 0.6, rim=rim, glint=1.9)


def curve(pts, n=7):
    """Points smoothed through the given ones."""
    p = [pts[0]] + list(pts) + [pts[-1]]
    out = []
    for i in range(1, len(p) - 2):
        for j in range(n):
            k = j / n
            out.append(tuple(0.5 * (2 * p[i][c] + (p[i + 1][c] - p[i - 1][c]) * k + (2 * p[i - 1][c] - 5 * p[i][c] + 4 * p[i + 1][c] - p[i + 2][c]) * k * k
                                    + (3 * p[i][c] - p[i - 1][c] - 3 * p[i + 1][c] + p[i + 2][c]) * k ** 3) for c in (0, 1)))
    return out + [pts[-1]]


def vine(f, pts, w0, w1, ramp, dark=0, tex=None, tip=None, rim=True, straight=False, glint=0.0):
    """A root, stem or branch through `pts`, tapering from w0 to w1 pixels wide."""
    line = curve(pts, 9) if not straight else [(a[0] + (b[0] - a[0]) * j / 12, a[1] + (b[1] - a[1]) * j / 12) for a, b in zip(pts, pts[1:]) for j in range(13)]
    n = len(line) - 1
    near = {}
    for i, (x, y) in enumerate(line):
        w = w0 + (w1 - w0) * i / n
        r = max(0.62, w / 2.0)
        for Y in range(math.floor(y - r), math.ceil(y + r) + 1):
            for X in range(math.floor(x - r), math.ceil(x + r) + 1):
                d = math.hypot(X - x, Y - y)
                if d <= r and d / r < near.get((X, Y), (9,))[0]:
                    near[X, Y] = (d / r, X - x, Y - y, r, i / n)
    cells = {}
    for (X, Y), (d, dx, dy, r, k) in near.items():
        s = 2.8 + (0.45 * dx - 1.0 * dy) / r * (0.9 if r > 0.9 else 0.4) - dark + glint * k + (tex(X, Y) * 0.8 if tex else 0)
        ra = tip if tip and k > 0.86 else ramp
        cells[X, Y] = (ra, max(1, min(5 if (tip or glint) and k > 0.8 else 4, round(s + (1 if ra == tip else 0)))))
    f.paint(cells, rim)


def trunk(f, y0, y1, left, right, ramp, tex=bark, rim=True, hi=4, dark=0.0):
    """A solid of bark between two edges, round across."""
    cells = {}
    for y in range(y0, y1 + 1):
        a, b = left(y), right(y)
        for x in range(math.ceil(a), math.floor(b) + 1):
            u = (x - a) / max(1.0, b - a)
            s = 1.4 + 2.3 * math.sin(math.pi * min(1.0, 0.12 + u * 0.72)) + 0.35 * (u - 0.5) - dark + tex(x, y)
            cells[x, y] = (ramp, max(1, min(hi, round(s))))
    f.paint(cells, rim)


def lay(f, dx, dy, fn, rim=True):
    """Draws a part in its own frame and lays it, moved whole pixels, over the figure: textures stay put."""
    q = Fig()
    fn(q)
    f.paint({(x + round(dx), y + round(dy)): c for (x, y), c in q.px.items()}, rim)


def claw_foot(f, x, y, ramp, dark=0, w=1.7, toes=(-2.4, 3.4), h=2.4, lift=0, tip="bone"):
    """A root foot: toes splayed from the ankle, curling under when lifted."""
    for i, q in enumerate(toes):
        k = 0.55 if lift else 1.0
        vine(f, [(x, y - h), (x + q * 0.7 * k, y - h * 0.55), (x + q * k, y + (0.6 if lift else 0))], w, 1.0, ramp, dark + (1 if q < 0 else 0), tip=tip)


def crown(f, x, y, r, ramp, t=0.0, n=9, seed=0, squash=0.75):
    """A clump of blade leaves bursting from one point, the near ones lit."""
    n = n if r > 9 else 7
    for ring, (m, L, dk) in enumerate(((n, 1.0, 0.8 if r > 9 else 0.4), (n - 2, 0.72, -0.1), (3, 0.45, -0.9))):
        for i in range(m):
            a = (i + ring * 0.5 + rnd(i, seed, ring) * 0.5) * 360.0 / m - 90
            l = r * L * (0.85 + 0.3 * rnd(i, seed, ring, 5))
            sq = squash + (1 - squash) * abs(math.cos(math.radians(a)))
            petal(f, x, y, a + sw(t, i * 0.13 + seed, 3), l * sq, max(4.4, r * 0.56), ramp, dark=dk, fat=0.8)


def made(px, grip, tip):
    """A Tool from pixels rather than rows."""
    t = Tool.__new__(Tool)
    t.px, t.grip, t.tip, t.grip2 = px, grip, tip, None
    return t


def specks(f, ramp, t, pts, rise=4.0):
    """Motes that climb and wink out."""
    for i, (x, y) in enumerate(pts):
        k = (t + i * 0.37 + 0.86) % 1.0
        if k < 0.85:
            f.dot(ramp, 5 if k < 0.5 else 3, (round(x + sw(k, i * 0.3, 1.0)), round(y - rise * k)))


# =================================================================================================
# THORNBLADE: the forest's knights, on the person rig but with root legs and a blade for an arm
# =================================================================================================
class Briar(Human):
    claw = "bone"

    def _leg(self, f, hx, x, lift, dy, dark):
        g = self.geo
        foot, top = g["foot"] - lift, g["hip_y"] + dy
        ax = x + 1.0
        vine(f, [(hx + 1, top), ((hx + ax) / 2 + 1.6 + lift * 0.4, (top + foot) / 2 - 0.5), (ax, foot - 2)], 3.4, 2.0, self.leg, dark)
        claw_foot(f, ax, foot, self.leg, dark, lift=lift, tip=self.claw)

    def _hand(self, f, p, dark=0):
        x, y = round(p[0]), round(p[1])
        f.paint({(x, y): (self.glove, 4 - dark), (x + 1, y): (self.glove, 4 - dark), (x, y + 1): (self.glove, 2), (x + 1, y + 1): (self.glove, 3 - dark), (x + 2, y): (self.claw, 4 - dark), (x + 2, y + 2): (self.claw, 4 - dark)})

    def _arm(self, f, sh, hand, dark):
        L = math.hypot(hand[0] - sh[0], hand[1] - sh[1])
        sag = max(0.0, 6.5 - L) * 0.6
        vine(f, [sh, ((sh[0] + hand[0]) / 2 - sag * 0.3, (sh[1] + hand[1]) / 2 + sag), (hand[0] + 0.5, hand[1] + 0.5)], 3.0, 2.4, self.sleeve, dark)


LEAFBLADE = Tool([
    "............b.b.b.......",
    ".......bccdccdccdccd....",
    "...12bcddddddddddddddd..",
    "233h4ijjjjjjjjjjjjjjjjje",
    "122g3bbbbbbbbbbbbbbccd..",
    "...12abaabaabaabaabb....",
    "......a..a..a..a........",
], [BARK, FERN, AMBER], (1, 3))
CLEAVER = Tool([
    ".......d..d..d.....",
    "....5.cd5cd5cde4...",
    "..34445445445ee55..",
    "2333444444444ddee5.",
    "12233334334334ddde5",
    "..1222332332333dd..",
    "....1.2212212212...",
], [IRON, RUNE, AMBER], (1, 3.4))
SCYTHE = Tool([
    ".............bcd......",
    "...........bbcddde....",
    ".........abbcccddde...",
    "233h4344aabbccijjdde..",
    "122g3233h3ihijjiiidde.",
    "...1..12ggg....cchhdde",
    ".................bbcde",
    "...................bcd",
    "....................be",
], [OAK, WINE, AMBER], (1, 3.4))


def mane(ramp, spots, x=9, y=7, step=0.6):
    """Leaves or petals swept back from the head, stirring as it goes."""
    def fn(f, dx, dy, p):
        for i, (deg, L, W) in enumerate(spots):
            petal(f, x + dx + p.head[0], y + dy + i * step, deg + sw(p.t, i * 0.17, 7) + (10 if p.d[0] > 0 else 0), L, W, ramp, rib=True, dark=0.4)
    return fn


def antlers(ramp, spots):
    """Horns grown from the brow: (x, y, degrees, length, bend, prong) each."""
    def fn(f, x, y, p):
        for q, r, d, L, b, prong in spots:
            thorn(f, x + q, y + r, d, L, 2.8, ramp, b)
            if prong:
                a = math.radians(d)
                thorn(f, x + q + math.cos(a) * L * 0.45, y + r + math.sin(a) * L * 0.45, d + prong, L * 0.45, 1.8, ramp)
    return fn


def thornblades():
    def face(rows, plate, sap, horns=None, eye=((4, 6), (5, 6)), after=None):
        def fn(f, x, y, p):
            if horns:
                horns(f, x, y, p)
            f.g(x, y, rows, plate, FERN, sap, rim=True)
            f.dot(sap, lit(p.t), *[(x + a, y + b) for a, b in eye])
            if after:
                after(f, x, y, p)
        return fn
    MASK = [
        "    445    ",
        "  2344455  ",
        " 2334h4455 ",
        " 233hh4445 ",
        "12334h4334 ",
        "122####4###",
        "12#ijj#4#ij",
        "122###34## ",
        " 1123344443",
        "  1#######3",
        "   2 3 4 3 ",
    ]
    SLAB = [
        "  34444455 ",
        " 3344544555",
        " 2334444455",
        "123344h4445",
        "12######h##",
        "12#ghii#hi#",
        "123####3h#4",
        "1223343#h#4",
        "12233343h34",
        " 1122333334",
        "   1122233 ",
    ]
    THIN = [
        "    345   ",
        "   34455  ",
        "  234445  ",
        " 23344445 ",
        " 12####4##",
        " 1#hijj#ij",
        " 12####3# ",
        "  1233444 ",
        "   1####3 ",
        "    2 3 4 ",
    ]

    def chest(split):
        return ["2334454455", "12344h3445", "12h3hih4h4", "112hhijh34", "1122hi3344", " 112233344", "  1223334 "] if split else \
               ["2334445555", "2344544h45", "123344hih5", "12334hiih4", "11233hih34", " 112233344", "  1223334 "]

    def skirt(ramp, L=5.0):
        def fn(f, dx, dy, p):
            for i, (q, d) in enumerate(((8, 124), (12, 96), (15, 66))):
                petal(f, q + dx, 15 + dy, d + sw(p.t, i * 0.2, 9), L, 3.6, ramp, dark=0.5 - i * 0.3)
        return fn

    def leaf_pads(ramp, spike, blossom=None):
        def fn(f, dx, dy, p, far):
            if far:
                petal(f, 15 + dx, 11 + dy, -15, 6, 4.5, ramp, dark=1)
                return
            petal(f, 10 + dx, 12 + dy, 186, 8, 5.5, ramp, bend=-2, rib=True, dark=0.3)
            petal(f, 10 + dx, 10 + dy, 208, 8, 5.5, ramp, bend=-2, rib=True, dark=-0.4)
            thorn(f, 6 + dx, 7 + dy, -115, 4, 2.6, spike)
            if blossom:
                for q in range(5):
                    petal(f, 7.5 + dx, 10.5 + dy, q * 72 + 20 + sw(p.t, 0, 6), 3.4, 3, blossom, rim=q == 0)
                f.dot(AMBER, lit(p.t), (8 + dx, 10 + dy), (7 + dx, 11 + dy))
        return fn

    def slab_pads(f, dx, dy, p, far):
        if far:
            f.g(15 + dx, 8 + dy, [" 344", "3344", "2334", "1233"], IRON, rim=True)
            return
        f.g(1 + dx, 8 + dy, ["   344   ", " 3344455 ", "334454455", "23h344h44", "2hihhih34", "12h233h23", " 1122233 "], IRON, FERN, RUNE, rim=True)
        f.dot(RUNE, lit(p.t), (3 + dx, 12 + dy), (6 + dx, 12 + dy))
        thorn(f, 3 + dx, 8 + dy, -120, 5, 3, IRON); thorn(f, 7 + dx, 8 + dy, -95, 4, 2.6, IRON)

    def slab_shield(f, dx, dy, p):
        # A door of living bark on the off arm, one rune burning in it.
        k = 1 if p.d[0] >= 1 else 0
        X, Y = 20 + dx + k, 3 + dy
        f.g(X, Y, [
            " 4 5  ",
            "34454 ",
            "234455",
            "23h445",
            "2hih45",
            "23h344",
            "12h344",
            "2hih34",
            "1hhh34",
            "12h234",
            "122334",
            " 11223",
            "  1 2 ",
        ], IRON, FERN, RUNE, rim=True)
        f.dot(RUNE, lit(p.t, 0.3), (X + 2, Y + 4), (X + 2, Y + 7))
        f.dot(MOSS, 3, (X, Y + 2), (X, Y + 3), (X + 1, Y + 1)); f.dot(MOSS, 4, (X + 1, Y))
    geo = dict(ARMOR, neck=(9, 0), body=(7, 9), stand=(5, 13), step=4.0)
    S = dict(leg=BARK, glove=BARK, cell=68)
    base = Briar(geo, chest(True), [BARK, FERN, AMBER], BARK, face(MASK, BARK, AMBER, antlers("bone", ((3, 2, -152, 10, 4, 0), (7, 1, -112, 8, 3, 0)))), tool=LEAFBLADE,
                 back=mane(FERN, ((148, 11, 5.5), (176, 12, 5.5), (205, 9, 5))), front=skirt(FERN), pads=leaf_pads(FERN, "bone"), **S)
    register("thornblade", base, swing(base, rest_deg=-52, at=(14, 12.5)))
    iron = Briar(dict(geo, neck=(8, 0), step=3.4), chest(False), [IRON, FERN, RUNE], IRON, face(SLAB, IRON, RUNE, antlers(IRON, ((2, 3, -140, 7, 2, 0), (8, 1, -60, 5, -1, 0))), ((4, 5), (5, 5))), tool=CLEAVER,
                 back=mane(MOSS, ((140, 10, 5), (168, 9, 5))), front=lambda f, dx, dy, p: (skirt(MOSS, 4.5)(f, dx, dy, p), slab_shield(f, dx, dy, p)), pads=slab_pads, leg=IRON, glove=IRON, cell=68)
    register("ironthorn", iron, swing(iron, rest_deg=-8, at=(12, 14)))
    blood = Briar(dict(geo, step=4.8), chest(True), [OAK, WINE, AMBER], OAK, face(THIN, OAK, AMBER, antlers("bone", ((3, 3, -160, 9, 3, 0),)), ((4, 5), (5, 5))), tool=SCYTHE,
                  back=mane(WINE, ((128, 12, 5), (150, 14, 5.5), (172, 14, 5.5), (196, 12, 5), (222, 9, 4.5)), step=0.2), front=skirt(WINE, 5.5), pads=leaf_pads(WINE, "bone", ROSE), leg=OAK, glove=OAK, cell=72)
    register("bloodthorn", blood, swing(blood, rest_deg=-44, two=True, wide=12, at=(12, 13)))


def copyvine():
    """A slip of a thing with no face of its own: a looking-glass mask, and a tendril mirror that shows whoever it has met."""
    GLASS = [
        "   ghhii  ",
        "  gbcdehi ",
        " gbcdeedhi",
        " gbccdeedi",
        " gabcddeei",
        " fabbcddeh",
        "  gabbcdh ",
        "   gghhh  ",
    ]
    MIRROR = Tool([
        "............ghhi..",
        "...........gcdeehi",
        "2334h43343ggcddeei",
        "1223g32233fgbcddeh",
        "...........gbbcdh.",
        "............fggh..",
    ], [BARK, "ice", AMBER], (3, 2.5), tip=(16, 2.5))

    def head(f, x, y, p):
        for i, (deg, L) in enumerate(((150, 9), (178, 10), (206, 8))):
            petal(f, x + 4, y + 3 + i, deg + sw(p.t, i * 0.2, 9), L, 4, FERN, rib=True, dark=0.2 * i)
        f.g(x, y, GLASS, BARK, "ice", "gold", rim=True)
        k = int(p.t * 8) % 5
        f.dot("ice", 5, (x + 3 + k, y + 5 - k), (x + 4 + k, y + 5 - k))
        petal(f, x + 5, y, -60 + sw(p.t, 0.4, 10), 5, 3, WINE)
    geo = dict(SMALL, step=3.4)
    b = Briar(geo, ["2h3445", "13h344", "123h34", "1h23h3", "12h33h", " 1223 "], [BARK, FERN, FERN], FERN, head, tool=MIRROR, front=lambda f, dx, dy, p: [petal(f, 8 + i * 2 + dx, 13 + dy, 120 - i * 30 + sw(p.t, i * 0.2, 6), 6, 3.6, FERN, rib=True) for i in range(3)], leg=BARK, glove=BARK, cell=60)
    register("copyvine", b, cast(b, rest_deg=-70, hand=(13, 11), thrust=(15, 9), thrust_deg=-20))


# =================================================================================================
# AIMED PLANTS: a body that carries a gun grown at `pivot`
# =================================================================================================
def gunner(draw, idle=4, walk=8, bob=(0, 0, -1, -1), kick=3, low=10, rock=1, dig=0):
    """draw(aim, back, up, d, k, t, mood) -> (Fig, tip). k: stride 0..1 or None; mood: '', wind, fire."""
    b = lambda i, n: bob[int(i * 2 * len(bob) / n) % len(bob)]
    A = {"idle": [draw(low, d=(0, 1 if 0 < i * 2 / idle <= 1 else 0), t=i / idle)[0] for i in range(idle)]}
    if walk:
        A["walk"] = [draw(low + sw(i / walk, 0, 4), d=(0, b(i, walk)), k=i / walk, t=i / walk)[0] for i in range(walk)]
    tips = []
    for i, aim in enumerate(AIMS):
        f, tip = draw(aim)
        tips.append(tip)
        A["wind@%d" % i] = [draw(aim, back=1, d=(0, dig), t=0.25, mood="wind")[0]]
        A["hit@%d" % i] = [draw(aim, back=kick, up=8, d=(-rock, dig), t=0.5, mood="fire")[0], draw(aim, back=kick * 0.6, up=5, d=(-rock, 0), t=0.6, mood="fire")[0], draw(aim, back=kick * 0.2, up=1, t=0.75)[0]]
        A["hold@%d" % i] = [f, draw(aim, d=(0, 1), t=0.5)[0]]
    return A, tips


def add(kind, n, cell, A, tips, **m):
    if isinstance(tips, list):
        m["aims"] = [[round(x + 0.5 - n / 2, 1), round(y + 0.5 - n / 2, 1)] for x, y in tips]
        tips = tips[2]
    PACK.add(kind, n, cell, A, tips, **m)


def stride(k, base, ph, step, lift):
    """Where a foot is, and how high, `k` through the stride (None: standing)."""
    if k is None:
        return base, 0.0
    q = (k + ph) % 1.0
    if q < 0.5:
        return base + step * (1 - 4 * q), 0.0
    s = (q - 0.5) * 2
    return base + step * (2 * s - 1), lift * math.sin(math.pi * s)


# =================================================================================================
# BRAMBLE: a knot of thorns on long legs, a horn for a gun
# =================================================================================================
def tangle(x, y):
    a, b = math.sin(x * 0.95 + y * 1.25), math.sin(x * 1.15 - y * 0.95 + 1.0)
    return -1.6 if min(abs(a), abs(b)) < 0.26 else 0.7 if a * b > 0.35 else 0.0


HORN = Tool([
    "...........34.",
    "..12344h4455h.",
    "2334455h555hij",
    "1233344g444hij",
    "..12223g33 1h.",
    "...........12.",
], [BARK, FERN, AMBER], (2, 2.5), tip=(14, 2.5))
TWIN = Tool([
    "......34445hj",
    "..3445h33334h",
    "2334554g2222.",
    "1223344g3445h",
    "...1222233334j",
    "......11222.h",
], [HUSK, FERN, RUNE], (2, 2.5), tip=(14, 2.5))
SPINE = Tool([
    ".......4....4....4........",
    "..12344.3h4h.34h4.34......",
    "23344554445h4445h44455555.",
    "12233443334g3334g333444455",
    "..1112..12g.12g.12g.......",
    "........1....1....1.......",
], ["bone", FERN, AMBER], (3, 2.5), tip=(25, 2.5))


STUMP = made(dict((q, c) for q, c in SPINE.px.items() if q[0] < 13), SPINE.grip, SPINE.tip)


def brambles():
    HOLLOW = [
        "  1111  ",
        " 1####1 ",
        "1#ij#ij#",
        "1#hi#hi#",
        " 1#####1",
        "  1#1#1 ",
    ]

    def make(kind, wood, leaf, eye, gun, thorns, leaves, r=(6.4, 5.8), cell=64, hi=0, step=3.6, hollow=HOLLOW, legs=4, kick=3, shell=(), spent=None, plates=False):
        def leg(f, hip, base, ph, side, k, x, y, dark):
            fx, lift = stride(k, base, ph, step, 4.5)
            hx, hy = hip[0] + x, hip[1] + y
            if legs == 4:
                kx, ky = hx + side * (5.5 if side < 0 else 7.0) + (fx - base) * 0.45, hy - (4.5 if side < 0 else 2.0) - lift * 0.5
                w = 1.45 if plates else 1.0
                vine(f, [(hx, hy), (kx, ky)], 2.6 * w, 2.0 * w, wood, dark, straight=True)
                vine(f, [(kx, ky), ((kx + fx) / 2 + side * 0.6, (ky + 22 - lift) / 2), (fx, 22 - lift)], 2.4 * w, 1.3 * w, wood, dark, tip="bone")
                if dark < 1:
                    thorn(f, kx, ky, -90 + side * 20, 3.2, 1.8, wood, dark=dark - 1)
            else:
                kx, ky = (hx + fx) / 2 - 2.0, hy + 5 - lift * 0.6
                vine(f, [(hx, hy), (kx, ky), ((kx + fx) / 2 - 0.5, (ky + 22 - lift) / 2), (fx, 22 - lift)], 3.2, 1.2, wood, dark, tip="bone")
                thorn(f, kx, ky, 200, 2.6, 1.6, wood, dark=dark - 1)

        def draw(aim, back=0.0, up=0.0, d=(0, 0), k=None, t=0.0, mood=""):
            f = Fig()
            x, y = d[0], d[1] + hi
            if legs == 4:
                leg(f, (9, 9), 4.5, 0.5, -1, k, x, y - 1, 1.3); leg(f, (12, 9), 16.5, 0.0, 1, k, x, y - 1, 1.3)
            else:
                leg(f, (11, 11), 13.0, 0.5, 1, k, x, y, 1.2)
            for i, (deg, L, W) in enumerate(leaves):
                petal(f, 9 + x, 6.5 + y + i * 0.5, deg + sw(t, i * 0.21, 7), L, W, leaf, rib=True, dark=0.3)

            def body(q):
                q.ball(10.5, 8.5, r[0], r[1], wood, tangle)
                for deg, L in thorns:
                    a = math.radians(deg)
                    thorn(q, 10.5 + math.cos(a) * (r[0] - 1), 8.5 + math.sin(a) * (r[1] - 1), deg, L, 2.2, "bone" if L > 3.5 else wood, rim=False)
                for i, (sx, sy, deg, L, W) in enumerate(shell):
                    petal(q, sx, sy, deg + sw(t, i * 0.3, 4), L, W, leaf, rib=True, bend=-1.5, dark=-0.2)
                if plates:
                    # slabs of old bark lapped over the back like a beetle's shell
                    for sx, sy, rows in ((0, 5, ["  3444 ", " 344455", "2333445", "2223334", " 11222 "]), (3, 1, ["  34445 ", " 3444455", "23334445", "12223334", "  1112  "]), (9, 0, [" 34445 ", "3444455", "2333445", " 11223 "])):
                        q.g(sx, sy, rows, wood, rim=True)
                    q.dot(leaf, 3, (4, 3), (5, 2), (11, 1), (2, 7)); q.dot(leaf, 4, (5, 3), (12, 1))
                q.g(10, 5, hollow, wood, leaf, eye, rim=True)
                q.dot(eye, lit(t), (12, 7), (15, 7))
            lay(f, x, y, body)
            if legs == 4:
                leg(f, (7, 11), -1.5, 0.0, -1, k, x, y, 0); leg(f, (14, 11), 23.0, 0.5, 1, k, x, y, 0)
            else:
                leg(f, (9, 12), 7.0, 0.0, 1, k, x, y, 0)
            a = math.radians(aim)
            hand = (12.5 + x - back * math.cos(a), 12 + y - back * math.sin(a))
            f.paint((spent if spent and mood == "fire" else gun).at(hand, aim - up))
            petal(f, 13 + x, 13 + y, 190, 5.5, 4, leaf, rib=True)
            return f, gun.turn(gun.tip, hand, aim - up)
        A, tips = gunner(draw, kick=kick)
        add(kind, 24, cell, A, tips)
    make("bramble", BARK, FERN, AMBER, HORN, ((-150, 4), (-112, 5), (-80, 4), (-48, 3), (165, 3)), ((212, 9, 4.5), (238, 9, 4.5)), shell=(), r=(7.8, 6.8), plates=True)
    make("swift_bramble", HUSK, MOSS, RUNE, TWIN, ((-100, 3), (-65, 3)), ((172, 13, 4.5), (192, 15, 5), (212, 13, 4.5)), r=(5.4, 5.0), step=5.5, kick=2, legs=2)
    make("longthorn", OAK, WINE, AMBER, SPINE, ((-160, 5), (-130, 6), (-100, 6), (-70, 5), (-42, 3)), ((190, 9, 4.5),), shell=(), r=(7.8, 6.8), plates=True, cell=84, kick=4, spent=STUMP)


# =================================================================================================
# BULB: a guardian in layered husk, a bloom for a crown and a mouth
# =================================================================================================
def bulbs():
    SKULL_ = [
        "  WWWW  ",
        " WWWWWW ",
        "WWWWWWWW",
        "W##WW##W",
        "W#iWW#iW",
        "WWW##WWW",
        " WWWWWW ",
        "  W#W#W ",
    ]
    FACE = [
        "   1##1 ",
        " 11###11",
        "1#i###i#",
        "1#ji#ij#",
        "1##j#j##",
        "11#####1",
        " 11#h#1 ",
        "  11h1  ",
    ]

    def make(kind, husk, bloom, glow, core_, leaf, tex=None, crown=5, ray=0, spikes=(), runes=(), L=10, cell=60, mask=None, souls=False):
        def draw(lean=0.0, open_=0.35, squash=0.0, d=(0, 0), k=None, t=0.0, puff=0.0):
            f = Fig()
            x, y = d
            for base, ph, dark in ((15.5, 0.5, 1), (7.0, 0.0, 0)):
                fx, lift = stride(k, base, ph, 2.4, 2.4)
                vine(f, [(11.5 + (base - 11) * 0.7 + x, 18 + y), (fx, 22 - lift - 2)], 3.4, 2.6, BARK, dark)
                claw_foot(f, fx, 22 - lift, BARK, dark, 2.0, (-3.2, 0.4, 4.0), lift=lift)
            # The bloom: back petals, the lit throat, front petals.
            a0 = -90 + lean
            a = math.radians(a0)
            nx, ny = 11.5 + x + math.sin(a + math.pi / 2) * 0 + 2.2 * math.cos(a), 7.5 + y + squash + 2.2 * math.sin(a)
            if ray:
                for i in range(ray):
                    q = i * 2 * math.pi / ray + t * 2 * math.pi / ray
                    r0 = 10.5 + (i % 2) * 1.8 + sw(t, i * 0.13, 0.6)
                    f.dot(glow, 5 if i % 2 else 4, (round(11.5 + x + r0 * math.cos(q)), round(5 + y + r0 * math.sin(q))))
            spread = 24 + 64 * open_
            side = [q for q in (1.0, 0.5) if crown > 5 or q == 1.0]
            for u in side:
                for g in (-u, u):
                    petal(f, nx, ny + 1.5, a0 + g * spread + sw(t, g, 3), L, 6, bloom, dark=0.3 + 0.4 * (g < 0), bend=g * 2.0)
            petal(f, nx, ny + 1, a0, L - 0.5, 6, bloom, dark=0.9)
            tip = (nx + (L - 1.5) * math.cos(a), ny + (L - 1.5) * math.sin(a))
            m = (nx + (L * 0.42 + puff) * math.cos(a), ny + (L * 0.42 + puff) * math.sin(a))
            f.ball(m[0], m[1], 2.4 + puff, 2.4 + puff, glow, lo=3, hi=5)
            for g in (-0.5, 0.5) if open_ > 0.6 else (-0.4, 0.4):
                petal(f, nx, ny + 2.5, a0 + g * spread + sw(t, g, 3), L - 3.0 - open_, 5, bloom, dark=-0.3, bend=g * 1.5)

            def body(q):
                w = 1.0 + squash * 0.05
                for deg, l, wd, dk in ((-138, 13, 7.5, 1.0), (-42, 13, 7.5, 0.6), (-118, 15.5, 8.5, 0.5), (-62, 15.5, 8.5, 0.1)):
                    petal(q, 11.5, 21.5, deg, (l - squash), wd * w, husk, dark=dk, fat=0.62, edge=None)
                petal(q, 12.5, 22, -90, 16 - squash, 12 * w, husk, fat=0.62, dark=-0.1)
                if tex:
                    for (px, py), c in list(q.px.items()):
                        if isinstance(c, tuple) and c[0] == husk and c[1] > 1:
                            q.px[px, py] = (husk, max(1, min(5, round(c[1] + tex(px, py)))))
                q.g(10, 11 + max(0, round(squash)), mask or FACE, husk, leaf, glow, rim=True)
                q.dot(glow, lit(t), (13, 14 + max(0, round(squash))), (15, 14 + max(0, round(squash))))
                for p_ in runes:
                    q.dot(glow, 4 if lit(t, 0.4) == 5 else 3, p_)
                for sx, sy, sd, sl in spikes:
                    thorn(q, sx, sy, sd, sl, 3.0, core_)
            lay(f, x, y, body)
            # arms: a leaf blade each side, held like shields
            petal(f, 5 + x, 17 + y, 200 - sw(t, 0, 6), 7, 4.5, leaf, rib=True)
            petal(f, 18 + x, 17 + y, -20 + sw(t, 0, 6), 7, 4.5, leaf, rib=True)
            if souls:
                # The lately dead, small and pale, waiting their turn.
                for i in range(3):
                    q = 2 * math.pi * (t + i / 3.0)
                    sx, sy = round(11.5 + x + 11.5 * math.cos(q)), round(9 + y + 5 * math.sin(q))
                    f.g(sx - 1, sy - 1, [" de ", "e##e", "deed"], "steel", "ice")
                    f.dot("ice", 3, (sx - 1 - round(math.cos(q)), sy + 2), (sx - round(math.cos(q)), sy + 3))
            return f, tip
        wad = (0, 0, -1, -1)
        A = {"idle": [draw(d=(0, 0), t=i / 4, open_=0.35 + 0.08 * sw(i / 4), squash=(0, 1, 1, 0)[i])[0] for i in range(4)],
             "walk": [draw(lean=8 * sw(i / 8), d=(round(sw(i / 8, 0.0, 1.0)), wad[i % 4]), k=i / 8, t=i / 8)[0] for i in range(8)]}
        tips = []
        for i, aim in enumerate(AIMS):
            ln = (aim + 90) * 0.72
            _, tip = draw(lean=ln, open_=1.0)
            tips.append(tip)
            A["wind@%d" % i] = [draw(lean=ln * 0.3 - 14, open_=0.0, squash=1, t=0.2)[0], draw(lean=ln * 0.4 - 18, open_=0.0, squash=2, t=0.3, puff=0.4)[0]]
            A["hit@%d" % i] = [draw(lean=ln, open_=1.1, squash=-1, d=(1, 0), t=0.4, puff=1.2)[0], draw(lean=ln * 0.9, open_=1.0, d=(0, 0), t=0.6, puff=0.5)[0], draw(lean=ln * 0.8, open_=0.7, d=(-1, 0), t=0.8)[0]]
            A["hold@%d" % i] = [draw(lean=ln * 0.7, open_=0.4)[0], draw(lean=ln * 0.7, open_=0.45, squash=1, t=0.5)[0]]
        add(kind, 24, cell, A, tips)
    make("bulb", HUSK, ROSE, AMBER, "bone", FERN, runes=((7, 11), (7, 12), (8, 13), (8, 14), (7, 15), (8, 16), (8, 17), (9, 18), (17, 19), (16, 20)))
    make("grave_bloom", ASH, NIGHT, "ice", "bone", OAK, crown=7, L=11, mask=SKULL_, souls=True, spikes=((4, 14, -150, 4), (19, 14, -30, 4)), cell=64)
    make("sun_bulb", "gold", AMBER, AMBER, "bone", FERN, crown=7, ray=12, L=11)
    make("stone_bulb", IRON, RUNE, RUNE, RUNE, MOSS, tex=lambda x, y: bark(y, x), L=8, spikes=((4, 13, -150, 5), (19, 13, -30, 5), (3, 18, 170, 4), (20, 18, 10, 4)), runes=((6, 15), (6, 17), (7, 16), (17, 15), (17, 17), (18, 16)))


# =================================================================================================
# IRONBARK: a walking oak, its arm a hollowed log that fires
# =================================================================================================
def log_gun(wood, band, glow, L=20, H=7.0, flare=1.6, bands=(6, 13), knots=(), load=None, tex=True):
    """A hollow trunk for a barrel: bark, iron hoops, a flared mouth with fire down it."""
    px = {}
    for x in range(L):
        h = H / 2.0 + flare * max(0.0, (x - (L - 6)) / 5.0) - (0.8 if x == 0 else 0)
        for y in range(-math.floor(h), math.floor(h) + 1):
            v = y / h
            s = 2.75 - 1.35 * v + (bark(y * 2, x) * 0.8 if tex and abs(v) < 0.8 else 0)
            ramp = wood
            if x in bands or x - 1 in bands:
                ramp, s = band, 3.4 - 1.6 * v
            if x == L - 1:
                s += 0.8
            px[x, y] = (ramp, max(1, min(5, round(s))))
    m = H / 2.0 + flare - 1.4
    for y in range(-int(m), int(m) + 1):
        px[L - 1, y] = (glow, 4 if abs(y) < m * 0.6 else 2)
        px[L - 2, y] = (glow, 5 if abs(y) < m * 0.5 else 3) if abs(y) < m - 0.6 else (wood, 1)
    for kx, ky, kr in knots:
        for x in range(L + 4):
            for y in range(-12, 13):
                d = math.hypot(x - kx, y - ky)
                if d <= kr:
                    px[x, y] = (glow, 5) if d < kr * 0.35 else (glow, 3) if d < kr * 0.6 else (wood, 4 if y < ky else 2)
    if load:
        n, w, r = load
        for x in range(L - 3, L + n):
            k = (x - L + 3) / (n + 3.0)
            h = w / 2.0 * (1.0 - k) ** 0.7 + 0.3
            for y in range(-math.floor(h), math.floor(h) + 1):
                px[x, y] = (r, 5 if y < 0 or k > 0.85 else 4 if y == 0 else 2)
    return made(px, (3, 0), (L + (load[0] if load else 0), 0))


def ironbarks():
    FACE = [
        "   334455    ",
        " 11223344455 ",
        "11####34####4",
        "1##ij##4#ij#4",
        "123###h4##h34",
        " 1233h45h3444",
        " 12#########4",
        " 1#ihjihjih#4",
        " 12#4#4#4##3 ",
        "  112#3#334  ",
    ]

    def make(kind, wood, leaf, glow, gun, spent=None, canopy="oak", burls=(), hoop="gold", kick=4, cell=80):
        def leg(f, hx, base, ph, k, x, y, dark):
            fx, lift = stride(k, base, ph, 4.0, 4.0)
            vine(f, [(hx + x, 17 + y), ((hx + fx) / 2 + 1.5 + lift * 0.4, 22 + y * 0.5 - lift * 0.5), (fx, 26 - lift)], 7.0, 5.0, wood, dark, tex=bark)
            for q, dk in ((-4.6, 1), (5.2, 0), (0.6, 0)):
                vine(f, [(fx, 25 - lift), (fx + q * 0.7, 26 - lift), (fx + q, 28 - lift + (0.6 if lift else 0))], 3.2, 1.4, wood, dark + dk * 0.6, tip="bone")

        def draw(aim, back=0.0, up=0.0, d=(0, 0), k=None, t=0.0, mood=""):
            f = Fig()
            x, y = d
            lag = sw(t, -0.12, 0.8)
            # Boughs behind the shoulders, like antlers with leaves still on them.
            for bx, by, pts in ((9, 6, ((3, 3), (-2, -2))), (14, 5, ((13, 0), (9, -5))), (19, 5, ((23, 1), (24, -5)))):
                vine(f, [(bx + x, by + y)] + [(q + x + lag * 0.5, w + y) for q, w in pts], 3.4, 1.4, wood, 0.6)
            if canopy == "oak":
                for i, (cx, cy, cr) in enumerate(((9.5, -2.5, 8), (-2, 2, 7), (22, -2.5, 7))):
                    crown(f, cx + x + round(lag), cy + y, cr, leaf, t, 9, i + 1)
            elif canopy == "bare":
                for bx, by, dg, L in ((1.5, 1, 165, 6), (-2, -2, -115, 6), (10.5, -3, 200, 5), (9, -5, -95, 6), (23.5, -2, 5, 5), (24, -5, -75, 6)):
                    thorn(f, bx + x + lag * 0.5, by + y, dg, L, 2.2, "bone")
            leg(f, 18, 20, 0.5, k, x, y, 1)
            vine(f, [(21 + x, 10 + y), (26 + x, 13 + y), (27 + x + lag, 18 + y)], 4.5, 3.5, wood, 1, tex=bark, tip="bone")
            leg(f, 10, 9, 0.0, k, x, y, 0)

            def body(q):
                trunk(q, 3, 20, lambda v: 5.0 + 0.12 * (v - 3) - (0.0 if v > 4 else 1.0 - v / 4.0), lambda v: 22.4 - 0.16 * (v - 3), wood)
                for px, py, pr in burls:
                    q.ball(px, py, pr, pr, wood, lo=2); q.dot(glow, lit(t, px * 0.1), (px, py)); q.dot(glow, 3, (px - 1, py), (px, py + 1))
                q.g(12, 4, FACE, wood, leaf, glow, rim=True)
                q.dot(glow, lit(t), (15, 7), (16, 7), (21, 7))
                # A rune cut deep in the flank, sap standing in it.
                for px, py in ((7, 6), (7, 7), (8, 8), (7, 9), (7, 10), (6, 8)):
                    q.dot(glow, 4 if lit(t, 0.4) == 5 else 3, (px, py))
            lay(f, x, y, body)
            for i, (dg, L) in enumerate(((165, 9), (135, 10), (108, 9))):
                petal(f, 8.5 + x + i * 1.5, 2 + y, dg + sw(t, i * 0.2, 4), L, 6, leaf, rib=True, dark=0.2 - i * 0.2)
            a = math.radians(aim)
            hand = (12 + x - back * math.cos(a), 16 + y - back * math.sin(a))
            g = spent if spent and mood == "fire" else gun
            f.paint(g.at(hand, aim - up))
            f.ball(10.5 + x, 14.5 + y, 5.2, 4.8, wood, bark)
            f.g(7 + x, 11 + y, [" hiih ", "h    h"], wood, leaf, hoop)
            petal(f, 11 + x, 11 + y, 185, 7, 5, leaf, rib=True)
            return f, gun.turn(gun.tip, hand, aim - up)
        A, tips = gunner(draw, kick=kick, low=4, rock=1, dig=1, bob=(0, 1, 0, -1))
        add(kind, 30, cell, A, tips)
    make("ironbark", BARK, FERN, AMBER, log_gun(BARK, IRON, AMBER, 25, 7.0, 1.6, bands=(12, 18)))
    make("splinterbark", OAK, WINE, AMBER, log_gun(OAK, "bone", AMBER, 20, 6.4, 1.4, bands=(10, 15), load=(11, 5.4, HUSK)), log_gun(OAK, "bone", AMBER, 20, 6.4, 1.4, bands=(10, 15)), canopy="bare", hoop="bone", kick=5, cell=92)
    make("burlbark", HUSK, MOSS, AMBER, log_gun(BARK, HUSK, AMBER, 21, 9.0, 2.2, bands=(9, 15), knots=((12, -5, 2.6), (16, 5, 2.4))), burls=((7, 5, 2.4), (18, 17, 2.6), (22, 13, 2.0)), hoop="orange")


# =================================================================================================
# SPORECALLER: a shaman under a great cap that fires like a mortar
# =================================================================================================
def sporecallers():
    def make(kind, cap, spot, glow, robe, eye, shape, rx=11.5, ry=8.0, spots=(), strands=(), skull=False, cell=64, swell=0.0):
        def draw(q=0.0, d=(0, 0), k=None, t=0.0, vent=0, arms=0.0, big=0.0):
            f = Fig()
            x, y = d
            cy = 9 + y + q * 3.0
            for i, base in enumerate((16.5, 12.5, 9.0, 5.5)):
                fx, lift = stride(k, base, i * 0.27, 1.8, 1.6)
                vine(f, [(11.5 + (base - 11) * 0.5 + x, 18 + y), (fx, 20 - lift), (fx + (1.8 if base > 11 else -1.8), 22 - lift)], 2.4, 1.2, robe, 1 - i * 0.3, tip="bone")

            def veil(p):
                # A stalk in a torn veil, folds swaying.
                for Y in range(11, 21):
                    u = (Y - 11) / 9.0
                    a, b = 7.4 - 2.2 * u * u, 16.4 + 1.4 * u * u
                    for X in range(math.ceil(a), math.floor(b) + 1):
                        w = (X - a) / (b - a)
                        if Y == 20 and (X + int(sw(t) > 0)) % 3 == 0:
                            continue
                        s = 1.5 + 2.4 * math.sin(math.pi * min(1.0, 0.14 + w * 0.68)) - (1.2 if (X + round(u * 1.5)) % 4 == 0 and Y > 14 else 0)
                        p.put(X, Y, robe, max(1, min(4, round(s))))
                if skull:
                    p.g(10, 11, ["  34455 ", " 3444455", " ###4###", " ##j4##j", " 234#445", "  3#4#4 "], "bone", robe, eye, rim=True)
                    p.dot(eye, lit(t), (13, 14), (17, 14))
                else:
                    p.g(9, 11, [" ####### ", "#########", "##ij##ij#", "##hi##hi#", " ####### ", "  1###1  "], robe, robe, eye)
                    p.dot(eye, lit(t), (12, 13), (16, 13))
                p.g(9, 17, ["ghhiihhg", " g hh g "], robe, robe, glow)
            lay(f, x, y, veil)
            for sx, hx, dk in ((18.5, 20.5, 0.8), (6.5, 4.5, 0)):
                up = arms * 9
                vine(f, [(sx + x, 15 + y), ((sx + hx) / 2 + (1.5 if hx > 12 else -1.5) + x, 16.5 + y - up * 0.3), (hx + x, 17.5 + y - up)], 2.4, 1.6, robe, dk, tip="bone")
            # Gills, lit from within.
            rw = rx * (1.0 + 0.2 * q + big * 0.12)
            for X in range(math.ceil(12 - rw + 1.5), math.floor(12 + rw - 1.5) + 1):
                h = 2.4 * math.sqrt(max(0.0, 1.0 - ((X - 12) / rw) ** 2))
                for j in range(0, round(h) + 1):
                    f.put(X + x, round(cy) + j, glow if X % 2 else cap, (4 if j == 0 else 3) if X % 2 else 1)
            for i, (sx, L) in enumerate(strands):
                gx = 12 + sx * rw * 0.92 + x
                for j in range(L):
                    f.put(round(gx + sw(t, i * 0.2 + j * 0.06, 0.12 * j)), round(cy) + 1 + j, glow if j == L - 1 else cap, 5 if j == L - 1 else 3 if j % 2 else 2)
            top = shape(f, 12 + x, cy, rw, ry * (1.0 - 0.28 * q + big * 0.16), t)
            for i, (u, v, n) in enumerate(spots):
                h = ry * (1.0 - 0.28 * q + big * 0.16)
                X, Y = round(12 + x + u * rw), round(cy - v * h)
                f.g(X - n // 2, Y - n // 2, [["d"], ["de", "cd"], [" cd ", "cdee", "bcdd"]][n - 1], cap, spot, rim=True)
            if vent:
                f.ball(12 + x, top + 0.5, 1.6 + vent, 1.0 + vent * 0.8, glow, lo=3, hi=5)
            else:
                f.dot(glow, lit(t), (11 + round(x), round(top)), (12 + round(x), round(top))); f.dot(glow, 3, (10 + round(x), round(top)), (13 + round(x), round(top)))
            specks(f, glow, t, ((8, 0), (2, 6), (21, 7)), 5.0)
            return f
        A = {
            "idle": [draw(q=0.12 * (1 + sw(i / 4)), t=i / 4) for i in range(4)],
            "walk": [draw(q=0.15 + 0.18 * sw(i / 8 * 2), d=(round(sw(i / 8)), (0, 0, -1, -1)[i % 4]), k=i / 8, t=i / 8) for i in range(8)],
            "wind": [draw(q=0.55, t=0.1, big=swell * 0.5), draw(q=1.0, d=(-1, 1), t=0.2, vent=1, big=swell)],
            "hit": [draw(q=-0.7, d=(0, -2), t=0.4, vent=3, arms=1.0), draw(q=-0.35, d=(0, -1), t=0.6, vent=1, arms=0.9), draw(q=0.5, t=0.8, arms=0.4)],
            "rest": [draw(q=0.3, t=0.9, arms=0.1), draw(q=0.0, t=1.0)],
            "hold": [draw(q=0.1, t=0.0), draw(q=0.25, t=0.5)],
        }
        add(kind, 24, cell, A, (12, 9 - ry - 1))

    def dome(ramp, tex=None, droop=1):
        def fn(f, cx, cy, rx, ry, t):
            f.ball(cx, cy, rx, ry, ramp, tex or (lambda x, y: 0.0), clip=lambda x, y: y <= cy + (droop if abs(x - cx) > rx * 0.7 else 0))
            return cy - ry
        return fn

    def cone(ramp):
        def fn(f, cx, cy, rx, ry, t):
            cells = {}
            for Y in range(math.ceil(cy - ry), math.floor(cy) + 3):
                u = (Y - cy + ry) / ry
                w = rx * min(1.0, 0.2 + 0.85 * max(0.0, u) ** 1.25)
                for X in range(math.ceil(cx - w), math.floor(cx + w) + 1):
                    v = (X - cx) / w
                    if Y > cy and (abs(v) < 0.55 or (X + Y) % 3 == 0):
                        continue
                    s = 2.7 + 0.9 * v - 0.9 * abs(v) + 0.8 * (1 - u) - (1.0 if (X + round(u * 3 * (1 if v > 0 else -1))) % 4 == 0 and u > 0.35 else 0)
                    cells[X, Y] = (ramp, max(1, min(4, round(s))))
            f.paint(cells)
            return cy - ry
        return fn
    S = dict(strands=((-0.95, 4), (-0.7, 6), (0.72, 5), (0.96, 3)))
    make("sporecaller", WINE, "bone", AMBER, HUSK, AMBER, dome(WINE), spots=((-0.62, 0.36, 2), (-0.2, 0.62, 3), (0.42, 0.55, 2), (0.72, 0.2, 2), (0.12, 0.2, 2), (-0.35, 0.12, 1)), **S)
    make("puffcap", ASH, RUNE, RUNE, HUSK, RUNE, dome(ASH, lambda x, y: -0.8 if rnd(x // 2, y // 2, 21) < 0.18 else 0.0, 2), rx=12.0, ry=11.0, swell=1.0,
         spots=((-0.55, 0.5, 2), (-0.12, 0.72, 2), (0.36, 0.42, 3), (0.7, 0.3, 2), (-0.3, 0.2, 2), (0.12, 0.1, 1), (-0.78, 0.12, 1)), strands=((-0.9, 3), (0.9, 3)))
    make("blightcap", "olive", "leaf", "leaf", IRON, "leaf", cone("olive"), rx=11.0, ry=12.0, skull=True, spots=((-0.5, 0.25, 2), (0.45, 0.2, 2), (0.08, 0.5, 2)),
         strands=((-1.0, 6), (-0.75, 8), (-0.55, 4), (0.62, 5), (0.82, 8), (1.0, 5)))


# =================================================================================================
# HEARTWOOD: rooted where it stands, a heart alight in its trunk
# =================================================================================================
def heartwoods():
    FACE = [
        "   3445544   ",
        "  334444455  ",
        " 33####4####4",
        " 3##hi#4#hi#4",
        " 23####5####4",
        " 1233445h344 ",
        "  1223455344 ",
        "  12######34 ",
        "  12#h##h#3  ",
        "   11####22  ",
    ]
    HEART = [
        " 11#1#1 ",
        "1#gh#hg1",
        "1ghiiih#",
        "1ghijih#",
        "1#hiih#1",
        " 1#hi#1 ",
        "  1#h1  ",
        "   1h   ",
    ]

    def make(kind, wood, leaf, glow, crowns, boughs, front, moss=MOSS, charms=(), petals=None, cell=88):
        def draw(t=0.0, arm=0.0, bend=0.0, beat=0.0, shed=0.0):
            f = Fig()
            lag = sw(t, 0, 0.8) - bend * 0.6
            for pts, w in boughs:
                vine(f, [(px + lag * (i / len(pts)), py) for i, (px, py) in enumerate(pts)], w, 1.4, wood, 0.8, tex=bark)
            tops = lambda which: [crown(f, cx + lag, cy + sw(t, i * 0.3, 0.4), cr, leaf, t, 8, i + 3) for i, (cx, cy, cr) in enumerate(crowns) if (i == 0) == which]
            tops(False)
            # Roots that grip the floor.
            for i, (x0, x1, h, w) in enumerate(((21, 35, 28, 4), (12, -1.5, 28, 4), (19, 28, 30, 4.2), (14, 5, 30, 4.4), (17, 17, 30, 4))):
                vine(f, [(x0, 23), ((x0 * 0.45 + x1 * 0.55), h), (x1, 32)], w + 1.5, 1.6, wood, 0.9 - i * 0.22, tex=bark, tip="bone" if i < 4 else None)

            def body(q):
                trunk(q, 5, 29, lambda v: 9.5 + 1.8 * math.sin((v - 5) / 24.0 * math.pi) - max(0, v - 23) * 0.55, lambda v: 24.5 - 1.6 * math.sin((v - 5) / 24.0 * math.pi) + max(0, v - 23) * 0.55, wood)
                q.g(11, 8, FACE, wood, leaf, glow, rim=True)
                q.dot(glow, lit(t), (15, 11), (20, 11))
                q.g(13, 19, HEART, wood, leaf, glow, rim=True)
                on = lit(t, 0.2) == 5 or beat
                q.dot(glow, 5 if on else 4, (16, 21), (17, 21), (16, 22), (17, 22), (15, 21)); q.dot(glow, 4 if on else 3, (15, 22), (18, 21), (16, 23), (15, 20), (18, 20))
                for px, py in ((12, 21), (11, 23), (12, 25), (21, 19), (22, 21), (21, 24), (17, 27), (16, 28)):
                    q.dot(glow, 4 if on else 2, (px, py))
            f.paint(dict((lambda q: (body(q), q.px)[1])(Fig())))
            tops(True)
            if not crowns:
                for i, (px, dg, L) in enumerate(((10, -118, 6), (13, -100, 5), (17, -84, 6), (21, -70, 5), (24.5, -52, 6))):
                    thorn(f, px, 7.5, dg, L, 3.0, "bone" if i % 2 == 0 else wood)
            for i, (px, py, dg, L) in enumerate(((10, 11, 105, 8), (13, 5, 95, 0), (24, 13, 80, 7))):
                if L:
                    petal(f, px, py, dg + sw(t, i * 0.3, 5), L, 4, moss, rib=True)
            # The throwing bough: drawn up and back, then flung out.
            a = math.radians(-46 + 52 * arm)
            ex, ey = 25 + 7 * math.cos(a), 15 + 7 * math.sin(a)
            b = a + math.radians(-36 + 48 * max(0.0, arm))
            hx, hy = ex + 7.5 * math.cos(b), ey + 7.5 * math.sin(b)
            vine(f, [(23, 15), (ex, ey), (hx, hy)], 5.0, 2.2, wood, 0, tex=bark)
            for g in (-42, 0, 42):
                thorn(f, hx, hy, math.degrees(b) + g, 4.5, 1.8, "bone" if front == "bare" else wood)
            if front != "bare":
                crown(f, ex + math.cos(b) * 2 - 1, ey - 1.5, front, leaf, t, 7, 9)
            for i, (cx, cy, L) in enumerate(charms):
                w = sw(t, i * 0.3, 1.0)
                for j in range(L):
                    f.put(round(cx + w * j / L), cy + j, moss, 3 if j % 2 else 2)
                f.g(round(cx + w) - 2, cy + L, [" 345 ", "33445", "2#4#4", " 344 ", " 2 3 "], "bone", rim=True)
            if petals:
                for i in range(5):
                    k = (t + i * 0.23) % 1.0
                    f.dot(petals, 4 if i % 2 else 3, (round(-3 + i * 9.5 + sw(k, i * 0.4, 2)), round(4 + 24 * k)))
                    f.dot(petals, 5, (round(-2 + i * 9.5 + sw(k, i * 0.4, 2)), round(4 + 24 * k)))
            else:
                specks(f, glow, t, ((3, 24), (30, 22), (6, 14), (33, 12)), 7.0)
            return f, (hx + 2, hy)
        A = {
            "idle": [draw(t=i / 6, arm=0.12 * sw(i / 6))[0] for i in range(6)],
            "wind": [draw(t=0.1, arm=-0.35, bend=1, beat=1)[0], draw(t=0.2, arm=-0.7, bend=2, beat=1)[0]],
            "hit": [draw(t=0.4, arm=0.8, bend=-2, beat=1)[0], draw(t=0.5, arm=1.25, bend=-3, beat=1)[0], draw(t=0.6, arm=1.05, bend=-2)[0]],
            "rest": [draw(t=0.8, arm=0.6, bend=-1)[0], draw(t=0.9, arm=0.25)[0]],
            "hold": [draw(t=0.0, arm=0.15)[0], draw(t=0.5, arm=0.1)[0]],
        }
        add(kind, 34, cell, A, draw(arm=0.8)[1])
    make("heartwood", BARK, FERN, AMBER, ((16, -1, 11.5), (2, 4.5, 8.5), (31, 1, 8)), ((((13, 11), (8, 8), (3, 5)), 5), (((17, 9), (17, 4), (16, 0)), 6), (((21, 10), (26, 6), (30, 2)), 4)), 5.5)
    make("deeproot", OAK, FERN, RUNE, (), ((((12, 11), (5, 8), (1, -1)), 5), (((8, 9), (3, 9), (-5, 5)), 3), (((15, 9), (13, 2), (15, -7)), 5), (((14, 4), (9, 0), (7, -8)), 3), (((20, 9), (24, 3), (22, -6)), 4.5), (((23, 4), (29, 0), (31, -7)), 3)),
         "bare", charms=((-3, 7, 6), (30, 1, 5)))
    make("bloomwood", ASH, ROSE, AMBER, ((16, -1, 11.5), (2, 4.5, 8.5), (31, 1, 8)), ((((13, 11), (8, 8), (3, 5)), 5), (((17, 9), (17, 4), (16, 0)), 6), (((21, 10), (26, 6), (30, 2)), 4)), 5.5, petals=ROSE)


# =================================================================================================
# NIGHTSHADE: the blade-dancer, two sabres and a gown of dark petals
# =================================================================================================
def nightshade():
    SABRE = Tool([
        "......................bcd.",
        "....g............bbccdde5.",
        "pqr.gh...abbccccddddeeed..",
        "qrsrhijccddddeeeeeeeed....",
        "ppq.gh.aabbbccccccc.......",
        "....g.....................",
    ], ["steel", "purple", "gold", "steel", BARK], (2, 3))
    HEAD = [
        "   33445    ",
        "  2344445   ",
        " 23344h445  ",
        " 2234AAA445 ",
        "12234AdeeA4 ",
        "1223AdeedeeA",
        "1223A###e###",
        "1223A#hh##hh",
        "1223Ad##ed##",
        " 122AcdeedA ",
        "  112AbdeA  ",
        "   11 AcA   ",
    ]
    CHEST = [
        "  3445   ",
        " 23g4455 ",
        "2334gh445",
        "122ghih34",
        " 112gh33 ",
        "  12g23  ",
        "  12233  ",
    ]

    def leg(f, hx, hy, foot, dark):
        fx, lift = foot
        fy = 28 - lift
        kx, ky = (hx + fx) / 2 + 2.6, (hy + fy) / 2 - 1.0 - lift * 0.3
        ax, ay = fx - 0.6, fy - 3.2
        vine(f, [(hx, hy), (kx, ky)], 3.6, 2.6, NIGHT, dark, straight=True)
        vine(f, [(kx, ky), (ax, ay), (fx, fy)], 2.8, 1.6, OAK, dark - 0.4, straight=True)
        thorn(f, kx + 0.5, ky, -30, 2.6, 2, "gold", dark=dark)
        f.dot("bone", 4 - round(dark), (round(fx), round(fy)), (round(fx) + 1, round(fy)), (round(fx) + 2, round(fy)))
        f.dot("bone", 3 - round(dark), (round(fx) - 2, round(fy)))

    def draw(feet=((10, 0), (17, 0)), d=(0, 0), near=(8, 16), nd=165, far=(21, 13), fd=-40, t=0.0, flow=0.0, head=(0, 0), near_back=False):
        f = Fig()
        x, y = d
        # A cape of long petals.
        for i, (dg, L, W, dk) in enumerate(((158, 16, 5.5, 1.0), (138, 19, 6.5, 0.6), (120, 19, 6.5, 0.2), (104, 17, 6, 0.0))):
            petal(f, 12.5 + x, 10 + y, dg + flow + sw(t, i * 0.14, 5), L, W, NIGHT, bend=-2.5 - flow * 0.05, rib=(ROSE, 2), dark=dk)
        # The halo of thorns.
        hx, hy = 15.5 + x + head[0], 4.5 + y + head[1]
        for i, dg in enumerate((172, -166, -144, -122, -100, -78)):
            L = 10.5 - abs(i - 2.5) * 0.9 + (i % 2) * 1.6
            thorn(f, hx + 3.0 * math.cos(math.radians(dg)), hy + 3.0 * math.sin(math.radians(dg)), dg + sw(t, 0, 2), L, 2.4, NIGHT if i % 2 else "bone", bend=1.5)
        fs, ns = (17.5 + x, 11 + y), (11.5 + x, 11.5 + y)
        f.paint(SABRE.at((far[0] + x, far[1] + y), fd))
        vine(f, [fs, ((fs[0] + far[0] + x) / 2 + 0.5, (fs[1] + far[1] + y) / 2 + 1.5), (far[0] + x, far[1] + y)], 2.8, 2.0, OAK, 0.8, tip="gold")
        if near_back:
            f.paint(SABRE.at((near[0] + x, near[1] + y), nd))
        leg(f, 16 + x, 18 + y, feet[1], 1); leg(f, 12.5 + x, 18 + y, feet[0], 0)
        for i, (qx, dg, L, dk) in enumerate(((10.5, 152, 8, 0.6), (18, 32, 8, 0.6), (11.5, 126, 8.5, 0.2), (17, 58, 8.5, 0.1), (14.5, 92, 8.5, -0.2))):
            petal(f, qx + x, 16 + y, dg + sw(t, i * 0.23, 6) + flow * 0.4, L, 5.4, NIGHT, rib=(ROSE, 3), dark=dk, edge=None)
        f.g(10 + x, 10 + y, CHEST, NIGHT, "bone", "gold", rim=True)
        f.dot("pink", lit(t), (14 + x, 13 + y))
        f.g(9 + x + head[0], -2 + y + head[1], HEAD, NIGHT, "bone", "purple", rim=True)
        f.dot("purple", lit(t) - 1, (16 + x + head[0], 5 + y + head[1]), (20 + x + head[0], 5 + y + head[1]))
        # Petals drawn over the brow like a hood.
        petal(f, 13 + x + head[0], -1.5 + y + head[1], 150 + sw(t, 0.1, 5) + flow * 0.5, 9, 4.5, NIGHT, rib=(ROSE, 3))
        petal(f, 12.5 + x + head[0], 1 + y + head[1], 128 + sw(t, 0.3, 5) + flow * 0.5, 9, 4.5, NIGHT, rib=(ROSE, 3), dark=0.3)
        if not near_back:
            f.paint(SABRE.at((near[0] + x, near[1] + y), nd))
        vine(f, [ns, ((ns[0] + near[0] + x) / 2 - 1, (ns[1] + near[1] + y) / 2 + 1.5), (near[0] + x, near[1] + y)], 3.0, 2.2, OAK, 0, tip="gold")
        petal(f, 12.5 + x, 9.5 + y, 200, 7, 5, NIGHT, rib=(ROSE, 3), dark=-0.3)
        thorn(f, 9 + x, 9 + y, -125, 4, 2.2, "gold")
        return f

    def step(i):
        return tuple((lambda q: (q[0], round(q[1])))(stride(i / 8, b, ph, 5.4, 4.0)) for b, ph in ((11.5, 0.0), (14, 0.5)))
    A = {
        "idle": [draw(t=i / 4, d=(0, (0, 0, 1, 1)[i]), nd=165 + sw(i / 4, 0, 3), fd=-40 + sw(i / 4, 0.2, 3)) for i in range(4)],
        "walk": [draw(feet=step(i), d=(1, (0, 0, -1, -1)[i % 4]), t=i / 8, flow=16 + 5 * sw(i / 8), near=(8 + sw(i / 8), 15), nd=172, far=(20, 14 + sw(i / 8, 0.5)), fd=-22 + 5 * sw(i / 8, 0.3)) for i in range(8)],
        "wind": [draw(d=(-1, 0), near=(8, 9), nd=-150, far=(16, 8), fd=-105, t=0.1, flow=-8), draw(feet=((8, 0), (18, 0)), d=(-2, 2), near=(5, 8), nd=-172, far=(10, 4), fd=-140, t=0.2, flow=-14, near_back=True)],
        "hit": [draw(feet=((8, 2), (20, 3)), d=(2, -3), near=(13, 1), nd=-88, far=(19, 5), fd=-35, t=0.4, flow=20), draw(feet=((5, 0), (24, 0)), d=(4, 1), near=(23, 10), nd=-2, far=(20, 15), fd=38, t=0.6, flow=34, head=(1, 0)),
                draw(feet=((5, 0), (24, 0)), d=(4, 2), near=(21, 17), nd=48, far=(10, 17), fd=148, t=0.8, flow=28, head=(1, 1))],
        "rest": [draw(feet=((6, 0), (22, 0)), d=(3, 1), near=(19, 18), nd=62, far=(16, 17), fd=100, t=0.9, flow=14), draw(feet=((9, 0), (18, 0)), d=(1, 0), near=(12, 18), nd=110, far=(20, 15), fd=20, t=1.0, flow=6)],
    }
    add("nightshade", 30, 96, A, (26, 14))


# =================================================================================================
# FLOWERS THAT FIGHT: rings of petals round an eye
# =================================================================================================
def flower(f, x, y, rings, t=0.0, open_=1.0, squash=0.82, aim=0.0):
    """rings: (count, length, width, ramp, dark, turn, edge) each, far ones first. Shutting folds every petal toward `aim`."""
    x -= 5 * max(0.0, 0.8 - open_)
    if open_ <= 0.6:
        # Shut, the outer petals wrap the rest: fewer and broader, drawn last.
        rings = [(max(5, n // 2), L, W * 1.35, ramp, dark - 0.3 * i, turn, edge) for i, (n, L, W, ramp, dark, turn, edge) in enumerate(rings)][::-1]
    for ri, (n, L, W, ramp, dark, turn, edge) in enumerate(rings):
        order = sorted(range(n), key=lambda i: -abs(((i * 360.0 / n + turn + 180) % 360) - 180))
        for i in order:
            a = ((i * 360.0 / n + turn + 180) % 360) - 180
            a = aim + (a - aim) * (0.42 + 0.58 * min(1.0, open_)) + sw(t, i * 0.21 + ri * 0.3, 3)
            ra = math.radians(a)
            dx, dy = math.cos(ra) * squash, math.sin(ra)
            k = math.hypot(dx, dy) * (0.72 + 0.28 * open_)
            petal(f, x, y, math.degrees(math.atan2(dy, dx)), L * k, W, ramp, dark=dark, edge=edge, rib=(ramp, 2) if W > 5 else None, fat=0.85)


def pollen_mother():
    MASK = [
        "  34455  ",
        " 3444455 ",
        "234444455",
        "23##44##5",
        "2#hj#4#hj",
        "23##44##4",
        "123344454",
        " 123##44 ",
        "  12344  ",
        "   123   ",
    ]

    def seedling(f, x, y, k, face):
        up = k % 2
        f.g(round(x) - 3, round(y) - 3, [["kl  kl ", " lmlm  "], ["       ", "klmnlm "]][up] + ["  bcd  ", " bbcde4", " abcdj ", "  abb  "], "bone", AMBER, "gold", "ice")

    def draw(wing=0.0, d=(0, 0), t=0.0, open_=1.0, flash=0, lean=0.0):
        f = Fig()
        x, y = d
        up = math.sin(2 * math.pi * wing)
        lag = math.sin(2 * math.pi * wing - 1.0)
        # Far wings.
        petal(f, 14 + x, 15 + y, -112 - 30 * up, 21, 8, FERN, dark=1.4, rib=(AMBER, 1), bend=-3 * lag)
        petal(f, 13 + x, 18 + y, -152 - 22 * up, 16, 6.5, FERN, dark=1.6, rib=(AMBER, 1), bend=-2 * lag)
        # Trailing roots and the seed-cone tail.
        for i, (tx, ty) in enumerate(((2, 35), (7, 38), (12, 36))):
            vine(f, [(11 + x, 23 + y), (8 + i * 2 + x, 29 + y), (tx + x + sw(t, i * 0.25, 1.6) - lean, ty + y + lag)], 2.4, 1.0, BARK, 0.6 - i * 0.2, tip=AMBER)
        for i in range(5):
            k = i / 4.0
            cx, cy = 12.5 - 11 * k + x - lean * k, 20 + 8.5 * k - 2.5 * k * k + y + lag * k
            f.ball(cx, cy, 5.0 - 2.9 * k, 4.6 - 2.6 * k, HUSK if i % 2 == 0 else BARK, bark)
            if i < 4:
                f.dot(AMBER, lit(t, -k * 0.4), (round(cx - 1), round(cy))); f.dot(AMBER, 3, (round(cx - 1), round(cy + 1)), (round(cx), round(cy)))
        thorn(f, 1.5 + x - lean, 26 + y + lag, 165, 5, 2.0, "bone", bend=-2)
        # The great head, turned a little toward the foe.
        fx, fy = 21 + x, 14 + y
        flower(f, fx, fy, ((13, 16.5, 6.2, "gold", 0.9, 8, None), (13, 14.0, 5.6, "gold", -0.3, 22, None)), t, open_, 0.84)
        f.ball(fx + 0.5, fy, 7.0, 7.6, BARK, lambda X, Y: -1.0 if (X + Y) % 3 == 0 and (X - Y) % 3 else 0.6 if (X - Y) % 4 == 0 else 0)
        for i in range(14):
            a = i * 2 * math.pi / 14 + t * 2 * math.pi / 14
            f.dot(AMBER, 5 if (i + int(t * 8)) % 4 == 0 or flash else 3, (round(fx + 0.5 + 6.0 * math.cos(a)), round(fy + 6.6 * math.sin(a))))
        f.g(round(fx) - 3, round(fy) - 5, MASK, "bone", FERN, AMBER, rim=True)
        for px in (0, 5):
            f.dot(AMBER, lit(t), (round(fx) + px, round(fy) - 1))
        for i, (px, pd) in enumerate(((-1, -112), (2, -90), (5, -68))):
            thorn(f, round(fx) + px, round(fy) - 5, pd, 5 if i == 1 else 4, 2, FERN)
        if flash:
            f.ball(fx + 11, fy + 1, 1.2 + flash, 1.2 + flash, AMBER, lo=4, hi=5)
        # Near wings, over the tail.
        petal(f, 12 + x, 16.5 + y, -128 - 34 * up, 23, 9, FERN, rib=(AMBER, 3), bend=-3.5 * lag, dark=-0.1)
        petal(f, 11 + x, 19.5 + y, -170 - 24 * up, 17, 7, FERN, rib=(AMBER, 3), bend=-2.5 * lag, dark=0.2)
        f.ball(12.5 + x, 18.5 + y, 3.6, 3.4, MOSS, leafy)
        for i in range(3):
            a = 2 * math.pi * (t + i / 3.0 + 0.25)
            seedling(f, 17 + x * 0.5 + 19 * math.cos(a), 31 + 4 * math.sin(a) + sw(t, i * 0.3, 1), int(wing * 8) + i, a)
        return f
    bob = (0, 0, 1, 1, 0, 0, -1, -1)
    A = {
        "idle": [draw(i / 8, (0, bob[i]), i / 8) for i in range(8)],
        "walk": [draw(i / 8, (1, bob[i]), i / 8, open_=0.9, lean=3) for i in range(8)],
        "wind": [draw(0.3, (-1, 0), 0.1, open_=0.7)],
        "hit": [draw(0.6, (1, 0), 0.4, open_=1.12, flash=3), draw(0.75, (0, 0), 0.5, open_=1.08, flash=1), draw(0.9, (0, 0), 0.6, open_=1.0)],
        "hold": [draw(i / 4, (0, (0, 1, 0, -1)[i]), i / 4, open_=0.85) for i in range(4)],
    }
    add("pollen_mother", 36, 100, A, (32, 15))


def elder_bloom():
    CORE = [
        "   344444   ",
        " 34######44 ",
        "34##ghhg##44",
        "3##ghiihg##4",
        "3##hijjih##4",
        "3##hijjih##4",
        "23##hiih##34",
        " 23##hh##33 ",
        "   222233   ",
    ]
    EYE = [
        "   1111    ",
        " 11hiih11  ",
        "1hiijjiih1 ",
        "hiij##jjih1",
        "hijj##Wjiih",
        "hijj##jjiih",
        "hiij##jjih1",
        "1hiijjiih1 ",
        " 11hiih11  ",
        "   1111    ",
    ]

    def leg(f, hx, hy, base, ph, k, dark, w):
        fx, lift = stride(k, base, ph, 5.0, 6.0)
        fy = 42 - lift
        out = -3 if base < 18 else 3
        vine(f, [(hx, hy), ((hx + fx) / 2 + out, (hy + fy) / 2 - 2 - lift * 0.5), (fx, fy - 3)], w, w * 0.62, OAK, dark, tex=bark)
        for q, dk in ((-5.2, 0.8), (5.6, 0.2), (0.4, 0)):
            vine(f, [(fx, fy - 3), (fx + q * 0.7, fy - 2.4), (fx + q, fy + (0.7 if lift else 0))], 3.4, 1.4, OAK, dark + dk, tip="bone")
        if dark < 1:
            for j in range(3):
                f.dot(RUNE, 3, (round((hx + fx) / 2 + out * 0.8), round((hy + fy) / 2 - 2 + j - lift * 0.5)))

    def small(f, x, y, r, ramp, t, ph):
        for i in range(5):
            petal(f, x, y, i * 72 - 90 + sw(t, ph, 6), r, r * 0.85, ramp, rib=False, dark=0.1)
        f.dot(AMBER, lit(t, ph), (round(x), round(y)), (round(x) + 1, round(y))); f.dot(AMBER, 3, (round(x), round(y) + 1), (round(x) + 1, round(y) + 1))

    def draw(d=(0, 0), k=None, t=0.0, open_=0.9, eye=0.0, arm=0.0, lean=0):
        f = Fig()
        x, y = d
        # A mantle of fronds down the back.
        for i, (dg, L) in enumerate(((176, 17), (160, 20), (142, 21), (124, 19))):
            petal(f, 14 + x, 19 + y + i, dg + sw(t, i * 0.17, 4), L, 8, FERN, rib=True, dark=0.8 - i * 0.25, bend=-4)
        leg(f, 28 + x, 31 + y, 34, 0.5, k, 1.3, 6); leg(f, 16 + x, 31 + y, 12, 0.25, k, 1.3, 6)
        # Far arm, claw out.
        ax, ay = 38 + x + 5 * arm, 27 + y - 7 * arm
        vine(f, [(30 + x, 21 + y), (37 + x, 19 + y - 2 * arm), (ax, ay)], 4.6, 3.0, BARK, 0.9, tex=bark)
        for g in (20, 60, 100):
            thorn(f, ax, ay, g - 75 * arm, 5, 2.2, "bone", bend=1, dark=0.5)
        leg(f, 26 + x, 32 + y, 28, 0.0, k, 0.2, 7); leg(f, 18 + x, 32 + y, 7, 0.75, k, 0, 7.5)

        def body(q):
            trunk(q, 15, 35, lambda v: 11 + max(0, 19 - v) ** 1.5 - 1.6 * math.sin((v - 15) / 22.0 * math.pi) + max(0, v - 32) * 0.7, lambda v: 32 - max(0, 19 - v) ** 1.5 + 1.8 * math.sin((v - 15) / 22.0 * math.pi) - max(0, v - 32) * 0.7, BARK)
            q.g(17, 25, CORE, BARK, FERN, AMBER, rim=True)
            q.dot(AMBER, lit(t), (22, 29), (23, 29), (22, 30)); q.dot(AMBER, 4, (21, 29), (24, 29), (23, 28))
            for px, py in ((13, 25), (13, 26), (14, 27), (13, 28), (13, 29), (12, 27), (13, 31), (14, 32), (13, 33), (30, 27), (31, 28), (30, 29), (30, 30)):
                q.dot(RUNE, 5 if lit(t, 0.3) == 5 else 3, (px, py))
            for i, (px, L) in enumerate(((18, 6), (21, 8), (24, 9), (27, 7), (30, 5))):
                petal(q, px, 33.5, 92 + sw(t, i * 0.2, 6), L * 0.8, 3.4, MOSS, rib=True, dark=0.2 * (i % 2))
        f.paint(dict((lambda q: (body(q), q.px)[1])(Fig())))
        f.shift(0, 0)
        # The great bloom: three rings of petals and an eye that opens to fire.
        cx, cy = 23 + x + lean, 8 + y
        flower(f, cx, cy, ((11, 20, 10, WINE, 0.7, 6, None), (10, 17.5, 9, ROSE, 0.1, 24, None), (9, 12, 6.5, ROSE, -0.9, 2, None), (11, 8.5, 3.6, AMBER, -0.3, 10, None)), t, open_, 0.86, aim=-8)
        if open_ > 0.55:
            f.g(round(cx) - 5, round(cy) - 5, EYE, WINE, FERN, RUNE if eye <= 0 else AMBER, rim=True)
            if eye > 0:
                f.ball(cx + 1, cy, 2 + eye, 2 + eye, RUNE, lo=4, hi=5)
        # Lesser blooms, thorns and charms on the shoulders.
        for sx, sy, dg in ((9, 19, -160), (11, 17, -140), (34, 18, -30)):
            thorn(f, sx + x, sy + y, dg, 8, 3.2, "bone", bend=1.5)
        small(f, 35 + x, 21 + y, 4.0, WINE, t, 0.5)
        hx, hy = 1 + x - 2 * arm, 31 + y - 9 * arm
        vine(f, [(12 + x, 23 + y), (2 + x - arm, 22 + y - 3 * arm), (hx, hy)], 6.0, 4.0, BARK, -0.2, tex=bark)
        small(f, 10 + x, 21 + y, 5.0, ROSE, t, 0.1)
        for g in (50, 90, 130):
            thorn(f, hx, hy, g + 80 * arm, 5.5, 2.4, "bone", bend=-1)
        specks(f, RUNE, t, ((44, 14), (40, 34), (2, 14), (-2, 20)), 9.0)
        return f
    A = {
        "idle": [draw(t=i / 6, d=(0, (0, 0, 1, 1, 1, 0)[i]), open_=0.92 + 0.08 * sw(i / 6)) for i in range(6)],
        "walk": [draw(k=i / 8, t=i / 8, d=(0, (1, 0, -1, 0)[i % 4]), open_=0.9, arm=0.12 * (1 + sw(i / 8)), lean=1) for i in range(8)],
        "wind": [draw(t=0.1, open_=0.65, arm=0.2, lean=-1), draw(t=0.2, d=(-1, 1), open_=0.1, arm=0.4, lean=-2)],
        "hit": [draw(t=0.4, d=(1, -1), open_=1.12, eye=3.5, arm=1.0, lean=2), draw(t=0.55, open_=1.1, eye=2, arm=0.9, lean=0), draw(t=0.7, d=(-1, 0), open_=1.0, eye=0.6, arm=0.6, lean=-1)],
        "rest": [draw(t=0.8, open_=0.95, arm=0.3), draw(t=0.95, open_=0.9, arm=0.1)],
        "hold": [draw(t=0.0, open_=0.85, arm=0.2), draw(t=0.5, open_=0.9, arm=0.25, d=(0, 1))],
    }
    add("elder_bloom", 44, 120, A, (29, 8))


FAMILIES = [(thornblades, "thornblade ironthorn bloodthorn"), (brambles, "bramble swift_bramble longthorn"), (bulbs, "bulb sun_bulb stone_bulb grave_bloom"), (copyvine, "copyvine"), (ironbarks, "ironbark splinterbark burlbark"),
            (sporecallers, "sporecaller puffcap blightcap"), (heartwoods, "heartwood deeproot bloomwood"), (nightshade, "nightshade"), (pollen_mother, "pollen_mother"), (elder_bloom, "elder_bloom")]
KINDS = " ".join(names for _, names in FAMILIES).split()


def build():
    for fn, _ in FAMILIES:
        fn()


# =================================================================================================
# EFFECTS: what the forest throws, and the marks its blades leave
# =================================================================================================
def shots_plants():
    # Three frames each, pointing right; lit things pulse, solid ones shed bits behind.
    S = {
        "thorn": ([["h..3444.4", ".g23344455", "h..2233.3"], [".h.3444.4", "g.23344455", ".h.2233.3"]], [BARK, FERN, AMBER], True),
        "needle": ([["..bcdd...", "abcdeeeeee", "..abcc..."], [".bcdd....", "bcdeeeeeee", ".abcc...."]], ["steel", RUNE], False),
        "spine": ([["...4...4...4......", "g.34h.34h.34h44...", ".g3444444444444555", "g.23h.23h.23h33...", "...2...2...2......"], ["...4...4...4......", ".g34h.34h.34h44...", "g.3444444444444555", ".g23h.23h.23h33...", "...2...2...2......"]], ["bone", FERN, AMBER], True),
        "seed": ([["..bcd..", "ghbcdde", "hibccdde", "ghabccd", "..abc.."], ["..bcd..", ".hbcdde", "ghbccdde", ".habccd", "..abc.."]], [HUSK, ROSE, AMBER], True),
        "sunseed": ([["g.h.ii...", ".hijjjji.", "ghijWWjji", ".hijjjji.", "g.h.ii..."], [".g.hii...", "g.hjjjji.", ".hijWWjji", "g.hjjjji.", ".g.hii..."]], ["gold", "gold", AMBER], False),
        "crystal": ([["...dd....", "b.cdeee..", ".bcdddeee", "b.bccdd..", "...bc...."], ["...dd....", ".bcdeee..", "b.cdddeee", ".bbccdd..", "...bc...."]], [IRON, RUNE], True),
        "slug": ([["h..34444i.", ".hi344445ij", "gh2333344ij", ".hi122233ij", "h..12222i."], [".h.34444i.", "h.i344445ij", ".h2333344ij", "h.i122233ij", ".h.12222i."]], [BARK, FERN, AMBER], True),
        "splinter": ([["....3.......4.........", "h.33444.34444444......", ".i34445544455555555...", "h.23333444444444455555", ".i12223333333444......", "h.1.222..12222........", "......1..............."], ["....3.......4.........", ".h33444.34444444......", "i.34445544455555555...", ".h23333444444444455555", "i.12223333333444......", ".h1.222..12222........", "......1..............."]], [HUSK, FERN, AMBER], True),
        "burl": ([["..3444..", ".34hh45.", "33hjih45", "23hijh44", "22ghhg34", ".122233.", "..1122.."], ["..3444..", ".344h45.", "33hiih45", "23hjjh44", "22hihg34", ".122g33.", "..1122.."]], [HUSK, FERN, AMBER], True),
        "pod": ([["..bcd...", ".bWcdde.", "abccWdee", "abbcddde", ".abWccd.", "..ghih.."], ["..bcd...", ".bcWdde.", "abccddWe", "aWbcddde", ".abccWd.", "..hihh.."]], [WINE, WINE, AMBER], True),
        "puff": ([["..34455..", ".3d44d55.", "33444444d", "3d33d4445", "22333d34.", ".2d2333..", "..222...."], ["..34d55..", ".3444455.", "3d44d4445", "3333444d5", "2d333334.", ".222d33..", "..222...."]], [ASH, RUNE], True),
        "blight": ([["..2345...", "c.23d45..", ".d2de445.", "c.12d345e", ".b1223d..", "..122...."], ["..2345...", ".c234d5..", "c.23de45.", ".d123d45e", "c.12d33..", "..122...."]], ["olive", "leaf"], True),
        "leaf": ([["...bcdd...", ".bccddddd.", "3jjjjjjjjje", ".abbbccc..", "...abb...."], ["..........", ".bcddddde.", "3jjjjjjjjje", ".bbbcccc..", ".........."]], [BARK, FERN, AMBER], True),
        "rune": ([["b..cd...", ".bc#dd..", "bcd#dede", "cde##eed", "bcd#dede", ".bc#dd..", "b..cd..."], [".b.cd...", "b.c#ed..", ".cd#eede", "bde##eee", ".cd#eede", "b.c#ed..", ".b.cd..."]], [OAK, RUNE], False),
        "petal": ([["...bccdde.", ".bccdddee.", "abhccdddee", ".aabbccc..", "...aab...."], ["..........", ".bccddeee.", "abhhcdddde", "..abbccc..", ".........."]], [ASH, ROSE, AMBER], True),
        "pollen": ([["....i....", "g...i....", ".h.hjh...", "ghijWjiii", ".h.hjh...", "g...i....", "....i...."], ["..h...h..", "...hih...", "g.hijjh..", ".hijWWjii", "g.hijjh..", "...hih...", "..h...h.."]], ["gold", "gold", AMBER], False),
        "bloom": ([["h....iih......", ".ih.ijjiccdd..", "..iijccdddeed.", "h.hicdeeeeeeed", ".hhicdeeWWWeee", "h.hicdeeeeeeed", "..iijccdddeed.", ".ih.ijjiccdd..", "h....iih......"], [".h..iih.......", "h.iijjiccdd...", ".ihijccdddeed.", "hh.icdeeeeeed.", "hhiicdeeWWWeed", "hh.icdeeeeeed.", ".ihijccdddeed.", "h.iijjiccdd...", ".h..iih......."]], ["steel", RUNE, ROSE], False),
    }
    names, rows, m = [], [], 15
    for k, (fr, ramps, solid) in S.items():
        names.append(k)
        tools = [Tool(q, ramps, ((max(len(x) for x in q) - 1) / 2.0, (len(q) - 1) / 2.0)) for q in fr]
        for deg in fx.DIRS:
            row = [tools[(0, 1, 0)[i]].at((m, m), deg) for i in range(3)]
            rows.append([fx.lined(px) if solid else px for px in row])
    fx.sheet("shot_plants", 31, rows, names=names, dirs=9)


def crescent(px, cx, cy, R, W, a0, a1, k, ramp, late=0):
    """One sweep of a blade from a0 to a1 (radians), `k` frames in, torn to dots as it fades."""
    k -= late
    if k < 0:
        return
    sgn = 1 if a1 > a0 else -1
    span = abs(a1 - a0)
    lead, tail = span * (0.42, 0.8, 1.0, 1.0, 1.0, 1.0)[k], span * (0.0, 0.05, 0.2, 0.44, 0.66, 0.84)[k]
    for y in range(int(cy - R) - 1, int(cy + R) + 2):
        for x in range(int(cx - R) - 1, int(cx + R) + 2):
            d = math.hypot(x - cx, y - cy)
            if d > R + 0.4 or d < R - W - 1:
                continue
            a = ((math.atan2(y - cy, x - cx) - a0) * sgn + 0.3) % (2 * math.pi) - 0.3
            if a < tail or a > lead:
                continue
            u = (a - tail) / max(0.01, lead - tail)
            thick = W * math.sin(math.pi * min(1.0, u * 0.86 + 0.02)) ** 0.8
            # A thorned back edge: teeth every few pixels along the arc.
            thick += 1.4 if (a * R) % 6 < 2 and u > 0.25 else 0
            depth = R - d
            if depth > thick or fx.dither(x, y) > min(1.0, u * 1.7 + 0.1) * (1, 1, 0.95, 0.75, 0.5, 0.3)[k] + (0.35 if depth < 1.2 else 0):
                continue
            v = depth / max(0.5, thick)
            px[x, y] = (ramp, 5 if depth < 1.3 else 4 if v < 0.4 else 3 if v < 0.75 else 2)


def cuts_plants():
    c, m = 65, 32
    KINDS_ = {
        "leaf": (22, 8.0, FERN, AMBER, FERN, 15, False), "iron": (20, 7.0, RUNE, HUSK, IRON, 14, False),
        "blood": (24, 8.5, WINE, ROSE, WINE, 16, False), "night": (28, 10.0, NIGHT, ROSE, "purple", 17, True),
    }
    rows = []
    for name, (R, W, ramp, spark, bit, back, two) in KINDS_.items():
        for deg in fx.DIRS:
            a = math.radians(deg)
            cx, cy = m - back * math.cos(a), m - back * math.sin(a)
            row = []
            for k in range(6):
                px = {}
                if two:
                    crescent(px, cx, cy, R - 5, W * 0.7, a + math.radians(80), a - math.radians(105), k, "purple", 1)
                crescent(px, cx, cy, R, W, a - math.radians(120), a + math.radians(68), k, ramp)
                # What the blow cuts loose: leaves, splinters or petals off the leading edge.
                for i in range(9 if two else 7):
                    q = a + math.radians(-50 + 110 * rnd(i, deg, R)) + 0.12 * k
                    d = R - 3 + (2.2 + 2.0 * rnd(i, R, 7)) * k
                    X, Y = round(cx + d * math.cos(q)), round(cy + d * math.sin(q) + 0.35 * k * k * 0.5)
                    size = 2 if k < 3 else 1 if k < 5 else 0
                    if k == 0 or (size == 0 and i % 2):
                        continue
                    r_ = spark if i % 3 == 0 else bit
                    px[X, Y] = (r_, 5)
                    if size:
                        px[X + 1, Y] = (r_, 4); px[X, Y + 1] = (r_, 3)
                    if size > 1:
                        px[X + 1, Y - 1] = (r_, 4); px[X - 1, Y + 1] = (r_, 2)
                row.append(px)
            rows.append(row)
    fx.sheet("cut_plants", c, rows, names=list(KINDS_), dirs=9)


def build_fx():
    shots_plants()
    cuts_plants()
