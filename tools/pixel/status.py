"""One icon for every status a unit can have: art/pixel/status_<id>.png, 12 by 12 with its ink outline.
view/card.gd (STATUS) says which name has which. They show in the unit's box and over units (docs/rounds.md).

Run: python3 -I tools/pixel/status.py [sheet.png]
"""
import os, sys
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "art", "pixel")
INK = "1e1218"
TONES = dict(k=INK, w="f7f2ea", g="b9bcc4", d="6f7480", r="e5342f", R="8f1f22", o="f08a3c", y="ffd24a", G="5fce62", E="2f7f3c", b="4a9df5", B="2458a8",
             c="8fe6ff", p="c77bf5", P="6f3aa8", n="a8703c", N="5e3a1e", s="e8c890")

ICONS = {
    # what an enemy has done to it
    "frozen": "....cc.... .c..cc..c. ..c.cc.c.. ...cwwc... cccwwwwccc cccwwwwccc ...cwwc... ..c.cc.c.. .c..cc..c. ....cc....",
    "stunned": "...y...... ..yyy...y. yyywyyyyyy .yyyyy..y. ..yyy..... .yy.yy.... ......y... ..y..yyy.. .yyy..y... ..y.......",
    "lifted": "....ww.... ...wwww... ..wwwwww.. .www..www. ....cc.... ...cccc... ..cc..cc.. .......... .bbbbbbbb. ...bbbb...",
    "rooted": "....G..... .E..GG..E. .EE.G..EE. ..EEEEEE.. ...EnnE... .EEnnnnEE. EE.nEEn.EE E..EnnE..E ..EE..EE.. .EE....EE.",
    "slowed": ".......... ....nnnn.. ...nsssnn. ...nsnnsn. w..nsnssn. w.gnnsssn. gggnnnnnn. gkgggggggg ggggggggg. ..........",
    "exposed": "gg.gg.gggg gggg.ggggg gddr.rdddg gdd.rrdddg gdrr.rrddg .gdr.rddg. .gddr.rdg. ..gd.rdg.. ...g.gg... ....g.....",
    "taunted": "..r....r.. ..rr..rr.. rrr....rrr .rr....rr. .......... .......... .rr....rr. rrr....rrr ..rr..rr.. ..r....r..",
    "afraid": "...pppp... ..pppppp.. .pwwppwwp. .pwkppkwp. .pwwppwwp. .pppppppp. .ppkkkkpp. .pkkkkkkp. .pppppppp. .pp.pp.pp.",
    "silenced": ".wwwwwwwrr wwwwwwwrrw wwwwwwrrww wkkwkrrkkw wkkwrrwkkw wwwrrwwwww wwrrwwwwww .rrwwwwww. rrww...... r.w.......",
    "shut": "...cccc... ..c....c.. .c......c. c.gggggg.c c.gkggkg.c c.gggggg.c c.g.gg.g.c .c.gggg.c. ..c....c.. ...cccc...",
    "blinded": ".r......r. ..r....r.. ..wrwwrw.. .wwwrrwww. wwbbrrbbww wwbrbbrbww .wrwwwwrw. ..rwwwwr.. .r......r. r........r",
    "corroded": "gggg.ggggg gwwg.gwwdg gwwwg.gwdg gwwwg.gwdg ggggg.gggg gwwwg.gwdg .gwwgG.gg. .gwwg.Gdg. ..ggG.Gg.. ...G..G...",
    "poisoned": "....G..... ...GG..... ...GGG.... ..GGGGG... ..GwGGG... .GwGGGGE.. .GGGGGGE.. .GGGGGEE.. ..GGEEE.G. ........G.",
    "tangled": "...oooo... ..o....o.. .o.EEEE.o. .oE....Eo. oE.rrrr.Eo oE.rrrr.Eo .oE....Eo. .o.EEEE.o. ..o....o.. ...oooo...",
    # how it stands
    "laststand": "..rr..rr.. .rrrrrrrr. rrwrrrrrrr rrrrrwrrrr rrrrwkwrrr .rrrrwrrr. ..rrrrrr.. ...rrrr... ....rr.... ..........",
    "mirage": "..cc...... .cwwc.bb.. .cwwcb..b. ..cc.b..b. .cwwc.bb.. cwwwwcb.b. cwwwwb...b .cwwcb...b .c..c.b.b. .c..c.b.b.",
    "controlled": "oooooooooo ..o....o.. ..o....o.. ..onnnno.. ..nsssn... ..nsssn... ...nnn.o.. ..nnnnno.. .n.nnn.n.. ..n...n...",
    "temporary": ".nnnnnnnn. ..wwwwww.. ..wssssw.. ...wssw... ....ww.... ....ww.... ...wssw... ..wwsww... ..wssssw.. .nnnnnnnn.",
    "changing": "...gggg.g. ..gg..ggg. .gg...ggg. .g........ .......... .......... ........g. .ggg...gg. .ggg..gg.. .g.gggg...",
    "underground": "....yy.... ....yy.... ..yyyyyy.. ...yyyy... ....yy.... nnn....nnn nNnn..nnNn NnNnNNnNnN nNnnNnnNnn NNnNnNnNNN",
    "anchored": "....gg.... ...g..g... ....gg.... ..gggggg.. ....gg.... g...gg...g gg..gg..gg .g..gg..g. ..gggggg.. ....gg....",
    "landed": "....bb.... ....bb.... ..bbbbbb.. ...bbbb... ....bb.... .......... ..gg..gg.. ..gg..gg.. .ggg..ggg. gggggggggg",
    "seen": "....rr.... ....rr.... .......... ..rrrrrr.. .rwwrrwwr. rwwrkkrwwr rwwrkkrwwr .rwwrrwwr. ..rrrrrr.. ..........",
    "revealed": ".y..yy..y. ..y....y.. .......... ..yyyyyy.. .ywwoowwy. ywwokkowwy ywwokkowwy .ywwoowwy. ..yyyyyy.. ..........",
    "invisible": "bb........ .bb.cccc.. .cbbkwwwc. cwkbbkwwwc cwwkbbkwwc cwwwkbbkwc .cwwwkbbc. ..cccckbb. .......kbb .........b",
    # what helps it
    "barrier": "...cccc... ..c....c.. .c.ww...c. c.w......c c.w......c c........c c.......bc .c.....bc. ..c...bc.. ...cccc...",
    "braced": ".gg....gg. gwwg..gwwg gwwggggwwg .gwwwwwwg. ..gwddwg.. ..gwddwg.. .gwwwwwwg. gwwggggwwg gwwg..gwwg .gg....gg.",
    "brew": "...nnnn... ....ww.... ....ww.... ....ww.... ...w..w... ..w....w.. .wooooyow. .wooyooow. .woooooow. ..wwwwww..",
    "charging": "yy...yy... yyy..yyy.. .yyy..yyy. ..yyy..yyy ...yyy.yyy ...yyy.yyy ..yyy..yyy .yyy..yyy. yyy..yyy.. yy...yy...",
    "focused": "...pppp... ..p....p.. .p..ww..p. p..wppw..p p.wpwwpw.p p.wpwwpw.p p..wppw..p .p..ww..p. ..p....p.. ...pppp...",
    "heat": "....r..... ....rr.... ..r.rrr... ..rrrorr.. .rrroorrr. .rroooorr. .rrooyoor. .roowyyor. ..roywyr.. ...rrrr...",
    "homed": "rrr....rrr r........r r...rr...r ....rr.... ..rrwwrr.. ..rrwwrr.. ....rr.... r...rr...r r........r rrr....rrr",
    "damage": "........ww .......wgw ......wgw. .....wgw.. ....wgw... y..wgw.... yywgw..... .yyw...... nyyy...... nn..yy....",
    "rate": "......yyy. .....yyy.. ....yyy... ...yyy.... ..yyyyyyy. ....yyyy.. ....yyy... ...yyy.... ..yy...... .y........",
    "sewn": "......r... .nnnnrnnn. nssssrssn. nswsrsswsn nssrsssssn nsrssssssn nswrssswsn .nssrsssn. .nnnnrnnn. .....r....",
    "scent": "..r...r..r .rr..rr.rr .rr..rr.rr .r..rr.rr. rr..rr.rr. rr..r..r.. rr.rr.rr.. r..rr.rr.. ..rr..r... ..r..r....",
    "health": ".rr...rr.. rrrr.rrrr. rwrrrrrrr. rwrrrrrrr. rrrrrrrrr. .rrrrrrr.. ..rrrrr.GG ...rrr.GGG ....r..GGG .......GG.",
    "armor": "gggggggggg gwwwggwwdg gwwwggwwdg gwwwggwwdg gggggggggg gwwwggwwdg .gwwggwdg. .gwwggwdg. ..ggggdg.. ....gg....",
    "guarded": "bbbbbbbbbb bcccccccBb bcccccccBb bccwwwwcBb bccwwwwcBb bcccccccBb .bccccBBb. .bcccBBBb. ..bbbbbb.. ....bb....",
    "recharge": "....gg.... ..gggggg.. ..g....g.. ..g.yy.g.. ..gyy..g.. ..gyyyyg.. ..g..yyg.. ..g.yy.g.. ..g....g.. ..gggggg..",
    "den": "...n..n... ..nn..nn.. ..nn..nn.. n........n nn.nnnn.nn nnnnnnnnnn ..nnnnnn.. .nnnnnnnn. .nnnnnnnn. ..nn..nn..",
    "fed": "......GGGG ....GGGGGG ...GGGwGGG ..GGGwGGGG ..GGwGGGG. .GGwGGGGG. .GwGGGG... .wGG...... .E........ E.........",
    "healed": "...GGGG... ...GwwG... ...GwwG... GGGGwwGGGG GwwwwwwwwG GwwwwwwwwG GGGGwwGGGG ...GwwG... ...GwwG... ...GGGG...",
    "web": "pp......cc pppp..cccc pp.pppc.cc ....ww.... ....wwpp.. ..ppww.... ....ww.... cc.cppp.pp cccc..pppp cc......pp",
    "steady": "....GG.... ..GGGGGG.. .GGEGGEGG. .GGGEEGGG. ...GEEG... ....nn.... ....nn.... ..nnnnnn.. .nn.nn.nn. nn..nn..nn",
    "fortified": "ss..ss..ss ss..ss..ss ssssssssss nsssnsssns nnnnnnnnnn ssnsssnsss ssnsssnsss nnnnnnnnnn nsssnsssns nnnnnnnnnn",
    "growing": ".GG....GG. GGGG..GGGG GGGGGGGGGG .GGGEEGGG. ...GEE.... ....EE.... ....EE.... ..nnEEnn.. .nnnnnnnn. ..NNNNNN..",
    "winding": "....yyy... ....yyyy.. ......yyy. .gggg..yyy ggwwgg.yyy gwkkwg.... gwkkwg.oo. ggwwgg.ooo .gggg.oooo ......oooo",
    "surging": "....GG.... ...GGGG... ..GGGGGG.. .GGGwwGGG. ....ww.... ....GG.... ...GGGG... ..GGGGGG.. .GGGwwGGG. ....ww....",
    "laying": "...ooo.... ..oysoo... ..ooooo..o .ooooooo.. .osooooo.o .ooooRoo.. ..ooooo... s..sss..s. nsnsnsnsns .nnnnnnnn.",
    "calling": "..g....g.. ..g....g.. ..gggggg.. ..gyrryg.. ..gggggg.. ...gggg... .......... rr..rr..rr ..rr..rr.. ....rr....",
    "warm": "....y..... ...yy..y.. ...yoy.yy. ..yooyyoy. ..yorooooy .yorrrrooy .yorrrrroy ..yorrroy. ...yoooy.. ....yyy...",
    "asleep": "......pppp ........p. .......p.. ......pppp ppp....... ..p..ppp.. .p.....p.. ppp...p... .....ppp.. ..........",
    "scraps": ".......ww. ......wwww ..rrr.wwg. .rrrrrwg.. rroorrr... rrooorrr.. rrrrrrrR.. .rrrrrRR.. ..rrRRR... ...RRR....",
    "other": "....yy.... ....yy.... ...yyyy... yyyywwyyyy .yyywwyyy. ..yyyyyy.. ..yyyyyy.. .yyy..yyy. .yy....yy. ..........",
}


def draw(name):
    rows = ICONS[name].split()
    assert len(rows) == 10 and all(len(r) == 10 for r in rows), (name, [len(r) for r in rows])
    im = Image.new("RGBA", (12, 12))
    rgb = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != ".":
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    at = (x + 1 + dx, y + 1 + dy)
                    if im.getpixel(at)[3] == 0:
                        im.putpixel(at, rgb(INK))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != ".":
                im.putpixel((x + 1, y + 1), rgb(TONES[c]))
    return im


if __name__ == "__main__":
    done = {name: draw(name) for name in ICONS}
    for name, im in done.items():
        im.save(os.path.join(OUT, "status_%s.png" % name))
    if len(sys.argv) > 1:
        page = Image.new("RGB", (10 * 100, (len(done) + 9) // 10 * 100), (58, 54, 50))
        for i, im in enumerate(done.values()):
            big = im.resize((72, 72), Image.NEAREST)
            page.paste(big, (i % 10 * 100 + 8, i // 10 * 100 + 8), big)
            page.paste(im.resize((24, 24), Image.NEAREST), (i % 10 * 100 + 78, i // 10 * 100 + 70), im.resize((24, 24), Image.NEAREST))
        page.save(sys.argv[1])
    print(len(done), "icons")
