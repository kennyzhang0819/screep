"""What only the missions need: the three commanders' bases, works and workers, the Lantern on its rails, beacons,
seams and wells, drop pods, the cracks zombies climb out of, the Bell, and the Gravemaw. See docs/rich-style.md."""
import math
import core
from core import Fig, Tool, PACK, INK, WHITE, rnd
from rig import Human, Pose, SMALL, face, look
from beasts import mass, tube, ik, poly, piece, spike, curve, line
from machines import wheel
from structures import shard
from icons import icon
import zombies_big  # its ramps

core.RAMPS.update({
    "seam":     ["#4a1710", "#93320f", "#d85a16", "#f98d2b", "#ffc163", "#fff0c2"],
    "seamdeep": ["#3a0f12", "#6b1f14", "#a83c14", "#e2691c", "#ffa84a", "#ffe6a8"],
    "oil":      ["#0c1c2b", "#12374c", "#1c5f78", "#2f93a4", "#7fd6d6", "#e6ffff"],
    "brass":    ["#2f1c12", "#664122", "#9d6b2f", "#d09c48", "#f3cf7e", "#fff3c9"],
    "velvet":   ["#2a0d18", "#5a1a2a", "#8d2b36", "#bd4a44", "#e58a69", "#ffd9b8"],
    "grave":    ["#1a1b24", "#343642", "#525564", "#777b88", "#a2a6ad", "#d6d8d4"],
    "soil":     ["#17120f", "#2c221c", "#443529", "#5f4b39", "#80684f", "#a88f70"],
})
TAU = 2 * math.pi
wave = lambda t, ph=0.0: math.sin(TAU * (t + ph))


# --- pieces of buildings -------------------------------------------------------------------------------
def wall(f, x0, y0, x1, y1, ramp, course=5, rib=0, hi=4):
    """A wall lit from the upper left, in courses `course` rows high with staggered joints, or with ribs."""
    cells = {}
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            u, v = (x - x0) / max(1, x1 - x0), (y - y0) / max(1, y1 - y0)
            s = hi - 1.5 * v - 0.9 * max(0.0, u - 0.55) - (0.5 if x == x0 else 0)
            if course and (y - y0) % course == course - 1:
                s -= 1
            elif course and (x + (y - y0) // course * 4) % 9 == 0:
                s -= 0.8
            if rib and (x - x0) % rib == rib - 1:
                s -= 1.2
            elif rib and (x - x0) % rib == 0:
                s += 0.6
            cells[x, y] = (ramp, max(1, min(5, round(s))))
    f.paint(cells)


def flame(f, x, y, k, w=5, h=9, ramp="fire"):
    """A standing flame `w` wide and `h` high with its foot at (x, y); k 0..7 licks round."""
    for j in range(h):
        q = j / (h - 1.0)
        sway = 1.4 * q * wave(k / 8.0, -q * 0.7)
        half = w / 2.0 * (1 - q) ** 0.75 * (0.85 + 0.2 * wave(k / 4.0, q * 1.3)) + 0.2
        for i in range(int(-w), int(w) + 1):
            if abs(i - sway) <= half:
                d = abs(i - sway) / max(0.6, half)
                f.put(math.floor(x + i + 0.5), y - j, ramp, 5 if d < 0.45 and q < 0.55 else 4 if d < 0.75 and q < 0.8 else 3 if q < 0.9 else 2)
    if k % 4 < 2:
        f.dot(ramp, 4, (round(x + 1.5 * wave(k / 8.0)), y - h - 1))


def rib(f, a, b, c, w, ramp="bone"):
    """A great bent bone through three points, thinning to its tip but never breaking up."""
    cells = {}
    for i in range(101):
        k = i / 100.0
        x = a[0] * (1 - k) ** 2 + 2 * b[0] * k * (1 - k) + c[0] * k * k
        y = a[1] * (1 - k) ** 2 + 2 * b[1] * k * (1 - k) + c[1] * k * k
        r = max(0.8, w / 2.0 * (1.0 - 0.75 * k))
        for yy in range(int(y - r - 1), int(y + r + 2)):
            for xx in range(int(x - r - 1), int(x + r + 2)):
                if math.hypot(xx - x, yy - y) <= r:
                    s = 2.4 + 1.6 * k + (1 if xx < x - 0.2 * r else -1 if xx > x + 0.4 * r else 0) + (0.6 if (i // 7) % 3 == 0 else 0)
                    cells[xx, yy] = (ramp, max(cells.get((xx, yy), (0, 1))[1], max(1, min(5, round(s)))))
    f.paint(cells)


def steps(f, x0, x1, y, n, ramp="stone"):
    """A flight of `n` broad steps, the lowest at row `y`."""
    for i in range(n):
        a, b = x0 + (n - 1 - i) * 2, x1 - (n - 1 - i) * 2
        yy = y - (n - 1 - i) * 2
        f.dot(ramp, 4, *[(x, yy - 1) for x in range(a, b + 1)])
        f.dot(ramp, 2, *[(x, yy) for x in range(a, b + 1)])
        f.dot(ramp, 5, (a, yy - 1), (a + 1, yy - 1))


def lamp(f, x, y, on=True, ramp="cyan"):
    f.g(x, y, [" d ", "ded", "ded", "dcd", " c "] if on else [" b ", "bcb", "bcb", "bbb", " b "], "iron", ramp, rim=True)


# --- the Marshal: gunmetal, gold trim, red cloth, cyan light ------------------------------------------
def citadel(k):
    f = Fig()
    t = k / 8.0
    steps(f, 1, 46, 47, 3)
    # towers at the sides
    for x0, dark in ((3, 0), (36, 1)):
        wall(f, x0, 20, x0 + 8, 42, "steel", 6, hi=4 - dark)
        f.box(x0 - 1, 16, x0 + 9, 19, "steel", lo=2, hi=4)
        for i in range(0, 11, 4):
            f.g(x0 - 1 + i, 13, ["344", "234", "123"], "steel", rim=True)
        f.dot("gold", 4, *[(x, 20) for x in range(x0 - 1, x0 + 10)])
        f.dot("gold", 2, *[(x, 21) for x in range(x0, x0 + 9)])
        lamp(f, x0 + 3, 24, (k // 2 + dark * 2) % 4 != 3)
        f.dot("iron", 1, *[(x0 + 4, y) for y in range(33, 38)]); f.dot("cyan", 3, (x0 + 4, 34), (x0 + 4, 35))
    # the crystal in the crown, held by four claws
    shard(f, (24, 16), (24, -12), 9, 3.0, TAU * t, 0.2 * wave(t))
    shard(f, (19, 16), (16.5, 1), 5, 2.3, TAU * t + 2, 0)
    shard(f, (29, 16), (32, 3), 5, 2.0, TAU * t + 4, 0)
    # the keep
    wall(f, 11, 15, 36, 43, "steel", 0, 5)
    f.box(9, 12, 38, 16, "steel", lo=2, hi=5)
    f.dot("gold", 4, *[(x, 17) for x in range(10, 38)]); f.dot("gold", 2, *[(x, 18) for x in range(11, 37)])
    for x in (9, 15, 29, 35):
        f.g(x, 6, ["  4 ", " 344", " 234", "2344", "2334", "1233"], "steel", rim=True)
    f.g(14, 7, ["  j", " ij", "ih ", "ih ", "hh ", "gh "], "steel", "steel", "gold", rim=True)
    f.g(31, 7, ["j  ", "ji ", " hi", " hi", " hh", " hg"], "steel", "steel", "gold", rim=True)
    # the gate: a gilt arch, two leaves, light behind them
    f.g(17, 25, [
        "    ghiijh    ",
        "  ghiiiiiijh  ",
        " ghi22332iij  ",
        " gi2234432hij ",
        "ghi23344432ih ",
        "gh1233a34431hh",
        "gh1234a44431gh",
        "gh1234a44431gh",
        "gh123da d4431h",
        "gh123da d4431h",
        "gh1234a44431gh",
        "gh1234a44431gh",
        "gh1234a44431gh",
        "gh1123a33321gh",
        "gh1123a33321gh",
        "gh1112a22211gh",
        "gg1112a22211gg",
    ], "iron", "cyan", "gold", rim=True)
    f.dot("cyan", 5 if k % 8 < 5 else 3, (23, 33), (23, 34)); f.dot("cyan", 4 if k % 8 < 5 else 2, (22, 33), (24, 34))
    # banners down the wall
    for x, ph in ((12, 0.0), (32, 0.35)):
        for j in range(16):
            sh = round(0.8 * wave(t, ph - j * 0.06) * j / 15.0)
            for i in range(4):
                if j > 13 and i in (1, 2):
                    continue
                s = 3 - (i == 3) + (1 if wave(t, ph - j * 0.06 + i * 0.1) > 0.6 else 0) - (j == 0)
                f.put(x + i + sh, 19 + j, "gold" if j == 0 or i in (0, 3) and j > 12 else "red", s)
        f.dot("gold", 4, (x + 1, 24), (x + 2, 24), (x + 1, 26), (x + 2, 26), (x, 25), (x + 3, 25)); f.dot("gold", 5, (x + 1, 25), (x + 2, 25))
    return f


def pod_shape(f, x, y, flip=False):
    """A drop pod standing on its fins: x the middle, y the foot."""
    f.g(x - 6, y - 19, [
        "     ij     ",
        "    hiij    ",
        "    3445    ",
        "   334455   ",
        "   234445   ",
        "  23344455  ",
        "  2334d455  ",
        "  2334d445  ",
        "  2234d445  ",
        "  2233444   ",
        " ghhiiiijjh ",
        "  22334445  ",
        "  2233k445  ",
        "  223klk44  ",
        "  1223k344  ",
        "  12233344  ",
        " 1122233334 ",
        "11 122233 34",
        "1  111222  4",
    ], "steel", "cyan", "gold", "red", rim=True)


def pod_bay(k):
    f = Fig()
    t = k / 8.0
    steps(f, 0, 31, 31, 2)
    # the rail tower behind, and its arm
    for x in (20, 26):
        f.limb([(x, 27), (x, -9)], "steel", 2, 0 if x == 20 else 1)
    for y in range(-7, 26, 5):
        f.limb([(21, y), (26, y + 4)], "iron", 1, 0, rim=False)
    f.box(18, -12, 29, -9, "steel", lo=2, hi=4)
    f.dot("gold", 4, *[(x, -9) for x in range(18, 30)])
    f.dot("red", 5 if k % 8 < 4 else 2, (23, -14), (24, -14)); f.dot("red", 4 if k % 8 < 4 else 1, (23, -13), (24, -13))
    f.limb([(20, 6), (15, 6)], "steel", 2)
    pod_shape(f, 10, 27)
    # steam round its feet
    for i in range(4):
        q = (t * 1.0 + i * 0.25) % 1.0
        f.ball(6 + i * 3 + 2 * wave(q), 27 - q * 7, 2.2 * (1 - q) + 0.4, 1.8 * (1 - q) + 0.4, "smoke", lo=2, hi=4, rim=False)
    # the blockhouse with a lit window
    wall(f, 17, 15, 30, 28, "steel", 0, 4)
    f.box(16, 12, 31, 15, "steel", lo=2, hi=5)
    f.dot("gold", 3, *[(x, 16) for x in range(17, 31)])
    f.g(20, 19, ["bccccccb", "cddddeec", "cdeddddc", "bccccccb"], "iron", "cyan", rim=True)
    f.dot("cyan", 5, (21 + k % 6, 20), (22 + k % 6, 21))
    f.g(21, 25, ["hihihihi"], "iron", "iron", "gold")
    return f


HARD_HAT = ["   hiij  ", "  hiiijj ", " ghiiiiij", "gghhhhiiij"]


def rigger():
    pick = Tool([
        "..........34..",
        "...........44.",
        "...........445",
        "qrsrsrsrsrsj45",
        "pqqqqqqqqqqi44",
        "...........34.",
        "...........33.",
        "..........23..",
    ], ["steel", "red", "gold", "wood", "wood"], (2, 3), tip=(13, 3))
    vest = [" hbccih ", "bhccdih ", "bhccdihd", "abihiiee", "aa3445d5", "abbccddd", "abbccddd"]

    def head(f, x, y, p):
        face(f, x, y + 1)
        f.g(x + 0, y - 1, HARD_HAT, "iron", "iron", "gold", rim=True)
        f.dot("cyan", 5, (x + 8, y)); f.dot("cyan", 4, (x + 8, y + 1))
        look(f, x, y + 1)

    def back(f, dx, dy, p):
        # a frame to carry on
        f.g(1 + dx, 7 + dy, ["3445", "2..4", "2334", "2..4", "2334", "12.3"], "iron", rim=True)
    h = Human(SMALL, vest, ["steel", "cloth", "gold", "leather"], "cloth", head, leg="cloth_dark", boot="leather", glove="leather", tool=pick, back=back)
    return worker_anims(h, rest=-58, at=(12, 13))


def worker_anims(h, rest, at):
    P = lambda **k: h.draw(Pose(**k))

    def carry(k, bob):
        s = math.sin(TAU * k)
        return Pose(d=(0, bob), hand=(at[0] + s, at[1] + bob), deg=rest + 8 * s)
    A = {"idle": [P(hand=at, deg=rest), P(d=(0, 1), hand=(at[0], at[1] + 1), deg=rest + 4, t=0.5)], "walk": h.walk(carry)}
    # digging: up over the shoulder, down hard, a jar, and back
    A["loop"] = [P(d=(-1, 0), hand=(8, 6), hand2=(10, 7), deg=-75, t=0.0), P(d=(-1, -1), hand=(7, 4), hand2=(9, 5), deg=-105, t=0.15), P(d=(-1, -1), hand=(7, 4), hand2=(9, 5), deg=-112, t=0.3),
                 P(d=(1, 0), hand=(13, 7), hand2=(12, 9), deg=-10, t=0.5), P(d=(2, 1), hand=(15, 13), hand2=(13, 12), deg=48, t=0.6), P(d=(2, 1), hand=(15, 12), hand2=(13, 12), deg=42, t=0.7), P(d=(1, 0), hand=(13, 11), hand2=(12, 11), deg=5, t=0.85)]
    return A


# --- the Shepherd: hide, shell, bone, amber light ------------------------------------------------------
def warren(k):
    f = Fig()
    t = k / 8.0
    s = wave(t)
    # the great ribs behind
    for x, b, tip, w in ((5, (-4, 16), (6, -4), 5), (43, (52, 16), (41, -4), 5), (12, (6, 6), (17, -11), 4), (36, (42, 6), (31, -11), 4)):
        rib(f, (x, 34), b, tip, w)
    shard(f, (24, 22), (24, -13), 9, 3.0, TAU * t, 0.2 * s)
    shard(f, (19, 22), (15, 2), 5, 2.2, TAU * t + 2, 0)
    shard(f, (30, 22), (33.5, 1), 5, 2.0, TAU * t + 4, 0)
    # a mound of packed earth and hide, breathing
    mass(f, [(24, 34 - 0.4 * s, 23, 14), (24, 24 - 0.5 * s, 15, 9), (9, 38, 10, 9), (39, 38, 10, 9)], "beast_umber", lambda x, y: -0.8 if rnd(x // 3, y // 2, 5) < 0.16 else 0.7 if rnd(x // 2, y // 2, 8) > 0.86 else 0.0)
    # plates of shell laid over it
    for x, y, w, h in ((10, 25, 8, 5), (17, 20, 8, 5), (31, 20, 8, 5), (38, 25, 8, 5), (4, 33, 7, 5), (44, 33, 7, 5)):
        mass(f, [(x, y, w * 0.62, h * 0.7)], "beast_shell", hi=5)
        f.dot("beast_shell", 1, *[(round(x + i), round(y + 1.5)) for i in (-2, 1, 3)])
    # sacs of young, alight from inside, swelling in turn
    for i, (x, y, r) in enumerate(((8, 38, 3.8), (13.5, 41, 2.8), (40, 38, 3.8), (34.5, 41, 2.8), (3.5, 42, 2.4), (44.5, 42, 2.4))):
        g = wave(t, i * 0.23)
        f.ball(x, y, r + 0.35 * g, r + 0.35 * g, "beast_amber", lo=1, hi=5 if g > 0 else 4)
        f.dot("beast_amber", 5, (round(x - 1), round(y - 1)))
    # the way in: a mouth of tusks over the glow
    for y in range(27, 47):
        for x in range(15, 34):
            d = ((x - 24) / 8.0) ** 2 + (max(0, 36 - y) / 8.5) ** 2
            if d <= 1 and y < 46:
                g = d + max(0, y - 38) * 0.02
                f.put(x, y, "beast_amber" if g < 0.32 + 0.08 * s else "beast_ember", (4 if g < 0.12 else 3 if g < 0.24 else 1) if g < 0.32 + 0.08 * s else 1 if g < 0.72 else 0)
    for i, (x, y, tx, ty) in enumerate(((15, 38, 19, 31), (17, 31, 21, 34), (21, 27.5, 22, 32), (27, 27.5, 26, 32), (31, 31, 27, 34), (33, 38, 29, 31), (15, 45, 19, 39), (33, 45, 29, 39))):
        spike(f, (x, y), (tx, ty), 3)
    # his horns over it, and the bell between them
    for m in (1, -1):
        X = lambda v: 24 + m * v
        curve(f, ((X(3), 23), (X(13), 18), (X(12), 28)), 5, "beast_hide")
        f.dot("beast_hide", 1, (round(X(8)), 20), (round(X(11)), 22), (round(X(12)), 25))
    sw = round(0.8 * wave(t, 0.2))
    f.g(21 + sw, 23, ["  ij  ", " hiij ", " ghij ", "ghhiij", "gghhii", "  jj  "], "iron", "iron", "gold", rim=True)
    for x in range(1, 47, 5):  # stones at its foot
        f.g(x, 44 + (x // 5) % 2, ["344", "123"], "beast_moor", rim=True)
    return f


def brood_pit(k):
    f = Fig()
    t = k / 8.0
    for i in range(7):  # the far side of the ring
        a = math.pi + (i + 0.5) * math.pi / 7
        x, y = 15.5 + 14 * math.cos(a), 20 + 8 * math.sin(a)
        spike(f, (x, y + 2), (x + 3.0 * math.cos(a), y - 8 - 2 * rnd(i, 7)), 4)
    for y in range(10, 31):
        for x in range(0, 32):
            d = math.hypot((x - 15.5) / 14.5, (y - 21) / 9.0)
            if d <= 1:
                rim = d > 0.8
                s = 3 - 1.5 * (y - 21) / 9.0 if rim else 0
                f.put(x, y, "beast_umber" if rim else "beast_ember", max(1, min(4, round(s))) if rim else 1 if d > 0.55 else 2)
    # the young in it, stirring
    for i, (x, y, r) in enumerate(((10, 19, 3.4), (20.5, 18.5, 3.6), (15, 23, 4.2), (6.5, 23, 2.4), (24.5, 22.5, 2.6))):
        g = wave(t, i * 0.27)
        f.ball(x, y - 0.5 * g, r + 0.3 * g, r + 0.3 * g, "beast_amber", lo=1, hi=5 if g > 0.2 else 4)
        f.g(round(x) - 1, round(y - 0.5 * g) - 1, ["1.", ".2"], "beast_ember")
        f.dot("beast_amber", 5, (round(x - r * 0.4), round(y - r * 0.5)))
    for i in range(8):  # and the near side
        a = (i + 0.5) * math.pi / 8
        x, y = 15.5 + 14 * math.cos(a), 21 + 8.4 * math.sin(a)
        spike(f, (x, y + 2), (x + 4.0 * math.cos(a), y - 6 - 2 * rnd(i, 3)), 4)
    # a feeler that tends them
    pts = [(28, 26), (31, 14), (26 + wave(t), 4), (18 + 2 * wave(t), 2), (15 + 3 * wave(t), 7 + wave(t, 0.2))]
    tube(f, pts, (3.0, 2.6, 2.0, 1.6, 1.0), "beast_wine")
    f.dot("beast_amber", 5, (round(pts[-1][0]), round(pts[-1][1] + 1)))
    return f


def grub():
    def draw(ph=0.0, up=0.0, bite=0, t=0.0):
        """A fat grub: segments that ripple as it goes, a hard little head, a saddle to carry on."""
        f = Fig()
        for i in range(4):  # feet, a wave of them
            q = (ph + i * 0.25) % 1.0
            x, y = 3.5 + i * 3.4 + 1.2 * math.cos(TAU * q), 17 - max(0, 1.6 * math.sin(TAU * q))
            f.limb([(4 + i * 3.4, 13), (x, y)], "beast_rust", 2, 1)
        seg = []
        for i in range(5):
            b = 0.9 * wave(ph, -i * 0.22)
            seg.append((2.6 + i * 2.9, 11.4 - b - (up * (i / 4.0) ** 2), 3.0 + 0.5 * (i in (1, 2)), 4.0 + 0.7 * (i in (1, 2)) + 0.3 * b))
        for i, (x, y, rx, ry) in enumerate(seg):
            f.ball(x, y, rx, ry, "beast_ochre", lo=1, hi=5)
            f.dot("beast_rust", 2, (round(x), round(y + ry - 1)))
        hx, hy = round(seg[-1][0] + 1), round(seg[-1][1] - 1)
        f.g(hx - 1, hy - 3, [" 2334 ", "233445", "233344", "123334", " 1223 "], "beast_rust", rim=True)
        f.eye(hx + 2, hy - 1, "ember")
        if bite:
            f.g(hx + 4, hy, ["34", " 4", "3 "], "bone", rim=True)
        else:
            f.g(hx + 4, hy, ["34", "45"], "bone", rim=True)
        f.g(3, round(seg[1][1]) - 6, ["hiiij", "ghhii"], "iron", "leather", "leather", rim=True)
        return f
    return {"idle": [draw(0.0), draw(0.12)], "walk": [draw(i / 8.0, 0.6) for i in range(8)],
            "loop": [draw(0.0, 1.0), draw(0.05, 2.4), draw(0.1, 3.2), draw(0.1, 0.4, 1), draw(0.12, -0.8, 1), draw(0.1, -0.4), draw(0.05, 0.2, 1)]}


# --- the Fence: brass, dark wood, wine-red velvet, warm lamps ------------------------------------------
def vault(k):
    f = Fig()
    t = k / 8.0
    steps(f, 1, 46, 47, 2)
    # stolen goods on both sides
    f.g(0, 33, ["hiiiiih", "h12344h", "hhiiihh", "g12344g", "g12334g", "g12334g", "ghhhhhg", "g11223g", "ggggggg"], "wood", "wood", "gold", rim=True)
    f.g(39, 30, [" 34445  ", "3444445 ", "hiiiijjh", "2334444 ", "2334444 ", "2333444 ", "hhiiiijh", "1233344 ", "1223344 ", "ghhhiiih", " 12233  "], "wood", "wood", "gold", rim=True)
    f.g(41, 23, [" hij ", "ghiij", "ghhii", " ggh "], "wood", "wood", "gold", rim=True)
    # a crystal nobody asks about, in a bird cage on the roof
    shard(f, (24, 9), (24, -9), 7, 3.0, TAU * t, 0.2 * wave(t))
    for x in (17, 20, 24, 28, 31):
        f.limb([(x, 9), (17 + (x - 17) * 0.75 + 1.7, -3), (24, -13)], "brass", 1, 0, rim=False)
    f.g(16, -4, ["ghiiiiiiiiiiiijh"], "iron", "iron", "brass", rim=True)
    f.g(22, -16, [" ij ", "hiij", " hi "], "iron", "iron", "gold", rim=True)
    # the strongroom: banded iron with a slate roof
    wall(f, 7, 13, 40, 44, "iron", 0, 0, 4)
    f.g(5, 9, ["  " + "34" * 16 + "  ", " 2" + "34" * 16 + "5 ", "12" + "23" * 16 + "45", "hh" + "hi" * 16 + "jj"], "grave", "grave", "gold", rim=True)
    for y in (16, 42):
        f.dot("gold", 4, *[(x, y) for x in range(7, 41)]); f.dot("gold", 2, *[(x, y + 1) for x in range(7, 41)])
        f.dot("gold", 5, *[(x, y) for x in range(9, 41, 5)])
    for x in (8, 38):
        f.box(x, 18, x + 1, 41, "brass", lo=2, hi=4)
    # the round door
    cx, cy = 23.5, 30
    for y in range(17, 44):
        for x in range(10, 38):
            d = math.hypot(x - cx, y - cy)
            a = math.atan2(y - cy, x - cx)
            lit = 0.5 - 0.5 * math.sin(a) - 0.25 * math.cos(a)
            if d <= 12.4:
                if d > 10:
                    f.put(x, y, "gold", max(1, min(5, round(1.4 + 3.0 * lit))))
                elif d > 9:
                    f.put(x, y, "iron", 0)
                elif d > 6.2:
                    bolt = abs((a / TAU * 10) % 1.0 - 0.5) < 0.16 and 7 < d < 8.6
                    f.put(x, y, "gold" if bolt else "steel", 5 if bolt else max(1, min(4, round(1.6 + 2.2 * lit))))
                else:
                    f.put(x, y, "steel", max(2, min(5, round(2.0 + 2.4 * lit))))
    turn = TAU * (0.04 * wave(t))
    for i in range(6):  # its wheel
        a = turn + i * TAU / 6
        f.limb([(cx, cy), (cx + 5.4 * math.cos(a), cy + 5.4 * math.sin(a))], "brass", 1, 0, rim=False)
        f.dot("brass", 5, (round(cx + 5.4 * math.cos(a)), round(cy + 5.4 * math.sin(a))))
    f.ball(cx, cy, 2, 2, "gold", lo=2, hi=5)
    # a lamp each side and an awning of stolen velvet
    for x, ph in ((11, 0), (34, 3)):
        f.g(x, 19, [" 3 ", "ghh", "ede" if (k + ph) % 8 < 6 else "dcd", "dcd", "ghh"], "iron", "fire", "brass", rim=True)
    for i in range(28):
        x = 10 + i
        dip = 1 if (i // 4) % 2 else 0
        for j in range(4 + (i % 4 in (1, 2))):
            f.put(x, 13 + j, "velvet" if (i // 4) % 2 == 0 else "brass", (4, 3, 3, 2, 2)[j] + (0 if dip else 0))
    # coins under the door
    for i, (x, y) in enumerate(((13, 45), (15, 44), (17, 45), (31, 45), (33, 44), (34, 45), (19, 45))):
        f.dot("gold", 5 if (k + i) % 8 == 0 else 4, (x, y)); f.dot("gold", 3, (x + 1, y))
    return f


def tavern(k):
    f = Fig()
    t = k / 8.0
    # chimney and its smoke
    f.g(21, -8, ["344", "233", "123", "233", "123", "233", "123", "233"], "grave", rim=True)
    for i in range(3):
        q = (t + i / 3.0) % 1.0
        f.ball(22 + 4 * q + wave(q), -10 - 9 * q, 1.4 + 1.6 * q, 1.2 + 1.2 * q, "smoke", lo=2, hi=4 if q < 0.6 else 3, rim=False)
    # stone below, plaster and beams above, all a little crooked
    wall(f, 3, 19, 28, 30, "grave", 4)
    wall(f, 2, 6, 29, 18, "leather", 0, 0, 4)
    for x0, x1 in ((2, 2), (10, 11), (20, 20), (29, 29)):
        f.limb([(x0, 6), (x1, 18)], "wood", 2, 1)
    f.limb([(2, 18), (29, 18)], "wood", 2, 0)
    f.limb([(3, 17), (10, 8)], "wood", 1, 1, rim=False); f.limb([(28, 17), (21, 8)], "wood", 1, 1, rim=False)
    # windows with somebody at home
    for x, y, ph in ((4, 9, 0), (13, 8, 3), (22, 9, 5), (4, 21, 2)):
        on = (k + ph) % 8 != 0
        f.g(x, y, ["ghhhhg", "gde3dg" if on else "gcd3cg", "g3333g", "gdd3eg" if on else "gcc3dg", "gghhgg"], "wood", "fire", "wood", rim=True)
    # the roof: slates, sagging in the middle
    for y in range(-6, 7):
        half = 4 + (y + 6) * 1.05
        sag = round(1.2 * math.sin((y + 6) / 13.0 * math.pi))
        for x in range(round(16 - half - 2), round(16 + half + 1)):
            u = (x - 16) / (half + 2)
            s = 3.4 - 1.4 * u - (1 if (y + 6) % 3 == 2 else 0) - (0.7 if (x + (y + 6) // 3 * 2) % 5 == 0 else 0)
            f.put(x, y + sag // 2, "velvet", max(1, min(5, round(s))))
    f.dot("gold", 4, *[(x, -7) for x in range(12, 20)]); f.dot("gold", 2, *[(x, -6) for x in range(11, 21)])
    # a door ajar, light on the step
    f.g(14, 20, [" hiij  ", "h2345h ", "h234eeh", "h234dee", "h234dee", "h23jdde", "h234dde", "h234ddd", "h234cdd", "h234ccd", "h123bcc"], "wood", "fire", "gold", rim=True)
    f.dot("fire", 3, (18, 31), (19, 31), (20, 31), (21, 31)); f.dot("fire", 2, (17, 31), (22, 31))
    # the sign: a mug, swinging
    a = 0.22 * wave(t)
    f.limb([(29, 6), (35, 6)], "iron", 1, 0)
    px, py = 33 + 4 * math.sin(a), 8 + 4
    f.g(round(px) - 3, round(py) - 4, ["2.....3", "hiiiiij", "h34441i", "hd44e4i", "hd44e4i", "h34441i", "ghhhhhi"], "wood", "gold", "gold", rim=True)
    # barrels
    f.g(23, 23, [" 3445 ", "hiiiij", "233444", "233344", "hhiiij", "123344", " 1223 "], "wood", "wood", "brass", rim=True)
    return f


def porter():
    pry = Tool(["45.......", ".45......", "..444444q", "........q"], ["steel", "red", "gold", "wood", "leather"], (7, 2), tip=(0, 0))
    pry.px = {(-x + 8, y): c for (x, y), c in pry.px.items()}
    pry.grip = (1, 2)
    coat = [" ghhii  ", "bcckdde ", "bcckddde", "abckcddd", "aahijhd5", "abckcddd", "abc.bcdd", " bc  cd "]

    def head(f, x, y, p):
        face(f, x, y + 1)
        # a flat cap and a scarf up to the nose
        f.g(x + 1, y - 1, ["   cdde  ", " bcddddee", "bbccccddde", " aabbbbccc"], "iron", "leather", rim=True)
        f.g(x + 2, y + 6, ["bccdde", " bbcc "], "iron", "velvet", rim=True)
        look(f, x, y + 1)

    def sack(f, dx, dy, p):
        s = wave(p.t) * 0.5
        f.ball(2.5 + dx, 9.5 + dy + s, 4.4, 5.0, "leather", lo=1, hi=4)
        f.g(1 + dx, 3 + dy, ["34", "hh", "23"], "leather", "iron", "red", rim=True)
        f.dot("leather", 1, (1 + dx, 11 + dy), (2 + dx, 12 + dy), (4 + dx, 10 + dy))
    h = Human(SMALL, coat, ["cloth", "cloth_drab", "red", "leather"], "cloth_drab", head, leg="cloth_dark", boot="leather", glove="leather", tool=pry, back=sack)
    return worker_anims(h, rest=-20, at=(12, 12))


# --- the Lantern ------------------------------------------------------------------------------------
def lantern(k, turn=0.0):
    """A shrine on rail wheels: a cage of gilt and glass with a fire in it as tall as a man."""
    f = Fig()
    t = k / 8.0
    glow = 0.5 + 0.5 * wave(t * 2)
    for x in (8, 28):  # far wheels
        wheel(f, x + 2, 30, 5, turn, "iron")
    # the wagon
    f.g(1, 23, [
        "  334444444444444444444444444445  ",
        "h22333333333333333333333333333445j",
        "ghhiiiiiiiiiiiiiiiiiiiiiiiiiiiiijh",
        " 11222222222222222222222222222233 ",
        "  1122h2222h2222h2222h2222h22223  ",
    ], "iron", "iron", "gold", rim=True)
    f.g(33, 25, ["34", "344", "2334", "1233", ".12"], "iron", rim=True)  # the buffer
    f.g(-1, 25, [" 33", "2334", "1223", " 12"], "iron", rim=True)
    # the cage: fire behind glass
    for y in range(-5, 23):
        for x in range(9, 27):
            u, v = (x - 17.5) / 9.0, (y - 9) / 14.0
            d = u * u + v * v * 0.8
            f.put(x, y, "fire", 3 if d < 0.35 + 0.15 * glow else 2 if d < 0.8 else 1)
    flame(f, 17.5, 21, k, 11, 22)
    flame(f, 13, 21, (k + 3) % 8, 5, 11); flame(f, 22.5, 21, (k + 5) % 8, 5, 12)
    f.dot("fire", 4, (10, -1 + k % 4), (25, 3 - k % 3), (11, 9 - k % 5)); f.dot("fire", 5, (24, 10 - k % 6))
    for x, dark in ((8, 0), (14, 0), (21, 1), (27, 1)):
        f.g(x, -6, ["hi"] + ["hi" if not dark else "gh"] * 28, "gold", "gold", "gold", rim=False)
        f.dot("gold", 0, *[(x + (2 if x < 17 else -1), y) for y in range(-5, 22)])
    f.dot("gold", 5, *[(9, y) for y in range(-4, 20, 5)])
    f.box(7, 21, 29, 22, "gold", lo=2, hi=5); f.box(7, 8, 29, 8, "gold", lo=3, hi=3, rim=False)
    # the roof: a crown of small gables and a cross
    f.g(5, -11, [
        "     j     ij     j     ",
        "    hij    hij   hij    ",
        "   ghiij  ghiij  ghiij  ",
        "  ghhiiiijhhiiiijhhiiij ",
        " ghhhiiiiiiiiiiiiiiiiijj",
        "gggghhhhhhhhhhhhhhhhiiij",
    ], "gold", "gold", "gold", rim=True)
    f.g(14, -18, ["   ij   ", "   ij   ", " hhiijj ", "   hi   ", "   hi   ", "  ghij  ", " ghhiij "], "gold", "gold", "gold", rim=True)
    # small lamps on chains at the corners, swinging as it goes
    for x, ph in ((4, 0.0), (32, 0.4)):
        sx = round(1.2 * wave(t, ph)) if turn else 0
        f.dot("iron", 4, (x, -6), (x, -4), (x + (sx > 0) - (sx < 0), -2), (x + sx, 0))
        f.g(x - 1 + sx, 1, ["hij", "ded", "dcd", "hhi"], "iron", "fire", "gold", rim=True)
    # near wheels
    for x in (6, 29):
        wheel(f, x, 31, 5.4, turn, "gold")
    for x in (13, 22):
        wheel(f, x + 0.5, 32.5, 3.2, turn * 1.6, "steel")
    return f


def lanterns():
    return {"idle": [lantern(k) for k in range(8)], "walk": [lantern(k, k / 32.0) for k in range(8)], "out": [dead_lantern()]}


def dead_lantern():
    f = lantern(0)
    f.px = {q: (("grave", min(3, c[1])) if isinstance(c, tuple) and c[0] == "fire" else c) for q, c in f.px.items()}
    return f


# --- beacons -----------------------------------------------------------------------------------------
def beacon(k, lit):
    f = Fig()
    steps(f, -3, 18, 15, 2)
    # an iron stalk with ribs, ringed three times
    for y in range(-24, 12):
        w = 2 + (y > -4) + (y > 5)
        for x in range(8 - w, 8 + w):
            u = (x + 0.5 - 8) / w
            f.put(x, y, "iron", 4 if u < -0.4 else 3 if u < 0.2 else 2 if u < 0.7 else 1)
    for y, w in ((-18, 4), (-6, 5), (6, 6)):
        f.dot("gold", 4, *[(x, y) for x in range(8 - w, 8 + w)]); f.dot("gold", 2, *[(x, y + 1) for x in range(8 - w, 8 + w)])
    f.g(3, -3, ["3", "33", "233", " 233", "  23"], "iron", rim=True); f.g(9, -3, ["    3", "   33", "  332", " 332 ", " 32"], "iron", rim=True)
    # the basket
    if lit:
        flame(f, 7.5, -27, k, 11, 17)
        flame(f, 4, -27, (k + 3) % 8, 5, 9); flame(f, 11.5, -27, (k + 6) % 8, 5, 10)
        for i in range(3):
            y = -34 - (k * 2 + i * 6) % 16
            f.dot("fire", 5 if i else 4, (4 + (i * 5 + k) % 9, y))
    else:
        f.g(3, -29, ["  2332    ", " 123233 2 ", "1122332231"], "grave", rim=True)
    f.g(0, -28, [
        "i.i..i..i..i.i.j",
        "hihihihihihihiij",
        ".gh.gh.hh.hi.hi.",
        ".gh.gh.hh.hi.hi.",
        ".ghhhhhhiiiiiij.",
        "..gghhhhhiiiij..",
        "....gghhiij.....",
    ], "iron", "iron", "gold", rim=True)
    if lit:
        f.dot("fire", 4, *[(x, -26) for x in (3, 6, 9, 12)]); f.dot("fire", 5, *[(x, -25) for x in (3, 6, 9, 12)])
    return f


# --- what is dug for -----------------------------------------------------------------------------------
def gem(f, foot, tip, w, ramp, ph=0.0):
    """A cut stone standing out of the ground: three faces, a bevelled crown."""
    ax, ay = tip[0] - foot[0], tip[1] - foot[1]
    L = math.hypot(ax, ay)
    ux, uy = ax / L, ay / L
    cells = {}
    for y in range(int(min(foot[1], tip[1])) - 2, int(max(foot[1], tip[1])) + 3):
        for x in range(int(min(foot[0], tip[0]) - w) - 1, int(max(foot[0], tip[0]) + w) + 2):
            t = ((x - foot[0]) * ux + (y - foot[1]) * uy) / L
            v = -(x - foot[0]) * uy + (y - foot[1]) * ux
            half = w / 2.0 * (0.8 + 0.2 * t / 0.6 if t < 0.6 else max(0.1, (1.02 - t) / 0.42))
            if not 0 <= t <= 1.02 or abs(v) > half:
                continue
            u = v / half
            n = 0 if u < -0.3 else 1 if u < 0.4 else 2
            s = (1.6, 3.5, 2.5)[n] + (0.9 if t > 0.62 + 0.12 * u else 0) - (0.9 if t < 0.22 else 0)
            if abs(u + 0.3) < 1.0 / half and t < 0.7:
                s += 1.0
            if ph and abs(t - ph) < 0.09:
                s += 1.6
            cells[x, y] = ("seamdeep" if n == 0 else ramp, max(1, min(5, round(s))))
    f.paint(cells)


SEAMS = [
    [((4, 13), (0, 3), 5), ((13, 13), (18, 1), 6), ((8.5, 14), (8, -8), 8), ((3, 15), (-3, 9), 4), ((14, 15), (20, 10), 4)],
    [((12, 13), (16, -6), 7), ((5, 13), (1, 0), 6), ((9, 14), (9.5, 4), 5), ((15, 15), (21, 8), 4), ((2, 15), (-3, 11), 3)],
    [((8, 13), (4, -6), 7), ((14, 13), (17, 0), 6), ((3, 14), (-3, 5), 5), ((10, 15), (12, 6), 5), ((16, 15), (20, 11), 3)],
]


def seam(v, much, k):
    """Chips in the rock: a cluster that is dug away to a stump, then to rubble."""
    f = Fig()
    mass(f, [(8, 14.5, 10.5, 3.4), (3, 13.5, 5, 3.2), (13, 13.5, 5, 3.2)], "grave", lambda x, y: -0.8 if rnd(x // 2, y, v + 3) < 0.2 else 0.6 if rnd(x, y // 2, v) > 0.85 else 0.0, hi=4)
    if much == 0:
        for i in range(7):
            f.dot("seamdeep", 2 + i % 2, (round(-1 + 18 * rnd(i, v, 4)), round(11 + 4 * rnd(i, v, 6))))
        return f
    for i, (foot, tip, w) in enumerate(SEAMS[v]):
        q = 1.0 if much == 2 else (0.5 if i < 3 else 0.35)
        at = (foot[0] + (tip[0] - foot[0]) * q, foot[1] + (tip[1] - foot[1]) * q)
        ph = ((k - i * 1.5) % 12) / 6.0
        gem(f, foot, at, w if much == 2 else w * 0.8, "seam", ph if 0 < ph < 1 else 0)
    f.g(0, 14, ["3.34..433.4..34.", "12.122.23.122.23"], "grave", rim=False)
    return f


def well(k, on):
    """A pump over a black pool, a blue flare burning off its stack."""
    f = Fig()
    t = k / 8.0
    for y in range(9, 18):
        for x in range(-4, 21):
            d = math.hypot((x - 8) / 12.0, (y - 13) / 4.6)
            if d <= 1:
                f.put(x, y, "grave" if d > 0.82 else "oil", (4 if y < 12 else 2) if d > 0.82 else 1 if d > 0.4 else 2)
    f.dot("oil", 5, (3, 12), (4, 12)); f.dot("oil", 4, (12, 14), (13, 14), (5, 13))
    if on:
        r = (k % 8) / 8.0
        for i in range(12):
            a = i * TAU / 12
            f.dot("oil", 4 if r < 0.6 else 3, (round(8 + 9 * r * math.cos(a)), round(13.5 + 3 * r * math.sin(a))))
    # the stack and its flare
    f.limb([(16, 12), (16, -7)], "iron", 2, 0)
    f.dot("gold", 3, (16, -2), (17, -2), (16, 5), (17, 5))
    if on:
        flame(f, 16.5, -8, k, 4, 7, "cyan")
    # the horse: a beam that nods over the hole
    a = math.radians(14 * wave(t)) if on else math.radians(14)
    f.limb([(3, 13), (6, 2)], "steel", 2, 1); f.limb([(9, 13), (6, 2)], "steel", 2, 0)
    ca, sa = math.cos(a), math.sin(a)
    P = lambda s: (6 + s * ca, 1 + s * sa)
    f.limb([P(-8), P(8)], "steel", 3, 0)
    f.ball(*P(-8), 2.6, 2.6, "gold", lo=2, hi=5)
    f.limb([P(8), (P(8)[0], 12)], "iron", 1, 0)
    f.dot("gold", 5, (6, 1))
    return f


# --- things that come and go ---------------------------------------------------------------------------
def pod_open(k):
    """The pod on the ground, k 0..3: shut, unlocking, and its three leaves down round a lit floor."""
    f = Fig()
    if k == 0:
        pod_shape(f, 8, 17)
        return f
    q = (0, 0.4, 0.8, 1.0)[k]
    f.g(3, 12, ["  2233445  ", " 1cdeedcc4 ", "11cddeedc34", " 1122333344", "   1122334 "], "steel", "cyan", rim=True)
    for m in (-1, 1):
        x = 8.5 + m * 4
        tip = (x + m * (2 + 7 * q), 13 - 13 * (1 - q) + 3 * q)
        f.limb([(x, 14), tip], "steel", 4, 0 if m < 0 else 1)
        f.dot("gold", 4, (round(tip[0]), round(tip[1]) - 1), (round(tip[0]) + 1, round(tip[1]) - 1))
    if k < 3:
        f.limb([(8.5, 12), (8.5, 12 - 14 * (1 - q))], "steel", 5, 1)
    return f


CRACKS = [  # each a run of corners from the middle out, in the base canvas
    [(15, 17), (10, 15), (6, 17), (1, 14), (-4, 15)], [(10, 15), (8, 10), (4, 8)], [(15, 17), (18, 12), (23, 11), (26, 7), (31, 6)],
    [(23, 11), (28, 13), (33, 12)], [(15, 17), (20, 20), (25, 19), (30, 22), (35, 21)], [(20, 20), (21, 25), (25, 28)], [(15, 17), (12, 22), (7, 24), (4, 28)], [(12, 22), (14, 27)],
]


def scar(k):
    """A crack in the deck, its plates sprung, with the same sick light under it as the Wound's."""
    f = Fig()
    t = k / 6.0
    for wide, ramp in ((3.0, "iron"), (1.7, "purple"), (0.7, "rot")):
        for n, run in enumerate(CRACKS):
            far = sum(math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(run, run[1:]))
            gone = 0.0 if n in (0, 2, 4, 6) else 0.45
            done = 0.0
            for a, b in zip(run, run[1:]):
                L = math.hypot(b[0] - a[0], b[1] - a[1])
                for j in range(int(L * 3) + 1):
                    q = gone + (1 - gone) * (done + j / 3.0) / far
                    if ramp == "rot" and q > 0.82:
                        continue
                    x, y = a[0] + (b[0] - a[0]) * j / (L * 3), a[1] + (b[1] - a[1]) * j / (L * 3)
                    w = wide * (1.05 - q)
                    for yy in range(int(y - w - 1), int(y + w) + 2):
                        for xx in range(int(x - w - 1), int(x + w) + 2):
                            if math.hypot(xx - x, (yy - y) * 1.25) <= w + 0.25:
                                up = yy < y - 0.35 * w
                                step = (4 if up else 2) if ramp == "iron" else (3 if up else 1) if ramp == "purple" else 5 if q < 0.34 + 0.14 * wave(t, n * 0.17) else 4 if q < 0.6 else 3
                                f.put(xx, yy, ramp, step)
                done += L
    for i in range(3):  # what rises from it
        y = 13 - ((k + i * 2) % 6) * 2.4
        f.dot("rot", 5, (round(10 + i * 6 + wave(t, i * 0.3)), round(y)))
    for i, (x, y) in enumerate(((1, 9), (26, 16), (8, 28), (28, 26))):
        f.g(x, y, ["344", "123"] if i % 2 else ["34", "12"], "iron", rim=True)
    return f


def the_bell(k, hit=0):
    """A cracked bell hung from two ribs; its mouth is full of the same light."""
    f = Fig()
    t = k / 8.0
    a = (0.16 * wave(t)) if not hit else (0.55, 0.34, -0.3)[hit - 1]
    rib(f, (1, 31), (-6, 2), (14, -8), 5)
    rib(f, (30, 31), (37, 2), (17, -8), 5)
    f.g(10, -12, ["  34455   ", " 23334445 ", "2233444455", " 11222333 "], "bone", rim=True)
    for x in (3, 28):
        f.ball(x, 29, 4.2, 3.0, "purple", hi=4)
        f.dot("rot", 5, (x, 28))
    # the bell itself, turned about its crown
    px = {}
    prof = [3, 4.5, 5.6, 6.2, 6.6, 6.9, 7.2, 7.5, 7.8, 8.2, 8.7, 9.4, 10.3, 11.4, 12.4, 12.8]
    for j, w in enumerate(prof):
        for i in range(-13, 14):
            if abs(i) <= w:
                u = i / w
                s = 4 - abs(u + 0.35) * 2.4 - (0.9 if u > 0.75 else 0)
                ramp = "dusk"
                if j in (2, 3, 12):
                    ramp, s = "brass", s + 0.6
                px[i, j] = (ramp, max(1, min(5, round(s))))
    for i, j in ((3, 4), (3, 5), (4, 6), (3, 7), (4, 8), (5, 9), (4, 10), (5, 11), (6, 13), (7, 14), (2, 7), (5, 7)):
        px[i, j] = ("rot", 5 if (i + j + k) % 3 else 4)
    for i in range(-11, 12):
        d = abs(i) / 12.0
        px[i, 16] = ("rot", 5 if d < 0.5 else 4 if d < 0.8 else 2)
        if abs(i) < 9:
            px[i, 17] = ("rot", 4 if d < 0.4 else 3)
    ca, sa = math.cos(a), math.sin(a)
    cells = {}
    for y in range(-8, 26):
        for x in range(-6, 40):
            dx, dy = x - 15.5, y - (-7)
            i, j = dx * ca + dy * sa, -dx * sa + dy * ca
            c = px.get((round(i), round(j)))
            if c:
                cells[x, y] = c
    f.paint(cells)
    cl = (15.5 - 19 * math.sin(a * 1.8), -7 + 20 * math.cos(a * 1.8))
    f.ball(cl[0], cl[1], 2.6, 2.6, "brass", lo=1, hi=4)
    return f


def cellar(k, open_=False):
    """Casks of lamp oil round a hatch."""
    f = Fig()
    f.g(6, 12, [
        "  2333333333333334  ",
        " 2hiiiiiiiiiiiiijh4 ",
        "2h1233412334123341h4",
        "2g1223312233122331g3",
        "2h1233412334123341h3",
        "2g1223312233122331g3",
        "1ghhhhhhhhhhhhhhhhg2",
        " 111222222222222222 ",
    ], "wood", "wood", "iron", rim=True)
    f.g(14, 14, ["3445", "4..5", "3444"], "brass", rim=True)

    def cask(x, y, ph):
        f.g(x, y, ["  3445  ", " 344455 ", "hiiiiiij", "23344445", "2334d445", "233ddd45", "2334d445", "hhiiiiij", "12333444", " 122334 "], "wood", "oil", "iron", rim=True)
        f.dot("oil", 5 if (k + ph) % 6 == 0 else 4, (x + 4, y + 5))
    cask(1, 1, 0); cask(22, 2, 2); cask(11, -4, 4); cask(-2, 13, 3); cask(25, 14, 1)
    f.g(17, 20, [" ij ", "hdeh", "hdeh", "ghhi"], "iron", "fire", "gold", rim=True)
    return f


# --- the Gravemaw ---------------------------------------------------------------------------------------
HEADSTONE = [
    "   34444   ",
    "  3444445  ",
    " 344444455 ",
    " 344414445 ",
    " 344111445 ",
    " 334414445 ",
    " 334414445 ",
    " 333444445 ",
    " 333444444 ",
    " 233333444 ",
    " 233333344 ",
    " 233333334 ",
]
GM_FIST = [
    "      22333444       ",
    "    222333344444     ",
    "   22233333444444    ",
    "  2222333333444444   ",
    " 122223333333444445  ",
    " 122222333333344444  ",
    " 1122222333333344444 ",
    " 1111222222333333344 ",
    " 1hiii1hiij1hijj1ijj ",
    " 1ghhi1ghii1hiij1hij ",
    " 1gghh1gghi1ghhi1hii ",
    " 01111011110111101111",
    " 02333023330233302334",
    " 01233012330123301233",
    " 01223012230122301223",
    "  0112.0112 0112 0112",
]


def patches(f, spots, ramp, step):
    """Flat blotches with hard edges, to break up a big hide without shading it."""
    for x, y, w, h in spots:
        for j in range(h):
            cut = 1 if j in (0, h - 1) else 0
            for i in range(cut, w - cut):
                q = (round(x) + i, round(y) + j)
                c = f.px.get(q)
                if isinstance(c, tuple) and c[0] == ramp and c[1] > 1:
                    f.px[q] = (ramp, step)


class Gravemaw:
    """A graveyard that got up: a hill of dead flesh on two great arms, with a mouth where its chest should be."""
    n, foot, cell = 66, 63, 176

    def arm(self, f, sh, fist, dark, deg, flesh):
        l = max(17.0, math.hypot(fist[0] - sh[0], fist[1] - sh[1]) / 2 + 1.0)
        el = ik(sh, fist, l, l, -1)
        a = math.atan2(fist[1] - el[1], fist[0] - el[0])
        ca, sa = math.cos(a), math.sin(a)
        tube(f, [sh, el], (11.0, 8.5), flesh, None, dark, hi=3)
        tube(f, [el, (fist[0] - 4 * ca, fist[1] - 4 * sa)], (8.5, 9.5), flesh, None, dark, hi=3)
        if not dark:
            patches(f, [(sh[0] - 6, sh[1] - 2, 5, 4), (sh[0] + 1, sh[1] + 5, 4, 3), (el[0] - 5, el[1] + 1, 4, 3)], flesh, 2)
        deg = round((math.degrees(a) - 90) / 45) * 45 if deg is None else deg
        pc = piece(lambda q: q.g(0, 0, GM_FIST, flesh, "zb_dead", "bone"), (10.5, 6))
        if dark:
            pc.px = {k: (c[0], max(1, c[1] - 1)) for k, c in pc.px.items()}
        f.paint(pc.at(fist, deg))
        if not dark:
            # the winding sheet it was buried in, three turns of it round the forearm
            for i in range(3):
                x, y = el[0] + ca * (l * 0.3 + i * 4.0), el[1] + sa * (l * 0.3 + i * 4.0)
                P = lambda u, w: (x + ca * u - sa * w, y + sa * u + ca * w)
                f.paint(poly([P(-1.2, -9.6), P(1.4, -9.2), P(2.4, 9.2), P(-0.2, 9.6)], lambda px, py: ("cloth_drab", 4 if (px - x) * sa - (py - y) * ca > 0 else 3)))

    def draw(self, d=(0, 0), near=(10, 52), far=(60, 50), feet=((24, 0), (40, 0)), gape=0.3, t=0.0, deg=0):
        f = Fig()
        dx, dy = d
        s = math.sin(TAU * t)
        self.arm(f, (52 + dx, 24 + dy), far, 1, deg, "rot")
        for (hx, foot, dark) in ((38, feet[1], 1), (24, feet[0], 0)):
            fx, fy = foot[0], self.foot - round(foot[1])
            tube(f, [(hx + dx * 0.6, 46 + dy), (max(hx, fx) + 3, (46 + fy) / 2 + 2), (fx, fy - 4)], (8.0, 7.0, 5.4), "zb_rag", None, dark)
            f.g(round(fx) - 6, fy - 4, ["   122333    ", " 12223334444 ", "1222333444455", "1122233334445", "1111222333344"] if not dark else ["   112222    ", " 11122223333 ", "1112223333444", "1111222233334", "1111122222333"], "rot", rim=True)
        # what stood on it stands on it still: a headstone and a cross
        st = piece(lambda q: q.g(0, 0, HEADSTONE, "grave", rim=True), (5.5, 11))
        f.paint(st.at((13 + dx, 5 + dy), -20))
        f.limb([(30 + dx, 8 + dy), (27 + dx, -13 + dy)], "zb_gate", 4, 0)
        f.limb([(20 + dx, -4 + dy), (36 + dx, -7 + dy)], "zb_gate", 4, 0)
        o = (round(dx), round(dy))
        mass(f, [(30 + dx, 40 + dy, 20, 13), (22 + dx, 22 + dy, 19, 16), (44 + dx, 24 + dy, 16, 15), (36 + dx, 14 + dy, 15, 11)], "zb_dead", None, hi=3, org=o)
        patches(f, [(16 + dx, 38 + dy, 7, 4), (25 + dx, 45 + dy, 6, 3), (24 + dx, 22 + dy, 5, 5), (19 + dx, 28 + dy, 3, 3), (36 + dx, 47 + dy, 5, 3)], "zb_dead", 1)
        patches(f, [(21 + dx, 15 + dy, 6, 3), (30 + dx, 35 + dy, 3, 4)], "zb_dead", 2)
        # the turf it lay under
        mass(f, [(17 + dx, 8 + dy, 11, 5), (31 + dx, 4 + dy, 11, 5)], "soil", None, hi=3, org=o)
        for i in range(9):
            x = 8 + i * 3.6
            y = 6 - 5.5 * math.sin((i + 1) / 10.0 * math.pi) + (i % 2)
            f.dot("rot", 3 + i % 2, (round(x + dx), round(y + dy)), (round(x + dx), round(y + dy) - 1)); f.dot("rot", 3, (round(x + dx) + 1, round(y + dy)))
        for x, y, r in ((4, 17, 4.2), (47, 7, 3.8)):
            f.ball(x + dx, y + dy, r, r + 0.4 * s, "purple", hi=4)
        # the maw
        cx, cy = 47 + dx, 30 + dy
        rx, ry = 15.5, 9.0 + 7.0 * gape
        cells = {}
        for y in range(int(cy - ry - 4), int(cy + ry + 5)):
            for x in range(int(cx - rx - 4), int(cx + rx + 5)):
                e = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
                lip = ((x - cx) / (rx + 3)) ** 2 + ((y - cy) / (ry + 3)) ** 2
                if e <= 1:
                    g = ((x - cx - 2) / rx) ** 2 + ((y - cy - 1) / ry) ** 2
                    cells[x, y] = ("fire", 5 if g < 0.05 + 0.05 * gape else 4 if g < 0.14 + 0.06 * s else 3 if g < 0.26 else 2 if g < 0.42 else 1) if g < 0.55 else ("beast_wine", 1 if g < 0.8 else 0)
                elif lip <= 1:
                    cells[x, y] = ("beast_wine", 4 if y < cy - ry * 0.5 else 3 if x < cx else 2)
        f.paint(cells)
        for i in range(8):  # two rows of teeth, each its own length
            q = -0.86 + i * 0.245
            h = math.sqrt(max(0.05, 1 - q * q))
            x = cx + q * rx
            spike(f, (x, cy - ry * h - 1), (x + 0.6, cy - ry * h + 5 + 3 * rnd(i, 1)), 4)
            spike(f, (x + 1.6, cy + ry * h + 1), (x + 1.0, cy + ry * h - 5 - 3 * rnd(i, 2)), 4)
        # three eyes over it, none of them level
        for x, y in ((44, 11), (51, 13), (57, 18)):
            f.ball(x + dx, y + dy, 3.4, 2.8, "zb_dead", lo=1, hi=3)
            f.eye(round(x + dx), round(y + dy) - 1, "zombie_big")
        self.arm(f, (14 + dx, 26 + dy), near, 0, deg, "zb_dead")
        return f

    def anims(self):
        D = self.draw
        A = {"idle": [D(d=(0, (0, 1, 1, 0)[i]), gape=(0.25, 0.35, 0.45, 0.35)[i], t=i / 4.0) for i in range(4)], "walk": []}
        for i in range(8):
            k = i / 8.0

            def swing(ph, c, r, up):
                q = (k + ph) % 1.0
                if q < 0.55:
                    return c + r * (1 - 2 * q / 0.55), 0
                u = (q - 0.55) / 0.45
                return c + r * (2 * u - 1), up * math.sin(math.pi * u)
            n, g = swing(0.0, 10, 7, 9), swing(0.5, 60, 7, 9)
            h, m = swing(0.6, 24, 4.4, 4), swing(0.1, 40, 4.4, 4)
            A["walk"].append(D(d=((2, 1, 0, 0, -2, -1, 0, 0)[i], (2, 0, -1, -1, 2, 0, -1, -1)[i]), near=(n[0], 52 - n[1]), far=(g[0], 50 - g[1]), feet=(h, m), gape=0.3 + 0.25 * abs(wave(k)), t=k))
        A["wind"] = [D(d=(-3, -2), near=(-6, 24), far=(66, 18), gape=0.6, t=0.1, deg=None), D(d=(-5, -4), near=(8, -18), far=(50, -20), gape=1.0, t=0.2, deg=None)]
        A["hit"] = [D(d=(3, -2), near=(54, -14), far=(70, -6), gape=1.0, t=0.4, deg=None, feet=((24, 0), (43, 0))),
                    D(d=(9, 4), near=(62, 52), far=(80, 50), gape=0.9, t=0.6, feet=((25, 0), (44, 0))),
                    D(d=(9, 4), near=(62, 52), far=(80, 50), gape=0.7, t=0.8, feet=((25, 0), (44, 0)))]
        A["rest"] = [D(d=(5, 2), near=(46, 52), far=(72, 50), gape=0.5, t=0.9), D(d=(2, 0), near=(22, 52), far=(64, 50), gape=0.4, t=1.0)]
        return A

    tip = (70, 58)


# --- HUD icons -------------------------------------------------------------------------------------------
def fuel(f):  # a drop of lamp oil
    f.g(1, 0, ["   d    ", "  ccd   ", "  cdd   ", " bccdd  ", " bcddde ", "bbcddeed", "bbccdeed", "abbccddd", " abbccd ", "  aabb  "], "iron", "oil", rim=True)


def sun(f):
    f.g(1, 1, ["      ij      ", "      ij      ", "  hi      ij  ", "   h  ij  i   ", "    hiiijj    ", "    iijjjj    ", "hi hiijjjjj ij", "gh hiijjjjj ij", "    iiijjj    ", "    hhiiij    ", "   h  hi  i   ", "  gh      hi  ", "      hi      ", "      gh      "], "iron", "iron", "gold", rim=True)


def moon(f):
    f.g(2, 1, ["    cdde    ", "  ccdd      ", " bcdd       ", " bcd     e  ", "bccd    eee ", "bccd     e  ", "bccdd       ", "bbccdd    d ", " bbccddddde ", " abbccccdd  ", "  aabbccc   ", "    aabb    "], "iron", "ice", rim=True)


def blaze(f):
    flame(f, 7.5, 13, 1, 11, 12)
    f.dot("fire", 3, (2, 13), (3, 14), (11, 14), (12, 13))


def prize(f):  # a star for a bonus objective
    f.g(1, 1, ["      ij      ", "      ij      ", "     hijj     ", "     hijj     ", "hhhhhiiijjjjjj", " ghhiiiijjjjj ", "  ghhiiijjjj  ", "   ghiiijjj   ", "   hhiijjjj   ", "  hhiii ijjj  ", "  hhi    iij  ", " hh        ij ", " g          i "], "iron", "iron", "gold", rim=True)


def spirit(f):  # a soul: a small cold flame with a face in it
    flame(f, 7.5, 13, 2, 9, 12, "opal")
    f.ink(INK, (6, 9), (6, 10), (9, 9), (9, 10))


def flag(f):
    f.g(2, 1, ["34........", "3hiiij....", "3hiiiijj..", "3hhiiiijjj", "3ghhiiijj.", "3gghhii...", "34ggh.....", "23........", "23........", "23........", "23........", "23........", "123......."], "steel", "steel", "red", rim=True)


def lamp_icon(f):
    f.g(3, 0, ["   ij   ", "  hiij  ", " hhiijj ", "ghhiiijj", "h cddc j", "h ceec j", "g deed i", "g deed i", "g cddc i", "ghhiiiij", " 122334 ", " 3 .. 3 "], "iron", "fire", "gold", rim=True)
    f.dot("fire", 1, (4, 4), (4, 5), (4, 6), (4, 7), (4, 8), (9, 4), (9, 5), (9, 6), (9, 7), (9, 8))


def build():
    PACK.dress = dict(core.HUMAN_DRESS)
    PACK.add("citadel", 48, 88, {"idle": [citadel(k) for k in range(8)]}, (24, -12))
    PACK.add("pod_bay", 32, 64, {"idle": [pod_bay(k) for k in range(8)]}, (10, 6))
    PACK.add("rigger", 20, 44, rigger(), (16, 9))
    PACK.add("porter", 20, 44, porter(), (16, 9))
    PACK.add("pod", 18, 48, {"idle": [pod_open(0)], "open": [pod_open(k) for k in range(1, 4)]}, (8, 8))
    # the Lantern keeps its brighter metal, so the rest is saved undressed
    PACK.dress = {}
    PACK.add("vault", 48, 88, {"idle": [vault(k) for k in range(8)]}, (24, -10))
    PACK.add("tavern", 32, 72, {"idle": [tavern(k) for k in range(8)]}, (16, 10))
    PACK.add("lantern", 36, 80, lanterns(), (18, 8))
    PACK.add("beacon", 16, 104, {"idle": [beacon(0, False)], "lit": [beacon(k, True) for k in range(8)]}, (8, -30))
    PACK.add("bell", 32, 72, {"idle": [the_bell(k) for k in range(8)], "hit": [the_bell(0, i) for i in (1, 2, 3)]}, (16, 8))
    PACK.add("cellar", 32, 56, {"idle": [cellar(k) for k in range(6)]}, (16, 10))
    PACK.add("scar", 32, 48, {"idle": [scar(k) for k in range(6)]}, (16, 16))
    PACK.add("well", 16, 56, {"idle": [well(0, False)], "loop": [well(k, True) for k in range(8)]}, (8, 0))
    for v in range(3):
        PACK.add("seam_" + "abc"[v], 16, 48, {"idle": [seam(v, 2, k) for k in range(12)], "low": [seam(v, 1, k) for k in range(12)], "spent": [seam(v, 0, 0)]}, (8, 4))
    g = Gravemaw()
    PACK.add("gravemaw", g.n, g.cell, g.anims(), g.tip)
    PACK.dress = dict(core.BEAST_DRESS)
    PACK.add("warren", 48, 88, {"idle": [warren(k) for k in range(8)]}, (24, -13))
    PACK.add("brood_pit", 32, 64, {"idle": [brood_pit(k) for k in range(8)]}, (16, 10))
    PACK.add("pack_grub", 18, 36, grub(), (15, 10))
    PACK.dress = {}
    icon("icon_fuel", fuel, 10)
    for k, fn in (("sun", sun), ("moon", moon), ("blaze", blaze), ("prize", prize), ("spirit", spirit), ("flag", flag), ("lantern", lamp_icon)):
        icon("icon_" + k, fn)


KINDS = ["citadel", "pod_bay", "rigger", "pod", "warren", "brood_pit", "pack_grub", "vault", "tavern", "porter", "lantern", "beacon", "bell", "cellar", "scar", "well", "seam_a", "seam_b", "seam_c", "gravemaw"]
