"""The heavy one of the two: walks low behind its horns, its back cooled crust with heat in the cracks."""
from dragon_brush import *


def leg(f, hip, knee, hock, toe, r, ramp, dim=0, seed=0, foot=6.5, plate=0):
    """`plate`: how much of the thigh is under crust."""
    g = Fig()
    shin = [knee, hock, add(toe, (0, -foot * .95))]
    sweep(g, shin, (r[1] * .95, r[2], r[2]), lit(ramp, 2.4 - dim))
    shingle(g, shin, (r[1], r[2], r[2]), 6, 5.5, ramp, -.8, .8, u0=.05, u1=.9, base=2.5 - dim, k=1.5, over=0, seed=seed)
    claw_foot(g, add(toe, (-foot * .1, 0)), foot * .9, ramp, 6, dim)
    t = Fig()
    sweep(t, [hip, bow(hip, knee, .06), knee], (r[0], r[0] * .94, r[1]), lambda p: (ramp, 2.7 - dim + 1.9 * p.b - .9 * p.u))
    shingle(t, [add(hip, (hip[0] - knee[0], hip[1] - knee[1]), .25), hip, knee], (r[0] * .9, r[0], r[1]), (10, 9, 7), (9, 8, 6), ramp, -.95, .95, base=2.5 - dim, k=1.7, over=0, seed=seed + 3)
    for (x, y), (R, c) in list(t._px.items()):  # it darkens toward the ground
        if c > 1 and rnd(x // 2, y // 2, 3) < (y - hip[1]) / 34:
            dict.__setitem__(t._px, (x, y), (R, c - 1))
    if plate:
        cells = {q for q in t._px if (q[1] - hip[1]) * .9 - (q[0] - hip[0]) * .55 + 2.2 * math.sin(q[0] * .8) < plate}
        crust(t, cells, lambda x, y: 3.7 - .055 * (y - hip[1] + r[0]) + .03 * (x - hip[0]), 9, seed, .5)
    lay(g, dict(t._px), "hard")
    lay(f, dict(g._px), "hard")


def head(f, x, y, deg):
    with turned(deg, (0, 0), (x, y)):
        # far horn
        sweep(f, [(2, -9), (-1, -20), (7, -30), (19, -32)], (4, 3.6, 2.4, .5), lambda p: (HORN, 1.7 + 1.4 * p.b + p.u - (1 if p.u < .6 and p.s % 4 < 1 else 0)), "hard")
        # lower jaw
        slab(f, [(-6, 3), (6, 5), (18, 6), (27, 5), (29, 7), (25, 11), (13, 14), (1, 14), (-7, 9)], OB, 2.3, "hard")
        slab(f, [(3, 10), (14, 9), (26, 7), (24, 11), (13, 14), (2, 14)], BELLY, 3.3, "one")
        # cheek: hide, folded behind the jaw
        slab(f, [(-12, 6), (-12, -4), (-4, -9), (6, -6), (10, 2), (5, 11), (-4, 13)], OB, 2.8, "hard")
        for x_, y_, L, t in ((-2, 9, 8, 3), (2, 6, 7, 3.4), (-6, 5, 9, 2.6), (-2, 2, 8, 3.6)):
            shard(f, (x_ + 3, y_), 165, L, 6, OB, t, .1, "soft")
        # the mask of pale bone every one of them has: brow, a dip, the nose
        slab(f, [(-9, -5), (-3, -12), (6, -13), (13, -9), (22, -8), (30, -6), (35, -1), (33, 6), (26, 5), (16, 6), (8, 7), (3, 2), (-5, 1)], ASH, 3, "hard")
        slab(f, [(12, -9), (22, -8), (30, -6), (33, -2), (24, -3), (14, -3)], ASH, 4.2, "one", dark=1)
        slab(f, [(8, 3), (15, 1), (25, 1), (33, 2), (33, 6), (26, 5), (16, 6), (8, 7)], ASH, 2.4, "one")
        for a, b in (((16, -8), (14, -3)), ((20, -7), (18, -2)), ((24, -7), (23, -2)), ((12, 4), (13, 1)), ((20, 5), (20, 2))):
            scratch(f, a, b, ASH, 1)
        f.dot(ASH, 0, at((31, -2)), at((30, -2)), at((30, -1)))
        shard(f, (29, 5), 88, 6, 3.4, HORN, 4, 0, "hard")
        shard(f, (11, 6), 96, 4, 2.6, HORN, 3.6, 0, "hard")
        shard(f, (29, -6), -62, 6, 4.5, HORN, 3.4, .1, "hard")
        # the great horn: out, then up and forward
        sweep(f, [(-4, -7), (-14, -14), (-13, -28), (-1, -36), (13, -35)], (6, 5.8, 4.4, 2.6, .5),
              lambda p: (HORN, 2.4 + 2 * p.b + 1.1 * p.u - (1.1 if p.u < .7 and p.s % 5 < 1 else 0)), "hard")
        shard(f, (-9, 1), 168, 13, 7, HORN, 3, .3, "hard")
        shard(f, (-8, 8), 140, 9, 5.5, HORN, 2.8, .2, "hard")
        # brow over a deep eye
        for i in range(2, 13):
            for j in range(-6, 0):
                if (i - 7) ** 2 / 25 + (j + 3) ** 2 / 6.5 < 1:
                    f.ink(INK, at((i, j)))
        slab(f, [(-3, -10), (6, -10), (14, -5), (13, -3), (5, -6), (-2, -6)], ASH, 4, "one")
        for q, s in (((5, -3), 2), ((6, -3), 3), ((7, -3), 4), ((8, -3), 5), ((9, -3), 4), ((6, -2), 2), ((7, -2), 3), ((8, -2), 4)):
            f.dot(HEAT, s, at(q))


def draw():
    f = Fig()
    # far wing, folded behind the near one
    web(f, (90, 0), [((60, -15), .06), ((32, -5), .05)], (50, 40), (80, 40), dim=1, seed=4)
    A = [(84, 40), (78, 24), (90, 0)]
    sweep(f, A, (5, 4, 2.4), lit(OB, 1.7), "hard")
    shingle(f, A, (5, 4, 2.4), 7, 6, OB, base=1.8, seed=3, over=0)
    horn(f, (90, -1), -40, 11, 5, HORN, 2.6, .4)
    # tail
    T, W = [(34, 58), (20, 64), (8, 77), (-4, 85), (-17, 81), (-23, 68), (-18, 56)], (13, 11, 8.5, 6.6, 5, 3.6, 2)
    horn(f, (-20, 61), -66, 21, 6.5, HORN, 3.2, .35)
    sweep(f, T, W, lambda p: (BELLY, 2.5 + 1.6 * p.b + (-1.3 if p.s % 5 < 1 else .5 if p.s % 5 < 2 else 0)) if p.v < -.35 else (OB, 2.4 + 2 * p.b))
    shingle(f, T, W, (10, 8, 6, 5), (9, 7, 6, 4), OB, -.25, .9, u1=.95, base=2.5, seed=2)
    ln = spline(T, 12)
    for i, (k, L) in enumerate(((62, 9), (54, 11), (46, 13), (37, 14), (28, 15), (19, 16))):  # slabs of crust down its upper side, each over the next
        (x, y), (a, b) = ln[k], ln[k - 3]
        d = heading((x, y), (a, b))
        o = polar((x, y), d - 90, 2.2 + i * .8)
        shard(f, polar(o, d, 6), d + 180 + 14, L, L * .62, CRUST, 3.3, -.12, "hard")
        for j, t in ((-1, 2), (0, 3), (1, 4)):
            q = at(polar(polar(o, d, 6.4), d + 90, j))
            if q in f._px:
                f.dot(HEAT, t, q)
    leg(f, (66, 60), (78, 72), (68, 82), (70, 94), (10, 6.5, 4.4), OB, 1, 5, 5.5)
    leg(f, (106, 52), (110, 70), (116, 82), (114, 94), (11, 7.5, 5.6), OB, 1, 7, 6)
    # trunk: belly plates, scale on the flank, crust along the back
    B, BW = [(30, 60), (50, 58), (72, 51), (92, 47), (102, 50)], (13, 17, 21, 21, 15)

    def torso(p):
        if p.v > .3:
            s = (p.s + p.v * 6) % 7
            return (BELLY, 2.6 + 1.5 * p.b + (-1.5 if s < 1 else .8 if s < 2.4 else 0))
        return (OB, 2.4 + 1.9 * p.b)
    sweep(f, B, BW, torso)
    shingle(f, B, BW, 9, 8, OB, -.5, .25, base=2.5, seed=5, over=0)
    leg(f, (42, 60), (59, 72), (43, 83), (46, 97), (16, 8, 5.4), OB, 0, 9, 7.4, 2)
    # neck
    N, NW = [(92, 48), (110, 50), (127, 57)], (18, 18, 13)

    def throat(p):
        if p.v > .3:
            s = (p.s + p.v * 4) % 6
            return (HEAT, 4 if p.v < .7 else 3) if s < 1.5 else (BELLY, 2.5 + 1.5 * p.b + (.8 if s < 2.2 else 0))
        return (OB, 2.6 + 1.9 * p.b)
    sweep(f, N, NW, throat)
    shingle(f, N, NW, (9, 8), (8, 6), OB, -.4, .3, seed=6, over=0)
    # crust from hip to nape
    ridge = [(18, 52), (24, 44), (34, 42), (48, 40), (62, 32), (76, 24), (92, 24), (106, 31), (120, 40), (126, 46), (112, 47), (98, 46), (84, 46), (66, 50), (48, 56), (32, 58), (20, 60)]
    crust(f, fill(spline(ridge, 6)), lambda x, y: 3.6 - .06 * max(0, y - (52 - .3 * x if x < 90 else 25 + .5 * (x - 90))), 11, 3, .6)
    # near foreleg: the heaviest thing on it
    leg(f, (92, 54), (84, 71), (94, 83), (91, 98), (17, 9.5, 7), OB, 0, 11, 8.6, 1)
    for a_, b_ in (((80, 61), (86, 70)), ((84, 59), (89, 67)), ((88, 59), (91, 64))):  # old claw marks
        scratch(f, a_, b_, BELLY, 1)
        scratch(f, add(a_, (1, 0)), add(b_, (1, 0)), BELLY, 3)
    head(f, 129, 52, 9)
    # near wing, shut over the back
    web(f, (80, -2), [((42, -12), .06), ((14, 6), .07), ((-2, 34), .08)], (40, 54), (82, 40), seed=1,
        tears=((0, .5, 9, 2.4), (1, .4, 12, 2.6), (1, .75, 6, 1.6), (2, .3, 10, 2.4), (2, .6, 14, 2.4)), back=[(62, 28)])
    A = [(100, 48), (84, 41), (72, 36), (62, 27)]
    sweep(f, A, (4, 8, 7.4, 4.8), lit(OB, 2.7), "hard")
    shingle(f, A, (4, 8, 7.4, 4.8), 8, 7, OB, seed=8, over=0)
    A = [(62, 28), (72, 14), (80, -2)]
    sweep(f, A, (4.8, 4.4, 3), lit(OB, 2.9), "hard")
    shingle(f, A, (4.8, 4.4, 3), 7, 6, OB, seed=12, over=0)
    horn(f, (80, -3), -48, 14, 6, HORN, 3.6, .4)
    return f
