"""The Brute Bear: an old pit bear that broke its chain. One shaggy body, a dark grizzled saddle and ruff, a torn
harness, a bandaged foreleg and old claw marks. Trunk, head, ruff, haunch and paws are drawn once per tilt and only
moved, by whole pixels, so nothing on it changes from frame to frame. See docs/rich-style.md."""
import functools, math
import sizes
from core import Fig, INK, PACK, RAMPS, Tool
from beast_rhino_relief import Relief, ease, fill, fold, limb, shade, spline, trace, turn

RAMPS.update({
    "bear_fur": ["#1a0e10", "#3d231d", "#6d422d", "#9a633e", "#c48b5a", "#e6b884"],
    "bear_dark": ["#120b0f", "#291a1e", "#442d30", "#684844", "#957367", "#cdb5a1"],
    "bear_snout": ["#2c1a18", "#6e4b3a", "#a27b5c", "#cdab85", "#ecd5b0", "#fff4da"],
    "bear_wrap": ["#2e1a1a", "#7a5f50", "#ab9176", "#d3c09d", "#efe3c6", "#fffaf0"],
    "bear_iron": ["#16141b", "#34313a", "#57535d", "#847e87", "#b7b0b1", "#e9e2d8"],
    "bear_scar": ["#3a1216", "#7c2f30", "#b05a50", "#d98d78", "#f3b9a0", "#ffe0cc"],
})
FUR, DARK, SNOUT, WRAP, SCAR, STRAP, IRON = "bear_fur", "bear_dark", "bear_snout", "bear_wrap", "bear_scar", "leather", "bear_iron"

N, GROWN = 39, 1.3

HIP, KNEE, HOCK = (3, 17), (7.5, 25.5), (1, 33)
SHOULDER, ELBOW, WRIST = (28, 12), (24.5, 23), (27.5, 33)
NECK = (34, 12)
FAR = (6, -1)

TORSO = [(-6, 19), (-5, 13), (-1, 9), (6, 7), (15, 5), (22, 1), (29, 0), (36, 5), (38, 13), (36, 21), (30, 25), (20, 26), (8, 26.5), (-2, 25)]
HIND = [(-6, 17), (-2, 11), (6, 12), (11, 18), (11.5, 23), (8.5, 28), (6, 31.5), (6, 36), (-3.5, 36), (-2, 31), (-3.5, 27), (-6.5, 22)]
FORE = [(20, 11), (27, 6), (34, 9), (36, 16), (34, 23), (33, 28), (32.5, 32), (32, 36), (22.5, 36), (22.5, 32), (23, 29), (20.5, 24), (18.5, 18)]


def lock(f, x, y, deg, L, W, ramp, hi=3, lo=2, T=lambda p: p, bend=0.0, tip=None, soft=True):
    """A lock of fur from its root to a point: lit along its upper side, a dark step under it."""
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)

    def P(u, v):
        v += bend * u * u
        return T((x + c * L * u - s * W * v, y + s * L * u + c * W * v))
    side = 1 if c < 0 else -1  # which edge looks up
    pts = [P(-0.1, -0.45), P(0.3, -0.52), P(0.7, -0.26), P(1, 0), P(0.68, 0.26), P(0.3, 0.5), P(-0.1, 0.45)]
    cells = fill(pts)
    shade(f, {(x + a, y + 1) for x, y in cells for a in (0, -1)} - cells, -1)
    A, B = P(0, 0), P(1, 0)
    out = {}
    for q in cells:
        v = ((q[0] - A[0]) * (B[1] - A[1]) - (q[1] - A[1]) * (B[0] - A[0])) * -side
        u = ((q[0] - A[0]) * (B[0] - A[0]) + (q[1] - A[1]) * (B[1] - A[1])) / (L * L)
        st = hi if v > 0 else lo
        if tip and u > 0.62:
            st += tip
        if (q[0], q[1] - 1) not in cells and u > 0.15:
            st += 1
        elif (q[0], q[1] + 1) not in cells:
            st -= 1
        out[q] = (ramp, max(1, min(5, st)))
    f.paint(out, not soft)
    return cells


def still(draw):
    f = Fig()
    draw(f)
    return dict(f.px)


def strap(f, pts, w, T):
    """A band of leather `w` wide, lit at one edge."""
    c = {}
    for x, y in trace(spline([T(p) for p in pts], False)):
        for i in range(w):
            c[(x + i, y) if w > 2 else (x, y + i)] = (STRAP, (4, 3, 1)[i] if w > 2 else (4, 1)[i])
    f.paint(c)


GIRTH = ((14, 4), (15.5, 11), (15, 18), (13.5, 26))


@functools.lru_cache(None)
def ribs(tilt):
    """The trunk under the saddle, tilted about the hip, and the harness round it."""
    def T(p):
        return turn(p, HIP, tilt)

    def draw(f):
        r = Relief().add(TORSO, FUR, 13, 0, T)
        r.add([(17, 8), (25, 2.5), (33, 4), (37, 12), (34, 21), (26, 23), (19, 17)], FUR, 9, 1.5, T)
        r.paint(f, base=2.4)
        for x, y, L, W, hi in ((12, 24, 5, 5, 2), (18, 24.5, 5.5, 5, 2), (24, 24, 5, 5, 2), (30, 23, 5, 5, 2), (14, 22, 7, 5, 3), (20, 22, 7, 5, 3), (27, 22, 7, 5, 3), (16, 17, 7, 5, 3), (21, 17, 7, 5, 3)):
            lock(f, x, y, 125 + (x * 7 % 5) * 5, L, W, FUR, hi, hi - 1, T)
        strap(f, GIRTH, 3, T)
        strap(f, ((17, 19), (24, 20), (36, 17)), 2, T)
        x, y = (round(v) for v in T((15, 17)))
        for q, st in (((0, -1), 5), ((1, -1), 5), ((2, -1), 4), ((-1, 0), 4), ((3, 0), 3), ((-1, 1), 4), ((3, 1), 2), ((0, 2), 3), ((1, 2), 2), ((2, 2), 2)):
            f.dot(IRON, st, (x + q[0], y + q[1]))
        f.ink(INK, *[(x + i, y + j) for i in range(3) for j in (0, 1)])
    return still(draw)


@functools.lru_cache(None)
def saddle(tilt):
    """The dark fur over rump, back and hump, grizzled at some tips. It hangs over haunch and shoulder."""
    def T(p):
        return turn(p, HIP, tilt)

    def draw(f):
        for x, y, deg, L, W, tip in ((-2, 12.5, 128, 5, 4.5, 1), (3, 12.5, 120, 6, 5, 0), (8, 12, 122, 7, 5, 1), (13, 12, 124, 8, 5, 0), (22, 11, 118, 10, 6, 1), (28, 12.5, 112, 11, 6, 0), (34, 13, 106, 10, 6, 1),
                                     (-2.5, 12, 158, 6, 4.5, 0), (3, 10.5, 148, 7, 5, 1), (9, 9, 148, 9, 6, 0), (14, 8, 150, 8, 5, 1), (23, 6.5, 142, 10, 7, 0), (29, 7, 132, 11, 7, 1), (35, 8, 122, 9, 6, 0),
                                     (1, 9.8, 162, 7, 4.5, 1), (7, 8, 168, 9, 4.5, 0), (14, 6.2, 166, 9, 5, 1), (22, 2.8, 158, 10, 5.5, 0), (29, 1.2, 168, 10, 5.5, 1), (36, 5, 194, 8, 5, 0)):
            lock(f, x, y, deg, L, W, DARK, 3, 2, T, tip=tip)
        strap(f, ((14, 4), (15.2, 8), (15.5, 13)), 3, T)
    return still(draw)


@functools.lru_cache(None)
def haunch():
    """The thigh's shag and the marks of another bear's claws."""
    def draw(f):
        for x, y, deg, L, W, hi in ((-3, 24, 108, 6, 5, 2), (1.5, 25, 102, 5, 5, 2), (6, 24, 100, 6, 5, 2), (9, 19.5, 98, 7, 5, 3), (-4, 19, 128, 6.5, 5.5, 3), (1.5, 20, 114, 7, 6, 3), (6, 16, 110, 8, 6, 4), (-2, 14, 135, 7, 6, 4)):
            lock(f, x, y, deg, L, W, FUR, hi, hi - 1, tip=1 if (x + int(y)) % 3 == 0 else 0)
        for a, b in (((-2, 17.5), (0, 23)), ((1, 17), (3.5, 24)), ((4.5, 17), (6.5, 22.5))):
            L = trace([a, b])
            for j, q in enumerate(L):
                f.dot(SCAR, 4 if j in (1, 2) else 3 if j < len(L) - 1 else 2, q)
                f.dot(SCAR, 1, (q[0] - 1, q[1]))
    return still(draw)


@functools.lru_cache(None)
def upper_arm():
    def draw(f):
        for x, y, deg, L, W, hi in ((23, 22, 104, 7, 5, 2), (28, 23.5, 98, 6, 5, 2), (32, 21.5, 92, 7, 5, 3), (23.5, 17, 110, 8, 6, 3), (28.5, 17.5, 102, 9, 6, 4), (32.5, 15, 96, 8, 6, 4)):
            lock(f, x, y, deg, L, W, FUR, hi, hi - 1, tip=1 if x % 2 else 0)
    return still(draw)


@functools.lru_cache(None)
def paw(fore, deg, dark=0):
    """A broad paw, about its wrist at (0, 0): three toes with a claw each."""
    def T(p):
        return turn(p, (0, 0), deg)

    def draw(f):
        r = Relief(dark)
        r.add([(-4.5, -1), (0, -2.5), (4, -0.8), (8, 1.4), (8.6, 3.6), (4, 4.8), (-4, 4.8), (-5.4, 2.6)], FUR, 3.5, 0, T)
        r.paint(f, base=2.7, rim=False)
        cells = set(f.px)
        for x in (0.5, 3.3, 6.0):
            for q in trace([T((x, 1.4)), T((x + 0.4, 4.6))]):
                if q in cells:
                    f.dot(FUR, 1, q)
        for x in (1.4, 4.2, 7.0):
            L = trace([T((x, 3.2)), T((x + 1.5, 4.2)), T((x + 2.1, 5.2))])
            for i, q in enumerate(L):
                f.dot("bone", (3 if i == 0 else 5 if i < len(L) - 1 else 4) - dark, q)
    return still(draw)


BANDAGE = Tool([
    " 232      ",
    " 1222332  ",
    "3321111222",
    "2223332111",
    "11aa223332",
    " 321111222",
    "  2233211 ",
    "    11 23 ",
    "        12",
], (WRAP, "red"), (5, 4))


@functools.lru_cache(None)
def bandage(deg):
    """Dirty linen round the forearm, about its middle, one end come loose."""
    return BANDAGE.turned((0, 0), deg)


HEAD = {
    "shut": [
        "  1332                   ",
        " 134432                  ",
        " 13b0b43 2333            ",
        " 12b0b4444444433         ",
        "  12004444444444433      ",
        " 1122334444444444        ",
        " 11223344444332233       ",
        "11122334443322112abbd    ",
        "112223344333222abbccdd## ",
        "1122233343332211bbcccdd##",
        " 11222333443322abbbcccd# ",
        "1122223333332211abbbbcc  ",
        "  12223333222211#######a ",
        " 11222232222221#W##aaW#  ",
        "122 2222122211aabbbWb    ",
        "1  1222 11222111aabbb    ",
        "   11   122 1111aaa      ",
    ],
    "open": [
        "  1332                   ",
        " 134432                  ",
        " 13b0b43 2333            ",
        " 12b0b4444444433         ",
        "  12004444444444433      ",
        " 1122334444444444        ",
        " 11223344444332233       ",
        "11122334443322112abbd    ",
        "112223344333222abbccdd## ",
        "1122233343332211bbcccdd##",
        " 11222333443322abbbcccd# ",
        "1122223333332211abbbbcc  ",
        "  12223333222211##W##W#a ",
        " 11222232222221#ggW#gW   ",
        "122 2222122211#hhgg#     ",
        "1  1222 11222111ghhhg W  ",
        "   11   122 11aa#hhggWb  ",
        "           111aabbgggbb  ",
        "             11aabbbbb   ",
        "               aaaa      ",
    ],
}
NAPE = (7, 8)  # where it hangs on the neck, in its own pixels


@functools.lru_cache(None)
def skull(mouth):
    def draw(f):
        f.g(0, 0, HEAD[mouth], FUR, SNOUT, "red")
        f.eye(12, 6, "beast_big")
        for q in ((5, 5), (7, 8), (6, 10), (9, 9), (8, 12), (5, 13), (10, 12)):  # the cheek's fur
            shade(f, (q, (q[0] - 1, q[1] + 1)), -1); shade(f, ((q[0] + 1, q[1]),), 1)
        f.dot(SCAR, 4, (14, 4), (15, 5)); f.dot(SCAR, 3, (13, 3), (15, 6), (16, 7))
    return still(draw)


# The ruff, nape first: root, direction, length, width, grizzled.
LOCKS = ((36, 2.5, 172, 11, 6, 0), (38, 5, 150, 11, 7, 1), (38, 9, 138, 12, 7, 0), (38.5, 14, 122, 12, 7, 1), (39, 18, 108, 11, 6.5, 0), (42, 21, 100, 8, 6, 1))


@functools.lru_cache(None)
def ruff(i):
    x, y, deg, L, W, tip = LOCKS[i]
    return still(lambda f: lock(f, x, y, deg, L, W, DARK, 3, 2, tip=tip, soft=False))


@functools.lru_cache(None)
def chain():
    """What is left of its chain, on the ring of the girth."""
    def draw(f):
        for i in range(3):
            f.dot(IRON, 4, (0, i * 4), (1, i * 4)); f.dot(IRON, 3, (-1, i * 4 + 1), (2, i * 4 + 1)); f.dot(IRON, 2, (0, i * 4 + 2), (1, i * 4 + 2))
            f.dot(IRON, 4, (0, i * 4 + 3))
        f.cut((0, 11))
    return still(draw)


class Pose:
    """In whole pixels. `at`: the trunk's move. `tilt`: which way the trunk is drawn, about the hip (few of them).
    `slope`: how much its shoulders are lifted besides. `feet`: near hind, near fore, far hind, far fore as (x, lift,
    turn) from where each stands. `head`: (dx, dy) and `mouth`. `sway`: of ruff and chain. `arm`: a raised near paw,
    (x, y, turn of the paw, turn of its bandage) from the shoulder."""

    def __init__(self, at=(0, 0), tilt=0, slope=0, feet=((0, 0, 0),) * 4, head=(0, 0), mouth="shut", sway=(0, 0), arm=None, far_arm=None):
        self.at, self.tilt, self.slope, self.feet, self.head, self.mouth, self.sway, self.arm, self.far_arm = at, tilt, slope, feet, head, mouth, sway, arm, far_arm

    def rise(self, x):
        return self.slope * (x - HIP[0]) / (SHOULDER[0] - HIP[0])

    def B(self, p):
        q = turn(p, HIP, self.tilt)
        return (q[0] + self.at[0], q[1] + self.at[1] - self.rise(q[0]))

    def column(self, q):
        return (q[0] + self.at[0], q[1] + self.at[1] - round(self.rise(q[0])))


def draw(p):
    f = Fig()

    def lay(px, dx, dy, rim=True):
        f.paint({(x + dx, y + dy): c for (x, y), c in px.items()}, rim)

    def leg(i):
        """The leg as warped space, and where its wrist is."""
        a = ((HIP, KNEE, HOCK), (SHOULDER, ELBOW, WRIST))[i % 2]
        up = (p.arm if i == 1 else p.far_arm) if i % 2 else None
        if up:
            s = p.B(SHOULDER)
            foot, deg = (s[0] + up[0] - WRIST[0], WRIST[1] - s[1] - up[1]), up[2]
        else:
            foot, deg = p.feet[i][:2], p.feet[i][2]
        return limb(p.B, *a, foot, deg), foot, deg

    def one(i, dark):
        T, foot, deg = leg(i)
        off = FAR if dark else (0, 0)
        shape = FORE if i % 2 else HIND
        r = Relief(dark).add(shape, FUR, 5, 0, lambda q: tuple(a + b for a, b in zip(T(q), off)))
        w = WRIST if i % 2 else HOCK
        return r, T, (round(w[0] + foot[0] + off[0]), round(w[1] - foot[1] + off[1])), deg

    def part(r, line):
        """A leg flows into the trunk: only below `line` there is an edge between the two."""
        g = Fig()
        cells = r.paint(g, base=2.5)
        f.paint({q: c for q, c in cells.items() if q[1] <= line}, False)
        f.paint({q: c for q, c in cells.items() if q[1] > line - 1})

    # tail, far legs
    x, y = (round(v) for v in p.B((-6, 15)))
    f.paint({(x - i, y + j): (DARK, 3 - (j > 1)) for i in range(3) for j in range(4 - i)})
    for i in (2, 3):
        r, T, w, deg = one(i, 1)
        r.paint(f, base=2.6)
        lay(paw(i % 2, deg, 1), *w)

    def foot(px, w, own):
        """The paw grows out of its leg: it has an edge only against what is not that leg."""
        px = {(x + w[0], y + w[1]): c for (x, y), c in px.items() if y >= 0 or abs(x) > 5}
        near = {(x + a, y + b) for x, y in px for a, b in ((1, 0), (-1, 0), (0, 1))} - set(px) - set(own)
        f.paint({**{q: (FUR, 0) for q in near if q in f._px}, **px}, False)

    def foreleg():
        r, T, w, deg = one(1, 0)
        m = T((27.5, 17))
        part(r, m[1] + 4)
        lay(upper_arm(), round(m[0] - 27.5), round(m[1]) - 17, False)
        a, b = (round(v) for v in T((27.7, 28.5)))
        px = {(x + a, y + b): c for (x, y), c in bandage(p.arm[3] if p.arm else 0).items()}
        f.paint({q: c for q, c in px.items() if q in f._px or p.arm}, False)
        foot(paw(1, deg), w, r.h)

    lay({p.column(q): c for q, c in ribs(p.tilt).items()}, 0, 0)
    ring = p.B((16, 20))
    lay({(x + round(p.sway[0] * y / 9), y): c for (x, y), c in chain().items()}, round(ring[0]), round(ring[1]))
    r, T, w, deg = one(0, 0)
    hip = p.B(HIP)
    part(r, hip[1] + 7)
    lay(haunch(), round(hip[0]) - 3, round(hip[1]) - 17, False)
    foot(paw(0, deg), w, r.h)
    foreleg()
    lay({p.column(q): c for q, c in saddle(p.tilt).items()}, 0, 0, False)

    neck = tuple(round(v) for v in p.B(NECK))
    off = (neck[0] - NECK[0] + p.head[0], neck[1] - NECK[1] + p.head[1])
    for i, (x, y, deg, L, W, tip) in enumerate(LOCKS):
        c = {}
        for (u, v), col in ruff(i).items():
            k = ease(math.dist((u, v), (x, y)) / L)
            c[(u + round(p.sway[0] * k), v) if deg < 130 else (u, v + round(p.sway[1] * k))] = col
        lay(c, *off)
    lay(skull(p.mouth), NECK[0] + off[0] - NAPE[0] + 2, NECK[1] + off[1] - NAPE[1] + 1)
    return f


STRIDE = 16 / 0.62 * GROWN  # what the ground does under a stride, in pixels (view/anim.gd, `gait`)


def step(q, on=0.54, lift=4):
    """A paw at `q` of its stride: it stands for the share `on`, then swings forward."""
    q %= 1.0
    A = STRIDE * on / 2
    if q < on:
        return (round(A - 2 * A * q / on), 0, 0)
    s = (q - on) / (1 - on)
    x = round(-A + 2 * A * ease(s))
    return (x, 0, 0) if s > 0.93 else (x, max(4 if s < 0.4 else 2, round(lift * math.sin(math.pi * s) ** 0.8)), 24 if s < 0.4 else 0)


def walk(n=12):
    """An amble, one paw after another: the shoulders roll, the head swings low and late."""
    out = []
    for i in range(n):
        k = i / n
        s, late = math.sin(4 * math.pi * k - 0.8), math.sin(4 * math.pi * k - 2.2)
        out.append(draw(Pose((0, round(0.8 * s)), 0, round(1.3 * math.sin(4 * math.pi * k + 0.8)), tuple(step(k + a) for a in (0, 0.75, 0.5, 0.25)), (0, round(1.2 * late)),
                             sway=(2.4 * math.sin(2 * math.pi * k - 0.6), 1.4 * late))))
    return out


def idle(n=8):
    """Heavy breath: it sinks into its legs, the head follows."""
    out = []
    for i in range(n):
        down = 1 if 2 <= i <= 5 else 0
        a = 2 * math.pi * i / n
        out.append(draw(Pose((0, down), head=(0, (1 if 3 <= i <= 6 else 0) - down), sway=(1.2 * math.sin(a - 0.8), 1.1 * math.sin(a - 0.4)))))
    return out


def maul():
    """It rears up roaring, a paw over its head, and falls on the enemy with all its weight behind the claws."""
    o = (0, 0, 0)
    return {
        "wind": [draw(Pose((-3, 1), 0, 3, (o, (-2, 4, 24), (0, 0, 0), (1, 0, 0)), (-1, 1), "shut", (2, 2))),
                 draw(Pose((-3, 0), -32, 0, (o, o, (-1, 0, 0), o), (1, 1), "open", (3, 3), (9, -21, -40, -150), (13, 2, 24)))],
        "hit": [draw(Pose((3, 0), -16, 0, ((1, 0, 0), o, (2, 0, 0), o), (2, 0), "open", (-3, -3), (23, -11, 0, -105), (15, 9, 24))),
                draw(Pose((7, 1), 0, -1, ((2, 0, 0), o, (4, 0, 0), (9, 0, 0)), (2, 1), "open", (-4, -3), (24, 12, 24, -45))),
                draw(Pose((8, 2), 0, -4, ((3, 0, 0), (15, 0, 0), (4, 0, 0), (9, 0, 0)), (2, 2), "open", (1, 3)))],
        "rest": [draw(Pose((5, 1), 0, -2, ((3, 0, 0), (12, 0, 0), (4, 0, 0), (7, 0, 0)), (1, 1), "shut", (2, 1))),
                 draw(Pose((2, 0), 0, 0, ((2, 0, 0), (5, 3, 24), (2, 0, 0), (4, 0, 0)), (0, 0), "shut", (-1, -1)))],
    }


def build():
    A = dict(idle=idle(), walk=walk(), **maul())
    xs = [v for figs in A.values() for g in figs for q in g.px for v in q]
    cell = N + 2 * (2 + max(-min(xs), max(xs) - N + 1))
    # It is drawn at the size it has in the game, so nothing resizes it.
    was = sizes.SIZE.pop("bear")
    PACK.add("bear", N, cell, A, (41, 18))
    sizes.SIZE["bear"] = was
    PACK.kinds["bear"]["info"]["k"] = GROWN
