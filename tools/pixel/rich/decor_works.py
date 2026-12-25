"""What people built on the mission maps: the three commanders' research buildings, the HUD icons of their work, and the
railway, the foundry and the wrecks that stand about. See docs/rich-style.md. Scenery is duller than any troop."""
import math
import core
import land  # its ramps
from core import Fig, PACK, rnd
from beasts import mass, poly, spike, line
from icons import icon
from missions import TAU, wave, wall, flame, rib, steps, gem
from machines import wheel

core.RAMPS.update({
    "plank":  ["#20151a", "#3b2927", "#5b4133", "#7d5c42", "#9d7a57", "#bf9f78"],
    "brick":  ["#23131a", "#432529", "#663934", "#855142", "#a36c56", "#c29479"],
    "hulk":   ["#16151b", "#2c2b33", "#45454e", "#62626a", "#838388", "#abaaa7"],
    "canvas": ["#28231f", "#4b4238", "#6f634f", "#908367", "#afa281", "#cec2a2"],
    "faded":  ["#26121a", "#4a2028", "#743432", "#9a4e42", "#b9745e", "#d6a68a"],
    "scale":  ["#26140f", "#4a291d", "#73442b", "#97613d", "#b58254", "#d2ad82"],
    "haze":   ["#2b2829", "#423d3d", "#5e5856", "#7b7470", "#989089", "#b4aca2"],
})


# --- pieces ------------------------------------------------------------------------------------------
def noise(x, y, size, seed):
    """Smooth 0..1 blotches about `size` pixels across."""
    i, j = math.floor(x / size), math.floor(y / size)
    u, v = x / size - i, y / size - j
    a, b, c, d = (rnd(i + p, j + q, seed) for p, q in ((0, 0), (1, 0), (0, 1), (1, 1)))
    return (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v


def rusted(seed, much=0.5, step=3):
    """Old plate: blotches of rust on dull iron."""
    def at(x, y):
        n = noise(x, y, 4.5, seed)
        s = step - (1 if rnd(x // 2, y, seed + 1) < 0.1 else 0)
        return ("scale", max(1, s - (n < much - 0.18))) if n < much else ("hulk", s)
    return at


def post(f, x0, y0, x1, y1, ramp, hi=4, lo=1):
    """An upright: flat bands of tone, light on the left."""
    w = x1 - x0 + 1
    f.paint({(x, y): (ramp, max(lo, hi - round((hi - lo) * (x - x0) / max(1, w - 1)))) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)})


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


def smoke(f, x, y, t, n=3, rise=14, drift=5, size=2.4, ramp="haze"):
    """Puffs that swell, thin out and are gone at the top. In one loop each only climbs to where the next one was."""
    for i in range(n):
        q = (t + i) / n
        r = size * (0.55 + 0.9 * q) if q < 0.6 else size * 1.09 * (1 - q) / 0.4
        if r > 0.6:
            f.ball(x + drift * q * q + 0.8 * wave(q), y - rise * q, r, r * 0.85, ramp, lo=2, hi=4, rim=False)


def clods(f, x0, x1, y, seed=1):
    """Earth thrown up round the foot of a thing that sank."""
    for x in range(x0, x1 + 1):
        h = 1 + round(2.2 * noise(x, 0, 4, seed))
        for j in range(h):
            f.put(x, y - j, "earth", 4 if j == h - 1 and rnd(x, seed) > 0.4 else 3 if j == h - 1 else 2)


# --- the Marshal's armory ------------------------------------------------------------------------------
def armory(k):
    f = Fig()
    drop = (0, 0, 2, 6, 6, 4, 2, 1)[k]
    hot = k in (3, 4)
    steps(f, 0, 31, 31, 2)
    # the forge's stack, and heat in its throat
    smoke(f, 4.5, -11, k / 8.0, 3, 8, 3, 1.8, "smoke")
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
    smoke(f, 27, -12, t, 3, 8, 4, 1.8, "smoke")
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
def gather(f):  # a pickaxe over an orange crystal
    gem(f, (4, 14), (2, 5), 6, "seam"); gem(f, (8, 14.5), (8, 8), 5, "seam")
    f.limb([(13.5, 13.5), (8, 6)], "wood", 2, 0)
    f.g(1, 1, [
        ".......345555.",
        ".....34445....",
        "....23444.....",
        "...234hij.....",
        "..234.ghi.....",
        ".234..........",
        ".34...........",
        ".4............",
        ".4............",
    ], "steel", "red", "gold", rim=True)


def cancel(f):  # a bold cross, nothing else
    for y in range(1, 15):
        for x in range(1, 15):
            a, b = x - y, x + y - 15
            if min(abs(a), abs(b)) <= 2 and not (max(abs(a), abs(b)) > 11):
                near = a if abs(a) <= abs(b) else b
                f.put(x, y, "red", 4 if (a if abs(a) <= abs(b) else -b) == 2 or y == 1 else 2 if (a if abs(a) <= abs(b) else -b) == -2 or y == 14 else 3)


def scrap(f):  # a tower broken open, an arrow down: take it down
    f.g(1, 1, [
        "44.44.4.......",
        "33.33.33......",
        "3444433334....",
        "2333123332....",
        "344411334.....",
        "2333112.......",
        "34443334......",
        "233323334.....",
        "344443334.....",
        "2333233323....",
        "34411133.4....",
        "23311123333...",
        "3441113344434.",
        "22211122322232",
    ], "steel", rim=True)
    f.g(8, 3, [
        ".cdd..",
        ".cdd..",
        ".ccd..",
        ".ccd..",
        ".bcd..",
        "ccccdd",
        ".bccd.",
        "..bc..",
    ], "steel", "red", rim=True)


def worker(f):  # a miner's helmet with its lamp lit
    f.g(1, 2, [
        ".....hiij.....",
        "...hhiiiijj...",
        "..ghhiiiiiij..",
        ".gghhi34445ij.",
        ".gghh3dddde5i.",
        ".gghh3deWWd4i.",
        "ggghh3dWWWd3i.",
        "ggghh2cdddc3i.",
        "ggghhh12222hi.",
        "ghhiiiiiiiiijj",
        "fggghhhhhhhhii",
        "..11......11..",
    ], "leather", "cyan", "gold")
    for q, c in list(f.px.items()):
        if isinstance(c, tuple) and c[0] == "leather" and q[1] < 12:
            f.px[q] = ("steel", c[1])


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


# --- crates, barrels, sacks ----------------------------------------------------------------------------
def crate(f, x, y, w, h, ramp="plank", mark=False):
    """A framed crate with its lid in view; (x, y) its lower left corner."""
    top = y - h + 1
    for i in range(w):
        f.put(x + i, top - 1, ramp, 4); f.put(x + i, top - 2, ramp, 5 if i % 5 == 1 else 4)
        f.put(x + i, top - 3, ramp, 3)
    cells = {}
    for j in range(h):
        for i in range(w):
            edge = i in (0, 1, w - 2, w - 1) or j in (0, 1, h - 2, h - 1)
            brace = abs(i / (w - 1.0) - (1 - j / (h - 1.0))) * w < 1.2
            s = (4 if j == 0 or i == 0 else 2 if j == h - 1 or i == w - 1 else 3) if edge else 3 if brace else (1 if i % 3 == 1 else 2)
            cells[x + i, top + j] = (ramp, s)
    f.paint(cells)
    for i, j in ((1, 1), (w - 2, 1), (1, h - 2), (w - 2, h - 2)):
        f.put(x + i, top + j, "hulk", 4)


def cask(f, x, y, ramp="plank", band="hulk"):
    """A barrel 9 wide and 12 high, seen from a little above."""
    f.g(x, y - 11, [
        "  44444  ",
        " 4212124 ",
        "432121234",
        "bdddeddcA",
        "234334322",
        "334334322",
        "334334321",
        "334334322",
        "234334321",
        "bcddddccb",
        " 2343321 ",
        "  22221  ",
    ], ramp, band, rim=True)


def crate_a():
    f = Fig()
    crate(f, 1, 15, 14, 11)
    return f


def crate_b():
    f = Fig()
    crate(f, 1, 19, 17, 12)
    crate(f, 4, 6, 12, 9)
    f.dot("faded", 3, (9, 1), (10, 1), (9, 2), (10, 2), (8, 1), (11, 2))
    return f


def barrel():
    f = Fig()
    cask(f, 1, 11)
    return f


def barrels():
    f = Fig()
    cask(f, 5, 14)
    cask(f, 0, 18); cask(f, 10, 19)
    f.dot("scale", 3, (12, 13), (13, 14)); f.dot("scale", 2, (12, 14), (17, 12))
    return f


def sack(f, x, y, rx, ry, ramp="canvas"):
    mass(f, [(x, y, rx, ry), (x, y + ry * 0.3, rx * 1.05, ry * 0.75)], ramp, lo=2, hi=4)
    f.g(round(x) - 2, round(y - ry) - 2, ["45.45", " 343 ", " bcb "], ramp, "plank", rim=True)
    f.dot(ramp, 2, (round(x + 1), round(y - 1)), (round(x + 1), round(y)), (round(x + 2), round(y + 1)))
    f.dot(ramp, 5, (round(x - rx * 0.5), round(y - ry * 0.2)), (round(x - rx * 0.5), round(y - ry * 0.2) + 1))


def sacks():
    f = Fig()
    sack(f, 9, 7, 4, 5)
    sack(f, 4, 11, 4, 4.4, "plank"); sack(f, 11.5, 12, 4, 3.4)
    return f


# --- the railway ----------------------------------------------------------------------------------------
def cart():
    f = Fig()
    for i, (x, y, r) in enumerate(((8, 11, 3), (13, 9, 3.6), (18, 10.5, 3.2), (22, 12, 2.4), (5, 13, 2))):  # a little ore
        f.ball(x, y, r, r * 0.85, "ash", lo=1, hi=4)
    for x, y in ((12, 8), (17, 10), (8, 10), (21, 11)):
        f.dot("seamdeep", 3, (x, y), (x + 1, y)); f.dot("seamdeep", 4, (x, y - 1)); f.dot("seamdeep", 2, (x + 1, y + 1))
    tint = rusted(3, 0.45)
    f.paint(poly([(2, 13), (26, 13), (23, 23), (5, 23)], lambda x, y: tint(x, y)))
    f.paint({(x, y): ("hulk", 5 - (y - 12) * 2 - (x > 20)) for x in range(1, 27) for y in (12, 13)})
    for x in (7, 14, 21):
        f.limb([(x, 14), (x + (14 - x) // 7, 22)], "hulk", 1, 0)
        f.dot("hulk", 5, (x, 15), (x + (14 - x) // 7, 21))
    f.box(4, 22, 23, 23, "hulk", lo=1, hi=3)
    f.dot("hulk", 3, (24, 22), (25, 22), (26, 21), (26, 20)); f.dot("hulk", 2, (25, 23))
    for x in (8.5, 19.5):
        wheel(f, x, 24, 3.4, 0.06, "hulk", "hulk"); f.dot("scale", 4, (round(x), 24))
    return f


def handcar():
    f = Fig()
    # the pump: an A-frame and a long rocking bar with a grip at each end
    f.limb([(10, 19), (13, 8)], "hulk", 2, 1); f.limb([(18, 19), (15, 8)], "hulk", 2, 1)
    f.dot("hulk", 3, *[(x, 14) for x in range(12, 17)])
    f.limb([(3, 4), (25, 11)], "faded", 2, 0)
    f.g(0, 1, ["455", "3.4", "3.."], "plank", rim=True)
    f.limb([(1, 3), (5, 3)], "plank", 2, 0); f.limb([(23, 11), (27, 11)], "plank", 2, 0)
    f.cut((0, 1), (1, 1), (2, 1), (0, 2), (2, 2), (0, 3))
    f.g(12, 6, [".45.", "4553", "3432", ".22."], "hulk", rim=True)
    # the deck, planks end on
    f.g(1, 18, ["34443444344434443444344434", "23332333233323332333233323", "ggggggggggggggggggggggggff", " f    f     f     f    f  "], "plank", "plank", "hulk", rim=True)
    for x in (7, 20):
        wheel(f, x, 23.5, 3.8, 0.06, "hulk", "hulk"); f.dot("scale", 4, (x, 23), (x, 24))
    f.dot("hulk", 4, *[(x, 24) for x in range(11, 17)]); f.dot("hulk", 2, *[(x, 25) for x in range(11, 17)])
    return f


def signal(k):
    f = Fig()
    on = (0.15, 0.7, 1.0, 1.0, 0.7, 0.15)[k]
    f.g(3, 13, ["  3444  ", " 233333 ", "12222222"], "paving", rim=True)
    post(f, 6, -9, 8, 12, "hulk", 4, 2)
    for y in range(-6, 12, 3):  # rungs
        f.dot("hulk", 3, (9, y), (10, y), (11, y)); f.dot("hulk", 2, (11, y + 1), (11, y + 2))
    f.dot("scale", 3, (6, 9), (7, 9), (6, 8), (7, 2), (7, 3), (8, 4)); f.dot("scale", 2, (8, 9), (7, 10))
    f.g(4, -1, ["bcccccb", "4555554", "bcccccb"], "canvas", "faded", rim=True)
    # the lamp in its round board
    for y in range(-19, -7):
        for x in range(1, 14):
            d = math.hypot(x - 7, y + 13)
            if d <= 5.4:
                up = (x - 7) + (y + 13) < -2
                if d > 3.6:
                    f.put(x, y, "hulk", (4 if up else 2) if d > 4.6 else 1)
                else:
                    f.put(x, y, "glow", (5 if d < 1.6 else 4 if d < 2.8 else 3) if on == 1 else (4 if d < 1.6 else 3 if d < 2.8 else 2) if on > 0.5 else 2 if d < 1.6 else 1)
    f.dot("glow", 5 if on > 0.5 else 3, (6, -15))
    f.g(1, -20, ["  344444   ", " 34444444  ", "33.......43"], "hulk", rim=True)
    return f


def buffer():
    f = Fig()
    for x in (3, 17):
        f.limb([(x + 1, 11), (x + 4 if x < 9 else x - 1, 23)], "plank", 2, 1)
        post(f, x, 5, x + 3, 23, "plank", 4, 2)
        f.g(x, 4, ["4555"], "plank", rim=True)
        f.dot("hulk", 3, *[(x + i, 20) for i in range(4)])
    f.paint({(x, y): (("faded" if ((x - y) // 4) % 2 else "canvas"), 4 if y == 9 else 2 if y == 15 else 3) for x in range(0, 24) for y in range(9, 16)})
    for x in (5, 18):
        f.ball(x, 12, 3.2, 3.2, "hulk", lo=2, hi=4)
        f.dot("hulk", 5, (x - 1, 11)); f.dot("hulk", 1, (x, 12), (x + 1, 12), (x, 13), (x + 1, 13))
    f.g(0, 22, ["3.44....3344....43.4", "223332222333222233232"], "ash")
    f.px = {q: c for q, c in f.px.items() if q[1] < 24}
    return f


# --- wrecks --------------------------------------------------------------------------------------------
def hole(f, cells, lip="scale"):
    """A burnt-through hole: black, a torn lit edge below and to the right."""
    cells = set(cells)
    for x, y in cells:
        for q in ((x + 1, y), (x, y + 1)):
            if q not in cells and q in f.px:
                f.px[q] = (lip, 4)
    for q in cells:
        f.px[q] = ("hulk", 0)


def blot(cx, cy, rx, ry, seed=0):
    return [(x, y) for y in range(int(cy - ry - 1), int(cy + ry + 2)) for x in range(int(cx - rx - 1), int(cx + rx + 2))
            if math.hypot((x - cx) / rx, (y - cy) / ry) <= 0.8 + 0.4 * rnd(x, y, seed)]


def wreck_a():
    f = Fig()
    tint, low = rusted(11, 0.5), rusted(17, 0.55, 2)
    # the gun, split at the end, still up
    f.limb([(28, 25), (41, 19)], "hulk", 3, 0)
    f.g(39, 15, ["  .34", " 34. ", "344  ", "  345", "   34"], "scale", rim=True)
    # the turret, slewed round
    f.paint(poly([(12, 31), (15, 22), (27, 20), (32, 24), (32, 31)], lambda x, y: (tint(x, y)[0], tint(x, y)[1] + (y < 24) - (x > 28))))
    f.g(17, 18, [" 34445 ", "2333334", " 11111 "], "hulk", rim=True)
    for x in (16, 20, 24, 28):
        f.dot("hulk", 5, (x, 29))
    hole(f, blot(23, 26, 2.6, 2.2, 4))
    # the hull, nose up, tail in the ground
    f.paint(poly([(2, 38), (6, 31), (36, 27), (46, 33), (42, 40), (4, 44)], lambda x, y: (tint(x, y)[0], tint(x, y)[1] + (1 if y < 32 - (x - 6) * 0.11 else 0))))
    f.dot("hulk", 1, *line((5, 36), (44, 32)))
    for x in range(8, 42, 5):
        f.dot("hulk", 5, (x, round(34.4 - x * 0.1)))
    hole(f, blot(13, 34.5, 3.4, 2, 2)); hole(f, blot(36, 32, 2, 1.6, 6))
    f.g(24, 31, ["cddc", "deed", "cddc"], "hulk", "faded")  # what is left of its badge
    # the track: links over road wheels, one wheel gone
    f.paint(poly([(1, 44), (5, 37), (41, 34), (47, 38), (44, 47), (2, 48)], lambda x, y: low(x, y)))
    for i in range(12):
        x = 5 + i * 3.4
        y = 37.5 - i * 0.27
        f.g(round(x), round(y) - 1, ["344", "122"], "hulk", rim=True)
    for i, x in enumerate((9, 17, 25, 33, 41)):
        y = 44 - i * 0.5
        if i == 2:
            hole(f, blot(x, y, 2.8, 2.6, 8))
            continue
        f.ball(x, y, 3.5, 3.4, "scale" if i in (1, 4) else "hulk", lo=2, hi=4)
        f.dot("hulk", 1, (x, round(y)), (x + 1, round(y)), (x, round(y) + 1), (x + 1, round(y) + 1))
    # a length of track thrown off
    clods(f, -1, 48, 47, 5)
    f.g(0, 43, [".3445.", "223334"], "earth")
    return f


def wreck_b():
    f = Fig()
    tint = rusted(23, 0.45)
    # the stump of the leg that went, wires out of it
    f.limb([(12, 25), (7, 30)], "hulk", 5, 1)
    f.dot("scale", 4, (4, 31), (5, 33), (3, 33)); f.dot("scale", 3, (4, 32), (6, 34), (3, 34)); f.dot("faded", 3, (7, 34), (7, 35))
    # the leg it kneels on: thigh forward, shin back along the ground
    f.limb([(24, 25), (31, 30)], "scale", 6, 0)
    f.limb([(31, 32), (22, 37)], "hulk", 5, 0)
    f.ball(31.5, 31, 3.6, 3.6, "hulk", lo=2, hi=4); f.dot("hulk", 1, (31, 31), (32, 31), (31, 32), (32, 32))
    f.g(16, 35, ["  3444", " 23333", "123333", "112222"], "hulk", rim=True)
    # the trunk, bowed
    f.paint(poly([(7, 13), (12, 6), (27, 5), (34, 13), (31, 23), (24, 28), (12, 27)], lambda x, y: (tint(x, y)[0], tint(x, y)[1] + (y < 9) - (x > 29 or y > 24))))
    f.dot("hulk", 1, *line((9, 19), (32, 17)))
    f.dot("hulk", 1, *line((19, 6), (20, 17)))
    for x, y in ((11, 11), (16, 8), (24, 8), (12, 22), (18, 23), (24, 22), (29, 20)):
        f.dot("hulk", 5, (x, y)); f.dot("hulk", 1, (x + 1, y + 1))
    hole(f, blot(14, 14.5, 3.4, 2.8, 3)); hole(f, blot(22, 24, 2.0, 1.4, 5))
    # its head: a hood with a dead lens
    f.g(24, 8, ["  344445 ", " 23333345", "2331111345", "2331bb1134", "2331b1113 ", " 2233333  ", "  11222  "], "hulk", "faded", rim=True)
    # exhausts, one bent
    f.limb([(12, 8), (12, 2)], "scale", 3, 0); f.limb([(17, 7), (17, 3), (14, 0)], "hulk", 2, 1)
    # the gun arm, dug in ahead
    f.limb([(29, 18), (35, 24)], "hulk", 4, 1)
    f.limb([(35, 24), (38, 36)], "hulk", 4, 0)
    f.dot("scale", 3, (36, 28), (37, 28), (36, 29), (37, 32), (38, 32), (38, 33))
    f.g(0, 37, ["..34..", ".2334.", "122333"], "hulk", rim=True)  # the foot it lost
    clods(f, 0, 39, 39, 9)
    return f


# --- the foundry -----------------------------------------------------------------------------------------
def courses(x, y, seed=0, hi=3):
    """One pixel of brickwork: joints a step down, a few odd bricks."""
    row = y // 3
    col = (x + (row % 2) * 3) // 6
    if y % 3 == 2 or (x + (row % 2) * 3) % 6 == 5:
        return ("brick", max(1, hi - 2))
    r = rnd(col, row, seed)
    return ("brick", max(1, hi + (r > 0.85) - (r < 0.2)))


def chimney(k):
    f = Fig()
    smoke(f, 13.5, -35, k / 8.0, 4, 17, 8, 3.2)
    f.dot("hulk", 0, *[(x, -33) for x in range(9, 19)])
    cells = {}
    for y in range(-31, 21):
        half = 5.2 + (y + 31) * 0.055
        for x in range(math.ceil(13.5 - half), math.floor(13.5 + half) + 1):
            u = (x - 13.5) / half
            r, s = courses(x, y, 5, 4 if u < -0.45 else 3 if u < 0.45 else 2)
            cells[x, y] = (r, s)
    f.paint(cells)
    for y in (-24, -12, 1, 13):  # hoops
        half = 6 + (y + 31) * 0.055
        a, b = math.ceil(13.5 - half), math.floor(13.5 + half)
        f.paint({(x, y + j): ("scale" if rnd(x // 3, y) < 0.35 else "hulk", (4, 2)[j] - (x > 17) * (1 - j)) for x in range(a, b + 1) for j in (0, 1)})
        f.dot("hulk", 5, (12, y)); f.dot("hulk", 1, (12, y + 1))
    # the crown
    f.g(6, -34, ["4443344433443344", "3322332233223322", ".13221332213221."], "brick", rim=True)
    # its foot, with a little door
    f.paint({(x, y): courses(x, y, 8, 4 if x < 8 else 3 if x < 20 else 2) for x in range(3, 25) for y in range(17, 28)})
    f.dot("paving", 4, *[(x, 16) for x in range(3, 25)]); f.dot("paving", 2, *[(x, 17) for x in range(3, 25)])
    f.g(10, 20, [" 3444 ", "344445", "331233", "322223", "331233", "322223", "331233", "222222"], "hulk", rim=True)
    f.dot("glow", 2, *[(x, 24) for x in range(12, 14)]); f.dot("glow", 1, (12, 22), (13, 22))
    return f


def boiler(k):
    f = Fig()
    t = k / 6.0
    smoke(f, 9.5, 1, t, 3, 8, 3, 1.9)
    f.g(7, 2, ["34445", ".233.", ".233.", ".233.", ".233.", ".122."], "hulk", rim=True)
    for x in (5, 22):  # brick cradles
        f.paint({(i, y): courses(i, y, 2, 3) for i in range(x, x + 6) for y in range(23, 32)})
    # the barrel of it
    tint = rusted(31, 0.42)
    cells = {}
    for y in range(7, 27):
        for x in range(0, 32):
            e = max(0, 4 - x, x - 27)
            if abs(y - 16.5) > 9.6 - 0.28 * e * e:
                continue
            v = (y - 7) / 19.0
            r, s = tint(x, y)
            cells[x, y] = (r, max(1, s + (1 if v < 0.3 else 0 if v < 0.65 else -1)))
    f.paint(cells)
    for x in (5, 14, 26):  # straps with their rivets
        f.paint({(x + i, y): ("hulk", (4 if y < 13 else 3 if y < 20 else 2) - i) for i in (0, 1) for y in range(7, 27)}, rim=True)
        f.dot("hulk", 5, *[(x, y) for y in range(9, 26, 4)])
    # the gauge, its needle trembling
    f.g(17, 11, [" 3444 ", "3555b4", "355b54", "35b552", "355552", " 2222 "], "canvas", "faded", rim=True)
    for x, y in ((21, 12), (20, 13), (19, 14)):
        f.dot("canvas", 5, (x, y))
    f.dot("faded", 1, (19, 14)); f.dot("faded", 2, (20, 13)) if k % 3 else f.dot("faded", 2, (19, 13))
    f.dot("faded", 2, (21, 12)) if k % 3 else f.dot("faded", 2, (20, 12))
    f.g(8, 15, ["..4..", ".434.", "43533", ".333.", "..2.."], "faded", rim=True)  # the wheel of its valve
    return f


def pipe(f, pts, w, ramp="hulk"):
    """A fat pipe through corners it rounds off: a light line along its lit side, dark along the other."""
    best = {}
    for a, b in zip(pts, pts[1:]):
        dx, dy = b[0] - a[0], b[1] - a[1]
        L = math.hypot(dx, dy)
        nx, ny = -dy / L, dx / L
        if nx + ny > 0:
            nx, ny = -nx, -ny
        for y in range(int(min(a[1], b[1]) - w), int(max(a[1], b[1]) + w) + 1):
            for x in range(int(min(a[0], b[0]) - w), int(max(a[0], b[0]) + w) + 1):
                u = max(0.0, min(1.0, ((x - a[0]) * dx + (y - a[1]) * dy) / (L * L)))
                qx, qy = x - a[0] - dx * u, y - a[1] - dy * u
                d = math.hypot(qx, qy)
                if d <= w / 2.0 and d < best.get((x, y), (99,))[0]:
                    v = (qx * nx + qy * ny) / (w / 2.0)
                    best[x, y] = (d, 4 if 0.2 < v < 0.75 else 1 if v < -0.6 else 2 if v < -0.2 else 3)
    f.paint({q: (ramp, s) for q, (d, s) in best.items()})


def collar(f, x, y, w, h, ramp="hulk"):
    """A bolted flange, upright (w > h) or lying."""
    f.paint({(x + i, y + j): (ramp, (4 if i + j == 0 or (j == 0 and w > h) or (i == 0 and h > w) else 2 if (j == h - 1 and w > h) or (i == w - 1 and h > w) else 3)) for i in range(w) for j in range(h)})
    for m in range(1, max(w, h) - 1, 3):
        f.dot(ramp, 5, (x + m, y) if w > h else (x, y + m))


def pipes():
    f = Fig()
    pipe(f, [(12.5, 31), (12.5, 18.5), (15, 16), (25, 16), (28, 19), (28, 31)], 5.6, "scale")
    collar(f, 20, 12, 2, 9)
    collar(f, 24, 24, 9, 2)
    pipe(f, [(2.5, 31), (2.5, 25.5), (5, 23), (18, 23), (20.5, 25.5), (20.5, 31)], 5.2, "hulk")
    collar(f, -1, 28, 8, 2); collar(f, 17, 28, 8, 2); collar(f, 9, 19, 2, 8)
    f.dot("scale", 3, (5, 22), (6, 22), (6, 23), (14, 23), (15, 23), (15, 24)); f.dot("scale", 2, (7, 23), (14, 24))
    f.px = {q: c for q, c in f.px.items() if q[1] < 32}
    clods(f, -1, 31, 31, 3)
    return f


def gears():
    f = Fig()
    gear(f, 15, 9, 7.2, 10, "hulk", 0.15, 4)
    gear(f, 5.5, 16.5, 4.6, 8, "scale", 0.1, 0)
    gear(f, 18, 18, 3.6, 7, "scale", 0.3, 0)
    f.g(9, 20, [" 344 ", "34134", "23332"], "hulk", rim=True)  # one lying flat
    return f


def crane(k):
    f = Fig()
    # the mast: two rails and a lattice
    f.limb([(10, 36), (10, -8)], "scale", 2, 0); f.limb([(16, 36), (16, -8)], "scale", 2, 1)
    for i in range(7):
        y = 32 - i * 6
        a, b = 10, 15
        f.limb([(a + 1, y), (b, y - 5)], "hulk", 1, 0, rim=False); f.limb([(a + 1, y), (b, y)], "hulk", 1, 1, rim=False)
    # the jib, and the stays that hold it
    f.limb([(13, -11), (35, -3)], "hulk", 1, 0, rim=False); f.limb([(13, -11), (3, 3)], "hulk", 1, 1, rim=False)
    f.limb([(4, 2), (36, -3)], "scale", 3, 0)
    for x in range(7, 36, 5):
        f.dot("hulk", 5, (x, round(2.2 - x * 0.15))); f.dot("scale", 1, (x + 2, round(3 - x * 0.15)))
    f.g(11, -13, [" 344 ", "23334", "23334", " 122 "], "hulk", rim=True)
    f.g(1, 0, ["34445", "23334", "23233", "23333", "12222"], "hulk", rim=True)  # the counterweight
    # the hook on its cable
    a = 0.17 * wave(k / 8.0)
    x0, y0 = 35, -1
    f.g(33, -4, [" 344 ", "34543", " 233 "], "hulk", rim=True)
    for j in range(1, 17):
        f.dot("hulk", 3 if j % 3 else 4, (round(x0 + math.sin(a) * j), y0 + j))
    hx, hy = round(x0 + math.sin(a) * 18), y0 + 16
    f.g(hx - 2, hy, [".343.", ".233.", "..4..", "..34.", "4..34", "34.34", ".333."], "hulk", rim=True)
    # the winch at its foot
    f.g(6, 35, ["34443444344434", "23332333233323", "12221222122212", "33334444333444", "22223333222333"], "plank", rim=True)
    f.g(19, 28, [" 3444 ", "3b34b4", "2a33a3", "2b33b3", "2a32a3", "1a22a2", " 1112 "], "hulk", "canvas", rim=True)
    f.dot("hulk", 4, (25, 31), (26, 31), (26, 30), (26, 29))
    return f


def furnace(k):
    f = Fig()
    t = k / 6.0
    smoke(f, 18, 1, t, 3, 8, 4, 2.0)
    # a hood, shoulders, a square body
    f.g(13, 2, ["3444444433", ".23333332.", ".23333332."], "hulk", rim=True)
    f.paint(poly([(13, 5), (23, 5), (33, 15), (3, 15)], lambda x, y: courses(x, y, 3, 4 if x < 11 else 3 if x < 25 else 2)))
    f.paint({(x, y): courses(x, y, 4, 4 if x < 6 else 3 if x < 29 else 2) for x in range(2, 34) for y in range(15, 36)})
    f.paint({(x, y): ("hulk", (4, 2)[y - 15] if x < 28 else (3, 1)[y - 15]) for x in range(1, 35) for y in (15, 16)})
    f.dot("hulk", 5, *[(x, 15) for x in range(4, 34, 6)])
    for x in (4, 30):  # buckstays
        post(f, x, 17, x + 1, 35, "hulk", 4, 2); f.dot("scale", 3, (x, 24), (x + 1, 25), (x, 30))
    # the mouth: a stone arch with fire behind bars
    for y in range(18, 36):
        for x in range(8, 28):
            d = math.hypot(x - 17.5, min(0, y - 27)) if y < 27 else abs(x - 17.5)
            if d <= 9.4:
                if d > 6.8:
                    a = int(math.atan2(min(0, y - 27), x - 17.5) * 4.2) if y < 27 else y // 4
                    f.put(x, y, "paving", 4 if a % 2 else 3)
                else:
                    f.put(x, y, "glow", 0 if y < 24 and d > 5 else 1)
    kk = k * 8 // 6
    flame(f, 17.5, 33, kk, 9, 12, "glow"); flame(f, 13.5, 33, (kk + 3) % 8, 4, 7, "glow"); flame(f, 21.5, 33, (kk + 5) % 8, 4, 8, "glow")
    f.g(10, 32, ["3.4.3.4.3.4.3.34", "4444444444444443", "2222222222222222"], "hulk", rim=True)
    return f


# --- the camp --------------------------------------------------------------------------------------------
def tent():
    f = Fig()
    f.limb([(8, 12), (8, 8)], "plank", 1, 0); f.limb([(25, 11), (25, 8)], "plank", 1, 0)
    # the long side of the cloth, then the end with its flap
    f.paint(poly([(9, 10), (25, 11), (31, 30), (15, 30)], lambda x, y: ("canvas", 3 - (y > 25) - ((x - (y - 10) * 0.32) % 6 < 1) + (y < 13))))
    f.paint(poly([(8.5, 10), (17, 30), (0, 30)], lambda x, y: ("canvas", 4 if x < 8.5 - (y - 10) * 0.2 else 3)))
    f.paint(poly([(9, 15), (13, 31), (5, 31)], lambda x, y: ("canvas", 0 if x > 6 else 1)))
    f.paint(poly([(9, 14), (6, 31), (3, 31)], lambda x, y: ("canvas", 5 if x < 6 else 4)))
    f.dot("canvas", 5, *line((9, 10), (25, 11)))
    # patches, stitched on
    f.g(19, 15, ["33343", "32223", "33233", "23332"], "faded", rim=True)
    f.g(23, 22, ["4343", "3333", "2323"], "plank", rim=True)
    for a, b in (((0, 28), (-2, 31)), ((31, 28), (33, 31))):
        f.dot("canvas", 2, *line(a, b))
    f.dot("plank", 4, (-2, 30), (33, 30)); f.dot("plank", 2, (-2, 31), (33, 31))
    return f


def brazier(k):
    f = Fig()
    kk = k * 8 // 6
    f.limb([(3, 4), (1, 11)], "hulk", 1, 0); f.limb([(8, 4), (10, 11)], "hulk", 1, 1); f.limb([(5.5, 5), (5.5, 10)], "hulk", 2, 1)
    flame(f, 5.5, 0, kk, 7, 9, "glow"); flame(f, 2.5, 0, (kk + 4) % 8, 3, 5, "glow"); flame(f, 8.5, 0, (kk + 2) % 8, 3, 5, "glow")
    f.g(0, -1, ["4.4.55.4.4.3", "344444444433", "3d3dd3dd3c32", ".3c3dd3c3c2.", ".2333333322.", "..12222221.."], "hulk", "glow", rim=True)
    f.dot("glow", 5 if k % 3 == 0 else 4, (1 + k, -9 - k % 4))
    return f


def build():
    PACK.dress = dict(core.HUMAN_DRESS)
    PACK.add("armory", 32, 80, {"idle": [armory(k) for k in range(8)]}, (15, 20))
    PACK.dress = dict(core.BEAST_DRESS)
    PACK.add("bone_altar", 32, 72, {"idle": [bone_altar(k) for k in range(8)]}, (16, 4))
    PACK.dress = {}
    PACK.add("chop_shop", 32, 80, {"idle": [chop_shop(k) for k in range(8)]}, (14, 21))
    for k, fn in (("gather", gather), ("cancel", cancel), ("scrap", scrap), ("worker", worker), ("army", army), ("rank", rank)):
        icon("icon_" + k, fn)
    still = lambda kind, n, cell, fn: PACK.add(kind, n, cell, {"idle": [fn()]}, (n / 2, n / 2))
    moving = lambda kind, n, cell, fn, count: PACK.add(kind, n, cell, {"idle": [fn(k) for k in range(count)]}, (n / 2, n / 2))
    still("crate_a", 16, 24, crate_a)
    still("crate_b", 20, 44, crate_b)
    still("barrel", 12, 20, barrel)
    still("barrels", 20, 28, barrels)
    still("sacks", 16, 24, sacks)
    still("cart", 28, 36, cart)
    still("handcar", 28, 36, handcar)
    moving("signal", 16, 60, signal, 6)
    still("buffer", 24, 32, buffer)
    still("wreck_a", 48, 56, wreck_a)
    still("wreck_b", 40, 48, wreck_b)
    moving("chimney", 28, 140, chimney, 8)
    moving("boiler", 32, 56, boiler, 6)
    still("pipes", 32, 40, pipes)
    still("gears", 24, 32, gears)
    moving("crane", 40, 72, crane, 8)
    moving("furnace", 36, 60, furnace, 6)
    still("tent", 32, 44, tent)
    moving("brazier", 12, 40, brazier, 6)
