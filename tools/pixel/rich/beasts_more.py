"""The Beasts pack's second batch of troops: Longneck, Whip Worm, Dart Wasp, Brood Egg, Plague Grub and
Tunnel Worm, their ability icons and the sheets view/extras/beasts_more.gd draws. See docs/rich-style.md."""
import math
import core, fx
from core import Fig, Tool, PACK, INK, rnd, moved
from icons import icon
from beasts import mass, along, tube, spike, curve, hide, banded, scaly, ik, poly, BONE

core.RAMPS.update({
    "bm_acid":  ["#4a2806", "#95600a", "#dd9c18", "#fbd040", "#fff0a0", "#fffff2"],
    "bm_murk":  ["#0e090d", "#20161b", "#37272d", "#544044", "#775c5a", "#a38579"],
    "bm_slate": ["#17121a", "#362c34", "#5a4c52", "#877579", "#b8a5a0", "#eaddd0"],
    "bm_grub":  ["#2b1620", "#5c3339", "#8f5850", "#c08a72", "#e5bd9c", "#fdeacb"],
    "bm_dun":   ["#231318", "#4d2a28", "#7d4836", "#ad6f4b", "#d9a271", "#f6d8a6"],
    "bm_yolk":  ["#5a1f0c", "#a84a12", "#ec8c22", "#ffc040", "#ffe88c", "#fffde4"],
})
TAU = 2 * math.pi


def bez(p, k):
    """A point on the cubic through four controls."""
    q = 1 - k
    a, b, c, d = q * q * q, 3 * q * q * k, 3 * q * k * k, k * k * k
    return tuple(a * p[0][i] + b * p[1][i] + c * p[2][i] + d * p[3][i] for i in (0, 1))


def mix(a, b, k):
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(len(a)))


# =================================================================================================
# LONGNECK
# =================================================================================================

LONG_SHUT = [
    "  2344    ",
    " 234455   ",
    "12334445  ",
    "1223344bcc",
    " 112233bcd",
    "   1aaaab ",
]
LONG_OPEN = [
    "  2344 bc ",
    " 2344455bc",
    "1233444bb ",
    "12231lk W ",
    " 122klk   ",
    "  1122kb  ",
    "    11223 ",
]


class Longneck:
    """Nearly all neck: a skittish two-legged thing with a gland in its belly and a hood it throws open to spit."""
    n, foot, cell = 24, 22, 80
    hide_, hood, belly = "bm_dun", "beast_fury", "beast_cream"

    def leg(self, f, hip, foot, lift, dark):
        an = (foot - 2.2 - lift * 0.5, self.foot - 5.0 - lift * 0.6)
        kn = ik(hip, an, 5.6, 5.0, 1)
        tube(f, [an, (foot, self.foot - 0.6 - lift)], (0.9, 0.7), self.hide_, None, dark)
        tube(f, [hip, kn, an], (2.9 - dark * 0.4, 1.5, 0.9), self.hide_, None, dark)
        x, y = round(foot), round(self.foot - lift)
        f.dot(self.hide_, 3 - dark, (x, y), (x + 1, y)); f.dot(BONE, 4 - dark, (x + 2, y), (x - 1, y))

    def fan(self, f, x, y, open_, dark=0):
        """The hood: skin stretched over six ribs behind the skull. It opens and lies back; its ribs stay as long."""
        tips = []
        L = 8.2
        for i in range(6):
            a = math.radians(-84 - 40 * max(0.0, 0.6 - open_) - i * (13 + 17 * open_))
            l = L * (1.0 - 0.05 * abs(i - 2) ** 1.5)
            tips.append((x + l * math.cos(a), y + l * math.sin(a)))
        c = {}
        for i, (a, b) in enumerate(zip(tips, tips[1:])):
            m = mix(mix(a, b, 0.5), (x, y), 0.2)   # the skin sags between the ribs
            for tri, s in (([(x, y), a, m], 3), ([(x, y), m, b], 2)):
                c.update(poly(tri, lambda u, v, s=s: (self.hood, max(1, s + (1 if math.hypot(u - x, v - y) > L * 0.62 else 0) - dark))))
        f.paint(c)
        for i, t in enumerate(tips):
            f.dot(self.hood, 1, *[(round(x + (t[0] - x) * k / 9), round(y + (t[1] - y) * k / 9)) for k in range(3, 9)])
            f.dot(BONE, 5, (round(t[0]), round(t[1])))

    def draw(self, d=(0, 0), t=0.0, feet=((0, 0), (0, 0)), head=(0, 0), hood=0.25, bulge=None, open_=False, spit=None, sway=0.0):
        f = Fig()
        dx, dy = d
        s = math.sin(TAU * t)
        n, fr = feet
        tube(f, [(3 + dx, 10.4 + dy), (-3 + dx, 8.8 + dy), (-9 + dx, 10 + dy + s), (-15 + dx, 6.6 + dy + s * 1.8)], (3.0, 1.9, 1.2, 0.6), self.hide_, banded(4, 0.2))
        for x, y in ((-6, 9.2), (-11, 9.0)):
            f.dot(self.hood, 4, (x + dx, round(y - 2 + dy + s * 0.8)), (x - 1 + dx, round(y - 3 + dy + s * 0.8)))
        self.leg(f, (9.4 + dx, 11.6 + dy), 13.4 + fr[0], fr[1], 1)
        mass(f, [(4.4 + dx, 10.4 + dy, 4.8, 3.9), (9.4 + dx, 10.0 + dy, 5.2, 4.6)], self.hide_, hide(4), org=(dx, dy), hi=5)
        for i, (x, y) in enumerate(((1, 6.6), (4.4, 5.6), (7.8, 5.2))):
            spike(f, (x + dx, y + 1.4 + dy), (x - 2.4 + dx, y - 3.0 + dy), 2.6)
        p = [(11.4 + dx, 8.8 + dy), (21.5 + dx + sway, 4 + dy), (6.4 + dx + sway + head[0] * 0.6, -2 + dy + head[1] * 0.5), (14.2 + dx + head[0], -8 + dy + head[1])]
        x, y = p[3]
        self.fan(f, x + 0.6, y + 1.4, hood)
        path = [bez(p, i / 14.0) for i in range(15)]
        tube(f, path, [3.4 - 1.7 * (i / 14.0) ** 0.7 for i in range(15)], self.hide_, banded(4, 0.0), hi=5)
        # acid sacs strung down the throat, from the crop to the jaw
        for j, i in enumerate((2, 4, 6, 8, 10, 12)):
            a, b = path[i - 1], path[i + 1]
            l = max(0.1, math.hypot(b[0] - a[0], b[1] - a[1]))
            r = 2.7 - 1.4 * i / 14.0
            q = (path[i][0] - (b[1] - a[1]) / l * r, path[i][1] + (b[0] - a[0]) / l * r)
            z = 1.75 - 0.11 * i
            if bulge is not None and abs(i / 14.0 - bulge) < 0.12:
                z += 1.5
            f.ball(q[0], q[1], z, z, "bm_acid", lo=1, hi=5 if (s > 0) == (j % 2 == 0) else 4)
        # the crop itself, slung under the chest
        f.ball(8.6 + dx, 13.0 + dy, 3.6, 2.5 + 0.2 * s, "bm_acid", lo=1, hi=5)
        for u in (6, 9, 11):
            f.dot(self.hide_, 2, (u + dx, 11 + dy), (u + dx, 12 + dy), (u + dx + (u > 8), 13 + dy))
        self.leg(f, (4.6 + dx, 11.6 + dy), 5.4 + n[0], n[1], 0)
        f.g(round(x) - 2, round(y) - 2, LONG_OPEN if open_ else LONG_SHUT, self.hide_, BONE, "bm_acid", "red", rim=True)
        f.eye(round(x) + (1 if open_ else 2), round(y) - (0 if not open_ else 1), "beast")
        f.dot(self.hood, 4, (round(x), round(y) - 3), (round(x) - 1, round(y) - 4)); f.dot(BONE, 5, (round(x) - 2, round(y) - 5))
        if spit is not None:
            for i in range(3 + spit * 3):
                a = math.radians(-20 + 50 * rnd(i, spit, 3))
                l = 1 + (4 + spit * 3) * rnd(i, 7, spit)
                f.dot("bm_acid", 5 if i % 2 else 3, (round(x + 8 + l * math.cos(a)), round(y + 2 + l * math.sin(a))))
        return f

    def anims(self):
        D = self.draw
        walk = []
        for i in range(8):
            k = i / 8.0
            st = lambda o: ((5.4 * (1 - 4 * ((k + o) % 1.0)), 0) if (k + o) % 1.0 < 0.5 else (5.4 * (4 * ((k + o) % 1.0) - 3), 3.6 * math.sin(math.pi * ((k + o) % 1.0 - 0.5) * 2)))
            s = math.sin(2 * TAU * k)
            walk.append(D(d=(0, (0, -1, -1, 0)[i % 4]), t=k, feet=(st(0.0), st(0.5)), head=(2 + 1.4 * s, 1), hood=0.4 + 0.04 * s, sway=-1.0 * s))
        return {
            "idle": [D(t=i / 6.0, d=(0, (0, 0, 0, 1, 1, 1)[i]), head=((0, 0, 1, 1, 1, 0)[i], (0, 0, 0, -1, -1, 0)[i]), hood=(0.6, 0.6, 0.68, 0.76, 0.68, 0.6)[i]) for i in range(6)],
            "walk": walk,
            "hold": [D(t=i / 6.0, head=(-1, 1), hood=0.62 + 0.07 * i, bulge=0.12 + 0.15 * i) for i in range(6)],
            "wind": [D(d=(-1, 0), t=0.1, head=(-4, 2), hood=0.9, bulge=0.72, sway=-3), D(d=(-2, 1), t=0.2, head=(-7, 3), hood=1.0, bulge=0.92, sway=-5, open_=True)],
            "hit": [D(d=(1, 0), t=0.4, head=(7, 4), hood=1.0, open_=True, spit=1, sway=3), D(d=(1, 0), t=0.5, head=(6, 4), hood=0.9, open_=True, spit=2, sway=2), D(t=0.6, head=(3, 2), hood=0.75, sway=1)],
            "rest": [D(t=0.8, head=(1, 0), hood=0.7), D(t=1.0, hood=0.6)],
        }


# =================================================================================================
# WHIP WORM
# =================================================================================================

WHIP_FACE = [
    "   qrst    ",
    " qrrsstt   ",
    "qrrrrsstt  ",
    "q2333444445",
    "12333444455",
    " 1223344444",
    " 1111111111",
    "  1222233W ",
    "   112222  ",
]


class WhipWorm:
    """A ploughman of a worm: a wedge of a skull at one end and at the other a lash as long as the rest of it,
    barbed all the way and hooked. It drives its middle into the floor to swing."""
    n, foot, cell = 28, 26, 112
    flesh, shell, eye = "beast_wine", "bm_slate", "beast_amber"

    LASH, BARBS, N = 38.0, 5, 26      # as long, and barbed as often, in every pose

    def lash(self, f, pts, hook=0.0, glow=0, upto=1.0):
        """Plated along its length, with a barb every so often on the outer side, and a sickle at the end. `pts` give its
        bend alone: it is scaled to its one length. `upto`: how much of it is here, when the game draws the rest."""
        N = self.N
        long = lambda q: [math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(q, q[1:])]
        k = self.LASH / sum(long([bez(pts, i / 60) for i in range(61)]))
        o = pts[0]
        fine = [bez([(o[0] + (x - o[0]) * k, o[1] + (y - o[1]) * k) for x, y in pts], i / 200) for i in range(201)]
        p, went, step = [fine[0]], 0.0, self.LASH / N
        for q, l in zip(fine[1:], long(fine)):
            went += l
            if went >= step * len(p) - 0.01:
                p.append(q)
        p = p[:N] + [fine[-1]]
        rad = [3.2 - 1.7 * (i / N) ** 0.8 for i in range(N + 1)]
        end = round(N * upto)
        # barbs first, so the plates sit over their roots
        for j in range(self.BARBS):
            i = round((0.16 + 0.68 * j / (self.BARBS - 1)) * N)
            if i > end:
                break
            a, b = p[i - 1], p[i + 1]
            l = max(0.1, math.hypot(b[0] - a[0], b[1] - a[1]))
            ux, uy = (b[0] - a[0]) / l, (b[1] - a[1]) / l
            nx, ny = uy, -ux
            L = rad[i] + 4.6 - j * 0.4
            spike(f, (p[i][0] + nx * rad[i] * 0.5, p[i][1] + ny * rad[i] * 0.5), (p[i][0] + nx * L - ux * 2, p[i][1] + ny * L - uy * 2), 3.0)
        e, q = p[-1], p[-3]
        a = math.atan2(e[1] - q[1], e[0] - q[0]) + hook
        t1 = (e[0] + 6 * math.cos(a - 0.35), e[1] + 6 * math.sin(a - 0.35))
        t2 = (e[0] + 10 * math.cos(a + 0.55), e[1] + 10 * math.sin(a + 0.55))
        if end == N:
            curve(f, [e, t1, t2], 4.6)
        for i in range(end - (end == N), -1, -1):
            x, y = p[i]
            ring = i % 3 != 0
            f.ball(x, y, rad[i] * (1.0 if ring else 0.82), rad[i] * (1.0 if ring else 0.82), self.shell if ring else self.flesh, lo=1, hi=5 if ring else 3, rim=ring and i % 2 == 0)
        if glow:
            f.dot(self.eye, 5, (round(e[0]), round(e[1])), (round(e[0]) + 1, round(e[1])))
        return p[end]

    def trunk(self, f, ys, sq=0.0, d=0, low=99):
        """Four humps, a spine on each. `ys`: how high each is off its rest; `low`: the ground it is sunk in, if it is."""
        xs = (0.5, 6, 11.5, 17)
        for i in (0, 1, 2, 3):
            x = xs[i] + (sq if i > 1 else -sq) * (0.8 if i in (0, 3) else 0.3)
            y = 20.5 - ys[i] + d
            r = (3.8, 5.0, 5.6, 5.0)[i]
            f.ball(x, y + 1.6, r * 0.95, r * 0.8, self.flesh, lo=1, hi=3, clip=lambda u, v: v <= low)
            for q in (-1, 1) if low > self.n else ():   # pegs it rows along on
                f.dot(BONE, 3 + (q > 0), (round(x + q * r * 0.45), round(min(26, y + r * 0.8 + 1.4))), (round(x + q * r * 0.45), round(min(26, y + r * 0.8 + 0.6))))
            mass(f, [(x, y - 0.6, r + 0.4, r * 0.86)], self.shell, hide(i + 2), hi=5, bias=0.05, clip=lambda u, v, y=y: v <= min(low, y + 1.6))
            spike(f, (x + 0.4, y - r * 0.7), (x - 2.0, y - r * 0.7 - 4.0), 2.8)

    def skull(self, f, x, y):
        x, y = round(17.5 + x), round(15.5 + y)
        f.g(x, y, WHIP_FACE, self.flesh, BONE, self.eye, "red", self.shell, rim=True)
        f.eye(x + 6, y + 3, "beast_big")

    def crawl(self, k=None, t=0.0, head=(0, 0), d=0):
        """Afloat on its belly: a hump runs from tail to skull as it goes."""
        f = Fig()
        s = math.sin(TAU * t)
        ys = [0.0 if k is None else max(0.0, math.sin(TAU * (k + i * 0.2))) * 3.6 for i in range(4)]
        sq = 0.0 if k is None else math.sin(TAU * k) * 1.4
        # the lash folded over its back like a scorpion's
        self.lash(f, [(1 - sq, 18 - ys[0]), (-13 - s, 9), (-7, -10 + s), (9 + s * 1.2 + sq, -5 + s * 0.6)], 0.25)
        self.trunk(f, ys, sq, d)
        self.skull(f, sq + head[0], d - ys[3] + head[1])
        return f

    def earth(self, f, k=0.0, seed=0):
        for i in range(12):
            a = math.pi * (0.01 + 0.089 * i)
            x, y = 11.5 + 16 * math.cos(a), 23.4 + 3.6 * math.sin(a)
            r = 1.5 + 1.2 * rnd(i, 5, seed)
            mass(f, [(x, y + 0.4 - k * 0.6 * (i % 2), r + 0.8, r)], "leather" if i % 3 else "beast_shell", hide(i), hi=4)

    SUNK = (-2.4, -4.4, -4.4, -1.6)   # its middle is driven in deepest

    def rooted(self, pts, hook=0.0, head=(0, 0), k=0.0, clod=None, glow=0, upto=1.0):
        """The same worm with its belly in the floor and its lash up."""
        f = Fig()
        self.out = self.lash(f, pts, hook, glow, upto)
        self.trunk(f, self.SUNK, low=24)
        self.earth(f, k)
        self.skull(f, head[0], head[1])
        for i in range(4):   # the clods its jaw rests on
            mass(f, [(17 + i * 3.4, 25.6 + (i % 2) * 0.6, 2.2, 1.6)], "leather", hide(i + 20), hi=4)
        if clod is not None:
            for i in range(9):
                a = math.radians(-160 + i * 17)
                l = (9 + 6 * rnd(i, 4)) * (0.6 + 0.6 * clod)
                x, y = round(12 + l * 1.3 * math.cos(a)), round(22 + l * math.sin(a) + clod * clod * 4)
                f.dot("leather", 4 - i % 3, (x, y), (x + 1, y)); f.dot("leather", 2, (x, y + 1))
        return f

    # bends of the lash, from its root in the tail
    REST = [(1, 21), (-10, 7), (-2, -16), (15, -8)]
    BACK = [(1, 21), (-13, 16), (-19, -8), (-9, -18)]
    THROW = [(1, 21), (-9, 4), (12, 2), (32, 4)]
    SLACK = [(1, 21), (-8, 4), (8, -10), (24, 4)]

    def pose(self, a, b, k):
        return [mix(p, q, k) for p, q in zip(a, b)]

    def anims(self):
        C, R = self.crawl, self.rooted
        def sway(i):
            s, c = math.sin(TAU * i / 8.0), math.cos(TAU * i / 8.0)
            p = self.REST
            return [p[0], (p[1][0] + s * 1.2, p[1][1]), (p[2][0] + c * 2.2, p[2][1] + s), (p[3][0] + s * 2.6, p[3][1] + c * 1.4)]
        out = {
            "idle": [C(t=i / 6.0, head=(0, (0, 0, 0, 1, 1, 0)[i])) for i in range(6)],
            "walk": [C(k=i / 8.0, t=i / 8.0) for i in range(8)],
            "s_idle": [R(sway(i), 0.3, (0, (0, 0, 0, 1, 1, 1, 0, 0)[i]), 0.5 * (i % 4 > 1)) for i in range(8)],
            "s_wind": [R(self.pose(self.REST, self.BACK, 0.6), -0.2, (-1, 0), 1), R(self.BACK, -0.4, (-1, 1), 2, glow=1)],
            "s_rest": [R(self.SLACK, 0.5, (0, 1)), R(self.pose(self.SLACK, self.REST, 0.6), 0.4)],
            "s_hit": [R(self.THROW, 0.0, (1, c % 2), 0, (0.3, 0.7, 1.0)[c], upto=0.62) for c in range(3)],
        }
        self.s_tip = self.out   # where the lash leaves the picture: view/extras draws the rest
        return out


# =================================================================================================
# DART WASP
# =================================================================================================

class DartWasp:
    """A bag of acid with a lance on the front, two eyes to steer by and wings for one flight."""
    n, cell = 14, 52
    hide_, sting = "beast_drake", "bm_acid"

    def wing(self, f, x, y, a, L, dark):
        ca, sa = math.cos(a), math.sin(a)
        c = {}
        for v in range(int(y - L - 2), int(y + L + 3)):
            for u in range(int(x - L - 2), int(x + L + 3)):
                p, q = (u - x) * ca + (v - y) * sa, -(u - x) * sa + (v - y) * ca
                k = p / L
                if 0 <= k <= 1 and abs(q) <= 2.5 * math.sin(math.pi * min(1.0, 0.12 + k * 0.86)) ** 0.7:
                    c[u, v] = ("beast_cream", 5 - dark if k > 0.55 and q < 0.4 else 3 - dark if abs(q) < 0.5 or k < 0.2 else 4 - dark)
        f.paint(c)

    def draw(self, flap=0, d=(0, 0), tilt=0.0, swell=0.0, tuck=False, t=0.0):
        g = Fig()
        s = math.sin(TAU * t)
        a = [(-2.15, -1.2), (-2.5, -1.6), (2.95, -2.5)][flap] if not tuck else [(-2.8, -2.35), (-2.95, -2.6), (-2.85, -2.45)][flap]
        self.wing(g, 8.0, 4.6, a[1], 10.0, 1)
        # the sac, ribbed in hide
        r = 4.3 + swell + 0.2 * s
        cx, cy = 1.8 - swell * 0.4, 7.6
        g.ball(cx, cy, r + 0.9, r - 0.4, self.sting, lo=2, hi=5)
        for i, x in enumerate((-2.6, 0.4, 3.4)):
            for j in range(-5, 6):
                q = (round(cx + x - 0.5 + 0.09 * j * j * (0.8 if i else 0.4)), round(cy + j))
                if q in g.px and g.px[q][0] == self.sting:
                    g.dot(self.hide_, 3 if j < 0 else 2 if j < 2 else 1, q)
        spike(g, (cx - r, cy), (cx - r - 4.4, cy + 1.0), 2.6)
        # thorax and head
        mass(g, [(7.6, 6.4, 3.0, 2.8)], self.hide_, hi=5, bias=0.06)
        g.dot(BONE, 4, (6, 4), (8, 3)); g.dot(BONE, 5, (6, 3), (8, 2))
        spike(g, (12, 7.6), (21.5, 8.8), 3.2)
        g.ball(11.2, 6.8, 2.6, 2.5, self.hide_, lo=1, hi=5)
        g.ball(12.0, 6.2, 1.7, 1.7, "beast_amber", lo=3, hi=5)
        for x in (6, 8, 10):   # legs trailing
            k = -2.6 if tuck else -0.8
            g.limb([(x, 9), (x + k, 11.4 if not tuck else 10.4)], self.hide_, 1, 1, rim=False)
        self.wing(g, 7.0, 4.8, a[0], 11.4, 0)
        f = Fig()
        if tilt:
            f.paint(TurnedFig(g.px, (7, 7)).at((7 + d[0], 7 + d[1]), tilt), False)
        else:
            f.px = moved(g, d[0], d[1])
        return f

    def burst(self, k):
        f = Fig()
        R = (7.0, 9.6, 11.4)[k]
        c = {}
        for y in range(-10, 26):
            for x in range(-10, 28):
                dx, dy = x - 9, y - 7
                a, l = math.atan2(dy, dx), math.hypot(dx, dy) / R
                edge = 0.78 + 0.22 * math.sin(a * 8 + k)
                hole = (-1, 0.5, 0.72)[k]
                if hole < l < edge and not (k == 2 and rnd(x // 2, y // 2, 5) < 0.4):
                    c[x, y] = (self.sting, 5 if l < 0.35 else 4 if l < 0.7 * edge else 3 if l < 0.9 * edge else 2)
        f.paint(c)
        for i in range(8):
            a = i * TAU / 8 + 0.3
            r = (7, 11, 14)[k]
            x, y = 9 + r * math.cos(a), 7 + r * math.sin(a)
            spike(f, (x, y), (x + 3.4 * math.cos(a), y + 3.4 * math.sin(a)), 2.0, BONE if i % 2 else self.hide_)
        return f

    def anims(self):
        D = self.draw
        return {
            "idle": [D(flap=(0, 1, 2, 1, 0, 1, 2, 1)[i], d=(0, (0, 0, -1, -1, 0, 0, 1, 1)[i]), t=i / 8.0) for i in range(8)],
            "walk": [D(flap=(0, 1, 2, 1, 0, 1)[i], d=(0, (0, 0, -1, 0, 0, 1)[i]), tilt=10, tuck=True, t=i / 6.0) for i in range(6)],
            "wind": [D(flap=2, d=(-3, -1), swell=0.8, tuck=True), D(flap=1, d=(-4, -1), swell=1.6, tuck=True)],
            "hit": [self.burst(k) for k in range(3)],
        }


class TurnedFig(Tool):
    """A whole figure turned as one thing about `grip`."""
    def __init__(self, px, grip):
        self.px, self.grip, self.eye, self.src = px, grip, (), getattr(px, "fig", None)


# =================================================================================================
# BROOD EGG
# =================================================================================================

class BroodEgg:
    """A leather egg in a clutch of claws. Something turns over in it."""
    n, foot, cell = 16, 14, 48
    rind, yolk = "beast_rust", "bm_yolk"

    def draw(self, t=0.0, lean=0.0, cracks=0, look=0, hop=0, glow=0.0):
        f = Fig()
        s = math.sin(TAU * t)
        cx, cy, rx, ry = 7.5, 6.4 - hop, 6.0 + 0.15 * s, 7.6 + 0.2 * s
        lean_ = lambda y: lean * (cy + ry - y) / (2 * ry)
        for x, tx, h in ((1.5, -2.6, 5), (4, 1, 3)):   # the far claws
            curve(f, [(x + 1, 14), (tx, 12.5), (tx + 0.6, 13.6 - h)], 2.8, "beast_cream")
        c = {}
        for y in range(int(cy - ry - 1), int(cy + ry + 2)):
            for x in range(-4, 21):
                q = (y - cy) / ry
                w = rx * (1.0 + 0.16 * q)   # heavier at the foot
                u = (x - cx - lean_(y)) / w
                if u * u + q * q > 1.0:
                    continue
                z = math.sqrt(max(0.0, 1 - u * u - q * q))
                lit = 0.42 + 0.2 * u - 0.45 * q + 0.24 * z
                ux, uy = (x - cx - lean_(y)), y - cy
                pane = (ux - 0.6) ** 2 / 14.5 + (uy - 0.8) ** 2 / 20.0
                if pane < 1.0:   # thin skin, lit from behind
                    c[x, y] = (self.yolk, max(2, min(5, round(4.2 + glow - pane * 2.0 + 0.3 * s))))
                else:
                    n_ = rnd(x // 2, y // 2, 8)
                    c[x, y] = (self.rind, max(1, min(5, round(1 + lit * 3.4 + (-0.8 if n_ < 0.16 else 0.6 if n_ > 0.86 else 0)))))
        f.paint(c)
        X, Y = round(cx + lean * 0.5), round(cy + 1)
        # the sleeper: a curl of tail and spine
        curl = [(-2, 2), (-3, 1), (-3, 0), (-3, -1), (-2, -2), (-1, -3), (0, -3), (1, -3), (2, -2), (-1, 3), (0, 3), (1, 3), (2, 2), (-2, -1), (-2, 0), (-2, 1), (-1, -2), (0, -2), (1, -2), (-1, 2), (0, 2)]
        f.dot(self.rind, 1, *[(X + i, Y + j) for i, j in curl]); f.dot(self.rind, 2, (X - 3, Y), (X - 2, Y - 1), (X, Y - 3))
        f.dot(self.rind, 1, (X + look, Y), (X + look, Y - 1), (X + 1 + look, Y - 1))
        # veins from the pane over the rind
        for pts in (((3, 2), (2, 1), (2, 0)), ((12, 3), (12, 2), (11, 1)), ((3, 10), (2, 11)), ((12, 10), (13, 11))):
            f.dot(self.rind, 1, *[q for q in ((round(x + lean_(y)), y - hop) for x, y in pts) if q in c])
        if cracks:
            zig = [(7, 0), (8, 1), (7, 2), (6, 3), (7, 4), (8, 4), (9, 5), (10, 5), (11, 6)]
            more = [(5, 4), (4, 5), (4, 6), (3, 7), (12, 7), (12, 8), (11, 9), (6, 5), (5, 11), (6, 12), (7, 11)]
            for i, (x, y) in enumerate(zig[:3 + cracks * 3] + (more if cracks > 2 else more[:4] if cracks > 1 else [])):
                q = (round(x + lean_(y)), y - hop - 1)
                if q not in c:
                    continue
                f.ink(INK, q, (q[0] - 1, q[1]))
                if i % 2 == 0:
                    f.dot(self.yolk, 5, (q[0] + 1, q[1]))
        for x, tx, h, w in ((2, -1.4, 6, 3.4), (7, 6.2, 4.4, 3.2), (12.5, 16.2, 6.4, 3.4)):   # the near claws
            curve(f, [(x, 14.4), (tx, 13.0), (tx + (0.8 if x < 7 else -0.6), 14 - h)], w)
        mass(f, [(4.5, 14.0, 4.4, 1.5), (10.5, 14.0, 4.6, 1.5)], "beast_wine", hide(3), hi=4)
        return f

    def anims(self):
        D = self.draw
        wind = []
        for stage in range(4):   # each stage rocks both ways, harder than the last
            for side in (-1, 1):
                wind.append(D(t=0.2 + 0.1 * side, lean=side * (1.6 + stage * 0.8), cracks=stage, look=side if stage < 3 else 0, hop=int(stage > 1 and side > 0), glow=stage * 0.12))
        return {
            "idle": [D(t=i / 8.0, look=(0, 0, 0, 1, 1, 1, 0, 0)[i]) for i in range(8)],
            "wind": wind,
        }


# =================================================================================================
# PLAGUE GRUB
# =================================================================================================

GRUB_FACE = [
    "  bccd    ",
    " bcdddd   ",
    "bccdd##de ",
    "bcddd#h#de",
    "bccdddddde",
    " bccdddcc#",
    "  1bcbcbc ",
    "  12b2b2  ",
    "   111    ",
]


class PlagueGrub:
    """Soft, pale and bloated, with a mask of bone for a face and a row of chimneys down its back that are never
    quite out."""
    n, foot, cell = 20, 18, 72
    skin_ = "bm_grub"

    def smoke(self, f, x, y, k, big, seed):
        """What comes out of a chimney: a curl, or all of it at once."""
        blobs = []
        n = 5 if big else 2
        for i in range(n):
            q = i / n
            up = (3 + 13 * big * k) * (q + 0.25)
            up = up if big else 1 + 5 * k + 2.4 * i
            blobs.append((x - (2 + 5 * big) * q * k + math.sin(seed + i * 2 + k * 5) * (0.8 + big), y - up, (1.2 if big else 1.5 - 0.8 * k) + (1.0 + 3.4 * big * k) * q, 1.0 + (0.8 + 2.8 * big * k) * q))
        mass(f, blobs, "bm_murk", lambda u, v: 0.8 if rnd(u // 2, v // 2, seed) > 0.8 else 0.0, lo=1, hi=4, bias=0.04)
        if big:
            for i in range(3):
                f.dot("beast_amber", 4, (round(x - 5 * k * rnd(i, seed) + 2), round(y - 4 - 9 * k * rnd(i, seed, 2))))

    def draw(self, k=None, t=0.0, d=(0, 0), rear=0.0, swell=0.0, vent=0.0, head=(0, 0), hot=0):
        f = Fig()
        dx, dy = d
        s = math.sin(TAU * t)
        xs = (-0.5, 3.6, 8.0, 12.2)
        r = (3.0, 4.2, 5.0, 4.4)
        up = [0.0 if k is None else max(0.0, math.sin(TAU * (k + i * 0.18))) * 2.4 for i in range(4)]
        ys = [13.8 - up[i] - (rear * (0.0, 0.3, 1.6, 4.4)[i]) - (0, 1.0, 1.8, 1.0)[i] for i in range(4)]
        bx = [xs[i] + dx - rear * (0, 0, 0.4, 1.2)[i] for i in range(4)]
        tube(f, [(bx[0], ys[0] + dy + 1), (bx[0] - 4, 14.5 + dy), (bx[0] - 7, 12.6 + dy + s)], (2.0, 1.3, 0.6), self.skin_)
        spike(f, (bx[0] - 6.4, 13 + dy + s), (bx[0] - 9.6, 9.4 + dy + s), 2.2)
        # chimneys, tallest over the hump
        for i, (x, h, w) in enumerate(((bx[0] + 0.4, 6.4, 1.7), (bx[1] + 1.2, 8.8, 2.1), (bx[2] + 1.4, 8.4, 2.0))):
            y = ys[i] + dy - r[i] + 1.6
            tx, ty = x - 2.2 - i * 0.2, y - h - swell * 0.4
            self.smoke(f, tx - 0.4, ty - 1.4, vent if vent else (t + i * 0.37) % 1.0, 1 if vent else 0, i + 3)
            tube(f, [(x + 0.4, y + 2.4), (x - 0.6, y - h * 0.45), (tx, ty)], (w * 1.25 + swell * 0.3, w * 0.8, w), "bm_murk", banded(3, 0.0), hi=5)
            f.ball(tx, ty - 0.6, w + 0.9, 1.5, "beast_wine", lo=2, hi=5)
            f.ball(tx, ty - 0.8, w - 0.2, 0.7, "beast_amber" if vent or hot else "beast_fury", lo=2, hi=5 if vent or hot else 3, rim=False)
        for far in (1, 0):   # stub legs, two rows
            for i in range(4):
                x = bx[i] + (1.8 if far else 0) + (0 if k is None else 1.6 * math.cos(TAU * (k + i * 0.18)))
                y = 17.4 - up[i] * 0.8 - (rear * 4 if i == 3 else 0) - far * 0.6
                tube(f, [(bx[i] + (1.6 if far else 0), ys[i] + dy + 2), (x, y)], (1.7, 1.1), self.skin_, None, far)
                f.dot(BONE, 4 - far, (round(x), round(y) + 1), (round(x) + 1, round(y) + 1))
            if far:
                for i in range(4):
                    q = r[i] + swell * (0.3 if i in (0, 3) else 0.9)
                    mass(f, [(bx[i], ys[i] + dy, q + 0.5, q)], self.skin_, hide(i * 3 + 1), hi=5, bias=0.03)
                    f.dot("beast_wine", 2, *[(round(bx[i] + q * 0.3) + j % 2, round(ys[i] + dy + q * 0.2) + j) for j in range(0, 3)])
        for i in range(3):   # sores along its side, lit
            f.dot("beast_amber", 5 if hot or s > 0.3 else 3, (round(bx[i] + 1), round(ys[i] + dy + 1)), (round(bx[i] + 2), round(ys[i] + dy + 1)))
        f.g(round(11 + dx - rear * 1.0 + head[0]), round(7.4 + dy - up[3] - rear * 5.0 + head[1]), GRUB_FACE, self.skin_, BONE, "beast_amber", rim=True)
        return f

    def anims(self):
        D = self.draw
        return {
            "idle": [D(t=i / 6.0, swell=(0, 0.1, 0.3, 0.5, 0.3, 0.1)[i], head=(0, (0, 0, 0, 1, 1, 0)[i])) for i in range(6)],
            "walk": [D(k=i / 8.0, t=i / 8.0) for i in range(8)],
            "wind": [D(t=0.2, d=(-1, 0), swell=1.0, hot=1, head=(0, 1)), D(t=0.3, d=(-2, 0), swell=1.8, rear=0.4, hot=1, head=(-1, 1))],
            "hit": [D(t=0.4, rear=1.0, swell=0.8, vent=0.4, head=(1, -1)), D(t=0.5, rear=0.9, swell=0.2, vent=0.75, head=(1, 0)), D(t=0.6, rear=0.4, vent=1.0)],
            "rest": [D(t=0.8), D(t=0.9)],
        }


# =================================================================================================
# TUNNEL WORM
# =================================================================================================

class TunnelWorm:
    """The road itself: a worm wide enough to march through, set on end in the floor with its mouth to the sky.
    Toothed plates close over the mouth when nobody is going anywhere."""
    n, foot, cell = 34, 32, 112
    flesh, shell, glow = "beast_wine", "bm_slate", "beast_amber"

    def draw(self, t=0.0, gape=0.5, lift=0.0, lean=0.0, hot=0, clod=None, sq=0.0):
        """`gape` opens the ring of plates, `lift` raises the whole of it, `hot` lights the gullet."""
        f = Fig()
        s = math.sin(TAU * t)
        cx, top = 16.5, 5.0 - lift - 0.5 * s
        # the trunk: three hoops of shell, each riding over the next, flesh between
        hoops = ((28.0, 13.2, 6.4), (22.4, 13.0, 6.2), (16.8, 12.6, 6.0))
        for i, (y, rx, ry) in enumerate(hoops):
            y -= lift * (0.3, 0.7, 1.0)[i]
            x = cx + lean * (0.2, 0.6, 1.0)[i]
            f.ball(x, y + 2.6, rx - 1.2 + sq, ry * 0.8, self.flesh, lo=1, hi=3)
            c = mass(f, [(x, y, rx + sq * (1 if i == 1 else 0.4), ry)], self.shell, banded(6, 0.0), org=(round(x) - 1, 0), hi=5, bias=0.02, clip=lambda u, v, y=y, x=x: v <= y + 2.4 + 1.2 * (1 - ((u - x) / 13.0) ** 2))
            low = {}
            for u, v in c:
                low[u] = max(low.get(u, -99), v)
            for u, v in low.items():   # a worn rim, and pegs of bone set in it
                f.dot(self.shell, 5 if (u + i) % 4 else 3, (u, v))
            for j in range(5):
                u = round(x - 9 + j * 4.5)
                if i < 2 and (u, low.get(u, 0)) in c:
                    f.dot(BONE, 5, (u, low[u] - 1)); f.dot(BONE, 3, (u, low[u]), (u + 1, low[u] - 1))
        for sgn in (-1, 1):   # tusks it hauled itself up by
            x = cx + lean * 0.6 + sgn * 12
            curve(f, [(x, 17 - lift), (x + sgn * 7, 20 - lift), (x + sgn * 5.6, 28.6)], 5.0, BONE if sgn > 0 else "beast_cream")
        self.mouth(f, cx + lean, top + 5.6, 12.0, 8.2, gape, hot, t)
        self.earth(f, cx)
        if clod is not None:
            for i in range(12):
                a = math.radians(-172 + i * 15)
                l = (16 + 7 * rnd(i, 4)) * (0.6 + 0.6 * clod)
                x, y = round(cx + l * 1.1 * math.cos(a)), round(28 + l * math.sin(a) + clod * clod * 6)
                f.dot("leather", 4 - i % 3, (x, y), (x + 1, y)); f.dot("leather", 2, (x, y + 1), (x + 1, y + 1))
        return f

    def mouth(self, f, cx, cy, rx, ry, gape, hot, t):
        """Seen from a little above: swollen lips, a gullet lit from far down, and teeth all round leaning in."""
        f.ball(cx, cy, rx + 1.8, ry + 1.8, self.flesh, lo=2, hi=5)
        c = {}
        for y in range(int(cy - ry - 1), int(cy + ry + 2)):
            for x in range(int(cx - rx - 1), int(cx + rx + 2)):
                d = math.hypot((x - cx) / rx, (y - cy) / ry)
                if d > 1.0:
                    continue
                deep = math.hypot((x - cx) / rx, (y - cy - 0.12 * ry) / ry) + 0.03 * math.sin(TAU * t)
                if deep < 0.24 + 0.1 * hot:
                    c[x, y] = (self.glow, 5 if deep < 0.13 + 0.08 * hot else 4)
                elif deep < 0.38 + 0.16 * hot:
                    c[x, y] = (self.glow, 2 if not hot else 3)
                elif 0.58 < deep < 0.68:
                    c[x, y] = (self.flesh, 2 + hot)
                elif deep < 0.86:
                    c[x, y] = (self.flesh, 1 if deep > 0.68 else 0 if not hot else 1)
                else:
                    c[x, y] = (self.flesh, 1 if y > cy else 0)
        f.paint(c)
        N = 13
        for i in sorted(range(N), key=lambda i: math.sin(TAU * (i + 0.5) / N)):
            a = TAU * (i + 0.5) / N
            x, y = cx + (rx + 0.4) * math.cos(a), cy + (ry + 0.3) * math.sin(a)
            q = (0.8 if i % 2 else 0.68) - 0.46 * (1 - gape)
            spike(f, (x, y), (cx + rx * q * math.cos(a), cy + ry * q * math.sin(a) - 1.6 * gape * (math.sin(a) > 0)), 2.8 if i % 2 else 3.6, BONE)

    def earth(self, f, cx):
        for i in range(15):
            a = math.pi * (0.0 + 0.0714 * i)
            x, y = cx + 17.5 * math.cos(a), 28.4 + 4.0 * math.sin(a)
            r = 1.9 + 1.6 * rnd(i, 6)
            mass(f, [(x, y, r + 1.0, r)], "leather" if i % 3 else "beast_shell", hide(i), hi=4)

    def anims(self):
        D = self.draw
        return {
            "idle": [D(t=i / 8.0, gape=0.72 + 0.2 * math.sin(TAU * i / 8.0)) for i in range(8)],
            "wind": [D(t=0.1, gape=0.2, lift=-2, sq=1.0), D(t=0.2, gape=0.05, lift=-3, sq=1.8, hot=1)],
            "hit": [D(t=0.4, gape=1.0, lift=3, hot=1, clod=0.4), D(t=0.5, gape=0.8, lift=1, hot=1, clod=0.8, sq=0.6), D(t=0.6, gape=0.35, lift=-1, hot=1, sq=1.2)],
            "rest": [D(t=0.7, gape=0.55), D(t=0.8, gape=0.7)],
        }


# =================================================================================================
# ICONS
# =================================================================================================

def latch(f):  # a barbed hook driven into the floor
    f.g(1, 1, [
        "....2334......",
        "..23444554....",
        ".234#..4455...",
        "c23#.....45...",
        ".34.......bcd.",
        "c34.......cde.",
        ".234.....cde..",
        "c1234....de...",
        "..1234..e.....",
        "...1234.......",
        ".f..1234..g...",
        "fghi12345hig..",
        "ghhii1234ihhg.",
        ".fgghh12hhggf.",
    ], "bm_slate", "bone", "leather")


def murk(f):  # a round shield with a dark cloud lying over the top of it
    f.g(1, 1, [
        "....234.23....",
        "..234454344...",
        ".12344433445..",
        "1223443h344453",
        "12h33443334443",
        ".1223333443h32",
        "..112212233221",
        "..ab12dd1122..",
        "..abcd##dcb...",
        "...bc#ii#cb...",
        "...abc##cba...",
        "....abccba....",
        ".....abba.....",
        "......ab......",
    ], "bm_murk", "beast_wine", "beast_amber")


def bore(f):  # two mouths of teeth, one road
    f.g(1, 1, [
        ".d.d.d........",
        "d23332d..i....",
        "2hiiih2d.ji...",
        "3ijjji3..iji..",
        "2hiiih2d..i...",
        "d23332d.......",
        ".d.d.d........",
        "........d.d.d.",
        ".......d23332d",
        "...i..d2hiiih2",
        "..iji..3ijjji3",
        "...ij.d2hiiih2",
        "....i..d23332d",
        "........d.d.d.",
    ], "beast_wine", "bone", "beast_amber")


# =================================================================================================
# EFFECTS
# =================================================================================================

SEG = 6   # a lash segment repeats every this many pixels along its heading

GOB = [
    ["  1223  ", " 2344553", "23445554", "12334443", " 112233 ", "   1    "],
    ["   122  ", "1 234553", " 2344555", "12334443", "  12233 ", "  1     "],
    ["1  1233 ", "  234455", "12344555", " 2233443", " 1 1223 ", "        "],
]


def gobs():
    c, m, rows = 27, 13, []
    tools = [Tool(r, ["bm_acid"], (4.5, 2.5)) for r in GOB]
    for deg in fx.DIRS:
        rows.append([fx.lined(q.at((m, m), deg)) for q in tools])
    fx.sheet("shot_beasts_more", c, rows, names=["acid"], dirs=9)


def lash():
    """The Whip Worm's lash while it is out: a length that tiles along its heading, and its hook."""
    c, m, rows = 31, 15, []
    ramps = ["bm_slate", "beast_wine", "bone"]
    fat = [
        ["    h     ", "   hi     ", " b445554bb", "c44555554c", "c34455554c", "b33344443c", " b133333bb", "   111    "],
        ["          ", "          ", " b445554bb", "c44555554c", "c34455554c", "b33344443c", " b133333bb", "   111    "],
        ["          ", "          ", " b445554bb", "c44555554c", "c34455554c", "b33344443c", " b133333bb", "   gh     "],
    ]
    thin = [
        ["   h    ", "  hi    ", "b44554bb", "c445554c", "b33444bc", "  1333  "],
        ["        ", "        ", "b44554bb", "c445554c", "b33444bc", "  1333  "],
        ["        ", "        ", "b44554bb", "c445554c", "b33444bc", "  1gh3  "],
    ]
    for segs, grip in ((fat, (4.5, 4)), (thin, (3.5, 3.5))):
        for deg in fx.DIRS:
            rows.append([Tool(s, ramps, grip).at((m, m), deg) for s in segs])
    tip = Tool([
        "      hiij     ",
        "    hhiiijj    ",
        " 34ghhi  hijj  ",
        "24555hh    ijj ",
        "2344gh      ij ",
        " 122         j ",
    ], ramps, (3, 3.5))
    for deg in fx.DIRS:
        rows.append([fx.lined(tip.at((m, m), deg))] * 3)
    fx.sheet("lash_beasts_more", c, rows, names=["fat", "thin", "tip"], dirs=9, step=SEG)


def maws():
    """The Tunnel Worm's far mouth, flat in the floor: row 0 gapes as it breathes, row 1 breaks through."""
    b = TunnelWorm()
    c = 52
    def one(gape, hot, t, r=1.0, clod=0):
        f = Fig()
        cx, cy = 26, 30
        for i in range(16):
            a = TAU * i / 16
            x, y = cx + 17.0 * r * math.cos(a), cy + 9.6 * r * math.sin(a)
            q = 1.7 + 1.5 * rnd(i, 9)
            if math.sin(a) < 0.1:
                mass(f, [(x, y, (q + 1.0) * r, q * r)], "leather" if i % 3 else "beast_shell", hide(i), hi=4)
        if gape is not None:
            for sgn in (-1, 1):
                curve(f, [(cx + sgn * 11 * r, cy - 1), (cx + sgn * 19 * r, cy - 2), (cx + sgn * 17 * r, cy - 9 * r)], 4.0 * r)
            b.mouth(f, cx, cy, 12.4 * r, 6.8 * r, gape, hot, t)
        for i in range(16):
            a = TAU * i / 16
            x, y = cx + 17.0 * r * math.cos(a), cy + 9.6 * r * math.sin(a)
            q = 1.7 + 1.5 * rnd(i, 9)
            if math.sin(a) >= 0.1:
                mass(f, [(x, y, (q + 1.0) * r, q * r)], "leather" if i % 3 else "beast_shell", hide(i), hi=4)
        for i in range(clod * 5):
            a = math.radians(-170 + 160 * rnd(i, 2, clod))
            l = 10 + 14 * rnd(i, 3, clod)
            x, y = round(cx + l * math.cos(a)), round(cy - 2 + l * math.sin(a))
            f.dot("leather", 4 - i % 3, (x, y), (x + 1, y)); f.dot("leather", 2, (x, y + 1))
        return fx.lined(f.px)
    row = [one(0.75 + 0.2 * math.sin(TAU * i / 6), 0, i / 6.0) for i in range(6)]
    up = [one(None, 0, 0, 0.45, 1), one(None, 0, 0, 0.7, 2), one(0.1, 1, 0.1, 0.6, 3), one(0.3, 1, 0.2, 0.85, 3), one(1.0, 1, 0.3, 1.0, 2), one(0.8, 1, 0.4, 1.0, 1)]
    fx.sheet("maw_beasts", c, [row, up], names=["open", "rise"])


def billows():
    """Rolls of the Plague Grub's cloud: three shapes, thinning out over six frames."""
    c, rows = 40, []
    for v in range(3):
        row = []
        for k in range(6):
            f = Fig()
            R = (5.0, 8.0, 10.0, 10.8, 11.2, 11.2)[k]
            blobs = []
            for i in range(7):
                a = TAU * (i / 7.0 + rnd(i, v, 1) * 0.1) + v
                blobs.append((20 + R * 0.62 * math.cos(a), 20 + R * 0.45 * math.sin(a), R * (0.5 + 0.22 * rnd(i, v, 2)), R * (0.42 + 0.2 * rnd(i, v, 3))))
            torn = lambda x, y, k=k: k < 4 or fx.dither(x, y) > (k - 3) * 0.3
            mass(f, blobs, "bm_murk", lambda x, y: 0.7 if rnd(x // 2, y // 2, v + 4) > 0.82 else 0.0, lo=1, hi=4, bias=-0.04, clip=torn)
            for i in range(3):
                if k < 5:
                    a = TAU * rnd(i, v, 6)
                    f.dot("beast_amber", 3, (round(20 + R * 0.6 * math.cos(a)), round(20 + R * 0.4 * math.sin(a))))
            row.append(f.px)
        rows.append(row)
    fx.sheet("murk_beasts", c, rows, names=["a", "b", "c"])


def shells():
    """What a Brood Egg leaves: the top flies off, the cup stays, and both sink away."""
    c, row = 48, []
    e = BroodEgg()
    whole = e.draw(cracks=3, glow=1.0).px
    zig = lambda x: 5 + (0, 1, 2, 1, 0, -1, 0, 1)[x % 8]
    for k in range(6):
        px = {}
        for (x, y), q in whole.items():
            X, Y = x + 16, y + 16
            if y <= zig(x) and y < 11 and 0 <= x <= 15:
                if k < 4:
                    px[X + 3 + k * 3, Y - 7 - (3, 6, 6, 3)[k]] = q
            elif k < 4 or fx.dither(X, Y) > (k - 3) * 0.33:
                px[X, Y] = (q[0], min(5, q[1] + (1 if k == 0 else 0))) if isinstance(q, tuple) else q
        for i in range(9 - k):
            a = math.radians(-160 + 140 * rnd(i, 4))
            l = 6 + k * 4 * (0.6 + 0.6 * rnd(i, 7))
            x, y = round(24 + l * math.cos(a)), round(22 + l * math.sin(a) + k * k * 0.6)
            px[x, y] = ("bm_yolk", 4); px[x + 1, y] = ("bm_yolk", 5 if k < 3 else 3)
        row.append(fx.lined(px) if k < 4 else px)
    fx.sheet("shell_beasts", c, [row], names=["shell"])


def build_fx():
    gobs()
    lash()
    maws()
    billows()
    shells()


def build():
    PACK.dress = core.BEAST_DRESS
    whip = WhipWorm()
    lashes = whip.anims()
    PACK.add("whip_worm", whip.n, whip.cell, lashes, (26, 19), s_tip=whip.s_tip)
    for kind, b, tip, more in (("longneck", Longneck(), (26, -3), {}), ("dart_wasp", DartWasp(), (20, 8), {}),
                               ("brood_egg", BroodEgg(), (8, 2), {}), ("plague_grub", PlagueGrub(), (6, 0), {}), ("tunnel_worm", TunnelWorm(), (16, 8), {})):
        PACK.add(kind, b.n, b.cell, b.anims(), tip, **more)
    icon("icon_latch", latch)
    icon("icon_murk", murk)
    icon("icon_bore", bore)
