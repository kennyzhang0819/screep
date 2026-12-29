"""Two small plants and what each grows into after some rounds: the Sapling and the Oldwood (khaki bark, fresh leaf, a slab
of bark for a shield, sap in a split of the trunk), the Snaptrap and the Maneater (yellow-green lobes, red inside, a drop
of nectar). All at their final size: a part is drawn once per tilt (`once`) and only moved. See docs/rich-style.md."""
import functools, math
import core, fx
from core import rnd
from beast_titan_brush import Place, fill
from kit import spline, stroke
from plants import AMBER, BARK, MOSS, crescent
from unit_ground_brush import Iron, add

core.RAMPS.update({
    "grown_bark": ["#1f1813", "#46382a", "#75603c", "#a78b52", "#d6bd7c", "#f6eab8"],
    "grown_leaf": ["#0f2a16", "#1f5628", "#3a8733", "#6cba42", "#b3e163", "#f0fbae"],
    "grown_trap": ["#1c2a10", "#3f5a18", "#6d8a22", "#a6b836", "#dadc6c", "#faf7ba"],
    "grown_tooth": ["#2b1b16", "#7d6a45", "#b9a570", "#e2d3a0", "#f6eecb", "#fffdf0"],
    "grown_maw":  ["#2a0711", "#5c1022", "#9c1f34", "#d93f4c", "#f9806f", "#ffc9a4"],
})
WOOD, LEAF, TRAP, MAW, TOOTH = "grown_bark", "grown_leaf", "grown_trap", "grown_maw", "grown_tooth"
TAU = math.tau


class Part(Iron):
    def paint(self, cells, rim=True):
        self.lay(cells, 9 if rim else 0)


def once(fn):
    @functools.lru_cache(None)
    def made(*a):
        s = Part()
        fn(s, *a)
        return s
    return made


def ridges(L, R, seed=0, lane=2.6, plate=6.0):
    """Bark in plates that run along a limb of length L and half width R, dark furrows between them."""
    def tex(x, y, u, v):
        a = (v + 1) * R / lane + 0.35 * math.sin(u * L * 0.5 + seed)
        i = math.floor(a)
        b = u * L / plate + rnd(i, seed, 3)
        if a - i < 0.36:
            return -1.2
        if (b % 1) * plate < 1:
            return -0.9
        return 0.8 if rnd(i, int(b), seed) > 0.7 else 0.0
    return tex


def wood(s, pts, w, ramp=WOOD, dark=0.0, seed=0, lane=2.6, plate=6.0, rim=True):
    L = sum(math.dist(a, b) for a, b in zip(pts, pts[1:]))
    stroke(s, pts, w, ramp, 2.7 - dark, 1.3, 0.0, tex=ridges(L, max(w), seed, lane, plate), rim=rim)


def leaf(s, x, y, deg, L, W, step=3, ramp=LEAF, bend=0.0):
    """One leaf: the half toward the light a step up, a dark vein if it is wide enough."""
    a = math.radians(deg)
    c, n = math.cos(a), math.sin(a)
    out = {}
    R = int(L + W + abs(bend) + 2)
    for Y in range(round(y) - R, round(y) + R + 1):
        for X in range(round(x) - R, round(x) + R + 1):
            u = ((X - x) * c + (Y - y) * n) / L
            if not -0.05 <= u <= 1:
                continue
            u = max(u, 0)
            v = -(X - x) * n + (Y - y) * c - bend * u * u
            half = max(0.55, W / 2 * math.sin(math.pi * u ** 0.75) ** 0.8)
            if abs(v) > half:
                continue
            up = v * c < 0 if abs(c) > 0.3 else v * n > 0
            st = step + (1 if up else 0) - (1 if abs(v) < 0.5 and W >= 4 and 0.1 < u < 0.8 else 0)
            out[X, Y] = (ramp, max(1, min(5, st)))
    s.lay(out, 9)


# =================================================================================================
# THE OLDWOOD
# =================================================================================================
@once
def clump(s, rx, ry, low, high, seed):
    """A cloud of leaves that lie like shingles and fall outward from its top."""
    pts = [(rx * math.cos(i * TAU / 20) * (0.92 + 0.12 * (i % 2)), ry * math.sin(i * TAU / 20) * (0.92 + 0.12 * (i % 2))) for i in range(20)]
    s.pelt(Place(), pts, LEAF, lambda x, y: math.degrees(math.atan2(y + ry * 1.15, x * 0.9)), lambda x, y: 0.5 - 0.7 * y / ry + 0.15 * x / rx, (low, high), 4.6, 3.6, 2.9, seed)


@once
def old_leg(s, x, lift, far):
    hip, foot = (27.0, 28) if far else (20.0, 28.6), (x, 42.0 - lift)
    knee = ((hip[0] + foot[0]) / 2 + (1.8 if far else -1.6), 35.0 - lift * 0.6)
    d = 0.9 if far else 0.0
    for i, q in enumerate((-5.6, 7, 2.2)):
        wood(s, [(foot[0], foot[1] - 2), (foot[0] + q * 0.6, foot[1]), (foot[0] + q, foot[1] + 2.4)], (2.8, 2.2, 1.0), dark=d - 0.1, seed=i)
    wood(s, [hip, knee, foot], (5.6, 4.6, 4.0), dark=d - 0.1, seed=4 + far, rim=False)


@once
def old_trunk(s):
    for pts, w in (([(17, 16), (9, 9), (3, 6)], (3.4, 2.4, 1.4)), ([(20, 13), (17, 4), (12, -4)], (3.4, 2.4, 1.4)), ([(26, 10), (28, 2), (25, -6)], (3.4, 2.6, 1.4)), ([(28, 11), (34, 5), (38, 2)], (3.0, 2.2, 1.2))):
        wood(s, pts, w, dark=0.7)
    wood(s, [(23.6, 30), (22, 25), (21.4, 18), (25, 11.6)], (6.4, 7.6, 11.6, 8.4), dark=-0.2, seed=2, lane=3.0, plate=7)
    # the hollow, and the ledge over it
    s.plate([(26, 13), (30.4, 13), (32, 17), (31.4, 23), (29, 27), (26.4, 23), (25, 18)], WOOD, 1)
    s.light([(27, 15), (30, 15), (31, 18), (30, 22.6), (28.6, 25), (27.4, 21), (26.4, 18)], AMBER)
    wood(s, [(21, 12.4), (28, 10.8), (34.6, 14.6)], (2.6, 3.0, 1.6), dark=-0.5, seed=9)
    for i, a in enumerate(((28, 27), (28, 28), (27, 29), (27, 30), (27, 31), (28, 32))):
        s.dots(AMBER, 4 if i < 2 else 3, a)


@once
def old_shield(s, tilt):
    X = Place((0, 0), tilt)
    s.plate([(-5, -11), (-2, -14), (3, -13.4), (6, -10), (5.2, -2), (6.4, 7), (4, 12), (0.6, 14), (-4, 12.4), (-6, 5), (-5, -2)], WOOD, 3, X=X, fold=((1, -14), (1.6, 14)))
    for pts in (((-2.6, -11), (-3, -4), (-2.4, 2)), ((-3, 5), (-2, 11)), ((0.6, -12), (1, -5)), ((1, -2), (0.4, 5), (1.2, 12)), ((3.6, -10), (3.2, -3)), ((3.4, 1), (4, 9))):
        s.crack(X, *pts)
    for x, y, d in ((-4, -9, 80), (-1.4, -11.4, 96), (1.6, -11.6, 84), (4.4, -9.6, 100), (-4.6, -5, 90)):
        s.tuft(X, (x, y - 2.4), d, 5.4 if x < 2 else 4, 3.6, MOSS, 3)


@once
def old_fist(s, tilt):
    """A burl of a fist: a lumpy back, root fingers curled in under it, a thumb across them."""
    X = Place((0, 0), tilt)
    P = lambda *pts: [X(p) for p in pts]
    wood(s, P((-0.6, -5.4), (0, -1), (0, 1.6)), (4.4, 7.0, 6.2), dark=0.1, seed=11, lane=3.4, plate=5)
    for i, (x, y, h) in enumerate(((-5, 2.4, 2.4), (-1.8, 3.4, 3.0), (1.6, 3.4, 3.4), (4.8, 2.2, 3.0))):
        stroke(s, P((x, y - h + 0.6), (x + 0.5, y), (x + 0.2, y + h - 0.4)), (1.5, 1.9, 1.3), WOOD, 2.9, 1.6, -0.9)
    stroke(s, P((6.6, -3.6), (8, -0.4), (5.4, 2.0)), (1.9, 1.8, 1.0), WOOD, 3.2, 1.4, 0.2)
    s.tuft(X, (-4.8, -4.6), 50, 4.6, 3, MOSS, 2); s.tuft(X, (-1.8, -5.6), 70, 3.6, 2.6, MOSS, 3)


@once
def old_arm(s, elbow, hand):
    wood(s, [(13, 15.4), elbow, hand], (5.8, 4.0, 3.4), dark=-0.2, seed=5, lane=2.8)


@once
def old_far_arm(s, hand):
    wood(s, [(31, 16), ((31 + hand[0]) / 2 + 1, (16 + hand[1]) / 2 + 3), hand], (4.0, 3.2, 2.8), dark=0.9, seed=6)


CROWN = ((-1, 10, 6.6, 5, 1, 3, 1), (41, 1, 6, 4.8, 1, 3, 2), (24, -9, 8.6, 5.8, 1, 3, 3), (7, -2, 7.8, 6.2, 1, 3, 4), (34, -4, 7.2, 5.6, 1, 4, 5), (20, 3, 9.6, 6.8, 1, 4, 6))


def oldwood(d=(0, 0), feet=((16, 0), (33, 0)), sway=(0,) * 6, elbow=(3, 23), fist=(2, 35), roll=0, shield=(41, 27), tilt=0):
    s = Part()
    dx, dy = d

    def leaves(*which):
        for i in which:
            x, y, *c = CROWN[i]
            s.stamp(clump(*c), (x + dx + sway[i], y + dy))
    s.stamp(old_leg(feet[1][0], feet[1][1], True))
    leaves(0, 1)
    s.stamp(old_far_arm((shield[0] - 1, shield[1])), d)
    s.stamp(old_shield(tilt), (shield[0] + dx, shield[1] + dy))
    s.stamp(old_leg(feet[0][0], feet[0][1], False))
    s.stamp(old_trunk(), d)
    leaves(2, 3, 4, 5)
    s.stamp(old_arm(elbow, fist), d)
    s.stamp(clump(5.4, 4.0, 1, 3, 8), (13 + dx, 12 + dy))
    s.stamp(old_fist(roll), (fist[0] + dx, fist[1] + dy))
    return Part({q: c for q, c in s.px.items() if q[1] < 46})


# =================================================================================================
# THE MANEATER, and the lobes it shares with the Snaptrap
# =================================================================================================
@once
def lobe(s, L, H, deg, low, teeth):
    """Half of a trap, hinged at (0, 0) and pointing right: a ribbed shell, a red lining, long bristles on its lip."""
    k = -1 if low else 1  # the lower one is the same, the other way up
    X = Place((0, 0), deg)
    out = {}
    R = int(L + H + 3)
    a = math.radians(deg)
    c, n = math.cos(a), math.sin(a)
    lip = 0.30 * H
    for Y in range(-R, R + 1):
        for X_ in range(-R, R + 1):
            x, y = X_ * c + Y * n, (-X_ * n + Y * c) * k  # y < 0 is the shell's side
            if not -0.06 * L <= x <= L:
                continue
            q = max(0.0, x / L)
            top = -H * (max(0.0, 1 - abs(q * 1.94 - 0.94) ** 2.4) ** 0.6)
            under = lip * math.sin(math.pi * q) * 0.9
            if not top - 0.3 <= y <= under + 0.2:
                continue
            v = (y - top) / max(1.0, under - top)
            red = max(2.4, 0.58 * H * math.sin(math.pi * min(1, q * 0.9 + 0.1)) ** 0.5)
            if y > under - red and 0.04 < q < 0.97:
                st = 1 if y < under - red + 0.9 else 4 if y > under - 1 else 3
                if st == 3 and L > 14 and rnd(math.floor(x / 2), math.floor(y), 5) < 0.25:
                    st = 2
                out[X_, Y] = (MAW, st)
            else:
                world = -(c * (y * k)) if not low else 0
                st = 3.4 - 1.5 * v if not low else 2.4 - 0.9 * (1 - v)
                rib = (x * 0.9 + y * 0.45) % (3.6 if L > 14 else 3.0)
                out[X_, Y] = (TRAP, max(1, min(4, round(st + (0.7 if v < 0.2 and not low else 0) - (1.0 if rib < 0.9 else 0)))))
    for i in range(teeth):
        q = (i + 0.9) / teeth
        x, y = L * (0.14 + 0.82 * q), lip * math.sin(math.pi * (0.14 + 0.82 * q)) * 0.9 - (0.6 if L > 14 else 0)
        l = (0.29 if (i + low) % 2 else 0.18) * L * (1 if L > 14 else 0.8)
        d, e = math.radians(96 - 62 * q ** 2) * k, math.radians(80 - 74 * q ** 2) * k
        s.spine(X, [(x, y * k), (x + l * .5 * math.cos(d), y * k + l * .5 * math.sin(d)), (x + l * .5 * (math.cos(d) + math.cos(e)), y * k + l * .5 * (math.sin(d) + math.sin(e)))], 1.8 if L > 14 else 1.0, 0.7, TOOTH, 3, 4)
    s.lay(out, 0)


@once
def gullet(s, L, up, down):
    """The dark between two lobes, and the drop of nectar that lures them in."""
    P = lambda d, l: (l * math.cos(math.radians(d)), l * math.sin(math.radians(d)))
    s.flat(Place(), [(-0.5, 0), P(up, L * .62), P((up + down) / 2, L * .5), P(down, L * .62)], MAW, 1)


def trap(L, H, up, down, teeth, drop=None):
    s = Part()
    if down - up > 14:
        s.stamp(gullet(L, up, down))
    halves = [lobe(L, H, up, False, teeth), lobe(L, H * 0.8, down, True, teeth)]
    for half in halves if down - up > 24 else halves[::-1]:  # shut, the upper one's bristles bar the lower
        s.stamp(half)
    if drop and down - up > 40:
        a = math.radians((up + down) / 2)
        x, y = L * 0.42 * math.cos(a), L * 0.42 * math.sin(a)
        s.rows_of_letters(Place(), (x - 1, y - 1), ["45", "34", "23"], AMBER)
    return s


@once
def belly(s, stir):
    """A pitcher, half clear: a ribbed skin at its edges, amber light within, and what is left of somebody."""
    line = [(12, 9), (11, 14), (11, 19.6), (12, 23.4)]
    stroke(s, line, (5.0, 8.0, 10.4, 8.4), TRAP, 2.5, 1.2, 0, tex=lambda x, y, u, v: -1.0 if (v * 4.6 + 0.2) % 1 < 0.3 else 0.0)
    px = {}
    for y in range(8, 34):
        for x in range(0, 26):
            u, v = (x - 11.6) / 8.6, (y - 20) / 9.4
            d = math.hypot(u, v)
            if d > 1:
                continue
            if v < -0.5 + 0.08 * math.sin(x * 0.9):  # air over the juice
                px[x, y] = (AMBER, 1)
            else:
                px[x, y] = (AMBER, max(1, min(4, round(4.7 - 2.7 * d + 0.4 * v))))
    s.lay(px, 9)
    # a bone and a scrap of somebody, going soft
    for y, row in enumerate((".oo.....", "ooo.....", "oooo....", "...oo...", "....oo..", ".....ooo", ".....ooo", "....oo..")):
        for x, c in enumerate(row):
            if c == "o":
                s.dots(MAW, 1, (x + 8, y + 17))
    s.dots(MAW, 1, (15, 18), (16, 18), (16, 19), (6, 24), (7, 24), (7, 25))
    for i, (x, y) in enumerate(((14, 19), (6, 21), (17, 24), (10, 24))):
        s.dots(AMBER, 5, (x, y - (i + stir) % 3))
    for pts, st in (([(17.4, 10), (19, 18), (17, 28)], 2.0), ([(6, 10), (4.4, 18), (6.4, 28)], 3.0)):  # veins over the glass
        stroke(s, pts, (0.5, 0.5, 0.5), TRAP, st, rim=False)


@once
def lip(s):
    """The pitcher's rolled rim, ribbed red."""
    stroke(s, [(4.8, 8.6), (12, 10.4), (19.2, 8)], (1.5, 2.1, 1.5), MAW, 3.0, 1.4, 0, tex=lambda x, y, u, v: -1.2 if x % 3 == 0 else 0)


@once
def root(s, pts, dark, seed):
    wood(s, list(pts), (2.7, 2.2, 1.6, 0.8), BARK, dark, seed, 2.4, 5)


@once
def neck(s, pts, lump=-1.0):
    """The stem, a leaf at each joint; `lump`: how far down it a swallowed bite has come."""
    L = sum(math.dist(a, b) for a, b in zip(pts, pts[1:]))
    w = lambda u: 3.2 - 0.7 * math.sin(math.pi * u) + 2.0 * max(0.0, 1 - abs(u - 1 + lump) * 5)
    line = spline(pts)
    for u, turn, l in ((0.28, -150, 6), (0.5, -128, 6.5), (0.74, -112, 6)):
        i = int(u * (len(line) - 2))
        a, b = line[i], line[i + 1]
        d = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        leaf(s, a[0] + 1.6 * math.cos(math.radians(d - 90)), a[1] + 1.6 * math.sin(math.radians(d - 90)), d + turn, l, 3.6, 3, LEAF)
    stroke(s, list(pts), w, TRAP, 2.6, 1.5, 0, tex=lambda x, y, u, v: -1.0 if (u * L) % 4.4 < 1 and v > -0.5 else 0.0)


@once
def collar(s, deg):
    X = Place((0, 0), deg)
    for d, l in ((-118, 7), (-150, 8), (178, 7.4), (146, 7), (112, 6)):
        q = X((0, 0))
        leaf(s, q[0], q[1], d + deg, l, 4.0, 2 if d > 120 or d == 112 else 3, LEAF)


@once
def tendril(s, pts):
    stroke(s, list(pts), (1.4, 1.1, 1.0), TRAP, 2.4, 1.2, 0)


def maneater(d=(0, 0), nk=((11, 8), (7, 0), (12, -8), (20, -6)), lump=-1.0, aim=8, up=-28, down=30, stir=0, a=((24, 14), -10, 50), b=((-1, 4), -48, 50), feet=(0, 0, 0, 0)):
    s = Part()
    dx, dy = d
    at = lambda p: (p[0] + dx, p[1] + dy)
    for i, (x, h) in enumerate(((30, 0), (-5, 0))):
        x += feet[i + 2]
        s.stamp(root(((13, 25), ((13 + x) / 2, 25.6), (x - (3 if i == 0 else -3), 29), (x, 32)), 0.9, i))
    (hx, hy), hd, gape = b
    s.stamp(tendril(((7, 13), (-1, 14), (hx, hy))), d)
    side(s, at((hx, hy)), hd, gape)
    s.stamp(belly(stir), d)
    s.stamp(neck(nk, lump), d)
    s.stamp(lip(), d)
    for i, x in enumerate((2, 23, 12)):
        x += feet[i] if i < 2 else 0
        s.stamp(root(((8 + i * 6 if i < 2 else 12, 29), ((12 + x) / 2, 29), (x + (2.4 if i == 0 else -2 if i == 1 else 0), 30.6), (x, 32.6)), -0.2, 4 + i))
    (hx, hy), hd, gape = a
    s.stamp(tendril(((17, 16), (22, 20), (hx, hy))), d)
    side(s, at((hx, hy)), hd, gape)
    h = at(nk[-1])
    s.stamp(collar(aim), h)
    s.stamp(trap(18, 9.4, aim + up, aim + down, 6), h)
    return s


def side(s, at, deg, gape):
    s.stamp(trap(9, 4.8, deg - gape / 2, deg + gape / 2, 3), at)


# =================================================================================================
# THE SAPLING
# =================================================================================================
@once
def sap_leg(s, x, lift, far):
    hip = (10.0, 12.6) if far else (8.4, 12.8)
    d = 1.0 if far else 0.0
    stroke(s, [hip, ((hip[0] + x) / 2 + (0.8 if far else -0.8), 16 - lift * 0.5), (x, 18 - lift)], (1.2, 0.8, 0.8), WOOD, 3.0 - d, 1.2, 0)
    stroke(s, [(x - 1, 19 - lift), (x, 18.4 - lift), (x + 2, 19 - lift)], (0.5, 0.5, 0.5), WOOD, 3.0 - d, 1.0, 0, rim=False)


@once
def sap_trunk(s):
    stroke(s, [(9.4, 13.4), (8.6, 10.6), (9.4, 7), (10.4, 3.6)], (1.6, 2.0, 2.4, 1.7), WOOD, 3.1, 1.2, 0.2, tex=ridges(12, 2.4, 3, 1.9, 5))
    for y, x in ((6, 11), (7, 10), (8, 10), (9, 10), (10, 9)):
        s.dots(AMBER, 5 if y in (7, 8) else 4 if y in (6, 9) else 3, (x, y))
    s.dots(WOOD, 1, (11, 5), (9, 11), (9, 8), (9, 7), (11, 8), (10, 10))


@once
def sap_leaf(s, i, sway):
    deg, L, W, st = ((-198, 7.4, 4.2, 2), (-12, 7.6, 4.2, 2), (-153, 9.6, 5, 3), (-46, 9.0, 5, 3), (-100, 9, 5, 3))[i]
    leaf(s, 0, 0, deg + sway, L, W, st, LEAF, 1.2 if deg < -90 else -1.2)


@once
def sap_shield(s, tilt):
    X = Place((0, 0), tilt)
    s.plate([(-2.4, -4.4), (-0.6, -6), (1.6, -5.4), (3, -3.6), (2.6, 0), (3.2, 3), (1.6, 5.4), (-0.6, 5.6), (-2.6, 3), (-2.2, 0)], WOOD, 3, X=X, fold=((0.4, -6), (0.6, 5.6)))
    s.crack(X, (-0.8, -4), (-1, 0)); s.crack(X, (1.4, -1), (1.2, 3))
    s.tuft(X, (-1.6, -5.6), 70, 3.4, 2.4, MOSS, 3); s.tuft(X, (1, -6), 76, 2.6, 2.4, MOSS, 3)


@once
def sap_arm(s, hand, far):
    a = (10.4, 9.6) if far else (7.6, 9.8)
    stroke(s, [a, ((a[0] + hand[0]) / 2 - (0 if far else 0.6), (a[1] + hand[1]) / 2 + 1.0), hand], (1.0, 0.8, 0.7), WOOD, 2.2 if far else 3.0, 1.0, 0)
    if not far:
        s.dots(WOOD, 4, (hand[0] - 1, hand[1] + 1), (hand[0] + 1, hand[1] + 1))


def sapling(d=(0, 0), feet=((6, 0), (12, 0)), sway=(0,) * 5, hand=(2, 11), shield=(16, 11), tilt=0):
    s = Part()
    dx, dy = d
    s.stamp(sap_leg(feet[1][0], feet[1][1], True))
    for i in range(3):
        s.stamp(sap_leaf(i, sway[i]), (10 + dx, 4 + dy))
    s.stamp(sap_leg(feet[0][0], feet[0][1], False))
    s.stamp(sap_arm((shield[0] - 1, shield[1]), True), d)
    s.stamp(sap_trunk(), d)
    for i in (3, 4):
        s.stamp(sap_leaf(i, sway[i]), (10 + dx, 4 + dy))
    s.stamp(sap_shield(tilt), (shield[0] + dx, shield[1] + dy))
    s.stamp(sap_arm(hand, False), d)
    return s


# =================================================================================================
# THE SNAPTRAP
# =================================================================================================
@once
def snap_root(s, x0, y0, x, lift, dark):
    stroke(s, [(x0, y0), ((x0 + x) / 2 + (x - x0) * 0.3, (y0 + 13.6 - lift * 0.4) / 2), (x, 17 - lift)], (1.3, 1.1, 0.6), BARK, 2.9 - dark, 1.2, 0)


@once
def snap_stem(s, pts):
    stroke(s, list(pts), (2.0, 1.4, 1.2), TRAP, 2.6, 1.3, 0)


@once
def snap_leaves(s, sway):
    leaf(s, 6, 13, 196 + sway, 6, 3.4, 3, LEAF)
    leaf(s, 8, 13, -20 - sway, 5, 3.2, 3, LEAF)


def snaptrap(d=(0, 0), feet=((3, 0), (8, 0), (12, 0)), head=(7, 5.4), bow=(3.4, 10), aim=-42, up=-36, down=36, sway=0):
    s = Part()
    dx, dy = d
    s.stamp(snap_root(8, 13 + dy, feet[1][0], feet[1][1], 0.9))
    s.stamp(snap_stem(((7, 14), bow, head)), d)
    s.stamp(snap_root(6.4, 13 + dy, feet[0][0], feet[0][1], 0))
    s.stamp(snap_root(8, 13 + dy, feet[2][0], feet[2][1], 0))
    s.stamp(snap_leaves(sway), d)
    s.stamp(trap(9.4, 4.4, aim + up, aim + down, 3, True), (head[0] + dx, head[1] + dy))
    return s


# =================================================================================================
# HOW THEY MOVE
# =================================================================================================
def pace(k, x, reach, high):
    """A foot at `k` of its stride: back along the ground, then forward through the air."""
    k %= 1.0
    if k < 0.5:
        return round(x + reach * (1 - 4 * k)), 0
    return round(x + reach * (4 * k - 3)), round(high * math.sin(math.pi * (k * 2 - 1)))


def beat(k, by, late=0.0):
    return round(by * math.sin(TAU * (k - late)))


def sapling_moves():
    D = sapling
    wave = lambda k, by: tuple(beat(k, by, 0.12 * i) for i in range(5))
    walk = []
    for i in range(8):
        k = i / 8
        walk.append(D((0, -(i % 4 in (2, 3))), (pace(k, 6, 2.6, 2.4), pace(k + 0.5, 12, 2.6, 2.4)), wave(k, 5), (2 + beat(k, 1), 11 + beat(k, 1, .25)), (16, 11 - (i % 4 == 3))))
    back, out = ((5, 0), (12, 0)), ((6, 0), (15, 0))
    return {
        "idle": [D(sway=wave(i / 4, 3), hand=(2, 11 + (i == 2)), shield=(16, 11 + (i in (2, 3)))) for i in range(4)],
        "walk": walk,
        "wind": [D((-1, 0), back, (3, 4, 3, 5, 4), (3, 7), (14, 10), -10), D((-2, 1), back, (5, 7, 5, 8, 6), (5, 5), (12, 10), -18)],
        "hit": [D((2, 0), out, (-6, -10, -7, -14, -10), (1, 13), (19, 9), 14), D((3, 0), out, (-9, -13, -9, -17, -13), (0, 12), (19, 10), 10), D((1, 0), out, (4, 3, 4, 3, 4), (1, 11), (17, 11), 4)],
    }


def snaptrap_moves():
    D = snaptrap
    hop = []
    for y, lift, x, nod, sway in ((1, 0, 0, 0, 0), (-1, 0, -1, -4, -10), (-3, 1, -1, -6, -16), (-4, 2, 1, 2, -8), (-2, 1, 2, 6, 10), (1, 0, 1, 4, 14)):
        hop.append(D((0, y), ((3 + x, lift), (8 + x, max(0, lift - 1)), (12 + x, lift)), (7, 5.4), (3.4 - (y < -2) * 0.8, 10), -42 + nod, sway=sway))
    return {
        "idle": [D(), D(sway=-6, up=-38, down=38), D((0, 1), sway=-4, up=-38, down=38), D((0, 1), sway=4)],
        "walk": hop,
        "wind": [D((-1, 0), head=(6, 5), bow=(2.6, 10), aim=-46, up=-46, down=44, sway=-8), D((-2, 1), head=(5, 5), bow=(1.6, 10), aim=-50, up=-58, down=54, sway=-14)],
        "hit": [D((2, 0), head=(11, 6), bow=(6, 9), aim=2, up=-7, down=7, sway=14), D((3, 1), head=(11, 7), bow=(6, 9), aim=10, up=-5, down=5, sway=10), D((1, 0), head=(9, 6), bow=(5, 9.6), aim=-10, up=-10, down=10, sway=4)],
        "rest": [D(head=(7, 5), aim=-30, up=-10, down=10), D(aim=-38, up=-24, down=24)],
    }


def oldwood_moves():
    D = oldwood
    wave = lambda k, by=1: tuple(beat(k, by, 0.13 * i) for i in (0, 3, 1, 0, 2, 1))
    walk = []
    for i in range(8):
        k = i / 8
        up = -(i % 4 in (2, 3))
        a = beat(k, 3, 0.1)
        walk.append(D((0, up), (pace(k, 16, 4, 4), pace(k + 0.5, 32, 4, 4)), wave(k), (3 + a / 2, 23), (2 + a, 35 - (abs(a) > 2)), -a * 3, (41 - beat(k, 1), 27), 0))
    out = ((14, 0), (36, 0))
    return {
        "idle": [D(sway=wave(i / 6)) if i < 3 else D((0, 1), sway=wave(i / 6), fist=(2, 34 + (i == 3))) for i in range(6)],
        "walk": walk,
        "wind": [D((-1, 0), sway=(1, 1, 1, 0, 1, 1), elbow=(-3, 16), fist=(-9, 25), roll=50, shield=(40, 26), tilt=-4), D((-3, 0), sway=(1, 1, 1, 0, 1, 1), elbow=(-4, 8), fist=(-6, -4), roll=140, shield=(39, 25), tilt=-8), D((-4, 1), sway=(1, 1, 2, 1, 2, 1), elbow=(0, 5), fist=(2, -10), roll=165, shield=(38, 25), tilt=-10)],
        "hit": [D((3, 1), out, (-2, -1, -2, -2, -2, -1), (25, 7), (41, 9), -95, (39, 30), 4), D((5, 2), out, (-2, -2, -2, -1, -2, -2), (25, 28), (42, 35), -55, (38, 25), 6), D((3, 1), out, (0, 0, 1, 0, 1, 1), (17, 28), (30, 37), -30, (39, 26), 3)],
        "rest": [D((1, 0), sway=(1, 1, 0, 1, 0, 0), elbow=(7, 25), fist=(12, 36), roll=-10, shield=(40, 27), tilt=2)],
    }


def maneater_moves():
    D = maneater
    side_a = lambda k, g=50: ((24, 14 + beat(k, 1)), -10 + beat(k, 6, .2), g)
    side_b = lambda k, g=50: ((-1 + beat(k, 1, .3), 4), -48 + beat(k, 6, .5), g)
    rest = ((11, 8), (7, 0), (12, -8), (20, -6))
    walk = []
    for i in range(8):
        k = i / 8
        x, y = beat(k, 1), -(i % 4 in (1, 2))
        pull = lambda late: round(3 * math.cos(TAU * (k + late)))
        walk.append(D((x, 0), ((11, 8), (7, y), (12 + x, -8 + y), (20 + x, -6 + y)), stir=i % 3, aim=8 + beat(k, 3, .1), a=side_a(k), b=side_b(k), feet=(pull(0), pull(.5), pull(.25), pull(.75))))
    deep = ((11, 8), (13, -3), (21, -6), (28, 1))
    up = ((11, 8), (7, 0), (10, -9), (17, -10))
    return {
        "idle": [D(((0, 0)), rest if i < 3 else ((11, 8), (7, 1), (12, -7), (20, -5)), stir=i // 2, a=side_a(i / 6), b=side_b(i / 6)) for i in range(6)],
        "walk": walk,
        "wind": [D((-1, 0), ((11, 8), (5, 0), (8, -10), (16, -10)), aim=-10, up=-36, down=36, a=side_a(0, 60), b=side_b(0, 60)), D((-2, 0), ((11, 8), (4, -1), (6, -12), (13, -14)), aim=-24, up=-44, down=44, stir=1, a=((23, 12), -26, 74), b=((-2, 3), -60, 74))],
        "hit": [D((2, 0), deep, aim=30, up=-26, down=22, a=((25, 24), 10, 26), b=((2, 2), -30, 20), feet=(0, 2, 2, 0)), D((3, 0), ((11, 8), (14, -2), (22, -4), (28, 4)), aim=44, up=-9, down=8, stir=1, a=((25, 25), 14, 26), b=((3, 3), -26, 12), feet=(0, 2, 2, 0)), D((1, 0), ((11, 8), (10, -2), (17, -7), (25, -3)), aim=26, up=-9, down=8, stir=2, a=side_a(0, 30), b=side_b(0, 30), feet=(0, 1, 1, 0))],
        "rest": [D((0, 0), up, lump, aim, -9, 8, i % 3, side_a(i / 5, 36), side_b(i / 5, 36)) for i, (lump, aim) in enumerate(((0.14, -40), (0.36, -46), (0.6, -40), (0.84, -24)))] + [D((0, 0), rest, aim=2, up=-18, down=20, stir=1)],
    }


# =================================================================================================
def build():
    add("sapling", 1.0, 20, sapling_moves(), (18, 11))
    add("snaptrap", 1.0, 18, snaptrap_moves(), (16, 6))
    add("oldwood", 1.0, 46, oldwood_moves(), (42, 30))
    add("maneater", 1.0, 34, maneater_moves(), (34, 6))


def build_fx():
    """What their blows leave: two rows of teeth that shut, and a shove or a slam of bark with leaves off it. Rows as in cut_plants."""
    c, m, rows = 49, 24, []
    for R, T in ((9, 4), (15, 7)):
        for deg in fx.DIRS:
            a = math.radians(deg)
            ca, sa = math.cos(a), math.sin(a)
            row = []
            for k in range(6):
                px, gap = {}, (7, 3, 0, 0, 0.6, 1.4)[k] * R / 9
                for Y in range(c):
                    for X in range(c):
                        x, y = (X - m) * ca + (Y - m) * sa, -(X - m) * sa + (Y - m) * ca
                        q = x / R
                        if abs(q) > 1:
                            continue
                        low = y > 0
                        gum = gap + T * 0.9 * math.sqrt(1 - q * q) + 0.6
                        s = abs(y)
                        if k > 2 and fx.dither(X, Y) > (0.72, 0.42, 0.18)[k - 3]:
                            continue
                        w = R / 4.5
                        tooth = abs(((x / w + (0.5 if low else 0)) % 1) - 0.5) * 2  # 1 between two, 0 on its point
                        if gum <= s < gum + (2.4 if R > 10 else 1.8):
                            px[X, Y] = (MAW, 4 if s < gum + 1 else 2)
                        elif s < gum and s > gum - (T + 0.8) * (1 - tooth) * math.sqrt(1 - q * q) and s >= gap * 0.8:
                            px[X, Y] = (TOOTH, 5 if tooth < 0.4 else 3)
                for i in range(6 if R > 10 else 4):  # nectar
                    if k < 2:
                        break
                    b = a + math.radians(-80 + 160 * rnd(i, R, 3))
                    d = 3 + (2 + 2 * rnd(i, R, 4)) * (k - 1)
                    X, Y = round(m + d * math.cos(b)), round(m + d * math.sin(b) + 0.3 * (k - 2) ** 2)
                    px[X, Y] = (AMBER, 5)
                    if k < 4:
                        px[X + 1, Y] = (AMBER, 4); px[X, Y + 1] = (AMBER, 3)
                row.append(px)
            rows.append(row)
    for R, W, back in ((13, 5.0, 9), (21, 9.0, 14)):
        for deg in fx.DIRS:
            a = math.radians(deg)
            cx, cy = m - back * math.cos(a), m - back * math.sin(a)
            row = []
            for k in range(6):
                px = {}
                crescent(px, cx, cy, R, W, a - math.radians(100 if R > 15 else 62), a + math.radians(56), k, WOOD)
                for i in range(8 if R > 15 else 5):  # chips and leaves
                    b, d = a + math.radians(-50 + 100 * rnd(i, deg, R)), R - 2 + (1.4 + 1.6 * rnd(i, R, 7)) * k
                    if k and (k < 5 or i % 2):
                        X, Y = round(cx + d * math.cos(b)), round(cy + d * math.sin(b) + 0.2 * k * k)
                        r = LEAF if i % 2 else AMBER if i == 0 else WOOD
                        px[X, Y] = (r, 5 if r == AMBER else 4)
                        if k < 4:
                            px[X + 1, Y] = (r, 3); px[X, Y + 1] = (r, 2)
                row.append(px)
            rows.append(row)
    fx.sheet("bite_grown", c, rows, names=["snap", "maw", "shove", "slam"], dirs=9)


if __name__ == "__main__":
    build()
