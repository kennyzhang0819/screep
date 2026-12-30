"""The sheets of the third act's designs, on the sand of its arena: docs/images/act3-enemies.png and act3-bosses.png.

python -I tools/pixel/rich/later/act3_sheets.py
"""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "..")]
from PIL import Image, ImageDraw, ImageFont
import core, zombie_act3 as E, act3_bosses as B

DOCS = os.path.join(core.ROOT, "docs", "images")
SAND, GAP, Z = (101, 81, 61), 30, 3
FONT = ImageFont.load_default(18)


def fig(c):
    f = core.Fig()
    f.paint(c.px, False)
    im = f.render(520, 180)
    return im.crop(im.getbbox())


def built(kind, module):
    cell = json.load(open(os.path.join(core.OUT, module + ".json")))[kind]["cell"]
    im = Image.open(os.path.join(core.OUT, kind + "_sheet.png")).convert("RGBA").crop((0, 0, cell, cell))
    return im.crop(im.getbbox())


def sheet(name, rows):
    W = max(sum(i.width * Z + GAP for _, i in r) for r in rows) + GAP
    H = [max(i.height for _, i in r) * Z + 56 for r in rows]
    page, y = Image.new("RGB", (W, sum(H)), SAND), 0
    d = ImageDraw.Draw(page)
    for r, h in zip(rows, H):
        x, y = GAP, y + h
        for text, i in r:
            big = i.resize((i.width * Z, i.height * Z), 0)
            page.paste(big, (x, y - 34 - big.height), big)
            d.text((x, y - 29), text, fill=(250, 240, 220), font=FONT)
            x += big.width + GAP
    page.save(os.path.join(DOCS, name + ".png"))
    print(name, page.size)


zombie, hulk, crawler = ("Zombie", built("basic", "structures")), ("Hulk", built("hulk", "zombie_hulk")), ("Crawler", built("crawler", "zombie_crawler"))
sheet("act3-enemies", [
    [zombie, ("Hexer", fig(E.hexer())), ("Rotter", fig(E.rotter())), ("Doorman", fig(E.doorman())), ("Shrieker (flies)", fig(E.shrieker(cries=True, ring=4))), ("Hurler", fig(E.hurler())), hulk],
    [zombie, ("Leech, for later", fig(E.leech())), ("Grave", fig(E.grave())), ("Grave, broken", fig(E.grave(True))), ("Totem", fig(E.totem())), ("Totem, broken", fig(E.totem(True))), crawler]])
sheet("act3-bosses", [
    [zombie, ("Twins 1: the Sundered", fig(B.sundered())), ("Twins 2: Butcher and Widow", fig(B.butcher_and_widow()))],
    [zombie, ("Parts 1: the Choir, cannot be hurt", fig(B.choir())), ("open, all heads dead", fig(B.choir(True, (0, 1, 2)))), ("a head", fig(B.choir_head(1))), ("dead", fig(B.choir_head(1, True)))],
    [zombie, ("Parts 2: the Weaver, cannot be hurt", fig(B.weaver())), ("open, two arms dead", fig(B.weaver(True, (0, 2)))), ("an arm", fig(B.pillar(3))), ("dead", fig(B.pillar(3, True)))],
    [zombie, ("Phases 1: Shrouded", fig(B.shrouded(1))), ("second", fig(B.shrouded(2))), ("third", fig(B.shrouded(3))), hulk],
    [zombie, ("Phases 2: Legion", fig(B.legion(1))), ("second", fig(B.legion(2))), ("third", fig(B.legion(3))), crawler]])
