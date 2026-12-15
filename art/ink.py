"""Tiny cartoon drawing kit on top of skia: toon-shaded shapes with bold ink outlines."""
import math
import random

import skia

INK = (29, 20, 36)
W = 9.0  # outline width in sprite pixels (sprites render at 2x game size)


def rgb(h, a=255):
    if isinstance(h, tuple):
        return skia.ColorSetARGB(a, *h[:3])
    h = h.lstrip("#")
    return skia.ColorSetARGB(a, int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def mix(h1, h2, t):
    a = [int(h1.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)]
    b = [int(h2.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)]
    return "#" + "".join("%02x" % round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def dark(h, t=0.28):
    return mix(h, "#1d1424", t)


def light(h, t=0.45):
    return mix(h, "#ffffff", t)


class Sprite:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.surface = skia.Surface(w, h)
        self.c = self.surface.getCanvas()
        self.c.clear(skia.ColorTRANSPARENT)

    def save(self, path):
        self.surface.makeImageSnapshot().save(path, skia.kPNG)

    # --- paths ---
    @staticmethod
    def oval(cx, cy, rx, ry):
        p = skia.Path()
        p.addOval(skia.Rect.MakeLTRB(cx - rx, cy - ry, cx + rx, cy + ry))
        return p

    @staticmethod
    def rrect(x, y, w, h, r):
        p = skia.Path()
        p.addRRect(skia.RRect.MakeRectXY(skia.Rect.MakeXYWH(x, y, w, h), r, r))
        return p

    @staticmethod
    def poly(pts, smooth=False):
        p = skia.Path()
        if not smooth:
            p.moveTo(*pts[0])
            for q in pts[1:]:
                p.lineTo(*q)
            p.close()
            return p
        n = len(pts)
        p.moveTo(*pts[0])
        for i in range(n):
            p0, p1, p2, p3 = pts[i - 1], pts[i], pts[(i + 1) % n], pts[(i + 2) % n]
            c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
            c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
            p.cubicTo(*c1, *c2, *p2)
        p.close()
        return p

    @staticmethod
    def blob(cx, cy, rx, ry, n=9, jitter=0.08, seed=1, rot=0.0):
        rnd = random.Random(seed)
        pts = []
        for i in range(n):
            a = rot + i * math.tau / n
            k = 1 + rnd.uniform(-jitter, jitter)
            pts.append((cx + math.cos(a) * rx * k, cy + math.sin(a) * ry * k))
        return Sprite.poly(pts, smooth=True)

    @staticmethod
    def union(*paths):
        out = paths[0]
        for p in paths[1:]:
            out = skia.Op(out, p, skia.PathOp.kUnion_PathOp)
        return out

    # --- painting ---
    def fill(self, path, color, alpha=255):
        self.c.drawPath(path, skia.Paint(AntiAlias=True, Color=rgb(color, alpha)))

    def stroke(self, path, width=W, color=INK, alpha=255, cap="round"):
        paint = skia.Paint(AntiAlias=True, Color=rgb(color, alpha), Style=skia.Paint.kStroke_Style,
                           StrokeWidth=width, StrokeJoin=skia.Paint.kRound_Join,
                           StrokeCap=skia.Paint.kRound_Cap if cap == "round" else skia.Paint.kButt_Cap)
        self.c.drawPath(path, paint)

    def line(self, pts, width, color=INK, alpha=255):
        p = skia.Path()
        p.moveTo(*pts[0])
        for q in pts[1:]:
            p.lineTo(*q)
        self.stroke(p, width, color, alpha)

    def curve(self, a, ctrl, b, width, color=INK, alpha=255):
        p = skia.Path()
        p.moveTo(*a)
        p.quadTo(*ctrl, *b)
        self.stroke(p, width, color, alpha)

    def shadow(self, path, dx=0, dy=10, blur=8, alpha=90):
        p = skia.Path(path)
        p.offset(dx, dy)
        paint = skia.Paint(AntiAlias=True, Color=rgb(INK, alpha),
                           MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, blur))
        self.c.drawPath(p, paint)

    def toon(self, path, base, outline=W, shade=None, shade_off=(-0.10, -0.12), hl=True, hl_alpha=150, bounds=None):
        """Flat base, a cel-shaded shadow on the lower right, a soft highlight top-left, ink outline."""
        r = path.computeTightBounds() if bounds is None else bounds
        w, h = r.width(), r.height()
        self.c.save()
        self.c.clipPath(path, doAntiAlias=True)
        self.fill(path, shade or dark(base, 0.22))
        lit = skia.Path(path)
        lit.offset(shade_off[0] * w, shade_off[1] * h)
        self.fill(lit, base)
        if hl:
            self.fill(self.oval(r.left() + w * 0.32, r.top() + h * 0.26, w * 0.16, h * 0.10), "#ffffff", hl_alpha)
        self.c.restore()
        if outline:
            self.stroke(path, outline)

    def eyes(self, cx, cy, r, gap, look=(0.15, 0.1), angry=False, color="#ffffff", pupil=INK):
        for s in (-1, 1):
            x = cx + s * gap
            e = self.oval(x, cy, r, r * 1.12)
            self.fill(e, color)
            self.stroke(e, W * 0.7)
            self.fill(self.oval(x + look[0] * r, cy + look[1] * r, r * 0.5, r * 0.55), pupil)
            self.fill(self.oval(x + look[0] * r - r * 0.18, cy + look[1] * r - r * 0.22, r * 0.16, r * 0.16), "#ffffff")
            if angry:
                self.line([(x - r * 1.1 * s, cy - r * 1.5), (x + r * 0.9 * s, cy - r * 0.85)], W * 0.9)
