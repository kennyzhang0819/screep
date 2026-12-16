"""Draws procedural terrain and HUD assets into assets/sprites/. Run: python art/make_art.py
Uses only local Skia drawing code."""
import math
import os
import grove


from ink import INK, W, Sprite, dark, light, mix

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "sprites")
T = 180


def out(name):
    return os.path.join(OUT, name + ".png")

def plates():
    for lv, (top, side) in enumerate(PLATES):
        s = Sprite(T, T)
        s.shadow(Sprite.oval(90, 112, 68, 34), dy=6, blur=8, alpha=110)
        s.toon(Sprite.oval(90, 112, 70, 34), side, hl=False)
        s.toon(Sprite.oval(90, 100, 70, 34), top, hl=False)
        s.stroke(Sprite.oval(90, 100, 52, 22), 3, dark(top, 0.2))
        for i in range(lv + 1):
            x = 90 + (i - lv / 2) * 26
            st = []
            for k in range(10):
                a = -math.pi / 2 + k * math.pi / 5
                rr = 11 if k % 2 == 0 else 5
                st.append((x + math.cos(a) * rr, 128 + math.sin(a) * rr))
            p = Sprite.poly(st)
            s.fill(p, "#fff3a0")
            s.stroke(p, 3.5)
        s.save(out("plate_%d" % (lv + 1)))


def star(cx, cy, ro, ri, n=5):
    pts = []
    for i in range(n * 2):
        a = -math.pi / 2 + i * math.pi / n
        r = ro if i % 2 == 0 else ri
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return Sprite.poly(pts)


def ui():
    s = Sprite(96, 96)
    s.toon(Sprite.oval(48, 48, 36, 36), "#ffcf3f", shade="#e9a321")
    s.stroke(Sprite.oval(48, 48, 24, 24), 5, "#e09a1f")
    s.fill(Sprite.rrect(42, 32, 12, 32, 5), "#e09a1f")
    s.save(out("ui_coin"))

    s = Sprite(96, 96)
    heart = Sprite.poly([(48, 82), (14, 50), (16, 22), (36, 14), (48, 28), (60, 14), (80, 22), (82, 50)], smooth=True)
    s.toon(heart, "#ff5d73")
    s.save(out("ui_heart"))

    s = Sprite(120, 120)
    s.toon(star(60, 62, 52, 22), "#ffd35a", shade="#f0a92a")
    s.save(out("ui_star"))
    s = Sprite(120, 120)
    s.toon(star(60, 62, 52, 22), "#4a3d6e", shade="#3a2f58", hl=False)
    s.save(out("ui_star_empty"))

    btn("ui_btn_play", "#7fd36b", lambda s: s.toon(Sprite.poly([(52, 38), (94, 64), (52, 90)]), "#ffffff", outline=7, hl=False))
    btn("ui_btn_pause", "#ffb84d", lambda s: [s.toon(Sprite.rrect(x, 40, 16, 48, 5), "#ffffff", outline=7, hl=False) for x in (44, 68)])
    btn("ui_btn_resume", "#ffb84d", lambda s: s.toon(Sprite.poly([(52, 38), (94, 64), (52, 90)]), "#ffffff", outline=7, hl=False))
    for n in (1, 2, 3):
        def ff(s, n=n):
            for i in range(n):
                x = 64 + (i - (n - 1) / 2) * 20 - 14
                s.toon(Sprite.poly([(x, 44), (x + 26, 64), (x, 84)]), "#ffffff", outline=6, hl=False)
        btn("ui_btn_speed%d" % n, "#6ec5ff", ff)
    btn("ui_btn_up", "#7fd36b", lambda s: s.toon(Sprite.poly([(64, 32), (96, 66), (76, 66), (76, 96), (52, 96), (52, 66), (32, 66)]), "#ffffff", outline=6, hl=False), size=112)
    btn("ui_btn_sell", "#ffcf3f", _sell_icon, size=112)
    btn("ui_btn_again", "#7fd36b", lambda s: (s.stroke(_arc(64, 64, 26), 12, "#ffffff"), s.fill(Sprite.poly([(84, 30), (100, 54), (72, 54)]), "#ffffff")))
    btn("ui_btn_max", "#c3cad6", lambda s: s.toon(star(56, 58, 28, 12), "#ffffff", outline=6, hl=False), size=112)

    s = Sprite(96, 96)
    o = Sprite.oval(48, 48, 34, 34)
    s.stroke(o, 16)
    s.stroke(o, 9, "#ff4d5e")
    s.line([(26, 70), (70, 26)], 16)
    s.line([(26, 70), (70, 26)], 9, "#ff4d5e")
    s.save(out("ui_no"))

    s = Sprite(72, 72)
    arrow = Sprite.poly([(14, 10), (58, 10), (36, 52)], smooth=False)
    s.toon(arrow, "#ff4d5e", outline=7)
    s.save(out("ui_focus"))

    card = Sprite(180, 200)
    c = Sprite.rrect(10, 10, 160, 180, 30)
    card.shadow(c, dy=8, blur=6, alpha=110)
    card.toon(c, "#fff1d6", shade="#f2dcb4", hl=False)
    card.save(out("ui_card"))


def _sell_icon(s):
    for i, y in enumerate((84, 70, 56)):
        c = Sprite.oval(64, y, 26, 10)
        s.toon(Sprite.rrect(38, y - 10, 52, 14, 7), "#e9a321", outline=5, hl=False)
        s.toon(c, "#fff3a0", outline=5, hl=False)
    s.toon(Sprite.poly([(64, 18), (82, 38), (46, 38)]), "#ffffff", outline=5, hl=False)


def _arc(cx, cy, r):
    import skia
    p = skia.Path()
    p.addArc(skia.Rect.MakeLTRB(cx - r, cy - r, cx + r, cy + r), -60, 300)
    return p


def btn(name, col, icon, size=128):
    s = Sprite(size, size)
    c = size / 2
    r = size / 2 - 10
    s.shadow(Sprite.oval(c, c, r, r), dy=6, blur=5, alpha=120)
    s.toon(Sprite.oval(c, c, r, r), col, outline=W, hl_alpha=170)
    if size != 128:
        s.c.save()
        s.c.scale(size / 128, size / 128)
    icon(s)
    if size != 128:
        s.c.restore()
    s.save(out(name))





PLATES = [("#877ea0","#554878"),("#7cdcdf","#367f92"),("#ffd356","#ac583d")]


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    grove.terrain(out)
    for name in grove.THEMES:
        grove.themed(out, name)
    for draw in [plates, ui]:
        draw()
