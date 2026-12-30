"""The sheet of the snow's boss and its kin, docs/images/snow-family.png: beside units of the game on the floor of the snow arena,
at x4 and x2, at x1 with their mirror images, and as black shapes."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw, ImageOps
import ice, ice_hunter
from core import OUT, ROOT

W, BG, PALE, TEXT, ON = 1880, (24, 27, 35), (128, 142, 158), (214, 216, 212), (242, 170, 62)


def cut(im):
    return im.crop(im.getbbox())


def boss():
    return ice.picture(ice_hunter.hunter())


def ours(kind):
    return cut(Image.open(os.path.join(OUT, kind + ".png")).convert("RGBA"))


def row(ims, w, h, at, gap):
    """Units on a cut of the floor, feet on one line, at x1."""
    c = Image.open(os.path.join(OUT, "maps", "arena_snow.png")).convert("RGBA").crop((*at, at[0] + w, at[1] + h))
    x = (w - sum(i.width for i in ims) - gap * (len(ims) - 1)) // 2
    for i in ims:
        c.alpha_composite(i, (x, h - 9 - i.height))
        x += i.width + gap
    return c


def big(im, k):
    return im.resize((im.width * k, im.height * k), Image.NEAREST)


def main(out):
    b = boss()
    kin = {k: ice.picture(c) for k, c in (("picker", ice.picker()), ("lampling", ice.lampling()), ("charger", ice.lancer()), ("flyer", ice.ray()), ("flyer_up", ice.ray(1.0)), ("nest", ice.lantern()), ("nest_broken", ice.lantern(True)))}
    guard, wolf, titan = (ours(k) for k in ("guard", "wolf", "titan"))
    for k in ("flyer", "flyer_up"):  # up in the air, as in the game
        fly = kin[k]
        kin[k] = Image.new("RGBA", (fly.width, fly.height + 12))
        kin[k].paste(fly)
    sheet = Image.new("RGB", (W, 1610), BG)
    d = ImageDraw.Draw(sheet)
    say = lambda x, y, t: d.text((x, y), t, fill=TEXT, font_size=20)
    say(20, 8, "x4: Picker, Lampling, Lancer, Ice Ray (fins down, fins up), the Lantern whole and broken, beside Guard and Wolf")
    sheet.paste(big(row([kin["picker"], kin["lampling"], kin["charger"], kin["flyer"], kin["flyer_up"], kin["nest"], kin["nest_broken"], guard, wolf], 460, 76, (300, 390), 3), 4).convert("RGB"), (20, 36))
    say(20, 352, "x4: the boss, beside Titan and Guard")
    sheet.paste(big(row([kin["picker"], b, titan, guard], 460, 136, (300, 330), 20), 4).convert("RGB"), (20, 380))
    say(20, 936, "x2, as in the game")
    m = ImageOps.mirror
    foes = [m(kin[k]) for k in ("charger", "picker", "picker", "flyer", "lampling")]
    sheet.paste(big(row([wolf, guard, guard, titan, guard, *foes, m(b), m(kin["nest"])], 620, 140, (270, 330), 4), 2).convert("RGB"), (20, 964))
    say(1290, 936, "x1, and mirrored")
    line = row([*(kin[k] for k in ("picker", "lampling", "charger", "flyer", "nest")), b], 560, 136, (300, 330), 10)
    sheet.paste(line.convert("RGB"), (1290, 964)); sheet.paste(m(line).convert("RGB"), (1290, 1108))
    shade = lambda im: Image.composite(Image.new("RGBA", im.size, (18, 20, 30, 255)), Image.new("RGBA", im.size), im.getchannel("A"))
    say(20, 1256, "black, x2")
    d.rectangle((20, 1284, W - 20, 1590), fill=PALE)
    x = 40
    for im in (kin["picker"], kin["lampling"], kin["charger"], kin["flyer"], kin["flyer_up"], kin["nest"], kin["nest_broken"], b, titan, guard, wolf):
        im = big(shade(im), 2)
        sheet.paste(im, (x, 1570 - im.height), im)
        x += im.width + 22
    print(x)
    sheet.save(out)


def clips(out):
    """Every clip of every one of them, a row each: docs/images/snow-clips.png."""
    import orcs
    films = [orcs.film(clips_(), 2 if k != "ice_hunter" else 1, (52, 58, 70, 255)) for k, (clips_, *_) in ice.KINDS.items()]
    left, right = films[:5], films[5]
    w = max(f.width for f in left)
    im = Image.new("RGB", (max(w, right.width), sum(f.height + 8 for f in films)), BG)
    y = 0
    for f in films:
        im.paste(f.convert("RGB"), (0, y)); y += f.height + 8
    im.save(out, optimize=True)


if __name__ == "__main__":
    at = os.path.join(ROOT, "docs", "images")
    main(os.path.join(at, "snow-family.png"))
    clips(os.path.join(at, "snow-clips.png"))
