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

core.RAMPS.update({
    "wyrm_ob":    ["#0c0c14", "#222431", "#3b3f4e", "#5e6576", "#8f98a9", "#d2dae0"],
    "wyrm_ash":   ["#1b1820", "#443f49", "#716b70", "#a39c99", "#cec7bb", "#f3eee0"],
    "wyrm_web":   ["#07171f", "#0e323e", "#165560", "#248288", "#4cb5ae", "#a8e8d6"],
    "wyrm_belly": ["#231b22", "#4d4146", "#806f6b", "#b09d8e", "#d8c9b2", "#f7eed9"],
    "wyrm_horn":  ["#2a1f28", "#6d5852", "#aa927a", "#dac8a5", "#f4e9ce", "#fffdf4"],
    "wyrm_crust": ["#0f0b10", "#251d24", "#40343a", "#625254", "#8a7670", "#bda898"],
    "wyrm_heat":  ["#3a0a10", "#8c1e10", "#dd4a10", "#ff8f22", "#ffd65c", "#fffbe2"],
})
OB, ASH, WEB, BELLY, HORN, CRUST, HEAT = ("wyrm_" + n for n in ("ob", "ash", "web", "belly", "horn", "crust", "heat"))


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
        s = light(x, y) + (P[a][2] - .5) * 1.1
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


def web(f, wrist, tips, rear, root, ramp=WEB, bone=HORN, skin=OB, dim=0, tears=(), pull=.22, seed=0, w=1.7, back=()):
    """A wing's membrane: panels between fingers that fan out from the wrist, the last one running down to the flank."""
    fingers = [bez(wrist, bow(wrist, t, b), t, 30) for t, b in tips]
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


def finish(f, pad=3):
    """The figure as a picture cut to its own size."""
    xs, ys = [q[0] for q in f._px], [q[1] for q in f._px]
    f.shift(pad - min(xs), pad - min(ys))
    n = max(max(xs) - min(xs), max(ys) - min(ys)) + 2 * pad + 1
    im = f.render(n, 0)
    return im.crop(im.getbbox())
