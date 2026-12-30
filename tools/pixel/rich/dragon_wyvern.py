"""The Wyvern: two legs, all wing and throat; it hangs from the stroke of its wings and cries."""
from dragon_brush import *


def draw():
    with drawn_at(.75):
        return figure()


def figure():
    f = canvas()
    # far wing, near the top of its beat
    web(f, (62, -12), [((50, -32), .06), ((32, -34), .07), ((14, -22), .07)], (38, 24), (58, 24), dim=1, seed=4, w=1.2, name="fw")
    cut(f, "fw.arm")
    A = [(58, 26), (66, 8), (62, -12)]
    sweep(f, A, (3.4, 2.8, 1.7), lit(OB, 1.8), "hard")
    shingle(f, A, (3.4, 2.8, 1.7), 6, 5, OB, base=1.9, seed=3, over=0)
    cut(f, "fw.claw")
    horn(f, (62, -12), -46, 8, 3.6, HORN, 2.6, .4)
    cut(f, "tail")
    # tail with a sting
    T, W = [(34, 36), (22, 43), (8, 46), (-6, 42), (-14, 32)], (7.4, 5.6, 4, 2.8, 1.8)
    horn(f, (-13, 34), -110, 13, 4.6, HORN, 3.4, .55)
    horn(f, (-11, 37), -170, 7, 3, HORN, 3, .3)
    sweep(f, T, W, lambda p: (BELLY, 2.7 + 1.6 * p.b - (1.2 if p.s % 4 < 1 else 0)) if p.v < -.35 else (OB, 2.6 + 2 * p.b))
    calm(f, T, W, (11, 9, 7), (10, 8, 6), OB, 2.6, 2, v0=-.25)
    # legs trail behind, the talons hang half shut
    for hip, knee, hock, dim in (((46, 37), (56, 44), (46, 53), 1), ((36, 37), (45, 47), (32, 54), 0)):
        cut(f, ("nl", "fl")[dim])
        g = Fig()
        for d, L in ((150, 3), (22, 6), (58, 6))[dim:]:
            q = polar(hock, d, L)
            horn(g, q, d + 25, 7, 3.4, HORN, 3.7 - dim, .55)
            sweep(g, [hock, q], (2.2, 1.7), lit(OB, 3 - dim), "hard")
        sweep(g, [knee, hock], (3.4, 2.4), lit(OB, 2.7 - dim))
        sweep(g, [hip, knee], (7, 3.8), lit(OB, 2.6 - dim))
        calm(g, [polar(hip, heading(knee, hip), 6), hip, knee], (5, 7, 3.8), 10, 9, OB, 2.6 - dim, 6)
        lay(f, dict(g._px), "hard")
    cut(f, "trunk")
    # trunk rises to the chest
    B, BW = [(32, 35), (44, 32), (56, 27), (62, 23)], (8, 10, 11, 9)

    def torso(p):
        if p.v > .15:
            s = (p.s + p.v * 4) % 5
            return (BELLY, 2.9 + 1.5 * p.b + (-1.5 if s < 1 else .7 if s < 2.2 else 0))
        return (OB, 2.6 + 1.9 * p.b)
    sweep(f, B, BW, torso)
    hide(f, B, BW, 11, 10, OB, -.8, .1, base=2.6, k=1, seed=5)
    cut(f, "neck")
    # neck stretched out, the sac under its throat full of heat
    N, NW = [(58, 24), (70, 20), (78, 12), (86, 9)], (9, 7, 6, 5)

    def throat(p):
        if p.v > .05:
            s = (p.s + p.v * 3) % 4.6
            return (HEAT, 5 if p.u > .5 else 3) if s < 1.5 else (BELLY, 2.8 + 1.5 * p.b)
        return (OB, 2.6 + 1.9 * p.b)
    sweep(f, N, NW, throat)
    calm(f, N, NW, 9, 8, OB, 2.6, 6, v1=.05)
    # one horn runs back from the skull like a blade; that is what one knows it by
    skull(f, 88, 9, -4, .68, OB, horns=(
        (((2, -9), (-10, -17), (-24, -21), (-40, -20)), (3.6, 3.4, 2.4, .5), 1.7, True),
        (((-3, -7), (-14, -13), (-28, -15), (-48, -10)), (4.8, 4.4, 3, .5), 2.6, False)),
        spikes=((-8, 7, 158, 11, 6),), jaw=6, teeth=((29, 6),), nose=0, name="head")
    # near wing, behind the far one in its beat
    web(f, (40, -8), [((20, -24), .06), ((-4, -18), .07), ((-18, 2), .08)], (22, 36), (50, 26), seed=1, name="nw", w=1.4,
        tears=((0, .5, 6, 1.8), (1, .45, 9, 2), (2, .4, 9, 2)), back=[(38, 14)])
    # the arm grows out of the shoulder behind the neck and is thin at the elbow
    def fore(g):
        A, AW = [(38, 13), (42, 3), (40, -8)], (2.9, 2.6, 2)
        sweep(g, A, AW, lit(OB, 2.9), "hard")
        calm(g, A, AW, 9, 8, OB, 2.8, 12)

    def upper(g):
        A, AW = [(68, 22), (61, 23), (50, 20), (38, 13)], (2, 4.8, 4.8, 2.9)
        sweep(g, A, AW, lit(OB, 2.8), "hard")
        calm(g, A, AW, 10, 9, OB, 2.7, 8)
    lay_parts(f, (("nw.fore", fore), ("nw.arm", upper)), lambda x, y: "soft" if x > 60 * .75 else "hard")
    cut(f, "nw.claw")
    horn(f, (40, -9), -50, 10, 4.2, HORN, 3.6, .4)
    return f
