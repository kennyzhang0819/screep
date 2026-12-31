"""What the dragons of the inferno are made of: ash-grey scale, cooled crust with heat in its seams, pale horn, teal membrane.
On top of the Dragon's brushes (beast_dragon_forms.py), here with one written unit to the pixel."""
import importlib.util, math, os
import core
from core import Fig, INK, rnd
from kit import spline

_spec = importlib.util.spec_from_file_location("dragon_forms_1", os.path.join(os.path.dirname(os.path.abspath(__file__)), "beast_dragon_forms.py"))
F = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(F)
F.K = 1.0
from_forms = ("turned", "place", "at", "add", "mix", "polar", "heading", "bow", "bez", "lay", "sweep", "fill", "slab", "shard", "horn", "shingle", "scratch")
globals().update({n: getattr(F, n) for n in from_forms})

notes = None  # dragon_rig.py's, while it writes a still down
_lay = F.lay


def lay(f, cells, line="soft"):
    if hasattr(f, "notes"):
        f.notes.laid.update(cells)
    _lay(f, cells, line)


F.lay = lay


class Canvas(Fig):
    def paint(self, cells, rim=True):
        if hasattr(self, "notes"):
            self.notes.laid.update(cells)
        super().paint(cells, rim)


def canvas():
    """What a whole dragon is drawn on."""
    f = Canvas()
    if notes:
        f.notes = notes(f)
    return f


def cut(f, name):
    """What is drawn from here on is this part of him."""
    if name and hasattr(f, "notes"):
        f.notes.cut(name)


core.RAMPS.update({
    "wyrm_ob":    ["#0c0c14", "#222431", "#3b3f4e", "#5e6576", "#8f98a9", "#d2dae0"],
    "wyrm_ash":   ["#1b1820", "#443f49", "#716b70", "#a39c99", "#cec7bb", "#f3eee0"],
    "wyrm_smoke": ["#13161c", "#2e353e", "#55606a", "#84919a", "#b7c3c4", "#eef4ea"],
    "wyrm_web":   ["#07171f", "#0e323e", "#165560", "#248288", "#4cb5ae", "#a8e8d6"],
    "wyrm_belly": ["#231b22", "#4d4146", "#806f6b", "#b09d8e", "#d8c9b2", "#f7eed9"],
    "wyrm_horn":  ["#2a1f28", "#6d5852", "#aa927a", "#dac8a5", "#f4e9ce", "#fffdf4"],
    "wyrm_crust": ["#0f0b10", "#251d24", "#40343a", "#625254", "#8a7670", "#bda898"],
    "wyrm_heat":  ["#3a0a10", "#8c1e10", "#dd4a10", "#ff8f22", "#ffd65c", "#fffbe2"],
})
OB, ASH, SMOKE, WEB, BELLY, HORN, CRUST, HEAT = ("wyrm_" + n for n in ("ob", "ash", "smoke", "web", "belly", "horn", "crust", "heat"))


class drawn_at:
    """Inside it a figure is drawn at `k` times the size it is written at: forms shrink; scales, lines and eyes keep their pixels."""

    def __init__(self, k):
        self.k = k

    def __enter__(self):
        self.was, F.K = F.K, self.k

    def __exit__(self, *_):
        F.K = self.was


def px(v):
    """Written places and widths in pixels, however they are nested."""
    return tuple(px(i) for i in v) if isinstance(v, (tuple, list)) else v * F.K


def area(pts, n=5):
    """The pixels inside a smooth outline."""
    return fill(spline(px(pts) + px(pts[:1]), n))


def lit(ramp, base=2.6, k=2.0):
    return lambda p: (ramp, base + k * p.b)


def on(f, x, y):
    c = f._px.get((x, y))
    return isinstance(c, tuple) and c[1] > 0


def crust(f, cells, light, size=9, seed=0, hot=.45, ramp=CRUST, line="hard", squash=.7, glow=4):
    """Broken plates over `cells`: each a stone of its own with a lit upper edge; `hot` is the share of the seams with heat."""
    xs, ys = [x for x, _ in cells], [y for _, y in cells]
    h = size * squash
    P = []
    for j in range(int(min(ys) // h) - 1, int(max(ys) // h) + 2):
        for i in range(int(min(xs) // size) - 1, int(max(xs) // size) + 2):
            P.append(((i + .5 * (j % 2) + .15 + .7 * rnd(i + 50, j + 50, seed)) * size, (j + .15 + .7 * rnd(i + 50, j + 50, seed + 1)) * h, rnd(i + 50, j + 50, seed + 2)))
    own = {}
    for x, y in cells:
        d = sorted((math.hypot(x - a, (y - b) / squash), n) for n, (a, b, _) in enumerate(P))[:2]
        own[x, y] = (d[0][1], d[1][1], d[1][0] - d[0][0])
    seam = {q for q, (a, b, gap) in own.items() if any(own.get(n, (a,))[0] > a for n in ((q[0] + 1, q[1]), (q[0], q[1] + 1), (q[0] - 1, q[1]), (q[0], q[1] - 1)))}
    out = {}
    for (x, y), (a, b, gap) in own.items():
        if (x, y) in seam:
            burn = rnd(min(a, b), max(a, b), seed + 3) < hot
            out[x, y] = (HEAT, max(1, min(5, round(glow - 1 + 1.6 * (rnd(x // 2, y // 2, seed) - .3))))) if burn else (ramp, 0)
            continue
        same = lambda i, j: own.get((x + i, y + j), (None,))[0] == a and (x + i, y + j) not in seam
        s = light(x / F.K, y / F.K) + (P[a][2] - .5) * 1.1
        s += 1.1 if not same(0, -1) else -.9 if not same(0, 1) else .4 if not same(1, 0) else -.5 if not same(-1, 0) else 0
        if rnd(x // 2, y, seed + 5) < .08:
            s -= 1
        out[x, y] = (ramp, max(1, min(5, round(s))))
    lay(f, out, line)


def scales(f, cells, ramp, seed=0, w=4, h=3, by=1):
    """Small overlapping scales pressed into what is there: a lit upper edge, a dark one below, some missing."""
    for x, y in cells:
        if not on(f, x, y) or f._px[x, y][0] != ramp:
            continue
        j = y // h
        u, v = (x + (w // 2 if j % 2 else 0)) % w, y % h
        i = (x + (w // 2 if j % 2 else 0)) // w
        if rnd(i + 99, j + 99, seed) < .18:
            continue
        s = f._px[x, y][1]
        d = -by if v == h - 1 and u != w // 2 or u == 0 and v == h - 2 else by if v == 0 and u in (w // 2, w // 2 + 1) else 0
        dict.__setitem__(f._px, (x, y), (ramp, max(1, min(5, s + d))))


def web(f, wrist, tips, rear, root, back=(), w=1.7, tears=(), name="", **kw):
    """A wing's membrane, see _web; here its places become pixels."""
    k = F.K
    a = px(wrist), [(px(t), b) for t, b in tips], px(rear), px(root)
    with drawn_at(1.0):
        _web(f, *a, back=[(x * k, y * k) for x, y in back], w=max(1.0, w * k), tears=[(n, u, d * k, v * k) for n, u, d, v in tears], name=name, **kw)


def _web(f, wrist, tips, rear, root, ramp=WEB, bone=HORN, skin=OB, dim=0, tears=(), pull=.22, seed=0, w=1.7, back=(), name=""):
    """A wing's membrane: panels between fingers that fan out from the wrist, the last one running down to the flank."""
    fingers = [bez(wrist, bow(wrist, t, b), t, 30) for t, b in tips]
    cut(f, name and name + ".web")
    for i, a in enumerate(fingers):
        end = fingers[i + 1] if i + 1 < len(fingers) else [mix(root, rear, k / 30) for k in range(31)]
        m = mix(mix(a[-1], end[-1], .5), wrist, pull)
        rim = bez(a[-1], m, end[-1], 20)
        poly = a + rim[1:-1] + end[::-1] + (list(back) if i + 1 == len(fingers) else [])
        area = fill(poly)
        for (n, at_, deep, wide) in tears:
            if n == i:
                p = rim[int(at_ * 20)]
                D = math.dist(p, wrist)
                o, side = mix(p, wrist, -3 / D), (-(p[1] - wrist[1]) / D, (p[0] - wrist[0]) / D)
                area -= fill([add(o, side, wide), mix(p, wrist, deep / D), add(o, side, -wide)])
        size, folds, cells = math.dist(a[-1], wrist), 3 if i + 1 < len(fingers) else 4, {}
        for x, y in area:
            da = min(math.hypot(x - q[0], y - q[1]) for q in a)
            de = min(math.hypot(x - q[0], y - q[1]) for q in end)
            dr = min(math.hypot(x - q[0], y - q[1]) for q in rim)
            k, u = da / (da + de + .01), math.hypot(x - wrist[0], y - wrist[1]) / size
            t = k * folds % 1
            tongue = rnd(int(k * folds * 2), i, seed) * .3
            s = 3.1 - 1.6 * k + (.9 if t < .4 else -.4 if t > .75 else 0) + (.8 if u > .62 + tongue else 0) - (.9 if u < .26 + tongue * .5 else 0)
            if t < 1.2 / max(1.4, (da + de) / folds) and da > 1.5 and de > 1.5:
                s = min(s, 3) - 1.3
            if rnd(x // 3, y // 2, seed + i) < .07:
                s -= 1
            s = max(1, min(4 - dim, round(s - dim)))
            if dr < 1.3 and not dim and any(q not in area for q in ((x - 1, y), (x + 1, y), (x, y + 1), (x, y - 1))):
                s = min(5, s + 1)
            cells[x, y] = (ramp, s)
        lay(f, cells, None)
    for i, a in list(enumerate(fingers))[::-1]:
        cut(f, name and "%s.f%d" % (name, i))
        sweep(f, a[::6], lambda u: (w + .5 if abs(u - .4) < .035 else w) * (1 - .75 * u) + .3, lambda p: (skin if p.u < .42 else bone, 2.7 + 1.7 * p.b + (.6 if p.u > .42 else 0) - dim), "hard")
        horn(f, a[-2], heading(a[-4], a[-1]), 4, 2.2, bone, 3.6 - dim, 0)


def claw_foot(f, toe, w, ramp, L=6, dim=0, n=3):
    """A foot flat on the ground in profile: toes that lie one before another, each a knuckle and a claw. `toe`: heel on the ground."""
    x, y = toe
    r = w * .46
    for i in range(n - 1, -1, -1):
        X, Y = x + i * w * .72, y - i * .7
        horn(f, (X + w * .95, Y - r * 1.1), 30, L + w * .25, w * .55, HORN, 3.6 - dim, .35)
        sweep(f, [(X - w * .3, Y - w * .95), (X + w * .35, Y - w * .8), (X + w * .85, Y - r)], (r * .9, r * 1.1, r * .8), lambda p: (ramp, 2.7 - dim + 2 * p.b + (.6 if .4 < p.u < .7 else -.5 if p.u > .85 else 0)), "hard")


def leg(f, hip, knee, hock, toe, r, ramp, dim=0, seed=0, foot=6.5, plate=0, **kw):
    a = px((hip, knee, hock, toe, r))
    foot, plate = foot * F.K, plate * F.K
    with drawn_at(1.0):
        _leg(f, *a, ramp, dim, seed, foot, plate, **kw)


def _leg(f, hip, knee, hock, toe, r, ramp, dim=0, seed=0, foot=6.5, plate=0, toes=3, still=False, name=""):
    """`plate`: how much of the thigh is under crust."""
    g = Fig()
    shin = [knee, hock, add(toe, (0, -foot * .95))]
    sweep(g, shin, (r[1] * .95, r[2], r[2]), lit(ramp, 2.4 - dim))
    shingle(g, shin, (r[1], r[2], r[2]), 6, 5.5, ramp, -.8, .8, u0=.05, u1=.9, base=2.5 - dim, k=1.5, over=0, seed=seed)
    bare = dict(g._px)
    sole = Fig()
    claw_foot(sole, add(toe, (-foot * .1, 0)), foot * .9, ramp, 6 if foot > 5.5 else 4, dim, toes)
    sole = set(sole._px)
    claw_foot(g, add(toe, (-foot * .1, 0)), foot * .9, ramp, 6 if foot > 5.5 else 4, dim, toes)
    t = Fig()
    sweep(t, [hip, bow(hip, knee, .06), knee], (r[0], r[0] * .94, r[1]), lambda p: (ramp, 2.7 - dim + 1.9 * p.b - .9 * p.u))
    shingle(t, [polar(hip, heading(knee, hip), r[0] * .95), hip, knee], (r[0] * .7, r[0], r[1]), (10, 9, 7), (9, 8, 6), ramp, -.95, .95, base=2.5 - dim, k=1.7, over=0, seed=seed + 3)
    if still:
        for fig, pts, wide, L, W in ((g, shin, (r[1], r[2], r[2]), min(9, 2 + r[1]), min(8, 1.4 + r[1])), (t, [polar(hip, heading(knee, hip), r[0] * .95), hip, knee], (r[0] * .7, r[0], r[1]), min(13, 1.4 + r[0] * .72), min(11, 1 + r[0] * .62))):
            feet = {q: c for q, c in fig._px.items() if fig is g and q[1] > toe[1] - foot * 1.15}
            calm(fig, pts, wide, L, W, ramp, 2.5 - dim, seed)
            dict.update(fig._px, feet)
    for (x, y), (R, c) in list(t._px.items()):  # it darkens toward the ground
        if c > 1 and rnd(x // 2, y // 2, 3) < (y - hip[1]) / 34:
            dict.__setitem__(t._px, (x, y), (R, c - 1))
    if plate:
        cells = {q for q in t._px if (q[1] - hip[1]) * .9 - (q[0] - hip[0]) * .55 + 2.2 * math.sin(q[0] * .8) < plate}
        crust(t, cells, lambda x, y: 3.7 - .055 * (y - hip[1] + r[0]) + .03 * (x - hip[0]), 9, seed, .5)
    if name and hasattr(f, "notes"):
        for n, cells in ((".shin", {q: bare.get(q, c) if q in sole else c for q, c in g._px.items() if q not in sole or q in bare}), (".foot", {q: c for q, c in g._px.items() if q in sole}), (".thigh", dict(t._px))):
            cut(f, name + n)
            lay(f, cells, None if n == ".foot" else "hard")
            if n == ".foot":
                rim = {}
                for (x, y), c in g._px.items():  # the same line as when the whole leg is laid down at once
                    for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                        rim.setdefault(q, c[0])
                for x, y in cells:
                    for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                        if q in f._px and q not in g._px:
                            dict.__setitem__(f._px, q, (rim[q], 0))
        return
    lay(g, dict(t._px), "hard")
    lay(f, dict(g._px), "hard")


def hide(f, pts, w, L, W, ramp, v0, v1, **kw):
    """Scutes over a trunk, begun a little behind it so that its rump is not bare."""
    d = heading(pts[1], pts[0])
    shingle(f, [polar(pts[0], d, w[0] * .9)] + pts, (w[0] * .8,) + tuple(w), L, W, ramp, v0, v1, over=0, **kw)


def calm(f, pts, w, L, W, ramp, base=2.6, seed=0, top=1.0, v0=-.9, v1=.9, rest=.25):
    """Large scales in three quiet tones: only those along the upper edge catch the light."""
    ln = spline(pts, 24)
    shingle(f, pts, w, L, W, ramp, v0, v1, base=base, k=.9 if F.widths(W)(0) > 7 and F.K == 1 else 1.4, over=0, seed=seed)
    body = {q for q, c in f._px.items() if isinstance(c, tuple) and c[0] == ramp and c[1]}
    for x, y in body:
        up = next((i for i in range(1, 5) if (x, y - i) not in f._px), 9)
        s = f._px[x, y][1]
        s = min(5, s + 1) if up < 4 and top else min(s, 3)
        dict.__setitem__(f._px, (x, y), (ramp, max(1, s)))


def mark(f, polys, was, now, by=0):
    """Stripes in the hide: the scales stay, their colour changes."""
    for pts in polys:
        for q in fill(spline(pts + pts[:1], 5)):
            c = f._px.get(q)
            if isinstance(c, tuple) and c[0] == was:
                dict.__setitem__(f._px, q, (now, max(0, min(5, c[1] + by)) if c[1] else 0))


def stripe(a, b, w, bend=.15):
    """A stripe that runs out to a point, from `a` to `b`."""
    d = heading(a, b)
    m = bow(a, b, bend)
    return [polar(a, d - 90, w / 2), polar(m, d - 90, w * .4), b, polar(m, d + 90, w * .4), polar(a, d + 90, w / 2)]


def ringed(f, pts, w, tone=2.4, every=5):
    """A ringed horn along a curve."""
    sweep(f, pts, w, lambda p: (HORN, tone + 2 * p.b + 1.1 * p.u - (1.1 if p.u < .7 and p.s % every < 1 else 0)), "hard")


def skull(f, x, y, deg, k, hide, horns=(), spikes=((-9, 1, 168, 13, 7),), jaw=0, teeth=((29, 6),), mask=ASH, nose=6, name=""):
    """The head they all have, its joint at (x, y): a mask of pale bone over the brow and the nose, a hot eye deep under it, hide
    behind the jaw. `horns`: (points, half widths, tone), the first ones behind the head; written at size 1 like the rest."""
    P = lambda *pts: [(a * k, b * k) for a, b in pts]
    with turned(deg, (0, 0), (x, y)):
        cut(f, name and name + ".far")
        for pts, w, tone, far in horns:
            if far:
                ringed(f, P(*pts), [v * k for v in w], tone, 4)
        J = lambda *pts: [(a - .1 * jaw * (b > 4), b + jaw * max(0, a + 7) / 30) for a, b in P(*pts)]
        cut(f, name and name + ".mouth")
        if jaw:
            slab(f, P((2, 3), (30, 3), (26, 6)) + J((26, 6), (2, 6)), HEAT, 0, None, False)
            for q in fill([place(p) for p in P((2, 3), (30, 3), (26, 6)) + J((26, 6), (2, 6))]):
                u = (q[0] / F.K - x) / (30 * k)
                f.dot(HEAT, 4 if u < .42 else 3 if u < .58 else 2 if u < .72 else 1, q)
        cut(f, name and name + ".jaw")
        slab(f, J((-6, 3), (6, 5), (18, 6), (27, 5), (29, 7), (25, 11), (13, 13), (1, 13), (-7, 9)), hide, 2.3, "hard")
        slab(f, J((3, 9), (14, 8.4), (26, 7), (24, 11), (13, 13), (2, 13)), BELLY, 3.3, "one")
        cut(f, name and name + ".skull")
        slab(f, P((-12, 6), (-12, -4), (-4, -9), (6, -6), (10, 2), (5, 11), (-4, 13)), hide, 2.8, "hard")
        for a, b, L, t in ((-2, 9, 8, 3), (2, 6, 7, 3.4), (-6, 5, 9, 2.6), (-2, 2, 8, 3.6)):
            shard(f, ((a + 3) * k, b * k), 165, L * k, 6 * k, hide, t, .1, "soft")
        slab(f, P((-9, -5), (-3, -12), (6, -13), (13, -9), (22, -8), (30, -6), (35, -1), (33, 6), (26, 5), (16, 6), (8, 7), (3, 2), (-5, 1)), mask, 3, "hard")
        slab(f, P((12, -9), (22, -8), (30, -6), (33, -2), (24, -3), (14, -3)), mask, 4.2, "one", dark=1)
        slab(f, P((8, 3), (15, 1), (25, 1), (33, 2), (33, 6), (26, 5), (16, 6), (8, 7)), mask, 2.4, "one")
        for a, b in (((16, -8), (14, -3)), ((21, -7), (19, -2)), ((12, 4), (13, 1)), ((21, 5), (21, 2))):
            scratch(f, *P(a, b), mask, 1)
        n = at(P((31, -2))[0])
        f.dot(mask, 0, n, (n[0] - 1, n[1]))
        for a, L in teeth:
            shard(f, P((a, 5))[0], 88, L * k, 3.4 * k, HORN, 4, 0, "hard")
        if nose:
            shard(f, P((29, -6))[0], -62, nose * k, 4.5 * k, HORN, 3.4, .1, "hard")
        for pts, w, tone, far in horns:
            if not far:
                ringed(f, P(*pts), [v * k for v in w], tone)
        for a, b, d, L, w in spikes:
            shard(f, P((a, b))[0], d, L * k, w * k, HORN, 3, .3, "hard")
        q = at(P((7, -3))[0])
        slab(f, P((-3, -10), (6, -10), (14, -5), (13, -3), (5, -6), (-2, -6)), mask, 4, "one")
        big = k * F.K > .75
        f.ink(INK, *[(q[0] + i, q[1] + j) for j, r in ((-1, (-3, 3 + big)), (0, (-3, 4 + big)), (1, (-2, 3 + big))) for i in range(*r)])
        for i, j, s in ((-2, 0, 2), (-1, 0, 3), (0, 0, 4), (1, 0, 5)) + (((2, 0, 4), (-1, 1, 2), (0, 1, 3), (1, 1, 4)) if big else ()):
            f.dot(HEAT, s, (q[0] + i, q[1] + j))


def lay_parts(f, pieces, line="hard"):
    """Pieces drawn on one another in one go, each laid down as a part of its own. `line`: as for lay()."""
    g, own, first = Fig(), [], {}
    for name, draw in pieces:
        alone = Fig()
        draw(alone)
        draw(g)
        own.append((name, set(alone._px)))
        first[name] = dict(g._px)
    for i, (name, cells) in enumerate(own):
        over = set().union(*[c for _, c in own[i + 1:]]) if own[i + 1:] else set()
        cut(f, name)
        lay(f, {q: first[name][q] if q in over else g._px[q] for q in cells}, line)
        for q in set().union(*[c for _, c in own[:i]]) - cells if i else ():  # their seam is in them already
            dict.__setitem__(f._px, q, g._px[q])


def finish(f, pad=3):
    """The figure as a picture cut to its own size."""
    xs, ys = [q[0] for q in f._px], [q[1] for q in f._px]
    f.shift(pad - min(xs), pad - min(ys))
    n = max(max(xs) - min(xs), max(ys) - min(ys)) + 2 * pad + 1
    im = f.render(n, 0)
    return im.crop(im.getbbox())
