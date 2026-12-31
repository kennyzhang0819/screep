"""The two that walk: the Drake, a lean hunter with its throat alight, and the Horned Drake, a wall of crust behind a shield of horn.
Neither has wings yet, only what will become them."""
from dragon_brush import *


def stub(f, root, tips, rear, dim=0, skin=OB, seed=0, name=""):
    """A wing that has not grown: arm, three short fingers."""
    web(f, root, tips, rear, root, seed=seed, skin=skin, w=1.2, pull=.26, dim=dim, name=name)


def drake():
    f = canvas()
    stub(f, (47, 14), [((37, 6), .08), ((29, 12), .08)], (36, 24), 1, seed=5, name="fw")
    cut(f, "tail")
    T, W = [(26, 26), (16, 26), (7, 33), (-3, 34), (-10, 28), (-10, 20)], (6, 6, 4.6, 3.4, 2.3, 1)
    sweep(f, T, W, lambda p: (BELLY, 2.7 + 1.6 * p.b - (1.2 if p.s % 4 < 1 else 0)) if p.v < -.35 else (OB, 2.6 + 2 * p.b))
    calm(f, T, W, (7, 6, 5), 5, OB, 2.6, 2, v0=-.25)
    horn(f, (-10, 22), -66, 9, 3.4, HORN, 3.4, .3)
    leg(f, (34, 28), (42, 36), (35, 42), (38, 48), (5, 3.2, 2.2), OB, 1, 5, 3.8, toes=2, still=True, name="fh")
    leg(f, (55, 26), (59, 35), (62, 42), (61, 48), (5, 3.2, 2.4), OB, 1, 7, 3.8, toes=2, still=True, name="ff")
    cut(f, "trunk")
    B, BW = [(22, 27), (34, 27), (46, 24), (56, 23)], (7, 8, 9, 7)

    def torso(p):
        if p.v > .25:
            s = (p.s + p.v * 3) % 4
            return (BELLY, 2.8 + 1.5 * p.b + (-1.4 if s < 1 else .6 if s < 2 else 0))
        return (OB, 2.7 + 1.9 * p.b)
    sweep(f, B, BW, torso)
    hide(f, B, BW, 7, 6, OB, -.8, .2, base=2.7, k=1.3, seed=5)
    crust(f, fill(spline([(18, 22), (26, 18), (38, 17), (49, 14), (57, 17), (50, 20), (40, 22), (28, 23), (18, 25)], 5)), lambda x, y: 3.5 - .08 * (y - 16), 7, 6, .6)
    leg(f, (25, 28), (35, 35), (25, 41), (28, 50), (7.4, 4, 2.6), OB, 0, 9, 5, still=True, name="nh")
    cut(f, "neck")
    N, NW = [(52, 24), (61, 20), (66, 13)], (8.4, 6.6, 5)

    def throat(p):
        if p.v > .1:
            s = (p.s + p.v * 3) % 4.4
            return (HEAT, 4 if p.u > .3 else 3) if s < 1.4 else (BELLY, 2.8 + 1.5 * p.b)
        return (OB, 2.7 + 1.9 * p.b)
    sweep(f, N, NW, throat)
    calm(f, [(44, 22)] + N, (7,) + tuple(NW), 6, 5, OB, 2.6, 6, v1=.1)
    leg(f, (50, 25), (46, 34), (53, 42), (51, 50), (7, 3.8, 2.8), OB, 0, 11, 5, still=True, name="nf")
    skull(f, 69, 13, 14, .62, OB, horns=(
        (((3, -9), (-5, -19), (-16, -22), (-26, -18)), (3.6, 3, 2, .5), 1.7, True),
        (((-4, -7), (-14, -14), (-25, -15), (-35, -8)), (4.6, 4, 2.8, .5), 2.6, False)),
        spikes=((-8, 7, 150, 11, 6),), teeth=((29, 7),), jaw=5, name="head")
    stub(f, (44, 11), [((32, 0), .08), ((21, 6), .08), ((15, 15), .08)], (28, 25), seed=1, name="nw")
    cut(f, "nw.arm")
    A = [(55, 25), (46, 20), (44, 11)]
    sweep(f, A, (2.4, 3.4, 2), lit(OB, 3), "hard")
    calm(f, A, (2.4, 3.4, 2), 7, 6, OB, 2.8, 8)
    horn(f, (44, 10), -48, 7, 3.2, HORN, 3.6, .4)
    return f


def horned():
    with drawn_at(.75):
        return horned_figure()


def horned_figure():
    f = canvas()
    cut(f, "tail")
    T, W = [(26, 32), (14, 33), (3, 42), (-7, 45), (-14, 40)], (9, 8.4, 6.6, 5, 3.4)
    sweep(f, T, W, lambda p: (BELLY, 2.6 + 1.6 * p.b - (1.2 if p.s % 4 < 1 else 0)) if p.v < -.4 else (OB, 2.5 + 2 * p.b))
    calm(f, T, W, (11, 9, 8), (10, 9, 7), OB, 2.6, 2, v0=-.3)
    horn(f, (-13, 34), -112, 11, 6, HORN, 3.4, .3)
    crust(f, fill(px([(-20, 44), (-22, 36), (-17, 30), (-9, 31), (-4, 37), (-3, 43), (-8, 47), (-16, 48)])), lambda x, y: 3.7 - .1 * (y - 32), 9, 6, .4)
    leg(f, (38, 36), (47, 45), (41, 51), (43, 58), (6.6, 4.4, 3.4), OB, 1, 5, 5, toes=2, still=True, name="fh")
    leg(f, (64, 34), (68, 44), (70, 51), (69, 58), (7, 5, 4), OB, 1, 7, 5, toes=2, still=True, name="ff")
    cut(f, "trunk")
    B, BW = [(22, 34), (38, 33), (54, 30), (66, 30)], (9, 12, 14, 12)

    def torso(p):
        if p.v > .4:
            s = (p.s + p.v * 3) % 5
            return (BELLY, 2.7 + 1.5 * p.b + (-1.4 if s < 1 else .6 if s < 2 else 0))
        return (OB, 2.6 + 1.9 * p.b)
    sweep(f, B, BW, torso)
    hide(f, B, BW, 11, 10, OB, -.8, .35, base=2.5, k=1, seed=5)
    leg(f, (28, 35), (39, 44), (29, 51), (31, 60), (9.6, 5.6, 4), OB, 0, 9, 6, 1, still=True, name="nh")
    cut(f, "shell")
    # a shell of plates from the hip to the nape
    shell = [(13, 32), (17, 23), (28, 17), (42, 13), (56, 11), (68, 14), (76, 22), (70, 27), (60, 25), (50, 29), (40, 27), (31, 31), (22, 32), (15, 37)]
    crust(f, area(shell), lambda x, y: 3.9 - .09 * (y - 13), 9.5, 8, .5)
    leg(f, (57, 34), (53, 45), (59, 52), (56, 61), (10, 6, 4.8), OB, 0, 11, 6.4, still=True, name="nf")
    cut(f, "neck")
    # neck, all but hidden behind the shield
    sweep(f, [(62, 28), (74, 30), (82, 33)], (11, 10, 8), lambda p: (HEAT, 3) if p.v > .45 and p.s % 5 < 1.3 else (BELLY, 2.8 + 1.4 * p.b) if p.v > .45 else (OB, 2.5 + 2 * p.b))
    calm(f, [(50, 25), (62, 28), (74, 30), (82, 33)], (9, 11, 10, 8), 11, 10, OB, 2.5, 4, v1=.4)
    cut(f, "shield")
    # shield: horn grown wide behind the brow, seen from its edge, sweeping up and back
    shield = [(80, 38), (72, 33), (66, 25), (58, 23), (63, 17), (60, 8), (51, 3), (59, -1), (59, -9), (55, -18), (66, -12), (72, -4), (78, 5), (85, 14), (89, 24), (87, 34)]
    cells = area(shield, 3)
    out = {}
    for x, y in cells:
        r = math.hypot(x - 92 * F.K, (y - 34 * F.K) * .92)
        edge = any(q not in cells for q in ((x - 1, y), (x, y - 1)))
        near = any(q not in cells for q in ((x + 1, y),))
        g = r % 6
        s = 3 + .035 * (18 - y / F.K) + (-1.5 if g < 1 else .7 if g < 2.2 else 0) + (.9 if edge else -.8 if near else 0) - (1 if rnd(x // 2, y // 3, 5) < .12 else 0)
        out[x, y] = (HORN, max(1, min(5, round(s))))
    lay(f, out, "hard")
    for p in ([(72, 24), (70, 14), (73, 8)], [(66, 12), (64, 4)]):  # split by old blows, and it glows through
        for a, b in zip(p, p[1:]):
            scratch(f, a, b, HEAT, 3)
    skull(f, 86, 33, 20, .8, OB, horns=(
        (((4, -9), (8, -18), (18, -25), (31, -27)), (3.6, 3.2, 2.2, .5), 1.8, True),
        (((-1, -8), (0, -20), (10, -30), (25, -33)), (5, 4.6, 3.2, .5), 2.6, False)),
        spikes=(), teeth=((29, 6),), nose=13, name="head")
    return f
