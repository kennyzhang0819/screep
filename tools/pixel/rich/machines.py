"""The Humans pack's war machines: siege tanks, dreadnoughts, spiked trikes, hover guns, dropships and a
cathedral on tracks. Tracks and wheels turn, barrels aim and kick, engines burn."""
import math
import core
from core import Fig, Tool, PACK, INK, grow, brush
from rig import AIMS


# --- running gear --------------------------------------------------------------------------------
@brush(x0="low", x1="high", y0="low", y1="high", wheels="ats")
def tracks(f, x0, x1, y0, y1, t, wheels, hub="steel"):
    """A belt with links that travel round it (t 0..1 is one link), over turning road wheels."""
    w, h = x1 - x0, y1 - y0
    cells = {}
    ring = []
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            cx, cy = min(x - x0, x1 - x), min(y - y0, y1 - y)
            if cx + cy < 2 and not (cx + cy == 1 and h < 7):
                continue
            cells[x, y] = ("iron", 1)
            if cx == 0 or cy == 0 or cx + cy == 2:
                ring.append((x, y))
    mx, my = (x0 + x1) / 2, (y0 + y1) / 2
    for x, y in ring:
        # Links run along the rim: right on top, left below.
        u = x if y < my else -x
        k = (u - t * 3.0) % 3.0
        cells[x, y] = ("iron", (4 if k < 1.0 else 3) if y < my else (3 if k < 1.0 else 2))
    if h >= 13:
        # A big belt: links as thick as a man's leg, a lit frame, and small rollers that carry the top run.
        for x, y in list(cells):
            d = min(x - x0, x1 - x, y - y0, y1 - y)
            if d in (1, 2):
                u = (x if y < my else -x) if min(y - y0, y1 - y) <= min(x - x0, x1 - x) else (y if x < mx else -y)
                k = (u - t * 5.0) % 5.0
                cells[x, y] = ("iron", (3 if d == 1 else 2) if k < 3.4 else 1)
            elif d == 3:
                cells[x, y] = ("iron", 0)
        for y in (y0 + 5, y1 - 4):
            for x in range(x0 + 5, x1 - 4):
                cells[x, y] = ("iron", 3 if (x - x0) % 6 else 4)
    f.paint(cells)
    r = min((h - 2) / 2.0, (wheels[1] - wheels[0]) / 2.0 - 0.2)
    for i, x in enumerate(wheels):
        wheel(f, x, my, r, t / 3.0 + i * 0.1, hub, tyre=None)


@brush(cx="at", cy="at", r="rx")
def wheel(f, cx, cy, r, t, hub="steel", tyre="iron"):
    cells = {}
    a0 = t * 2 * math.pi
    for y in range(int(cy - r - 1), int(cy + r + 2)):
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            d = math.hypot(x - cx, y - cy)
            if d > r + 0.25:
                continue
            if tyre and d > r - 1.1:
                cells[x, y] = (tyre, 3 if y < cy - r * 0.4 else 2 if y < cy + 1 else 1)
            else:
                a = (math.atan2(y - cy, x - cx) - a0) % (math.pi / 2)
                spoke = min(a, math.pi / 2 - a) * d < 0.6
                if tyre:
                    cells[x, y] = ("gold", 3) if d < 0.8 and r >= 2.4 else (hub, 4 if spoke else 2)
                else:
                    # A solid road wheel: lit rim, a hub, and one bolt going round.
                    bolt = d > 1.0 and abs((math.atan2(y - cy, x - cx) - a0 + math.pi) % (2 * math.pi) - math.pi) < 0.5
                    cells[x, y] = (hub, 1 if bolt else 4 if d < 0.8 else 3 if y < cy - 0.5 else 2)
                    if r >= 5.0:
                        # Big enough to see how it is made: a rim, a dished web with holes, a lit hub.
                        a = (math.atan2(y - cy, x - cx) - a0) % (math.pi / 3)
                        cells[x, y] = (hub, 4 if d > r - 1.0 and y < cy else 2 if d > r - 1.0 else 1 if abs(d - r * 0.6) < 0.9 and abs(a - math.pi / 6) * d < 1.0 else 5 if d < 1.0 else 4 if d < r * 0.32 else 3 if y < cy else 2)
    f.paint(cells)


def bounce(t):
    return (0, 0, -1, 0)[int(t * 4) % 4]


CANNON = Tool([
    "..............3444",
    "44555455hi54443555",
    "33444344gh43332444",
    "12222122fg21111222",
    "..............1111",
], ["steel", "steel", "gold"], (0, 2), tip=(18, 2))


def cannon(ramp="steel", band="gold", length=0, coils=None):
    a = "4455545" + "5" * length
    rows = ["." * (12 + length) + "3444", a + "hi54" + "4444"[:max(0, 5 - 4)] + "3555", "3344434" + "4" * length + "gh43" + "3" + "2444",
            "1222212" + "2" * length + "fg21" + "1" + "1222", "." * (12 + length) + "1111"]
    if coils:
        mark = lambda r, ch: "".join(ch if 2 <= i < len(r) - 5 and i % 3 == 0 and c != "." else c for i, c in enumerate(r))
        rows[1], rows[2], rows[3] = mark(rows[1], "e"), mark(rows[2], "d"), mark(rows[3], "b")
    return Tool(rows, [ramp, coils or "blue", band], (0, 2), tip=(16 + length, 2))


SIEGED = -28  # degrees the barrel of a tank comes up once it has dug in


def aimed(draw, pivot, gun, kick=3, extra=None, high=SIEGED):
    """Idle, walk and fire frames of a vehicle. draw(f, t, rock, layer) paints the hull below and then above the gun.
    No gun points below the horizon. That of a siege tank does not aim at all: it lies level, and `high` when sieged."""
    A = {"idle": [], "walk": []}
    siege = extra == "siege"
    rest = 0 if siege else -8

    def frame(aim, back=0.0, t=0.0, rock=(0, 0), siege=False):
        f = Fig()
        draw(f, t, rock, 0, siege)
        a = math.radians(aim)
        hand = (pivot[0] + rock[0] - back * math.cos(a), pivot[1] + rock[1] - back * math.sin(a))
        f.paint(gun.at(hand, aim))
        draw(f, t, rock, 1, siege)
        return f, gun.turn(gun.tip, hand, aim)
    fire = lambda aim: [frame(aim, kick, rock=(-1, 0))[0], frame(aim, kick * 0.6, rock=(-1, 1))[0], frame(aim, kick * 0.25)[0]]
    A["idle"] = [frame(rest)[0], frame(rest, rock=(0, 1), t=0.0)[0]]
    A["walk"] = [frame(rest, t=i / 4.0, rock=(0, bounce(i / 4.0)))[0] for i in range(4)]
    if not siege:
        tips = []
        for i, aim in enumerate(AIMS):
            f, tip = frame(min(aim, 0))
            tips.append(tip)
            A["hold@%d" % i] = [f]
            A["hit@%d" % i] = fire(min(aim, 0))
        return A, tips[2], {"tips": tips}
    A["hit"] = fire(0)
    f, tip = frame(high, siege=True)
    A["s_idle"] = [f]
    # Changing over: down on its springs, the struts out, then the gun up.
    A["set"] = [frame(0, rock=(0, 1))[0], frame(0, rock=(0, 1), siege=0.35)[0], frame(0, rock=(0, 1), siege=0.75)[0]] + [frame(high * q, b, siege=True)[0] for q, b in ((0.1, 0), (0.35, 0.5), (0.7, 0.5), (0.95, 0))]
    A["s_wind"] = [frame(high, 1.0, siege=True)[0]]
    A["s_hit"] = [frame(high, kick * 1.6, rock=(0, 1), siege=True)[0], frame(high, kick, rock=(0, 1), siege=True)[0], frame(high, kick * 0.5, siege=True)[0]]
    return A, frame(0)[1], {"s_tip": tip}


def add(kind, n, cell, made):
    A, tip, m = made
    m = dict(m)
    tips = m.pop("tips", None)
    if tips:
        m["aims"] = [[round(x + 0.5 - n / 2, 1), round(y + 0.5 - n / 2, 1)] for x, y in tips]
    PACK.add(kind, n, cell, A, tip, **m)


# --- siege tanks -----------------------------------------------------------------------------------
def glow(t):
    return 5 if (t * 2) % 1.0 < 0.6 else 4


def tank_body(paint, light, trim, extra=None, spikes=None):
    def draw(f, t, rock, layer, siege):
        x, y = rock
        if layer == 0:
            if siege:
                # Struts swung out and dug in either side; a share of it while they still move.
                for s, x0 in ((-1, 3), (1, 25)):
                    k = float(siege)
                    fx, fy = x0 + s * 4 * min(1.0, k * 1.4), 18 + 6 * k
                    f.limb([(x0, 18), (fx, fy)], "iron", 3, 0)
                    f.g(round(fx) - 2, round(fy) + 1, ["34445", "23334"], "iron", rim=True)
            return
        tracks(f, 1, 27, 18, 27, t, (5, 9.5, 14, 18.5, 23), hub="steel")
        # reactor at the stern: two stacks and a lit grille
        f.g(-1 + x, 6 + y, [
            " 34 34 ",
            " 23 23 ",
            " 23 23 ",
            "344444 ",
            "3bbbb45",
            "2cdcd44",
            "3bbbb44",
            "2cdcd34",
            "1222233",
        ], "iron", light, rim=True)
        f.dot(light, glow(t), (1 + x, 11 + y), (3 + x, 13 + y))
        f.g(1 + x, 13 + y, [
            "   34444h44444h4444455  ",
            "  334444h44444h44444455 ",
            " 2333333g33333g333344455",
            "ghhhiihhhhiihhhhiihhhhii",
            " 12222g1222g12222g122233",
            "  1111 1111 11111 111111",
        ], paint, light, trim, rim=True)
        # a lamp on the glacis
        f.g(21 + x, 14 + y, ["cd", "bc"], "iron", light, rim=True)
        f.g(5 + x, 5 + y, [
            "    3444     ",
            "   3444555   ",
            " hh34444555  ",
            " h2344444555 ",
            "gh23bcddb4455",
            "gh12bdeeb4444",
            " g12abba33333",
            "  ghhiihhhii ",
            "   111111111 ",
        ], paint, light, trim, rim=True)
        if spikes:
            for q in (3, 9, 15):
                f.g(q + x, 10 + y, [" 5", "45", "34"], spikes)
        if extra:
            extra(f, x, y, t)
    return draw


def tanks():
    twin = lambda ramp, l, c: Tool([
        "." * (13 + l) + "344",
        "44554445" + "4" * l + "ghi54455",
        "3bcbc344" + "3" * l + "ghi33344".replace("3", "3"),
        "1222222g" + "2" * l + "fgh" + "22222",
        "33443334" + "3" * l + "ghi43344",
        "2bcbc233" + "2" * l + "fgh22233",
        "." * (13 + l) + "122",
    ], [ramp, c, "gold"], (0, 3), tip=(15 + l, 3))

    def seals(f, x, y, t):
        w = round(math.sin(t * 2 * math.pi))
        for q in (9, 16):
            f.dot("red", 3, (q + x, 17 + y), (q + 1 + x, 17 + y))
            f.dot("bone", 4, (q + x, 18 + y), (q + x, 19 + y), (q + w + x, 20 + y)); f.dot("bone", 3, (q + 1 + x, 18 + y), (q + 1 + x, 19 + y))
    add("howitzer", 30, 72, aimed(tank_body("steel", "cyan", "gold", seals), (16, 10), twin("steel", 0, "cyan"), extra="siege"))
    add("bastion", 30, 72, aimed(tank_body("stone", "fire", "gold", seals, spikes="iron"), (16, 10), twin("iron", 2, "fire"), kick=4, extra="siege"))

    def pylon(f, x, y, t):
        for q, h in ((4, 4), (8, 6)):
            f.dot("iron", 4, *[(q + x, 5 + y - i) for i in range(h)])
            f.dot("cyan", glow(t + q * 0.1), (q + x, 4 + y - h), (q + x, 5 + y - h)); f.dot("cyan", 3, (q - 1 + x, 5 + y - h), (q + 1 + x, 5 + y - h))
        k = int(t * 4) % 2
        f.dot("cyan", 5, *[(5 + x + i, y + (-1 if (i + k) % 2 else 0)) for i in range(3)])
    add("breaker", 30, 72, aimed(tank_body("white", "cyan", "steel", pylon), (16, 10), twin("steel", 1, "cyan"), extra="siege"))

    def sergeant(f, x, y, t):
        # The commander in the hatch: war helm, one arm on the rim, a standard behind.
        w = lambda j: round(math.sin(t * 2 * math.pi + j * 0.8) * 1.2)
        f.dot("iron", 4, *[(3 + x, j + y) for j in range(-9, 6)])
        f.dot("gold", 4, (2 + x, -9 + y), (4 + x, -9 + y), (3 + x, -10 + y))
        for j in range(8):
            for i in range(6):
                if j == 7 and i % 2:
                    continue
                f.dot("red", (4, 3, 3, 2, 3, 2)[i], (2 - i + x + (w(j) if i > 2 else 0), -8 + j + y))
        f.g(-2 + x, -6 + y, ["hih", " h ", " h "], "steel", "steel", "gold")
        f.g(6 + x, -5 + y, [
            "   3445   ",
            "  344455  ",
            " 23344555 ",
            " 22AAAAAA ",
            " 12Acdeee ",
            " 122Abcd4 ",
            "  122gh2  ",
            " 344hh445 ",
            "33445h4455",
            "ghhiih3445",
        ], "iron", "fire", "gold", rim=True)
    add("iron_sergeant", 32, 76, aimed(tank_body("iron", "fire", "gold", sergeant, spikes="bone"), (16, 10), twin("iron", 3, "fire"), kick=4, extra="siege"))


# --- dreadnoughts --------------------------------------------------------------------------------
def autocannon(glow="fire"):
    """A walker's gun arm: a drum of shells, a fluted barrel, a muzzle that glows."""
    return Tool([
        ".3444.........",
        "344455gh3.4.4.",
        "23bd445444444h",
        "23dc33g333333e",
        "12222.f12.1.2.",
        ".111..........",
    ], ["steel", glow, "gold"], (1, 2), tip=(14, 2.5))


def leg2(f, hip, foot, lift, dark, ramp):
    """A two-bone leg, knee forward, on a broad plate foot."""
    hx, hy = hip
    fx, fy = foot[0], foot[1] - lift
    ax, ay = fx, fy - 3
    L = 5.2
    dx, dy = ax - hx, ay - hy
    d = max(0.5, min(2 * L - 0.1, math.hypot(dx, dy)))
    m = math.sqrt(max(0.0, L * L - d * d / 4))
    kx, ky = hx + dx / 2 + m * dy / d, hy + dy / 2 - m * dx / d
    f.limb([(hx, hy), (kx, ky)], ramp, 4, dark)
    f.limb([(kx, ky), (ax, ay)], "iron", 3, max(0, dark - 1))
    f.dot("gold", 4 - dark, (round(kx), round(ky)), (round(kx) + 1, round(ky)))
    x0 = round(fx)
    plate = {(x0 + i, fy - 1): (ramp, 4 - dark) for i in range(-2, 4)}
    plate.update({(x0 + i, fy): (ramp, (2 if i < 2 else 3) - dark) for i in range(-3, 6)})
    plate.update({(x0 + i, fy - 2): (ramp, 3 - dark) for i in range(-1, 3)})
    f.paint(plate)


def walkers():
    # A walking tomb: the pilot's slit glows in a slab of plate under a gothic arch.
    CAB = [
        "    ghhhiii     ",
        "   g3444455h    ",
        "  g344444455h   ",
        " 23344444h4455  ",
        " 2233344444h445 ",
        "g2223AAAAAAAA45h",
        "g1223AbcdeeedA4h",
        "gh122333333h344h",
        " gh1222333h334h ",
        "  ghhhhhhhhiih  ",
        "   1122223333   ",
    ]

    def frame(ramp, light, feet, d=(0, 0), arm=(18, 14), deg=20, arm_back=0, t=0.0, back=None, front=None, claw=None):
        f = Fig()
        x, y = d
        # stacks
        f.g(4 + x, 0 + y, ["34 ", "23 ", "233", "123"], "iron"); f.g(8 + x, -1 + y, ["34 ", "23 ", "233", "123"], "iron")
        f.dot(light, glow(t), (4 + x, -1 + y), (8 + x, -2 + y))
        if back:
            back(f, x, y, t)
        hipy = 17 + y
        f.paint(claw.at((arm[0] + x + 1, arm[1] + y - 1), deg - 6))
        leg2(f, (16 + x * 0.5, hipy), feet[1], feet[1][2], 1, ramp)
        f.box(9 + x, 14 + y, 18 + x, 18 + y, "iron", 1, 3)
        leg2(f, (11 + x * 0.5, hipy), feet[0], feet[0][2], 0, ramp)
        f.g(5 + x, 3 + y, CAB, ramp, light, "gold", rim=True)
        if front:
            front(f, x, y, t, arm)
        else:
            f.paint(claw.at((arm[0] + x - 5 - arm_back, arm[1] + y + 1), deg))
        f.g(5 + x, 9 + y, ["  3445 ", " 344555", "3344455", "2333445", "ghhhiih", " 12233 "], ramp, light, "gold", rim=True)
        f.dot(light, glow(t + 0.3), (8 + x, 11 + y), (9 + x, 11 + y)); f.dot(light, 3, (8 + x, 12 + y), (9 + x, 12 + y))
        return f

    def steps(i, n=8):
        out = []
        for base, ph in ((11.0, 0.0), (17.0, 0.5)):
            q = (i / n + ph) % 1.0
            if q < 0.5:
                out.append((base + 4 * (1 - 4 * q), 28, 0))
            else:
                s = (q - 0.5) * 2
                out.append((base + 4 * (2 * s - 1), 28, round(3.4 * math.sin(math.pi * s))))
        return out

    def make(kind, ramp, light, back=None, front=None, glow="fire"):
        GUN = autocannon(glow)
        F = lambda feet, **k: frame(ramp, light, feet, back=back, front=front, claw=GUN, **k)
        stand, wide = ((9, 28, 0), (18, 28, 0)), ((6, 28, 0), (21, 28, 0))
        bob = (1, 0, -1, 0, 1, 0, -1, 0)
        A = {
            "idle": [F(stand, deg=12), F(stand, d=(0, 1), deg=12, t=0.5)],
            "walk": [F(steps(i), d=(0, bob[i]), deg=12 + 4 * math.sin(i / 4.0 * math.pi), t=i / 8.0) for i in range(8)],
        }
        tips = []
        for i, aim in enumerate(AIMS):
            a = math.radians(aim)
            arm = lambda k: (16 - k * math.cos(a), 13 - k * math.sin(a))
            tips.append(GUN.turn(GUN.tip, (arm(0)[0] + 1, arm(0)[1] - 1), aim - 6) if front else GUN.turn(GUN.tip, (arm(0)[0] - 3, arm(0)[1]), aim))
            A["hold@%d" % i] = [F(wide, arm=arm(0), deg=aim)]
            # the two guns kick in turn
            A["hit@%d" % i] = [F(wide, d=(-1, 0), arm=arm(3), deg=aim, t=0.4), F(wide, d=(-1, 1), arm=arm(1), arm_back=2, deg=aim, t=0.6), F(wide, arm=arm(1), deg=aim, t=0.8)]
        add(kind, 30, 76, (A, tips[2], {"tips": tips}))
    make("walker", "steel", "cyan")

    def pod(f, x, y, t):
        f.g(-3 + x, -6 + y, [
            "  3444444445",
            " 33bb3bb3bb4",
            " 2bdeb3bdeb4",
            " 233b33b3bb4",
            " 2bdeb3bdeb3",
            " 2bb3bb3bb33",
            " ghhihhihhih",
            "  1111111111",
        ], "iron", "red", "gold", rim=True)
    make("thunderer", "iron", "purple", back=pod, glow="purple")

    def plate(f, x, y, t, arm):
        px, py = round(arm[0]) + x + 1, round(arm[1]) + y - 13
        f.limb([(arm[0] + x - 8, 14 + y), (px, 14 + y)], "iron", 3)
        k = int(t * 8)
        c = {}
        for j in range(17):
            w = 4 if j in (0, 16) else 6 if j in (1, 15) else 7
            for i in range(w):
                edge = i == w - 1
                c[px + i, py + j] = ("cyan", 5 if edge else 4 if (j + k) % 5 == 0 else 2 + (i + j) % 2)
        f.paint(c)
        f.g(px - 1, py + 4, ["344", "3hh", "3hi", "3Wh", "3#h", "3hi", "3hh", "233"], "steel", "cyan", "gold", rim=True)
        for i in (3, 8, 13):
            f.dot("steel", 5, (px + 7, py + i), (px + 8, py + i))
    make("aegis", "white", "cyan", front=plate, glow="cyan")


# --- trikes and hover guns -----------------------------------------------------------------------
def riders():
    NOZZLE = Tool(["...34......", "344bb344344", "233cd33g334", "122bb22f223", "......1.1.."], ["iron", "fire", "gold"], (1, 2), tip=(11, 2))
    LONG = Tool(["...34.....344", "344bb34444555", "233cd33g33444", "122bb22f22333", "......1...122"], ["iron", "fire", "gold"], (1, 2), tip=(13, 2))

    def rider(f, x, y, plate, light):
        f.g(x, y, ["   3445 ", "  344555", " 2333445", " 223AAAA", " 122cdee", "3444h33 ", "33455h44", "ghhih344"], plate, light, "gold", rim=True)

    def trike(paint, light, plate, big=False, extra=None):
        def draw(f, t, rock, layer, siege):
            x, y = rock
            if layer == 0:
                rider(f, 6 + x, 1 + y, plate, light)
                return
            f.g(0 + x, 9 + y, [
                "34 34               ",
                "2332334      3445   ",
                "33bccddddb  bccdde  ",
                "abbccddddddddddddde5",
                "ghhihhiihhhhiihhhh45",
                "abbbccccccccc3344334",
                " 1111 1111111122  5 ",
            ], "iron", paint, "gold", rim=True)
            if extra:
                extra(f, x, y, t)
            k = int(t * 4) % 2
            f.g(-4 + x + k, 9 + y, [" gij"[k:], " hj"[k:]], "steel", "steel", light)
            for wx, r in ((5, 4.2), (17, 3.4)):
                wheel(f, wx, 21 - r, r, t / 4.0, "steel")
                # studs on the tyre, turning with it
                for i in range(6):
                    a = i * math.pi / 3 + t / 4.0 * 2 * math.pi
                    f.dot("iron", 4, (round(wx + (r + 0.6) * math.cos(a)), round(21 - r + (r + 0.6) * math.sin(a))))
        return draw

    def drum(f, x, y, t):
        f.g(8 + x, 10 + y, ["3444444445", "2h3333h334", "2333333334", " 22h222h3 "], "steel", "red", "gold", rim=True)
        f.g(-3 + x, 1 + y, [" 34444 ", "3bcddd4", "3ghhii4", "3bccdd4", "3bbccd3", "3ghhih3", "2bbccc3", " 12222 "], "steel", "red", "gold", rim=True)

    def blades(f, x, y, t):
        f.g(-2 + x, 4 + y, ["45    ", " 345  ", "  3445", "   234"], "steel", rim=True)
        f.g(17 + x, 9 + y, ["   45", " 3455", "344. "], "steel", rim=True)
    add("buggy", 22, 58, aimed(trike("steel", "fire", "leather"), (14, 8), NOZZLE, kick=2))
    add("outrider", 22, 58, aimed(trike("white", "fire", "bone", extra=blades), (14, 8), NOZZLE, kick=2))
    add("torcher", 24, 62, stream_loop(aimed(trike("iron", "fire", "steel", extra=drum), (14, 8), LONG, kick=1)))

    def hover(paint, light, trim, extra=None):
        def draw(f, t, rock, layer, siege):
            x, y = rock
            y -= 1 + (int(t * 4) % 4 == 2)
            if layer == 0:
                return
            # repulsor pads and the light they stand on
            y += 1
            for q in (2, 11, 20):
                k = (int(t * 4) + q) % 3
                f.g(q + x, 20 + y, ["2333", " bc "], "iron", light)
                f.dot(light, 5 - k, (q + 1 + x, 22 + y), (q + 2 + x, 22 + y)); f.dot(light, 3, (q + (k % 2) + x, 23 + y), (q + 2 + (k % 2) + x, 23 + y))
            f.g(-1 + x, 11 + y, grow([
                "34  3444h44444h4455    ",
                "3dc344444h44444h444555 ",
                "3ed3333333g3333g33344455",
                "3dcghhiihhhhiihhhiihhhi5",
                "23 122222222222222223334",
                "   11111111111111111111 ",
            ], (7, 11, 16), (1, 2, 4)), paint, light, trim, rim=True)
            for q in (5, 12, 19):  # armour skirts bolted over the pads
                f.g(q + x, 16 + y, ["34445", "23h34", "22334"], paint, light, trim, rim=True)
            f.g(5 + x, 4 + y, grow(["   34445 ", "  3444555", " h344AAAA", "gh23Acdee", " g122AAA4", "  ghhiihh"], (4,), (1, 4)), paint, light, trim, rim=True)
            if extra:
                extra(f, x, y, t)
        return draw
    SHORT = Tool(["........d.d..", "4445h4deded455", "3bc3g3dcdc3444", "1222f2bbbb2333", "........1.1.."], ["steel", "cyan", "gold"], (0, 2), tip=(13, 2))
    LANCE = Tool(["......d.d.d.d.....", "4445h4deededeed455", "3bc3g3dcdcdcdc344e", "1222f2bbbbbbbb2333", "......1.1.1.1....."], ["steel", "red", "gold"], (0, 2), tip=(18, 2))
    MG = Tool([".34........", "3444h444545", "3bc3g33.343", "1222f..122."], ["iron", "cyan", "gold"], (0, 2), tip=(11, 1.5))
    add("rover", 28, 66, aimed(hover("steel", "cyan", "gold"), (14, 9), SHORT, kick=2))
    add("lancer", 28, 74, aimed(hover("iron", "red", "gold"), (14, 9), LANCE, kick=3))

    def uplink(f, x, y, t):
        k = int(t * 4) % 4
        f.dot("iron", 4, *[(4 + x, i + y) for i in range(-1, 10)])
        f.g(((1, 2, 3, 2)[k]) + x, -3 + y, ["34445", " 233 ", "  d  "], "steel", "cyan", rim=True)
        # the tactical map it throws up: a turning globe
        for i in range(12):
            a = i * math.pi / 6
            f.dot("cyan", 4 if i % 3 else 5, (round(12 + x + 3.4 * math.cos(a)), round(-1 + y + 3.4 * math.sin(a))))
        w = 3.4 * math.cos(t * 2 * math.pi)
        for j in range(-3, 4):
            f.dot("cyan", 3, (round(12 + x + w * math.sqrt(max(0, 1 - j * j / 11.6))), -1 + y + j))
    add("command_car", 28, 66, aimed(hover("white", "cyan", "gold", uplink), (15, 9), MG, kick=1))


def stream_loop(made):
    A, tip, m = made
    for i in range(len(AIMS)):
        A["loop@%d" % i] = [A["hold@%d" % i][0], A["hit@%d" % i][0], A["hit@%d" % i][2]]
        del A["hit@%d" % i], A["hold@%d" % i]
    return A, tip, m


# --- the cathedral and the air -------------------------------------------------------------------
def engine():
    GUN = Tool([
        "...............3445.",
        "444555h4545hhi455555",
        "3bcdc3g3434ghi344444",
        "3bcdc3g3434ghi333334",
        "222222f2323fgh233333",
        "11111.f....fg.122222",
        "...............1222.",
    ], ["iron", "fire", "gold"], (1, 3), tip=(20, 3))

    def spire(f, x, y, h, t, ramp="stone", lit=True):
        f.dot("gold", 5, (x + 2, y - 2)); f.dot("gold", 4, (x + 1, y - 1), (x + 2, y - 1), (x + 3, y - 1))
        f.g(x, y, ["  4  ", "  4  ", " 345 ", " 345 ", "33455", "ghhih"], ramp, "steel", "gold", rim=True)
        for j in range(h):
            f.g(x, y + 6 + j, ["23345"], ramp)
        if lit:
            f.g(x + 1, y + 7, [" d ", "cde", "cde", "bcd"], "iron", "fire")

    def draw(f, t, rock, layer, siege):
        x, y = rock
        if layer == 0:
            return
        spire(f, 1 + x, 0 + y, 12, t); spire(f, 20 + x, 3 + y, 8, t)
        f.g(5 + x, 10 + y, [
            "   3444444444444   ",
            "  344444444444445  ",
            " 23333333333333345 ",
            " 2300300300300334  ",
            " 230de0cd0de0cd34  ",
            " 230ee0dd0ee0dd34  ",
            " 230de0cd0de0cd34  ",
            " 2300300300300334  ",
        ], "stone", "fire", rim=True)
        f.g(0 + x, 17 + y, [
            " ghhiihhhhiihhhhiihhhhiihhhh ",
            "2334444h444444h444444h4444455",
            "2333333g333333g333333g3334445",
            "1222222f222222f222222f2223334",
            " fgghhggghhggghhggghhggghhgg ",
        ], "navy", "fire", "gold", rim=True)
        # the ram: a ploughshare on a boss, one lamp over it
        f.g(26 + x, 12 + y, [
            " ghh    ",
            "23344   ",
            "2333445 ",
            "12333445",
            "ghhhhhhii",
            "122333445",
            "1122333445",
            " 1122233345",
            "  1111222334",
        ], "steel", "fire", "gold", rim=True)
        f.dot("fire", glow(t), (28 + x, 14 + y), (29 + x, 14 + y)); f.dot("fire", 3, (28 + x, 15 + y), (29 + x, 15 + y))
        tracks(f, 1, 30, 22, 33, t, (5.5, 11.5, 17.5, 23.5), hub="steel")
        # skirts with buttresses
        for q in (3, 10, 17, 24):
            f.g(q + x, 21 + y, ["3445", "2h45", "2h34", " 23 "], "navy", "steel", "gold", rim=True)
        w = round(math.sin(t * 2 * math.pi))
        f.g(-1 + x + (w > 0), -1 + y, ["bcdd", "bccd", "abcd", " a b"], "steel", "red")
    A = {"idle": [], "walk": []}
    pivot = (14, 7)

    def frame(aim, back=0.0, t=0.0, rock=(0, 0)):
        f = Fig()
        a = math.radians(aim)
        hand = (pivot[0] + rock[0] - back * math.cos(a), pivot[1] + rock[1] - back * math.sin(a))
        draw(f, t, rock, 1, False)
        f.paint(GUN.at(hand, aim))
        f.g(pivot[0] - 5 + rock[0], pivot[1] - 3 + rock[1], ["  3445  ", " 344455 ", "33bddb45", "23deed44", "22bddb34", "ghhiihhg", " 122223 "], "iron", "fire", "gold", rim=True)
        return f, GUN.turn(GUN.tip, hand, aim)
    A["idle"] = [frame(-10)[0], frame(-10, rock=(0, 0), t=0.25)[0]]
    A["walk"] = [frame(-10, t=i / 4.0, rock=(0, (0, 0, -1, 0)[i % 4]))[0] for i in range(4)]
    tips = []
    for i, aim in enumerate(AIMS):
        aim = min(aim, 0)
        f, tip = frame(aim)
        tips.append(tip)
        A["hold@%d" % i] = [f]
        A["hit@%d" % i] = [frame(aim, 4, rock=(-1, 0))[0], frame(aim, 2.5, rock=(-1, 0))[0], frame(aim, 1)[0]]
    add("war_engine", 36, 84, (A, tips[2], {"tips": tips, "stack_tip": (3, -2)}))


def ships():
    def frame(paint, light, trim, k, nose, w, extra=None):
        f = Fig()
        y = nose
        mid = lambda ch: ch * w
        # tail fins, hull, cockpit
        f.g(-1, -1 + y, grow(["45      ", "345     ", " 3345   ", " 23344  ", "  2233  "], (2,), (1, 3)), paint, rim=True)
        f.g(1, 5, grow([
            "   344444" + mid("4") + "444445     ",
            " 344444h4" + mid("4") + "4h444AAA5  ",
            "3344444h4" + mid("4") + "4h44Acdde5 ",
            "2333333g3" + mid("3") + "3g33Abccde5",
            "ghhiihhhh" + mid("h") + "hhhiihhhhii",
            "1222222f2" + mid("2") + "2f222222334",
            " 11222222" + mid("2") + "222222233 ",
            "   111111" + mid("1") + "11111111  ",
        ], (4, 7, 12 + w), (1, 3, 5)), paint, light, trim, rim=True)
        # two nacelles, their jets licking down
        w += 3
        for q in (3, 15 + w):
            f.g(q, 13, ["  344  ", " 34455 ", "h3bcb45", "h2cdc44", "g1bcb33", " fghhg "], paint, light, trim, rim=True)
            f.dot(light, 5, (q + 3, 16))
            J = [["ijji", "hiij", " hi ", " g  "], ["ijji", "hjih", "gh h", "  g "], ["ijij", " iih", " h  ", ""], ["jiji", "hii ", " hg ", "  g"]][k]
            f.g(q + 1, 19, J, "steel", "steel", "ice" if light in ("cyan", "ice") else "fire")
        if extra:
            extra(f, k, w)
        return f

    def make(kind, n, w, *a, extra=None):
        fly = [frame(*a, k, 0, w, extra) for k in range(4)]
        go = [frame(*a, k, -1, w, extra) for k in range(4)]
        add(kind, n, 64, ({"idle": fly, "walk": go}, (30, 12), {}))

    def mark(f, k, w):
        f.g(9 + w // 2, 7, ["h   h", "ihhhi", " gig "], "steel", "steel", "gold")
    make("hauler", 32, 4, "steel", "cyan", "gold", extra=mark)

    def door(f, k, w):
        f.g(9, 7, ["1111", "1bd1", "1cd1", "1111"], "dusk", "orange", rim=True)
        f.g(-3, 7, ["45 ", "345", " 34"], "steel")
    make("skiff", 30, 1, "white", "orange", "gold", extra=door)

    def armour(f, k, w):
        f.g(6, 3, [" 34444445 ", "3344444455", "ghhiihhiih"], "stone", "steel", "gold", rim=True)
        f.g(10, 0, ["  3445", " 33445", " 22334"], "iron", rim=True)
        f.dot("iron", 4, (16, 1), (17, 1), (18, 1), (19, 1)); f.dot("ice", glow(k / 4.0), (13, 1))
        mark(f, k, w)
    make("freighter", 34, 6, "stone", "ice", "gold", extra=armour)


def build():
    core.PACK.dress = core.HUMAN_DRESS
    tanks()
    walkers()
    riders()
    engine()
    ships()


KINDS = ["howitzer", "bastion", "breaker", "iron_sergeant", "walker", "thunderer", "aegis", "buggy", "outrider", "torcher", "rover", "lancer", "command_car",
         "war_engine", "hauler", "skiff", "freighter"]
