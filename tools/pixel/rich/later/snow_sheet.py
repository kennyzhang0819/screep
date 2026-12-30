"""The sheet of the snow's first two enemies, docs/images/act3-snow-first.png: beside units of the game on the floor of the snow arena,
at x4 and x2, at x1 with their mirror images, and the black shapes they were chosen from."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw, ImageOps
import snow_boss, snow_shapes, snow_small
from core import OUT, ROOT, Fig

W, BG, PALE, TEXT, ON = 1880, (24, 27, 35), (128, 142, 158), (214, 216, 212), (242, 170, 62)


def cut(im):
    return im.crop(im.getbbox())


def boss():
    f = Fig()
    dict.update(f._px, snow_boss.still().px)
    return cut(f.render(260, 50))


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
    b, s = boss(), cut(snow_small.still().render(48, 8))
    guard, wolf, titan, mammoth = (ours(k) for k in ("guard", "wolf", "titan", "mammoth"))
    sheet = Image.new("RGB", (W, 1450), BG)
    d = ImageDraw.Draw(sheet)
    say = lambda x, y, t, c=TEXT: d.text((x, y), t, fill=c, font_size=20)
    say(20, 8, "x4")
    sheet.paste(big(row([s, guard, wolf, b, titan, mammoth], 460, 136, (300, 330), 7), 4).convert("RGB"), (20, 36))
    say(20, 594, "x2, as in the game")
    crowd = [wolf, guard, titan, guard, ImageOps.mirror(s), ImageOps.mirror(b), ImageOps.mirror(s), ImageOps.mirror(s)]
    sheet.paste(big(row(crowd, 440, 136, (300, 330), 5), 2).convert("RGB"), (20, 622))
    say(920, 594, "x1, and mirrored")
    sheet.paste(row([s, b, ImageOps.mirror(b), ImageOps.mirror(s)], 440, 136, (300, 330), 10).convert("RGB"), (920, 622))
    ink = (18, 20, 30, 255)
    shade = lambda im: Image.composite(Image.new("RGBA", im.size, ink), Image.new("RGBA", im.size), im.getchannel("A"))
    say(20, 910, "shapes to choose from, x2 (the small ones x4); then the two as they are now")
    d.rectangle((20, 938, W - 20, 1430), fill=PALE)
    ims = [(big(snow_shapes.picture(snow_shapes.shape(f), ink), 2), i == 0) for i, f in enumerate(snow_shapes.BOSSES)]
    ims += [(big(snow_shapes.picture(snow_shapes.shape(f), ink), 4), i == 0) for i, f in enumerate(snow_shapes.SMALL)]
    ims += [(big(shade(s), 4), None), (big(shade(b), 2), None)]
    x, y = 40, 1180
    for im, chosen in ims:
        if x + im.width > W - 30:
            x, y = 40, y + 236
        sheet.paste(im, (x, y - im.height), im)
        if chosen:
            d.rectangle((x, y + 6, x + im.width, y + 11), fill=ON)
        x += im.width + 28
    print(x, y)
    sheet.save(out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "docs", "images", "act3-snow-first.png"))
