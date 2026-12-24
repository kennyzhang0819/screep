"""The big infested: the brute and its thrall, the bloater and the hulk. Volumes come from beasts.py, faces are ASCII."""
import math
import core, fx
from core import Fig, PACK, RAMPS, rnd, brush
from beasts import mass, tube, ik, poly, line, piece

core.RAMPS.update({
    "zb_iron": ["#19141d", "#3a3038", "#63565b", "#91827e", "#c6b6a4", "#f5ebd8"],
    "zb_tide": ["#0b1c38", "#12355c", "#1b5a86", "#2a86ac", "#64dcea", "#b5f8f5"],
    "zb_acid": ["#26340c", "#566f10", "#97b31c", "#d3e53a", "#f4fb8c", "#ffffe6"],
    "zb_dead": ["#17201f", "#30423b", "#506753", "#7b9068", "#afbc8a", "#e4e6bc"],
    "zb_rag":  ["#1c1214", "#3a2622", "#5c3d30", "#836047", "#b08d66", "#d8bf94"],
    "zb_rust": ["#2a1512", "#542a1c", "#8a4a2a", "#bd7a48", "#e3b27c", "#fbe6c0"],
    "zb_gate": ["#17151f", "#322f3e", "#544f5c", "#7f7678", "#b3a596", "#ece0c4"],
})
TAU = 2 * math.pi


def grime(seed=0, amt=0.1):
    """Dead skin: a few soft blotches, else smooth."""
    def tex(x, y):
        q = rnd(x // 3, y // 2, seed + 5)
        return -0.9 if q < amt else 0.7 if q > 1.0 - amt * 0.6 else 0.0
    return tex


@brush(pts="pts", crease="at", org="by")
def hull(f, pts, ramp, crease=None, bias=0.0, rust=None, eaten=0.3, seed=0, org=(0, 0)):
    """A bent sheet of old armour: a lit top face down to the row `crease`, a mid face under it, a lit rim.
    The bottom `eaten` share of it has gone to `rust`, along a ragged edge."""
    c = poly(pts, lambda x, y: 0)
    y0, y1, x0, x1 = min(y for _, y in c), max(y for _, y in c), min(x for x, _ in c), max(x for x, _ in c)
    out = {}
    for x, y in c:
        u, v = (x - x0) / max(1, x1 - x0), (y - y0) / max(1, y1 - y0)
        k = (crease - y0) / max(1, y1 - y0) if crease is not None else 0
        s = 4.0 if v < k else 3.3 - 1.2 * (v - k) / max(0.1, 1 - k)
        s += 0.9 * (u - 0.55) + bias
        if (x, y - 1) not in c and u > 0.25:
            s = 5 + bias
        elif (x - 1, y) not in c:
            s = min(s, 2)
        elif (x, y + 1) not in c:
            s -= 1
        worn = rust and v > 1 - eaten + 0.16 * (rnd((x - org[0]) // 2, seed) - 0.5) * 2
        out[x, y] = (rust, max(1, min(3 if u < 0.9 else 2, round(s - 0.2)))) if worn else (ramp, max(1, min(5, round(s))))
    f.paint(out)
    return out


# =================================================================================================
# THE BRUTE: a corpse-knight, its harness rusted into it.
# =================================================================================================
#  plate 012345, flesh Aabcde, eye Ffghij, bone is Kklmno
B_HEAD = [
    "  3444445          ",
    " 23344444#         ",
    " 233444445#c       ",
    " 2333444445#cd     ",
    " 1223344445#cdd    ",
    " 12334454455#cdd   ",
    " 12222333333#ccdde ",
    " 1233445#bbccccdde ",
    " 123344#bbbccccdddd",
    " p23344#bbbccccddde",
    " pq2334#abbbcccc##d",
    " ppq234#aabbbccccdd",
    "  ppq2#aamnnbbccc  ",
    "   00##alllmnmaaaa ",
    "     #aabbbcccdnd  ",
    "     #aabbbccccddd ",
    "      aaabbbbccc   ",
    "        aaaabb     ",
]
B_ROAR = B_HEAD[:12] + [
    "  ppq2#aamnnbbncc  ",
    "   00##al########  ",
    "     #a#########   ",
    "     #a#########   ",
    "     #aa###n##dn  ",
    "     #aabbbcccdnd ",
    "     #aabbbccccddd",
    "      aaabbbbccc  ",
]
# A fist hanging down, turned about the wrist.
B_FIST = [
    "  bcccd   ",
    " bccccddd ",
    "abcccccdde",
    "abcccccddd",
    "abbcccccdd",
    "aabaabaabb",
    "bcdbcdbcde",
    "bccbccbccd",
    "abbabbabbc",
    " aa aa aa ",
]
B_FIST2 = [
    " bccd  ",
    "abccdd ",
    "abcccdd",
    "aababab",
    "bcbcbcd",
    "abababc",
    " a a a ",
]


class Brute:
    n, foot, cell = 30, 28, 96
    eye = "zombie_big"
    plate, rust, glow, growth, cloth, rag = "zb_iron", "beast_rust", "zb_acid", "purple", "dusk", "beast_wine"

    def head(self, f, x, y, roar):
        ramps = (self.plate, "rot", self.glow, "bone", self.rust)
        f.g(x, y, B_ROAR if roar else B_HEAD, *ramps, rim=True)
        f.eye(x + 12, y + 8, self.eye)

    def leg(self, f, hip, foot, dark):
        fx, fy = foot[0], self.foot - round(foot[1])
        kn = (max(hip[0], fx) + 1.5, (hip[1] + fy) / 2)
        tube(f, [hip, kn, (fx, fy - 2)], (4.0, 3.6, 3.0), self.cloth, None, dark)
        f.g(round(fx) - 3, fy - 2, [" 1233", "123344", "1223334"] if not dark else [" 1122", "112233", "1112223"], "rot", rim=True)
        f.dot("bone", 4 - dark, (round(fx) + 1, fy), (round(fx) + 3, fy))

    def fist(self, f, p, deg, big, dark):
        deg = 0 if abs(deg) < 30 else round(deg / 45) * 45
        rows = B_FIST if big else B_FIST2
        pc = piece(lambda q: q.g(0, 0, rows, "rot", "rot"), (4.5 if big else 3, 3))
        if dark:
            pc.px = {k: (c[0], max(1, c[1] - 1)) for k, c in pc.px.items()}
        f.paint(pc.at(p, deg))

    def arm(self, f, sh, fist, big, dark, bend=-1, down=False):
        l = max(5.5, math.hypot(fist[0] - sh[0], fist[1] - sh[1]) / 2 + 0.5)
        el = ik(sh, fist, l, l, bend)
        a = math.atan2(fist[1] - el[1], fist[0] - el[0])
        ca, sa = math.cos(a), math.sin(a)
        tube(f, [sh, el], (4.0, 3.8) if big else (3.4, 2.8), "rot", None, dark)
        tube(f, [el, (fist[0] - ca * 2, fist[1] - sa * 2)], (3.8, 3.8) if big else (2.8, 2.8), "rot", None, dark)
        self.fist(f, fist, 0 if down else math.degrees(a) - 90, big, dark)
        if big:
            # the vambrace: one bent sheet round the forearm
            P = lambda s, w: (el[0] + ca * s - sa * w, el[1] + sa * s + ca * w)
            hull(f, [P(l - 9, -4.4), P(l - 2.2, -5.6), P(l - 2.2, 5.6), P(l - 9, 4.4)], self.plate, rust=self.rust, eaten=0.35, seed=4, org=(round(el[0]), 0))

    def pauldron(self, f, dx, dy, far):
        o = (round(dx), 0)
        if far:
            hull(f, [(24 + dx, 12 + dy), (23 + dx, 5 + dy), (28 + dx, 5 + dy), (32 + dx, 8 + dy), (32 + dx, 13 + dy)], self.plate, 7 + dy, -0.8, self.rust, 0.3, 2, o)
            return
        hull(f, [(-3 + dx, 14 + dy), (-3 + dx, 9 + dy), (1 + dx, 4 + dy), (8 + dx, 4 + dy), (12 + dx, 8 + dy), (12 + dx, 13 + dy), (6 + dx, 15 + dy)], self.plate, 7 + dy, 0.2, self.rust, 0.3, 1, o)
        f.dot(self.plate, 0, (0 + dx, 9 + dy), (8 + dx, 9 + dy)); f.dot(self.plate, 5, (0 + dx, 8 + dy), (8 + dx, 8 + dy))

    def draw(self, d=(0, 0), near=(1, 20), far=(30, 18), feet=((12, 0), (21, 0)), head=(0, 0), roar=False, t=0.0, over=False, down=False):
        f = Fig()
        dx, dy = d
        s = math.sin(TAU * t)
        self.arm(f, (28 + dx, 10 + dy), (far[0] + dx, far[1] + dy), False, 1, -1, True)
        self.pauldron(f, dx, dy, True)
        self.leg(f, (20 + dx * 0.6, 20 + dy), feet[1], 1)
        self.leg(f, (12 + dx * 0.6, 20 + dy), feet[0], 0)
        # what wears it, swollen out between the shoulder blades
        f.ball(10 + dx, 1 + dy, 3.6, 3.6, self.growth, hi=3)
        f.ball(3.5 + dx, 3.5 + dy, 3.0, 2.8 - 0.3 * s, self.growth, hi=3)
        f.ball(7 + dx, 2.5 + dy, 3.7, 3.7 + 0.3 * s, self.growth)
        f.ball(7 + dx, 1.5 + dy, 1.2, 1.2, self.growth, lo=5, hi=5, rim=False)
        o = (round(dx), round(dy))
        mass(f, [(16 + dx, 18 + dy, 7.6, 6.0), (16 + dx, 12 + dy, 10, 6.6)], "rot", None, org=o)
        # a strip of the empire's cloth
        X, Y = round(14 + dx * 0.6), 21 + round(dy)
        for i in range(5):
            for j in range((5, 6, 4, 6, 4)[i]):
                f.dot(self.rag, (1, 2, 2, 3, 2)[i], (X + i + (round(s) if j > 3 else 0), Y + j))
        # breastplate, its lower corner torn off
        hull(f, [(8 + dx, 9 + dy), (25 + dx, 9 + dy), (24 + dx, 17 + dy), (20 + dx, 17 + dy), (18 + dx, 20 + dy), (9 + dx, 19 + dy)], self.plate, None, 0.1, self.rust, 0.25, 3, o)
        hx, hy = round(12 + dx + head[0]), round(-3 + dy + head[1])
        if not over:
            self.head(f, hx, hy, roar)
        self.arm(f, (4 + dx, 12 + dy), (near[0] + dx, near[1] + dy), True, 0, -1, down)
        self.pauldron(f, dx, dy, False)
        if over:
            self.head(f, hx, hy, roar)
        return f

    def anims(self):
        D = self.draw
        A = {"idle": [D(d=(0, (0, 0, 1, 1)[i]), head=(0, (0, 1, 0, 0)[i]), near=(1, 21 - (0, 0, 1, 1)[i]), down=True, t=i / 4.0) for i in range(4)], "walk": []}
        for i in range(8):
            k = i / 8.0
            fs = []
            for c, ph in ((12, 0.0), (20, 0.5)):
                q = (k + ph) % 1.0
                fs.append((c + 4 * (1 - 4 * q), 0) if q < 0.5 else (c + 4 * (4 * (q - 0.5) - 1), 3 * math.sin(TAU * (q - 0.5))))
            c = math.cos(TAU * k)
            # it drops onto each foot and hauls itself up again
            dy = (1, 1, 0, -1, 1, 1, 0, -1)[i]
            dx = (1, 1, 0, 0, 0, 0, 0, 0)[i]
            A["walk"].append(D(d=(dx, dy), near=(1 - 3 * c, 21 - abs(c)), down=True, far=(30 + 2 * c, 18), feet=fs, head=((0, 1, 1, 0, 0, 0, 0, 0)[i], (0, 1, 0, 0, 0, 1, 0, 0)[i]), t=k))
        A["wind"] = [D(d=(-1, 0), near=(-5, 11), far=(30, 14), t=0.1), D(d=(-3, -1), near=(2, -8), far=(31, 12), roar=True, t=0.2, feet=((11, 0), (19, 0)))]
        A["hit"] = [D(d=(1, -1), near=(31, 0), far=(27, 19), roar=True, t=0.4, over=True, feet=((11, 0), (22, 1))),
                    D(d=(4, 2), near=(29, 20), far=(24, 18), roar=True, t=0.6, down=True, head=(1, 1), feet=((11, 0), (24, 0))),
                    D(d=(4, 2), near=(28, 20), far=(25, 18), t=0.8, down=True, head=(1, 1), feet=((11, 0), (24, 0)))]
        A["rest"] = [D(d=(2, 1), near=(20, 21), far=(29, 18), down=True, feet=((12, 0), (21, 0)), t=0.9), D(d=(1, 0), near=(3, 21), down=True, t=1.0)]
        return A

    tip = (29, 23)


class ThrallBrute(Brute):
    eye = "thrall_big"
    plate, rust, glow, growth, cloth, rag = "navy", "zb_tide", "cyan", "cyan", "dusk", "blue"


# =================================================================================================
# THE BLOATER: a walking bladder of lit acid.
# =================================================================================================
#  flesh 012345, acid Aabcde, cloth Ffghij
BL_HEAD = [
    "  1233445 ",
    "  1233444 ",
    " 123344455",
    " 223344445",
    " 223344445",
    " 122333443",
    " 1#abccb#4",
    " 1#bcdcb#3",
    "  1#bcb#3 ",
    "   11234  ",
]
# Veins in shares of the belly's radii from its middle.
VEINS = [[(-0.95, -0.2), (-0.62, -0.05), (-0.5, 0.25), (-0.2, 0.3)], [(-0.62, -0.05), (-0.35, -0.2)], [(-0.7, 0.65), (-0.45, 0.55), (-0.25, 0.68)],
         [(0.95, 0.1), (0.7, 0.2), (0.62, 0.5), (0.35, 0.6)], [(0.7, 0.2), (0.5, 0.05)]]
CRACKS = [[(0, 0.1), (0.2, -0.2), (0.1, -0.5), (0.35, -0.9)], [(0, 0.1), (-0.3, 0), (-0.5, -0.35), (-0.9, -0.4)], [(0, 0.1), (0.4, 0.2), (0.6, 0), (1, 0.1)],
          [(0, 0.1), (-0.15, 0.45), (-0.5, 0.6), (-0.6, 0.9)], [(0, 0.1), (0.25, 0.5), (0.2, 0.75), (0.45, 0.95)]]


class Bloater:
    n, foot, cell = 26, 24, 80

    def leg(self, f, x, lift, dark):
        y = self.foot - round(lift)
        x = round(x)
        for j in range(4):
            for i in range(4):
                f.dot("dusk", max(1, (1, 2, 3, 3)[i] - dark), (x + i, y - 5 + j))
        f.g(x - 1, y - 1, [" 1233 ", "122344"] if not dark else [" 1122 ", "112233"], "rot", rim=True)

    def arm(self, f, sh, hand, dark):
        el = ((sh[0] + hand[0]) / 2 + (1 if dark else -1), (sh[1] + hand[1]) / 2 + 1)
        tube(f, [sh, el, hand], (2.0, 1.5, 1.4), "rot", None, dark)
        x, y = round(hand[0]), round(hand[1])
        f.g(x - 1, y, ["233", "3.3"] if not dark else ["122", "2.2"], "rot", rim=True)

    def belly(self, f, cx, cy, rx, ry, t, tilt, heat):
        cells = {}
        for y in range(int(cy - ry - 1), int(cy + ry + 2)):
            for x in range(int(cx - rx - 1), int(cx + rx + 2)):
                u, v = (x - cx) / rx, (y - cy) / ry
                q = u * u + v * v
                if q > 1:
                    continue
                skin = max(1, min(4, round(2.5 + 0.9 * u - 1.5 * v)))
                if q > 0.76 - 0.05 * heat:
                    cells[x, y] = ("rot", skin)
                    continue
                level = -0.16 + 0.4 * tilt * u + 0.03 * math.sin(x * 0.9 + TAU * t)
                core = 1 - math.hypot(u - 0.1, v - 0.35) * 1.15
                if v < level:
                    c = 1 + (q < 0.5) + (heat > 1)
                elif v < level + 1.1 / ry:
                    c = 4
                else:
                    c = 2 + round(max(0, core) * 2.7 - 0.25) + min(1, heat)
                if q > 0.62:
                    c = min(c, 1 + (heat > 0))
                cells[x, y] = ("zb_acid", max(1, min(5, c)))
        f.paint(cells)
        P = lambda p: (cx + p[0] * rx, cy + p[1] * ry)
        for v in VEINS:
            for a, b in zip(v, v[1:]):
                f.dot("purple", 2, *line(P(a), P(b)))
        for i, (u, ph) in enumerate(((-0.25, 0.0), (0.15, 0.4), (0.4, 0.75))):
            k = (t + ph) % 1.0
            f.dot("zb_acid", 5, tuple(round(q) for q in P((u, 0.6 - 0.75 * k))))
        # light on the stretched skin
        for u, v in ((0.42, -0.78), (0.55, -0.68), (0.66, -0.56)):
            f.dot("rot", 5, tuple(round(q) for q in P((u, v))))
        if heat > 1:
            for c in CRACKS[:2 + heat]:
                for a, b in zip(c, c[1:]):
                    for x, y in line(P(a), P(b)):
                        f.dot("zb_acid", 5, *[q for q in ((x, y), (x + 1, y), (x, y + 1))[:3 if heat > 2 else 1] if q in cells])

    def draw(self, d=(0, 0), sw=0.0, feet=((6, 0), (15, 0)), t=0.0, tilt=0.0, heat=0, head=(0, 0), arms=0.0, jets=0):
        f = Fig()
        dx, dy = d
        rx, ry = 10.6 + sw, 9.4 + sw * 0.9
        cx, cy = 13 + dx, 21.6 - ry + dy
        top = cy - ry
        self.leg(f, feet[1][0], feet[1][1], 1)
        self.leg(f, feet[0][0], feet[0][1], 0)
        self.arm(f, (cx + rx * 0.75, cy - ry * 0.55), (cx + rx + 3, cy + 1 - arms * 7), 1)
        # boils and a hunched back above the bag
        f.ball(cx - rx * 0.62, top + 3.2, 3.4, 3.2, "purple", hi=4)
        f.ball(cx - rx * 0.2, top + 0.6, 3.8, 3.4, "purple", hi=4)
        f.dot("purple", 5, (round(cx - rx * 0.2), round(top - 1)))
        self.belly(f, cx, cy, rx, ry, t, tilt, heat)
        # what is left of a coat, burst at every seam
        coat = {}
        for y in range(int(top - 1), int(cy) + 1):
            for x in range(int(cx - rx - 1), int(cx + rx + 2)):
                u, v = (x - cx) / rx, (y - cy) / ry
                hem = -0.52 - 0.42 * u + 0.12 * (rnd(int(u * 9 + 20), 3) - 0.5)
                if 0.0 < u * u + v * v <= 1.06 and v < hem and u < 0.62:
                    coat[x, y] = ("dusk", max(1, min(4, round(2.4 + 1.2 * u - 1.4 * (v + 0.6)))))
        f.paint(coat)
        hx, hy = round(cx + 0.5 + head[0]), round(top - 4 + head[1])
        f.g(hx, hy, BL_HEAD, "rot", "zb_acid", rim=True)
        f.eye(hx + 7, hy + 3, "zombie")
        self.arm(f, (cx - rx * 0.72, cy - ry * 0.45), (cx - rx - 2, cy + 3 - arms * 9), 0)
        for i in range(jets):
            # drops thrown off the seams, smaller the farther out
            a = (3.05, 0.05, 0.6, 2.6, -0.45, -2.3)[i]
            for j, r in enumerate((1.8, 1.3, 0.7)[:1 + jets // 2]):
                k = 1.0 + (j * 3.6 + 1 + i % 2) / 13.0
                f.ball(cx + math.cos(a) * rx * k, cy + math.sin(a) * ry * k + j * j * 0.7, r, r, "zb_acid", lo=3, hi=5)
        return f

    def anims(self):
        D = self.draw
        A = {"idle": [D(sw=(0, 0.35, 0.6, 0.3)[i], head=(0, (0, 0, 1, 0)[i]), t=i / 4.0, tilt=(0, 0.2, 0, -0.2)[i]) for i in range(4)], "walk": []}
        for i in range(8):
            k = i / 8.0
            s, c = math.sin(TAU * k), math.cos(TAU * k)
            # a waddle: the bag rolls onto one short leg while the other hops
            fs = ((6 - 2.2 * c, max(0, 2.4 * s)), (15 + 2.2 * c, max(0, -2.4 * s)))
            A["walk"].append(D(d=(round(1.6 * s), (0, -1, -1, 0)[i % 4]), sw=0.5 * abs(c) - 0.2, feet=fs, t=k, tilt=0.9 * math.sin(TAU * (k - 0.15)),
                               head=(round(1.2 * math.sin(TAU * (k - 0.2))), 1 if i % 4 == 0 else 0), arms=0.12 * s))
        A["wind"] = [D(sw=1.2, heat=1, t=0.1, arms=0.3, head=(0, 0)), D(sw=2.6, heat=1, t=0.4, arms=0.6, tilt=0.5, head=(0, -1)), D(sw=4.0, heat=2, t=0.7, arms=0.9, tilt=-0.5, head=(1, -1))]
        A["hit"] = [D(sw=5.2, heat=2, t=0.0, arms=1.1, head=(1, -1)), D(sw=6.6, heat=3, t=0.3, arms=1.2, head=(1, -2), jets=2), D(sw=7.4, heat=3, t=0.6, arms=1.2, head=(2, -3), jets=6)]
        A["rest"] = [D(sw=2.0, heat=1, t=0.2, arms=0.2), D(sw=0.6, t=0.6)]
        return A

    tip = (13, 13)


# =================================================================================================
# THE HULK: several dead men and a gate, grown into one.
# =================================================================================================
#  flesh 012345, fire Aabcde, bone Ffghij
H_HEAD = [
    "      23344445        ",
    "    2233444444455     ",
    "   223334444444455    ",
    "  22333444444444455   ",
    "  223334444443333345  ",
    " 2223334444430##0445  ",
    " 2223333444430##03345 ",
    " 22233333444443344#45 ",
    " 12223333444444444444 ",
    " 1222233fghhhiiiiijj  ",
    " 122223#ghh#hii#hii#j ",
    " 122221#ghh#hii#hii#j ",
    " 11222#abbbccccccdddcb",
    " 11222#abccdddeeeeeddc",
    " 11222#abbbccccccdddcb",
    "  1122#ghh#hii#hii#j  ",
    "  11222#hh#hii#hii#j  ",
    "   11222ffgghhhhiiij  ",
    "    112233333344444   ",
    "      11122223333     ",
]
H_ROAR = H_HEAD[:13] + [" 11222#abccdddeeeeeddc"] * 4 + H_HEAD[14:]
H_FACE = [
    "  12334 ",
    " 1233445",
    " 1233444",
    " 1223344",
    " 122334 ",
    "  1gg34 ",
    "  11223 ",
    "   112  ",
]
# The knuckles it walks on are worn to the bone.
H_FIST = [
    "    2233444     ",
    "   22333344444  ",
    "  222333334444  ",
    " 122233333344445",
    " 122223333334444",
    "1122222333333344",
    "1hii1hii1iij1ijj",
    "1ghh1ghi1hii1hij",
    "0111011101110112",
    "0233023302330344",
    "0123012301230234",
    "0122012201220123",
    " 011 011 011 011",
]


class Hulk:
    n, foot, cell = 46, 44, 148

    def leg(self, f, hip, foot, dark):
        fx, fy = foot[0], self.foot - round(foot[1])
        tube(f, [hip, (max(hip[0], fx) + 3, (hip[1] + fy) / 2), (fx, fy - 3)], (6.0, 5.2, 4.0), "zb_rag", None, dark)
        f.g(round(fx) - 4, fy - 3, ["  12333  ", " 1223344 ", "122334445", "112223344"] if not dark else ["  11222  ", " 1122233 ", "111223334", "111122233"], "rot", rim=True)
        f.dot("bone", 4 - dark, *[(round(fx) + i, fy) for i in (0, 2, 4)])

    def arm(self, f, sh, fist, dark, bend, deg, flesh):
        l = max(12.0, math.hypot(fist[0] - sh[0], fist[1] - sh[1]) / 2 + 0.8)
        el = ik(sh, (fist[0], fist[1]), l, l, bend)
        a = math.atan2(fist[1] - el[1], fist[0] - el[0])
        ca, sa = math.cos(a), math.sin(a)
        tube(f, [sh, el], (8.0, 6.0), flesh, None, dark)
        tube(f, [el, (fist[0] - 3 * ca, fist[1] - 3 * sa)], (6.2, 7.0), flesh, None, dark)
        deg = round((math.degrees(a) - 90) / 45) * 45 if deg is None else deg
        pc = piece(lambda q: q.g(0, 0, H_FIST, flesh, "zb_dead", "bone"), (7.5, 5))
        if dark:
            pc.px = {k: (c[0], max(1, c[1] - 1)) for k, c in pc.px.items()}
        f.paint(pc.at(fist, deg))
        if not dark:
            P = lambda s, w: (el[0] + ca * s - sa * w, el[1] + sa * s + ca * w)
            if sh[1] < fist[1]:
                f.g(round(sh[0]) - 5, round(sh[1]) - 3, H_FACE, "rot", "rot", "red", rim=True)
                f.eye(round(sh[0]), round(sh[1]) - 1, "zombie")
            hull(f, [P(l - 12, -7.4), P(l - 6, -8), P(l - 6, 8), P(l - 12, 7.4)], "zb_iron", rust="beast_rust", eaten=0.35, seed=6)

    def rider(self, f, x, y, s, arm=True):
        """A dead man sunk to the waist in the hump, one arm hanging down it."""
        tube(f, [(x + 5, y + 13), (x + 2, y + 8)], (5.0, 4.2), "zb_rag", None, 0)
        f.dot("zb_rag", 1, *[(x + i, y + 9 + j) for j in (0, 2) for i in range(1, 5)])
        f.g(x - 5 + (s > 0), y - 1, H_FACE, "rot", "rot", "red", rim=True)
        f.eye(x + (s > 0), y + 1, "zombie")
        if arm:
            tube(f, [(x - 1, y + 7), (x - 5, y + 11), (x - 5 + s, y + 17)], (2.4, 2.0, 1.6), "rot", None, 0)
            f.g(round(x - 7 + s), round(y + 18), ["2334", "3334", "2.33", "..2."], "rot", rim=True)

    def gate(self, f, x, y):
        """Half a gate door for a breastplate, its ring still on it."""
        o = (x, y)
        hull(f, [(x, y), (x + 24, y), (x + 24, y + 13), (x + 19, y + 14), (x + 17, y + 19), (x + 10, y + 17), (x + 6, y + 20), (x + 1, y + 17)], "zb_gate", None, 0.2, "beast_rust", 0.26, 8, o)
        for i in (7, 16):
            f.dot("zb_gate", 0, *[(x + i, y + j) for j in range(1, 14)]); f.dot("zb_gate", 4, *[(x + i + 1, y + j) for j in range(1, 12)])
        f.box(x, y + 4, x + 24, y + 6, "zb_iron", lo=2, hi=4)
        f.dot("zb_iron", 5, *[(x + i, y + 4) for i in (3, 12, 21)])
        f.ball(x + 12, y + 10, 3, 3, "zb_gate", lo=0, hi=1, rim=False)
        for i in range(24):
            a = TAU * i / 24
            q = (round(x + 12 + 3.1 * math.cos(a)), round(y + 10 + 3.1 * math.sin(a)))
            f.dot("zb_rust", 4 if math.sin(a) < 0.2 else 3, q)
        f.dot("zb_rust", 5, (x + 12, y + 7), (x + 13, y + 7))

    def draw(self, d=(0, 0), near=(7, 37), far=(42, 35), feet=((18, 0), (29, 0)), head=(0, 0), roar=False, t=0.0, over=False, bend=(-1, -1), deg=0):
        f = Fig()
        dx, dy = d
        s = math.sin(TAU * t)
        o = (round(dx), round(dy))
        self.arm(f, (37 + dx, 16 + dy), far, 1, bend[1], deg, "rot")
        self.leg(f, (28 + dx * 0.6, 32 + dy), feet[1], 1)
        self.leg(f, (17 + dx * 0.6, 32 + dy), feet[0], 0)
        mass(f, [(20 + dx, 27 + dy, 13, 9), (16 + dx, 14 + dy, 13, 11), (30 + dx, 15 + dy, 12, 11)], "zb_dead", None, org=o)
        # the growth that holds them together
        for x, y, r in ((3, 9, 3.4), (17, 3.4, 3.6), (8, 6, 4.4), (13, 5, 3.4)):
            f.ball(x + dx, y + dy, r, r + (0.4 * s if r > 4 else 0), "purple", hi=4)
        f.ball(8 + dx, 5 + dy, 1.5, 1.5, "purple", lo=5, hi=5, rim=False)
        self.rider(f, round(7 + dx), round(-6 + dy), round(s), not over)
        for x, y, r in ((13.5, 5.5, 3.2), (4, 8.5, 2.4)):
            f.ball(x + dx, y + dy, r, r, "purple", hi=4)
        self.gate(f, round(15 + dx), round(18 + dy))
        hx, hy = round(16 + dx + head[0]), round(1 + dy + head[1])
        if not over:
            f.g(hx, hy, H_ROAR if roar else H_HEAD, "zb_dead", "fire", "bone", rim=True)
            f.eye(hx + 14, hy + 5, "zombie")
        self.arm(f, (9 + dx, 18 + dy), near, 0, bend[0], deg, "zb_dead")
        if over:
            f.g(hx, hy, H_ROAR if roar else H_HEAD, "zb_dead", "fire", "bone", rim=True)
            f.eye(hx + 14, hy + 5, "zombie")
        return f

    def anims(self):
        D = self.draw
        A = {"idle": [D(d=(0, (0, 1, 1, 0)[i]), head=(0, (0, 0, 1, 1)[i]), t=i / 4.0) for i in range(4)], "walk": []}
        for i in range(8):
            k = i / 8.0

            def swing(ph, c, r, up):
                q = (k + ph) % 1.0
                if q < 0.55:
                    return c + r * (1 - 2 * q / 0.55), 0
                u = (q - 0.55) / 0.45
                return c + r * (2 * u - 1), up * math.sin(math.pi * u)
            n, g = swing(0.0, 7, 5, 6), swing(0.5, 42, 5, 6)
            h, m = swing(0.6, 18, 3.6, 3), swing(0.1, 29, 3.6, 3)
            A["walk"].append(D(d=((1, 1, 0, 0, -1, -1, 0, 0)[i], (1, 0, -1, -1, 1, 0, -1, -1)[i]), near=(n[0], 37 - n[1] - (1 if i in (0, 4) else 0)), far=(g[0], 35 - g[1]), feet=(h, m), head=(0, (1, 1, 0, 0, 1, 1, 0, 0)[i]), t=k))
        A["wind"] = [D(d=(-2, -1), near=(-6, 16), far=(48, 12), head=(-1, -1), t=0.1, deg=None), D(d=(-4, -3), deg=None, near=(6, -14), far=(36, -13), head=(0, -2), roar=True, t=0.2, over=True)]
        A["hit"] = [D(d=(2, -2), near=(38, -10), far=(50, -5), head=(1, -1), roar=True, t=0.4, over=True, deg=None, feet=((18, 0), (31, 0))),
                    D(d=(7, 3), near=(45, 37), far=(57, 35), head=(2, 1), roar=True, t=0.6, feet=((19, 0), (32, 0))),
                    D(d=(7, 3), near=(45, 37), far=(57, 35), head=(2, 2), t=0.8, feet=((19, 0), (32, 0)))]
        A["rest"] = [D(d=(4, 1), near=(34, 37), far=(51, 35), head=(1, 1), t=0.9), D(d=(1, 0), near=(16, 37), far=(44, 35), t=1.0)]
        return A

    tip = (51, 42)


def build():
    for kind, b in (("brute", Brute()), ("thrall_brute", ThrallBrute()), ("bloater", Bloater()), ("hulk", Hulk())):
        PACK.add(kind, b.n, b.cell, b.anims(), b.tip)


# =================================================================================================
# EFFECTS: the bloater going off, and what it leaves on the floor.
# =================================================================================================
def splash(k):
    """The burst, k 0..5: a white flash, a crown of acid that opens, then drops and rags of skin."""
    c, px = 40, {}
    R, hole = (13, 21, 27, 30, 0, 0)[k], (0, 0, 13, 23, 0, 0)[k]
    for y in range(80):
        for x in range(80):
            dx, dy = x - c, (y - c) * 1.15
            r, a = math.hypot(dx, dy), math.atan2(dy, dx)
            wave = 0.55 * math.sin(7 * a + 0.8) + 0.3 * math.sin(11 * a + 2.1) + 0.15 * math.sin(4 * a)
            out, inn = R * (0.82 + 0.24 * wave), hole * (0.95 - 0.2 * wave)
            if inn <= r < out:
                u = (r - inn) / max(1.0, out - inn)
                px[x, y] = ("zb_acid", max(1, min(5, round((6.4, 5.4, 4.0, 3.2, 0, 0)[k] - 2.2 * u + (0.8 if dy < -abs(dx) * 0.3 and u > 0.7 else 0)))))
    f = Fig()
    f.px = px
    for i in range(16):
        a = TAU * (i + 0.6 * rnd(i, 1)) / 16
        far = (0, 15, 25, 31, 34, 36)[k] * (0.75 + 0.35 * rnd(i, 2))
        r = (0, 2.0, 2.2, 1.9, 1.4, 0.8)[k] * (0.6 + 0.6 * rnd(i, 3))
        if r > 0.45:
            x, y = c + math.cos(a) * far, c + math.sin(a) * far * 0.85 + max(0, k - 2) ** 2 * 0.6
            if i % 4 == 1 and k > 1:
                f.g(round(x) - 2, round(y) - 1, [["234 ", "1233", " 12 "], [" 23", "123", "12 "]][(i + k) % 2], "rot" if i % 8 == 1 else "dusk", rim=True)
            else:
                f.ball(x, y, max(0.7, r), max(0.7, r), "zb_acid", lo=3 if k < 4 else 2, hi=5 if k < 4 else 4, rim=False)
    return fx.lined({(round(x), round(y)): v for (x, y), v in f.px.items()})


def pool(k):
    """The puddle, k 0..6: it runs out, seethes for four frames, then dries in patches."""
    px, c = {}, (28, 16)
    R = (0.6, 0.94, 1.0, 1.0, 0.97, 0.9, 0.72)[k]
    for y in range(56):
        for x in range(56):
            u, v = (x - c[0]) / (25 * R), (y - c[1]) / (12.5 * R)
            a = math.atan2(v, u)
            r = math.hypot(u, v) / (0.86 + 0.09 * math.sin(5 * a + 1) + 0.05 * math.sin(9 * a))
            if r > 1 or (k > 4 and rnd((x + (y // 3) % 2 * 2) // 4, y // 3, 5) < 0.16 + (k - 4) * 0.2):
                continue
            px[x, y] = ("zb_acid", 1 if r > 0.9 else 2 if r > 0.62 else 3 if r > 0.25 or k > 4 else 4)
    if 0 < k < 5:
        for i in range(5):
            q = (k - 1 + i) % 4
            x, y = c[0] + round((rnd(i, 9) - 0.5) * 34), c[1] + round((rnd(i, 4) - 0.5) * 13)
            if q == 3:
                px.update({(x + a, y + b): ("zb_acid", 4) for a, b in ((-2, 0), (2, 0), (-1, -1), (1, -1), (0, 1))})
            else:
                px.update({(x + a, y - b): ("zb_acid", 5 if b == q // 2 else 4) for a in range(-(q > 0), 1 + (q > 1)) for b in range(1 + q // 2)})
    return fx.lined({(x, y + 12): v for (x, y), v in px.items()})


def build_fx():
    fx.sheet("zb_burst", 80, [[splash(k) for k in range(6)]])
    fx.sheet("zb_pool", 56, [[pool(k) for k in range(7)]])
