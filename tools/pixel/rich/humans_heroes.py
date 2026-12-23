"""The Humans pack's second batch of heroes: the monk who pours oil, the diver on a cable, the nun with the bombs
and the man in the long coat. See docs/rich-style.md."""
import math
import core, fx
from core import Fig, Tool, PACK, RAMPS, INK, rnd
from rig import Human, Pose, SMALL, HEAVY, lunge, register
from icons import icon

RAMPS["hh_oil"] = ["#08070c", "#16141e", "#272433", "#443f58", "#7d7796", "#dcd6ec"]


def sway(t, ph=0.0):
    return math.sin(2 * math.pi * (t + ph))


def ease(a, b, k):
    return a + (b - a) * k


FLAMES = [
    ["   4  ", "  343 ", " 34543", " 35554", "345554", " 3454 "],
    ["  4   ", "  44  ", " 3454 ", "345543", "355553", " 3454 "],
    [" 4    ", " 34 4 ", " 34543", "345554", "345553", " 3454 "],
    ["    4 ", " 4 43 ", " 3454 ", " 35543", "345554", " 3453 "],
]


def flame(f, x, y, k, big=False):
    """A flame that stands upright whatever holds it; (x, y) is its root."""
    rows = FLAMES[k % 4]
    if big:
        rows = [r.replace("345", "3445").replace("355", "3555") if j > 2 else r for j, r in enumerate(rows[:3] + rows[2:])]
    f.g(round(x) - 2, round(y) - len(rows) + 1, rows, "fire")


# --- grease monk -----------------------------------------------------------------------------------
MONK = dict(SMALL, body=(4, 8), neck=(4, 0), hip=(6, 10), near=(5, 10), far=(11, 10), stand=(5, 10), step=2.8)
# a-e habit, f-j rope, k-o the apron, black with oil.
HABIT = [" bcddmno ", "bccdlmnno", "bccdlmnon", "bccdlmmnn", "fghihiiih", "abcdlmmnm"]
TONSURE = [
    "    bcdd    ",
    "   bcddee   ",
    "  gcddddde  ",
    "  ghdd#dd#  ",
    " fghhcddeed ",
    " lfghhgghh  ",
    "klmgghhihh  ",
    "kllmfghhg   ",
    " kllm fg    ",
]
BARREL = [
    "  3445   ",
    " 234455  ",
    "fghhiijih",
    "123444554",
    "122334445",
    "1223bc445",
    "122bcde45",
    "122bcde44",
    "1223dc334",
    "fgghhiihh",
    " 1223334 ",
    "  12223  ",
]
CENSER = Tool([
    "..............g4..",
    ".............33.4.",
    "qrrsrrrsrrrsg3bc..",
    "pqqrqqqrqqqrf2cb..",
    ".............22.3.",
    "..............f3..",
], ["iron", "fire", "gold", "steel", "wood"], (6, 2.5), tip=(17, 2.5))
JUG = ["  34  ", " ghhi ", " 2ab4 ", "2abcd4", "2abbe4", "2aabc3", " 1223 "]


def grease_monk():
    def barrel(f, dx, dy, p):
        x, y = -3 + dx, 4 + dy
        f.g(x, y, BARREL, "iron", "fire", "gold", rim=True)
        # the tap, and what it always leaks
        f.g(x - 2, y + 8, ["gh ", " hh"], "iron", "fire", "gold", rim=True)
        k = int(p.t * 8) % 4
        f.dot("hh_oil", 4, (x - 2, y + 10)); f.dot("hh_oil", 3, (x - 2, y + 11))
        if y + 11 + k < 18:
            f.dot("hh_oil", 4 if k % 2 else 3, (x - 2, y + 11 + k))

    def head(f, x, y, p):
        f.g(x - 1, y - 1, TONSURE, "iron", "skin", "ginger", "cloth_drab", rim=True)
        f.dot("hh_oil", 2, (x + 3, y + 1), (x + 4, y + 1))

    def skirt(f, dx, dy, p, feet):
        s = (feet[0][0] - feet[1][0]) / 6.0
        for (x0, up), dark in ((feet[1], 1), (feet[0], 0)):
            f.g(round(x0), 17 - min(1, up), ["cdd", "bcde"], "iron", "leather")
        for y in range(13 + dy, 17):
            k = (y - 13 - dy) / 4.0
            a, b = round(4 + dx - k * (1.2 + max(0, -s))), round(12 + dx + k * (0.6 + max(0, s)))
            for x in range(a, b + 1):
                u = (x - a) / max(1, b - a)
                step = 1 if u < 0.14 else 2 if u < 0.42 else 3 if u < 0.85 else 4
                if round(u * 7 + s * 2) in (2, 5) and y > 14:
                    step -= 1
                if y == 16 and x % 3 == 0:
                    f.put(x, y, "hh_oil", 2)
                else:
                    f.put(x, y, "hh_oil" if u > 0.52 and k < 0.75 else "cloth_drab", max(1, step))
    h = Human(MONK, HABIT, ["iron", "cloth_drab", "gold", "hh_oil"], "cloth_drab", head, glove="skin", tool=CENSER, back=barrel, robe=skirt, cell=60)

    def shot(p, k, fire=True, big=False):
        f = h.draw(p)
        if p.show and fire:
            x, y = CENSER.turn((15.5, 2.5), p.hand, p.deg)
            flame(f, x, y, k, big)
        return f

    def carry(k, bob):
        s = sway(k)
        return Pose(d=(0, bob), hand=(16 + s * 0.6, 14 + bob), hand2=None, deg=-72 + 4 * s)

    def walk():
        out = []
        for i in range(8):
            p = carry(i / 8.0, (0, 0, -1, -1, 0, 0, -1, -1)[i])
            p.feet, p.t = h.feet(i / 8.0), i / 8.0
            out.append(shot(p, i))
        return out
    st = lambda k, big=False, fire=True, **kw: shot(Pose(**kw), k, fire, big)

    def jug(k, d, hand, held=True, feet=None):
        """His far arm swings the jug; the staff stands planted in the near one."""
        p = Pose(d=d, hand=(3 + d[0], 14 + d[1]), hand2=hand, deg=-122, feet=feet, t=k / 6.0, behind=True)
        f = shot(p, k)
        if held:
            f.g(round(hand[0]) - 2, round(hand[1]) - 5, JUG, "iron", "hh_oil", "gold", rim=True)
        return f
    A = {
        "idle": [st(k, d=(0, b), hand=(16, 14 + b), deg=-73 + b, t=k / 4.0) for k, b in enumerate((0, 0, 1, 1))],
        "walk": walk(),
        "wind": [st(0, d=(-1, 0), hand=(14, 10), hand2=(12, 9), deg=-88, t=0.1, big=True), st(1, d=(-2, 0), hand=(6, 10), hand2=(10, 9), deg=-126, t=0.2, big=True)],
        "hit": [st(2, d=(1, 0), feet=lunge(MONK, 0.6), hand=(14, 8), hand2=(12, 10), deg=-48, t=0.5, big=True),
                st(3, d=(2, 0), feet=lunge(MONK, 1.0), hand=(15, 10), hand2=(13, 11), deg=-8, t=0.7),
                st(0, d=(2, 1), feet=lunge(MONK, 1.0), hand=(15, 11), hand2=(13, 12), deg=8, t=0.8)],
        "rest": [st(1, d=(1, 0), feet=lunge(MONK, 0.5), hand=(16, 12), deg=-35, t=0.9), st(2, hand=(17, 13), deg=-62, t=1.0)],
        "s_idle": [st(k, d=(0, b), hand=(16, 14 + b), deg=-73 + b, t=k / 4.0) for k, b in enumerate((0, 0, 1, 1))],
        "s_wind": [jug(0, (-1, 0), (9, 14)), jug(1, (-2, 0), (3, 9)), jug(2, (-1, -1), (7, 2)), jug(3, (1, -1), (15, 3), feet=lunge(MONK, 0.6)),
                   jug(0, (2, 0), (19, 8), False, lunge(MONK, 1.0)), jug(1, (2, 1), (17, 13), False, lunge(MONK, 0.8))],
    }
    f0 = Pose(hand=(14, 8), deg=-20)
    PACK.add("grease_monk", 20, 60, A, CENSER.turn((17, 0), f0.hand, f0.deg), s_tip=(17, 5))


# --- harpooner -------------------------------------------------------------------------------------
DIVER = dict(HEAVY, n=26, foot=25, body=(7, 11), neck=(7, 0), hip=(8, 13), hip_y=19, near=(9, 13), far=(16, 13), stand=(6, 13), step=3.6)
# a-e glass, f-j trim, k-o red cloth.
HULL = ["23344445555", "2ghhiiiihh4", "12334lmn455", "12334lmn445", "1223lmmno44", "12233lmn344", "fgghhiihhgg", "1223lmmn344", "122klmmno33"]
DOME = [
    "     hi      ",
    "    34455    ",
    "  233444555  ",
    " 23334444555 ",
    " 2333gghhhii ",
    "12334gbccdehi",
    "12333gbcdeWdi",
    "12233gabcdedi",
    "12233gabbccdh",
    " 1223fgghhhh ",
    " 112233334444",
    "  ghhiiihhhi ",
]
GAFF = Tool([
    ".............5........",
    ".............44.......",
    ".............h444.....",
    "rsrrrsrrrsrrhii4455555",
    "qrqqqrqqqrqqghh3344445",
    ".............g333.....",
    ".............33.......",
    ".............3........",
], ["steel", "cyan", "gold", "red", "iron"], (5, 3.5), tip=(21, 3.5))
# The gun the hook leaves from, a stub with an open mouth.
MOUTH = Tool([
    "...344h....",
    "rs34455h45.",
    "qr33444h445",
    "qr22333g3#4",
    ".p12222f23.",
], ["steel", "cyan", "gold", "steel", "iron"], (2, 2.5), tip=(11, 2.5))
LOADED = Tool([
    "................5.....",
    "...344h.........44....",
    "rs34455h45......h444..",
    "qr33444h445555555i4455",
    "qr22333g3344444hhh3344",
    ".p12222f23......g333..",
    "................33....",
    "................3.....",
], ["steel", "cyan", "gold", "steel", "iron"], (2, 3.5), tip=(21, 3.5))


def harpooner():
    def spool(f, dx, dy, p):
        """The drum of cable on his back, turning as it runs."""
        cx, cy = 2.5 + dx, 12.5 + dy
        f.box(5 + dx, 9 + dy, 8 + dx, 17 + dy, "iron", 1, 3)
        cells = {}
        turn = p.kw.get("spin", 0) * 0.8
        for y in range(int(cy) - 7, int(cy) + 8):
            for x in range(int(cx) - 7, int(cx) + 8):
                r, a = math.hypot(x - cx, y - cy), math.atan2(y - cy, x - cx)
                if r > 6.3:
                    continue
                up = -math.sin(a + 0.5)
                if r > 5.0:
                    c = ("gold", 4 if up > 0.5 else 3 if up > -0.4 else 2)
                elif r > 2.2:
                    c = ("mech_pale", (1 if int(r * 1.1 + (a - turn) / math.pi) % 2 else 3) + (1 if up > 0.4 else 0))
                elif r > 1.2:
                    c = ("gold", 3)
                else:
                    c = ("iron", 1)
                cells[x, y] = c
        f.paint(cells)

    def head(f, x, y, p):
        f.g(x, y, DOME, "steel", "cyan", "gold", rim=True)
        k = int(p.t * 8) % 4
        # bubbles behind the glass
        f.dot("cyan", 5, (x + 8, y + 8 - k // 2)); f.dot("cyan", 5 if k % 2 else 4, (x + 10, y + 7))
        f.g(x + 2, y + 5, ["gi", "fh"], "steel", "steel", "gold", rim=True)

    def plates(f, dx, dy, p, far):
        if far:
            f.g(17 + dx, 10 + dy, [" 344 ", "33445", "23344", "gghii", " 123 "], "steel", "steel", "gold", rim=True)
            return
        f.g(3 + dx, 10 + dy, ["   3445  ", "  344555 ", " 33444555", " 23344455", "ghhiihiij", " 1223334 ", "  1b2b3  "], "steel", "cyan", "gold", rim=True)
    h = Human(DIVER, HULL, ["steel", "cyan", "gold", "red"], "iron", head, leg="steel", boot="iron", glove="iron", tool=GAFF, back=spool, pads=plates, knee="gold", cell=76)
    g = DIVER
    st = lambda **k: h.draw(Pose(**k))

    def carry(k, bob):
        s = sway(k)
        return Pose(d=(0, bob), hand=(17 + s, 18 + bob), hand2=(21 + s, 15 + bob), deg=-42 + 5 * s)

    def armed(tool, **k):
        h.tool = tool
        f = h.draw(Pose(**k))
        h.tool = GAFF
        return f

    def flying(i):
        """Along the cable, gun first, his legs streaming behind."""
        w = (0, 1, 0, -1)[i]

        def legs(f, dx, dy, p, feet):
            for hip, knee, foot, dark in (((10, 18), (6, 21 - w), (0, 20 + w), 1), ((8, 19), (3, 22 + w), (-3, 23 - w), 0)):
                f.limb([hip, knee, foot], "steel", 3, dark)
                f.dot("gold", 4 - dark, (knee[0], knee[1]), (knee[0] + 1, knee[1]))
                f.g(foot[0] - 2, foot[1] - 1, ["33 ", "344", "233", "12 "], "iron", rim=True)
        h.robe = legs
        f = armed(MOUTH, d=(3, -1), head=(1, 0), feet=((-2 - w, 6 + w), (3 + w, 4 - w)), hand=(21, 13), hand2=(20, 15), deg=-6, t=i / 4.0, spin=i)
        h.robe = None
        return f
    A = {
        "idle": [st(d=(0, b), hand=(17, 18 + b), hand2=(21, 15 + b), deg=-42 + b * 2, t=k / 4.0) for k, b in enumerate((0, 0, 1, 1))],
        "walk": h.walk(carry),
        "wind": [st(d=(-1, 0), hand=(10, 15), hand2=(16, 14), deg=-118, behind=True, t=0.1), st(d=(-2, 0), feet=((5, 0), (13, 0)), hand=(6, 9), hand2=(11, 8), deg=-140, behind=True, t=0.2)],
        "hit": [st(d=(1, -1), feet=lunge(g, 0.5), hand=(18, 10), hand2=(20, 9), deg=-66, t=0.4),
                st(d=(3, 0), feet=lunge(g, 1.2), hand=(21, 14), hand2=(18, 14), deg=6, t=0.6),
                st(d=(3, 1), feet=lunge(g, 1.2), hand=(19, 18), hand2=(16, 17), deg=44, t=0.8)],
        "rest": [st(d=(2, 1), feet=lunge(g, 0.8), hand=(18, 19), hand2=(16, 17), deg=40, t=0.9), st(d=(1, 0), feet=lunge(g, 0.3), hand=(17, 18), hand2=(20, 16), deg=-10, t=1.0)],
        "s_idle": [armed(MOUTH, hand=(18, 16), hand2=(20, 17), deg=0)],
        # aim, fire, three of standing braced on the taut cable, four of flight, the landing
        "s_wind": [armed(LOADED, d=(-1, 0), feet=((4, 0), (14, 0)), hand=(15, 14), hand2=(18, 15), deg=-8, t=0.1),
                   armed(MOUTH, d=(-2, 0), feet=((4, 0), (14, 0)), hand=(14, 13), hand2=(17, 14), deg=-16, t=0.2, spin=1),
                   armed(MOUTH, d=(0, 1), feet=((4, 0), (14, 0)), hand=(18, 15), hand2=(20, 16), deg=0, t=0.4, spin=2),
                   flying(0), flying(1), flying(2), flying(3),
                   armed(MOUTH, d=(1, 4), feet=((3, 0), (16, 0)), hand=(12, 21), hand2=(22, 22), deg=-30, t=0.9)],
    }
    PACK.add("harpooner", 26, 76, A, (24, 13), s_tip=(29, 13))


# --- fuse sister -----------------------------------------------------------------------------------
# a-e habit, f-j trim, k-o the red scapular.
FROCK = ["bclmnd", "bclmnd", "bclmnd", "bblmnc", "fghiih", "abklmc"]
WIMPLE = [
    "    llmm     ",
    "   llmmmnn   ",
    "  llmmmmmnn  ",
    "  llmjjjjjj  ",
    " lllhjbcddj  ",
    " lllhib#dd#  ",
    " lllhibcdde  ",
    " llllhicddj  ",
    "lllllhhiij   ",
    "llllllmmm    ",
    "llkll        ",
]
ROUND = [" ghi ", " 344 ", "23445", "2bc44", "12334", " 122 "]
LIMPET = ["  ghhi   ", " 334455  ", "33444555 ", "2ghiihij5", "23bcdd444", "22bccd445", " 2333344 ", "  12223  ", " 3 3 3 3 "]


def fuse_sister():
    def braid(f, dx, dy, p):
        """The end of her veil, plaited into a fuse and lit."""
        n = 13 + int(p.kw.get("run", 0)) * 2
        cells, end = {}, None
        for i in range(n):
            x = 6 + dx - i * 0.85
            y = 7 + dy + i * (0.62 if not p.kw.get("run", 0) else 0.3) + sway(p.t, -i * 0.08) * min(1.6, i * 0.22)
            end = (round(x), round(y))
            thick = 2 if i < n - 3 else 1
            for j in range(thick):
                cells[end[0], end[1] + j] = ("bone", 4 - j) if i % 3 == 0 else ("red", 3 - j)
        f.paint(cells)
        k = int(p.t * 8) % 4
        x, y = end
        f.dot("fire", 5, (x, y), (x - 1, y)); f.dot("fire", 4, (x - 1, y - 1), (x, y + 1))
        for q in ([(-3, -1), (-1, -3)], [(-3, 1), (0, -2)], [(-2, -3), (-3, 0)], [(-1, 2), (-4, -1)])[k]:
            f.dot("fire", 4, (x + q[0], y + q[1]))

    def head(f, x, y, p):
        f.g(x, y - 2, WIMPLE, "iron", "skin", "white", "cloth_dark", rim=True)
        f.g(x + 5, y - 2, [" g ", "ghi", " g "], "iron", "skin", "red")
        f.dot("red", 3, (x + 8, y + 5), (x + 9, y + 5))

    def skirt(f, dx, dy, p, feet):
        s = (feet[0][0] - feet[1][0]) / 6.0
        for (x0, up), dark in ((feet[1], 1), (feet[0], 0)):
            f.g(round(x0), 17 - min(1, up), ["233", "1234"], "iron")
        for y in range(13 + dy, 17):
            k = (y - 13 - dy) / 4.0
            a, b = round(6 + dx - k * (1.6 + max(0, -s) * 1.4)), round(11 + dx + k * (1.2 + max(0, s) * 1.4))
            for x in range(a, b + 1):
                u = (x - a) / max(1, b - a)
                step = 1 if u < 0.2 else 2 if u < 0.5 else 3 if u < 0.85 else 4
                if y == 16:
                    f.put(x, y, "red", 2 + (u > 0.4) + (u > 0.8))
                else:
                    f.put(x, y, "red" if 0.42 < u < 0.7 else "cloth_dark", max(1, step))

    def belt(f, dx, dy, p, far):
        """Little bombs along her belt."""
        if far or p.kw.get("bare"):
            return
        for x, y in ((4, 13),):
            f.g(x + dx, y + dy, [" h ", "344", "233"], "iron", "red", "gold", rim=True)
            f.dot("red", 4, (x + 1 + dx, y + 2 + dy))

    def held(f, hand, p):
        big = p.kw.get("big", False)
        x, y = round(hand[0]), round(hand[1])
        if big:
            f.g(x - 4, y - 8, LIMPET, "iron", "red", "gold", rim=True)
            f.dot("red", 5, (x, y - 4), (x, y - 3))
        else:
            f.g(x - 1, y - 6, ROUND, "iron", "red", "gold", rim=True)
            k = int(p.t * 8) % 2
            f.dot("fire", 5, (x + 2, y - 7)); f.dot("fire", 4, (x + 3, y - 7 - k), (x + 1, y - 8 + k), (x + 3 - k, y - 9))
    h = Human(SMALL, FROCK, ["iron", "cloth_dark", "gold", "red"], "cloth_dark", head, glove="skin", back=braid, robe=skirt, pads=belt, carry=held, cell=60)
    g = SMALL
    st = lambda **k: h.draw(Pose(**k))

    def carry(k, bob):
        s = sway(k)
        return Pose(d=(1, bob), hand=(16 + s * 0.8, 13.5 + bob), hand2=None, item=True, run=1)

    def heave(big):
        kw = dict(item=True, big=big)
        return [st(d=(-1, 0), hand=(6, 15), hand2=(14, 11), t=0.1, **kw), st(d=(-2, 0), feet=((5, 0), (10, 1)), hand=(2, 8), hand2=(14, 8), t=0.2, **kw)], \
               [st(d=(0, -1), feet=lunge(g, 0.5), hand=(10, 3), hand2=(13, 9), t=0.4, **kw), st(d=(2, 0), feet=lunge(g, 1.0), hand=(17, 7), hand2=(9, 12), t=0.6), st(d=(3, 1), feet=lunge(g, 1.0), hand=(17, 12), hand2=(7, 12), t=0.8)]
    w, hit = heave(False)
    W, H = heave(True)
    A = {
        "idle": [st(d=(0, b), hand=(16, 14 + b), item=True, t=k / 4.0) for k, b in enumerate((0, 0, 1, 1))],
        "walk": h.walk(carry),
        "wind": w,
        "hit": hit,
        "rest": [st(d=(2, 1), feet=lunge(g, 0.7), hand=(14, 14), hand2=(8, 13), t=0.9), st(hand=(7, 14), hand2=(12, 13), t=1.0)],
        "s_idle": [st(hand=(15, 14), hand2=(13, 14), item=True, big=True)],
        "s_wind": [st(hand=(16, 16), hand2=(18, 16), item=True, big=True, t=0.1)] + W + H,
    }
    PACK.add("fuse_sister", 20, 60, A, (17, 5), s_tip=(17, 5))


# --- the fence -------------------------------------------------------------------------------------
SNEAK = dict(SMALL, body=(3, 8), neck=(5, 2), near=(7, 11), far=(10, 11), stand=(4, 10), step=3.4)
# a-e coat, f-j collar and buttons.
COAT = [
    "   cdde    ",
    "  bcddde   ",
    " bbccddde  ",
    " bbccddidd ",
    " abbccddde ",
    " abbccdidd ",
    " abbbccddde",
    " abbbccdidd",
]
HAT = [
    "      bcdd    ",
    "     bcddee   ",
    "     bcdddee  ",
    "     klmnnoo  ",
    "  bbccdddeeee ",
    "abbbccccddddee",
    "     ##g##g   ",
    "    dfghhiiij ",
    "   cddefgh##  ",
    "   bcddeefgh  ",
]
CASE = ["  344  ", " 3   3 ", "bcddeed", "bchddhd", "fgijiig", "abhcchc", "abbbccc"]


def fence():
    def tails(f, dx, dy, p, feet):
        s = (feet[0][0] - feet[1][0]) / 6.0
        for (x0, up), dark in ((feet[1], 1), (feet[0], 0)):
            f.g(round(x0), 17 - min(2, up), ["233 ", "12345"], "iron")
        if p.kw.get("open", 0):
            return
        for y in range(15 + dy, 18):
            k = (y - 14 - dy) / 3.0
            a, b = round(4 + dx - k * (1.4 + max(0, -s) * 2 + (p.d[0] > 0) * 1.5)), round(12 + dx + k * (0.6 + max(0, s) * 1.5))
            for x in range(a, b + 1):
                u = (x - a) / max(1, b - a)
                step = 1 if u < 0.15 else 2 if u < 0.45 else 3 if u < 0.85 else 4
                if round(u * 6 + s * 2) in (2, 4):
                    step -= 1
                if y == 17 and (x % 4 == 0 or 0.55 < u < 0.7):
                    continue
                f.put(x, y, "cloth_drab", max(1, step))

    def head(f, x, y, p):
        look = p.kw.get("look", 0)
        f.g(x - 3, y - 3, HAT, "iron", "cloth_dark", "skin", "gold", rim=True)
        # nothing of his eyes but the glint
        for ex in (4, 7):
            f.dot("ember", 3, (x + ex + look, y + 3))
        # the collar, turned up
        f.g(x, y + 5, ["d  ", "de  ", "cdde"], "iron", "cloth_drab", rim=True)

    h = Human(SNEAK, COAT, ["iron", "cloth_drab", "gold"], "cloth_drab", head, glove="cloth_dark", robe=tails, cell=60)

    def luggage(f, x, y):
        f.g(round(x) - 3, round(y), CASE, "iron", "leather", "gold", rim=True)
        f.dot("ember", 4, *[(round(x) - 2 + i, round(y) + 4) for i in range(5)]); f.dot("ember", 5, (round(x), round(y) + 4))

    def st(**k):
        p = Pose(**k)
        f = h.draw(p)
        luggage(f, *p.kw["bag"])
        return f

    def carry(k, bob):
        s = sway(k)
        return Pose(d=(1, bob), hand=(14 + s * 0.8, 13 + bob), look=0, bag=(15 + s * 0.8, 12 + bob))

    def walk():
        out = []
        for i in range(8):
            p = carry(i / 8.0, (1, 0, 0, 1, 1, 0, 0, 1)[i])
            p.feet, p.t = h.feet(i / 8.0), i / 8.0
            f = h.draw(p)
            luggage(f, *p.kw["bag"])
            out.append(f)
        return out

    def spread(k, d):
        """The coat thrown open: a lining sewn full of stones."""
        f = h.draw(Pose(d=(0, d), feet=((4, 0), (11, 0)), t=k / 4.0, open=1))
        w = (4, 7, 8, 8)[k]
        for side in (-1, 1):
            cells = {}
            for y in range(9, 18):
                j = (y - 9) / 8.0
                reach = w * (0.55 + 0.45 * math.sin(math.pi * min(1.0, 0.25 + j * 0.6)))
                for i in range(int(reach) + 1):
                    x = (8 if side > 0 else 7) + side * i
                    edge = i >= int(reach) - 0
                    cells[x, y + d] = ("cloth_drab", 4 if y < 12 else 3) if edge or y == 9 else ("red", 1 if i < 2 else 2)
            f.paint(cells)
            for n, (gx, gy) in enumerate(((3, 11), (5, 13), (3, 15), (6, 10), (6, 16))):
                if gx < w - 1:
                    x = (8 if side > 0 else 7) + side * gx
                    lit = (n + k) % 3 == 0
                    f.dot("ember", 5 if lit else 4, (x, gy + d)); f.dot("ember", 3, (x + 1, gy + d), (x, gy + 1 + d)); f.dot("ember", 2, (x + 1, gy + 1 + d))
            hx = (8 if side > 0 else 7) + side * w
            h._hand(f, (hx - (side < 0), 10 + d))
        head(f, 5, 2 + d, Pose())
        return f
    A = {
        "idle": [st(d=(0, b), hand=(13, 13 + b), look=l, bag=(14, 12 + b), t=k / 6.0) for k, (b, l) in enumerate(((0, 0), (0, 1), (1, 1), (1, 0), (0, -1), (0, -1)))],
        "walk": walk(),
        "wind": [spread(0, 1)],
        "hit": [spread(1, 0), spread(2, 0), spread(3, 0)],
        "rest": [spread(2, 0), spread(0, 1)],
    }
    PACK.add("fence", 20, 60, A, (10, 12))


# --- icons -----------------------------------------------------------------------------------------
def oil(f):  # a fat black drop over a burning pool
    f.g(1, 1, [
        "......12......",
        "......23......",
        ".....1234.....",
        "....112344....",
        "....122354....",
        "...11223554...",
        "...11223344...",
        "...11222334...",
        "....112233....",
        ".b...1111...b.",
        ".cb..b..b..bc.",
        "bdcbcdcbdcbcdb",
        "cdedcdedcdedcc",
        ".bcddeeeddcb..",
    ], "hh_oil", "fire")


def harpoon(f):  # a barbed hook at the end of its cable
    f.g(1, 1, [
        "........44444h",
        "..........3455",
        ".........h2345",
        "........hi2.44",
        ".......34h..34",
        "......345...3.",
        ".....345......",
        "....345.......",
        "...hi5........",
        "..ghi..lm.....",
        ".lhg..l..m....",
        "m..l.m...l....",
        "l...m...m.....",
        ".ml...lm......",
    ], "steel", "cyan", "gold", "mech_pale")


def fuse_bomb(f):  # a bomb with claws, a red eye and a burning fuse
    f.g(1, 1, [
        "..........e...",
        ".......gg.de.e",
        ".....hg..hged.",
        "....ghh...ede.",
        "...3ghhi.d..e.",
        "..344445......",
        ".33445555.....",
        ".3klmmn45.....",
        "2gmnoomghh....",
        "22lmnnm344....",
        ".22klm334.....",
        ".1223333......",
        "3.12222.3.....",
        "3..3..3.3.....",
    ], "iron", "fire", "gold", "red")


# --- effects ---------------------------------------------------------------------------------------
def slick():
    """The pool: poured in three frames, then four of light crawling over it; a second row of it alight."""
    c, R = 84, 38.4
    m = c / 2.0 - 0.5

    def rim(a, k):
        return R * k * (0.955 + 0.03 * math.sin(3 * a + 1.0) + 0.025 * math.sin(7 * a + 2.0) + 0.02 * math.sin(11 * a))
    wet, lit = [], []
    for i in range(7):
        k = (0.35, 0.68, 0.9, 1, 1, 1, 1)[i]
        t = max(0, i - 3) / 4.0
        px = {}
        for y in range(c):
            for x in range(c):
                dx, dy = x - m, y - m
                d, a = math.hypot(dx, dy), math.atan2(dy, dx)
                e = rim(a, k)
                if d > e:
                    # beads flung off the edge
                    if d < e + 4 and rnd(int((a + 4) * 9), 5) > 0.86 and d > e + 1.5:
                        px[x, y] = ("hh_oil", 1)
                    continue
                w = math.sin(dx * 0.17 + 1.6 * math.sin(dy * 0.11 + 2 * math.pi * t) + dy * 0.06) + 0.6 * math.sin(dy * 0.23 - dx * 0.05 + 2 * math.pi * t)
                s = 1
                if e - d < 1.2:
                    s = 0 if dy > 0 else 2
                elif e - d < 3.0 and dy < -4:
                    s = 3 if (x + y) % 3 else 2
                elif w > 1.36:
                    s = 4 if w > 1.5 and (x // 2 + y) % 4 else 3
                elif w > 1.12:
                    s = 2
                px[x, y] = ("hh_oil", s)
        wet.append(px)
    for i in range(7):
        t = i / 7.0
        px = {}
        for y in range(c):
            for x in range(c):
                dx, dy = x - m, y - m
                d, a = math.hypot(dx, dy), math.atan2(dy, dx)
                e = rim(a, 1)
                if d > e:
                    continue
                w = math.sin(dx * 0.31 + 2.0 * math.sin(dy * 0.21 + 2 * math.pi * t)) + math.sin(dy * 0.37 + 1.4 * math.sin(dx * 0.17 - 2 * math.pi * t))
                if e - d < 1.5:
                    px[x, y] = ("fire", 2 if (int(a * 14) + i) % 3 else 3)
                elif w > 1.25:
                    px[x, y] = ("fire", 3 if w > 1.6 else 2)
                elif w > 0.75:
                    px[x, y] = ("fire", 1)
                else:
                    px[x, y] = ("hh_oil", 1 if w > -0.6 else 0)
        lit.append(px)
    fx.sheet("hh_oil", c, [wet, lit], names=["wet", "lit"])


def blaze():
    """Tongues of fire that stand on burning oil, eight frames, three shapes, their foot in the cell's middle."""
    c, rows = 27, []
    for v in range(3):
        row = []
        for i in range(8):
            t, px = i / 8.0, {}
            H = (11, 9, 7)[v] + 2.0 * math.sin(2 * math.pi * t + v)
            for y in range(-1, 14):
                u = y / H
                if u > 1:
                    continue
                w = (4.6, 3.6, 3.0)[v] * (1.0 - max(0.0, u)) ** 0.75 * (1.0 if y > 0 else 0.75)
                bend = math.sin(2 * math.pi * (t * 1.0 - u * 0.9) + v * 2) * 1.9 * max(0.0, u)
                for x in range(-6, 7):
                    q = abs(x - bend)
                    if q > w:
                        continue
                    h = 1.0 - q / max(0.6, w) * 0.7 - max(0.0, u) * 0.75
                    px[13 + x, 13 - y] = ("fire", 5 if h > 0.62 else 4 if h > 0.36 else 3 if h > 0.05 else 2)
            # a lick that has let go
            k = (t + 0.3 * v) % 1.0
            if k < 0.7:
                px[13 + round(math.sin(v * 3 + k * 5) * 3), 13 - round(H + 1 + k * 4)] = ("fire", 4 if k < 0.35 else 3)
            row.append(px)
        rows.append(row)
    fx.sheet("hh_blaze", c, rows, names=["tall", "mid", "low"])


def limpets():
    """The bomb as it rides on a zombie: four sizes, each with its lamp off, on, and a hot flash."""
    sizes = [(4.6, 4.2), (6.2, 5.6), (8.0, 7.2), (10.0, 9.0)]
    c, rows = 31, []
    for j, (rx, ry) in enumerate(sizes):
        row = []
        for i in range(3):
            f = Fig()
            for q in range(5):
                a = math.pi * (0.12 + 0.76 * q / 4.0)
                f.limb([(15 + rx * 0.8 * math.cos(a), 15 + ry * 0.7 * math.sin(a)), (15 + (rx + 2.2) * math.cos(a), 15 + (ry + 2.0) * math.sin(a))], "iron", 1, 0)
            f.ball(15, 15, rx, ry, "iron", lo=1, hi=4)
            y0 = round(15 - ry * 0.3)
            for x in range(4, 27):
                if abs(x - 15) / rx < math.sqrt(max(0.0, 1 - ((y0 - 15) / ry) ** 2)):
                    f.dot("gold", 4 if x > 15 else 3, (x, y0))
                    f.dot("gold", 2, (x, y0 + 1))
            r = 1.5 + j * 0.8
            for y in range(10, 25):
                for x in range(9, 22):
                    d = math.hypot(x - 15, y - 16)
                    if d <= r + 1.1:
                        f.put(x, y, "red" if i < 2 else "fire", 1 if d > r else (2 if i == 0 else 5 if d < r * 0.5 else 4))
            if i == 2:
                for (x, y), v in list(f.px.items()):
                    if isinstance(v, tuple) and v[0] == "iron" and v[1] > 0:
                        f.px[x, y] = ("fire", min(5, v[1] + 1))
            # seams that split and glow as it fills
            for q in range(j):
                a = -2.4 + q * 1.1
                for u in range(3):
                    f.dot("fire", 4 if i else 3, (round(15 + rx * (0.95 - u * 0.16) * math.cos(a + u * 0.1)), round(15 + ry * (0.95 - u * 0.16) * math.sin(a + u * 0.1))))
            row.append(fx.lined(f.px))
        rows.append(row)
    fx.sheet("hh_limpet", c, rows, names=["s0", "s1", "s2", "s3"])


def build_fx():
    slick()
    blaze()
    limpets()
    # The hook in flight and where it bites, and a drop of the monk's burning oil, turned to their heading.
    H = [".5.......", ".44......", ".h444....", "rii445555", "qgh334444", ".g333....", ".33......", ".3......."]
    hook = Tool(H, ["steel", "cyan", "gold", "red", "iron"], (4, 3.5))
    E = [["..c.dd..", ".bcdee4.", "b.cdeee5", ".bcdee4.", "..b.cd.."], [".b..cd..", "..cdee4.", ".bcdeee5", "..cdee4.", "..c.dd.."], ["...c.d..", ".c.dee4.", "b.cdeee5", ".b.dee4.", "...b.c.."]]
    rows = [[fx.lined(hook.at((12, 12), d))] * 3 for d in fx.DIRS]
    tools = [Tool(q, ["fire", "fire"], (4, 2)) for q in E]
    rows += [[q.at((12, 12), d) for q in tools] for d in fx.DIRS]
    fx.sheet("shot_humans_heroes", 25, rows, names=["hook", "ember"], dirs=9)
    T = {
        "squib": ([".ghi.", ".344.", "23b45", "23bc5", "12334", ".122."], ["iron", "red", "gold"]),
        "limpet": (LIMPET, ["iron", "red", "gold"]),
        "jug": (JUG, ["iron", "hh_oil", "gold"]),
    }
    rows = []
    for k, (q, ramps) in T.items():
        t = Tool(q, ramps, ((max(len(x) for x in q) - 1) / 2.0, (len(q) - 1) / 2.0))
        rows.append([fx.lined(t.at((8, 8), a * 45)) for a in range(8)])
    fx.sheet("spin_humans_heroes", 17, rows, names=list(T))
    # A gem turning in the air: wide, narrow, edge on, narrow, in two sizes.
    G = [["  4  ", " 345 ", "34554", "23443", " 232 ", "  1  "], [" 4 ", "355", "355", "243", "132", " 1 "], ["4", "5", "5", "4", "2", "1"], [" 4 ", "543", "553", "342", "231", " 1 "]]
    g = [["4 ", "45", "23"], ["4", "3", "2"], ["5", "3"], [" 4", "54", "32"]]
    put = lambda q: fx.lined({(5 - len(q[0]) // 2 + x, 5 - len(q) // 2 + y): ("ember", int(ch)) for y, r in enumerate(q) for x, ch in enumerate(r) if ch != " "})
    fx.sheet("hh_gem", 11, [[put(q) for q in G], [put(q) for q in g]], names=["big", "small"])


def build():
    core.PACK.dress = core.HUMAN_DRESS
    grease_monk()
    harpooner()
    fuse_sister()
    fence()
    for name, draw in (("oil", oil), ("harpoon", harpoon), ("fuse_bomb", fuse_bomb)):
        icon("icon_" + name, draw)
