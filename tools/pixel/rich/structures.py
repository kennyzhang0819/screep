"""What the Humans pack builds and defends (turrets, stone, the hive), and the zombies that come for it."""
import math
from core import Fig, Tool, PACK, rnd
from rig import Human, Pose, SMALL, GIANT, AIMS, lunge


# --- turrets, 20 px, on the plate the game draws ---------------------------------------------------
def base(f, dy=0):
    f.g(3, 15 + dy, [
        " 344334433443 ",
        "23333233323334",
        "12222122212223",
        " 111111111111 ",
    ], "stone")
    f.dot("gold", 3, (5, 16 + dy), (14, 16 + dy))


def turret(kind, gun, pivot, body, kick=2, n=20, cell=44):
    A, tips = {"idle": []}, []

    def frame(aim, back=0.0, t=0.0, hot=0):
        f = Fig()
        a = math.radians(aim)
        base(f)
        body(f, 0, t, hot)
        hand = (pivot[0] - back * math.cos(a), pivot[1] - back * math.sin(a))
        f.paint(gun.at(hand, aim))
        body(f, 1, t, hot)
        return f, gun.turn(gun.tip, hand, aim)
    for i, aim in enumerate(AIMS):
        tips.append(frame(aim)[1])
        A["hold@%d" % i] = [frame(aim, t=k / 4.0)[0] for k in range(4)]
        A["hit@%d" % i] = [frame(aim, kick, hot=2)[0], frame(aim, kick * 0.5, hot=1)[0], frame(aim, 0.3)[0]]
    A["idle"] = A["hold@2"]
    m = {"aims": [[round(x + 0.5 - n / 2, 1), round(y + 0.5 - n / 2, 1)] for x, y in tips]}
    PACK.add(kind, n, cell, A, tips[2], **m)


def turrets():
    G1 = Tool(["..344....", "334444433", "223333hij", "112222ghi", "..122.fg."], ["steel", "steel", "gold"], (2, 2), tip=(9, 2.5))

    def pot(f, layer, t, hot):
        if layer:
            return
        f.g(3, 5, [
            " qrsssssr ",
            "pqqrrrrrrs",
            " ghhiiiih ",
            "fghhiiijih",
            "fghhiiiihh",
            "fgghhiihhh",
            "ffghhhhhhg",
            " fgghhhhg ",
            "  ffgggg  ",
            "  1222221 ",
        ], "iron", "iron", "gold", "steel", "steel", rim=True)
        k = int(t * 4) % 4
        f.dot("gold", 5, (6, 11 - k)); f.dot("gold", 4, (9, 9 - (k + 2) % 4))
    turret("glue", G1, (10, 9), pot, kick=1)

    G2 = Tool(["...33.....", "3444444344", "2333h33334", "1222g22223", "...1......"], ["iron", "iron", "gold"], (1, 2), tip=(10, 2))

    def boiler(f, layer, t, hot):
        if layer:
            return
        f.ball(8, 9.5, 5.2, 5.4, "red", lo=1, hi=4)
        f.g(4, 9, ["123323321"], "gold"); f.g(6, 2, ["344", "233"], "iron")
        k = int(t * 4) % 2
        f.g(6, 11, ["bcde", "abcd"] if k else ["bdec", "abdc"], "iron", "fire", rim=True)
    turret("flame", G2, (10, 7), boiler, kick=1)

    TUBE = Tool(["3444h4444h455", "2344g4444g555", "2333g3333g444", "1222f2222f333", ".111f1111f222"], ["iron", "iron", "gold"], (1, 2.5), tip=(12, 2.5))

    def cradle(f, layer, t, hot):
        if layer == 0:
            f.limb([(13, 15), (11, 9)], "steel", 2, 1)
            return
        f.limb([(4, 15), (8, 9)], "steel", 2)
        f.ball(7.5, 12.5, 2.3, 2.3, "gold", lo=1, hi=4)
    A_, tips = {}, []

    def mortar(back=0.0, t=0.0):
        f = Fig()
        base(f)
        cradle(f, 0, t, 0)
        a = math.radians(-58)
        f.paint(TUBE.at((6 - back * math.cos(a), 13 - back * math.sin(a)), -58))
        cradle(f, 1, t, 0)
        return f
    PACK.add("mortar", 20, 44, {"idle": [mortar()], "hit": [mortar(3), mortar(2), mortar(0.7)]}, TUBE.turn(TUBE.tip, (6, 13), -58))

    LENS = Tool(["..344444.344.", "234444444dee4", "123333cd3cde5", "122222bc2bcd4", ".111111..122."], ["steel", "pink"], (3, 2), tip=(13, 2))

    def yoke(f, layer, t, hot):
        if layer:
            f.g(8, 8, ["3444", "2dd3", "2bc3", "1222"], "iron", "pink", rim=True)
            return
        f.g(6, 10, ["  3444  ", " 233334 ", " 122223 ", "12222223", "11111122"], "iron", rim=True)
    turret("laser", LENS, (10, 8), yoke, kick=1)

    def coil(t, hot):
        f = Fig()
        base(f)
        f.g(5, 5, [
            "   344   ",
            " ghiijh  ",
            "  12221  ",
            " ghiiijh ",
            "  12221  ",
            "fghiiijhg",
            "  12221  ",
            "fghhiiihg",
            " 1222222 ",
            "233334443",
        ], "iron", "iron", "gold", rim=True)
        f.ball(9, 2.6, 3.4, 3.2, "cyan", lo=2 + (hot > 0), hi=5)
        f.dot("cyan", 5, (8, 1), (8, 2), (9, 1))
        for i in range(2 + hot):
            a = t * 2 * math.pi + i * 2.4
            x, y = 9 + 5.4 * math.cos(a), 3 + 3.6 * math.sin(a)
            f.dot("cyan", 5, (round(x), round(y))); f.dot("cyan", 3, (round(x + 1), round(y + (1 if i % 2 else -1))))
        return f
    PACK.add("lightning", 20, 44, {"idle": [coil(k / 6.0, 0) for k in range(6)], "hit": [coil(0.1, 3), coil(0.4, 2), coil(0.7, 1)]}, (9, 1))

    for i, k in enumerate(("stone",)):
        f = Fig()
        f.ball(8, 9, 6.6, 5.6, "stone", tex=lambda x, y: (-1 if rnd(x // 2, y // 2, 9) < 0.3 else 0.8 if rnd(x // 3, y // 2, 4) > 0.75 else 0), rim=False)
        f.g(3, 11, ["1  1", " 11 1", "   1"], "stone")
        f.dot("leaf", 3, (4, 5), (5, 4), (11, 5)); f.dot("leaf", 2, (4, 6), (12, 6))
        PACK.add(k, 16, 16, {"idle": [f]}, (8, 8))


# --- the hive ------------------------------------------------------------------------------------
def bricks(f, x0, y0, x1, y1, ramp, w=5, h=3, bias=0.0):
    for y in range(y0, y1 + 1):
        row = (y - y0) // h
        for x in range(x0, x1 + 1):
            u = x - x0 + (row % 2) * (w // 2)
            if (y - y0) % h == h - 1 or u % w == w - 1:
                s = 1
            else:
                s = 2.6 + (rnd(u // w, row, 11) - 0.5) * 1.6 + (0.7 if (y - y0) % h == 0 else 0.0) + 0.5 - 1.1 * (x - x0) / max(1, x1 - x0) + bias
            f.put(x, y, ramp, max(1, min(4, round(s))))


def hive():
    """A citadel: brick towers under spires, a rose window of light, a gate of force, a skull over it."""
    def spire(f, x, y, h, w=7):
        f.dot("gold", 5, (x + w // 2, y - 3)); f.dot("gold", 4, *[(x + w // 2 + i, y - 2) for i in (-1, 0, 1)]); f.dot("gold", 3, (x + w // 2, y - 1))
        for j in range(h):
            half = (j + 1) * (w / 2.0) / h
            for i in range(w):
                u = i - (w - 1) / 2.0
                if abs(u) <= half:
                    f.put(x + i, y + j, "navy", 4 if u > half * 0.2 else 3 if u > -half * 0.5 else 2)

    def frame(k, back=0):
        f = Fig()
        bricks(f, 8, 15, 27, 32, "stone", bias=0.3)
        bricks(f, 11, 7, 24, 16, "stone", w=4, bias=0.5)
        spire(f, 13, -5, 11, 10)
        f.g(11, 6, ["ghhiihhhhiihhh"], "stone", "steel", "gold")
        for x0 in (1, 26):
            bricks(f, x0, 12, x0 + 8, 32, "stone", w=4, bias=0.7 if x0 == 1 else 0.3)
            spire(f, x0, 2, 9, 9)
            f.g(x0 - (x0 == 1), 11, ["ghhiihhiih", " 11111111 "], "stone", "steel", "gold")
            f.g(x0 + 3, 14, [" d ", "cde", "cee", "cde", "bcd"], "iron", ("fire", "orange", "fire", "fire")[k])
        for y in range(13, 33):
            f.dot("stone", 0, (10, y), (25, y))
        # rose window, turning
        for y in range(9, 16):
            for x in range(14, 22):
                d = math.hypot(x - 17.5, y - 12)
                if d <= 3.9:
                    a = math.atan2(y - 12, x - 17.5) + k * math.pi / 12
                    f.put(x, y, "gold" if d > 3.0 else "cyan", 3 if d > 3.0 else 5 if d < 1 else 4 if math.cos(a * 6) > 0 else 2)
        # gate: gilded arch, a skull for a keystone, a field that shimmers
        f.g(12, 19, [
            "   ghiihg   ",
            "  gh    hg  ",
            " gh      hg ",
            " gh      hg ",
            "gh        hg",
            "gh        hg",
            "gh        hg",
            "gh        hg",
            "gh        hg",
            "gh        hg",
            "gh        hg",
            "gh        hg",
            "gh        hg",
            "gh        hg",
        ], "stone", "cyan", "gold")
        for y in range(20, 33):
            for x in range(14, 22):
                w = 2 if y == 20 else 1 if y < 23 else 0
                if 14 + w <= x <= 21 - w:
                    f.put(x, y, "cyan", 5 if (y + k * 2) % 7 == 0 else 3 if (x + y + k) % 3 == 0 else 2 if abs(x - 17.5) < 2.6 else 1)
        f.g(15, 17, [" WWWW ", "WWWWWW", "W#WW#W", "WWWWWW", " W##W ", " W W W"], "bone", rim=True)
        for x in (3, 28):
            w = (0, 1, 0, -1)[k]
            f.g(x, 20, ["hijij", "bcddc", "bhhhd", "bchcd", "bchcc", "bccdc", "bccdc"], "stone", "blue", "gold")
            f.g(x + max(0, w), 27, ["bccc", "b cb"], "stone", "blue", "gold")
        # the gun on the right tower
        f.g(27 - back, 7, ["34444h3445", "3bcdcg4445", "2bcbbg3334", " 1111f1223"], "iron", "cyan", "gold", rim=True)
        for x in range(1, 35):
            if f.px.get((x, 32), ("",))[0] == "stone":
                f.dot("stone", 1, (x, 32))
        return f
    PACK.add("hive", 36, 56, {"idle": [frame(k) for k in range(4)], "hit": [frame(0, 3), frame(0, 2), frame(0, 1)]}, (37, 8))


# --- the infested: three, so a crowd is not one face ---------------------------------------------------
def zombies():
    ROT = [
        " bcdddd",
        " bcdW#d",
        " bcdd#dd",
        " bbg#cdd",
        "  abb#",
    ]

    def zhead(*hair):
        def fn(f, x, y, p):
            jaw = 1 if p.kw.get("jaw") else 0
            f.g(x + 2, y + 3, ROT, "iron", "rot", "red", rim=True)
            if jaw:
                f.g(x + 4, y + 7, ["#g##", "bccc"], "iron", "rot", "red")
            for q in hair:
                if callable(q):
                    q(f, x, y, p)
                    continue
                f.g(x + q[0], y + q[1], q[2], *q[3:])
        return fn
    mop = (1, -1, ["   2 34 2", "  123344", " 12233433", " 1123    ", " 112", " 11", " 1"], "dusk")
    cap = (1, 0, ["    344", "  2344455", " 12333445", " 122AAA", " 12Ade", " 122A", "  112"], "steel", "red")
    bald = (3, 1, ["  bccd", " bckld4", " bbll"], "rot", "rot", "red", "pink")
    def halter(f, x, y, p):
        # A ring of light round the brow: someone else is looking out.
        f.g(x + 1, y + 1, ["  bccd", " bcccdd", "deeedeed", " bc"], "rot", "rot", rim=True)
        f.g(x + 1, y + 3, ["bddeddee"], "steel", "cyan")
        f.dot("cyan", 5, (x + 6, y + 5), (x + 2, y), (x + 8, y))
    shirts = ["bcddcc", "abhgdc", "ab#gcc", "abccdc", "ab#bcc", "a.bb.b"]
    vest = ["233445", "12gh44", "1bcd34", "12gg33", "ab#gcc", "a.bbcb"]

    def growths(kind):
        def fn(f, dx, dy, p):
            # What wears them: boils on the back and a feeler that never stops moving.
            s = math.sin(2 * math.pi * p.t)
            f.ball(5.5 + dx, 9.5 + dy, 2.4, 2.6, "purple" if kind != "thrall" else "cyan"); f.dot("leaf", 5, (5 + dx, 9 + dy)); f.dot("leaf", 3, (6 + dx, 10 + dy))
            if kind != "basic_b":
                pts = [(5 + dx, 8 + dy), (2 + dx, 5 + dy + s), (3 + dx + s, 1 + dy), (6 + dx + s * 2, -1 + dy)]
                f.limb(pts, "purple" if kind != "thrall" else "cyan", 1, 0); f.dot("bone", 5, (round(7 + dx + s * 2), round(-1 + dy)))
        return fn
    for kind, hair, tor, r, leg in (("basic", mop, shirts, "purple", "dusk"), ("basic_b", cap, vest, "rot", "iron"), ("basic_c", bald, shirts, "leather", "olive"), ("thrall", halter, shirts, "navy", "navy")):
        h = Human(SMALL, tor, ["steel" if kind == "basic_b" else "iron", r, "red"], r, zhead(hair), leg=leg, boot="rot", glove="rot", back=growths(kind))
        h.geo = dict(SMALL, step=2.6)
        g = h.geo

        def carry(k, bob):
            # A lurch: the whole trunk tips forward on one leg and hauls the other after it.
            s = math.sin(2 * math.pi * k)
            d = (1 if s > 0.3 else 0, bob + (1 if s < -0.6 else 0))
            return Pose(d=d, head=(1 if s > 0.5 else 0, 0), hand=(15 + s, 9 + d[1] + s * 0.8), hand2=(16 - s, 10 + d[1] - s * 0.8))
        st = lambda **k: h.draw(Pose(**k))
        A = {
            "idle": [st(hand=(14, 10), hand2=(15, 11)), st(d=(0, 1), hand=(14, 11), hand2=(15, 12), t=0.5)],
            "walk": h.walk(carry),
            "wind": [st(d=(-1, 0), hand=(9, 4), hand2=(13, 4), jaw=1, t=0.1), st(d=(-2, 0), head=(-1, 0), hand=(6, 2), hand2=(12, 1), jaw=1, t=0.2)],
            "hit": [st(d=(2, 0), feet=lunge(g, 0.6), head=(1, 0), hand=(16, 5), hand2=(18, 6), jaw=1, t=0.5),
                    st(d=(3, 1), feet=lunge(g, 1.0), head=(1, 1), hand=(18, 10), hand2=(19, 11), t=0.6),
                    st(d=(3, 1), feet=lunge(g, 1.0), head=(1, 1), hand=(16, 14), hand2=(18, 14), t=0.8)],
            "rest": [st(d=(1, 1), feet=lunge(g, 0.4), hand=(14, 13), hand2=(15, 13), t=1.0)],
        }
        PACK.add(kind, 20, 48, A, (18, 9))


# --- the heavy one: a dockhand swollen to twice a man, scrap hull bolted into the flesh ---------------
def brute(kind="brute", light="purple", paint="iron", eye="fire"):
    CHEST = [
        "22334444555",
        "2h3334443h5",
        "22333b44445",
        "2h33bcc34h4",
        "12233b33444",
        "abccddccddd",
        "abbklcccdcc",
        "abbbkbcccbb",
        " abbbbbbbb ",
    ]

    def head(f, x, y, p):
        jaw = 1 if p.kw.get("jaw") else 0
        # a riveted bucket for a skull, one eye alight in the slot, the jaw bare
        f.g(x + 3, y + 2, ["  34445 ", " 3444455", " 2h33344", " 2000000", " 200hi00", " 22h3344"], paint, "rot", eye, rim=True)
        f.g(x + 4, y + 8 + jaw, ["bccdde", " W#W#W", " abbcc"], "iron", "rot", rim=True)
        if jaw:
            f.g(x + 5, y + 8, ["#####"], "iron")

    def back(f, dx, dy, p):
        s = math.sin(2 * math.pi * p.t)
        f.ball(9 + dx, 13 + dy, 6.6, 6.2, light, tex=lambda x, y: -1 if rnd(x // 2, y // 2, 5) < 0.3 else 0)
        for x, y in ((6, 9), (4, 13), (9, 8)):
            f.ball(x + dx, y + dy, 1.7, 1.7, "leaf", lo=2, hi=5)
        for i, (a, b) in enumerate(((3, 2), (8, -1))):
            f.limb([(7 + i * 2 + dx, 9 + dy), (a + dx - s, 6 + dy), (a + dx + s * 1.5, b + 1 + dy)], light, 2, 0)
            f.dot("bone", 5, (round(a + dx + s * 1.5), round(b + dy)))

    def plates(f, dx, dy, p, far):
        if far:
            f.g(19 + dx, 11 + dy, [" 344 ", "33445", "2h334", " 223 "], paint, "rot", "gold", rim=True)
            return
        f.g(3 + dx, 11 + dy, ["   3444  ", " 33h4455 ", "233444h55", "2h3334445", "223h33344", "11222h33 ", "  1122   "], paint, "rot", "gold", rim=True)
        f.dot("orange", 2, (6 + dx, 14 + dy), (7 + dx, 15 + dy), (10 + dx, 13 + dy)); f.dot("orange", 1, (6 + dx, 15 + dy))
    h = Human(GIANT, CHEST, ["iron", "rot", "gold", "red"], "rot", head, leg="dusk", boot="iron", glove="rot", back=back, pads=plates, knee="iron", cell=80)
    h.geo = dict(GIANT, step=3.4, arm=4)
    g = h.geo
    P = lambda x, y: (x * g["map"][0] + g["map"][1], y * g["map"][2] + g["map"][3])

    def carry(k, bob):
        s = math.sin(2 * math.pi * k)
        return Pose(d=(1 if s > 0.3 else 0, bob), hand=P(12 + s * 1.4, 13 + bob), hand2=P(15 - s * 1.4, 12.5 + bob))
    st = lambda **k: h.draw(Pose(**k))
    A = {
        "idle": [st(hand=P(12, 13), hand2=P(15, 12.5)), st(d=(0, 1), hand=P(12, 13.7), hand2=P(15, 13.2), t=0.5)],
        "walk": h.walk(carry),
        "wind": [st(d=(-1, 0), hand=P(8, 4), hand2=P(12, 3), jaw=1, t=0.1), st(d=(-2, -1), hand=P(6, 0), hand2=P(11, -1), jaw=1, t=0.2)],
        "hit": [st(d=(2, 0), feet=lunge(g, 0.7), hand=P(15, 4), hand2=P(18, 5), jaw=1, t=0.4),
                st(d=(4, 2), feet=lunge(g, 1.3), head=(1, 1), hand=P(17, 13), hand2=P(19, 13), jaw=1, t=0.6),
                st(d=(4, 2), feet=lunge(g, 1.3), head=(1, 1), hand=P(16, 15), hand2=P(18, 15), t=0.8)],
        "rest": [st(d=(2, 1), feet=lunge(g, 0.6), hand=P(14, 14), hand2=P(16, 14), t=0.9), st(hand=P(12, 13), hand2=P(15, 12.5), t=1.0)],
    }
    PACK.add(kind, 30, 80, A, P(18, 10))


def build():
    turrets()
    hive()
    zombies()
    brute()
    brute("thrall_brute", "cyan", "navy", "cyan")


KINDS = ["glue", "flame", "mortar", "laser", "lightning", "stone", "hive", "basic", "basic_b", "basic_c", "brute", "thrall", "thrall_brute"]
