"""The sheet of the snow's boss and the three tries for its small enemy, docs/images/act3-snow-second.png: beside units of the game on the floor of the snow arena,
at x4 and x2, at x1 with their mirror images, and as black shapes."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw, ImageOps
import snow_boss, snow_small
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
    b = boss()
    tries = [snow_small.still(k) for k in snow_small.TRIES]
    guard, wolf, snapper, quillback, titan, mammoth = (ours(k) for k in ("guard", "wolf", "snapper", "quillback", "titan", "mammoth"))
    sheet = Image.new("RGB", (W, 1464), BG)
    d = ImageDraw.Draw(sheet)
    say = lambda x, y, t: d.text((x, y), t, fill=TEXT, font_size=20)
    say(20, 8, "small, x4: 1 lampling, 2 lancer, 3 picker, beside Guard, Wolf, Snapper, Quillback")
    line = [*tries, guard, wolf, snapper, quillback]
    sheet.paste(big(row(line, 300, 46, (300, 400), 14), 4).convert("RGB"), (20, 36))
    say(1260, 8, "x2")
    sheet.paste(big(row(line, 280, 46, (300, 400), 10), 2).convert("RGB"), (1260, 36))
    say(1260, 140, "x1, and mirrored")
    sheet.paste(row(line, 280, 46, (300, 400), 10).convert("RGB"), (1260, 166))
    sheet.paste(ImageOps.mirror(row(line, 280, 46, (300, 400), 10)).convert("RGB"), (1550, 166))
    say(20, 232, "the boss, x4, beside Titan and Mammoth")
    sheet.paste(big(row([tries[2], b, titan, mammoth], 460, 136, (300, 330), 14), 4).convert("RGB"), (20, 260))
    say(20, 816, "on the frozen pond, x4")
    sheet.paste(big(row([tries[0], b, tries[1]], 260, 150, (470, 385), 12), 4).convert("RGB"), (20, 844))
    say(1080, 816, "x2, as in the game")
    m = ImageOps.mirror
    sheet.paste(big(row([wolf, guard, titan, guard, m(tries[2]), m(b), m(tries[1])], 400, 150, (320, 330), 3), 2).convert("RGB"), (1080, 844))
    shade = lambda im: Image.composite(Image.new("RGBA", im.size, (18, 20, 30, 255)), Image.new("RGBA", im.size), im.getchannel("A"))
    say(1080, 1160, "black, x2")
    d.rectangle((1080, 1188, W - 1, 1443), fill=PALE)
    x = 1100
    for im in (b, *tries, guard, wolf):
        im = big(shade(im), 2)
        sheet.paste(im, (x, 1430 - im.height), im)
        x += im.width + 18
    sheet.save(out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "docs", "images", "act3-snow-second.png"))
