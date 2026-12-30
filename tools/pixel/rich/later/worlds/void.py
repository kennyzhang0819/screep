"""Turned down (docs/act3-worlds.md). The third act's void, stills (docs/images/later/act3-world-void.png), for either floor. Black glass would vanish on both, so every
piece has a thin white line round it, and light in it is violet: nobody else in the game is drawn like this."""
from brush import *

core.RAMPS.update({
    "vo_glass": ["#020106", "#0b0815", "#17112b", "#2b2052", "#4d3b90", "#8f7ae0"],
    "vo_line": ["#120e24", "#383060", "#776dab", "#b5aedb", "#e6e2fb", "#ffffff"],
    "vo_light": ["#1a0936", "#4a1c98", "#7d3cf2", "#ad7dff", "#dcc6ff", "#ffffff"],
})
GLASS, LINE, LIGHT_ = "vo_glass", "vo_line", "vo_light"


def pane(c, pts, base=1, seed=0, rim=True, curve=False, glare=True, bright=5):
    """A piece of black glass: a white line round it, dimmer below and behind, and a slanting reflection."""
    cells = pts if isinstance(pts, set) else fill(smooth(pts, 6) if curve else pts, 4)
    if not cells:
        return cells
    x0, y0 = min(x for x, _ in cells), min(y for _, y in cells)
    out = {}
    for x, y in cells:
        k = ((x - x0) + (y - y0) * .6 + seed * 7) % 26
        s = base + (1 if glare and k < 6 else 0) + (1 if glare and 8 < k < 9.6 else 0)
        up, right = (x, y - 1) not in cells, (x + 1, y) not in cells
        low, left = (x, y + 1) not in cells, (x - 1, y) not in cells
        if rim and (up or right or low or left):
            out[x, y] = (LINE, bright if up or right else bright - 2)
        else:
            out[x, y] = (GLASS, max(1, min(5, s)))
    c.lay(out, 9)
    return cells


def lines(c, *L, step=3, ramp=LINE):
    for P in L:
        c.stroke(O, P, ramp, step)


def glint(c, p, r=3, ramp=LIGHT_):
    """A four-pointed light."""
    x, y = round(p[0]), round(p[1])
    for i in range(1, r + 1):
        for a, b in ((i, 0), (-i, 0), (0, i), (0, -i)):
            c.px[x + a, y + b] = (ramp, max(2, 5 - i))
    c.px[x, y] = (ramp, 5)


# --- the pair ---------------------------------------------------------------------------------------------------------

SHAPE = [(0, -124), (6, -121), (9, -113), (7, -104), (3, -99), (5, -93), (15, -90), (27, -98), (23, -82), (14, -66), (11, -48), (14, -30), (22, -12), (34, 0), (23, -3), (16, 0),
         (8, -5), (0, 0), (-9, -5), (-17, 0), (-24, -3), (-35, 0), (-23, -13), (-14, -31), (-11, -48), (-14, -66), (-23, -82), (-27, -98), (-15, -90), (-5, -93), (-3, -99), (-7, -104), (-9, -113), (-6, -121)]


def cut(k=1.0, at=(0, 0)):
    """The one outline both of them are made of."""
    return fill([(at[0] + x * k, at[1] + y * k) for x, y in SHAPE], 4)


def shape():
    """One of the pair: a figure without a face, cut out of something."""
    c = World()
    for a, l in ((200, 70), (190, 52), (212, 44)):  # what it tears after it
        q = (-14, -52 + (a - 200))
        lines(c, [q, polar(q, a, l, .5)], step=2)
    pane(c, cut(), 1, 3)
    body = cut()
    for y in range(-88, -4):  # folds: lines that fall from its neck and part at the hem
        w = max((abs(x) for x in range(0, 40) if (x, y) in body), default=0)
        for k, st in ((-.62, 1), (-.3, 2), (.34, 2), (.66, 3)):
            q = (round(k * w), y)
            if q in body and w > 4:
                c.px[q] = (LINE, st)
    c.seam(O, [(0, -92), (0, -60), (1, -30), (0, -6)], LIGHT_, 5, 3)
    for y in (-84, -72, -60, -48, -36):
        w = 5 - abs(y + 66) // 12
        pane(c, [(0, y - w), (w * .8, y), (0, y + w), (-w * .8, y)], 2, 1, glare=False); c.dots(LIGHT_, 5, (0, y))
    P = sorted(body)
    for n in range(34):
        q = P[int(rnd(n, 4, 6) * (len(P) - 1))]
        if c.px[q][0] == GLASS:
            c.px[q] = (LIGHT_, 3 + n % 3)
    c.ring((0, -112), 18, 18, 1.6, LINE, 4)
    c.ring((0, -112), 25, 7, 1.6, LIGHT_, 4, -24)
    glint(c, (1, -112), 4)
    # a long hand of lines, and the thin blade in it
    pane(c, [(20, -86), (36, -64), (33, -58), (15, -70)], 2, 1)
    pane(c, [(31, -62), (52, -74), (53, -71), (34, -57)], 2, 2)
    pane(c, [(50, -66), (57, -74), (76, -134), (61, -78), (54, -30), (52, -64)], 2, 4)
    lines(c, [(56, -73), (75, -130)], step=5, ramp=LIGHT_)
    for i, (x, y, w) in enumerate(((-34, -84, 4), (-42, -66, 3), (-30, -104, 2.6), (-50, -50, 2), (30, -100, 2.4))):
        pane(c, [(x, y - w), (x + w, y), (x, y + w), (x - w, y)], 2, i, glare=False)
    return c


def hole():
    """The other: the pane it was cut from. The place it left is empty, and looks back."""
    c = World()
    P = [(-42, 2), (-44, -58), (-36, -128), (6, -146), (41, -124), (46, -60), (42, 2)]
    gone = cut(1.0, (0, -4))
    cells = {q for q in fill(P) if q not in gone}
    out = {}
    for x, y in cells:
        edge = any(q not in cells for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
        near = any((x + a, y + b) in gone for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        far = min((abs(x - g) for g in range(-30, 31) if (g, y) in gone), default=30)
        s = 4.3 - far * .16 + (.9 if (y + 300) % 5 == 0 else 0) + (.8 if (x + y * .5) % 31 < 4 else 0)
        out[x, y] = (LIGHT_, 5) if near else (LINE, 4) if edge else (LIGHT_, max(1, min(4, round(s))))
    c.lay(out, 9)
    for L in ([(-33, -127), (-27, -101)], [(-41, -60), (-14, -66)], [(43, -62), (14, -66)], [(37, -122), (27, -101)], [(-36, 0), (-19, -24)], [(35, 0), (19, -24)], [(6, -141), (0, -128)]):
        lines(c, L, step=5)
    for i, (x, y, w, a) in enumerate(((-50, -110, 7, 20), (-54, -86, 5, 70), (52, -108, 7, 200), (56, -30, 6, 120), (-52, -18, 5, 300), (50, -84, 4, 10), (-20, -148, 5, 80))):
        cs = fill([polar((x, y), a + 120 * j, w * (1, .7, 1.2)[j]) for j in range(3)], 4)
        c.lay({q: (LIGHT_, 3 + (q[0] > x)) for q in cs}, 9)
    for x in (-3, 4):  # and it looks back
        glint(c, (x, -116), 2)
    # threads across the empty place
    for y0, y1 in ((-84, -78), (-60, -66), (-30, -24)):
        row = [x for x in range(-30, 31) if (x, y0) in gone]
        lines(c, [(row[0], y0), (row[-1], y1)], step=2, ramp=LIGHT_)
    return c


# --- the one of parts -------------------------------------------------------------------------------------------------

def hand(c, p, deg, k=1.0, flip=1, bend=0.0, eye=True, seed=0):
    """A hand with nobody on it, its wrist at p, its fingers along `deg`; `bend` curls them to its thumb's side."""
    X = lambda u, v: turn((flip * u * k, v * k), deg + 90, 1, p)
    for i, (y, w) in enumerate(((13, 3), (21, 2), (27, 1.2))):  # where an arm would be
        pane(c, [X(-w, y - 2), X(0, y - 5), X(w, y - 2), X(0, y + 3)], 2, i, glare=False)
    pane(c, [X(4, -6), X(13, -13), X(17, -21), X(14, -22), X(9, -16), X(3, -14)], 2, seed)
    for i, (u, l, a) in enumerate(((-7, 16, -20), (-2.6, 22, -7), (2.2, 23, 4), (6.8, 18, 16))):
        a0, a1 = a - 90 + bend * .4, a - 90 + bend
        r = (u, -16)
        m = polar(r, a0, l * .55)
        t = polar(m, a1, l * .62)
        n0, n1 = polar((0, 0), a0 + 90, 2.5), polar((0, 0), (a0 + a1) / 2 + 90, 2.5)
        pane(c, [X(r[0] - n0[0], r[1] - n0[1]), X(m[0] - n1[0], m[1] - n1[1]), X(*t), X(m[0] + n1[0], m[1] + n1[1]), X(r[0] + n0[0], r[1] + n0[1])], 2, seed + i, glare=False, bright=4)
        c.dots(LIGHT_, 4, X(*m)); c.dots(LINE, 5, X(*t))
    pane(c, [X(-4, 7), X(-9.4, -8), X(-9.6, -17), X(9.4, -17), X(9, -7), X(4, 7)], 1, seed)
    if eye:
        a, b = X(-5, -6), X(5, -6)
        q = X(0, -6)
        c.area([X(-6, -6), X(0, -10.4), X(6, -6), X(0, -1.6)], lambda x, y: (LIGHT_, 5 if math.dist((x, y), q) < 1.6 * k else 3), 0)


def watcher(dead=(), open_=False):
    """A great eye that four hands hold shut. Take the hands away and it sees you."""
    c = World()
    p = (0, -70)
    c.ring(p, 66, 17, 2.4, LINE, 3, 14, "back")
    c.ring(p, 52, 52, 1.5, LINE, 2)
    for i in range(24):
        c.stroke(O, [polar(p, 15 * i, 49), polar(p, 15 * i, 55 if i % 6 == 0 else 51)], LINE, 4 if i % 6 == 0 else 2)
    R = 35
    if open_:
        for i in range(32):
            a = 11.25 * i
            c.stroke(O, [polar(p, a, R + 3), polar(p, a, R + (14, 6, 9, 6)[i % 4])], LIGHT_, (5, 3)[i % 2])
        def ball(u, v, z, s):
            lid = .86 * (1 - (u * u) ** .8)
            if abs(v) > lid:
                return GLASS, 1 + (u - v > .8)
            if abs(v) > lid - .07:
                return LINE, 5
            q = math.hypot(u, v)
            if abs(u) + abs(v) * .45 < .13:
                return GLASS, 0
            if q < .24:
                return LIGHT_, 5
            a = math.degrees(math.atan2(v, u))
            if q < .62:
                return LIGHT_, (4 if (a + 360) % 20 < 9 else 3) - (q > .54)
            return LINE, 5 - (q > .8) - (u < -.5)
        c.orb(p, R, GLASS, shade=ball)
    else:
        def shut(u, v, z, s):
            k = v - .30 * (1 - u * u)
            if abs(k) < .035:
                return LINE, 5
            if u * u + v * v > .93:
                return LINE, 4 if u - v > 0 else 2
            return GLASS, 1 + (1.2 if (u * .8 - v) % .62 < .13 else 0) + (.8 if u - v > 1.0 else 0)
        c.orb(p, R, GLASS, shade=shut)
        for i in range(9):
            u = -.8 + .2 * i
            x, y = p[0] + u * R, p[1] + R * .3 * (1 - u * u)
            c.stroke(O, [(x, y + 1), (x + u * 5, y + 8 + 3 * (1 - abs(u)))], LINE, 4)
        c.seam(O, [(p[0] + R * u, p[1] + R * .3 * (1 - u * u) + 1) for u in (-.7, -.35, 0, .35, .7)], LIGHT_, 5, 3)
    for i, (at, deg, f, b) in enumerate((((-58, -108), 42, -1, 8), ((58, -108), 138, 1, 8), ((-57, -31), -40, 1, 8), ((57, -31), 220, -1, 8))):
        if i in dead:
            if not open_:
                q = polar(at, deg, 14)
                for j in range(4):
                    x, y = polar(q, 95 * j + 20, 5 + 3 * j)
                    pane(c, [(x, y - 3), (x + 2, y), (x, y + 2), (x - 2, y)], 2, j, glare=False)
            continue
        hand(c, at, deg, 1.25, f, b, seed=i)
    c.ring(p, 66, 17, 2.4, LINE, 4, 14, "front", 60)
    for a in (20, 75, 130, 170):
        q = turn(polar((0, 0), a, 66, 17 / 66), 14, 1, p)
        c.orb(q, 3, LIGHT_, 4)
    return c


def one_hand():
    c = World(); hand(c, (0, -20), -90, 1.12); return c


# --- the three forms --------------------------------------------------------------------------------------------------

def cube(form):
    """Three forms: a cube; the cube opened like a flower; the flower a star."""
    c = World()
    if form == 1:
        p, r = (0, -62), 46
        V = [polar(p, -90 + 60 * i, r) for i in range(6)]
        c.ring((0, -8), 30, 6, 1.6, LIGHT_, 4)
        for i, (a, b, base) in enumerate(((5, 0, 3), (1, 2, 2), (3, 4, 1))):
            m = V[(a + 1) % 6] if i else V[0]
            q = {0: [V[5], V[0], V[1], p], 1: [V[1], V[2], V[3], p], 2: [V[3], V[4], V[5], p]}[i]
            pane(c, q, base, i * 2)
            F = lambda u, v, q=q: (q[0][0] + (q[1][0] - q[0][0]) * u + (q[3][0] - q[0][0]) * v, q[0][1] + (q[1][1] - q[0][1]) * u + (q[3][1] - q[0][1]) * v)
            for k in (.16, .3):  # squares in squares
                lines(c, [F(k, k), F(1 - k, k), F(1 - k, 1 - k), F(k, 1 - k), F(k, k)], step=2 if k < .2 else 3)
            lines(c, [F(0.16, .16), F(.3, .3)], [F(.84, .16), F(.7, .3)], [F(.16, .84), F(.3, .7)], [F(.84, .84), F(.7, .7)], step=2)
            cs = fill([F(.36, .36), F(.64, .36), F(.64, .64), F(.36, .64)], 4)
            mid = F(.5, .5)
            c.lay({z: (LIGHT_, 5 if math.dist(z, mid) < 3.4 else 4 if math.dist(z, mid) < 6 else 2) for z in cs}, 0)
        for a, b in ((p, V[1]), (p, V[3]), (p, V[5])):
            lines(c, [a, b], step=5)
        glint(c, p, 5)
        for i, (x, y) in enumerate(((-56, -100), (58, -92), (-60, -34), (54, -26))):  # chips of it, circling
            for k, d in ((0, 3), (1, 2), (2, 1)):
                W = [polar((x, y), -90 + 60 * j, 6) for j in range(6)]
                pane(c, [[W[5], W[0], W[1], (x, y)], [W[1], W[2], W[3], (x, y)], [W[3], W[4], W[5], (x, y)]][k], d, k, glare=False)
        return c
    if form == 2:
        p = (0, -78)
        c.ring((0, -4), 34, 6, 1.6, LIGHT_, 4)
        for n, l, w, off, base in ((8, 62, 17, 22.5, 1), (8, 44, 15, 0, 2), (6, 25, 11, 0, 3)):
            for i in range(n):
                a = 360 / n * i + off
                q = [polar(p, a, 6), polar(p, a - w, l * .62), polar(p, a, l), polar(p, a + w, l * .62)]
                pane(c, q, base, i)
                lines(c, [polar(p, a, 8), polar(p, a, l - 2)], step=3 if base < 3 else 4, ramp=LINE if base != 2 else LIGHT_)
                if base == 1:
                    c.dots(LIGHT_, 4, polar(p, a, l + 5)); c.dots(LIGHT_, 5, polar(p, a, l + 6))
        c.orb(p, 9, LIGHT_, shade=lambda u, v, z, s: (LIGHT_, 5.8 - 2.6 * math.hypot(u, v)))
        c.ring(p, 13, 13, 1.5, LINE, 5)
        return c
    p = (0, -80)
    for i in range(4):  # lines through everything
        a = 45 * i + 22.5
        c.stroke(O, [polar(p, a, 66), polar(p, a + 180, 66)], LINE, 1 + i % 2)
    c.ring(p, 70, 20, 2, LINE, 3, -22, "back"); c.ring(p, 62, 17, 2, LINE, 3, 38, "back")
    for a, l, w in [(45 * i + 22.5, 34, 13) for i in range(8)] + [(45 * i, (80, 52)[i % 2], 9) for i in range(8)]:
        t, b = polar(p, a, l), 17
        L_, R_ = polar(p, a - w * 1.5, b), polar(p, a + w * 1.5, b)
        for q, light in (([p, L_, t], 0), ([p, t, R_], 1)):
            cs = fill(q, 4)
            up = math.cos(math.radians(a + (90 if light else -90) + 50)) > 0
            c.lay({z: (LIGHT_ if up else GLASS, (5 if math.dist(z, p) < l * .45 else 4) if up else 3 - (math.dist(z, p) > 24)) for z in cs}, 9 if not light else 0)
        c.stroke(O, [p, t], LINE, 5)
    c.orb(p, 12, LIGHT_, shade=lambda u, v, z, s: (LIGHT_, 6 - 1.4 * math.hypot(u, v)))
    c.area([(p[0], p[1] - 7), (p[0] + 3, p[1]), (p[0], p[1] + 7), (p[0] - 3, p[1])], lambda x, y: (GLASS, 0), 0)
    c.ring(p, 70, 20, 2, LINE, 4, -22, "front", 60); c.ring(p, 62, 17, 2, LINE, 4, 38, "front", 60)
    for t, r_, k in ((-22, 70, 20 / 70), (38, 62, 17 / 62)):
        for a in (30, 150, 215, 325):
            q = turn(polar((0, 0), a, r_, k), t, 1, p)
            pane(c, [(q[0], q[1] - 4), (q[0] + 4, q[1]), (q[0], q[1] + 4), (q[0] - 4, q[1])], 2, 1, glare=False)
    return c


# --- the small ones ---------------------------------------------------------------------------------------------------

def beckon():
    """Curses: a hand that has a thread on each finger, and somebody on the other end."""
    c = World()
    c.ring((-3, -13), 15, 4, 1.4, LIGHT_, 4, 0, "back")
    hand(c, (-4, -22), -72, .92, 1, 38, seed=2)
    c.ring((-3, -13), 15, 4, 1.4, LIGHT_, 4, 0, "front")
    for i, (x, y) in enumerate(((13, -50), (18, -45), (20, -39))):
        P = smooth([(x, y), (x + 9, y + 9 + 2 * i), (x + 20, y + 5 + 3 * i)], 6, False)
        for j, q in enumerate(P):
            c.dots(LIGHT_, 5 - j // 5, q)
    return c


def fold():
    """Flies: one sheet, folded into something with wings."""
    c = World()
    pane(c, [(24, -36), (-20, -66), (-34, -60), (-8, -38)], 1, 1); pane(c, [(-20, -66), (-34, -60), (-18, -49)], 3, 2, glare=False)
    pane(c, [(24, -36), (-8, -40), (-30, -42), (-14, -34)], 3, 3, glare=False)
    pane(c, [(24, -36), (-12, -34), (-30, -12), (-15, -16)], 2, 4); pane(c, [(-30, -12), (-15, -16), (-19, -25)], 3, 2, glare=False)
    lines(c, [(22, -36), (-28, -42)], step=5, ramp=LIGHT_); glint(c, (4, -37), 3)
    for i in range(3):
        lines(c, [(-36 - 4 * i, -44 + 6 * i), (-44 - 5 * i, -45 + 6 * i)], step=3 - (i > 1), ramp=LIGHT_)
    return c


def shutter():
    """Stops what comes from the front: panes in a row that turn to face it, a small black sun behind them."""
    c = World()
    p = (-10, -26)
    c.ring(p, 17, 5, 1.6, LINE, 3, 24, "back")
    c.orb(p, 10, GLASS, shade=lambda u, v, z, s: (LINE, 5 if u - v > 0 else 3) if u * u + v * v > .78 else (GLASS, 1 + (u - v > .5)))
    c.area([(p[0] - 2, p[1]), (p[0] + 3, p[1] - 4), (p[0] + 8, p[1]), (p[0] + 3, p[1] + 4)], lambda x, y: (LIGHT_, 5 if abs(x - p[0] - 3) < 2 else 3), 0)
    c.ring(p, 17, 5, 1.6, LINE, 5, 24, "front")
    for i, (x, y0, y1) in enumerate(((11, -47, -3), (18, -53, 1), (25, -44, -6))):
        pane(c, [(x, y0 + 4), (x + 5, y0), (x + 5, y1 - 4), (x, y1)], 2, i)
        lines(c, [(x + 3, y0 + 8), (x + 3, y1 - 8)], step=4, ramp=LIGHT_)
    for y in (-40, -24, -9):
        lines(c, [(2, y / 2 - 13), (11, y)], step=2, ramp=LIGHT_)
    return c


def needle(broken=False):
    """Shields: a needle that touches nothing, and three squares that turn round it."""
    c = World()
    if broken:
        pane(c, [(-26, 0), (-22, -7), (4, -5), (6, 0)], 2, 1); pane(c, [(10, 0), (13, -10), (22, -20), (19, 0)], 2, 2)
        pane(c, [(-10, -9), (-4, -13), (-3, -8)], 3, 1, glare=False); c.dots(LIGHT_, 2, (8, -2), (7, -4)); return c
    c.ring((0, -3), 19, 5, 3, GLASS, 3); c.ring((0, -4), 19, 5, 1.5, LINE, 4)
    def square(y, r, deg, half):
        q = [polar((0, y), deg + 90 * j, r, .32) for j in range(5)]
        for a, b in zip(q, q[1:]):
            if ((a[1] + b[1]) / 2 > y) == half:
                pane(c, [a, b, (b[0], b[1] + 4), (a[0], a[1] + 4)], 3, 0, glare=False)
    for y, r, d in ((-24, 20, 20), (-42, 24, 55), (-58, 17, 5)):
        square(y, r, d, False)
    pane(c, [(0, -86), (5, -46), (0, -10)], 3, 1); pane(c, [(0, -86), (0, -10), (-5, -46)], 1, 2)
    lines(c, [(0, -80), (0, -14)], step=5, ramp=LIGHT_); glint(c, (0, -46), 4)
    for y, r, d in ((-24, 20, 20), (-42, 24, 55), (-58, 17, 5)):
        square(y, r, d, True)
    return c


ROWS = [
    [("Our Guard", "guard"), ("A pair: the Shape", shape), ("and the Hole it left", hole), ("Our Titan", "titan")],
    [("Our Guard", "guard"), ("The Watcher: four hands hold it shut", watcher), ("two hands broken", lambda: watcher((0, 3))), ("open", lambda: watcher((0, 1, 2, 3), True))],
    [("Our Guard", "guard"), ("The Cube", lambda: cube(1)), ("it opens", lambda: cube(2)), ("it shines", lambda: cube(3))],
    [("Our Guard", "guard"), ("Beckon: curses", beckon), ("Fold: flies", fold), ("Shutter: stops shots", shutter), ("Needle: shields", needle), ("broken", lambda: needle(True)), ("Our Titan", "titan")],
]
