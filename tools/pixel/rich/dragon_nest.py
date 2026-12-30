"""The Egg Nest: a heap of basalt and old ribs round a clutch that glows from within. Broken, it is cold and the eggs are empty."""
from dragon_brush import *

WALL = [(2, 60), (0, 50), (6, 40), (14, 35), (22, 33), (34, 37), (48, 38), (60, 35), (70, 33), (80, 38), (86, 48), (85, 60), (70, 65), (44, 67), (18, 65)]
LOW = [(0, 60), (2, 53), (12, 50), (18, 44), (28, 47), (36, 54), (50, 52), (60, 55), (68, 46), (76, 43), (86, 52), (88, 61), (70, 66), (44, 67), (18, 66)]


def egg(f, x, y, w, h, deg, seed, dim=0, broken=False):
    """Its big end down, a pale shell with teal freckles and a crack the light comes through."""
    with turned(deg, (0, 0), (x, y)):
        side = [(w / 2 * math.sin(t) * (1 - .16 * -math.cos(t)), -h * (.44 - .5 * math.cos(t) + .06)) for t in (i * math.pi / 18 for i in range(19))]
        P = [(-a, b - 0) for a, b in side] + side[::-1]
        whole = fill([place(p) for p in P])
        if broken:
            lay(f, {q: (CRUST, 1 if q[1] > y - h * .5 else 2) for q in fill([place(p) for p in P if p[1] > -h * .62])}, "hard")
            e = [(-w, 5), (-w, -h * .5), (-w * .4, -h * .62), (-w * .26, -h * .36), (-w * .04, -h * .46), (w * .1, -h * .3), (w * .28, -h * .56), (w * .4, -h * .42), (w, -h * .58), (w, 5)]
            whole &= fill([place(p) for p in e])
        out = {}
        for X, Y in whole:
            u, v = (X - x) / (w / 2), (Y - (y - h * .45)) / (h / 2)
            s = 3.5 + .9 * (.42 * u - .91 * v) - 1.1 * max(0, u * u + v * v - .55) - dim
            r = rnd(X // 2, Y // 2, seed)
            edge = (X, Y - 1) not in whole and broken
            out[X, Y] = (WEB, max(1, min(4, round(s - .6)))) if r < .13 and not edge else (BELLY, max(1, min(5, round(s + (1 if edge else -.7 if r > .86 else 0)))))
        lay(f, out, "hard")
        if not broken and not dim:
            pts = [(-w * .12, -h * .92), (w * .08, -h * .78), (-w * .1, -h * .64), (w * .14, -h * .5), (w * .02, -h * .38), (w * .16, -h * .28)]
            for a, b in zip(pts, pts[1:]):
                scratch(f, a, b, HEAT, 4)
            scratch(f, pts[2], (-w * .28, -h * .52), HEAT, 3)
            scratch(f, pts[3], (w * .32, -h * .56), HEAT, 3)
            for p in (pts[2], pts[3]):
                q = at(p)
                f.dot(HEAT, 5, q); f.dot(HEAT, 4, (q[0] + 1, q[1]))


def rib(f, a, m, b, w, dim=0):
    sweep(f, [a, m, b], (w, w * .8, .5), lambda p: (HORN, 2.4 - dim + 2 * p.b + p.u - (1 if p.s % 7 < 1 else 0)), "hard")


def heap(f, line, hot, seed, rim=()):
    """Blocks thrown on one another; some of the rim's stand on end."""
    for a, b, d, L in rim:
        g = Fig()
        slab(g, [polar((a, b), d + 90, 5), polar(polar((a, b), d, L * .7), d + 90, 5.4), polar((a, b), d, L), polar(polar((a, b), d, L * .8), d - 90, 4.4), polar((a, b), d - 90, 6)], CRUST, 3, "hard")
        slab(g, [polar((a, b), d + 90, 0), polar(polar((a, b), d, L * .75), d + 90, 1), polar((a, b), d, L), polar(polar((a, b), d, L * .8), d - 90, 4.4), polar((a, b), d - 90, 6)], CRUST, 2 if d > -90 else 4, None)
        lay(f, dict(g._px), "hard")
    crust(f, fill(spline(line + line[:1], 5)), lambda x, y: 4 - .06 * (y - 34) - .012 * abs(x - 50), 11, seed, hot, squash=.85)


def nest():
    f = canvas()
    cut(f, "behind")
    rib(f, (12, 44), (0, 24), (14, 6), 3, 1)
    rib(f, (72, 40), (84, 20), (72, 2), 3.2, 1)
    # the pit, lit by what lies in it
    lay(f, {q: (HEAT, 2 if rnd(q[0] // 3, q[1] // 2, 4) < .8 else 1) for q in fill(spline([(12, 42), (24, 33), (44, 30), (64, 32), (78, 42), (44, 52), (12, 42)], 6))}, "hard")
    cut(f, "egg1")
    egg(f, 33, 36, 16, 22, -10, 3, 1)
    cut(f, "egg2")
    egg(f, 58, 36, 16, 22, 10, 5, 1)
    cut(f, "egg3")
    egg(f, 45, 47, 24, 34, 4, 7)
    cut(f, "egg4")
    egg(f, 25, 46, 18, 24, -18, 9)
    cut(f, "egg5")
    egg(f, 66, 47, 19, 26, 15, 11)
    cut(f, "heap")
    heap(f, WALL, .55, 5, ((10, 46, -112, 15), (84, 46, -62, 14), (22, 42, -98, 12), (74, 42, -80, 13)))
    # ribs laid round it
    rib(f, (6, 58), (-8, 44), (-4, 24), 3.6)
    rib(f, (20, 63), (6, 60), (-10, 62), 2.6)
    rib(f, (78, 60), (95, 48), (94, 27), 4)
    rib(f, (62, 60), (80, 66), (99, 60), 3)
    return f


def broken():
    f = Fig()
    rib(f, (12, 52), (4, 42), (8, 34), 3, 1)
    lay(f, {q: (CRUST, 1 + (rnd(q[0] // 3, q[1] // 2, 4) < .3)) for q in fill(spline([(10, 52), (24, 46), (44, 45), (64, 46), (80, 52), (44, 60), (10, 52)], 6))}, "hard")
    egg(f, 30, 51, 17, 24, -10, 3, 1, True)
    egg(f, 47, 57, 23, 36, 4, 7, 0, True)
    egg(f, 66, 56, 19, 28, 14, 11, 0, True)
    heap(f, LOW, .08, 5, ((12, 56, -140, 12), (80, 54, -50, 13)))
    rib(f, (8, 60), (-4, 52), (-7, 42), 3.4)
    rib(f, (20, 64), (4, 62), (-12, 65), 2.6)
    rib(f, (78, 62), (92, 56), (96, 46), 3.8)
    rib(f, (60, 62), (80, 67), (100, 64), 3)
    for i, (x, y) in enumerate(((-8, 66), (8, 68), (34, 69), (56, 69), (93, 67), (104, 66))):  # shell and stones thrown about
        g = [(x - 3, y), (x - 2, y - 3), (x + 1, y - 4), (x + 4, y - 1), (x + 3, y + 1)]
        slab(f, g, (BELLY, CRUST)[i % 2], 3.4, "hard")
    return f
