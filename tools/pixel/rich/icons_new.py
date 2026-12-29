"""Icons and effect sheets for the abilities and modes in docs/units/kits.md. Icons are 16 px and fill their
canvas, as in icons.py; view/kits.gd draws the effect sheets."""
import math
import fx
from core import PACK, RAMPS, rnd
from icons import icon

RAMPS["coral"] = ["#4c1024", "#982846", "#dc5058", "#ff8c68", "#ffc890", "#fff4d0"] # the sporecap's


# --- icons -----------------------------------------------------------------------------------------
def cloak(f):  # a hood with lit eyes, one side of it breaking up into nothing
    f.g(1, 1, [
        ".....mnn......",
        "....mnnnn.....",
        "...lmnnnnn.n..",
        "..lmnmmmnnn...",
        "..lm####mn.n..",
        ".llm######m.n.",
        ".lm#dd##dd.n..",
        ".lm##ee#.e#.m.",
        "llmm####.#m...",
        "lmmmm##mm.n.n.",
        "lmnmmmmnn.m...",
        "lmnnmmnn.n..m.",
        "lmmnmmnnm.m...",
        "lllmmlmmll..l.",
    ], "steel", "cyan", "gold", "dusk")


def yamato(f):  # one huge muzzle and the sun it is about to let go
    f.g(1, 1, [
        "..........d..e",
        "......c..cddd.",
        "........cdeeed",
        ".......cdeWWed",
        "...45.bcdeWWed",
        "..3445.cdeeed.",
        ".233445.cddd.c",
        "h22334455cc...",
        "ghh2233445..c.",
        "1ghh223344....",
        "121ghh2233....",
        ".121ghh22.....",
        "..121gh1......",
        "...111........",
    ], "steel", "ember", "gold")


def nuke(f):  # a cloud with a stalk of fire
    f.g(1, 1, [
        "....nnooo.....",
        "..mnnoooonn...",
        ".mnneeeddnnnm.",
        "mnedddccddcnnm",
        "mndccbbbbcdcnm",
        "lmncbb##bbcnml",
        ".llmmcddcmmll.",
        "...l.cedc.l...",
        "..kk.cedc.kk..",
        ".....deed.....",
        "....cdeedc....",
        ".l.bcdeedcb.l.",
        "lmmcddeeddcmml",
        "kllbcccccccllk",
    ], "steel", "ember", "gold", "smoke")


def land(f):  # two jointed legs coming down hard on a plate
    f.g(1, 1, [
        "......dd......",
        "......dd......",
        "...c.dddd.c...",
        "...dd.dd.dd...",
        "....dd..dd....",
        ".....dddd.....",
        "..34..dd..34..",
        ".2344....2344.",
        ".223......322.",
        "..23......32..",
        "..34......43..",
        ".2334....4332.",
        "hhiijjiijjiihh",
        "fgghhgghhgghgf",
    ], "steel", "cyan", "gold")


def defend(f):  # a shaft of light on a ring drawn on the ground
    f.g(1, 1, [
        "......dee.....",
        "......dee.....",
        "......dee.....",
        "......dee.....",
        ".....cdeed....",
        ".....cdeed....",
        "...hhcdeedhh..",
        ".hii.cdeed.iih",
        "hi..dcdeedd..i",
        "h..d.deeee.d.i",
        "hi..dddeedd.ih",
        ".hii.dddd.iih.",
        "...hhhiiihh...",
        "..............",
    ], "steel", "cyan", "gold")


def fungus(f):  # a spotted cap on a tangle of white threads
    f.g(1, 1, [
        "....bccccb....",
        "..bccdhhddcb..",
        ".bchhcdddccdb.",
        ".cchhccccchhc.",
        "bcccccihcchhcb",
        "bbcccchhcccccb",
        ".abbbbbbbbbba.",
        "..aa#mnnm#aa..",
        "....#mnnm#....",
        ".l...lnnm...m.",
        "..mm.mnnm.mm..",
        ".m..mm.nmm..l.",
        "m..m..m..mm..m",
        "..l..m....l.m.",
    ], "steel", "coral", "gold", "bone")


def changeling(f):  # a face, half of it a bug's and half of it something else's
    f.g(1, 1, [
        "...4344.ij....",
        "..433345iij...",
        ".32333cddhij..",
        ".23334dcdiihj.",
        "2333333ciiiiih",
        "2WW#334iiehhih",
        "2W##333ie##eih",
        "23##333ie##eih",
        "2333332iiehhih",
        ".233322ihhiih.",
        ".2#W#W#h#hhhg.",
        "..22#W#hh#hg..",
        "...2222hhgg...",
        "....111ggf....",
    ], "rot", "gold", "pink")


def abduct(f):  # a long tongue with a bug's head in its curl
    f.g(1, 1, [
        "ddc...........",
        "ccddc.........",
        ".bccddc.......",
        "...bccddc.....",
        ".....bccddc...",
        ".......bccddc.",
        "...2333..bccdc",
        "..233443..bccd",
        "..3WW3WW...bcd",
        "..3W#3W#...bcd",
        "..233333..bcdc",
        "b..2#W#..bcddc",
        "bccb..bbccddc.",
        ".abbccccccbb..",
    ], "rot", "pink")


def shade(f):  # a figure of night pulling itself out of its own trail
    f.g(1, 1, [
        ".......mnnm...",
        "......mnoonm..",
        ".....mno#o#n..",
        "b....mnooonm..",
        ".b....mnonm...",
        "..b..lmnnnml..",
        "b.cblmnnonnml.",
        ".b.clmnnonn.ml",
        "..c.blmnnnm..l",
        "b..c.blmnnml..",
        ".b..c.lmn.nml.",
        "..b..clm...nm.",
        "....b.lm...lm.",
        "......l.....l.",
    ], "steel", "cyan", "gold", "purple")


def nova_ball(f):  # a ball of light rolling, streaks behind it
    f.ball(9.0, 7.5, 5.4, 5.4, "cyan", lo=1, hi=3)
    f.ball(9.6, 7.0, 3.6, 3.6, "cyan", lo=3, hi=5, rim=False)
    f.dot("white", 5, (9, 6), (10, 6), (10, 7), (11, 7), (9, 7), (10, 5))
    f.dot("cyan", 2, (1, 4), (2, 4), (3, 4), (1, 11), (2, 11), (3, 11))
    f.dot("cyan", 3, (1, 8), (2, 8), (3, 7), (2, 7))
    f.dot("cyan", 4, (13, 2), (14, 1), (14, 13), (13, 13), (14, 7), (5, 1), (5, 14))


def lift(f):  # a bug's head carried up a shaft of light
    f.g(1, 1, [
        "....2333332...",
        "...233443332..",
        "...3WW33WW32..",
        "...3W#33W#32..",
        "...23333332...",
        "....2#W#W2....",
        ".....2222.....",
        "..c........c..",
        "..d..cddc..d..",
        ".cd.cdeedc.dc.",
        ".c.cde..edc.c.",
        "cd...cddc...dc",
        "c...cdeedc...c",
        "...cde..edc...",
    ], "rot", "cyan")


def align(f):  # three rays brought to one point in a red crystal
    f.g(1, 1, [
        "h.............",
        "ih...bccb.....",
        ".ih.bcddcb....",
        "..ihcdeedcb...",
        "...idWedcdb...",
        "...bdWdccdcb..",
        "hiijdWWcccdjjj",
        "iijjdWWWWeejjj",
        "hiijdWWcccdjjj",
        "...bdWdccdcb..",
        "...iddedcdb...",
        "..ihcdeddcb...",
        ".ih.bcddcb....",
        "ih...bccb.....",
    ], "steel", "red", "gold")


def stasis(f):  # a bug's head shut in a cut block of ice
    f.g(1, 1, [
        ".....eddd.....",
        "...eedcccdd...",
        ".eedccccccbdd.",
        "edcch2332hcbbd",
        "edch234433hcbd",
        "eccc334433ccbd",
        "eccc3W33W3ccbd",
        "dccc3W33W3ccbc",
        "dccc233332ccbc",
        "dcch2#W#W2hbbc",
        "dbcch2222hcbbc",
        ".cbbcchhccbcc.",
        "...cbbccbbc...",
        ".....cccc.....",
    ], "rot", "ice", "ice")
    f.dot("white", 5, (4, 4), (3, 5), (5, 3))


def phase(f):  # somebody stepping out of a lit ring
    f.g(1, 1, [
        "...e..dd..e...",
        "......hh......",
        ".d...hiih...d.",
        "..e..hiih..e..",
        ".....ghhg.....",
        "....hiiiih....",
        "...hihiihih...",
        "...h.hiih.h...",
        "..bb.hhhh.bb..",
        "bcc..h..h..ccb",
        "cd...h..h...dc",
        "cdd.gh..hg.ddc",
        ".bcddd..dddcb.",
        "...bccddccb...",
    ], "steel", "cyan", "gold")


def watch(f):  # an open eye in a cut lens, looking every way
    f.g(1, 1, [
        "......dd......",
        ".d....dd....d.",
        "..d..3333..d..",
        "...33444433...",
        "..34WWWWWW43..",
        ".34WWhiihWW43.",
        "d3WWhi##ihWW3d",
        "d3WWhi##ihWW3d",
        ".34WWhiihWW43.",
        "..34WWWWWW43..",
        "...33444433...",
        "..d..3333..d..",
        ".d....dd....d.",
        "......dd......",
    ], "leaf", "cyan", "gold")


def timewarp(f):  # a clock face melting out of its rim
    f.g(1, 1, [
        "....hiijjh....",
        "..hiioooojih..",
        ".hioonddnnoih.",
        ".ionnn##nnnoi.",
        "hionnn##nnnmih",
        "ionnnn##nnnmmi",
        "ionnnn##nnnmmi",
        "hdnnnn####nmdh",
        "gonnnn####nmlh",
        "gnnnnnnnnnmmlg",
        ".hnnnmmmmmmlg.",
        ".ghnnmddmmlgg.",
        "..gghmmllggh..",
        "....g.gg..g...",
    ], "steel", "cyan", "gold", "purple")


def leash(f):  # a crossbar, and somebody hanging in its strings
    f.g(1, 1, [
        ".dddddddddddd.",
        ".c.c......c.c.",
        "...c......c...",
        "...d......d...",
        "...c.2332.c...",
        "...d233443d...",
        "...c334443c...",
        "..22eW33We22..",
        "..23e#33#e32..",
        "..2.333333.2..",
        "....2#W#W2....",
        "...c.2222.c...",
        "...d......d...",
        "..ee......ee..",
    ], "rot", "coral", "gold")


def sprout(f):  # three caps come up at once
    f.g(1, 1, [
        ".....bccb.....",
        "...bcdhddcb...",
        "..bccddddhcb..",
        "..bbcccccbbb..",
        "....#nnm#.....",
        ".bb..nom..bb..",
        "bcdcbnnmbcdcb.",
        "cdhdcb.bcdhdcb",
        "bccccb.bccccbb",
        ".#nm#...#nm#..",
        "..nm.....nm...",
        ".lnm.l..lnm.l.",
        "..l..l...l..l.",
        "..............",
    ], "rot", "coral", "gold", "bone")


def deadeye(f):  # a sight closed on one red eye
    f.g(1, 1, [
        "......jj......",
        "......ii......",
        "...hiiiiiih...",
        "..hi......ih..",
        "..i...cc...i..",
        "..i..cddc..i..",
        "jii.cdeWdc.iij",
        "jii.cdeedc.iij",
        "..i..cddc..i..",
        "..i...cc...i..",
        "..hi......ih..",
        "...hiiiiiih...",
        "......ii......",
        "......jj......",
    ], "steel", "red", "gold")


def blackout(f):  # a ring of light with the current gone out of it
    f.g(1, 1, [
        ".....jiii.....",
        "...jihhhhii...",
        "..ih......hi..",
        ".ih...de...hi.",
        ".h...de.....h.",
        "ih..de......hi",
        "h..deeee.....h",
        "h....de..b...h",
        "ih..de..b.b.hi",
        ".h.de..b...bh.",
        ".ih......b.hi.",
        "..ih......hi..",
        "...ghhhhhhg...",
        ".....gggg.....",
    ], "steel", "cyan", "purple")


def backfire(f):  # a head with its own spark going off inside
    f.g(1, 1, [
        "..e...d....e..",
        "...d..e..d....",
        "....233332..d.",
        ".d.23344432...",
        "..2334deW432.e",
        "..23.deW4443..",
        "e.23deWWe443.d",
        "..233.eWd443..",
        "..2W#3eW#W3...",
        "..2##3d3##3.e.",
        "...233d332....",
        "....2#W#2..d..",
        ".d...222......",
        "...e.....e....",
    ], "purple", "ember", "gold")


def haze(f):  # a cloud with its eyes shut
    f.g(1, 1, [
        "....kllllk....",
        "..klmmmmmmlk..",
        ".klmnnnnnnmlk.",
        "klmnnnnnnnnmlk",
        "lmnnnnnnnnnnml",
        "lm#nn#nn#nn#ml",
        "lmn##nnnn##nml",
        "klmnnnnnnnnmlk",
        ".klmn####nmlk.",
        "k.klmmmmmmlk.k",
        ".l..kllllk..l.",
        "..mm......mm..",
        "l....mmmm....l",
        "..ll......ll..",
    ], "steel", "cyan", "gold", "smoke")


def cling(f):  # wings with burning pods hung on them
    f.g(1, 1, [
        "2............2",
        "32...2332...23",
        "432.234432.234",
        "44322344322344",
        ".4443dd4434dd.",
        "..43deed3deed.",
        "...3deWd3dWed.",
        "....dccd.dccd.",
        "..dd..2332.b..",
        ".deed..22.b...",
        ".dWed.b...dd..",
        ".dccd..b.deed.",
        "..b...b..dWed.",
        ".b.......dccd.",
    ], "steel", "leaf", "gold")


def jam(f):  # an iron eye, bound crosswise
    f.g(1, 1, [
        "..dd......dd..",
        ".d..d....d..d.",
        ".d...dddd...d.",
        "..d.233332.d..",
        "...23444432...",
        "..2344##4432..",
        "dd234#ih#432dd",
        "dd234#hh#432dd",
        "..2344##4432..",
        "...23444432...",
        "..d.233332.d..",
        ".d...dddd...d.",
        ".d..d....d..d.",
        "..dd......dd..",
    ], "steel", "cyan", "red")


def corrode(f):  # a plate with a hole eaten through it
    f.g(1, 1, [
        "hiiiijjjjiiiih",
        "h233344443332h",
        "h23334cc43332h",
        "h2334cddc4332h",
        "h233cdeedc332h",
        "h23cdeWWedc32h",
        "h23cdeWWed432h",
        ".h23cdeedc32h.",
        ".h234cddc432h.",
        "..h23ccb432h..",
        "..h2b3c332bh..",
        "...hb.d32ch...",
        "....c..2.d....",
        ".......c......",
    ], "steel", "leaf", "gold")


def mirage(f):  # somebody, and what he only seems to have beside him
    f.g(1, 1, [
        "....233.......",
        "...23443..hi..",
        "...2W4W.hihi..",
        "...23443hihi..",
        "....233.hihi..",
        "..2344432.hi..",
        ".234444432hih.",
        ".23444443.hihi",
        "..2344432hihih",
        "..2344432hihi.",
        "...23443.hih..",
        "...23.32.h.h..",
        "..233.332h.hh.",
        "..............",
    ], "pink", "gold", "cyan")


def reveal(f):  # a lamp, and what it finds
    f.g(1, 1, [
        ".2332.........",
        "23443ee.......",
        "2344deeee.....",
        "2333deeeeee...",
        ".22cddeeeeeee.",
        "...cdddeeeeeee",
        "..ccdddhhheeee",
        "..cdddhWWWheee",
        ".ccddhWW##Whee",
        ".cdddhWW##Whee",
        ".cddddhWWWheee",
        "ccdddddhhheee.",
        "cdddddddeeee..",
        "ddddddddee....",
    ], "steel", "gold", "leaf")


def grows(f):  # a bud, and what becomes of it
    f.g(1, 1, [
        "......344.....",
        ".....34455....",
        ".344.3445.344.",
        "34453344334455",
        "344443cd334444",
        ".3333ceed3333.",
        "...22bddc22...",
        ".34432cb23443.",
        "34443222234444",
        ".3332.hh.2333.",
        "..22..hi..22..",
        ".hij..gh.hij..",
        "..hiighghii...",
        "....ghhhg.....",
    ], "pink", "gold", "leaf")


def feeds(f):  # jaws, and a haunch between them
    f.g(1, 1, [
        ".223333333322.",
        "23344444444332",
        "2334444444433.",
        "233h3h33h3h3..",
        ".22hh.hh.hh...",
        "...hi.hi.hi.cc",
        ".....bcdd..cdd",
        "....bccddccde.",
        "....bbccdc.d..",
        "...h.bbb.h....",
        "..hi.hi..hi...",
        ".22hhhhh3hh...",
        "2333h33h33h33.",
        ".22333333333..",
    ], "red", "gold", "bone")


def trains(f):  # three chevrons, each higher than the last
    f.g(1, 1, [
        "......55......",
        "....554455....",
        "..5544334455..",
        "54433....33445",
        "433...dd...334",
        "3...ddccdd...3",
        "..ddccbbccdd..",
        "ddccb....bccdd",
        "ccb...ij...bcc",
        "b...jjiijj...b",
        "..jjiihhiijj..",
        "jjiih....hiijj",
        "iih........hii",
        "h............h",
    ], "gold", "gold", "gold")


def scent(f):  # three claws drawn through, and what runs from them
    f.g(1, 1, [
        "..2...2....2..",
        "..32..32...32.",
        "..43..43...43.",
        ".243.243..243.",
        ".343.343..343.",
        ".33..33...33..",
        "233.233..233..",
        "333.333..333..",
        "33..33...33...",
        "32..32..233...",
        "2..233..332...",
        "...22...32....",
        ".2.......2..2.",
        ".32..2.....32.",
    ], "red", "red", "red")


ICONS = {"cloak": cloak, "yamato": yamato, "nuke": nuke, "land": land, "defend": defend, "fungus": fungus, "changeling": changeling,
         "abduct": abduct, "shade": shade, "nova_ball": nova_ball, "lift": lift, "align": align, "stasis": stasis, "phase": phase,
         "watch": watch, "timewarp": timewarp,
         "leash": leash, "sprout": sprout, "deadeye": deadeye, "blackout": blackout, "backfire": backfire, "haze": haze,
         "cling": cling, "jam": jam, "corrode": corrode, "mirage": mirage, "reveal": reveal, "scent": scent, "grows": grows, "feeds": feeds, "trains": trains}


def build():
    for k, fn in ICONS.items():
        icon("icon_" + k, fn)


# --- effect sheets ---------------------------------------------------------------------------------
def warhead():
    """A fat bomb falling nose first, its burner flickering above it."""
    rows = [
        "...h.ccc.h...",
        "..hi23344hi..",
        "..gi12334gi..",
        "..gh12334gh..",
        "....12334....",
        "...1223344...",
        "..122333445..",
        "..1bbcccdd5..",
        ".12bbcccdd45.",
        ".11222333445.",
        ".11222333445.",
        ".1ggghhhiij5.",
        ".11222333445.",
        "..112233344..",
        "..112223344..",
        "...1122334...",
        "....11233....",
        ".....112.....",
    ]
    frames = []
    for k in range(3):
        px = fx.lined({(x + 10, y + 13): c for (x, y), c in fx.keyed(rows, ["steel", "red", "gold"]).items()})
        for y in range(12):
            w = (4.2 - y * 0.32) * (1.0 + 0.18 * math.sin(k * 2.1 + y))
            for x in range(-6, 7):
                if abs(x) <= w:
                    px.setdefault((16 + x, 12 - y), ("fire", 5 if abs(x) < w * 0.35 and y < 6 else 4 if abs(x) < w * 0.7 else 3 if y < 8 else 2))
        frames.append(px)
    fx.sheet("nuke_fall", 33, [frames], names=["bomb"])


def crystals():
    """A block of ice to lay over a bug: it closes, then stands with a glint wandering over it."""
    for name, c, w, h in (("stasis_s", 25, 8.0, 10.5), ("stasis_l", 41, 14.5, 18.0)):
        m, row = c // 2, []
        for k in range(6):
            grow = (0.6, 0.85, 1.0, 1.0, 1.0, 1.0)[k]
            px = {}
            for y in range(c):
                for x in range(c):
                    dx, dy = (x - m) / (w * grow), (y - m) / (h * grow)
                    # A six-sided cut stone: straight flanks, sloped shoulders.
                    d = max(abs(dx), abs(dx) * 0.55 + abs(dy) * 0.98)
                    if d > 1.0:
                        continue
                    facet = dx * 0.8 + dy * 0.4
                    if d > 1.0 - 1.6 / w:
                        px[x, y] = ("ice", 4 if dx < 0 and dy < 0.3 else 2)
                    elif abs(dx - 0.18 + dy * 0.12) < 0.5 / w or (dy < -0.45 and abs(abs(dx) * 0.9 + dy + 0.42) < 0.6 / h):
                        px[x, y] = ("ice", 5)
                    elif (x + 2 * y) % 4 == 0 and facet < -0.3 or (x + 2 * y) % 8 == 0 and facet >= -0.3:
                        px[x, y] = ("ice", 3 if facet < 0 else 2)
                    if k >= 3 and abs((x - m) + (y - m) - (k - 4) * w * 0.9) < 1.0 and d < 0.86:
                        px[x, y] = ("white", 5)
            row.append(px)
        fx.sheet(name, c, [row], names=["ice"])


def pods():
    """The stasis trap: a small closed bud with a cold eye, pulsing. Row two is the same, faint, once armed."""
    rows = [
        "....de....",
        "...bcde...",
        "..bcddec..",
        ".hbcdddchi",
        "ghh2442hih",
        "gh244552ih",
        "gh234442ih",
        ".gh2332hh.",
        "..gghhhg..",
        "...gffg...",
    ]
    solid, faint = [], []
    for k in range(4):
        px = {(x + 5, y + 6 - (1 if k in (1, 2) and y < 4 else 0)): c for (x, y), c in fx.keyed(rows, ["ice", "purple", "leaf"]).items()}
        px = fx.lined(px)
        solid.append(px)
        faint.append({(x, y): c for (x, y), c in px.items() if (x + y) % 2 == 0 or (isinstance(c, tuple) and c[0] == "ice" and c[1] >= 4 - k % 2)})
    fx.sheet("stasis_pod", 21, [solid, faint], names=["pod", "armed"])


def growths():
    """Fungus: threads and caps that come up out of the floor, three of them; and roots round a bug's feet."""
    caps = [
        [".ghhg.", "ghihhg", "gfgggf", "..de..", "..cd..", ".bcdc."],
        ["..gh....", ".ghihg..", ".gfggf..", "..cd.gh.", "..cdghig", "..cd.cd.", ".bcddcdc"],
        [".gg.", "ghhg", ".cd.", ".cd.", "bcdc"],
    ]
    rows = []
    for v, cap in enumerate(caps):
        row = []
        full = fx.keyed(cap, ["bone", "bone", "coral"])
        h, w = len(cap), max(len(r) for r in cap)
        for k in range(4):
            up = (0.35, 0.7, 1.0, 1.0)[k]
            px = {(8 - w // 2 + x, 13 - h + y + round(h * (1 - up)) - (k == 3 and y < 3 and 0)): c for (x, y), c in full.items() if y < math.ceil(h * up)}
            for i in range(7):
                a = i * 0.9 + v
                r = (2 + 4 * rnd(i, v, 3)) * up
                px.setdefault((round(8 + math.cos(a) * r * 1.2), round(13 + math.sin(a) * r * 0.45)), ("bone", 3 if i % 2 else 2))
            row.append(fx.lined(px))
        rows.append(row)
    fx.sheet("fungus", 17, rows, names=["cap", "twin", "bud"])
    row = []
    for k in range(3):
        px, g = {}, (0.45, 0.8, 1.0)[k]
        for i in range(4):
            x0, h = 3.5 + i * 5, int((4 + 4 * rnd(i, 4)) * g)
            for j in range(h):
                x = round(x0 + (1 if i % 2 else -1) * math.sin(j * 0.7) * 1.4)
                for w in range(2 if j < 2 else 1):
                    px[x + w, 12 - j] = ("coral", 3 if j == h - 1 else 2 if w == 0 else 1)
        row.append(fx.lined(px))
    fx.sheet("roots", 23, [row], names=["roots"])


def small():
    """The mark over a bug that is seen."""
    eye = [["..d..", ".dWd.", "dWWWd", ".dWd.", "..d.."], [".....", ".....", "ddWdd", ".....", "....."]]
    fx.sheet("seen", 9, [[fx.lined({(x + 2, y + 2): c for (x, y), c in fx.keyed(e, ["steel", "orange"]).items()}) for e in eye]], names=["eye"])


def mushroom():
    """The nuke's cloud, standing on the middle of its cell: a stalk of fire that rises, opens into a cap and
    burns down to smoke."""
    c, foot, frames = 145, 112, 14
    row = []
    for k in range(frames):
        t = k / (frames - 1.0)
        rise, wide = min(1.0, t * 2.6) ** 0.6, min(1.0, 0.25 + t * 2.0) ** 0.7
        top = foot - 8 - 56 * rise - 8 * t
        lumps = []  # x, y, r, heat
        for i in range(12):
            a = i * 2 * math.pi / 12 + 0.4
            lumps.append((math.cos(a) * 34 * wide * (0.9 + 0.2 * t), foot - 5 + math.sin(a) * 9 * wide, (9 + 4 * rnd(i, 1)) * wide * (1.0 - 0.5 * t), 0.65))
        n = 18
        for i in range(n):
            u = i / (n - 1.0)
            lumps.append(((rnd(i, 2) - 0.5) * 5, foot - (foot - top) * u, 11 - 5 * math.sin(u * math.pi) + 2 * rnd(i, 3), 1.15))
        for ring, (rx, r, heat, dy) in enumerate(((25, 14, 0.95, 5), (33, 13, 0.75, -1), (18, 17, 0.85, -9))):
            for i in range(11):
                a = i * 2 * math.pi / 11 + ring * 0.5 + t * 0.6
                lumps.append((math.cos(a) * rx * wide, top + dy * rise + math.sin(a) * rx * 0.34 * wide, (r + 4 * rnd(i, ring, 4)) * (0.45 + 0.55 * wide), heat + 0.25 * math.sin(a)))
        px, depth = {}, {}
        for x0, y0, r, heat in lumps:
            x0 += c // 2
            for y in range(int(y0 - r) - 1, int(y0 + r) + 2):
                for x in range(int(x0 - r) - 1, int(x0 + r) + 2):
                    dx, dy = (x - x0) / r, (y - y0) / r
                    d = dx * dx + dy * dy
                    if d > 1.0:
                        continue
                    z = math.sqrt(1.0 - d) * r + y0 * 0.35
                    if z <= depth.get((x, y), -1e9):
                        continue
                    depth[x, y] = z
                    lit = 0.5 - 0.35 * dx - 0.6 * dy
                    g = heat * (1.35 - 1.5 * t) + 0.3 * (1.0 - lit) - 0.28 * d
                    grain = (fx.dither(x, y) - 0.5) * 0.9
                    if g > 0.5:
                        px[x, y] = ("fire", max(2, min(5, round(0.6 + g * 2.6 + lit * 1.5 + grain * 0.6))))
                    elif g > 0.32:
                        px[x, y] = ("ember", max(1, min(3, round(1.0 + g * 4.0 + grain * 0.5))))
                    else:
                        px[x, y] = ("smoke", max(1, min(4, round(1.2 + lit * 2.6 + grain * 0.6))))
        gone = max(0.0, (t - 0.62) / 0.38)
        if gone:
            px = {(x, y): v for (x, y), v in px.items() if 0.75 * fx.dither(x, y) + 0.25 * rnd(x // 9, y // 9, 5) > gone * 0.95}
        else:
            px = fx.lined(px)
        row.append(px)
    fx.sheet("nuke_cloud", c, [row], names=["fire"], foot=foot)


def build_fx():
    for fn in (warhead, crystals, pods, growths, small, mushroom):
        fn()
