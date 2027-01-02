"""The dragons of the inferno in the game (docs/images/dragons.png): all they do, their fire, and their face for the HUD. Each is drawn once, by
dragon_whelp.py, dragon_drake.py, dragon_wyvern.py, dragon_nest.py, dragon_bull.py (Slag) and dragon_lean.py (Cinder); dragon_rig.py takes the
parts of the still and moves them. The first frame of `idle` is the still the owner approved, to the pixel.

python -I tools/pixel/rich/dragons.py out.png dragon_near[,...] [clip,clip] [2]     its clips, a row each, so many times their size
"""
import functools, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from concurrent.futures import ProcessPoolExecutor
from PIL import Image
import core
import dragon_brush as B
from dragon_brush import ASH, BELLY, CRUST, HEAT, HORN, OB, WEB
from dragon_rig import ONE, Bent, Leg, Part, Rigid, Wing, bend, compose, curve, end_of, fig, move, only_moves, put, rigid, step, then, turn, wave, written
import dragon_bull, dragon_drake, dragon_lean, dragon_nest, dragon_whelp, dragon_wyvern


@functools.lru_cache(None)
def parts(kind):
    ps = written({"dragon_whelp": dragon_whelp.draw, "dragon_drake": dragon_drake.drake, "dragon_horn": dragon_drake.horned, "dragon_wyvern": dragon_wyvern.draw,
                    "dragon_nest": dragon_nest.nest, "dragon_near": dragon_bull.draw, "dragon_far": dragon_lean.draw}[kind])
    i = next((i for i, p in enumerate(ps) if p.name == "fw.arm"), None)
    if kind in ELBOWS:  # the far arm was drawn in one go: it is cut at the elbow, and both halves keep the joint
        whole = compose(ps, {})
        (sx, sy), (ex, ey), (wx, wy) = ELBOWS[kind]
        p, near = ps[i], 4.2 * (.75 if kind == "dragon_wyvern" else 1)
        far = lambda q, a, b: math.dist(q, B.mix(a, b, max(0, min(1, ((q[0] - a[0]) * (b[0] - a[0]) + (q[1] - a[1]) * (b[1] - a[1])) / math.dist(a, b) ** 2))))
        upper = {q for q in p.own if far(q, (sx, sy), (ex, ey)) <= far(q, (ex, ey), (wx, wy))}
        joint = {q for q in p.own if math.dist(q, (ex, ey)) < near}
        fore = set(p.own) - upper | joint
        his = {q for q in p.marks if any((q[0] + a, q[1] + b) in fore for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
        ps[i:i + 1] = [Part("fw.arm", {q: p.own[q] for q in upper | joint}, {q: m for q, m in p.marks.items() if q not in his}), Part("fw.fore", {q: p.own[q] for q in fore}, {q: p.marks[q] for q in his})]
        ps[i].line = ps[i + 1].line = p.line
        assert compose(ps, {}) == whole, kind
    return ps


ELBOWS = {"dragon_near": ((80, 36), (76, 20), (90, 0)), "dragon_far": ((90, 40), (94, 14), (86, -18)), "dragon_wyvern": ((43.5, 19.5), (49.5, 6), (46.5, -9))}


class Dragon:
    """One of them with his joints. `trunk`: the parts that go with his body; `neck`, `tail`: the lines they were drawn along; `head`: place, tilt and
    size of the skull; `k`: how much smaller than written he is drawn."""

    def __init__(self, kind, trunk, neck, tail, head, legs, wings, k=1.0, tailed=("tail",)):
        s = lambda p: (p[0] * k, p[1] * k)
        self.kind, self.trunk, self.k, self.tailed = kind, trunk, k, tailed
        self.neck, self.tail = curve([s(p) for p in neck]), curve([s(p) for p in tail])
        x, y, deg, z = head
        self.at, self.skull = s((x, y)), then((z * k, 0, 0, 0, z * k, 0), then(turn(deg, (0, 0)), move(x * k, y * k)))
        self.legs = {l[0]: Leg(*l, k) for l in legs}
        self.wings = {w[0]: Wing(*w, k) for w in wings}
        self.heads = [p.name for p in parts(kind) if p.name.startswith("head")]

    def pose(self, d=(0, 0), pitch=0.0, about=None, neck=0.0, nod=0.0, jaw=0.0, tail=(0.0, 0.0), feet=None, wings=None, glow=0, shut=False, ground=None):
        """`d`, `pitch`: the body moved and turned; `neck`: how far that is bent up (-) or down in all, `nod`: the head on its end beyond that; `jaw`: opened so
        far; `tail`: (degrees, turn of the wave) it is swung by; `feet`: how far each is from its place; `wings`: as Wing.pose takes them; what is
        below `ground` is not seen."""
        base = then(turn(pitch, about or self.tail[0]), move(*d)) if pitch else move(*d)
        out = rigid(self.trunk, base)
        line = bend(self.neck, lambda u: neck * min(1, u * 1.6)) if neck else self.neck
        out["neck"] = Bent(self.neck, line, base) if neck else Rigid(base)
        end = then(end_of(self.neck, line), base) if neck else base
        top = then(turn(nod, self.at), end) if nod else end
        out.update(rigid(self.heads, top))
        hinge = put(self.skull, (-4, 4))
        low = then(turn(jaw, hinge), top) if jaw else top
        out["head.jaw"] = Rigid(low)
        amount, t = tail
        if amount:
            swung = bend(self.tail, lambda u: amount * u * 1.7 * math.sin(2 * math.pi * (t - u * .4)))
            out.update({n: Bent(self.tail, swung, base) for n in self.tailed})
            if "vane" in self.tailed:
                out["vane"] = Rigid(then(end_of(self.tail, swung), base))
        else:
            out.update(rigid(self.tailed, base))
        for n, leg in self.legs.items():
            out.update(leg.pose((feet or {}).get(n, (0, 0)), base if feet is not None else ONE))
        for n, w in self.wings.items():
            out.update(w.pose(base=base, **(wings or {}).get(n, {})))
        more = {}
        if jaw:
            def mouth(px, up=lambda p: put(top, put(self.skull, p)), lo=lambda p: put(low, put(self.skull, p))):
                area = B.fill([up((0, 2)), up((16, 4)), up((30, 4)), lo((26, 6)), lo((12, 8)), lo((0, 6))])
                a, b = up((0, 4)), up((30, 4))
                D = math.dist(a, b)
                for q in area:
                    u = ((q[0] - a[0]) * (b[0] - a[0]) + (q[1] - a[1]) * (b[1] - a[1])) / D / D
                    s = 4.6 + glow - 4.4 * u
                    px[q] = (HEAT, max(1, min(5, round(s)))) if u < .62 + .12 * glow else (HEAT, 0)
            more["head.jaw"] = mouth
        px = compose(parts(self.kind) if not shut else asleep(self.kind), out, more)
        return px if ground is None else {q: c for q, c in px.items() if q[1] <= ground}

    def spot(self, p, d=(0, 0), pitch=0.0, about=None, neck=0.0, nod=0.0, **_):
        """Where a place on the skull (as it was written) is in a pose."""
        base = then(turn(pitch, about or self.tail[0]), move(*d))
        line = bend(self.neck, lambda u: neck * min(1, u * 1.6))
        return put(then(then(turn(nod, self.at), end_of(self.neck, line)) if neck else turn(nod, self.at), base), put(self.skull, p))


@functools.lru_cache(None)
def asleep(kind):
    """The same parts with his eye shut."""
    out = []
    for p in parts(kind):
        if p.name == "head.skull":
            eye = {q for q, c in p.own.items() if isinstance(c, tuple) and c[0] == HEAT or c == core.INK}
            low = max(q[1] for q in eye)
            mask = [c[0] for c in p.own.values() if isinstance(c, tuple) and c[0] in (ASH, BELLY)]
            mask = max(set(mask), key=mask.count)
            p = Part(p.name, {q: (mask, 0 if q[1] == low else 2) if q in eye else c for q, c in p.own.items()}, p.marks)
        out.append(p)
    return out


SLAG = Dragon("dragon_near", ("trunk", "ridge", "withers"), [(92, 48), (110, 50), (127, 57)], [(46, 57), (34, 58), (22, 65), (12, 77), (3, 82), (-6, 77), (-9, 66), (-4, 56)],
              (129, 52, 9, 1.0), (("nh", (42, 60), (59, 72), (46, 97)), ("nf", (92, 54), (84, 71), (91, 98)), ("fh", (66, 60), (78, 72), (70, 94)), ("ff", (106, 52), (110, 70), (114, 94))),
              (("nw", (100, 40), (58, 26), (80, -2), [((42, -12), .06), ((14, 6), .07), ((-2, 34), .08)], (40, 54), (84, 40)),
               ("fw", (80, 36), (76, 20), (90, 0), [((60, -15), .06), ((32, -5), .05)], (50, 40), (80, 40))))
CINDER = Dragon("dragon_far", ("trunk",), [(90, 48), (106, 40), (111, 22), (108, 8), (117, 0)], [(46, 56), (34, 55), (22, 58), (10, 68), (-3, 71), (-14, 62), (-18, 48)],
                (121, 2, 16, .86), (("nh", (42, 57), (60, 70), (47, 97)), ("nf", (88, 50), (80, 67), (89, 97)), ("fh", (62, 58), (76, 72), (69, 94)), ("ff", (100, 52), (105, 68), (109, 94))),
                (("nw", (96, 43), (58, 26), (60, -10), [((34, -30), .06), ((4, -20), .07), ((-12, 10), .08)], (36, 52), (80, 38)),
                 ("fw", (90, 40), (94, 14), (86, -18), [((64, -34), .06), ((40, -32), .07), ((22, -14), .07)], (56, 36), (88, 36))), tailed=("vane", "tail"))
DRAKE = Dragon("dragon_drake", ("trunk",), [(52, 24), (61, 20), (66, 13)], [(26, 26), (16, 26), (7, 33), (-3, 34), (-10, 28), (-10, 20)],
               (69, 13, 14, .62), (("nh", (25, 28), (35, 35), (28, 50)), ("nf", (50, 25), (46, 34), (51, 50)), ("fh", (34, 28), (42, 36), (38, 48)), ("ff", (55, 26), (59, 35), (61, 48))),
               (("nw", (55, 25), (46, 20), (44, 11), [((32, 0), .08), ((21, 6), .08), ((15, 15), .08)], (28, 25), (44, 11)),
                ("fw", (52, 26), (48, 22), (47, 14), [((37, 6), .08), ((29, 12), .08)], (36, 24), (47, 14))))
HORNED = Dragon("dragon_horn", ("trunk", "shell"), [(62, 28), (74, 30), (82, 33)], [(26, 32), (14, 33), (3, 42), (-7, 45), (-14, 40)],
                (86, 33, 20, .8), (("nh", (28, 35), (39, 44), (31, 60)), ("nf", (57, 34), (53, 45), (56, 61)), ("fh", (38, 36), (47, 45), (43, 58)), ("ff", (64, 34), (68, 44), (69, 58))), (), .75)
HORNED.heads.append("shield")
WYVERN = Dragon("dragon_wyvern", ("trunk",), [(58, 24), (70, 20), (78, 12), (86, 9)], [(34, 36), (22, 43), (8, 46), (-6, 42), (-14, 32)],
                (88, 9, -4, .68), (),
                (("nw", (62, 23), (38, 13), (40, -8), [((20, -24), .06), ((-4, -18), .07), ((-18, 2), .08)], (22, 36), (50, 26)),
                 ("fw", (58, 26), (66, 8), (62, -12), [((50, -32), .06), ((32, -34), .07), ((14, -22), .07)], (38, 24), (58, 24))), .75)

g = dict


def striding(b, k, reach, up, bob=1.0, order=(0, .22, .5, .72)):
    """The feet, where the body is and how the rest rides on it at k of a stride: hind, fore, far hind, far fore."""
    feet = {n: step(k + o, reach, up) for n, o in zip(("nh", "nf", "fh", "ff"), order)}
    return g(feet=feet, d=(0, round(bob * wave(k * 2, .1))), pitch=.8 * wave(k * 2, .3))


def walks(b, n, reach, up, head=2.0, tail=7.0, wing=2.0, **o):
    out = []
    for i in range(n):
        k = i / n
        out.append(striding(b, k, reach, up, **o) | g(neck=head * wave(k * 2, .25), nod=-head * .6 * wave(k * 2, .35), tail=(tail, k),
                                                     wings={w: g(arm=wing * wave(k * 2, .2), fan=-wing * wave(k * 2, .35)) for w in b.wings}))
    return out


def breathes(b, n, neck=1.0, tail=4.0, wing=1.0):
    """It stands: only what is over its legs heaves. The first is the still."""
    out = []
    for i in range(n):
        k = i / n
        s = .5 - .5 * math.cos(2 * math.pi * k)
        out.append({} if i == 0 else g(d=(0, round(s)), neck=round(neck * 2 * s) / 2, nod=round(-neck * s), tail=(tail * s, k), wings={w: g(arm=wing * s, fan=-wing * s) for w in b.wings}))
    return out


def slag():
    still = {n: (0, 0) for n in SLAG.legs}
    low = lambda s, paw=0, lift=0: g(d=(-4 * s, 3 * s), pitch=2 * s, neck=8 * s, nod=9 * s, feet=still | g(nf=(paw, lift)), tail=(6 * s, .3), wings=g(nw=g(arm=3 * s, fan=5 * s), fw=g(arm=3 * s)))
    far, near = (86, -3), (15, 0)
    down = lambda s, neck, nod, arm=0, close=0, d=0: g(ground=98, d=(2 * s + d, 25 * s), pitch=2 * s, neck=neck, nod=nod, tail=(10 * s, .55 + .2 * s),
        feet=g(nh=(-8 * s, 0), nf=(12 * s, 0), fh=(-4 * s, 0), ff=(10 * s, 0)), wings=g(nw=g(arm=-arm * .45, fore=-arm * 1.35, fan=arm * .7, close=close), fw=g(arm=-arm * .5, fore=-arm * 1.2, fan=arm * .6, close=close)))
    fall = [g(d=(-3, -1), neck=-9, nod=-8, jaw=12, feet=still, wings=g(nw=g(arm=5, fan=6), fw=g(arm=4))), down(.12, -12, -10, 4) | g(jaw=16), down(.4, 2, -6, 14, .1) | g(jaw=10), down(.75, 10, 2, 26, .2) | g(jaw=6),
            down(1.04, 16, 2, 38, .3, 2), down(.96, 11, -2, 36, .3, 2), down(1, 14, 0, 41, .34, 2) | g(shut=True), down(1, 15, 0, 43, .36, 2) | g(shut=True)]
    return SLAG, {
        "idle": breathes(SLAG, 10, 1.5, 6, 1.2),
        "walk": walks(SLAG, 12, 10, 6, 2.4, 6, 1.6, bob=1.2),
        "lift": [low(.2), low(.5, -3, -3), low(.7, -7, -1), low(.75, 2, -4), low(.8, -6, 0), low(.9)],  # he lowers his horns and paws the ground
        "wind": [low(1.1), low(1.5) | g(jaw=4), low(1.8) | g(jaw=6)],
        "hit": [g(d=(10, 1), neck=2, nod=-2, jaw=10, pitch=1, feet=still, tail=(8, .8), wings=g(nw=g(arm=-3), fw=g(arm=-3))),
                g(d=(13, -3), neck=-16, nod=-16, jaw=16, pitch=-3, feet=still | g(nf=(6, -4)), tail=(10, .9), wings=g(nw=g(arm=8, fan=10), fw=g(arm=6))),
                g(d=(11, -2), neck=-20, nod=-18, jaw=12, pitch=-3, feet=still | g(nf=(9, 0)), tail=(10, .0), wings=g(nw=g(arm=9, fan=12), fw=g(arm=7)))],
        "rest": [g(d=(8, 0), neck=-12, nod=-10, jaw=5, feet=still | g(nf=(9, 0)), tail=(8, .1), wings=g(nw=g(arm=5, fan=6), fw=g(arm=4))),
                 g(d=(5, 1), neck=-6, nod=-4, feet=still | g(nf=(7, -3)), tail=(5, .2), wings=g(nw=g(arm=3, fan=3), fw=g(arm=2))), g(d=(2, 1), neck=-2, nod=-1, feet=still | g(nf=(2, -2)), tail=(3, .3)), {}],
        # he gathers it in his throat, head low, and heaves it up and out
        "cast": [low(.6) | g(jaw=2), g(d=(-6, 3), pitch=3, neck=16, nod=14, jaw=5, glow=1, feet=still, tail=(8, .3), wings=g(nw=g(arm=6, fan=9), fw=g(arm=5))),
                 g(d=(-8, 2), pitch=2, neck=20, nod=12, jaw=8, glow=1, feet=still, tail=(9, .4), wings=g(nw=g(arm=9, fan=12), fw=g(arm=7))), g(d=(-9, 2), pitch=1, neck=20, nod=8, jaw=12, glow=1, feet=still, tail=(10, .45), wings=g(nw=g(arm=11, fan=14), fw=g(arm=8))),
                 g(d=(8, -3), neck=-18, nod=-20, jaw=26, glow=1, pitch=-4, feet=still, tail=(10, .8), wings=g(nw=g(arm=-6, fan=-8), fw=g(arm=-5))), g(d=(9, -4), neck=-22, nod=-22, jaw=28, glow=1, pitch=-4, feet=still, tail=(10, .9), wings=g(nw=g(arm=-3, fan=-4), fw=g(arm=-3))),
                 g(d=(8, -3), neck=-20, nod=-20, jaw=22, glow=1, pitch=-4, feet=still, tail=(9, .0), wings=g(nw=g(arm=3, fan=3), fw=g(arm=2))), g(d=(5, -1), neck=-10, nod=-9, jaw=10, pitch=-2, feet=still, tail=(7, .1), wings=g(nw=g(arm=4, fan=5), fw=g(arm=3)))],
        "fall": fall,
        "rise": [down(1, 14, -1, 41, .34, 2), down(.92, 8, -4, 32, .26, 1) | g(jaw=4), down(.6, 0, -8, 18, .2) | g(jaw=6), down(.25, -8, -10, 4) | g(jaw=12),
                 g(d=(0, -2), neck=-20, nod=-18, jaw=20, pitch=-3, feet=still, tail=(9, .9), wings=g(nw=g(arm=14, fan=16), fw=g(arm=9))), g(d=(0, -1), neck=-14, nod=-12, jaw=16, pitch=-2, feet=still, tail=(8, 0.), wings=g(nw=g(arm=11, fan=12), fw=g(arm=7))),
                 g(d=(0, 0), neck=-5, nod=-4, jaw=4, feet=still, tail=(5, .1), wings=g(nw=g(arm=4, fan=4), fw=g(arm=2)))],
    }, (134, 72)


def cinder():
    still = {n: (0, 0) for n in CINDER.legs}
    rear = lambda s: g(d=(-6 * s, 2 * s), pitch=-2 * s, neck=-20 * s, nod=26 * s, feet=still, tail=(9 * s, .35), wings=g(nw=g(arm=8 * s, fan=9 * s), fw=g(arm=6 * s, fan=6 * s)))
    spit = lambda a, s, jaw: g(d=(5 * s, 1), pitch=1, neck=(24 + a * .32) * s, nod=(-26 + a * .42) * s, jaw=jaw, glow=1, feet=still, tail=(8, .8), wings=g(nw=g(arm=-6 * s, fan=-8 * s), fw=g(arm=-5 * s)))
    down = lambda s, neck, nod, arm=0, close=0, d=0: g(ground=98, d=(2 * s + d, 28 * s), pitch=1.5 * s, neck=neck, nod=nod, tail=(9 * s, .6),
        feet=g(nh=(-10 * s, 0), nf=(12 * s, 0), fh=(-5 * s, 0), ff=(12 * s, 0)), wings=g(nw=g(arm=-arm * .5, fore=-arm, fan=arm * .5, close=close), fw=g(arm=-arm * .4, fore=-arm * 1.1, fan=arm * .4, close=close)))
    clips = {
        "idle": breathes(CINDER, 10, 3, 6, 1.6),
        "walk": walks(CINDER, 12, 10, 7, 3, 8, 2.4),
        "wind": [rear(.35), rear(.7) | g(jaw=4), rear(1) | g(jaw=8, glow=1), rear(1.08) | g(jaw=12, glow=1)],
        # he draws his breath in, longer than for a ball of fire; `loop` is the beam
        "cast": [rear(.5), rear(.9) | g(jaw=4, glow=1), rear(1.25) | g(jaw=9, glow=1), rear(1.35) | g(jaw=14, glow=1), spit(0, .9, 24)],
        "rest": [g(d=(3, 1), neck=14, nod=-14, jaw=6, feet=still, tail=(6, .9), wings=g(nw=g(arm=-3, fan=-4), fw=g(arm=-2))), g(d=(1, 1), neck=7, nod=-6, feet=still, tail=(4, .0)), g(neck=2, nod=-2, feet=still, tail=(2, .1)), {}],
        "fall": [g(d=(-3, -2), neck=-14, nod=-6, jaw=14, feet=still, wings=g(nw=g(arm=8, fan=10), fw=g(arm=6))), down(.12, -16, -4, -4) | g(jaw=18), down(.4, 14, -10, 14, .1) | g(jaw=12), down(.75, 44, -30, 32, .25) | g(jaw=8),
                 down(1.03, 78, -70, 46, .4, 1), down(.96, 68, -66, 42, .38, 1), down(1, 73, -67, 46, .42, 1) | g(shut=True), down(1, 74, -67, 48, .44, 1) | g(shut=True)],
        "rise": [down(1, 70, -66, 44, .42, 1), down(.9, 46, -46, 34, .32, 1) | g(jaw=4), down(.55, 16, -18, 16, .15) | g(jaw=8), down(.2, -8, -8, 0) | g(jaw=12),
                 g(d=(0, -2), neck=-24, nod=-6, jaw=20, pitch=-2, feet=still, tail=(9, .9), wings=g(nw=g(arm=16, fan=18), fw=g(arm=10))), g(d=(0, -1), neck=-16, nod=-4, jaw=14, pitch=-1, feet=still, tail=(8, .0), wings=g(nw=g(arm=11, fan=12), fw=g(arm=7))),
                 g(neck=-6, nod=-2, feet=still, tail=(4, .1), wings=g(nw=g(arm=4, fan=4)))],
    }
    for i, a in enumerate((-60, -30, 0, 30, 60)):
        clips["hit@%d" % i] = [spit(a, .8, 20), spit(a, 1, 24), spit(a, .86, 16)]
        clips["loop@%d" % i] = [spit(a, .84, 24), spit(a, .8, 26)]
    return CINDER, clips, [CINDER.spot((31, 7), **clips["hit@%d" % i][0]) for i in range(5)]


def drake():
    still = {n: (0, 0) for n in DRAKE.legs}

    def blows(a, i):  # it braces and sweeps its head a little
        k = i / 6
        return g(d=(-1 - i % 2, 1), pitch=1, neck=8 + a * .3 + 2 * wave(k), nod=-12 + a * .36 + 3 * wave(k, .2), jaw=17 + (i % 3 == 1) * 2, glow=1, feet=still, tail=(8, k), wings=g(nw=g(arm=5 + 3 * wave(k), fan=6), fw=g(arm=4)))
    clips = {
        "idle": breathes(DRAKE, 8, 2, 8, 2),
        "walk": walks(DRAKE, 8, 6, 4, 3, 10, 3),
        "wind": [g(d=(-2, 0), neck=-10, nod=6, jaw=4, feet=still, tail=(5, .3)), g(d=(-3, 1), neck=-16, nod=10, jaw=9, glow=1, feet=still, tail=(8, .4))],
        "hit": [blows(0, 0), blows(0, 2), blows(0, 4)],
        "rest": [g(neck=4, nod=-6, jaw=6, feet=still, tail=(4, .8)), g(neck=1, nod=-2, feet=still, tail=(2, .9))],
    }
    tips = []
    for i, a in enumerate((-60, -30, 0, 30, 60)):
        clips["loop@%d" % i] = [blows(a, j) for j in range(6)]
        spots = [DRAKE.spot((31, 7), **p) for p in clips["loop@%d" % i]]
        tips.append(tuple(sum(p[c] for p in spots) / 6 for c in (0, 1)))
    return DRAKE, clips, tips


def horned():
    still = {n: (0, 0) for n in HORNED.legs}
    return HORNED, {
        "idle": breathes(HORNED, 8, 1.5, 8),
        "walk": walks(HORNED, 8, 6, 4, 2.4, 8),
        "wind": [g(d=(-3, 1), neck=8, nod=8, feet=still, tail=(5, .3)), g(d=(-6, 2), neck=13, nod=14, pitch=2, feet=still, tail=(8, .4)), g(d=(-7, 2), neck=14, nod=16, pitch=2, feet=still, tail=(9, .45))],
        "hit": [g(d=(6, 1), neck=6, nod=6, pitch=1, feet=still, tail=(8, .8)), g(d=(9, -1), neck=-14, nod=-14, jaw=6, pitch=-3, feet=still | g(nf=(4, -3)), tail=(10, .9)), g(d=(8, -1), neck=-18, nod=-17, jaw=6, pitch=-3, feet=still | g(nf=(6, 0)), tail=(9, .0))],
        "rest": [g(d=(5, 0), neck=-9, nod=-8, feet=still | g(nf=(5, 0)), tail=(6, .1)), g(d=(2, 1), neck=-3, nod=-2, feet=still | g(nf=(2, -2)), tail=(3, .2)), {}],
        # it throws its shield up and stamps: that is when somebody gets his barrier
        "cast": [g(d=(-1, 0), neck=3, nod=4, feet=still), g(d=(-3, -1), neck=-8, nod=-8, pitch=-2, feet=still | g(nf=(2, -4))), g(d=(-4, -2), neck=-16, nod=-14, pitch=-4, feet=still | g(nf=(4, -8)), tail=(6, .4)),
                 g(d=(-4, -2), neck=-19, nod=-16, pitch=-4, feet=still | g(nf=(4, -9)), tail=(8, .5)), g(d=(1, 2), neck=-10, nod=-12, jaw=7, feet=still | g(nf=(4, 0)), tail=(8, .7)), g(d=(1, 2), neck=-9, nod=-11, jaw=7, feet=still | g(nf=(4, 0)), tail=(7, .8)),
                 g(d=(1, 1), neck=-5, nod=-6, feet=still | g(nf=(3, 0)), tail=(5, .9)), g(neck=-2, nod=-2, feet=still | g(nf=(1, -1)), tail=(3, .0))],
    }, HORNED.spot((27, -20), d=(9, -1), neck=-14, nod=-14)


# How far the joints of the wings are turned through a beat: upper arm, forearm, fingers, and how far these are drawn together.
STROKE = [(0, 0, 0, 0), (-9, -17, 3, 0), (-22, -38, 6, 0), (-32, -55, 6, 0), (-35, -58, -8, .08), (-28, -42, -20, .3), (-15, -18, -22, .36), (-3, -2, -10, .16)]


def beat(i, much=1.0, lag=1):
    near, far = STROKE[i % 8], STROKE[(i - lag) % 8] if i or lag == 0 else STROKE[0]
    f = lambda s, k: g(arm=s[0] * k, fore=s[1] * k, fan=s[2] * k, close=s[3] * k)
    return g(nw=f(near, much), fw=f(far, much * .85))


def wyvern():
    hang = {}
    legs = lambda deg, dx=0, dy=0: g(legs=(deg, dx, dy))
    rise = (0, -1, -2, -2, -1, 0, 1, 1)
    fly = lambda i, **o: g(d=(0, rise[i % 8]), wings=beat(i, lag=0), neck=1.5 * wave(i / 8, .1), nod=-1.5 * wave(i / 8, .2), tail=(9 if i else 0, i / 8 - .1)) | legs(4 * wave(i / 8, .2)) | o
    up = g(nw=g(arm=6, fore=6, fan=8), fw=g(arm=6, fore=4, fan=6))
    sweep_ = lambda i: beat(i, lag=0)
    out = {
        "idle": [{} if i == 0 else fly(i) for i in range(8)],
        "walk": [fly(i, pitch=5) | legs(22 + 4 * wave(i / 8, .2)) for i in range(8)],
        "wind": [g(d=(-3, -4), pitch=-8, neck=-6, nod=6, wings=up, tail=(8, .3)) | legs(-14, 2, 0), g(d=(-5, -7), pitch=-14, neck=-10, nod=12, wings=up, tail=(10, .35)) | legs(-34, 5, -1)],
        "hit": [g(d=(5, 1), pitch=-10, neck=-6, nod=8, jaw=6, wings=sweep_(2), tail=(10, .7)) | legs(-62, 9, -3), g(d=(8, 4), pitch=-7, neck=-3, nod=6, jaw=8, wings=sweep_(3), tail=(10, .8)) | legs(-48, 10, 0), g(d=(6, 3), pitch=-4, neck=0, nod=3, jaw=4, wings=sweep_(4), tail=(9, .9)) | legs(-26, 6, 1)],
        "rest": [g(d=(3, 1), pitch=-2, wings=sweep_(5), tail=(7, .0)) | legs(-10, 3, 0), g(d=(1, 0), wings=sweep_(6), tail=(5, .1)) | legs(-4), g(wings=sweep_(7), tail=(3, .15))],
        # it draws its neck in, then cries with its wings thrown up
        "cast": [g(d=(-1, -1), neck=-10, nod=12, wings=sweep_(7), tail=(4, .2)), g(d=(-3, -2), neck=-20, nod=26, wings=up, tail=(7, .3)) | legs(-8), g(d=(-5, -3), pitch=-3, neck=-27, nod=34, wings=up, tail=(9, .35)) | legs(-14),
                 g(d=(-5, -3), pitch=-3, neck=-28, nod=36, wings=up, tail=(10, .4)) | legs(-16), g(d=(4, 0), neck=6, nod=-14, jaw=24, wings=sweep_(1), tail=(10, .8)) | legs(10), g(d=(3, 0), neck=5, nod=-16, jaw=26, wings=sweep_(2), tail=(10, .9)) | legs(12),
                 g(d=(3, 1), neck=4, nod=-12, jaw=24, wings=sweep_(4), tail=(9, .0)) | legs(8), g(d=(1, 0), neck=1, nod=-4, jaw=8, wings=sweep_(6), tail=(6, .1)) | legs(4)],
    }
    return WYVERN, out, (44, 42)


def trailed(b, p):
    """The Wyvern's legs hang from its trunk and swing as one."""
    p = dict(p)
    deg, dx, dy = (p.pop("legs", (0, 0, 0)) + (0, 0))[:3]
    d, pitch = p.get("d", (0, 0)), p.get("pitch", 0)
    base = then(turn(pitch, b.tail[0]), move(*d)) if pitch else move(*d)
    legs = {n: Rigid(then(then(turn(deg * m, hip), move(dx, dy)) if deg or dx or dy else ONE, base)) for n, hip, m in (("nl", (27, 28), 1), ("fl", (34, 28), .8))}
    return p, legs


def frame(job):
    b, p = job
    if b is WYVERN:
        p, legs = trailed(b, p)
        was = b.pose

        class Same:
            pass
        import dragon_rig
        real = compose

        def with_legs(ps, pose, more=None, last=None):
            return real(ps, pose | legs, more, last)
        globals()["compose"] = with_legs
        try:
            return dict(was(**p))
        finally:
            globals()["compose"] = real
    return dict(b.pose(**p))


# --- the Whelp: pixels in letters, moved whole ----------------------------------------------------------

BEAT = (0, -24, -58, -88, -98, -72, -40, -14)


def whelp_frame(d=(0, 0), wing=0, far=None, head=(0, 0), nod=0, tail=0, legs=0, bite=False, pitch=0):
    ps = parts("dragon_whelp")
    base = then(turn(pitch, (10, 15)), move(*d)) if pitch else move(*d)
    P = {p.name: Rigid(base) for p in ps}
    P["nw"] = Rigid(then(turn(wing, (9, 11)), base)) if wing else Rigid(base)
    P["fw"] = Rigid(then(turn(wing if far is None else far, (12, 9)), base)) if (wing if far is None else far) else Rigid(base)
    P["tail"] = Rigid(then(turn(tail, (3, 16)), base)) if tail else Rigid(base)
    P["hind"] = Rigid(then(turn(legs, (6, 17)), base)) if legs else Rigid(base)
    P["fore"] = Rigid(then(turn(legs, (12, 17)), base)) if legs else Rigid(base)
    P["head"] = Rigid(then(then(turn(nod, (14, 11)), move(*head)) if nod else move(*head), base))
    if bite:
        own = parts("dragon_whelp")[-1].own
        low = {q for q in own if q[1] >= 14}
        top = Part("head", {q: c for q, c in own.items() if q not in low}, {})
        jaw = Part("jaw", {q: own[q] for q in low}, {})
        P["jaw"] = Rigid(then(then(turn(14, (15, 13)), move(0, 1)), P["head"].m))

        def mouth(px):
            for x, y, c in ((17, 14, 3), (18, 14, 2), (19, 14, 1), (20, 14, 0), (16, 14, 3), (18, 15, 1), (19, 15, 0)):
                u, v = put(P["head"].m, (x, y))
                px[round(u), round(v)] = (HEAT, c)
        return compose(ps[:-1] + [jaw, top], P, {"head": mouth})
    return compose(ps, P)


def whelp():
    fly = lambda i, **o: g(d=(0, (0, -1, -2, -2, -1, 0, 1, 1)[i]), wing=BEAT[i], tail=round(8 * wave(i / 8, .1)) if i else 0) | o
    return {"idle": [whelp_frame(**fly(i)) for i in range(8)],
            "walk": [whelp_frame(**fly(i, pitch=8, legs=18)) for i in range(8)],
            "wind": [whelp_frame(d=(-2, -2), wing=8, head=(-1, 0), pitch=-8), whelp_frame(d=(-4, -3), wing=14, head=(-1, 0), pitch=-14, bite=True)],
            "hit": [whelp_frame(d=(5, 1), wing=-50, head=(1, 0), pitch=8, bite=True, legs=14), whelp_frame(d=(7, 2), wing=-86, head=(1, 0), pitch=10, legs=20), whelp_frame(d=(5, 1), wing=-96, pitch=6, legs=14)],
            "rest": [whelp_frame(d=(2, 0), wing=-70), whelp_frame(d=(1, 0), wing=-36)]}


# --- the nest ---------------------------------------------------------------------------------------------

def nest_frame(rock=None, hatch=None):
    """`rock`: egg -> degrees it leans. `hatch`: how far the middle one is: a cap lifted and thrown, who looks out, and how deep the shell has sunk."""
    ps = list(parts("dragon_nest"))
    foot = {"egg1": (33, 36), "egg2": (58, 36), "egg3": (45, 47), "egg4": (25, 46), "egg5": (66, 47)}
    P = {n: Rigid(turn(a, foot[n])) for n, a in (rock or {}).items() if a}
    more = {}
    if hatch:
        i = next(k for k, p in enumerate(ps) if p.name == "egg3")
        egg = ps[i]
        edge = lambda x: 28 + (0, 2, 3, 1, -1, 0, 2, 3, 1, 0, -1, 1)[x % 12]
        shell, cap = Part("shell", {q: c for q, c in egg.own.items() if q[1] > edge(q[0])}, {}), Part("cap", {q: c for q, c in egg.own.items() if q[1] <= edge(q[0])}, {})
        ps[i:i + 1] = [shell, cap]
        lean = turn(hatch.get("lean", 0), foot["egg3"])
        sunk = hatch.get("sunk", 0)
        P["shell"] = Rigid(then(lean, move(0, sunk)))
        P["cap"] = Rigid(then(then(turn(hatch["cap"][2], (46, 24)), move(*hatch["cap"][:2])), lean)) if "cap" in hatch else None

        def inside(px):
            for x, y in egg.own:
                if edge(x) - 4 < y <= edge(x) + 1 and "gone" not in hatch:
                    u, v = put(then(lean, move(0, sunk)), (x, y))
                    px[round(u), round(v)] = (HEAT, 3 if abs(x - 46) < 5 else 2)
            for q, c in ps[0].own.items() if "gone" in hatch else ():
                if c[0] == HEAT and px[q][0] == HEAT and q[1] > 26:
                    px[q] = (HEAT, 1 if q[1] > 37 else 0)
            if "whelp" in hatch:
                head = parts("dragon_whelp")[-1].own
                for (x, y), c in head.items():
                    u, v = x + 30, y + 16 - hatch["whelp"]
                    if v <= edge(u) + 1:
                        px[u, v] = c
                        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                            q = (x + a, y + b)
                            if q not in head and (u + a, v + b) in px:
                                px[u + a, v + b] = (OB, 0)
        more["shell"] = inside
    return compose(ps, P, more)


def nest():
    rocks = [{}, {}, g(egg4=3), g(egg4=-3), g(egg4=2), {}, {}, g(egg3=2), g(egg3=-2), g(egg3=2, egg5=-2), g(egg5=3), g(egg5=-3), {}, g(egg1=4), g(egg1=-4), {}]
    call = [nest_frame(g(egg3=3)), nest_frame(g(egg3=-4)), nest_frame(hatch=g(cap=(0, -2, 6), lean=2)), nest_frame(hatch=g(cap=(-3, -6, -16), lean=0, whelp=4)),
            nest_frame(hatch=g(cap=(-9, -9, -48), whelp=9)), nest_frame(hatch=g(cap=(-17, -4, -84), sunk=3)), nest_frame(hatch=g(sunk=12, gone=True)), None, None, None]
    # another comes up behind the wall
    low = parts("dragon_nest")
    pit = {q for q, c in low[0].own.items() if c[0] == HEAT}

    def dark(px):
        for q in pit:
            if px[q][0] == HEAT and q[1] > 26:
                px[q] = (HEAT, 1 if q[1] > 37 else 0)
    for j, dy in ((7, 17), (8, 8), (9, 2)):
        call[j] = compose(low, {"egg3": Rigid(move(0, dy))}, {"egg3": dark})
    return {"idle": [nest_frame(r) for r in rocks], "call": call, "broke": [dict(dragon_nest.broken()._px)]}


# --- into the game ------------------------------------------------------------------------------------------

# kind -> canvas, the column that is its middle, the ground row, how much slower than a soldier it moves
KINDS = {"dragon_whelp": (20, 8, 21, 1), "dragon_drake": (46, 36, 51, 1.2), "dragon_horn": (46, 34, 46, 1.25), "dragon_wyvern": (42, 33, 46, 1.25), "dragon_nest": (50, 45, 69, 1),
         "dragon_near": (90, 70, 98, 1.65), "dragon_far": (82, 68, 98, 1.6)}
WHO = {"dragon_drake": drake, "dragon_horn": horned, "dragon_wyvern": wyvern, "dragon_near": slag, "dragon_far": cinder}


def clips(kind, only=None):
    """Its clips as pictures, and where its shots leave or its blow lands."""
    if kind == "dragon_whelp":
        return whelp(), (24, 13)
    if kind == "dragon_nest":
        return nest(), (45, 20)
    b, poses, tip = WHO[kind]()
    poses = {k: v for k, v in poses.items() if not only or k.split("@")[0] in only}
    parts(kind), asleep(kind)
    with ProcessPoolExecutor(os.cpu_count()) as pool:
        done = iter(list(pool.map(frame_of, [(kind, p) for v in poses.values() for p in v], chunksize=3)))
    return {k: [next(done) for _ in v] for k, v in poses.items()}, tip


BODIES = {"dragon_drake": DRAKE, "dragon_horn": HORNED, "dragon_wyvern": WYVERN, "dragon_near": SLAG, "dragon_far": CINDER}


def frame_of(job):
    return frame((BODIES[job[0]], job[1]))


STILLS = {"dragon_whelp": dragon_whelp.draw, "dragon_drake": dragon_drake.drake, "dragon_horn": dragon_drake.horned, "dragon_wyvern": dragon_wyvern.draw,
          "dragon_nest": dragon_nest.nest, "dragon_near": dragon_bull.draw, "dragon_far": dragon_lean.draw}


def mask(t):
    """A Drake for the HUD, on the grid of the commanders' faces (portraits.py): his mask, one great horn, and his throat alight."""
    f = B.Fig()
    up = round(.6 * math.sin(2 * math.pi * t))
    B.sweep(f, [(-4, 36), (3, 29 + up), (11, 21 + up)], (13, 10, 8), lambda p: (HEAT, 4 if p.v < .72 else 3) if p.v > .3 and p.s % 6 < 1.6 else (BELLY, 2.8 + 1.4 * p.b) if p.v > .3 else (OB, 2.6 + 1.9 * p.b))
    B.shingle(f, [(-4, 36), (3, 29 + up), (11, 21 + up)], (13, 10, 8), 7, 6, OB, -.9, .25, base=2.7, seed=6, over=0)
    B.skull(f, 12, 18 + up, 8, .64, OB, horns=(
        (((3, -9), (-3, -19), (-12, -24), (-22, -22)), (3.6, 3.2, 2.2, .5), 1.8, True),
        (((-4, -7), (-12, -14), (-22, -17), (-34, -14)), (5, 4.6, 3.2, .6), 2.6, False)), spikes=((-8, 7, 158, 12, 7),), teeth=((29, 6),))
    for q in [q for q in f._px if q[1] >= 32 or q[0] < -9 or q[0] > 41]:
        dict.pop(f._px, q)
    im = f.render(52, 10)
    im.paste((0, 0, 0, 0), (0, 42, 52, 52))  # no outline under the bust: the frame is there
    return im


def build():
    for kind, (n, middle, ground, k) in KINDS.items():
        made, tip = clips(kind)
        assert made["idle"][0] == dict(STILLS[kind]()._px), kind + " does not stand as he was approved"
        at = lambda q: (q[0] - middle + n // 2, q[1] - ground + n)
        spots = [at(q) for v in made.values() for c in v for q in c]
        reach = max(max(-min(x, y), x - n + 1, y - n + 1) for x, y in spots) + 2
        more = {}
        if isinstance(tip, list):  # one for each way he looks
            more["aims"] = [[round(p[c] + .5 - n / 2, 1) for c in (0, 1)] for p in map(at, tip)]
            tip = tip[2]
        core.PACK.add(kind, n, n + 2 * reach, {name: [fig(c, middle, ground, n) for c in v] for name, v in made.items()}, at(tip), **more)
        if k != 1:
            core.PACK.kinds[kind]["info"]["k"] = k
    core.PACK.add("face_dragons", 32, 52, {"idle": [mask(k / 6) for k in range(6)]}, (16, 16))


def ball(deg, i, r=5.6, c=33):
    """Cinder's fire, flying at `deg`: a white heart, a skin of cooler flame that is torn back into three tongues."""
    m, px, a = c // 2, {}, math.radians(deg)
    for y in range(c):
        for x in range(c):
            dx, dy = x - m, y - m
            u, v = dx * math.cos(a) + dy * math.sin(a), -dx * math.sin(a) + dy * math.cos(a)
            if u > 0:
                d = math.hypot(u * 1.05, v) / r
            else:
                long = r * (2.3 + .5 * math.sin(v * 1.5 + i * 2.1))  # the tongues
                d = math.hypot(u / long, v / (r * (1 + u / (long * 2.4))))
            d += .07 * math.sin(u * .9 + i * 2.1) * (u < 2)
            if d < 1:
                px[x, y] = (HEAT, 5 if d < .34 else 4 if d < .55 else 3 if d < .78 else 2 if d < .93 else 1)
    return px


def tongue(i, w, h, c):
    """One flame that licks up from (middle, bottom), at i of eight: it swells, leans, sheds its tip and begins again."""
    px, m, t = {}, c // 2, i / 8
    high = h * (.74 + .26 * math.sin(2 * math.pi * t))
    for j in range(round(high)):
        u = j / high
        wide = w * (.55 + .75 * u) * (1 - u) ** .8 * 1.25 if u > .12 else w * .42
        mid = m + 1.5 * u * math.sin(2 * math.pi * (t - u * .7)) * w / 3.4
        for x in range(math.ceil(mid - wide), math.floor(mid + wide) + 1):
            e = abs(x - mid) / max(.6, wide)
            px[x, c - 1 - j] = (HEAT, max(1, min(5, round(4.7 - 2.1 * u - 1.5 * e))))
    k = (t + .3) % 1  # what has come off
    if k < .55:
        y = c - 1 - round(h * (.95 + .5 * k))
        px[m + round(1.6 * math.sin(6 * t)), y] = (HEAT, 3 if k < .3 else 2)
    return {q: v for q, v in px.items() if 0 <= q[1] < c}


def build_fx():
    import fx
    rows = [[ball(d, i) for i in range(3)] for d in fx.DIRS]
    fx.sheet("shot_dragons", 33, rows, names=["fire"], dirs=9)
    fx.sheet("ablaze", 21, [[tongue(i, 1.7, 7, 21) for i in range(8)], [tongue(i, 2.8, 12, 21) for i in range(8)]], names=["small", "big"])


def film(kind, only=None, z=2, bg=(50, 46, 48, 255)):
    made, _ = clips(kind, only)
    made = {k: v for k, v in made.items() if not only or k.split("@")[0] in only}
    px = [q for v in made.values() for c in v for q in c]
    x0, x1, y0, y1 = min(x for x, _ in px) - 2, max(x for x, _ in px) + 3, min(y for _, y in px) - 2, max(y for _, y in px) + 3
    w, h = x1 - x0, y1 - y0
    out = Image.new("RGBA", (w * max(len(v) for v in made.values()), h * len(made)), bg)
    for j, v in enumerate(made.values()):
        for i, c in enumerate(v):
            f = core.Fig()
            f.paint({(x - x0, y - y0): s for (x, y), s in c.items()}, False)
            out.alpha_composite(f.render(max(w, h), 0).crop((0, 0, w, h)), (i * w, j * h))
    return out.resize((out.width * z, out.height * z), 0)


if __name__ == "__main__":
    a = sys.argv[1:]
    ims = [film(k, a[2].split(",") if len(a) > 2 and a[2] else None, int(a[3]) if len(a) > 3 else 2) for k in a[1].split(",")]
    out = Image.new("RGBA", (max(i.width for i in ims), sum(i.height for i in ims)))
    y = 0
    for i in ims:
        out.paste(i, (0, y)); y += i.height
    out.save(a[0]); print(a[0], out.size)
