"""The Humans pack's newer kinds: a jet-pack raider, a mine on legs, a drone-ship that drops guns, a flying
ambulance, and the gun the drone-ship drops."""
import math
import core
from core import Fig, Tool, PACK, rnd, brush, sunk
from rig import face, look,  Human, Pose, SMALL, AIMS, register
from machines import add
import fx


def turn(t, ph=0.0):
    return math.sin(2 * math.pi * (t + ph))


# --- raider ----------------------------------------------------------------------------------------
# SMALL moved so that the soles stand on the bottom row of an 18 px canvas.
LEAN = dict(SMALL, n=18, foot=17, body=(5, 7), neck=(2, -1), hip=(7, 8), hip_y=12, near=(6, 8), far=(9, 8), stand=(4, 9), step=3.8)
PISTOL = Tool([
    "..34555444",
    "r344de4455",
    "q233cd2#..",
    "p.12......",
], ["iron", "fire", "gold", "steel", "leather"], (1, 2), tip=(10, 1.2))
JACKET = ["bccdhe", "abhcde", "abchdd", "fghhij", "1bbccd", "1abbcc"]


def raider():
    def pack(f, dx, dy, p):
        x, y, t = dx, dy, p.t
        burn = p.kw.get("burn", 0)
        # winglets, swept up and back like a hawk's
        f.g(-7 + x, -1 + y, ["45        ", "345       ", " 3445     ", " bccd45   ", "  bcdd445 ", "   abcd445", "     abc33"], "steel", "orange", rim=True)
        for q, dark in ((2, 1), (-2, 0)):
            f.g(q + x, 6 + y, [" 34 ", "3445", "2dd4", "2344", "ghhi", "2334", "2233", " 12 "], "iron" if dark else "steel", "fire", "gold", rim=True)
            k = int(t * 8 + (q > 0)) % 2
            n = (1, 3, 6)[burn] + (k if burn else 0)
            for j in range(n):
                u = j / max(1.0, n - 1.0)
                w = 1 if u > 0.55 or burn == 0 else 2
                back = round(j * (0.0, 0.25, 0.6)[burn])
                for i in range(w):
                    f.dot("fire", 5 if u < 0.35 else 4 if u < 0.7 else 2, (q + 1 + i + x - back, 14 + y + j))
        if p.hand2 and p.show:
            f.paint(PISTOL.at(p.hand2, p.kw.get("deg2", p.deg)))

    def head(f, x, y, p):
        face(f, x, y)
        # white hair blown back
        k = 1 if turn(p.t) > 0 else 0
        f.g(x - 1, y - 1, [["  5  45 5 ", " 44 34455 ", "  3444255 ", "45 34 34  ", " 3342     ", "   2      "], [" 5   5 45 ", "  44 34455", " 33444255 ", "  3334 34 ", "4432      ", "   2      "]][k], "bone", rim=True)
        # the scarf: a knot and a long tail over the pack
        f.g(x + 3, y + 7, ["bcdde", "abccd"], "iron", "cloth", rim=True)
        look(f, x, y)
        n = 11 if p.kw.get("burn", 0) else 9
        cells = {}
        for i in range(n):
            w = turn(p.t * 2, -i * 0.11) * min(1.4, i * 0.3)
            droop = -i * 0.12 if p.kw.get("burn", 0) else i * 0.3
            for j in range(2 if i < n - 1 else 1):
                cells[x + 3 - i, round(y + 7 + w + droop) + j] = ("cloth", (4, 2)[j] if i % 4 != 3 else (3, 1)[j])
        f.paint(cells)

    h = Human(LEAN, JACKET, ["iron", "leather", "gold"], "leather", head, leg="dusk", boot="leather", glove="iron", tool=PISTOL, back=pack, cell=56)

    def carry(k, bob):
        s = turn(k)
        return Pose(d=(1, bob), head=(1, 0), hand=(10.5 + s * 1.5, 12 + bob), hand2=(13 - s * 1.5, 10 + bob), deg=28 + 10 * s, deg2=8 - 10 * s, burn=2)

    def aimed(aim, near=(0.0, 0.0), far=(0.0, 0.0), d=(0, 0), t=0.0, burn=1, drop=0.0):
        """near, far: how far back and how many degrees up each pistol is thrown."""
        a = math.radians(aim)
        ca, sa = math.cos(a), math.sin(a)
        n = (8.5 + (4.0 - near[0]) * ca + d[0], 10.0 + (3.8 - near[0]) * sa + d[1] + drop)
        r = (11.0 + (4.0 - far[0]) * ca + d[0], 7.5 + (3.8 - far[0]) * sa + d[1] + drop)
        return Pose(d=d, feet=((3, 0), (10, 0)), hand=n, hand2=r, deg=aim - near[1], deg2=aim - far[1], t=t, burn=burn)

    def rest(i):
        b = (0, 0, 1, 1)[i]
        return Pose(d=(0, b), hand=(10, 13 + b), hand2=(13, 11.5 + b), deg=35, deg2=22, t=i / 4.0)
    A = {"idle": [h.draw(rest(i)) for i in range(4)], "walk": h.walk(carry)}
    tips = []
    for i, aim in enumerate(AIMS):
        tips.append(h.tip_at(aimed(aim)))
        A["wind@%d" % i] = [h.draw(aimed(aim, (2.5, 30), (1.5, 20), (-1, 0), 0.1)), h.draw(aimed(aim, (0.5, 6), (3, 34), (0, 0), 0.2))]
        # the pistols speak in turn
        A["hit@%d" % i] = [h.draw(aimed(aim, (3, 26), (0, 0), (-1, 0), 0.4)), h.draw(aimed(aim, (0.5, 6), (3, 26), (-2, 0), 0.6)), h.draw(aimed(aim, (0, 0), (1, 10), (-1, 0), 0.8))]
        A["rest@%d" % i] = [h.draw(aimed(aim, (1, -12), (1, -8), (0, 1), 0.9, 0, 1.0))]
        A["hold@%d" % i] = [h.draw(aimed(aim, t=q / 4.0)) for q in range(4)]
    register("raider", h, (A, tips[2], {"tips": tips}))


# --- snap mine -------------------------------------------------------------------------------------
@brush(a="pt", b="pt")
def coil(f, a, b, dark=0):
    """A coiled spring standing between a and b: a bright turn, a dark gap, a bright turn."""
    if a[1] > b[1]:
        a, b = b, a
    y0, y1 = round(a[1]), round(b[1])
    cells = {}
    for y in range(y0, y1 + 1):
        x = round(a[0] + (b[0] - a[0]) * (y - y0) / max(1, y1 - y0))
        if (y - y0) % 2:
            cells.update({(x + i, y): ("steel", 5 - dark - (i == -1) - (i == 2) * 2) for i in range(-1, 3)})
        else:
            cells.update({(x + i, y): ("steel", 1) for i in range(0, 2)})
    f.paint(cells)


def leg(f, hip, knee, foot, dark=0):
    """A sprung leg: a coil from hip to knee, a thin bent lath from knee to a hooked wooden foot."""
    coil(f, hip, knee, dark)
    mid = ((knee[0] + foot[0]) / 2.0 + (1.0 if foot[0] > 12 else -1.0), (knee[1] + foot[1]) / 2.0)
    f.limb([knee, mid, (foot[0], foot[1] - 1)], "wood", 1, -1 + dark)
    kx, ky = round(knee[0]), round(knee[1])
    f.paint({(kx, ky): ("leather", 5 - dark), (kx + 1, ky): ("leather", 4 - dark), (kx, ky + 1): ("leather", 3 - dark), (kx + 1, ky + 1): ("leather", 2)})
    x, y, s = round(foot[0]), round(foot[1]), 1 if foot[0] > 12 else -1
    f.paint({(x, y - 1): ("wood", 4 - dark), (x, y): ("wood", 3 - dark), (x + s, y): ("wood", 5 - dark)})


# A small drum: staves 0-5, hide lid and lacing a-e, bone teeth f-j, red-painted hoops k-o.
DRUM = [
    "  i  i  i  i ",
    " hi hi hi hi ",
    " bcdddddeeee ",
    "bccdddddddeee",
    "abbccccccccdd",
    "klmbmmdmmdnnm",
    "2331443144314",
    "2331443144314",
    "2331443144314",
    "klmmmmnnmnnnm",
    " 12213321332 ",
    "  abbbcccb   ",
]
EYE = [" 23455 ", "2000004", "2000004", "2000004", "2000003", " 12233 "]
MISSILE = [" bd ", " bd ", "bcde", "bcde", "3445", "ghhi", "2344", "2344", "bcde", "b  d"]


def snapmine():
    N = 8

    def stand(t=0.0, step=False, d=(0, 0), eye=5):
        f = Fig()
        x, y = d
        legs = []
        # two near legs and two far ones; a leg moves with its opposite
        for i, (hx, hy, kx, ky, fx) in enumerate(((-8, 15, -11, 6, -13), (8, 15, 11, 6, 12), (-6, 10, -7, 2, -9), (6, 10, 7, 2, 9))):
            far = i >= 2
            k = (t + (0.5 if i in (1, 2) else 0.0)) % 1.0
            lift, q = 0, 0.0
            if step:
                if k < 0.5:
                    q = 2.5 - 10.0 * k
                else:
                    s = (k - 0.5) * 2
                    q, lift = -2.5 + 5.0 * s, 4.0 * math.sin(math.pi * s)
            foot = (12 + fx + q, (20 if far else 23) - lift)
            legs.append((far, (12 + hx + x, hy + y), (12 + kx + q * 0.4 + x, ky + y - lift * 0.5), foot))
        for far, a, b, c in legs:
            if far:
                leg(f, a, b, c, 1)
        f.g(5 + x, 7 + y, DRUM, "wood", "leather", "bone", "red", rim=True)
        f.g(10 + x, 11 + y, EYE, "wood", rim=True)
        for i in range(5):
            for j in range(4):
                r = abs(i - 2) + abs(j - 1.5)
                if r < 3:
                    f.dot("red", max(1, eye - (0 if r < 1 else 1 if r < 2 else 3)), (11 + i + x, 12 + j + y))
        for far, a, b, c in legs:
            if not far:
                leg(f, a, b, c, 0)
        return f

    def buried(eye=5, look=0, open_=0, rise=None, burn=0, smoke=0, lamps=0):
        """Under the deck: broken plates round a flat lid. open_ 0..3 parts the lid; rise lifts the missile."""
        f = Fig()
        cx, cy = 11.5, 18.5
        for y in range(13, 24):
            for x in range(-1, 25):
                a = math.atan2((y - cy) / 4.6, (x - cx) / 11.6)
                r = math.hypot((x - cx) / 11.6, (y - cy) / 4.6)
                edge = 1.0 - 0.13 * rnd(int((a + 4) * 3.2), 3, 5)
                if r > edge:
                    continue
                if r > 0.74:
                    s = 3 if y < cy - 1 else 2
                    s += 1 if rnd(int((a + 4) * 3.2), 8, 1) > 0.6 else 0
                    f.put(x, y, "stone" if rnd(int((a + 4) * 3.2), 1, 2) > 0.35 else "leather", s)
                else:
                    f.put(x, y, "iron", 1 if r > 0.62 else 0)
        # the lid, in two leaves
        for y in range(15, 22):
            for x in range(3, 21):
                r = math.hypot((x - cx) / 7.6, (y - cy + 0.5) / 2.9)
                if r > 1.0:
                    continue
                side = -1 if x < cx else 1
                if abs(x - cx) < open_ * 1.6:
                    hot = 2 + burn - math.hypot((x - cx) / 1.8, (y - cy) / 1.4)
                    f.put(x, y, "fire" if burn and hot > 0.6 else "iron", round(min(5, hot + 1)) if burn and hot > 0.6 else 1)
                    continue
                if y == 15 or y == 21 or abs(x - 11.5) > 6.6:
                    f.put(x, y, "red", 3 if y < 18 else 2)
                elif (x + 1) % 4 == 0:
                    f.put(x, y, "wood", 1)
                else:
                    f.put(x, y, "wood", 4 if y < 17 else 3 if y < 20 else 2)
        # teeth along the rim
        if open_ < 2:
            for i in range(5):
                f.dot("bone", 4, (4 + i * 4 - (i > 2), (16, 14, 14, 14, 16)[i])); f.dot("bone", 3, (4 + i * 4 - (i > 2), (17, 15, 15, 15, 17)[i]))
        # leaves standing up on their hinges, toothed
        if open_ >= 2:
            f.g(1, 10, [" i ", "4hc", "34c", "14c", "33c", "13b"], "wood", "leather", "bone", rim=True)
            f.g(20, 10, [" i ", "ch4", "d45", "d41", "c34", "c31"], "wood", "leather", "bone", rim=True)
        if rise is not None:
            m = [r for j, r in enumerate(MISSILE) if rise + j < 18]
            f.g(10, rise, m, "steel", "red", "gold", rim=True)
        for j in range(burn * 3 if rise is not None and rise < 6 else 0):
            y = rise + 10 + j
            if y < 19:
                w = 2 if j < 4 else 1
                for i in range(w * 2):
                    f.dot("fire", 5 if j < 3 else 4 if j < 6 else 3, (12 - w + i, y))
        if open_ < 2:
            # the slit and the eye that looks along it
            f.g(8, 17, ["00000000", "00000000"], "iron")
            f.dot("red", eye, (11 + look, 17), (12 + look, 17), (11 + look, 18), (12 + look, 18))
            if eye > 2:
                f.dot("red", eye - 2, (10 + look, 17), (13 + look, 17), (10 + look, 18), (13 + look, 18))
        for i in range(lamps):
            f.dot("orange", 5, ((6, 9, 14, 17)[i], 21))
        for i in range(smoke):
            a = i * 2 * math.pi / smoke + smoke
            f.ball(11.5 + (2 + smoke) * math.cos(a), 13 + 3.0 * math.sin(a) - smoke * 0.7, 2.6 - smoke * 0.05 + (i % 2) * 0.8, 2.2 + (i % 2) * 0.6, "smoke", lo=2, hi=5)
        return f
    A = {
        "idle": [stand(), stand(d=(0, 1), eye=4)],
        "walk": [stand(i / N, True, (0, (0, -1, -1, 0)[i % 4])) for i in range(N)],
        "set": [stand(d=(0, 1), eye=4)] + [sunk(stand(d=(0, d), eye=3), 22, 12, d * 1.1) for d in (4, 8, 12)] + [buried(1), buried(3)],
        "s_idle": [buried(5, 0), buried(5, 1), buried(4, 1), buried(5, 0), buried(5, -1), buried(4, -1)],
        "s_wind": [buried(5, open_=1), buried(5, open_=2, rise=11, burn=1), buried(5, open_=3, rise=8, burn=2)],
        "s_hit": [buried(0, open_=3, rise=-6, burn=3), buried(0, open_=3, burn=2, smoke=6), buried(0, open_=3, burn=1, smoke=8)],
        "s_rest": [buried(0, open_=2, smoke=0), buried(1, open_=1)],
        "s_hold": [buried(1 + (i == 0), lamps=i + 1) for i in range(4)],
    }
    PACK.add("snapmine", 24, 60, A, (16, 13), s_tip=(12, 2))


# --- hacker ----------------------------------------------------------------------------------------
POD = [" bbcdd44    ", "bcddcde3445 ", "abcchidd4##5", "abbcgcc33345", " aabbcc22   "]


@brush(hinge="pt", tips="pts", patch="sizes")
def sail(f, hinge, tips, ramp, dark=0, patch=None):
    """Canvas on ribs that fan from a hinge to the tips, its free edge scalloped between them."""
    hx, hy = hinge
    # angles are measured from the middle rib, so a vane may point straight back
    mid = math.atan2(sum(y - hy for _, y in tips), sum(x - hx for x, _ in tips))
    turned = lambda x, y: (math.atan2(y - hy, x - hx) - mid + math.pi) % (2 * math.pi) - math.pi
    fan = sorted((turned(x, y), math.hypot(x - hx, y - hy)) for x, y in tips)
    cells = {}
    R = int(max(r for _, r in fan)) + 2
    for y in range(int(hy) - R, int(hy) + R + 1):
        for x in range(int(hx) - R, int(hx) + R + 1):
            a, r = turned(x, y), math.hypot(x - hx, y - hy)
            for i, ((a0, r0), (a1, r1)) in enumerate(zip(fan, fan[1:])):
                if a0 <= a <= a1:
                    k = (a - a0) / (a1 - a0)
                    edge = (r0 + (r1 - r0) * k) * (1.0 - 0.22 * math.sin(math.pi * k))
                    if r <= edge:
                        c = 3 - i % 2 + (1 if r > edge - 1.6 else 0) + (1 if k < 0.3 else 0)
                        cells[x, y] = (ramp, max(1, min(4, c) - dark))
                        if patch and patch[0] < r < patch[1]:
                            cells[x, y] = ("orange", max(1, min(4, c) - dark))
    f.paint(cells)
    for x, y in tips:
        f.limb([hinge, (x, y)], "wood", 1, dark - 1, rim=False)
        f.dot("bone", 4 - dark, (round(x), round(y)))


def hacker():
    def wire(f, a, b, sag, ramp, step):
        cells = {}
        for i in range(25):
            t = i / 24.0
            cells[round(a[0] + (b[0] - a[0]) * t), round(a[1] + (b[1] - a[1]) * t + 4 * sag * t * (1 - t))] = (ramp, step)
        f.paint(cells)

    def frame(k, y=0, pod=0, clamp=0):
        f = Fig()
        flap = (0, 1, 2, 1)[k]
        # far vane up and forward, small tail vane, the open truss and what hangs in it, the near vane
        sail(f, (12, 7 + y), [(18, -4 + flap + y), (13, -7 + flap + y), (7, -6 + flap + y)], "navy", 0)
        sail(f, (0, 14 + y), [(-6, 10 + flap // 2 + y), (-6, 15 + y), (-5, 20 - flap // 2 + y)], "cloth_drab", 0)
        f.limb([(0, 16 + y), (13, 16 + y), (17, 13 + y)], "wood", 1, 0)
        f.dot("red", 3, *[(x, 16 + y) for x in (6, 7, 10, 11)]); f.dot("red", 4, (14, 15 + y), (15, 14 + y), (16, 14 + y))
        for a, b in (((0, 9), (0, 16)), ((12, 9), (12, 16))):
            f.limb([(a[0], a[1] + y), (b[0], b[1] + y)], "wood", 1, 1)
        # a lit cell lashed in the frame, wired to the lens and the pod
        f.g(3, 10 + y, [" hi ", "bcde", "bdee", "bcde", " gh "], "iron", "cyan", "gold", rim=True)
        f.dot("cyan", 5 if k % 2 else 4, (5, 11 + y), (5, 12 + y))
        if pod is not None:
            if pod == 0:
                f.limb([(6, 16 + y), (6, 18 + y)], "leather", 1); f.limb([(11, 16 + y), (11, 18 + y)], "leather", 1)
                wire(f, (2, 15 + y), (4, 20 + y), 0.8, "red", 3)
            py = 18 + pod + (y if pod == 0 else 0)
            f.g(4, py, POD, "steel", "leather", "orange", rim=True)
            if pod:
                f.dot("fire", 5, (6, py + 5), (10, py + 5)); f.dot("fire", 3, (6, py + 6), (10, py + 6))
        if clamp:
            for x, u in ((6, -1), (11, 1)):
                f.dot("leather", 4, (x, 17 + y), (x + u, 18 + y)); f.dot("leather", 3, (x + u, 19 + y))
            wire(f, (2, 15 + y), (1, 20 + y), 0.0, "red", 3)
        # top spar, lashed
        f.limb([(-1, 9 + y), (18, 8 + y)], "wood", 2)
        for x in (1, 7, 15):
            f.dot("leather", 5, (x, 8 + y + (x < 9))); f.dot("leather", 1, (x, 9 + y + (x < 9)))
        sail(f, (11, 7 + y), [(4, -5 + flap + y), (-3, -3 + flap + y), (-6, 3 + flap + y)], "cloth_drab", 0, (8.5, 10.7))
        # the lens, slung from the spar's end in a wooden hoop
        f.g(16, 7 + y, ["   2455  ", "  345555 ", " 34AAAA45", " 3AbcddA5", "23AcdedA5", "23AcddcA4", " 2AbccbA4", " 23AAAA3 ", "  12233  "], "wood", "orange", rim=True)
        f.dot("orange", 5 if k != 2 else 4, (20, 10 + y), (21, 10 + y)); f.dot("orange", 5, (21, 11 + y))
        if clamp:
            f.dot("orange", 4, (19, 11 + y), (20, 12 + y), (21, 12 + y)); f.dot("orange", 5, (20, 11 + y))
        return f
    hover = (0, 0, 1, 0)
    A = {
        "idle": [frame(k, hover[k]) for k in range(4)],
        "walk": [frame(k, hover[k] - 1) for k in range(4)],
        "wind": [frame(1, 1)],
        "hit": [frame(0, 0, pod=3, clamp=1), frame(1, -2, pod=8, clamp=1), frame(2, -1, pod=None, clamp=1)],
    }
    PACK.add("hacker", 24, 64, A, (11, 20))


# --- ambulance -------------------------------------------------------------------------------------
def ambulance():
    def fan(f, cx, cy, r, t):
        cells = {}
        for y in range(int(cy - r - 1), int(cy + r + 2)):
            for x in range(int(cx - r - 1), int(cx + r + 2)):
                d = math.hypot(x - cx, y - cy)
                if d > r + 0.3:
                    continue
                if d > r - 1.8:
                    u = (-(y - cy) + (x - cx) * 0.4) / r
                    cells[x, y] = ("white", 4 if u > 0.4 else 3 if u > -0.4 else 2)
                elif d < 1.2:
                    cells[x, y] = ("gold", 4)
                else:
                    a = (math.atan2(y - cy, x - cx) - t * 2 * math.pi / 3) % (2 * math.pi / 3)
                    cells[x, y] = ("steel", 4) if a < 0.5 else ("steel", 2) if a < 1.0 else ("iron", 1)
        f.paint(cells)

    def frame(k, y=0, shine=0):
        f = Fig()
        t = k / 4.0
        # tail boom and the ring fan
        f.g(2, 10 + y, ["  3344", "233344", "122333"], "white", rim=True)
        fan(f, 3.5, 7.5 + y, 5.2, t)
        # lift jets under the belly
        for q in (9, 20):
            f.g(q, 23 + y, ["23344", " 1bc "], "iron", "ice", rim=True)
            n = (2, 3, 4, 3)[(k + q) % 4]
            for j in range(n):
                f.dot("ice", 5 - j, (q + 2, 25 + y + j)); f.dot("ice", 3, (q + 3 - (j + k) % 2 * 2, 25 + y + j)) if j < n - 1 else None
        # the hull: an egg in plates
        f.ball(16.5, 15 + y, 13.5, 9.0, "white", lo=1, hi=5)
        for x in range(4, 31):
            v = ((x - 16.5) / 13.5) ** 2
            if v < 0.98:
                e = math.sqrt(1 - v) * 9
                if e > 3.4:
                    f.dot("gold", 4 if x % 5 == 0 else 3, (x, 19 + y)); f.dot("gold", 2, (x, 20 + y))
        for x, a, b in ((8, 10, 18), (22, 7, 18)):
            f.dot("white", 1, *[(x, j + y) for j in range(a, b)])
        # canopy
        f.ball(16.5, 15 + y, 13.5, 9.0, "cyan", lo=2, hi=4, clip=lambda x, q: x > 23 and q < 19 + y)
        f.dot("cyan", 5, (26, 10 + y), (27, 11 + y), (27, 12 + y), (28, 12 + y), (28, 13 + y))
        f.dot("gold", 3, *[(24, q + y) for q in range(8, 19)]); f.dot("white", 3, *[(27, q + y) for q in range(14, 19)], (28, 14 + y), (29, 14 + y), (25, 14 + y), (26, 14 + y))
        # buttressed spine
        f.g(9, 4 + y, ["  gh   hi  ", " ghhhiihhij", "34444455555"], "white", "steel", "gold", rim=True)
        # the chalice, inlaid
        f.g(11, 8 + y, ["    d    ", "   ded   ", "   cec   ", " giiiiig ", " ghiiihg ", "  ghihg  ", "    h    ", "   ghi   ", "  ghiih  "], "steel", "red", "gold")
        # the lamp, on an arm out of the bow
        f.limb([(24, 21 + y), (28, 24 + y)], "iron", 2, 0)
        hot = 5 if shine or k % 4 != 2 else 4
        f.g(26, 23 + y, [" ghi ", "gbcdi", "gcddi", "gbcdi", " fgh "], "iron", "red", "gold", rim=True)
        f.dot("red", hot, (28, 25 + y), (29, 25 + y), (28, 24 + y))
        if shine:
            # it flares: a cross of rays, long and short in turn
            for i in range(8):
                a = i * math.pi / 4
                n = (3, 5, 7, 5)[(shine + i * 2) % 4] + (2 if i % 2 == 0 else 0)
                for r in range(4, n + 1):
                    X, Y = round(28 + r * math.cos(a) * (1 if i % 2 == 0 else 0.75)), round(25 + y + r * math.sin(a) * (1 if i % 2 == 0 else 0.75))
                    f.dot("red", 5 if r < n - 1 else 4, (X, Y))
            f.dot("red", 5, *[(27 + i, 25 + y) for i in range(4)], *[(28, 23 + i + y) for i in range(5)])
        return f
    hover = (0, 0, 1, 1)
    A = {
        "idle": [frame(k, hover[k]) for k in range(4)],
        "walk": [frame(k, hover[k] - 1) for k in range(4)],
        "loop": [frame(k, hover[k], 1 + k) for k in range(4)],
    }
    PACK.add("ambulance", 34, 76, A, (28, 25))


# --- autogun ---------------------------------------------------------------------------------------
def autogun():
    GUN = Tool([
        "..34445.......",
        ".344dd44h..355",
        "g334ce444hj445",
        "g3344444hij345",
        "g2333333ghh234",
        ".122222.......",
    ], ["steel", "orange", "iron"], (4, 2.5), tip=(14, 2.5))

    def frame(aim, back=0.0, k=0, hot=0):
        f = Fig()
        # three claws dug into the plate
        for a, b, c, d in (((9, 12), (10, 13), (11, 17), 1), ((8, 11), (4, 12), (2, 18), 0), ((11, 11), (15, 12), (17, 18), 0)):
            f.limb([a, b], "steel", 2, d); f.limb([b, c], "iron", 2, 0)
            f.dot("steel", 4 - d, (c[0] - 1, c[1]), (c[0], c[1]), (c[0] + 1, c[1]), (c[0] + 2, c[1]))
            f.dot("gold", 4, b)
        a = math.radians(aim)
        hand = (9 - back * math.cos(a), 7.5 - back * math.sin(a))
        f.paint(GUN.at(hand, aim))
        # belt box and the pivot
        f.g(5, 10, ["  3445  ", "h344445h", "i334455i", "h223344h", " 122233 "], "navy", "orange", "orange", rim=True)
        f.dot("iron", 4, (5, 5), (5, 4), (5, 3))
        f.dot("orange", 5 if k % 4 < 2 or hot else 2, (5, 2))
        return f, GUN.turn(GUN.tip, hand, aim)
    A, tips = {}, []
    for i, aim in enumerate(AIMS):
        tips.append(frame(aim)[1])
        A["hold@%d" % i] = [frame(aim, k=k)[0] for k in range(4)]
        A["hit@%d" % i] = [frame(aim, 2.5, hot=1)[0], frame(aim, 1.2, hot=1)[0], frame(aim, 0.4)[0]]
    A = dict({"idle": A["hold@2"]}, **A)
    add("autogun", 20, 48, (A, tips[2], {"tips": tips}))


def build():
    core.PACK.dress = core.HUMAN_DRESS
    raider()
    snapmine()
    hacker()
    ambulance()
    autogun()


def build_fx():
    # The mine's missile, turned to its heading, and the raider's charge, tumbling.
    S = {"snapmissile": [["b..b.......", "ghcd344bcd.", "hij3445cdde", "ghbc233bbc.", "a..a......."], ["b..b.......", ".gcd344bcd.", "ghi3445cdde", ".gbc233bbc.", "a..a......."], ["b..b.......", "hicd344bcd.", "ghj3445cdde", "hibc233bbc.", "a..a......."]]}
    rows = []
    for fr in S.values():
        tools = [Tool(r, ["steel", "red", "fire"], (5, 2)) for r in fr]
        for deg in fx.DIRS:
            rows.append([fx.lined(q.at((12, 12), deg)) for q in tools])
    fx.sheet("shot_humans_new", 25, rows, names=list(S), dirs=9)
    t = Tool([".344.", "3bc45", "2ghi4", "2cb34", ".122."], ["iron", "orange", "gold"], (2, 2))
    fx.sheet("spin_humans_new", 17, [[fx.lined(t.at((8, 8), a * 45)) for a in range(8)]], names=["charge"])


KINDS = ["raider", "snapmine", "hacker", "ambulance", "autogun"]
