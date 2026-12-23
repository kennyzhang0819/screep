"""The Beasts pack's second batch of heroes. See docs/rich-style.md."""
import math
import core, fx
from core import Fig, Tool, PACK, INK, rnd
from icons import icon
from beasts import mass, tube, spike, curve, along, ik, poly, line, hide, banded, scaly, furry, skin, sac, BONE

TAU = 2 * math.pi
core.RAMPS.update({
    "bh_hide":  ["#260f14", "#5a2220", "#8f3b28", "#c25c34", "#e88d52", "#ffc98c"],
    "bh_dark":  ["#1a0f16", "#3a2228", "#5d3a3a", "#85574d", "#b38066", "#e0b892"],
    "bh_shell": ["#18151b", "#38333b", "#5d5760", "#8a838a", "#bcb4b2", "#ece4d8"],
    "bh_gut":   ["#5a1408", "#a8380c", "#ec7a18", "#ffb236", "#ffe27a", "#fffbdc"],
    "bh_blood": ["#3c0a12", "#8c1a22", "#d63c30", "#ff7a50", "#ffb990", "#fff0dc"],
    "bh_acid":  ["#4a3006", "#946408", "#dca016", "#fad43c", "#fff09c", "#fffff0"],
    "bh_pale":  ["#4a2a34", "#8d5a5c", "#c98f7e", "#eec3a2", "#ffe6c8", "#ffffff"],
    "bh_ghost": ["#2c1a30", "#5c3a50", "#95667a", "#cfa0a4", "#f3d6cc", "#ffffff"],
    "bh_sack":  ["#2a1a16", "#523628", "#80593c", "#ab8054", "#d3ac78", "#f3dcaa"],
    "bh_scrap": ["#3a0e16", "#7c2028", "#b83c38", "#e4694c", "#ffa27a", "#ffdcb8"],
    "bh_brass": ["#3c1f0c", "#7c4a14", "#bd8020", "#eebb40", "#ffe68a", "#fffbdc"],
})


# =================================================================================================
# DEVOURER
# =================================================================================================

DEV_SKULL = [
    "      pqst           ",
    "   pqrrsst44         ",
    "  pqrrsst3444455     ",
    " pqrrss23334444455   ",
    " qrrs2330hi333hi4455 ",
    "pqr1122330gh3330g4455",
    " q112222333333333445#",
    "  1112222333334444##5",
    "  1122b23bc3cc34cc4c4",
    "   1bc.1bc.bcd.bcd.de",
    "    c   c   cd  cd  e",
    "                    e",
]
DEV_JAW = [
    "        e      e    e",
    "   d   de  de  de  de",
    " 1cd2.ccd3ccd3ccd4cd4",
    "122333333334444444445",
    " 11222333333333444444",
    "   1112222333333334  ",
    "      1111222222     ",
]


class Devourer:
    """A two-legged gullet: a jaw it can hardly carry, and behind it a rib cage with whatever it ate still
    alight inside. What it eats changes it; the forms below are that."""
    n, foot, cell = 28, 26, 92
    hide_, limb, shell, gut, eye, mane = "bh_hide", "bh_hide", "bh_shell", "bh_gut", "beast_amber", BONE
    swell, legs_w = 0.0, 1.0
    spines = ((3.5, 9.4, -2.5, 3.5, 4.2), (8.2, 7.0, 3.6, -0.6, 4.8), (13.0, 5.4, 9.6, -2.6, 4.4))

    # what a form adds: under everything, on the back, over all
    def behind(self, f, o, t): pass
    def back(self, f, o, t): pass
    def front(self, f, o, t, J): pass
    def crown(self, f, h, t, deg): pass

    def leg(self, f, hip, foot, dark):
        fx_, up = foot
        fy = self.foot - up - dark
        w = self.legs_w
        an = (fx_ - 1.6 - up * 0.3, fy - 4.2 + up * 0.2)
        kn = ik(hip, an, 6.0, 5.2, 1)
        tube(f, [an, (fx_ + 0.4, fy - 1)], (1.7 * w, 1.5 * w), self.limb, None, dark)
        tube(f, [hip, kn, an], (3.9 * w, 2.8 * w, 1.6 * w), self.limb, hide(4) if not dark else None, dark, org=(round(hip[0]), round(hip[1])))
        x, y = round(fx_), round(fy)
        f.paint({(x + i, y): (self.limb, max(1, (2, 3, 3, 4, 4)[i + 1] - dark)) for i in range(-1, 4)} | {(x + i, y - 1): (self.limb, max(1, 3 - dark)) for i in range(0, 3)})
        for i in (0, 2, 4):
            f.dot(BONE, 5 - 2 * dark, (x + i, y))
        if not dark:
            f.dot(BONE, 4, (x + 5, y))

    def arm(self, f, sh, hand, dark):
        el = ik(sh, hand, 3.4, 3.2, -1)
        tube(f, [sh, el, hand], (1.7, 1.3, 1.0), self.limb, None, dark)
        for a in (-0.3, 0.7):
            spike(f, hand, (hand[0] + 3.2 * math.cos(a), hand[1] + 3.2 * math.sin(a)), 1.7, hi=5 - dark)

    def head(self, f, h, deg, gape):
        """h is the hinge of the jaws; `gape` in degrees."""
        up, dn = -gape * 0.55 + deg, gape * 0.6 + deg
        L = 18.0
        if gape > 6:
            a, b = math.radians(up), math.radians(dn)
            pts = [(h[0], h[1] - 1), (h[0] + L * math.cos(a), h[1] + L * math.sin(a)), (h[0] + (L - 1.5) * math.cos(b), h[1] + 1 + (L - 1.5) * math.sin(b)), (h[0], h[1] + 2)]
            m = (a + b) / 2
            deep = lambda x, y: math.hypot(x - h[0], y - h[1])
            f.paint(poly(pts, lambda x, y: (self.gut, 5) if deep(x, y) < 3.6 else (self.gut, 3) if deep(x, y) < 6 else ("red", 1) if deep(x, y) < 10 + 2.5 * abs(math.atan2(y - h[1], x - h[0]) - m) / max(0.05, (b - a) / 2) else None))
            w = m + 0.18
            tube(f, [(h[0] + 5 * math.cos(m), h[1] + 1 + 5 * math.sin(m)), (h[0] + 11 * math.cos(w), h[1] + 1 + 11 * math.sin(w)), (h[0] + 16 * math.cos(m - 0.1), h[1] + 1 + 16 * math.sin(m - 0.1))], (1.6, 1.4, 0.8), "red", rim=False)
        jaw = Tool(DEV_JAW, [self.hide_, BONE], (2, 3))
        top = Tool(DEV_SKULL, [self.hide_, BONE, self.eye, "red", self.shell], (3, 8))
        f.paint(jaw.at((round(h[0]), round(h[1]) + 1), dn))
        f.paint(top.at((round(h[0]), round(h[1])), up))
        # tusks from the lower jaw, up past the snout
        spike(f, on_head((h[0], h[1] + 1), dn, 14.5, 3), on_head((h[0], h[1] + 1), dn, 19.5, -7), 2.8)
        self.crown(f, h, 0, up)

    def ribs(self, f, x, y, r, t):
        """The gullet: a lit bag behind bone."""
        s = 0.35 * math.sin(TAU * t)
        rx, ry = r + s + self.swell, r * 0.96 + s + self.swell * 0.8
        f.ball(x, y, rx + 0.9, ry + 0.9, self.hide_, lo=1, hi=2)
        f.ball(x, y, rx - 0.2, ry - 0.2, self.gut, lo=1, hi=4, rim=False)
        f.ball(x + 0.6, y + 0.4, rx * 0.55, ry * 0.5, self.gut, lo=3, hi=5, rim=False)
        self.meal(f, x, y, t)
        for k in (-0.66, 0.0, 0.66):
            h = ry * math.sqrt(1 - k * k) + 0.8
            for j in range(int(2 * h) + 1):
                q = (round(x + k * rx - 0.9 + 1.7 * math.sin(math.pi * j / (2 * h))), round(y - h + j))
                f.dot("bh_dark", 1 if j > 2 else 3, q)
        for i in range(-round(rx) + 1, round(rx)):
            f.dot("bh_brass", 4 if i < 1 else 3, (round(x + i), round(y - ry * 0.86)))

    def meal(self, f, x, y, t): pass
    def paunch(self, f, o, t): pass

    def draw(self, d=(0, 0), feet=((6, 0), (14, 0)), deg=0, head=(0, 0), gape=0.0, t=0.0, tail=0.0, arms=(0, 0)):
        f = Fig()
        dx, dy = d
        s = math.sin(TAU * t)
        o = (dx, dy)
        self.behind(f, o, t)
        self.leg(f, (12 + dx, 16.5 + dy), feet[1], 1)
        self.arm(f, (19.5 + dx, 15 + dy), (23 + dx + arms[0], 19 + dy + arms[1]), 1)
        # tail, banded, with a bone cleaver at the end of it
        e = (-9 + dx, 10.5 + dy + s * 1.2 + tail)
        tube(f, [(5 + dx, 13.5 + dy), (-1 + dx, 15.2 + dy), (-5.5 + dx, 14 + dy + s * 0.6 + tail * 0.5), e], (4.2, 3.0, 2.0, 1.2), self.hide_, banded(3, 0.0), org=(round(dx), 0))
        spike(f, (e[0] + 1, e[1] + 1), (e[0] - 4, e[1] - 4.5), 3.2); spike(f, (e[0] + 1, e[1]), (e[0] - 5.5, e[1] + 1), 2.6)
        # trunk
        mass(f, [(8 + dx, 13 + dy, 6.4, 5.8), (14 + dx, 10.6 + dy, 6.6, 5.6), (18.5 + dx, 9 + dy, 4.4, 4.4)], self.hide_, hide(3), org=(round(dx), round(dy)))
        self.ribs(f, 14.2 + dx, 15.4 + dy, 5.0, t)
        # shell down the spine
        for x, y, tx, ty, w in self.spines:
            spike(f, (x + dx, y + dy + 1), (tx + dx, ty + dy), w)
        mass(f, [(4.2 + dx, 10 + dy, 4.2, 3.2), (9.6 + dx, 7.6 + dy, 4.6, 3.4), (15 + dx, 6.2 + dy, 4.6, 3.2)], self.shell, banded(5, 0.3), hi=5, org=(round(dx) + 1, 0), bias=0.05)
        self.back(f, o, t)
        self.leg(f, (6 + dx, 17 + dy), feet[0], 0)
        self.paunch(f, o, t)
        h = (17.5 + dx + head[0], 8.5 + dy + head[1])
        # an iron collar, bolted on by somebody who is no longer about
        c = (16.5 + dx, 8.5 + dy)
        for j in range(-5, 7):
            w = round(1.6 * math.cos(j / 5.0))
            f.dot("bh_brass", 4 if j < -1 else 3 if j < 3 else 2, (round(c[0] + w), round(c[1] + j)), (round(c[0] + w - 1), round(c[1] + j)))
        self.head(f, h, deg, gape)
        self.arm(f, (18.5 + dx, 16 + dy), (23.5 + dx + arms[0], 20 + dy + arms[1]), 0)
        self.front(f, o, t, h)
        return f

    fly = False

    def anims(self):
        D = self.draw
        st = ((6, 0), (14, 0))

        def step(k):
            out = []
            for base, ph in ((7.5, 0.0), (12.5, 0.5)):
                q = (k + ph) % 1.0
                out.append((base + 5.0 * (1 - 2 * q / 0.55), 0) if q < 0.55 else (base + 5.0 * (2 * (q - 0.55) / 0.45 - 1), 3.4 * math.sin(math.pi * (q - 0.55) / 0.45)))
            return tuple(out)
        A = {
            "idle": [D(d=(0, (0, 0, 1, 1)[i]), head=(0, (0, 0, 0, 1)[i]), gape=(3, 3, 6, 6)[i], t=i / 4.0, feet=st) for i in range(4)],
            "walk": [D(d=(0, (0, -1, -1, 0, 0, -1, -1, 0)[i]), feet=step(i / 8.0), head=((0, 1, 1, 0, 0, 1, 1, 0)[i], (0, 0, 1, 1, 0, 0, 1, 1)[i]), gape=4, t=i / 8.0, tail=1.5 * math.sin(TAU * i / 8.0)) for i in range(8)],
            "wind": [D(d=(-2, 1), head=(-1, 0), gape=22, deg=-6, t=0.1, tail=-1.5, feet=st, arms=(1, -1)),
                     D(d=(-4, 2), head=(-2, -1), gape=52, deg=-14, t=0.2, tail=-3, feet=st, arms=(2, -3))],
            "hit": [D(d=(3, -1), head=(2, 0), gape=58, deg=-4, t=0.4, tail=2, feet=((6, 0), (18, 2)), arms=(3, -3)),
                    D(d=(6, 1), head=(4, 1), gape=0, deg=10, t=0.6, tail=3, feet=((7, 0), (20, 0)), arms=(2, -1)),
                    D(d=(6, 2), head=(3, 2), gape=8, deg=14, t=0.8, tail=1, feet=((7, 0), (20, 0)), arms=(1, 0))],
            "rest": [D(d=(3, 1), head=(1, 1), gape=16, deg=4, t=0.9, feet=((6, 0), (17, 0))), D(d=(1, 0), gape=8, t=1.0, feet=((6, 0), (15, 0)))],
        }
        return A


def on_head(h, deg, x, y):
    """A point of the skull, counted from the hinge of the jaws, with the head turned `deg`."""
    a = math.radians(deg)
    return (h[0] + x * math.cos(a) - y * math.sin(a), h[1] + x * math.sin(a) + y * math.cos(a))


class Fleshed(Devourer):
    """On a plain zombie: raw new meat closing over every seam."""
    gut = "bh_blood"

    def back(self, f, o, t):
        for i, (x, y, r) in enumerate(((3.5, 9.5, 2.7), (8.5, 6.8, 3.3), (13.5, 5.6, 2.7), (6.5, 11.6, 2.0), (11.5, 9.6, 2.1))):
            q = r + 0.4 * math.sin(TAU * (t + i * 0.3))
            f.ball(x + o[0], y + o[1], q, q * 0.9, "bh_blood", lo=1, hi=4)
            f.dot("bh_blood", 5, (round(x + o[0]), round(y + o[1] - 1)))


class Fleet(Devourer):
    """On a runner: stripped to the sinew, blades of hide swept back off it."""
    hide_, limb, gut, legs_w = "beast_ember", "beast_ember", "beast_fury", 0.8
    spines = ()

    def back(self, f, o, t):
        s = math.sin(TAU * t)
        for x, y, L, w in ((14, 6, 15, 4.4), (9.5, 7.5, 14, 4.0), (5, 10, 11, 3.4)):
            spike(f, (x + o[0], y + o[1]), (x + o[0] - L, y + o[1] - 6 - s), w, "beast_fury")

    def front(self, f, o, t, h):
        for x, y in ((3.4, 20.5), (2.4, 17)):
            spike(f, (x + o[0], y + o[1]), (x + o[0] - 6, y + o[1] - 3), 2.8, "beast_fury")


class Plated(Devourer):
    """On a brute: shell from the snout to the tail."""
    hide_, limb, gut = "bh_shell", "bh_hide", "bh_pale"
    spines = ()

    def back(self, f, o, t):
        for x, y, rx, ry in ((2.5, 10.5, 5.6, 4.6), (8, 7, 6.2, 5.2), (14, 4.8, 6.2, 5.0)):
            low = y + ry * 0.55
            cells = mass(f, [(x + o[0], y + o[1], rx, ry)], "bh_shell", hide(int(x)), hi=5, bias=0.1, clip=lambda u, v, q=low: v <= q + o[1])
            for u in range(int(x - rx), int(x + rx) + 1):
                if (u + round(o[0]), int(low) + round(o[1])) in cells:
                    f.dot("bh_brass", 3 if u % 3 else 5, (u + round(o[0]), int(low) + round(o[1])))
            spike(f, (x + o[0], y - ry + 1.5 + o[1]), (x + o[0] - 3, y - ry - 3.5 + o[1]), 3.6, "bh_shell")

    def front(self, f, o, t, h):
        # a greave over the near thigh
        mass(f, [(6 + o[0], 15.5 + o[1], 4.8, 4.2)], "bh_shell", hide(9), hi=5, bias=0.08, clip=lambda u, v: v <= 17.5 + o[1])

    def crown(self, f, h, t, deg):
        spike(f, on_head(h, deg, 12, -5), on_head(h, deg, 17, -12), 4.2, "bh_shell")
        spike(f, on_head(h, deg, 5, -7), on_head(h, deg, 6.5, -13), 3.8, "bh_shell")


HOOK = [
    "  34 ",
    " 2  4",
    " 3   ",
    "  3  ",
    "   3 ",
    "4  3 ",
    "33 3 ",
    " 232 ",
]


class Hooked(Devourer):
    """On a slinger: butcher's hooks on chains, one of them through its own lip."""
    gut, spines = "bone", ()

    def chain(self, f, a, b, n):
        for i in range(n):
            k = i / max(1.0, n - 1.0)
            f.dot("steel" if i % 2 else "iron", 4 if i % 2 else 2, (round(a[0] + (b[0] - a[0]) * k), round(a[1] + (b[1] - a[1]) * k)))

    def back(self, f, o, t):
        s = math.sin(TAU * t)
        # a rail over the back, hooks hanging off it and standing up from it
        for x, y, L in ((2, 6.5, -1), (8, 3, 0), (14, 1, 1)):
            f.limb([(x + o[0], y + 4 + o[1]), (x + o[0] - 1, y - 3 + o[1])], "iron", 2)
            f.g(round(x + o[0] - 5), round(y + o[1] - 10), HOOK, "steel", rim=True)
        for x, y in ((1, 12), (5, 11)):
            a = (x + o[0], y + o[1])
            b = (x + o[0] + s - 1, y + 6 + o[1])
            self.chain(f, a, b, 6)
            f.g(round(b[0]) - 3, round(b[1]), HOOK[1:], "steel", rim=True)

    def crown(self, f, h, t, deg):
        a = on_head(h, deg, 17, -1)
        self.chain(f, a, (a[0] + 1, a[1] + 6), 6)
        f.g(round(a[0] + 1) - 3, round(a[1] + 6), HOOK, "steel", rim=True)


class Spitting(Devourer):
    """On a spitter: a crop full of acid under the jaw, and vents along the back to let the heat out."""
    gut = "bh_acid"
    spines = ()

    def back(self, f, o, t):
        for i, (x, y) in enumerate(((2, 8.5), (7, 5), (13, 3))):
            f.limb([(x + 2 + o[0], y + 4 + o[1]), (x + o[0], y - 2 + o[1])], "bh_shell", 4)
            f.ball(x + o[0], y - 2 + o[1], 2.6, 1.9, "bh_shell", lo=2, hi=5)
            f.ball(x + o[0], y - 2.4 + o[1], 1.6, 1.0, "bh_acid", lo=4, hi=5, rim=False)
            u = (t + i * 0.33) % 1.0
            f.dot("bh_acid", 4, (round(x + o[0] - u * 2), round(y - 5 - 4 * u + o[1])))

    def front(self, f, o, t, h):
        s = 0.5 * math.sin(TAU * t)
        x, y = h[0] + 5.5, h[1] + 8.5
        f.ball(x, y, 5.4 + s, 4.4 + s, "bh_acid", lo=1, hi=5)
        f.dot("bh_acid", 5, (round(x - 1), round(y - 2)), (round(x), round(y - 2)))
        for i, q in ((-2, 2), (2, 3)):
            f.dot("bh_acid", 2, (round(x + i), round(y + q - 1)), (round(x + i + 1), round(y + q - 1)))
        u = (t * 2) % 1.0
        f.dot("bh_acid", 4, (round(h[0] + 17), round(h[1] + 3 + 5 * u)), (round(h[0] + 17), round(h[1] + 4 + 5 * u)))


class Bloated(Devourer):
    """On a bloater: a drum of a belly that will not wait much longer."""
    hide_, limb, gut, swell, spines = "bh_pale", "bh_hide", "beast_fury", 3.4, ()

    def ribs(self, f, x, y, r, t): pass

    def paunch(self, f, o, t):
        super().ribs(f, 10.5 + o[0], 14.2 + o[1], 5.6, t)

    def back(self, f, o, t):
        for i, (x, y, r) in enumerate(((2.5, 7, 2.4), (8.5, 3, 3.0), (15, 2.4, 2.2), (0.5, 12, 1.8))):
            q = r + 0.6 * math.sin(TAU * (t + i * 0.25))
            f.ball(x + o[0], y + o[1], q, q, "beast_fury", lo=2, hi=5)

    def leg(self, f, hip, foot, dark):
        super().leg(f, (hip[0] - (0 if dark else 2), hip[1] + 1.5), foot, dark)


class Seeing(Devourer):
    """On a seer: one eye too many, and the size of a plate."""
    gut, spines = "beast_cream", ()

    def eyeball(self, f, x, y, r, look=1.0):
        f.ball(x, y, r + 1.1, r + 1.1, self.hide_, lo=0, hi=2)
        f.ball(x, y, r, r, "beast_cream", lo=2, hi=5, rim=False)
        f.ball(x + look, y, r * 0.62, r * 0.62, "beast_fury", lo=1, hi=4, rim=False)
        X, Y = round(x + look), round(y)
        if r > 3:
            f.ink(INK, *[(X, Y + j) for j in range(-2, 3)], *[(X + 1, Y + j) for j in range(-1, 2)])
            f.ink(core.WHITE, (X - 2, Y - 2), (X - 1, Y - 2), (X - 2, Y - 1))
        else:
            f.ink(INK, (X, Y))

    def back(self, f, o, t):
        for i, (x, y, r) in enumerate(((3, 8.5, 2.3), (9, 5.4, 2.7), (14.5, 4.4, 2.1))):
            self.eyeball(f, x + o[0], y + o[1], r, 0.8 if math.sin(TAU * t + i) > 0 else -0.6)

    def crown(self, f, h, t, deg):
        c = on_head(h, deg, 8, -7)
        for u in (-1.0, -0.35, 0.3, 0.95):
            spike(f, (c[0] + 5.6 * u, c[1] - 3.5 * math.cos(u)), (c[0] + 9.5 * u, c[1] - 9.5 * math.cos(u * 0.8)), 2.4, "bh_dark")
        self.eyeball(f, c[0], c[1], 5.0, 1.0)


class Winged(Devourer):
    """On a ghoul: wings, wet still. It flies as badly as you would think and nobody laughs."""
    gut, fly, spines, legs_w = "beast_fury", True, (), 0.8

    def wing(self, f, o, t, far):
        a = math.sin(TAU * t)
        lift = 34 + 34 * a
        skin(f, (11 + o[0] + (3 if far else 0), 7 + o[1] - (1 if far else 0)), lift, 0.95, 27 if not far else 24, "beast_wine", "bh_dark", (4 + o[0], 11 + o[1]), 1 if far else 0, lean=(-24 if far else 6), torn=3)

    def behind(self, f, o, t):
        self.wing(f, o, t, True)

    def back(self, f, o, t):
        self.wing(f, o, t, False)

    def anims(self):
        # Always on the wing: the beat goes on through everything, the legs hang.
        D = self.draw
        hang = lambda s=0: ((3 - s, 1), (11 - s, 2))
        rise = lambda k: -round(1.6 * math.sin(TAU * k - 0.6))
        A = {
            "idle": [D(d=(0, rise(i / 8.0)), t=i / 8.0, feet=hang(), gape=5) for i in range(8)],
            "walk": [D(d=(1, rise(i / 8.0)), t=i / 8.0, feet=hang(3), gape=5, head=(1, 1)) for i in range(8)],
            "wind": [D(d=(-2, -2), t=0.15, feet=hang(), gape=24, head=(-1, 0), deg=-6), D(d=(-4, -4), t=0.25, feet=hang(-2), gape=54, head=(-2, -1), deg=-10)],
            "hit": [D(d=(3, 0), t=0.5, feet=hang(-4), gape=56, head=(2, 0), arms=(3, -3)), D(d=(6, 3), t=0.7, feet=hang(-3), gape=0, head=(4, 1), deg=10), D(d=(6, 3), t=0.8, feet=hang(-1), gape=8, head=(3, 1), deg=12)],
            "rest": [D(d=(3, 1), t=0.9, feet=hang(), gape=14), D(d=(1, 0), t=1.0, feet=hang(), gape=8)],
        }
        return A


class Calling(Devourer):
    """On a gravecaller: a dead tree of antlers with candles on it, and a string of skulls."""
    hide_, limb, gut, eye, spines = "bh_dark", "bh_dark", "bh_ghost", "bh_ghost", ()

    def crown(self, f, h, t, deg):
        P = lambda x, y: on_head(h, deg, x, y)
        for a, b, c, w in (((4, -7), (2, -14), (-5, -17), 2.8), ((3.4, -11), (6, -15), (5, -19), 2.0), ((9, -8), (12, -14), (18, -15), 2.8), ((11.4, -12), (11, -17), (13, -20), 2.0)):
            curve(f, [P(*a), P(*b), P(*c)], w)
        g = 5 if math.sin(TAU * t) > 0 else 4
        for x, y in ((-5, -18), (5, -20), (18, -16), (13, -21)):
            q = P(x, y)
            X, Y = round(q[0]), round(q[1])
            f.dot("bh_gut", g, (X, Y), (X, Y - 1)); f.dot("bh_gut", 3, (X - 1, Y), (X + 1, Y)); f.dot("bh_gut", 5, (X, Y - 2 - (g == 5)))

    def back(self, f, o, t):
        for i, (x, y) in enumerate(((1, 8), (6, 5), (11.5, 3.4))):
            f.g(round(x + o[0]), round(y + o[1] + (math.sin(TAU * (t + i * 0.3)) > 0.5)), [" 344 ", "34445", "3#4#4", " 3443", " 3 3 "], "bone", rim=True)


class Hulking(Devourer):
    """On a hulk: all fist."""
    hide_, limb, legs_w = "bh_dark", "bh_dark", 1.25
    spines = ((3.5, 9.4, -4, 1, 5.4), (8.2, 7.0, 2, -5, 6.2), (13.0, 5.4, 9, -6.5, 5.8))

    def arm(self, f, sh, hand, dark):
        sh = (sh[0] - 1, sh[1] - 2)
        hand = (hand[0] + (3 if dark else 0), hand[1] + 2.5)
        el = ik(sh, hand, 6.0, 5.4, 1 if hand[1] < sh[1] else -1)
        tube(f, [sh, el, hand], (3.4, 3.2, 3.6), self.limb, None, dark)
        f.ball(hand[0] + 1, hand[1] + 0.5, 4.6, 4.2, "bh_shell", lo=1, hi=5 - dark)
        for i in range(4):
            f.dot(BONE, 5 - dark, (round(hand[0] - 1.5 + i * 2), round(hand[1] + 2)))


FORMS = {"devourer": Devourer, "devourer_basic": Fleshed, "devourer_runner": Fleet, "devourer_brute": Plated, "devourer_slinger": Hooked, "devourer_spitter": Spitting,
         "devourer_bloater": Bloated, "devourer_seer": Seeing, "devourer_ghoul": Winged, "devourer_caller": Calling, "devourer_hulk": Hulking}


# =================================================================================================
# FLESH TAILOR
# =================================================================================================

TAILOR_HEAD = [
    "    l  n  l    ",
    "   lpnppnqn    ",
    "    pqrrrs     ",
    "   11233344    ",
    "  1233444cc    ",
    " 12333bccccd   ",
    " 1233b#ggg#d   ",
    " 1223bghijgcd  ",
    " 1122bghjjgccdd",
    " 11223b#ggg#ccccdde",
    "  11222bbbccc bbccd",
    "   1112222bb     ",
]


class Tailor:
    """Small, stooped and very pleased with its work: a pincushion for a hat, one great lens of an eye, and
    two more arms than it was born with, each a needle as long as itself."""
    n, foot, cell = 20, 18, 76

    def step(self, f, x, up, dark):
        y = round(self.foot - up - dark)
        x = round(x)
        f.limb([(x + 0.5, 14 - dark), (x + 0.4, y - 1)], "bh_dark", 2, dark)
        f.dot("bh_dark", 3 - dark, (x, y), (x + 1, y)); f.dot(BONE, 5 - dark, (x + 2, y)); f.dot("bh_dark", 4 - dark, (x + 1, y - 1))

    def needle(self, f, sh, el, hand, a, dark, thread=None):
        """A spider's arm with a needle for a hand, its eye threaded."""
        tube(f, [sh, el, hand], (1.3, 1.0, 0.8), "bh_dark", None, dark)
        f.ball(el[0], el[1], 1.4, 1.4, "bh_shell", lo=2, hi=5 - dark)
        ca, sa = math.cos(a), math.sin(a)
        back = (hand[0] - 3.4 * ca, hand[1] - 3.4 * sa)
        tip = (hand[0] + 8.4 * ca, hand[1] + 8.4 * sa)
        if thread:
            pts = [(back[0] + (thread[0] - back[0]) * k / 8.0, back[1] + (thread[1] - back[1]) * k / 8.0 + 2.6 * math.sin(math.pi * k / 8.0)) for k in range(9)]
            for u, w in zip(pts, pts[1:]):
                f.dot("bh_blood", 3, *line(u, w))
        spike(f, back, tip, 2.0, BONE, hi=5 - dark)
        f.dot("bh_shell", 0, (round(back[0] + ca), round(back[1] + sa)))

    def draw(self, d=(0, 0), feet=((7, 0), (11, 0)), near=((5, -3), (13, -4), 0.5), far=((9, -5), (17, -3), 0.7), work=0.0, head=(0, 0), t=0.0, hold=True, over=False):
        """near, far: elbow and hand of the needle arms, and the way the needle points."""
        f = Fig()
        dx, dy = d
        s = math.sin(TAU * t)
        o = lambda q: (q[0] + dx, q[1] + dy)
        spool = o((2.5, 8.5))
        self.needle(f, o((8, 8)), o(far[0]), o(far[1]), far[2], 1)
        if not over:
            self.needle(f, o((6.5, 9)), o(near[0]), o(near[1]), near[2], 0, spool)
        self.step(f, feet[1][0], feet[1][1], 1)
        # the spool it all comes off
        f.ball(spool[0], spool[1], 3.2, 3.4, "bh_blood", lambda x, y: -1.0 if (y - round(dy)) % 2 else 0.0, lo=1, hi=5)
        for j in (-4, 4):
            f.box(round(spool[0]) - 2, round(spool[1]) + j, round(spool[0]) + 2, round(spool[1]) + j, "wood", 3, 4)
        self.step(f, feet[0][0], feet[0][1], 0)
        # a smock cut out of whoever was there
        mass(f, [(8.4 + dx, 9.4 + dy, 4.0, 3.8), (8.6 + dx, 13.0 + dy, 4.8, 3.9)], "bh_sack", hide(6), org=(round(dx), round(dy)), clip=lambda x, y: y < 16 + dy)
        X, Y = round(dx), round(dy)
        f.g(6 + X, 11 + Y, ["233 ", "2344", "1233"], "bh_scrap", rim=True)
        f.g(10 + X, 8 + Y, ["233", "123"], "bh_pale", rim=True)
        f.dot(BONE, 4, (5 + X, 12 + Y), (10 + X, 11 + Y), (6 + X, 14 + Y), (8 + X, 14 + Y), (11 + X, 10 + Y), (13 + X, 8 + Y))
        for i in range(5, 13, 2):   # the hem, in rags
            f.dot("bh_sack", 2, (i + X, 16 + Y)); f.dot("bh_sack", 1, (i + 1 + X, 16 + Y))
        # two hands that never stop
        hx, hy = 15.5 + dx + 0.6 * work, 12.6 + dy - 0.8 * work
        f.limb([(9.5 + dx, 10 + dy), (12.5 + dx, 13.6 + dy), (hx - 1, hy + 0.6)], "bh_pale", 2, 1)
        if hold:
            f.g(round(hx) - 1, round(hy) - 2, [" 233", "2344", "1233", " 11 "], "bh_scrap", rim=True)
            f.dot(BONE, 5, (round(hx), round(hy) - 1), (round(hx) + 1, round(hy) + 1))
        f.dot("bh_pale", 4, (round(hx) - 2, round(hy)), (round(hx) - 2, round(hy) + 1))
        f.g(3 + X + head[0], -4 + Y + head[1], TAILOR_HEAD, "bh_sack", BONE, "beast_amber", "bone", "bh_scrap", rim=True)
        if over:
            self.needle(f, o((7, 10.5)), o(near[0]), o(near[1]), near[2], 0, spool)
        return f

    def anims(self):
        D = self.draw
        out = []
        for i in range(8):
            k = i / 8.0
            feet = []
            for base, ph in ((7, 0.0), (10, 0.5)):
                q = (k + ph) % 1.0
                feet.append((base + 2.6 * (1 - 4 * q), 0) if q < 0.5 else (base + 2.6 * (4 * q - 3), 2.2 * math.sin(math.pi * (q - 0.5) * 2)))
            w = math.sin(TAU * k)
            up = (0, 0, -1, -1)[i % 4]
            out.append(D(d=(0, up), feet=tuple(feet), t=k, near=((-3 - w * 0.6, -1), (0.5 + w, -9 + up), -0.35), far=((12 + w, -8), (17 + w, -9), 0.55), head=(0, (0, 1, 1, 0)[i % 4]), work=w * 0.5))
        J = [0, 1, 0.3, 1]
        return {
            # one needle in, the other out
            "idle": [D(d=(0, (0, 0, 1, 1)[i]), near=((-3, -1 + J[i]), (0, -9 + 2 * J[i]), -0.3 + 0.25 * J[i]), far=((12, -8 + J[3 - i]), (16.5, -10 + 2 * J[3 - i]), 0.75), work=(0, 1, 0, 1)[i], head=(0, (0, 0, 0, 1)[i]), t=i / 4.0) for i in range(4)],
            "walk": out,
            "wind": [D(d=(-1, 0), near=((-4, 0), (-3, -8), -0.2), far=((9, -9), (11, -13), 0.3), t=0.1, hold=False), D(d=(-2, 1), feet=((6, 0), (12, 0)), near=((-6, 4), (-10, -3), -0.35), far=((4, -10), (2, -13), 0.1), t=0.2, hold=False, head=(-1, 0))],
            "hit": [D(d=(1, 0), feet=((6, 0), (13, 0)), near=((9, 14), (13, 12), -0.1), far=((13, -5), (18, -5), 0.35), t=0.4, hold=False, head=(1, 0), over=True),
                    D(d=(3, 1), feet=((6, 0), (14, 0)), near=((11, 14), (17, 12), 0.02), far=((15, -4), (21, -3), 0.5), t=0.6, hold=False, head=(1, 1), over=True),
                    D(d=(2, 1), feet=((6, 0), (14, 0)), near=((10, 14), (15, 13), 0.15), far=((14, -5), (19, -5), 0.7), t=0.8, hold=False, head=(1, 1), over=True)],
            "rest": [D(d=(1, 0), near=((-1, 0), (2, -6), 0.0), far=((13, -7), (18, -7), 0.8), t=0.9, hold=False), D(near=((-3, 0), (0, -8), -0.2), far=((12, -8), (17, -9), 0.8), t=1.0)],
        }


# =================================================================================================
# HUSK SHEPHERD
# =================================================================================================

RAM = [
    "  3444       ",
    " 2344444     ",
    "1234AAA444   ",
    "123AbdeA3444 ",
    "122AbdeA33445",
    " 1223A#33##45",
    "  112233344# ",
    "   11##W2W2W ",
    "     11112   ",
]
BELL = [
    "  4  ",
    " 345 ",
    " 344 ",
    "12344",
    "22345",
]


class Shepherd:
    """A ram's skull with somebody long and patient under it, a coat of fleece and rust, and a crook with a
    bell the dead still answer to."""
    n, foot, cell = 22, 20, 76

    def crook(self, f, hand, deg, swing, lit):
        """A staff through `hand`, turned `deg` from upright; the bell hangs plumb whatever it does."""
        a = math.radians(deg)
        up = (math.sin(a), -math.cos(a))
        ahead = (math.cos(a), math.sin(a))
        P = lambda u, v: (hand[0] + up[0] * u + ahead[0] * v, hand[1] + up[1] * u + ahead[1] * v)
        f.limb([P(-9, 0), P(13, 0)], "bh_sack", 2)
        c = [P(13 + 4.4 * math.sin(q), 4 - 4.4 * math.cos(q)) for q in [math.pi * j / 11.0 for j in range(16)]]
        for u, w in zip(c, c[1:]):
            f.limb([u, w], "bh_sack", 2, rim=False)
        e = c[-1]
        bx, by = round(P(13, 8)[0] + swing), round(P(13, 8)[1]) + 1
        f.dot("bh_shell", 4, (bx, by)); f.dot("bh_shell", 2, (bx, by - 1))
        if lit:
            for q in range(8 if lit > 1 else 0):
                w = q * TAU / 8 + 0.2
                f.dot("bh_gut", 4, (round(bx + 7 * math.cos(w)), round(by + 3 + 6 * math.sin(w))))
        f.g(bx - 2, by + 1, BELL, "bh_gut" if lit else "bh_brass", rim=True)
        f.dot("bh_gut", 5 if lit else 3, (bx + (swing > 0.4) - (swing < -0.4), by + 6))
        # bindings
        for u in (4, 8):
            q = P(u, 0)
            f.dot("beast_rust", 3, (round(q[0]), round(q[1])), (round(q[0]) + 1, round(q[1])))

    def draw(self, d=(0, 0), feet=((6, 0), (11, 0)), hand=(17, 12), deg=5, swing=0.0, lit=0, head=(0, 0), t=0.0, sway=0.0, far=None):
        f = Fig()
        dx, dy = d
        X, Y = round(dx), round(dy)
        s = math.sin(TAU * t)
        for i, (x, up) in ((1, feet[1]), (0, feet[0])):   # cloven feet
            y = round(self.foot - up - i)
            f.limb([(x + 1, 16), (x + 0.6, y - 1)], "bh_dark", 2, i)
            f.dot("bh_shell", 2 - i, (round(x), y), (round(x) + 1, y)); f.dot("bh_shell", 4 - i, (round(x) + 2, y))
        # the tail of the coat, blown back
        cells = {}
        for y in range(7, 19):
            k = (y - 7) / 11.0
            lo = 5.6 - 3.6 * k - sway * k * k * 2.2 - 0.6 * s * k
            hi = 11.4 + 1.8 * k - sway * k * 0.8
            if y == 18:
                pass
            for x in range(round(lo), round(hi) + 1):
                if y > 16 and rnd(x // 2, 3, 41) < (0.35 if y == 17 else 0.7):
                    continue
                u = (x - lo) / max(1.0, hi - lo)
                fold = math.sin((x - sway * k * 2) * 1.5 + 0.8)
                cells[x + X, y + Y] = ("beast_rust", max(1, min(4, round(1.2 + 2.1 * u + 0.9 * fold - 0.5 * k))))
        f.paint(cells)
        # a sash with small bones tied in it
        for x in range(4, 14):
            f.dot("bh_dark", 3 if x % 3 else 1, (x + X, 12 + Y + (x > 8)))
        f.dot(BONE, 5, (7 + X, 13 + Y), (7 + X, 14 + Y), (10 + X, 14 + Y), (10 + X, 15 + Y)); f.dot(BONE, 3, (7 + X, 15 + Y), (10 + X, 16 + Y))
        if far:
            f.limb([(10 + dx, 9 + dy), (12 + dx, 11.5 + dy), far], "beast_rust", 2, 1)
            f.dot("bh_pale", 3, (round(far[0]) + 1, round(far[1])), (round(far[0]) + 2, round(far[1]) - 1), (round(far[0]) + 2, round(far[1]) + 1))
        # fleece over the shoulders
        for x, y, q in ((4.6, 8.4, 2.6), (8, 9.4, 2.8), (11.4, 8.4, 2.4), (6, 6.4, 2.6), (9.6, 6.6, 2.6)):
            f.ball(x + dx, y + dy, q, q * 0.86, "beast_cream", lo=1, hi=4, rim=False)
        h = (5 + X + head[0], -3 + Y + head[1])
        curve(f, [(h[0] + 6, h[1] + 1), (h[0] + 3, h[1] - 7), (h[0] - 4, h[1] - 5)], 3.4, "bh_shell")
        f.g(h[0], h[1], RAM, BONE, "beast_fury", rim=True)
        # the near horn goes once round behind the ear
        q = [(h[0] + 1.6 + 5.4 * (1 - j / 26.0) * math.cos(a) - 3.4, h[1] + 3.6 + 5.6 * (1 - j / 26.0) * math.sin(a)) for j, a in enumerate([-0.75 - 5.2 * i / 15.0 for i in range(16)])]
        tube(f, q, [2.5 - 1.8 * j / 15.0 for j in range(16)], "bh_shell", lambda x, y: -1.0 if (x + y) % 3 == 0 else 0.0, org=h, hi=5)
        self.crook(f, (hand[0] + dx, hand[1] + dy), deg, swing, lit)
        f.limb([(7.5 + dx, 9.5 + dy), ((7.5 + hand[0]) / 2 + dx, max(9.5, hand[1]) + 2 + dy), (hand[0] - 1 + dx, hand[1] + dy)], "beast_rust", 2, 1)
        q = (round(hand[0] + dx), round(hand[1] + dy))
        f.dot("bh_pale", 4, q, (q[0] - 1, q[1])); f.dot("bh_pale", 5, (q[0], q[1] - 1), (q[0] + 1, q[1])); f.dot("bh_pale", 2, (q[0], q[1] + 1), (q[0] + 1, q[1] + 1))
        return f

    def anims(self):
        D = self.draw
        walk = []
        for i in range(8):
            k = i / 8.0
            feet = []
            for base, ph in ((6, 0.0), (9.5, 0.5)):
                q = (k + ph) % 1.0
                feet.append((base + 3 * (1 - 4 * q), 0) if q < 0.5 else (base + 3 * (4 * q - 3), 2.0 * math.sin(math.pi * (q - 0.5) * 2)))
            w = math.sin(TAU * k)
            walk.append(D(d=(0, (0, 0, -1, -1)[i % 4]), feet=tuple(feet), t=k, hand=(17 + w * 1.2, 12), deg=5 + 5 * w, swing=-1.2 * w, sway=0.9 + 0.3 * w, head=(0, (0, 1, 1, 0)[i % 4])))
        st = ((5, 0), (12, 0))
        return {
            "idle": [D(d=(0, (0, 0, 1, 1)[i]), t=i / 4.0, swing=(0, 1, 0, -1)[i], head=(0, (0, 0, 0, 1)[i])) for i in range(4)],
            "walk": walk,
            "wind": [D(d=(-1, 0), hand=(15, 10), deg=-6, swing=2, t=0.1, sway=-0.4), D(d=(-2, 0), feet=st, hand=(14.5, 7), deg=-12, swing=3, t=0.2, sway=-0.8, head=(-1, 0))],
            "hit": [D(d=(1, 0), feet=st, hand=(17, 9), deg=20, swing=-3, lit=2, t=0.4, sway=1.2, head=(1, 0)), D(d=(2, 1), feet=st, hand=(18.5, 10), deg=32, swing=2, lit=1, t=0.6, sway=1.4, head=(1, 0)), D(d=(2, 1), feet=st, hand=(18, 10), deg=27, swing=-2, lit=1, t=0.8, sway=0.8, head=(1, 0))],
            "rest": [D(d=(1, 0), hand=(17.5, 11), deg=16, swing=1.5, t=0.9, sway=0.4), D(hand=(17, 12), deg=8, swing=-1, t=1.0)],
        }


# =================================================================================================
# BROOD MATRON
# =================================================================================================

MATRON_FACE = [
    "    23333      ",
    "  1233333344   ",
    " 122333333344  ",
    " 12F2333F33334 ",
    "112FijhhFijh334",
    "1122FgijFFgi333",
    " 1122222333333 ",
    " c1122kk##kk334",
    " bc 1kno#onk3cd",
    "  bccd#b#b##ccd",
    "   abccd   bcd ",
    "      bcd  b   ",
]


class Matron:
    """Mother of everything small and round: a belly hung with young that are nearly done, a crowned head well
    above the crowd, and a whip in either hand to hurry the rest along."""
    n, foot, cell = 40, 38, 132
    skin_, shell = "beast_wine", "bh_shell"

    def legs(self, f, dx, dy, step, far):
        for i in range(3):
            x = (5, 14, 23)[i] + (3 if far else 0)
            q = (step or 0) + i * 0.34 + far * 0.5
            up = 0 if step is None else max(0.0, math.sin(TAU * q)) * 4.0
            sw = 0 if step is None else 3.0 * math.cos(TAU * q)
            out = (-7, -1.5, 6)[i]
            foot = (x + out + sw, self.foot - up - 1.5 * far)
            kn = (x + out * 1.25 + sw * 0.5 + dx * 0.5, 27.0 + dy - up * 0.7 - far)
            f.limb([(x + dx, 30.5 + dy), kn], self.shell, 3, far)
            spike(f, (kn[0], kn[1] - 1), foot, 4.4, self.shell, hi=4 - far)
            f.dot(BONE, 5 - 2 * far, (round(foot[0]), round(foot[1])), (round(foot[0]), round(foot[1]) - 1))
            if not far:
                f.ball(kn[0], kn[1], 2.4, 2.2, self.shell, lo=2, hi=5)

    def young(self, f, x, y, r, t, lit):
        """A sac with a puffer in it, waiting."""
        s = 0.4 * math.sin(TAU * t)
        f.ball(x, y, r + s, r + s, "bh_acid", lo=1, hi=5 if lit else 4)
        X, Y = round(x), round(y)
        f.dot("beast_wine", 2, *[(X + i, Y + j) for i in (-1, 0, 1) for j in (0, 1)], (X - 2, Y + 1), (X, Y - 1))
        f.dot("beast_wine", 1, (X - 2, Y - 1), (X + 2, Y - 1), (X, Y + 2)) if r > 3 else None
        f.dot("beast_fury", 5, (X + 1, Y))
        f.dot("bh_acid", 5, (round(x - r * 0.4), round(y - r * 0.6)), (round(x - r * 0.4) + 1, round(y - r * 0.6)))

    def whip(self, f, pts, dark=0):
        """A lash through `pts`: braided gut, a barb every hand's width, a hook at the end."""
        out = []
        for a, b, c, d in zip([pts[0]] + pts, pts, pts[1:], pts[2:] + [pts[-1]]):
            for i in range(10):
                k = i / 10.0
                out.append(tuple(0.5 * (2 * b[q] + (c[q] - a[q]) * k + (2 * a[q] - 5 * b[q] + 4 * c[q] - d[q]) * k * k + (3 * b[q] - a[q] - 3 * c[q] + d[q]) * k ** 3) for q in (0, 1)))
        n = len(out)
        tube(f, out[::2], [1.5 - 0.9 * i / (n // 2) for i in range(len(out[::2]))], "bh_scrap", None, dark)
        for i in range(12, n - 4, 9):
            (x, y), (u, w) = out[i], out[i + 1]
            a = math.atan2(w - y, u - x) - 1.9
            f.dot(BONE, 5 - dark, (round(x + 1.8 * math.cos(a)), round(y + 1.8 * math.sin(a)))); f.dot(BONE, 4 - dark, (round(x + 2.8 * math.cos(a)), round(y + 2.8 * math.sin(a))))
        (x, y), (u, w) = out[-4], out[-1]
        a = math.atan2(w - y, u - x)
        spike(f, (u, w), (u + 4 * math.cos(a), w + 4 * math.sin(a)), 2.6, hi=5 - dark)

    def arm(self, f, sh, hand, dark):
        el = ik(sh, hand, 6.4, 6.0, -1 if hand[1] > sh[1] - 4 else 1)
        tube(f, [sh, el, hand], (2.8, 2.0, 1.7), self.skin_, hide(2) if not dark else None, dark)
        f.ball(el[0], el[1], 2.2, 2.2, self.shell, lo=1, hi=5 - dark)
        f.ball(hand[0], hand[1], 2.1, 2.0, "bh_pale", lo=2, hi=4 - dark)

    def crown(self, f, x, y, flare):
        """A ruff of bone with red skin stretched between, standing up when she is roused."""
        root = (x + 5, y + 6)
        tips = []
        for i in range(6):
            a = math.radians(-178 + i * (21 + 3 * flare))
            L = (13, 16, 17.5, 17.5, 15.5, 12)[i] + 2.4 * flare
            tips.append((root[0] + L * math.cos(a), root[1] + L * math.sin(a)))
        web = [root]
        for i, q in enumerate(tips):
            web.append((root[0] + (q[0] - root[0]) * 0.9, root[1] + (q[1] - root[1]) * 0.9))
            if i < 5:
                m = ((q[0] + tips[i + 1][0]) / 2, (q[1] + tips[i + 1][1]) / 2)
                web.append((root[0] + (m[0] - root[0]) * 0.76, root[1] + (m[1] - root[1]) * 0.76))
        f.paint(poly(web, lambda u, w: ("beast_drake", 4 if math.hypot(u - root[0], w - root[1]) > 11.5 else 3 if math.hypot(u - root[0], w - root[1]) > 9 else 2)))
        for q in tips:
            f.dot(BONE, 3, *line((root[0] + (q[0] - root[0]) * 0.4, root[1] + (q[1] - root[1]) * 0.4), q))
            spike(f, (root[0] + (q[0] - root[0]) * 0.8, root[1] + (q[1] - root[1]) * 0.8), (root[0] + (q[0] - root[0]) * 1.12, root[1] + (q[1] - root[1]) * 1.12), 2.6)

    def draw(self, d=(0, 0), step=None, near=(31, 23), far=(38, 21), lash=None, lash2=None, head=(0, 0), t=0.0, flare=0.0, sq=0.0, lit=0, gone=0, over=False):
        f = Fig()
        dx, dy = d
        o = lambda q: (q[0] + dx, q[1] + dy)
        s = math.sin(TAU * t)
        self.legs(f, dx, dy, step, 1)
        if lash2:
            self.whip(f, [o(q) for q in lash2], 1)
        self.arm(f, o((31, 14)), o(far), 1)
        # the belly, three rings of it, each hung with young
        mass(f, [(-1 + dx, 22 + dy + sq, 8 + 0.4 * s, 7.6), (8 + dx, 19.6 + dy + sq * 0.6, 10.6 + 0.3 * s, 10), (18 + dx, 22 + dy, 8, 7)], self.skin_, hide(8), org=(round(dx), round(dy)))
        spike(f, o((-6, 22 + sq)), o((-13, 17 + sq - s)), 4.4); spike(f, o((-6, 25 + sq)), o((-12, 25 + sq)), 3.4)
        for i, (x, y, r) in enumerate(((0.8, 27, 2.6), (9.6, 27.4, 2.8), (-3.2, 21.4, 3.7), (4.8, 21.6, 4.9), (14, 22, 4.3))):
            if i >= gone:
                self.young(f, x + dx, y + dy + sq * 0.7, r, t + i * 0.3, lit)
            else:
                f.ball(x + dx, y + dy + sq * 0.7, r * 0.8, r * 0.7, self.skin_, lo=0, hi=2)
        # plates over the top, lapped like tiles
        for x, y, rx, ry in ((-4, 15.4, 6.4, 5.0), (3.4, 11.8, 7.2, 5.8), (12, 11.6, 7.6, 6.2)):
            low = y + ry * 0.35 + sq * 0.6
            cells = mass(f, [(x + dx, y + dy + sq * 0.6, rx, ry)], self.shell, hide(int(x) + 9), hi=5, bias=0.06, clip=lambda u, v, q=low: v <= q + dy)
            for u in range(int(x - rx), int(x + rx) + 1):
                q = (u + round(dx), int(low + dy))
                if q in cells:
                    f.dot("bh_brass", 2 if u % 4 else 4, q)
            spike(f, o((x - 1, y - ry + 2 + sq * 0.6)), o((x - 5, y - ry - 5 + sq * 0.6)), 4.2)
        self.legs(f, dx, dy, step, 0)
        # what stands up out of it: waist, breast, neck
        hx, hy = 25 + dx + head[0], -3 + dy + head[1]
        self.crown(f, hx, hy, flare)
        mass(f, [(23.4 + dx, 22 + dy, 5.4, 5.6), (26.5 + dx, 16 + dy, 6.0, 6.0), (28.6 + dx, 10 + dy, 3.8, 5)], self.skin_, hide(5), org=(round(dx), round(dy)))
        mass(f, [(27.6 + dx, 16.4 + dy, 5.0, 4.4)], self.shell, banded(4, 0.6), hi=5, org=(round(dx), 0))
        f.ball(29 + dx, 17 + dy, 1.9, 1.9, "beast_amber", lo=3 if lit else 2, hi=5)
        f.g(round(hx), round(hy), MATRON_FACE, "bh_pale", BONE, "beast_amber", "red", rim=True)
        curve(f, [(hx + 8, hy + 1), (hx + 9, hy - 4), (hx + 14, hy - 5)], 2.6)
        if lash and not over:
            self.whip(f, [o(q) for q in lash])
        self.arm(f, o((23.4, 14)), o(near), 0)
        mass(f, [(22 + dx, 11.6 + dy, 5.0, 4.4)], self.shell, hide(3), hi=5, bias=0.08)
        spike(f, o((20, 9.5)), o((14.5, 2.5)), 4.0, self.shell)
        for u in range(-3, 4):
            f.dot("bh_brass", 4 if u < 1 else 3, (round(22 + dx + u), round(14.6 + dy + (abs(u) < 2))))
        if lash and over:
            self.whip(f, [o(q) for q in lash])
        return f

    def anims(self):
        D = self.draw
        coil = lambda k: [(31, 23), (35, 28 + k), (31, 34), (25, 33 - k), (27, 29)]
        coil2 = lambda k: [(38, 21), (43, 25 - k), (44, 31 + k), (40, 34)]
        walk = []
        for i in range(8):
            k = i / 8.0
            w = math.sin(TAU * k)
            up = (0, -1, -1, 0)[i % 4]
            walk.append(D(d=(0, up), step=k, t=k, near=(31 + w * 1.4, 23), far=(38 - w * 1.4, 21), lash=[(31 + w * 1.4, 23), (33 + w, 29), (28 - w, 34), (21 - 2 * w, 34)], lash2=[(38 - w * 1.4, 21), (42, 27), (39 + w, 33)], head=(0, (0, 1, 1, 0)[i % 4]), sq=(0, 0.7, 0.4, 0)[i % 4]))
        return {
            "idle": [D(d=(0, (0, 0, 1, 1)[i]), lash=coil((0, 0.8, 0, -0.8)[i]), lash2=coil2((0, -0.8, 0, 0.8)[i]), head=(0, (0, 0, 0, 1)[i]), t=i / 4.0, sq=(0, 0.6, 0.6, 0)[i]) for i in range(4)],
            "walk": walk,
            "wind": [D(d=(-1, 0), near=(17, 4), far=(40, 12), lash=[(17, 4), (10, -3), (2, 0), (-4, 8)], lash2=coil2(0)[:1] and [(40, 12), (45, 16), (46, 24)], t=0.1, flare=0.6, head=(-1, 0)),
                     D(d=(-3, 0), near=(14, -4), far=(38, 6), lash=[(14, -4), (6, -14), (-8, -13), (-17, -3), (-14, 5)], lash2=[(38, 6), (44, 2), (49, 8)], t=0.2, flare=1.4, head=(-1, -1), lit=1)],
            "hit": [D(d=(1, 0), near=(26, -4), far=(41, 8), lash=[(26, -4), (24, -17), (36, -23), (48, -17), (55, -8)], lash2=[(41, 8), (47, 6), (51, 12)], t=0.4, flare=1.6, head=(0, 0), lit=1),
                    D(d=(4, 1), near=(37, 10), far=(43, 14), lash=[(37, 10), (43, 5), (50, 9), (54, 17), (60, 30)], lash2=[(43, 14), (48, 18), (50, 26)], t=0.6, flare=1.2, head=(2, 1), lit=1, over=True),
                    D(d=(4, 2), near=(37, 17), far=(42, 17), lash=[(37, 17), (43, 20), (49, 31), (57, 34)], lash2=[(42, 17), (47, 22), (47, 30)], t=0.8, flare=0.8, head=(2, 1), over=True)],
            "rest": [D(d=(2, 1), near=(34, 21), lash=[(34, 21), (39, 27), (42, 34), (34, 35)], lash2=coil2(0), t=0.9, flare=0.4), D(lash=coil(0), lash2=coil2(0), t=1.0)],
        }


# =================================================================================================
# ICONS, WHAT THEY THROW, AND SMALL THINGS
# =================================================================================================

def devour(f):  # jaws shutting on a green hand
    f.g(1, 1, [
        "..23344444....",
        ".2333444445...",
        "223dd44444455.",
        "22#e#334444445",
        "2223333333344.",
        "11ab.bc.bd.be.",
        "11#a..b..c..d.",
        "11###qr.s.....",
        "11###pqrrs....",
        "11#a#.pq..d.e.",
        "11bcabc.cd.de.",
        "122233333444..",
        ".1122233333...",
        "...1111222....",
    ], "bh_hide", "bone", "beast_amber", "red", "rot")


def sew(f):  # a patch going on, big stitches round it, the needle halfway
    f.g(1, 1, [
        "...........de.",
        "1122233...cdd.",
        "1233444..cd.l.",
        "1c3344c.cd..l.",
        "e2344444c...l.",
        ".c34333444.l..",
        "e23433443c5l..",
        ".c343b34445e..",
        "e234c334444c..",
        ".cbc33344445e.",
        "k1c2333c344c..",
        "k.b1e2e3e3e...",
        ".kk..c.c.c....",
        "...k..........",
    ], "bh_scrap", "bone", "bone", "beast_fury")


def toss_young(f):  # a spiked ball on its way over
    f.g(1, 1, [
        ".......d..d...",
        "...d..cc.cd...",
        "....c34444c.dd",
        "...3444hi44c..",
        "d.c344hijj44..",
        ".cc34hhijji4cd",
        "...33hghiih4..",
        "..c23ggghh3c..",
        "m..c233333cd..",
        "lm...c22c..d..",
        ".lm.d..c......",
        "..lm...d......",
        ".l..m.........",
        "..l..m........",
    ], "beast_wine", "bone", "bh_acid", "beast_fury")


SHOTS = {
    "needle": ([["..k.............", "k..k............", ".k..k.bccccddddee", "..kk.kab#cccddddde", "......abbcc......"], [".k..............", "k.k..k..........", "...kk.bccccddddee", ".....kab#cccddddde", "......abbcc......"]], ["steel", "bone", "steel", "bh_blood"], True),
    "toll": ([["...3...4.", "....3..45", "2...33.45", ".2...34.45", ".22..34.45", ".2...34.45", "2...33.45", "....3..45", "...3...4."], ["....3..4.", "2....3.45", ".2..33.45", "..2..34.45", "..22.34.45", "..2..34.45", ".2..33.45", "2....3.45", "....3..4."]], ["bh_gut"], False),
    "hook": ([["............3445..", "...............45.", "1.b1.b1.b1.b2...45", ".b1.b1.b1.b1223334", "............12233."], ["............3445..", "...............45.", ".b1.b1.b1.b12...45", "b1.b1.b1.b1.223334", "............12233."]], ["bh_shell", "bh_shell"], True),
}
PATCH = ["d2d33", "233d2", "d2232", "12d1d"]
SCRAPS = [[" 233 ", "2344", "123 ", " 1  "], ["  34", " 344", "233 ", "12  "], ["12  ", "2334", " 344", "  4 "], [" 1  ", "233 ", "3444", " 3  "]]


def build_fx():
    names, rows, m, c = [], [], 13, 27
    for k, (fr, ramps, solid) in SHOTS.items():
        names.append(k)
        tools = [Tool(q, ramps, ((max(len(x) for x in q) - 1) / 2.0, (len(q) - 1) / 2.0)) for q in fr]
        for deg in fx.DIRS:
            row = []
            for i in range(3):
                px = tools[i % len(tools)].at((m, m), deg)
                row.append(fx.lined(px) if solid else px)
            rows.append(row)
    fx.sheet("shot_beasts_heroes", c, rows, names=names, dirs=9)
    at = lambda px, x, y: {(u + x, v + y): q for (u, v), q in px.items()}
    scraps = [fx.lined(at(core.keyed(q, ["bh_scrap"]), 3, 3)) for q in SCRAPS]
    pale = [fx.lined(at(core.keyed(q, ["bh_pale"]), 3, 3)) for q in SCRAPS]
    patch = [fx.lined(at(core.keyed(PATCH, [q, BONE]), 3, 3)) for q in ("bh_scrap", "bh_sack", "beast_wine", "bh_hide")]
    bell = []
    for i in range(4):   # a small bell, swinging
        x = (0, 1, 0, -1)[i]
        bell.append(fx.lined(at(core.keyed([" 34 ", "2345", "2344", "12344", "  5  "], ["bh_brass"]), 3 + x, 2)))
    fx.sheet("bh_bits", 11, [scraps, pale, patch, bell], names=["scrap", "pale", "patch", "bell"])


def build():
    core.PACK.dress = core.BEAST_DRESS
    for kind, c in FORMS.items():
        b = c()
        PACK.add(kind, b.n, b.cell, b.anims(), (31, 11))
    for kind, b, tip in (("brood_matron", Matron(), (40, 10)), ("flesh_tailor", Tailor(), (20, 4)), ("husk_shepherd", Shepherd(), (26, 2))):
        PACK.add(kind, b.n, b.cell, b.anims(), tip)
    for fn in (devour, sew, toss_young):
        icon("icon_" + fn.__name__, fn)
