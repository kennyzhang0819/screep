"""The Humans pack's soldiers: far-future, techno-gothic. Every unit and path is gear on the rig in rig.py.

Three bodies. HEAVY is for heavy units: sealed plate, great pauldrons, a reactor on the back, a head small
in its shoulders. SMALL is for light ones: cloth, leather and bare faces, never metal plate; what they carry
may be metal. GIANT is the warden.
"""
import math
import core
from core import Fig, Tool, INK, WHITE, grow
import rig
from rig import Human, Pose, SMALL, HEAVY, GIANT, swing, gun, stream, throw, cast, bow, register as _reg


def wave(p, k=1.0, ph=0.0):
    return round(math.sin(2 * math.pi * (p.t + ph)) * k)


def lit(p, ph=0.0):
    """A light that breathes: glow step 4 or 5."""
    return 5 if math.sin(2 * math.pi * (p.t + ph)) > -0.2 else 4


# =================================================================================================
# HELMETS AND HOODS. Drawn from the neck corner; each looks right, with a lit visor.
# =================================================================================================

def patches(*qs):
    def fn(f, x, y, p):
        for q in qs:
            if callable(q):
                q(f, x, y, p)
            else:
                f.g(x + q[0], y + q[1], q[2], *q[3:], rim=True)
        if any(getattr(q, "bare", False) for q in qs):
            rig.look(f, x, y)
    return fn


def helm(a, glow, trim, rows=None):
    """A sealed war helm: a dome, one lit slit under the brow, a plain snout."""
    return (0, 1, rows or [
        "   3445   ",
        "  334455  ",
        " 23344555 ",
        " 233344455",
        " 2223AAAAA",
        " 1223Acdee",
        " 122333444",
        "  12223345",
        "  ghhhhii ",
    ], a, glow, trim)


def face(skin="skin"):
    fn = lambda f, x, y, p: rig.face(f, x, y, skin)
    fn.bare = True
    return fn


def hair(ramp, style="mop"):
    """Hair over a face: mop, crop, tail or wild."""
    rows = {
        "mop": ["    cdd   ", "  bccddde ", " abccddcdd", " abcc  b c", " abb      ", "  ab      "],
        "crop": ["    ccdd  ", "   bccdde ", "  abcd    ", "  ab      "],
        "tail": ["    cddd  ", "   bccddde", "  bbcdc   ", " bcab     ", "bcd       ", "bc        ", "ab        "],
        "wild": ["  d d  e  ", " cdcdd de ", " bccdddde ", "abbccdcdd ", "abbc   b  ", " abc      ", " ab       "],
    }[style]
    return (0, 0 if style != "wild" else -1, rows, "iron", ramp)


def headset(glow, strap="leather"):
    """A strap over the hair and a cup on the ear with a light in it."""
    return (3, 0, ["  34 ", " 3   ", "2    ", "ghh  ", "gdh  ", " gg  "], strap, glow, "gold")


def hardhat(ramp, glow):
    """A lineman's helmet: a hard shell, a brim, a lamp on the front."""
    return (1, -1, ["   3445  ", "  334455 ", " 2333444d", " 23334445e", "1222333344"], ramp, glow)


def beard(ramp):
    return (3, 6, ["bbccdd", "abbccdd", " abbccd", "  abbc "], "iron", ramp)


def moustache(ramp):
    return (6, 6, ["bcddd", "a   c"], "iron", ramp)


def cap(cloth, trim="gold", glow=None):
    """A soft peaked cap."""
    return (1, -1, ["    bcdd ", "  bccddde", " abbccddd", " fghhiijj", "     abbccd"], "iron", cloth, trim)


def scarf_mask(cloth):
    """Cloth wound round the neck and chin, its end flying behind."""
    def fn(f, x, y, p):
        f.g(x + 2, y + 6, [" bccdde", "abbccdd"], "iron", cloth, rim=True)
        for i in range(5):
            w = round(math.sin(2 * math.pi * p.t * 2 + i) * 0.8)
            f.dot(cloth, 4 - min(2, i // 2), (x + 2 - i, y + 7 + w)); f.dot(cloth, 2, (x + 2 - i, y + 8 + w))
    return fn


def veil(ramp):
    """A cowl thrown over the hair, the face bare."""
    return (0, -1, ["    cddd  ", "  bccdddd ", " abccdddde", " abcc     ", " abb      ", " abb      ", " aabb     ", "  aabbc   "], "iron", ramp)


def crest(ramp, h=3):
    rows = ["  " + "bcde"[:3], " abcde", "abccde"][3 - h:]
    return (1, -h + 1, rows, "steel", ramp)


GREATHELM = [
    "   344h   ",
    "  3344h5  ",
    " 23344h55 ",
    " 23334h455",
    " 2223AhAAA",
    " 1223Ahdee",
    " 12233h345",
    "  1223h34 ",
    "  1122g23 ",
]
SKULLHELM = [
    "   3445   ",
    "  334455  ",
    " 23344555 ",
    " 23334455 ",
    " 1223     ",
    "  122     ",
    "   12     ",
]
VOIDHELM = [
    "   3444   ",
    "  344555  ",
    " 23bccde5 ",
    " 2abbcdde4",
    " 2abbccde4",
    " 2aabbcdd3",
    " 122abbc3 ",
    "  1122233 ",
]
HOOD = [
    "    cdd   ",
    "  bccddde ",
    " abccdddde",
    " abccddd0d",
    " abcc00000",
    " abbc00ij0",
    " abbc00000",
    "  abb12340",
    "   aab123 ",
]
MASK_BEAK = [
    "    cdd       ",
    "  bccddd      ",
    " abccdddd     ",
    " abccdd00     ",
    " abccd0ij34   ",
    " abbcc3344455 ",
    " abbc12233344 ",
    "  abb11222    ",
    "   aab        ",
]


def horns(ramp, back=1):
    return (-1, -2, [
        "4        5",
        "34      45",
        " 34    344",
        "  3    3  ",
    ], ramp)


def mohawk(ramp):
    return (1, -3, ["  bcdee ", " abccdde", "abbccdde", "ab   cd "], "steel", ramp)


def halo(ramp="gold", r=5.0, cx=4.5, cy=4.5):
    """A ring of light standing behind the head."""
    def fn(f, dx, dy, p, ox, oy):
        for i in range(32):
            a = i * math.pi / 16
            q = (round(ox + cx + r * math.cos(a)), round(oy + cy + r * math.sin(a)))
            f.dot(ramp, 5 if (i + int(p.t * 8)) % 8 < 3 else 4, q)
            if i % 4 == 0:
                f.dot(ramp, 3, (round(ox + cx + (r + 1.5) * math.cos(a)), round(oy + cy + (r + 1.5) * math.sin(a))))
    return fn


def lens(f, x, y, p):
    """One round red glass where the eyes would be."""
    f.g(x + 6, y + 3, ["bcd", "bde", " bc"], "iron", "red")


def antennae(f, x, y, p):
    f.dot("iron", 4, (x + 1, y + 1), (x + 1, y), (x + 1, y - 1), (x + 2, y), (x + 2, y - 1), (x + 2, y - 2))
    f.dot("red", lit(p), (x + 1, y - 2))


# =================================================================================================
# TORSOS
# =================================================================================================
# Armour chest, 9 wide 7 tall: 0-5 plate, a-e glow, f-j trim. A winged seal and a power cable.
CHEST = [
    "233444545",
    "2ghiiiihg",
    "12ghiig34",
    "122ghg334",
    "1bcdcddb3",
    "fgghihhgg",
    "122333443",
]
CHEST_CORE = [
    "233444545",
    "12gghhg44",
    "12gdedg34",
    "12gcdcg34",
    "122ggg334",
    "fghhihhgg",
    "122333443",
]
CHEST, CHEST_CORE = grow(CHEST, (4, 7), (1, 6)), grow(CHEST_CORE, (4, 7), (4, 6))
# Soft chests, 6 wide 6 tall: a-e cloth, f-j straps and belt; or bare skin crossed by a harness.
TUNIC = ["bcddee", "abhdde", "abchdc", "abcchc", "fghhig", "abbccb"]
COAT = ["bchidd", "bcghdd", "abghdc", "abghdc", "ffgihg", "abghcb"]
HARNESS = ["cdihde", "bchhdd", "bcdhhd", "bhhcdc", "fghhig", "123321"]
# Robe chest, 6 wide 6 tall: a-e cloth, f-j trim.
ROBE = ["bcddcc", "abhidc", "abhhdc", "abghdc", "ffhhgg", "abbccb"]


def seal(x, y, ph=0.0):
    """A blob of wax and a strip of vows, fluttering."""
    def fn(f, dx, dy, p):
        f.dot("red", 3, (x + dx, y + dy), (x + 1 + dx, y + dy)); f.dot("red", 2, (x + dx, y + 1 + dy)); f.dot("red", 4, (x + 1 + dx, y + 1 + dy))
        for i in range(4):
            w = wave(p, 1.0, ph + i * 0.2) if i > 1 else 0
            f.dot("bone", 4 - (i % 2), (x + dx + w, y + 2 + i + dy))
            f.dot("bone", 3 - (i % 2), (x + 1 + dx + w, y + 2 + i + dy))
    return fn


# =================================================================================================
# PAULDRONS
# =================================================================================================

def pads(a, trim, mark=None, spikes=None, big=False):
    """Great shoulder plates: the near one over the arm, a slice of the far one behind the neck."""
    near = grow([
        "  344  ",
        " 344555",
        "3344555",
        "2334454",
        "ghhiihh",
        " 12233 ",
    ], (2, 4), (1, 3))

    def fn(f, dx, dy, p, far):
        g = 1 if big else 0
        if far:
            f.g(18 + dx, 11 + dy, ["  344", " 3344", "33445", "23344", "gghii", " 123 "], a, "steel", trim, rim=True)
            return
        x, y = 2 + dx, 10 + dy
        f.g(x, y, near, a, "steel", trim, rim=True)
        if mark == "star":
            f.g(x + 2, y + 1, [" i ", "hij", " h "], "steel", "steel", "gold")
        elif mark == "cross":
            f.g(x + 2, y + 1, [" b ", "bcb", " b "], "steel", "red")
        elif mark == "bar":
            f.g(x + 2, y + 2, ["h h"], "steel", "steel", trim)
        elif mark:
            f.dot(mark, lit(p), (x + 3, y + 2), (x + 4, y + 2)); f.dot(mark, 3, (x + 3, y + 3), (x + 4, y + 3))
        if spikes:
            f.g(x, y - 2, [" 4  4  4", " 34 34 3"], spikes)
    return fn


# =================================================================================================
# BACKS: reactors, tanks, wings, machine arms, banners
# =================================================================================================

def reactor(a, glow, x=1, y=5):
    """The pack that powers the plate: two exhausts and a lit core."""
    def fn(f, dx, dy, p):
        f.g(x + dx, y + dy, [
            "34  34 ",
            "233 233",
            "3444445",
            "33bcb45",
            "23cdc44",
            "23bcb34",
            "1233334",
            " 122223",
        ], a, glow, rim=False)
        f.dot(glow, lit(p), (x + 3 + dx, y + 4 + dy))
        f.dot(glow, 3 if lit(p) == 5 else 2, (x + dx, y - 1 + dy), (x + 4 + dx, y - 1 + dy))
    return fn


def seraph(f, dx, dy, p):
    """Mechanical wings: three blades of light on a gold frame."""
    up = math.sin(2 * math.pi * p.t) * 1.6
    for i, (n, a) in enumerate(((12, -0.62), (11, -0.24), (8, 0.16))):
        for j in range(n):
            x = 6 + dx - j * math.cos(a)
            y = 11 + dy + i * 1.5 + j * math.sin(a) - (up * j / n if j > 3 else 0) - j * j * 0.012
            ramp = "gold" if j < 4 else "ice"
            f.dot(ramp, 4 if j < n - 3 else 5, (round(x), round(y)))
            f.dot(ramp, 3, (round(x), round(y) + 1))
    f.g(3 + dx, 10 + dy, ["ghi", "hij", "ghh"], "steel", "steel", "gold")


def servo(ramp, tool, x=5, y=9, reach=1.0, claw=True):
    """A machine arm over the shoulder: two joints and a tool that works while its owner moves."""
    def fn(f, dx, dy, p):
        s = math.sin(2 * math.pi * p.t)
        a = (x + dx, y + dy)
        b = (x - 4 + dx, y - 7 + dy + s * 0.8)
        c = (x + 2 * reach + dx + s, y - 11 + dy)
        f.limb([a, b], "iron", 2, 1); f.limb([b, c], "iron", 2, 0)
        f.dot("gold", 4, (round(b[0]), round(b[1])))
        cx, cy = round(c[0]), round(c[1])
        if claw:
            o = 0 if s > 0 else 1
            f.g(cx + 1, cy - 1 - o, ["344", "  3"], "steel"); f.g(cx + 1, cy + 1 + o, ["  2", "233"], "steel")
        if tool:
            f.dot(tool, 5, (cx + 3, cy)); f.dot(tool, 3, (cx + 4, cy))
    return fn


def banner(ramp, x=3, y=-9, mark="gold"):
    """A war standard on the back, cloth rippling."""
    def fn(f, dx, dy, p):
        f.dot("iron", 4, *[(x + dx, i + dy) for i in range(y, 12)])
        f.dot("gold", 4, (x - 1 + dx, y + dy), (x + dx, y - 1 + dy), (x + 1 + dx, y + dy))
        for j in range(9):
            w = wave(p, 1.2, j * 0.12) if j > 3 else 0
            for i in range(6):
                if j == 8 and i % 2:
                    continue
                f.dot(ramp, (4, 3, 3, 2, 3, 2)[i] - (j % 4 == 3), (x - 1 - i + dx + (w if i > 2 else 0), y + 1 + j + dy))
        f.g(x - 5 + dx, y + 3 + dy, ["hih", " h ", " h "], "steel", "steel", mark)
    return fn


def cape(ramp, x, y, w, h, edge=None):
    def fn(f, dx, dy, p):
        for j in range(h):
            k = j / (h - 1.0)
            sway = math.sin(2 * math.pi * p.t + j * 0.55) * k * 1.6 + (p.d[0] > 0) * k * -2.5
            x0, x1 = round(x + dx - k * w * 0.75 + sway), round(x + dx + w * 0.5)
            for i in range(x0, x1 + 1):
                u = (i - x0) / max(1.0, x1 - x0)
                if j == h - 1 and i % 3 == 0:
                    continue
                f.put(i, y + dy + j, edge if edge and j >= h - 2 else ramp, 3 if u < 0.25 else 2 if (i + j // 3) % 3 else 1)
    return fn


def both(*fns):
    def fn(f, dx, dy, p):
        for q in fns:
            q(f, dx, dy, p)
    return fn


def robe(ramp, trim="gold", n=6):
    """A coat to the ground, split and weighted, swinging with the stride; iron boots under it."""
    def fn(f, dx, dy, p, feet):
        s = (feet[0][0] - feet[1][0]) / 6.0
        for x0, dark in ((feet[1][0], 1), (feet[0][0], 0)):
            f.g(round(x0), 17, ["233", "1234"], "iron")
        for y in range(13 + dy, 18):
            k = (y - 13 - dy) / 5.0
            a, b = round(6 + dx - k * (1.8 + max(0, -s))), round(11 + dx + k * (1.2 + max(0, s) * 1.2))
            for x in range(a, b + 1):
                u = (x - a) / max(1, b - a)
                step = 1 if u < 0.2 else 2 if u < 0.5 else 3 if u < 0.85 else 4
                if round(u * 6 + s * 2) in (2, 5) and y > 14:
                    step -= 1
                if y == 17 and x % 4 == 0:
                    continue
                f.put(x, y, trim if y == 17 or 0.45 < u < 0.58 else ramp, max(1, step))
    return fn


# =================================================================================================
# SHIELDS AND WEAPONS
# =================================================================================================

def forcefield(ramp, frame, x, y, h=12):
    """A tall shield of light in an iron frame, scan lines crawling down it."""
    def fn(f, dx, dy, p):
        k = 1 if p.d[0] >= 1 else 0
        X, Y = x + dx + k, y + dy
        c = {}
        for j in range(h):
            w = 6 if 1 < j < h - 2 else 5 if j in (1, h - 2) else 3
            for i in range(w):
                on = (j + int(p.t * 8)) % 4 == 0
                c[X + i + (6 - w) // 2, Y + j] = (ramp, 5 if i == w - 1 else 4 if on else 2 + (i + j) % 2)
        f.paint(c)
        f.g(X - 1, Y + h // 2 - 2, ["344", "3hi", "3hh", "233"], frame, "steel", "gold", rim=True)
        f.dot(frame, 4, (X + 2, Y - 1), (X + 3, Y - 1)); f.dot(frame, 2, (X + 2, Y + h), (X + 3, Y + h))
    return fn


def buckler(ramp, frame, x, y):
    def fn(f, dx, dy, p):
        k = 1 if p.d[0] >= 1 else 0
        f.g(x + dx + k, y + dy, ["  44  ", " 3de4 ", "3cdee4", "3bhid4", "3bghd3", "2bccd3", " 2bc2 ", "  22  "], frame, ramp, "gold", rim=True)
    return fn


def chain(body, rows_n=4, long=15, two=False):
    """A chain blade: teeth march along the edge, frame by frame."""
    out = []
    grip = "pqrrq" if not two else "pqrrqrrq"
    for t in range(3):
        teeth = "".join("5" if (i - t) % 3 == 0 else "." for i in range(long - 1))
        pad = "." * (len(grip) + 1)
        out.append(Tool([
            pad + "h" + teeth,
            grip + "ghcddeddeddedd"[:long - 1].ljust(long - 1, "d") + "45",
            grip.replace("r", "q") + "fgbc1c1c1c1c1c"[:long - 1].ljust(long - 1, "c") + "345",
            pad + "gabbcbbcbbcbbc"[:long - 1].ljust(long - 1, "b") + "3.",
            pad + "f" + teeth,
        ], ["steel", body, "gold", "steel", "leather"], (2 if not two else 3, 2)))
    return out


POWERSWORD = Tool([
    "   i.............",
    "   hbccddddddddd..",
    "pqrhWeeeeeeeeeeeed",
    "ppqhWeeeeeeeeeeeed",
    "   gabbccccccccc..",
    "   g.............",
], ["steel", "cyan", "gold", "steel", "leather"], (1, 2.5))
CHAINAXE = [Tool([
    "...........5" + ("4.4." if t else ".4.4"),
    "..........344bcd" + ("5" if t else "."),
    "..........34bcdd" + ("." if t else "5"),
    "qrrsrrrsrrghbcde" + ("5" if t else "."),
    "pqqrqqqrqqfgabcd" + ("." if t else "5"),
    "..........23abcc" + ("5" if t else "."),
    "..........123abb" + ("." if t else "5"),
    "...........2" + (".3.3" if t else "3.3."),
], ["steel", "red", "gold", "steel", "leather"], (3, 3.5)) for t in (0, 1)]
STARBLADE = Tool([
    "    i.....................",
    "    hj.bccccccccccccc.....",
    "qrsrhijdddddddddddddddd...",
    "qrsrhiWeeeeeeeeeeeeeeeeeed",
    "pqrqghWeeeeeeeeeeeeeeeeeed",
    "pqrqghicccccccccccccccc...",
    "    gh.abbbbbbbbbbbbb.....",
    "    f.....................",
], ["steel", "blue", "gold", "steel", "leather"], (2, 3.5))
FORGEHAMMER = Tool([
    "..........34444h",
    "..........3445hi",
    "qrrsrrrsrr234dej",
    "qrrsrrrsrr233dej",
    "pqqrqqqrqq223cdi",
    "..........1222gh",
    "..........11122g",
], ["iron", "fire", "gold", "steel", "leather"], (3, 3))
FLAMELANCE = Tool([
    "............e...",
    "............de..",
    "...ghi.....34hi.",
    "g4445444h4444ghi",
    "f2223222g2222fgh",
    ".1lm..kl...12fg.",
    "..kl..kl........",
], ["iron", "fire", "gold", "wood"], (3, 4), tip=(15.5, 3.5))
TWINLANCE = Tool([
    ".............e.hh.",
    "....hi......34ghii",
    "gg45445h444444fg..",
    "gh23222g222222fg..",
    "fg45445h444444fghh",
    "..lm..kl....12.fgg",
    "..kl..kl..........",
], ["iron", "fire", "gold", "wood"], (3, 4), tip=(17, 3))
FROSTLANCE = Tool([
    ".............d..",
    "...ghi.....34.de",
    "g4445444h444cde.",
    "f2223222g222bcde",
    ".1lm..kl...12.cd",
    "..kl..kl.....c..",
], ["steel", "ice", "gold", "wood"], (3, 3), tip=(15.5, 2.5))
FURNACEFIST = Tool([
    "..3444....",
    ".3445544h.",
    "g344555hij",
    "g33445hijj",
    "f2334444hi",
    ".12233344.",
    "..11222...",
], ["steel", "steel", "fire"], (2, 3), tip=(10, 3))
BOLTCARBINE = Tool([
    ".....34g.......",
    "..3444444443...",
    "r334444555444h5",
    "q2333bcb333334g",
    "p.122.33.2222..",
    "...12.34.......",
    "......23.......",
], ["iron", "red", "gold", "steel", "leather"], (4, 4), tip=(15, 2.8))
PLASMAGUN = Tool([
    ".....g.g.g.....",
    "..344deedeed3..",
    "r3344cddcddc445",
    "q2333bccbccb34e",
    "p.1222333322333",
    "...12..11......",
    "...11..........",
], ["steel", "cyan", "gold", "steel", "leather"], (4, 4), tip=(15, 2.8))
COILCANNON = Tool([
    "....34.dd.dd.dd...",
    "..3444deedeedee4..",
    "r33444cddcddcdd455",
    "q23333bccbccbcc34e",
    "p1222233333333334e",
    "..12..23.2222222..",
    "..11..12..........",
], ["iron", "cyan", "gold", "steel", "leather"], (4, 4), tip=(18, 3))
ARCGAUNTLET = Tool([
    "...344.34.e",
    ".3344544.d.",
    "g3dce444dee",
    "g2bcd333ced",
    ".1222233.d.",
    "...122.23.e",
], ["steel", "cyan", "gold"], (2, 2.5), tip=(11, 2.5))
FUSIONTORCH = Tool([
    "...34h....",
    ".3344445..",
    "g34bcb4445",
    "g23cdc333j",
    "f12222222i",
    "..12..11..",
], ["iron", "orange", "gold"], (2, 3), tip=(10, 3))
VOIDPISTOL = Tool([
    "...344....",
    ".33dee4444",
    "g34cde555e",
    "g23bcd334d",
    "r12233222.",
    "q.1.......",
], ["white", "cyan", "steel", "steel", "iron"], (1, 4), tip=(10, 2.2))
RIFTGUN = Tool([
    "....d..d..d..",
    "..34ed.ed.ede",
    ".344dedcedcee",
    "g344cde4de4de",
    "g233bccbccbd.",
    "r1222.ab.ab..",
    "q............",
], ["dusk", "purple", "purple", "steel", "iron"], (1, 5), tip=(13, 2.6))
HANDCANNON = Tool([
    "...3444444",
    "gh344555544",
    "gi33444433#",
    "rs2333222#.",
    "qr12.......",
    "q..........",
], ["iron", "red", "gold", "steel", "leather"], (1, 3), tip=(11, 1.8))
SPYGLASS = Tool([
    "..........444h.",
    "h33344444h333gd",
    "g22233333g222gc",
    "..........222g.",
], ["leather", "cyan", "gold"], (4, 2), tip=(14, 1.5))
BEAMRIFLE = Tool([
    "....ghhij........",
    "....g.g..........",
    "r3344444433333...",
    "q23334cde333344de",
    "p.122.bcd2222233.",
    "...12............",
], ["iron", "red", "gold", "steel", "leather"], (4, 4), tip=(17, 3))
MINDSTAFF = Tool([
    "............gh..e...",
    ".............hhcde..",
    "qrrsrrrsrrrsrg.cdeed",
    "qrrsrrrsrrrsrh.cdeee",
    "pqqrqqqrqqqrqg.bcded",
    ".............ghbcd..",
    "............fg..c...",
], ["steel", "purple", "gold", "steel", "wood"], (6, 3), tip=(18, 3))
CRYOSTAFF = Tool([
    ".............4..e...",
    "..............4dde..",
    "qrrsrrrsrrrsr3cdeeed",
    "pqqrqqqrqqqrq3bcdeed",
    "..............2ccd..",
    ".............2..b...",
], ["steel", "ice", "gold", "steel", "iron"], (6, 2.5), tip=(18, 2.5))
BREWRAM = Tool([
    "............3444",
    "............ghij",
    "qrrsrrsrrs33hijj",
    "pqqrqqrqqr22ghii",
    "............fghh",
    "............1222",
], ["iron", "iron", "gold", "steel", "iron"], (3, 2.5), tip=(15, 2.5))


# --- held items ----------------------------------------------------------------------------------
def item(rows, ramps, dx, dy, spark=None):
    def fn(f, h, p):
        X, Y = round(h[0]) + dx, round(h[1]) + dy
        f.g(X, Y, rows, *ramps, rim=True)
        if spark:
            f.dot(spark[2], lit(p), (X + spark[0], Y + spark[1]))
    return fn


VIAL = item([" 34 ", " 33 ", "3cd4", "3de4", "3cd3", " 22 "], ["steel", "leaf"], 0, -5, (2, 3, "leaf"))
def launcher(glow, metal="iron", band="gold"):
    """A shoulder of a gun: a fat drum of shells and a mouth wide enough to put a fist in."""
    return Tool([
        "....3444.......",
        "...34ed45..3445",
        "r334bdcd4444hc5",
        "q2333cb33333gd4",
        "p.1222222222fb3",
        "..12.33.....112",
        "..11..2........",
    ], [metal, glow, band, "steel", "leather"], (4, 4), tip=(15, 3))


# --- the light bow: limbs, string and arrow of energy on a metal grip -----------------------------
def lightbow(glow, metal="steel"):
    def fn(f, dx, dy, p):
        b = p.kw.get("bow")
        if not b:
            return
        bx, by, a, pull, arrow, size = b
        ca, sa = math.cos(a), math.sin(a)
        put = lambda u, v: (round(bx + u * ca - v * sa), round(by + u * sa + v * ca))
        bend = 1.0 + max(0.0, pull) * 1.7
        cells, ends = {}, []
        for i in range(-size * 4, size * 4 + 1):
            v = i / 4.0
            u = 1.6 - bend * (v / size) ** 2 * 1.9
            in_grip = abs(v) < size * 0.42
            cells[put(u, v)] = (metal, 4 if v < 0 else 3) if in_grip else (glow, 5 if abs(v) > size * 0.8 else 4)
            if abs(v) < size * 0.72:
                cells[put(u + 0.9, v)] = (metal, 5 if v < 0 else 2) if in_grip else (glow, 3)
            if abs(i) == size * 4:
                ends.append(put(u, v))
        nock = put(-1.0 - 5.0 * pull, 0)
        for e in ends:
            n = max(abs(e[0] - nock[0]), abs(e[1] - nock[1]), 1)
            for i in range(n + 1):
                q = (round(nock[0] + (e[0] - nock[0]) * i / n), round(nock[1] + (e[1] - nock[1]) * i / n))
                cells.setdefault(q, (glow, 4))
        f.paint(cells, rim=False)
        if arrow:
            for i in range(21):
                q = put(-1.0 - 5.0 * pull + i / 2.0, 0)
                f.put(q[0], q[1], glow, 5)
            for v in (-1, 1):
                f.put(*put(7.4 - 5.0 * pull, v), glow, 4)
    return fn


# =================================================================================================
def heal(h):
    """The far palm held out, pouring light, while the kit hums."""
    P = lambda x, y: (x * h.geo["map"][0] + h.geo["map"][1], y * h.geo["map"][2] + h.geo["map"][3])
    st = lambda **k: h.draw(Pose(**k))

    def carry(k, bob):
        s = math.sin(2 * math.pi * k)
        return Pose(d=(0, bob), hand=P(9 + s, 12.5 + bob), hand2=P(13 - s * 1.5, 12 + bob))
    a, b = h.geo["stand"]
    A = {"idle": [st(hand=P(9, 13), hand2=P(13, 12)), st(d=(0, 1), hand=P(9, 14), hand2=P(13, 13), t=0.5)],
         "walk": h.walk(carry),
         "loop": [st(d=(1, y), feet=((a - 1, 0), (b + 1, 0)), hand=P(11, 11 + y), hand2=P(16.5, 8 + y - (i == 1)), t=i / 4.0) for i, y in enumerate((0, 0, 1, 1))]}
    return A, P(18, 8.5), {}


def register(kind, h, made, **meta):
    _reg(kind, h, made(h) if callable(made) else made, **meta)


def watch(h):
    """A glass at his eye, whatever else he does: both hands on it, and it goes slowly from one end of the land to the other."""
    def at(deg, bob=0, t=0.0):
        hand = (13 + (deg < -6), 5 + bob)
        a = math.radians(deg)
        return Pose(d=(0, bob), hand=hand, hand2=(hand[0] + 4 * math.cos(a), hand[1] + 4 * math.sin(a) + 1), deg=deg, t=t)
    A = {"idle": [h.draw(at(deg, bob, i / 8)) for i, (deg, bob) in enumerate(((0, 0), (0, 0), (0, 1), (-6, 1), (-12, 0), (-12, 0), (-6, 1), (0, 1)))],
         "walk": h.walk(lambda k, bob: at(0, bob))}
    return A, h.tip_at(at(0)), {}


def lower(fn, dx=0, dy=2):
    """A back or front written for a smaller body, set on the big one."""
    return fn and (lambda f, x, y, p: fn(f, x + dx, y + dy, p))


def armor(plate, trim, glow, head, tool=None, chest=CHEST, back=None, mark=None, spikes=None, leg=None, glove=None, front=None, carry=None, sleeve=None, cell=68):
    """Heavy infantry."""
    return Human(HEAVY, chest, [plate, glow, trim], sleeve or "iron", head, leg=leg or plate, boot=plate, glove=glove or "iron", tool=tool, front=front, carry=carry,
                 back=lower(back or reactor(plate, glow)), pads=pads(plate, trim, mark, spikes), knee=trim, cell=cell)


def adept(cloth, trim, head, tool=None, back=None, front=None, carry=None, glove="iron", cell=52, chest=ROBE, sleeve=None):
    return Human(SMALL, chest, ["iron", cloth, trim], sleeve or cloth, head, glove=glove, tool=tool, back=back, front=front, carry=carry, robe=robe(cloth, trim), cell=cell)


def soldier(cloth, trim, head, tool=None, chest=TUNIC, leg="leather", sleeve=None, glove="skin", cell=52, **k):
    """A light body: a cloth tunic or a bare chest, soft boots, bare hands."""
    return Human(SMALL, chest, ["iron", cloth, trim], sleeve or cloth, head, leg=leg, boot="leather", glove=glove, tool=tool, cell=cell, **k)


def satchel(cloth, mark=None, x=1, y=8):
    """A soft pack with a rolled blanket on it."""
    def fn(f, dx, dy, p):
        f.g(x + dx, y - 2 + dy, [" bcde ", "abccdd"], "iron", "bone")
        f.g(x + dx, y + dy, ["bccdd ", "bcccdd", "abhhcd", "abbccd", " abbc "], "iron", cloth, "gold")
        if mark:
            f.g(x + 1 + dx, y + 1 + dy, [" b ", "bcb", " b "], "iron", mark)
    return fn


# =================================================================================================
# FLAME TROOPERS: a quilted coat to the knee under a leather apron, a bare face, a tank and a hose.
# =================================================================================================
QUILT = dict(map=(1.0, 3.0, 1.0, 1.0), n=22, foot=20, body=(6, 9), neck=(4, 1), hip=(8, 11), hip_y=16, near=(7, 10), far=(12, 10), leg=2, step=3.4, stand=(7, 11), arm=2)
# a-e coat, f-j apron, k-o collar and hem.
QUILTED = [
    " lmmnno ",
    " cdhdeh ",
    " bchhih ",
    " dbghhi ",
    " cdghhh ",
    " 34454j4",
    "bcdghhic",
    "cbdfghhd",
    "klmfgglm",
]


def drum_tank(a, band="gold"):
    """One fat fuel drum on a pack frame, a gauge on its side."""
    def fn(f, dx, dy, p):
        f.g(-2 + dx, 5 + dy, [
            "  3445  ",
            "   34   ",
            " bcddee ",
            "abcdddee",
            "hhiijjih",
            "abc00dde",
            "abc05cde",
            "abc00cdd",
            "gghiiihg",
            "abbccccd",
            " aabbcc ",
            "   23   ",
        ], "iron", a, band, rim=True)
    return fn


def twin_tank(a, glow="fire", band="gold"):
    """Two tall bottles, one before the other, each with a slit where the fire inside shows."""
    def fn(f, dx, dy, p):
        for x, y in ((2, 3), (-2, 5)):
            f.g(x + dx, y + dy, [
                " hi  ",
                " 344 ",
                "23445",
                "ghiij",
                "23b45",
                "23c44",
                "23d44",
                "23c34",
                "22b34",
                "ghiih",
                "12333",
                " 122 ",
            ], a, glow, band, rim=True)
            f.dot(glow, lit(p, 0.3 * x), (x + 2 + dx, y + 6 + dy))
    return fn


def frost_flask(f, dx, dy, p):
    """A round glass of cold light in a wooden frame, rimed on top."""
    f.g(-3 + dx, 4 + dy, [
        "  k  45  l",
        " kl  34  m",
        " l bcddeem",
        " lbcdeeedm",
        " kbcdeWedl",
        " kbccdeddl",
        " kabccdddl",
        " klabbccll",
        " klllmmmml",
        " k d  e  l",
        "   d     k",
    ], "steel", "cyan", "gold", "wood", rim=True)
    k = int(p.t * 8) % 4
    f.dot("cyan", 5, (2 + dx, 10 - k + dy)); f.dot("cyan", 5, (4 + dx, 8 + (k + 2) % 4 + dy))


def hose(ramp, a, lance):
    """From the tank's foot, under the elbow, to the lance's butt."""
    def fn(f, dx, dy, p):
        b = lance.turn((0, 3.5), p.hand, p.deg)
        a0 = (a[0] + dx, a[1] + dy)
        low = ((a0[0] + b[0]) / 2.0, max(a0[1], b[1]) + 4.5)
        cells = {}
        for i in range(41):
            t = i / 40.0
            x, y = [(1 - t) ** 2 * a0[q] + 2 * t * (1 - t) * low[q] + t * t * b[q] for q in (0, 1)]
            cells[round(x), round(y)] = (ramp, 5 if i // 4 % 2 else 3)
        f.paint(cells)
    return fn


def gauntlets(ramp, coat):
    """A flared leather cuff behind the near hand, and the sleeve's stitches."""
    def fn(f, dx, dy, p, far):
        if far:
            return
        ax, ay = p.hand[0] - 7 - dx, p.hand[1] - 10 - dy
        L = max(1.0, math.hypot(ax, ay))
        x, y = round(p.hand[0] - 1.8 * ax / L), round(p.hand[1] - 1.8 * ay / L)
        f.paint({(x, y): (ramp, 3), (x + 1, y): (ramp, 4), (x, y + 1): (ramp, 2), (x + 1, y + 1): (ramp, 3), (x + 1, y - 1): (ramp, 5)})
        for k, u in ((0.05, 1), (0.35, 0)):
            q = (round(7 + dx + ax * k), round(10 + dy + ay * k) + u)
            if f.px.get(q, ("",))[0] == coat:
                f.dot(coat, 2, q)
    return fn


# A smith's hat with a lens on its band; a burning crest; a hood with a roll of fur round the face.
BRIMHAT = (-1, -3, [
    "    bcdd    ",
    "   bccdde   ",
    "  abccddde  ",
    "  klmmqstmn ",
    "  abbcqrdde ",
    "aabbbccddddee",
], "iron", "leather", "skin", "gold", "fire")
CRESTED = (-1, -4, [
    "  d  d e  e ",
    "  cd cdde ee",
    " bbccddde e ",
    "c bccdddde  ",
    " cabccddee  ",
    " babccd     ",
    " b abc      ",
    "    b       ",
], "iron", "fire")
FURHOOD = (-1, -2, [
    "    abcdd   ",
    "  aabccddn  ",
    " aabbccdmnn ",
    "aabbccmn    ",
    "aabbcmn     ",
    "aabbclm     ",
    "aaabblm     ",
    " aabbclm    ",
    " aaabblmnn  ",
    "   aaabllm  ",
], "iron", "grey", "skin", "white")


def flamers():
    def scarf(cloth):
        def fn(f, x, y, p):
            f.g(x + 2, y + 7, ["bccddde", " abbccd"], "iron", cloth, rim=True)
            for i in range(6):
                w = round(math.sin(2 * math.pi * p.t * 2 + i) * 0.8)
                f.dot(cloth, 4 - min(2, i // 2), (x + 1 - i, y + 7 + w)); f.dot(cloth, 2, (x + 1 - i, y + 8 + w))
        return fn
    for kind, coat, apron, trim, head, back, tool, line, at in (
        ("flamer", "cloth", "wood", "bone", [face(), BRIMHAT, scarf("red")], drum_tank("red"), FLAMELANCE, "iron", (2, 16)),
        ("incinerator", "cloth_dark", "hair", "gold", [face(), CRESTED, beard("ginger")], twin_tank("iron"), TWINLANCE, "iron", (1, 16)),
        ("frostcaller", "grey", "navy", "bone", [face(), FURHOOD], frost_flask, FROSTLANCE, "cyan", (3, 14)),
    ):
        h = Human(QUILT, QUILTED, ["iron", coat, apron, trim], coat, patches(*head), leg="hair", boot="leather", glove="leather", tool=tool, back=back, front=hose(line, at, tool), pads=gauntlets("leather", coat), cell=60)
        register(kind, h, lambda h: stream(h, grip=(12, 11), fore=5))


def build():
    core.PACK.dress = core.HUMAN_DRESS
    scout = lambda cloth, trim, head, glow, **k: soldier(cloth, trim, head, leg=k.pop("leg", "iron" if cloth == "dusk" else "leather"), **k)
    hood = lambda cloth, eye, mask="iron": (0, -1, HOOD, mask, cloth, eye)

    # --- guard: chain sword and buckler; bulwark: storm shield and power sword; berserker: chain axe ---
    band = lambda ramp: (2, 2, ["bccdddd"], "iron", ramp)
    register("guard", soldier("cloth", "orange", patches(face(), hair("ginger", "wild"), band("orange")), chain("orange"), leg="cloth_dark", front=lambda f, dx, dy, p: buckler("cyan", "leather", 13, 7)(f, dx, dy, p), back=cape("cloth", 7, 8, 4, 8), cell=60),
             lambda h: swing(h, rest_deg=-58, at=(13, 12)))
    register("bulwark", armor("steel", "gold", "cyan", patches(helm("steel", "cyan", "gold", GREATHELM), crest("red", 3)), POWERSWORD, mark="star", front=forcefield("cyan", "steel", 21, 7, 18)),
             lambda h: swing(h, rest_deg=-60, at=(13.5, 12.5)))
    register("berserker", soldier("skin", "leather", patches(face(), beard("ginger"), (0, -1, SKULLHELM, "bone"), horns("bone")), CHAINAXE, chest=HARNESS, leg="red", back=cape("red", 7, 8, 6, 9, "bone"), cell=60),
             lambda h: swing(h, two=True, wide=15, rest_deg=-32, at=(10.5, 13)))

    # --- archer: rangers with bows of light ---
    cloak = lambda r: cape(r, 7, 8, 5, 9)
    register("archer", scout("cloth", "gold", patches(hood("cloth", "cyan")), "cyan", front=lightbow("cyan"), back=cloak("cloth")), lambda h: bow(h, 6))
    register("marksman", scout("dusk", "red", patches(hood("dusk", "red"), lens, antennae), "red", front=lightbow("red", "iron"), back=both(cape("dusk", 7, 8, 7, 10))), lambda h: bow(h, 8))
    register("skirmisher", scout("cloth_drab", "leather", patches(face(), hair("hair", "tail"), scarf_mask("red")), "orange", front=lightbow("orange"), back=satchel("leather", None, 1, 9)), lambda h: bow(h, 5))

    flamers()

    # --- medic: white plate, a hand that pours light ---
    cross_cap = (1, -1, ["    344  ", "  3344455", " 23344455", " 2334bb45", "     b   "], "white", "red")
    register("medic", adept("white", "red", patches(face(), hair("ginger", "mop"), cross_cap), back=satchel("red", "white", 0, 8), glove="skin"), heal)
    register("angel", adept("white", "gold", patches(face(), hair("gold", "tail"), veil("white")), back=lambda f, dx, dy, p: (seraph(f, dx - 1, dy - 2, p), halo()(f, dx, dy, p, 3 + dx, 0 + dy)), glove="skin", cell=60), heal)
    register("combat_medic", soldier("cloth", "leather", patches(face(), hair("hair", "crop"), cap("red", "gold")), BOLTCARBINE, leg="cloth_dark", back=satchel("white", "red", 0, 8)), lambda h: gun(h, grip=(11, 11), fore=6))

    # --- sapper: siege plate and shell launchers ---
    shell = lambda h: gun(h, kick=3, fore=7, grip=(11, 11))
    register("sapper", armor("steel", "gold", "orange", patches(helm("steel", "orange", "gold")), launcher("orange"), chest=CHEST_CORE, mark="bar",
                             back=lambda f, dx, dy, p: f.g(0 + dx, 5 + dy, [" 344 34 ", "3bdb3445", "3ded3bdb", "2bcb3ded", " 1222bcb", "3bdb3223", "3ded344 ", "2bcb23  ", " 122    "], "iron", "orange")), shell)
    register("grenadier", armor("white", "steel", "cyan", patches(helm("steel", "cyan", "gold")), launcher("cyan", "steel"), mark="star",
                                back=both(reactor("steel", "cyan"), lambda f, dx, dy, p: f.g(-1 + dx, -2 + dy, ["34444 ", "344445", "ghhiih", "233444", "223334", "  233 "], "iron", "steel", "gold"))), shell)
    register("demolisher", armor("iron", "orange", "fire", patches(helm("iron", "fire", "gold", GREATHELM), mohawk("orange")), launcher("fire"), mark="star", spikes="iron",
                                 back=lambda f, dx, dy, p: (f.g(-3 + dx, 1 + dy, ["  3444  ", " 344555 ", "33445554", "ghighigh", "3bcddcc4", "3bbccbc4", "ghighigh", "23333444", " 122333 ", "  1222  "], "iron", "red", "gold"),
                                                            f.dot("fire", lit(p), (0 + dx, 0 + dy), (1 + dx, 0 + dy)))), shell)

    # --- chemist: plague-masked alchemists ---
    tanks = lambda g: lambda f, dx, dy, p: (f.g(1 + dx, 5 + dy, [" 34 ", "3445", "3cd4", "3de4", "3dd4", "3cd3", "2bc3", " 22 "], "steel", g), f.dot(g, 5, (3 + dx, 11 - int(p.t * 4) % 4 + dy)))
    beak = lambda cloth, eye, m="bone": (0, -1, MASK_BEAK, m, cloth, eye)
    register("chemist", adept("cloth", "bone", patches(beak("cloth_dark", "leaf")), carry=VIAL, back=tanks("leaf")), throw)
    register("brewer", adept("cloth_drab", "gold", patches(beak("cloth_drab", "gold", "iron"), (1, -3, ["   ghih ", "  ghhiih", "   3443 "], "iron", "iron", "gold")), BREWRAM,
                             back=lambda f, dx, dy, p: (f.g(-2 + dx, 2 + dy, ["  3443  ", " 344445 ", "3ghiijh4", "3ghiijh4", "3fghiih4", "3fghhih3", "2ffghhg3", " 122233 ", "  1222  "], "iron", "iron", "gold"),
                                                        f.dot("gold", 5, (1 + dx, 8 - int(p.t * 4) % 4 + dy), (3 + dx, 7 - (int(p.t * 4) + 2) % 4 + dy)))), lambda h: swing(h, two=True, rest_deg=-40, at=(11.5, 12)))
    register("herbalist", adept("cloth", "cyan", patches(hood("navy", "cyan", "steel"), (1, -4, ["   4  5 ", "  34 45 ", "  3445  ", "   33   "], "ice")), CRYOSTAFF, back=tanks("ice")),
             lambda h: cast(h, hand=(15, 11), thrust=(16, 9)))

    # --- welder: forge adepts with machine arms ---
    register("welder", adept("cloth_dark", "gold", patches(hood("cloth_dark", "fire")), FUSIONTORCH, back=servo("iron", "fire", 6, 9)), lambda h: gun(h, kick=1, fore=5, grip=(12, 11)))
    register("forgemaster", adept("cloth_drab", "gold", patches(hood("cloth_drab", "fire"), (0, -3, ["   g h i ", "  fghhhij", "   ghhii "], "iron", "iron", "gold")), FORGEHAMMER, back=both(servo("iron", "fire", 5, 8, 1.4), servo("iron", None, 3, 10, 0.2)), sleeve="skin", glove="leather", cell=64),
             lambda h: swing(h, two=True, rest_deg=-34, at=(10.5, 13)))
    register("strongarm", armor("steel", "orange", "fire", patches(helm("steel", "fire", "orange", GREATHELM)), FURNACEFIST, chest=CHEST_CORE, mark="fire", back=reactor("iron", "fire")),
             lambda h: stream(h, one=True, grip=(14, 11)))

    # --- mechanic: storm engineers ---
    register("mechanic", soldier("cloth", "gold", patches(face(), hair("gold", "crop"), headset("cyan")), ARCGAUNTLET, leg="cloth", back=both(servo("steel", "cyan", 4, 8), satchel("leather", None, 1, 9)), cell=60),
             lambda h: gun(h, one=True, kick=1, grip=(13, 11)))

    def codex(f, dx, dy, p):
        # A pane of light over the open palm, its script scrolling.
        X, Y, k = 14 + dx, 3 + dy, int(p.t * 4) % 3
        c = {}
        for j in range(8):
            for i in range(6):
                edge = i in (0, 5) or j in (0, 7)
                if edge and (i in (0, 5)) and (j in (0, 7)):
                    continue
                c[X + i, Y + j] = ("cyan", 4 if edge else 5 if (j + k) % 3 == 0 and i < 4 - (j % 2) else 1)
        f.paint(c)
    register("technician", adept("cloth_dark", "cyan", patches(hood("cloth_dark", "cyan", "steel"), antennae), back=both(servo("iron", "cyan", 6, 8), servo("iron", "cyan", 4, 11, 0.0)), front=codex),
             lambda h: cast(h, hand=(11, 12), thrust=(14, 9), lift=(13, 10)))
    register("lineman", soldier("cloth_drab", "gold", patches(face(), hair("hair", "crop"), hardhat("mech_pale", "cyan")), COILCANNON, leg="navy",
                              back=lambda f, dx, dy, p: f.g(0 + dx, 5 + dy, ["1 dd 1", "bcddcb", "accdca", "bcddcb", "accdca", "bcddcb", " 1111 "], "leather", "cyan"), cell=60),
             lambda h: gun(h, kick=3, fore=8, grip=(11, 11)))

    # --- astronaut: void troopers ---
    register("astronaut", soldier("white", "orange", patches((0, 0, VOIDHELM, "white", "cyan")), VOIDPISTOL, leg="white", glove="orange", back=satchel("white", None, 1, 8)), lambda h: gun(h, one=True, kick=1, grip=(13, 11)))

    def shards(f, dx, dy, p):
        for i in range(3):
            a = 2 * math.pi * (p.t + i / 3.0)
            x, y = round(15 + dx + 3.4 * math.cos(a)), round(5 + dy + 2.4 * math.sin(a))
            f.g(x - 1, y - 2, [" d ", "cde", "bcd", " b "], "steel", "pink", rim=True)
    register("lightsmith", adept("white", "pink", patches((0, 0, VOIDHELM, "white", "pink")), front=shards, back=lambda f, dx, dy, p: halo("pink", 5.5)(f, dx, dy, p, 3 + dx, 0 + dy), glove="white"),
             lambda h: cast(h, hand=(11, 12), thrust=(14, 9), lift=(12, 10)))

    def jets(f, dx, dy, p):
        f.g(-1 + dx, 5 + dy, [" 344 344", "34453445", "3dd43dd4", "2cc32cc3", "23332333", "122 122 ", "hij hij "], "dusk", "purple", "fire")
        k = int(p.t * 8) % 2
        f.g(-1 + dx, 12 + dy, [["gih ghi ", " h  gh  ", "     g  "], [" hi hij ", "gh   h  ", " g      "]][k], "steel", "steel", "fire")
    register("saucer", soldier("dusk", "purple", patches((0, 0, VOIDHELM, "dusk", "purple")), RIFTGUN, leg="dusk", glove="iron", back=lower(jets, 0, -1), cell=60), lambda h: gun(h, one=True, kick=2, grip=(12, 11)))

    # --- bombardier: officers of the guns ---
    register("bombardier", adept("cloth_drab", "gold", patches(face(), hair("grey", "crop"), cap("cloth_drab")), HANDCANNON, back=satchel("leather", None, 0, 8), glove="skin", chest=COAT, cell=56), lambda h: gun(h, one=True, kick=2, grip=(13, 11)))
    register("cadet", soldier("navy", "gold", patches(face(), hair("ginger", "crop"), cap("navy")), HANDCANNON, chest=COAT, leg="white", back=both(banner("red", 3, -8), cape("navy", 7, 8, 5, 8)), cell=64), lambda h: gun(h, one=True, kick=2, grip=(13, 11)))
    register("spotter", scout("dusk", "red", patches(hood("dusk", "red"), lens, antennae), "red", tool=SPYGLASS, back=cape("dusk", 7, 8, 7, 10)), watch)

    # --- heroes ---
    def orbs(f, dx, dy, p):
        # Two charged cells that circle him, sparks jumping to whoever is near.
        for i in range(2):
            a = 2 * math.pi * (p.t + i / 2.0)
            x, y = round(9 + dx + 10 * math.cos(a)), round(7 + dy + 4 * math.sin(a))
            f.g(x - 1, y - 2, ["hih", "ede", "cdd", "hgh"], "iron", "cyan", "gold", rim=True)
            f.dot("cyan", lit(p, i * 0.5), (x + 3, y - 2), (x + 4, y - 3)); f.dot("cyan", 4, (x - 2, y + 3))
    register("tinkerer", adept("white", "cyan", patches(face(), hair("grey", "wild"), moustache("grey")), back=satchel("leather", "cyan", 0, 8), front=orbs, glove="skin", chest=COAT, cell=60),
             lambda h: cast(h, hand=(11, 12), thrust=(14, 9), lift=(13, 9)))

    def third_eye(f, x, y, p):
        # Mind-light over the brow, and motes that hang round her head.
        f.dot("purple", lit(p), (x + 8, y + 2))
        for i in range(3):
            a = 2 * math.pi * (p.t + i / 3.0)
            f.dot("purple", 5 if i else 4, (round(x + 5 + 7 * math.cos(a)), round(y + 2 + 3 * math.sin(a))))
    register("night_agent", soldier("dusk", "purple", patches(face(), hair("gold", "tail"), (2, 2, ["bccdddde"], "iron", "dusk"), third_eye), BEAMRIFLE, leg="dusk", glove="dusk", cell=60),
             lambda h: gun(h, kick=2, fore=7, grip=(12, 11)))

    collar = (-3, -5, [
        "  4         ",
        " 34     4   ",
        "334    34   ",
        "g334  334   ",
        "gh33  33    ",
        " gh    ",
    ], "bone", "steel", "gold")

    def eyes(f, x, y, p):
        f.dot("purple", 3, (x + 9, y + 3 - wave(p)), (x + 10, y + 2 - wave(p)))
    psyker = Human(SMALL, ROBE, ["iron", "cloth_dark", "gold"], "cloth_dark", patches(collar, hood("cloth_dark", "purple", "bone"), eyes), glove="bone", tool=MINDSTAFF, robe=robe("cloth_dark", "gold"),
                   back=both(cape("purple", 7, 8, 8, 10, "gold"), lambda f, dx, dy, p: halo("purple", 7.0)(f, dx, dy, p, 4 + dx, -1 + dy)), cell=60)
    register("sage", psyker, lambda h: cast(h, hand=(15, 11), thrust=(17, 9)))

    great = (0, 0, [
        "    34h55   ",
        "   334h555  ",
        "  2334h4555 ",
        " 22334hi455 ",
        " 1233ghi445 ",
        " 2223AAhAAA5",
        " 1223AdheeeA",
        " 12233hhh344",
        "  12233h344 ",
        "  1122ghg33 ",
        "   11122233 ",
    ], "steel", "cyan", "gold")
    laurel = (-1, -1, ["  h  i   h i", " gh hi   hi ", "  gh h  hh  "], "steel", "steel", "gold")
    lordly = [
        "22334444555",
        "2ghhihiihhg",
        "2ghhddedhg4",
        "12ghcddhg44",
        "122ghchg344",
        "1bccdeddcb4",
        "ghhihiihhgg",
        "bcch2h2hcdc",
        "abch2h2hcdc",
    ]

    def lord_pads(f, dx, dy, p, far):
        if far:
            f.g(18 + dx, 10 + dy, ["  344", " 3445", "33445", "23344", "ghhii", " 122 "], "steel", "steel", "gold", rim=True)
            return
        f.g(3 + dx, 11 + dy, [
            "   3445  ",
            " 3344555 ",
            "233444555",
            "h2334455h",
            "hh23344hh",
            "ghhiiiihg",
            " g12223g ",
            "  1122   ",
        ], "steel", "steel", "gold", rim=True)
        seal(5, 17, 0.2)(f, dx, dy, p)
    back = both(cape("red", 10, 13, 9, 15, "gold"), lambda f, dx, dy, p: f.g(1 + dx, 6 + dy, [
        " 34   34  ", " 233  233 ", "344444455 ", "33hiih4445", "3hbccbh445", "3hcdech445", "3hbccbh344", "233hh33334", " 12222223 "], "steel", "cyan", "gold"), banner("red", 5, -9))
    champ = Human(GIANT, lordly, ["steel", "blue", "gold"], "iron", patches(great, laurel), leg="steel", boot="steel", glove="gold", tool=STARBLADE, back=back,
                  front=forcefield("blue", "gold", 23, 8, 17), pads=lord_pads, knee="gold", cell=88)
    register("warden", champ, lambda h: swing(h, rest_deg=-58, at=(13, 12.5)))


KINDS = ["guard", "bulwark", "berserker", "archer", "marksman", "skirmisher", "flamer", "incinerator", "frostcaller", "medic", "angel", "combat_medic",
         "sapper", "grenadier", "demolisher", "chemist", "brewer", "herbalist", "welder", "forgemaster", "strongarm", "mechanic", "technician", "lineman",
         "astronaut", "lightsmith", "saucer", "bombardier", "cadet", "spotter", "warden", "sage", "tinkerer", "night_agent"]
