"""The Plants pack's second batch of heroes: the lotus that calls, the lily that maddens, the smith of roots and
his briar gun, and the lord of blight. Built from the same petals, vines and bark as plants.py."""
import math
import core, fx
from core import Fig, Tool, PACK, rnd
from rig import AIMS
from icons import icon
from plants import (petal, thorn, vine, trunk, lay, sw, lit, bark, stride, specks, crescent, add, made, claw_foot, gunner,
                    BARK, OAK, HUSK, MOSS, FERN, AMBER, RUNE)

core.RAMPS.update({
    "phero_pearl":   ["#2c2550", "#6a5c9c", "#a597cf", "#d9cdec", "#f6eff8", "#ffffff"],
    "phero_tiger":   ["#3f0f14", "#8a2416", "#d14a18", "#f97f22", "#ffb84a", "#ffeb9c"],
    "phero_stem":    ["#10271c", "#23502c", "#3f7d35", "#6fab42", "#aed561", "#eaf6a4"],
    "phero_root":    ["#21130f", "#46291c", "#72472a", "#a26c3b", "#cd9b5b", "#f2d696"],
    "phero_slate":   ["#1b1f1e", "#374039", "#5a6757", "#84927a", "#b3bea0", "#e6ebcd"],
    "phero_gentian": ["#0f1a4e", "#22409c", "#3f74dc", "#72aef8", "#b4dcff", "#f2fbff"],
    "phero_black":   ["#0c090e", "#1f1a22", "#352d37", "#524652", "#7d6c76", "#b9a5a6"],
    "phero_wine":    ["#22040f", "#560a22", "#96142f", "#cf2c40", "#f56a5c", "#ffc6a4"],
    "phero_blood":   ["#4a0714", "#9c1220", "#e22f2c", "#ff6a3d", "#ffb072", "#fff0cf"],
})
PEARL, TIGER, STEM, ROOT, SLATE, GENTIAN, BLACK, WINE, BLOOD = ("phero_" + k for k in ("pearl", "tiger", "stem", "root", "slate", "gentian", "black", "wine", "blood"))


# =================================================================================================
# RECALL LOTUS: a pearl blossom in a carved bowl, walking on roots, a seed of light over its heart
# =================================================================================================
def recall_lotus():
    FACE = [
        "  12344321  ",
        " 1##3443##1 ",
        "12###33###21",
        "1##ij##ij##1",
        "12###44###21",
        " 12334433 1 ",
        " 1#3#33#3#1 ",
        "  1#1##1#1  ",
    ]

    def bloom(f, x, y, open_, t, near):
        """Rings of petals about the heart at (x, y): the far ones behind it, then the near ones over the bowl."""
        if not near:
            for i, (dg, L) in enumerate(((-168, 15), (-12, 15), (-146, 17), (-34, 17), (-124, 18), (-56, 18), (-102, 18.5), (-78, 18.5))):
                a = -90 + (dg + 90) * open_ + sw(t, i * 0.13, 2)
                petal(f, x, y, a, L * (0.86 + 0.14 * min(1.0, open_)), 7.6, PEARL, dark=0.5 - 0.1 * (i // 2), rib=(PEARL, 2), fat=0.85)
            return
        for i, (dg, L) in enumerate(((-184, 13), (4, 13), (-160, 12.5), (-20, 12.5), (-128, 10.5), (-52, 10.5), (-90, 8.5))):
            a = -90 + (dg + 90) * (0.35 + 0.65 * min(1.15, open_)) + sw(t, i * 0.17 + 0.3, 2)
            petal(f, x, y + 2.5, a, L + 5 * max(0.0, 0.6 - open_), 6.6, PEARL, dark=-0.75 + 0.2 * (i < 4), rib=(PEARL, 3), fat=0.8)

    def draw(d=(0, 0), k=None, t=0.0, open_=0.92, seed=0.0, flare=0.0):
        f = Fig()
        x, y = d
        # Far roots, then the bowl on them.
        for base, ph, hx in ((19.5, 0.25, 17), (8.0, 0.75, 11)):
            fx_, lift = stride(k, base, ph, 3.0, 3.0)
            vine(f, [(hx + x, 20 + y), ((hx + fx_) / 2 + (2 if hx > 13 else -2) + x * 0.5, 21 + y - lift * 0.5), (fx_, 25 - lift)], 3.6, 2.4, ROOT, 1.4, tip="bone")
        hx, hy = 13.5 + x, 8.5 + y
        bloom(f, hx, hy, open_, t, False)
        # The seed of light, floating over the heart.
        if open_ > 0.45:
            sy = hy - 7.5 - seed + sw(t, 0, 0.8)
            r = 3.0 + flare
            f.ball(hx, sy, r, r + 0.4, AMBER, lo=3, hi=5)
            f.dot(AMBER, 5, (round(hx), round(sy - 1)), (round(hx) + 1, round(sy - 1)), (round(hx), round(sy)))
            for i in range(3):
                a = 2 * math.pi * (t + i / 3.0)
                f.dot(AMBER, 5 if math.sin(a) > 0 else 3, (round(hx + (r + 3) * math.cos(a)), round(sy + 1.6 * math.sin(a))))

        def bowl(q):
            trunk(q, 11, 23, lambda v: 13.5 - 12.2 * math.sqrt(max(0.0, 1 - ((v - 12) / 12.5) ** 2)) + 0.3, lambda v: 13.5 + 12.2 * math.sqrt(max(0.0, 1 - ((v - 12) / 12.5) ** 2)) - 0.3, ROOT)
            for X in range(2, 26):
                q.dot(ROOT, 5 if X % 4 else 3, (X, 11)); q.dot(ROOT, 1, (X, 12))
            q.g(8, 13, FACE, ROOT, MOSS, AMBER, rim=True)
            for px, py in ((4, 15), (4, 16), (5, 17), (5, 18), (6, 19), (23, 15), (23, 16), (22, 17), (22, 18), (21, 19)):
                q.dot(AMBER, 4 if lit(t, 0.3) == 5 else 3, (px, py))
        lay(f, x, y, bowl)
        bloom(f, hx, hy, open_, t, True)
        for base, ph, hx_ in ((0.5, 0.0, 5), (26.5, 0.5, 22)):
            fx_, lift = stride(k, base, ph, 3.4, 3.6)
            vine(f, [(hx_ + x, 20.5 + y), ((hx_ + fx_) / 2 + (3.4 if hx_ > 14 else -3.4) + x * 0.5, 22 + y * 0.5 - lift * 0.6), (fx_, 26 - lift)], 4.4, 2.8, ROOT, 0, tex=bark, tip="bone")
            f.dot(MOSS, 4, (round(hx_ + x), 20 + y)); f.dot(MOSS, 3, (round(hx_ + x) + 1, 20 + y), (round(hx_ + x), 21 + y))
        specks(f, PEARL, t, ((1, 6), (26, 4)), 6.0)
        return f
    A = {
        "idle": [draw(t=i / 6, d=(0, (0, 0, 1, 1, 1, 0)[i]), open_=0.92 + 0.05 * sw(i / 6)) for i in range(6)],
        "walk": [draw(k=i / 8, t=i / 8, d=(0, (0, -1, -1, 0)[i % 4]), open_=0.84) for i in range(8)],
        "wind": [draw(t=0.1, open_=0.55, seed=-1), draw(t=0.2, d=(-1, 1), open_=0.25)],
        "hit": [draw(t=0.4, d=(1, -1), open_=1.12, seed=3, flare=2.0), draw(t=0.55, d=(0, 0), open_=1.08, seed=2, flare=1.0), draw(t=0.7, open_=1.0, seed=1)],
        "rest": [draw(t=0.85, open_=0.96, seed=0.5), draw(t=0.95, open_=0.92)],
        "hold": [draw(t=0.0, open_=0.95), draw(t=0.5, d=(0, 1), open_=0.98)],
    }
    add("recall_lotus", 28, 84, A, (15, -1))


# =================================================================================================
# DISCORD LILY: a sly dancer in a skirt of leaves, a spotted lily for a hat and its anthers for bells
# =================================================================================================
def discord_lily():
    MASK = [
        "  34444  ",
        " 3444445 ",
        "23###4###",
        "2#hij#hij",
        "23###4###",
        "23444444#",
        "2#444444#",
        " 2##W#W# ",
        "  23###  ",
        "    3    ",
    ]
    CHEST = [
        " cdde ",
        "bcddde",
        "abhidd",
        " bcid ",
        " abc  ",
        "  bcd ",
    ]

    def leg(f, hx, hy, foot, dark):
        fx_, lift = foot
        fy = 20 - lift
        kx, ky = (hx + fx_) / 2 + 2.0 + lift * 0.3, (hy + fy) / 2 - 0.4 - lift * 0.4
        vine(f, [(hx, hy), (kx, ky)], 2.2, 1.8, STEM, dark, straight=True)
        vine(f, [(kx, ky), (fx_, fy - 1)], 1.8, 1.4, STEM, dark + 0.3, straight=True)
        for q, s in ((0, 2), (1, 3), (2, 4), (3, 5)):
            f.dot(TIGER, max(1, s - round(dark)), (round(fx_) + q, fy if q < 3 else fy - 1))

    def draw(feet=((7, 0), (12, 0)), d=(0, 0), near=(4, 13), far=(17, 11), t=0.0, flow=0.0, head=(0, 0), open_=1.0, puff=0):
        f = Fig()
        x, y = d
        hx, hy = 11 + x + head[0], 0.5 + y + head[1]
        # Long back petals of the lily, curling at their ends like a jester's cap.
        for i, (dg, L, W, b, dk) in enumerate(((-190, 15, 6.4, -5.0, 1.0), (-28, 12, 5.6, 4.0, 0.8), (-150, 16, 7.0, -5.0, 0.6), (-68, 13, 6.2, 3.5, 0.6), (-108, 14.5, 7.0, -3.0, 0.3))):
            a = -108 + (dg + 108) * open_ + sw(t, i * 0.17, 5) - flow * 0.7
            petal(f, hx - 1, hy + 1, a, L, W, TIGER, bend=b * open_, edge=TIGER, dark=dk, fat=0.9)
            ra = math.radians(a)
            for u, v in ((0.5, 1.0), (0.62, -1.0), (0.74, 0.6)):
                X = hx - 1 + u * L * math.cos(ra) - (v + b * open_ * u * u) * math.sin(ra)
                Y = hy + 1 + u * L * math.sin(ra) + (v + b * open_ * u * u) * math.cos(ra)
                if (round(X), round(Y)) in f.px:
                    f.dot(TIGER, 1, (round(X), round(Y)))
        # Far arm and legs.
        vine(f, [(13 + x, 10.5 + y), ((13 + far[0]) / 2 + x + 0.5, (10.5 + far[1]) / 2 + y + 2.0), (far[0] + x, far[1] + y)], 2.0, 1.4, STEM, 0.9, tip=TIGER)
        leg(f, 12.5 + x, 14 + y, feet[1], 1); leg(f, 10 + x, 14 + y, feet[0], 0)
        # The skirt: narrow leaves, one petal among them.
        for i, (qx, dg, L, r, dk) in enumerate(((10, 164, 7.5, TIGER, 0.8), (13, 18, 7, TIGER, 0.8), (10, 132, 6.0, TIGER, 0.2), (13, 48, 6.0, TIGER, 0.3), (11.5, 90, 4.6, TIGER, -0.2))):
            petal(f, qx + x, 12 + y, dg + sw(t, i * 0.23, 8) + flow, L, 4.6, r, rib=(r, 1), dark=dk, fat=0.9)
        f.g(9 + x, 9 + y, CHEST, SLATE, STEM, AMBER, rim=True)
        # The face, pale in the lily's throat, and petals over its brow.
        ix, iy = round(hx) - 4, round(hy)
        f.g(ix, iy, MASK, "bone", STEM, AMBER, rim=True)
        for i, (dg, L, b) in enumerate(((-166, 8.5, -2.6), (-118, 7.5, -1.6), (-52, 7, 1.6))):
            a = -100 + (dg + 100) * open_ + sw(t, 0.1 + i * 0.2, 4) - flow * 0.4
            petal(f, hx - 0.5, hy, a, L, 5.0, TIGER, bend=b * open_, edge=TIGER, dark=0.0, fat=0.85)
        # Anthers on long threads, nodding before her.
        for i, (ex, ey) in enumerate(((9, -6.5), (11, -1.5), (5.5, -10.5))):
            wob = sw(t, i * 0.27, 1.0)
            X, Y = hx + ex + puff * 0.6 + wob * 0.5, hy + ey + wob + puff * 0.4
            n = 9
            for j in range(n):
                u = j / (n - 1.0)
                f.dot(AMBER, 3 if u < 0.6 else 4, (round(hx + 2 - i * 0.6 + (X - hx - 2 + i * 0.6) * u), round(hy - 1 + (Y - hy + 1) * u - 2.0 * math.sin(math.pi * u))))
            f.dot(TIGER, 1, (round(X), round(Y)), (round(X) + 1, round(Y))); f.dot(AMBER, 5, (round(X), round(Y) - 1), (round(X) + 1, round(Y) - 1))
        vine(f, [(9.5 + x, 10.5 + y), ((9.5 + near[0]) / 2 + x - 0.8, (10.5 + near[1]) / 2 + y + 1.6), (near[0] + x, near[1] + y)], 2.2, 1.6, STEM, 0, tip=TIGER)
        petal(f, 10 + x, 9.5 + y, 188 + flow * 0.5, 5.5, 3.6, STEM, rib=True, dark=-0.2)
        
        return f
    go = lambda i: tuple((lambda q: (q[0], round(q[1])))(stride(i / 8, b, ph, 4.2, 3.4)) for b, ph in ((8.5, 0.0), (10.5, 0.5)))
    A = {
        "idle": [draw(t=i / 6, d=(0, (0, 0, 1, 1, 1, 0)[i]), near=(4 + sw(i / 6), 14), far=(17, 12 + sw(i / 6, 0.25)), head=(round(sw(i / 6, 0.1, 0.6)), 0)) for i in range(6)],
        "walk": [draw(feet=go(i), d=(1, (0, 0, -1, -1)[i % 4]), t=i / 8, flow=9 + 3 * sw(i / 8), near=(5 + sw(i / 8, 0, 2.5), 14), far=(16 - sw(i / 8, 0, 2), 13)) for i in range(8)],
        "wind": [draw(d=(-1, 0), near=(5, 7), far=(17, 7), t=0.1, flow=-5, head=(-1, 0), open_=0.75), draw(d=(-2, 1), feet=((5, 0), (13, 0)), near=(3, 5), far=(18, 5), t=0.2, flow=-9, head=(-2, 0), open_=0.5)],
        "hit": [draw(d=(1, 0), feet=((5, 0), (15, 0)), near=(5, 16), far=(20, 13), t=0.4, flow=10, head=(3, 1), open_=1.25, puff=3), draw(d=(2, 1), feet=((5, 0), (15, 0)), near=(4, 15), far=(20, 14), t=0.55, flow=14, head=(3, 1), open_=1.2, puff=2),
                draw(d=(1, 1), feet=((5, 0), (15, 0)), near=(4, 15), far=(19, 13), t=0.7, flow=8, head=(2, 1), open_=1.1, puff=1)],
        "rest": [draw(d=(1, 0), feet=((6, 0), (13, 0)), t=0.85, flow=4, head=(1, 0)), draw(t=0.95)],
        "hold": [draw(t=0.0, near=(4, 9), far=(18, 8)), draw(d=(0, 1), t=0.5, near=(3, 9), far=(18, 8))],
    }
    add("discord_lily", 22, 68, A, (20, 0))


# =================================================================================================
# ROOT SMITH: an old stump that learned to forge, a fire in his chest and a mountain's root for a hammer
# =================================================================================================
def maul():
    """The hammer: a haft of twisted root through a block of old stone, sap burning in its runes."""
    px = {}
    for x in range(-3, 15):
        for y in (0, 1):
            px[x, y] = (ROOT, 4 - y - (1 if (x + y) % 4 == 0 else 0))
    for y in range(-6, 8):
        for x in range(13, 23):
            cx, cy = (x - 17.5) / 5.0, (y - 0.5) / 6.8
            if abs(cx) ** 3.5 + abs(cy) ** 5 > 1.0:
                continue
            s = 3 - 1.3 * cx * 0.6 + (1 if y < -4 else 0) - (1 if y > 5 else 0) - (1 if rnd(x // 2, y // 2, 31) < 0.25 else 0)
            px[x, y] = (SLATE, max(1, min(5, round(s))))
    for q in ((15, -6), (16, -6), (17, -6), (18, -6), (19, -6)):
        px[q] = (SLATE, 5)
    for x in range(13, 23):
        for y in (-3, 4):
            if (x, y) in px:
                px[x, y] = ("gold", 4 if y < 0 else 3)
    for q in ((17, -1), (18, 0), (17, 1), (18, 1), (17, 2), (16, 0), (19, 1), (18, 2), (17, 0)):
        px[q] = (AMBER, 5 if q in ((17, 0), (18, 1)) else 4)
    return made(px, (1, 0.5), (22, 0.5))


def root_smith():
    MAUL = maul()
    FACE = [
        "   334445   ",
        " 1233444455 ",
        "123##44##445",
        "12#ij#4#ij#4",
        "123##44##h34",
        " 2344554434 ",
        " bcddcddcdc ",
        "bcddeddeddcb",
        "abcddeddcdcb",
        " bcdcddcdcb ",
        " abc cddcb  ",
        "  ab bcb a  ",
        "      b     ",
    ]
    FORGE = [
        " 111111 ",
        "1#gggg#1",
        "1ghiihg1",
        "1hijjih1",
        "1ghiihg1",
        "1#g##g#1",
        " 111111 ",
    ]

    def leg(f, hx, base, ph, k, x, y, dark, feet):
        fx_, lift = stride(k, base, ph, 3.6, 3.4) if feet is None else feet
        vine(f, [(hx + x, 17 + y), ((hx + fx_) / 2 + 1.2 + lift * 0.4, 20.5 + y * 0.5 - lift * 0.5), (fx_, 23 - lift)], 6.4, 5.0, ROOT, dark, tex=bark)
        for q, dk in ((-3.8, 0.9), (4.6, 0), (0.6, 0)):
            vine(f, [(fx_, 22 - lift), (fx_ + q * 0.7, 23 - lift), (fx_ + q, 24 - lift + (0.6 if lift else 0))], 2.8, 1.5, ROOT, dark + dk * 0.6, tip="bone")

    def draw(d=(0, 0), k=None, t=0.0, near=(19, 14), deg=-62, far=(22, 13), glow=0, head=(0, 0), feet=(None, None), behind=False):
        f = Fig()
        x, y = d
        hand = (near[0] + x, near[1] + y)
        if behind:
            f.paint(MAUL.at(hand, deg))
        # A stump's broken crown on his back, moss and one blue bloom still growing from it.
        for i, (bx, by, dg, L, w) in enumerate(((4, 5, -138, 7, 4.2), (8, 2, -112, 8, 4.4), (13, 1, -88, 6, 4.0))):
            thorn(f, bx + x, by + y, dg, L, w, ROOT, dark=0.5 - 0.2 * i)
        leg(f, 17, 17.5, 0.5, k, x, y, 1.1, feet[1])
        vine(f, [(20 + x, 9 + y), ((20 + far[0]) / 2 + 1.5 + x, (9 + far[1]) / 2 + 1 + y), (far[0] + x, far[1] + y)], 5.0, 4.2, ROOT, 1.0, tex=bark)
        leg(f, 9, 8.0, 0.0, k, x, y, 0, feet[0])

        def body(q):
            trunk(q, 3, 19, lambda v: 2.5 + 0.02 * (v - 11) ** 2 + max(0, 6 - v) * 0.9, lambda v: 22.5 - 0.02 * (v - 11) ** 2 - max(0, 6 - v) * 0.9, ROOT)
            # Bands of iron-hard slate round the waist, the forge between them.
            for X in range(3, 22):
                q.dot(SLATE, 4 if X % 5 else 2, (X, 17)); q.dot(SLATE, 2, (X, 18))
            q.g(12, 12, FORGE, ROOT, FERN, AMBER, rim=True)
            if glow or lit(t) == 5:
                q.dot(AMBER, 5, (15, 14), (16, 14), (15, 15), (16, 15), (14, 15), (17, 15))
            for px, py in ((7, 13), (7, 14), (8, 15), (6, 15), (9, 11), (9, 12)):
                q.dot(AMBER, 5 if glow else 4 if lit(t, 0.4) == 5 else 2, (px, py))
        lay(f, x, y, body)
        # The shoulder: a boss of stone-grey bark, mossed over.
        f.ball(6.5 + x, 8 + y, 5.6, 5.0, SLATE, bark)
        f.dot(MOSS, 4, *[(a + x, b + y) for a, b in ((4, 4), (5, 4), (6, 4), (7, 4), (3, 5))]); f.dot(MOSS, 3, *[(a + x, b + y) for a, b in ((4, 5), (5, 5), (6, 5), (8, 5), (3, 6), (2, 7), (7, 5))]); f.dot(MOSS, 2, *[(a + x, b + y) for a, b in ((4, 6), (6, 6), (2, 8))])
        for i in range(5):
            petal(f, 5 + x, 3 + y, i * 72 - 90 + sw(t, 0.2, 5), 3.8, 3.4, GENTIAN, dark=-0.2, rim=i == 0)
        f.dot(AMBER, 5, (5 + x, 3 + y))
        f.g(11 + x + head[0], 1 + y + head[1], FACE, ROOT, MOSS, AMBER, rim=True)
        f.dot(AMBER, lit(t), (14 + x + head[0], 4 + y + head[1]), (19 + x + head[0], 4 + y + head[1]))
        if not behind:
            f.paint(MAUL.at(hand, deg))
        vine(f, [(7 + x, 10 + y), ((7 + near[0]) / 2 + x - 0.5, (10 + near[1]) / 2 + 2.6 + y), hand], 5.4, 4.4, ROOT, 0, tex=bark)
        f.ball(hand[0], hand[1], 2.6, 2.4, ROOT, lo=2)
        if glow > 1:
            specks(f, AMBER, t, ((26, 20), (30, 18), (22, 21), (33, 21)), 6.0)
        else:
            specks(f, AMBER, t, ((15, 10), (17, 11)), 5.0)
        return f
    A = {
        "idle": [draw(t=i / 6, d=(0, (0, 0, 1, 1, 1, 0)[i]), near=(9, 14), deg=-142 + sw(i / 6, 0, 1.5), behind=True) for i in range(6)],
        "walk": [draw(k=i / 8, t=i / 8, d=(0, (0, 0, -1, -1)[i % 4]), near=(9 + sw(i / 8), 14), deg=-142 + 3 * sw(i / 8), behind=True, far=(22 - sw(i / 8, 0, 1.5), 14)) for i in range(8)],
        "wind": [draw(t=0.1, d=(-1, 0), near=(9, 7), deg=-125, far=(21, 9), glow=1, behind=True), draw(t=0.2, d=(-2, -1), near=(7, 1), deg=-148, far=(19, 5), glow=1, behind=True, head=(-1, 0))],
        "hit": [draw(t=0.4, d=(1, -1), near=(14, 3), deg=-70, far=(21, 8), glow=1, feet=((6, 0), (20, 1))), draw(t=0.55, d=(3, 1), near=(20, 11), deg=8, far=(23, 13), glow=2, head=(1, 1), feet=((5, 0), (22, 0))),
                draw(t=0.7, d=(3, 2), near=(19, 14), deg=30, far=(22, 15), glow=2, head=(1, 1), feet=((5, 0), (22, 0)))],
        "rest": [draw(t=0.8, d=(2, 1), near=(18, 15), deg=22, glow=1, feet=((6, 0), (20, 0))), draw(t=0.9, d=(1, 0), near=(16, 13), deg=-40)],
    }
    add("root_smith", 26, 96, A, (24, 14))


# =================================================================================================
# BRIAR: his turret, a coil of thorned root rearing up behind a mouth that spits
# =================================================================================================
def briar():
    def frame(aim, back=0.0, t=0.0, hot=0, gape=27):
        f = Fig()
        a = math.radians(aim)
        ca, sa = math.cos(a), math.sin(a)
        hx, hy = 7.0 - back * ca, 1.5 - back * sa
        # Roots gripping the plate, and the neck rearing up out of them in a loop.
        for x0, x1, y1, dk in ((8, 0, 15, 1), (12, 19, 15, 1), (8, 3, 18, 0), (12, 16, 18, 0)):
            vine(f, [(x0, 12), ((x0 + x1) / 2 + (1 if x1 > 10 else -1), 12), (x1, y1)], 3.8, 1.4, ROOT, dk, tip="bone")
        vine(f, [(4, 14.5), (10, 17), (16, 14.5), (11, 10.5), (5, 10), (3.5, 6), (hx - ca, hy - sa + 0.5)], 4.2, 3.4, ROOT, 0.0)
        for px, py, dg in ((16.5, 13, -20), (2.6, 9, 190), (11, 9.5, -80), (4.5, 14, 170)):
            thorn(f, px, py, dg, 3.2, 1.9, "bone")
        for i, (dg, L) in enumerate(((150, 8), (185, 9), (220, 8))):
            petal(f, hx - ca, hy - sa, dg + aim * 0.5 + sw(t, i * 0.2, 6), L, 4.6, FERN, rib=True, dark=0.5 - i * 0.2)
        # The head: two jaws of leaf round a throat of burning sap.
        petal(f, hx - ca * 2, hy - sa * 2 + 0.5, aim + gape, 14.5, 7.0, FERN, bend=-4.0, dark=0.7, edge=MOSS, fat=0.75)
        f.ball(hx + ca * 5, hy + sa * 5, 3.0 + hot * 0.5, 2.6 + hot * 0.5, AMBER, lo=3, hi=5)
        for u, L in ((7.0, 3.0), (9.5, 3.0), (12.0, 2.6)):
            for side in (1, -1):
                b = math.radians(aim + side * gape * 0.9)
                thorn(f, hx + u * math.cos(b), hy + u * math.sin(b), aim - side * 82, L, 1.6, "bone", rim=False)
        petal(f, hx - ca * 2, hy - sa * 2 - 0.5, aim - gape, 15, 8.0, FERN, bend=4.0, dark=-0.3, edge=MOSS, rib=(MOSS, 4), fat=0.75)
        if hot:
            f.ball(hx + ca * 11, hy + sa * 11, 1.0 + hot, 1.0 + hot, AMBER, lo=4, hi=5)
        return f, (hx + ca * 13, hy + sa * 13)
    A, tips = {}, []
    for i, aim in enumerate(AIMS):
        tips.append(frame(aim)[1])
        A["hold@%d" % i] = [frame(aim + sw(k / 4, 0, 2), t=k / 4)[0] for k in range(4)]
        A["hit@%d" % i] = [frame(aim, 3.0, 0.2, 2, 42)[0], frame(aim, 1.6, 0.4, 1, 36)[0], frame(aim, 0.5, 0.6, 0, 14)[0]]
    A = dict({"idle": A["hold@2"]}, **A)
    add("briar", 20, 60, A, tips)


# =================================================================================================
# BLIGHT LORD: a king of burnt wood in a ruff of wine petals, his sceptre a bloom with thorns for edges
# =================================================================================================
def sceptre():
    """A long black haft, and at its head a shut bloom whose petals are blades."""
    q = Fig()
    for x in range(-12, 20):
        for y in (0, 1):
            q.put(x, y, BLACK, 4 - y * 2 - (1 if x % 5 == 0 else 0))
    for x in (-11, -5, 6, 13):
        for y in (-1, 0, 1, 2):
            q.put(x, y, "gold", 4 if y < 1 else 2)
    thorn(q, -12, 0.5, 180, 4, 2.6, "bone")
    for dg, L, W, r, dk in ((-62, 9, 4, BLACK, 0.2), (62, 9, 4, BLACK, 0.6), (-34, 13, 6, WINE, 0.2), (34, 13, 6, WINE, 0.7), (0, 17, 6.4, WINE, -0.3)):
        petal(q, 19, 0.5, dg, L, W, r, dark=dk, edge=BLOOD if r == WINE else None, fat=0.6)
    q.ball(20, 0.5, 2.6, 2.6, BLOOD, lo=3, hi=5)
    return made({p: c for p, c in q.px.items()}, (0, 0.5), (34, 0.5))


def blight_lord():
    ROD = sceptre()
    HEAD = [
        "4  3  4  5  4",
        "34 3 344 5 45",
        " 344334445545",
        "  1233444555 ",
        " 112233344455",
        " 12344444455 ",
        " 12###44###4 ",
        " 1##ij#4#ij# ",
        " 12##j#4##j# ",
        " 1233444#4#4 ",
        "  122#####4  ",
        "  1232#2#3   ",
        "   112333    ",
        "     22      ",
    ]
    CHEST = [
        "  12344555  ",
        " 123h4455h5 ",
        "123hh4hh4h45",
        "12334hiih445",
        "1223hijjih34",
        " 1223hiih34 ",
        " 112h3hh3h3 ",
        "  112h33h3  ",
        "  1122h33   ",
        "   112h3    ",
        "   12233    ",
    ]

    def leg(f, hx, hy, foot, dark):
        fx_, lift = foot
        fy = 32 - lift
        kx, ky = (hx + fx_) / 2 + 2.4, (hy + fy) / 2 - 1 - lift * 0.4
        vine(f, [(hx, hy), (kx, ky)], 4.6, 3.6, BLACK, dark, straight=True)
        vine(f, [(kx, ky), (fx_, fy - 1.5)], 3.8, 2.8, BLACK, dark - 0.3, straight=True)
        thorn(f, kx + 0.5, ky, -42, 4, 2.4, "bone", dark=dark)
        for q, dk in ((-3.2, 0.8), (4.8, 0), (1.5, 0.3)):
            vine(f, [(fx_, fy - 1.5), (fx_ + q * 0.7, fy - 0.8), (fx_ + q, fy + (0.8 if lift else 0))], 2.6, 1.4, BLACK, dark + dk, tip="bone")

    def draw(feet=((12, 0), (20, 0)), d=(0, 0), near=(25, 18), deg=-82, far=(26, 15), t=0.0, flow=0.0, head=(0, 0), glow=0, behind=False, two=False):
        f = Fig()
        x, y = d
        # The mantle: long petals gone black, lined with wine.
        for i, (qy, dg, L, W, r, dk) in enumerate(((11, 166, 20, 7, BLACK, 0.9), (11, 150, 25, 7.5, WINE, 1.1), (12, 134, 27, 8, BLACK, 0.6), (12, 119, 25, 7.5, WINE, 0.6), (13, 106, 21, 7, BLACK, 0.4))):
            petal(f, 14 + x, qy + y, dg + flow * (1.0 - 0.1 * i) + sw(t, i * 0.14, 4), L, W, r, bend=-3.0 - flow * 0.06, rib=(WINE, 2) if r == BLACK else (WINE, 1), dark=dk, edge=BLACK if r == WINE else None)
        hx, hy = 17 + x + head[0], 4 + y + head[1]
        # The ruff: a great open bloom behind his head.
        for ring, (n, L, W, dk) in enumerate(((11, 17.5, 7.6, 0.5), (10, 13.5, 6.6, -0.2))):
            for i in range(n):
                a = i * 360.0 / n + ring * 18 + sw(t, i * 0.21 + ring * 0.3, 3)
                sq = 0.86 + 0.14 * abs(math.sin(math.radians(a)))
                petal(f, hx - 0.5, hy + 3.0, a, L * sq, W, WINE, dark=dk + 0.3 * (math.sin(math.radians(a)) > 0.3), edge=BLOOD if ring else None, rib=(WINE, 1), fat=0.85)
        rod = ROD.at((near[0] + x, near[1] + y), deg)
        if behind:
            f.paint(rod)
        vine(f, [(21 + x, 14 + y), ((21 + far[0]) / 2 + x + 1.5, (14 + far[1]) / 2 + y + 2.5), (far[0] + x, far[1] + y)], 3.8, 3.0, BLACK, 0.7)
        if not two:
            for g in (-28, 6, 40, 74):
                thorn(f, far[0] + x, far[1] + y, g, 4.6, 2.0, "bone", bend=1.0, dark=0.4)
        leg(f, 19 + x, 22 + y, feet[1], 0.9); leg(f, 14.5 + x, 22 + y, feet[0], 0)
        # Tassets of bark over the hips.
        for i, (qx, dg, L, r, dk) in enumerate(((12, 138, 9, BLACK, 0.4), (21, 44, 8.5, BLACK, 0.5), (14, 112, 10, BLACK, -0.1), (19.5, 70, 9.5, BLACK, 0.1), (17, 91, 11, WINE, -0.1))):
            petal(f, qx + x, 20.5 + y, dg + sw(t, i * 0.23, 5) + flow * 0.4, L, 5.6, r, rib=(WINE, 3) if r == BLACK else (BLOOD, 3), dark=dk)
        f.g(11 + x, 11 + y, CHEST, BLACK, "bone", BLOOD, rim=True)
        if glow or lit(t) == 5:
            f.dot(BLOOD, 5, (17 + x, 15 + y), (18 + x, 15 + y), (17 + x, 14 + y))
        ix, iy = round(hx) - 6, round(hy) - 6
        f.g(ix, iy, HEAD, BLACK, "bone", BLOOD, rim=True)
        # The mask is bone: only the brow and jaw are burnt wood.
        for j, row in enumerate(HEAD):
            for i, ch in enumerate(row):
                if ch in "2345" and 5 <= j <= 12:
                    f.put(ix + i, iy + j, "bone", int(ch) - (1 if ch == "5" else 0))
        f.dot(BLOOD, 3, (ix + 4, iy + 7), (ix + 5, iy + 8), (ix + 9, iy + 7), (ix + 10, iy + 8))
        f.dot(BLOOD, 5 if lit(t) == 5 or glow else 4, (ix + 5, iy + 7), (ix + 10, iy + 7))
        for px, py, dg, L in ((-1, 1, -140, 5), (12, 1, -42, 5), (6, 0, -92, 5)):
            thorn(f, ix + px, iy + py, dg, L, 2.4, BLACK, bend=0.8, dark=-0.6)
        if not behind:
            f.paint(rod)
        # The near shoulder: overlapping plates of black bark, thorned.
        vine(f, [(12.5 + x, 14 + y), ((12.5 + near[0]) / 2 + x - 1.0, (14 + near[1]) / 2 + y + 2.8), (near[0] + x, near[1] + y)], 4.4, 3.4, BLACK, -0.1)
        for px, py, dg, L in ((8, 9, -150, 7), (10, 8, -122, 8), (13, 8, -98, 6)):
            thorn(f, px + x, py + y, dg, L, 3.2, "bone", bend=1.2)
        for px, py, rows in ((7, 12, [" 23344 ", "1233445", "1122334", " 11223 "]), (7, 9, ["  34455 ", " 2344445", "12334444", " 1122233", "  1122  "])):
            f.g(px + x, py + y, rows, BLACK, rim=True)
        f.ball(near[0] + x, near[1] + y, 2.2, 2.0, BLACK, lo=2)
        specks(f, BLOOD, t, ((4, 14), (30, 8), (2, 24)), 8.0)
        return f

    def step(i):
        return tuple((lambda q: (q[0], round(q[1])))(stride(i / 8, b, ph, 5.4, 4.0)) for b, ph in ((14, 0.0), (18.5, 0.5)))
    A = {
        "idle": [draw(t=i / 6, d=(0, (0, 0, 1, 1, 1, 0)[i]), near=(25, 19 - (0, 0, 1, 1, 1, 0)[i]), deg=-82, far=(24, 22), two=True) for i in range(6)],
        "walk": [draw(feet=step(i), d=(1, (0, 0, -1, -1)[i % 4]), t=i / 8, flow=10 + 4 * sw(i / 8), near=(23 + sw(i / 8), 19), deg=-76 + 3 * sw(i / 8), far=(24 - sw(i / 8, 0, 1.5), 22), two=True) for i in range(8)],
        "wind": [draw(d=(-1, 0), near=(14, 11), deg=-120, far=(27, 12), t=0.1, flow=-5, glow=1), draw(feet=((9, 0), (22, 0)), d=(-3, 1), near=(7, 13), deg=-168, far=(27, 9), t=0.2, flow=-10, glow=1, behind=True)],
        "hit": [draw(feet=((9, 0), (24, 2)), d=(1, -2), near=(15, 5), deg=-72, far=(21, 9), t=0.4, flow=14, glow=1), draw(feet=((7, 0), (27, 0)), d=(4, 1), near=(23, 14), deg=2, far=(15, 19), t=0.55, flow=28, head=(1, 0), glow=1),
                draw(feet=((7, 0), (27, 0)), d=(4, 2), near=(22, 19), deg=40, far=(12, 18), t=0.7, flow=24, head=(1, 1), glow=1)],
        "rest": [draw(feet=((8, 0), (25, 0)), d=(3, 1), near=(22, 19), deg=30, far=(20, 19), t=0.85, flow=12), draw(feet=((11, 0), (21, 0)), d=(1, 0), near=(24, 19), deg=-40, t=0.95, flow=4)],
    }
    add("blight_lord", 34, 128, A, (34, 14))


# =================================================================================================
# ICONS
# =================================================================================================
def ic_recall(f):  # a lotus shutting on somebody, arrows of light running into it
    f.g(1, 1, [
        "l.....dd.....l",
        "mm...cddd...mm",
        ".mm..cdde..mm.",
        "..m.bccdde.m..",
        "....bccdde....",
        "..d.bcddde.d..",
        ".cd.bc##de.dd.",
        ".cdcb#mm#edde.",
        "bcddb#mm#ddde.",
        "bccdcb##dddde.",
        ".bccdccdddde..",
        "..bbccddddd...",
        ".12bbbcccb34..",
        "..1122333344..",
    ], ROOT, PEARL, AMBER, AMBER)


def ic_discord(f):  # two dead heads at each other's throats under an orange swirl
    f.g(1, 1, [
        ".....bccd.....",
        "...bcd..dde...",
        "..bc..cd..de..",
        "..b..bc.d..d..",
        "...b..ccd..d..",
        "....bb....d...",
        "..344..d.344..",
        ".2344d..d3445.",
        "233##.de##3445",
        "233h#e.e#h3344",
        "22334#.#33344.",
        ".22W#W.W#W34..",
        ".12#W#.#W#33..",
        "..1222.1223...",
    ], "rot", TIGER, TIGER)


# =================================================================================================
# EFFECTS
# =================================================================================================
def shots():
    S = {
        "mote": ([["....d......", ".g..cde.h..", "..hhiijjde.", "ghiijWWWjje", "..hhiijjde.", ".h..cde.g..", "....d......"], ["....d......", "..g.cde..h.", ".h.hiijjde.", "g.hijWWWjje", ".h.hiijjde.", "..h.cde..g.", "....d......"]], [ROOT, PEARL, AMBER], False),
        "puff": ([["..cd.h..", ".bcdde.i", "bchidde.", "bcijjdde", ".bcidde.", "h.bcd..."], ["h.cd....", ".bcdde..", "bcdidde.", "bchjjdde", "ibcidde.", "..bcd.h."]], [ROOT, TIGER, AMBER], False),
        "barb": ([["...d.......", "h.cdd...4..", ".hiabd34455", "h.cbb...3..", "...b......."], ["...d.......", ".hcdd...4..", "h.iabd34455", ".hcbb...3..", "...b......."]], ["bone", FERN, AMBER], True),
    }
    names, rows, m = [], [], 9
    for k, (fr, ramps, solid) in S.items():
        names.append(k)
        tools = [Tool(q, ramps, ((max(len(x) for x in q) - 1) / 2.0, (len(q) - 1) / 2.0)) for q in fr]
        for deg in fx.DIRS:
            row = [tools[(0, 1, 0)[i]].at((m, m), deg) for i in range(3)]
            rows.append([fx.lined(px) if solid else px for px in row])
    fx.sheet("shot_plants_heroes", 19, rows, names=names, dirs=9)


def cuts():
    # The sceptre's sweep: a wide wine-red moon with a black heart, petals and embers torn off its edge.
    c, m, R, W, back = 93, 46, 34, 13.0, 20
    rows = []
    for deg in fx.DIRS:
        a = math.radians(deg)
        cx, cy = m - back * math.cos(a), m - back * math.sin(a)
        row = []
        for k in range(6):
            px = {}
            crescent(px, cx, cy, R - 7, W * 0.6, a - math.radians(100), a + math.radians(60), k, BLACK, 1)
            crescent(px, cx, cy, R, W, a - math.radians(115), a + math.radians(72), k, WINE)
            for q, (r_, s) in list(px.items()):
                if r_ == WINE and s >= 4:
                    px[q] = (BLOOD, s)
            for i in range(9):
                q = a + math.radians(-60 + 120 * rnd(i, deg + 100, R)) + 0.1 * k
                dd = R - 2 + (2.0 + 2.2 * rnd(i, R, 7)) * k
                X, Y = round(cx + dd * math.cos(q)), round(cy + dd * math.sin(q) + 0.18 * k * k)
                if k == 0 or (k == 5 and i % 2):
                    continue
                r_ = (WINE, BLOOD, BLACK)[i % 3]
                px[X, Y] = (r_, 4)
                if k < 5:
                    px[X + 1, Y] = (r_, 3); px[X, Y + 1] = (r_, 2)
            row.append(px)
        rows.append(row)
    fx.sheet("cut_plants_heroes", c, rows, names=["blight"], dirs=9)


def buds():
    """Petals that rise round a body and shut over it: frame 0 is open, the last a closed bud. Two sizes."""
    for name, c, L, W in (("lotus_s", 47, 17, 9.0), ("lotus_l", 71, 26, 13.4)):
        for part in ("far", "near"):
            row = []
            for k in range(7):
                u = k / 6.0
                f = Fig()
                x, y = c // 2, c // 2 + L * 0.62
                g = 0.55 + 0.45 * min(1.0, u * 2.5)
                angles = (-150, -30, -118, -62) if part == "far" else (-176, -4, -146, -34, -112, -68, -90)
                for i, dg in enumerate(angles):
                    a = -90 + (dg + 90) * (1.0 - 0.86 * u)
                    side = (1 if dg > -90 else -1 if dg < -90 else 0)
                    petal(f, x + side * L * 0.34 * u * (abs(dg + 90) / 90.0), y, a, L * g * (1.0 + 0.35 * u) * (0.9 if part == "far" else 1.0), W * (0.8 + 0.3 * u), PEARL,
                          bend=-side * L * 0.28 * u, dark=(0.9 if part == "far" else -0.3 + 0.12 * (abs(dg + 90) // 30)), rib=(PEARL, 2 if part == "far" else 3), fat=0.8)
                if part == "near" and k == 6:
                    f.dot(AMBER, 5, (x, round(y - L * 1.36)), (x, round(y - L * 1.36) - 1))
                px = dict(f.px)
                row.append(fx.lined({q: v for q, v in px.items()}))
            fx.sheet("%s_%s" % (name, part), c, [row], names=[part])


def swirls():
    """The madness over a zombie's head: a spiral that turns, spitting sparks."""
    c, m, n, row = 19, 9, 8, []
    for k in range(n):
        px = {}
        for j in range(70):
            u = j / 69.0
            a = u * 3.6 * math.pi - 2 * math.pi * k / n
            r = 0.4 + 7.0 * u
            X, Y = round(m + r * math.cos(a)), round(m + 0.62 * r * math.sin(a))
            px[X, Y] = (TIGER, 5 if u < 0.3 else 4 if u < 0.62 else 3 if u < 0.9 else 2)
        row.append(fx.lined(px))
    fx.sheet("mad_swirl", c, [row], names=["mad"])
    # Clumps of pollen that make up the cloud, each breathing in and out.
    c, m, rows = 29, 14, []
    for v in range(3):
        row = []
        for k in range(6):
            q, px = 2 * math.pi * k / 6, {}
            lumps = [(4.6 * math.cos(i * 1.26 + v), 3.6 * math.sin(i * 1.26 + v * 1.7), 5.0 + 1.6 * math.sin(q + i * 1.7 + v)) for i in range(5)]
            for y in range(c):
                for x in range(c):
                    e, shade = 0.0, 0.0
                    for lx, ly, lr in lumps:
                        d = 1.0 - math.hypot(x - m - lx, y - m - ly) / lr
                        if d > e:
                            e, shade = d, -(y - m - ly) / lr * 0.8 - (x - m - lx) / lr * 0.3
                    # Seen through: only as many grains as the cloud is thick there.
                    if e <= 0 or fx.dither(x, y) > 0.2 + 0.55 * e:
                        continue
                    px[x, y] = (TIGER, max(2, min(5, round(3 + 1.6 * shade + (rnd(x, y, k + v * 9) > 0.9)))))
            row.append(px)
        rows.append(row)
    fx.sheet("mad_cloud", c, rows, names=["a", "b", "c"])


def tended():
    """Round a turret the smith cares for: a ring of sap-gold leaves turning, and two chevrons climbing beside it."""
    c, n, row = 37, 8, []
    for k in range(n):
        px = {}
        for i in range(4):
            a = 2 * math.pi * (i / 4.0 + k / (4.0 * n))
            X, Y = 18 + 13 * math.cos(a), 26 + 5.0 * math.sin(a)
            f = Fig()
            petal(f, X, Y, math.degrees(math.atan2(5 * math.cos(a), -13 * math.sin(a))), 4.6, 2.6, AMBER, dark=0.6 if math.sin(a) < 0 else -0.2)
            px.update(fx.lined(f.px))
        for x0 in (3, 33):
            for j in range(2):
                y0 = 20 - (k * 8 / n + j * 8) % 16
                s = 5 if y0 > 10 else 4 if y0 > 7 else 3
                for dx in range(-2, 3):
                    px[x0 + dx, round(y0) + abs(dx)] = (AMBER, s); px[x0 + dx, round(y0) + abs(dx) + 1] = (AMBER, max(1, s - 2))
        row.append(px)
    fx.sheet("tended", c, [row], names=["ring"])


def court():
    """One of the lord's court, as a bloom at his feet: shut and dead, or open and lit."""
    a = {(x, y): (BLACK, s) for x, y, s in ((3, 4, 2), (4, 3, 3), (4, 4, 3), (4, 5, 2), (5, 4, 2))}
    f = Fig()
    for i in range(5):
        petal(f, 4, 4, i * 72 - 90, 4.0, 3.4, WINE, dark=-0.7, rim=False)
    f.dot(BLOOD, 5, (4, 4)); f.dot(BLOOD, 4, (3, 4), (5, 4), (4, 3), (4, 5))
    fx.sheet("court_bud", 11, [[fx.lined({(x + 1, y + 1): c for (x, y), c in a.items()})], [fx.lined({(x + 1, y + 1): c for (x, y), c in f.px.items()})]], names=["shut", "open"])


FAMILIES = [recall_lotus, discord_lily, root_smith, briar, blight_lord]


def build():
    for fn in FAMILIES:
        fn()
    icon("icon_recall", ic_recall)
    icon("icon_discord", ic_discord)


def build_fx():
    for fn in (shots, cuts, buds, swirls, tended, court):
        fn()
