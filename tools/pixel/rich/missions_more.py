"""More for the missions: three of the commanders' great halls, the HUD icons of what a base rolls, and the lamps by the
stairs. See docs/rich-style.md."""
import math
import core
from core import Fig, PACK, rnd
from beasts import poly, spike
from icons import icon
from missions import TAU, wave, wall, flame, rib, steps

core.RAMPS.update({
    "post":    ["#141318", "#25242c", "#3a3a45", "#55565f", "#787a80", "#a5a6a2"],
    "wick":    ["#4a1c10", "#8f3d16", "#d9741f", "#ffab3d", "#ffdc7a", "#fff6cf"],
    "tarnish": ["#2b1512", "#532617", "#83401f", "#ae622e", "#d18c4a", "#ecc07f"],
})


# --- pieces ------------------------------------------------------------------------------------------
def gear(f, cx, cy, r, teeth, ramp, ph=0.0, spokes=4):
    """A cog: square teeth, a lit rim, and holes between its spokes (none: a solid one)."""
    cells = {}
    for y in range(int(cy - r - 2), int(cy + r + 3)):
        for x in range(int(cx - r - 2), int(cx + r + 3)):
            dx, dy = x - cx, y - cy
            d, a = math.hypot(dx, dy), math.atan2(dy, dx) - ph
            if d > r + (2.0 if (a / TAU * teeth) % 1.0 < 0.52 else 0.0):
                continue
            up = -(dx + dy) / max(1.0, d)
            q = (a / TAU * spokes) % 1.0 if spokes else 0
            if d < max(0.8, r * 0.16):
                s = 0
            elif d < r * 0.4:
                s = 4 if up > 0 else 3
            elif d < r * 0.74:
                s = 2 if not spokes else 3 if min(q, 1 - q) * d * TAU / spokes < 1.25 else 0
            else:
                s = 4 if up > 0.3 else 3 if up > -0.8 else 2
            cells[x, y] = (ramp, s)
    f.paint(cells)


def smoke(f, x, y, t, n=3, rise=14, drift=5, size=2.4, ramp="smoke"):
    """Puffs that swell, thin out and are gone at the top. In one loop each only climbs to where the next one was."""
    for i in range(n):
        q = (t + i) / n
        r = size * (0.55 + 0.9 * q) if q < 0.6 else size * 1.09 * (1 - q) / 0.4
        if r > 0.6:
            f.ball(x + drift * q * q + 0.8 * wave(q), y - rise * q, r, r * 0.85, ramp, lo=2, hi=4, rim=False)


# --- the Marshal's armory ------------------------------------------------------------------------------
def armory(k):
    f = Fig()
    drop = (0, 0, 2, 6, 6, 4, 2, 1)[k]
    hot = k in (3, 4)
    steps(f, 0, 31, 31, 2)
    # the forge's stack, and heat in its throat
    smoke(f, 4.5, -11, k / 8.0, 3, 8, 3, 1.8)
    wall(f, 1, -7, 8, 27, "steel", 6, 0, 4)
    f.box(0, -10, 9, -7, "steel", lo=2, hi=5)
    f.dot("gold", 4, *[(x, -6) for x in range(1, 9)]); f.dot("gold", 2, *[(x, -5) for x in range(1, 9)])
    f.g(3, -2, [" 11 ", "1cd1", "1dd1", "1de1", "1dd1", "1cd1", "1bc1", " 11 "], "iron", "cyan")
    if k % 8 in (5, 6):
        f.dot("cyan", 2, (4, 0), (5, 0), (4, 1), (5, 1), (4, 3), (5, 3))
    f.box(1, 11, 8, 12, "gold", lo=2, hi=4)
    for y in range(15, 27, 3):  # shot stacked in its foot
        f.g(3, y, ["45", "23"], "steel", rim=True); f.g(6, y, ["45", "23"], "steel", rim=True)
    # the hall under a steep gable
    wall(f, 9, 7, 30, 27, "steel", 0, 0, 4)
    for y in range(9, 27, 6):
        f.dot("steel", 2, *[(x, y) for x in range(22, 31)])
    f.paint(poly([(19.5, -11), (33, 7.5), (6, 7.5)], lambda x, y: ("steel", (3 if x < 20 else 2) + (1 if (y + 12) % 5 == 0 else 0))))
    for i, side in enumerate((-1, 1)):  # its gilt edge
        for j in range(19):
            x = 19.5 + side * (0.5 + j * 0.74)
            f.dot("gold", 5 - i if j % 6 == 1 else 4 - i, (math.floor(x), -11 + j)); f.dot("gold", 2, (math.floor(x), -10 + j))
    f.g(18, -15, [" ij ", " ij ", "hiij", " hi "], "steel", "steel", "gold", rim=True)
    # the slit that watches the yard
    f.g(14, 0, ["122222222221", "2bcdddeeddc2", "2bccdddddcb2", "122222222221"], "iron", "cyan", rim=True)
    f.dot("cyan", 5, (16 + k, 1), (17 + k, 1))
    # the press: a gilt frame, a ram, an anvil, the piece that glows on it
    f.g(9, 9, ["hiiiiiiiiiiiij"] + ["hi" + "." * 10 + "ij"] * 17 + ["ghhhhhhhhhhhhi"], "iron", "iron", "gold", rim=True)
    for y in range(10, 27):
        for x in range(11, 21):
            f.put(x, y, "fire" if hot and abs(x - 15.5) + abs(y - 22) * 0.8 < 7 else "fire" if abs(x - 15.5) + abs(y - 22) < 5 else "iron", 1 if hot and abs(x - 15.5) + abs(y - 22) * 0.8 < 7 else 0 if abs(x - 15.5) + abs(y - 22) < 5 else 1)
    f.g(14, 10, [" 34 "] * (drop + 1), "steel", rim=True)
    f.g(12, 10 + drop, ["2344444 ", "2333334 ", "hiiiiiih", " 12333  "], "steel", "steel", "gold", rim=True)
    f.g(11, 22, ["44445555 ", " 2333344", "   233  ", "  12333 ", " 1122333"], "steel", rim=True)
    f.dot("fire", 5 if hot else 4, *[(x, 21) for x in range(13, 19)]); f.dot("fire", 3 if not hot else 4, *[(x, 20) for x in range(13, 18)]); f.dot("fire", 2, (12, 21), (19, 21))
    if hot:
        for i, (x, y) in enumerate(((11, 19), (20, 18), (12, 16), (19, 20), (20, 15))):
            f.dot("fire", 5 if (i + k) % 2 else 4, (x, y - (k == 4)))
    # red cloth over the rack
    for j in range(7):
        for i in range(6):
            if j < 6 or i not in (2, 3):
                f.put(24 + i, 8 + j, "gold" if j == 0 else "red", 4 if j == 0 else 3 - (i == 5) + (wave(k / 8.0, i * 0.13 - j * 0.1) > 0.75))
    f.dot("gold", 4, (26, 10), (27, 10), (26, 11), (27, 11)); f.dot("gold", 5, (26, 9), (27, 12))
    # the rack: three blades, and shells in a row
    f.g(23, 15, [
        "15115115",
        "35135135",
        "35135135",
        "35135135",
        "35135135",
        "34134134",
        "ijhijhij",
        "1c11c11c",
        "33333334",
        ".i.i.i.i",
        "4i4i4i4i",
        "3h3h3h3h",
        "3h3h3h3h",
        "22222223",
    ], "steel", "red", "gold", rim=True)
    return f


# --- the Shepherd's altar ----------------------------------------------------------------------------
def bone_altar(k):
    f = Fig()
    t = k / 8.0
    # tusks that lean over it
    rib(f, (3, 28), (-9, 4), (12, -13), 8)
    rib(f, (28, 28), (40, 4), (19, -13), 8)
    for m, xs in ((0, ((0, 20), (1, 20), (2, 20), (3, 20), (0, 22), (1, 22), (2, 22), (3, 22))), (1, ((28, 20), (29, 20), (30, 20), (31, 20), (28, 22), (29, 22), (30, 22), (31, 22)))):
        f.dot("beast_rust", 3 - m, *xs)
    # hides on a thong between them
    for i in range(27):
        x = 2 + i
        f.dot("beast_hide", 2, (x, round(-1 + 3.0 * (1 - ((i - 13) / 13.0) ** 2))))
    for x0, ph, lit in ((3, 0.0, 1), (23, 0.4, 0)):
        for j in range(13):
            sh = round(0.9 * wave(t, ph - j * 0.05) * j / 12.0)
            for i in range(6):
                if j > (9, 11, 10, 12, 9, 11)[i]:
                    continue
                s = 2 + lit - (i == 5) + (i == 0)
                r = "bone" if j in (4, 7) and i in (1, 2, 3, 4) or (i in (2, 3) and j in (5, 6)) else "beast_wine"
                f.put(x0 + i + sh, 1 + j, r, 3 if r == "bone" else s)
    # the stone: a step, a block, a table
    f.g(1, 28, [" 3444344443444344434443444344", "233323333233323332333233323332", "122212222122212221222122212221"], "beast_moor", rim=True)
    wall(f, 7, 19, 24, 27, "beast_shell", 0, 0, 4)
    f.g(4, 15, [
        " 4454445444544454445444 ",
        "233433343334333433343332",
        "123322332233223322332221",
        "  1111111111111111111  ",
    ], "beast_shell", rim=True)
    f.g(13, 20, ["  11  ", " 1dd1 ", "1deed1", "1d11d1", "1cddc1", " 1cc1 ", "  11  "], "beast_shell", "beast_amber")
    for x in (8, 10, 21, 23):
        f.dot("beast_shell", 1, (x, 21), (x, 22), (x, 25)); f.dot("beast_shell", 4, (x - 1, 23))
    if k % 8 in (2, 3, 4):
        f.dot("beast_amber", 5, (15, 22), (16, 22))
    # the bowl and its fire
    flame(f, 15.5, 10, k, 9, 17, "beast_amber")
    flame(f, 11.5, 10, (k + 3) % 8, 4, 8, "beast_amber"); flame(f, 19.5, 10, (k + 6) % 8, 4, 8, "beast_amber")
    f.g(9, 10, ["34454445445443", "23333343333332", " 233333333322 ", "   12233221   ", "  2333333322  "], "bone", rim=True)
    f.dot("beast_rust", 2, *[(x, 12) for x in range(11, 21, 3)])
    # small teeth set round its foot
    for x, h in ((5, 5), (8, 3), (23, 3), (26, 5)):
        spike(f, (x, 29), (x + (1 if x > 15 else -1), 29 - h), 2.6)
    for x, y in ((0, 16), (-1, 10), (2, 25), (31, 14), (30, 25), (32, 8)):  # cracks in the old bone
        f.dot("bone", 1, (x, y), (x + 1, y + 1)); f.dot("bone", 2, (x + 1, y + 2))
    f.px = {q: c for q, c in f.px.items() if q[1] < 31}
    return f


# --- the Fence's back-alley shop -----------------------------------------------------------------------
def chop_shop(k):
    f = Fig()
    t = k / 8.0
    # a chimney that was never straight
    smoke(f, 27, -12, t, 3, 8, 4, 1.8)
    f.g(23, -11, [" hiij ", " 3445 ", " 1233 ", " 2344 ", " 1223 ", "  3445", "  1233", "  2344", "  1223", " 3445 ", " 1233 ", " 2344 ", " 1223 "], "grave", "grave", "brass", rim=True)
    # plaster on crooked beams
    wall(f, 3, 0, 29, 12, "leather", 0, 0, 4)
    for a, b in (((3, 4), (4, 12)), ((12, 0), (11, 12)), ((21, -2), (22, 12)), ((29, -4), (28, 12))):
        f.limb([a, b], "wood", 2, 1)
    f.limb([(13, 11), (20, 3)], "wood", 1, 1, rim=False)
    f.g(5, 6, ["ghhhhg", "gde3eg" if k != 5 else "gcd3dg", "g3333g", "gdd3dg", "gghhgg"], "wood", "fire", "wood", rim=True)
    f.g(24, 4, ["ghhhg", "ge3dg", "gd3dg", "g333g", "gd3cg", "gghgg"], "wood", "fire", "wood", rim=True)
    # below: brick at the ends, the shop open between them
    wall(f, 3, 13, 29, 30, "grave", 4)
    for y in range(15, 31):
        for x in range(5, 20):
            f.put(x, y, "wood", 1 if (x - 5) % 4 else 0)
    f.dot("fire", 1, *[(x, y) for x in range(5, 20) for y in range(17, 28) if math.hypot(x - 11, (y - 21) * 1.2) < 5.5])
    f.limb([(2, 13), (30, 13)], "wood", 2, 0)
    f.limb([(20, 14), (20, 30)], "wood", 2, 0); f.limb([(4, 14), (4, 30)], "wood", 2, 0)
    # shelf of loot in the dark
    f.dot("wood", 3, *[(x, 19) for x in range(12, 19)])
    f.g(12, 16, ["hi 3 hj", "gh 3 gh", "gh34 gh"], "steel", "steel", "brass")
    # the tool board: hammer, spanner, saw
    f.g(22, 15, [
        "hiiiiiij",
        "h444g4g4",
        "hg3gg444",
        "hgnggg3g",
        "hgnggg3g",
        "hgmggg3g",
        "hggggggg",
        "hnn45454",
        "hng34343",
        "ghhhhhhi",
    ], "steel", "steel", "wood", "velvet", rim=True)
    # the roof: one long slope, patched
    for i in range(37):
        x = -2 + i
        top = 3.4 - i * 0.29 + 0.8 * math.sin(i / 36.0 * math.pi)
        for j in range(8):
            y = round(top) + j - 2
            row = j // 3
            s = 4 - row * 0.7 - 0.9 * (i / 36.0) - (1 if j % 3 == 2 else 0) - (0.8 if (i + row * 2) % 5 == 0 else 0)
            patch = 7 <= i <= 13 and 1 <= j <= 6
            if patch:
                s = 4 if j == 1 or i == 7 else 2 if j == 6 or i == 13 else 3
                s += 1 if (i, j) in ((8, 2), (12, 2), (8, 5), (12, 5)) else 0
            f.put(x, y, "brass" if patch else "velvet", max(1, min(5, round(s))))
    f.dot("gold", 4, *[(-2 + i, round(3.4 - i * 0.29 + 0.8 * math.sin(i / 36.0 * math.pi)) - 3) for i in range(24, 37)])
    # the hoist: a beam out of the gable and somebody's engine on the chain
    f.limb([(-5, 5), (6, 5)], "wood", 2, 0)
    f.limb([(-4, 10), (2, 6)], "wood", 1, 1, rim=False)
    f.g(-6, 6, ["hj", "gi"], "iron", "iron", "gold", rim=True)
    sw = 0.16 * wave(t)
    for j in range(7):
        f.dot("steel", 4 if j % 2 else 2, (round(-5 - sw * j), 8 + j))
    gear(f, round(-5 - sw * 11), 18, 3.6, 8, "brass", 0.2, 0)
    # the grinding wheel on its trestle, a blade held to it, sparks off it
    f.limb([(13, 24), (9, 30)], "wood", 2, 0); f.limb([(14, 24), (17, 30)], "wood", 2, 1)
    for y in range(18, 29):
        for x in range(8, 19):
            d = math.hypot(x - 13, y - 23)
            if d <= 5.2:
                a = (math.atan2(y - 23, x - 13) - t * TAU / 4) % (TAU / 4)
                f.put(x, y, "gold" if d < 1.2 else "stone", 4 if d < 1.2 else 5 if d > 4.2 and x + y < 35 else 2 if d > 4.2 and x + y > 38 else 0 if d > 4.95 else 3 if a * d < 1.3 else 4)
    f.g(12, 13, ["     45", "    45 ", "   45  ", "  45   ", " 45    ", "35     "], "steel", rim=True)
    f.dot("fire", 5, (11, 18), (10, 19), (11, 17))
    for i in range(10):
        q = (t * 2 + i / 10.0) % 1.0
        a = 0.1 + 0.7 * rnd(i, 9)
        x, y = 10 - 15 * q * math.cos(a), 18 - 7 * q * math.sin(a) + 11 * q * q
        f.dot("fire", 5 if q < 0.4 else 4 if q < 0.8 else 3, (round(x), round(y)))
        if q < 0.6:
            f.dot("fire", 3, (round(x) + 1, round(y)))
    # a crate of parts by the post
    f.g(22, 26, [" 4. 5. ", "hiiiiij", "g1212ih", "g2121gh", "ghhhhhi"], "steel", "steel", "wood", rim=True)
    return f


# --- HUD icons -----------------------------------------------------------------------------------------
def army(f):  # three spears crossed and tied
    for x0, x1, d in ((3, 12, 1), (12, 3, 0)):
        f.limb([(x0, 14), (x1, 4)], "wood", 2, d - 1)
    f.limb([(7.5, 14), (7.5, 4)], "wood", 2, -1)
    f.g(6, 1, [".5..", "345.", "345.", "345.", ".4.."], "steel", rim=True)
    f.g(1, 1, ["45..", "345.", "2345", ".23."], "steel", rim=True)
    f.g(11, 1, ["..45", ".345", "2344", ".23."], "steel", rim=True)
    f.g(5, 7, ["cddddc", "bccccb", ".b..c."], "steel", "red", rim=True)


def rank(f):  # a star over a gold chevron
    f.g(1, 7, [
        "......ij......",
        "....hiiijj....",
        "..hhiiiiiijj..",
        "ghhiiiiiiiiijj",
        "ghhiiih.iiiiij",
        "ghiih.....iiij",
        "ghh.........ij",
    ], "gold", "gold", "gold", rim=True)
    f.g(4, 1, [
        "...45...",
        "..4455..",
        "34444455",
        ".334444.",
        ".33..44.",
    ], "white", rim=True)


def muster(f):  # three reels in a gilt frame
    f.g(0, 2, [
        ".gijjjjjjjjjji..",
        "gihhhhhhhhhhhhg.",
        "ghA4444A4444Ah45",
        "ghA5555A5555Ah45",
        "ghA5445A5445Ah3.",
        "ghA5445A5445Ah3.",
        "ghA5555A5555Ah3.",
        "ghA4444A4444Ah3.",
        "gghhhhhhhhhhhg3.",
        "fgiiiiiiiiiiigf.",
        ".gghhhhhhhhhgg..",
        "..ffffffffffff..",
    ], "white", "iron", "gold")
    for x, ramp in ((5, "red"), (10, "cyan")):
        f.g(x - 1, 6, [".4.", "444", "343", ".3."] if ramp == "red" else ["444", "343", "343", ".4."], ramp)
    f.g(13, 1, ["45", "34"], "red", rim=True)


def heavy(f):  # an iron weight with a ring
    f.g(1, 1, [
        ".....2444.....",
        "....24..43....",
        "....2....3....",
        "....23..32....",
        "...hiiiiiij...",
        "..2344444443..",
        "..2344444443..",
        ".233444444433.",
        ".233444444432.",
        ".223344444332.",
        "22334444443322",
        "22333333333322",
        "12222222222221",
        ".111111111111.",
    ], "steel", "red", "gold")
    f.g(6, 8, ["ijji", "hiih", "ghhg"], "steel", "red", "gold")


def die(f):  # a die on its corner, five up
    f.g(1, 1, [
        "...4555555554.",
        "..45555A55553.",
        ".455A55555532.",
        "4555555A55322.",
        "44444444433222",
        "43333333332222",
        "433A333A3322A2",
        "43333333332222",
        "43333A3333222.",
        "4333333333222.",
        "433A333A33A2..",
        "4333333333222.",
        "433333333322..",
        ".22222222221..",
    ], "white", "ink" if "ink" in core.RAMPS else "iron")


def hire(f):  # two cards, the front one with a red stone
    f.g(5, 0, ["45555554.", "455555554", "455555554", "455555554", "355555554", "355555553", "355555553", "355555553", "345555553", ".33333332"], "steel", rim=True)
    f.g(1, 3, [
        "455555554",
        "555555554",
        "555545554",
        "5554d4554",
        "554ddd454",
        "54ddddd44",
        "554dcd454",
        "5554c4554",
        "555545554",
        "555555554",
        "455555553",
        ".3333333.",
    ], "white", "red", rim=True)


# --- the lamp ------------------------------------------------------------------------------------------
def lamp(k):
    f = Fig()
    t = k / 6.0
    # foot and post
    for y in range(0, 10):
        f.dot("post", 4, (7, y)); f.dot("post", 2, (8, y))
    f.g(4, 9, ["  4432  ", "  2221  ", "  4332  ", "  4332  ", " 443322 ", "44433322", "22222221"], "post")
    f.g(5, 2, ["344432", " 2221 "], "post")
    f.dot("tarnish", 3, (7, 7), (7, 12)); f.dot("tarnish", 2, (8, 6), (8, 13), (6, 14))
    # the arms under the head
    f.g(3, -4, ["4        2", "34      32", " 34    32 ", "  344332  "], "post", rim=True)
    # the head: glass between ribs under a pointed cap
    f.g(3, -16, [
        "    43    ",
        "    43    ",
        "   4432   ",
        "  443322  ",
        " 44333222 ",
        "3322222211",
        " 3bccccb2 ",
        " 3bccccb2 ",
        " 3bccccb2 ",
        " 3bccccb2 ",
        "  3bccb2  ",
        "  333222  ",
    ], "post", "wick", rim=True)
    sway = round(0.7 * wave(t))
    tall = 4 if wave(t, 0.15) > -0.3 else 3
    for j in range(tall):
        y = -6 - j
        f.dot("wick", 5 if j < 3 else 4, (7 + (sway if j > 1 else 0), y))
        if j < 3:
            f.dot("wick", 5 if j == 1 else 4, (8 + (sway if j > 1 else 0), y))
    f.dot("wick", 4, (6, -7 - k % 2), (9, -8 + k % 3 // 2))
    return f


def build():
    PACK.dress = dict(core.HUMAN_DRESS)
    PACK.add("armory", 32, 80, {"idle": [armory(k) for k in range(8)]}, (15, 20))
    PACK.dress = dict(core.BEAST_DRESS)
    PACK.add("bone_altar", 32, 72, {"idle": [bone_altar(k) for k in range(8)]}, (16, 4))
    PACK.dress = {}
    PACK.add("chop_shop", 32, 80, {"idle": [chop_shop(k) for k in range(8)]}, (14, 21))
    PACK.add("lamp", 16, 56, {"idle": [lamp(k) for k in range(6)]})
    for k, fn in (("army", army), ("rank", rank), ("muster", muster), ("heavy", heavy), ("die", die), ("hire", hire)):
        icon("icon_" + k, fn)
