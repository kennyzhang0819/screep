"""Turned down (docs/act3-worlds.md). The third act in the inferno, stills (docs/images/later/act3-world-inferno.png). The floor is dark basalt with embers in it, so orange
alone would drown: wax, ash and smoke are pale, iron is violet and lit at its rims, fire is white at its heart."""
from brush import *

core.RAMPS.update({
    "in_fire": ["#2a0709", "#8f1c17", "#e2511d", "#ffa22e", "#ffe37c", "#fffef2"],
    "in_blue": ["#0a0d33", "#23309c", "#3f6cf0", "#62b8ff", "#b8ecff", "#ffffff"],
    "in_iron": ["#0c0a12", "#262333", "#443f5a", "#6d6885", "#a19cb4", "#e4deea"],
    "in_wax": ["#2d1a1f", "#6d4a49", "#aa8572", "#dabf9f", "#f7e8cc", "#ffffff"],
    "in_glass": ["#07050c", "#17111f", "#2c2140", "#4e3a70", "#8a6fb4", "#e6d2ff"],
    "in_smoke": ["#17141d", "#393444", "#625b6d", "#8f8796", "#beb6bf", "#ece5e6"],
    "in_brass": ["#22100d", "#57290f", "#97531b", "#d08d2f", "#f5cf6a", "#fff8d4"],
})
FIRE, BLUE, IRON, WAX, GLASS, SMOKE, BRASS = ("in_" + k for k in ("fire", "blue", "iron", "wax", "glass", "smoke", "brass"))


def drip(c, x, y, l, w, step=3):
    """Wax that ran and set."""
    c.spine(O, [(x, y), (x + .4, y + l / 2), (x, y + l)], w, w * .8, WAX, step, step)
    c.orb((x, y + l - 1), w * .5, WAX, step + .4, 1.2, dark=1)


def candle(c, p, w, h, fire=FIRE, fw=7, fh=13, lean=0, flip=1):
    x, y = p
    c.robe([(y - h, x - w / 2, x + w / 2), (y, x - w / 2, x + w / 2)], WAX, 1, .3, 3, 0, 0, 2, 1)
    drip(c, x - w * .3, y - h, h * .4, max(2, w * .3)); drip(c, x + w * .34, y - h, h * .6, max(2, w * .3), 4)
    c.stroke(O, [(x, y - h - 2), (x, y - h)], GLASS, 1)
    c.flame((x, y - h - 1), fw, fh, fire, lean, flip)


def taper():
    """One of the pair: a great candle that walks, its robe the wax that has run off it."""
    c = World()
    c.robe([(-86, -10, 11), (-60, -12, 14), (-34, -15, 17), (-14, -24, 24), (-4, -38, 36), (0, -44, 44)], WAX, 6, .9, 2.9, .5, 0, 1, .9)
    for i, (x, y, l, w) in enumerate(((-33, -7, 4, 6), (-22, -16, 9, 6), (-12, -30, 18, 6), (-4, -46, 32, 6.6), (5, -40, 30, 6), (13, -52, 34, 6.4), (22, -14, 8, 6), (32, -7, 4, 6))):
        drip(c, x, y, l, w, 3 + (x > 0))
    # the arm that holds a flame out, wax running from the sleeve
    c.spine(O, [(9, -74), (24, -66), (34, -74), (40, -82)], 9, 4.4, WAX, 3, 4)
    for x, l in ((18, 12), (24, 16), (30, 9)):
        drip(c, x, -66, l, 3.6)
    for i in range(4):
        c.spine(O, [(39, -82), (37 + 3.4 * i, -88), (39 + 3 * i, -93)], 2.2, 1.2, WAX, 4, 5)
    c.flame((44, -92), 14, 24, FIRE, -5)
    # the ring on its shoulders, small candles standing on it
    for x, h in ((-19, 11), (-9, 15), (13, 14), (23, 9)):
        candle(c, (x, -82), 5, h, FIRE, 7, 12, -2, 1 if x > 0 else -1)
    c.ring((1, -78), 25, 6.5, 5, BRASS, 3, light=20)
    for i in range(7):
        q = polar((1, -78), 12 + 26 * i, 25, .27)
        c.shard((q[0], q[1] + 2), (q[0], q[1] + 9), 4, BRASS, 3)
    # its neck of wax, and for a head the fire itself, with the wick standing in it like somebody
    c.robe([(-100, -7, 8), (-92, -8, 9), (-76, -10, 11)], WAX, 2, .6, 3.2, 0, 0, 4, .9)
    for x, l in ((-6, 9), (0, 14), (6, 11)):
        drip(c, x, -99, l, 4.4, 3 + (x > 0))
    c.flame((0, -99), 37, 60, FIRE, -9)
    c.spine(O, [(0, -98), (-1, -108), (2, -116), (-1, -122)], 3.6, 2, GLASS, 1, 2)
    c.dots(FIRE, 3, (-1, -123), (0, -124))
    for i, (x, y) in enumerate(((-24, -128), (19, -148), (26, -128), (-17, -152), (3, -168))):
        c.dots(FIRE, 4 - i % 2, (x, y), (x, y - 1)); c.dots(FIRE, 3, (x + 1, y))
    return c


def snuffer():
    """The other: smoke that wears a snuffer, and carries a second one for whoever still burns."""
    c = World()
    c.smoke([(-46, -3, 3), (-39, -5, 5), (-28, -7, 7), (-14, -9, 9), (4, -12, 10), (14, -24, 9), (10, -36, 11), (-2, -46, 13), (-16, -60, 13), (14, -60, 14), (-20, -74, 11), (19, -74, 12), (0, -70, 17)], SMOKE, 3, 2.5)
    for P in ([(-30, -70), (-42, -66), (-46, -56), (-40, -50), (-36, -55)], [(-20, -44), (-32, -40), (-38, -30), (-33, -24), (-29, -29)], [(20, -20), (30, -14), (38, -16), (38, -23), (33, -23)]):
        c.spine(O, P, 7, 1.6, SMOKE, 3, 4)
    # the hand of smoke on the long pole
    c.spine(O, [(56, -138), (43, -80), (34, -20)], 2.6, 2.6, BRASS, 3, 3)
    c.smoke([(22, -66, 7), (30, -61, 6), (38, -62, 5.4)], SMOKE, 7, 3.2)
    c.ring((62, -138), 6, 6, 2.4, BRASS, 3)
    c.stroke(O, [(68, -137), (72, -132), (72, -126)], BRASS, 3)
    d = World(); d.turned(O, [(-25, 1.6), (-20, 4), (-10, 6), (-2, 9.6), (0, 10)], IRON, ((-3, 1, 1), (-13, -11, 1)), (1, 2, 2, 3, 4, 5, 3, 2))
    c.stamp(d, (72, -100))
    # the bell on his head: under its rim only two embers
    c.area({(x, y) for x in range(-20, 21) for y in range(-94, -76) if (x / 19) ** 2 + ((y + 88) / 9) ** 2 < 1}, lambda x, y: (GLASS, 1))
    for x in (3, 11):
        c.dots(FIRE, 5, (x, -84), (x + 1, -84), (x, -83), (x + 1, -83)); c.dots(FIRE, 3, (x - 1, -84), (x + 2, -83), (x, -82), (x + 1, -85))
    c.turned(O, [(-150, 2), (-143, 4.4), (-132, 6), (-118, 9), (-104, 15), (-94, 23), (-89, 26), (-87, 26)], IRON, ((-91, -86, 1), (-120, -117, 1), (-101, -99, -1)), (1, 2, 2, 3, 3, 4, 5, 4, 3, 2))
    c.ring((0, -154), 5, 5, 2.4, BRASS, 3)
    for i in range(9):
        a = 170 - 20 * i
        q = polar((0, -96), a, 21, .3)
        c.dots(BRASS, 4, q, (q[0], q[1] + 1)); c.dots(BRASS, 5, (q[0], q[1] - 1))
    c.crack(O, (12, -112), (9, -106), (13, -100), (11, -94))
    c.smoke([(4, -160, 3.4), (1, -166, 2.6), (5, -171, 2)], SMOKE, 2, 3.4)
    return c


def bell_part(c, p, k=1.0, lit=True):
    x, y = p
    if not lit:
        c.chain([(x, y - 14), (x, y - 4)], IRON, 3)
        c.shard((x - 2, y - 5), (x - 5, y + 5), 5, IRON, 3); c.shard((x + 2, y - 4), (x + 4, y + 2), 4, IRON, 2)
        return
    c.chain([(x, y - 14), (x, y)], IRON, 4)
    c.turned(Place(p, 0), [(0, 2 * k), (3 * k, 6 * k), (12 * k, 8 * k), (20 * k, 10 * k), (25 * k, 14 * k), (28 * k, 14.6 * k)], BRASS, ((25 * k, 27 * k, 1), (21 * k, 23 * k, -1), (5 * k, 7 * k, -1)), (1, 2, 3, 3, 4, 5, 4, 3, 2))
    c.area([(x, y + 7 * k), (x + 3.6 * k, y + 14 * k), (x, y + 21 * k), (x - 3.6 * k, y + 14 * k)], lambda u, v: (FIRE, 5 if abs(u - x) + abs(v - y - 14 * k) < 4 * k else 3), 9)
    c.flame((x, y + 28 * k + 15), 9, 17, FIRE, 0)


def carillon(dead=(), open_=False):
    """A furnace built like a tower, with a beam across it. Four bells hang there, each with a fire in it; when the last is
    silent the doors open."""
    c = World()
    # pipes behind, burning at the top
    for i, (x, h) in enumerate(((-21, 124), (-12, 138), (14, 134), (23, 118))):
        c.robe([(-h, x - 4, x + 4), (-60, x - 4, x + 4)], IRON, 1, .3, 2, 0, 0, 1, 1.6)
        c.ring((x, -h), 5, 2, 2.4, IRON, 4)
        c.flame((x, -h), 10, 20 + 4 * (i % 2), FIRE, -4, 1 if i % 2 else -1)
    # the beam
    c.spine(O, [(-70, -106), (-40, -100), (0, -98), (40, -100), (70, -106)], 8, 8, IRON, 3, 3)
    for s in (-1, 1):
        c.shard((s * 68, -106), (s * 82, -116), 9, IRON, 3)
        for x in (30, 58):
            c.orb((s * x, -101 - (x - 30) / 9), 5, BRASS, 3)
    # the tower
    body = [(-31, -2), (-33, -40), (-29, -84), (-17, -108), (0, -126), (17, -108), (29, -84), (33, -40), (31, -2)]
    c.area(body, lambda x, y: (IRON, 2.3 + .5 * (x / 30) + (.8 if (y + 200) % 12 == 0 else 0) - (.8 if (y + 200) % 12 == 1 else 0)))
    for s in (-1, 1):
        c.robe([(-92, s * 32 - 5, s * 32 + 5), (-40, s * 35 - 6, s * 35 + 6), (0, s * 38 - 9, s * 38 + 9)], IRON, 1, .2, 2.6, 0, 0, 2, 1)
        c.shard((s * 32, -90), (s * 32, -112), 9, IRON, 3)
        for y in (-70, -44, -18):
            c.area([(s * 35, y - 7), (s * 35 + 3, y), (s * 35, y + 7), (s * 35 - 3, y)], lambda x, y: (FIRE, 3))
    c.orb((0, -108), 7, FIRE, shade=lambda u, v, z, s: (FIRE, 5.6 - 3 * math.hypot(u, v)))
    c.ring((0, -108), 8.4, 8.4, 2.6, BRASS, 3)
    for i in range(6):
        c.stroke(O, [(0, -108), polar((0, -108), 30 + 60 * i, 8)], GLASS, 1)
    arch = [(-22, -4), (-22, -60), (-16, -78), (0, -94), (16, -78), (22, -60), (22, -4)]
    c.area([(x * 1.16, y * 1.04 + (2 if y > -10 else 0)) for x, y in arch], lambda x, y: (BRASS, 3 + (x > 14) - (x < -18)))
    if open_:
        def hot(x, y):
            q = math.hypot(x / 20, (y + 40) / 46)
            return FIRE, 5.6 - 3.4 * q + (rnd(x // 3 + 30, y // 5 + 99, 3) - .5)
        c.area(arch, hot)
        # who lives in it: a thin dark figure of rods, its arms raised, a wheel for a head
        c.robe([(-56, -3, 3), (-40, -4, 4), (-18, -5, 5), (-5, -9, 9)], GLASS, 2, .5, 1.4, 0, .3)
        for s in (-1, 1):
            c.spine(O, [(s * 2, -54), (s * 11, -50), (s * 14, -66), (s * 10, -76)], 3, 1.4, GLASS, 1, 2)
        c.ring((0, -65), 6, 6, 2.2, GLASS, 1); c.dots(FIRE, 5, (0, -65))
        for s in (-1, 1):  # the doors, thrown wide
            c.area([(s * 24, -2), (s * 24, -64), (s * 30, -78), (s * 46, -70), (s * 50, -52), (s * 50, 4)], lambda x, y: (IRON, 2.6 + (x > 0) + (.8 if (y + 200) % 14 == 0 else 0)))
            c.stroke(O, [(s * 27, -4), (s * 27, -62), (s * 32, -72), (s * 45, -66), (s * 47, -50), (s * 47, 0)], BRASS, 3 + (s > 0))
            for y in (-54, -34, -14):
                c.orb((s * 37, y), 3, BRASS, 3)
    else:
        c.area(arch, lambda x, y: (IRON, 2.7 + (.7 if x > 0 else 0) + (1 if abs(x) in (8, 15) else 0) - (1 if abs(x) in (9, 16) else 0)))
        for y in (-66, -44, -22):
            c.stroke(O, [(-20, y), (20, y)], BRASS, 3); c.stroke(O, [(-20, y + 1), (20, y + 1)], BRASS, 1)
            for x in (-17, -6, 6, 17):
                c.orb((x, y), 1.8, BRASS, 3.6)
        c.stroke(O, [(0, -90), (0, -5)], FIRE, 5); c.stroke(O, [(1, -84), (1, -5)], FIRE, 3); c.stroke(O, [(-1, -84), (-1, -5)], FIRE, 3)
        c.stroke(O, [(-20, -4), (20, -4)], FIRE, 4)
    c.area([(-46, 0), (-42, -6), (42, -6), (46, 0)], lambda x, y: (IRON, 3 + (x > 10)))
    for i, x in enumerate((-58, -40, 42, 60)):
        bell_part(c, (x, -88 + (6 if abs(x) > 50 else 0)), 1, i not in dead)
    return c


def lone_bell():
    c = World(); bell_part(c, (0, -40)); return c


def blade(c, a, deg, l, w):
    """One of six: a wing's pinion of black glass, its edge still glowing."""
    c.shard(a, polar(a, deg, l), w, GLASS, 2.7, .34, foot=.3)
    n = polar((0, 0), deg + 90, w * .22)
    if n[1] < 0:
        n = (-n[0], -n[1])
    P = [polar((a[0] + n[0] * t, a[1] + n[1] * t), deg, l * u) for u, t in ((.12, 1), (.34, 1.7), (.66, 1.1), (.96, 0))]
    c.stroke(O, P, FIRE, 4); c.stroke(O, [P[1], P[2]], FIRE, 5)


def claw(c, pts, w):
    """The same blade, bent round what it holds."""
    c.spine(O, pts, w, 1.4, GLASS, 2, 4)
    c.stroke(O, smooth([(x - (1.6 if x > 0 else -1.6) * (1 - i / len(pts)), y) for i, (x, y) in enumerate(pts)], 5, False)[3:], FIRE, 4)


def sun(form):
    """Three forms: a coal held in six blades; the blades open, wings to the fire between them; and a small white sun they circle."""
    c = World()
    if form == 1:
        c.robe([(-8, -44, 46), (0, -58, 60)], SMOKE, 7, .8, 2.3, 0, .2, 2)
        for s in (-1, 1):
            c.chain([(s * 32, -30), (s * 48, -18), (s * 60, -2)], BRASS, 4)
        c.flame((0, -74), 44, 50, FIRE, -6)
        for s in (-1, 1):  # behind it
            claw(c, [(s * 12, -8), (s * 46, -30), (s * 48, -70), (s * 24, -112)], 13)
        def crust(u, v, z, s):
            a = rnd(math.floor((u + 2) * 5 + .5 * math.floor((v + 2) * 5)), math.floor((v + 2) * 5), 4)
            return GLASS, s - .7 + .8 * (a > .7) - (a < .25)
        c.orb((0, -48), 36, GLASS, 2.2, 2.2, shade=crust)
        for P in ([(-34, -56), (-22, -50), (-24, -36), (-10, -28), (-12, -13)], [(-22, -50), (-9, -58), (-12, -72), (-4, -83)], [(-10, -28), (6, -30), (12, -18), (27, -25)], [(6, -30), (10, -46), (24, -50), (34, -58)], [(10, -46), (0, -56), (-9, -58)], [(24, -50), (20, -66), (24, -76)]):
            c.seam(O, P, FIRE, 5, 3); c.seam(O, [(x, y + 1) for x, y in P], FIRE, 4, 2)
        for q in ((-22, -50), (-10, -28), (6, -30), (10, -46), (-9, -58), (24, -50)):
            c.orb(q, 2.4, FIRE, 4.6, .6, dark=0)
        for s in (-1, 1):  # and before it, thin enough to see it burn
            claw(c, [(s * 6, -6), (s * 36, -22), (s * 38, -62), (s * 13, -100)], 9)
            claw(c, [(s * 2, -6), (s * 17, -20), (s * 20, -52), (s * 4, -90)], 6)
        c.ring((0, -8), 24, 6, 6, BRASS, 3)
        return c
    if form == 2:
        for s in (-1, 1):
            for d, l, w in ((-74, 70, 13), (-46, 78, 14), (-18, 66, 13), (10, 48, 11), (36, 32, 9)):
                a = d if s > 0 else 180 - d
                blade(c, polar((s * 6, -78), a, 12), a, l, w)
        c.flame((0, -96), 40, 46, FIRE, 5)
        c.flame((0, -74), 34, -74, FIRE, -12)  # downwards: what he trails
        # the body in it: a slim dark spindle, a mask of ash with one long slit
        c.spine(O, [(0, -84), (1, -60), (-1, -40), (0, -26)], 13, 2, GLASS, 2, 3)
        c.seam(O, [(0, -80), (1, -60), (-1, -40)], FIRE, 5, 4)
        for s in (-1, 1):
            c.spine(O, [(s * 4, -80), (s * 15, -66), (s * 10, -50), (s * 3, -46)], 5, 2, GLASS, 3, 4)
        c.area([(0, -112), (8, -104), (7, -92), (0, -80), (-7, -92), (-8, -104)], lambda x, y: (WAX, 3.8 + (x > 1) * .8 - (y > -90)))
        c.stroke(O, [(1, -107), (1, -88)], FIRE, 3); c.stroke(O, [(1, -103), (1, -94)], FIRE, 5)
        c.ring((0, -98), 19, 19, 2.6, BRASS, 4)
        for i in range(8):
            c.shard(polar((0, -98), 45 * i, 20), polar((0, -98), 45 * i, 27), 3.6, BRASS, 4)
        return c
    p = (0, -66)
    for i in range(24):
        a = 15 * i
        l = (46, 30, 36, 30)[i % 4]
        c.spine(O, [polar(p, a, 20), polar(p, a + 3, (20 + l) / 2), polar(p, a, l)], 3.4, 1, FIRE, 4, 3)
    c.ring(p, 58, 15, 3, BRASS, 3, -16, "back", -90)
    c.orb(p, 21, FIRE, shade=lambda u, v, z, s: (FIRE, 5.9 - 1.9 * (u * u + v * v)))
    for i, (u, v) in enumerate(((-3, -4), (7, 5), (-8, 6), (4, -11))):
        c.dots(FIRE, 4, (p[0] + u, p[1] + v), (p[0] + u + 1, p[1] + v), (p[0] + u + 2, p[1] + v + 1))
    c.ring(p, 58, 15, 4, BRASS, 3.4, -16, "front", 60)
    for i in range(6):
        a = 60 * i - 80
        blade(c, polar(p, a, 40 + 4 * (i % 2)), a + 16, 36, 9)
    return c


# --- the small ones ---------------------------------------------------------------------------------------------------

def wick():
    """Curses: a candle whose fire burns blue; the one it leans to grows cold."""
    c = World()
    c.robe([(-27, -5, 6), (-12, -7, 8), (-4, -13, 13), (0, -17, 17)], WAX, 3, .7, 3, .4, 0, 2, .9)
    for x, y, l in ((-9, -7, 3), (-3, -24, 11), (3, -26, 15), (8, -9, 5)):
        drip(c, x, y, l, 4, 3 + (x > 0))
    c.spine(O, [(5, -20), (13, -16), (19, -21)], 4.4, 2.6, WAX, 3, 4); drip(c, 12, -16, 5, 2.4)
    c.flame((21, -21), 8, 13, BLUE, -2)
    c.ring((0, -27), 9, 2.6, 2.6, BRASS, 3)
    c.flame((0, -28), 19, 32, BLUE, -4)
    c.spine(O, [(0, -28), (-1, -34), (1, -39)], 2.2, 1.4, GLASS, 1, 1)
    return c


def flare():
    """Flies: a splinter of the great one, a mask between four blades, burning downwards."""
    c = World()
    c.flame((-1, -30), 15, -30, FIRE, -13)
    for a, l, w in ((-128, 27, 7), (-158, 31, 7.4), (-190, 24, 6), (-52, 25, 7), (-24, 27, 7), (8, 19, 6)):
        blade(c, polar((0, -34), a, 3), a, l, w)
    c.area([(1, -48), (7, -40), (6, -32), (1, -24), (-5, -32), (-5, -41)], lambda x, y: (WAX, 3.8 + (x > 2) * .8 - (y > -31)))
    c.stroke(O, [(2, -43), (2, -32)], FIRE, 3); c.stroke(O, [(2, -40), (2, -35)], FIRE, 5)
    return c


def damper():
    """Stops what comes from the front: a furnace's round door, and the small fire that has learned to push it."""
    c = World()
    for a, k, b in (((-7, -16), (-14, -10), (-11, 0)), ((1, -16), (-3, -8), (3, 0))):
        c.shard(a, k, 5, IRON, 3); c.shard(k, b, 4.4, IRON, 3)
    c.flame((-5, -13), 21, 34, FIRE, -7)
    c.ring((-5, -17), 8, 3, 3.4, IRON, 3)
    c.area([(-3, -31), (2, -31), (1, -26), (-2, -26)], lambda x, y: (GLASS, 1), 0)
    c.spine(O, [(0, -20), (8, -23), (13, -23)], 4, 3, IRON, 3, 4)
    for x, s in ((12, 1.8), (15, 0)):  # the rim, then the face
        c.area({(u, v) for u in range(2, 40) for v in range(-56, 4) if ((u - x - 5) / 8.4) ** 2 + ((v + 25) / 26) ** 2 <= 1}, lambda u, v, s=s: (IRON, 2 if s else 3 + (u > 21) * .8 - (v > -8)))
    c.ring((20, -25), 6.4, 21, 1.8, BRASS, 3, light=-30)
    for v in (-37, -31, -25, -19, -13):
        w = 4 if abs(v + 25) < 8 else 3
        c.stroke(O, [(20 - w, v), (20 + w, v)], FIRE, 4); c.stroke(O, [(20 - w, v + 1), (20 + w, v + 1)], GLASS, 1)
    for a in range(0, 360, 45):
        q = (20 + 8 * math.cos(math.radians(a)), -25 + 25 * math.sin(math.radians(a)))
        c.dots(BRASS, 5, q)
    for y in (-42, -25, -8):
        c.shard((26 + (y == -25) * 2, y), (35 + (y == -25) * 3, y - 1), 5, IRON, 4)
    return c


def brazier(broken=False):
    """Shields whoever stands in its light: a bowl of fire on three legs, a chain of light round it."""
    c = World()
    if broken:
        c.shard((-20, 0), (-25, -13), 5, IRON, 3); c.spine(O, [(-26, -2), (-14, -2), (-4, -1)], 4, 3, IRON, 3)
        c.turned(Place((6, -11), 118), [(-9, 17), (-6, 17.6), (-2, 14), (4, 7), (8, 3)], IRON, ((-9, -6, 1),), (1, 2, 2, 3, 4, 4, 3, 2))
        for x, y, r_ in ((21, -4, 3), (27, -3, 2.4), (17, -9, 2.4), (32, -1, 1.6)):
            c.orb((x, y), r_, GLASS, 2.4)
            c.dots(FIRE, 4, (x, y))
        c.smoke([(18, -17, 3), (21, -23, 2.4), (18, -29, 1.8)], SMOKE, 2, 3); return c
    c.chain([polar((0, -46), a, 25, .3) for a in range(180, 361, 15)], FIRE, 4)
    for s in (-1, 1):
        c.spine(O, [(s * 5, -33), (s * 8, -20), (s * 15, 0)], 4, 3.4, IRON, 3, 3)
    c.spine(O, [(0, -33), (1, -14), (1, 0)], 4.4, 3.4, IRON, 3, 3)
    c.ring((0, -16), 9, 2.6, 2.4, BRASS, 3)
    c.flame((0, -40), 27, 42, FIRE, -4)
    c.turned(O, [(-45, 18), (-42, 18.6), (-38, 15), (-32, 8), (-28, 3)], IRON, ((-45, -42, 1),), (1, 2, 2, 3, 4, 5, 4, 3))
    for s in (-1, 1):
        c.shard((s * 17, -44), (s * 24, -53), 6, IRON, 3)
    c.shard((0, -39), (0, -26), 7, BRASS, 3)
    c.chain([polar((0, -46), a, 25, .3) for a in range(0, 181, 15)], FIRE, 4)
    return c


ROWS = [
    [("Our Guard", "guard"), ("A pair: the Taper", taper), ("and the Snuffer", snuffer), ("Our Titan", "titan")],
    [("Our Guard", "guard"), ("The Carillon: four bells, then the doors open", carillon), ("two bells silent", lambda: carillon((0, 2))), ("open", lambda: carillon((0, 1, 2, 3), True))],
    [("Our Guard", "guard"), ("The Coal: shut", lambda: sun(1)), ("burning", lambda: sun(2)), ("the small white sun", lambda: sun(3))],
    [("Our Guard", "guard"), ("Wick: curses", wick), ("Flare: flies", flare), ("Damper: stops shots", damper), ("Brazier: shields", brazier), ("broken", lambda: brazier(True)), ("Our Titan", "titan")],
]
