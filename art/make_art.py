"""Draws every sprite into assets/sprites/. Run: python art/make_art.py
Sprites are 2x game size (one tile = 180 px here, 90 px in game)."""
import json
import math
import os
import random
import sys

from ink import INK, W, Sprite, dark, light, mix

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "sprites")
T = 180


def out(name):
    return os.path.join(OUT, name + ".png")


# ---------------------------------------------------------------- monsters
# Monster canvases are 256 px; the body is ~180 px across so the game can scale by radius.

def monster_base(s, body, base, seed, squash=1.0):
    s.shadow(Sprite.oval(128, 214, 70, 16), dy=0, blur=6, alpha=80)
    s.toon(body, base)


def crawler():
    s = Sprite(256, 256)
    body = Sprite.blob(128, 140, 84, 74, n=10, jitter=0.06, seed=3)
    feet = [Sprite.oval(128 + dx, 206, 20, 13) for dx in (-50, -18, 18, 50)]
    for f in feet:
        s.toon(f, "#5fae6b", hl=False)
    monster_base(s, body, "#7ed38c", 3)
    s.fill(Sprite.oval(128, 178, 40, 12), dark("#7ed38c", 0.15))
    s.eyes(128, 120, 22, 34)
    s.curve((104, 168), (128, 182), (152, 168), W * 0.8)
    s.save(out("enemy_crawler"))


def skitter():
    s = Sprite(256, 256)
    for i in range(3):
        y = 120 + i * 26
        for sd in (-1, 1):
            s.line([(128 + sd * 50, y), (128 + sd * 92, y - 14 + i * 10), (128 + sd * 104, y + 16 + i * 6)], 10)
            s.line([(128 + sd * 50, y), (128 + sd * 92, y - 14 + i * 10), (128 + sd * 104, y + 16 + i * 6)], 4, "#d9a531")
    body = Sprite.blob(128, 140, 66, 58, n=9, jitter=0.07, seed=8)
    monster_base(s, body, "#f6c544", 8)
    for i in range(3):
        s.curve((92 + i * 26, 92), (100 + i * 26, 80), (108 + i * 26, 92), 6, dark("#f6c544", 0.3))
    s.eyes(128, 132, 17, 24, look=(0.25, 0.0))
    s.line([(118, 166), (124, 160), (130, 166), (136, 160), (142, 166)], 5)
    s.save(out("enemy_skitter"))


def shellback():
    s = Sprite(256, 256)
    head = Sprite.blob(128, 168, 58, 46, n=8, jitter=0.05, seed=5)
    s.toon(head, "#c9a7e8")
    shell = Sprite.poly([(40, 150), (60, 78), (128, 44), (196, 78), (216, 150)], smooth=True)
    shell = Sprite.union(shell, Sprite.rrect(36, 126, 184, 40, 20))
    s.shadow(Sprite.oval(128, 214, 80, 16), dy=0, blur=6, alpha=80)
    s.toon(shell, "#8d99ae")
    for x, y, r in [(128, 92, 22), (82, 118, 16), (174, 118, 16), (128, 134, 12)]:
        plate = Sprite.blob(x, y, r, r * 0.85, n=6, jitter=0.1, seed=x)
        s.toon(plate, "#b7c1d1", outline=W * 0.6, hl=False)
    s.line([(44, 150), (212, 150)], W)
    s.eyes(128, 182, 14, 22, look=(0, 0.2))
    s.save(out("enemy_shellback"))


def shade():
    s = Sprite(256, 256)
    pts = [(128, 40), (178, 70), (200, 130), (196, 210), (172, 190), (150, 216), (128, 192),
           (106, 216), (84, 190), (60, 210), (56, 130), (78, 70)]
    body = Sprite.poly(pts, smooth=True)
    s.toon(body, "#6a4fa3", shade="#4a3478")
    s.c.save()
    s.c.clipPath(body, doAntiAlias=True)
    s.fill(Sprite.oval(128, 100, 70, 40), "#8a6cc6", 120)
    s.c.restore()
    s.stroke(body, W)
    for sd in (-1, 1):
        e = Sprite.poly([(128 + sd * 14, 112), (128 + sd * 50, 100), (128 + sd * 40, 128)], smooth=False)
        s.fill(e, "#fff36b")
        s.stroke(e, W * 0.6)
    s.curve((108, 156), (128, 146), (148, 156), W * 0.8)
    s.save(out("enemy_shade"))


def splitter():
    s = Sprite(256, 256)
    left = Sprite.blob(100, 140, 64, 72, n=9, jitter=0.06, seed=11)
    right = Sprite.blob(156, 140, 64, 72, n=9, jitter=0.06, seed=12)
    body = Sprite.union(left, right)
    s.shadow(Sprite.oval(128, 214, 84, 16), dy=0, blur=6, alpha=80)
    s.toon(body, "#ef6f6c")
    s.curve((128, 76), (120, 140), (130, 206), W * 0.8, dark("#ef6f6c", 0.5))
    s.eyes(96, 124, 17, 0)
    s.eyes(160, 124, 17, 0, look=(-0.1, 0.1))
    for x in (96, 160):
        s.curve((x - 14, 166), (x, 176), (x + 14, 166), W * 0.7)
    s.save(out("enemy_splitter"))


def moth():
    s = Sprite(256, 256)
    for sd in (-1, 1):
        wing = Sprite.blob(128 + sd * 62, 110, 56, 70, n=8, jitter=0.1, seed=20 + sd, rot=sd * 0.4)
        s.toon(wing, "#d8c6f0", hl=False)
        s.fill(Sprite.oval(128 + sd * 66, 104, 18, 22), "#b49ad8")
        s.stroke(Sprite.oval(128 + sd * 66, 104, 18, 22), W * 0.6)
        low = Sprite.blob(128 + sd * 44, 170, 34, 36, n=7, jitter=0.1, seed=30 + sd)
        s.toon(low, "#c3abe6", hl=False)
    body = Sprite.blob(128, 132, 32, 66, n=8, jitter=0.04, seed=4)
    s.toon(body, "#f1e6ff")
    for i in range(3):
        s.curve((104, 140 + i * 18), (128, 148 + i * 18), (152, 140 + i * 18), 5, "#b49ad8")
    for sd in (-1, 1):
        s.curve((128 + sd * 10, 72), (128 + sd * 20, 40), (128 + sd * 40, 36), 6)
        s.fill(Sprite.oval(128 + sd * 40, 36, 8, 8), INK)
    s.eyes(128, 98, 13, 15)
    s.save(out("enemy_moth"))


def boogeyman():
    s = Sprite(256, 256)
    spikes = []
    for i in range(9):
        a = math.pi + i * math.pi / 8
        spikes += [(128 + math.cos(a - 0.12) * 80, 140 + math.sin(a - 0.12) * 74),
                   (128 + math.cos(a) * 118, 140 + math.sin(a) * 110)]
    fur = Sprite.poly(spikes + [(208, 170), (190, 226), (66, 226), (48, 170)], smooth=False)
    s.shadow(Sprite.oval(128, 226, 96, 18), dy=0, blur=8, alpha=100)
    s.toon(fur, "#3d2c5e", shade="#2a1d44")
    body = Sprite.blob(128, 150, 88, 78, n=10, jitter=0.05, seed=9)
    s.toon(body, "#4b3773", shade="#33244f")
    s.eyes(128, 128, 22, 34, look=(0, 0.25), angry=True, color="#ffde4a", pupil="#c0182a")
    mouth = Sprite.poly([(84, 172), (172, 172), (158, 200), (98, 200)], smooth=False)
    s.fill(mouth, "#1d1424")
    for i in range(5):
        x = 92 + i * 18
        s.fill(Sprite.poly([(x, 172), (x + 14, 172), (x + 7, 186)]), "#ffffff")
    s.stroke(mouth, W * 0.8)
    s.save(out("enemy_boogeyman"))


# ---------------------------------------------------------------- props

def sock():
    s = Sprite(T, T)
    shape = Sprite.poly([(70, 34), (112, 34), (112, 104), (150, 116), (152, 148), (110, 152), (72, 132)], smooth=False)
    s.shadow(shape, dy=8)
    s.toon(shape, "#ef8fa6")
    s.c.save()
    s.c.clipPath(shape, doAntiAlias=True)
    for y in (58, 82):
        s.fill(Sprite.rrect(60, y, 70, 12, 4), "#ffe08a")
    s.fill(Sprite.oval(148, 134, 26, 22), "#ffffff")
    s.c.restore()
    s.toon(Sprite.rrect(64, 26, 54, 22, 9), "#ffffff", outline=W * 0.8, hl=False)
    s.stroke(shape, W)
    s.save(out("prop_sock"))


def books():
    s = Sprite(T, T)
    cols = ["#e8605a", "#5b8fe0", "#8cc95a", "#f4b844"]
    s.shadow(Sprite.rrect(30, 112, 124, 34, 6), dy=8)
    for i in range(4):
        w = 130 - i * 12
        x = 24 + (i % 2) * 12 + i * 3
        y = 118 - i * 28
        b = Sprite.rrect(x, y, w, 30, 6)
        s.toon(b, cols[i], outline=W * 0.9, hl=False)
        s.fill(Sprite.rrect(x + w - 16, y + 5, 10, 20, 3), "#fff6dc")
        s.line([(x + 12, y + 10), (x + w - 28, y + 10)], 4, light(cols[i], 0.5))
    s.save(out("prop_books"))


def toybox():
    s = Sprite(T, T)
    box = Sprite.rrect(30, 62, 120, 96, 12)
    s.shadow(box, dy=8)
    s.toon(box, "#d9773e")
    for x in (58, 90, 122):
        s.line([(x, 72), (x, 150)], 4, dark("#d9773e", 0.25))
    lid = Sprite.rrect(22, 44, 136, 30, 10)
    s.toon(lid, "#f2954f", hl=False)
    star = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        rr = 24 if i % 2 == 0 else 11
        star.append((90 + math.cos(a) * rr, 112 + math.sin(a) * rr))
    st = Sprite.poly(star)
    s.fill(st, "#ffe27a")
    s.stroke(st, W * 0.7)
    s.toon(Sprite.oval(52, 38, 16, 16), "#5bc0eb", outline=W * 0.8)  # a ball peeking out
    s.save(out("prop_toybox"))


def laundry():
    s = Sprite(2 * T, 2 * T)
    s.shadow(Sprite.oval(180, 290, 150, 50), dy=0, blur=10, alpha=90)
    blobs = [(110, 230, 92, 70, "#7aa6e0", 1), (250, 236, 96, 70, "#efe6cf", 2), (178, 150, 96, 74, "#e48c68", 3),
             (272, 138, 64, 56, "#93d39f", 4), (92, 140, 60, 52, "#c79ad8", 5), (180, 270, 70, 48, "#f4cb5c", 6)]
    for x, y, rx, ry, col, sd in blobs:
        b = Sprite.blob(x, y, rx, ry, n=8, jitter=0.12, seed=sd)
        s.toon(b, col)
        rnd = random.Random(sd)
        for k in range(2):
            ox, oy = rnd.uniform(-0.4, 0.3) * rx, rnd.uniform(-0.3, 0.3) * ry
            s.curve((x + ox, y + oy), (x + ox + 18, y + oy + 14), (x + ox + 40, y + oy + 4), 5, dark(col, 0.3))
    # a sock sleeve flopping out
    arm = Sprite.poly([(290, 210), (340, 230), (338, 262), (296, 252)], smooth=True)
    s.toon(arm, "#7aa6e0", hl=False)
    s.save(out("prop_laundry"))


# ---------------------------------------------------------------- towers

PLATES = [("#b07a4a", "#8a5a32"), ("#c3cad6", "#8a93a6"), ("#ffd35a", "#d99a28")]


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


def t_slingshot():
    s = Sprite(T, T)
    wood = "#b8743f"
    fork = Sprite.poly([(76, 150), (76, 100), (38, 46), (58, 32), (90, 76), (122, 32), (142, 46), (104, 100), (104, 150)])
    s.toon(fork, wood)
    s.curve((48, 40), (90, 100), (132, 40), 11, "#1d1424")
    s.curve((48, 40), (90, 100), (132, 40), 6, "#e0483f")
    s.toon(Sprite.oval(90, 88, 17, 13), "#7a4a2a", outline=W * 0.8, hl=False)
    s.toon(Sprite.oval(90, 84, 12, 11), "#b9b4c4", outline=W * 0.6)
    for y in (112, 130):
        s.line([(78, y), (102, y)], 6, "#efdcae")
    s.save(out("tower_slingshot"))


def t_bubble():
    s = Sprite(T, T)
    s.line([(66, 152), (104, 80)], 20)
    s.line([(66, 152), (104, 80)], 11, "#f08ac0")
    ring = Sprite.oval(114, 58, 34, 34)
    s.stroke(ring, 22)
    s.stroke(ring, 12, "#f08ac0")
    s.fill(Sprite.oval(114, 58, 26, 26), "#bfe9ff", 120)
    s.fill(Sprite.oval(104, 48, 8, 6), "#ffffff", 200)
    for x, y, r in [(48, 58, 17), (40, 104, 11), (154, 108, 13)]:
        b = Sprite.oval(x, y, r, r)
        s.fill(b, "#bfe9ff", 150)
        s.stroke(b, 5, "#3b6ea0")
        s.fill(Sprite.oval(x - r * 0.35, y - r * 0.35, r * 0.28, r * 0.25), "#ffffff")
    s.save(out("tower_bubble"))


def t_mortar():
    s = Sprite(T, T)
    base = Sprite.rrect(48, 98, 84, 40, 14)
    s.toon(base, "#7c6ad0", hl=False)
    barrel = Sprite.poly([(60, 108), (66, 46), (114, 46), (120, 108)])
    s.toon(barrel, "#9aa3b5")
    for y in (64, 86):
        s.line([(64, y), (116, y)], 5, dark("#9aa3b5", 0.25))
    mouth = Sprite.oval(90, 46, 26, 11)
    s.fill(mouth, "#1d1424")
    s.stroke(mouth, W * 0.9)
    for x, col in [(70, "#5ec8e5"), (110, "#ff8a5c")]:
        m = Sprite.oval(x, 124, 9, 9)
        s.toon(m, col, outline=4)
    s.save(out("tower_mortar"))


def t_robot():
    s = Sprite(T, T)
    for sd in (-1, 1):
        s.toon(Sprite.rrect(90 + sd * 22 - 8, 112, 16, 28, 5), "#8f9bb0", outline=W * 0.7, hl=False)
    body = Sprite.rrect(50, 56, 80, 64, 14)
    s.toon(body, "#c9d2de")
    head = Sprite.rrect(60, 22, 60, 42, 12)
    s.toon(head, "#dbe3ec")
    s.line([(90, 22), (90, 8)], 6)
    s.toon(Sprite.oval(90, 8, 7, 7), "#ff5d5d", outline=4, hl=False)
    visor = Sprite.rrect(68, 34, 44, 18, 8)
    s.fill(visor, "#2b2f3d")
    s.fill(Sprite.oval(80, 43, 6, 6), "#ff5d5d")
    s.fill(Sprite.oval(100, 43, 6, 6), "#ff5d5d")
    s.stroke(visor, 4)
    s.toon(Sprite.oval(90, 88, 13, 13), "#ffd35a", outline=W * 0.7)
    for sd in (-1, 1):
        fist = Sprite.oval(90 + sd * 50, 92, 16, 16)
        s.toon(fist, "#a9b4c5", outline=W * 0.8)
    s.line([(130, 70), (148, 70)], 7)
    s.line([(148, 56), (148, 84)], 9)
    s.line([(148, 56), (148, 84)], 4, "#ffd35a")
    s.save(out("tower_robot"))


def t_nightlight():
    s = Sprite(T, T)
    s.fill(Sprite.oval(90, 66, 64, 64), "#fff2a6", 70)
    s.fill(Sprite.oval(90, 66, 46, 46), "#fff2a6", 90)
    plug = Sprite.rrect(70, 104, 40, 34, 8)
    s.toon(plug, "#efe9de", hl=False)
    bulb = Sprite.poly([(90, 26), (122, 50), (118, 92), (90, 110), (62, 92), (58, 50)], smooth=True)
    s.toon(bulb, "#ffe66b", shade="#f5c33b")
    moon = skia_moon(90, 66)
    s.fill(moon, "#fff9d8")
    s.stroke(moon, 4, dark("#ffe66b", 0.4))
    s.save(out("tower_nightlight"))


def skia_moon(cx, cy):
    import skia
    a = Sprite.oval(cx, cy, 20, 20)
    b = Sprite.oval(cx + 10, cy - 6, 17, 17)
    return skia.Op(a, b, skia.PathOp.kDifference_PathOp)


def t_piggy():
    s = Sprite(T, T)
    for x in (66, 112):
        s.toon(Sprite.rrect(x - 8, 110, 16, 26, 6), "#ee8fb3", outline=W * 0.7, hl=False)
    body = Sprite.blob(88, 92, 58, 44, n=9, jitter=0.03, seed=2)
    ear = Sprite.poly([(62, 58), (70, 30), (88, 54)])
    s.toon(ear, "#ee8fb3", hl=False)
    s.toon(body, "#f7a9c7")
    snout = Sprite.oval(140, 96, 18, 15)
    s.toon(snout, "#f28fb5", outline=W * 0.8, hl=False)
    for dx in (-6, 6):
        s.fill(Sprite.oval(140 + dx, 96, 3.5, 5), "#a14a70")
    s.fill(Sprite.oval(112, 78, 6, 7), INK)
    s.fill(Sprite.oval(110, 76, 2, 2), "#ffffff")
    s.fill(Sprite.rrect(74, 50, 30, 8, 4), "#8a3c5c")
    s.curve((30, 92), (20, 80), (32, 72), 6)
    s.toon(Sprite.oval(89, 40, 13, 13), "#ffd35a", outline=W * 0.7)
    s.save(out("tower_piggy"))


# ---------------------------------------------------------------- shots, fx, ui

def shots():
    s = Sprite(48, 48)
    s.toon(Sprite.blob(24, 24, 13, 11, n=7, jitter=0.12, seed=7), "#b8b2a6", outline=5)
    s.save(out("shot_slingshot"))
    s = Sprite(64, 64)
    b = Sprite.oval(32, 32, 24, 24)
    s.fill(b, "#bfe9ff", 120)
    s.stroke(b, 5, "#3b6ea0")
    s.fill(Sprite.oval(24, 22, 7, 5), "#ffffff")
    s.save(out("shot_bubble"))
    s = Sprite(56, 56)
    s.toon(Sprite.oval(28, 28, 18, 18), "#5ec8e5", outline=5, hl_alpha=220)
    s.curve((18, 30), (28, 22), (38, 34), 4, "#ffffff", 180)
    s.save(out("shot_mortar"))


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


# ---------------------------------------------------------------- room pieces

def bed():
    s = Sprite(T, 2 * T)
    frame = Sprite.rrect(14, 10, 152, 340, 22)
    s.shadow(frame, dy=10, blur=10, alpha=120)
    s.toon(frame, "#a8683a", hl=False)
    s.toon(Sprite.rrect(14, 6, 152, 40, 16), "#c07d48", hl=False)
    mattress = Sprite.rrect(28, 40, 124, 296, 16)
    s.fill(mattress, "#fdf6ea")
    pillow = Sprite.blob(90, 92, 52, 30, n=8, jitter=0.05, seed=4)
    s.toon(pillow, "#ffffff", shade="#e3e0f4", hl=False)
    head = Sprite.oval(90, 96, 28, 26)
    s.toon(head, "#f6c9a2", hl=False)
    hair = Sprite.poly([(62, 96), (64, 70), (90, 62), (116, 70), (118, 96), (104, 82), (90, 88), (76, 80)], smooth=True)
    s.toon(hair, "#6a3f2a", hl=False)
    for dx in (-10, 10):
        s.curve((90 + dx - 6, 102), (90 + dx, 107), (90 + dx + 6, 102), 4)
    s.fill(Sprite.oval(78, 112, 5, 3), "#f19aa0")
    s.fill(Sprite.oval(102, 112, 5, 3), "#f19aa0")
    blanket = Sprite.poly([(24, 128), (90, 120), (156, 128), (160, 336), (20, 336)], smooth=False)
    s.toon(blanket, "#6f9ce8", hl=False)
    s.c.save()
    s.c.clipPath(blanket, doAntiAlias=True)
    for y in range(160, 340, 44):
        for x in range(30, 160, 44):
            s.toon(star(x + (y // 44 % 2) * 22, y, 10, 5), "#ffe27a", outline=3, hl=False)
    s.c.restore()
    s.toon(Sprite.rrect(20, 122, 140, 22, 10), "#ffffff", shade="#dfe6f7", hl=False, outline=W * 0.8)
    s.stroke(frame, W)
    s.save(out("bed"))


def closet():
    s = Sprite(T, T + 40)
    body = Sprite.rrect(8, 6, 164, 208, 12)
    s.shadow(body, dy=8, blur=8, alpha=120)
    s.toon(body, "#8a5a3c", hl=False)
    s.toon(Sprite.rrect(2, 0, 176, 26, 8), "#a06a46", hl=False)
    gap = Sprite.rrect(82, 34, 16, 166, 4)
    s.fill(gap, "#c87cff")
    s.fill(Sprite.rrect(86, 40, 8, 154, 3), "#f3d6ff")
    for x in (20, 100):
        d = Sprite.rrect(x, 34, 60, 166, 8)
        s.toon(d, "#9c6a48", hl=False, outline=W * 0.8)
        s.stroke(Sprite.rrect(x + 10, 46, 40, 60, 6), 4, dark("#9c6a48", 0.3))
        s.stroke(Sprite.rrect(x + 10, 120, 40, 66, 6), 4, dark("#9c6a48", 0.3))
    for x in (72, 108):
        s.toon(Sprite.oval(x, 120, 7, 7), "#ffd35a", outline=4)
    # glowing eyes peeking through the gap
    s.fill(Sprite.oval(90, 80, 4, 5), "#ffef5a")
    s.fill(Sprite.oval(90, 96, 4, 5), "#ffef5a")
    s.stroke(body, W)
    s.save(out("closet"))


def room(path_json):
    data = json.load(open(path_json, encoding="utf-8"))
    name = os.path.splitext(os.path.basename(path_json))[0]
    cols, rows = data["cols"], data["rows"]
    ox, oy = 200, 0  # 2x of the game's board origin (100, 0)
    s = Sprite(2560, 1440)
    # floor boards: long planks, staggered joints, soft seams
    s.fill(Sprite.rrect(0, 0, 2560, 1440, 0), "#4a3242")
    rnd = random.Random(4)
    plank_h = 90
    tones = ["#8a5e52", "#83584d", "#8f6455", "#7d5449"]
    for i, y in enumerate(range(0, 1440, plank_h)):
        x = -rnd.randint(0, 900)
        while x < 2560:
            w = rnd.randint(900, 1500)
            col = tones[(i + x // 300) % len(tones)]
            p = Sprite.rrect(x + 2, y + 2, w - 4, plank_h - 4, 10)
            s.fill(p, col)
            s.fill(Sprite.rrect(x + 2, y + 2, w - 4, 10, 5), light(col, 0.10))
            s.fill(Sprite.rrect(x + 2, y + plank_h - 14, w - 4, 12, 5), dark(col, 0.14))
            for k in range(3):
                gy = y + rnd.randint(26, plank_h - 30)
                gx = x + rnd.randint(40, max(41, w - 260))
                s.curve((gx, gy), (gx + 110, gy - 8), (gx + 230, gy + 3), 3, dark(col, 0.16))
            if rnd.random() < 0.3:
                kx, ky = x + rnd.randint(80, max(81, w - 80)), y + plank_h // 2
                s.stroke(Sprite.oval(kx, ky, 14, 8), 3, dark(col, 0.22))
            s.stroke(p, 4, "#4a3242")
            x += w
    # night tint and moonlight through a window
    s.fill(Sprite.rrect(0, 0, 2560, 1440, 0), "#2a2450", 70)
    s.fill(Sprite.poly([(1500, 0), (2050, 0), (1700, 1440), (900, 1440)]), "#e6e2ff", 26)
    for x0 in (0, 2560 - ox):
        s.fill(Sprite.rrect(x0, 0, ox, 1440, 0), "#1d1424", 120)
    # rug runner along the path
    pts = [(ox + (p[0] + 0.5) * T, oy + (p[1] + 0.5) * T) for p in data["path"]]
    import skia
    def along():
        p = skia.Path()
        p.moveTo(*pts[0])
        for q in pts[1:]:
            p.lineTo(*q)
        return p
    def runner(width, color, alpha=255, effect=None):
        paint = skia.Paint(AntiAlias=True, Color=skia.ColorSetARGB(alpha, *bytes.fromhex(color.lstrip("#"))),
                           Style=skia.Paint.kStroke_Style, StrokeWidth=width,
                           StrokeJoin=skia.Paint.kRound_Join, StrokeCap=skia.Paint.kSquare_Cap)
        if effect:
            paint.setPathEffect(effect)
        s.c.drawPath(along(), paint)
    runner(T * 0.84 + 26, "#1d1424", 70)
    runner(T * 0.84 + 12, "#1d1424")
    runner(T * 0.84, "#3a8f9c")
    runner(T * 0.84 - 22, "#f3e3c3")
    runner(T * 0.84 - 34, "#2f7a86")
    runner(T * 0.84 - 56, "#3a8f9c")
    runner(6, "#f3e3c3", 220, skia.DashPathEffect.Make([16, 14], 0))
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = int(math.hypot(x1 - x0, y1 - y0) // 90)
        for k in range(n):
            t = (k + 0.5) / n
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            d = Sprite.poly([(x, y - 15), (x + 15, y), (x, y + 15), (x - 15, y)])
            s.fill(d, "#f2b84b")
            s.stroke(d, 4, "#1d1424", 160)
    s.save(os.path.join(OUT, "room_%s.png" % name))


def main():
    os.makedirs(OUT, exist_ok=True)
    for f in [crawler, skitter, shellback, shade, splitter, moth, boogeyman,
              sock, books, toybox, laundry, plates, t_slingshot, t_bubble, t_mortar, t_robot,
              t_nightlight, t_piggy, shots, ui, bed, closet]:
        f()
    rooms = os.path.join(ROOT, "data", "rooms")
    for f in sorted(os.listdir(rooms)):
        room(os.path.join(rooms, f))
    print("sprites written to", OUT)


if __name__ == "__main__":
    main()
