"""Everything in squad mode that is not a unit: HUD icons, room features, and the deck the rooms are built
of. Icons are 16 px and fill their canvas; coin and chip are 10 px and stand inside text. The floor's
pieces are the module's effect sheets (preview them with fx:icons)."""
import math
from PIL import Image
import fx
from core import Fig, PACK, RAMPS, rgb, rnd

RAMPS["ember"] = ["#3a1016", "#8a2416", "#d14a17", "#fb8a24", "#ffc75a", "#fff6cf"]
RAMPS["flesh"] = ["#24101f", "#4a2338", "#73384f", "#9c5566", "#c98584", "#efc3ad"]
RAMPS["grace"] = ["#0f3a2c", "#1c6b45", "#35a860", "#76dc82", "#c4f7ae", "#ffffff"]


def icon(kind, draw, n=16):
    """One still picture that fills its canvas: the figure takes 1..n-2, its outline the last pixel."""
    f = Fig()
    draw(f)
    PACK.add(kind, n, n, {"idle": [f]})


# --- commands ------------------------------------------------------------------------------------
def move(f):  # a jump boot: plated greave, gilded cuff, burners under the sole
    f.g(1, 1, [
        ".hiijj........",
        ".fghhi........",
        "..2345........",
        "..1244........",
        "..1cd4........",
        "..1244........",
        ".fgiij........",
        ".1233445......",
        ".12333h445....",
        ".112333h4455..",
        ".1111222h3345.",
        ".fgghhhhhhiiij",
        "..lm.lmn..mn..",
        "..m...m...m...",
    ], "steel", "cyan", "gold", "ember")


def stop(f):  # a barred gauntlet on a red ward
    f.g(1, 1, [
        "....344445....",
        "...3cccccc4...",
        "..3cdWcWcdc4..",
        ".3cddWcWcWcc4.",
        "2ccdcWcWcWccc3",
        "2cddcWcWcWccc3",
        "2ccdcWWWWWccc3",
        "2ccWcWWWWWcbc3",
        "2cccWWWWWWcbb2",
        "1bccWWWWWWcbb2",
        ".1bccWWWWcbb1.",
        "..1bccccbbb1..",
        "...1bbbbbb1...",
        "....111111....",
    ], "steel", "red")
    f.dot("grey", 2, (10, 10), (9, 11), (8, 11))


def hold(f):  # a storm shield: gilded rim, a sunburst key, charge crawling on the edge
    f.g(1, 1, [
        "hiij.ghhi.hiij",
        "hdddhiijihddci",
        "hddcccghcccccg",
        "hdcccchhccccbg",
        "hdcccchhccccbg",
        "hdchhhiihhhcbg",
        "hdcghhiihhgbbg",
        "gdcccchhccccbg",
        "gdcccchhccccbg",
        "gccccchhcccbbf",
        ".gccccghcccbf.",
        "..gcccghcbbf..",
        "...gccghbbf...",
        ".....gggf.....",
    ], "steel", "blue", "gold")
    f.dot("cyan", 5, (2, 2), (3, 2), (2, 3)); f.dot("cyan", 4, (4, 2), (2, 4), (12, 2))


def attack(f):  # a chainsword: teeth down both edges, a red motor housing, a gilded guard
    f.g(1, 1, [
        "..........5.55",
        "........5.5445",
        ".......1.14415",
        "......5.544155",
        "......1144112.",
        "....5.544155..",
        "....1144112...",
        ".h..544155....",
        ".hi1cd112.....",
        "..iddce5......",
        "..bcddch......",
        ".1abccihi.....",
        "121.a.hhi.....",
        "11............",
    ], "steel", "red", "gold")


def volley(f):  # three burning bolts coming down
    for x, y in ((1, 1), (6, 5), (11, 2)):
        f.g(x, y, ["i.j", "hii", "hgh", ".4.", ".3.", ".4.", "dee", "cde", "cdd", ".c."], "steel", "cyan", "gold")


def stim(f):  # an injector full of red, its needle down
    f.g(1, 1, [
        "..........hi..",
        ".........hij4.",
        "........ghi45.",
        ".......4gh45..",
        "......45344...",
        ".....4dd43....",
        "....4ddec3....",
        "...3cdedc3....",
        "...3ccdcb2....",
        "..h2cccb2.....",
        "..gh2cb2......",
        "..5gh22.......",
        ".5..g.........",
        "5.............",
    ], "steel", "red", "gold")


def storm(f):  # a cloud of spores raining light
    f.ball(7.5, 5.0, 5.6, 3.6, "gold", lo=1, hi=5)
    f.ball(3.8, 6.4, 3.0, 2.2, "gold", lo=2, hi=4); f.ball(11.6, 6.4, 2.8, 2.2, "gold", lo=1, hi=4)
    f.dot("gold", 0, (6, 4), (9, 5), (7, 6), (4, 6), (11, 6))
    f.g(2, 9, ["..d..e...d", ".dd.ee..dd", ".d..e...d.", "d.........", "...e..d...", "..e..dd..."], "steel", "leaf")


def dominate_(f):  # an eye in a ring of mind-light
    f.g(1, 1, [
        "......bb......",
        "...bbccccbb...",
        "..bcc....ccb..",
        ".bc..hiih..cb.",
        ".c..hijjih..c.",
        "bc.hij##jih.cb",
        "bc.hij##jih.cb",
        ".c..hijjih..c.",
        ".bc..hiih..cb.",
        "..bcc....ccb..",
        "...bbccccbb...",
        "......dd......",
        ".....d..d.....",
        "....e....e....",
    ], "steel", "purple", "gold")


def fear_(f):  # a shrieking beak and its sound
    f.g(1, 1, [
        "..............",
        "..ghi.......c.",
        ".ghiij....c..d",
        "ghi#iij..d.c.e",
        "hii#iijj.e.d.e",
        "hiiiii44.e.d.e",
        "ghii334..e.d.e",
        "ghi#####.e.d.e",
        "ghii2334.e.d.e",
        ".ghiii33.d.c.e",
        "..ghii....c..d",
        "...gh.......c.",
        "..............",
        "..............",
    ], "steel", "red", "gold")


def dig_(f):  # a hole and the shovel hand that made it
    f.g(1, 1, [
        "..............",
        "....bcddc.....",
        "..bcdeeddcb...",
        ".bcd1111ddcb..",
        "bcd1####1dcb..",
        "bc1######1cb..",
        "b1########1b..",
        "..........3344",
        ".........34455",
        ".gh.....33445.",
        ".ghih..23344..",
        "..ghihh2334...",
        "....ghhi23....",
        "......gh......",
    ], "iron", "leather", "wood")


def copy_(f):  # one figure and its twin
    f.g(1, 1, [
        ".bcdc.........",
        ".cdedc........",
        "..cdc.........",
        ".bcddc..ghih..",
        "bcdddcb.hijih.",
        "bc.dc.b..hih..",
        "..bcdc..ghiih.",
        ".bc..cbghiiihg",
        ".b....bgh.ih.g",
        "........ghih..",
        ".......gh..hg.",
        ".......g....g.",
        "..............",
        "..............",
    ], "steel", "leaf", "ice")


def shield_(f):  # someone safe in a bubble of light
    f.g(1, 1, [
        "....bbccbb....",
        "..bbcddddcbb..",
        ".bcd......dcb.",
        ".bd...ij...db.",
        "bcd..hiij..dcb",
        "bd..ghiiih..db",
        "cd..ghiiih..dc",
        "cd...ghih...dc",
        "cd...hiih...dc",
        "bd..ghiiih..db",
        "bcd.gh..hg.dcb",
        ".bcd......dcb.",
        "..bbcddddcbb..",
        "....bbccbb....",
    ], "steel", "cyan", "gold")


def charge(f):  # a demolition charge with a skull on it and a lit fuse
    f.ball(6.6, 9.2, 5.9, 5.6, "iron", lo=1, hi=4)
    f.g(3, 6, [".WWWWW.", "WWWWWWW", "W##W##W", "W##W##W", "WWW#WWW", ".WWWWW.", ".W#W#W."], "bone")
    f.g(8, 2, ["233", "122"], "gold", rim=True)
    f.dot("leather", 3, (11, 2), (12, 2)); f.dot("ember", 5, (13, 2)); f.dot("ember", 4, (12, 1), (14, 1), (14, 3)); f.dot("ember", 3, (13, 4), (14, 2), (13, 1), (11, 1))


def mend(f):  # a burning heart
    f.g(1, 1, [
        "......xo......",
        ".....xnno.....",
        ".333.mnnm.333.",
        "34544333443332",
        "345433WW333332",
        "344333WW333322",
        "333WWWWWWWW322",
        "233WWWWWWWW321",
        ".23333WW33321.",
        "..2333WW3321..",
        "...23333321...",
        "....233321....",
        ".....2221.....",
        "......11......",
    ], "red", "gold", "gold", "ember", "gold", "ember")


# --- abilities -----------------------------------------------------------------------------------
def quake(f):  # the deck split open over fire, plates thrown up
    f.g(1, 1, [
        "..34.......44.",
        ".2333..e..2334",
        "..12..de...12.",
        "....3.dd.34...",
        "...233.d.223..",
        "....1.ed..1...",
        "......dd......",
        "4444433ee44445",
        "3333332ed33334",
        "2322331de23323",
        "222321dd222232",
        "12221.edc12221",
        "111211dcc11211",
        ".1111.cb.1111.",
    ], "stone", "ember")


def build_(f):  # a power hammer over a cog
    for i in range(8):
        a = i * math.pi / 4 + 0.1
        f.ball(9.2 + 4.7 * math.cos(a), 9.2 + 4.7 * math.sin(a), 1.2, 1.2, "gold", lo=2, hi=3, rim=False)
    f.ball(9.2, 9.2, 4.2, 4.2, "gold", lo=2, hi=4, rim=False)
    f.ball(9.2, 9.2, 1.7, 1.7, "gold", lo=0, hi=1, rim=False)
    f.limb([(3, 13), (6, 7)], "wood", 2, rim=True)
    f.g(1, 1, [
        "344....445",
        "2344444455",
        "2ccdddee45",
        "1bcccddd34",
        "1222333334",
        "122....223",
    ], "steel", "cyan", "gold", rim=True)


def rampart(f):  # a crenellated bulkhead with fire behind its gate
    f.g(1, 1, [
        "345..3445..345",
        "344..3344..344",
        "234..2334..234",
        "44544344454445",
        "ghhiihhhhiihhi",
        "11111111111111",
        "3432bcccdb3343",
        "232bcddddcb232",
        "343bdeeeedb343",
        "232c#ce#ec#232",
        "343b#de#ed#334",
        "232c#de#ed#223",
        "343b#ce#dc#333",
        "11111111111111",
    ], "stone", "ember", "gold")


def nova(f):  # a burst of mind-light round an open eye
    f.g(1, 1, [
        "......34......",
        ".2....45....2.",
        "..3...45...3..",
        "...4..45..4...",
        "....445544....",
        "....4WWWW4....",
        "34445W##W54443",
        "23344W##W44332",
        "....4WWWW4....",
        "....344443....",
        "...3..34..3...",
        "..2...34...2..",
        ".2....34....2.",
        "......23......",
    ], "purple")


def meteor(f):  # a burning rock and its trail
    f.g(1, 1, [
        "..........c.dd",
        "........c.cddc",
        ".......bcddeb.",
        "......bcdedc..",
        "...cccccdedb.b",
        "..cddddcedc.b.",
        ".cde4433dcb...",
        "cde444332cb...",
        "cd44313322cb..",
        "cd4333322bc...",
        "cd3331322b....",
        ".c23322212....",
        "..b2221122....",
        "...11111......",
    ], "stone", "ember")


def barrage(f):  # a rocket climbing out of its own fire
    f.g(1, 1, [
        "..........hiij",
        ".........ghccd",
        "........34bcch",
        ".......3454bbg",
        ".....334543bg.",
        "..bc3345432...",
        ".bcd.gi432....",
        ".bc.3gg32.....",
        "...33432cb....",
        "..mn321.dcb...",
        ".nonm.bccb....",
        "monnm.bcb.....",
        "lnom..........",
        "ll.l..........",
    ], "white", "red", "gold", "ember")


def siege(f):  # a gunsight with a lit eye
    f.g(1, 1, [
        "......hi......",
        "....4cii54....",
        "..34cchhcc54..",
        ".34cc.gg.cc44.",
        ".3cc......cc3.",
        "4cc..cddc..cc4",
        "hhg.ccWWdc.ghi",
        "ghg.bcWdcc.ghh",
        "3cc..bccb..cc2",
        ".2cc......cc2.",
        ".23cc.gg.cc22.",
        "..22cchhcc21..",
        "....2chh21....",
        "......gh......",
    ], "iron", "red", "gold")


def burrow(f):  # eyes and claws in a hole
    f.g(1, 1, [
        "..............",
        "....33443.....",
        "..233443343...",
        ".23322222334..",
        "2332######2334",
        "232########233",
        "22##de##de##23",
        "22##cd##cd##22",
        "2############2",
        "##ij##ij##ij##",
        "2hhi2hhi2hhi23",
        "3ghh3ghh3ghh34",
        "12222222222233",
        ".111111111111.",
    ], "leather", "ember", "bone")
    f.cut(*[(x, 1) for x in range(1, 15)])
    f.shift(0, 0)


def unload(f):  # a drop pod coming down on its jets
    f.g(1, 1, [
        "ii....34....ii",
        "hhi..3445..hii",
        ".hh.233445.hh.",
        "....2cddc5....",
        "...12ccdc34...",
        "...23222344...",
        "...ghhiihij...",
        "...23344435...",
        "..1232gh3445..",
        "..1222gh3344..",
        ".11.2.33.3.33.",
        ".1..mn..mn..2.",
        "....no..on....",
        "....m.mm.m....",
    ], "steel", "cyan", "gold", "ember")


def tunnel(f):  # down one hole and up the other, under living creep
    f.g(1, 1, [
        "..........ee..",
        ".dd......ceee.",
        ".dd.....cceeee",
        ".dd.......dd..",
        "44dd443344dd34",
        "33dd32323#dd#3",
        "h#dd#hhih#dd#h",
        "g#dd#hghh#dd#h",
        "h#dd##gh##dd#h",
        "h##dd####dd##i",
        "hg##dddddd##hh",
        "hhg##cccc##hhg",
        "ghhg######hhhg",
        ".ggghghggghgg.",
    ], "flesh", "ember", "leather")


def regrow(f):  # a sprout from a skull, the cycle turning round it
    f.g(1, 1, [
        "....34..345...",
        "..j.23443442.j",
        ".jii.234332.i.",
        "jiiii..32...i.",
        "..i....32....i",
        ".i...cddde...i",
        ".i..cdeedee..i",
        ".i..d##d##d..i",
        ".i..d##d##d..i",
        ".i..ccd#ddc.i.",
        "..i..cdddcjjij",
        "..i..d.d.d.iii",
        "...ii.....i.i.",
        ".....iiiii....",
    ], "leaf", "bone", "cyan")


def hop(f):  # a winged seed leaping up its arc
    f.g(1, 1, [
        "..3444......jj",
        ".3455443..hiij",
        "..23344543hiij",
        "....2233.hiii.",
        ".......2ghii32",
        ".....e.gghh243",
        "....ed.fgg.243",
        "...dd......354",
        "..dd..e....344",
        ".cd..dd....243",
        ".c..dd.....243",
        "c..cd.......33",
        "b..c........2.",
        "..bb..........",
    ], "leaf", "cyan", "gold")


def brace(f):  # a round shield behind a wall of force
    f.ball(6.6, 7.5, 5.8, 6.3, "steel", lo=2, hi=4, rim=False)
    f.ball(6.6, 7.5, 4.0, 4.5, "red", lo=2, hi=4)
    f.ball(6.6, 7.5, 1.9, 1.9, "gold", lo=2, hi=5)
    f.dot("gold", 4, (6, 2), (6, 13), (1, 7), (2, 3), (2, 11))
    for y in range(1, 15):
        u = (y - 7.5) / 6.5
        x = round(14.3 - 3.0 * u * u)
        f.put(x, y, "cyan", 5 if y in (5, 6, 7) else 4)
        f.put(x - 1, y, "cyan", 2 if abs(u) > 0.7 else 3)


def napalm(f):  # a flame with a face in it
    f.g(1, 1, [
        ".......c......",
        "......cc...c..",
        ".c...cdc..cc..",
        ".cc.cddc.cdc..",
        ".cdccdedccddc.",
        "ccdddeeddddec.",
        "cddeeeeeeeedcc",
        "cdeeWWWWWWeedc",
        "cdeWWWWWWWWedc",
        "cdeW##WW##Wedc",
        "cdeW##WW##Wedc",
        ".cdeWW##WWedc.",
        ".bcdeWWWWedcb.",
        "..bbcW#W#cbb..",
    ], "steel", "ember")


# --- money, 10 px ----------------------------------------------------------------------------------
def coin(f):  # struck gold with a cross in it
    f.g(1, 1, [
        "..4554..",
        ".454134.",
        "44411344",
        "41111113",
        "44411333",
        "34311332",
        ".333132.",
        "..2222..",
    ], "gold")


def chip(f):  # a cut crystal
    f.g(1, 1, [
        "...35...",
        "..3455..",
        ".334554.",
        ".3344433",
        ".2334332",
        ".2233322",
        "..12321.",
        "...121..",
    ], "ember")


# --- room features, 16 px, for cards and tips ------------------------------------------------------
RAMPS["tar"] = ["#07060b", "#15121c", "#241f2e", "#3a3345", "#6a6078", "#c4bccb"]
RAMPS["sand"] = ["#2e211c", "#5d4632", "#8a6c49", "#b39468", "#d8bf8f", "#f3e4bd"]


def plinth(k):  # a rune-lit footing for a gun
    f = Fig()
    f.g(1, 3, [
        "...33444433...",
        ".hi33333344hi.",
        ".gh32222223gh.",
        "3332222222233.",
        "33222222222233",
        "33222222222233",
        "23322222222332",
        "hi333222233hi2",
        "gh122333322gh1",
        "11222222222211",
        ".1112222221111",
        "..11111111111.",
    ], "stone", "steel", "gold")
    lit = (3, 4, 5, 4)[k]
    f.dot("cyan", lit, (7, 5), (8, 5), (6, 6), (9, 6), (5, 7), (10, 7), (6, 8), (9, 8), (7, 9), (8, 9), (7, 7), (8, 7))
    f.dot("cyan", 2, (6, 7), (9, 7), (7, 6), (8, 6), (7, 8), (8, 8))
    f.dot("stone", 1, *[(x, 12) for x in range(4, 12)])
    f.dot("gold", 4, (7, 1), (8, 1), (7, 2)); f.dot("gold", 2, (8, 2))
    return f


def shrine(k):  # a hooded saint in a lit arch, a candle each side
    f = Fig()
    f.g(1, 1, [
        "......45......",
        ".....3443.....",
        "....34dd43....",
        "...34dccd43...",
        "..34dcWWcd43..",
        "..33cWWWWc33..",
        "..33cW##Wc33..",
        "..33dWWWWd33..",
        "..33cWWWWc33..",
        ".333bWWWWb333.",
        ".33bWWWWWWb33.",
        ".233333333332.",
        "33444444444443",
        "22222222222222",
    ], "stone", "grace")
    f.dot("bone", 2, (6, 9), (6, 10), (9, 11), (8, 9), (6, 11)); f.dot("gold", 4, (7, 10), (7, 9), (8, 10), (7, 11)); f.dot("gold", 3, (8, 11))
    for x in (1, 14):
        f.dot("bone", 4, (x, 11), (x, 12)); f.dot("ember", 5 if (k + x) % 2 else 4, (x, 9)); f.dot("ember", 3, (x, 10 - 2 * ((k + x) % 3 == 0)))
    f.dot("grace", 5 if k in (1, 2) else 4, (6, 4), (9, 4), (5, 7), (10, 7))
    return f


def high(k=0):  # a raised steel dais with a stair up to it
    f = Fig()
    f.g(1, 1, [
        "..4444444444..",
        ".454544554545.",
        "44444444444444",
        "34343443434343",
        "hihhihhihhihhi",
        "11110000001111",
        "22210555501222",
        "2cd10222201dc2",
        "2bc15555551cb2",
        "22212222221222",
        "22155555555122",
        "21122222222112",
        "15555555555551",
        "11222222222211",
    ], "steel", "blue", "gold")
    return f


def sandbag(k=0):  # an armoured barrier dug in behind sandbags
    f = Fig()
    f.g(1, 1, [
        ".34444..44445.",
        "23333333333344",
        "2hh#hh#hh#hh#3",
        "2h#hh#hh#hh#h3",
        "22222222222223",
        "12c12222221c22",
        "1122222222222.",
    ], "iron", "red", "gold")
    for x, y in ((0, 9), (5, 9), (10, 9)):
        f.g(x + 1, y - 2, [" 234 ", "23344", "12333", " 122 "], "sand", rim=True)
    for x, y in ((-2, 12), (3, 12), (8, 12), (13, 12)):
        f.g(x + 1, y - 1, [" 234 ", "23344", "12333", " 122 "], "sand", rim=True)
    f.cut(*[q for q in f.px if not (1 <= q[0] <= 14 and 1 <= q[1] <= 14)])
    return f


def tar(k):  # a hole in the deck, brimming, a bubble rising
    f = Fig()
    f.g(1, 3, [
        "....33443.....",
        "..33211123343.",
        ".321baaaab1233",
        "32baabbbbaab23",
        "31aabbbbbbba12",
        "2aabbbccbbbaa2",
        "2aabbbbbbbbaa2",
        "21aabbbbbbbaa2",
        "221aaabbbbaa12",
        ".221aaaaaaa12.",
        "..22211111221.",
        "....2222222...",
    ], "stone", "tar")
    x, y = (5, 9)
    if k == 0:
        f.dot("tar", 4, (x, y), (x + 1, y)); f.dot("tar", 3, (x, y + 1), (x + 1, y + 1))
    elif k == 1:
        f.g(x - 1, y - 2, [" cc ", "ceec", "cddc", " bc "], "stone", "tar")
    elif k == 2:
        f.g(x - 1, y - 3, [" cdc ", "ceedc", "cdddc", "bcccb", " bbb "], "stone", "tar")
    else:
        f.dot("tar", 4, (x - 2, y - 3), (x + 3, y - 3), (x - 1, y - 5), (x + 2, y - 5), (x - 1, y + 1), (x, y + 1), (x + 1, y + 1), (x + 2, y + 1))
    f.dot("tar", 5 if k % 2 else 4, (11, 7), (10, 7)); f.dot("ember", 2, (10, 10), (11, 10)); f.dot("purple", 2, (9, 11), (8, 11))
    return f


def build_features():
    PACK.add("plinth", 16, 16, {"idle": [plinth(k) for k in range(4)]})
    PACK.add("shrine", 16, 16, {"idle": [shrine(k) for k in range(4)]})
    PACK.add("high", 16, 16, {"idle": [high()]})
    PACK.add("sandbag", 16, 16, {"idle": [sandbag()]})
    PACK.add("tar", 16, 16, {"idle": [tar(k) for k in range(4)]})


# --- the deck: floors, walls and the things let into them ------------------------------------------
# Drawn in named tones, not colours: view/rich_floor.gd gives each its colour from the theme. The hex
# here only names the tone in the PNG and shows how it looks at night. Any other colour stays as it is.
TONES = {
    # over a floor or the hull outside: darker, lighter, brass let into it, a glow cast on it, a shadow
    "d1": "#2a303d", "d2": "#252b37", "d3": "#1e232e", "d4": "#151922",
    "l1": "#333a49", "l2": "#3a4252", "l3": "#454e60",
    "b1": "#4a4238", "b2": "#5f5238", "b3": "#7c6a40", "a1": "#4b3a34", "a2": "#6a4a34",
    "s1": "#262c38", "s2": "#1f2530", "s3": "#191e28",
    # built things: line, deep, shade, mid, light, glint
    "w0": "#0c0f15", "w1": "#1d2330", "w2": "#2f384a", "w3": "#465066", "w4": "#66728a", "w5": "#94a0b6",
    "g1": "#57401f", "g2": "#8b6a2e", "g3": "#b9924a", "g4": "#e3c67c",
    # the raised floor of high ground, and the rock tops of pillars
    "h1": "#2c3342", "h2": "#394254", "h3": "#414b5f", "h4": "#4e596f",
    # the hull outside
    "o1": "#0a0d13", "o2": "#07090d", "o3": "#151a24", "o4": "#1c2330",
    # the enemy's rot in the floor round the nest
    "r1": "#2a2338", "r2": "#38274c", "r3": "#4f3268", "r4": "#5a7a3c",
}


class Slab:
    """A picture in tones: {(x, y): tone or "#rrggbb"}."""

    def __init__(self, w, h):
        self.w, self.h, self.px = w, h, {}

    def dot(self, tone, *pts):
        for x, y in pts:
            if 0 <= x < self.w and 0 <= y < self.h:
                self.px[int(x), int(y)] = tone
        return self

    def rect(self, tone, x0, y0, x1, y1):
        return self.dot(tone, *[(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)])

    def frame(self, tone, x0, y0, x1, y1):
        return self.rect(tone, x0, y0, x1, y0).rect(tone, x0, y1, x1, y1).rect(tone, x0, y0, x0, y1).rect(tone, x1, y0, x1, y1)

    def line(self, tone, a, b):
        n = max(1, math.ceil(max(abs(b[0] - a[0]), abs(b[1] - a[1]))))
        return self.dot(tone, *[(round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n)) for i in range(n + 1)])

    def ring(self, tone, cx, cy, r, w=1.0, keep=None):
        for y in range(self.h):
            for x in range(self.w):
                d = math.hypot(x - cx, y - cy)
                if r - w / 2 <= d < r + w / 2 and (keep is None or keep(math.atan2(y - cy, x - cx))):
                    self.px[x, y] = tone
        return self

    def rows(self, x, y, rows, keys):
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch in keys:
                    self.dot(keys[ch], (x + i, y + j))
        return self

    def groove(self, pts, dark="d2", light="l1"):
        """A cut line, lit on its lower right."""
        for a, b in zip(pts, pts[1:]):
            n = max(1, int(max(abs(b[0] - a[0]), abs(b[1] - a[1]))))
            for i in range(n + 1):
                x, y = round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n)
                if (x + 1, y + 1) not in self.px:
                    self.dot(light, (x + 1, y + 1))
                self.dot(dark, (x, y))
        return self

    def turned(self):
        q = Slab(self.h, self.w)
        q.px = {(y, x): t for (x, y), t in self.px.items()}
        return q

    def flip(self, x=False, y=False):
        q = Slab(self.w, self.h)
        q.px = {(self.w - 1 - i if x else i, self.h - 1 - j if y else j): t for (i, j), t in self.px.items()}
        return q

    def image(self, cell):
        im = Image.new("RGBA", (cell, cell))
        for (x, y), t in self.px.items():
            if 0 <= x < cell and 0 <= y < cell:
                im.putpixel((x, y), rgb(TONES.get(t, t)))
        return im


def deck(name, cell, sets, **info):
    """A sheet of floor pieces, a row to each set: art/rich/fx/<name>.png, read by view/rich_floor.gd."""
    fx.sheet(name, cell, [[{q: TONES.get(t, t) for q, t in s.px.items()} for s in v] for v in sets.values()], names=list(sets), counts=[len(v) for v in sets.values()], **info)


def slab(w, h, seed, rivets=True):
    """A floor plate: a lit edge, a dark seam, worn corners, scuffs and stains."""
    s = Slab(w, h)
    for x in range(w):
        for y, tone in ((0, "l2"), (h - 1, "d3"), (h - 2, "d1")):
            if not (tone == "l2" and rnd(x // 2, seed, 3) < 0.3):
                s.dot(tone, (x, y))
    for y in range(h):
        for x, tone in ((0, "l1"), (w - 1, "d3"), (w - 2, "d1")):
            if not (tone == "l1" and rnd(y // 2, seed, 4) < 0.3) and (x, y) not in s.px or tone == "d3":
                s.dot(tone, (x, y))
    s.dot("d3", (0, 0), (w - 1, 0), (0, h - 1)).dot("d4", (w - 1, h - 1)).dot("d1", (1, 0), (0, 1))
    if rivets:
        for x in (3, w - 5):
            for y in (3, h - 5):
                s.dot("l3", (x, y)).dot("d2", (x + 1, y + 1)).dot("d1", (x + 1, y), (x, y + 1))
    # Stains: soft-edged patches a shade darker, and a few bright scratches.
    for i in range(max(1, w * h // 300)):
        cx, cy, r = rnd(seed, i, 11) * w, rnd(seed, i, 12) * h, 2.0 + 3.5 * rnd(seed, i, 13)
        for y in range(2, h - 2):
            for x in range(2, w - 2):
                d = math.hypot((x - cx) * 0.8, y - cy) / r + 0.35 * rnd(x // 2, y, seed + i)
                if d < 0.8 and (x, y) not in s.px and not (d > 0.55 and (x + y) % 2):
                    s.dot("d1", (x, y))
    for i in range(max(1, w * h // 380)):
        x, y, n = 3 + int(rnd(seed, i, 21) * (w - 8)), 3 + int(rnd(seed, i, 22) * (h - 7)), 2 + int(rnd(seed, i, 23) * 3)
        for k in range(n):
            q = (x + k, y - (k // 2 if i % 2 else 0))
            if q not in s.px:
                s.dot("l1", q)
    return s


def crack(s, x, y, a, n, seed):
    pts = [(x, y)]
    for i in range(n):
        a += (rnd(seed, i, 31) - 0.5) * 1.5
        x, y = x + 2.6 * math.cos(a), y + 2.6 * math.sin(a)
        pts.append((x, y))
        if i in (2, 4):
            b = a + (1.1 if rnd(seed, i, 32) > 0.5 else -1.1)
            s.groove([(x, y), (x + 3 * math.cos(b), y + 3 * math.sin(b))], "d2")
    return s.groove(pts, "d3")


def slabs():
    big = [slab(32, 32, i) for i in range(12)]
    crack(big[1], 0, 9, 0.5, 8, 1)
    crack(big[2], 31, 20, 2.7, 9, 5)
    big[3].frame("d2", 6, 6, 25, 25).frame("l1", 7, 7, 26, 26).frame("d2", 6, 6, 25, 25)
    b = big[4]  # a wheel cut in the stone
    b.ring("l1", 16.2, 16.2, 9.5).ring("d2", 15.5, 15.5, 9.5).ring("d2", 15.5, 15.5, 3.2)
    for i in range(8):
        a = i * math.pi / 4
        b.groove([(15.5 + 4.5 * math.cos(a), 15.5 + 4.5 * math.sin(a)), (15.5 + 8 * math.cos(a), 15.5 + 8 * math.sin(a))], "d2")
    b = big[5]  # grip plate
    for y in range(5, 27, 3):
        for x in range(5 + (y // 3 % 2) * 2, 27, 4):
            b.dot("l2", (x, y)).dot("d2", (x + 1, y + 1)).dot("l1", (x + 1, y))
    b = big[6]  # ribs
    for y in range(7, 26, 4):
        b.rect("d2", 5, y, 26, y).rect("l1", 5, y + 1, 26, y + 1)
    b = big[7]  # four pointed leaves
    for sx, sy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        for t in range(9):
            w = 3.6 * math.sin(math.pi * min(1.0, (t + 0.6) / 9.0)) ** 0.8
            for e in (-w, w):
                p = (15.5 + sx * (t + 1.5) + sy * e, 15.5 + sy * (t + 1.5) + sx * e)
                b.dot("l1", (round(p[0]) + 1, round(p[1]) + 1)).dot("d2", (round(p[0]), round(p[1])))
    b.dot("b2", (15, 15), (16, 16), (15, 16), (16, 15))
    b = big[8]  # a broken corner, wires below
    for y in range(18, 31):
        for x in range(17, 31):
            if (x - 17) + (y - 18) * 1.1 > 11 + 3 * rnd(x // 2, y // 3, 8):
                b.dot("d3", (x, y))
    for y in range(18, 31):
        for x in range(17, 31):
            if b.px.get((x, y)) == "d3" and b.px.get((x - 1, y - 1)) != "d3" and (x - 1, y - 1) in b.px or (b.px.get((x, y)) == "d3" and (x, y - 1) not in b.px):
                b.dot("d4", (x, y))
    b.line("b1", (21, 30), (30, 23)).line("l2", (24, 30), (30, 27)).dot("a2", (27, 25))
    b = big[9]  # a drain
    b.ring("d3", 15.5, 15.5, 6.6).ring("l2", 15.5, 15.5, 5.6)
    for y in range(11, 21, 2):
        for x in range(10, 22):
            if math.hypot(x - 15.5, y - 15.5) < 4.9:
                b.dot("d3", (x, y))
    long = [slab(32, 16, 40 + i) for i in range(8)]
    crack(long[1], 6, 0, 1.0, 5, 3)
    for x in range(8, 25, 4):  # a vent
        long[2].rect("d3", x, 5, x + 1, 10).rect("l2", x + 2, 5, x + 2, 10)
    long[3].rect("d2", 4, 7, 27, 7).rect("l1", 4, 8, 27, 8)
    long[4].frame("l1", 6, 5, 27, 12).frame("d2", 5, 4, 26, 11)
    for x in range(8, 25, 3):  # a line of script
        h = int(rnd(x, 4, 4) * 4)
        long[5].rect("d2", x, 5, x, 10).dot("d2", (x + 1, 5 + h), (x - 1, 9 - h)).dot("l1", (x + 1, 10 - h // 2))
    crack(long[6], 32, 5, 2.8, 6, 9)
    small = [slab(16, 16, 80 + i, i != 3) for i in range(8)]
    crack(small[1], 0, 4, 0.7, 5, 2)
    for i in range(5):  # a boss
        small[2].dot("d2", (7 - i, 3 + i), (8 + i, 3 + i), (7 - i, 12 - i), (8 + i, 12 - i))
    small[2].dot("l2", (7, 7)).dot("d3", (8, 8)).dot("l1", (8, 7), (7, 8))
    for y in (4, 7, 10):  # a grille
        small[3].rect("d3", 3, y, 12, y + 1).rect("l2", 3, y + 2, 12, y + 2)
    small[4].frame("l1", 4, 4, 12, 12).frame("d2", 3, 3, 11, 11)
    crack(small[5], 9, 15, -1.4, 4, 7)
    deck("deck_slab", 32, {"big": big, "wide": long, "tall": [q.turned() for q in long], "small": small}, tones={v[1:]: k for k, v in TONES.items()})


# Relic marks: our own signs, cut into a big plate.
MARKS = [
    [  # a lamp between wings
        "..........##..........",
        ".........#..#.........",
        "###......#..#......###",
        "#..##....####....##..#",
        ".#...##.##..##.##...#.",
        ".#.....##.##.##.....#.",
        "..#.##..#.##.#..##.#..",
        "..##..#.##..##.#..##..",
        "...#...#.####.#...#...",
        "....##..#.##.#..##....",
        "......##..##..##......",
        ".........####.........",
        "........#.##.#........",
        "..........##..........",
        "..........##..........",
        ".........#..#.........",
        "..........##..........",
    ],
    [  # a key through a gate
        "......##########......",
        "....##..........##....",
        "...#....######....#...",
        "..#....#......#....#..",
        "..#....#..##..#....#..",
        ".#.....#..##..#.....#.",
        ".#......######......#.",
        ".#........##........#.",
        ".#...###..##..###...#.",
        ".#..#...#.##.#...#..#.",
        ".#..#.....##.....#..#.",
        ".#........####......#.",
        ".#........##........#.",
        ".#........####......#.",
        ".####################.",
        "..#................#..",
        "..##################..",
    ],
    [  # an hourglass over the sun
        "...####........####...",
        "..#....########....#..",
        ".#..#..........#....#.",
        ".#.....########.....#.",
        "........#....#........",
        "...##....#..#....##...",
        ".....##...##...##.....",
        "..........##..........",
        ".....##...##...##.....",
        "...##....#..#....##...",
        "........#.##.#........",
        ".#.....#.####.#.....#.",
        ".#.....########.....#.",
        "..#....########....#..",
        "...####........####...",
    ],
]


def mark(rows, brass=False):
    s = slab(32, 32, 120 + len(rows) + brass)
    x0, y0 = (32 - len(rows[0])) // 2, (32 - len(rows)) // 2
    on = {(x0 + i, y0 + j) for j, r in enumerate(rows) for i, ch in enumerate(r) if ch == "#"}
    for x, y in on:
        if (x + 1, y + 1) not in on:
            s.dot("l1", (x + 1, y + 1))
    for x, y in on:
        s.dot("b2" if brass else "d2", (x, y))
    return s


def seal(v):
    """A floor seal six tiles wide, let into the middle of a room."""
    n, c = 96, 47.5
    s = Slab(n, n)

    def circle(r, dark="d2", light="l1"):
        s.ring(light, c + 0.8, c + 0.8, r)
        s.ring(dark, c, c, r)
    circle(46.0, "d3"); circle(43.5, "b2", "d1"); circle(33.5, "d2"); circle(31.5, "b1", "d1")
    count = (12, 16, 10)[v]
    for i in range(count * 2):  # the band between: spokes and small signs
        a = i * math.pi / count + math.pi / (2 * count)
        ca, sa = math.cos(a), math.sin(a)
        if i % 2 == 0:
            s.groove([(c + 35 * ca, c + 35 * sa), (c + 42 * ca, c + 42 * sa)])
        else:
            q = (c + 38.5 * ca, c + 38.5 * sa)
            for d in range(-2, 3):
                s.dot("d2", (round(q[0] + d * ca), round(q[1] + d * sa)))
            e = (i // 2 % 3 - 1) * 1.8
            s.dot("d2", (round(q[0] + e * ca - 1.6 * sa), round(q[1] + e * sa + 1.6 * ca))).dot("b2", (round(q[0]), round(q[1])))
    if v == 0:  # a rose of pointed leaves
        for i in range(12):
            a = i * math.pi / 6
            ca, sa = math.cos(a), math.sin(a)
            for t in range(60):
                k = t / 59.0
                w = 4.8 * math.sin(math.pi * k) ** 0.75
                for e in (-w, w):
                    r = 9 + 21 * k
                    s.dot("d2" if e < 0 else "d1", (round(c + r * ca - e * sa), round(c + r * sa + e * ca)))
        circle(8.0); circle(4.0, "b2", "d1")
    elif v == 1:  # a cog with an eye in it
        for i in range(360):
            a = i * math.pi / 180
            r = 27.5 if (a * 16 / (2 * math.pi)) % 1.0 < 0.5 else 23.5
            s.dot("d2", (round(c + r * math.cos(a)), round(c + r * math.sin(a))))
        circle(20.0)
        for i in range(80):
            k = i / 79.0
            for e in (-1, 1):
                s.dot("d2", (round(c - 16 + 32 * k), round(c + e * 9.5 * math.sin(math.pi * k))))
        circle(6.0, "b2", "d1"); s.ring("d3", c, c, 2.0, 2.0)
    else:  # a star of blades
        for i in range(16):
            a = i * math.pi / 8 - math.pi / 2
            r = 29 if i % 2 == 0 else 14
            b = a + math.pi / 8
            q = 14 if i % 2 == 0 else 29
            p0, p1 = (c + r * math.cos(a), c + r * math.sin(a)), (c + q * math.cos(b), c + q * math.sin(b))
            s.groove([p0, p1])
            s.groove([(c, c), p0], "d1")
        circle(9.0); circle(5.0, "b2", "d1")
    # Worn away in places, so no seal is whole.
    for q in list(s.px):
        if rnd(q[0] // 5, q[1] // 5, 50 + v) < 0.16 or rnd(q[0], q[1], 60 + v) < 0.06:
            del s.px[q]
    return s


def halo():
    """The ground a shrine heals: a ring of light and script, two and a half tiles out."""
    n, c = 96, 47.5
    s = Slab(n, n)
    s.ring("n1", c, c, 38.8, 1.4).ring("n2", c, c, 39.5, 1.0)
    s.ring("n1", c, c, 33.0, 1.0)
    for i in range(24):
        a = i * math.pi / 12
        ca, sa = math.cos(a), math.sin(a)
        for d in (-1, 0, 1):
            s.dot("n2" if i % 3 == 0 else "n1", (round(c + (36 + d) * ca), round(c + (36 + d) * sa)))
        if i % 3 == 0:
            for d in (-1, 1):
                s.dot("n1", (round(c + 36 * ca - d * sa), round(c + 36 * sa + d * ca)))
    for i in range(8):
        a = i * math.pi / 4 + math.pi / 8
        s.line("n1", (c + 16 * math.cos(a), c + 16 * math.sin(a)), (c + 31 * math.cos(a), c + 31 * math.sin(a)))
    s.ring("n1", c, c, 15.0, 1.0)
    return s


TONES["n1"], TONES["n2"] = "#2f5a48", "#3f8a62"


# Walls: the north side of a floor shows its face, the others only the top of the wall.
K = dict({str(i): "w%d" % i for i in range(6)}, a="g1", b="g2", c="g3", d="g4", o="#d14a17", O="#fb8a24", Q="#ffdd5c", W="#e6d2ae", V="#bd9f84", u="#165f86", U="#2aa2c0", Y="#64dcea",
         R="#77172f", S="#bd2d39", T="#ea5a47")
TOP = ["0000000000000000", "4454444444544444", "3333333333333333", "cbccbccbccbccbcc", "0000000000000000"]
FACES = [
    ["1222222212222222", "1222122212221222", "1221012212210122", "1210001212100012", "1210001312100013", "1210001312100013", "1210001312100013", "1210001312100013", "1333333313333333", "3333333333333333", "0000000000000000"],
    ["1222222222222222", "1222222112222222", "1222210000122222", "1222100300012222", "1221003330001222", "1221000300001322", "1221033333001322", "1221000300001322", "1221000300001322", "3333333333333333", "0000000000000000"],
    ["1222222222222221", "1233333333333321", "1444444544444441", "1333333333333331", "1111111111111111", "1222b222222b2221", "1223c322223c3221", "1444444444544441", "1111111111111111", "3333333333333333", "0000000000000000"],
    ["1222221111222222", "1222110000112222", "1221000WW0001222", "122100WWWW001222", "122100W00W001322", "1221000WW0001322", "1221O00VV00O1322", "1221W0abba0W1322", "1221V0abba0V1322", "3333333333333333", "0000000000000000"],
    ["1222222222222222", "1223333333332222", "122300u0U0u32222", "12230U0u0U032222", "122300U0Y0032222", "12230u0U0u032222", "1223333333332222", "1222212121222222", "1222212121222222", "3333333333333333", "0000000000000000"],
    ["1222bccccccb2222", "1222RSSSSSTR2222", "1222RSSSSSTR2222", "1222RSScdSTR2222", "1222RScddcTR2222", "1222RSScdSTR2222", "1222RSScdSTR2222", "1222RSSSSSTR2222", "12221RS1RST12222", "3333333333333333", "0000000000000000"],
]
RIB = [
    "0000000000000000", "4454055555504444", "3333044444403333", "cbcc0cddddc0bccb", "0000033333300000",
    "1222144333312222", "1222140Q03312222", "122214OQO3312222", "122214OOo3312222", "1222140o03312222",
    "1222143b33212222", "1222143333212222", "1222143333212222", "1222144333212222", "3330454444320333", "0000000000000000",
]


def walls():
    faces = [Slab(16, 16).rows(0, 0, TOP + f, K) for f in FACES]
    for i, f in enumerate(faces):  # soot and chips
        for y in range(5, 14):
            for x in range(16):
                if f.px[x, y] == "w2" and rnd(x // 2, y // 2, 70 + i) < 0.14:
                    f.px[x, y] = "w1"
    rib = Slab(16, 16).rows(0, 0, RIB, K)
    # The wall's top along a floor's south, west and east sides; brass nearest the floor.
    south = Slab(16, 16).rows(0, 0, ["0" * 16, "cbccbccbccbccbcc", "4444544444445444", "3333333333333333", "2222222222222222", "0" * 16], K)
    west = Slab(16, 16)
    east = Slab(16, 16)
    for y in range(16):
        west.dot("w0", (10, y), (15, y)).dot("w4" if y % 9 else "w5", (11, y)).dot("w3", (12, y)).dot("w2", (13, y)).dot("g2" if y % 3 == 1 else "g3", (14, y))
        east.dot("w0", (0, y), (5, y)).dot("g2" if y % 3 == 1 else "g3", (1, y)).dot("w4" if y % 9 else "w5", (2, y)).dot("w3", (3, y)).dot("w2", (4, y))
    stud = ["0000000", "0455430", "0544330", "05cd320", "04cb320", "0332210", "0000000"]
    # Where two walls meet: a capped post. Named by where the corner cell lies from the floor.
    post = {}
    for name, x, y in (("nw", 9, 0), ("ne", 0, 0), ("sw", 9, 0), ("se", 0, 0)):
        q = Slab(16, 16)
        if name[0] == "n":
            (west if name == "nw" else east).px  # the side wall runs on up behind the face
            for (i, j), t in (west if name == "nw" else east).px.items():
                if j >= 1:
                    q.px[i, j] = t
        post[name] = q.rows(x, y, stud, K)
    # The outside of the hull below a south wall: ribs, and lit windows here and there.
    hull = []
    for v in range(4):
        h = Slab(16, 16)
        for y in range(6, 16):
            for x in range(16):
                t = "w1"
                if x % 8 == 0:
                    t = "w0"
                elif x % 8 == 1:
                    t = "w2"
                elif y in (6, 11):
                    t = "w0"
                elif y == 7:
                    t = "w2"
                # It drops away into the dark.
                if y >= 12 and (BAYER[y % 4][x % 4] / 16.0) < (y - 11) / 5.0:
                    continue
                h.dot(t, (x, y))
        for x in ((3, 5), (12,), (), (4, 11, 13))[v]:
            h.dot("#ffc75a", (x, 8)).dot("#d14a17", (x, 9))
        hull.append(h)
    deck("deck_wall", 16, {"face": faces, "rib": [rib], "s": [south], "w": [west], "e": [east], "nw": [post["nw"]], "ne": [post["ne"]], "sw": [post["sw"]], "se": [post["se"]], "hull": hull,
        "top": tops(), "sky": sky(), "shade": shades(), "sill": sills(), "lane": lanes()})


BAYER = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))


def tops():
    """What stands inside a room is solid: its top is plated."""
    out = []
    for v in range(4):
        s = Slab(16, 16).rect("h1", 0, 0, 15, 15)
        s.rect("h2", 0, 0, 14, 0).rect("h2", 0, 0, 0, 14).rect("w1", 15, 0, 15, 15).rect("w1", 0, 15, 15, 15)
        if v == 1:
            for y in range(4, 12, 2):
                s.rect("w1", 4, y, 11, y).rect("h2", 4, y + 1, 11, y + 1)
        elif v == 2:
            s.frame("h3", 4, 4, 12, 12).frame("w1", 3, 3, 11, 11)
        elif v == 3:
            s.ring("h3", 8, 8, 4.5).ring("w1", 7.5, 7.5, 4.5).dot("g2", (7, 7), (8, 7), (7, 8), (8, 8))
        for x, y in ((2, 2), (12, 2), (2, 12), (12, 12)):
            s.dot("h4", (x, y))
        out.append(s)
    return out


def sky():
    """The hull round the rooms, seen from above: plates, ducts and vents that thin out to nothing."""
    out = []
    for v in range(8):
        s = Slab(16, 16)
        if v in (0, 1, 2, 3):
            s.rect("o1", 0, 15, 15, 15).rect("o1", 15, 0, 15, 15).rect("o3", 0, 0, 14, 0)
        if v == 1:
            for x in (4, 7, 10):
                s.rect("o2", x, 4, x, 11).rect("o3", x + 1, 4, x + 1, 11)
        if v == 2:
            s.rect("o3", 0, 6, 15, 6).rect("o1", 0, 7, 15, 8).rect("o2", 0, 9, 15, 9).rect("o4", 5, 5, 6, 9).dot("o2", (7, 9))
        if v == 3:
            s.frame("o1", 3, 3, 12, 12).dot("o4", (4, 4), (11, 4), (4, 11), (11, 11))
        if v == 4:
            s.rect("o1", 15, 0, 15, 15).dot("o3", (3, 5), (9, 11))
        if v == 5:
            s.dot("o3", (6, 3), (12, 9)).dot("o1", (2, 12), (10, 6))
        if v == 6:
            s.dot("o4", (8, 8))
        out.append(s)
    return out


def shades():
    """Shadows a wall drops on the floor beside it (under the face, right of a west wall), and the dark
    that gathers outside a wall: three depths, thinned at their edge."""
    top = Slab(16, 16)
    for x in range(16):
        top.dot("s3", (x, 0)).dot("s2", (x, 1), (x, 2)).dot("s1", (x, 3))
        if x % 2:
            top.dot("s1", (x, 4))
    left = Slab(16, 16)
    for y in range(16):
        left.dot("s2", (0, y)).dot("s1", (1, y))
        if y % 2:
            left.dot("s1", (2, y))
    deep = []
    for v in range(4):  # thinning toward the south, north, east, west
        q = Slab(16, 16)
        for y in range(16):
            for x in range(16):
                k = (y, 15 - y, x, 15 - x)[v]
                if BAYER[y % 4][x % 4] >= k:
                    q.dot("s2", (x, y))
        deep.append(q)
    return [top, left] + deep


def sills():
    """The step between a hall and a room (its left edge, then its right), and hall floor."""
    a = Slab(16, 16)
    a.rect("d3", 0, 0, 0, 15).rect("l2", 1, 0, 1, 15).rect("d1", 2, 0, 5, 15).rect("d3", 6, 0, 6, 15).rect("l1", 7, 0, 7, 15)
    for y in range(16):
        for x in range(2, 6):
            if (x + y) % 6 < 3:
                a.dot("b1", (x, y))
    b = a.flip(x=True)
    b.px = {(x, y): {"l2": "l1", "l1": "d1"}.get(t, t) for (x, y), t in b.px.items()}
    out = [a, b]
    for v in range(3):  # a grating along the hall's sides
        g = Slab(16, 16)
        g.rect("d3", 0, 2, 15, 2).rect("d3", 0, 12, 15, 12).rect("l1", 0, 13, 15, 13)
        for x in range(0, 16, 2):
            if not (v == 1 and x in (6, 8)) and not (v == 2 and x > 11):
                g.rect("d2", x, 4, x, 10)
                g.rect("l1", x + 1, 4, x + 1, 10)
        out.append(g)
    return out


def lanes():
    """Two brass lines let into the floor along the middle row, and the plates between them."""
    out = []
    for v in range(3):
        s = Slab(16, 16)
        for y in (1, 14):
            for x in range(16):
                if rnd(x // 3, y, 90 + v) > 0.18:
                    s.dot("b2", (x, y)).dot("d2", (x, y - 1))
        if v == 0:
            s.dot("b3", (7, 1), (8, 1), (7, 14), (8, 14)).dot("b2", (7, 2), (8, 2), (7, 13), (8, 13))
        if v == 2:
            s.groove([(5, 5), (8, 8), (5, 11)], "d2").groove([(9, 5), (12, 8), (9, 11)], "d1")
        out.append(s)
    return out


# --- artifacts: relics that stand on the pads of the artifact room ----------------------------------
# 20 px canvas, the relic in columns 2..17 with its feet on row 18, up to 19 rows tall. Slots are 16 px
# apart, so a relic may lean over the one behind it but not over its neighbours.
RAMPS["amber"] = ["#3d1a0c", "#8a3d10", "#d0711a", "#f9ab37", "#ffdf86", "#fffbe0"]
RAMPS["teal"] = ["#0b2a2c", "#135653", "#1f8a7c", "#3fbfa2", "#93ebc9", "#effff5"]


def plinth3(f, ramp="stone", trim="gold", x0=2, x1=17, y=16):
    """A low step: lit top face, trimmed front."""
    n = x1 - x0 + 1
    f.dot(ramp, 4, *[(x, y) for x in range(x0 + 1, x1)]); f.dot(ramp, 3, (x0, y), (x1, y))
    f.dot(ramp, 3, *[(x, y + 1) for x in range(x0, x1 + 1)]); f.dot(ramp, 4, (x0, y + 1))
    f.dot(ramp, 2, *[(x, y + 2) for x in range(x0, x1 + 1)]); f.dot(ramp, 1, (x1, y + 1), (x1, y + 2))
    if trim:
        f.dot(trim, 3, *[(x, y + 1) for x in range(x0 + 2, x1 - 1, n // 4)])


def coin3(f, x, y, lit=3):
    f.g(x, y, [".45.", "4%d43" % lit, ".32."], "gold")


def smoke3(f, x, y, k, ramp="smoke", n=6):
    """One puff that climbs, swells and breaks up over `n` frames."""
    k %= n
    px, py = round(x + 0.7 * math.sin(k * 1.3 + x)), y - round(k * 1.3)
    if k < 2:
        f.dot(ramp, 4, (px, py)); f.dot(ramp, 3, (px + 1, py))
    elif k < 4:
        f.g(px - 1, py - 1, [".4.", "343", ".2."], ramp)
    elif k == 4:
        f.dot(ramp, 3, (px - 1, py), (px + 1, py - 1))


def a_mint(k):
    """A coin press: a skull mask swallows ore, the ram comes down, a new coin jumps out."""
    f = Fig()
    r = (0, 0, 2, 3, 1, 0)[k]
    plinth3(f, "stone")
    f.box(3, 6, 5, 15, "steel", 2, 4); f.box(14, 6, 16, 15, "steel", 1, 3)
    f.g(8, 7 + r, ["2344", "2344", "1233"], "iron"); f.g(7, 10 + r, ["ghiijh", "123344"], "steel", "gold", "gold", rim=True)
    f.g(6, 14, ["23344432", "12222221"], "iron", rim=True)
    f.g(2, 4, ["hiiijiiiijiiiihh", "2334444444444332", "1222222222222221"], "steel", "gold", "gold", rim=True)
    f.g(6, -1, [".344445.", "34444455", "3##44##4", "3##44##4", "23422443", ".3#3#34.", ".2#2#23."], "bone", rim=True)
    f.dot("ember", 5 if r else 4, (7, 1), (11, 1)); f.dot("ember", 3, (8, 2), (12, 2))
    if r < 3:
        f.dot("gold", 5 if k == 4 else 4, (9, 13), (10, 13)); f.dot("gold", 3, (8, 13), (11, 13))
    if r == 3:
        f.dot("ember", 5, (5, 12), (14, 11), (4, 14)); f.dot("ember", 4, (13, 13), (6, 11))
    if k in (4, 5, 0):
        f.paint({(14 + (k == 0), 13 - (k == 5) * 2 + i): ("gold", 5 - i) for i in range(2)}, True)
    f.g(13, 14, [".454", "3433", "2322"], "gold", rim=True); f.g(2, 15, ["454", "343", "232"], "gold", rim=True)
    return f


def a_purse(k):
    """A fat purse, chained and clasped, that shifts as if it were asleep on its gold."""
    f = Fig()
    b = (0, 0, 1, 1)[k]
    plinth3(f, "iron", None)
    f.ball(9.5, 11.0 - b * 0.5, 7.4, 5.8 + b * 0.5, "red", lo=1, hi=4)
    f.g(7, 1 - b, ["4.35.4", "343443", ".2332.", "hiijjh", ".1221."], "red", "gold", "gold", rim=True)
    f.limb([(3, 8), (7, 10 - b), (12, 10 - b), (16, 7)], "gold", 1)
    f.dot("gold", 5, (5, 9 - b), (14, 8)); f.dot("gold", 2, (4, 9), (8, 11 - b), (11, 11 - b))
    f.g(7, 8 - b, [".ijj.", "ihjii", "i##ih", "hihhg", ".hgg."], "red", "gold", "gold", rim=True)
    f.g(2, 15, [".4544", "343453", "2323232"], "gold", rim=True); f.g(12, 15, [".454..", "343543", "232322"], "gold", rim=True)
    f.dot("gold", 5, *(((4, 15), (15, 16)), ((13, 15),), ((3, 16), (16, 15)), ((6, 16),))[k])
    f.dot("red", 5, (5, 8 - b), (6, 7 - b))
    return f


def a_vault(k):
    """A reliquary: a round door of bolts that turn, an amber relic alight in its middle."""
    f = Fig()
    f.g(2, 1, [
        "....3444444.....",
        "..34445555444...",
        ".34444444444443.",
        "3333333333333332",
        "2344444444444421",
    ], "steel")
    f.box(2, 5, 17, 16, "navy", 1, 3)
    f.dot("steel", 4, *[(2, y) for y in range(5, 17)]); f.dot("steel", 2, *[(17, y) for y in range(5, 17)]); f.dot("steel", 3, *[(x, 17) for x in range(2, 18)]); f.dot("steel", 1, (3, 18), (4, 18), (5, 18), (14, 18), (15, 18), (16, 18))
    f.g(2, 4, ["hiijiihiijiihiih"], "steel", "gold", "gold")
    for y in (7, 11, 15):
        f.dot("gold", 3, (3, y), (16, y))
    f.ball(9.5, 11.2, 5.6, 5.4, "steel", lo=2, hi=4)
    f.ball(9.5, 11.2, 4.0, 3.9, "iron", lo=1, hi=3)
    for i in range(8):
        a = i * math.pi / 4 + k * math.pi / 24
        f.dot("gold" if i % 2 else "steel", 5 if i % 2 else 1, (round(9.5 + 4.9 * math.cos(a)), round(11.2 + 4.8 * math.sin(a))))
    g = (0, 1, 1, 1, 0, 0)[k]
    f.g(7, 8, ["..45..", ".3445.", "334454", "334444", "233443", ".2333.", "..22.."], "amber", rim=True)
    f.dot("amber", 5, (9, 9), (9, 10), (8, 10)); f.dot("amber", 4 + g, (10, 10), (10, 11), (9, 11))
    if g:
        f.dot("amber", 3, (6, 9), (13, 9), (6, 14), (13, 14)); f.dot("amber", 5, (9 + k % 2, 12))
    f.dot("gold", 5, (9, 0), (10, 0)); f.dot("gold", 4, (9, 1), (10, 1), (8, 1), (11, 1)); f.dot("gold", 3, (9, 2), (10, 2))
    return f


def a_forge(k):
    """A plasma forge: a horned furnace, white heat in its mouth, twin stacks smoking."""
    f = Fig()
    hot = (0, 1, 0, 2, 1, 0)[k]
    plinth3(f, "iron", None)
    f.box(3, 0, 5, 6, "iron", 2, 4); f.box(14, 1, 16, 6, "iron", 1, 3)
    f.dot("ember", 4, (4, 0), (3, 0)); f.dot("ember", 3, (5, 0), (14, 1), (15, 1), (16, 1))
    f.g(2, 4, [
        "...3344444433...",
        ".33444444444433.",
        "2344444444444332",
        "2333ghiijihg3322",
        "233gh######hg322",
        "233g########g322",
        "233g########g221",
        "223g########g221",
        "223g########g221",
        "222g########g211",
        "2221########1111",
        "1221########1111",
    ], "iron", "gold", "gold")
    for y in range(8, 16):
        for x in range(6, 14):
            if f.px.get((x, y)) == "#1a1420":
                d = math.hypot(x - 9.5, (y - 13.5) * 0.8) + 0.9 * math.sin(x * 1.7 + k * 2.1) * (y < 12)
                s = 5 if d < 1.8 + hot * 0.4 else 4 if d < 3.0 + hot * 0.3 else 3 if d < 4.2 else 2 if d < 5.2 else 1
                f.put(x, y, "ember", s)
    for x in (7, 10, 12):
        f.dot("iron", 1, (x, 14), (x, 15))
    f.dot("cyan", 5 if k % 2 else 4, (4, 9), (4, 11), (4, 13)); f.dot("cyan", 3 if k % 2 else 2, (15, 9), (15, 11), (15, 13))
    # the anvil in front, a blade on it
    f.g(10, 14, ["345555554", ".2233332.", "...232...", "..23332.."], "steel", rim=True)
    f.dot("ember", 5, (12, 13), (13, 13)); f.dot("ember", 4, (14, 13), (15, 13)); f.dot("ember", 3, (16, 13))
    smoke3(f, 4, -1, k); smoke3(f, 15, 0, k + 3)
    return f


def a_banner(k):
    """A war standard: a winged spear, a red cloth that rolls in the wind, oath papers at the foot."""
    f = Fig()
    t = 2 * math.pi * k / 6
    plinth3(f, "stone", "gold", 4, 15)
    f.box(9, 2, 10, 16, "wood", 2, 4)
    f.g(3, 1, ["hijjjiiiiiihhg"], "steel", "gold", "gold", rim=True)
    for x in range(4, 16):
        u = (x - 4) / 11.0
        wave = math.sin(t - u * 5.0)
        drop = round(12 + 1.1 * math.sin(t - u * 4.0 - 1.2) - (2 if 8 <= x <= 11 else 0) + (1 if x in (5, 14) else 0))
        for y in range(2, drop + 1):
            v = (y - 2) / 10.0
            fold = math.sin(t - u * 5.0 - v * 2.0)
            f.put(x, y, "red", 4 if fold > 0.72 else 3 if fold > -0.1 else 2 if fold > -0.8 else 1)
        f.put(x, drop, "gold", 4 if wave > 0 else 3)
    dy = round(0.6 * math.sin(t - 2.5))
    f.g(6, 3 + dy, ["...jj...", ".i.ii.i.", "..iiii..", "jiiijiij", "..iiii..", ".h.hh.h.", "...hh..."], "steel", "gold", "gold")
    f.g(5, -3, ["....45....", "3...45...5", "443.45.454", ".34444543.", "...3ii3..."], "steel", "gold", "gold", rim=True)
    s = round(math.sin(t - 1.0))
    f.g(5, 13, ["34", "44", "#4", "44"], "bone", rim=True); f.g(12 + (s > 0), 14, ["44", "4#", "34"], "bone", rim=True)
    f.dot("red", 3, (5, 13), (13, 14))
    return f


def a_drum(k):
    """A great drum, laced in gold; two iron arms beat it in turn and the rune on its skin answers."""
    f = Fig()
    f.g(3, 15, ["12222222222221", ".111222222111.", "3441......2331", "2221......1221"], "iron")
    for y in range(8, 16):
        w = 7.0 if y < 14 else 6.0
        for x in range(2, 18):
            u = (x - 9.5) / w
            if abs(u) <= 1:
                f.put(x, y, "red", 4 if -0.7 < u < -0.35 else 3 if u < 0.2 else 2 if u < 0.7 else 1)
    for x in (3, 7, 11, 15):  # lacing
        f.dot("gold", 4, (x, 11), (x, 12), (x + 1, 13)); f.dot("gold", 2, (x + 2, 14), (x + 1, 14))
    f.dot("gold", 3, *[(x, 15) for x in range(4, 16)]); f.dot("gold", 4, (5, 15), (8, 15))
    f.ball(9.5, 7.8, 7.6, 3.3, "gold", lo=2, hi=3)
    f.ball(9.5, 7.2, 6.8, 2.7, "bone", lo=4, hi=4)
    glow = 4 if k in (0, 3) else 3 if k in (1, 4) else 1
    f.dot("ember", glow, (9, 6), (10, 6), (8, 7), (11, 7), (9, 8), (10, 8), (6, 7), (13, 7))
    if k in (0, 3):
        f.dot("ember", 5, (9, 7), (10, 7)); f.dot("bone", 5, (4, 6), (15, 6), (6, 9), (13, 9))
    for side, lift in ((-1, (0, 1, 3, 4, 4, 2)[k]), (1, (4, 4, 2, 0, 1, 3)[k])):
        x = 9.5 + side * 7.0
        hx, hy = 9.5 + side * (3.0 + lift * 0.35), 5.0 - lift * 1.4
        f.limb([(x, 13), (x + side * 0.5, 7), (x - side * 0.5, 4 - lift * 0.8), (hx, hy)], "iron", 1, 0)
        f.ball(x + side * 0.4, 7, 1.0, 1.0, "gold", lo=3, hi=4)
        f.ball(hx, hy, 1.9, 1.6, "steel", lo=2, hi=5)
    return f


def a_barracks(k):
    """A drop pod just down: petal doors open, blue light inside, a soldier waiting in each."""
    f = Fig()
    f.g(2, 15, ["..1222222221....", ".12222222222211.", "1111111111111111", "..11..1111..11.."], "iron")
    f.g(4, 0, [
        ".....45.....",
        "....3445....",
        "...344454...",
        "..23444443..",
        "..ghiijiih..",
        ".2333444432.",
        ".2ABBCCBBA2.".replace("A", "1").replace("B", "2").replace("C", "3"),
        ".23######32.",
        ".23######32.",
        ".22######32.",
        ".22######22.",
        ".22######22.",
        ".12######21.",
        ".12######21.",
        ".11######11.",
        ".11######11.",
    ], "blue", "gold", "gold")
    lit = (3, 4, 4, 3)[k]
    for y in range(7, 16):
        for x in range(7, 13):
            f.put(x, y, "cyan", lit - 1 if y < 9 else 2 if (x + y + k) % 5 else 3)
    f.g(8, 8 - (k == 2), [".345.", "23445", "2#cd4", ".233.", "34443", "23i42", "2333.", ".2.2."], "steel", "cyan", "gold", rim=True)
    # the doors, let down left and right
    f.g(0, 11, ["..34", ".344", ".233", "3443", "2332", "1221"], "blue", rim=True); f.g(16, 11, ["43..", "332.", "322.", "2432", "1322", ".121"], "blue", rim=True)
    f.dot("gold", 3, (2, 14), (17, 14), (1, 14), (18, 14))
    f.dot("red", 5 if k % 2 else 2, (9, -1), (10, -1)); f.dot("steel", 3, (9, 0), (10, 0))
    f.dot("ember", 3 - k % 2, (6, 18), (13, 18))
    smoke3(f, 3, 9, k, n=4); smoke3(f, 16, 9, k + 2, n=4)
    return f


def a_hospital(k):
    """A stasis tank: a soldier asleep in lit fluid, a heart that still beats, a red cross on the pump."""
    f = Fig()
    for y in range(3, 14):
        for x in range(4, 16):
            u = abs(x - 9.5)
            s = 5 if x == 5 and y < 11 else 4 if x in (6, 13) and y % 5 else 2 if u > 5 else 3
            if y > 11:
                s = max(2, s - 1)
            f.put(x, y, "teal", s)
    b = round(0.8 * math.sin(2 * math.pi * k / 6))
    f.g(7, 4 + b, [".111..", "11111.", "1111..", ".11...", "11111.", "111111", "1.1111", "..111.", "..1111", ".11.11"], "teal")
    f.dot("teal", 0, (8, 6 + b), (9, 6 + b), (10, 5 + b)); f.dot("teal", 2, (8, 4 + b), (7, 5 + b), (8, 8 + b))
    f.dot("red", (5, 4, 2, 4, 2, 2)[k], (10, 9 + b)); f.dot("red", (4, 3, 1, 3, 1, 1)[k], (9, 9 + b))
    f.limb([(11, 6 + b), (13, 5), (13, 3)], "white", 1, 1, rim=False)
    for i in range(4):
        y = 13 - (k * 2 + i * 3) % 11
        f.dot("teal", 5, ((6, 14, 12, 7)[i] - (y // 3) % 2, y))
    f.g(3, 0, ["..3455555543..", ".234444444442.", "23333333333332", "1ghiijiiihhgg1"], "white", "gold", "gold", rim=True)
    f.dot("teal", 5 if k % 3 else 3, (9, -1), (10, -1))
    f.g(3, 13, ["gghiijiiihhggf", "34444444444432", "34444444444432", "23333333333332", "12222222222221", "11111111111111"], "white", "gold", "gold", rim=True)
    f.g(7, 13, ["..44..", "344443", "233332", "..33.."], "red", rim=False)
    f.dot("grace", 5 if k % 2 else 3, (5, 15)); f.dot("ember", 4 if k % 2 else 2, (14, 15)); f.dot("steel", 1, (5, 16), (14, 16))
    f.limb([(3, 13), (3, 3)], "steel", 1, 0); f.limb([(16, 13), (16, 3)], "steel", 1, 1)
    return f


def a_spring(k):
    """A healing font: light wells up round a kneeling cherub-winged jar and spills over two basins."""
    f = Fig()
    f.g(2, 13, [
        ".33444444444433.",
        "3422222222222243",
        "2344444444444432",
        ".12333333333321.",
        "..122222222221..",
        "...1111111111...",
    ], "stone")
    for x in range(4, 16):
        f.put(x, 14, "grace", (5, 4, 3, 4)[(x + k) % 4])
        f.put(x, 13, "grace", (3, 4, 4, 3)[(x + k * 2) % 4]) if 5 <= x <= 14 else None
    f.box(8, 9, 11, 13, "stone", 2, 4)
    f.g(4, 7, [".334444444.", "33444444443", ".122222221."], "stone", rim=True)
    for x in range(5, 14):
        f.put(x, 7, "grace", (5, 4, 4, 3)[(x * 3 + k) % 4])
    for x, y0 in ((4, 9), (14, 9)):  # two thin falls
        for y in range(y0, 14):
            f.put(x, y, "grace", 5 if (y + k * 2) % 4 == 0 else 4 if (y + k * 2) % 4 < 3 else 3)
    # the heart of it: a crystal flame with wings of water
    h = (0, 1, 1, 0, -1, -1)[k]
    f.g(7, -1 - (h > 0), [
        "...5..",
        "..45..",
        "..455.",
        ".34554",
        ".34554",
        "234454",
        "233443",
        ".2333.",
    ], "grace", rim=True)
    f.g(3, 2 + (h < 0), ["4...", "44..", "3443", ".333"], "ice"); f.g(13, 2 + (h < 0), ["...4", "..45", "3444", "333."], "ice")
    for i in range(3):
        y = 5 - (k + i * 2) % 6
        f.dot("grace", 5, ((5, 14, 12)[i], y - 2 * (i == 1)))
    f.dot("gold", 4, (3, 15), (9, 15), (10, 15), (16, 15)); f.dot("gold", 3, (6, 16), (13, 16))
    return f


def a_idol(k):
    """A hero in gold, sword high, a halo that turns behind the helm."""
    f = Fig()
    plinth3(f, "stone", None, 3, 16)
    f.g(7, 17, ["ghiihg"], "stone", "gold", "gold")
    for i in range(16):
        a = i * math.pi / 8 + k * math.pi / 24
        f.dot("fire", 4 if i % 2 else 3, (round(8.5 + 5.0 * math.cos(a)), round(3.0 + 5.0 * math.sin(a))))
        if i % 4 == 0:
            f.dot("fire", 5, (round(8.5 + 6.2 * math.cos(a)), round(3.0 + 6.2 * math.sin(a))))
    f.g(4, 0, [
        "............",
        "..34445.....",
        ".3444445....",
        ".34####4....",
        ".344#344....",
        "..23333.....",
        ".34454444445",
        "344544543443",
        "3432434.....",
        "3421443.....",
        "233.3344....",
        "23..34544...",
        "2..344344...",
        "...343.443..",
        "...343..343.",
        "..2343..3443",
    ], "gold", rim=True)
    f.dot("cyan", 5, (9, 3)); f.dot("cyan", 3, (8, 3))
    f.g(13, -3, [".5.", "45.", "453", "453", "453", "453", "453", "453"], "white", rim=True)
    f.g(12, 5, ["ghijh"], "white", "red", "red", rim=True); f.dot("gold", 4, (14, 6), (14, 7)); f.dot("gold", 3, (13, 6), (13, 7))
    f.g(2, 8, ["244", "2c4", "ccc", "2c4", ".24", "..2"], "steel", "red", rim=True)
    g = k * 3 - 2  # a glint that runs down the figure
    for (x, y), c in list(f.px.items()):
        if isinstance(c, tuple) and c[0] == "gold" and c[1] in (3, 4) and x + y == g + 6:
            f.px[x, y] = ("gold", 5)
    f.dot("white", 5, (14, -3 + k))
    return f


def a_hourglass(k):
    """An hourglass of light: a violet frame, sand that shines as it falls and never runs out."""
    f = Fig()
    f.g(3, -1, ["..3445544332..", ".344444444433.", "gghhiiijiihhgg", ".122222222221."], "purple", "gold", "gold")
    f.g(3, 15, [".344444444433.", "gghhiiijiihhgg", ".233333333332.", "..1222222221.."], "purple", "gold", "gold")
    for x in (3, 15):
        f.box(x, 3, x + 1, 14, "purple", 1, 4)
        f.dot("gold", 4, (x, 8), (x + 1, 8)); f.dot("gold", 2, (x, 9), (x + 1, 9))
    for y in range(3, 15):
        u = abs(y - 8.5)
        w = min(4.4, 0.7 + max(0.0, u - 0.6) * 1.25)
        for x in range(5, 15):
            d = abs(x - 9.5)
            if d > w + 0.2:
                continue
            edge = d > w - 0.8
            if y < 8:  # above: a bowl of light, sinking in the middle
                full = y >= 5 + (d < 1.5) * (1 + k // 3)
            else:
                full = y >= 14 - (2.6 + k * 0.3) + d * 0.9
            f.put(x, y, "cyan" if full else "ice", (4 if (x + y + k) % 3 else 5) if full else (4 if edge else 1 if y < 8 else 0) if not (edge and x < 9) else 5)
    for y in range(7, 13):
        f.put(9 + (y + k) % 2, y, "cyan", 5)
    f.dot("cyan", 5, (9, 8), (10, 8), (9, 9))
    f.dot("white", 5, (6, 4), (6, 5), (7, 12))
    f.dot("bone", 4, (9, 0), (10, 0)); f.dot("cyan", 5, *(((9, -2), (10, -2)), ((9, -2),), ((10, -2), (11, -3)), ((10, -2),), ((9, -2), (8, -3)), ((9, -2),))[k])
    return f


def a_workshop(k):
    """A bench with a gun half built and a robot arm that never stops welding it."""
    f = Fig()
    f.g(2, 12, [
        "3444444444444443",
        "ghghghghghghghgh",
        "1222222222222221",
        ".34..222222..33.",
        ".23..1ab1ab..22.",
        ".23..222222..22.",
        ".12..111111..11.",
    ], "iron", "ember", "amber")
    # the gun on the bench
    f.g(8, 8, ["....3444", ".3445555", "23ij2222", "2333....", "1222...."], "steel", "cyan", "gold", rim=True)
    # the arm: a base, two links, a torch
    tx, ty = ((13, 6), (12, 6), (11, 7), (10, 7), (11, 6), (12, 5))[k]
    ex, ey = 4.5 + (tx - 11) * 0.3, 0.5 + (ty - 6) * 0.4
    f.g(2, 9, [".344.", "23443", "12332"], "amber", rim=True)
    f.limb([(4, 9), (ex, ey)], "amber", 3, 0)
    f.limb([(ex, ey), (tx - 1, ty - 4)], "amber", 2, 0)
    f.ball(ex, ey, 1.8, 1.8, "iron", lo=2, hi=5); f.dot("cyan", 5, (round(ex), round(ey)))
    f.limb([(tx - 1, ty - 4), (tx, ty)], "steel", 2, 0)
    if k % 3 != 2:
        f.dot("white", 5, (tx, ty + 1), (tx + 1, ty + 1)); f.dot("cyan", 5, (tx - 1, ty + 1), (tx, ty + 2), (tx + 2, ty + 1)); f.dot("cyan", 4, (tx + 1, ty), (tx + 1, ty + 2))
        f.dot("ember", 5, (tx + 3, ty - 1), (tx - 2, ty)); f.dot("ember", 4, (tx + 2 + k % 2, ty + 3), (tx - 2, ty + 3))
    f.g(14, 9, ["45", "34", "23"], "red", rim=True)
    return f


def a_cannon(k):
    """A bastion gun: a barrel as thick as a tower, laid on the horizon, its breech glowing."""
    f = Fig()
    glowing = (3, 4, 5, 4)[k]
    plinth3(f, "stone", None)
    f.g(3, 13, [".3444444444443", "23444444444443", "12222222222221"], "iron")
    # barrel, along a rising diagonal, in bands
    ca, sa = math.cos(math.radians(-42)), math.sin(math.radians(-42))
    for y in range(-3, 17):
        for x in range(1, 19):
            u, v = (x - 6.5) * ca + (y - 11.0) * sa, -(x - 6.5) * sa + (y - 11.0) * ca
            half = 3.9 if u < 2.5 else 3.2 if u < 10.5 else 3.9
            if not (-4.2 <= u <= 13.4) or abs(v) > half:
                continue
            if u < -2 and abs(v) > 3.4 - (-2 - u):
                continue
            w = v / half
            s = 5 if -0.72 < w < -0.45 else 4 if w < -0.1 else 3 if w < 0.35 else 2 if w < 0.75 else 1
            ramp = "gold" if 2.0 <= u < 3.0 or 9.6 <= u < 10.4 else "red" if 3.9 <= u < 5.6 else "steel"
            if u > 12.3:
                ramp, s = ("iron", 0) if abs(v) < 2.3 else ("steel", 5 if v < 0 else 3)
            f.put(x, y, ramp, s)
    f.dot("ember", glowing, (15, 2), (16, 2), (15, 1), (16, 1)); f.dot("ember", max(1, glowing - 2), (14, 1), (15, 0), (16, 3))
    # the cradle and the breech wheel
    f.ball(6.5, 12.5, 3.1, 3.1, "iron", lo=2, hi=4)
    f.ball(6.5, 12.5, 1.7, 1.7, "ember", lo=glowing - 1, hi=glowing)
    f.g(10, 11, ["343", "233", "222", "121"], "iron", rim=True)
    f.g(12, 13, [".44.", "3hh4", "2333"], "red", "gold", "gold", rim=True)
    if k == 2:
        f.dot("ember", 4, (17, 0), (17, -1)); f.dot("ember", 3, (18, -2))
    return f


def a_mason(k):
    """A stone-cutting servitor: a hood, one lit eye, a saw for a hand, dust off the block."""
    f = Fig()
    f.g(8, 10, [
        ".344444443",
        "3444445443",
        "2333333332",
        "2323323322",
        "2333332332",
        "1222222221",
        "2332333222",
        "1222222221",
        "1111111111",
    ], "sand")
    f.g(9, 7, [".3444443", "34444443", "23233232"], "sand", rim=True)
    # the body
    f.g(2, 1, [
        "..3444...",
        ".344445..",
        ".34####..",
        ".34####..",
        ".2344##..",
        "..2333...",
        ".344445..",
        "34444454.",
        "3443444..",
        "2343344..",
        "2333343..",
        "233h333..",
        "223i332..",
        "2232332..",
        "1222322..",
        "12223221.",
        "11.1221..",
        "11..11...",
    ], "red", "gold", "gold", rim=True)
    f.dot("cyan", 5, (8, 3)); f.dot("cyan", 3, (7, 3), (8, 4))
    # the saw arm and its blade
    sx, sy = (13, 6 + (0, 0, 1, 1, 1, 0)[k])
    f.limb([(7, 9), (10, 4), (sx, sy - 2)], "iron", 2, 0)
    f.ball(sx, sy, 3.2, 3.2, "steel", lo=3, hi=5)
    for i in range(6):
        a = i * math.pi / 3 + k * math.pi / 9
        f.dot("white", 4, (round(sx + 3.7 * math.cos(a)), round(sy + 3.7 * math.sin(a))))
    f.dot("gold", 4, (sx, sy)); f.dot("steel", 1, (sx - 1, sy + 1), (sx + 1, sy - 1))
    f.paint({(x, 10): ("sand", 1) for x in range(sx - 2, sx + 3)}, False)
    for i in range(4):
        q = (k + i * 2) % 6
        f.dot("ember" if i % 2 else "sand", 5 if q < 3 else 3, (sx + 2 + q // 2 + i % 2, sy + 1 - q + (q * q) // 4))
    return f


def a_bog(k):
    """A cauldron with a skull on its belly, boiling over with violet mire above a low fire."""
    f = Fig()
    f.g(4, 16, ["12..........21", "11..........11", "1............1"], "iron")
    for x in range(6, 14):  # the fire under it
        h = (2, 3, 1, 3, 2, 3, 1, 2)[(x + k * 3) % 8]
        for y in range(h):
            f.put(x, 18 - y, "ember", (5, 4, 3)[min(2, y)] if 7 < x < 12 else (4, 3, 2)[min(2, y)])
    f.ball(9.5, 11.4, 7.2, 5.6, "iron", lo=1, hi=3)
    f.ball(9.5, 6.6, 8.0, 2.8, "iron", lo=3, hi=5)
    f.ball(9.5, 6.4, 6.7, 2.0, "purple", lo=2, hi=3)
    for i in range(4):
        f.dot("purple", 4, (5 + (i * 4 + k * 2) % 10, 6 + i % 2))
    for i, (x, per) in enumerate(((6, 0), (12, 2), (9, 4))):  # bubbles swell, lift off and burst
        q = (k + per) % 6
        if q < 2:
            f.ball(x, 5.4, 1.4, 1.1 + q * 0.4, "purple", lo=3, hi=5)
        elif q < 4:
            f.ball(x, 3.6 - (q - 2) * 1.6, 1.9, 1.8, "purple", lo=2, hi=5); f.dot("purple", 5, (x - 1, round(3.0 - (q - 2) * 1.6)))
        elif q == 4:
            f.dot("purple", 5, (x - 2, 1), (x + 2, 1), (x - 1, -1), (x + 1, 0))
    f.g(3, 7, ["44", "34", "33", "23", ".3"][: 4 + k % 2], "purple", rim=True); f.g(14, 8, ["44", "43", "33", "3.", "2."][: 3 + (k // 2) % 3], "purple", rim=True)
    f.g(7, 10, [".3445.", "3#44#4", "3#44#4", ".3##4.", ".3434."], "bone", rim=True)
    f.dot("purple", 5 if k % 3 else 4, (8, 11), (11, 11))
    f.g(1, 9, ["23", "3.", "23"], "gold", rim=True); f.g(17, 9, ["32", ".2", "21"], "gold", rim=True)
    return f


def a_market(k):
    """A market shrine: a striped awning, amber and gold on the counter, scales that never settle."""
    f = Fig()
    t = (0, 1, 1, 0, -1, -1)[k]
    f.box(3, 8, 4, 16, "wood", 1, 3); f.box(15, 8, 16, 16, "wood", 1, 3)
    for y in range(8, 14):
        for x in range(5, 15):
            f.put(x, y, "wood", 0 if y < 10 else 1)
    f.dot("ember", 4 + k % 2, (6, 9), (13, 9)); f.dot("ember", 3, (6, 10), (13, 10), (6, 8), (13, 8))
    f.g(7, 10, ["..c..e..", ".cde.ded".replace(".", " "), "bcdecddd"][:3], "wood", "amber", rim=False)
    f.dot("amber", 5, (9, 9 + (k // 3)), (12, 10)); f.dot("gold", 4, (8, 12), (13, 12))
    f.g(2, 13, ["3444444444444443", "2333333333333332", "2ghhghhiighhghh2", "2233323333233322", "1222212222122221", "1111111111111111"], "wood", "gold", "gold", rim=True)
    # awning: teal and white, scalloped
    for y in range(4, 9):
        w = 6 + (y - 4) * 0.7
        for x in range(1, 19):
            if abs(x - 9.5) <= w:
                stripe = int((x - 9.5) / (w / 4.6) + 40) % 2
                if y == 8 and (x + 1) % 4 == 0:
                    continue
                f.put(x, y, "teal" if stripe else "white", {4: 4, 5: 4, 6: 3, 7: 3, 8: 2}[y] - (x > 13 and y > 5))
    # the scales on its ridge
    f.box(9, -3, 10, 3, "gold", 2, 4)
    f.limb([(4.5, -1 + t), (14.5, -1 - t)], "gold", 1, 0)
    for x, y in ((4, 0 + t), (15, 0 - t)):
        f.dot("gold", 2, (x, y)); f.g(x - 1, y + 1, ["454", ".3."], "gold", rim=True)
    f.dot("amber", 5, (4, 0 + t)); f.dot("gold", 5, (9, -4), (10, -4))
    return f


ARTIFACTS = {"mint": (a_mint, 6), "purse": (a_purse, 4), "vault": (a_vault, 6), "forge": (a_forge, 6), "banner": (a_banner, 6), "drum": (a_drum, 6), "barracks": (a_barracks, 4), "hospital": (a_hospital, 6),
    "spring": (a_spring, 6), "idol": (a_idol, 6), "hourglass": (a_hourglass, 6), "workshop": (a_workshop, 6), "cannon": (a_cannon, 4), "mason": (a_mason, 6), "bog": (a_bog, 6), "market": (a_market, 6)}


def build_artifacts():
    for k, (fn, n) in ARTIFACTS.items():
        PACK.add("artifact_" + k, 20, 32, {"idle": [fn(i) for i in range(n)]})


def build_icons():
    for k, fn in (("move", move), ("stop", stop), ("hold", hold), ("attack", attack), ("volley", volley), ("charge", charge), ("mend", mend), ("stim", stim), ("storm", storm), ("dominate", dominate_), ("fear", fear_), ("dig", dig_), ("copy", copy_), ("shield", shield_),
            ("quake", quake), ("build", build_), ("rampart", rampart), ("nova", nova), ("meteor", meteor), ("barrage", barrage), ("siege", siege),
            ("burrow", burrow), ("unload", unload), ("tunnel", tunnel), ("regrow", regrow), ("hop", hop), ("brace", brace), ("napalm", napalm)):
        icon("icon_" + k, fn)
    icon("icon_coin", coin, 10)
    icon("icon_chip", chip, 10)


# Pools and creep are laid in quarter cells: each corner of a cell looks at its three neighbours there.
# Kinds of quarter: 0 a corner, 1 an edge above or below, 2 an edge at the side, 3 an inner corner, 4 none.
QUARTERS = [(-1, -1), (1, -1), (-1, 1), (1, 1)]


def quarters(paint, variants):
    """name -> pieces, 'q<kind>' holding variants * 4 corners. paint(kind, u, v, dx, dy, var) with u and v
    counted from the cell's outer edge inward, and the depth inside the shape as the first argument."""
    out = {}
    for kind in range(5):
        out["q%d" % kind] = []
        for var in range(variants):
            for dx, dy in QUARTERS:
                s = Slab(8, 8)
                for y in range(8):
                    for x in range(8):
                        u = x if dx < 0 else 7 - x
                        v = y if dy < 0 else 7 - y
                        wob = lambda t: 1.1 * math.sin(math.pi * (t + 0.5) / 8.0) * (0, 1, -1)[var]
                        if kind == 0:
                            d = 7.2 - math.hypot(7.5 - u, 7.5 - v) + (0.5 if var % 2 else 0.0)
                        elif kind == 1:
                            d = v + (0.2 if paint is creep_paint else 0.0) - (wob(u) if paint is creep_paint else 0.0)
                        elif kind == 2:
                            d = u + (0.2 if paint is creep_paint else 0.0) - (wob(v) if paint is creep_paint else 0.0)
                        elif kind == 3:
                            d = math.hypot(u + 1, v + 1) - 1.4
                        else:
                            d = 9
                        t = paint(d, x, y, dx, dy, kind, var)
                        if t and d >= 0:
                            s.dot(t, (x, y))
                out["q%d" % kind].append(s)
    return out


def tar_paint(d, x, y, dx, dy, kind, var):
    lit = dy > 0 if kind in (0, 1, 3) else dx > 0  # a hole: its far lip catches the light
    if d < 1.0:
        return "w4" if lit else "w3"
    if d < 2.0:
        return "w1" if lit else "w0"
    if d < 3.9 and not lit:
        return "w0" if d < 3.0 else "#07060b"
    return "#15121c"


def slicks():
    """Laid over tar: slow swirls with a little colour in the oil."""
    out = []
    for v in range(4):
        s = Slab(32, 32)
        for i in range(5):
            cx, cy, r = 32 * rnd(v, i, 610), 32 * rnd(v, i, 611), 4 + 9 * rnd(v, i, 612)
            a0 = 6.28 * rnd(v, i, 613)
            for j in range(40):
                a = a0 + j * 0.055
                q = (round(cx + r * math.cos(a)), round(cy + r * 0.55 * math.sin(a)))
                s.dot("#3a3345" if 10 < j < 28 else "#241f2e", q)
                if 14 < j < 22 and i % 2 == 0:
                    s.dot("#4a3060" if v % 2 else "#5a3420", (q[0], q[1] + 1))
        for i in range(3):
            s.dot("#6a6078", (int(rnd(v, i, 614) * 30), int(rnd(v, i, 615) * 30)))
        out.append(s)
    return out


def creep_paint(d, x, y, dx, dy, kind, var):
    up = dy < 0 if kind in (0, 1, 3) else dx < 0
    if d < 1.0:
        return "k0"
    if d < 2.2:
        return "k4" if up else "k1"
    if d < 3.4:
        return "k3" if up else "k2"
    return "k2"


def folds():
    """The grain of creep, 64 px and seamless: sinew running one way, bunching and parting."""
    s = Slab(64, 64)
    w = 2 * math.pi / 64

    def band(x, y):
        return math.sin(w * (4 * y + 2 * x) + 2.6 * math.sin(w * (x - y) + 1.0) + 2.0 * math.sin(w * (x + 2 * y)) + 0.7 * math.sin(w * (3 * x - 2 * y) + 2.0))
    for y in range(64):
        for x in range(64):
            v = band(x, y)
            if v > 0.955 and rnd(x // 5, y // 3, 620) > 0.22:
                s.dot("k1", (x, y))
            elif band(x, y - 1) > 0.955 and v <= 0.955 and rnd(x // 6, y // 3, 621) > 0.35:
                s.dot("k3", (x, y))
            elif v < -0.985 and rnd(x // 7, y // 4, 622) > 0.5:
                s.dot("k3", (x, y))
    for i in range(9):  # sores and small boils
        x, y = 3 + int(rnd(i, 1, 623) * 56), 3 + int(rnd(i, 2, 623) * 56)
        s.rows(x, y, [".11.", "1341", "1331", ".11."] if i % 3 else [".33.", "3543", "3432", ".11."], {"1": "k1", "2": "k1", "3": "k3", "4": "k4", "5": "k5"})
    return s


for i, c in enumerate(("#2c1a2a", "#432a3c", "#5a3a4b", "#74505c", "#94706f", "#b89a8a")):
    TONES["k%d" % i] = c


def veins():
    """Laid over creep: branching veins, boils, and here and there a tooth or a lidded eye."""
    out = []
    for v in range(6):
        s = Slab(32, 32)

        def vein(x, y, a, n, depth):
            for i in range(n):
                a += (rnd(v, i + depth * 17, int(x), int(y)) - 0.5) * 0.9
                q = (x + 2.0 * math.cos(a), y + 2.0 * math.sin(a))
                s.line("k1", (x, y + 1), (q[0], q[1] + 1)).line("r5" if depth == 0 else "k4", (x, y), q)
                x, y = q
                if depth < 2 and i % 4 == 2:
                    vein(x, y, a + (0.9 if i % 8 == 2 else -0.9), n // 2, depth + 1)
        vein(2 + 5 * (v % 2), 6 + 4 * v, 0.2 - 0.25 * v, 13, 0)
        for i in range(3 + v % 3):
            x, y = 3 + int(rnd(v, i, 41) * 25), 3 + int(rnd(v, i, 42) * 25)
            if i % 3 == 0:
                s.rows(x, y, [".33.", "3543", "3432", ".11."], {"1": "k0", "2": "k1", "3": "k3", "4": "k4", "5": "k5"})
            else:
                s.dot("k4", (x, y)).dot("k0", (x + 1, y + 1), (x, y + 1))
        if v == 2:
            s.rows(18, 20, [".444.", "40004", "10O01", ".111."], {"4": "k4", "0": "k0", "1": "k1", "O": "#c98426"})
        if v == 4:
            for i in range(4):
                s.dot("#bd9f84", (8 + i * 3, 22 + i % 2)).dot("#e6d2ae", (8 + i * 3, 21 + i % 2)).dot("k0", (9 + i * 3, 22 + i % 2))
        out.append(s)
    return out


TONES["r5"] = "#7c3f4c"


def dais():
    """High ground: a raised steel floor. Its fill, then the edges laid over it: north, west, east, south, and
    a south edge with a stair in it."""
    fill = []
    for v in range(4):
        s = Slab(16, 16).rect("h3", 0, 0, 15, 15)
        s.rect("h2", 0, 15, 15, 15).rect("h2", 15, 0, 15, 15).rect("h4", 0, 0, 14, 0).rect("h4", 0, 0, 0, 14)
        for y in range(3, 14, 3):
            for x in range(3 + (y // 3 % 2) * 2, 14, 4):
                if v != 1:
                    s.dot("h4", (x, y)).dot("h2", (x + 1, y + 1))
        if v == 1:
            s.ring("h2", 7.5, 7.5, 4.5).dot("h4", (4, 3), (3, 4)).dot("h2", (7, 7), (8, 8))
        if v == 2:
            s.rect("h2", 3, 10, 5, 12)
        fill.append(s)
    n = Slab(16, 16).rect("w4", 0, 0, 15, 0).rect("w1", 0, 1, 15, 1)
    w = Slab(16, 16).rect("w0", 0, 0, 0, 15).rect("w4", 1, 0, 1, 15).rect("w1", 2, 0, 2, 15)
    e = Slab(16, 16).rect("w1", 13, 0, 13, 15).rect("w3", 14, 0, 14, 15).rect("w0", 15, 0, 15, 15)
    face = ["4444444444444444", "cbccbccbccbccbcc", "1111111111111111", "2221222222212222", "2210122222101222", "2221222222212222", "0000000000000000"]
    south = Slab(16, 16).rows(0, 9, face, K)
    stair = Slab(16, 16).rows(0, 5, ["4404444444444044", "cb0333333333303b", "1101111111111011", "2204444444444022", "2203333333333022", "2201111111111022", "2204444444444022",
        "2203333333333022", "2201111111111022", "0004444444444000", "0002222222222000"], K)
    stair = south.px | stair.px
    st = Slab(16, 16)
    st.px = stair
    drop = Slab(16, 16)
    for x in range(16):
        drop.dot("s3", (x, 0)).dot("s2", (x, 1)).dot("s1", (x, 2 + x % 2))
    return {"fill": fill, "n": [n], "w": [w], "e": [e], "s": [south, st], "drop": [drop]}


def barricade():
    """Sandbags dug in before an armoured shield, one to a cell; a run of them overlaps down the board."""
    keys = {"0": "#17171f", "1": "#2b2d3a", "2": "#444858", "3": "#666c7c", "4": "#959ca8", "5": "#d3d8d8", "a": "#2e211c", "b": "#5d4632", "c": "#8a6c49", "d": "#b39468", "e": "#d8bf8f",
            "h": "#c98426", "H": "#f2bf45", "#": "#1a1420", "s": "s2", "R": "#bd2d39", "W": "#e6d2ae"}
    A = [
        "....0000000000....",
        "...045555555540...",
        "..04333333333340..",
        ".0433333333333320.",
        ".0H##HH##HH##HH#0.",
        ".0##HH##HH##HH#H0.",
        ".0333333333333320.",
        ".0332222222222310.",
        ".0320000000002310.",
        ".0322222222222210.",
        "00aaaa0aaaa0aaaa00",
        "0adeedaddeedadeeda",
        "adddddcddddccdddca",
        "acddccaccddcaccdca",
        "0abbba0abbba0abba0",
        "adeeedadeeeddadeda",
        "acdddccdddddcacdca",
        "abccbaabccccbabcba",
        ".aaaaaaaaaaaaaaaa.",
    ]
    B = [
        ".....00000000.....",
        "....0555555540....",
        "...043333333330...",
        "..04333W33W33320..",
        ".043333WWWW333310.",
        ".04333W#WW#W33310.",
        ".04333WWWWWW33310.",
        ".043333W##W333310.",
        ".0333333333333210.",
        ".0222222222222110.",
        "00aaaa0aaaa0aaaa00",
        "0adeedadeedaaddeda",
        "adddddcdddddcdddca",
        "acddccaccddcaccdca",
        "0abbba0abbba0abba0",
        "adeeeddadeeedadeda",
        "acddddcacdddcacdca",
        "abccccbabccbaabcba",
        ".aaaaaaaaaaaaaaaa.",
    ]
    out = []
    for r in (A, B):
        s = Slab(24, 24)
        for x in range(3, 23):  # its shadow
            s.dot("s2", (x, 21)).dot("s1", (x, 22 if x % 2 else 21))
        out.append(s.rows(3, 2, r, keys))
    return out


def footing():
    """A plinth on the board: a machined ring with four claws, a little wider than the gun plate it carries."""
    s = Slab(20, 20)
    for y in range(20):
        for x in range(20):
            cx, cy = min(x, 19 - x), min(y, 19 - y)
            if cx + cy < 4:
                continue
            e = min(cx, cy, (cx + cy - 4) / 1.4)
            up = (x + y) < 19
            s.dot("w0" if e < 1 else ("w5" if up else "w2") if e < 2 else "w3" if e < 3 else "w1" if e < 4 else "w2", (x, y))
    for sx in (0, 1):
        for sy in (0, 1):
            q = Slab(20, 20).rows(0, 0, ["0000.", "0ddc0", "0dcb0", "0cb0.", ".00.."], K).flip(sx == 1, sy == 1)
            s.px.update(q.px)
    s.ring("w0", 9.5, 9.5, 5.4).ring("#165f86", 9.5, 9.5, 4.2)
    s.dot("#2aa2c0", (9, 7), (10, 7), (9, 12), (10, 12), (7, 9), (7, 10), (12, 9), (12, 10), (9, 9), (10, 10))
    for x, y in ((9, 2), (10, 2), (9, 17), (10, 17), (2, 9), (2, 10), (17, 9), (17, 10)):
        s.dot("#2aa2c0", (x, y))
    return s


def pads():
    """The plate under a gun, to be cut into nine: 8 px corners round a 4 px middle."""
    s = Slab(20, 20)
    for y in range(20):
        for x in range(20):
            cx, cy = min(x, 19 - x), min(y, 19 - y)
            if cx + cy < 2:
                continue
            t = "w2"
            if cx == 0 or cy == 0 or cx + cy == 2:
                t = "w0"
            elif y == 1 or (cx + cy == 3 and y < 10):
                t = "w5"
            elif x == 1:
                t = "w4"
            elif y >= 17:
                t = "w1"
            elif x == 18:
                t = "w1"
            elif cx == 3 and cy >= 3 or cy == 3 and cx >= 3:
                t = "w1"
            elif cx == 4 and cy >= 4 or cy == 4 and cx >= 4:
                t = "w3"
            s.dot(t, (x, y))
    for sx in (0, 1):
        for sy in (0, 1):
            x, y = (3 if not sx else 16), (3 if not sy else 15)
            s.dot("g3", (x, y)).dot("g4", (x, y - 1) if not sy else (x, y)).dot("g2", (x + (1 if not sx else -1), y))
    return [s]


def hive_pad():
    """The keep's own dais, broad steps cut to eight sides, a brass road leading off toward the enemy."""
    s = Slab(80, 80)
    c = 39.5
    for y in range(80):
        for x in range(80):
            dx, dy = abs(x - c), abs(y - c - 9) * 1.45
            d = max(dx, dy, (dx + dy) / 1.42)
            if d > 33:
                continue
            k = int((33 - d) // 4)
            r = (33 - d) % 4
            south = y > c + 9 and dy > dx * 0.42
            if k == 0:
                t = "w0" if r < 1 else ("w1" if south else "w4") if r < 2 else "w3"
            elif k == 1:
                t = "w0" if r < 1 else ("w2" if south else "w5") if r < 2 else "w3"
            elif k == 2 and r < 1:
                t = "g2" if (x + y) % 5 else "g3"
            else:
                t = "h2" if (x // 8 + y // 6) % 2 else "h3"
                if x % 8 == 0 or y % 6 == 0:
                    t = "w2"
            s.dot(t, (x, y))
    return s


SOCKET = [
    "1111111111111111",
    "1ab1111111111ba1",
    "1b000000000000b1",
    "110111111111103.",
    "1101111111111031",
    "1101111221111031",
    "1101112aa2111031",
    "110112a11a211031",
    "110112a11a211031",
    "1101112aa2111031",
    "1101111221111031",
    "1101111111111031",
    "1101111111111031",
    "1b033333333333b1",
    "1ab1111111111ba1",
    "1111111111111111",
]
STAND = [
    "1111111111111111",
    "1000000000000001",
    "0dc4555555554cd0",
    "0c444444444444b0",
    "0443333333333320",
    "0433333333333320",
    "0433333333333320",
    "0433333333333320",
    "0433333333333320",
    "0433333333333320",
    "0433333333333320",
    "0c333333333333b0",
    "0dc3222222223cd0",
    "01Q1O122221O1Q10",
    "1000000000000001",
    "1111111111111111",
]


def sockets():
    """An artifact slot: a dark socket with a dead rune while free, a raised and lit stand once taken."""
    rows = [r.replace(".", "1") for r in SOCKET]
    return {"socket": [Slab(16, 16).rows(0, 0, rows, K)], "stand": [Slab(16, 16).rows(0, 0, STAND, K)]}


def duct():
    """The gallery from the artifact room to the base: a rail each side and three cables between them."""
    s = Slab(32, 16)
    s.rect("w0", 0, 0, 31, 15).rect("w4", 0, 1, 31, 1).rect("w3", 0, 2, 31, 2).rect("w4", 0, 12, 31, 12).rect("w3", 0, 13, 31, 13).rect("w2", 0, 14, 31, 14).rect("w1", 0, 4, 31, 10)
    for x in range(32):
        s.dot("g3" if x % 3 else "g2", (x, 3), (x, 11))
        s.dot("w0", (x, 4))
        for y, t in ((5, "w2"), (7, "#165f86"), (9, "w2")):
            s.dot(t, (x, y))
        s.dot("w0", (x, 6), (x, 8), (x, 10))
    for x in (5, 14, 15, 24):  # clamps
        s.rect("w3", x, 4, x, 10).dot("w5", (x, 4))
    for x in (0, 28):  # a gate at each end
        s.rect("w0", x, 0, x + 3, 15).rect("g2", x + 1, 1, x + 2, 13).rect("g4", x + 1, 1, x + 1, 5).rect("g3", x + 1, 6, x + 1, 13).dot("#64dcea", (x + 1, 7), (x + 2, 7)).dot("w1", (x + 1, 14), (x + 2, 14))
    return s


def pulse(k):
    """Light that runs down the middle cable, relics to base."""
    s = Slab(32, 16)
    for h in (0, 16):
        for i, c in enumerate(("#b5f8f5", "#64dcea", "#64dcea", "#2aa2c0", "#2aa2c0")):
            x = (h + k * 2 - i) % 32
            if 4 <= x < 28 and x not in (5, 14, 15, 24):
                s.dot(c, (x, 7))
                if i == 0:
                    s.dot("#2aa2c0", (x, 6), (x, 8))
    return s


def rot():
    """What the nest does to the deck: roots of flesh running out along the seams, plates gone soft."""
    n = 128
    s = Slab(n, n)
    c = 63.5
    for y in range(n):
        for x in range(n):
            d = math.hypot((x - c) / 1.15, y - c)
            m = 34 + 9 * math.sin(math.atan2(y - c, x - c) * 5 + 1) + 6 * rnd(x // 4, y // 4, 400)
            if d < m and BAYER[y % 4][x % 4] / 16.0 < (m - d) / 14.0:
                s.dot("r1" if rnd(x // 2, y // 2, 401) < 0.75 else "r2", (x, y))
    for i in range(15):
        a = i * 2 * math.pi / 15 + 0.2
        x, y = c + 18 * math.cos(a), c + 16 * math.sin(a)
        n1 = 9 + int(rnd(i, 1, 402) * 8)
        for k in range(n1):
            a += (rnd(i, k, 403) - 0.5) * 1.1
            q = (x + 3.0 * math.cos(a), y + 2.6 * math.sin(a))
            w = 3 if k < 3 else 2 if k < n1 * 0.6 else 1
            for j in range(w):
                s.line("r3" if j == 0 else "r2", (x, y + j), (q[0], q[1] + j))
            s.line("r1", (x, y + w), (q[0], q[1] + w))
            if k % 4 == 3:
                s.dot("r4", (round(q[0]), round(q[1])), (round(q[0]) + 1, round(q[1])))
            x, y = q
    return s


# --- things on the board that move -----------------------------------------------------------------
def altar(k):
    """The shrine: a winged saint with a sword under a lancet arch, light turning behind the head."""
    f = Fig()
    t = k / 6.0
    cx = 11.5

    def half(y, r, back):
        d = r * r - min(0, y - 4) ** 2
        return math.sqrt(d) - back if d > 0 else -1
    for y in range(-11, 18):
        for x in range(1, 23):
            u = abs(x - cx)
            if u <= half(y, 16.5, 7.0):
                f.put(x, y, "stone", 4 if x < cx - 1 and u > half(y, 16.5, 7.0) - 1.1 else 3 if x < cx else 2)
            if u <= half(y, 13.5, 7.0):
                a = (math.atan2(y - 0.5, x - cx) / (2 * math.pi) * 10 + t * 1.0) % 1.0
                d = math.hypot(x - cx, y - 0.5)
                f.put(x, y, "grace", 4 if d < 5 else (3 if a < 0.5 else 2) if d < 10 else (2 if a < 0.5 else 1))
    for y in range(4, 17, 3):  # the columns' courses
        f.dot("stone", 1, (2, y), (3, y), (4, y), (19, y), (20, y), (21, y))
    f.g(1, 2, ["34445", "12223"], "stone"); f.g(18, 2, ["34443", "12221"], "stone")
    f.dot("gold", 5, (11, -11), (12, -11)); f.dot("gold", 4, (10, -10), (11, -10), (12, -10), (13, -10)); f.dot("gold", 3, (11, -9), (12, -9), (11, -8), (12, -8))
    # the saint: a gold halo, folded wings, a deep hood, both hands on a sword
    for i in range(24):
        q = i * math.pi / 12
        f.dot("gold", 5 if (i + k * 2) % 12 < 2 else 4 if math.sin(q) < 0.2 else 3, (round(cx + 5.4 * math.cos(q)), round(3.5 + 5.4 * math.sin(q))))
    f.g(4, 2, [
        "................",
        "3..............3",
        "44............44",
        "454..........454",
        "3453........3543",
        "3444........4443",
        "2343........3432",
        "2334........4332",
        "1233........3321",
        ".123........321.",
        ".1223......3221.",
        "..122......221..",
        "..112......211..",
        "...11......11...",
    ], "white", rim=True)
    f.g(7, 0, [
        "...344....",
        "..33445...",
        ".2331145..",
        ".23####4..",
        ".23####4..",
        ".223##34..",
        "..233344..",
        ".34444455.",
        "2344334454",
        "2343hj3344",
        "123ghhi334",
        ".23344433.",
        ".12334432.",
        ".12344332.",
        ".12334432.",
        ".12344342.",
        "1223344332",
        "1223434332",
    ], "grey", "navy", "gold", rim=True)
    f.dot("grace", 4, (11, 4), (13, 4))
    f.g(11, 8, ["ij", "ij", "hi", "45", "45", "45", "34", "34", "34", "23"], "steel", "gold", "gold", rim=True)
    f.g(9, 10, ["ghiijh"], "steel", "gold", "gold")
    # steps, with candles and their wax
    f.g(0, 18, [
        "..34444444444444444443..",
        "..22222222222222222221..",
        "344444444444444444444443",
        "233333h33333hh33333h3332",
        "122222222222222222222221",
    ], "stone", "steel", "gold", rim=True)
    for i, (x, y) in enumerate(((1, 17), (3, 15), (20, 15), (22, 17))):
        for j in range(3 if y == 15 else 2):
            f.put(x, y + j, "bone", 4 - (j > 0))
        w = (k + i * 2) % 3
        f.dot("ember", 5, (x, y - 1)); f.dot("ember", 3 if w else 4, (x, y - 2))
        if w == 1:
            f.dot("ember", 2, (x, y - 3))
    for i in range(4):  # motes going up in the light
        y = 14 - ((k + i * 1.5) % 6) * 3.4
        x = (6, 17, 8, 15)[i] + (k + i) % 2
        if -8 < y < 13:
            f.dot("grace", 5, (x, round(y)))
    return f


def wound(k):
    """The nest: the deck torn open, a breathing gullet of purple flesh with sick light at the bottom."""
    n, cell = 48, 64
    f = Fig()
    t = 2 * math.pi * k / 8.0
    cx, cy = 23.5, 25.5
    beat = 0.5 + 0.5 * math.sin(t)
    for i in range(11):  # plates peeled back
        a = i * 2 * math.pi / 11 + 0.25
        r = 18 + 2 * rnd(i, 500)
        L = (5 + 4 * rnd(i, 501)) * (0.45 if math.cos(a) > 0.6 else 1.0)  # a wall stands close on that side
        for j in range(40):
            for w in range(-4, 5):
                q = j / 39.0
                if abs(w) > 4 * (1 - q) + 0.3:
                    continue
                rr = r + L * q
                x = cx + rr * math.cos(a) - w * math.sin(a)
                y = cy + (rr * math.sin(a) + w * math.cos(a)) * 0.82 - q * 3
                f.put(round(x), round(y), "iron", (4 if w < -1 else 3 if w < 2 else 2) if math.sin(a) > -0.2 else (3 if w < 0 else 2))
    for i in range(7):  # feelers
        a = i * 2 * math.pi / 7 + 0.6
        pts = []
        for j in range(6):
            q = j / 5.0
            b = a + 0.5 * math.sin(t + i * 1.7 - q * 3.0) * q
            rr = 15 + (9 + 4 * rnd(i, 502)) * q
            pts.append((cx + rr * math.cos(b), cy + rr * 0.82 * math.sin(b) - 2.5 * math.sin(q * math.pi)))
        f.limb(pts[:4], "purple", 3, 1)
        f.limb(pts[3:], "purple", 2, 0)
        f.dot("rot", 5, (round(pts[-1][0]), round(pts[-1][1])))
    cells, deep = {}, {}
    for y in range(-6, 54):
        for x in range(-6, 54):
            dx, dy = x - cx, (y - cy) / 0.82
            d, a = math.hypot(dx, dy), math.atan2(dy, dx)
            R = 17.5 + 1.6 * math.sin(3 * a + 1) + 1.1 * math.sin(7 * a - t) + 0.8 * beat
            r = 10.6 + 1.0 * math.sin(4 * a + 2) + 2.0 * beat
            if d <= r:
                swirl = (a / (2 * math.pi) * 3 + d / 9.0 + k / 8.0) % 1.0
                g = d / r
                if g < 0.28 + 0.12 * beat:
                    deep[x, y] = ("rot", 5 if g < 0.16 else 4)
                elif swirl < 0.42 - 0.2 * g:
                    deep[x, y] = ("rot", 3 if g < 0.62 else 2)
                else:
                    deep[x, y] = ("purple", 0) if g > 0.5 else ("rot", 1)
            elif d <= R:
                q = (d - r) / (R - r)  # a swollen ring, lit from above
                lump = math.sin(q * math.pi)
                light = 1.6 + 1.9 * lump - 1.1 * math.sin(a) * (q - 0.35) * 2.0 + (0.7 if rnd(x // 2, y // 2, 503) > 0.72 else 0) - (0.9 if rnd(x // 2, y // 3, 504) < 0.2 else 0)
                if abs(math.sin(a * 5.5 + q * 1.5)) < 0.13:
                    light -= 1.3
                cells[x, y] = ("purple", max(1, min(4, round(light))))
    f.paint(cells)
    f.paint(deep)
    for i in range(12):  # teeth, leaning in
        a = i * 2 * math.pi / 12 + 0.13
        r = 11.6 + 1.0 * math.sin(4 * a + 2) + 2.0 * beat
        for j in range(5):
            x, y = cx + (r + 1 - j) * math.cos(a), cy + (r + 1 - j) * 0.82 * math.sin(a)
            f.put(round(x), round(y), "bone", 4 if j < 2 else 3 if j < 4 else 5)
            if j < 2:
                f.put(round(x - math.sin(a)), round(y + math.cos(a)), "bone", 2)
    for i in range(5):  # boils that swell and glow in turn
        a = i * 2 * math.pi / 5 + 0.9
        x, y = cx + 15.6 * math.cos(a), cy + 15.6 * 0.82 * math.sin(a)
        g = math.sin(t + i * 2.2)
        f.ball(x, y, 1.9 + 0.4 * (g > 0), 1.8 + 0.4 * (g > 0), "rot", lo=2, hi=5 if g > 0 else 4)
    return f


def bubble(k):
    s = Slab(16, 16)
    a, b, c, w = "#3a3345", "#6a6078", "#241f2e", "#c4bccb"
    if k == 1:
        s.dot(a, (7, 9), (8, 9)).dot(b, (7, 8), (8, 8))
    elif k in (2, 3):
        s.rows(6, 6, [".bb.", "bwac", "bacc", ".cc."], {"a": a, "b": b, "c": c, "w": w})
    elif k == 4:
        s.rows(5, 4, [".bbb.", "bwwac", "bwaac", "baacc", ".ccc."], {"a": a, "b": b, "c": c, "w": w})
    elif k == 5:
        s.dot(b, (4, 4), (11, 4), (3, 7), (12, 7), (6, 2), (9, 2)).dot(a, (6, 8), (7, 9), (8, 9), (9, 8))
    elif k == 6:
        s.dot(a, (4, 8), (5, 7), (6, 7), (9, 7), (10, 7), (11, 8), (10, 9), (9, 10), (6, 10), (5, 9))
    return s


def glow(k):
    """The rune of a plinth, brightening and dimming over its footing."""
    s = Slab(20, 20)
    c = ("#2aa2c0", "#64dcea", "#b5f8f5", "#64dcea")[k]
    s.dot(c, (9, 6), (10, 6), (9, 13), (10, 13), (6, 9), (6, 10), (13, 9), (13, 10), (8, 8), (11, 8), (8, 11), (11, 11))
    s.dot(("#64dcea", "#b5f8f5", "#ffffff", "#b5f8f5")[k], (9, 9), (10, 9), (9, 10), (10, 10))
    s.dot(c, *(((9, 2), (10, 2), (17, 9), (17, 10), (9, 17), (10, 17), (2, 9), (2, 10))[k * 2:k * 2 + 2]))
    return s


def mound(k):
    """Deck plates heaved up over something burrowing, with its claws breaking through."""
    f = Fig()
    f.ball(11.5, 16, 9.5, 5.5 + 0.5 * (k % 2), "leather", tex=lambda x, y: -1 if rnd((x + k) // 2, y // 2, 600) < 0.3 else 0.8 if rnd((x + k) // 2, y // 2, 600) > 0.8 else 0)
    for i in range(4):
        x, y, up = 3 + i * 5, 12 - (i in (1, 2)) * 3, (k + i) % 4 == 0
        f.g(x, y - up, ["3445", "2334", ".122"] if i % 2 else ["4453", "3342", "221."], "iron", rim=True)
    f.dot("bone", 5, (10, 7 - k % 2), (13, 8 - (k + 1) % 2)); f.dot("bone", 3, (10, 8 - k % 2), (13, 9 - (k + 1) % 2), (11, 9), (14, 10))
    for i in range(3):
        f.dot("leather", 3, (2 + (i * 7 + k * 3) % 20, 9 - (i + k) % 3 * 2))
    return f


def sprout(k):
    """A regrown plant breaking the deck, from a split seed to a bud about to open."""
    f = Fig()
    f.ball(11.5, 21, 6.5, 2.4, "leather", rim=False)
    f.g(5, 19, ["34", "23"], "iron"); f.g(16, 20, ["43", "32"], "iron")
    h = (1, 4, 7, 10, 13, 14)[k]
    f.limb([(11, 20), (11 + (k % 2), 20 - h // 2), (11, 20 - h)], "leaf", 2, 1)
    if k >= 1:
        f.g(11 - 5, 20 - h, ["344..", "23445", ".2233"], "leaf", rim=True)
    if k >= 2:
        f.g(13, 19 - h, ["..445", "34453", "2332."], "leaf", rim=True)
    if k >= 3:
        f.g(6, 25 - h, [".344", "2343", ".22."], "leaf", rim=True); f.g(13, 26 - h, ["344.", "2344", ".22."], "leaf", rim=True)
    if k >= 4:
        f.ball(11.5, 18.5 - h, 2.6 + (k == 5) * 0.8, 3.0 + (k == 5) * 0.8, "cyan", lo=2, hi=5)
    return f


def build_movers():
    PACK.add("altar", 24, 48, {"idle": [altar(k) for k in range(6)]})
    PACK.add("wound", 48, 64, {"idle": [wound(k) for k in range(8)]})
    PACK.add("deck_mound", 24, 24, {"idle": [mound(k) for k in range(4)]})
    PACK.add("deck_sprout", 24, 24, {"idle": [sprout(k) for k in range(6)]})
    PACK.add("deck_glow", 20, 20, {"idle": [glow(k).image(20) for k in range(4)]})
    PACK.add("deck_pulse", 32, 32, {"idle": [pulse(k).image(32) for k in range(8)]})
    PACK.add("deck_bubble", 16, 16, {"idle": [bubble(k + 1).image(16) for k in range(8)]})


def build():
    build_icons()
    build_features()
    build_artifacts()
    build_movers()


def build_fx():
    slabs()
    walls()
    deck("deck_seal", 96, {"seal": [seal(v) for v in range(3)], "halo": [halo()], "mark": [mark(MARKS[i % 3], i > 2) for i in range(6)]})
    deck("deck_tar", 8, quarters(tar_paint, 3))
    deck("deck_creep", 8, quarters(creep_paint, 3))
    deck("deck_vein", 32, {"vein": veins(), "slick": slicks()})
    deck("deck_flesh", 64, {"folds": [folds()]})
    deck("deck_high", 16, dais())
    deck("deck_set", 24, {"bags": barricade(), "plinth": [footing()], "pad": pads(), **sockets()})
    deck("deck_big", 128, {"rot": [rot()], "hive": [hive_pad()], "duct": [duct()]})
