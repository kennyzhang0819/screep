"""The Humans pack's second batch of troops: a conscript in a coat too big for him, a flag bearer, a cook with
a stove on his back and the pot he puts on, a cat of struts and cable, an open-topped bus and a balloon in
riveted bands. See docs/rich-style.md."""
import math
import core, fx
from core import Fig, Tool, PACK, INK, rnd, moved
from rig import Human, Pose, SMALL, gun, swing, register, face, look
from machines import wheel
from humans_air import plate, line
from icons import icon

turn = lambda t, ph=0.0: math.sin(2 * math.pi * (t + ph))

# SMALL moved so that the soles stand on the bottom row: of 18, 20 and 22 px.
LOW = dict(SMALL, map=(1.0, 1.5, 1.0, 0.5), n=18, foot=17, body=(5, 7), neck=(2, -1), hip=(7, 8), hip_y=12, near=(6, 8), far=(9, 8), stand=(5, 8), step=2.8)
MID = dict(SMALL, map=(1.0, 2.0, 1.0, 0.0), n=20, foot=19, body=(4, 9), neck=(3, 1), hip=(7, 9), hip_y=14, near=(6, 10), far=(11, 10), stand=(6, 9), step=3.0)
TALL = dict(SMALL, map=(1.0, 1.5, 1.0, 0.0), n=22, foot=21, body=(6, 11), neck=(3, 3), hip=(8, 9), hip_y=16, near=(7, 12), far=(10, 12), stand=(6, 9), step=3.4)


# --- conscript -------------------------------------------------------------------------------------
RIFLE = Tool([
    ".......4.........",
    "...ghih334343455e",
    "rsrghhihhg....l..",
    "qrrfgg........l..",
], ["steel", "white", "wood", "red", "wood"], (4, 2), tip=(16, 1))
# a-e coat, f-j collar, k-o buttons
GREATCOAT = [
    " ghhii  ",
    "bcddndde",
    "bccdddde",
    "abcdnddd",
    "aa3444d5",
    "abccnddd",
    "abcdbdde",
]


def conscript():
    def head(f, x, y, p):
        # a face under a quilted cap, its ear flaps flying as he runs
        k = p.kw.get("flap", 0)
        face(f, x, y)
        f.g(x, y - 3, [
            "  bcc     ",
            "  bdeed   ",
            " bbcdbded ",
            " abcdbdedd",
            " gghhihiij",
            " fgghhihii",
        ], "leather", "hm_felt", "bone", rim=True)
        f.g(x + 7, y - 1, ["ij"], "iron", "iron", "gold")
        f.g(x + 0, y + 3 - k, [["ghi", "ghi", "ggh", " fg"], [" ghi", "gghh", "fgh ", "    "], ["ghhi", "fggh", "    ", "    "]][k], "iron", "hm_felt", "bone", rim=True)
        look(f, x, y)

    def pack(f, dx, dy, p):
        # a blanket roll on a strap
        f.g(1 + dx, 7 + dy, [" gh ", "bcdd", "bhcd", "abhc", " abb"], "iron", "cloth", "leather", rim=True)
    h = Human(LOW, GREATCOAT, ["leather", "cloth_drab", "red", "gold"], "cloth_drab", head, leg="cloth_dark", boot="leather", glove="skin", tool=RIFLE, back=pack, cell=52)
    A, tip, m = gun(h, grip=(11, 10), fore=6, kick=2, low=(9, 12), low_deg=-38)
    # a march with the rifle at the shoulder
    def march(k, bob):
        s = turn(k)
        return Pose(d=(0, bob), hand=(9 + s * 0.8, 12 + bob), hand2=(12, 9.5 + bob), deg=-42 + 4 * s, flap=(0, 1, 2, 1)[int(k * 8) % 4])
    A["walk"] = h.walk(march)
    A["idle"] = [h.draw(Pose(d=(0, b), hand=(9, 12 + b), hand2=(12, 9.5 + b), deg=-42, t=b * 0.5)) for b in (0, 1)]
    register("conscript", h, (A, tip, m))


# --- herald ----------------------------------------------------------------------------------------
POCKETGUN = Tool([
    ".34445455",
    "rs3h222..",
    "qr.1.....",
], ["steel", "red", "gold", "steel", "leather"], (1, 1.4), tip=(8, 0))
TABARD = [
    " hiiij  ",
    "bccWdhde",
    "abcchdde",
    "abchhhdd",
    "gg3444g5",
    "abcchcdd",
    " bc  cd ",
]


def herald():
    def standard(f, dx, dy, p):
        """The pole in his far hand and the great cloth that hangs from its yard, rolling from top to bottom."""
        px, sway = 9 + dx, p.kw.get("sway", 1.0)
        f.dot("wood", 4, *[(px, y + dy) for y in range(-11, 19)])
        f.dot("wood", 2, *[(px + 1, y + dy) for y in range(-11, 19)])
        cells = {}
        W, H = 13, 13
        for j in range(H):
            roll = turn(p.t, -j * 0.075) * sway * min(1.0, j / 4.0) - p.kw.get("drag", 0.0) * (j / (H - 1.0)) ** 1.5
            for i in range(W):
                # two tails, cut deep between them
                if j > H - 5 and abs(i - (W - 1) / 2) < (j - (H - 5)) * 1.1:
                    continue
                fold = turn(p.t, -j * 0.075 + i * 0.13)
                s = 2 + (1 if fold > 0.35 else -1 if fold < -0.7 else 0)
                edge = i in (0, W - 1) or j == 0
                cells[px - 6 + i + round(roll), -11 + j + dy] = ("gold", s + 1) if edge else ("red", s)
        # a gilded sun
        mark = ["i  i  i", " i i i ", "  iii  ", "iiiiiii", "  iii  ", " i i i ", "i  i  i"]
        for j, row in enumerate(mark):
            roll = turn(p.t, -(j + 2) * 0.075) * sway * min(1.0, (j + 2) / 4.0) - p.kw.get("drag", 0.0) * ((j + 2) / (H - 1.0)) ** 1.5
            for i, ch in enumerate(row):
                if ch != " ":
                    cells[px - 3 + i + round(roll), -9 + j + dy] = ("gold", 5 if 1 < j < 5 and 1 < i < 5 else 4)
        f.paint(cells)
        # the yard and its finial
        f.g(px - 7, -13 + dy, ["      hi       ", "g    ghij     g", "hiiihihijhiiihi", "f  f f  f f   f"], "steel", "steel", "gold", rim=True)

    def back(f, dx, dy, p):
        # a short cape, then the banner's pole behind him
        for j in range(8):
            w = 3 + j // 2
            s = turn(p.t, -j * 0.08) * j * 0.18 - p.kw.get("drag", 0.0) * j * 0.12
            for i in range(w):
                f.put(round(7 + dx - i + s), 12 + dy + j, "cloth", 3 if i == 0 else 2 if i < w - 1 else 1)
        standard(f, dx, dy, p)
        f.limb([(11 + dx, 12 + dy), (13 + dx, 13.5 + dy), (10 + dx, 15 + dy)], "cloth", 2, 1)
        f.dot("skin", 4, (9 + dx, 15 + dy), (10 + dx, 15 + dy)); f.dot("skin", 3, (9 + dx, 16 + dy), (10 + dx, 16 + dy))

    def head(f, x, y, p):
        face(f, x, y)
        # a slouched beret with a gold pin, long hair under it
        f.g(x, y, ["   bccdd  ", " bbccddde ", "abbccihddd", " klmm   l ", " klmm     ", " kklm     ", "  klm     "], "iron", "hm_felt", "gold", "gold", rim=True)
        k = round(turn(p.t) * 0.7)
        f.g(x - 1 + k, y - 1, ["bc   ", "bcd  ", " bcde", "  bcd"], "iron", "red", rim=True)
        look(f, x, y)
    h = Human(TALL, TABARD, ["leather", "cloth", "gold"], "cloth", head, leg="cloth_dark", boot="leather", glove="leather", tool=POCKETGUN, back=back, cell=72)
    A, tip, m = gun(h, one=True, kick=1, grip=(12, 12.5), low=(11, 15), low_deg=30)

    def stride(k, bob):
        s = turn(k)
        return Pose(d=(0, bob), hand=(11 + s * 1.5, 15 + bob), deg=35 + 8 * s, drag=2.6, sway=1.4)
    A["walk"] = h.walk(stride)
    A["idle"] = [h.draw(Pose(d=(0, (0, 0, 0, 1, 1, 1)[i]), hand=(11, 15 + (0, 0, 0, 1, 1, 1)[i]), deg=32, t=i / 6.0)) for i in range(6)]
    register("herald", h, (A, tip, m))


# --- cook ------------------------------------------------------------------------------------------
LADLE = Tool([
    "...............",
    "..........ijji.",
    "rrs4444443hiih5",
    "..........3444.",
    "...........23..",
], ["steel", "orange", "orange", "steel", "leather"], (2, 2), tip=(14, 1))
APRON = [
    " cdghiid  ",
    "bcdghiijd ",
    "bcghhiiijd",
    "bcghhiiijd",
    "abghhiiiic",
    "abfghhhiic",
    " abfghhhc ",
]


def cook():
    def stove(f, dx, dy, p):
        """The field kitchen on his back: a grated firebox, a stack that smokes and pans on a hook."""
        k = int(p.t * 8)
        f.g(-3 + dx, 8 + dy, [
            " 344444 ",
            "33444455",
            "2ghiihg4",
            "2AbdedA4",
            "2AcdecA4",
            "2AbdedA3",
            "1fgggf33",
            " 122222 ",
        ], "iron", "fire", "gold", rim=True)
        f.dot("fire", 5 if k % 2 else 4, (0 + dx, 11 + dy), (0 + dx, 13 + dy))
        f.g(-3 + dx, 1 + dy, ["3445", " 33 ", " 34 ", " 34 ", " 23 ", " 34 ", " 34 "], "iron", rim=True)
        for i in range(3):
            q = (i + p.t * 3) % 3
            f.dot("smoke", 3 - int(q), (-2 + dx - round(q * 0.8), -1 + dy - round(q * 1.6)))
        # a pan, swinging
        s = round(turn(p.t, 0.2) * 0.8)
        f.g(-6 + dx + s, 12 + dy, [" 3 ", " 3 ", "344", "234", " 2 "], "steel", rim=True)

    def head(f, x, y, p):
        face(f, x, y)
        # a moustache with ideas of its own
        f.g(x + 6, y + 6, [" ddde", "bc  c"], "iron", "ginger", rim=True)
        # the hat: a tall soft cloud, slumped backwards, on a gold band
        k = 1 if turn(p.t) < -0.2 else 0
        f.g(x - 1, y - 5 + k, [
            "   cde e  ",
            " bcddeeee ",
            "bccdddeede",
            "abccdedddd",
            " abccdcdd ",
        ] + ["  abccdd  "] * (1 - k), "iron", "hm_linen", rim=True)
        f.g(x + 2, y + 1, ["ghhiij"], "iron", "iron", "gold", rim=True)
        look(f, x, y)
    h = Human(MID, APRON, ["leather", "cloth", "hm_linen"], "cloth", head, leg="cloth_dark", boot="leather", glove="skin", tool=LADLE, back=stove, cell=60)
    A, tip, m = swing(h, rest_deg=-52, at=(11.5, 13))
    register("cook", h, (A, tip, m))


# --- the cook's pot --------------------------------------------------------------------------------
def stew():
    def frame(k):
        """A fat cauldron on claws over a bed of coals, gilded round the rim, its soup rolling."""
        f = Fig()
        for i in range(9):  # coals
            hot = rnd(i, k, 3)
            f.dot("fire", 3 if hot > 0.6 else 2, (6 + i, 18)); f.dot("fire", 4 if hot > 0.45 else 3, (6 + i, 17))
            if hot > 0.5:
                f.dot("fire", 5 if hot > 0.8 else 4, (6 + i, 16))
        for x, d in ((3, -1), (16, 1)):  # claws
            f.limb([(x + d, 12), (x + d * 1.5, 15), (x + d * 0.5, 18)], "iron", 2, 0)
            f.dot("gold", 4, (x + (d > 0), 18))
        f.g(1, 5, [
            "  ghhhhiiiiiihg   ",
            " gh##########hhg  ",
            " fghhhhiiiiihhgf  ",
            " 1233444444433221 ",
            " 123344555443322  ",
            " 1223344544333221 ",
            " 122333h4h4h33221 ",
            "  1222hihihih221  ",
            "  111222h33h2211  ",
            "    1111222211    ",
        ], "iron", "steel", "gold", rim=True)
        # the soup, heaving inside the rim
        for x in range(4, 14):
            up = turn(k / 4.0, x * 0.17)
            f.dot("hm_soup", 4 if up > 0.2 else 3, (x, 6))
            if up > 0.55:
                f.dot("hm_soup", 5, (x, 5))
        f.dot("fire", 3, (5 + k * 2, 6)); f.dot("red", 3, (12 - k * 2, 6))
        b = [(6, 4), (10, 4), (12, 4), (8, 4)][k]
        f.dot("hm_soup", 5, b)
        # a ladle left standing in it
        f.limb([(13, 5), (16, 0)], "wood", 1, -1)
        f.dot("wood", 5, (16, 0), (17, 0))
        return f
    PACK.add("stew", 20, 48, {"idle": [frame(k) for k in range(4)]}, (9, 3))


# --- prowler ---------------------------------------------------------------------------------------
def prowler():
    def leg(f, hip, foot, dark, back, lift=0.0):
        """A cat's leg: behind, the knee ahead of a heel off the ground; before, the elbow back under the shoulder. A thick strut,
        a thinner one, a brass knuckle between them, the paw a rubber pad."""
        if back:
            joint = (foot[0] - 1.4, foot[1] - 4)
            knee = ((hip[0] + joint[0]) / 2.0 + 1.6, (hip[1] + joint[1]) / 2.0 + 0.4)
        else:
            joint = (foot[0] - 0.2, foot[1] - 3)
            knee = ((hip[0] + joint[0]) / 2.0 - 1.0, (hip[1] + joint[1]) / 2.0)
        f.limb([joint, (foot[0], foot[1] - 1)], "steel", 1, dark)
        f.limb([knee, joint], "steel", 2, dark)
        f.limb([hip, knee], "steel", 3 if back else 2, dark)
        f.dot("gold", 4 - dark, (round(knee[0]), round(knee[1])))
        x, y = round(foot[0]), round(foot[1])
        f.paint({(x, y): ("leather", 3 - dark), (x + 1, y): ("leather", 4 - dark), (x - 1, y): ("leather", 2 - (dark > 0))})

    def frame(d=(0, 0), stretch=0.0, feet=None, neck=(0.0, 0.0), jaw=0, tail=0.0, t=0.0, spark=0, arch=0.0):
        f = Fig()
        dx, dy = d
        rump, chest = (4 + dx - stretch, 10 + dy), (14 + dx + stretch, 9.5 + dy)
        feet = feet or [(5, 21), (13, 21), (7, 21), (15, 21)]
        # the tail: a whip of cable with a lit end
        pts = []
        for i in range(9):
            u = i / 8.0
            pts.append((rump[0] - 1 - 7.5 * u, rump[1] - 1 - 6 * u * u + (tail + turn(t, -u * 0.6) * 1.6) * u))
        f.limb(pts, "leather", 1, 1)
        ex, ey = round(pts[-1][0]), round(pts[-1][1])
        f.dot("cyan", 5, (ex, ey)); f.dot("cyan", 3, (ex - 1, ey), (ex, ey - 1))
        # far legs
        leg(f, (rump[0] + 2, rump[1] + 1), feet[2], 1, True)
        leg(f, (chest[0] + 1, chest[1] + 1), feet[3], 1, False)
        # cables slung under the spine
        n = int(chest[0] - rump[0])
        for i in range(n + 1):
            u = i / float(n)
            sag = math.sin(math.pi * u)
            x = round(rump[0] + i)
            f.dot("cloth_dark", 3 if i % 3 else 4, (x, round(rump[1] + 2.6 + sag * 2.8)))
        # the cell in its ribs
        cx, cy = round((rump[0] + chest[0]) / 2.0 + 2), round((rump[1] + chest[1]) / 2.0 + 1 - arch)
        f.g(cx - 3, cy - 1, [" 1cc1 ", "1cdedc", "1deeec", " 1cc1 "], "iron", "cyan", rim=True)
        # the spine: a bowed strut with a rib every other link
        cells = {}
        for i in range(n + 1):
            u = i / float(n)
            x, y = round(rump[0] + i), round(rump[1] + (chest[1] - rump[1]) * u - math.sin(math.pi * u) * (1.0 + arch))
            cells[x, y] = ("steel", 5 if i % 3 == 0 else 4)
            cells[x, y + 1] = ("steel", 2)
        f.paint(cells)
        for i in range(2, n, 3):
            u = i / float(n)
            x, y = round(rump[0] + i), round(rump[1] + (chest[1] - rump[1]) * u - math.sin(math.pi * u) * (1.0 + arch))
            f.dot("steel", 3, (x, y + 2), (x - (i < n / 2), y + 3), (x - (i < n / 2), y + 4))
        f.ball(rump[0], rump[1] + 0.5, 2.3, 2.3, "cloth_drab", lo=1, hi=4)
        f.ball(chest[0], chest[1] + 0.5, 2.4, 2.6, "cloth_drab", lo=1, hi=4)
        f.dot("gold", 4, (round(rump[0]), round(rump[1] + 0.5))); f.dot("gold", 4, (round(chest[0]), round(chest[1] + 0.5)))
        # near legs
        leg(f, (rump[0], rump[1] + 1), feet[0], 0, True)
        leg(f, (chest[0], chest[1] + 1), feet[1], 0, False)
        # a rag knotted at the neck, blown back
        sx, sy = round(chest[0] - 1), round(chest[1] - 2.5)
        f.g(sx, sy, ["bcdde", "abccd"], "iron", "red", rim=True)
        for i in range(4):
            w = round(turn(t * 2, -i * 0.13) * min(1.2, i * 0.5)) - i // 2
            f.dot("red", 3 if i % 3 else 2, (sx - 1 - i, sy + w)); f.dot("red", 1, (sx - 1 - i, sy + 1 + w)) if i < 3 else None
        # head on a cable neck
        hx, hy = round(chest[0] + 3 + neck[0]), round(chest[1] - 6 + neck[1])
        f.limb([(chest[0], chest[1] - 1), (hx + 1, hy + 3)], "cloth_dark", 2, 0)
        # a cat's skull in plate: two ears, a brow, one small light, a jaw that hinges
        f.g(hx - 2, hy - 3, [
            " 3   4   ",
            " 34  45  ",
            " 2344455 ",
            "123344455",
            "1223344444",
            "1122233344",
        ] + ([" 1111    ", " 12222344"] if jaw else ["  1122233"]), "steel", rim=True)
        f.eye(hx + 3, hy, "beast/cyan")
        for i in range(spark):
            a = rnd(i, spark, 5) * 6.28
            r = 7 + 5 * rnd(i, spark, 9)
            f.dot("cyan", 5, (round(cx + r * math.cos(a)), round(cy + r * 0.7 * math.sin(a))))
        return f

    def run(i):
        """A bounding gait: hind feet and fore feet land in turn, the back bowing between."""
        k = i / 8.0
        out = []
        for home, ph, far in ((5, 0.0, 0), (13, 0.5, 0), (7, 0.1, 1), (15, 0.6, 1)):
            q = (k + ph) % 1.0
            if q < 0.45:
                out.append((home + 3.4 - 15.1 * q, 21))
            else:
                s = (q - 0.45) / 0.55
                out.append((home - 3.4 + 6.8 * s, 21 - 4.0 * math.sin(math.pi * s)))
        return frame((0, round(-1 + turn(k * 2) * 0.9)), stretch=turn(k) * 1.1, feet=out, neck=(turn(k, 0.1) * 0.8, 0), tail=-2 + turn(k), t=k, arch=max(0.0, -turn(k)) * 1.2)
    low = [(3, 21), (12, 21), (5, 21), (14, 21)]
    A = {
        "idle": [frame((0, (0, 0, 1, 1)[i]), t=i / 4.0) for i in range(4)],
        "walk": [run(i) for i in range(8)],
        "wind": [frame((-1, 2), feet=low, neck=(-1, 1), t=0.1, arch=1.5), frame((-2, 3), feet=low, neck=(-1.5, 2), jaw=1, t=0.2, arch=2.2, tail=-3)],
        "hit": [frame((2, -2), 1.0, [(4, 21), (18, 15), (6, 21), (20, 16)], (1, 1), 1, -1, 0.4), frame((4, -1), 1.4, [(6, 21), (21, 15), (8, 21), (22, 18)], (2, 2), 1, 1, 0.5, spark=4),
                frame((4, 1), 0.8, [(7, 21), (19, 20), (9, 21), (21, 21)], (2, 3), 0, 2, 0.6)],
        "rest": [frame((2, 1), 0.3, [(6, 21), (15, 21), (8, 21), (17, 21)], (1, 1), 0, 1, 0.8), frame(t=0.9)],
    }
    PACK.add("prowler", 22, 64, A, (22, 9))


# --- battle bus ------------------------------------------------------------------------------------
DECK = 17  # the row its parapet starts at; view/extras/humans_more.gd stands the riders behind it


def bus():
    def body(lamp):
        f = Fig()
        # the far rail of the open deck, a bench along it, and the stack at the back
        for x in range(5, 33, 9):
            f.dot("iron", 4, (x, 12)); f.dot("iron", 2, *[(x, j) for j in range(13, 17)])
        line(f, (2, 13), (32, 13), "iron", 3)
        line(f, (2, 16), (32, 16), "leather", 2)
        f.g(-2, 8, ["344", "2#3", "233", "ghi", "233", "233", "233", "233", "233", "233"], "iron", "steel", "gold", rim=True)
        # the hull: a sloped prow, slab sides hung with shields
        hull = [(-1, DECK), (32, DECK), (37, 22), (40, 26), (40, 31), (36, 33), (1, 33), (-1, 31)]
        plate(f, hull, "steel", 4, 1, seams=(8, 17, 26), edge=5)
        line(f, (0, 18), (32, 18), "gold", 4)
        line(f, (0, 19), (33, 19), "gold", 2)
        # gun slits with a light behind them, between buttresses
        for x in (1, 10, 19):
            f.g(x, 21, ["2344444", "2#####4", "2#bdb#4", "2222223"], "iron", "fire", rim=True)
            f.dot("fire", lamp - 1, (x + 3, 23))
        for x in (8, 17, 26):
            f.g(x, 18, ["45", "45", "34", "34", "34", "34", "34", "34", "23", "gh", "fg"], "steel", "steel", "gold", rim=True)
        # the driver's slit under a brow, and a lamp in the prow
        f.g(28, 20, ["344445   ", "3bcdeeb5 ", " 2bcdddb5", "  2222233"], "iron", "cyan", rim=True)
        f.g(36, 26, [" ghi", "gdeW", "gddj", " fgh"], "iron", "fire", "gold", rim=True)
        # the badge: a gilded wheel with wings
        f.g(28, 25, ["h   h", "ihghi", " hih ", "ihghi"], "iron", "red", "gold")
        # a skirt of plates over the wheels
        f.g(-1, 29, ["3444h44444h44444h4444h4445h4444h44445", "2333g33333g33333g3333g3334g3333g33334", "122  1222  12222  1222   122   122222"], "steel", "red", "gold", rim=True)
        return f
    lit = {q: body(q) for q in (4, 5)}

    def frame(t=0.0, rock=0, lamp=5):
        """The body rocks as one thing on its wheels."""
        f = Fig()
        f.paint(moved(lit[lamp], 0, rock), False)
        for i, x in enumerate((6, 19, 32)):
            wheel(f, x, 34.5, 4.5, t * 0.5 + i * 0.07, "steel")
        return f
    lift = [0, 0, -1, -1, 0, 0, -1, 0]
    A = {"idle": [frame(0.0, 0), frame(0.0, 1, 4)], "walk": [frame(i / 8.0, lift[i]) for i in range(8)]}
    PACK.add("battle_bus", 40, 72, A, (32, 12), deck=DECK, rocks={"idle": [0, 1], "walk": lift}, stack_tip=(-1, 7))


# --- science balloon -------------------------------------------------------------------------------
def balloon():
    def frame(k, n, y=0, lean=0, flare=0):
        f = Fig()
        t = k / float(n)
        cx, cy = 15, 8 + y
        # lines from the net down to the gondola
        for a, b in ((6, 10), (11, 12), (19, 18), (24, 20)):
            line(f, (a, 14 + y), (b + lean, 22 + y), "leather", 3)
        # the bag: quilted gores between riveted bands
        cells = {}
        for yy in range(-5, 22):
            for x in range(0, 31):
                nx, ny = (x - cx) / 13.0, (yy - 7) / 10.4
                if ny > 0:
                    nx *= 1.0 + 0.55 * ny * ny
                r = nx * nx + ny * ny
                if r > 1.0:
                    continue
                w = math.sqrt(max(0.0, 1.0 - ny * ny))
                g = nx / max(0.15, w) * 2.6
                gore = math.floor(g + 0.5)
                s = 3.0 - 2.2 * ny * 0.6 + 1.5 * nx * 0.3 - 2.1 * max(0.0, r - 0.55)
                seam = abs(g + 0.5 - round(g + 0.5)) < 0.13
                ramp = "cloth" if gore % 2 else "hm_linen"
                cells[x, yy + y] = (ramp, max(1, min(5, round(s - (1 if seam else 0)))))
        f.paint(cells)
        # three bands of plate with rivets, the middle one gilded
        for row, h, ramp in ((-1, 2, "steel"), (6, 3, "steel"), (14, 2, "steel")):
            for x in range(0, 31):
                for j in range(h):
                    if (x, row + j + y) in cells:
                        u = (x - cx) / 13.0
                        f.put(x, row + j + y, ramp, max(1, (5 if j == 0 else 3 if j < h - 1 else 2) - (1 if abs(u) > 0.7 else 0)))
                if x % 4 == 1 and (x, row + 1 + y) in cells:
                    f.dot("gold", 4, (x, row + 1 + y))
        # the crest on its brow: a gilded flask
        f.g(cx - 3, 4 + y, ["  gi   ", "  hi   ", " ghiih ", "gcdeeih", "gbcddih", " fghhg "], "iron", "cyan", "gold", rim=True)
        f.g(cx - 2, -6 + y, [" hi ", "ghii", "3445"], "steel", "steel", "gold", rim=True)
        # a screw on a boom behind
        f.limb([(9 + lean, 25 + y), (4 + lean, 25 + y)], "iron", 2, 0)
        b = (5, 3, 1, 3)[k % 4]
        for j in range(-b, b + 1):
            f.dot("steel", 4 if j < 0 else 3, (3 + lean, 25 + y + j))
        f.dot("gold", 4, (3 + lean, 25 + y))
        # the gondola, a scholar in goggles over its rail
        f.g(13 + lean, 17 + y, [" klmnl ", "kllmnmm", " bcddd ", " 125125", " bcccdd", "  bbc  "], "cyan", "skin", "gold", "grey", rim=True)
        f.g(9 + lean, 22 + y, [
            "ghhhiiiiihhhg",
            "2344444455443",
            "23cc4ghi4cc43",
            "2333344443332",
            " 12233333221 ",
            "  112222211  ",
        ], "steel", "cyan", "gold", rim=True)
        # the emitter under it: a dish and the light it gathers
        f.g(11 + lean, 28 + y, ["2344443", " 23332 "], "iron", rim=True)
        big = 1 + flare
        for j in range(-big, big + 1):
            for i in range(-big, big + 1):
                d = abs(i) + abs(j)
                if d <= big:
                    f.dot("cyan", 5 if d < big else 4, (14 + lean + i, 31 + y + j))
        if flare:
            for i in range(10):
                a = i * math.pi / 5 + flare
                r = 3.5 + flare * 1.8
                f.dot("cyan", 4 if i % 2 else 5, (round(14 + lean + r * math.cos(a)), round(31 + y + r * 0.8 * math.sin(a))))
        elif k % 4 == 0:
            f.dot("cyan", 4, (12 + lean, 33 + y))
        return f
    N = 16
    bob = [round(0.9 * turn(i / float(N))) for i in range(N)]
    A = {
        "idle": [frame(i, N, bob[i]) for i in range(N)],
        "walk": [frame(i, 8, bob[i * 2], 1) for i in range(8)],
        "wind": [frame(0, 8, 1), frame(1, 8, 1, 0, 1)],
        "hit": [frame(2, 8, -1, 0, 3), frame(3, 8, -1, 0, 2), frame(4, 8, 0, 0, 1)],
    }
    PACK.add("science_balloon", 30, 76, A, (14, 31))


def pot_icon(f):  # a cauldron on its coals, steam over it
    f.g(1, 1, [
        "....d...d.....",
        "...d...d...d..",
        "...d...dd..d..",
        "....d...d.d...",
        ".hhhhiiiijjhh.",
        "hhlmnmmonmmnih",
        "ghhhhiiiiiihhg",
        ".123344455432.",
        ".122334455332.",
        ".12233hih4332.",
        "..122hihih32..",
        "..1122333221..",
        ".g.m.nm.nm.g..",
        "gg.mnomnon.gg.",
    ], "iron", "smoke", "gold", "fire")


def build():
    core.PACK.dress = core.HUMAN_DRESS
    conscript()
    herald()
    cook()
    stew()
    prowler()
    bus()
    balloon()
    icon("icon_stew", pot_icon)


def build_fx():
    # What the cook throws: a hot dumpling in a splash of broth.
    t = Tool([".234..", "234553", "234554", ".2345b", "..23b."], ["hm_soup", "fire"], (2.5, 2))
    fx.sheet("spin_humans_more", 17, [[fx.lined(t.at((8, 8), a * 45)) for a in range(8)]], names=["dumpling"])


core.RAMPS["hm_soup"] = ["#4a1d10", "#8a4318", "#c8761f", "#eda436", "#ffd06a", "#fff2c0"]
core.RAMPS["hm_felt"] = ["#251d1c", "#4a3a35", "#6d574d", "#8f7566", "#b59a86", "#dcc6ae"]
core.RAMPS["hm_linen"] = ["#3a3238", "#8d8288", "#b9afae", "#ded6cd", "#f5f0e6", "#ffffff"]
KINDS = ["conscript", "battle_bus", "prowler", "cook", "stew", "herald", "science_balloon"]
