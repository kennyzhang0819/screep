"""The Wyvern: two legs, all wing and throat; it hangs from the stroke of its wings and cries."""
from dragon_brush import *


def draw():
    f = Fig()
    # far wing, near the top of its beat
    web(f, (62, -12), [((50, -32), .06), ((32, -34), .07), ((14, -22), .07)], (38, 24), (58, 24), dim=1, seed=4, w=1.2)
    A = [(58, 26), (66, 8), (62, -12)]
    sweep(f, A, (3.4, 2.8, 1.7), lit(OB, 1.8), "hard")
    shingle(f, A, (3.4, 2.8, 1.7), 6, 5, OB, base=1.9, seed=3, over=0)
    horn(f, (62, -12), -46, 8, 3.6, HORN, 2.6, .4)
    # tail with a sting
    T, W = [(34, 36), (22, 43), (8, 46), (-6, 42), (-14, 32)], (7.4, 5.6, 4, 2.8, 1.8)
    horn(f, (-13, 34), -110, 13, 4.6, HORN, 3.4, .55)
    horn(f, (-11, 37), -170, 7, 3, HORN, 3, .3)
    sweep(f, T, W, lambda p: (BELLY, 2.7 + 1.6 * p.b - (1.2 if p.s % 4 < 1 else 0)) if p.v < -.35 else (OB, 2.6 + 2 * p.b))
    shingle(f, T, W, (7, 6, 4), (6, 5, 3), OB, -.25, .9, base=2.7, seed=2)
    # legs trail behind, the talons hang half shut
    for hip, knee, hock, dim in (((46, 37), (56, 44), (46, 53), 1), ((36, 37), (45, 47), (32, 54), 0)):
        g = Fig()
        for d, L in ((150, 3), (22, 6), (58, 6))[dim:]:
            q = polar(hock, d, L)
            horn(g, q, d + 25, 7, 3.4, HORN, 3.7 - dim, .55)
            sweep(g, [hock, q], (2.2, 1.7), lit(OB, 3 - dim), "hard")
        sweep(g, [knee, hock], (3.4, 2.4), lit(OB, 2.7 - dim))
        shingle(g, [knee, hock], (3.4, 2.4), 5, 4, OB, -.8, .8, base=2.6 - dim, seed=2, over=0)
        sweep(g, [hip, knee], (7, 3.8), lit(OB, 2.6 - dim))
        shingle(g, [hip, knee], (7, 3.8), 6, 5, OB, -.9, .9, base=2.6 - dim, seed=6, over=0)
        lay(f, dict(g._px), "hard")
    # trunk rises to the chest
    B, BW = [(32, 35), (44, 32), (56, 27), (62, 23)], (8, 10, 11, 9)

    def torso(p):
        if p.v > .15:
            s = (p.s + p.v * 4) % 5
            return (BELLY, 2.9 + 1.5 * p.b + (-1.5 if s < 1 else .7 if s < 2.2 else 0))
        return (OB, 2.6 + 1.9 * p.b)
    sweep(f, B, BW, torso)
    hide(f, B, BW, 7, 6, OB, -.8, .1, base=2.7, seed=5)
    # neck stretched out, the sac under its throat full of heat
    N, NW = [(58, 24), (70, 20), (78, 12), (86, 9)], (9, 7, 6, 5)

    def throat(p):
        if p.v > .05:
            s = (p.s + p.v * 3) % 4.6
            return (HEAT, 5 if p.u > .5 else 3) if s < 1.5 else (BELLY, 2.8 + 1.5 * p.b)
        return (OB, 2.6 + 1.9 * p.b)
    sweep(f, N, NW, throat)
    shingle(f, N, NW, 6.4, 5.4, OB, -.9, .05, base=2.7, seed=6, over=1)
    # one horn runs back from the skull like a blade; that is what one knows it by
    skull(f, 88, 9, -4, .68, OB, horns=(
        (((2, -9), (-10, -17), (-24, -21), (-40, -20)), (3.6, 3.4, 2.4, .5), 1.7, True),
        (((-3, -7), (-14, -13), (-28, -15), (-48, -10)), (4.8, 4.4, 3, .5), 2.6, False)),
        spikes=((-8, 7, 158, 11, 6),), jaw=6, teeth=((29, 6),), nose=0)
    # near wing, behind the far one in its beat
    web(f, (40, -8), [((20, -24), .06), ((-4, -18), .07), ((-18, 2), .08)], (22, 36), (50, 26), seed=1, w=1.4,
        tears=((0, .5, 6, 1.8), (1, .45, 9, 2), (2, .4, 9, 2)), back=[(38, 14)])
    A = [(60, 25), (50, 23), (38, 13)]
    sweep(f, A, (3, 5.4, 3.6), lit(OB, 2.8), "hard")
    shingle(f, A, (3, 5.4, 3.6), 7, 6, OB, base=2.8, seed=8, over=0)
    A = [(38, 13), (42, 3), (40, -8)]
    sweep(f, A, (3.6, 3, 2), lit(OB, 2.9), "hard")
    shingle(f, A, (3.6, 3, 2), 6, 5, OB, base=2.8, seed=12, over=0)
    horn(f, (40, -9), -50, 10, 4.2, HORN, 3.6, .4)
    return f
