"""The Bomber: a hawk of plate built round one great gun. To guard a place it throws its wings up, locks them there
and swings the gun down at the ground: the same parts, turned about their hinges. See docs/rich-style.md."""
import functools, math
from core import Fig, RAMPS
from unit_flyer_plates import Lit, burst, dots, flame, lay, own, rod, seam, slab, still, tilt

S, D, P, G, L, R = "mech", "mech_dark", "mech_pale", "gold", "cyan", "red"
N = 44


@functools.lru_cache(None)
def hull():
    def draw(f):
        # belly
        slab(f, [(8, 21), (44, 22), (39, 26.6), (27, 28), (12, 28), (7, 26)], D, 3, fall=1.6)
        for x in (12, 24, 30, 36):
            seam(f, [(x, 26), (x - 1, 30)])
        # back, in three plates that lie over one another
        slab(f, [(5, 17), (12, 13), (16, 13), (15, 25), (6, 25)], S, 4, fall=2)
        slab(f, [(13, 11), (22, 9), (26, 10), (25, 25), (13, 25)], S, 4, fall=2)
        slab(f, [(23, 11), (32, 12.4), (38, 17), (47, 23), (44, 25), (36, 26), (23, 25)], S, 4, fall=2)
        seam(f, [(24, 22), (36, 22)]); seam(f, [(14, 20), (24, 20)]); seam(f, [(18, 12), (18, 25)])
        for x in (20, 21, 22, 23):  # gills
            dots(f, [(x, 14 + y) for y in range(4)], S, 1 if x % 2 else 4)
        # the beak
        slab(f, [(37, 17), (43, 18.4), (48, 21.6), (50.4, 25), (50, 29), (47.4, 26), (42, 25), (36, 23)], P, 4, fall=1.6)
        rod(f, [(39, 21), (43, 22), (47, 25)], P, 2)
        rod(f, [(8, 25), (43, 25)], G, 3)
        dots(f, [(x, 25) for x in range(10, 43, 4)], G, 5)
        # visor under a brow
        slab(f, [(27, 15), (31, 15), (38, 19), (38, 21), (31, 20)], L, 3, fall=1)
        rod(f, [(25, 14), (31, 14), (38, 18)], G, 4)
        dots(f, [(32, 17), (33, 18), (34, 18), (35, 19)], L, 5)
        # crest, crowned with a finial
        slab(f, [(11, 13), (13, 6), (17, 5), (17, 8), (23, 8.6), (24, 12)], D, 4, fall=1)
        rod(f, [(13, 6), (12, 12)], G, 4); rod(f, [(17, 9), (22, 9)], G, 3)
        f.g(12, 1, [" 4 ", "354", " 4 ", " 3 "], G)
        dots(f, [(9, 20), (15, 23), (26, 23)], S, 1)
    return still(draw)


def engine(f, dx, dy, burn, t):
    for y, far in ((16, 1), (22, 0)):
        flame(f, (-3 + dx, y + dy), 180, 5, burn, t + y, "ice")
        slab(f, [(8, y - 3), (2, y - 3.4), (-3, y - 3), (-3, y + 3), (2, y + 3.4), (8, y + 3)], D if far else S, 4 - far, lambda p: (p[0] + dx, p[1] + dy), fall=2)
        rod(f, [(2 + dx, y - 3 + dy), (2 + dx, y + 3 + dy)], G, 3)
        rod(f, [(-3 + dx, y - 2 + dy), (-3 + dx, y + 2 + dy)], D, 1)


def wing(f, at, deg, far, lit):
    """Three blades under one arm. `lit`: how many of its lamps burn bright."""
    T0 = tilt((0, 0), deg, at)
    T = lambda p: T0((p[0], -p[1] if far else p[1]))
    d = 1 if far else 0
    for q in ([(2, 1), (11, 1), (16, 10), (9, 9)], [(9, 1), (20, 0), (24, 7.4), (16, 7)], [(17, 0), (30, 2.4), (23, 4)]):
        slab(f, q, D, 4 - d, T)
        rod(f, [((q[0][0] + q[1][0]) / 2, 2), ((q[2][0] + q[-1][0]) / 2, (q[2][1] + q[-1][1]) / 2 - 1)], D, 2 - d, T)
    slab(f, [(-2, -4), (10, -6), (20, -4), (31, 1.4), (20, 1.4), (10, 2.4), (0, 4)], S, 4 - d, T, lit=0, fall=1, lip=(G, 4 - d, (0, -1)))
    slab(f, [(5, -3), (14, -3.4), (18, -1), (7, 0.4)], R, 3 - d, T)
    for i in range(3):
        dots(f, [(20.6 + 3 * i, -1.4 + i)], L, 5 if lit > i else 3, T)


BORE = 28


def gun(f, at, deg, back, hot):
    """The great gun about its hinge, thrown `back` by the shot. `hot`: how far it is charged."""
    T = tilt((0, 0), deg, at)
    M = lambda p: T((p[0] - back, p[1]))
    slab(f, [(8, -3), (22, -3), (22, 3), (8, 3)], S, 4, M, fall=2)
    slab(f, [(10, -1), (20, -1), (20, 1), (10, 1)], L, 2, M, lit=0, dark=0, rim=False)
    if hot:
        slab(f, [(10, -1), (10 + 10 * min(1, hot / 3), -1), (10 + 10 * min(1, hot / 3), 1), (10, 1)], L, 5, M, dark=0, rim=False)
    slab(f, [(9, -4), (11.4, -4), (11.4, 4), (9, 4)], G, 3, M)
    slab(f, [(20, -5), (23, -4), (BORE - 3, -4), (BORE, -5), (BORE, 5), (BORE - 3, 4), (23, 4), (20, 5)], P, 4, M, fall=2)
    slab(f, [(20, -5), (22, -4.4), (22, 4.4), (20, 5)], G, 3, M, rim=False)
    slab(f, [(BORE - 1.4, -2.6), (BORE + 0.6, -2.6), (BORE + 0.6, 2.6), (BORE - 1.4, 2.6)], L if hot else D, 3 + min(2, hot) if hot else 1, M, lit=0, dark=0, rim=False)
    slab(f, [(-8, -4), (7, -4.4), (9, 0), (7, 4.4), (-8, 4)], S, 3, M, fall=1.4)
    slab(f, [(3.4, -4.4), (5.4, -4.4), (5.4, 4.4), (3.4, 4.4)], D, 2, M, rim=False)
    slab(f, [(-8, -4.6), (-5, -4.6), (-5, 4.6), (-8, 4.6)], G, 3, M)
    return M((BORE, 0))


DOWN = 56  # how far the gun swings


def frame(out=0.0, t=0.0, dy=0, burn=7, back=0, hot=0, flap=0, dx=0, lit=0, shot=0):
    """`out`: how far it is unfolded; it climbs a little as the gun comes down."""
    f = Lit()
    dy -= round(5 * out)
    wing(f, (21 + dx, 15 + dy), -148 + 96 * out + flap, 1, lit)
    engine(f, dx, dy, burn, t)
    tip = gun(f, (19 + dx, 31 + dy), DOWN * out, back, hot)
    lay(f, hull(), dx, dy)
    hinge = [" 345 ", "3ghi4", "3h#h4", "2ghg3", " 223 "]
    f.g(17 + dx, 28 + dy, hinge, S, L, G, rim=True)
    wing(f, (17 + dx, 20 + dy), 146 + 90 * out - flap, 0, lit)
    f.g(15 + dx, 18 + dy, hinge, S, L, G, rim=True)
    if shot:
        burst(f, tip, DOWN * out, shot, L)
    return f, tip


def build():
    F = lambda *a, **k: frame(*a, **k)[0]
    turn = lambda i, n, lag=0.0: math.sin(2 * math.pi * (i / n - lag))
    own("bomber", N, 1.3, {
        "idle": [F(0, 2 * i / 12, round(0.9 * turn(i, 12)), flap=2 * round(turn(i, 12, 0.2))) for i in range(12)],
        "walk": [F(0, i / 8, round(0.6 * turn(i, 8)), 11, flap=-4 + 2 * round(turn(i, 8, 0.2)), lit=1) for i in range(8)],
        "wind": [F(0, 0, burn=5, back=1, hot=2, flap=2, lit=2), F(0, 0.3, burn=4, back=3, hot=3, flap=4, lit=3)],
        "hit": [F(0, 0.5, burn=9, back=6, hot=3, flap=-4, dx=-2, shot=2, lit=3), F(0, 0.7, burn=8, back=5, hot=2, flap=-4, dx=-2, shot=1, lit=2), F(0, 0.9, burn=7, back=3, hot=1, flap=-2, dx=-1, lit=1)],
        "rest": [F(0, 0.1, back=2, flap=0), F(0, 0.3, back=1)],
        "set": [F(q, i / 6, burn=b, lit=l) for i, (q, b, l) in enumerate(((0.08, 6, 0), (0.25, 5, 0), (0.48, 4, 1), (0.72, 4, 2), (0.9, 3, 3), (1.03, 3, 3)))],
        "s_idle": [F(1, 2 * i / 12, round(0.6 * turn(i, 12)), 3, hot=1, lit=i // 3) for i in range(12)],
        "s_wind": [F(1, 0, burn=3, back=1, hot=1, lit=1), F(1, 0.3, burn=3, back=2, hot=2, lit=2), F(1, 0.6, burn=3, back=3, hot=3, lit=3)],
        "s_hit": [F(1, 0.2, -2, 6, back=7, hot=3, flap=-5, lit=3, shot=2), F(1, 0.5, -1, 5, back=6, hot=2, flap=-3, lit=2, shot=1), F(1, 0.8, 0, 4, back=4, hot=1, lit=1)],
        "s_rest": [F(1, 0.1, 0, 3, back=2, hot=1), F(1, 0.4, 0, 3, back=1, hot=1)],
    }, frame()[1], s_tip=frame(1)[1], jet_tip=(-6, 20), s_up=12)  # its wings stand out that far while it hangs
