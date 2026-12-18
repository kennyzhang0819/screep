"""Draws every squad sprite into art/pixel/<kind>.png (and <kind>_1.png walk frames), plus contact sheets.

Run: python -I tools/pixel/roster.py
See docs/pixel-art.md for the palette, the size rule and how to add a unit.
"""
import json, os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "art", "pixel")

P = {
 '.': None, 'k': '#1b1626', 'w': '#f4f0e8', 'l': '#c9d1dc', 's': '#f2c29b', 'S': '#c8835c',
 'r': '#e0453f', 'R': '#8c2438', 'b': '#3f78e0', 'B': '#253f8e', 'g': '#aab6c6', 'G': '#5f6a7e',
 'y': '#f5c84c', 'Y': '#b37a25', 'n': '#9a6440', 'N': '#5a3824', 'e': '#62c46a', 'E': '#2e6e3c',
 'z': '#8ccf96', 'Z': '#4b8158', 'p': '#8a55c8', 'P': '#50307e', 'o': '#f29038', 'O': '#a8501e',
 'h': '#2c2438', 'c': '#7fe0f0', 'C': '#2f8aa8', 'm': '#e96fa0', 'x': '#6b6f78', 'X': '#3e414a',
 'f': '#ffe07a', 'q': '#d9a05a',
 'u': '#bfe8ff', 'v': '#c9a2f2', 'T': '#ead7a4', 'H': '#433857',
}


def col(ch):
    c = P[ch]
    return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


INK = col('k')


def outline(im):
    """Adds the 1-px ink line on every transparent pixel that touches a coloured (non-ink) pixel."""
    w, h = im.size
    out = im.copy()
    px = im.load()
    for y in range(h):
        for x in range(w):
            if px[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                X, Y = x + dx, y + dy
                if 0 <= X < w and 0 <= Y < h and px[X, Y][3] and px[X, Y] != INK:
                    out.putpixel((x, y), INK)
                    break
    return out


def mirror(rows):
    return [r[::-1] for r in rows]


def recolor(rows, m):
    return ["".join(m.get(c, c) for c in r) for r in rows]


class Pen:
    """Pixel canvas. Colours are palette letters; nothing is anti-aliased."""

    def __init__(self, n, rows=None):
        self.n = n
        self.im = Image.new("RGBA", (n, n))
        self.d = ImageDraw.Draw(self.im)
        if rows:
            self.g(0, 0, rows)

    def r(self, x0, y0, x1, y1, c):
        self.d.rectangle([x0, y0, x1, y1], fill=col(c))

    def p(self, c, *pts):
        for pt in pts:
            if 0 <= pt[0] < self.n and 0 <= pt[1] < self.n:
                self.im.putpixel(pt, col(c))

    def clear(self, *pts):
        for pt in pts:
            self.im.putpixel(pt, (0, 0, 0, 0))

    def clr(self, x0, y0, x1, y1):
        self.d.rectangle([x0, y0, x1, y1], fill=(0, 0, 0, 0))

    def poly(self, pts, c):
        self.d.polygon(pts, fill=col(c))

    def e(self, x0, y0, x1, y1, c):
        self.d.ellipse([x0, y0, x1, y1], fill=col(c))

    def l(self, pts, c):
        self.d.line(pts, fill=col(c))

    def g(self, x, y, rows):
        """Paints an ASCII patch: ' ' keeps, '.' clears, a letter paints."""
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                X, Y = x + i, y + j
                if ch == ' ' or not (0 <= X < self.n and 0 <= Y < self.n):
                    continue
                if ch == '.':
                    self.im.putpixel((X, Y), (0, 0, 0, 0))
                else:
                    self.im.putpixel((X, Y), col(ch))

    def done(self):
        return outline(self.im)


def grid(rows, n=16):
    rows = [r.ljust(n, '.') for r in rows] + ['.' * n] * (n - len(rows))
    for r in rows:
        assert len(r) == n, (r, len(r))
    return Pen(n, rows)


def stride(im, top, split, lo, hi):
    """Walk frame: below row `top`, columns lo..hi left of `split` step 1 px back; the rest step 1 px forward and lift 1 px."""
    w, h = im.size
    out = im.copy()
    src = im.load()
    for y in range(top, h):
        for x in range(lo, hi + 1):
            out.putpixel((x, y), (0, 0, 0, 0))
    for y in range(top, h):
        for x in range(lo, hi + 1):
            c = src[x, y]
            if not c[3]:
                continue
            if x < split:
                X, Y = x - 1, y
            else:
                X, Y = x + 1, (y - 1 if y > top else y)
            if 0 <= X < w and (Y == y or not out.getpixel((X, Y))[3] or out.getpixel((X, Y)) == INK):
                out.putpixel((X, Y), c)
    return outline(out)


# ============================================================================================
# HUMANS (16 px unless noted). Hand-outlined grids from the approved samples, then new ones
# drawn fill-only (the outline is added automatically).
# ============================================================================================

GUARD = [
"......kkkk......",
".....kgllgk.....",
"....kgllggGk....",
"....kgggggGk....",
"....kGGGGGGk....",
"....kskssksk....",
"....kssssSSk....",
"..kkkbbbbbbkkk..",
".kGgkbbyybbkgGk.",
".kGgkbyyyybkgGk.",
".kGgkbbyybbkkGk.",
".kkkkbbbbbbk.kwk",
"....kBBkkBBk.kwk",
"....kGGk.kGGk.kk",
"....kGk...kGk...",
"....kk.....kk...",
]

ARCHER = [
"......kkkk......",
".....kEeeek.....",
"....kEeeeeEk..k.",
"....kEesksek.knk",
"....kEsssSEk.kNk",
"....kkssSSkk.kNk",
"...kEkeeeeekkkN.",
"..kskEeeeeEkknk.",
"..kskEeyyeEk.kNk",
"...kkEeeeeEk.kNk",
"....kEnnnnEk.kNk",
"....kEEkkEEk..k.",
"....kNNk.kNNk...",
"....kNk...kNk...",
"....kk.....kk...",
]

MEDIC = [
"......kkkk......",
".....kwwwwk.....",
"....kwwrrwwk....",
"....kwrrrrwk....",
"....kwwrrwwk....",
"....kskssksk....",
"....kssssSSk....",
"..kkkwwwwwwkkk..",
".kswkwwrrwwkwsk.",
".kswkwrrrrwkwsk.",
"..kkkwwrrwwkkk..",
"....kwwwwwwk....",
"....kllkkllk....",
"....kGGk.kGGk...",
"....kGk...kGk...",
"....kk.....kk...",
]

FLAMER = [
"......kkkk......",
".....kooOOk.....",
"....kooooOOk....",
"....kGGGGGGk....",
"....kGcGGcGk....",
"....kGGkkGGk....",
"..kkkooooookkk..",
".kOokoOooOokOOk.",
".kOokooyyookkGkk",
".kkkkoOooOokGGGk",
"....koooooOkkfrk",
"....kOOkkOOk.kfk",
"....kGGk.kGGk.k.",
"....kGk...kGk...",
"....kk.....kk...",
]

MECHANIC = [
"......kkkk......",
".....kyyyyk.....",
"....kyyyyyYk....",
"....kYYYYYYk....",
"....kskssksk....",
"....kssssSSk....",
"..kkkbbbbbbkkk..",
".kskkbBbbBbkksk.",
".kskkbbbbbbkkGk.",
"..kkkbbyybbkkgGk",
"....kbbbbbBk.kk.",
"....kBBkkBBk....",
"....kNNk.kNNk...",
"....kNk...kNk...",
"....kk.....kk...",
]

CHEMIST = [
"................",
"......NNNN......",
".....NNNNNN.....",
".....NNNNNNN....",
".....cckcckN....",
".....ssssSS.....",
"......sSSS......",
"..wwkwwwwwlkww..",
"..wlkwweewlkwl..",
"..wlkwweewlksl..",
"..sskwwwwwlkzee.",
".....wwwwwl.eeE.",
".....GG..GG.....",
".....GG..GG.....",
".....NN..NNN....",
]

WELDER = [
"................",
"......GGGG......",
".....ggggGG.....",
".....ggggGG.....",
".....hcchhG.....",
".....ggggGG.....",
"......sSSS......",
"..bbkbnnnnbkbby.",
"..bBkbnnnnBkbBf.",
"..bBknnnnnNksXX.",
"..sskNnnnnNk....",
".....nnnnnN.....",
".....XX..XX.....",
".....XX..XX.....",
".....NN..NNN....",
]

ASTRONAUT = [
"................",
"......llll......",
".....wwwwll.....",
".....wcccCl.....",
".....wcCCCl.....",
".....wwwwll.....",
"......llll......",
"..wwkwwwwwlkww..",
"..wlkwrbwwlkwl..",
"..wlkwwwwwlkwXc.",
"..wwkwwwwwlk.X..",
".....wwwwwl.....",
".....wl..wl.....",
".....wl..wl.....",
".....GG..GGG....",
]

BOMBARDIER = [
"................",
"......NNNN......",
".....NnnnnN.....",
".....ycyycN.....",
".....nssssn.....",
".....sksskS.....",
"......rrrrr.....",
"..nnkrrnnnNknn..",
"..nNknnyynNknN..",
"..nNknnnnnNknN..",
"..sskNNNNNNkss..",
".....nnnnnN.hhy.",
".....GG..GG.hhh.",
".....GG..GG.....",
".....NN..NNN....",
]

SAGE = [
"........p.......",
".......ppP..ccc.",
"......pypPP.cwc.",
".....pppppP.ccc.",
"....PPPPPPPP.N..",
".....sksskS..N..",
".....wwwwwS..N..",
"..ppkwwwwwwksN..",
"..pPkpwwwwPkpN..",
"..pPkppwwpPk.N..",
"..sskppppPPk.N..",
"....pppppPPP.N..",
"....ppppppPPPN..",
"...pppppppPPPN..",
"....NN....NN.N..",
]

SPR = {}     # kind -> Image (frame 0)
WALK = {}    # kind -> Image (frame 1)


def add(kind, img):
    SPR[kind] = img


# --- guard and paths --------------------------------------------------------------------------
add("guard", grid(GUARD).done())


def bulwark():  # same guard, full great helm with red crest, navy tabard, tall tower shield
    pen = grid(recolor(GUARD, {'b': 'B', 'B': 'h'}))
    pen.g(6, 1, ["rrrr"])
    pen.g(4, 4, ["kgGGGGGk", "kGhhhhGk", "kggggGGk"])
    pen.g(0, 6, ["kkkkk", "kbbBk", "kbyBk", "kyyyk", "kbyBk", "kbbBk", "kbbBk", ".kBk.", "..k.."])
    return pen.done()


def berserker():  # same guard, open horned helm, red tabard, bare arms, a huge double axe
    pen = grid(recolor(GUARD, {'b': 'R', 'B': 'N', 'y': 'Y'}))
    pen.g(1, 7, [" kkk", "kssk", "kSsk", "kSsk"])
    pen.g(11, 7, ["kkk", "ksSk", "ksSk", "kkSk"])
    pen.g(2, 1, [".k", "kwk", "klk"])
    pen.g(12, 1, ["k.", "kwk", "klk"])
    pen.g(13, 11, ["...", "...", "..."])
    pen.r(13, 2, 13, 12, 'N')
    pen.r(14, 1, 14, 6, 'w')
    pen.r(12, 2, 12, 5, 'l')
    pen.p('l', (14, 6), (12, 5))
    return pen.done()


add("bulwark", bulwark())
add("berserker", berserker())

# --- archer and paths -------------------------------------------------------------------------
add("archer", grid(ARCHER).done())


def marksman():  # same archer, brown hood, a longer bow, glinting eye lens, quiver on the back
    pen = grid(recolor(ARCHER, {'e': 'n', 'E': 'N', 'y': 'Y'}))
    pen.g(13, 0, [".k.", "knk", "kNk"])
    pen.g(13, 11, ["kNk", "kNk", ".k."])
    pen.p('c', (8, 3))
    pen.g(1, 1, ["r.r", "NrN", "NNN", "NNN"])
    return pen.done()


def skirmisher():  # same archer, dark light gear, red headband and sash, a short bow
    pen = grid(recolor(ARCHER, {'e': 'x', 'E': 'X', 'n': 'r', 'y': 'r'}))
    pen.g(5, 2, ["rrrrrr"])
    pen.g(1, 2, ["rr", ".r"])
    pen.g(5, 5, [" XXXX"])
    pen.g(13, 2, ["...", "...", "..k", ".kk"])
    pen.g(13, 10, [".kk", "..k"])
    return pen.done()


add("marksman", marksman())
add("skirmisher", skirmisher())

# --- flamer and paths -------------------------------------------------------------------------
add("flamer", grid(FLAMER).done())


def incinerator():  # same flamer in black and red, a fuel tank on the back, a bigger white-hot flame
    pen = grid(recolor(FLAMER, {'o': 'R', 'O': 'h', 'c': 'r', 'y': 'o', 'G': 'X'}))
    pen.r(1, 5, 2, 11, 'G')
    pen.p('r', (1, 7), (2, 7), (1, 9), (2, 9))
    pen.p('g', (1, 5))
    pen.g(13, 7, ["r ", "of", "yf", "fw", "oy", "r "])
    pen.g(12, 8, ["o"])
    return pen.done()


def frostcaller():  # same flamer in ice blue, crystal spikes on the hood, a frost puff
    pen = grid(recolor(FLAMER, {'o': 'C', 'O': 'B', 'c': 'u', 'y': 'u', 'f': 'u', 'r': 'c', 'G': 'l'}))
    pen.g(5, 0, [" u  u", " kuuk"])
    pen.p('u', (2, 6), (13, 6))
    pen.g(13, 8, ["u", "wu", "cw", "u"])
    return pen.done()


add("incinerator", incinerator())
add("frostcaller", frostcaller())

# --- medic and paths --------------------------------------------------------------------------
add("medic", grid(MEDIC).done())


def angel():  # same medic, gold halo and trim, little white wings on the back
    pen = grid(recolor(MEDIC, {'r': 'y'}))
    pen.g(4, 0, [".kkkkkk.", "kyyyyyyk", ".kkkkkk."])
    pen.g(4, 3, ["kwwyywwk", "kwwwwwlk"])
    pen.clr(0, 7, 3, 10)
    pen.g(0, 6, [".uu", "uwwu", "uwwu", ".uwu", "..u"])
    return pen.done()


def combat_medic():  # same medic in field green with a helmet, red cross kept, a rifle
    pen = grid(recolor(MEDIC, {'w': 'e', 'l': 'E'}))
    pen.g(5, 1, ["EEEE"])
    pen.g(4, 4, ["kEEEEEEk"])
    pen.r(9, 10, 14, 10, 'X')
    pen.p('x', (10, 10))
    pen.p('N', (9, 11))
    return pen.done()


add("angel", angel())
add("combat_medic", combat_medic())


# --- sapper (24 px) and paths -----------------------------------------------------------------
def sapper(helm='e', helmD='E', suit='e', suitD='E', belt='n', gear='bomb'):
    pen = Pen(24)
    pen.g(0, 1, [
        ".........HHHHH..........",
        "........HwHHHHh.........",
        ".......HwHHHHHHh........",
        ".......HHHHHHHHh........",
        "......hhhhhhhhhhhh......",
        "........ssssssS.........",
        "........ssksssk.........",
        "........ssssssS.........",
        ".........sSSSS..........",
    ])
    rows = [
        ".....AAAkAAAAAAAakAAA...",
        ".....AaakAAAAAAAakAaa...",
        ".....AaakAyAAyAAakAaa...",
        ".....AaakAAAAAAAak......",
        ".....ssskbbbbybbbk......",
        ".........AAAAAAAa.......",
        ".........AAAAaAAa.......",
        ".........aaa..aaa.......",
        ".........aaa..aaa.......",
        ".........aaa..aaa.......",
        ".........NNN..NNNN......",
        ".........NNN..NNNN......",
    ]
    pen.g(0, 10, [r.replace('A', 'Q').replace('a', 'q') for r in rows])
    # repaint placeholders with the real colours
    px = pen.im.load()
    rep = {col('H'): col(helm), col('h'): col(helmD), col('q'): col(suitD), col('b'): col(belt)}
    for y in range(24):
        for x in range(24):
            c = px[x, y]
            if c == col('Q'):
                px[x, y] = col(suit)
            elif c in rep:
                px[x, y] = rep[c]
    return pen


P['Q'] = '#010203'  # scratch colour for sapper(); never left in an image


def sapper_base():
    pen = sapper()
    pen.g(18, 13, ["ss"])
    pen.e(19, 11, 22, 14, 'h')
    pen.p('x', (20, 12))
    pen.p('Y', (21, 10))
    pen.p('f', (22, 9))
    pen.p('o', (22, 8))
    return pen.done()


def grenadier():  # same sapper, steel helmet and grey-blue kit, grenade belt, a grenade raised high
    pen = sapper(helm='g', helmD='G', suit='b', suitD='B', belt='n')
    pen.clr(18, 10, 20, 13)
    pen.r(18, 6, 19, 10, 'b')
    pen.r(18, 4, 19, 5, 's')
    pen.e(18, 1, 21, 4, 'E')
    pen.p('e', (19, 2))
    pen.p('l', (21, 1), (22, 1))
    for x in (10, 12, 15):
        pen.p('E', (x, 13))
    return pen.done()


def demolisher():  # same sapper, red helmet and hazard vest, TNT pack on the back, dynamite bundle
    pen = sapper(helm='r', helmD='R', suit='o', suitD='O', belt='h')
    pen.r(2, 9, 4, 17, 'r')
    pen.r(2, 9, 4, 9, 'R')
    pen.p('w', (3, 12), (3, 15))
    pen.g(9, 11, ["y.y.y.y"])
    pen.g(18, 13, ["ss"])
    pen.r(19, 11, 22, 15, 'r')
    pen.p('R', (20, 11), (20, 13), (20, 15), (22, 12), (22, 14))
    pen.r(19, 13, 22, 13, 'h')
    pen.p('Y', (21, 10))
    pen.p('f', (22, 9))
    return pen.done()


add("sapper", sapper_base())
add("grenadier", grenadier())
add("demolisher", demolisher())

# --- chemist and paths ------------------------------------------------------------------------
add("chemist", grid(CHEMIST).done())


def brewer():  # same chemist, a tall chef hat and red tie, holds a pot of glue with a ladle
    pen = grid(recolor(CHEMIST, {'e': 'r'}))
    pen.g(4, 0, [".wwwwww.", "wwwwwwwl", "wwwwwwwl", ".llllll.", ".sksskS."])
    pen.clr(12, 9, 14, 11)
    pen.p('s', (12, 9))
    pen.r(11, 10, 14, 12, 'G')
    pen.r(11, 10, 14, 10, 'y')
    pen.p('g', (11, 11))
    pen.r(13, 6, 13, 9, 'n')
    return pen.done()


def herbalist():  # same chemist, grey hair and beard, green coat, a staff with a frost leaf
    pen = grid(recolor(CHEMIST, {'w': 'e', 'l': 'E', 'N': 'l', 'G': 'n', 'e': 'y'}))
    pen.g(5, 4, ["sksskS", "wwwwww", " wwww"])
    pen.clr(12, 9, 14, 11)
    pen.r(13, 3, 13, 13, 'N')
    pen.p('s', (12, 9))
    pen.g(12, 0, [" u ", "uuz", "zu "])
    return pen.done()


add("brewer", brewer())
add("herbalist", herbalist())

# --- welder and paths -------------------------------------------------------------------------
add("welder", grid(WELDER).done())


def forgemaster():  # same welder, mask pushed up over a big red beard, a forge hammer
    pen = grid(WELDER)
    pen.g(5, 1, [" GGGG", "ghhhhG", "sksskS", "OooooO", "ooooOO", " oOOO"])
    pen.clr(13, 7, 14, 9)
    pen.r(13, 4, 13, 11, 'N')
    pen.r(12, 2, 14, 4, 'G')
    pen.p('g', (12, 2), (13, 2))
    return pen.done()


def strongarm():  # same welder in steel plate with pauldrons, flames wreathing its gauntlet
    pen = grid(recolor(WELDER, {'b': 'g', 'B': 'G', 'n': 'X', 'N': 'h', 'c': 'r'}))
    pen.r(2, 6, 4, 7, 'l')
    pen.r(11, 6, 13, 7, 'l')
    pen.p('G', (4, 7), (13, 7))
    pen.clr(13, 7, 14, 9)
    pen.g(12, 7, ["  r", " oy", "sfo", " o"])
    return pen.done()


add("forgemaster", forgemaster())
add("strongarm", strongarm())

# --- mechanic and paths -----------------------------------------------------------------------
add("mechanic", grid(MECHANIC).done())


def technician():  # same mechanic, purple hoodie, headset with mic, a glowing tablet
    pen = grid(recolor(MECHANIC, {'y': 'X', 'Y': 'h', 'b': 'p', 'B': 'P'}))
    pen.g(4, 2, ["c      c"])
    pen.p('c', (11, 4))
    pen.clr(12, 7, 15, 10)
    pen.g(11, 7, ["k", "kXXX", "kXcc", "kXcc"])
    return pen.done()


def lineman():  # same mechanic, orange hard hat, green vest, a heavy coil gun
    pen = grid(recolor(MECHANIC, {'y': 'o', 'Y': 'O', 'b': 'e', 'B': 'E'}))
    pen.g(4, 3, ["kOOOOOOOO"])
    pen.clr(12, 7, 15, 10)
    pen.r(10, 8, 14, 9, 'X')
    pen.p('x', (11, 8), (12, 8))
    pen.p('c', (14, 8), (13, 9))
    pen.p('y', (11, 7))
    pen.p('s', (12, 10))
    return pen.done()


add("technician", technician())
add("lineman", lineman())

# --- astronaut and paths ----------------------------------------------------------------------
add("astronaut", grid(ASTRONAUT).done())


def lightsmith():  # same astronaut, gold visor, violet suit trim, a floating prism
    pen = grid(recolor(ASTRONAUT, {'c': 'y', 'C': 'Y', 'r': 'm', 'b': 'v', 'X': 'G'}))
    pen.clr(13, 9, 14, 10)
    pen.g(12, 5, [" v", "vwv", "vvmv"])
    pen.p('m', (12, 9))
    return pen.done()


def saucer():  # same astronaut wearing a jetpack and holding a bigger raygun
    pen = grid(ASTRONAUT)
    pen.r(1, 6, 2, 10, 'G')
    pen.p('g', (1, 6))
    pen.p('o', (1, 11), (2, 11))
    pen.p('y', (1, 12))
    pen.clr(13, 9, 14, 10)
    pen.r(12, 8, 15, 9, 'X')
    pen.p('c', (15, 8), (14, 8))
    pen.p('G', (12, 10))
    pen.p('x', (12, 8))
    return pen.done()


add("lightsmith", lightsmith())
add("saucer", saucer())

# --- bombardier and paths ---------------------------------------------------------------------
add("bombardier", grid(BOMBARDIER).done())


def cadet():  # same bombardier in blue with a peaked cap and gold scarf, carries a mortar shell
    pen = grid(recolor(BOMBARDIER, {'n': 'b', 'N': 'B', 'r': 'y'}))
    pen.g(5, 1, [" BBBB", "bbyybB", "BBBBBBhh", "ssssss"])
    pen.clr(12, 11, 14, 12)
    pen.r(12, 11, 13, 13, 'g')
    pen.p('r', (12, 11), (13, 11))
    return pen.done()


def spotter():  # same bombardier in a dark coat and hat, a brass spyglass at its eye
    pen = grid(recolor(BOMBARDIER, {'n': 'X', 'N': 'h', 'y': 'r'}))
    pen.g(4, 1, ["  hhhh", " XXXXXX", "hrrrrrrh", " ssssss"])
    pen.clr(12, 11, 14, 12)
    pen.r(10, 5, 14, 5, 'y')
    pen.p('Y', (10, 5), (14, 5))
    pen.p('s', (12, 6))
    return pen.done()


add("cadet", cadet())
add("spotter", spotter())


# --- heroes -----------------------------------------------------------------------------------
def warden():  # approved sample: great helm, gold sigil, red cape, tower shield, greatsword
    pen = Pen(24)
    pen.poly([(6, 8), (17, 8), (19, 21), (4, 21)], 'R')
    pen.r(8, 1, 15, 7, 'g'); pen.r(8, 1, 9, 7, 'l')
    pen.r(8, 4, 15, 4, 'h'); pen.p('c', (11, 4), (12, 4))
    pen.r(11, 0, 12, 1, 'r')
    pen.r(7, 8, 16, 16, 'g'); pen.r(7, 8, 8, 16, 'l')
    pen.r(10, 9, 13, 14, 'y'); pen.r(11, 10, 12, 13, 'Y')
    pen.r(7, 16, 16, 17, 'Y')
    pen.r(8, 18, 10, 22, 'G'); pen.r(13, 18, 15, 22, 'G')
    pen.r(1, 9, 6, 19, 'b'); pen.r(1, 9, 2, 19, 'B'); pen.r(3, 12, 4, 16, 'y')
    pen.r(18, 2, 19, 16, 'w'); pen.r(19, 2, 19, 16, 'l')
    pen.r(16, 16, 21, 17, 'Y'); pen.r(18, 18, 19, 20, 'N')
    return pen.done()


add("warden", warden())
add("sage", grid(SAGE).done())

# ============================================================================================
# BEASTS
# ============================================================================================

WOLF = mirror([
"................",
"................",
"..k..k..........",
".kxkkxk.........",
".kxlxlk.........",
"kxlkxlxk........",
"kxllllxkkkkkkk..",
"klkkllxxxxxxxxk.",
".kkxlxxxxlxxxxxk",
"..kllllxxxlxxxXk",
"...kllxxXXXXxXk.",
"....kxXkkkkxXk..",
"....kXk....kXk..",
"....kk.....kk...",
])

add("wolf", grid(WOLF).done())


def hound():  # same grey wolf, a dark shaggy mane, a scarred eye and a collar of fangs
    pen = grid(WOLF)
    pen.p('X', (9, 5), (10, 6), (9, 7), (10, 8))
    pen.g(7, 8, ["hh", "hhh"])
    pen.p('w', (7, 10), (9, 10), (8, 9))
    pen.p('r', (12, 4), (13, 5), (12, 6))
    return pen.done()


def fox():  # same grey wolf, leaner, blue war paint on face and flank, a light leather strap
    pen = grid(WOLF)
    pen.clr(1, 11, 13, 11)
    pen.g(1, 10, [" XXXXXXXXXXX"])
    pen.p('b', (12, 6), (13, 6), (11, 5))
    pen.g(3, 8, ["bbbbb"])
    pen.p('n', (8, 7), (8, 8), (8, 9))
    return pen.done()


add("hound", hound())
add("fox", fox())


def bear(body='n', dark='N', muzzle='q', legs=None, ear=None, patch=None):
    legs = legs or dark
    ear = ear or body
    pen = Pen(24)
    pen.r(5, 15, 7, 21, dark); pen.r(15, 15, 17, 21, dark)          # far legs
    pen.e(1, 6, 18, 18, dark)
    pen.e(1, 5, 17, 16, body)
    pen.e(8, 3, 16, 12, body)                                       # shoulder hump
    pen.r(2, 15, 5, 21, legs); pen.r(12, 15, 15, 21, legs)          # near legs
    pen.p('w', (5, 21), (15, 21), (17, 21))
    pen.e(13, 4, 21, 13, body)                                      # head
    pen.e(13, 2, 16, 5, ear); pen.p(dark, (14, 3))
    pen.r(19, 9, 22, 12, muzzle); pen.r(21, 8, 22, 9, 'h')
    if patch:
        pen.r(16, 6, 18, 8, patch)
    pen.p('h', (17, 7))
    pen.l([(4, 7), (9, 5)], muzzle if body != 'w' else 'w')
    return pen


add("bear", bear().done())


def polar_bear():  # same brown bear wearing a steel back plate, shoulder guard and helm
    pen = bear()
    pen.r(4, 4, 12, 8, 'g'); pen.r(4, 4, 12, 4, 'l'); pen.r(4, 8, 12, 8, 'G')
    pen.p('y', (6, 6), (10, 6))
    pen.r(12, 10, 16, 14, 'g'); pen.r(12, 14, 16, 14, 'G'); pen.p('l', (12, 10))
    pen.r(15, 4, 19, 5, 'G'); pen.p('g', (15, 4), (16, 4))
    return pen.done()


def rot_panda():  # same brown bear gone sick: green rot patches, bare ribs, a poison haze
    pen = bear()
    pen.poly([(4, 9), (9, 7), (11, 10), (9, 14), (5, 13)], 'Z')
    for y in (9, 11, 13):
        pen.l([(6, y), (9, y)], 'T')
    pen.p('z', (4, 10), (10, 9))
    pen.p('Z', (15, 6), (16, 7), (12, 17), (13, 18))
    pen.p('z', (20, 13), (20, 14))
    pen.g(2, 1, ["z.z", ".z."])
    pen.p('z', (11, 1), (19, 1))
    return pen.done()


add("polar_bear", polar_bear())
add("rot_panda", rot_panda())


def rhino(body='x', shade='X', light='l', horn='w'):
    pen = Pen(24)
    pen.r(4, 15, 6, 21, shade); pen.r(14, 15, 16, 21, shade)
    pen.e(1, 7, 17, 18, shade)
    pen.e(1, 6, 17, 16, body)
    pen.r(2, 15, 5, 21, body); pen.r(11, 15, 14, 21, body)
    pen.r(2, 21, 5, 21, shade); pen.r(11, 21, 14, 21, shade)
    pen.poly([(14, 8), (19, 8), (22, 12), (22, 15), (15, 16)], body)
    pen.poly([(19, 9), (21, 9), (22, 3)], horn)
    pen.p(horn, (18, 7), (18, 8))
    pen.poly([(15, 7), (16, 4), (17, 7)], body)
    pen.p('h', (18, 11))
    pen.l([(9, 7), (9, 15)], shade); pen.l([(13, 8), (13, 15)], shade)
    pen.l([(4, 8), (10, 6)], light)
    return pen


add("rhino", rhino().done())


def razorback():  # same rhino, a ridge of bone bristles and spiked horn guard
    pen = rhino(body='x', shade='X', light='l', horn='w')
    for x in range(3, 15, 2):
        pen.p('w', (x, 4)); pen.p('T', (x, 5))
    pen.p('w', (20, 13), (21, 12))
    pen.p('r', (9, 9), (13, 10))
    return pen.done()


def buffalo():  # same rhino in heavy dark plate with gold rivets and a wide horn crown
    pen = rhino(body='G', shade='X', light='g', horn='w')
    pen.r(3, 7, 12, 11, 'B'); pen.r(3, 7, 12, 7, 'b')
    pen.p('y', (5, 9), (8, 9), (11, 9))
    pen.poly([(14, 6), (12, 3), (16, 5)], 'l')
    pen.p('w', (12, 3))
    return pen.done()


add("razorback", razorback())
add("buffalo", buffalo())


def mammoth(body='q', dark='n', tusk='w', fur=True):
    """Approved 32-px sample (drawn facing left, mirrored on save)."""
    pen = Pen(32)
    pen.e(6, 4, 30, 24, dark); pen.e(7, 5, 28, 20, body)
    if fur:
        for x in range(9, 28, 3):
            pen.l([(x, 8), (x - 1, 20)], dark)
    pen.e(0, 6, 13, 19, dark); pen.e(1, 7, 11, 16, body)
    pen.p('h', (4, 10))
    pen.r(2, 15, 4, 27, dark); pen.r(2, 26, 5, 27, 'N')
    pen.d.arc([0, 12, 10, 26], 100, 220, fill=col(tusk)); pen.d.arc([1, 12, 11, 26], 100, 220, fill=col(tusk))
    for x in (8, 13, 21, 26):
        pen.r(x, 22, x + 3, 30, 'N')
    return pen


def flip(im):
    return im.transpose(Image.FLIP_LEFT_RIGHT)


add("mammoth", flip(mammoth().done()))


def war_elephant():  # same mammoth, gold-capped tusks, red and gold war blanket, a little tower
    pen = mammoth()
    pen.r(12, 6, 26, 14, 'R'); pen.r(12, 14, 26, 15, 'y')
    pen.r(15, 1, 23, 6, 'n'); pen.r(15, 1, 23, 1, 'q'); pen.r(17, 3, 18, 4, 'h'); pen.r(20, 3, 21, 4, 'h')
    pen.p('y', (0, 21), (1, 22), (1, 21))
    return flip(pen.done())


def tyrant_bison():  # same mammoth, darker coat, huge forward horns, iron studs
    pen = mammoth(body='n', dark='N')
    for dy in (0, 1):
        pen.l([(10, 7 + dy), (7, 4 + dy), (4, 3 + dy), (2, 5 + dy)], 'w' if dy == 0 else 'l')
    pen.p('w', (1, 6))
    for x in (12, 17, 22, 27):
        pen.p('g', (x, 8))
    return flip(pen.done())


add("war_elephant", war_elephant())
add("tyrant_bison", tyrant_bison())

TOAD = [
"................",
"................",
"................",
"................",
".....kk..kk.....",
"....kwhk.whk....",
"...keeekkeeek...",
"..keeeeeeeeeek..",
"..keeEEEEEEeek..",
".keekkkkkkkkeek.",
".keEeeyyyyeeEek.",
".keEeyyyyyyeEek.",
"..kEEEEEEEEEEk..",
".kEEkk....kkEEk.",
".kkk........kkk.",
]

add("toad", grid(TOAD).done())


def big_toad(body, belly, shade):
    """The toad redrawn at 24 px for paths whose body is bigger."""
    pen = Pen(24)
    pen.e(2, 8, 21, 20, shade)
    pen.e(2, 7, 21, 18, body)
    pen.e(5, 3, 10, 9, body); pen.e(13, 3, 18, 9, body)
    pen.r(6, 5, 8, 7, 'w'); pen.r(14, 5, 16, 7, 'w'); pen.r(7, 6, 8, 7, 'h'); pen.r(15, 6, 16, 7, 'h')
    pen.l([(5, 12), (18, 12)], 'k')
    pen.e(6, 14, 17, 19, belly)
    pen.r(1, 18, 5, 21, shade); pen.r(18, 18, 22, 21, shade)
    return pen


def hippo():  # the toad at 24 px: a huge armoured bile toad with plated brow and dripping bile
    pen = big_toad('e', 'y', 'E')
    pen.r(4, 9, 19, 10, 'G'); pen.r(4, 9, 19, 9, 'g')
    pen.p('y', (7, 10), (11, 10), (15, 10))
    pen.p('z', (8, 13), (8, 14), (15, 13), (15, 14), (15, 15))
    pen.p('Z', (4, 15), (19, 15))
    return pen.done()


def lobster():  # same toad wearing a red shell plate with steel rivets and a steel brow guard
    pen = grid(TOAD)
    pen.r(3, 7, 12, 8, 'R'); pen.r(3, 7, 12, 7, 'r')
    pen.p('l', (4, 8), (7, 8), (10, 8))
    pen.r(4, 6, 11, 6, 'g'); pen.clr(7, 6, 8, 6)
    pen.p('G', (6, 6), (9, 6))
    return pen.done()


add("hippo", hippo())
add("lobster", lobster())

QUILL = [
"................",
"................",
"................",
"....T.T.T.T.....",
"...TnTnTnTnT....",
"..TNnNnNnNnNT...",
".TnNnNnNnNnNqq..",
".NnNnNnNnNnqqqq.",
".nNnNnNnNnqqhqq.",
".NnNnNnNnNqqqqhh",
".nNnNnNnNnqqSS..",
"..TTTTTTTTSS....",
"...NN....NN.....",
]
QUILL = [r[:15] + '.' for r in QUILL]
add("quillback", grid(QUILL).done())


def spinehunter():  # same quillback, fewer but much longer white spines, steel nose guard
    pen = grid(QUILL)
    for x in (3, 6, 9):
        pen.p('w', (x - 1, 1), (x, 2), (x, 3))
    pen.p('g', (12, 7), (13, 7))
    pen.p('r', (12, 8))
    return pen.done()


def wildquill():  # same quillback, darker coat, a bandit mask and a ringed tail
    pen = grid(recolor(QUILL, {'n': 'x', 'N': 'X', 'T': 'l'}))
    pen.g(11, 8, ["XhX"])
    pen.g(0, 7, ["l", "X", "l"])
    return pen.done()


add("spinehunter", spinehunter())
add("wildquill", wildquill())

SNAP = [
"................",
"................",
"................",
"................",
".....eeeeee.....",
"....eEeeeEee....",
"...eeeEeeeEee.zz",
"..eEeeeEeeeEezhz",
"..eeeEeeeEeeezzz",
"..EEEEEEEEEEEzz.",
"..qqqqqqqqqqq...",
"...zz.....zz....",
]
SNAP = [r[:15] + '.' for r in SNAP]
add("snapper", grid(SNAP).done())


def stinkback():  # same snapper, black shell with a white stripe, green stink puffs
    pen = grid(recolor(SNAP, {'e': 'X', 'E': 'h'}))
    pen.r(4, 5, 11, 5, 'w')
    pen.g(4, 1, ["z.z", ".zz"])
    pen.p('e', (13, 4))
    return pen.done()


def igniter():  # same snapper, red-orange shell with spikes, a flame at the mouth
    pen = grid(recolor(SNAP, {'e': 'o', 'E': 'O', 'q': 'y'}))
    for x in (5, 7, 9):
        pen.p('r', (x, 3))
    pen.p('y', (15, 8))
    pen.p('f', (15, 9))
    return pen.done()


add("stinkback", stinkback())
add("igniter", igniter())


def croc(body='e', shade='E', belly='z'):
    pen = Pen(24)
    pen.poly([(1, 15), (8, 11), (8, 16)], body)
    pen.r(6, 11, 17, 16, body)
    pen.r(6, 15, 17, 16, shade)
    pen.r(15, 11, 22, 15, body)
    pen.l([(17, 14), (22, 14)], 'h')
    pen.p('w', (18, 13), (20, 13), (22, 13), (19, 15), (21, 15))
    pen.r(16, 9, 17, 10, body); pen.p('h', (17, 10))
    for x in range(3, 16, 2):
        pen.p(shade, (x, 10 if x > 6 else 12))
    pen.r(7, 17, 8, 18, shade); pen.r(14, 17, 15, 18, shade)
    pen.l([(8, 16), (17, 16)], belly)
    return pen


add("croc", croc().done())


def spearjaw():  # same burrower, steel jaw armour and a long bone spike on the snout
    pen = croc()
    pen.r(15, 11, 21, 12, 'G'); pen.l([(15, 11), (21, 11)], 'g')
    pen.l([(18, 10), (22, 10)], 'w')
    pen.p('w', (19, 9))
    return pen.done()


def sand_serpent():  # same burrower in sand colours, zigzag back and a raised frill
    pen = croc(body='T', shade='q', belly='y')
    for x in range(7, 17, 3):
        pen.p('Y', (x, 12), (x + 1, 13))
    pen.r(15, 10, 19, 10, 'Y')
    pen.p('r', (23, 13))
    pen.p('Y', (2, 14), (3, 14))
    return pen.done()


add("spearjaw", spearjaw())
add("sand_serpent", sand_serpent())

BAT = recolor([
"................",
"................",
"................",
"k....kk.kk....k.",
"kk..kpPkkPpk..kk",
"kpk.kppppppk.kpk",
"kppkkpwppwpkkppk",
"kpppkpppppPkpppk",
".kPpppkpkpkpppPk",
"..kPPpPpppPpPPk.",
"...kkkPPPPPkkk..",
"......kkkkk.....",
], {'p': 'C', 'P': 'B'})
add("bat", grid(BAT).done())


def night_owl():  # same bat, brown wings, a gold eye-visor and bone claws
    pen = grid(recolor(BAT, {'C': 'n', 'B': 'N'}))
    pen.g(5, 6, ["yyyyyy"])
    pen.p('h', (6, 6), (9, 6))
    pen.g(5, 12, [".w.w"])
    pen.p('w', (1, 6), (14, 6))
    return pen.done()


def crow():  # same bat, slate wings with red edges and a steel helm
    pen = grid(recolor(BAT, {'C': 'x', 'B': 'X'}))
    pen.g(5, 3, [".kkkk", "kgggk"])
    pen.g(6, 4, ["gggg"])
    pen.p('r', (1, 7), (2, 8), (13, 8), (14, 7))
    return pen.done()


add("night_owl", night_owl())
add("crow", crow())


def lion():  # approved sample (facing left, mirrored)
    pen = Pen(24)
    pen.r(7, 10, 20, 16, 'q'); pen.r(7, 15, 20, 16, 'Y')
    pen.e(1, 4, 11, 15, 'O'); pen.e(2, 5, 10, 14, 'o')
    pen.r(3, 8, 8, 12, 'q'); pen.p('h', (4, 9)); pen.r(2, 11, 3, 12, 'N')
    for x in (8, 11, 16, 19):
        pen.r(x, 17, x + 1, 21, 'Y')
    pen.l([(20, 11), (23, 8)], 'Y'); pen.p('O', (23, 7))
    return flip(pen.done())


add("pack_alpha", lion())


def eagle():  # hero flyer, wings raised
    pen = Pen(24)
    pen.poly([(9, 11), (3, 2), (8, 3), (13, 10)], 'N')
    pen.poly([(2, 12), (9, 10), (9, 15)], 'w')
    pen.e(8, 9, 17, 15, 'n')
    pen.poly([(10, 11), (12, 1), (17, 3), (15, 11)], 'n')
    for x in (12, 14, 16):
        pen.p('N', (x, 2))
    pen.l([(12, 5), (14, 10)], 'q')
    pen.e(15, 5, 20, 10, 'w')
    pen.poly([(20, 7), (22, 8), (21, 10), (20, 9)], 'y')
    pen.p('h', (18, 7))
    pen.p('y', (12, 16), (14, 16), (13, 17))
    return pen.done()


add("eagle", eagle())


def titan():  # great champion gorilla, 32 px
    pen = Pen(32)
    pen.r(5, 20, 9, 29, 'X'); pen.r(5, 27, 10, 29, 'G')               # back arm and fist
    pen.e(3, 7, 25, 25, 'X')
    pen.e(4, 6, 23, 20, 'x')
    pen.l([(6, 9), (20, 7)], 'l'); pen.l([(6, 10), (20, 8)], 'l')   # silver back
    pen.r(9, 22, 13, 29, 'X'); pen.r(14, 22, 18, 29, 'X')            # legs
    pen.e(18, 3, 28, 13, 'x')                         # head
    pen.r(19, 5, 27, 6, 'X')                          # brow
    pen.e(22, 7, 29, 13, 'g')                         # face
    pen.r(23, 8, 25, 9, 'l')
    pen.p('h', (24, 7), (28, 9), (26, 11), (27, 11), (28, 11))
    pen.poly([(19, 11), (24, 12), (27, 25), (22, 25)], 'G')         # front arm
    pen.l([(20, 12), (23, 24)], 'x')
    pen.r(21, 25, 29, 29, 'G'); pen.r(21, 25, 29, 25, 'g')          # fist
    pen.p('X', (24, 27), (26, 27))
    pen.r(21, 21, 27, 22, 'y')                        # gold bracer
    return pen.done()


add("titan", titan())


def dragon():  # great champion flyer, 48 px
    pen = Pen(48)
    pen.poly([(14, 22), (4, 6), (12, 9), (18, 3), (22, 10), (26, 4), (28, 20)], 'R')    # far wing
    pen.poly([(1, 30), (8, 27), (16, 26), (16, 31), (8, 32)], 'r')                     # tail
    pen.poly([(1, 30), (0, 26), (4, 29)], 'R')
    pen.e(12, 21, 32, 34, 'r')                                                         # body
    pen.e(14, 28, 30, 35, 'y')                                                         # belly
    pen.poly([(27, 25), (33, 14), (37, 15), (32, 27)], 'r')                           # neck
    pen.e(33, 9, 43, 17, 'r')                                                          # head
    pen.r(40, 13, 46, 16, 'r'); pen.r(40, 16, 45, 17, 'R')                             # snout, jaw
    pen.p('h', (45, 13)); pen.p('y', (38, 12)); pen.p('h', (39, 12))
    pen.poly([(35, 10), (32, 4), (37, 9)], 'w'); pen.poly([(38, 9), (37, 3), (40, 9)], 'l')
    for x in range(16, 30, 3):
        pen.p('R', (x, 21))
    pen.r(16, 33, 19, 39, 'R'); pen.r(25, 33, 28, 39, 'R')                             # legs
    pen.p('w', (19, 39), (28, 39))
    pen.poly([(20, 24), (12, 2), (20, 6), (26, 0), (30, 7), (36, 3), (30, 24)], 'r')  # near wing
    pen.l([(22, 23), (20, 6)], 'R'); pen.l([(25, 23), (26, 1)], 'R'); pen.l([(28, 23), (35, 4)], 'R')
    pen.poly([(21, 22), (16, 10), (22, 12)], 'o'); pen.poly([(26, 22), (24, 9), (28, 10)], 'o')
    for x, y in ((46, 14), (47, 15)):
        pen.p('o', (x, y))
    return pen.done()


add("dragon", dragon())

# ============================================================================================
# MACHINES
# ============================================================================================


def treads(pen, x0, x1, y0):
    pen.r(x0, y0, x1, y0 + 5, 'X')
    for x in range(x0 + 1, x1 - 1, 4):
        pen.e(x, y0 + 1, x + 3, y0 + 4, 'G')
        pen.p('x', (x + 1, y0 + 2))
    pen.l([(x0, y0), (x1, y0)], 'x')


def howitzer(hull='g', dark='G', accent='b', barrel=2):
    pen = Pen(24)
    treads(pen, 1, 19, 16)
    pen.poly([(2, 15), (4, 11), (18, 11), (20, 15)], hull)
    pen.r(4, 11, 18, 11, 'l')
    pen.r(3, 14, 19, 14, accent)
    pen.r(6, 6, 14, 10, hull); pen.r(6, 6, 14, 6, 'l'); pen.r(6, 10, 14, 10, dark)
    pen.l([(13, 8), (21, 2)], dark)
    pen.l([(13, 9), (21, 3)], 'X')
    if barrel > 2:
        pen.l([(13, 7), (21, 1)], dark)
    pen.r(20, 1, 22, 4, 'X')
    return pen


add("howitzer", howitzer().done())


def bastion():  # same howitzer, armour skirts with hazard stripes, a thicker barrel
    pen = howitzer(barrel=3)
    pen.r(1, 13, 20, 17, 'g'); pen.r(1, 17, 20, 17, 'G')
    for x in range(2, 20, 3):
        pen.p('y', (x, 15), (x + 1, 15))
    pen.r(3, 4, 6, 6, 'G')
    return pen.done()


def breaker():  # same howitzer, cyan coils on the barrel and a tesla antenna
    pen = howitzer(accent='c')
    pen.p('c', (16, 5), (17, 6), (18, 4), (19, 5))
    pen.r(8, 2, 8, 5, 'G'); pen.p('c', (8, 1), (7, 2), (9, 2))
    return pen.done()


add("bastion", bastion())
add("breaker", breaker())


def walker(accent='b'):
    pen = Pen(24)
    pen.r(2, 6, 5, 11, 'G')
    pen.r(5, 5, 17, 12, 'g'); pen.r(5, 5, 17, 5, 'l'); pen.r(5, 12, 17, 12, 'G')
    pen.r(12, 7, 16, 9, 'h'); pen.r(13, 8, 16, 8, 'c')
    pen.r(6, 10, 11, 10, accent)
    pen.r(17, 8, 21, 10, 'G'); pen.r(21, 9, 22, 9, 'X')
    pen.r(8, 13, 14, 14, 'X')
    pen.poly([(8, 14), (10, 14), (9, 20), (7, 20)], 'X')
    pen.poly([(12, 14), (15, 14), (16, 20), (14, 20)], 'G')
    pen.r(5, 20, 10, 21, 'G'); pen.r(13, 20, 18, 21, 'g')
    return pen


add("walker", walker().done())


def thunderer():  # same walker, orange trim and a rocket pod on its back
    pen = walker(accent='o')
    pen.r(3, 1, 11, 4, 'G'); pen.r(3, 1, 11, 1, 'g')
    for y in (2, 3):
        pen.p('r', (11, y)); pen.p('w', (12, y))
    pen.p('h', (5, 2), (7, 2), (9, 2), (5, 3), (7, 3), (9, 3))
    return pen.done()


def aegis():  # same walker, a tall blue shield plate in front with bolts and spikes
    pen = walker(accent='y')
    pen.r(18, 4, 21, 18, 'b'); pen.r(18, 4, 18, 18, 'u'); pen.r(21, 4, 21, 18, 'B')
    pen.r(19, 9, 20, 12, 'y')
    pen.p('w', (22, 6), (22, 11), (22, 16))
    return pen.done()


add("thunderer", thunderer())
add("aegis", aegis())

BUGGY = mirror([
"................",
"................",
"................",
"................",
".......kkkk.....",
"......kcckGk....",
"....kkkkkkkkkk..",
"...kyyyyyyyyyyk.",
"..kyrrrrrrrrrYk.",
"..kYYYYYYYYYYYk.",
"..kkXXkkkkkXXkk.",
"...kXGXk.kXGXk..",
"....kXk...kXk...",
])
add("buggy", grid(BUGGY).done())


def torcher():  # the buggy at 24 px: hotter red paint, fuel drum on the back, a flame nozzle
    pen = Pen(24)
    pen.r(8, 6, 14, 9, 'h'); pen.r(11, 7, 13, 8, 'c')
    pen.r(4, 10, 21, 15, 'r'); pen.r(4, 10, 21, 10, 'o'); pen.r(4, 14, 21, 15, 'R')
    pen.r(5, 12, 20, 12, 'y')
    pen.e(1, 5, 6, 10, 'X'); pen.p('x', (2, 6))
    pen.r(15, 7, 20, 8, 'G'); pen.p('o', (21, 7), (21, 8)); pen.p('y', (22, 8)); pen.p('f', (22, 7))
    pen.e(4, 14, 9, 19, 'X'); pen.e(15, 14, 20, 19, 'X')
    pen.r(6, 16, 7, 17, 'G'); pen.r(17, 16, 18, 17, 'G')
    return pen.done()


def outrider():  # same buggy, stripped down: chrome roll bar, twin exhaust and a racing stripe
    pen = grid(recolor(BUGGY, {'r': 'b'}))
    pen.g(6, 2, ["l....l", "l....l", "llllll"])
    pen.p('o', (0, 9)); pen.p('y', (0, 8))
    return pen.done()


add("torcher", torcher())
add("outrider", outrider())

ROVER = [
"................",
"................",
"................",
"................",
"................",
"......ggg.......",
".....gggGXXXXXX.",
".....GGGG.......",
"..gggggggggggg..",
".gllllllllllggG.",
".gbbbbbbbbbbbGG.",
".GGGGGGGGGGGGGG.",
"..XX..XX...XX...",
"..XX..XX...XX...",
]
add("rover", grid(ROVER).done())


def lancer():  # same rover, olive camo and a long lance barrel with a hot tip
    pen = grid(recolor(ROVER, {'g': 'e', 'l': 'z', 'G': 'E', 'b': 'Z'}))
    pen.r(9, 6, 15, 6, 'X'); pen.p('c', (15, 6))
    pen.p('Z', (3, 9), (8, 8), (11, 9))
    return pen.done()


def command_car():  # same rover in white and blue, siren lights and a pennant antenna
    pen = grid(recolor(ROVER, {'g': 'w', 'l': 'w', 'G': 'l'}))
    pen.r(10, 6, 12, 6, 'X'); pen.clr(13, 6, 14, 6)
    pen.p('r', (5, 4)); pen.p('b', (7, 4))
    pen.r(3, 2, 3, 7, 'G'); pen.p('y', (4, 2), (5, 2), (4, 3))
    return pen.done()


add("lancer", lancer())
add("command_car", command_car())


def iron_sergeant():  # hero heavy tank, 24 px
    pen = Pen(24)
    treads(pen, 1, 20, 16)
    pen.poly([(1, 15), (3, 10), (19, 10), (21, 15)], 'e')
    pen.r(3, 10, 19, 10, 'z'); pen.r(2, 14, 20, 15, 'E')
    pen.r(6, 6, 15, 10, 'E'); pen.r(6, 6, 15, 6, 'e')
    pen.r(15, 7, 22, 8, 'X'); pen.r(20, 6, 22, 9, 'X')
    pen.p('y', (9, 8), (8, 8), (10, 8), (9, 7), (9, 9))
    pen.r(10, 3, 12, 5, 's'); pen.r(10, 2, 12, 3, 'E'); pen.r(9, 3, 13, 3, 'E')
    pen.r(4, 1, 4, 6, 'G'); pen.r(5, 1, 7, 2, 'r'); pen.p('y', (5, 1))
    return pen.done()


add("iron_sergeant", iron_sergeant())


def war_engine():  # great hero armoured engine, 32 px
    pen = Pen(32)
    for x in (4, 12, 20):
        pen.e(x, 21, x + 7, 28, 'X'); pen.r(x + 3, 24, x + 4, 25, 'r')
    pen.r(1, 5, 10, 21, 'B'); pen.r(1, 5, 10, 6, 'b'); pen.r(3, 8, 8, 12, 'c'); pen.r(3, 8, 8, 8, 'u')
    pen.r(0, 4, 11, 4, 'G')
    pen.r(10, 11, 27, 21, 'G'); pen.r(10, 11, 27, 13, 'g'); pen.r(10, 20, 27, 21, 'X')
    for x in (14, 20, 26):
        pen.r(x, 11, x, 21, 'y')
    pen.r(21, 4, 24, 10, 'X'); pen.r(20, 3, 25, 4, 'G')
    pen.r(12, 7, 18, 10, 'G'); pen.r(12, 7, 18, 7, 'g')
    for y in (8, 9):
        pen.p('r', (19, y))
    pen.poly([(27, 18), (30, 26), (27, 26)], 'r')
    pen.r(28, 13, 29, 15, 'y'); pen.p('f', (29, 14))
    return pen.done()


add("war_engine", war_engine())

# ============================================================================================
# BUGS (enemies: green skin, purple clothes or purple shells, so they never read as allies)
# ============================================================================================

ZOMBIE = [
"................",
".....kkkkk......",
"....kzzzzzk.....",
"...kzzzzzzZk....",
"...kzkrzkrZk....",
"...kzzzzzzZk....",
"...kzZkkkZZk....",
"kk..kZzzzZk..kk.",
"kzkkkpppppPkkzk.",
".kzzkpPppPPkzzk.",
"..kkkppPppPkkk..",
"....kpppPPPk....",
"....kxxkkxxk....",
"....kzZk.kzZk...",
"....kZk...kZk...",
"....kk.....kk...",
]
add("basic", grid(ZOMBIE).done())


def fast():  # small roach
    pen = Pen(16)
    pen.l([(5, 6), (3, 4)], 'k'); pen.l([(8, 6), (8, 4)], 'k'); pen.l([(5, 11), (3, 13)], 'k'); pen.l([(8, 11), (8, 13)], 'k')
    pen.e(3, 7, 11, 10, 'P'); pen.l([(4, 8), (9, 8)], 'p')
    pen.e(10, 7, 12, 10, 'H'); pen.p('z', (12, 8))
    pen.l([(13, 7), (14, 5)], 'k')
    return pen.done()


def spitter():  # scorpion, tail over its back with a green drop
    pen = Pen(16)
    for x in (5, 7, 9):
        pen.l([(x, 11), (x - 1, 13)], 'k')
    pen.e(3, 8, 11, 12, 'P'); pen.l([(4, 9), (9, 9)], 'p')
    pen.e(10, 8, 12, 11, 'H'); pen.p('z', (12, 9))
    pen.r(12, 7, 13, 7, 'p'); pen.p('p', (14, 6), (14, 8))
    pen.l([(3, 9), (2, 6), (3, 4), (6, 3)], 'P')
    pen.p('z', (7, 3), (7, 4))
    return pen.done()


def tank():  # big beetle, 24 px
    pen = Pen(24)
    for x in (7, 11, 15):
        pen.l([(x, 16), (x - 2, 20)], 'k'); pen.l([(x, 7), (x - 2, 3)], 'k')
    pen.e(2, 6, 18, 18, 'P')
    pen.e(3, 6, 17, 14, 'p')
    pen.l([(4, 12), (17, 12)], 'P')
    pen.l([(5, 8), (12, 7)], 'v')
    pen.e(16, 9, 21, 15, 'H')
    pen.poly([(19, 10), (22, 5), (21, 11)], 'H')
    pen.p('z', (20, 11))
    return pen.done()


def boss():  # big spider, 24 px
    pen = Pen(24)
    for (a, b) in (((12, 10), (8, 2)), ((13, 10), (14, 1)), ((15, 10), (20, 3)), ((12, 14), (7, 21)),
                   ((13, 14), (13, 22)), ((15, 14), (20, 21)), ((11, 12), (3, 4)), ((11, 13), (3, 20))):
        pen.l([a, b], 'P')
    pen.e(1, 7, 12, 17, 'H')
    pen.e(3, 9, 9, 14, 'p'); pen.r(5, 10, 7, 13, 'P')
    pen.e(11, 9, 18, 15, 'H')
    pen.p('r', (16, 10), (17, 11), (16, 12))
    pen.p('z', (19, 13), (19, 14))
    pen.p('H', (18, 12))
    return pen.done()


add("fast", fast())
add("spitter", spitter())
add("tank", tank())
add("boss", boss())

# ============================================================================================
# TURRETS, STONE, HIVE
# ============================================================================================

LIGHTNING = [
"......kkk.......",
".....kcwck......",
"....kcwyck......",
"....kcyyck......",
".....kyyk.......",
"......kyk.......",
".....kGGGk......",
"....kgllgGk.....",
"....kgllgGk.....",
"...kkgggGGkk....",
"..kGgggggGGGk...",
".kGgggggggGGGk..",
".kGGGGGGGGGGGk..",
".kkkkkkkkkkkkk..",
]
add("lightning", grid(LIGHTNING).done())


def glue():
    pen = Pen(16)
    pen.r(2, 11, 13, 13, 'G'); pen.r(2, 11, 13, 11, 'g')
    pen.r(3, 4, 10, 11, 'y'); pen.r(3, 4, 4, 11, 'f'); pen.r(9, 4, 10, 11, 'Y')
    pen.r(2, 3, 11, 4, 'n'); pen.r(2, 3, 11, 3, 'q')
    pen.r(10, 7, 13, 8, 'G'); pen.p('y', (14, 8), (14, 9))
    return pen.done()


def flame():
    pen = Pen(16)
    pen.r(2, 11, 13, 13, 'G'); pen.r(2, 11, 13, 11, 'g')
    pen.e(2, 3, 9, 11, 'r'); pen.r(3, 4, 4, 9, 'o'); pen.r(7, 5, 8, 10, 'R')
    pen.r(8, 6, 12, 7, 'X'); pen.p('o', (13, 6), (13, 7)); pen.p('y', (14, 6))
    return pen.done()


def mortar():
    pen = Pen(16)
    pen.r(2, 11, 13, 13, 'G'); pen.r(2, 11, 13, 11, 'g')
    pen.poly([(4, 10), (9, 3), (12, 6), (7, 11)], 'X')
    pen.l([(5, 9), (9, 4)], 'x')
    pen.e(9, 2, 13, 6, 'h')
    pen.r(3, 7, 5, 10, 'G')
    return pen.done()


def laser():
    pen = Pen(16)
    pen.r(2, 11, 13, 13, 'G'); pen.r(2, 11, 13, 11, 'g')
    pen.r(5, 7, 8, 10, 'G')
    pen.r(2, 5, 12, 8, 'g'); pen.r(2, 5, 12, 5, 'l'); pen.r(2, 8, 12, 8, 'G')
    pen.r(6, 4, 7, 9, 'v')
    pen.r(13, 6, 14, 7, 'c'); pen.p('w', (13, 6))
    return pen.done()


def stone():
    pen = Pen(16)
    pen.e(1, 4, 14, 14, 'X')
    pen.e(1, 3, 13, 12, 'x')
    pen.e(3, 4, 8, 7, 'l')
    pen.l([(9, 6), (10, 9), (8, 11)], 'X')
    return pen.done()


def hive():  # the player's fort: keep, blue banners, gate, a cannon on the wall
    pen = Pen(24)
    pen.r(2, 8, 21, 21, 'g'); pen.r(2, 8, 4, 21, 'l'); pen.r(19, 8, 21, 21, 'G')
    for x in range(2, 22, 4):
        pen.r(x, 6, x + 1, 7, 'g')
    pen.r(8, 3, 15, 8, 'l'); pen.r(13, 3, 15, 8, 'g')
    for x in (8, 11, 14):
        pen.r(x, 1, x + 1, 2, 'l')
    pen.r(9, 14, 14, 21, 'h'); pen.r(10, 15, 13, 21, 'N')
    pen.r(5, 10, 6, 16, 'b'); pen.r(17, 10, 18, 16, 'b'); pen.p('y', (5, 12), (17, 12))
    pen.r(11, 5, 12, 6, 'h')
    pen.r(15, 4, 21, 5, 'X'); pen.p('x', (16, 4))
    return pen.done()


add("glue", glue())
add("flame", flame())
add("mortar", mortar())
add("laser", laser())
add("stone", stone())
add("hive", hive())

# ============================================================================================
# Walk frames
# ============================================================================================

WALKERS = {
    # kind: (top row of the legs, split column, first column, last column)
    "guard": (12, 8, 3, 12), "archer": (12, 8, 3, 12), "medic": (12, 8, 3, 12), "flamer": (12, 8, 3, 12),
    "mechanic": (11, 8, 3, 12), "basic": (12, 8, 3, 12), "chemist": (12, 8, 4, 11), "welder": (12, 8, 4, 11),
    "astronaut": (12, 8, 4, 11), "bombardier": (12, 8, 4, 11), "sapper": (17, 12, 8, 18),
    "bulwark": (12, 8, 5, 12), "berserker": (12, 8, 3, 12), "marksman": (12, 8, 3, 12),
    "skirmisher": (12, 8, 3, 12), "incinerator": (12, 8, 3, 12), "frostcaller": (12, 8, 3, 12),
    "angel": (12, 8, 3, 12), "combat_medic": (12, 8, 3, 12), "grenadier": (17, 12, 8, 18),
    "demolisher": (17, 12, 8, 18), "brewer": (12, 8, 4, 11), "herbalist": (12, 8, 4, 11),
    "forgemaster": (12, 8, 4, 11), "strongarm": (12, 8, 4, 11), "technician": (11, 8, 3, 12),
    "lineman": (11, 8, 3, 12), "lightsmith": (12, 8, 4, 11), "cadet": (12, 8, 4, 11),
    "spotter": (12, 8, 4, 11), "sage": (14, 8, 3, 12),
}
for k, (top, split, lo, hi) in WALKERS.items():
    WALK[k] = stride(SPR[k], top, split, lo, hi)

# ============================================================================================
# Output
# ============================================================================================


def tier(r):
    return 16 if r <= 0.55 else 24 if r <= 0.8 else 32 if r <= 1.1 else 48


def kinds_from_packs():
    groups = []
    for pack in ("humans", "beasts", "machines"):
        with open(os.path.join(ROOT, "data", "squad", "packs", pack + ".json"), encoding="utf-8") as f:
            d = json.load(f)
        ks = []
        for k, u in d["units"].items():
            ks.append((k, u["r"]))
            for v in u.get("paths", []):
                ks.append((v, d["variants"][v].get("r", u["r"])))
        for k, u in d["units"].items():
            if not u.get("paths") and (k, u["r"]) not in ks:
                ks.append((k, u["r"]))
        groups.append((d["name"], ks))
    groups.append(("Bugs, turrets, buildings", [("basic", 0.5), ("fast", 0.26), ("spitter", 0.3), ("tank", 0.75),
        ("boss", 0.7), ("glue", 0.5), ("flame", 0.5), ("mortar", 0.5), ("lightning", 0.5), ("laser", 0.5),
        ("stone", 0.5), ("hive", 0.75)]))
    return groups


def main():
    for f in os.listdir(OUT):
        if f.endswith(".png"):
            os.remove(os.path.join(OUT, f))
    groups = kinds_from_packs()
    problems = []
    for _, ks in groups:
        for k, r in ks:
            if k not in SPR:
                problems.append("missing " + k)
                continue
            if SPR[k].size[0] != tier(r):
                problems.append("%s is %d px, r %.2f wants %d" % (k, SPR[k].size[0], r, tier(r)))
    for k, im in SPR.items():
        im.save(os.path.join(OUT, k + ".png"))
    for k, im in WALK.items():
        im.save(os.path.join(OUT, k + "_1.png"))
    for bg, name in (((255, 255, 255), "_sheet.png"), ((34, 31, 42), "_sheet_dark.png")):
        sheet(groups, bg, name)
    print("%d sprites, %d walk frames" % (len(SPR), len(WALK)))
    for p in problems:
        print("WARN", p)


def sheet(groups, bg, name):
    K = 4
    W = 1500
    try:
        font = ImageFont.truetype("C:/Windows/Fonts/bahnschrift.ttf", 13)
        title = ImageFont.truetype("C:/Windows/Fonts/bahnschrift.ttf", 22)
    except OSError:
        font = title = ImageFont.load_default()
    ink = (30, 28, 40) if bg[0] > 128 else (225, 222, 235)
    soft = (110, 106, 120) if bg[0] > 128 else (160, 156, 175)
    # lay out first to know the height
    items = []
    y = 16
    for gname, ks in groups:
        items.append(("title", gname, 20, y))
        y += 36
        x = 20
        rowh = 0
        for k, _ in ks:
            ims = [SPR[k]] + ([WALK[k]] if k in WALK else [])
            w = sum(im.size[0] * K + 6 for im in ims) + 14
            w = max(w, 92)
            h = max(im.size[1] for im in ims) * K + 22
            if x + w > W - 20:
                x = 20
                y += rowh + 10
                rowh = 0
            items.append(("unit", k, x, y, ims))
            x += w
            rowh = max(rowh, h)
        y += rowh + 24
    im = Image.new("RGB", (W, y), bg)
    d = ImageDraw.Draw(im)
    for it in items:
        if it[0] == "title":
            d.text((it[2], it[3]), it[1], fill=ink, font=title)
            continue
        _, k, x, y0, ims = it
        hmax = max(s.size[1] for s in ims) * K
        xx = x
        for s in ims:
            b = s.resize((s.size[0] * K, s.size[1] * K), Image.NEAREST)
            im.paste(b, (xx, y0 + hmax - b.size[1]), b)
            xx += b.size[0] + 6
        d.text((x, y0 + hmax + 4), k, fill=soft, font=font)
    im.save(os.path.join(OUT, name))


main()
