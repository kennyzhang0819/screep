"""What the Humans pack builds and defends (turrets, stone, the hive's crystal and its shot), and the zombies that come for it."""
import math
import fx
from PIL import Image
from core import Fig, Tool, PACK, RAMPS, rgb, rnd
from rig import Human, Pose, SMALL, AIMS, lunge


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


# --- the hive: a living crystal -------------------------------------------------------------------
RAMPS["crystal"] = ["#0d2350", "#1c4c94", "#1f8ac0", "#45cbe2", "#aef4f6", "#ffffff"]
RAMPS["depth"] = ["#171242", "#33308c", "#3f62c4", "#45cbe2", "#aef4f6", "#ffffff"]
TOP = (23.5, -13)
# The great shard's facets: corners, which way it faces (degrees round from the front), its own tone.
_P = {"T": TOP, "a": (14, 5), "d": (33.4, 1), "b": (19, 10), "c": (29, 6), "e": (12.6, 24), "h": (35, 18), "f": (18, 29), "g": (29.6, 23),
      "i": (15.4, 42), "l": (32, 42), "j": (20, 42), "k": (28, 42)}
FACETS = [("Tab", -60, 2.5), ("Tbc", 0, 3.7), ("Tcd", 60, 3.0), ("abfe", -70, 1.9), ("bcg", 10, 3.2), ("bgf", -15, 2.6), ("cdhg", 65, 2.4),
          ("efji", -60, 1.2), ("fgkj", 0, 2.1), ("ghlk", 60, 1.5)]


def inside(p, poly):
    hit = False
    for (ax, ay), (bx, by) in zip(poly, poly[1:] + poly[:1]):
        if (ay > p[1]) != (by > p[1]) and p[0] < (bx - ax) * (p[1] - ay) / (by - ay) + ax:
            hit = not hit
    return hit


def line(a, b):
    n = max(1, round(max(abs(b[0] - a[0]), abs(b[1] - a[1]))))
    return [(math.floor(a[0] + (b[0] - a[0]) * i / n + 0.5), math.floor(a[1] + (b[1] - a[1]) * i / n + 0.5)) for i in range(n + 1)]


def great_shard(f, ph, hot):
    """Flat facets, a light that turns inside and is bent at every edge."""
    cells, face = {}, {}
    for n, (names, az, tone) in enumerate(FACETS):
        poly = [_P[c] for c in names]
        turn = math.cos(math.radians(az) - ph)
        for y in range(-14, 42):
            for x in range(8, 40):
                if (x, y) in cells or not inside((x + 0.01, y + 0.01), poly):
                    continue
                s = tone + 0.75 * turn
                # The core, seen a little displaced through each facet.
                dx = x - (23.5 + 6 * math.sin(ph) + (n % 3 - 1) * 1.5)
                q = abs(dx) / 4.5 + abs(y - 16 - (n * 5 % 4)) / 19.0
                front = 0.6 + 0.4 * math.cos(ph)
                s += 1.6 * front if q < 0.5 else 0.8 * front if q < 1.0 else 0.0
                s = max(1, min(5, round(s + hot)))
                cells[x, y] = ("depth" if names in ("efji", "abfe", "ghlk") and s < 3 else "crystal", s)
                face[x, y] = n
    f.paint(cells)
    # Cut edges catch the light, the long ones most.
    for e, up in (("ab", 1), ("bc", 2), ("cd", 1), ("bg", 1), ("ef", 1), ("fg", 1), ("gh", 1), ("fj", 1), ("gk", 1), ("bf", 1), ("cg", 2), ("Tb", 1), ("Tc", 2)):
        for q in line(_P[e[0]], _P[e[1]]):
            if q in cells:
                f.put(q[0], q[1], cells[q][0] if cells[q][1] + up < 3 else "crystal", min(5, cells[q][1] + up))


def shard(f, foot, tip, w, tone, ph, hot, ramp="crystal"):
    """A lesser crystal: three faces and a cut crown, along the line from foot to tip."""
    ax, ay = tip[0] - foot[0], tip[1] - foot[1]
    L = math.hypot(ax, ay)
    ux, uy = ax / L, ay / L
    cells = {}
    for y in range(int(min(foot[1], tip[1])) - 2, int(max(foot[1], tip[1])) + 3):
        for x in range(int(min(foot[0], tip[0]) - w) - 1, int(max(foot[0], tip[0]) + w) + 2):
            t = ((x - foot[0]) * ux + (y - foot[1]) * uy) / L
            v = -(x - foot[0]) * uy + (y - foot[1]) * ux
            if not 0 <= t <= 1.02:
                continue
            wide = w / 2.0 * (0.75 + 0.25 * t / 0.62 if t < 0.62 else max(0.12, (1.02 - t) / 0.4))
            if abs(v) > wide:
                continue
            u = v / wide
            n = 0 if u < -0.25 else 1 if u < 0.45 else 2
            s = tone + (-0.8, 0.9, 0.1)[n] + (0.9 if t > 0.66 + 0.1 * u else 0) - (0.8 if t < 0.25 else 0)
            s += 0.6 * math.cos((n - 1) * 1.1 - ph)
            if -0.25 <= u < -0.25 + 1.0 / wide and w > 4:
                s += 1
            s = max(1, min(5, round(s + hot)))
            cells[x, y] = ("depth" if s < 3 and (n == 0 or ramp == "depth") else "crystal", s)
    f.paint(cells)


RUNES = [["d d", "ddd", " d "], [" dd", "dd ", " d "], ["ddd", " d ", "d d"], ["dd ", " dd", " d "]]
FLOAT = [(4, 1, 2, 0.0), (43, -4, 2, 2.1), (9, -8, 1, 4.0), (37, -10, 1, 1.0), (49, 14, 1, 3.4), (-3, 15, 1, 5.2)]
CLAW = ["     j", "   ijh", "  ijg ", " iig  ", " ih   ", "hih   ", "hig   ", "hih   ", "ghih  ", "fghg  "]


def splinters(f, k, hot):
    for x, y, r, at in FLOAT:
        y += round(1.6 * math.sin(k * math.pi / 4 + at))
        x += round(3 * hot * (1 if x > 24 else -1)) if y < 10 else 0 # blown aside by a shot
        lit = math.cos(k * math.pi / 4 - at) > 0.2 or hot > 1
        rows = [" 4 ", "245", "245", "134", "134", " 2 "] if r == 1 else ["  4 ", " 45 ", "2455", "2455", "1345", "1344", " 34 ", "  2 "]
        f.g(x - r, y - 3, [q.replace("2", "3").replace("1", "2") if lit else q for q in rows], "crystal", rim=True)


def cradle_back(f):
    for y in range(29, 40):
        for x in range(2, 46):
            d = ((x - 23.5) / 21.5) ** 2 + ((y - 36) / 6.0) ** 2
            if d <= 1:
                f.put(x, y, "gold" if d > 0.84 and y < 36 else "stone", 2 if d > 0.84 and y < 36 else 1)


def cradle_front(f, k, hot):
    """A ring of carved blocks under a gilt lip, a rune in each lit in turn, and gilt claws that grip the crystal."""
    cells = {}
    joints = (4, 11, 18, 29, 36, 43)
    for x in range(1, 47):
        u = (x - 23.5) / 22.5
        bow = math.sqrt(max(0, 1 - u * u))
        lip, foot = round(35 + 3.4 * bow), round(41 + 6.4 * bow)
        for y in range(lip, min(46, foot) + 1):
            j, up = y - lip, min(46, foot) - y
            if j < 2:
                c = ("gold", (4 if abs(u + 0.1) < 0.45 else 3) if j == 0 else 2)
            elif up < 2:
                c = ("stone", 4 - (abs(u) > 0.6) if up == 1 else 2)
            else:
                c = ("stone", 0 if x in joints else 3 if x - 1 in joints or j == 2 and abs(u) < 0.7 else 2)
            cells[x, y] = c
    f.paint(cells)
    for i, x in enumerate((7, 13, 32, 38)):
        lit = (k // 2) % 4 == i or hot > 0.4
        y = round(35 + 3.4 * math.sqrt(1 - ((x + 1 - 23.5) / 22.5) ** 2)) + 3
        for j, row in enumerate(RUNES[i]):
            f.dot("crystal", 5 if lit and j == 1 else 4 if lit else 3, *[(x + q, y + j) for q, ch in enumerate(row) if ch == "d"])
    # The keystone: a gilt gothic arch round a drop of the same light.
    f.g(19, 34, [
        "    ij    ",
        "   hiij   ",
        "  hi  ij  ",
        " ghi  iih ",
        " gh    ih ",
        " gh    ih ",
        " gh    ih ",
        " gh    ih ",
        " gh    ih ",
        " ghi  iih ",
        "ghhiiiiihh",
        "fgggggggff",
    ], "stone", "stone", "gold", rim=True)
    glow = (3, 3, 4, 4, 5, 4, 4, 3)[k] if hot < 0.4 else 5
    f.g(22, 36, [" 3  ", "1441", "1451", "1451", "1341", "1341", "1331", "1221"], "crystal")
    f.dot("crystal", glow, (23, 37), (24, 37), (23, 38), (24, 38), (24, 39), (23, 39))
    # Claws at the quarters, finials at the ends.
    f.g(5, 27, CLAW, "stone", "stone", "gold", rim=True)
    f.g(37, 27, [r[::-1] for r in CLAW], "stone", "stone", "gold", rim=True)
    for x in (0, 45):
        f.g(x, 34, [" j ", "hij", "ghi", "123", "123", "123", "123", "123", "233", "122"], "stone", "stone", "gold", rim=True)


def burst(im, step):
    """The shot leaving the point: a hard white star, then a ring that widens and breaks."""
    def dot(x, y, s):
        x, y = x + 16, y + 16
        if 0 <= x < im.width and 0 <= y < im.height:
            im.putpixel((x, y), rgb(RAMPS["crystal"][s]))
    cx, cy = TOP[0], TOP[1] + 2
    if step == 0:
        for y in range(-16, 10):
            for x in range(4, 44):
                dx, dy = abs(x - cx), abs(y - cy)
                q = min(dx / 15 + dy / 2.4, dx / 2.6 + dy / 9, dx / 6 + dy / 5)
                if q < 1:
                    dot(x, y, 5 if q < 0.7 else 4)
        return im
    rx, ry = ((13, 3.6), (19, 4.6))[step - 1]
    for i in range(120):
        a = i * math.pi / 60
        if step == 2 and i % 15 > 6 or step == 1 and i % 30 > 25:
            continue
        x, y = math.floor(cx + rx * math.cos(a) + 0.5), math.floor(cy + ry * math.sin(a) + 0.5)
        if math.sin(a) < -0.2 and abs(x - cx) < 4:
            continue
        dot(x, y, 5 if step == 1 else 4)
        if step == 1:
            dot(x, y + 1, 3)
    return im


def hive():
    """The heart of the base: one towering crystal and its brood, in a cradle of carved stone and gilt."""
    def frame(k, hot=0.0):
        ph = k * math.pi / 4
        f = Fig()
        cradle_back(f)
        shard(f, (12, 38), (4.5, 12), 8, 1.7, ph + 1, hot, "depth")
        shard(f, (35, 38), (43.5, 7), 9, 1.9, ph + 2, hot, "depth")
        great_shard(f, ph, hot)
        shard(f, (42, 39), (49, 22), 6, 2.6, ph, hot)
        shard(f, (14, 41), (9.5, 20), 7, 2.5, ph + 2.4, hot)
        shard(f, (33, 41), (37, 26), 6, 2.8, ph + 1.2, hot)
        shard(f, (5, 39), (-1.5, 24), 6, 2.4, ph + 3, hot)
        shard(f, (18, 41), (16, 32), 5, 2.9, ph + 4, hot)
        cradle_front(f, k, hot)
        splinters(f, k, hot)
        return f
    hit = [burst(frame(0, h).render(80, 16), i) for i, h in enumerate((1.5, 0.9, 0.3))]
    PACK.add("hive", 48, 80, {"idle": [frame(k) for k in range(8)], "hit": hit}, TOP)


# --- where troops land ---------------------------------------------------------------------------------
def landing():
    """The landing pad, one cell: a steel tile with cut corners, a light running round it and a lit core."""
    steel = ["#15171c", "#434a55", "#667080", "#97a3b2", "#d3dce4"]
    light = RAMPS["crystal"]
    ring = [(x, 3) for x in range(4, 12)] + [(12, y) for y in range(4, 12)] + [(x, 12) for x in range(11, 3, -1)] + [(3, y) for y in range(11, 3, -1)]

    def frame(k):
        im = Image.new("RGBA", (16, 16))
        for y in range(16):
            for x in range(16):
                ax, ay = abs(x - 7.5), abs(y - 7.5)
                if ax + ay > 13:
                    continue
                d = max(ax, ay)
                c = light[0]
                if d > 7 or ax + ay > 12:
                    c = steel[0]
                elif d > 6:
                    c = steel[4 if y < 2 else 3 if x < 2 else 2 if x > 13 else 1]
                elif d > 5:
                    c = steel[2 if y < 3 or x < 3 else 1]
                elif d > 4:
                    c = steel[0]
                elif d > 3:
                    c = light[1]
                if ax + ay < 3.5:
                    c = light[5 if ax + ay < 1.5 + (k % 4 < 2) else 4]
                elif min(ax, ay) < 1 and d < 4:
                    c = "#ffc648" if (k // 2) % 2 == 0 else "#c47a1c"
                im.putpixel((x, y), rgb(c))
        for n, (x, y) in enumerate(ring):
            far = (k * 2 - n) % 16
            im.putpixel((x, y), rgb(light[5 if far < 2 else 4 if far < 4 else 3 if far < 6 else 2]))
        out = Image.new("RGBA", (24, 24))
        out.paste(im, (4, 4))
        return out
    PACK.add("landing", 16, 24, {"idle": [frame(k) for k in range(8)]})


# --- the infested: three, so a crowd is not one face ---------------------------------------------------
def zombies():
    ROT = [
        " bcdddd",
        " bccddd",
        " bccdddd",
        " bbcaaad",
        "  abbcc",
    ]

    def zhead(eye, *hair):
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
            f.eye(x + 6, y + 4, eye)
        return fn
    mop = (1, -1, ["   2 34 2", "  123344", " 12233433", " 1123    ", " 112", " 11", " 1"], "dusk")
    cap = (1, 0, ["    344", "  2344455", " 12333445", " 1222", " 122", " 122", "  112"], "steel", "red")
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
        h = Human(SMALL, tor, ["steel" if kind == "basic_b" else "iron", r, "red"], r, zhead("thrall" if kind == "thrall" else "zombie", hair), leg=leg, boot="rot", glove="rot", back=growths(kind))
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


# --- the mark over a unit whose reach the crystal lengthens ---
def amp_mark():
    """Two chevrons of the crystal's light with a gilt edge; a glint climbs them."""
    row = []
    for k in range(6):
        px = {}
        for top, lit in ((1 - (k in (2, 3)), k == 2), (5 - (k in (1, 2)), k == 1)):
            for x in range(1, 8):
                d = abs(x - 4)
                px[x + 1, top + d] = ("crystal", 5 if lit or d == 0 else 4)
                px[x + 1, top + d + 1] = ("crystal", 4 if lit else 3)
        edge = {(x + i, y + j) for x, y in px for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))} - set(px)
        px.update({q: ("gold", 3 if (q[0], q[1] + 1) in px else 2) for q in edge})
        row.append(px)
    fx.sheet("amp_mark", 13, [[{(x + 1, y + 1): c for (x, y), c in px.items()} for px in row]], names=["mark"])


# --- the crystal's shot and where it lands ---
def build_fx():
    S = [["......34444.....", "..12344455555...", "1223444555555555", "....23344444....", "................"],
         ["....4..34444....", "...2344455555...", ".122344455555555", "..1..2334444....", "................"],
         ["..3....34444....", "..12344455555...", "..12344455555555", "....23344444....", "...2............"]]
    tools = [Tool(r, ["crystal"], (8, 2)) for r in S]
    fx.sheet("crystal_bolt", 25, [[t.at((12, 12), deg) for t in tools] for deg in fx.DIRS], names=["bolt"], dirs=9)
    row, m = [], 14
    for k in range(6):
        px = {}
        far, size = (2, 5, 7.5, 9.5, 11, 12)[k], (4.5, 6, 5.5, 4.5, 3, 1.5)[k]
        for i in range(8):
            a = i * math.pi / 4 + 0.25 + (rnd(i, 3) - 0.5) * 0.4
            d = far * (1.0 if i % 2 else 0.72)
            for j in range(int(size * 2) + 1):
                u = d + (j / 2.0 - size / 2.0)
                if u < 0:
                    continue
                x, y = m + u * math.cos(a), m + u * math.sin(a) * 0.85
                q = (round(x), round(y))
                px[q] = ("crystal", max(2, (5 if j > size else 3) - (k > 3) - (k > 4)))
        core = (5.5, 4, 2, 0, 0, 0)[k]
        for y in range(29):
            for x in range(29):
                q = min(abs(x - m) + abs(y - m) * 3, abs(x - m) * 3 + abs(y - m))
                if core and (q < core * 1.8 or math.hypot(x - m, y - m) < core * 0.6):
                    px[x, y] = ("crystal", 5)
        row.append(px)
    fx.sheet("crystal_pop", 29, [row], names=["pop"])
    amp_mark()


def build():
    turrets()
    hive()
    landing()
    zombies()


KINDS = ["glue", "flame", "mortar", "laser", "lightning", "stone", "hive", "landing", "basic", "basic_b", "basic_c", "thrall"]
