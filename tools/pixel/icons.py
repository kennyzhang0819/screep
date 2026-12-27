"""Draws the squad HUD icons into art/pixel/: icon_<name>.png (commands, abilities, coin, chip)
and <feature>.png (room features), plus a contact sheet art/pixel/_icons.png.

Run: python -I tools/pixel/icons.py
Uses the roster's palette and 1-px ink outline (tools/pixel/roster.py).
"""
import math, os, sys
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import roster
from roster import Pen, grid, col, OUT

ICONS = {}


def icon(name):
    def wrap(f):
        ICONS[name] = f
        return f
    return wrap


def ascii16(rows, n=16):
    return grid(rows, n).done()


def disc(pen, cx, cy, r, c, inside=None):
    for y in range(pen.n):
        for x in range(pen.n):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r * r and (inside is None or inside(x, y)):
                pen.p(c, (x, y))


def line(pen, a, b, c):
    (x0, y0), (x1, y1) = a, b
    n = max(abs(x1 - x0), abs(y1 - y0))
    for i in range(n + 1):
        t = i / n if n else 0
        pen.p(c, (round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t)))


# Commands ------------------------------------------------------------------

@icon("icon_move")
def move():  # a leather boot, toe forward
    return ascii16([
        "................",
        "....NNNNN.......",
        "....nnnnN.......",
        "....nqnnN.......",
        "....nnnnN.......",
        "....nqnnN.......",
        "....nnnnN.......",
        "....nqnnnn......",
        "....nnnnnnnnn...",
        "...nnnnnnnnnnn..",
        "...qnnnnnnnnnnn.",
        "...nnnnnnnnnnnn.",
        "...NNNNNNNNNNNN.",
        "...XXXXXXXXXXXX.",
    ])


@icon("icon_stop")
def stop():  # a red stop plate with a white bar
    return ascii16([
        "................",
        ".....rrrrrr.....",
        "....rrrrrrrr....",
        "...rrrrrrrrrr...",
        "..rrrrrrrrrrrr..",
        "..rrrrrrrrrrrr..",
        "..rrrrrrrrrrrr..",
        "..rwwwwwwwwwwr..",
        "..rwwwwwwwwwwr..",
        "..rrrrrrrrrrrr..",
        "..rrrrrrrrrrrr..",
        "..RrrrrrrrrrrR..",
        "...RrrrrrrrrR...",
        "....RRRRRRRR....",
        ".....RRRRRR.....",
    ])


@icon("icon_hold")
def hold():  # a steel heater shield with a blue cross
    return ascii16([
        "................",
        "..llllllllllll..",
        "..lggggbbggggG..",
        "..lggggbbggggG..",
        "..lggggbbggggG..",
        "..lbbbbbbbbbbG..",
        "..lbbbbbbbbbbG..",
        "..lggggbbggggG..",
        "..lggggbbggggG..",
        "...lgggbbgggG...",
        "...lgggbbgggG...",
        "....lggbbggG....",
        ".....lgbbgG.....",
        "......GbbG......",
        ".......GG.......",
    ])


@icon("icon_attack")
def attack():  # a sword, point up and right
    return ascii16([
        "................",
        "..............w.",
        ".............wl.",
        "............wl..",
        "...........wl...",
        "..........wl....",
        ".........wl.....",
        "........wl......",
        "...Y...wl.......",
        "...YY.wl........",
        "....YY..........",
        "....NYY.........",
        "...N..YY........",
        "..Y.............",
    ])


# Abilities -----------------------------------------------------------------

@icon("icon_volley")
def volley():  # three arrows raining down
    pen = Pen(16)
    for cx, y in ((3, 1), (8, 4), (12, 2)):
        pen.p('r', (cx - 1, y), (cx + 1, y), (cx - 1, y + 1), (cx + 1, y + 1))
        for k in range(y, y + 6):
            pen.p('n', (cx, k))
        pen.p('g', (cx - 1, y + 6), (cx, y + 6), (cx + 1, y + 6))
        pen.p('l', (cx, y + 7))
    return pen.done()


@icon("icon_charge")
def charge():  # a round bomb with a lit fuse
    pen = Pen(16)
    disc(pen, 7, 9, 5.2, 'G')
    disc(pen, 7, 9, 5.2, 'X', lambda x, y: x + y >= 19)
    pen.p('l', (5, 6), (4, 7), (5, 7), (4, 8))
    pen.r(8, 3, 9, 4, 'x')
    pen.p('n', (10, 3), (10, 2), (11, 2))
    pen.p('f', (12, 1))
    pen.p('o', (13, 1), (12, 2), (11, 1), (13, 2))
    pen.p('y', (12, 0))
    pen.clear((12, 0))
    return pen.done()


@icon("icon_stim")
def stim():  # a red syringe
    return ascii16([
        "................",
        "...........gg...",
        "..........gll...",
        "...........gg...",
        "........lg.g....",
        ".......lrrg.....",
        "......lrrrg.....",
        ".....lrrrg......",
        "....lrmrg.......",
        "....lrrg........",
        ".....lg.........",
        "....g...........",
        "...g............",
        "..g.............",
    ])


@icon("icon_storm")
def storm():  # a spore cloud raining
    return ascii16([
        "................",
        "......yyyy......",
        "....yyyyyyyy....",
        "..yyyyyoyyyyyy..",
        ".yyyoyyyyyyoyyy.",
        ".yyyyyyoyyyyyyy.",
        "..oyyyyyyyyoyo..",
        "................",
        "...f...f...f....",
        "...f..ff..ff....",
        "..f...f...f.....",
        "................",
        ".....f...f......",
        "....ff..ff......",
        "....f...f.......",
    ])


@icon("icon_dominate")
def dominate_():  # an eye in a ring of mind-light
    return ascii16([
        "................",
        "......pppp......",
        "....pp....pp....",
        "...p........p...",
        "..p...vwwv...p..",
        "..p..vwXXwv..p..",
        ".p..vwwXXwwv..p.",
        "..p..vwXXwv..p..",
        "..p...vwwv...p..",
        "...p........p...",
        "....pp....pp....",
        "......pppp......",
        ".......vv.......",
        "......v..v......",
    ])


@icon("icon_fear")
def fear_():  # a shrieking beak and its sound
    return ascii16([
        "................",
        "....oooo........",
        "..ooooooo.....r.",
        ".oooXoooo...r..r",
        ".oooXooooyy.r..r",
        ".ooooooyyy..r..r",
        ".oooooXXXX..r..r",
        ".ooooooyyy..r..r",
        ".oooooooo.yyr..r",
        "..ooooooo...r..r",
        "....oooo......r.",
        "................",
    ])


@icon("icon_dig")
def dig_():  # a hole and the shovel hand that made it
    return ascii16([
        "................",
        "....nnnnnn......",
        "..nnnqqqqnnn....",
        ".nnXXXXXXXXnn...",
        ".nXXXXXXXXXXn...",
        ".nXXXXXXXXXXn...",
        "............ll..",
        "...........lgg..",
        "..........lgg...",
        ".........ngg....",
        "........nn......",
        ".......nn.......",
        "......nn........",
    ])


@icon("icon_copy")
def copy_():  # one figure and its twin
    return ascii16([
        "................",
        "...ff...........",
        "..ffff..........",
        "...ff....bb.....",
        "..ffff..bbbb....",
        ".ffffff..bb.....",
        ".f.ff.f.bbbb....",
        "...ff..bbbbbb...",
        "..f..f.b.bb.b...",
        "..f..f...bb.....",
        "........b..b....",
        "........b..b....",
    ])


@icon("icon_shield")
def shield_():  # someone safe in a bubble of light
    return ascii16([
        "................",
        "......bbbb......",
        "....bb....bb....",
        "...b........b...",
        "..b....yy....b..",
        "..b...yyyy...b..",
        ".b.....yy.....b.",
        ".b....yyyy....b.",
        ".b...yyyyyy...b.",
        "..b...yyyy...b..",
        "..b...y..y...b..",
        "...b........b...",
        "....bb....bb....",
        "......bbbb......",
    ])


@icon("icon_mend")
def mend():  # a red heart with a white plus
    return ascii16([
        "................",
        "................",
        "...rrr....rrr...",
        "..rrrrr..rrrrr..",
        "..rmrrrrrrrrrr..",
        "..rmrrrwwrrrrr..",
        "..rrrrrwwrrrrr..",
        "..rrrwwwwwwrrr..",
        "..rrrwwwwwwrrr..",
        "...rrrrwwrrrr...",
        "....rrrwwrrr....",
        ".....rrrrrr.....",
        "......RrrR......",
        ".......RR.......",
    ])


@icon("icon_frost")
def frost():  # a snowflake
    return ascii16([
        "................",
        ".......cc.......",
        ".....c.cc.c.....",
        "..cc..cuuc..cc..",
        "..cuc..uu..cuc..",
        "...cuc.uu.cuc...",
        "..c..cuuuuc..c..",
        ".ccuuuuwwuuuucc.",
        ".ccuuuuwwuuuucc.",
        "..c..cuuuuc..c..",
        "...cuc.uu.cuc...",
        "..cuc..uu..cuc..",
        "..cc..cuuc..cc..",
        ".....c.cc.c.....",
        ".......cc.......",
        "................",
    ])


@icon("icon_quake")
def quake():  # cracked earth with rocks thrown up
    return ascii16([
        "................",
        "...x........x...",
        "..xX.......xX...",
        "................",
        "......x.........",
        ".....xX...x.....",
        "..........X.....",
        ".qqqqqq..qqqqqq.",
        ".nnnnnnoonnnnnn.",
        ".nnnnnnnonnnnnn.",
        ".nnnnnnoynnnnnn.",
        ".NnnnnnonnnnnnN.",
        ".NNNNNNNooNNNNN.",
        ".NNNNNNNNoNNNNN.",
    ])


@icon("icon_build")
def build():  # a builder's hammer
    return ascii16([
        "................",
        "................",
        "..lllllllllll...",
        "..gggggggggggG..",
        "..gggggggggggG..",
        "..GGGGGGGGGGGG..",
        "......qn........",
        "......qn........",
        "......qn........",
        "......qn........",
        "......qn........",
        "......qn........",
        "......NN........",
        "......NN........",
    ])


@icon("icon_rampart")
def rampart():  # a stone wall with merlons
    pen = Pen(16)
    for x0, x1 in ((1, 3), (6, 9), (12, 14)):
        pen.r(x0, 1, x1, 3, 'g')
        pen.r(x0, 1, x1, 1, 'l')
    pen.r(1, 4, 14, 13, 'G')
    for row in range(3):
        y = 4 + row * 3 + (1 if row else 0)
        off = 0 if row % 2 == 0 else 2
        x = 1 - off
        while x <= 14:
            a, b = max(1, x), min(14, x + 3)
            if a <= b:
                pen.r(a, y, b, y + 1, 'g')
                pen.r(a, y, b, y, 'l')
            x += 5
    pen.r(1, 13, 14, 13, 'X')
    return pen.done()


@icon("icon_nova")
def nova():  # a burst of starlight
    return ascii16([
        "................",
        ".......pp.......",
        ".......pp.......",
        "..p....vv....p..",
        "...p...vv...p...",
        "....p.vwwv.p....",
        ".....vwwwwv.....",
        ".ppvvwwwwwwvvpp.",
        ".ppvvwwwwwwvvpp.",
        ".....vwwwwv.....",
        "....p.vwwv.p....",
        "...p...vv...p...",
        "..p....vv....p..",
        ".......pp.......",
        ".......pp.......",
    ])


@icon("icon_meteor")
def meteor():  # a burning rock with its trail
    pen = Pen(16)
    for i in range(7):
        x, y = 8 + i, 7 - i
        w = 2 if i < 3 else 1
        for k in range(-w, w + 1):
            pen.p('O' if abs(k) == w else 'o', (x + k, y + k) if False else (x, y + k))
    for i in range(5):
        pen.p('y', (8 + i, 7 - i))
    disc(pen, 5, 10, 3.7, 'o')
    disc(pen, 5, 10, 2.6, 'y')
    disc(pen, 5, 10, 1.4, 'f')
    pen.p('N', (3, 12), (4, 13), (2, 11))
    return pen.done()


@icon("icon_barrage")
def barrage():  # a rocket climbing up and right
    pen = Pen(16)
    for i in range(7):
        x, y = 4 + i, 11 - i
        pen.p('l', (x, y))
        pen.p('g', (x + 1, y))
        pen.p('G', (x + 1, y + 1))
    pen.p('r', (11, 4), (12, 3), (12, 4), (11, 3), (13, 2))
    pen.p('r', (3, 10), (2, 10), (5, 13), (5, 14))
    pen.p('R', (4, 10), (5, 12))
    pen.p('o', (3, 12), (2, 13), (3, 13))
    pen.p('y', (2, 12), (1, 14))
    return pen.done()


@icon("icon_siege")
def siege():  # a target
    pen = Pen(16)
    disc(pen, 7.5, 7.5, 6.6, 'r')
    disc(pen, 7.5, 7.5, 5.3, 'w')
    disc(pen, 7.5, 7.5, 3.9, 'r')
    disc(pen, 7.5, 7.5, 2.6, 'w')
    disc(pen, 7.5, 7.5, 1.3, 'r')
    disc(pen, 7.5, 7.5, 6.6, 'R', lambda x, y: x + y >= 20 and (x - 7.5) ** 2 + (y - 7.5) ** 2 > 5.3 ** 2)
    return pen.done()


@icon("icon_burrow")
def burrow():  # a dark hole in a mound of dirt
    return ascii16([
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "......qqqq......",
        "....qqnnnnqq....",
        "...qnnhhhhnnq...",
        "..qnnhhhhhhnnq..",
        "..nnhhhhhhhhnn..",
        ".nnnnhhhhhhnnnn.",
        ".NnnnnnnnnnnnnN.",
        "..NNNNNNNNNNNN..",
    ])


@icon("icon_unload")
def unload():  # a gold arrow dropping a crate onto the ground
    return ascii16([
        "......yyyy......",
        "......yyyy......",
        "......yyyy......",
        "...yyyyyyyyyy...",
        "....yyyyyyyy....",
        ".....yyyyyy.....",
        "......yyyy......",
        ".......yy.......",
        "....nnnnnnnn....",
        "....nqqqqqqn....",
        "....nqNqqNqn....",
        "....nqqNNqqn....",
        "....nqNqqNqn....",
        "....nnnnnnnn....",
        "..XXXXXXXXXXXX..",
    ])


@icon("icon_tunnel")
def tunnel():  # a cut through the ground: two holes joined by a burrow below
    return ascii16([
        "................",
        "................",
        "................",
        "................",
        ".vvv........vvv.",
        "pphhpppppppphhpp",
        "Pnhhnnnnnnnnhhnn",
        "nnhhnnqnnnnnhhnn",
        "nnhhnnnnnqnnhhnn",
        "nnhhhhhhhhhhhhnn",
        "nnnhhhhhhhhhhnnn",
        "nqnnnnnnnnnnnnqn",
        "NnnnnqnnnnnnnnnN",
        ".NNNNNNNNNNNNNN.",
    ])


@icon("icon_hop")
def hop():  # a winged seed flying up and right along its arc
    pen = Pen(16)
    for x in range(1, 10):
        y = round(14 - 0.13 * (x - 1) * (19 - x))
        pen.p('z', (x, y))
    pen.g(8, 1, [
        "  ll l",
        " lwwll",
        "lwwwl",
        " qnn",
        "qnnN",
        "nnN",
    ])
    return pen.done()


@icon("icon_brace")
def brace():  # a round wooden shield with a gold boss
    pen = Pen(16)
    disc(pen, 7.5, 7.5, 6.6, 'g')
    disc(pen, 7.5, 7.5, 5.4, 'n')
    for y in range(16):
        for x in (5, 10):
            if (x - 7.5) ** 2 + (y - 7.5) ** 2 <= 5.4 ** 2:
                pen.p('N', (x, y))
    disc(pen, 7.5, 7.5, 2.2, 'Y')
    disc(pen, 7.5, 7.5, 1.6, 'y')
    pen.p('f', (7, 7))
    pen.p('l', (4, 2), (3, 3), (2, 4))
    return pen.done()


@icon("icon_napalm")
def napalm():  # a tall flame
    return ascii16([
        "................",
        "........o.......",
        ".......oo.......",
        "......ooo...o...",
        ".....oooo..oo...",
        "....ooyoo.ooo...",
        "...oooyyoooyo...",
        "...ooyyyooyyo...",
        "..ooyyyyyyyyoo..",
        "..ooyyffyyyyoo..",
        "..oyyfffffyyyo..",
        "..oyyffwwffyyo..",
        "..ooyfffffyyoo..",
        "...ooyyyyyyoo...",
        "....OOooooOO....",
    ])


# Currencies (10 px, drawn inline with text) -------------------------------

@icon("icon_coin")
def coin():
    pen = Pen(10)
    disc(pen, 4.5, 4.5, 4.1, 'Y')
    disc(pen, 4.5, 4.5, 3.0, 'y')
    pen.p('f', (3, 2), (2, 3), (2, 4), (4, 2))
    pen.p('Y', (5, 3), (5, 4), (5, 5), (5, 6))
    return pen.done()


@icon("icon_chip")
def chip():  # a cut amber gem
    return grid([
        "..........",
        "..ffyyyo..",
        ".fyyyyyoO.",
        ".YYYYYYYY.",
        ".oyyyyoOO.",
        "..oyyoOO..",
        "...ooOO...",
        "....OO....",
    ], 10).done()


# Room features (also drawn on the board where the board uses them) --------

@icon("plinth")
def plinth():
    return ascii16([
        "................",
        "...llllllllll...",
        "...YYYYYYYYYY...",
        "...ggggggggggG..",
        ".....lgggggG....",
        ".....lgggggG....",
        ".....lgggggG....",
        ".....lgggggG....",
        ".....lgggggG....",
        ".....lgggggG....",
        "...llllllllll...",
        "...ggggggggggG..",
        "..llllllllllllG.",
        "..GGGGGGGGGGGGG.",
    ])


@icon("shrine")
def shrine():
    return ascii16([
        "................",
        "................",
        "......rrrr......",
        "....rrrrrrrr....",
        "..rrrrrrrrrrrr..",
        "..RRRRRRRRRRRR..",
        "...gggggggggG...",
        "...gezzzzzegG...",
        "...gzzwwzzzgG...",
        "...gzzzzzzzgG...",
        "...geeeeeeegG...",
        "...gggggggggG...",
        "..llllllllllll..",
        "..gggggggggggG..",
        "..GGGGGGGGGGGG..",
    ])


@icon("high")
def high():  # a grassy rise
    pen = Pen(16)
    tops = {}
    for x in range(1, 15):
        top = round(3 + abs(x - 7.5) ** 1.35 * 0.55)
        tops[x] = top
        for y in range(top, 14):
            pen.p('n' if x < 9 else 'N', (x, y))
        pen.p('z' if x < 8 else 'e', (x, top))
        pen.p('e' if x < 8 else 'E', (x, top + 1))
    pen.p('q', (5, 9), (6, 9), (10, 11), (4, 12))
    return pen.done()


@icon("sandbag")
def sandbag():  # bags stacked three, then two
    pen = Pen(16)

    def bag(x, y):
        pen.r(x + 1, y, x + 3, y, 'T')
        pen.r(x, y + 1, x + 4, y + 2, 'T')
        pen.r(x + 1, y + 3, x + 3, y + 3, 'q')
        pen.p('q', (x, y + 2), (x + 4, y + 2))
        pen.p('n', (x + 2, y + 1))
    for x in (1, 6, 11):
        bag(x - 1 if x == 11 else x, 9)
    for x in (3, 8):
        bag(x, 5)
    bag(5, 1)
    return pen.done()


@icon("tar")
def tar():  # a black pool with bubbles
    pen = Pen(16)
    for y in range(16):
        for x in range(16):
            if ((x - 7.5) / 6.6) ** 2 + ((y - 10.5) / 3.6) ** 2 <= 1:
                pen.p('X', (x, y))
    for y in range(16):
        for x in range(16):
            if ((x - 8) / 4.5) ** 2 + ((y - 11) / 2.2) ** 2 <= 1:
                pen.p('h', (x, y))
    pen.p('x', (4, 9), (5, 9), (6, 8))
    pen.p('x', (10, 4), (11, 4), (10, 5), (11, 5))
    pen.p('l', (10, 4))
    pen.p('x', (5, 5))
    pen.p('x', (12, 8), (11, 8))
    return pen.done()


def sheet():
    K = 6
    items = list(ICONS.items())
    try:
        font = ImageFont.truetype("C:/Windows/Fonts/bahnschrift.ttf", 13)
    except OSError:
        font = ImageFont.load_default()
    cols = 7
    cw, ch = 16 * K + 40, 16 * K + 34
    rows = (len(items) + cols - 1) // cols
    out = []
    for bg, name in (((244, 244, 246), "_icons.png"), ((30, 30, 38), "_icons_dark.png")):
        im = Image.new("RGB", (cols * cw + 20, rows * ch + 20), bg)
        d = ImageDraw.Draw(im)
        for i, (k, f) in enumerate(items):
            spr = BUILT[k]
            b = spr.resize((spr.size[0] * K, spr.size[1] * K), Image.NEAREST)
            x = 20 + (i % cols) * cw
            y = 20 + (i // cols) * ch
            im.paste(b, (x, y + 16 * K - b.size[1]), b)
            d.text((x, y + 16 * K + 6), k.replace("icon_", ""), fill=(120, 116, 130), font=font)
        im.save(os.path.join(OUT, name))
        out.append(name)
    return out


BUILT = {}


def main():
    for k, f in ICONS.items():
        im = f()
        BUILT[k] = im
        im.save(os.path.join(OUT, k + ".png"))
    print(len(BUILT), "icons;", ", ".join(sheet()))


if __name__ == "__main__":
    main()
