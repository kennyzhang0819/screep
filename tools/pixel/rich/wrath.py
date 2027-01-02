"""What the bosses throw at those far off (view/extras/wrath.gd): spikes of rock and of bone that break out of the ground, and Slag's lumps.

python -I tools/pixel/rich/wrath.py out.png     all of it, three times its size
"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import core, fx

core.RAMPS.update({
    "w_rock": ["#17120f", "#372c26", "#5d4d42", "#8d7866", "#bda78c", "#ead9b8"],
    "w_bone": ["#2b1a22", "#6d4a48", "#a98a72", "#dcc59d", "#f6e8c6", "#ffffff"],
    "w_crust": ["#0f0b10", "#251d24", "#40343a", "#625254", "#8a7670", "#bda898"],
    "w_heat": ["#3a0a10", "#8c1e10", "#dd4a10", "#ff8f22", "#ffd65c", "#fffbe2"],
})
CELL, FOOT = 47, 38
OUT = (.34, .82, 1, 1, 1, .97, .72, .4, .14)  # how much of a spike is out of the ground, frame by frame


def blade(px, foot, tip, wide, ramp, bow=0.0, seed=0):
    """One spike: a lit face, a ridge, a dark face, and nicks along them. `bow`: how far its middle is out of line."""
    rng = random.Random(seed)
    high = foot[1] - tip[1]
    notch = [rng.uniform(-.8, .8) for _ in range(8)]
    for j in range(high + 1):
        u = j / high  # 0 at the tip
        mid = tip[0] + (foot[0] - tip[0]) * u + bow * math.sin(math.pi * u)
        w = max(.4, wide * u ** .8 + notch[int(u * 7)] * (u > .2))
        ridge = mid - w * .1 + notch[int(u * 7)] * .5
        for x in range(round(mid - w), round(mid + w) + 1):
            if x < ridge - 1.2:
                s = 4 if x < mid - w * .55 and (j + seed) % 7 else 3
            elif x <= ridge:
                s = 5 if u < .7 and (j * 3 + seed) % 11 < 8 else 4
            else:
                s = 2 if x < ridge + w * .55 else 1
            if u > .8:
                s = max(1, s - 1)
            px[x, tip[1] + j] = (ramp, s)


def cluster(kind, v):
    """A great one with its two small ones, the small in front."""
    px = {}
    if kind == "rock":
        big, left, right = ((1, 27, 6), (-9, 14, 4), (8, 17, 4.4)), ((-2, 30, 6.4), (-10, 17, 4.2), (7, 12, 3.8)), ((0, 25, 6.6), (-8, 18, 4.2), (9, 14, 4))
        lot = (big, left, right)[v]
        for n, (dx, h, w) in enumerate(lot):
            lean = (0, -5, 5)[n] + (1, -2, 2)[v]
            one = {}
            blade(one, (23 + dx * .6, FOOT + (0, 2, 1)[n]), (round(23 + dx + lean), FOOT - h), w, "w_rock", 0, v * 3 + n)
            px.update(fx.lined(one))
    else:
        lot = (((0, 31, 3.9, 4), (-7, 15, 2.7, -2), (6, 18, 2.9, 2)), ((-1, 28, 4, -4), (-7, 18, 2.8, -3), (7, 13, 2.6, 2)), ((1, 33, 3.8, 3), (-6, 13, 2.6, -2), (7, 20, 2.9, 3)))[v]
        for n, (dx, h, w, bow) in enumerate(lot):
            one = {}
            blade(one, (23 + dx * .7, FOOT + (0, 2, 1)[n]), (round(23 + dx * 1.5 - bow), FOOT - h), w, "w_bone", bow, v * 5 + n)
            px.update(fx.lined(one))
    return px


def risen(px, k):
    """So much of it is out: the rest is still in the ground, which hides it."""
    low = round((1 - k) * 36)
    return {(x, y + low): c for (x, y), c in px.items() if y + low <= FOOT + 2 - (abs(x - 23) // 6)}


def lump(i, r=13.2, c=39):
    """Crust that has cracked, turning: what is inside shows between the plates."""
    px, m, a = {}, c // 2, i * math.pi / 4
    seeds = [(r * .8 * math.cos(t), r * .8 * math.sin(t)) for t in (.2, 1.3, 2.5, 3.6, 4.9)] + [(0, 1)]
    for y in range(c):
        for x in range(c):
            dx, dy = x - m, y - m
            u, v = dx * math.cos(a) + dy * math.sin(a), -dx * math.sin(a) + dy * math.cos(a)
            edge = r + 1.1 * math.sin(3 * math.atan2(v, u) + 1) + .7 * math.sin(7 * math.atan2(v, u))
            d = math.hypot(dx, dy)
            if d > edge:
                continue
            near = sorted(math.hypot(u - p, v - q) for p, q in seeds)
            crack = near[1] - near[0]
            if crack < r * .27:
                k = crack / r
                px[x, y] = ("w_heat", 5 if k < .05 else 4 if k < .12 else 3 if k < .19 else 2)
            else:
                light = (-dx - dy * 1.3) / r
                px[x, y] = ("w_crust", max(1, min(5, round(2.6 + 1.7 * light))))
    return fx.lined(px)


def burst(i, n=8, R=25, c=91):
    """Where a lump lands: it splits, a crown of fire opens as far as it hurts, and the plates of its crust fly on."""
    px, m, t = {}, c // 2, (i + .6) / n
    out = R * (1 - (1 - min(1, t * 1.5)) ** 2)
    deep = R * (.95 - 1.05 * t)
    for y in range(c):
        for x in range(c):
            dx, dy = x - m, y - m
            a = math.atan2(dy, dx)
            d = math.hypot(dx, dy)
            edge = out + 3.4 * math.sin(9 * a + i * .5) * min(1, t * 3) + 1.6 * math.sin(17 * a - i)
            if d > edge or d < edge - deep:
                continue
            u = (edge - d) / max(1, deep)
            if t > .55 and (x * 3 + y * 5 + i) % 7 < (t - .5) * 12:
                continue
            s = 1 if u < .1 else 2 if u < .24 else 3 if u < .42 else 4 if u < .68 else 5
            px[x, y] = ("w_heat", max(1, s - (t > .5) - (t > .75)))
    rng = random.Random(4)
    for k in range(11):
        a, far, big = k * math.tau / 11 + rng.uniform(-.2, .2), rng.uniform(.8, 1.35), rng.choice((2, 3, 3, 4))
        x0, y0 = m + math.cos(a) * out * far, m + math.sin(a) * out * far - 11 * math.sin(math.pi * min(1, t * 1.1)) * far
        if t > .9 and k % 2:
            continue
        bit = {(round(x0) + p, round(y0) + q): ("w_crust", 4 if q == 0 else 2) for p in range(big) for q in range(max(2, big - 1))}
        bit[round(x0), round(y0) + 1] = ("w_heat", 4)
        px.update(fx.lined(bit))
    return px


def build_fx():
    for kind in ("rock", "bone"):
        fx.sheet("spike_" + kind, CELL, [[risen(cluster(kind, v), k) for k in OUT] for v in range(3)], names=["a", "b", "c"])
    fx.sheet("slag_lump", 39, [[lump(i) for i in range(8)]], names=["lump"])
    fx.sheet("slag_burst", 91, [[burst(i) for i in range(8)]], names=["burst"])


# --- their icons ---

def _put(f, px):
    for (x, y), (ramp, s) in px.items():
        if 1 <= x <= 14 and 1 <= y <= 14:
            f.dot(ramp, s, (x, y))


def _spikes(ramp, lot):
    def draw(f):
        for n, (x, low, high, wide, lean) in enumerate(lot):
            px = {}
            blade(px, (x, low), (x + lean, low - high), wide, ramp, 0, n)
            _put(f, fx.lined(px))
    return draw


def _lump(f):
    _put(f, {(x + 2, y - 1): c for (x, y), c in lump(1, 4.2, 13).items()})
    for n, q in enumerate([(4, 9), (3, 10), (5, 11), (2, 12), (3, 12), (1, 14), (2, 14)]):
        f.dot("w_heat", (4, 3, 4, 3, 2, 2, 1)[n], q)


def _beam(f):
    for x in range(1, 15):
        mid = 12.5 - x * .72
        for y in range(1, 15):
            d = abs(y - mid)
            if d < 3.2:
                f.dot("w_heat", 5 if d < .8 else 4 if d < 1.5 else 3 if d < 2.3 else 2, (x, y))


def build():
    from icons import icon
    icon("icon_fissure", _spikes("w_rock", ((3, 13, 5, 1.6, 1), (7, 13, 8, 2, 1), (11, 13, 11, 2.3, 1))))
    icon("icon_spiral", _spikes("w_bone", ((8, 6, 4, 1, 1), (4, 9, 6, 1.4, -1), (12, 10, 6, 1.4, 1), (8, 14, 8, 1.8, -1))))
    icon("icon_lobs", _lump)
    icon("icon_swathe", _beam)


if __name__ == "__main__":
    from PIL import Image
    build_fx()
    ims = [im for im, _ in fx.SHEETS.values()]
    out = Image.new("RGBA", (max(i.width for i in ims), sum(i.height for i in ims)), (62, 52, 46, 255))
    y = 0
    for im in ims:
        out.alpha_composite(im, (0, y))
        y += im.height
    out.resize((out.width * 3, out.height * 3), 0).save(sys.argv[1])
