"""Four wild Beasts, drawn at their final size: the Pangolin (a low wall of upright blades), the Antlion (a dome of
rings behind two sickle jaws), the Blowfly and the Locust.

Every part is drawn once per tilt (`once`) and only moved, by whole pixels, so nothing on a beast changes between its
frames; legs and jaws bend, wings turn. See docs/rich-style.md."""
import functools, math
import core, fx
import beasts  # its materials
from core import Fig, INK, PACK, Tool, rnd
from icons import icon
from kit import stroke
from beast_rhino_relief import Relief, fill, horn, shade, spline, trace, turn

core.RAMPS.update({
    "wild_plate": ["#2a1216", "#5c2a22", "#93482c", "#c67a45", "#e9b67a", "#fff0cc"],
    "wild_skin":  ["#221619", "#4d3636", "#7c5a50", "#a98472", "#d2b19a", "#f3e0c8"],
    "wild_dune":  ["#33170f", "#703a1f", "#a9622d", "#d6944a", "#f2c67c", "#ffeec0"],
    "wild_fly":   ["#15121b", "#302b36", "#514a55", "#7b727a", "#ada2a3", "#e4d9cd"],
    "wild_belly": ["#2c120c", "#6a3010", "#a85a16", "#dc9128", "#f8c85c", "#fff0b4"],
    "wild_hide":  ["#2a130e", "#56281a", "#85431f", "#ad672c", "#d09046", "#f2cf8c"],
    "wild_eye":   ["#2e0710", "#6a1018", "#a82420", "#d9482c", "#ff8a58", "#ffe0c0"],
    "wild_smoke": ["#2a2226", "#64545a", "#8f7b78", "#b8a498", "#dccbb8", "#fbf2e0"],
    "wild_sand":  ["#472c1a", "#8a5f30", "#c4954a", "#e9c574", "#fbe8ac", "#fffce4"],
    "wild_grub":  ["#5a3418", "#a8733c", "#d8b070", "#f2dca4", "#fff6d8", "#ffffff"],
    "wild_rust":  ["#2c0f0d", "#662618", "#a04420", "#d06c30", "#f0a058", "#ffdca0"],
})
PLATE, SKIN, DUNE, BONE = "wild_plate", "wild_skin", "wild_dune", "bone"


@functools.lru_cache(None)
def once(fn, *a):
    f = Fig()
    fn(f, *a)
    return dict(f.px)


def lay(f, px, dx=0, dy=0, rim=True, dark=0):
    f.paint({(x + dx, y + dy): (c[0], max(1, c[1] - dark)) if isinstance(c, tuple) and c[1] else c for (x, y), c in px.items()}, rim)


def scale(f, x, y, deg, L, W, ramp, hi=3, tip=0, T=None, rim=True):
    """One horny scale from its root to a point: lit over its keel, its last pixels bone."""
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)

    def P(u, v):
        q = (x + c * L * u - s * W * v, y + s * L * u + c * W * v)
        return T(q) if T else q
    cells = fill([P(-0.1, -0.4), P(0.3, -0.52), P(0.68, -0.34), P(1, 0), P(0.68, 0.34), P(0.3, 0.52), P(-0.1, 0.4)])
    A, B = P(0, 0), P(1, 0)
    LL = (B[0] - A[0]) ** 2 + (B[1] - A[1]) ** 2
    up = 1 if B[0] < A[0] else -1
    out = {}
    for q in cells:
        v = ((q[0] - A[0]) * (B[1] - A[1]) - (q[1] - A[1]) * (B[0] - A[0])) / math.sqrt(LL) * up
        u = ((q[0] - A[0]) * (B[0] - A[0]) + (q[1] - A[1]) * (B[1] - A[1])) / LL
        st = hi if v < 0.3 else hi - 1
        if tip and u > 1 - tip / L:
            out[q] = (BONE, 4 if v < 0.3 else 3)
            continue
        if (q[0], q[1] - 1) not in cells:
            st += 1
        out[q] = (ramp, max(1, min(5, st)))
    f.paint(out, rim)


# =================================================================================================
# THE PANGOLIN
# =================================================================================================

RUMP = (6, 17)  # what the trunk tilts about


def tilted(t):
    return lambda p: turn(p, RUMP, t)


def p_belly(f, t):
    r = Relief()
    r.add([(-1, 14), (5, 8), (14, 7), (22, 11), (25, 17), (22, 22), (12, 23.5), (2, 22)], SKIN, 9, 0, tilted(t))
    r.paint(f, base=1.8)


def p_mail(f, t):
    """The coat of scales, row on row, the ones in front over the ones behind; the topmost stand up like blades."""
    T = tilted(t)
    for i in range(6):
        k = i / 5.0
        x = 1.5 + 20 * k
        top = 15.5 - 8.6 * math.sin(math.pi * (0.15 + 0.70 * k))
        for j in (2, 1):
            scale(f, x + 2.5 + (j % 2) * 1.8, min(23, top + 1.4 + j * 4.5), 164 - j * 10, 8.6, 6.6, PLATE, 4 - j, 0, T)
        L = (9, 12, 14, 14, 12, 9)[i]
        scale(f, x + 4.4, top + 4.4, 222 + 6 * i, L, 5.4, PLATE, 3, L * 0.42, T)


def p_tail(f, t):
    """A broad tail that drags, blades along its upper edge."""
    T = lambda p: turn(p, (3, 16), t)
    stroke(f, [T(p) for p in ((6, 17), (-1, 20), (-6, 22.5), (-12, 23.5))], (6, 5, 3.2, 0.9), PLATE, 1.6)
    for i in range(4, -1, -1):
        k = i / 4.0
        x, y, w = 2 - 11 * k, 18 + 5 * math.sin(k * 1.5), 5.4 - 3.2 * k
        scale(f, x + 2, y + w * 0.5, 160 + 16 * k, 7 - 2 * k, 5.6 - 1.8 * k, PLATE, 2, 0, T)
        scale(f, x + 3.4, y - w * 0.35, 214 - 14 * k, 9 - 2.6 * k, 5.4 - 1.6 * k, PLATE, 3, 3.6 - k, T)


def p_head(f):
    f.g(0, 0, [
        "   bccd         ",
        " bbccccdd       ",
        "abbcccddd334    ",
        "aabbccd3444443  ",
        " aabb22333444443",
        "  a1222233333343",
        "    111122222233",
        "         111 11 ",
    ], SKIN, PLATE)
    f.eye(8, 4, "beast")
    f.ink(INK, (15, 5), (15, 4))


def p_leg(f, hip, knee, foot, dark, fore, claw):
    """A pillar of a leg out from under the scales, two digging claws on it."""
    stroke(f, [hip, knee, foot], (3.4, 2.9, 2.5), SKIN, 2.3 - dark, along=0.2)
    a = math.radians(claw)
    for i in (0, 1) if fore else ():
        o = i * 2.6 - 1.6
        x, y = foot[0] + 1.6 * math.cos(a) - o * math.sin(a), foot[1] + 1.6 * math.sin(a) + o * math.cos(a)
        stroke(f, [(x, y), (x + 2.8 * math.cos(a - .5), y + 2.8 * math.sin(a - .5)), (x + 5.4 * math.cos(a + .1), y + 5.4 * math.sin(a + .1))], (1.2, 1.0, 0.4), BONE, 3.4 - dark, along=1.6)


class Pangolin:
    n = 28
    HIND, FORE = (7, 25), (19, 25)

    def draw(self, d=(0, 0), tilt=0, tail=0, head=(0, 0), feet=((0, 0),) * 4, swipe=None):
        """feet: (x, lift) of near hind, near fore, far hind, far fore. swipe: elbow, paw and claws' angle of the near arm."""
        f = Fig()
        dx, dy = d
        B = lambda p: (turn(p, RUMP, tilt)[0] + dx, turn(p, RUMP, tilt)[1] + dy)
        hh, hf = B((6, 18)), B((19, 17))
        self.leg(f, (hh[0] + 4, hh[1]), (self.HIND[0] + 5 + feet[2][0], self.HIND[1] - feet[2][1]), 1, False)
        self.leg(f, (hf[0] + 4, hf[1]), (self.FORE[0] + 6 + feet[3][0], self.FORE[1] - feet[3][1]), 1, True)
        lay(f, once(p_tail, tail), dx, dy)
        lay(f, once(p_belly, tilt), dx, dy)
        self.leg(f, hh, (self.HIND[0] + feet[0][0], self.HIND[1] - feet[0][1]), 0, False)
        if not swipe:
            self.leg(f, hf, (self.FORE[0] + feet[1][0], self.FORE[1] - feet[1][1]), 0, True)
        else:
            p_leg(f, hf, (swipe[0][0] + dx, swipe[0][1] + dy), (swipe[1][0] + dx, swipe[1][1] + dy), 0, True, swipe[2])
        h = B((24, 11))
        lay(f, once(p_head), round(h[0]) + head[0], round(h[1]) + head[1])
        lay(f, once(p_mail, tilt), dx, dy)
        f.ground(27)
        return f

    def leg(self, f, hip, foot, dark, fore):
        self_x = 1.2 if not fore else -1.2
        p_leg(f, hip, ((hip[0] + foot[0]) / 2 - self_x, (hip[1] + foot[1]) / 2), foot, dark, fore, 25)
        if not fore:
            x, y = round(foot[0]), round(foot[1])
            f.dot(BONE, 4 - dark, (x + 2, y + 2), (x, y + 2)); f.dot(BONE, 3 - dark, (x - 2, y + 2))

    def anims(self):
        D = self.draw
        step = lambda k: (round(3 * math.cos(2 * math.pi * k)), round(max(0, 2.2 * math.sin(-2 * math.pi * k))))
        return {
            "idle": [D(), D(tail=-2), D(d=(0, 1), tail=-3, head=(0, 0)), D(d=(0, 1), tail=-1)],
            "walk": [D(d=(0, -(i % 4 in (1, 2))), tail=(0, 2, 3, 2, 0, -2, -3, -2)[i], head=(0, i % 4 == 3), feet=(step(i / 8), step(i / 8 + .5), step(i / 8 + .5), step(i / 8))) for i in range(8)],
            "wind": [D(d=(-1, 0), tilt=-7, tail=6, swipe=((25, 16), (31, 11), -30)), D(d=(-3, 0), tilt=-15, tail=10, head=(1, 2), swipe=((26, 10), (32, 2), -70))],
            "hit": [D(d=(2, 0), tilt=-6, tail=-8, head=(1, 1), swipe=((29, 11), (37, 7), 12)), D(d=(4, 0), tilt=2, tail=-14, head=(0, -1), swipe=((27, 19), (35, 22), 40)), D(d=(2, 0), tail=-6, swipe=((24, 20), (29, 24), 30))],
        }


# =================================================================================================
# THE ANTLION
# =================================================================================================

RINGS = ((-1, 21.5, 6.5, 7), (2.5, 18.5, 8, 10.5), (7, 17, 9, 12.5), (12, 16.8, 9, 13), (16.5, 18.5, 8, 11.5), (20.5, 21.5, 6.5, 8))


def a_dome(f):
    """Ring over ring from tail to neck: a rust saddle with a ragged edge, a lit lip, a knob on the flank."""
    for i, (x, y, rx, ry) in enumerate(RINGS[:-1]):  # bristles, behind it all
        for j, a in enumerate((-150, -122, -98)):
            if i and j == 0:
                continue
            c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
            X, Y = x + rx * c, y + ry * s
            L = 4 + (i + j) % 2 * 2
            stroke(f, [(X + 1, Y + 2), (X + L * 0.45 * c - 0.8, Y + L * 0.5 * s), (X + L * c - 2, Y + L * 0.8 * s)], (1.1, 0.8, 0.4), BONE if (i + j) % 2 else "wild_rust", 3)
    low = lambda u: 30.2 - 0.02 * (u - 10) ** 2
    for i, (x, y, rx, ry) in enumerate(RINGS):
        cells = {}
        for Y in range(int(y - ry - 1), int(y + ry + 2)):
            for X in range(int(x - rx - 1), int(x + rx + 2)):
                u, v = (X - x) / rx, (Y - y) / ry
                r = math.hypot(u, v)
                if r > 1 or Y > low(X):
                    continue
                s = 2.7 - 1.7 * v - 0.4 * (u < 0) + (0.9 if r > 0.84 and u > 0 and v < 0.5 else 0)
                stuff = DUNE
                if v < -0.05 - 0.22 * ((X + i) % 3) + 0.25 * (i % 2) and r < 0.84:
                    stuff, s = "wild_rust", s - 0.5
                elif rnd(X // 2 + i * 9, Y // 2, 23) < 0.14:
                    s -= 0.9
                cells[X, Y] = (stuff, max(1, min(4, round(s))))
        f.paint(cells)
        for v in (0.12, 0.5):
            X, Y = round(x + rx * 0.8 * math.sqrt(1 - v * v)) - 1, round(y + ry * v)
            if (X, Y) in cells and (X, Y + 1) in cells:
                f.dot(DUNE, 5 if v < 0.3 else 4, (X, Y)); f.dot(DUNE, 1, (X, Y + 1), (X - 1, Y + 1))


def a_head(f):
    """A flat wedge of a helmet, an ember under its brow."""
    f.g(0, 0, [
        "    2333443      ",
        "  2334444444433  ",
        " 23344333344444433",
        "12333222222334443",
        "122221#####122333",
        "112221111112222233",
        " 11222bcb211222333",
        "  11112222111122 ",
        "     11111111    ",
    ], PLATE, "wild_rust")
    f.dot("red", 3, (7, 4)); f.dot("red", 4, (8, 4)); f.dot("red", 5, (9, 4))


def a_jaw(f, deg, near):
    """A sickle with teeth on its inner side, from its root at (0, 0)."""
    s = 1 if near else -1
    T = lambda p: turn((p[0], p[1] * s), (0, 0), deg * s)
    for p, q in (((5, 4.6), (6.5, -0.4)), ((9, 5.4), (9.5, 0)), ((13, 4.4), (11.8, 0.4))):
        stroke(f, [T(p), T(((p[0] + q[0]) / 2, (p[1] + q[1]) / 2)), T(q)], (1.6, 1.0, 0.4), BONE, 3.4 - (not near), along=1.2)
    horn(f, [T(p) for p in ((-1, 0), (3.5, 5), (9.5, 7), (15, 4.4), (17, -2))], (4.6, 4.6, 3.8, 2.6, 0.8), BONE)
    for q, c in list(f.px.items()):  # the root is dark horn
        x = turn(q, (0, 0), -deg * s)[0]
        if isinstance(c, tuple) and c[1] and x < 2.2:
            f.px[q] = ("wild_rust", max(1, c[1] - (x < 0.5)))


class Antlion:
    n = 36

    def draw(self, d=(0, 0), head=(0, 0), gape=8, feet=((0, 0),) * 3, sand=None):
        f = Fig()
        dx, dy = d
        hx, hy = 22 + dx + head[0], 19 + dy + head[1]
        for i, x in enumerate((8, 15, 21)):
            self.leg(f, (x + 3 + dx, 24 + dy), (x + 6 + (i - 1) * 2 + feet[(i + 1) % 3][0], 33 - feet[(i + 1) % 3][1]), 1)
        lay(f, once(a_jaw, gape, False), hx + 15, hy + 4, dark=1)
        lay(f, once(a_dome), dx, dy)
        for i, x in enumerate((5, 13, 21)):
            self.leg(f, (x + dx, 26 + dy), (x + (-3, 0, 3)[i] + feet[i][0], 34 - feet[i][1]), 0)
        lay(f, once(a_head), hx, hy)
        lay(f, once(a_jaw, gape, True), hx + 14, hy + 7)
        if sand is not None:
            for i in range(16):
                k = (sand + i * 0.38) % 1
                x = hx + 16 + (i * 7) % 16
                f.dot("wild_sand", 4 if i % 3 else 3, (x - round(2 * k), round(14 + 21 * k)))
        f.ground(35)
        return f

    def leg(self, f, hip, foot, dark):
        k = (hip[0] + (foot[0] - hip[0]) * 0.9 + (1 if foot[0] >= hip[0] else -1) * 2, hip[1] + 1.0)
        stroke(f, [hip, k, foot], (2.0, 1.9, 1.0), "wild_rust", 2.4 - dark, along=0)
        x, y = round(foot[0]), round(foot[1])
        f.dot(BONE, 4 - dark, (x + 1, y + 1)); f.dot(BONE, 5 - dark, (x + 2, y + 1))

    def anims(self):
        D = self.draw
        step = lambda k: (round(2.5 * math.cos(2 * math.pi * k)), round(max(0, 2.2 * math.sin(-2 * math.pi * k))))
        return {
            "idle": [D(gape=8), D(gape=10), D(d=(0, 1), gape=12), D(d=(0, 1), gape=10)],
            "walk": [D(d=(0, -(i % 4 in (1, 2))), gape=8, head=(0, i % 4 == 3), feet=(step(i / 8), step(i / 8 + .5), step(i / 8))) for i in range(8)],
            "wind": [D(d=(-2, 0), head=(-1, -3), gape=18), D(d=(-4, 0), head=(-2, -6), gape=32)],
            "hit": [D(d=(3, 0), head=(2, 0), gape=-6), D(d=(4, 0), head=(3, 1), gape=-12), D(d=(2, 0), gape=0)],
            "loop": [D(gape=round(12 + 9 * math.cos(2 * math.pi * i / 8)), head=(0, (-3, -2, -1, 0, 0, 0, -1, -2)[i]), sand=i / 8) for i in range(8)],
        }


# =================================================================================================
# THE FLYERS
# =================================================================================================

def wing(f, deg, L, W, ramp, dark):
    """A stiff veined wing from its root at (0, 0)."""
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    side = 1 if c < 0 else -1
    P = lambda u, v: (u * L * c - v * W * s * side, u * L * s + v * W * c * side)
    out = {}
    cells = fill([P(*p) for p in ((0, -.12), (.35, -.34), (.8, -.42), (1, -.12), (.95, .3), (.62, .56), (.25, .3), (0, .12))])
    for x, y in cells:
        u, v = (x * c + y * s) / L, (-x * s + y * c) / W * side
        st = 4 if v < 0.1 else 3
        if not {(x + 1, y), (x - 1, y), (x, y - 1)} <= cells and v < 0:
            st = 5
        out[x, y] = (ramp, max(1, st - dark))
    for p, q in (((.1, 0), (.95, .02)), ((.3, .05), (.68, .46))):
        for z in trace([P(*p), P(*q)]):
            if z in out:
                out[z] = (ramp, max(1, 2 - dark))
    f.paint(out)


def b_body(f):
    """A drooping teardrop from the waist to a point behind and below: dark bands on dull amber, split along its underside."""
    at = {}

    def tex(x, y, u, v):
        at[x, y] = (u, v)
        return 0.0
    stroke(f, [(4, 9), (0.5, 10.5), (-4, 13.5), (-8.5, 17.5), (-11.5, 22), (-12.5, 26)], (1.6, 3.0, 6.0, 5.2, 2.6, 0.5), "wild_hide", 2.2, along=0, tex=tex)
    for (x, y), (u, v) in at.items():
        k = f.px[x, y][1]
        w = u + 0.05 * v * v  # the bands bow round it
        if any(b <= w < b + 0.055 for b in (0.27, 0.45, 0.63, 0.80)):
            f.px[x, y] = ("wild_fly", max(1, min(2, k - 1)))
        elif 0.3 < v < 0.62 and 0.3 < u < 0.75:
            f.px[x, y] = ("wild_hide", 4)  # the sheen
        else:
            f.px[x, y] = ("wild_hide", min(3, k))
        if v < -0.62 and 0.34 < u < 0.86:
            f.px[x, y] = ("wild_eye", 1)
    for x, y in ((-4, 7), (-9, 9), (-13, 14), (-15, 19)):  # bristles, lying back
        f.paint({(x, y): ("wild_fly", 3), (x + 1, y + 1): ("wild_fly", 2)}, False)


GRUBS = (  # where each hangs, and its curl from there: tail to head
    ((2, 16), ((0, 0), (0, 1), (1, 2), (1, 3))),
    ((-3, 20), ((0, 0), (0, 1), (1, 2), (1, 3), (1, 4), (0, 5))),
    ((-7, 23), ((0, 0), (0, 1), (-1, 2), (-1, 3))),
)


def b_grubs(f, sway):
    """Three maggots out of the split, each a thread with a dark head; their free ends swing."""
    for (x, y), curl in GRUBS:
        n = len(curl)
        for j, (a, b) in enumerate(curl):
            q = (x + a + (sway if j >= n - 2 else 0), y + b)
            f.dot("wild_fly" if j == n - 1 else "wild_grub", 2 if j == n - 1 else 4 if j == 1 else 3, q)


def b_chest(f):
    r = Relief()
    r.add([(3, 6), (8, 2), (14, 3), (17, 8), (16, 13), (10, 15), (5, 13)], "wild_fly", 6)
    r.paint(f, base=2.7)
    for x, y in ((5, 3), (7, 1), (10, 0), (13, 1)):
        f.dot("wild_fly", 0, (x, y), (x - 1, y - 1))
    for x, y in ((8, 6), (11, 5), (9, 10), (13, 9), (7, 9)):
        f.dot("wild_fly", 5 if y == 5 else 4, (x, y)); f.dot("wild_fly", 1, (x, y + 1))


def b_head(f):
    f.g(0, 0, [
        "   aabb    ",
        " 1abbccb   ",
        "12bbcddcb  ",
        "12bbcdecc4 ",
        "11abbcccb43",
        " 1aabbbb343",
        "  1aabb2331",
        "   112222  ",
        "     11   ",
    ], "wild_fly", "wild_eye")
    f.dot("wild_eye", 1, (4, 3), (6, 5), (3, 5), (7, 1))


class Blowfly:
    n = 22

    def draw(self, beat=0, d=(0, 0), lean=0, spit=0, legs=0, sway=0):
        f = Fig()
        dx, dy = d
        arc = (-128, -152, -178, -152)
        now = arc[beat % 4]
        hx, hy = 13 + dx, 4 + dy + lean
        lay(f, once(wing, now + 22, 16, 9, "wild_smoke", 1), 9 + dx, 4 + dy)
        for i, (x, y) in enumerate(((8, 13), (11, 13), (14, 12))):
            self.leg(f, (x + dx, y + dy), legs, i, 0)
        lay(f, once(b_body), dx, dy)
        lay(f, once(b_grubs, sway), dx, dy)
        lay(f, once(b_chest), dx, dy)
        # the spout under the face
        x, y = hx + 8, hy + 8
        f.paint({(x, y): ("wild_fly", 3), (x + 1, y): ("wild_fly", 4), (x + 1, y + 1): ("wild_fly", 3), (x + 2, y + 1): ("wild_fly", 4), **({(x + 3, y + 1): ("wild_belly", 5), (x + 3, y + 2): ("wild_belly", 4)} if spit else {})})
        lay(f, once(b_head), hx, hy)
        lay(f, once(wing, now, 18, 10, "wild_smoke", 0), 8 + dx, 5 + dy)
        return f

    def leg(self, f, a, sweep, i, dark):
        a, s = (round(a[0]), round(a[1])), round(sweep)
        L = trace([a, (a[0] + 2 - s, a[1] + 4), (a[0] + 1 - 2 * s, a[1] + 8), (a[0] + 3 - 2 * s, a[1] + 10)])
        f.paint({q: ("wild_fly", 3 if j % 3 else 4) for j, q in enumerate(L)})

    def anims(self):
        D = self.draw
        bob = (0, 0, -1, -1, -1, 0, 0, 0)
        return {
            "idle": [D(i, (0, bob[i]), sway=-(i // 4)) for i in range(8)],
            "walk": [D(i, (1, bob[i]), lean=2, legs=2, sway=-(i // 4)) for i in range(8)],
            "wind": [D(0, (-1, -1), lean=-1), D(1, (-3, -2), lean=-2, legs=-1)],
            "hit": [D(2, (2, 0), lean=3, spit=1, legs=2), D(3, (1, 0), lean=1, legs=1), D(0)],
        }


def l_wing(f, deg, L, W, ramp, dark, spots):
    """A narrow straight wing from its root at (0, 0): a leathery one with dark spots, or a clear one with a vein."""
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    side = 1 if c < 0 else -1
    P = lambda u, v: (u * L * c - v * W * s * side, u * L * s + v * W * c * side)
    out = {}
    for x, y in fill([P(*p) for p in ((0, -.2), (.4, -.42), (.85, -.4), (1, 0), (.8, .5), (.4, .5), (0, .2))]):
        out[x, y] = (ramp, max(1, (4 if (-x * s + y * c) / W * side < 0 else 3) - dark))
    for q in [P(*p) for p in ((.42, .1), (.62, -.2), (.68, .3), (.86, 0))] if spots else trace([P(.15, .1), P(.9, .1)]):
        q = (round(q[0]), round(q[1]))
        if q in out:
            out[q] = ("wild_rust", 1) if spots else (ramp, max(1, 2 - dark))
            if spots:
                out[q[0], q[1] + 1] = ("wild_rust", 1)
    f.paint(out)


def l_tail(f):
    """The abdomen: ring on ring to a point that curls down."""
    at = {}

    def tex(x, y, u, v):
        at[x, y] = u
        return 0.0
    stroke(f, [(9, 11), (3, 11.5), (-3, 12), (-7, 13.5), (-9, 17)], (3.0, 3.0, 2.5, 1.6, 0.4), "wild_rust", 2.6, along=0, tex=tex)
    for q, u in at.items():
        if int(u * 12) in (3, 5, 7, 9):
            f.px[q] = ("wild_rust", 1)


def l_shield(f):
    """The saddle over neck and shoulders: a peak behind, a lower one in front, a keel between them."""
    f.g(0, 0, [
        "  34        ",
        " 23444   34 ",
        " 1234443444 ",
        " 12123333333",
        "  1221111223",
        "  1222332211",
        "   112223322",
        "     11122  ",
    ], BONE)


def l_leg(f, hip, knee, foot, dark):
    """The great hind leg: a thick thigh sawn along its back edge, a barbed shin from the knee."""
    n = (knee[0] - hip[0], knee[1] - hip[1])
    stroke(f, [knee, ((knee[0] + foot[0]) / 2 - .5, (knee[1] + foot[1]) / 2), foot], (0.7, 0.6, 0.5), BONE, 3 - dark, along=0)
    for k in (0.35, 0.65, 1):
        x, y = knee[0] + (foot[0] - knee[0]) * k, knee[1] + (foot[1] - knee[1]) * k
        f.dot(BONE, 4 - dark, (round(x) - 1, round(y) + (k == 1)))
    stroke(f, [hip, (hip[0] + n[0] * .4, hip[1] + n[1] * .4), knee], (2.0, 2.7, 0.9), "wild_rust", 3.2 - dark, along=0)
    L = math.hypot(*n)
    for k in (0.3, 0.52, 0.74):  # the teeth
        w = 4.0 - 1.7 * (k - 0.3) / 0.44
        x, y = hip[0] + n[0] * k - n[1] / L * w, hip[1] + n[1] * k + n[0] / L * w
        f.dot(BONE, 4 - dark, (round(x), round(y)))


class Locust:
    n = 20

    def draw(self, beat=0, d=(0, 0), lean=0, bite=0, kick=0):
        f = Fig()
        dx, dy = d
        now = (-104, -120, -136, -120)[beat % 4]
        for turn_, x, dark in ((14, 13, 1), (0, 11, 0)):  # the far pair, then the near one
            if not dark:
                self.jump(f, dx + 4, dy + 2, kick, 1)
                lay(f, once(l_tail), dx, dy)
            lay(f, once(l_wing, now + turn_ + 24, 13, 4.4, "wild_smoke", dark, False), x + dx, 5 + dy)
            lay(f, once(l_wing, now + turn_, 17, 4.0, DUNE, dark, True), x + dx, 5 + dy)
        for x, y in ((10, 16), (14, 17)):  # the small legs, tucked
            f.paint({q: ("wild_rust", 3) for q in trace([(x + dx, 11 + dy), (x + dx, y - 2 + dy), (x + 1 + dx, y + dy)])})
        self.head(f, 14 + dx, 6 + dy + lean, bite)
        lay(f, once(l_shield), 5 + dx, 4 + dy)
        self.jump(f, dx, dy, kick, 0)
        return f

    def head(self, f, x, y, bite):
        f.paint({q: (BONE, 3) for q in trace([(x + 4, y), (x + 8, y - 4), (x + 8, y - 7), (x + 5, y - 10)])}, False)
        hooks = (((4, 6), (5, 7), (6, 7), (7, 6)), ((6, 3), (7, 3), (8, 4), (8, 5))) if not bite else (((3, 6), (4, 7), (5, 8), (6, 8)), ((6, 3), (7, 2), (8, 2), (9, 3)))
        for hook in hooks:
            for i, (a, b) in enumerate(hook):
                f.dot(BONE, 4 if i < 2 else 5, (x + a, y + b))
        f.g(x, y, ["  3444 ", " 23edc4", "1233cb4", "1223334", " 112233", "  11222"], "wild_rust", "red", rim=True)
        f.dot("beast_amber", 4, (x + 4, y + 1))

    def jump(self, f, dx, dy, kick, far):
        hip, knee, foot = (((8, 12), (-3, 0), (-9, 9)), ((8, 12), (-5, 6), (-15, 9)))[kick]
        l_leg(f, *((x + dx, y + dy) for x, y in (hip, knee, foot)), far)

    def anims(self):
        D = self.draw
        bob = (0, 0, -1, -1, -1, 0, 0, 0)
        return {
            "idle": [D(i, (0, bob[i])) for i in range(8)],
            "walk": [D(i, (1, bob[i]), lean=1) for i in range(6)],
            "wind": [D(0, (-2, -1), lean=-1, bite=1), D(1, (-4, -2), lean=-1, bite=1)],
            "hit": [D(2, (3, 0), lean=1, bite=1, kick=1), D(3, (6, 1), lean=1, kick=1), D(0, (3, 0), kick=0)],
        }


# =================================================================================================
# WHAT THEY THROW
# =================================================================================================

SPIT = (["..b.......", ".b.a2222..", "..a2bccc2.", "ab2bcggdc2", "..ghcbghd2", ".a.2ggbb2.", "....2222.."],
        ["b.........", "..a.2222..", ".b.2bccc2.", ".a2ggcddc2", "ab2bhgbgg2", "...2bcgh2.", "..a.2222.."],
        ["..........", ".ab.2222..", "a..2bggc2.", ".b2bcbhgd2", "..2ggccdc2", ".b.2bggb2.", "a...2222.."])


def shot_sheet():
    """The Blowfly's spit: amber slime with maggots in it, turning over."""
    c, m = 21, 10
    tools = [Tool(r, ("wild_rust", "wild_belly", "wild_grub"), (4.5, 3)) for r in SPIT]
    fx.sheet("shot_wild", c, [[fx.lined(t.at((m, m), deg)) for t in tools] for deg in fx.DIRS], names=["maggots"], dirs=9)


def sand_sheet():
    """spray: sand thrown up where the jaws shut. pull: grains running left along the ground, into them; it loops."""
    c = 33
    spray, pull = [], []
    for k in range(6):
        t, px = (k + 1) / 6.0, {}
        for i in range(34):
            a = math.radians(-168 + 156 * rnd(i, 3, 1))
            v = 7 + 11 * rnd(i, 5, 2)
            x, y = 16 + v * 1.1 * t * math.cos(a), 28 + v * 2.2 * t * math.sin(a) + 20 * t * t
            if y > 30 or rnd(i, 9, 4) < (t - 0.6) * 1.8:
                continue
            for j in range(2 if i % 3 == 0 and k < 4 else 1):
                px[round(x) + j, round(y)] = ("wild_sand", 4 - i % 3 - (k > 3))
        for x in range(-6 - k, 7 + k):  # the heap it leaves
            h = (3.5 - 0.5 * k) * (1 - abs(x) / (7.0 + k))
            for y in range(max(0, round(h))):
                px[16 + x, 30 - y] = ("wild_sand", 3 if y == round(h) - 1 else 1 + (x + y) % 2)
        spray.append(px)
        px = {}
        for i in range(20):
            u = (rnd(i, 2, 8) + k / 6.0) % 1.0
            y = 21 + round(9 * rnd(i, 7, 6) * (1 - 0.45 * u))
            for j in range(1 + round(2 * u)):
                px[round(31 - 30 * u) + j, y] = ("wild_sand", max(1, 4 - i % 3 - (j > 1)))
        pull.append(px)
    fx.sheet("sand_wild", c, [spray, pull], names=["spray", "pull"])


def build_fx():
    shot_sheet()
    sand_sheet()


# --- icons of what they can do ---

def drawn(rows, **ramps):
    """An icon out of rows of letters: each stands for a ramp and a step."""
    def draw(f):
        f.paint({(x, y): ramps[c] for y, row in enumerate(rows) for x, c in enumerate(row) if c in ramps})
    return draw


I_BONE = {"a": ("bone", 0), "b": ("bone", 2), "c": ("bone", 3), "d": ("bone", 5)}
I_GORE = {"r": ("red", 1), "s": ("red", 3), "t": ("red", 4)}
I_SAND = {"m": ("beast_umber", 1), "n": ("beast_umber", 3), "o": ("beast_rust", 4), "p": ("beast_amber", 4)}
ICONS = {
    # A bone with a bite out of it.
    "icon_feasts": """
................
..........aa....
.........addaaa.
.........adcddda
..........accdda
.........accbaa.
...aaa..acdba...
..a...aacdba....
.........dba....
....aa..cba.....
...acdaa.a...rs.
..accba.....rst.
.adcba......rs..
.adddba.........
..aacda.........
....aa..........""",
    # Two jaws and what runs into them.
    "icon_drags": """
................
..aaaaa.........
.addddda........
adcbaacda....p..
acba..aca...pp..
aca..a.a...pppo.
aba.ad....ppppoo
aa...a...pppppoo
aa...a...pppppoo
aba.ad....ppppoo
aca..a.a...pppo.
acba..aca...pp..
adcbaacda....p..
.addddda........
..aaaaa.........
................""",
    # A maggot that comes out of a wound.
    "icon_breeds": """
................
......aaaa......
....aaddcaaa....
...adddcaddca...
...addcacddcba..
...adcbacdcbba..
....aaaadccbma..
.......adcbnnma.
......accbamnma.
.....rabbar.mm..
..rrrsaabasrrr..
.rsssttrrttsssr.
rsttssrrrrssttsr
.rsssttttttsssr.
..rrrssssssrrr..
.....rrrrrr.....""",
    # A plate with blades on it, and the drop of who has bitten it.
    "icon_barbs": """
...a.....a......
..ada...ada...r.
..adca..adca.rsr
..acca..acca.rtr
...acba.acba..r.
.aaaabaaaabaaa..
annnoaannnoaaa..
mnoooanoooonnma.
mnoooanoooonnma.
amnooaamnoonmaa.
..mmmaannmmmnna.
.annnooannnoonma
.mnoooomnooonnma
..mnooomnnoonma.
...mmnnmmmnnma..
.....mmm.mmm....""",
    # Over a wall, at whoever stands behind it.
    "icon_stalks": """
................
....ppppp.......
...ppooopp......
..pp.....pp.....
..p.......pp....
.pp........p....
.p..aaa..ppppp..
.p..acba..ppp...
.o..acba...p....
....acba........
....adba...rrr..
....acba..rstsr.
....acba..rtttr.
....adba..rstsr.
....acba...rrr..
...aaaaaa.......""",
}


def build():
    PACK.dress = {}
    for kind, b, tip in (("pangolin", Pangolin(), (36, 20)), ("antlion", Antlion(), (48, 24)), ("blowfly", Blowfly(), (25, 16)), ("locust", Locust(), (22, 11))):
        A = b.anims()
        far = max(max(-x, x - b.n + 1, -y, y - b.n + 1) for figs in A.values() for f in figs for x, y in f.px)
        PACK.add(kind, b.n, b.n + 2 * (far + 2), A, tip)
    for name, rows in ICONS.items():
        icon(name, drawn(rows.strip("\n").split("\n"), **I_BONE, **I_GORE, **I_SAND))
