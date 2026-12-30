"""Turned down (docs/act3-worlds.md). The third act on snow, stills (docs/images/later/act3-world-snow.png). The floor is dark slate with pale drifts round it, so what
stands here is dark at its core and pale at its edges, and warm or aurora light sits deep inside."""
from brush import *

core.RAMPS.update({
    "sn_ice": ["#0a1424", "#1b3553", "#35668e", "#6fa9c8", "#b7e0ea", "#f8ffff"],
    "sn_deep": ["#070d1a", "#101f38", "#1c3757", "#2f5b82", "#5890b0", "#a6d8e4"],
    "sn_night": ["#04050d", "#0d1024", "#191d40", "#2a3165", "#4c589c", "#a3b0ea"],
    "sn_iron": ["#0b0e16", "#1c2330", "#343f51", "#566479", "#8b9bab", "#d3dfe2"],
    "sn_bone": ["#1d1a24", "#4a4652", "#8b8688", "#c2bcb0", "#ebe5d4", "#ffffff"],
    "sn_green": ["#05231f", "#0b4d47", "#128f7a", "#3cd79c", "#a4ffc6", "#f2ffea"],
    "sn_rose": ["#230a32", "#541969", "#982f9e", "#de5cba", "#ffa2d3", "#ffe8f3"],
    "sn_gold": ["#3a1a10", "#8a4518", "#d9862a", "#ffc04e", "#ffe79a", "#fffbe4"],
})
ICE, DEEP, NIGHT, IRON, BONE, GREEN, ROSE, GOLD = ("sn_" + k for k in ("ice", "deep", "night", "iron", "bone", "green", "rose", "gold"))


def stars(c, cells, n, seed=0):
    P = sorted(cells)
    for i in range(n):
        x, y = P[int(rnd(i, seed, 7) * (len(P) - 1))]
        if {(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)} <= cells:
            c.px[x, y] = (NIGHT, 5)
            if i % 4 == 0:
                for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    c.px[q] = (NIGHT, 4)


def moon(c, p, r, phase, ramp=BONE):
    """A moon; `phase` 0 is dark, 1 full, lit from the right."""
    def shade(u, v, z, s):
        edge = math.sqrt(max(0, 1 - v * v)) * (1 - 2 * phase)
        return (ramp, s + 1) if u > edge else (NIGHT, 2)
    c.orb(p, r, ramp, shade=shade)


def long_night():
    """One of the pair: a robe with the sky in it, and over its shoulders the old moon."""
    c = World()
    c.robe([(-84, -5, 7), (-74, -10, 13), (-60, -13, 17), (-36, -18, 19), (-14, -30, 24), (-3, -46, 31), (0, -52, 33)], NIGHT, 5, .8, 1.9, .5, .10, 3, .5)
    sky = {q for q in c.px if q[1] > -72}
    stars(c, sky, 46, 5)
    # a lane of light through the robe
    for i in range(130):
        t = i / 130
        x, y = mix(9, -34, t ** 1.5) + 6 * math.sin(t * 7), mix(-70, -4, t)
        for j in range(3):
            q = (round(x + (rnd(i, j, 2) - .5) * 9), round(y + (rnd(i, j, 4) - .5) * 5))
            if q in c.px and rnd(i, j, 9) > .35:
                c.px[q] = (ROSE if j == 1 and i % 3 == 0 else NIGHT, 2 if j == 1 and i % 3 == 0 else 4)
    # the mantle, frost on its edge
    c.robe([(-90, -3, 6), (-82, -10, 13), (-72, -17, 20), (-62, -19, 23)], NIGHT, 5, .9, 2.6, .5, .2, 1, .8)
    c.robe([(-91, -4, 7), (-84, -9, 13), (-77, -13, 17)], IRON, 4, .7, 2.2, .4, .35, 2, .8)
    c.area([(1, -81), (5, -86), (9, -81), (5, -75)], lambda x, y: (GOLD, 4 if x > 4 else 3))
    for i in range(9):
        t = i / 8
        x, y = mix(-17, 21, t), -66 + 5 * math.sin(math.pi * t) - 1
        c.shard((x, y - 1), (x + (t - .5) * 3, y + 6 + 5 * math.sin(math.pi * t)), 4.4, ICE, 3)
    # the moon for a head: its open side to the front, nothing in it but two far stars
    cells = {(x, y) for x in range(-26, 30) for y in range(-136, -80) if math.hypot(x - 1, y + 107) <= 21.5 and math.hypot(x - 8.5, y + 111) > 17.3}
    def lune(x, y):
        a = math.hypot(x - 1, y + 107) / 21.5
        n = rnd((x + 60) // 3, (y + 200) // 3, 8)
        return BONE, 3.2 + 1.7 * a - (1 if n > .82 else 0) + (.7 if y < -112 else -.5) - (1 if a > .93 and x < -4 else 0)
    c.area(cells, lune)
    for u, v in ((9, -110), (16, -110)):
        c.dots(NIGHT, 5, (u, v), (u, v + 1), (u, v - 1), (u - 1, v), (u + 1, v)); c.dots(GOLD, 5, (u, v))
    # the moon's ages, over him
    for i in range(5):
        a = -150 + 30 * i
        moon(c, polar((3, -104), a, 38), (2.6, 3.4, 4.2, 3.4, 2.6)[i], (.15, .5, 1, .5, .15)[i])
    # a sleeve, and the sickle he holds: a thin new moon on ice
    c.shard((36, -2), (30, -92), 3, IRON, 3, glow=None)
    blade = {(x, y) for x in range(4, 60) for y in range(-116, -60) if math.hypot(x - 36, y + 84) <= 17 and math.hypot(x - 32.4, y + 79) > 16.2}
    c.area(blade, lambda x, y: (ICE, 3 + (y < -92) + (x > 44)))
    c.robe([(-68, 9, 19), (-62, 15, 27), (-56, 22, 34), (-50, 27, 36), (-42, 29, 35)], NIGHT, 2, .8, 2.6, 0, .25, 2, .6)
    c.dots(ICE, 5, (34, -58), (35, -57), (34, -56), (35, -55), (33, -57), (33, -55))
    return c


def northern_light():
    """The other: what the moon lacks. A round bright mask in a halo of ice, and under it nothing but curtains of light."""
    c = World()
    for i in range(12):
        a = -90 + 30 * i
        p = (0, -100)
        c.shard(polar(p, a, 18), polar(p, a, (38, 28)[i % 2]), (7, 5)[i % 2], ICE, 3, glow=(GREEN, ROSE)[i % 2], hot=.8)
    c.ring((0, -100), 21, 21, 2.4, ICE, 3, light=-50)
    c.curtain([(-10, -80), (-20, -68), (-26, -48), (-38, -38), (-46, -20)], lambda u: 66 - 44 * u, [ROSE, ROSE, NIGHT], 4, -9)
    c.curtain([(8, -80), (17, -70), (22, -52), (32, -42), (36, -28)], lambda u: 66 - 40 * u, [ROSE, ROSE, NIGHT], 5, 5)
    c.curtain([(-17, -78), (-10, -72), (-3, -77), (6, -71), (13, -76), (19, -71)], lambda u: 78 + 6 * math.sin(6 * u), [GREEN, GREEN, GREEN, ROSE, NIGHT], 1, -4)
    c.curtain([(-24, -52), (-16, -44), (-8, -50), (2, -42)], lambda u: 48, [GREEN, GREEN, ROSE, NIGHT], 8, -6)
    # a collar of ice that holds the curtains
    for i in range(7):
        t = i / 6
        c.shard((mix(-19, 21, t), -76 - 5 * math.sin(math.pi * t)), (mix(-24, 27, t), -66 + 10 * math.sin(math.pi * t)), 7, ICE, 3)
    # the mask, the piece the other's moon is without
    def face(u, v, z, s):
        return BONE, s + .9 - (1 if rnd(int(u * 6) + 9, int(v * 6) + 9, 4) > .86 else 0)
    c.orb((0, -100), 16.5, BONE, shade=face)
    for x, w in ((-2, 5), (9, 4)):
        c.stroke(O, [(x - w, -101), (x - w / 2, -98.6), (x + w / 2, -98.6), (x + w, -101)], NIGHT, 1)
        for u in (-w + 1, 0, w - 1):
            c.dots(NIGHT, 2, (x + u, -97 - (abs(u) > 1)))
        for k in range(9):
            c.dots(GREEN, 4 - k // 4, (x, -96 + k))
    c.shard((4, -113), (4, -104), 4.4, GREEN, 4)
    return c


def spire(c, p, h, w, lean, dead=False):
    """One of the crown's points: ice round a flame that never moved. Dead: a stump."""
    if dead:
        c.shard(p, (p[0] + lean * .16 - 4, p[1] - h * .26), w * .9, DEEP, 3); c.shard((p[0] + w * .28, p[1]), (p[0] + w * .4 + 1, p[1] - h * .17), w * .5, DEEP, 3)
        return
    c.shard((p[0] - w * .42, p[1] + 1), (p[0] - w * .62 + lean * .5, p[1] - h * .5), w * .5, DEEP, 3)
    c.shard((p[0] + w * .42, p[1] + 1), (p[0] + w * .62 + lean * .5, p[1] - h * .4), w * .46, DEEP, 3)
    c.shard(p, (p[0] + lean, p[1] - h), w, ICE, 2.6, .34, GOLD, .34, hot=1.05)


def crown(dead=(), open_=False):
    """A crown for a king nobody has seen. It hangs over the ground; five spires with a light in each, and between them an eye of
    black ice that stays shut until they are gone."""
    c = World()
    y = -44
    # under it: long icicles, and the cold falling
    for i in range(13):
        a = 180 + 180 * i / 12
        q = polar((0, y), a, 44, .3)
        c.shard((q[0], q[1] + 4), (q[0] * .96, q[1] + 14 + 6 * rnd(i, 3)), 5, DEEP, 2)
    c.ring((0, y), 47, 15, 12, IRON, 2, part="back")
    c.shard((0, y - 8), (0, y - 62), 13, DEEP, 2)
    spire(c, (0, y - 14), 78, 17, 0, 2 in dead)
    for i, a in ((1, 230), (3, 310)):
        q = polar((0, y), a, 44, .3)
        spire(c, q, 58, 15, q[0] * .34, i in dead)
    # the eye
    if open_:
        for i in range(16):
            c.stroke(O, [polar((0, y - 20), 22.5 * i, 20), polar((0, y - 20), 22.5 * i, 27 + 5 * (i % 2))], GOLD, 4 - i % 2)
        c.orb((0, y - 20), 17, GOLD, 3.4, shade=lambda u, v, z, s: (GOLD, 5.6 - 3.4 * math.hypot(u, v)) if abs(u) * 1.7 + abs(v) > .46 else (NIGHT, 1 if abs(u) * 1.7 + abs(v) > .2 else 5))
        for i in range(8):
            a = 45 * i + 20
            c.shard(polar((0, y - 20), a, 30), polar((0, y - 20), a, 40), 8, NIGHT, 3)
    else:
        def lids(u, v, z, s):
            k = v - .22 * (1 - u * u)
            if abs(k) < .07:
                return GOLD, 3
            return NIGHT, s + (.8 if (int((u + 1) * 5) + int((v + 1) * 4)) % 3 == 0 else 0) - (.9 if 0 < k < .2 else 0)
        c.orb((0, y - 20), 18, NIGHT, 2.5, shade=lids)
        for u in range(-13, 14, 4):  # lashes of frost
            v = y - 20 + 18 * .22 * (1 - (u / 18) ** 2)
            c.stroke(O, [(u, v + 1), (u * 1.12, v + 5)], ICE, 4)
    c.ring((0, y), 47, 15, 13, IRON, 3, part="front", light=60)
    # what is set into the band
    for i in range(7):
        a = 18 + 24 * i
        q = polar((0, y), a, 47, .32)
        c.area([(q[0] - 3, q[1]), (q[0], q[1] - 5), (q[0] + 3, q[1]), (q[0], q[1] + 5)], lambda x, y, q=q: (GOLD if i % 2 else ICE, 4 if x >= q[0] else 3))
    for i in range(24):
        q = polar((0, y), 4 + 172 * i / 23, 47, .32)
        c.dots(IRON, 5, (q[0], q[1] - 6 + 1)); c.dots(IRON, 1, (q[0], q[1] + 5))
    for i, a in ((0, 172), (4, 8)):
        q = polar((0, y), a, 46, .3)
        spire(c, (q[0], q[1] - 4), 74, 19, q[0] * .42, i in dead)
    for i in range(11):
        a = 10 + 16 * i
        q = polar((0, y), a, 47, .32)
        c.shard((q[0], q[1] + 6), (q[0] * .95, q[1] + 18 + 12 * rnd(i, 8) + 6 * math.sin(math.pi * i / 10)), 6.4, ICE, 2.6)
    return c


def tall_spire(dead=False):
    c = World()
    spire(c, (0, 0), 74, 19, 0, dead)
    return c


def mask(c, p, k=1.0, lit=GREEN, tilt=0):
    """Bone and frost: long, smooth, two slits."""
    P = lambda u, v: turn((u * k, v * k), tilt, 1, p)
    c.area([P(u, v) for u, v in ((-7, -11), (0, -14), (7, -11), (8, -2), (5, 8), (1, 17), (-1, 17), (-5, 8), (-8, -2))],
           lambda x, y: (BONE, 3.3 + (x - p[0]) / (8 * k) + (-.8 if y > p[1] + 7 * k else 0)), curve=True)
    for s in (-1, 1):
        c.area([P(s * 1.8, -1), P(s * 5.6, -4), P(s * 6, -1.4), P(s * 3, 2)], lambda x, y: (NIGHT, 1), 0, need=3)
        c.dots(lit, 5, P(s * 4, -1.4)); c.dots(lit, 4, P(s * 3, -.4))
    c.stroke(O, [P(0, -13), P(0, -5)], BONE, 2)
    c.stroke(O, [P(-1, 6), P(-1, 11)], BONE, 2); c.stroke(O, [P(1.4, 6), P(1.4, 10)], BONE, 2)


def sleeper(form):
    """Three forms: a shape in a block; the block broken and an arm out; and then it stands up."""
    c = World()
    if form < 3:
        faces = [([(-34, 0), (-41, -40), (-30, -88), (-12, -80), (-16, 0)], 2), ([(-12, -80), (-30, -88), (-6, -104), (16, -96), (20, -78)], 4.2), ([(-16, 0), (-12, -80), (20, -78), (24, 0)], 3),
                 ([(20, -78), (16, -96), (36, -70), (43, -28), (38, 0), (24, 0)], 2.3)]
        c.robe([(-10, -46, 48), (-4, -52, 56), (0, -56, 60)], ICE, 6, .8, 3.4, 0, 0, 1)
        for pts, s in faces:
            c.area(pts, lambda x, y, s=s: (ICE if s > 3.5 or y < -70 + 9 * rnd(x // 4 + 30, 2) else DEEP, s + (.8 if (x + y) % 23 < 2 else 0) - (.6 if y > -14 else 0)), 0)
        block = set(c.px)
        if form == 1:
            # what sleeps in it, a shade under the ice
            g = World()
            g.robe([(-58, -5, 7), (-46, -12, 14), (-20, -13, 15), (-6, -16, 18)], NIGHT, 3, .6, 1.4)
            g.antler((-4, -66), -1, .62, NIGHT, 1, None, 5.5); g.antler((5, -66), 1, .62, NIGHT, 1, None, 5.5)
            g.area([(-6, -70), (1, -73), (8, -70), (6, -58), (1, -52), (-4, -58)], lambda x, y: (NIGHT, 2), curve=True)
            for (x, y), v in g.px.items():
                if (x, y) in block and (x + y) % 23 > 1:
                    c.px[x, y] = (NIGHT, min(3, max(1, v[1])))
            for u in (-2, 4):
                c.dots(GREEN, 4, (u, -64), (u + 1, -64)); c.dots(GREEN, 5, (u, -63))
            c.orb((1, -36), 4.6, GREEN, shade=lambda u, v, z, s: (GREEN, 5.4 - 3 * math.hypot(u, v)))
        for a, b in (((-12, -80), (-16, 0)), ((20, -78), (24, 0)), ((-12, -80), (20, -78)), ((-30, -88), (-12, -80)), ((16, -96), (20, -78))):
            c.stroke(O, [a, b], ICE, 5)
        for P in ([(-31, -60), (-24, -52), (-26, -38)], [(30, -52), (35, -44), (32, -30), (36, -18)], [(-8, -20), (0, -14), (-3, -5)]):
            c.stroke(O, P, ICE, 4)
        for x, h, w in ((-40, 22, 11), (-30, 14, 9), (32, 16, 9), (42, 26, 12), (8, 9, 8)):
            c.shard((x, 1), (x * 1.12, -h), w, ICE, 3)
        if form == 2:
            # the front and the crown of it have burst
            hole = [(-16, -106), (-20, -72), (-12, -58), (-18, -44), (-8, -30), (4, -36), (14, -28), (26, -40), (22, -56), (32, -66), (26, -106)]
            gone = fill(hole)
            for q in gone:
                c.px.pop(q, None)
            back = [q for q in gone if -90 + abs(q[0] - 4) * .9 < q[1]]
            c.lay({q: (DEEP, 1 if q[0] < 10 else 2) for q in back}, 0)
            c.robe([(-66, -5, 11), (-54, -14, 20), (-40, -15, 20), (-24, -13, 20), (-14, -10, 14)], NIGHT, 3, 1, 2.2, 0, .5, 3)
            c.orb((3, -45), 5, GREEN, shade=lambda u, v, z, s: (GREEN, 5.4 - 3 * math.hypot(u, v)))
            c.antler((-3, -84), -1, .95, BONE, 3, GREEN, 5); c.antler((9, -84), 1, .95, BONE, 3, GREEN, 5)
            mask(c, (3, -74), 1.05, GREEN)
            # the long arm on the edge of the ice
            for a, b, w in (((14, -58), (40, -66), 8), ((40, -66), (52, -30), 6.4)):
                c.shard(a, b, w, NIGHT, 3)
            for i in range(4):
                c.shard((51 + i * 1.6, -32), (48 + i * 5, -14 - 2 * (i == 0)), 3.4, BONE, 3)
            for i, (x, y, l, a) in enumerate(((-26, -100, 10, 250), (-34, -76, 9, 215), (38, -92, 10, 310), (48, -78, 7, 330))):
                c.shard((x, y), polar((x, y), a, l), 6, ICE, 3)
        return c
    # free: tall and thin, a cloak of driven snow, a crown wide as he is high
    c.robe([(-92, -5, 6), (-82, -11, 13), (-60, -10, 13), (-34, -17, 17), (-12, -38, 22), (-3, -58, 26), (0, -66, 28)], ICE, 6, 1.0, 3.1, .5, .16, 4, .5,
           shade=lambda x, y, u, v, s: (ICE if u < .3 or u > .74 or v > .86 else NIGHT, s if u < .3 or u > .74 or v > .86 else s - 1))
    for i in range(5):  # ribs of ice over the dark of him
        y = -78 + 7 * i
        for s in (-1, 1):
            c.spine(O, [(1 + s, y), (1 + s * 7, y - 2), (1 + s * 9, y + 4)], 2.4, 1, BONE, 3, 4)
    c.orb((1, -58), 5.4, GREEN, shade=lambda u, v, z, s: (GREEN, 5.6 - 3 * math.hypot(u, v)))
    for y in range(-50, -6, 6):
        c.dots(GREEN, 3 if y % 4 else 4, (1 + 2 * math.sin(y), y), (1 + 2 * math.sin(y), y + 1))
    # both arms: long, of black ice, hands of bone
    for pts, fan in (([(11, -84), (30, -72), (40, -44)], 70), ([(-10, -84), (-27, -68), (-32, -40)], 110)):
        c.shard(pts[0], pts[1], 8, NIGHT, 3); c.shard(pts[1], pts[2], 6.4, NIGHT, 3)
        for i in range(4):
            c.shard(pts[2], polar(pts[2], fan - 36 + 24 * i, 17), 3.4, BONE, 3)
    for s in (-1, 1):
        c.shard((s * 6, -86), (s * 21, -96), 10, ICE, 3)
        c.antler((s * 5, -110), s, 1.22, BONE, 3, GREEN, 5.6)
    mask(c, (0, -100), 1.15, GREEN)
    return c


# --- the small ones ---------------------------------------------------------------------------------------------------

def cantor():
    """Curses: a veil with a wheel of frost behind its mask; the needle in the wheel points at whom it means."""
    c = World()
    c.ring((0, -37), 14, 14, 2, IRON, 4)
    c.flake((0, -37), 22, ICE, 4, 30, 3)
    c.robe([(-32, -3, 4), (-26, -8, 9), (-14, -9, 11), (-4, -14, 14), (0, -17, 16)], NIGHT, 4, .9, 2.4, .4, .2, 2, .7)
    c.robe([(-29, -2, 3), (-16, -3, 4), (-6, -4, 5)], ROSE, 1, .5, 2.6, 0, .3, 2, .6)
    mask(c, (0, -35), .62, ROSE)
    for i in range(3):
        c.shard((17 + 5 * i, -20 - 4 * i), (22 + 5 * i, -22 - 5 * i), 3.6, ROSE, 3)
    return c


def drift():
    """Flies: a kite of northern light with a splinter of ice for a head."""
    c = World()
    c.curtain([(-34, -36), (-22, -46), (-10, -38), (4, -46), (12, -40)], lambda u: 9 + 20 * math.sin(math.pi * u) ** .7, [GREEN, GREEN, ROSE], 3, -7)
    c.curtain([(-22, -31), (-12, -36), (-2, -31), (8, -36)], lambda u: 24, [GREEN, ROSE, NIGHT], 6, -9)
    c.shard((-14, -40), (26, -35), 10, ICE, 3, .55, GREEN, .62, hot=.8)
    c.shard((-2, -42), (-14, -56), 5, ICE, 3); c.shard((6, -41), (0, -52), 4.4, ICE, 3)
    return c


def floe():
    """Stops what comes from the front: a wall of clear ice on two thin legs, and who carries it behind it."""
    c = World()
    for a, k, b in (((-6, -18), (-13, -10), (-9, 0)), ((3, -18), (0, -9), (6, 0))):
        c.shard(a, k, 5, NIGHT, 3); c.shard(k, b, 4, NIGHT, 3)
    c.robe([(-31, -9, -1), (-26, -13, 5), (-14, -14, 6)], NIGHT, 2, .8, 2.4, 0, .3, 1, .6)
    mask(c, (-3, -33), .55, GOLD)
    c.shard((-1, -22), (14, -20), 4.4, NIGHT, 3)
    f = [(9, -2), (10, -44), (15, -52), (15, 1)]
    c.area(f, lambda x, y: (DEEP, 2.4 + (y < -36)))
    g = [(15, 1), (15, -52), (22, -46), (25, -26), (23, -6)]
    cells = c.area(g, lambda x, y: (ICE, 3 + (1 if (x * 2 + y) % 19 < 3 else 0) - (1 if y > -10 else 0)))
    c.stroke(O, [(15, -51), (15, 0)], ICE, 5); c.stroke(O, [(17, -34), (21, -27), (18, -20)], DEEP, 2)
    for y in (-46, -28, -9):
        c.shard((20 + (y == -28) * 4, y), (31 + (y == -28) * 3, y - 3), 5.4, ICE, 4)
    return c


def toll(broken=False):
    """Shields whoever hears it: a bell of ice in a black arch."""
    c = World()
    if broken:
        c.shard((-15, 0), (-19, -22), 6, IRON, 3); c.shard((15, 0), (17, -14), 6, IRON, 3)
        for a, b, w in (((-6, 0), (-1, -13), 10), ((4, 0), (10, -9), 8), ((-10, 0), (-13, -7), 6)):
            c.shard(a, b, w, ICE, 3)
        c.dots(GOLD, 2, (2, -1), (3, -1))
        return c
    for s in (-1, 1):
        c.spine(O, [(s * 16, 0), (s * 17, -26), (s * 12, -46), (0, -60)], 6, 3.6, IRON, 3, 4)
        c.shard((s * 16, -30), (s * 25, -40), 4.4, ICE, 3); c.shard((s * 13.6, -44), (s * 20, -55), 4.4, ICE, 3)
    c.shard((0, -56), (0, -74), 6, ICE, 3)
    c.stroke(O, [(0, -55), (0, -48)], IRON, 4)
    c.turned(O, [(-49, 2), (-46, 6), (-36, 8), (-26, 9.4), (-20, 13), (-17, 13.4)], ICE, ((-47, -45, -1), (-25, -23, -1), (-19, -16, 1)), (2, 2, 3, 3, 4, 5, 4, 3))
    c.orb((0, -33), 4.4, GOLD, shade=lambda u, v, z, s: (GOLD, 5.6 - 3.4 * math.hypot(u, v)))
    c.stroke(O, [(0, -16), (0, -12)], IRON, 3); c.orb((0, -11), 2.6, GOLD, 3)
    c.robe([(-4, -22, 23), (0, -26, 27)], ICE, 6, .8, 3.4)
    return c


ROWS = [
    [("Our Guard", "guard"), ("A pair: the Long Night", long_night), ("and the Northern Light", northern_light), ("Our Titan", "titan")],
    [("Our Guard", "guard"), ("The Empty Crown: five spires, then the eye opens", crown), ("two spires broken", lambda: crown((0, 3))), ("open", lambda: crown((0, 1, 2, 3, 4), True))],
    [("Our Guard", "guard"), ("The Sleeper: in the ice", lambda: sleeper(1)), ("thawing", lambda: sleeper(2)), ("awake", lambda: sleeper(3))],
    [("Our Guard", "guard"), ("Cantor: curses", cantor), ("Drift: flies", drift), ("Floe: stops shots", floe), ("Toll: shields", toll), ("broken", lambda: toll(True)), ("Our Titan", "titan")],
]
