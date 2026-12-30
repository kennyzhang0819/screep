"""The lean one of the two: smoke-pale, high on its legs, its neck an arch, and it burns white-hot from far off."""
from dragon_brush import *


def draw():
    f = canvas()
    # far wing
    web(f, (86, -18), [((64, -34), .06), ((40, -32), .07), ((22, -14), .07)], (56, 36), (88, 36), dim=1, seed=4, skin=SMOKE, w=1.5, name="fw")
    cut(f, "fw.arm")
    A = [(90, 40), (94, 14), (86, -18)]
    sweep(f, A, (4.4, 3.4, 2), lit(SMOKE, 1.8), "hard")
    shingle(f, A, (4.4, 3.4, 2), 7, 6, SMOKE, base=1.9, seed=3, over=0)
    cut(f, "fw.claw")
    horn(f, (86, -19), -50, 10, 4.4, HORN, 2.6, .4)
    cut(f, "vane")
    # tail: long and thin, with a vane of the wing's stuff at its end
    T, W = [(46, 56), (34, 55), (22, 58), (10, 68), (-3, 71), (-14, 62), (-18, 48)], (9, 9.6, 7.4, 5.4, 4, 2.8, 1.4)
    root, tips = (-16, 58), [((-17, 32), .1), ((-31, 36), .1), ((-37, 50), .1)]
    web(f, root, tips, (-21, 66), root, seed=7, skin=SMOKE, w=1.1, pull=.3)
    cut(f, "tail")
    sweep(f, T, W, lambda p: (BELLY, 2.7 + 1.6 * p.b + (-1.3 if p.s % 5 < 1 else .5 if p.s % 5 < 2 else 0)) if p.v < -.35 else (SMOKE, 2.5 + 2 * p.b))
    shingle(f, T, W, (9, 8, 6, 4), (8, 6, 5, 3), SMOKE, -.25, .9, u1=.95, base=2.6, seed=2)
    mark(f, [stripe((x, y), (x + dx, y + 11), 6) for x, y, dx in ((26, 49, -4), (16, 55, -5), (6, 62, -4), (-4, 64, 1), (-11, 58, 4))], SMOKE, OB, -1)
    shard(f, (66, 82), 205, 8, 4, SMOKE, 1.8, .2, "hard")
    leg(f, (62, 58), (76, 72), (64, 83), (69, 94), (8, 5, 3), SMOKE, 1, 5, 5, still=True, name="fh")
    leg(f, (100, 52), (105, 68), (110, 82), (109, 94), (8, 5, 3.4), SMOKE, 1, 7, 5, still=True, name="ff")
    cut(f, "trunk")
    # trunk
    B, BW = [(32, 58), (50, 56), (70, 53), (88, 48), (98, 50)], (11, 13, 14, 16, 12)

    def torso(p):
        if p.v > .25:
            s = (p.s + p.v * 6) % 6
            return (BELLY, 2.8 + 1.5 * p.b + (-1.5 if s < 1 else .8 if s < 2.2 else 0))
        return (SMOKE, 2.5 + 1.9 * p.b)
    sweep(f, B, BW, torso)
    hide(f, B, BW, 9, 8, SMOKE, -.7, .22, base=2.6, seed=5)
    shard(f, (43, 81), 205, 9, 5, SMOKE, 2.6, .2, "hard")
    leg(f, (42, 57), (60, 70), (41, 82), (47, 97), (13, 6.4, 3.8), SMOKE, 0, 9, 6, still=True, name="nh")
    mark(f, [stripe(a, b, w) for a, b, w in (((36, 44), (44, 66), 9), ((47, 44), (56, 64), 8), ((32, 54), (40, 74), 7))], SMOKE, OB, -1)
    cut(f, "neck")
    # neck, white-hot between the plates of the throat
    N, NW = [(90, 48), (106, 40), (111, 22), (108, 8), (117, 0)], (15, 11, 8, 6.6, 6)

    def throat(p):
        if p.v > .2:
            s = (p.s + (p.v - .2) * 4) % 6
            return (HEAT, (5 if p.v < .6 else 4) if p.u > .4 else 3) if s < 1.5 else (BELLY, 2.8 + 1.5 * p.b + (.8 if s < 2.6 else 0))
        return (SMOKE, 2.6 + 1.9 * p.b)
    sweep(f, N, NW, throat)
    shingle(f, N, NW, (9, 8, 7, 6), (8, 7, 6, 5), SMOKE, -.9, .15, base=2.7, seed=6, over=1)
    mark(f, [stripe(a, b, w) for a, b, w in (((96, 10), (114, 10), 6), ((99, 21), (116, 22), 7), ((97, 31), (114, 36), 8), ((88, 38), (106, 48), 9))], SMOKE, OB, -1)
    leg(f, (88, 50), (80, 67), (92, 81), (89, 97), (13, 6.6, 4.4), SMOKE, 0, 11, 6.4, still=True, name="nf")
    mark(f, [stripe((76, 56), (93, 66), 8), stripe((78, 48), (99, 56), 8)], SMOKE, OB, -1)
    skull(f, 121, 2, 16, .86, SMOKE, horns=(
        (((2, -9), (-8, -18), (-22, -22), (-36, -18)), (3.4, 3, 2, .5), 1.7, True),
        (((-4, -7), (-16, -13), (-31, -13), (-46, -4)), (4.4, 4, 2.8, .5), 2.5, False)),
        spikes=((-9, 1, 172, 13, 6), (-8, 8, 145, 9, 5)), mask=BELLY, name="head")
    # near wing
    web(f, (60, -10), [((34, -30), .06), ((4, -20), .07), ((-12, 10), .08)], (36, 52), (80, 38), seed=1, name="nw", skin=SMOKE, w=1.6,
        tears=((0, .5, 7, 2), (1, .6, 9, 2), (2, .4, 12, 2.4)), back=[(58, 28)])
    def fore(g):
        A, AW = [(58, 26), (62, 8), (60, -10)], (3.2, 2.9, 2.2)
        sweep(g, A, AW, lit(SMOKE, 2.9), "hard")
        calm(g, A, AW, 8, 7, SMOKE, 2.8, 12)

    def upper(g):
        A, AW = [(103, 44), (95, 43), (82, 40), (70, 34), (58, 26)], (2.4, 6.2, 6.6, 4.6, 3.2)
        sweep(g, A, AW, lit(SMOKE, 2.7), "hard")
        calm(g, A, AW, 10, 8, SMOKE, 2.7, 8)
    lay_parts(f, (("nw.fore", fore), ("nw.arm", upper)), lambda x, y: "soft" if x > 94 else "hard")
    # the heat shows through where the hide has split, as in the other one's crust
    for pts in ([(86, 41), (90, 45), (95, 45), (99, 50)], [(90, 45), (89, 49)], [(40, 51), (45, 55), (44, 60), (49, 64), (55, 65)], [(45, 55), (51, 55)], [(49, 64), (48, 69)], [(84, 58), (87, 63), (85, 68)]):
        for i, (p, q) in enumerate(zip(pts, pts[1:])):
            scratch(f, add(p, (0, 1)), add(q, (0, 1)), SMOKE, 1)
            scratch(f, p, q, HEAT, 3 + (i % 2))
    cut(f, "nw.claw")
    horn(f, (60, -11), -50, 13, 5, HORN, 3.6, .4)
    return f
