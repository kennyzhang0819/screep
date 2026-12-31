"""Effect sprites for the rich style: dust, flame curls, smoke, blasts, crescents, shots and gore.

Everything is whole art pixels with hard edges; things fade by breaking up, not by going see-through.
Each sheet is a grid: columns are frames, rows are directions or materials. fx.json says which.
Directions are nine angles from straight up (-90) to straight down (90); the game mirrors the left half.
"""
import json, math, os
from PIL import Image
from core import OUT, RAMPS, INK, Tool, Fig, keyed, rgb, rnd

DIRS = [-90 + 22.5 * i for i in range(9)]
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
SHEETS = {}


def dither(x, y):
    return (BAYER[y % 4][x % 4] + 0.5) / 16.0


def sheet(name, cell, rows, **info):
    """rows: list of lists of {(x, y): (ramp, step) or hex}, drawn from the cell's top left."""
    w = max(len(r) for r in rows)
    im = Image.new("RGBA", (w * cell, len(rows) * cell))
    for j, r in enumerate(rows):
        for i, px in enumerate(r):
            for (x, y), c in px.items():
                if 0 <= x < cell and 0 <= y < cell:
                    im.putpixel((i * cell + int(x), j * cell + int(y)), rgb(c if isinstance(c, str) else RAMPS[c[0]][max(0, min(5, c[1]))]))
    SHEETS[name] = (im, dict(info, cell=cell, frames=w, rows=len(rows)))


def lined(px):
    """Adds the tinted outline, for solid things."""
    out = dict(px)
    for (x, y), c in px.items():
        if c == INK or (isinstance(c, tuple) and c[1] == 0):
            continue
        for d in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            q = (x + d[0], y + d[1])
            if q not in px:
                out.setdefault(q, INK if isinstance(c, str) else (c[0], 0))
    return out


# --- dust: three shapes per material, each in three sizes -----------------------------------------
DUST = ["fire", "gold", "steel", "ice", "leaf", "cyan", "purple", "pink", "rot", "red", "leather", "stone", "smoke", "orange", "white", "wood", "snow", "sand", "ash"]
PUFFS = ["smoke", "leather", "leaf", "ice", "snow", "sand", "ash"]
GLOW = {"fire", "gold", "ice", "leaf", "cyan", "purple", "pink", "orange", "white"}
SHAPES = [
    [["..n..", "..o..", "nopon", "..o..", "..n.."], [".....", "..n..", ".npn.", "..n..", "....."], [".....", ".....", "..o..", ".....", "....."]],
    [[".no..", "noop.", "nnoo.", ".mn..", "....."], [".....", ".no..", ".mn..", ".....", "....."], [".....", "..n..", ".....", ".....", "....."]],
    [[".noo.", "no.on", "n...m", ".....", "....."], [".....", "..no.", ".n...", ".....", "....."], [".....", ".....", "..n..", ".....", "....."]],
]


def dusts():
    rows = []
    for r in DUST:
        up = 1 if r in GLOW else 0
        steps = {"m": 2 + up, "n": 3 + up, "o": 3 + up, "p": 5}
        if not up:
            steps = {"m": 1, "n": 2, "o": 3, "p": 4}
        rows.append([{(x, y): (r, steps[ch]) for y, row in enumerate(sh) for x, ch in enumerate(row) if ch != "."} for shape in SHAPES for sh in shape])
    sheet("dust", 5, rows, names=DUST)


# --- flame curls: a hot ball that opens into a hook and breaks up ---------------------------------
def curls():
    c, rows = 13, []
    for ramp in ("fire", "ice", "leaf"):
        for v in range(3):
            row = []
            for k in range(6):
                px = {}
                r = (1.6, 2.8, 4.0, 5.0, 5.6, 5.8)[k]
                turn = v * 2.1 + k * 0.5
                for y in range(c):
                    for x in range(c):
                        dx, dy = x - 6, y - 6
                        d = math.hypot(dx, dy)
                        a = (math.atan2(dy, dx) - turn) % (2 * math.pi)
                        wob = r + 0.7 * math.sin(3 * a + v)
                        if d > wob:
                            continue
                        heat = 1.0 - d / wob
                        hole = (-1, -1, 1.2, 2.6, 3.8, 4.6)[k]
                        if d < hole and not (a < 1.0):
                            continue
                        if k >= 3 and a > (6.3, 6.3, 6.3, 5.0, 4.0, 2.8)[k]:
                            continue
                        if k == 5 and dither(x, y) > 0.7:
                            continue
                        step = (5, 4, 4, 3, 3, 2)[k] + (1 if heat > 0.5 and k < 3 else 0) - (1 if d > wob - 1.0 and k > 0 else 0)
                        px[x, y] = (ramp, step)
                row.append(px)
            rows.append(row)
    sheet("curl", c, rows, names=["fire", "ice", "leaf"], variants=3)


# --- smoke puffs: lumpy clouds eaten away from inside ----------------------------------------------
def puffs():
    for name, c, R in (("puff", 17, 1.0), ("puff_s", 11, 0.55)):
        m, rows = c // 2, []
        for ramp in PUFFS:
            for v in range(3):
                row = []
                lumps = [(R * 3.2 * math.cos(i * 1.26 + v), R * 2.8 * math.sin(i * 1.26 + v), R * (2.4 + 1.5 * rnd(i, v, 5))) for i in range(5)]
                for k in range(6):
                    g = (0.5, 0.8, 1.0, 1.12, 1.2, 1.26)[k]
                    px = {}
                    for y in range(c):
                        for x in range(c):
                            q, lit = 0.0, 0.0
                            for lx, ly, lr in lumps:
                                dx, dy = (x - m - lx * g) / (lr * g), (y - m - ly * g) / (lr * g)
                                e = 1.0 - math.hypot(dx, dy)
                                if e > q:
                                    q, lit = e, -0.4 * dx - 0.9 * dy
                            if q <= 0:
                                continue
                            eat = (0, 0, 0.0, 0.34, 0.62, 0.84)[k]
                            if k >= 3 and (q > 1.0 - eat or dither(x, y) < (0.0, 0.0, 0.0, 0.12, 0.35, 0.6)[k]):
                                continue
                            s = 2.6 + lit * 1.5 + (dither(x, y) - 0.5) * 0.9 - (0, 0, 0, 0.4, 0.8, 1.2)[k]
                            px[x, y] = (ramp, max(1, min(4, round(s))))
                    row.append(px)
                rows.append(row)
        sheet(name, c, rows, names=PUFFS, variants=3)


# --- blasts --------------------------------------------------------------------------------------
def blast(ramp, R, seed):
    c = int(R * 2.6) | 1
    m = c // 2
    lobes = [(rnd(i, seed, 1) * 2 * math.pi, 0.35 + 0.5 * rnd(i, seed, 2), 0.35 + 0.25 * rnd(i, seed, 3)) for i in range(13)]
    row = []
    for k in range(9):
        t = k / 8.0
        px = {}
        spread = (0.25, 0.6, 0.85, 1.0, 1.08, 1.14, 1.18, 1.22, 1.25)[k]
        for y in range(c):
            for x in range(c):
                dx, dy = x - m, (y - m) + t * R * 0.18
                d = math.hypot(dx, dy) / R
                if k == 0:
                    # A white star first: four long points.
                    if min(abs(dx), abs(dy)) * 3.5 + max(abs(dx), abs(dy)) < R * 0.8:
                        px[x, y] = (ramp, 5)
                    continue
                q, lit = 0.0, 0.0
                for a, dist, lr in lobes:
                    lx, ly = math.cos(a) * dist * spread, math.sin(a) * dist * spread
                    e = 1.0 - math.hypot(dx / R - lx, dy / R - ly) / (lr * (0.8 + 0.4 * min(1.0, t * 2)))
                    if e > q:
                        q, lit = e, (ly - dy / R) / lr
                core = 1.0 - d / max(0.05, 0.75 * (1.0 - t * 0.9))
                q = max(q, core * 0.9)
                if q <= 0:
                    continue
                eat = max(0.0, (t - 0.3) * 1.35)
                if q > 1.0 - eat * 1.1 or (k > 5 and dither(x, y) < (t - 0.6) * 1.8):
                    continue
                age = t * 1.5 - q * 0.75 + d * 0.35
                if age < 0.05:
                    s = (ramp, 5)
                elif age < 0.3:
                    s = (ramp, 4)
                elif age < 0.55:
                    s = (ramp, 3)
                elif age < 0.75:
                    s = (ramp, 2)
                else:
                    s = ("smoke", max(1, min(4, 2 + round(lit * 1.5))))
                px[x, y] = s
        row.append(px)
    return c, row


def blasts():
    for name, R in (("boom_s", 13), ("boom_m", 21), ("boom_l", 32)):
        rows = []
        for i, ramp in enumerate(("fire", "cyan", "leaf", "purple", "gold", "pink")):
            c, row = blast(ramp, R, i + 3)
            rows.append(row)
        sheet(name, c, rows, names=["fire", "cyan", "leaf", "purple", "gold", "pink"])


# --- the crescent a blade leaves -------------------------------------------------------------------
def slashes():
    for name, R, W in (("slash_s", 21, 7.5), ("slash_l", 32, 12.0)):
        c = R * 2 + 5
        m = c // 2
        rows = []
        for ramp in ("steel", "red", "gold", "fire", "blue", "cyan", "orange"):
            for deg in DIRS:
                row = []
                a0, a1 = math.radians(deg - 125), math.radians(deg + 70)
                for k in range(7):
                    lead = a0 + (a1 - a0) * (0.34, 0.66, 0.9, 1.0, 1.0, 1.0, 1.0)[k]
                    tail = a0 + (a1 - a0) * (0.0, 0.04, 0.14, 0.28, 0.46, 0.64, 0.8)[k]
                    px = {}
                    for y in range(c):
                        for x in range(c):
                            dx, dy = x - m, y - m
                            d = math.hypot(dx, dy)
                            if d > R + 0.4 or d < R - W - 1:
                                continue
                            a = math.atan2(dy, dx)
                            while a < a0 - 0.3:
                                a += 2 * math.pi
                            while a > a0 - 0.3 + 2 * math.pi:
                                a -= 2 * math.pi
                            if a < tail or a > lead:
                                continue
                            u = (a - tail) / max(0.01, lead - tail)
                            thick = W * math.sin(math.pi * min(1.0, u * 0.86 + 0.02)) ** 0.8
                            depth = R - d
                            if depth > thick:
                                continue
                            v = depth / max(0.5, thick)
                            keep = min(1.0, u * 1.7 + 0.1) * (1.0, 1.0, 1.0, 0.85, 0.62, 0.42, 0.25)[k]
                            if dither(x, y) > keep + (0.35 if depth < 1.2 else 0.0):
                                continue
                            s = 5 if depth < 1.3 else 4 if v < 0.45 else 3 if v < 0.8 else 2
                            px[x, y] = (ramp, s)
                    row.append(px)
                rows.append(row)
        sheet(name, c, rows, names=["steel", "red", "gold", "fire", "blue", "cyan", "orange"], dirs=9)


# --- flashes and hits ----------------------------------------------------------------------------
def star(ramp, L, k):
    """A four-point glint, long points first in and last out."""
    c, m = 25, 12
    f = (0.55, 1.0, 0.85, 0.55, 0.3)[k]
    w = (1.6, 2.4, 1.6, 1.0, 0.5)[k]
    px = {}
    for y in range(c):
        for x in range(c):
            dx, dy = abs(x - m), abs(y - m)
            for u, v, n in ((dx, dy, 0.8), (dy, dx, 1.0)):
                R = L * f * n
                if v <= R and u <= w * (1.0 - v / max(1.0, R)) ** 1.2:
                    s = 5 if u < 0.6 and v < R * 0.7 else 4 if v < R * 0.8 else 3
                    px[x, y] = (ramp, max(s, px.get((x, y), (0, 0))[1]))
    return px


def flashes():
    R = ["white", "gold", "cyan", "purple", "pink", "leaf", "fire", "ice", "red"]
    sheet("star", 25, [[star(r, 12, k) for k in range(5)] for r in R], names=R)
    sheet("star_s", 25, [[star(r, 6.5, k) for k in range(5)] for r in R], names=R)
    rows = []
    for r in R:
        row = []
        for k in range(6):
            px, m = {}, 10
            rr = (2.0, 4.0, 6.0, 7.5, 8.6, 9.4)[k]
            n = 9
            for i in range(n):
                a = i * 2 * math.pi / n + 0.3
                x, y = m + rr * math.cos(a), m + rr * math.sin(a)
                size = (2, 2, 2, 1, 1, 0)[k] if i % 2 else (2, 1, 1, 1, 0, 0)[k]
                for j in range(size + 1):
                    px[round(x + j * math.cos(a)), round(y + j * math.sin(a))] = (r, (5, 5, 4, 4, 3, 2)[k])
            if k < 3:
                for y in range(21):
                    for x in range(21):
                        d = math.hypot(x - m, y - m)
                        if d < (3.4, 2.6, 1.4)[k]:
                            px[x, y] = (r, 5)
                        elif rr - 0.7 < d < rr + 0.5:
                            px.setdefault((x, y), (r, 4 if k < 2 else 3))
            row.append(px)
        rows.append(row)
    sheet("pop", 21, rows, names=R)
    for name, L, W in (("muzzle_s", 9, 3.0), ("muzzle_l", 17, 5.5)):
        c = L * 2 + 7
        m = c // 2
        rows = []
        for r in ("fire", "cyan", "leaf", "pink", "red", "purple"):
            for deg in DIRS:
                a = math.radians(deg)
                row = []
                for k in range(4):
                    px = {}
                    g = (0.75, 1.0, 0.7, 0.45)[k]
                    for y in range(c):
                        for x in range(c):
                            dx, dy = x - m, y - m
                            u, v = dx * math.cos(a) + dy * math.sin(a), -dx * math.sin(a) + dy * math.cos(a)
                            if u < -1:
                                continue
                            uu = u / (L * g)
                            # A leaf of flame with two side licks.
                            body = W * g * math.sin(math.pi * min(1.0, max(0.0, uu) ** 0.6)) if 0 <= uu <= 1 else (1.2 if -0.2 < uu < 0 else 0)
                            lick = abs(abs(v) - u * 0.9) < 0.8 * (1.0 - uu * 1.6) and u < L * 0.5 * g and k < 3
                            if abs(v) > body and not lick:
                                continue
                            if k == 3 and dither(x, y) > 0.6:
                                continue
                            h = abs(v) / max(0.6, body)
                            px[x, y] = (r, (5 if h < 0.5 and uu < 0.75 else 4 if h < 0.85 else 3) - (k > 1) - (k > 2))
                    row.append(px)
                rows.append(row)
        sheet(name, c, rows, names=["fire", "cyan", "leaf", "pink", "red", "purple"], dirs=9)


# --- shots: turned to their heading ---------------------------------------------------------------
def shots():
    S = {
        "arrow": [["r.........4.", "srqrsrsrs455", "r.........3."]],
        "longarrow": [["c.c...........4.", ".dsrsrsrsrsri455", "c.c...........3."]],
        "bullet": [["..ghij", "fghijj"], ["...ghj", ".fghij"]],
        "shell": [["f.3444.", "gh34455", "gh23345", "f.1222."], ["..3444.", "ih34455", "ih23345", "..1222."]],
        "bigshell": [["..34445..", "gh3444555", "hi3334455", "gh2233344", "..12222.."], [".g34445..", "hi3444555", "ij3334455", "hi2233344", ".g12222.."]],
        "stunshell": [["b.3444.", "cd34de5", "cd23de5", "b.1222."], ["..3444.", "ed34ed5", "ed23ed5", "..1222."]],
        "bolt": [["b...d..e", ".cddeede", "..b..c.."], ["...d...e", "bcdeedde", ".b..c..."], [".b....de", "..cdeede", "b..d.c.."]],
        "plasma": [[".g.hii..", "ghhijjji", ".ghijjji", "..ghii.."], ["..ghii..", ".ghijjji", "fghhijji", ".g.ghi.."]],
        "ray": [["..bcdddd..", "bcdeeeeeed", "..bcdddd.."], [".bcdddddc.", "abcdeeeeed", ".bcdddddc."]],
        "prism": [["...d...", "..ced..", "bcdeeed", "..bdc..", "...c..."], ["...e...", "..ded..", ".cdeeec", "..cec..", "...d..."]],
        "ringray": [["...cd..", "..ce.d.", ".bc..ed", "..cd.d.", "...cd.."], ["..cdd..", ".be..d.", ".bc..e.", ".bd..d.", "..ccd.."]],
        "orb": [["...c....", "..bcdd..", ".bcdeed.", "bcdeeeed", ".bcdeed.", "..bcdd..", "...c...."],
                ["........", "...cdd..", "bbcdeed.", ".cdeeeed", "bbcdeed.", "...cdd..", "........"],
                ["..b..d..", "...cdd..", "..cdeed.", "bcdeeeed", "..cdeed.", "...cdd..", "..b..d.."]],
        "dart": [["...bd....", "bcddeeee5", ".bccddee.", "...ab...."], ["...cd....", ".bcddeee5", "bbccddee.", "....a...."]],
        "rayred": [["..bcdddd..", "bcdeeeeeed", "..bcdddd.."], [".bcdddddc.", "abcdeeeeed", ".bcdddddc."]],
        "rayfire": [["..bcdddd..", "bcdeeeeeed", "..bcdddd.."], [".bcdddddc.", "abcdeeeeed", ".bcdddddc."]],
        "rocket": [["g.b...bb.", "hi3344bcc", "ij3445cdd", "hi2333bcc", "g.b...bb."], ["..b...bb.", "gh3344bcc", "hi3445cdd", "gh2333bcc", "..b...bb."]],
        "glob": [[".hi.", "hiij", "ghii", ".gh."], [".hhi.", "ghiij", ".ghh."]],
    }
    P = {"arrow": ["steel", "steel", "gold", "steel", "leather"], "longarrow": ["steel", "leaf", "gold", "steel", "wood"], "bullet": ["steel", "steel", "fire"],
         "shell": ["steel", "steel", "fire"], "bigshell": ["iron", "steel", "fire"], "stunshell": ["steel", "cyan", "fire"], "bolt": ["steel", "cyan"], "plasma": ["steel", "steel", "fire"],
         "ray": ["steel", "cyan"], "prism": ["steel", "pink"], "ringray": ["steel", "purple"], "orb": ["steel", "purple"], "dart": ["steel", "ice"], "rayred": ["steel", "red"], "rayfire": ["steel", "fire"], "rocket": ["steel", "red", "fire"], "glob": ["steel", "steel", "gold"]}
    solid = {"arrow", "longarrow", "shell", "bigshell", "stunshell", "dart", "rocket", "glob"}
    names, rows, m = [], [], 12
    for k, fr in S.items():
        names.append(k)
        tools = [Tool(r, P[k], ((max(len(x) for x in r) - 1) / 2.0, (len(r) - 1) / 2.0)) for r in fr]
        for deg in DIRS:
            row = []
            for i in range(3):
                px = tools[i % len(tools)].at((m, m), deg)
                row.append(lined(px) if k in solid else px)
            rows.append(row)
    sheet("shot", 25, rows, names=names, dirs=9)
    # Tumblers: eight turns of the same thing.
    T = {
        "bomb": ([".344..", "3445h.", "3bdb4.", "2ded4.", "2bdb3g", ".1223."], ["iron", "leaf", "gold"]),
        "grenade": ([".34h", "3445", "2cd4", "2bc3", "1223"], ["steel", "cyan", "gold"]),
        "dynamite": (["ghihih", "3bccd4", "3b#cd4", "3bccd3", "ghihig"], ["iron", "red", "gold"]),
        "vial": ([".34.", "3cd4", "3de4", "3cd3", ".22."], ["steel", "leaf"]),
        "pot": ([".hiij.", "ghiiij", "fghiih", ".fghh."], ["iron", "iron", "gold"]),
    }
    rows = []
    for k, (r, ramps) in T.items():
        t = Tool(r, ramps, ((len(r[0]) - 1) / 2.0, (len(r) - 1) / 2.0))
        rows.append([lined(t.at((8, 8), a * 45)) for a in range(8)])
    sheet("tumble", 17, rows, names=list(T))


# --- zombie bits ----------------------------------------------------------------------------------
def gore():
    B = {
        "head": ["2342..", "bcddd.", "bcdW#d", "bbcddd", ".bgbc."],
        "arm": ["lm....", ".mnncd", "..kmdd"],
        "leg": ["gbc..", ".bc..", ".bcd.", ".bcde"],
        "chest": ["lmnm.", "kmghm", "kgWgn", ".kgm."],
        "bone": ["W...W", ".WWW.", "W...W"],
    }
    rows = []
    for hair, shirt in (("dusk", "purple"), ("orange", "blue"), ("rot", "leather")):
        for k, r in B.items():
            t = Tool(r, [hair, "rot", "red", shirt], ((len(r[0]) - 1) / 2.0, (len(r) - 1) / 2.0))
            rows.append([lined(t.at((6, 6), a * 45)) for a in range(8)])
    sheet("gore", 13, rows, names=list(B), looks=3)


def save(name, out=os.path.join(OUT, "fx")):
    """Writes every sheet made since the last save, and their manifest `<name>.json`."""
    os.makedirs(out, exist_ok=True)
    for k, (im, _) in SHEETS.items():
        im.save(os.path.join(out, k + ".png"))
    with open(os.path.join(out, name + ".json"), "w") as f:
        json.dump({k: i for k, (_, i) in SHEETS.items()}, f, separators=(",", ":"))
        f.write("\n")
    print("%s effects: %d sheets" % (name, len(SHEETS)))
    SHEETS.clear()


def build_fx():
    for fn in (dusts, curls, puffs, blasts, slashes, flashes, shots, gore):
        fn()
