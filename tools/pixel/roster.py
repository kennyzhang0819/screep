"""Draws every squad sprite into art/pixel/<kind>.png (and <kind>_1.png walk frames), plus contact sheets.

Run: python -I tools/pixel/roster.py
See docs/pixel-art.md for the palette, the size rule and how to add a unit.
"""
import json, math, os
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


SPR = {}     # kind -> Image (frame 0)
WALK = {}    # kind -> Image (frame 1)


def add(kind, img):
    SPR[kind] = img


# ============================================================================================
# SIDE-VIEW HUMANS. Every human is drawn in profile facing right: one eye, nose at the front,
# gear held forward. A base is a function of the walk frame f (0 stand, 1 stride); its paths call
# it and paint their gear on top, so both frames always match.
# ============================================================================================

LEGS = {
    0: [".....DD.LL......",
        ".....DD.LL......",
        ".....KKKFFF....."],
    1: ["....DD..LL......",
        "...DD....LL.....",
        "..KKK.....FFF..."],
}


def paint(pen, x, y, rows, m):
    pen.g(x, y, recolor(rows, m))


def legs(pen, f, leg='G', legD='X', boot='N', bootD='h', dy=0):
    paint(pen, 0, 12 + dy, LEGS[f], {'L': leg, 'D': legD, 'F': boot, 'K': bootD})


def face(pen, skin='s', shade='S', eye='h', dy=0):
    """Profile face: back of the head at col 5, eye at (9, 4), nose poking out at (11, 5)."""
    paint(pen, 5, 3 + dy, [
        " sssss",
        " ssshs",
        " SssssN",
        "  Ssss",
    ], {'s': skin, 'S': shade, 'h': eye, 'N': skin})


def torso(pen, top, topD, belt=None, dy=0):
    """Body cols 5-9, rows 7-11, back arm tucked behind at col 4."""
    pen.r(4, 8 + dy, 4, 10 + dy, topD)
    pen.r(5, 7 + dy, 9, 11 + dy, top)
    pen.r(9, 8 + dy, 9, 11 + dy, topD)
    if belt:
        pen.r(5, 11 + dy, 9, 11 + dy, belt)


def arm(pen, sleeve, hand='s', dy=0):
    """Front arm reaching forward: shoulder (7, 8), forearm row 9, hand at (11, 9)."""
    pen.p(sleeve, (7, 8 + dy), (8, 8 + dy), (8, 9 + dy), (9, 9 + dy), (10, 9 + dy))
    pen.p('k', (7, 9 + dy), (6, 8 + dy))
    pen.p(hand, (11, 9 + dy))


HUMAN_KINDS = []


def human(kind, fn):
    SPR[kind] = fn(0).done()
    WALK[kind] = fn(1).done()
    HUMAN_KINDS.append(kind)


def base(f, top, topD, belt=None, leg='G', legD='X', boot='N', bootD='h', skin='s', skinD='S', eye='h',
         sleeve=None, hand=None, reach=True):
    """A plain side-view body: legs, profile face, torso and (with reach) the front arm held forward."""
    pen = Pen(16)
    legs(pen, f, leg, legD, boot, bootD)
    face(pen, skin, skinD, eye)
    torso(pen, top, topD, belt)
    if reach:
        arm(pen, sleeve or topD, hand or skin)
    return pen


# --- guard and paths --------------------------------------------------------------------------
def guard_body(f, tab='b', tabD='B', cross='y', helm='g', helmL='l', helmD='G', sleeve='G', hand='s'):
    pen = base(f, tab, tabD, 'N', sleeve=sleeve, hand=hand)
    pen.p(cross, (6, 8), (5, 9), (6, 9), (7, 9), (6, 10))
    paint(pen, 4, 1, [
        "  lgg",
        " llgggG",
        "gggggggGG",
        " GG",
        " GG",
    ], {'l': helmL, 'g': helm, 'G': helmD})
    return pen


def sword(pen):
    pen.p('w', (12, 6), (13, 5), (14, 4), (15, 3))
    pen.p('l', (13, 6), (14, 5), (15, 4))
    pen.p('Y', (12, 8))
    pen.p('N', (11, 7))


def guard(f):
    pen = guard_body(f)
    sword(pen)
    paint(pen, 8, 7, [
        " ggg",
        "lggGG",
        "lgygG",
        "lyyyG",
        " ggG",
        "  G",
    ], {})
    return pen


def bulwark(f):  # same guard, full great helm with red crest, navy tabard, tall tower shield
    pen = guard_body(f, tab='B', tabD='h')
    pen.g(4, 0, [
        "  rrrr",
        " lggggG",
        " lgggggG",
        " lgghhhh",
        " lggggGG",
        " GGgggG",
    ])
    sword(pen)
    pen.g(9, 6, [
        "bbbbB",
        "bbybB",
        "byyyB",
        "bbybB",
        "bbybB",
        "bbbbB",
        "BBBBB",
    ])
    return pen


def berserker(f):  # same guard, open horned helm, red tabard, bare arms, a huge double axe
    pen = guard_body(f, tab='R', tabD='N', cross='Y', sleeve='s', hand='s')
    pen.p('S', (4, 8), (4, 9), (4, 10))
    pen.clr(12, 3, 12, 3)
    pen.p('l', (4, 1), (10, 1)); pen.p('w', (3, 0), (11, 0))
    pen.p('s', (12, 9), (13, 9))
    pen.l([(14, 2), (14, 13)], 'N')
    pen.g(12, 0, ["  l", " lll", "llllw", "lllww", " llww", "  lw"])
    pen.g(12, 0, ["   ", "   w", "   w"])
    return pen


human("guard", guard)
human("bulwark", bulwark)
human("berserker", berserker)


# --- archer and paths -------------------------------------------------------------------------
def archer_body(f, hood='e', hoodD='E', top='e', topD='E', belt='n', leg='n', legD='N'):
    pen = base(f, top, topD, belt, leg=leg, legD=legD, boot='N', bootD='h', reach=False)
    paint(pen, 4, 1, [
        "  eeee",
        " eeeeeE",
        "Eeeee",
        " Eee",
        " EeE",
        " EE",
    ], {'e': hood, 'E': hoodD})
    # bow arm straight out, the other hand drawing the string to the cheek
    pen.p(topD, (7, 8), (8, 8), (9, 8), (10, 8), (11, 8))
    pen.p('s', (12, 8))
    pen.p('k', (7, 9), (8, 9))
    return pen


def bow(pen, top=3, bot=13, wood='n', woodD='N'):
    mid = (top + bot) // 2
    for y in range(top, bot + 1):
        x = 13 if y in (top, bot) else 14
        pen.p(wood if y < mid else woodD, (x, y))
    pen.l([(12, top + 1), (12, bot - 1)], 'l')
    pen.p('s', (12, 8))
    # nocked arrow
    pen.l([(9, 7), (14, 7)], 'q')
    pen.p('l', (15, 7))


def archer(f):
    pen = archer_body(f)
    pen.p('y', (6, 9), (7, 9))
    bow(pen)
    return pen


def marksman(f):  # same archer, brown hood, a longer bow, glinting eye lens, quiver on the back
    pen = archer_body(f, hood='n', hoodD='N', top='n', topD='N', belt='Y', leg='N', legD='h')
    pen.r(3, 6, 4, 11, 'N'); pen.r(3, 6, 3, 11, 'n')
    pen.p('r', (2, 4), (3, 5), (4, 4))
    bow(pen, 1, 14)
    pen.p('c', (9, 4))
    return pen


def skirmisher(f):  # same archer, dark light gear, red headband and sash, a short bow
    pen = archer_body(f, hood='x', hoodD='X', top='x', topD='X', belt='r', leg='X', legD='h')
    pen.r(5, 3, 10, 3, 'r')
    pen.p('r', (4, 3), (3, 4), (2, 4), (3, 5))
    pen.p('r', (5, 8), (6, 9), (7, 10))
    bow(pen, 5, 11)
    return pen


human("archer", archer)
human("marksman", marksman)
human("skirmisher", skirmisher)


# --- flamer and paths -------------------------------------------------------------------------
def flamer_body(f, suit='o', suitD='O', mask='G', lens='c', gun='G', gunD='X', belt='y', leg='G', legD='X'):
    pen = base(f, suit, suitD, belt, leg=leg, legD=legD, sleeve=suitD)
    paint(pen, 4, 1, [
        "  oooo",
        " ooooOO",
        "OoooooO",
        " OoGGGG",
        " OoGGGGX",
        " OOGGG",
    ], {'o': suit, 'O': suitD, 'G': mask})
    pen.p(lens, (9, 4), (10, 4))
    pen.p(gunD, (12, 6))
    # flamethrower under the arm, nozzle forward
    pen.r(9, 10, 12, 10, gun); pen.r(10, 11, 10, 11, gunD); pen.r(13, 10, 13, 10, gunD)
    return pen


def flamer(f):
    pen = flamer_body(f)
    pen.p('r', (14, 9), (14, 11)); pen.p('f', (14, 10)); pen.p('o', (15, 10))
    return pen


def incinerator(f):  # same flamer in black and red, a fuel tank on the back, a bigger white-hot flame
    pen = flamer_body(f, suit='R', suitD='h', mask='X', lens='r', gun='X', gunD='h', belt='o')
    pen.r(2, 6, 4, 11, 'G'); pen.r(2, 6, 2, 11, 'g')
    pen.p('r', (2, 7), (3, 7), (4, 7), (2, 10), (3, 10), (4, 10))
    pen.g(14, 7, [
        "r",
        "oy",
        "fww",
        "yf",
        "or",
        "r",
    ])
    return pen


def frostcaller(f):  # same flamer in ice blue, crystal spikes on the hood, a frost puff
    pen = flamer_body(f, suit='C', suitD='B', mask='l', lens='u', gun='l', gunD='G', belt='u', leg='l', legD='G')
    pen.p('u', (6, 0), (9, 0), (3, 2))
    pen.p('w', (6, 0))
    pen.g(14, 8, [
        "u",
        "wu",
        "cw",
        "u",
    ])
    return pen


human("flamer", flamer)
human("incinerator", incinerator)
human("frostcaller", frostcaller)


# --- medic and paths --------------------------------------------------------------------------
def medic_body(f, coat='w', coatD='l', mark='r', cap=True):
    pen = base(f, coat, coatD, None, leg='l', legD='G', boot='G', bootD='X', sleeve=coatD)
    if cap:
        paint(pen, 4, 1, [
            "  wwww",
            " wwrwwl",
            "lwrrrwl",
            " lwrw",
            " ll",
        ], {'w': coat, 'l': coatD, 'r': mark})
    pen.p(mark, (6, 8), (5, 9), (6, 9), (7, 9), (6, 10))
    return pen


def medkit(pen, box='r', cross='w'):
    pen.r(11, 10, 14, 12, box)
    pen.r(11, 12, 14, 12, 'R' if box == 'r' else 'Y')
    pen.p(cross, (12, 11), (13, 11))
    pen.p('h', (12, 9), (13, 9))


def medic(f):
    pen = medic_body(f)
    medkit(pen)
    return pen


def angel(f):  # same medic, gold halo and trim, little white wings on the back
    pen = medic_body(f, mark='y', cap=False)
    pen.g(5, 1, [
        " NNN",
        "NNNNNN",
        "NN",
        "N",
    ])
    pen.r(6, 0, 9, 0, 'y')
    pen.g(1, 5, [
        "uu",
        "uwwu",
        "uwwwu",
        " uwwu",
        "  uu",
    ])
    medkit(pen, 'y', 'w')
    return pen


def combat_medic(f):  # same medic in field green with a helmet, red cross kept, a rifle
    pen = medic_body(f, coat='e', coatD='E', cap=False)
    pen.g(4, 1, [
        "  EEEE",
        " EEEEEE",
        "EEEEEEEE",
        " EE",
        " EE",
    ])
    pen.p('w', (6, 2)); pen.p('r', (7, 2))
    pen.r(9, 9, 15, 9, 'X'); pen.p('x', (12, 9), (13, 9))
    pen.r(8, 10, 9, 10, 'N')
    return pen


human("medic", medic)
human("angel", angel)
human("combat_medic", combat_medic)


# --- chemist and paths ------------------------------------------------------------------------
def chemist_body(f, coat='w', coatD='l', hair='N', tie='e'):
    pen = base(f, coat, coatD, None, leg='G', legD='X', boot='N', bootD='h', sleeve=coatD)
    pen.r(5, 12, 9, 12, coat); pen.r(9, 12, 9, 12, coatD)          # coat tails
    pen.p(tie, (8, 7), (8, 8))
    paint(pen, 4, 1, [
        "  NNNN",
        " NNNNNN",
        "NNNccNc",
        " NN",
        " N",
    ], {'N': hair})
    return pen


def chemist(f):
    pen = chemist_body(f)
    pen.p('l', (12, 7))
    pen.r(11, 8, 13, 10, 'e'); pen.p('z', (11, 8)); pen.p('E', (13, 10), (12, 10))
    return pen


def brewer(f):  # same chemist, a tall chef hat and red tie, holds a pot of glue with a ladle
    pen = chemist_body(f, tie='r')
    pen.g(5, 0, [
        "wwwww",
        "wwwwwl",
        "wwwwwl",
        "llllll",
    ])
    pen.r(11, 9, 14, 12, 'G'); pen.r(11, 9, 14, 9, 'y'); pen.p('g', (11, 10))
    pen.l([(13, 5), (13, 9)], 'n')
    return pen


def herbalist(f):  # same chemist, grey hair and beard, green coat, a staff with a frost leaf
    pen = chemist_body(f, coat='e', coatD='E', hair='l', tie='y')
    pen.p('l', (8, 3), (9, 3))
    pen.g(7, 5, [" lll", "llll", "lll"])
    pen.p('w', (10, 5))
    pen.l([(12, 3), (12, 14)], 'N')
    pen.g(11, 0, [" u", "uuz", "zu"])
    return pen


human("chemist", chemist)
human("brewer", brewer)
human("herbalist", herbalist)


# --- welder and paths -------------------------------------------------------------------------
def welder_body(f, shirt='b', shirtD='B', apron='n', apronD='N', mask=True, leg='X', legD='h'):
    pen = base(f, shirt, shirtD, None, leg=leg, legD=legD, boot='N', bootD='h', sleeve=shirtD)
    pen.r(6, 8, 9, 12, apron); pen.r(9, 8, 9, 12, apronD)
    if mask:
        pen.g(4, 1, [
            "  gggg",
            " ggggggG",
            "Gggghhhh",
            " Ggghcch",
            " GgghhhG",
            " GGgggG",
        ])
    return pen


def torch(pen, flame=True):
    pen.r(11, 9, 13, 9, 'G'); pen.p('X', (11, 10))
    if flame:
        pen.p('f', (14, 9)); pen.p('c', (15, 9)); pen.p('y', (14, 8))


def welder(f):
    pen = welder_body(f)
    torch(pen)
    return pen


def forgemaster(f):  # same welder, mask pushed up over a big red beard, a forge hammer
    pen = welder_body(f, mask=False)
    pen.g(4, 0, [
        "  GGGG",
        " Gghhhh",
        "GGggggG",
        " NN",
        " NO",
    ])
    pen.g(7, 5, [" ooO", "ooooO", "oOOO", " OO"])
    pen.p('s', (10, 4)); pen.p('h', (9, 4))
    pen.l([(10, 10), (13, 5)], 'N')
    pen.g(12, 2, ["GGG", "gGGX", "gGGX", " XX"])
    return pen


def strongarm(f):  # same welder in steel plate with pauldrons, flames wreathing its gauntlet
    pen = welder_body(f, shirt='g', shirtD='G', apron='X', apronD='h', leg='G', legD='X')
    pen.r(5, 7, 8, 8, 'l'); pen.p('G', (8, 8))
    pen.p('X', (9, 9), (10, 9))
    pen.g(11, 6, [
        "  r",
        " oyo",
        "Gfwy",
        "Gyo",
        " r",
    ])
    return pen


human("welder", welder)
human("forgemaster", forgemaster)
human("strongarm", strongarm)


# --- mechanic and paths -----------------------------------------------------------------------
def mechanic_body(f, suit='b', suitD='B', hat='y', hatD='Y', hard=True):
    pen = base(f, suit, suitD, None, leg=suit, legD=suitD, boot='N', bootD='h', sleeve=suitD)
    pen.p('y' if suit == 'b' else 'Y', (6, 9), (7, 10))
    if hard:
        paint(pen, 4, 1, [
            "  yyyy",
            " yyyyyY",
            "YYYYYYYYY",
            " N",
        ], {'y': hat, 'Y': hatD})
    return pen


def mechanic(f):
    pen = mechanic_body(f)
    pen.l([(11, 9), (13, 7)], 'G')
    pen.g(12, 4, ["g.g", "ggg", " g"])
    pen.p('l', (12, 4))
    return pen


def technician(f):  # same mechanic, purple hoodie, headset with mic, a glowing tablet
    pen = mechanic_body(f, suit='p', suitD='P', hard=False)
    pen.g(4, 1, [
        "  pppp",
        " ppXXpP",
        "PppXpp",
        " PpX",
        " PPP",
        " PP",
    ])
    pen.p('X', (8, 5)); pen.p('c', (9, 6))
    pen.r(11, 7, 13, 11, 'X'); pen.r(12, 8, 13, 10, 'c'); pen.p('u', (12, 8))
    return pen


def lineman(f):  # same mechanic, orange hard hat, green vest, a heavy coil gun
    pen = mechanic_body(f, suit='e', suitD='E', hat='o', hatD='O')
    pen.r(9, 8, 15, 9, 'X'); pen.r(9, 8, 15, 8, 'x')
    pen.p('c', (11, 8), (13, 8), (15, 8))
    pen.p('y', (6, 8), (6, 10))
    return pen


human("mechanic", mechanic)
human("technician", technician)
human("lineman", lineman)


# --- astronaut and paths ----------------------------------------------------------------------
def astronaut_body(f, visor='c', visorD='C', patch='r', patch2='b', gun=True):
    pen = base(f, 'w', 'l', None, leg='w', legD='l', boot='G', bootD='X', sleeve='l', hand='l')
    pen.g(4, 1, [
        "  wwww",
        " wwwwwwl",
        "lwwwcccl",
        "lwwccCCl",
        "lwwwCCCl",
        " lwwwwl",
    ])
    paint(pen, 8, 3, ["ccc", "cCC", "CCC"], {'c': visor, 'C': visorD})
    pen.p('w', (9, 3))
    pen.p(patch, (6, 8)); pen.p(patch2, (7, 8))
    if gun:
        pen.r(11, 8, 13, 8, 'X'); pen.p('X', (11, 9)); pen.p('c', (14, 8))
    return pen


def astronaut(f):
    return astronaut_body(f)


def lightsmith(f):  # same astronaut, gold visor, violet suit trim, a floating prism
    pen = astronaut_body(f, visor='f', visorD='y', patch='m', patch2='v', gun=False)
    pen.p('v', (5, 11), (6, 11), (7, 11), (8, 11), (9, 11))
    pen.g(12, 4, [" v", "vwv", "vvmv"])
    pen.p('m', (13, 9))
    return pen


def saucer(f):  # same astronaut wearing a jetpack and holding a bigger raygun
    pen = astronaut_body(f, gun=False)
    pen.r(2, 6, 4, 11, 'G'); pen.r(2, 6, 2, 11, 'g')
    pen.p('o', (2, 12), (3, 12)); pen.p('y', (2, 13))
    pen.r(11, 8, 14, 9, 'X'); pen.r(11, 8, 14, 8, 'x'); pen.p('c', (15, 8)); pen.p('G', (11, 10))
    return pen


human("astronaut", astronaut)
human("lightsmith", lightsmith)
human("saucer", saucer)


# --- bombardier and paths ---------------------------------------------------------------------
def bombardier_body(f, coat='n', coatD='N', scarf='r', scarfD='R', cap='N', capL='n', lens='c', rim='y'):
    pen = base(f, coat, coatD, coatD, leg='G', legD='X', boot='N', bootD='h', sleeve=coatD)
    paint(pen, 4, 1, [
        "  nnnN",
        " nnnnnN",
        "NNyccyN",
        " NN",
        " N",
    ], {'n': capL, 'N': cap, 'c': lens, 'y': rim})
    paint(pen, 2, 6, ["   rrrrr", "rrRR"], {'r': scarf, 'R': scarfD})
    return pen


def bombardier(f):
    pen = bombardier_body(f)
    pen.e(11, 9, 14, 12, 'h'); pen.p('x', (12, 10))
    pen.p('Y', (13, 8)); pen.p('f', (14, 7)); pen.p('o', (15, 6))
    return pen


def cadet(f):  # same bombardier in blue with a peaked cap and gold scarf, carries a mortar shell
    pen = bombardier_body(f, coat='b', coatD='B', scarf='y', scarfD='Y')
    pen.g(4, 1, [
        "  BBBB",
        " BbbbbB",
        " BBByBBhh",
        " BB",
        " B",
    ])
    pen.r(11, 9, 12, 13, 'g'); pen.r(12, 9, 12, 13, 'G'); pen.r(11, 8, 12, 8, 'r')
    return pen


def spotter(f):  # same bombardier in a dark coat and hat, a brass spyglass at its eye
    pen = bombardier_body(f, coat='X', coatD='h', scarf='r', scarfD='R')
    pen.clr(8, 9, 11, 9)
    pen.p('X', (7, 9))
    pen.g(3, 0, [
        "   hhhh",
        "   hhhhh",
        " hrrrrrrh",
        "  hh",
        "  h",
    ])
    pen.r(10, 4, 14, 4, 'y'); pen.p('Y', (10, 4), (14, 4)); pen.p('Y', (13, 5))
    pen.p('h', (8, 7), (9, 6)); pen.p('s', (10, 5))
    return pen


human("bombardier", bombardier)
human("cadet", cadet)
human("spotter", spotter)


# --- sage (hero, 16 px) ----------------------------------------------------------------------
def sage(f):
    pen = Pen(16)
    feet = [(5, 7), (9, 10)] if f == 0 else [(3, 5), (10, 12)]
    for x0, x1 in feet:
        pen.r(x0, 14, x1, 14, 'N')
    face(pen)
    pen.poly([(5, 7), (9, 7), (11, 13), (3, 13)], 'p')
    pen.l([(9, 7), (11, 13)], 'P'); pen.l([(3, 13), (11, 13)], 'P')
    pen.l([(4, 9), (4, 12)], 'P')
    pen.g(3, 0, [
        "    p",
        "   ppP",
        "   pypP",
        "  ppppPP",
        "PPPPPPPPP",
    ])
    pen.g(8, 5, [" ww", "www", "ww", "w"])
    pen.p('P', (8, 8), (9, 9)); pen.p('s', (11, 9))
    pen.l([(12, 3), (12, 14)], 'N')
    pen.g(11, 0, ["ccc", "cwc", "ccc"])
    return pen


human("sage", sage)


# --- sapper (24 px) and paths -----------------------------------------------------------------
LEGS24 = {
    0: ["........DDD.LLL.........",
        "........DDD.LLL.........",
        "........DDD.LLL.........",
        "........DDD.LLL.........",
        "........KKKKFFFFF.......",
        "........KKKKFFFFF......."],
    1: [".......DDD...LLL........",
        "......DDD.....LLL.......",
        ".....DDD.......LLL......",
        ".....DDD.......LLL......",
        "...KKKKK.......FFFFF....",
        "...KKKKK.......FFFFF...."],
}


def sapper(f, helm='e', helmD='E', suit='e', suitD='E', belt='n'):
    pen = Pen(24)
    paint(pen, 0, 17, LEGS24[f], {'L': suit, 'D': suitD, 'F': 'N', 'K': 'h'})
    # face in profile
    pen.r(9, 4, 15, 9, 's'); pen.r(9, 9, 10, 9, 'S'); pen.r(16, 6, 16, 7, 's')
    pen.r(14, 5, 14, 6, 'h'); pen.p('S', (13, 8), (12, 8))
    # helmet with a brim and a back flap
    paint(pen, 6, 0, [
        "   HHHHHHh",
        "  HwHHHHHHh",
        " HwHHHHHHHhh",
        "hhhhhhhhhhhhh",
        "  hHH",
        "  hHH",
        "  hHH",
    ], {'H': helm, 'h': helmD})
    # body, back arm, belt
    pen.r(6, 11, 7, 15, suitD)
    pen.r(8, 10, 15, 16, suit); pen.r(14, 11, 15, 16, suitD)
    pen.r(8, 16, 15, 16, belt)
    # front arm reaching forward
    pen.r(10, 11, 12, 13, suitD); pen.r(12, 13, 16, 14, suitD); pen.p('k', (10, 14), (11, 14))
    return pen


def sapper_base(f):
    pen = sapper(f)
    pen.r(17, 13, 18, 14, 's')
    pen.e(17, 12, 22, 17, 'h'); pen.p('x', (18, 13), (19, 13))
    pen.p('Y', (21, 11)); pen.p('f', (22, 10)); pen.p('o', (23, 9))
    return pen


def grenadier(f):  # same sapper, steel helmet and grey-blue kit, grenade belt, a grenade raised high
    pen = sapper(f, helm='g', helmD='G', suit='b', suitD='B', belt='n')
    pen.clr(13, 13, 16, 14)
    pen.r(13, 11, 14, 12, 'B'); pen.r(15, 8, 16, 10, 'B'); pen.r(17, 6, 18, 7, 's')
    pen.e(17, 2, 21, 6, 'E'); pen.p('e', (18, 3)); pen.p('l', (20, 1), (21, 1))
    for x in (9, 11, 13):
        pen.p('E', (x, 16))
    return pen


def demolisher(f):  # same sapper, red helmet and hazard vest, TNT pack on the back, dynamite bundle
    pen = sapper(f, helm='r', helmD='R', suit='o', suitD='O', belt='h')
    pen.r(2, 10, 5, 17, 'r'); pen.r(2, 10, 5, 10, 'R')
    pen.p('R', (3, 11), (3, 13), (3, 15), (3, 17))
    pen.r(2, 14, 5, 14, 'h')
    pen.g(9, 13, ["y.y.y"])
    pen.r(17, 13, 18, 14, 's')
    pen.r(18, 12, 22, 16, 'r')
    pen.p('R', (19, 12), (19, 14), (19, 16), (21, 13), (21, 15))
    pen.r(18, 14, 22, 14, 'h')
    pen.p('Y', (22, 11)); pen.p('f', (23, 10))
    return pen


human("sapper", sapper_base)
human("grenadier", grenadier)
human("demolisher", demolisher)


# --- warden (hero, 24 px) ---------------------------------------------------------------------
def warden(f):  # great helm, gold sigil, red cape, tower shield, greatsword
    pen = Pen(24)
    pen.poly([(7, 8), (11, 8), (8, 20), (2, 21)], 'R')                 # cape streaming behind
    pen.l([(5, 12), (3, 20)], 'r')
    paint(pen, 0, 17, LEGS24[f], {'L': 'g', 'D': 'G', 'F': 'G', 'K': 'X'})
    pen.r(8, 8, 15, 16, 'g'); pen.r(8, 8, 9, 16, 'l'); pen.r(14, 9, 15, 16, 'G')
    pen.r(10, 10, 12, 13, 'y'); pen.r(11, 11, 11, 12, 'Y')            # gold sigil
    pen.r(8, 16, 15, 16, 'Y')
    # great helm in profile: flat top, eye slit at the front, red crest
    pen.r(9, 1, 15, 7, 'g'); pen.r(9, 2, 10, 7, 'l'); pen.r(15, 2, 15, 7, 'G')
    pen.r(16, 3, 16, 6, 'g'); pen.clear((9, 1), (15, 1))
    pen.r(12, 4, 16, 4, 'h'); pen.p('c', (15, 4))
    pen.p('G', (13, 6), (14, 6))
    pen.r(10, 0, 13, 0, 'r'); pen.r(8, 1, 9, 1, 'r'); pen.p('R', (8, 2))
    # greatsword raised forward over the shield
    pen.l([(17, 6), (22, 1)], 'w'); pen.l([(18, 6), (23, 1)], 'l'); pen.p('w', (23, 0))
    pen.l([(15, 6), (18, 9)], 'Y'); pen.p('N', (15, 9), (14, 10))
    # tower shield held in front
    pen.r(16, 9, 20, 21, 'b'); pen.r(16, 9, 16, 21, 'u'); pen.r(20, 9, 20, 21, 'B')
    pen.r(17, 21, 20, 21, 'B')
    pen.r(18, 12, 18, 17, 'y'); pen.r(17, 13, 19, 13, 'y')
    return pen


human("warden", warden)


# --- zombie (the enemy) -----------------------------------------------------------------------
def zombie(f):  # green skin, torn purple clothes, arms reaching forward
    pen = base(f, 'p', 'P', 'x', leg='z', legD='Z', boot='Z', bootD='H', skin='z', skinD='Z', eye='r', reach=False)
    pen.g(4, 1, [
        "  HHH",
        " HHHzH",
        "HHzz",
        " Hz",
    ])
    pen.p('k', (10, 6)); pen.p('Z', (9, 6))
    pen.p('P', (5, 10), (8, 11))
    pen.clr(5, 11, 5, 11)
    # both arms stretched out in front
    pen.r(7, 7, 12, 7, 'P'); pen.r(13, 7, 14, 7, 'z')
    pen.r(8, 9, 11, 9, 'p'); pen.r(12, 9, 13, 9, 'Z')
    pen.p('k', (7, 8), (8, 8), (9, 8), (10, 8), (11, 8))
    return pen


human("basic", zombie)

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

def toad(body='e', shade='E', belly='y'):
    """Side view: squat body, folded back leg, bulging eye on top of the head, wide mouth."""
    pen = Pen(16)
    pen.e(1, 6, 13, 14, shade)
    pen.e(1, 5, 13, 12, body)
    pen.r(9, 7, 14, 11, body); pen.p(body, (15, 9), (15, 10))
    pen.r(6, 12, 13, 12, belly); pen.r(9, 11, 14, 11, belly)
    pen.l([(10, 10), (15, 10)], 'k')
    pen.e(9, 3, 12, 7, body); pen.p('w', (10, 4)); pen.r(11, 4, 11, 5, 'h'); pen.p('w', (10, 5))
    pen.e(1, 8, 7, 13, shade); pen.l([(2, 9), (5, 8)], body)            # thigh
    pen.r(3, 13, 9, 14, shade); pen.p(body, (9, 14))                      # back foot
    pen.r(11, 12, 12, 14, shade); pen.p(body, (13, 14))                   # front leg
    pen.l([(3, 6), (7, 5)], 'z' if body == 'e' else body)
    return pen


add("toad", toad().done())


def hippo():  # the toad at 24 px: a huge armoured bile toad with plated brow and dripping bile
    pen = Pen(24)
    pen.e(1, 8, 20, 21, 'E')
    pen.e(1, 7, 20, 18, 'e')
    pen.r(14, 10, 22, 16, 'e'); pen.r(23, 12, 23, 15, 'e')
    pen.r(9, 18, 21, 18, 'y'); pen.r(13, 16, 22, 17, 'y')
    pen.l([(15, 15), (23, 15)], 'k')
    pen.e(13, 4, 19, 10, 'e'); pen.r(15, 5, 16, 7, 'w'); pen.r(17, 6, 17, 7, 'h')
    pen.r(13, 8, 20, 9, 'G'); pen.r(13, 8, 20, 8, 'g'); pen.p('y', (15, 9), (18, 9))   # plated brow
    pen.r(4, 7, 12, 8, 'G'); pen.r(4, 7, 12, 7, 'g'); pen.p('y', (6, 8), (10, 8))       # back plate
    pen.e(1, 12, 11, 20, 'E'); pen.l([(3, 13), (8, 12)], 'e')
    pen.r(4, 20, 14, 21, 'E'); pen.p('e', (14, 21))
    pen.r(17, 18, 19, 21, 'E'); pen.p('e', (20, 21))
    pen.p('z', (20, 16), (20, 17), (22, 16), (22, 17), (22, 18))                       # bile
    pen.p('Z', (21, 19))
    return pen.done()


def lobster():  # same toad wearing a red shell plate with steel rivets and a steel brow guard
    pen = toad()
    pen.e(2, 4, 9, 9, 'R'); pen.e(2, 4, 9, 8, 'r')
    pen.p('l', (4, 6), (6, 5), (8, 7))
    pen.r(9, 3, 12, 3, 'g'); pen.p('G', (12, 3)); pen.p('l', (9, 3))
    pen.e(1, 8, 7, 13, 'E'); pen.l([(2, 9), (5, 8)], 'e')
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

BAT = [
"......D.........",
".A....DD........",
".AA...DDD.......",
"..ASA.DDDD......",
"..AASADDDD.b.b..",
"...AAASDDDbbbb..",
"...A.AASAbbbebb.",
"....A.AASbbbbbbb",
"......A.Abbbbw..",
"........bbbbb...",
".........k.k....",
]


def bat(wing='C', wingD='B', body='C', eye='w'):
    """Side view, wings raised: the near wing up over the back, the far one behind it, head to the right."""
    return grid(recolor(BAT, {'A': wing, 'S': wingD, 'D': wingD, 'b': body, 'e': eye}))


add("bat", bat().done())


def night_owl():  # same bat, brown wings, a gold eye-visor and bone claws
    pen = bat('n', 'N', 'n', 'h')
    pen.r(11, 6, 14, 6, 'y'); pen.p('h', (12, 6))
    pen.p('w', (9, 10), (11, 10))
    return pen.done()


def crow():  # same bat, slate wings with red edges and a steel helm
    pen = bat('x', 'X', 'x', 'r')
    pen.g(10, 3, [" gg", "lggg", "gggGG"]); pen.clear((11, 4), (13, 4))
    pen.p('r', (1, 1), (2, 2), (6, 0), (7, 1))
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

# --- hauler (airlift transport, 24 px) and paths ---------------------------------------------
def hauler(hull='Z', light='z', dark='E', glass='c', stripe='y', rotor='X', size=0):
    """Twin-rotor transport, nose right: long hull, cockpit glass at the front, cargo ramp at the back."""
    pen = Pen(24)
    top = 9 - size
    pen.r(2, top + 1, 19, 16, dark)
    pen.r(2, top, 19, 15, hull)
    pen.r(3, top, 18, top, light)
    pen.poly([(19, top), (22, top + 3), (22, 15), (19, 15)], hull)                   # nose
    pen.poly([(19, top + 1), (21, top + 3), (21, top + 5), (19, top + 5)], glass)
    pen.p('u', (19, top + 1), (20, top + 2))
    pen.r(0, top + 2, 2, 14, dark); pen.r(0, top + 2, 1, top + 3, light)             # cargo ramp
    for x in (5, 9, 13):
        pen.r(x, top + 3, x + 2, top + 5, glass); pen.p('C', (x + 2, top + 5))         # cabin windows
    pen.r(2, 13, 21, 13, stripe)
    pen.r(4, top - 3, 5, top - 1, dark); pen.r(16, top - 3, 17, top - 1, dark)        # rotor masts
    pen.r(0, top - 4, 10, top - 4, rotor); pen.r(11, top - 4, 23, top - 4, rotor)
    pen.p('g', (4, top - 4), (16, top - 4))
    pen.r(5, 18, 7, 18, 'X'); pen.r(16, 18, 18, 18, 'X'); pen.p('X', (6, 17), (17, 17))  # wheels
    return pen


add("hauler", hauler().done())


def skiff():  # same hauler stripped light: yellow hull, open side door, thin rotors
    pen = hauler(hull='y', light='f', dark='Y', stripe='r', rotor='G')
    pen.r(9, 10, 12, 14, 'h'); pen.p('G', (10, 12))
    return pen.done()


def freighter():  # same hauler, heavy grey hull, armour skirts with hazard stripes, bigger hold
    pen = hauler(hull='x', light='g', dark='X', glass='c', stripe='y', size=2)
    pen.r(2, 14, 21, 16, 'G')
    for x in range(3, 21, 3):
        pen.p('y', (x, 15), (x + 1, 15))
    pen.p('l', (3, 12), (8, 12), (13, 12), (18, 12))
    return pen.done()


add("skiff", skiff())
add("freighter", freighter())


# --- brood nest (24 px) and paths: a woven twig mound on purple creep, eggs on top -------------------
def nest(twig='n', twigD='N', goo='p', gooL='v', egg='T', eggS='q'):
    pen = Pen(24)
    pen.e(0, 16, 23, 23, goo); pen.l([(3, 17), (11, 16)], gooL)                    # creep pool
    pen.p(goo, (0, 22), (23, 22))
    for x in (4, 9, 14, 18):                                                         # stubby legs
        pen.r(x, 18, x + 1, 21, twigD)
    pen.e(1, 8, 22, 20, twigD)
    pen.e(2, 7, 21, 18, twig)
    for y in (10, 13, 16):                                                            # weave
        pen.l([(3, y), (20, y - 1)], twigD)
    pen.l([(6, 8), (9, 18)], twigD); pen.l([(13, 7), (15, 18)], twigD)
    pen.e(4, 3, 9, 9, egg); pen.p(eggS, (7, 7), (5, 5))                               # eggs
    pen.e(9, 1, 14, 8, egg); pen.p(eggS, (12, 3), (10, 6))
    pen.e(14, 3, 19, 9, egg); pen.p(eggS, (17, 5))
    pen.r(17, 11, 18, 12, 'f'); pen.p('h', (18, 12))                                 # an eye peeks out
    pen.p(gooL, (21, 19), (2, 20))
    return pen


add("nest", nest().done())


def creeper_nest():  # same nest swallowed by creep: purple goo up its sides, violet eggs, a dripping tendril
    pen = nest(egg='v', eggS='P')
    pen.e(0, 13, 23, 23, 'p'); pen.l([(2, 15), (12, 14)], 'v')
    for x in (4, 9, 14, 18):
        pen.r(x, 19, x + 1, 21, 'P')
    pen.l([(21, 9), (23, 5)], 'p'); pen.p('v', (23, 4))
    pen.l([(1, 11), (0, 7)], 'p')
    pen.r(17, 11, 18, 12, 'f'); pen.p('h', (18, 12))
    return pen.done()


def stone_nest():  # same nest grown a stone shell: grey plates and rivet-like knobs
    pen = nest(twig='g', twigD='G', egg='w', eggS='l')
    for x in (4, 10, 16):
        pen.p('l', (x, 9), (x + 1, 12))
    pen.l([(2, 15), (21, 14)], 'x')
    pen.r(17, 11, 18, 12, 'f'); pen.p('h', (18, 12))
    return pen.done()


add("creeper_nest", creeper_nest())
add("stone_nest", stone_nest())


# --- nurse bee (16 px flyer) and paths -----------------------------------------------------------
NURSE = [
"................",
"....uu..........",
"...uuuu.uu......",
"...uluuuuuu.....",
"....uuuluu......",
".....uuuu.......",
"....yhyhyhyy.hh.",
"...yyhyhyhyyhhhh",
"..hyyhyhyhyyhhwh",
"...yyhyhyhyyhhhh",
"....yhyhyhy..h..",
"...........r....",
"..........rrr...",
"...........r....",
]


def nurse(stripe='h', fur='y', crown=None):
    pen = grid(recolor(NURSE, {'h': stripe, 'y': fur}))
    pen.p('h', (13, 6), (14, 6), (12, 7), (13, 7), (14, 7), (15, 7), (12, 8), (13, 8), (15, 8),
          (12, 9), (13, 9), (14, 9), (15, 9), (13, 10))
    pen.p('w', (14, 8))
    pen.p('Y', (2, 8))
    return pen


add("nurse", nurse().done())


def bloom_nurse():  # same bee in royal purple stripes with a little gold crown
    pen = nurse(stripe='P')
    pen.p('y', (13, 4), (14, 4), (15, 4), (13, 5), (14, 5), (15, 5)); pen.p('r', (14, 5))
    return pen.done()


def swift_nurse():  # same bee with orange stripes and long swept-back wings
    pen = nurse(stripe='O', fur='o')
    pen.clr(3, 1, 10, 5)
    pen.g(0, 2, ["uuuu", ".uuuuuu", "..uuluuuu", "....uuuuu"])
    return pen.done()


add("bloom_nurse", bloom_nurse())
add("swift_nurse", swift_nurse())


# ============================================================================================
# PLANTS: green stems and leaves, bark browns, one accent per unit, a glowing amber eye,
# and roots for feet. Walking plants take a walk frame like humans (plant(kind, fn)).
# ============================================================================================

ROOTS = {
    0: ["......NnNn......",
        ".....N.n..n.....",
        "....NN..n..nn..."],
    1: [".....NnnN.......",
        "....N..n.N......",
        "...NN..n..NN...."],
}


def roots(pen, f, c='n', d='N', x=0, dy=0):
    paint(pen, x, 12 + dy, ROOTS[f], {'n': c, 'N': d})


def plant(kind, fn):
    SPR[kind] = fn(0).done()
    WALK[kind] = fn(1).done()


def leaf_blade(pen, edge='l', face='z', stem='E'):
    """A long blade-leaf held forward and up, like the guard's sword."""
    pen.p(stem, (10, 8), (11, 8), (11, 7))
    pen.p(edge, (12, 6), (13, 5), (14, 4), (15, 3))
    pen.p(face, (12, 7), (13, 6), (14, 5), (15, 4))
    pen.p('e', (12, 5))


# --- thornblade and paths -------------------------------------------------------------------
def thorn_body(f, body='e', dark='E', light='z', thorn='w'):
    pen = Pen(16)
    roots(pen, f)
    pen.e(5, 2, 10, 7, body)                                     # head
    pen.r(5, 5, 10, 11, body)                                    # stem body
    pen.r(5, 4, 5, 11, dark); pen.r(5, 11, 10, 11, dark)
    pen.r(10, 6, 10, 10, light)
    pen.p(dark, (7, 2), (8, 1)); pen.p(light, (9, 0), (9, 1))    # sprout
    pen.p('f', (9, 4)); pen.p('h', (10, 4))                      # glowing eye
    pen.p(thorn, (4, 4), (4, 7), (4, 10), (6, 1))                # thorns on the back
    pen.p(dark, (7, 6), (8, 9))
    return pen


def thornblade(f):
    pen = thorn_body(f)
    leaf_blade(pen)
    return pen


def ironthorn(f):  # same briar in bark plates with steel rivets, a broad bark shield and a short blade
    pen = thorn_body(f, body='e', dark='E')
    pen.r(4, 3, 9, 4, 'N'); pen.r(4, 3, 9, 3, 'n'); pen.p('g', (6, 3), (8, 3))       # bark cap
    leaf_blade(pen, edge='g', face='l')
    pen.g(8, 6, [" nnn", "nnNNN", "nnqNN", "nqqqN", " nnN", "  N"])                    # bark shield
    pen.p('g', (9, 8), (11, 8))
    return pen


def bloodthorn(f):  # same briar in deep red blossoms, a red-veined blade leaf
    pen = thorn_body(f, thorn='r')
    pen.p('r', (6, 2), (7, 1), (7, 3), (8, 2)); pen.p('R', (7, 2))                      # blossom
    pen.p('r', (6, 8), (7, 9)); pen.p('R', (6, 9))
    leaf_blade(pen, edge='r', face='R')
    pen.p('w', (15, 2))
    return pen


plant("thornblade", thornblade)
plant("ironthorn", ironthorn)
plant("bloodthorn", bloodthorn)


# --- bramble strider and paths: a round bramble bush on roots, a thorn spout forward ----------
def bramble_body(f, leaf='e', leafD='E', berry='p', twig='N', spout=13):
    pen = Pen(16)
    roots(pen, f)
    pen.e(2, 3, 12, 12, leafD)
    pen.e(2, 2, 11, 10, leaf)
    for x, y in ((4, 4), (7, 3), (3, 7), (6, 8), (9, 6)):          # leaf clumps
        pen.p(leafD, (x, y))
    pen.p('z' if leaf == 'e' else 'w', (5, 3), (8, 2))
    pen.p(berry, (4, 9), (7, 6), (3, 5), (10, 9))                   # berries
    pen.l([(10, 7), (spout, 7)], twig); pen.p('w', (spout + 1, 7)) # thorn spout
    pen.p(twig, (11, 6))
    pen.p('f', (9, 4)); pen.p('h', (10, 4))
    return pen


def bramble(f):
    return bramble_body(f)


def swift_bramble(f):  # same bush, lighter spring leaves and orange berries, a short spout
    pen = bramble_body(f, leaf='z', leafD='e', berry='o', spout=12)
    return pen


def longthorn(f):  # same bush, dark leaves and red berries, a long barbed spine to the edge
    pen = bramble_body(f, leafD='Z', berry='R', spout=14)
    pen.p('N', (12, 6)); pen.p('w', (15, 7), (13, 6))
    return pen


plant("bramble", bramble)
plant("swift_bramble", swift_bramble)
plant("longthorn", longthorn)


# --- bulb ward and paths: an onion bulb on short roots with a tulip head ---------------------
def bulb_body(f, bulb='T', bulbD='q', petal='m', petalD='R', leaf='e'):
    pen = Pen(16)
    roots(pen, f, 'q', 'n')
    pen.e(3, 5, 12, 12, bulbD)
    pen.e(3, 5, 11, 11, bulb)
    pen.l([(5, 6), (5, 10)], 'w' if bulb == 'T' else 'l')
    pen.p(bulbD, (7, 4), (8, 3))
    pen.r(8, 2, 8, 4, 'E')                                            # stem
    paint(pen, 6, 0, [" m m", "mmmmm", "Rmmmm"], {'m': petal, 'R': petalD})   # tulip
    pen.p(leaf, (2, 8), (1, 7), (12, 8), (13, 7)); pen.p('E', (1, 8), (13, 8))
    pen.p('f', (9, 7)); pen.p('h', (10, 7))
    return pen


def bulb(f):
    return bulb_body(f)


def sun_bulb(f):  # same bulb with a golden bloom and a ring of sun-rays
    pen = bulb_body(f, petal='y', petalD='Y')
    pen.p('f', (5, 0), (11, 0), (12, 2), (4, 2))
    return pen


def stone_bulb(f):  # same bulb grown a stone skin with plates, a lilac bloom
    pen = bulb_body(f, bulb='g', bulbD='G', petal='v', petalD='P')
    pen.l([(4, 9), (10, 9)], 'G'); pen.p('l', (6, 7), (8, 10))
    return pen


plant("bulb", bulb)
plant("sun_bulb", sun_bulb)
plant("stone_bulb", stone_bulb)


# --- sporecaller and paths: a walking mushroom, spotted cap, spore puff at the front ----------
def spore_body(f, cap='r', capD='R', spot='w', stem='T', stemD='q', puff='v'):
    pen = Pen(16)
    roots(pen, f, stemD, 'n')
    pen.r(5, 6, 10, 11, stem); pen.r(5, 6, 5, 11, stemD); pen.r(5, 11, 10, 11, stemD)
    pen.e(1, 0, 14, 8, capD)
    pen.e(1, 0, 14, 6, cap)
    pen.r(2, 6, 13, 6, capD)
    pen.p(spot, (4, 2), (5, 2), (8, 1), (11, 3), (6, 4), (9, 4), (12, 5))
    pen.p('f', (8, 8)); pen.p('h', (9, 8))
    pen.p(puff, (12, 9), (14, 8), (13, 10), (15, 10))
    return pen


def sporecaller(f):
    return spore_body(f)


def puffcap(f):  # same mushroom with a swollen violet cap and a bigger spore cloud
    pen = spore_body(f, cap='p', capD='P', spot='v', puff='v')
    pen.p('v', (12, 8), (14, 9), (14, 11), (12, 11), (15, 9))
    return pen


def blightcap(f):  # same mushroom gone grey-green, sickly yellow spots, green spores
    pen = spore_body(f, cap='Z', capD='E', spot='y', stem='z', stemD='Z', puff='e')
    return pen


plant("sporecaller", sporecaller)
plant("puffcap", puffcap)
plant("blightcap", blightcap)


# --- ironbark (24 px) and paths: a walking oak, canopy on top, a hollow-log cannon ----------------
def ironbark_body(f, bark='n', barkD='N', crown='E', crownD='Z', log='N', logL='n', eye='f'):
    pen = Pen(24)
    if f == 0:
        pen.poly([(5, 17), (9, 17), (8, 22), (3, 22)], barkD); pen.poly([(12, 17), (16, 17), (19, 22), (13, 22)], barkD)
    else:
        pen.poly([(6, 17), (10, 17), (7, 22), (2, 22)], barkD); pen.poly([(11, 17), (15, 17), (20, 22), (15, 22)], barkD)
    pen.r(4, 7, 16, 18, barkD)
    pen.r(4, 7, 15, 17, bark)
    for x in (6, 9, 12):
        pen.l([(x, 9), (x, 16)], barkD)                                       # bark grooves
    pen.r(4, 12, 15, 12, 'g'); pen.p('l', (5, 12), (10, 12))                  # iron band
    for top, w in ((0, 3), (3, 6), (6, 9)):                                    # pine crown in tiers
        pen.poly([(9 - w, top + 4), (9, top), (10, top), (10 + w, top + 4)], crownD)
        pen.poly([(9 - w + 1, top + 3), (9, top), (10, top), (10 + w - 1, top + 3)], crown)
        pen.p('z', (9, top + 1))
    pen.r(13, 10, 14, 11, eye); pen.p('h', (15, 10))                          # eye under the brow
    pen.r(12, 9, 16, 9, barkD)
    pen.r(14, 13, 21, 16, log); pen.r(14, 13, 21, 13, logL)                   # hollow-log cannon
    pen.r(22, 13, 23, 16, log); pen.r(22, 14, 23, 15, 'h')
    return pen


def ironbark(f):
    return ironbark_body(f)


def splinterbark(f):  # same oak, a long pale splinter for a barrel, sharpened to a point
    pen = ironbark_body(f)
    pen.clr(14, 13, 23, 16)
    pen.r(14, 13, 20, 16, 'N')
    pen.poly([(17, 14), (23, 14), (23, 15), (17, 15)], 'q')
    pen.p('w', (23, 14), (22, 14))
    return pen


def burlbark(f):  # same oak covered in round knotted burls, a fat log mouth
    pen = ironbark_body(f, crown='e', eye='o')
    for x, y in ((5, 11), (10, 14), (7, 15)):
        pen.e(x, y, x + 2, y + 2, 'Y'); pen.p('n', (x + 1, y + 1))
    pen.r(15, 12, 23, 17, 'N'); pen.r(15, 12, 23, 12, 'Y'); pen.r(21, 13, 23, 16, 'h'); pen.p('N', (23, 13), (23, 16))
    return pen


plant("ironbark", ironbark)
plant("splinterbark", splinterbark)
plant("burlbark", burlbark)


# --- heartwood (24 px, rooted) and paths: a tree on spread roots with an amber rune in the trunk ------
def heartwood(crown='e', crownD='E', bark='n', barkD='N', rune='f', bloom=None):
    pen = Pen(24)
    pen.poly([(4, 23), (8, 17), (16, 17), (21, 23)], barkD)                      # root spread
    pen.l([(1, 23), (7, 19)], barkD); pen.l([(23, 23), (17, 19)], barkD)
    pen.r(8, 10, 15, 20, barkD)
    pen.r(8, 10, 14, 19, bark)
    pen.l([(10, 12), (10, 18)], barkD)
    pen.e(0, 0, 23, 13, crownD)
    pen.e(0, 0, 22, 11, crown)
    for x, y in ((4, 3), (9, 2), (15, 3), (18, 6), (6, 7), (12, 6)):
        pen.p(crownD, (x, y)); pen.p(crownD, (x + 1, y))
    pen.p('z', (6, 1), (12, 1), (3, 5))
    pen.p(rune, (12, 14), (12, 15), (11, 15), (13, 15), (12, 16))                 # glowing rune
    pen.r(13, 11, 14, 11, 'h'); pen.p(rune, (14, 11))                              # eye in the bark
    if bloom:
        for x, y in ((3, 4), (8, 1), (14, 2), (19, 5), (10, 8), (5, 9), (17, 9)):
            pen.p(bloom, (x, y), (x + 1, y)); pen.p('w', (x, y))
    return pen


add("heartwood", heartwood().done())


def deeproot():  # same tree grown old: grey gnarled bark with thorns, a darker crown
    pen = heartwood(crown='E', crownD='Z', bark='x', barkD='X')
    pen.p('w', (7, 12), (16, 15), (7, 17), (3, 21), (20, 21))
    pen.p('e', (6, 1), (12, 1), (3, 5))
    return pen.done()


def bloomwood():  # same tree in pink blossom
    return heartwood(bloom='m').done()


add("deeproot", deeproot())
add("bloomwood", bloomwood())


# --- plant heroes ----------------------------------------------------------------------------
def nightshade():  # hero 24 px: a wilted dark rose knight, drooping petals, a long violet thorn blade
    pen = Pen(24)
    pen.poly([(7, 17), (10, 17), (9, 22), (5, 22)], 'N'); pen.poly([(11, 17), (14, 17), (17, 22), (12, 22)], 'N')
    pen.r(7, 9, 13, 18, 'Z'); pen.r(7, 9, 7, 18, 'E'); pen.r(13, 10, 13, 17, 'e')
    pen.p('E', (10, 12), (9, 15))
    pen.e(5, 1, 15, 10, 'P')                                                     # rose head
    pen.e(6, 1, 14, 8, 'p')
    pen.l([(7, 3), (11, 2)], 'v'); pen.l([(8, 6), (12, 5)], 'P')
    pen.p('p', (6, 0), (9, 0), (12, 0)); pen.clear((7, 1), (11, 1))               # petal tips
    pen.p('P', (9, 4), (10, 4), (10, 3))                                          # inner swirl
    pen.poly([(4, 6), (6, 5), (6, 10), (4, 9)], 'P')                             # drooping petal
    pen.r(12, 6, 13, 6, 'f'); pen.p('h', (14, 6))
    pen.l([(4, 11), (6, 12)], 'e'); pen.p('E', (3, 11))                          # leaf cape
    pen.l([(13, 13), (16, 12)], 'Z')
    pen.l([(16, 12), (23, 1)], 'v'); pen.l([(17, 12), (23, 2)], 'p')             # thorn blade
    pen.p('w', (23, 0)); pen.p('N', (15, 13), (16, 13))
    return pen.done()


add("nightshade", nightshade())


def pollen_mother():  # hero flyer 24 px: a sunflower head facing right, leaf wings raised, seed drones
    pen = Pen(24)
    pen.poly([(9, 12), (2, 2), (8, 4), (12, 10)], 'E')                          # far leaf wing
    pen.poly([(6, 14), (1, 19), (8, 17)], 'E')                                  # stem tail
    pen.l([(5, 16), (10, 14)], 'Z')
    pen.e(7, 6, 23, 20, 'Y')                                                     # petals
    pen.e(8, 6, 22, 18, 'y')
    for x, y in ((8, 9), (11, 6), (17, 6), (21, 10), (21, 15), (9, 15), (14, 18), (19, 18)):
        pen.p('f', (x, y))
    pen.e(11, 9, 20, 16, 'N')                                                    # seed face
    pen.e(12, 9, 19, 15, 'n')
    for x, y in ((13, 11), (15, 13), (17, 11), (14, 14), (16, 10)):
        pen.p('N', (x, y))
    pen.r(17, 12, 18, 12, 'h'); pen.p('f', (18, 11))
    pen.poly([(8, 12), (10, 1), (15, 3), (12, 11)], 'e')                         # near leaf wing
    pen.l([(10, 11), (12, 3)], 'E'); pen.p('z', (12, 2), (11, 4))
    for x, y in ((2, 8), (4, 11), (1, 13)):                                     # seed drones
        pen.p('q', (x, y)); pen.p('N', (x + 1, y))
    return pen.done()


add("pollen_mother", pollen_mother())


def elder_bloom():  # great champion 32 px: a huge many-petalled bloom on a thick stem, leaf arms, root feet
    pen = Pen(32)
    pen.poly([(9, 25), (13, 25), (11, 31), (5, 31)], 'N'); pen.poly([(16, 25), (20, 25), (24, 31), (17, 31)], 'N')
    pen.r(10, 15, 19, 26, 'E'); pen.r(11, 15, 18, 25, 'e'); pen.r(18, 16, 18, 24, 'z')
    pen.l([(13, 17), (13, 24)], 'E')
    pen.poly([(10, 18), (2, 14), (4, 20), (10, 21)], 'E')                       # back leaf arm
    pen.poly([(18, 19), (27, 17), (30, 22), (19, 22)], 'e'); pen.l([(19, 20), (29, 19)], 'E')   # front leaf arm
    pen.e(3, 0, 29, 17, 'R')                                                     # outer petals
    pen.e(4, 0, 28, 15, 'm')
    for a in range(10):
        x = 16 + round(math.cos(a * 0.628) * 11); y = 8 + round(math.sin(a * 0.628) * 6)
        pen.p('R', (x, y))
    pen.e(8, 2, 24, 13, 'v')                                                     # inner petals
    pen.e(9, 2, 23, 11, 'w')
    pen.e(12, 4, 22, 11, 'm')
    pen.e(15, 5, 22, 10, 'y')                                                    # glowing core
    pen.e(17, 6, 21, 9, 'f')
    pen.r(19, 7, 20, 7, 'h')
    pen.p('f', (2, 3), (29, 1), (30, 12), (1, 12))                              # pollen sparks
    return pen.done()


add("elder_bloom", elder_bloom())

# ============================================================================================
# BUGS (enemies: green skin, purple clothes or purple shells, so they never read as allies)
# ============================================================================================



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
# Output
# ============================================================================================


def tier(r):
    return 16 if r <= 0.55 else 24 if r <= 0.8 else 32 if r <= 1.1 else 48


def kinds_from_packs():
    groups = []
    for pack in ("humans", "beasts", "plants"):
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


ICON_FILES = {"plinth", "shrine", "high", "sandbag", "tar"}


def main():
    for f in os.listdir(OUT):
        # icons.py owns icon_*, _icons* and the room feature PNGs; poses.py owns *_atk* and _poses
        if (f.endswith(".png") and not f.startswith(("artifact_", "icon_", "_icons", "_poses")) and f[:-4] not in ICON_FILES
                and "_atk" not in f):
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


if __name__ == "__main__":
    main()
