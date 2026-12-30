"""Turned down (docs/act3-worlds.md). What the third act's worlds are made of, on top of the giants' brushes (zombie_brush.py): robes, crystal, rings, curtains of
light, masks. All in the picture's own coordinates: x from the middle, y up from the ground is negative."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", ".."))
import math
import core
from core import rnd
from beast_titan_brush import Place, fill, line, smooth
from zombie_brush import Zed

O = Place()
clamp = lambda v, a, b: max(a, min(b, v))


def mix(a, b, t):
    return a + (b - a) * t


def turn(p, deg, k=1.0, at=(0, 0)):
    a = math.radians(deg)
    return (at[0] + k * (p[0] * math.cos(a) - p[1] * math.sin(a)), at[1] + k * (p[0] * math.sin(a) + p[1] * math.cos(a)))


def polar(p, deg, l, flat=1.0):
    a = math.radians(deg)
    return (p[0] + l * math.cos(a), p[1] + l * math.sin(a) * flat)


class World(Zed):
    def area(self, pts, shade, dark=9, curve=False, need=5):
        """A shape whose every pixel is asked for: `shade(x, y)` is (ramp, step), or None for a hole."""
        cells = pts if isinstance(pts, set) else fill(smooth(pts, 6) if curve else pts, need)
        out = {}
        for x, y in cells:
            c = shade(x, y)
            if c:
                out[x, y] = (c[0], int(clamp(round(c[1]), 0, 5)))
        self.lay(out, dark)
        return cells

    def edge(self, cells, by=1, side=(0, -1)):
        """Lights or darkens the rim of a shape on one side."""
        self.change({(x, y) for x, y in cells if (x + side[0], y + side[1]) not in cells}, by)

    def robe(self, rows, ramp, folds=4, amp=1.1, base=2.4, bend=.3, hem=0.0, seed=0, lit=.9, shade=None, dark=9):
        """Cloth between two edges, `rows` [(y, left, right)] from the top; its folds spread to the hem, which is torn by `hem`."""
        L = smooth([(l, y) for y, l, _ in rows], 8, False)
        R = smooth([(r, y) for y, _, r in rows], 8, False)
        y0, y1 = rows[0][0], rows[-1][0]

        def at(P, y):
            for a, b in zip(P, P[1:]):
                if a[1] <= y <= b[1]:
                    return mix(a[0], b[0], (y - a[1]) / ((b[1] - a[1]) or 1))
            return P[-1][0]
        out = {}
        for y in range(math.floor(y0), math.ceil(y1) + 1):
            l, r = at(L, y), at(R, y)
            v = (y - y0) / (y1 - y0)
            for x in range(round(l), round(r) + 1):
                u = (x - l) / max(1, r - l)
                if hem and v > 1 - hem * (.25 + .75 * rnd(math.floor(u * folds * 2.5) + 7, seed, 3)) * (.6 + .4 * math.sin(u * math.pi * folds) ** 2):
                    continue
                k = math.sin(2 * math.pi * folds * (u + bend * (v - 1) * (u - .5)) + seed)
                s = base + amp * k * min(1, .35 + v) + lit * (u - .5) * 2
                if x == round(l):
                    s -= 1
                out[x, y] = shade(x, y, u, v, s) if shade else (ramp, int(clamp(round(s), 1, 5)))
        out = {q: (c[0], int(clamp(round(c[1]), 0, 5))) for q, c in out.items() if c}
        self.lay(out, dark)
        return set(out)

    def shard(self, a, b, w, ramp, base=3, wide=.3, glow=None, heart=.38, foot=.55, ridge=.12, hot=1.0, dark=9):
        """A crystal from a to its point b: two faces and the ridge between them, deep below, bright at the point, and a light in it."""
        d = math.dist(a, b) or 1
        ux, uy = (b[0] - a[0]) / d, (b[1] - a[1]) / d
        nx, ny = -uy, ux
        if nx + ny * -.3 < 0:
            nx, ny = -nx, -ny  # n to the light, right
        h = w / 2
        P = lambda t, k: (a[0] + ux * d * t + nx * h * k, a[1] + uy * d * t + ny * h * k)
        pts = [P(0, -foot), P(wide, -1), P(.86, -.3), P(1, 0), P(.8, .42), P(wide * .8, 1), P(0, foot)]
        cells = fill(pts, 4) | set(line(a, b))
        out = {}
        for x, y in cells:
            t = ((x - a[0]) * ux + (y - a[1]) * uy) / d
            k = ((x - a[0]) * nx + (y - a[1]) * ny) / h
            fold = -ridge + .35 * (t - wide)
            s = base + (.9 if k > fold else -.9) + 1.5 * (t - .45)
            if k > fold and t < wide * .8 and k > .25:
                s -= 1.3  # the lower face turns away
            if k < fold and t > .62:
                s += .5
            if abs(k - fold) * h < .55 and t > .1:
                s += 1.2
            ram = ramp
            if glow:
                q = abs(t - heart) * d / (w * 1.35) + abs(k - fold) * .8
                if q < .62 * hot:
                    ram, s = glow, 5.5 - q * 4.6 / hot
            out[x, y] = (ram, int(clamp(round(s), 1, 5)))
        self.lay(out, dark)
        return cells

    def ring(self, p, rx, ry, w, ramp, base=3, tilt=0, part="all", light=-60, ticks=0, tick=None, thin=.55, dark=9):
        """A band round `p` seen from the side: `part` is its far half, its near half or all of it. Thinner far away."""
        spans = {"all": (0, 360), "back": (180, 360), "front": (0, 180)}[part]
        n, cells = 96, {}
        for i in range(n):
            a0, a1 = (mix(*spans, j / n) for j in (i, i + 1))
            am = (a0 + a1) / 2
            wide = w * mix(1, thin, (1 - math.sin(math.radians(am))) / 2) / 2
            q = [turn(polar((0, 0), a, 1), 0) for a in (a0, a1)]
            out = [turn((u * (rx + wide), v * (ry + wide * max(.4, ry / rx))), tilt, 1, p) for u, v in q]
            inn = [turn((u * (rx - wide), v * (ry - wide * max(.4, ry / rx))), tilt, 1, p) for u, v in q]
            s = base + 1.6 * math.cos(math.radians(am + tilt - light)) - (.8 if math.sin(math.radians(am)) < 0 else 0)
            r = ramp
            if ticks and tick and (am * ticks / 360) % 1 < .22:
                r, s = tick, 4
            for c in fill([out[0], out[1], inn[1], inn[0]], 3):
                cells[c] = (r, int(clamp(round(s), 1, 5)))
        self.lay(cells, dark)
        return set(cells)

    def orb(self, p, r, ramp, base=3, amp=2.0, light=(.55, -.65), k=1.0, dark=9, shade=None):
        out = {}
        for y in range(math.floor(-r * k) - 1, math.ceil(r * k) + 2):
            for x in range(math.floor(-r) - 1, math.ceil(r) + 2):
                u, v = x / r, y / (r * k)
                if u * u + v * v > 1.02:
                    continue
                z = math.sqrt(max(0, 1 - u * u - v * v))
                s = base + amp * (u * light[0] + v * light[1] + z * .55 - .3)
                c = shade(u, v, z, s) if shade else (ramp, s)
                if c:
                    out[round(p[0] + x), round(p[1] + y)] = (c[0], int(clamp(round(c[1]), 0, 5)))
        self.lay(out, dark)
        return set(out)

    def curtain(self, top, drop, ramps, seed=0, sway=0.0, dark=0, thick=1.0):
        """Light that hangs: strands from the line `top` down `drop(u)` far, through `ramps` from above to below, brightest a third
        of the way, broken where they end."""
        T = smooth(top, 10, False)
        n = len(T)
        out = {}
        for i, (a, b) in enumerate(zip(T, T[1:])):
            for x in range(round(min(a[0], b[0])), round(max(a[0], b[0])) + 1):
                u = i / n
                y0 = mix(a[1], b[1], .5)
                l = drop(u) * (.72 + .28 * rnd(x + 400, seed, 1))
                g = rnd(x // 2 + 300, seed, 2)
                for j in range(int(l)):
                    v = j / l
                    if v > .62 and rnd(x + 200, (y0 + j) // 3 + 200, seed) < (v - .62) * 1.9 / thick:
                        continue
                    s = 5.2 - 4.6 * abs(v - .16) - 1.5 * g if v > .16 else 2 + 16 * v
                    r = ramps[min(len(ramps) - 1, int((v + .14 * (g - .5)) * len(ramps)))] if v > 0 else ramps[0]
                    out[round(x + sway * v * v), round(y0 + j)] = (r, int(clamp(round(s), 1, 5)))
        self.lay(out, dark)
        return set(out)

    def antler(self, p, side, k, ramp, step=3, tips=None, w=5.0, lean=0.0):
        """Half a crown of branches: one long beam, out and up and in again, its tines on the outer side."""
        A = lambda u, v: turn((side * u * k, -v * k), side * lean, 1, p)
        beam = [A(0, 0), A(8, 7), A(17, 11), A(24, 20), A(25, 32), A(20, 43)]
        for root, tip, ww in ((A(9, 7.6), A(9.5, 22), .55), (A(16, 10.6), A(28, 8), .5), (A(16.5, 11), A(15.6, 27), .55), (A(23, 18), A(36, 21), .55), (A(25, 27), A(35, 37), .5), (A(24.6, 34), A(31, 48), .45)):
            m = ((root[0] + tip[0]) / 2 + side * 1.2 * k, (root[1] + tip[1]) / 2 + 1.4 * k)
            self.spine(O, [root, m, tip], w * k * ww, 1, ramp, step, 5)
            if tips:
                self.dots(tips, 5, tip); self.dots(tips, 4, (tip[0], tip[1] - 1))
        self.spine(O, beam, w * k, 1.2, ramp, step, 5)
        if tips:
            self.dots(tips, 5, beam[-1])

    def flake(self, p, r, ramp, step=4, deg=0, w=2.2, arms=6, back=2):
        """A wheel of frost."""
        for i in range(arms):
            a = deg + 360 / arms * i
            tip = polar(p, a, r)
            self.spine(O, [p, polar(p, a, r / 2), tip], w, 1, ramp, step - 1, step + 1)
            for t, l in ((.45, .3), (.72, .24)):
                q = polar(p, a, r * t)
                for s in (-55, 55):
                    self.stroke(O, [q, polar(q, a + s, r * l)], ramp, step)

    def flame(self, p, w, h, ramp, lean=0.0, flip=1, hot=0, hollow=False, dark=0):
        """A tongue of fire in clear layers, white at its foot; `lean` is how far its point is blown."""
        U = [(0, .05), (-.34, .01), (-.5, -.15), (-.45, -.33), (-.56, -.55), (-.31, -.44), (-.22, -.62), (-.2, -.8), (.05, -1.02), (.08, -.78), (.24, -.6), (.3, -.52), (.5, -.74), (.43, -.48), (.5, -.28), (.42, -.07)]
        for k, s in ((1, 2), (.8, 3), (.58, 4), (.34, 5)):
            pts = [(p[0] + flip * u * k * w + lean * (v * k) ** 2, p[1] - .02 * h + v * k * h) for u, v in U]
            cells = fill(smooth(pts, 5), 4)
            self.lay({q: (ramp, min(5, s + hot)) for q in cells}, dark if k == 1 else 0)

    def smoke(self, path, ramp, seed=0, base=2.6, loose=1.0):
        """Billows along a path [(x, y, r)]: each a heap of smaller ones, the lit ones in front, and here and there a curl."""
        for i, (x, y, r) in enumerate(path):
            n = 0 if r < 4 else 5
            for j in range(n):
                a = 360 * j / n + 70 * rnd(i, j, seed)
                q = polar((x, y), a, r * (.72 + .3 * loose * rnd(i, j, seed + 1)))
                k = r * (.42 + .24 * rnd(i, j, seed + 2))
                self.orb(q, k, ramp, base - .5 + .8 * math.cos(math.radians(a + 50)), 2.2, dark=0)
            self.orb((x, y), r * .86, ramp, base + .6 * rnd(i, seed, 2), 2.0, dark=0 if n else 1)
            if r > 8:
                a = 360 * rnd(i, seed, 5)
                P = [polar((x + r * .1, y - r * .1), a + 48 * j, r * (.66 - .09 * j)) for j in range(6)]
                self.stroke(O, P, ramp, max(1, round(base) - 1))
                self.stroke(O, [(u, v + 1) for u, v in P[:3]], ramp, min(5, round(base) + 2))


def fig(c):
    f = core.Fig()
    f.paint({(x, y): s for (x, y), s in c.px.items()}, False)
    im = f.render(560, 280)
    return im.crop(im.getbbox())
