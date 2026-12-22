"""Example sprites in a richer, Terraria-informed style, into art/pixel_study/. The live art is untouched.

Run: python -I tools/pixel/study.py [--merge DIR]
--merge also writes a full art folder to DIR (the live set with these on top), for
`tools/squad_shot.gd -- out.png hall 10 guard art=DIR`.
"""
import math, os, shutil, sys
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LIVE = os.path.join(ROOT, "art", "pixel")
OUT = os.path.join(ROOT, "art", "pixel_study")

# Each material: outline tint, then deep, shade, mid, light, glint. Lights lean warm or cyan.
RAMPS = {
    "steel":  ["#1c2136", "#39415f", "#5f6b8a", "#8f9db6", "#c3cfd9", "#f7f8ee"],
    "iron":   ["#17171f", "#2b2d3a", "#444858", "#666c7c", "#959ca8", "#d3d8d8"],
    "stone":  ["#22222f", "#3d3f50", "#5b6072", "#7f8694", "#a9b0b5", "#dcdfd6"],
    "blue":   ["#101a49", "#1d3488", "#2c57cb", "#4a86ee", "#86bdff", "#d6f0ff"],
    "gold":   ["#45200f", "#864617", "#c98426", "#f2bf45", "#ffe88a", "#fffbdc"],
    "skin":   ["#4b2126", "#9c4f3c", "#d5855c", "#f3b887", "#ffdcb4", "#fff3dc"],
    "wood":   ["#2a141b", "#4b2826", "#754430", "#a56a40", "#cf9a5e", "#f0cd8d"],
    "fur":    ["#2d151a", "#532b25", "#7f4630", "#aa673e", "#d1935a", "#f1c88a"],
    "tan":    ["#452718", "#8a5430", "#c08a50", "#e6bd7c", "#fbe2ab", "#fff6da"],
    "rot":    ["#15281f", "#2b4c37", "#4d7a4c", "#83ae5e", "#c0d983", "#eef5b5"],
    "purple": ["#1c0f3a", "#3a2170", "#653aae", "#9563dc", "#cba2f8", "#f4e0ff"],
    "dusk":   ["#171127", "#2a2140", "#43365f", "#63528a", "#8f7db4", "#c5b8dc"],
    "red":    ["#390b1d", "#77172f", "#bd2d39", "#ea5a47", "#ffa078", "#ffe0bd"],
    "bone":   ["#43303a", "#86685e", "#bd9f84", "#e6d2ae", "#faf0d4", "#ffffff"],
    "leaf":   ["#10291f", "#1f5132", "#37833f", "#66b84e", "#afe070", "#ecf9ac"],
    "cyan":   ["#0d2c4a", "#165f86", "#2aa2c0", "#64dcea", "#b5f8f5", "#ffffff"],
}
BLOCKS = ("012345", "Aabcde", "Ffghij", "Kklmno", "Ppqrst", "Uuvwxy")
INK = "#1a1420"
WHITE = "#fbf7ea"


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


def rnd(*k):
    """A fixed 0..1 scatter per key, so every run draws the same sprite."""
    n = 2166136261
    for v in k:
        n = ((n ^ (int(v) & 0xffff)) * 16777619) & 0xffffffff
    n ^= n >> 13
    return ((n * 1274126177) & 0xffffffff) / 4294967296.0


# Textures: how much a pixel moves up or down its ramp, in small clusters.
def fur(x, y):
    r = rnd((x + y) // 2, y // 2, 7)
    return -1.0 if r < 0.24 else 0.9 if r > 0.74 else 0.0


def bark(x, y):
    r = rnd(x, y // 3, 5)
    return -1.0 if r < 0.3 else 0.8 if r > 0.75 else 0.0


def smooth(x, y):
    return 0.0


class Art:
    def __init__(self, n):
        self.n = n
        self.px = {}  # (x, y) -> (ramp, step), or a plain colour string

    def put(self, x, y, ramp, step):
        if 0 <= x < self.n and 0 <= y < self.n:
            self.px[x, y] = (ramp, max(0, min(5, int(step))))

    def part(self, inside, box, ramp, shade, tex=smooth, lo=1, hi=4, line=True):
        """Paints one body part on its own ramp. Where it covers earlier parts its rim turns to the
        line colour, so parts never melt together."""
        x0, y0, x1, y1 = box
        cells = {(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1) if inside(x, y)}
        under = set(self.px)
        for x, y in cells:
            s = shade(x, y) * (hi - lo) + lo + tex(x, y)
            rim = line and any((x + dx, y + dy) not in cells and (x + dx, y + dy) in under
                               for dx, dy in ((1, 0), (-1, 0), (0, 1)))
            self.put(x, y, ramp, 0 if rim else max(lo, min(hi, round(s))))
        return cells

    def ball(self, cx, cy, rx, ry, ramp, tex=smooth, lo=1, hi=4, line=True, rough=0.0):
        """An ellipse lit from above and a little in front."""
        def d(x, y):
            return ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
        def inside(x, y):
            return d(x, y) <= 1.0 + (rnd(x, y, 3) - 0.5) * rough
        def shade(x, y):
            nx, ny = (x - cx) / rx, (y - cy) / ry
            nz = math.sqrt(max(0.0, 1.0 - nx * nx - ny * ny))
            return max(0.0, min(1.0, 0.42 + 0.16 * nx - 0.5 * ny + 0.22 * nz))
        return self.part(inside, (int(cx - rx - 1), int(cy - ry - 1), int(cx + rx + 2), int(cy + ry + 2)), ramp, shade, tex, lo, hi, line)

    def box(self, x0, y0, x1, y1, ramp, tex=smooth, lo=1, hi=4, line=True, top=0.85, bottom=0.25):
        def shade(x, y):
            return top + (bottom - top) * (y - y0) / max(1, y1 - y0) - (0.25 if x == x0 else 0.0)
        return self.part(lambda x, y: True, (x0, y0, x1, y1), ramp, shade, tex, lo, hi, line)

    def dot(self, ramp, step, *pts):
        for x, y in pts:
            self.put(x, y, ramp, step)

    def ink(self, c, *pts):
        for p in pts:
            self.px[p] = c

    def cut(self, *pts):
        for p in pts:
            self.px.pop(p, None)

    def g(self, x, y, rows, *ramps):
        """ASCII patch. Each ramp in turn owns one block of letters: 012345, Aabcde, Ffghij, Kklmno,
        Ppqrst, Uuvwxy (line, deep, shade, mid, light, glint). ' ' keeps, '.' clears, '#' ink, 'W' white."""
        keys = {ch: (r, i) for r, b in zip(ramps, BLOCKS) for i, ch in enumerate(b)}
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                p = (x + i, y + j)
                if ch == " ":
                    continue
                if ch == ".":
                    self.px.pop(p, None)
                elif ch == "#":
                    self.px[p] = INK
                elif ch == "W":
                    self.px[p] = WHITE
                else:
                    self.put(p[0], p[1], *keys[ch])

    def bricks(self, x0, y0, x1, y1, ramp, w=5, h=3, bias=0.0):
        """Courses of stone: each block its own tone, lit on top, with a dark joint under and beside it."""
        for y in range(y0, y1 + 1):
            row = (y - y0) // h
            for x in range(x0, x1 + 1):
                u = x - x0 + (row % 2) * (w // 2)
                if (y - y0) % h == h - 1 or u % w == w - 1:
                    s = 1
                else:
                    s = 2.6 + (rnd(u // w, row, 11) - 0.5) * 1.6 + (0.7 if (y - y0) % h == 0 else 0.0)
                    s += 0.5 - 1.1 * (x - x0) / max(1, x1 - x0) + bias
                self.put(x, y, ramp, max(1, min(4, round(s))))

    def done(self):
        """Every clear pixel beside the figure becomes the darkest tint of the material it touches."""
        im = Image.new("RGBA", (self.n, self.n))
        for (x, y), v in self.px.items():
            if 0 <= x < self.n and 0 <= y < self.n:
                im.putpixel((x, y), rgb(v if isinstance(v, str) else RAMPS[v[0]][v[1]]))
        for y in range(self.n):
            for x in range(self.n):
                if (x, y) in self.px:
                    continue
                for dx, dy in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                    v = self.px.get((x + dx, y + dy))
                    if v is not None and not (isinstance(v, tuple) and v[1] == 0) and v != INK:
                        im.putpixel((x, y), rgb(INK if isinstance(v, str) else RAMPS[v[0]][0]))
                        break
        return im


SPR = {}


# ---- Humans ------------------------------------------------------------------------------------
def guard(f):
    a = Art(16)
    if f == 0:
        a.g(4, 11, [" 1223", " 12 23", " pq qrs"], "steel", "blue", "gold", "skin", "wood")
    else:
        a.g(3, 11, ["  1223", " 12  23", "pq    qrs"], "steel", "blue", "gold", "skin", "wood")
    a.g(4, 7, [
        "1bcddc2",
        "2bdicb",
        "1bhjicb",
        " bcicb",
    ], "steel", "blue", "gold")
    a.g(3, 1, [
        "   3454",
        "  234543",
        "  123343",
        "123344543",
        "  1lnW#n",
        "  1lmnnon",
        "   klmm",
    ], "steel", "blue", "gold", "skin")
    # sword held up in front, clear of the face
    a.g(12, 1, [" 5", " 54", " 54", " 54", " 54", "ghi", "no"], "steel", "blue", "gold", "skin")
    # round shield
    a.g(9, 8, [
        " 344",
        "34b43",
        "3dic3",
        "23c32",
        " 122",
    ], "steel", "blue", "gold")
    a.dot("steel", 0, (9, 8), (8, 9), (8, 10), (8, 11))
    return a.done()


SPR["guard"] = guard(0)
SPR["guard_1"] = guard(1)


# ---- Bugs --------------------------------------------------------------------------------------
def zombie(f):  # it comes in hundreds, so fewer tones and a face that stays bright in a crowd
    a = Art(16)
    legs = [
        "     122 23 ",
        "     12  123",
        "    bcd  bcde",
    ] if f == 0 else [
        "    122  223",
        "   12     23",
        "  bcd     bcde",
    ]
    a.g(0, 12, legs, "dusk", "rot")
    a.g(0, 1, [
        "      2332",
        "     1222233",
        "    122cddd2",
        "    12cddW#d",
        "    12cdddddd",
        "    1 bcg#dd",
        "     lmbcc",
        "    lmmmmmmmcdd",
        "    lmmmKKKKKbd",
        "    lghmmmmcdd",
        "    lmgmKKKKbd",
    ], "dusk", "rot", "red", "purple")
    return a.done()


SPR["basic"] = zombie(0)
SPR["basic_1"] = zombie(1)


# ---- Machines ----------------------------------------------------------------------------------
def howitzer():
    """Plated hull, wheels you can count inside the track, and one glowing lens."""
    a = Art(24)
    # track: links around the rim, dark inside, four shaded wheels
    for y in range(16, 22):
        for x in range(1, 21):
            edge = y in (16, 21) or x in (1, 20)
            if (x, y) in ((1, 16), (20, 16), (1, 21), (20, 21)):
                continue
            a.dot("iron", (4 if (x + y) % 3 else 2) - (2 if y == 21 else 0) if edge else 1, (x, y))
    for x in (3, 7, 11, 15):
        a.g(x, 17, [" 45 ", "4323", "3212", " 21 "], "steel")
        a.dot("gold", 3, (x + 1, 18))
    a.dot("steel", 3, (19, 18)); a.dot("steel", 2, (19, 19))
    # hull: sloped front, lit top edge, seams and rivets, a blue stripe
    a.g(1, 12, [
        " 4444445444444443",
        "3433304333303333432",
        "bcccdcccccdccccddcb",
        "12221022221022212211",
    ], "steel", "blue")
    a.dot("gold", 4, (3, 13), (9, 13), (14, 13))
    # barrel, three pixels thick, with a gold band and a dark muzzle
    for t in range(11):
        x, y = 11 + t, 9 - round(t * 0.62)
        ramp = "iron" if t > 8 else "gold" if t == 5 else "steel"
        a.dot(ramp, 5 if ramp == "steel" else 4, (x, y - 1))
        a.dot(ramp, 3, (x, y)); a.dot(ramp, 1, (x, y + 1))
    # turret over the barrel's root
    a.g(4, 6, [
        "   3443",
        " 34454432",
        "3443333320",
        "33220bbb10",
        "2222022210",
        "1111111111",
    ], "steel", "cyan")
    a.g(9, 8, ["cd", "de", "bc"], "steel", "cyan")
    a.dot("steel", 0, (8, 8), (8, 9), (8, 10), (11, 8), (11, 9), (11, 10), (9, 7), (10, 7), (9, 11), (10, 11))
    a.dot("gold", 3, (5, 9)); a.dot("gold", 3, (5, 11))
    a.g(5, 4, ["34", "23"], "iron")   # hatch
    return a.done()


SPR["howitzer"] = howitzer()


# ---- Beasts ------------------------------------------------------------------------------------
def bear():
    a = Art(24)
    a.box(6, 16, 8, 21, "fur", bark, lo=1, hi=2)
    a.box(15, 16, 17, 21, "fur", bark, lo=1, hi=2)
    a.ball(9, 11.5, 8.0, 6.6, "fur", fur, rough=0.22)
    a.ball(12.5, 9, 5.2, 5.6, "fur", fur, rough=0.2, line=False)
    a.box(2, 15, 5, 21, "fur", bark, lo=1, hi=3)
    a.box(11, 15, 14, 21, "fur", bark, lo=1, hi=3)
    a.g(2, 21, ["33 4"], "bone"); a.g(11, 21, ["33 4"], "bone")
    a.g(3, 21, ["4"], "bone"); a.g(12, 21, ["4"], "bone")
    a.ball(17, 9, 4.3, 4.6, "fur", fur, hi=5)
    a.g(13, 3, ["343", "3a3", " 2"], "fur", "red")
    a.g(18, 4, ["34", "3a"], "fur", "red")
    # muzzle, nose, brow and a two-pixel eye
    a.g(18, 9, [
        " 344",
        "23444",
        "12333",
        " 122",
    ], "tan")
    a.g(21, 9, ["##"])
    a.ink("#4a3f55", (21, 9))
    a.ink(WHITE, (17, 8)); a.ink(INK, (18, 8))
    a.dot("fur", 1, (17, 7), (18, 7), (19, 7))
    a.dot("tan", 0, (20, 12), (21, 12), (22, 12))
    # pale chest tufts
    a.dot("tan", 2, (14, 14), (16, 14), (15, 15))
    a.dot("tan", 3, (15, 14))
    return a.done()


SPR["bear"] = bear()


# ---- Plants ------------------------------------------------------------------------------------
def sporecaller(f):
    a = Art(16)
    a.g(3, 13, ["  34 34", " 23   23"] if f == 0 else [" 34   34", "23     23"], "wood")
    a.g(4, 8, [
        "11222211",
        "12W#4W#3",
        "1g3443g3",
        " 23##42",
        " 122332",
    ], "bone", "blue", "red")
    a.dot("red", 4, (5, 10), (10, 10))
    cap = lambda x, y: ((x - 7.5) / 7.0) ** 2 + ((y - 5.6) / 5.2) ** 2 <= 1.0 and y <= 7
    a.part(cap, (0, 0, 15, 7), "red", lambda x, y: max(0.0, min(1.0, 1.05 - 0.13 * y + 0.02 * x)), hi=4, line=False)
    a.g(1, 7, ["11222233322211"], "red")
    # spots, each a small shaded disc
    a.g(3, 2, [" 45", "3443", " 32"], "bone")
    a.g(9, 1, ["45", "34"], "bone")
    a.g(10, 4, ["344", " 33"], "bone")
    a.g(1, 5, ["3", "2"], "bone")
    a.g(7, 6, ["33"], "bone")
    a.dot("purple", 4, (13, 10), (14, 12)); a.dot("purple", 3, (13, 13))   # drifting spores
    return a.done()


SPR["sporecaller"] = sporecaller(0)
SPR["sporecaller_1"] = sporecaller(1)


# ---- Structures --------------------------------------------------------------------------------
def tesla():
    a = Art(16)
    a.g(2, 11, [
        "233343332322",
        "122323222211"[:12],
        "223343332221"[:12],
        "111111111111",
    ], "stone")
    a.g(3, 9, ["  ghihgg", " fghihgff"], "steel", "blue", "gold")
    a.g(5, 5, [
        " gihg",
        " 1221",
        "ghihgf",
        " 1221",
    ], "iron", "blue", "gold")
    a.g(5, 1, [
        " bcb",
        "bdedb",
        "cdeec",
        " bcb",
    ], "iron", "cyan")
    a.dot("cyan", 4, (3, 3), (2, 5), (12, 2), (11, 5), (13, 4))
    a.dot("cyan", 3, (2, 4), (12, 3), (12, 4))
    a.g(3, 12, ["d", ], "iron", "cyan"); a.dot("cyan", 3, (12, 12))
    return a.done()


SPR["lightning"] = tesla()


def fort():
    """The hive: brick towers, a banded wooden gate, banners, a lit window, the cannon on the wall."""
    a = Art(24)
    a.bricks(6, 9, 17, 21, "stone", w=5, bias=0.3)
    a.bricks(8, 3, 15, 9, "stone", w=4, bias=0.5)
    for x in (8, 11, 14):
        a.g(x, 1, ["45", "33"], "stone")
    a.g(8, 3, ["33333332"], "stone")
    for x0 in (1, 17):
        a.bricks(x0, 8, x0 + 5, 21, "stone", w=4, bias=0.8 if x0 == 1 else 0.3)
        a.g(x0, 6, ["45 45", "333332"], "stone")
        a.g(x0, 8, ["111111"], "stone")
    for y in range(9, 22):
        a.dot("stone", 0, (7, y), (16, y))
    a.g(8, 9, ["34444432", "11111111"], "stone")
    # gate: stone arch, planks, two iron bands
    a.g(8, 12, [
        "  3443",
        " 340043",
        "340bc043",
        "30bcbd03",
        "30hhhi03",
        "30bcbd03",
        "30bcbd03",
        "30hhhi03",
        "30bcbd03",
        "20abac02",
    ], "stone", "wood", "iron")
    a.dot("gold", 4, (13, 17)); a.dot("gold", 2, (13, 18))
    for x in (3, 19):
        a.g(x, 10, ["hij", "bcd", "bhd", "hih", "bhc", "bcc", "a b"], "stone", "blue", "gold")
    # lit window: the one warm spot on the keep
    a.dot("stone", 0, (10, 5), (10, 6), (10, 7), (13, 5), (13, 6), (13, 7), (11, 4), (12, 4))
    a.g(11, 5, ["ij", "hi", "gh"], "stone", "blue", "gold")
    a.g(16, 3, ["2344334", "1223223", " 111111"], "iron")   # cannon
    a.g(20, 3, ["i", "h", "g"], "iron", "blue", "gold")
    for x in range(1, 23):
        if a.px.get((x, 21), ("",))[0] == "stone":
            a.dot("stone", 1, (x, 21))
    return a.done()


SPR["hive"] = fort()


# ---- Output ------------------------------------------------------------------------------------
KINDS = ["guard", "basic", "sporecaller", "bear", "howitzer", "lightning", "hive"]


def compare(name, bg, z=8):
    """Live art on the left of each pair, the new sprite on the right."""
    pairs = [(Image.open(os.path.join(LIVE, k + ".png")).convert("RGBA"), SPR[k]) for k in KINDS]
    gap, pad = 10, 26
    rows, row, w = [], [], 0
    for k, p in zip(KINDS, pairs):
        pw = (p[0].width + p[1].width) * z + gap
        if w + pw + pad > 1240 and row:
            rows.append(row); row, w = [], 0
        row.append((k, p)); w += pw + pad
    rows.append(row)
    H = sum(max(p[1].height for _, p in r) * z + pad for r in rows) + pad
    W = max(sum((p[0].width + p[1].width) * z + gap + pad for _, p in r) for r in rows) + pad
    im = Image.new("RGB", (W, H), bg)
    y = pad
    for r in rows:
        h = max(p[1].height for _, p in r) * z
        x = pad
        for _, p in r:
            for s in p:
                b = s.resize((s.width * z, s.height * z), Image.NEAREST)
                im.paste(b, (x, y + h - b.height), b)
                x += b.width + gap
            x += pad - gap + gap
        y += h + pad
    im.save(os.path.join(OUT, name))


def main():
    os.makedirs(OUT, exist_ok=True)
    open(os.path.join(OUT, ".gdignore"), "w").close()
    for k, im in SPR.items():
        im.save(os.path.join(OUT, k + ".png"))
    compare("_compare_dark.png", (34, 31, 42))
    compare("_compare_light.png", (232, 230, 224))
    print("%d study sprites" % len(SPR))
    if "--merge" in sys.argv:
        dst = sys.argv[sys.argv.index("--merge") + 1]
        os.makedirs(dst, exist_ok=True)
        for f in os.listdir(LIVE):
            base = f[:-4].removesuffix("_atk1").removesuffix("_atk").removesuffix("_1")
            if f.endswith(".png") and not f.startswith("_") and base not in KINDS:
                shutil.copy(os.path.join(LIVE, f), dst)
        for k, im in SPR.items():
            im.save(os.path.join(dst, k + ".png"))
        print("merged into", dst)


if __name__ == "__main__":
    main()
