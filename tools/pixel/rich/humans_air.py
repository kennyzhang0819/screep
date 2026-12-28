"""The Humans pack's later aircraft: a fighter that lands as a walker, a gun-ship that locks its wings to
fire, an open canvas strike glider and a cathedral battleship. Engines lick, fans turn, guns flash."""
import math
import core
import fx
from core import Fig, Tool, PACK, rnd, brush
from rig import face, look
from machines import add, glow


# --- shared pieces -------------------------------------------------------------------------------
def inside(pts, x, y):
    hit = False
    for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]):
        if (y0 > y) != (y1 > y) and x < (x1 - x0) * (y - y0) / (y1 - y0) + x0:
            hit = not hit
    return hit


@brush(pts="pts", seams="ats", d="by")
def plate(f, pts, ramp, hi=4, lo=1, seams=(), edge=None, rim=True, d=(0, 0)):
    """A shaped piece of armour: each column runs from light on top to dark below, seams cut it into
    panels, `edge` is the step of its lit upper rim."""
    pts = [(x + d[0], y + d[1]) for x, y in pts]
    seams = [s + d[0] for s in seams]
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    cells = {}
    for x in range(int(min(xs)) - 1, int(max(xs)) + 2):
        col = [y for y in range(int(min(ys)) - 1, int(max(ys)) + 2) if inside(pts, x + 0.01, y + 0.01)]
        for y in col:
            k = (y - col[0]) / max(1.0, len(col) - 1.0)
            s = round(hi - k * (hi - lo))
            if x in seams:
                s -= 1
            elif x - 1 in seams and k < 0.7:
                s += 1
            if edge is not None and y == col[0]:
                s = edge
            cells[x, y] = (ramp, max(1, min(5, s)))
    f.paint(cells, rim)
    return cells


@brush(a="pt", b="pt")
def line(f, a, b, ramp, step):
    n = max(1, int(max(abs(b[0] - a[0]), abs(b[1] - a[1]))))
    for i in range(n + 1):
        f.put(round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n), ramp, step)


@brush(at="pt", length="size", look="look", half="size")
def bar(f, at, deg, length, look, half=6, rim=True):
    """A turned thing drawn straight at its angle: look(u, v) gives the colour `u` along it and `v` below
    its middle, or None. Keeps fine bands crisp where a turned patch would smear."""
    a = math.radians(deg)
    ca, sa = math.cos(a), math.sin(a)
    cells = {}
    R = int(length + half + 2)
    for Y in range(int(at[1]) - R, int(at[1]) + R + 1):
        for X in range(int(at[0]) - R, int(at[0]) + R + 1):
            dx, dy = X - at[0], Y - at[1]
            c = look(dx * ca + dy * sa, -dx * sa + dy * ca)
            if c:
                cells[X, Y] = c
    f.paint(cells, rim)
    return (at[0] + length * ca, at[1] + length * sa)


def jet(f, x, y, w, size, k, ramp="fire"):
    """A flame blown left out of a nozzle whose mouth is `w` rows tall at x."""
    cells = {}
    for j in range(w):
        mid = 1.0 - abs(j - (w - 1) / 2.0) / (w / 2.0 + 0.5)
        reach = size * (0.35 + 0.65 * mid) + ((k * 2 + j * 3) % 4) * size * 0.09
        for i in range(max(1, round(reach))):
            u = i / reach
            cells[x - i, y + j] = (ramp, 5 if u < 0.4 * mid + 0.1 else 4 if u < 0.55 else 3 if u < 0.8 else 2)
    f.paint(cells, False)


def flash(f, x, y, size, ramp="fire"):
    """A leaf of flame at a muzzle, pointing right."""
    rows = {1: [" 4 ", "455", " 4 "], 2: [" 34  ", "44554", "455555", "44554", " 34  "], 3: ["  3 4   ", " 3454 3 ", "44555544", "455555555", "44555544", " 3454 3 ", "  3 4   "]}[size]
    for j, r in enumerate(rows):
        for i, ch in enumerate(r):
            if ch != " ":
                f.put(x + i, y + j - len(rows) // 2, ramp, int(ch))


# --- skyhawk: a fighter with a beak, that folds up into a walker -----------------------------------
def pod(f, x, y, out, dark=0, lit=False):
    """A missile box: two tubes at the mouth, the warheads `out` pixels proud of it (None: empty)."""
    f.g(x, y, [
        "  344444h4444445",
        " 344444h4444AAA4",
        "b333333g3333AAA4",
        "b233333g33333334",
        "a222222g2222AAA3",
        " 122222f2222AAA3",
        "  11111111111112",
    ], "iron" if dark else "steel", "fire", "gold", rim=True)
    for j in (1, 4):
        f.dot("iron", 0, *[(x + i, y + j + q) for i in (12, 13, 14) for q in (0, 1)])
        if out is not None:
            for i in range(out + 2):
                f.put(x + 12 + i, y + j, "bone", 4); f.put(x + 12 + i, y + j + 1, "bone", 2)
            e = x + 14 + out
            f.dot("fire" if lit else "red", 5 if lit else 4, (e, y + j), (e + 1, y + j)); f.dot("fire" if lit else "red", 4 if lit else 3, (e, y + j + 1), (e + 1, y + j + 1))


def skyhawk():
    P, H, L = "steel", "red", "cyan"

    def prow(f, x, y):
        """An armoured beak: a steel ram split by a dark mouth, and a visor slit under a crested brow."""
        f.g(21 + x, 10 + y, [
            "gh3445        ",
            "hh334444h     ",
            "ghAAAA3444h   ",
            "gh23333A3445h ",
            "gh1222233AA34h",
            " g1112222233A3",
            "    11112222  ",
        ], "steel", "iron", "gold", rim=True)
        f.g(9 + x, 7 + y, [
            "  34444555     ",
            "33444444444455 ",
            "   2AAAAAA33445",
            "     AcddeeA344",
            "      AAcddeeA4",
            "        AAAAAA ",
        ], P, L, rim=True)
        f.dot(L, 5, (19 + x, 10 + y), (21 + x, 11 + y))

    def fly(k, burn=6, out=(1, 1), lit=(False, False), blast=None, back=0, flex=0, y=0):
        f = Fig()
        x = -back
        # far wing and its pod
        pod(f, 5 + x, -2 + y + flex, out[1], 1, lit[1])
        plate(f, [(8, 11), (20, 11), (17, 4 + flex), (9, 4 + flex)], P, 2, 1, (11,), 3, d=(x, y))
        # tail fins
        plate(f, [(1, 12), (7, 12), (3, 3), (-3, 2), (-2, 5)], P, 4, 2, (), 5, d=(x, y))
        line(f, (-2 + x, 3 + y), (2 + x, 4 + y), "gold", 4)
        jet(f, -3 + x, 12 + y, 5, burn, k)
        f.g(-3 + x, 11 + y, ["344", "d33", "e23", "d23", "c22", "d22", "112"], "iron", "fire", rim=True)
        # hull
        plate(f, [(0, 12), (5, 10), (11, 9), (18, 9), (23, 12), (26, 15), (24, 18), (18, 20), (9, 20), (3, 18), (0, 17)], H, 4, 1, (4, 14), 5, d=(x, y))
        line(f, (1 + x, 15 + y), (20 + x, 16 + y), "gold", 3)
        prow(f, x - 4, y)
        # intake
        f.g(5 + x, 11 + y, ["AAAA4", "AbAb4", " AAA5"], H, "iron")
        # near wing over the hull, its pod slung beneath
        pod(f, 3 + x, 20 + y - flex, out[0], 0, lit[0])
        plate(f, [(6, 16), (18, 16), (12, 22 - flex), (3, 23 - flex)], P, 4, 2, (9,), 5, d=(x, y))
        line(f, (17 + x, 17 + y), (12 + x, 21 + y - flex), "gold", 4)
        f.g(8 + x, 17 + y, ["5 5", " W ", "5 5"], "bone")
        if blast is not None:
            for i, py in ((0, 23 - flex), (1, 1 + flex)):
                s = blast[i]
                if s:
                    flash(f, 20 + x, py + y, s)
                    jet(f, (2 if i == 0 else 3) + x, py - 1 + y, 3, 3 * s, k)
        return f

    ROT = [["34444444444h5", "bbbbbbbbbbbhe", "2333333333 g4", "bbbbbbbbbbb e", " 1122222222f3"],
           ["bbbbbbbbbbbhe", "3444444444 h5", "bbbbbbbbbbb e", "2333333333 g4", " bbbbbbbbbbfe"],
           ["3444444444 h5", "bbbbbbbbbbbhe", "bbbbbbbbbbb e", "3444444444 g5", " 1122222222f3"]]

    def leg(f, hip, foot, lift, dark):
        """A bird's leg: thigh forward, shank back, three claws."""
        fx, fy = foot, 28 - lift
        kx, ky = hip[0] * 0.5 + fx * 0.5 - 5 + (1 if lift else 0), hip[1] + 5 - lift * 0.6
        f.limb([(kx, ky), (fx, fy - 2)], "steel", 3, dark)
        f.limb([(kx + 1, ky + 2), (fx - 1, fy - 1)], "iron", 1, 1)
        f.limb([hip, (kx, ky)], "red", 4, dark)
        f.dot("gold", 4 - dark, (round(kx) - 1, round(ky)), (round(kx), round(ky)), (round(kx), round(ky) + 1))
        x = round(fx)
        f.g(x - 4, fy - 3, ["  3445   ", " 2333445 ", "gg12gg2gg"], "red" if not dark else "iron", "iron", "gold", rim=True)
        f.dot("gold", 4 - dark, (x - 4, fy - 1), (x, fy - 1), (x + 4, fy - 1)); f.dot("gold", 3 - dark, (x - 4, fy), (x + 1, fy), (x + 5, fy))

    def stand(k, feet=((8, 0), (19, 0)), d=(0, 0), spin=0, kick=0, hot=0, shot=0):
        f = Fig()
        x, y = d
        y -= 5
        # wings folded up behind the back like a cloak of blades
        plate(f, [(7, 9), (14, 8), (10, 0), (6, -4)], P, 2, 1, (), 3, d=(x, y))
        leg(f, (15 + x, 17 + y), feet[1][0], feet[1][1], 1)
        pod(f, 0 + x, 3 + y, 0, 1)
        plate(f, [(2, 15), (9, 12), (5, 3), (-1, -2), (-2, 3)], P, 4, 2, (), 5, d=(x, y))
        line(f, (-1 + x, -1 + y), (6 + x, 10 + y), "gold", 4)
        # pelvis
        f.box(8 + x, 15 + y, 17 + x, 19 + y, "iron", 1, 3)
        # hull: the same nose, held low like a hunting bird
        plate(f, [(3, 9), (9, 6), (17, 6), (22, 9), (25, 12), (23, 15), (17, 17), (7, 17), (3, 14)], H, 4, 1, (8, 14), 5, d=(x, y))
        line(f, (4 + x, 12 + y), (19 + x, 13 + y), "gold", 3)
        prow(f, -5 + x, -3 + y)
        leg(f, (11 + x, 17 + y), feet[0][0], feet[0][1], 0)
        # the hip plate, and the rotary gun slung under the chin
        g = ROT[spin % 3]
        gx = 14 + x - kick
        f.g(gx + 4, 17 + y, g, "steel", "iron", "gold", rim=True)
        f.g(gx - 1, 16 + y, [" 34445", "3444h5", "33dd3h", "23dd3h", "2333g4", " 11222"], "steel", "fire", "gold", rim=True)
        f.g(7 + x, 14 + y, [" 34445 ", "3444455", "34hh445", "2h11h44", " 2hh34 ", "  222  "], P, "steel", "gold", rim=True)
        if hot:
            f.dot("fire", 3 + hot, *[(gx + 16, 17 + y + j) for j in range(5)])
        if shot:
            flash(f, gx + 17, 19 + y, shot)
        return f

    def steps(i, n=8):
        out = []
        for base, ph in ((11.5, 0.0), (15.0, 0.5)):
            q = (i / n + ph) % 1.0
            if q < 0.5:
                out.append((base + 5 * (1 - 4 * q), 0))
            else:
                s = (q - 0.5) * 2
                out.append((base + 5 * (2 * s - 1), round(4 * math.sin(math.pi * s))))
        return out
    bob = (1, 0, -1, 0, 1, 0, -1, 0)
    A = {
        "idle": [fly(k) for k in range(4)],
        "walk": [fly(k, 9, flex=(0, 1, 0, -1)[k]) for k in range(4)],
        "wind": [fly(0, 4, (2, 1), (True, False), back=1), fly(1, 3, (3, 3), (True, True), back=2)],
        "hit": [fly(1, 8, (None, 3), (False, True), (3, 0), 1), fly(2, 8, (None, None), blast=(1, 3), back=3), fly(3, 7, (None, None), blast=(0, 1), back=2)],
        "rest": [fly(0, 6, (None, None), back=1), fly(1, 6, (0, 0))],
        "set": [fly(0, 9, flex=2), fly(1, 10, flex=4), stand(0, ((6, 6), (19, 7)), (0, 2)), stand(0, ((7, 3), (20, 3)), (0, 3)), stand(0, ((7, 0), (20, 0)), (0, 4)), stand(0, ((7, 0), (20, 0)), (0, 2))],
        "s_idle": [stand(0), stand(0, d=(0, 1))],
        "s_walk": [stand(i, steps(i), (0, bob[i])) for i in range(8)],
        "s_wind": [stand(0, ((7, 0), (20, 0)), (0, 1), spin=1, hot=1), stand(0, ((7, 0), (20, 0)), (-1, 1), spin=2, hot=2)],
        "s_hit": [stand(0, ((7, 0), (20, 0)), (-1, 1), i, (2, 1, 2)[i], 2, (3, 2, 3)[i]) for i in range(3)],
        "s_rest": [stand(0, ((7, 0), (20, 0)), (0, 1), 1, 0, 1), stand(0)],
    }
    add("skyhawk", 30, 84, (A, (22, 23), {"s_tip": (32, 14), "jet_tip": (-5, 14)}))


# --- bomber: a drum of guns with wings, that hangs itself in the sky and fires down -----------------
def bomber():
    P, L = "iron", "cyan"
    LEN = 21

    def barrel(hot):
        def look(u, v):
            a = abs(v)
            if not -5 <= u <= LEN:
                return None
            r = 4.0 if u < 4 else 3.0 if u < 7 else 2.6 if u < 15 else 2.0 if u < 16.5 else 3.4
            if a > r:
                return None
            if 4 <= u < 5.4 or 14 <= u < 15.2:
                return ("gold", 5 if v < -1 else 4 if v < 1 else 2)
            if 7 <= u < 14 and a < 1.1:
                return (L, 5 if hot > (u - 7) / 4.0 else 4 if int(u) % 3 else 2)
            if 17.8 <= u < 19 and a < 2.4:
                return (L, 5) if hot else ("iron", 1)
            if u >= 16.5:
                return ("steel", 4 if v < -1.6 else 3 if v < 1 else 2)
            return ("steel" if u < 7 else "iron", 5 if v < -r + 1.1 else 4 if v < -0.4 else 3 if v < r - 1.2 else 2)
        return look

    def nacelle(f, x, y, k, hot, turn=0):
        """The great drum: ribbed cowl, gold bands, and a lit mouth full of gun barrels."""
        plate(f, [(0, 4), (3, 1), (8, 0), (12, 1), (12, 17), (8, 18), (3, 17), (0, 14)], P, 5, 1, (4, 7), 5, d=(x, y))
        for q in (2, 9):
            for j in range(19):
                if (x + q, y + j) in f.px and 0 < j < 18:
                    f.dot("gold", (5 if j < 4 else 4 if j < 8 else 3 if j < 13 else 2), (x + q, y + j))
        # the mouth, seen a little from the side
        cells = {}
        for j in range(-9, 10):
            for i in range(-4, 5):
                e = (i / 4.2) ** 2 + (j / 9.2) ** 2
                if e > 1:
                    continue
                if e > 0.5:
                    cells[x + 12 + i, y + 9 + j] = ("steel", 5 if j < -4 else 4 if j < 1 else 3 if j < 5 else 2)
                else:
                    cells[x + 12 + i, y + 9 + j] = ("iron", 1)
        f.paint(cells)
        for i in range(5):
            a = i * 2 * math.pi / 5 + turn * 0.42
            px, py = round(x + 12 + 1.4 * math.cos(a)), round(y + 9 + 3.9 * math.sin(a))
            f.dot("steel", 4, (px, py)); f.dot("steel", 2, (px, py + 1))
        f.dot(L, 3 + hot, (x + 12, y + 8), (x + 12, y + 9), (x + 12, y + 10), (x + 11, y + 9), (x + 13, y + 9))
        if hot > 1:
            f.dot(L, 4, (x + 12, y + 7), (x + 12, y + 11), (x + 11, y + 8), (x + 13, y + 10), (x + 11, y + 10), (x + 13, y + 8))

    def body(f, x, y, k, burn):
        jet(f, -3 + x, 12 + y, 4, burn, k, "ice")
        f.g(-3 + x, 10 + y, [" 344", "3d33", "2e23", "2e23", "2d22", " 112"], "iron", L, rim=True)
        plate(f, [(0, 11), (5, 10), (11, 6), (18, 6), (18, 21), (12, 20), (5, 17), (0, 15)], P, 4, 1, (4, 9), 5, d=(x, y))
        line(f, (1 + x, 14 + y), (15 + x, 15 + y), "gold", 3)
        # the bridge: an arched window set in a cowl
        f.g(6 + x, 2 + y, ["   34445  ", "  344hh45 ", " 34hAAAhh ", " 3hAcdeeAh", "33hAbcdeAh", "3344hhhhh4", "2334444444"], P, L, "gold", rim=True)

    def wing(f, pts, near, x, y, seams, trim, lit=0):
        plate(f, pts, P, 4 if near else 2, 2 if near else 1, seams, 5 if near else 3, d=(x, y))
        for a, b in trim:
            line(f, (a[0] + x, a[1] + y), (b[0] + x, b[1] + y), "gold", 4 if near else 3)

    def fly(k, burn=5, hot=0, back=0, turn=0, shot=0, dip=0):
        f = Fig()
        x, y = -back, 3
        wing(f, [(5, 11), (14, 9), (6, 1 + dip), (-3, -3 + dip), (-6, -2 + dip)], False, x, y, (1,), [((-5, -2 + dip), (5, 2 + dip))])
        body(f, x, y, k, burn)
        nacelle(f, 17 + x, 4 + y, k, hot, turn)
        # near wing laid back along the flank
        wing(f, [(4, 15), (15, 15), (7, 22 - dip), (-4, 25 - dip), (-6, 24 - dip)], True, x, y, (1, 7), [((13, 17), (6, 22 - dip))])
        f.g(5 + x, 16 + y, ["hWh", "WhW", " h "], "gold", "gold", "gold")
        f.dot(L, 5 if k % 2 else 4, (-5 + x, 24 + y - dip), (-6 + x, -2 + y + dip))
        if shot:
            flash(f, 33 + x, 13 + y, shot, "cyan")
        return f

    def deploy(k, back=0.0, hot=0, shot=0, drop=0, out=1.0):
        """out: how far it is through unfolding: the wings grow from their roots, the gun swings down."""
        f = Fig()
        x, y = 0, 1 + drop
        far = lambda *p: [(14 + (a - 14) * out, 6 + (b - 6) * out) if b < 8 else (a, b) for a, b in p]
        near = lambda *p: [(6 + (a - 6) * out, 9 + (b - 9) * out) if b < 9 else (a, b) for a, b in p]
        # both wings thrown up and locked, their edges burning
        wing(f, far((10, 9), (17, 8), (26, -7), (23, -8), (12, -1)), False, x, y, (18,), [far((17, 6), (25, -6))])
        wing(f, near((3, 12), (12, 10), (5, -2), (-5, -8), (-7, -6), (-2, 4)), True, x, y, (0, 5), [near((10, 9), (4, -2)), near((4, -2), (-5, -8))])
        for i in range(4 if out == 1 else 0):
            on = 5 if (i + k) % 4 == 0 or hot > 1 else 3
            f.dot(L, on, (-3 + i * 2 + x, -4 + i * 4 + y), (-2 + i * 2 + x, -3 + i * 4 + y))
            f.dot(L, on, (22 - i * 2 + x, -4 + i * 3 + y))
        # the long gun, out of its cradle and aimed at the ground
        tilt = 40 * out
        a = math.radians(tilt)
        hand = (12 + x - back * math.cos(a), 20 + y - back * math.sin(a))
        f.limb([(8 + x, 16 + y), (hand[0] - 1, hand[1])], "iron", 4)
        body(f, x, y, k, 3)
        nacelle(f, 17 + x, 3 + y, k, 0)
        t = bar(f, hand, tilt, LEN, barrel(hot))
        f.g(round(hand[0]) - 5, round(hand[1]) - 5, ["  34445  ", " 34hhh45 ", " 3h434h45", "3h4ded4h4", "3h3eee3h4", "2h3ded3h3", " 2h333h3 ", " 122hh22 ", "   122   "], "steel", L, "gold", rim=True)
        # clamps at the wing roots
        for q in ((4, 8), (13, 6)):
            f.g(q[0] + x, q[1] + y, ["ghi", "h#i", "fgh"], "steel", L, "gold", rim=True)
        if hot:
            for i in range(-hot, hot + 1):
                for j in range(-hot, hot + 1):
                    if abs(i) + abs(j) <= hot:
                        f.put(round(t[0]) + i, round(t[1]) + j, L, 5 if abs(i) + abs(j) < hot else 4)
        if shot:
            B = Tool({1: ["  34  ", " 34454", "345555", " 34454", "  34  "], 3: ["    3  4     ", "   344 3 4   ", " 344554 4    ", "34555555544 3", "3555555555554", "34555555544 3", " 344554 4    ", "   344 3 4   ", "    3  4     "]}[shot], [L], (0, 2 if shot == 1 else 4))
            f.paint(B.at((t[0] + 1, t[1] + 1), 40), False)
        return f, t
    A = {
        "idle": [fly(k) for k in range(4)],
        "walk": [fly(k, 8, dip=(0, 1, 0, -1)[k]) for k in range(4)],
        "wind": [fly(0, 4, 1, 1, 1), fly(1, 4, 2, 1, 2)],
        "hit": [fly(1, 6, 2, 2, 3, 3), fly(2, 6, 2, 1, 4, 2), fly(3, 6, 1, 1, 5, 1)],
        "rest": [fly(0, 5, 1, 0, 6), fly(1, 5, 0)],
        "set": [fly(1, 4, dip=2), fly(2, 3, dip=4)] + [deploy(k, back=9 - 9 * q, out=q)[0] for k, q in enumerate((0.25, 0.5, 0.75, 0.92))],
        "s_idle": [deploy(k)[0] for k in range(4)],
        "s_wind": [deploy(0, 1, 1)[0], deploy(1, 2, 2)[0], deploy(2, 3, 3)[0]],
        "s_hit": [deploy(0, 6, 0, 3, -1)[0], deploy(1, 4, 0, 1, -1)[0], deploy(2, 2)[0]],
        "s_rest": [deploy(3, 1)[0], deploy(0)[0]],
    }
    add("bomber", 34, 92, (A, (33, 16), {"s_tip": deploy(0)[1], "jet_tip": (-4, 17)}))


# --- chopper: sticks, canvas, two fans and a masked pilot -------------------------------------------
def chopper():
    def fan(f, cx, cy, k):
        """A hooped fan lying flat, seen from a little above: a leather hoop, two thin blades going round."""
        rx, ry = 6.2, 3.3
        cells = {}
        for y in range(-3, 4):
            for x in range(-7, 8):
                if (x / rx) ** 2 + (y / ry) ** 2 > 1.0:
                    continue
                rim = ((abs(x) + 1) / rx) ** 2 + (y / ry) ** 2 > 1.0 or (x / rx) ** 2 + ((abs(y) + 1) / ry) ** 2 > 1.0
                cells[cx + x, cy + y] = ("leather", 5 if y < 0 and x > 0 else 4 if y < 1 else 3) if rim else ("dusk", 1)
        for b in range(2):
            a = k * math.pi / 8 + b * math.pi / 2
            for r in range(-6, 7):
                q = (cx + round(r * 0.8 * math.cos(a)), cy + round(r * 0.38 * math.sin(a)))
                if cells.get(q, ("",))[0] == "dusk":
                    cells[q] = ("ice", 4 if b == 0 else 2)
        f.paint(cells)
        f.dot("gold", 5, (cx, cy)); f.dot("gold", 3, (cx, cy + 1))

    def rocket(f, x, y):
        f.dot("bone", 4, *[(x + i, y) for i in range(2, 9)]); f.dot("bone", 2, *[(x + i, y + 1) for i in range(2, 9)])
        f.dot("red", 4, (x + 9, y), (x + 10, y)); f.dot("red", 3, (x + 9, y + 1), (x + 10, y + 1), (x + 11, y + 1)); f.dot("red", 5, (x + 11, y))
        f.dot("orange", 3, (x, y - 1), (x + 1, y), (x + 1, y + 1), (x, y + 2))

    def rack(f, x, y, left, slide=0):
        """Three rockets on a hanging frame; `left` are still there."""
        cells = {}
        for j in range(9):
            for i in (3, 7):
                cells[x + i, y - 1 + j] = ("wood", 3)
        for i in range(1, 10):
            cells[x + i, y + 6] = ("wood", 4 if i % 4 != 3 else 5)
        f.paint(cells)
        for i in range(left):
            g = Fig()
            rocket(g, x + slide + (i % 2), y + i * 3)
            f.paint(g.px)
        for j in range(left * 3):
            f.dot("leather", 4 if j % 3 == 0 else 2, (x + 4, y + j), (x + 7, y + j))

    def sail(f, x, y, flap):
        """Patched canvas on bent ribs over the pilot's head, scalloped behind like a bat's wing."""
        top = [(26, 2), (21, -4), (10, -6), (-7, -5 - flap)]
        ends = [(-7, -5 - flap), (-5, 5 - flap), (4, 6), (14, 4), (26, 2)]
        apex = (21, -5)
        low = []
        for a, b in zip(ends, ends[1:]):
            m = ((a[0] + b[0]) / 2.0, (a[1] + b[1]) / 2.0)
            low += [a, (m[0] * 0.8 + apex[0] * 0.2, m[1] * 0.8 + apex[1] * 0.2 - 0.5)]
        cells = plate(f, top[:-1] + low, "bone", 4, 3, (), 5, d=(x, y))
        for (cx, cy), c in cells.items():
            u, v = cx - x, cy - y
            # every other panel falls in shade; ribs show at the hem; a red band crosses the tips
            a = math.atan2(v - apex[1], apex[0] - u)
            turn = sum(1 for e in ends[1:-1] if a > math.atan2(e[1] - apex[1], apex[0] - e[0]))
            near = min(math.hypot(u - e[0], v - e[1]) + 3 * abs((u - apex[0]) * (e[1] - apex[1]) - (v - apex[1]) * (e[0] - apex[0])) / math.hypot(e[0] - apex[0], e[1] - apex[1]) for e in ends[1:-1])
            if c[1] == 5:
                continue
            if -3 <= u <= -1:
                f.put(cx, cy, "red", 4 - turn % 2)
            elif near < 6:
                f.put(cx, cy, "wood", 3)
            else:
                f.put(cx, cy, "bone", 4 if turn % 2 == 0 else 3)
        for e in ends:
            f.dot("wood", 4, (e[0] + x, e[1] + y))

    def frame(k, d=(0, 0), left=3, slide=0, shot=0, lean=0, flap=0):
        f = Fig()
        x, y = d
        y -= 2
        # struts from the keel up to the sail, far side first
        f.limb([(19 + x, 17 + y), (17 + x, 0 + y)], "wood", 1, 1)
        fan(f, -2 + x, 14 + y, k)
        fan(f, 25 + x, 12 + y, k + 2)
        f.limb([(-3 + x, 17 + y), (19 + x, 18 + y), (25 + x, 15 + y)], "wood", 2)
        for q in ((-1, 17), (4, 18), (16, 18), (21, 17)):
            f.dot("leather", 5, (q[0] + x, q[1] + y)); f.dot("leather", 3, (q[0] + x, q[1] + 1 + y))
        # scarf in the wind
        w = [(0, 0, -1, -1), (0, -1, -1, 0), (0, 0, 1, 0), (0, 1, 0, -1)][k % 4]
        for i in range(9):
            for j in range(2 if i < 6 else 1):
                f.put(8 - i + x + lean, 10 + j + w[min(3, i // 2)] + y, "red", (4 if j == 0 else 2))
        # the pilot astride the keel: hood, mask, coat, a hand on the yoke
        f.limb([(9 + x, 16 + y), (14 + x, 16 + y), (15 + x, 20 + y)], "cloth", 3)
        f.g(14 + x, 21 + y, ["344 ", "2334"], "hair", rim=True)
        f.g(7 + x + lean, 10 + y, [" 34445 ", "3444445", "334h445", "23h4443", "ghhhhih"], "cloth", "leather", "gold", rim=True)
        f.limb([(19 + x, 17 + y), (18 + x, 12 + y)], "wood", 1)
        f.limb([(10 + x + lean, 12 + y), (13 + x + lean, 14 + y), (17 + x, 12 + y)], "leather", 2)
        f.dot("skin", 4, (17 + x, 12 + y), (18 + x, 12 + y)); f.dot("skin", 2, (17 + x, 13 + y), (18 + x, 13 + y))
        face(f, 4 + x + lean, 3 + y)
        f.g(6 + x + lean, 2 + y, [
            "  34445 ",
            " 3344455",
            " 2333445",
            " 23     ",
            " 23     ",
            "  2     ",
        ], "leather", rim=True)
        look(f, 4 + x + lean, 3 + y)
        sail(f, x, y - 1, flap)
        f.limb([(17 + x, 17 + y), (21 + x, 2 + y)], "wood", 1); f.limb([(3 + x, 17 + y), (2 + x, 6 + y)], "wood", 1)
        rack(f, 1 + x, 20 + y, left, slide)
        if shot:
            jet(f, 0 + x, 20 + left * 3 + y, 3, 3 * shot, k)
            flash(f, 13 + x, 21 + left * 3 + y, shot)
        return f
    A = {
        "idle": [frame(k) for k in range(4)],
        "walk": [frame(k, (0, (0, 0, 1, 0)[k]), lean=1, flap=(0, 1, 0, -1)[k]) for k in range(4)],
        "wind": [frame(0, (-1, 0), slide=1), frame(1, (-2, -1), slide=3)],
        "hit": [frame(1, (-3, 0), 2, 1, 3), frame(2, (-2, 1), 1, 1, 2), frame(3, (-1, 1), 0, 0, 1)],
        "rest": [frame(0, (0, 0), 0), frame(1, (0, 0), 2)],
    }
    add("chopper", 24, 80, (A, (15, 21), {}))


# --- cruiser: a cathedral with a gun for a nave ------------------------------------------------------
def cruiser():
    BATTERY = [(6, 24), (14, 25), (22, 24), (8, 36), (17, 37), (24, 36)]

    def spire(f, x, y, h, w=5):
        """A needle of black iron on a stone shaft, crocketed in gold."""
        m = w // 2
        roof = w * 2 - 1
        f.dot("gold", 5, (x + m, y - 3), (x + m, y - 2)); f.dot("gold", 4, (x + m - 1, y - 2), (x + m + 1, y - 2)); f.dot("gold", 3, (x + m, y - 1))
        cells = {}
        for j in range(roof):
            r = (j + 1) * (m + 0.5) / roof
            for i in range(-m, m + 1):
                if abs(i) <= r:
                    cells[x + m + i, y + j] = ("iron", 5 if i == 0 and j % 3 == 0 else 4 if i == 0 else 3 if i > 0 else 2)
            if j % 4 == 3:
                cells[x + m + int(r) + 1, y + j] = ("gold", 4); cells[x + m - int(r) - 1, y + j] = ("gold", 3)
        for j in range(h):
            for i in range(w):
                cells[x + i, y + roof + j] = ("stone", (2, 2, 3, 3, 3, 4, 4)[i] if w > 5 else (2, 3, 3, 4, 4)[i])
        for i in range(-1, w + 1):
            cells[x + i, y + roof] = ("gold", 4 if i > m else 3)
        f.paint(cells)
        for i in range(1, w - 1, 2):
            f.dot("fire", 5, (x + i, y + roof + 3)); f.dot("fire", 4, (x + i, y + roof + 4)); f.dot("fire", 3, (x + i, y + roof + 5))
            f.dot("stone", 0, (x + i, y + roof + 2))

    def frame(k, burn=7, shots=(), warm=False, charge=0, blast=0, d=(0, 0)):
        f = Fig()
        x, y = d
        y += 5
        # stern: a wall of engines
        for q in (22, 27, 32):
            jet(f, -6 + x, q + y, 4, burn, k + q)
        plate(f, [(-1, 19), (4, 17), (6, 40), (1, 38), (-3, 34), (-3, 22)], "iron", 4, 1, (1,), 5, d=(x, y))
        for q in (21, 26, 31):
            f.g(-6 + x, q + y, [" 344", "d333", "e233", "e223", "d222", " 112"], "steel", "fire", rim=True)
        # the bridge spire and its lesser ones, behind the nave
        spire(f, 20 + x, 1 + y, 3, 5)
        spire(f, 2 + x, 4 + y, 9, 5)
        spire(f, 9 + x, -10 + y, 14, 7)
        # the bridge itself: a lit gallery round the great spire
        f.g(7 + x, 7 + y, ["ghhhhhhhhii", "34e4e4e4e45", "23d3d3d3d34", " 222222222 "], "stone", "fire", "gold", rim=True)
        # nave: a steep lead roof, a gallery of lancets
        plate(f, [(6, 16), (9, 11), (24, 11), (27, 16), (27, 24), (6, 24)], "stone", 3, 2, (), 4, d=(x, y))
        for j in range(4):
            for i in range(9 - j, 25 + j):
                if (i + x, 11 + j + y) in f.px:
                    f.put(i + x, 11 + j + y, "red", (3, 2, 2, 1)[j] - ((i + j) % 4 == 0 and j < 3))
        for i in range(6, 27):
            f.put(i + x, 15 + y, "gold", 3 if i % 5 else 5)
        for q in range(4):
            wx = 7 + q * 5
            f.g(wx + x, 16 + y, [" 000 ", " 0d0 ", " ded ", " ded ", " cdc ", " cdc ", " bcb "], "stone", "fire")
            f.dot("fire", 5 if (q + k) % 5 else 4, (wx + 2 + x, 18 + y), (wx + 2 + x, 19 + y))
        # flying buttresses: a pinnacle out on the belt, an arch back to the roof
        for q in range(5):
            bx = 7 + q * 5
            f.dot("gold", 5, (bx + x, 12 + y)); f.dot("stone", 5, *[(bx + x, j + y) for j in range(13, 24)]); f.dot("stone", 2, *[(bx + 1 + x, j + y) for j in range(17, 24)])
            f.dot("stone", 5, (bx + 1 + x, 13 + y), (bx + 2 + x, 12 + y))
        # hull: a dark keel under an armoured belt
        plate(f, [(0, 31), (32, 31), (30, 40), (24, 42), (10, 42), (3, 39)], "iron", 3, 1, (6, 14, 22), 4, d=(x, y))
        plate(f, [(-1, 23), (32, 23), (34, 34), (26, 35), (4, 35), (-1, 32)], "steel", 3, 1, (3, 11, 19, 27), 5, d=(x, y))
        for i in range(-1, 32):
            f.put(i + x, 23 + y, "gold", 4 if i % 8 else 5); f.put(i + x, 24 + y, "gold", 2)
        for i in range(0, 32):
            f.put(i + x, 33 + y, "gold", 3 if i % 8 else 5)
        for q in range(6):
            f.dot("fire", 4 if (q + k) % 6 else 5, (4 + q * 4 + x, 29 + y), (4 + q * 4 + x, 30 + y))
        # portholes, deck over deck: specks that stay specks however big she is made
        for q in range(15):
            if (q * 7 + k) % 9:
                f.dot("fire", 4 if (q * 5) % 3 else 3, (2 + q * 2 + x, 26 + y))
            if q < 11 and (q * 5) % 7:
                f.dot("fire", 3 if q % 3 else 4, (5 + q * 2 + x, 35 + y))
        # lantern spire hung from the keel
        f.g(11 + x, 41 + y, ["ghhhhhi", " 23344 ", " 2cde4 ", "  cd4  ", "  234  ", "   h   ", "   g   "], "iron", "fire", "gold", rim=True)
        # banner on the flank
        w = (0, 1, 0, -1)[k % 4]
        for j in range(9):
            for i in range(5):
                if j == 8 and i in (1, 3):
                    continue
                f.put(16 + i + x + (w if j > 5 else 0), 26 + j + y, "red", (2, 3, 4, 3, 2)[i])
        f.dot("gold", 5, (18 + x, 28 + y), (18 + x, 29 + y), (18 + x, 30 + y), (18 + x, 31 + y)); f.dot("gold", 4, (17 + x, 27 + y), (19 + x, 27 + y), (17 + x, 30 + y), (19 + x, 30 + y))
        p = x - 11  # the bow is drawn eleven pixels ahead of where it sits
        # the great gun, held in the jaws of the prow
        f.g(36 + p, 24 + y, [
            "                    ghi    ",
            "3444444444444444444ghhi4445",
            "3bdbdbdbdbdbdbdbdb4ghhi4AA5",
            "3cececececececececeghhi4bbA",
            "2bdbdbdbdbdbdbdbdb3ghhi3AA4",
            "1222222222222222222fghh2334",
            "                    fgh    ",
        ], "iron", "fire", "gold", rim=True)
        # upper jaw: three overlapping plates stepping down to a point, a crimson stripe by the mouth
        plate(f, [(33, 13), (40, 13), (44, 17), (44, 26), (33, 26)], "steel", 4, 2, (), 5, d=(p, y))
        plate(f, [(41, 16), (47, 17), (51, 21), (50, 26), (41, 26)], "steel", 4, 2, (), 5, d=(p, y))
        plate(f, [(47, 20), (54, 23), (59, 26), (47, 26)], "steel", 4, 2, (), 5, d=(p, y))
        # lower jaw, with the ram
        plate(f, [(33, 31), (45, 31), (45, 39), (40, 43), (33, 42)], "steel", 3, 1, (), 4, d=(p, y))
        plate(f, [(43, 31), (51, 31), (56, 34), (62, 38), (52, 38), (43, 40)], "steel", 3, 1, (), 4, d=(p, y))
        for i in range(34, 57):
            if (i + p, 25 + y) in f.px:
                f.put(i + p, 25 + y, "red", 4 if i % 3 else 2)
            if i < 52:
                f.put(i + p, 31 + y, "red", 3 if i % 3 else 2)
        for a, b, t in (((33, 13), (40, 13), 5), ((40, 13), (43, 16), 4), ((47, 17), (50, 20), 4), ((44, 38), (40, 42), 3), ((52, 37), (61, 38), 3)):
            line(f, (a[0] + p, a[1] + y), (b[0] + p, b[1] + y), "gold", t)
        for q in (42, 46, 50, 54):
            f.dot("bone", 5, (q + p, 26 + y)); f.dot("bone", 3, (q + p, 27 + y))
            if q < 54:
                f.dot("bone", 4, (q + 2 + p, 30 + y))
        # a winged sun on the bow
        f.g(34 + p, 16 + y, ["h      hi ", "ih h  hiji", "iihhhhijji", " hihhhhiih", "  hhh  hh "], "bone", "fire", "gold", rim=True)
        # small batteries
        for i, (bx, by) in enumerate(BATTERY):
            f.g(bx + x, by + y, ["345  ", "34444", "223  "], "iron", rim=True)
            if warm:
                f.dot("red", 4, (bx + 5 + x, by + 1 + y))
            if i in shots:
                f.g(bx + 4 + x, by - 1 + y, [" 4 3   ", "34554  ", "4555554", "34554  ", " 4 3   "], "red", rim=True)
        if charge:
            # coils light from the breech forward, then the mouth fills
            for i in range(14):
                if i < charge * 3:
                    f.dot("fire", 5 if (i + k) % 2 else 4, (37 + i + p, 27 + y))
            r = charge * 1.05
            for j in range(-7, 8):
                for i in range(-7, 8):
                    q = math.hypot(i, j)
                    ray = (i == 0 or j == 0) and q < r * 1.7 and charge > 2
                    if q <= r or ray:
                        f.put(63 + i + p, 27 + j + y, "fire", 5 if q < r * 0.6 else 4 if q < r * 0.85 else 3)
            for i in range(charge * 2):
                a = i * 2.4 + k * 0.9
                q = r + 2 + (i * 5 + 9 - k) % 5
                f.dot("fire", 4 if i % 2 else 3, (round(63 + q * math.cos(a)) + p, round(27 + q * math.sin(a)) + y))
        if blast:
            far, wide = ((0, 0), (10, 4), (24, 9))[blast]
            cells = {}
            for j in range(-wide, wide + 1):
                # rows of ragged flame swelling out of the mouth, longest at the heart, with a hot core
                out = abs(j) / (wide + 0.5)
                back = round(wide * out * out * 1.1) - 1
                reach = far * (1.0 - out) ** 0.7 * (1.0 if j == 0 else 0.7 + 0.35 * rnd(j, k, 11)) + back * 0.8 + 2
                for i in range(back, round(reach)):
                    u = i / far * 0.9 + out * 0.7
                    cells[62 + i + p, 27 + j + y] = ("fire", 5 if u < 0.5 else 4 if u < 0.72 else 3 if u < 0.92 else 2)
            f.paint(cells)
        return f
    A = {
        "idle": [frame(k) for k in range(4)],
        "walk": [frame(k, 11) for k in range(4)],
        "wind": [frame(0, warm=True), frame(1, warm=True)],
        "hit": [frame(0, shots=(0, 4), warm=True), frame(1, shots=(2, 3), warm=True), frame(2, shots=(1, 5))],
        "s_idle": [frame(k, charge=1) for k in range(2)],
        "s_wind": [frame(k, 7, charge=1 + k) for k in range(5)],
        "s_hit": [frame(0, 14, blast=2, d=(-4, 0)), frame(1, 12, blast=2, d=(-3, 0)), frame(2, 9, blast=1, d=(-1, 0))],
    }
    add("cruiser", 48, 116, (A, (28, 30), {"s_tip": (53, 32), "jet_tip": (-8, 34)}))
    # The charge under another name, for code that asks for a cast.
    an = PACK.kinds["cruiser"]["info"]["anims"]
    an["cast"] = an["s_wind"]



def build_fx():
    """What they fire, turned to nine headings."""
    S = {
        "missile": (["g..bb........", "hi.3cc4445bb.", "ij33455555ded", "hi.2cc3334bb.", "g..bb........"], ["h..bb........", "ij.3cc4445bb.", "jj33455555ded", "ij.2cc3334bb.", "h..bb........"], ["bone", "red", "fire"], True),
        "heavybolt": (["..b..ccdd...", ".bccddeeedd.", "bcddeeeeeeed", ".bccddeeedd.", "..b..ccdd..."], ["....bccdd...", "bbccddeeedd.", ".cddeeeeeeed", "bbccddeeedd.", "....bccdd..."], ["steel", "cyan"], False),
        "squib": (["gb.......", "hi3444bc.", "ij3445cdd", "hi2333bb.", "gb......."], ["hb.......", "ij3444bc.", "jj3445cdd", "ij2333bb.", "hb......."], ["bone", "red", "orange"], True),
        "lance": (["bcddddddddc", "cdeeeeeeeed", "bcddddddddc"], [".bcddddddc.", "bcdeeeeeeee", ".bcddddddc."], ["steel", "red"], False),
    }
    rows = []
    for a, b, ramps, solid in S.values():
        tools = [Tool(r, ramps, ((max(len(q) for q in r) - 1) / 2.0, (len(r) - 1) / 2.0)) for r in (a, b)]
        for deg in fx.DIRS:
            px = [tools[i % 2].at((12, 12), deg) for i in range(3)]
            rows.append([fx.lined(q) if solid else q for q in px])
    fx.sheet("shot_humans_air", 25, rows, names=list(S), dirs=9)


def build():
    core.PACK.dress = core.HUMAN_DRESS
    skyhawk()
    bomber()
    chopper()
    cruiser()


KINDS = ["skyhawk", "bomber", "chopper", "cruiser"]
