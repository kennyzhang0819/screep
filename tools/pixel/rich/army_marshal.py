"""The Marshal's army: line infantry of a far-future regiment. Gunmetal, storm-blue cloth, white belts, brass, and one
ice-blue light. Everyone, the walker too, wears the same crested helmet with a lit slit. His
machines are a gun slung through one great wheel and an organ that marches, its pipes the guns. See docs/missions/commanders.md."""
import math
import core
from core import Fig, Tool, INK, PACK
from forge import panel, area, oval, seam, rivets, stripe, pane, pennon, bones, walker, shade
from kit import stroke
from machines import aimed, add
from rig import AIMS, HEAVY, Human
from army import borrowed, centred
from troops import TROOP, patches, lit, coat, trooper, swing, gun, stream, register

core.RAMPS.update({
    "line":  ["#0f1630", "#1d2b57", "#2f467f", "#4b69ab", "#7d9ad2", "#bcd0f2"],
    "sash":  ["#3b4156", "#8089a0", "#aeb6c6", "#d9dee4", "#f4f5f2", "#ffffff"],
    "brass": ["#2f1c12", "#6d4520", "#a8742f", "#dba748", "#f7d684", "#fff5cf"],
})
P, L, G, C, W = "mech", "cyan", "brass", "line", "sash"
INKS = (P, L, G, C, W)  # 0-5 steel, a-e light, f-j brass, k-o blue, p-t white

HELMET = [
    " lmmnnnn  ",
    "klllmmmnn ",
    "kl3444455 ",
    "kl23344455",
    "kl2ghhhhij",
    "k 23AAacde",
    "  2233A344",
    "  1223A34 ",
    "   122 2  ",
]
KETTLE = [  # the levy's: no crest, a broad brim
    "          ",
    "   3444   ",
    "  334455  ",
    " 23344555 ",
    "1223344455",
    "  2AAaacd ",
    "  2233344 ",
    "  1222334 ",
    "   112 2  ",
]
helmet = (0, -1, HELMET, *INKS)
# The surgeon's: white crest, and a blue cross where the brass was.
SURGEON = (0, -1, [r.translate(str.maketrans("klmno", "pqrst")) for r in HELMET], *INKS)

CHEST = ["qrrsst", "lmmnno", "llmhno", "klmmno", "ghhihg"]
WHITE = ["lmmnno", "qrrnst", "qrnnnt", "qqrnst", "ghhihg"]

RIFLE = Tool([
    "....gh........",
    "..34455hi44445",
    "q2333bcddcccde",
    "qp12.f12..1...",
    ".q...2........",
], ["iron", L, G, P, "leather"], (3, 2.5), tip=(14, 1.8))
CARBINE = Tool([
    "..3344h4445",
    "q2333g33334",
    "qp12.12....",
    ".q.........",
], ["iron", L, G, P, "leather"], (3, 1.5), tip=(11, 1))
SABRE = Tool([
    "  h..........",
    "qrhbcdddddd..",
    "pqhWeeeeeeeed",
    "  gabccccccc.",
], [P, L, G, C, "leather"], (1, 1.5))
LANCE = Tool([
    ".........4..",
    "...gh...34d.",
    "g445544h44de",
    "f223322g22de",
    ".12..1...12d",
    "..1.........",
], ["iron", L, G], (3, 2.5), tip=(12, 2.5))
LAUNCHER = Tool([
    "....3444.......",
    "...34ed45..3445",
    "r334bdcd4444hc5",
    "q2333cb33333gd4",
    "p.1222222222fb3",
    "..12.33.....112",
    "..11..2........",
], ["iron", L, G, P, "leather"], (4, 4), tip=(15, 3))


def scutum(f, dx, dy, p):
    """A tower shield: blue field, white pale, a lamp for a boss."""
    k = 1 if p.d[0] >= 1 else 0
    f.g(11 + dx + k, 4 + dy, [
        " ghhii ",
        "glmmnoi",
        "glmsnoi",
        "glmsnoi",
        "gkmsnoi",
        "gk3553i",
        "gk3ed4i",
        "gk2dc3i",
        "gkmrnoh",
        "gkmrnoh",
        "gkmrnnh",
        "gklrnnh",
        " fgghh ",
    ], *INKS, rim=True)


def pack(rows, x, y, *spots):
    def fn(f, dx, dy, p):
        f.g(x + dx, y + dy, rows, *INKS, rim=True)
        for i, j in spots:
            f.dot(L, lit(p, i * 0.2), (x + i + dx, y + j + dy))
    return fn


BEDROLL = pack(["qrst ", "qrrst", "233h4", "123g3", " 1223"], 0, 7)
LAMPS = pack([" ghi ", "34445", "2bcd4", "2cee4", "2bcd3", "12333", " ghh "], -1, 6, (2, 3), (3, 3))
BOTTLES = pack([
    " gh gh ",
    "344 345",
    "2344234",
    "hiihihh",
    "23c42b4",
    "23d42d4",
    "23d42d3",
    "ghhghgh",
    "1233123",
    " 12 122",
], -2, 4, (2, 5), (5, 6))


def hose(tool):
    def fn(f, dx, dy, p):
        b = tool.turn((0, 2.5), p.hand, p.deg)
        a = (2 + dx, 13 + dy)
        low = ((a[0] + b[0]) / 2.0, max(a[1], b[1]) + 2.5)
        f.paint({(round((1 - t) ** 2 * a[0] + 2 * t * (1 - t) * low[0] + t * t * b[0]), round((1 - t) ** 2 * a[1] + 2 * t * (1 - t) * low[1] + t * t * b[1])): ("iron", 4 if i % 4 < 2 else 2)
                 for i in range(25) for t in (i / 24.0,)})
    return fn


def heal(h):
    """The far palm held out, pouring light."""
    from rig import _o, Pose
    P_ = lambda x, y: _o(h.geo, x, y)
    st = lambda **k: h.draw(Pose(**k))
    a, b = h.geo["stand"]

    def carry(k, bob):
        s = math.sin(2 * math.pi * k)
        return Pose(d=(0, bob), hand=P_(9 + s, 12.5 + bob), hand2=P_(13 - s * 1.5, 12 + bob))
    A = {"idle": [st(hand=P_(9, 13), hand2=P_(13, 12)), st(d=(0, 1), hand=P_(9, 14), hand2=P_(13, 13), t=0.5)],
         "walk": h.walk(carry),
         "loop": [st(d=(1, y), feet=((a - 1, 0), (b + 1, 0)), hand=P_(11, 11 + y), hand2=P_(17, 8 + y - (i == 1)), t=i / 4.0) for i, y in enumerate((0, 0, 1, 1))]}
    return A, P_(18, 8.5), {}


# --- plated infantry: the same helmet on a body twice as heavy -----------------------------------------
BREAST = [
    "2334444555",
    "2lmmhhnno5",
    "2lmhddhno4",
    "1lmgcdhnn4",
    "1llmhhnnn4",
    "1kllrsnnn3",
    "1klmrsmnn3",
    "fgghiihhgg",
    "1klmrsmnn3",
]


def pauldrons(f, dx, dy, p, far):
    if far:
        f.g(18 + dx, 11 + dy, ["  344", " 3lmn", "33lmn", "23kln", "gghii", " 123 "], *INKS, rim=True)
        return
    f.g(2 + dx, 10 + dy, [
        "   3445  ",
        "  344555 ",
        " 3lmsnn55",
        " 3lmsnn55",
        "23klsmnn5",
        "23klrmnn4",
        "gghhiiihh",
        " 1223334 ",
        "  1122   ",
    ], *INKS, rim=True)


def reactor(f, dx, dy, p):
    f.g(0 + dx, 6 + dy, [
        " 34  34 ",
        " 23  23 ",
        "34444445",
        "33bccb45",
        "23cedc44",
        "23bccb34",
        "ghhiihhi",
        "12333345",
        " 122223 ",
    ], *INKS, rim=True)
    f.dot(L, lit(p), (3 + dx, 10 + dy), (4 + dx, 10 + dy))
    f.dot(L, 3 if lit(p) == 5 else 2, (1 + dx, 5 + dy), (5 + dx, 5 + dy))


HAMMER = Tool([
    "........344.",
    "qrsrsrs3445h",
    "pqrqrqr2334h",
    "........122.",
], [P, L, G, C, "leather"], (2, 1.5))
RIG = pack(["  4 5 ", "  3 4 ", "233445", "2ghhh4", "2bcd34", "233334", " 1223 "], -1, 6, (2, 4))


def lamp_hat(f, x, y, p):
    f.dot(L, lit(p), (x + 8, y + 3)); f.dot(L, 4, (x + 8, y + 2), (x + 9, y + 3)); f.dot(G, 4, (x + 7, y + 3), (x + 7, y + 2))


def rigger():
    """Digs, hauls and builds. The same coat, the levy's hat with a lamp on it."""
    from missions import worker_anims
    h = trooper(["233344", "lmmnno", "llmhno", "klmmno", "ghhihg"], list(INKS), patches((0, -1, KETTLE, *INKS), lamp_hat), sleeve=C, tool=HAMMER, back=RIG, robe=coat(C, None, long=3), cell=48)
    return worker_anims(h, -52, (11, 12))


def heavy(tool):
    return Human(HEAVY, BREAST, list(INKS), "iron", patches((1, 1, HELMET, *INKS)), leg=P, boot=P, glove="iron", tool=tool, back=reactor, pads=pauldrons, knee=G, cell=68)


def infantry():
    line = dict(sleeve=C, robe=coat(C, None), glove="iron")
    soldier = lambda head=helmet, chest=CHEST, **k: trooper(chest, list(INKS), patches(head), **{**line, **k})
    h = soldier(tool=RIFLE, back=BEDROLL)
    register("marshal_archer", h, gun(h, grip=(11, 11), fore=5))
    h = soldier(tool=SABRE, front=scutum, back=None, cell=56)
    register("marshal_guard", h, swing(h, rest_deg=-62, at=(10, 12)))
    h = soldier(SURGEON, WHITE, sleeve=W, robe=coat(W, None), back=LAMPS)
    register("marshal_medic", h, heal(h))
    h = soldier(tool=LANCE, back=BOTTLES, front=hose(LANCE), cell=60)
    register("marshal_flamer", h, stream(h, grip=(12, 11), fore=5))
    h = soldier((0, -1, KETTLE, *INKS), ["233344", "233444", "123h34", "122334", "ghhihg"], sleeve="cloth", robe=coat("cloth", None), tool=CARBINE, back=BEDROLL)
    register("marshal_conscript", h, gun(h, grip=(11, 11), fore=4))
    PACK.add("marshal_rigger", 18, 48, rigger(), (15, 8))
    h = heavy(LAUNCHER)
    register("marshal_sapper", h, gun(h, kick=3, fore=7, grip=(11, 11)))


# --- machines ----------------------------------------------------------------------------------------------
def plume(f, pts, w, t=0.0):
    """The regiment's crest, a brush of blue horsehair."""
    n = len(pts)
    pts = [(x + 0.8 * math.sin(2 * math.pi * t + i) * i / n, y) for i, (x, y) in enumerate(pts)]
    stroke(f, pts, w, C, 2.9, 1.3, -0.6, tex=lambda x, y, u, v: -0.9 if (u * 26) % 4 < 1 else 0.4 if (u * 26) % 4 < 2 else 0)


def great_helm(f, x, y, t=0.0):
    """The helmet as big as a room, 21 by 18: a pilot sits behind the slit."""
    q = lambda *ps: [(px + x, py + y) for px, py in ps]
    px = panel(f, q((1, 8), (2, 4), (6, 1), (11, 0), (16, 2), (19, 6), (21, 11), (20, 15), (16, 18), (4, 18), (2, 14)), P, 3.1, 1.6, -0.9)
    seam(f, *q((7, 1), (6, 6)), only=px); seam(f, *q((14, 1), (15, 6)), only=px)
    seam(f, *q((7, 11), (7, 17)), only=px); seam(f, *q((2, 12), (10, 12)), only=px)
    rivets(f, *q((4, 10), (4, 15), (10, 14), (10, 16), (18, 14), (10, 3), (12, 3)))
    # brass brow, the lit T under it
    panel(f, q((5, 7), (20, 7), (22, 9), (5, 9)), G, 3.2, 1.0, -0.6)
    f.paint({(a + x, b + y): (L, 0) for a in range(9, 21) for b in (10, 11, 12)} | {(a + x, b + y): (L, 0) for a in range(14, 18) for b in range(13, 18)})
    k = 5 if math.sin(2 * math.pi * t) > -0.3 else 4
    f.dot(L, 4, *q(*[(a, 11) for a in range(11, 20)])); f.dot(L, k, *q(*[(a, 11) for a in range(15, 19)])); f.dot(L, 3, *q((15, 13), (16, 13), (15, 14))); f.dot(L, 2, *q((15, 15), (16, 14)))


def shoulder(f, x, y):
    """A blue plate with the white pale on it, rimmed in brass."""
    q = lambda *ps: [(px + x, py + y) for px, py in ps]
    px = panel(f, q((1, 5), (3, 1), (7, 0), (11, 1), (13, 5), (13, 10), (0, 10)), C, 3.0, 1.4, -0.8)
    stripe(f, px, (6 + x, 0 + y), (6 + x, 11 + y), 3, W)
    seam(f, *q((10, 1), (11, 9)), only=px)
    panel(f, q((0, 10), (13, 10), (14, 12), (-1, 12)), G, 3.0, 1.2, -0.4)
    f.paint({(a + x, 13 + y): (P, 2 if a < 6 else 3) for a in range(1, 13)})


STRIDER_GUN = Tool([
    "...34445...............",
    "..3445555gh..4..4..4...",
    ".344lmno5hi44444444445h",
    "234ldeno4hi33333333334i",
    "233lcdnn3gh22222222223h",
    ".223kll3.gh..2..2..2...",
    "..122222.f.............",
    "...11.22...............",
], [P, L, G, C], (4, 3), tip=(22, 3))


def strider():
    def leg(f, hip, foot, dark):
        x, y = foot[0], foot[1] - foot[2]
        k = bones(hip, (x - 1, y - 5), 10.5, 10.5)
        f.limb([hip, k], P, 6, dark); f.limb([k, (x - 1, y - 5)], "iron", 4, max(0, dark - 1))
        # greave and kneecap
        a = math.atan2(y - 5 - k[1], x - 1 - k[0])
        n = (-math.sin(a), math.cos(a))
        at = lambda u, v: (k[0] + u * math.cos(a) + v * n[0], k[1] + u * math.sin(a) + v * n[1])
        px = panel(f, [at(0, -3.4), at(0, 2.2), at(8, 1.6), at(9, -2.4)], C, 3 - dark, 0.8, -0.6)
        stripe(f, px, at(0, -0.6), at(9, -0.4), 1.6, W, -1)
        f.ball(k[0], k[1], 2.3, 2.3, G, lo=1, hi=4 - dark)
        panel(f, [(x - 4, y - 4), (x + 2, y - 4), (x + 7, y - 1), (x + 8, y), (x - 6, y), (x - 6, y - 2)], P, 3 - dark, 1.2, -0.9)
        f.dot(P, 1, *[(round(x) + i, round(y) - 1) for i in (0, 4)])

    def draw(feet, d, arm, deg, back, t):
        f = Fig()
        x, y = d
        # stacks and the lamps on them
        for q, h in ((10, 9), (14, 7)):
            panel(f, [(q + x, h + y - 6), (q + 2 + x, h + y - 6), (q + 2 + x, 16 + y), (q + x, 16 + y)], "iron", 3, 1.0, 0)
            f.dot(L, 5 if (t * 2 + q * 0.1) % 1 < 0.6 else 3, (q + x, h - 7 + y), (q + 1 + x, h - 7 + y))
        f.paint(STRIDER_GUN.at((arm[0] + x + 5, arm[1] + y - 3), deg - 5))
        leg(f, (25 + x * 0.5, 27 + y), feet[1], 1)
        panel(f, [(14 + x, 22 + y), (28 + x, 22 + y), (27 + x, 29 + y), (16 + x, 29 + y)], "iron", 2.4, 0.8, -0.8)
        leg(f, (18 + x * 0.5, 27 + y), feet[0], 0)
        great_helm(f, 11 + x, 5 + y, t)
        plume(f, [(28 + x, 6 + y), (22 + x, 2 + y), (15 + x, 2 + y), (10 + x, 7 + y), (7 + x, 14 + y), (6 + x, 20 + y)], (0.8, 2.0, 2.6, 2.7, 2.1, 0.9), t)
        f.paint(STRIDER_GUN.at((arm[0] + x - back, arm[1] + y), deg))
        shoulder(f, 7 + x, 12 + y)
        return f
    G0 = 47
    return walker(draw, STRIDER_GUN, (17, 23), ((15, G0, 0), (28, G0, 0)), ((10, G0, 0), (32, G0, 0)), ((18.0, 0.0), (26.0, 0.5)), 6.5, G0, 5, AIMS)


# --- the siege gun: a barrel slung through the axle of one great wheel ------------------------------------------
def long_gun():
    """The breech with the regiment's plume on it, a lit chamber, then sixteen feet of barrel."""
    rows = [("..mnno", "................", "", "......"),
            (".lmmnnno", "..............", "", "......"),
            ("klmmmnnn", "..............", "", "......"),
            ("klmlmmn", "...............", "hi", ".3444."),
            ("kllkl.3444gh4444hhi", "...", "hi", ".34445"),
            ("kklk.34555hi5555hij4", "44", "hi", "455555"),
            ("kkk.334444ghbcbcghi5", "55", "hi", "5444hd"),
            ("kk..334444ghcdcdghi4", "44", "gh", "4444he"),
            ("k...233333ghbcbcghi3", "33", "gh", "3333hd"),
            ("k....22333gh3333fgh2", "22", "fg", "222333"),
            ("......1222fg2222ffg.", "..", "fg", ".12222"),
            ("....................", "..", "fg", ".1222.")]
    out = []
    for a, tube, band, end in rows:
        a = a.ljust(20, ".")
        t = (tube or ".")[-1]
        out.append(a + t * 6 + (band or "..") + t * 9 + end)
    return Tool(out, INKS, (14, 7), tip=(43, 7))


LONG_GUN = long_gun()


def wheel_of_state(f, cx, cy, r, turn):
    """The wheel: an iron tyre with studs, a brass felloe, eight spokes striped blue and white, a lamp for a hub."""
    cells = {}
    for Y in range(int(cy - r - 1), int(cy + r + 2)):
        for X in range(int(cx - r - 1), int(cx + r + 2)):
            dx, dy = X - cx, Y - cy
            e = math.hypot(dx, dy)
            if e > r + 0.3:
                continue
            a = (math.atan2(dy, dx) - turn) % (2 * math.pi)
            up = -dy / max(1.0, e) * 0.9 + dx / max(1.0, e) * 0.5
            if e > r - 2.6:
                stud = int(a / (2 * math.pi) * 24) % 2 == 0
                cells[X, Y] = (P if e > r - 1.2 and stud else "iron", max(1, min(5, round(2.4 + up + (0.8 if stud and e > r - 1.2 else 0)))))
            elif e > r - 4.4:
                cells[X, Y] = (G, max(1, min(5, round(2.9 + up * 1.2))))
            else:
                k = (a / (2 * math.pi) * 8) % 1.0
                w = min(k, 1 - k) * e * 2 * math.pi / 8
                if w < 1.7:
                    cells[X, Y] = (W, max(2, min(5, round(3.6 + up * 0.7)))) if w < 0.7 else (C, max(1, min(5, round(2.8 + up))))
    f.paint(cells)
    f.paint({q: (G, 4 if q[1] < cy else 2) for q in oval(cx, cy, 4.2, 4.2)}); f.paint({q: (L, 5 if q[1] < cy else 4) for q in oval(cx, cy, 2.2, 2.2)})


def field_gun(f, t, rock, layer, siege):
    """No hull and no turret: one great wheel, a long gun riding over it, a trail behind that ends in a spade."""
    x, y = rock
    q = lambda *ps: [(px + x, py + y) for px, py in ps]
    G0 = 46
    if layer == 0:
        # far wheel, a rim behind the near one
        wheel_of_state(f, 25 + x, 29, 16.0, t * 0.8 + 0.4)
        for (a, b) in list(f.px):
            c = f.px[a, b]
            if isinstance(c, tuple) and c[1] > 1:
                dict.__setitem__(f._px, (a, b), (c[0], c[1] - 1))
        # the trail, a split iron tail; dug in when it fires far
        end = (-12, G0 - 1) if siege else (-9 + x, G0 - 4 + y)
        stroke(f, [(20 + x, 24 + y), (4 + x, 34 + y), end], (2.6, 2.3, 1.9), P, 2.8, 1.2, 0.2)
        stripe(f, {p for p in f.px if p[0] < 8 + x}, (2 + x, 20), (6 + x, 48), 4, C)
        panel(f, [(end[0] - 5, end[1] - 5), (end[0] + 1, end[1] - 6), (end[0] + 4, end[1] + 1), (end[0] - 7, end[1] + 1)], G, 3.0, 1.2, -0.8)
        if siege:
            for s, fx in ((-1, 10), (1, 40)):
                stroke(f, [(21 + s * 5, 30), (21 + s * 12, 34), (fx, G0)], (1.9, 1.8, 1.2), P, 2.7, 1.2, 0.2); panel(f, [(fx - 4, G0 - 2), (fx + 4, G0 - 2), (fx + 5, G0), (fx - 5, G0)], G, 3.0)
        wheel_of_state(f, 21 + x, 29, 17.2, 0 if siege else t * 0.8)
        return
    # the cheek the gun is hung in: blue, with the pale, from the hub up to the trunnion
    px = panel(f, q((15, 11), (25, 11), (24, 28), (18, 28)), C, 3.0, 1.4, -0.7)
    stripe(f, px, (20.5 + x, 6 + y), (21 + x, 31 + y), 3, W)
    f.paint({z: (G, 4 if z[1] < 11 + y else 2) for z in oval(20 + x, 11 + y, 3.6, 3.6)}); f.paint({z: (L, 5 if z[1] < 11 + y else 4) for z in oval(20 + x, 11 + y, 1.6, 1.6)})
    f.paint({z: (G, 4 if z[1] < 29 else 2) for z in oval(21 + x, 29, 3.6, 3.6)}); f.dot(L, 5, (21 + x, 28), (21 + x, 29), (22 + x, 28)); f.dot(L, 4, (22 + x, 29))


# --- the great organ: what the War Engine is ---------------------------------------------------------------------
def pipe(f, x, y0, y1, w, k, hot=0.0, t=0.0):
    """One pipe, which is a mortar: a bell of brass at its mouth, a lit slot at its foot."""
    cells = {}
    for y in range(y0, y1 + 1):
        for i in range(w):
            u = i / max(1.0, w - 1.0)
            s = (2, 3, 4, 5, 4, 3)[min(5, int(u * 5.99))] if w > 3 else (2, 4, 3)[min(2, i)]
            cells[x + i, y] = (P if k % 2 == 0 else "brass", max(1, min(5, s - (1 if k % 2 else 0))))
    f.paint(cells)
    f.paint({(x + i, y0 - 1): (G, 4) for i in range(-1, w + 1)} | {(x + i, y0 - 2): (G, 5 if i > w // 2 else 3) for i in range(-1, w + 1)})
    f.dot(L if hot < 0.5 else W, 5 if hot else 1, *[(x + i, y0 - 2) for i in range(w)])
    m = y1 - 6
    f.dot(L, 5 if math.sin(2 * math.pi * (t + k * 0.13)) > -0.2 else 3, *[(x + i, m) for i in range(1, w - 1)]); f.dot(L, 3, *[(x + i, m + 1) for i in range(1, w - 1)])
    f.dot(P, 1, *[(x + i, m - 1) for i in range(1, w - 1)])


def great_organ(t=0.0, i=None, d=(0, 0), shot=None):
    """A cathedral's organ, marching. Its pipes are its guns; twelve steel legs in blue greaves carry it in step."""
    f = Fig()
    x, y = d
    G0 = 72
    q = lambda *ps: [(px + x, py + y) for px, py in ps]

    def boots(row, dark):
        for n in range(6):
            base = 7 + n * 11 + row * 5
            ph = (n % 2) * 0.5 + row * 0.25
            if i is None:
                dx, up = 0.0, 0.0
            else:
                k = (i / 8.0 + ph) % 1.0
                dx, up = (3.6 * (1 - 4 * k), 0.0) if k < 0.5 else (3.6 * (2 * (k - 0.5) * 2 - 1), 4.0 * math.sin(math.pi * (k - 0.5) * 2))
            foot = (base + dx, G0 - up)
            knee = (base + 3 + dx * 0.6, 59 + y - up * 0.6)
            f.limb([(base + x, 50 + y), knee], "iron", 4, 1 + dark); f.limb([knee, (foot[0], foot[1] - 3)], "iron", 3, dark)
            px = panel(f, [(knee[0] - 2, knee[1] - 2), (knee[0] + 3, knee[1] - 2), (foot[0] + 3, foot[1] - 4), (foot[0] - 1, foot[1] - 4)], C, 3.0 - dark, 1.0, -0.6)
            stripe(f, px, (knee[0] + 0.5, knee[1] - 2), (foot[0] + 1, foot[1] - 3), 1.6, W)
            panel(f, [(foot[0] - 2, foot[1] - 2), (foot[0] + 3, foot[1] - 2), (foot[0] + 6, foot[1]), (foot[0] - 3, foot[1])], P, 3.0 - dark, 1.2, -0.6)
    boots(1, 1)
    # the case: blue panels, white pales, brass between, buttresses that fly out behind
    for a, h in ((-6, 30), (-1, 22)):
        stroke(f, [(a + x, 52 + y), (a - 1 + x, h + 14 + y), (9 + x, h + y)], (1.6, 1.5, 1.2), P, 2.8, 1.2, 0)
    # pipes, back row then front, a rising wing of them with the tallest in the middle
    row = [(4, 30, 4), (9, 21, 4), (14, 12, 5), (20, 4, 5), (26, -5, 6), (33, -13, 7), (41, -6, 6), (48, 3, 5), (54, 11, 5), (60, 20, 4), (65, 28, 4)]
    for k, (a, top, w) in enumerate(row):
        kick = 0
        if shot is not None:
            kick = max(0, 4 - abs(k - shot) * 2)
        pipe(f, a + x, top + kick + y, 46 + y, w, k, 1.0 if shot is not None and abs(k - shot) < 1.5 else 0.0, t)
        if shot is not None and abs(k - shot) < 1:
            for n in range(9):
                r = 2 * math.pi * n / 9
                f.dot(L if n % 2 else W, 5, (round(a + w / 2 + x + (5 + n % 3) * math.cos(r)), round(top - 7 + y + 4 * math.sin(r))))
    # two swags of brass that hold them, curved like a lyre
    for h, dk in ((30, 0), (41, 0)):
        stroke(f, [(3 + x, h + 6 + y), (18 + x, h - 1 + y), (36 + x, h - 5 + y), (54 + x, h - 1 + y), (70 + x, h + 6 + y)], (1.0, 1.3, 1.6, 1.3, 1.0), G, 3.1, 1.2, 0.2)
    px = panel(f, q((0, 44), (6, 41), (68, 41), (74, 44), (71, 54), (3, 54)), C, 3.0, 1.2, -0.7)
    for a in (11, 23, 37, 51, 63):
        stripe(f, px, (a + x, 40 + y), (a + x, 55 + y), 4, W)
    for a in (17, 30, 44, 57):
        seam(f, *q((a, 42), (a, 54)), only=px)
        pane(f, q((a - 2, 46), (a + 2, 46), (a + 2, 51), (a - 2, 51)), L, t, G)
    panel(f, q((-1, 41), (75, 41), (75, 42), (-1, 42)), G, 3.2, 1.2, 0); panel(f, q((1, 54), (73, 54), (72, 56), (2, 56)), G, 3.0, 1.2, -0.3)
    # a rose window over the keys
    c = (37 + x, 27 + y)
    f.paint({z: (G, 4 if z[1] < c[1] else 2) for z in oval(c[0], c[1], 7.4, 7.4)})
    rose = {}
    for z in oval(c[0], c[1], 5.8, 5.8):
        a = math.atan2(z[1] - c[1], z[0] - c[0]) + t * 0.4
        e = math.hypot(z[0] - c[0], z[1] - c[1])
        rose[z] = (L, 0) if e > 2 and abs(math.sin(a * 4)) < 0.28 else (L, 5 if e < 1.8 else 4 if int(a * 4 / math.pi) % 2 else 3)
    f.paint(rose)
    # colours at both ends
    pennon(f, 73 + x, 44 + y, 5, 13, C, t, (W, [(2, j) for j in range(1, 11)])); pennon(f, -5 + x, 44 + y, 5, 13, C, t + 0.3, (W, [(2, j) for j in range(1, 11)]))
    boots(0, 0)
    return f


def organ_frames():
    A = {"idle": [great_organ(k / 4.0, None, (0, (0, 0, 1, 1)[k])) for k in range(4)], "walk": [great_organ(k / 8.0, k, (0, (0, -1, -1, 0)[k % 4])) for k in range(8)]}
    tips = []
    for n in range(5):
        tips.append((37, -16))
        A["hold@%d" % n] = [great_organ(0.0)]
        A["hit@%d" % n] = [great_organ(0.2, None, (0, 1), 5), great_organ(0.4, None, (0, 1), 3), great_organ(0.6, None, (0, 0), 7)]
    return A, tips[2], {"tips": tips, "stack_tip": (37, -16)}


def build():
    core.PACK.dress = core.HUMAN_DRESS
    infantry()
    add("marshal_walker", 49, 128, centred(strider(), 49, 21.5))
    add("marshal_howitzer", 48, 148, centred(aimed(field_gun, (20, 9), LONG_GUN, kick=5, extra="siege"), 48, 22))
    add("marshal_war_engine", 74, 176, centred(organ_frames(), 74, 37))
    # what stands: his guns and his base, in the same blue
    import humans_new, missions, structures
    wear = {"steel": P, "iron": "mech_dark", "stone": "mech_dark", "gold": G, "red": C, "velvet": C, "orange": L, "fire": L, "leather": G}
    borrowed("marshal", ("mortar",), wear, structures.build)
    borrowed("marshal", ("autogun",), wear, humans_new.build)
    borrowed("marshal", ("citadel", "pod_bay", "pod"), {**wear, "fire": "fire"}, missions.build)


KINDS = ["marshal_rigger", "marshal_archer", "marshal_guard", "marshal_medic", "marshal_flamer", "marshal_conscript", "marshal_sapper", "marshal_walker", "marshal_howitzer", "marshal_war_engine", "marshal_autogun", "marshal_mortar", "marshal_citadel", "marshal_pod_bay", "marshal_pod"]
