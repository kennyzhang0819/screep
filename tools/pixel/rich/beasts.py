"""The Beasts pack: war-beasts bred for the fight. A path is its base creature with another hide, other
bones and other gear.

Three rigs: Quad (four jointed legs, a body that is one turned piece, neck, head, tail), Flyer (a body
hung between beating wings) and hand-posed ones (toad, croc, nest, titan). Volumes are `mass`: circles
and ovals melted into one lit form; heads and gear are ASCII pieces.
"""
import math
import core, fx
from core import Fig, Tool, PACK, INK, rnd, brush, Stamp, sunk
from kit import carve, fang, plate, socket, stroke, tuft

core.RAMPS.update({
    "beast_lion":  ["#3c1c0b", "#7c4213", "#b9741f", "#e3a53a", "#f8d473", "#fff3bf"],
    "beast_mane":  ["#2d0a12", "#5e1520", "#962524", "#cf4a2c", "#f58a48", "#ffd08a"],
    "beast_mane2": ["#1d0b14", "#3d1420", "#66202a", "#983430", "#cc5c40", "#f29a66"],
    "beast_brow":  ["#2b130c", "#5b3018", "#8d5226", "#b97638", "#dda25e", "#f5d3a0"],
    "beast_maw":   ["#2a0712", "#5f1020", "#a11f2c", "#dc4638", "#ff8f62", "#ffd9b0"],
    "beast_ash":   ["#1d1a2a", "#413d50", "#706a7c", "#a59da6", "#dcd3cc", "#fdf7e8"],
    "beast_rust":  ["#34110f", "#6e2518", "#ab4320", "#e07030", "#fba95a", "#ffe0a8"],
    "beast_umber": ["#26121a", "#552b1f", "#894a28", "#ba743b", "#e4a660", "#fbdb9e"],
    "beast_moor":  ["#1d1518", "#403033", "#69534f", "#947c6e", "#c2ac95", "#ecdfc5"],
    "beast_shell": ["#16141b", "#34313a", "#57535d", "#847e87", "#b7b0b1", "#e9e2d8"],
    "beast_ochre": ["#351d10", "#6e4418", "#a87024", "#dba33e", "#f8d474", "#fff4c0"],
    "beast_fury":  ["#3c0a10", "#8a1820", "#dc3a26", "#ff7e40", "#ffc884", "#fff6de"],
    "beast_bile":  ["#3a2a08", "#7c580c", "#c48e18", "#efc83c", "#fcee92", "#ffffe6"],
    "beast_wine":  ["#2a0c1c", "#5c1a2d", "#972d3a", "#cf4f48", "#f2946c", "#ffd9ac"],
    "beast_coal":  ["#110e17", "#272430", "#423d4e", "#67606f", "#9a9298", "#d6ccc8"],
    "beast_sand":  ["#472c1a", "#8a5f30", "#c4954a", "#e9c574", "#fbe8ac", "#fffce4"],
    "beast_hide":  ["#241a22", "#4c3d42", "#7a6766", "#aa9488", "#d8c6ae", "#f7eed4"],
    "beast_drake": ["#25091c", "#611530", "#a5283a", "#e24f3f", "#ff9b66", "#ffe3b6"],
    "beast_ember": ["#360d14", "#75201a", "#bb4619", "#ef8730", "#ffc75f", "#fff2be"],
    "beast_cream": ["#392f42", "#7f6e78", "#b7a5a6", "#e2d6c8", "#faf5e6", "#ffffff"],
})
BONE, EYE = "bone", "beast_amber"


# =================================================================================================
# TEXTURES: what a hide is made of, fixed to the beast and not to the ground.
# =================================================================================================

def furry(seed=0, deep=1.0):
    """Tufts: short strokes falling back and down, each a light pixel over a dark one."""
    def tex(x, y):
        r = y // 3
        u = (x + y + (r * 5) + seed) % 7
        q = rnd(x // 3, r, seed + 3)
        if u == 0 and q > 0.25:
            return -deep
        if u == 1 and y % 3 != 2 and q > 0.45:
            return 0.8
        return 0.0
    return tex


def hide(seed=0):
    """Thick skin: a few folds and nicks, else smooth."""
    def tex(x, y):
        q = rnd(x // 2, y // 2, seed + 11)
        return -0.8 if q < 0.09 else 0.6 if q > 0.93 else 0.0
    return tex


def pocked(x, y):
    """The skin of something huge: folds, warts and old scars, all small."""
    q = rnd(x // 3, y // 2, 17)
    if q < 0.10:
        return -0.9 if (x + y) % 2 or q < 0.05 else 0.0
    if q > 0.93 and x % 3 == 1:
        return 0.9 if y % 2 == 0 else -0.9
    return 0.0


def scaly(seed=0, w=3, h=2):
    def tex(x, y):
        r = y // h
        u = (x + (r % 2) * (w // 2 + w % 2)) % w
        return -0.7 if (y % h == h - 1 and u != 1) else 0.5 if u == 1 and y % h == 0 else 0.0
    return tex


def banded(w=4, slope=0.4):
    """Overlapping plates: each lit at its leading edge, dark where it goes under the next."""
    def tex(x, y):
        u = (x + int(y * slope)) % w
        return -1.3 if u == 0 else 0.8 if u == 1 else 0.0
    return tex


# =================================================================================================
# FORMS
# =================================================================================================

@brush(blobs="blobs", org="by", clip="where")
def mass(f, blobs, ramp, tex=None, lo=1, hi=4, rim=True, bias=0.0, org=(0, 0), side=0.16, clip=None):
    """Ovals (x, y, rx, ry) melted into one body, lit from above and a little ahead."""
    cells = {}
    x0, x1 = min(b[0] - b[2] for b in blobs), max(b[0] + b[2] for b in blobs)
    y0, y1 = min(b[1] - b[3] for b in blobs), max(b[1] + b[3] for b in blobs)
    if tex is None and min(max(b[2] for b in blobs), max(b[3] for b in blobs)) >= 8:
        tex, org = pocked, (round(x0), round(y0))  # nothing this big is smooth
    for y in range(int(y0 - 1), int(y1 + 2)):
        for x in range(int(x0 - 1), int(x1 + 2)):
            W = U = V = Z = 0.0
            for cx, cy, rx, ry in blobs:
                u, v = (x - cx) / rx, (y - cy) / ry
                q = 1.0 - u * u - v * v
                if q < 0:
                    continue
                z = math.sqrt(q)
                w = math.exp(min(30.0, z * min(rx, ry) * 1.1)) * (z + 0.05)
                W += w; U += u * w; V += v * w; Z += z * w
            if W == 0 or (clip and not clip(x, y)):
                continue
            s = max(0.0, min(1.0, 0.42 + side * U / W - 0.5 * V / W + 0.22 * Z / W + bias))
            t = tex(x - org[0], y - org[1]) if tex else 0.0
            cells[x, y] = (ramp, max(lo, min(hi, round(s * (hi - lo) + lo + t))))
    f.paint(cells, rim)
    return cells


def along(pts, radii, squash=1.0):
    """Circles strung along a line, for limbs, necks and tails."""
    out = []
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) * 1.5))
        for j in range(n + (i == len(pts) - 2)):
            k = j / n
            r = radii[i] + (radii[i + 1] - radii[i]) * k
            out.append((a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, max(0.6, r), max(0.6, r * squash)))
    return out


def tube(f, pts, radii, ramp, tex=None, dark=0, rim=True, org=(0, 0), hi=4):
    return mass(f, along(pts, radii), ramp, tex, 1, max(2, hi - dark), rim, -0.16 * dark, org, 0.3)


def ik(a, b, l1, l2, bend):
    """The middle joint of a two-bone limb from a to b; bend 1 pushes it forward, -1 back."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    d = max(0.01, math.hypot(dx, dy))
    ux, uy = dx / d, dy / d
    d = min(d, l1 + l2 - 0.01)
    m = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
    h = math.sqrt(max(0.0, l1 * l1 - m * m)) * bend
    return (a[0] + ux * m + uy * h, a[1] + uy * m - ux * h)


def poly(pts, fn):
    """Every pixel inside a polygon: {(x, y): fn(x, y)} (None leaves it out)."""
    out = {}
    ys = [p[1] for p in pts]
    for y in range(math.floor(min(ys)), math.ceil(max(ys)) + 1):
        xs = []
        for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
            if (ay <= y) != (by <= y):
                xs.append(ax + (y - ay) * (bx - ax) / (by - ay))
        xs.sort()
        for a, b in zip(xs[::2], xs[1::2]):
            for x in range(math.ceil(a - 0.3), math.floor(b + 0.3) + 1):
                c = fn(x, y)
                if c is not None:
                    out[x, y] = c
    return Stamp(out, (poly, pts, fn))


def line(a, b):
    n = max(1, int(max(abs(b[0] - a[0]), abs(b[1] - a[1])) + 0.5))
    return [(round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n)) for i in range(n + 1)]


class Piece(Tool):
    """A painted figure that turns as one thing about `grip`."""

    def __init__(self, px, grip, eye=()):
        self.px, self.grip, self.tip, self.grip2, self.eye = dict(px), grip, grip, None, eye
        self.src = getattr(px, "fig", None)


def native(fn, grip):
    """A part drawn at the size it will have in the game; `grip` is the joint, in those pixels."""
    p = piece(fn, grip)
    p.native = True
    return p


def piece(fn, grip, eye=()):
    f = Fig()
    fn(f)
    return Piece(f.px, grip, eye)


@brush(base="pt", tip="pt", w="size")
def spike(f, base, tip, w, ramp=BONE, rim=True, hi=5):
    """A horn, tusk or spine: thick at the base, lit along its upper edge, white at the point."""
    cells = {}
    dx, dy = tip[0] - base[0], tip[1] - base[1]
    L = max(1.0, math.hypot(dx, dy))
    nx, ny = -dy / L, dx / L
    if ny > 0:
        nx, ny = -nx, -ny
    for y in range(int(min(base[1], tip[1]) - w - 1), int(max(base[1], tip[1]) + w + 2)):
        for x in range(int(min(base[0], tip[0]) - w - 1), int(max(base[0], tip[0]) + w + 2)):
            px, py = x - base[0], y - base[1]
            u = (px * dx + py * dy) / (L * L)
            v = px * nx + py * ny
            half = w / 2.0 * (1.0 - u) + 0.32
            if -0.02 <= u <= 1.04 and abs(v) <= half:
                s = 2 + 2 * u + (1.0 if v > 0.1 * half else 0.0 if v > -0.5 * half else -1.0)
                cells[x, y] = (ramp, max(1, min(hi, round(s))))
    f.paint(cells, rim)


@brush(pts="pts", w="size")
def curve(f, pts, w, ramp=BONE, rim=True):
    """A bent horn or tusk through three points."""
    a, b, c = pts
    cells = {}
    n = 24
    for i in range(n + 1):
        k = i / n
        x = a[0] * (1 - k) ** 2 + 2 * b[0] * k * (1 - k) + c[0] * k * k
        y = a[1] * (1 - k) ** 2 + 2 * b[1] * k * (1 - k) + c[1] * k * k
        r = w / 2.0 * (1.0 - k * 0.85)
        for yy in range(int(y - r - 1), int(y + r + 2)):
            for xx in range(int(x - r - 1), int(x + r + 2)):
                if math.hypot(xx - x, yy - y) <= max(0.55, r):
                    s = 2 + 2.4 * k + (1 if yy < y - 0.2 * r else -1 if yy > y + 0.4 * r and r > 0.9 else 0)
                    cells[xx, yy] = (ramp, max(cells.get((xx, yy), (0, 1))[1], max(1, min(5, round(s)))))
    f.paint(cells, rim)


def sac(f, x, y, r, ramp=EYE, t=0.0):
    """A lit blister that swells and dims."""
    s = math.sin(2 * math.pi * t)
    f.ball(x, y, r + 0.25 * s, r + 0.25 * s, ramp, lo=2, hi=4 if s < 0.2 else 5)
    f.dot(ramp, 5, (round(x), round(y - r * 0.3)))


def flag(ramp, x, y, h=16, w=8, mark="gold"):
    """A war standard on the back: `x, y` is the foot of its pole."""
    def fn(f, t):
        f.dot("iron", 3, *[(x, y - i) for i in range(h)])
        f.dot("iron", 4, *[(x + 1, y - i) for i in range(h)])
        f.dot("gold", 4, (x - 1, y - h), (x, y - h - 1), (x + 1, y - h - 1), (x + 2, y - h))
        for j in range(w + 1):
            for i in range(w):
                wv = round(math.sin(2 * math.pi * t - i * 0.7) * (0.9 if i > 2 else 0.4))
                if j == w and i % 3 == 1:
                    continue
                fold = math.cos(2 * math.pi * t - i * 0.7)
                f.dot(ramp, 4 if fold > 0.55 else 2 if fold < -0.55 else 3, (x - 1 - i, y - h + 1 + j + wv))
        for i, j in ((3, 2), (4, 2), (5, 2), (4, 3), (3, 4), (4, 4), (5, 4), (4, 5)):
            wv = round(math.sin(2 * math.pi * t - i * 0.7) * (0.9 if i > 2 else 0.4))
            f.dot(mark, 4 if j < 4 else 3, (x - 1 - i, y - h + 1 + j + wv))
    return fn


SKULL = ["  344 ", " 34445", "3444#4", " 34444", "  334 "]  # a trophy, side on


# =================================================================================================
# THE FOUR-LEGGED RIG
# =================================================================================================

class P:
    """A pose. d: body offset. pitch: body turned about the hips. feet: near hind, near fore, far hind, far
    fore as (x, lift) from where each stands. head: (dx, dy, degrees) from rest. mouth: which head. t: clock."""

    def __init__(self, d=(0, 0), pitch=0.0, feet=None, head=(0, 0, 0), mouth="shut", t=0.0, tail=0.0, **kw):
        self.d, self.pitch, self.feet, self.head, self.mouth, self.t, self.tail = d, pitch, feet or ((0, 0),) * 4, head, mouth, t, tail
        self.kw = kw


class Quad:
    n, foot, cell = 24, 22, 64
    hip, sho = (4, 13), (15, 12)     # joints of the near legs
    far = (2.5, -1)                  # how far the far pair stands off
    hind, fore = (6.0, 5.0), (5.5, 5.0)  # bone lengths
    hr, fr = (3.4, 1.9, 1.2), (2.8, 1.6, 1.2)  # thickness at hip, knee, ankle
    hock = (-1.8, -3.2)              # ankle above the toes
    wrist = (-0.5, -2.6)
    stand = (-1.0, 0.5)              # feet from under the joints
    leg, claw = "beast_ash", BONE
    pad = 2                          # half the width of a pillar foot
    step, lift, bob = 4.6, 3.0, 1
    phases = (0.0, 0.5, 0.5, 0.0)    # near hind, near fore, far hind, far fore
    neck, neck_r, neck_ramp = (17, 9), (4.5, 3.5), None
    head0 = (19, 8)                  # the head's joint at rest
    tex = None

    def __init__(self, **kw):
        for k, v in kw.items():
            setattr(self, k, v)
        self._body = {}

    # A subclass or a path supplies these.
    def body(self, f, t): pass
    def tail_(self, f, at, p): pass
    def head(self, mouth, t): return None
    def under(self, f, J, p): pass
    def over(self, f, J, p):
        for q in self.caps:
            self.cap(f, J, *q)

    caps = ()  # plates over the near haunch and shoulder: (joint, dx, dy, rx, ry, ramp, trim, texture)

    def cap(self, f, J, at, dx, dy, rx, ry, ramp, trim=None, tex=None):
        x, y = J(getattr(self, at))
        x, y = round(x) + dx, round(y) + dy
        cells = mass(f, [(x, y, rx, ry)], ramp, tex, hi=5, bias=0.06, org=(round(x), round(y)), clip=lambda u, v: v <= y + ry * 0.45)
        if trim:
            low = {}
            for u, v in cells:
                low[u] = max(low.get(u, -99), v)
            for u, v in low.items():
                f.dot(trim, 3 if (u - round(x)) % 3 else 5, (u, v))

    def paw(self, f, x, y, dark, lift):
        """Toes and claws; x, y is the ankle's ground point."""
        x, y = round(x), round(y)
        c = {}
        for i, s in ((-1, 2), (0, 3), (1, 3), (2, 4)):
            c[x + i, y] = (self.leg, max(1, s - dark))
        for i, s in ((0, 3), (1, 4)):
            c[x + i, y - 1] = (self.leg, max(1, s - dark))
        f.paint(c)
        f.dot(self.claw, 4 - dark, (x + 3, y)); f.dot(self.claw, 3 - dark, (x + 1, y))

    def toes(self, f, x, y, dark, nail):
        """A round pillar foot with nails."""
        x, y = round(x), round(y)
        w = self.pad
        c = {}
        for j, half in ((-1, w - 1), (0, w), (1, w)):
            for i in range(-half, half + 1):
                c[x + i, y + j] = (self.leg, max(1, (3 if j < 1 else 2) + (i > 0) - (i < -1) - dark))
        f.paint(c)
        for i in range(-w + 1, w + 1, 2):
            f.dot(nail, 4 - dark, (x + i, y + 1)); f.dot(nail, 5 - dark, (x + i, y)) if i == w - 1 else None

    def limb(self, f, a, foot, lens, radii, ankle, bend, dark, lift, over=None):
        fx, fy = foot
        an = (fx + ankle[0] - lift * 0.35, fy + ankle[1] + lift * 0.25)
        kn = ik(a, an, lens[0], lens[1], bend)
        tube(f, [an, (fx, fy - 0.6)], (radii[2], radii[2]), self.leg, None, dark)
        tube(f, [a, kn, an], radii, self.leg, self.tex if not dark else None, dark, org=(round(a[0]), round(a[1])))
        self.paw(f, fx, fy, dark, lift)
        return kn, an

    def joints(self, p):
        """Where the joints are once the body has moved and pitched about the hips."""
        a = math.radians(p.pitch)
        def turn(q):
            x, y = q[0] - self.hip[0], q[1] - self.hip[1]
            return (self.hip[0] + p.d[0] + x * math.cos(a) - y * math.sin(a), self.hip[1] + p.d[1] + x * math.sin(a) + y * math.cos(a))
        return turn

    def legs(self, f, p, J, far):
        dx, dy = self.far if far else (0, 0)
        dark = 1 if far else 0
        i = 2 if far else 0
        for which, base, lens, radii, ankle, bend, st, k in ((0, self.hip, self.hind, self.hr, self.hock, 1, self.stand[0], i), (1, self.sho, self.fore, self.fr, self.wrist, -1, self.stand[1], i + 1)):
            raised = p.kw.get("paw2" if far else "paw") if which else None
            a = J((base[0] + dx, base[1] + dy))
            if raised:
                if not far:
                    continue
                self.strike(f, J, raised, dark, (dx, dy))
                continue
            q = p.feet[k]
            self.limb(f, a, (base[0] + dx + st + q[0], self.foot + dy - q[1]), lens, radii, ankle, bend, dark, q[1])

    def strike(self, f, J, raised, dark, off=(0, 0)):
        a = J((self.sho[0] + off[0], self.sho[1] + off[1]))
        w = (a[0] + raised[0], a[1] + raised[1])
        l = max(self.fore[0], math.hypot(raised[0], raised[1]) / 2.0 + 0.2)
        el = ik(a, w, l, l, raised[2] if len(raised) > 2 else -1)
        tube(f, [a, el, w], self.fr[:2] + (self.fr[2] + 0.4,), self.leg, self.tex if not dark else None, dark, org=(round(a[0]), round(a[1])))
        self.strike_paw(f, w, el, dark)

    def strike_paw(self, f, w, el, dark):
        """An open paw at the end of a raised foreleg, claws spread along the way it points."""
        a = math.atan2(w[1] - el[1], w[0] - el[0])
        x, y = w
        r = self.fr[2] + 1.0
        for s in (-0.75, -0.1, 0.55):
            spike(f, (x + r * 0.7 * math.cos(a + s), y + r * 0.7 * math.sin(a + s)), (x + (r + 4) * math.cos(a + s * 0.6 + 0.3), y + (r + 4) * math.sin(a + s * 0.6 + 0.3)), 2.4, self.claw)
        f.ball(x, y, r, r * 0.95, self.leg, lo=1, hi=4 - dark)

    def draw(self, p):
        f = Fig()
        J = self.joints(p)
        self.tail_(f, J(self.rump), p)
        self.legs(f, p, J, True)
        self.under(f, J, p)
        key = round(p.t * 16) % 16
        if key not in self._body:
            self._body[key] = piece(lambda g: self.body(g, p.t), self.hip)
        if self._body[key].px:
            f.paint(self._body[key].at((self.hip[0] + round(p.d[0]), self.hip[1] + round(p.d[1])), p.pitch))
        h = J(self.head0)
        h = (h[0] + p.head[0], h[1] + p.head[1])
        nk = J(self.neck)
        if self.neck_ramp:
            tube(f, [nk, h], self.neck_r, self.neck_ramp, self.tex, org=(round(nk[0]), round(nk[1])))
        if p.kw.get("head_first"):
            f.paint(self.head(p.mouth, p.t).at((round(h[0]), round(h[1])), p.head[2]))
        self.legs(f, p, J, False)
        self.over(f, J, p)
        if not p.kw.get("head_first"):
            hd = self.head(p.mouth, p.t)
            f.paint(hd.at((round(h[0]), round(h[1])), p.head[2]))
        if p.kw.get("paw"):
            self.strike(f, J, p.kw["paw"], 0)
        return f

    # --- walking ---
    def feet(self, k):
        out = []
        for i, ph in enumerate(self.phases):
            q = (k + ph) % 1.0
            if q < 0.55:
                out.append((self.step * (1 - 2 * q / 0.55), 0))
            else:
                s = (q - 0.55) / 0.45
                out.append((self.step * (2 * s - 1), self.lift * math.sin(math.pi * s)))
        return tuple(out)

    def walk(self, n=8):
        out = []
        for i in range(n):
            k = i / n
            up = -self.bob if math.cos(4 * math.pi * k + 0.6) < 0 else 0
            nod = round(math.sin(4 * math.pi * k) * 0.6)
            out.append(self.draw(P(d=(0, up), feet=self.feet(k), head=(0, nod, 0), t=k, tail=math.sin(2 * math.pi * k))))
        return out

    def bound(self, n=8):
        """A gallop: hind pair drives, fore pair reaches, the back flexing between them."""
        out = []
        for i in range(n):
            k = i / n
            s = math.sin(2 * math.pi * k)
            up = -2 if s > 0.5 else -1 if s > -0.3 else 0
            out.append(self.draw(P(d=(0, up), pitch=-5.0 * math.cos(2 * math.pi * k), feet=self.feet(k), head=(round(s * 0.8), 0, 0), t=k, tail=s)))
        return out

    def idle(self):
        q = []
        for i in range(4):
            q.append(self.draw(P(d=(0, 1 if i in (1, 2) else 0), head=(0, 1 if i in (2, 3) else 0, 0), t=i / 4.0, tail=math.sin(math.pi * i / 2.0))))
        return q


def add(b, kind, A, tip, **m):
    PACK.add(kind, b.n, b.cell, A, tip, **m)


# =================================================================================================
# WOLVES
# =================================================================================================

# 0-5 hide, a-e bone, f-j eyes, k-o mouth, p-t mane.
WOLF_SHUT = [
    " 4  4      ",
    " 34 34     ",
    "p233445    ",
    "qr2344445  ",
    "qr23344445#",
    " q12211111 ",
    "   1223W3  ",
]
WOLF_OPEN = [
    " 4  4     ",
    " 34 34  45",
    "p23344444#",
    "qr23444443",
    "qr2331111W",
    " q12kllk  ",
    "  112kkl W",
    "   1122333",
    "     1122 ",
]


class Small(Quad):
    """A light runner: thin legs, two-pixel feet, a head as big as its chest."""
    n, foot, cell = 18, 16, 48
    hip, sho = (4, 9.5), (11, 9)
    far = (1.6, -1)
    hind, fore = (4.2, 3.6), (3.6, 3.4)
    hr, fr = (2.2, 1.3, 0.8), (1.8, 1.1, 0.8)
    hock, wrist = (-1.2, -2.2), (-0.3, -1.8)
    stand = (-0.6, 0.4)
    step, lift = 4.0, 2.4
    phases = (0.0, 0.52, 0.12, 0.62)
    neck, head0 = (12, 6.5), (13, 6)

    def paw(self, f, x, y, dark, lift):
        x, y = round(x), round(y)
        f.paint({(x + i, y): (self.leg, s - dark) for i, s in ((0, 3), (1, 4))})
        f.dot(self.claw, 4 - dark, (x + 2, y))


class Wolf(Small):
    rump = (1, 8)
    hide_, bone, eye, mane = "beast_ash", BONE, EYE, "beast_coal"
    tex = staticmethod(furry())
    shut, open_ = WOLF_SHUT, WOLF_OPEN
    neck_ramp, neck_r = "beast_coal", (3.0, 2.4)
    spines = ((4, 6, 3), (8, 5, 4))
    tail_r = (1.0, 1.4, 1.2, 0.6)

    def body(self, f, t):
        mass(f, [(3.4, 9, 3.2, 3.2), (7, 8.6, 3.6, 2.6), (10.6, 8.4, 3.6, 4.0)], self.hide_, self.tex)
        mass(f, [(10.6, 5.8, 3.2, 2.4), (7, 6.2, 2.4, 1.4)], self.mane, self.tex, rim=False)
        for x, y, h in self.spines:
            spike(f, (x + 1, y + 1), (x - 1.5, y - h), 2.2, self.bone)
        self.gear(f, t)

    def gear(self, f, t): pass

    def tail_(self, f, at, p):
        x, y = at
        s = p.tail
        tube(f, [(x + 1, y), (x - 2, y - 0.6 + s * 0.5), (x - 4.6, y + 0.4 + s * 1.2), (x - 7, y - 1 + s * 1.8)], self.tail_r, self.hide_, self.tex, org=(round(x), round(y)))

    def head(self, mouth, t):
        if mouth not in self._body:
            rows = self.shut if mouth == "shut" else self.open_
            self._body[mouth] = Tool(rows, [self.hide_, self.bone, self.eye, "red", self.mane], (2, 4), eye=(5, 3 if mouth == "shut" else 2, "beast"))
        return self._body[mouth]


class AlphaWolf(Wolf):
    """The leader: black hide, a red ruff, horns, an iron yoke and a standard over it."""
    n, foot, cell = 20, 18, 52
    hip, sho, rump, neck, head0 = (4, 11), (12, 10.5), (1, 9.5), (13, 8), (14, 7.4)
    hind, fore = (4.6, 4.0), (4.0, 3.8)
    hr, fr = (2.6, 1.5, 0.9), (2.2, 1.3, 0.9)
    hide_, mane, neck_ramp, leg = "beast_coal", "red", "red", "beast_coal"
    shut = ["  dd4     "] + WOLF_SHUT[1:]
    open_ = ["  dd4     "] + WOLF_OPEN[1:]

    def body(self, f, t):
        flag("red", 6, 8, 13, 6)(f, t)
        mass(f, [(3.6, 10.4, 3.6, 3.7), (7.6, 10, 4, 3.0), (11.6, 9.8, 4.0, 4.5)], self.hide_, self.tex)
        mass(f, [(11.8, 7, 3.6, 2.8)], self.mane, self.tex, rim=False)
        f.g(6, 8, ["3h4", "2g3", "2h3", "123"], "iron", "steel", "gold", rim=True)


class SwiftWolf(Wolf):
    """All leg: a rust hide, a blade at the shoulder and a tail that burns teal."""
    hide_, mane, neck_ramp, eye, leg = "beast_rust", "beast_cream", "beast_cream", "beast_fury", "beast_rust"
    spines = ()
    step, lift = 4.8, 2.8

    def body(self, f, t):
        mass(f, [(3.2, 9, 3.0, 3.0), (7, 8.4, 3.6, 2.0), (10.6, 8.4, 3.4, 3.6)], self.hide_, self.tex)
        mass(f, [(11.4, 10, 2.2, 2.2)], self.mane, self.tex, rim=False)
        g = 4 if math.sin(2 * math.pi * t) > 0 else 3
        f.dot("beast_fury", g, (3, 7), (4, 7), (5, 8), (6, 8), (7, 7)); f.dot("beast_fury", 5, (5, 7))

    def tail_(self, f, at, p):
        super().tail_(f, at, p)
        x, y = round(at[0] - 7), round(at[1] - 1 + p.tail * 1.8)
        f.dot("beast_fury", 5, (x, y)); f.dot("beast_fury", 4, (x + 1, y), (x, y - 1)); f.dot("beast_fury", 3, (x + 1, y + 1))

    def over(self, f, J, p):
        x, y = J((9, 9))
        spike(f, (x, y), (x - 5, y - 3), 2.2, "beast_fury")


# What the nests hatch: a wet grub-hound on six quick legs.
class Hatchling(Small):
    n, foot, cell = 14, 13, 40
    hip, sho, rump, neck, head0 = (3, 8.5), (8.5, 8.5), (1, 7), (9, 7), (9.5, 7)
    hind, fore = (3.0, 2.8), (3.0, 2.8)
    hr, fr = (1.4, 0.9, 0.7), (1.4, 0.9, 0.7)
    step, lift = 3.2, 2.2
    shell, leg, belly, eye = "beast_rust", "beast_rust", EYE, EYE
    swell = 1.0

    def body(self, f, t):
        s = 0.3 * math.sin(2 * math.pi * t)
        f.ball(3.6, 6.6, 3.4 * self.swell + s, 3.0 * self.swell + s, self.belly, lo=1, hi=5)
        mass(f, [(7.8, 7.4, 3.0, 2.8)], self.shell)
        spike(f, (7, 5.5), (4.5, 2.5), 2.0, BONE)
        x, y = J = (5.6, 9)
        f.limb([(x, y), (x + 1.4 * math.sin(4 * math.pi * t), 12)], self.leg, 1)

    def tail_(self, f, at, p): pass

    def head(self, mouth, t):
        if mouth not in self._body:
            rows = [" 344  ", "23344 ", "123344", " 1111W"] if mouth == "shut" else [" 344 4", "233444", "1221kW", " 12kk ", "  1223"]
            self._body[mouth] = Tool(rows, [self.shell, BONE, self.eye, "red"], (0, 2), eye=(2, 1, "beast"))
        return self._body[mouth]


class Creeperling(Hatchling):
    """The same grub, swollen with something that wants out."""
    shell, leg, belly, eye = "beast_wine", "beast_moor", "beast_fury", "beast_fury"
    swell = 1.3


def bite(b, reach=6):
    """Sink back on the haunches, spring, snap, worry it."""
    F = lambda *q: tuple(q)
    r = reach
    return {
        "wind": [b.draw(P(d=(-2, 1), head=(-1, 1, 0), mouth="open", t=0.1, tail=-0.6, feet=F((0, 0), (0, 0), (0, 0), (0, 0)))),
                 b.draw(P(d=(-4, 2), pitch=4, head=(-2, 1, -8), mouth="open", t=0.2, tail=-1.0, feet=F((-1, 0), (1, 0), (-1, 0), (1, 0))))],
        "hit": [b.draw(P(d=(r * 0.6, -3), pitch=-10, head=(1, 0, -6), mouth="open", t=0.4, tail=1.0, feet=F((-1, 0), (r + 3, 5), (0, 1), (r + 2, 4)))),
                b.draw(P(d=(r, -1), pitch=2, head=(3, 1, 8), mouth="shut", t=0.6, tail=0.4, feet=F((1, 1), (r + 1, 0), (2, 0), (r + 1, 0)))),
                b.draw(P(d=(r, 0), head=(2, 2, 14), mouth="shut", t=0.8, tail=-0.4, feet=F((2, 0), (r, 0), (3, 0), (r, 0))))],
        "rest": [b.draw(P(d=(r * 0.6, 1), head=(0, 1, 4), mouth="open", t=0.9, tail=-0.6, feet=F((1, 0), (r * 0.6, 1), (2, 0), (r * 0.6, 0)))),
                 b.draw(P(d=(r * 0.2, 0), t=1.0, tail=0.0))],
    }


# =================================================================================================
# HEAVY BRUTES: bears, rhinos, mammoths
# =================================================================================================

class Brute(Quad):
    """Thick legs, a walk that rolls: each foot in turn."""
    n, foot, cell = 30, 28, 80
    hip, sho, rump = (6, 16), (20, 16), (0, 14)
    hind, fore = (6.5, 5.5), (6.5, 5.5)
    hr, fr = (5.0, 3.4, 2.4), (4.6, 3.2, 2.5)
    hock, wrist, stand = (-0.8, -2.8), (-0.2, -2.8), (-0.5, 0.0)
    far = (4, -1)
    step, lift = 4.4, 2.6
    phases = (0.0, 0.25, 0.5, 0.75)
    head0, neck = (25, 14), (20, 12)
    hide_, eye = "beast_umber", EYE

    def paw(self, f, x, y, dark, lift):
        x, y = round(x), round(y)
        c = {}
        for i, s in enumerate((1, 2, 3, 3, 4, 4)):
            c[x - 2 + i, y] = (self.leg, max(1, s - dark))
        for i, s in enumerate((2, 3, 3, 4)):
            c[x - 1 + i, y - 1] = (self.leg, max(1, s - dark))
        f.paint(c)
        for i in (0, 2, 4):
            f.dot(self.claw, 5 - dark, (x + i, y)); f.dot(self.claw, 3 - dark, (x + i, y + 1))


BEAR_SHUT = [
    "   344    344      ",
    "  23b4   23b4      ",
    "  23344444444      ",
    " 1233444444444     ",
    " 12233444444445    ",
    "p1223344333333     ",
    "pq1223344444444    ",
    "qr122334444445dd   ",
    "qrr12233344bccdd## ",
    "qqr1122333bbccddd# ",
    " qr112222abbbbccd  ",
    "  qr11122a#W###Wa  ",
    "    11122ab  bbb   ",
    "      1111bbbbb    ",
]
BEAR_OPEN = [
    "   344    344      ",
    "  23b4   23b4      ",
    "  23344444444    d ",
    " 1233444444444 cd##",
    " 1223344444445ccdd#",
    "p1223344333344bccd ",
    "pq122334444bbbcc   ",
    "qr12233444abb#W#W  ",
    "qrr1223331kk# W    ",
    "qqr112221kklm      ",
    " qr11221kklmm      ",
    "  qr1121kkllm  W W ",
    "   qr1122kk##Wc##W ",
    "    11122bbbbcccc  ",
    "      1111bbbbb    ",
]


class Bear(Brute):
    leg = "beast_umber"
    tex = staticmethod(furry(2))
    neck_ramp, neck_r, mane = "beast_umber", (7.5, 6.0), "beast_umber"
    shut, open_ = BEAR_SHUT, BEAR_OPEN
    muzzle = "bone"
    step, lift = 4.8, 3.0

    def body(self, f, t):
        mass(f, [(5, 16, 7, 7.4), (11, 16, 7, 7), (18, 14.5, 8, 9), (17, 9.5, 6, 5.5)], self.hide_, self.tex)
        self.plates(f, t)

    def plates(self, f, t):
        """Bone grown through the hump, blisters of light between."""
        sac(f, 7, 9.5, 1.8, EYE, t); sac(f, 3, 11.5, 1.3, EYE, t + 0.3)
        for x, y, tx, ty, w in ((9, 9, 5, 3, 4.4), (14, 6, 10, -1, 5), (19, 5.5, 16, -0.5, 4.6)):
            spike(f, (x, y), (tx, ty), w)

    def head(self, mouth, t):
        if mouth not in self._body:
            rows = self.shut if mouth == "shut" else self.open_
            self._body[mouth] = piece(lambda f: self.face(f, rows, mouth), (4, 7), (10, 6, "beast_big"))
        return self._body[mouth]

    def face(self, f, rows, mouth):
        f.g(0, 0, rows, self.hide_, self.muzzle, self.eye, "red", self.mane)


class ArmourBear(Bear):
    """Pale hide under riveted plate, spiked at the shoulder, chained at the wrist."""
    hide_ = mane = neck_ramp = leg = "beast_cream"
    muzzle = "beast_cream"
    eye = "red"
    caps = (("hip", -1, -1, 6.2, 7.0, "steel", "gold"), ("sho", 0, -4, 7.0, 7.6, "steel", "gold"))

    def plates(self, f, t):
        mass(f, [(10, 12, 6, 6)], "steel", hi=5)
        mass(f, [(17, 9, 7, 7)], "steel", hi=5)
        f.dot("gold", 5, (8, 9), (12, 9))

    def over(self, f, J, p):
        x, y = J((20, 12))
        for bx, by, tx, ty in ((-4, -4, -8, -11), (0, -6, -1, -14), (4, -4, 6, -11)):
            spike(f, (x + bx, y + by), (x + tx, y + ty), 4.0, "steel")
        super().over(f, J, p)
        x, y = round(x), round(y)
        f.g(x - 2, y - 3, [" d ", "ddd", " d "], "steel", "red")
        for i in range(6):
            f.dot("iron", 5 if i % 2 else 3, (x - 9 + i, y + 4 + (0, 1, 2, 2, 1, 0)[i]))

    def face(self, f, rows, mouth):
        super().face(f, rows, mouth)
        f.g(1, -1, [
            "    3445    ",
            "  33444555  ",
            " 2334h4455  ",
            " 2334h44455 ",
            " 233AAhAAAA ",
            " 22AAbceddA ",
            " 1233AAhAAA ",
            "  12ghhii   ",
            "   1ggg     ",
        ], "steel", "red", "gold", rim=True)


class RotBear(Bear):
    """Half dead and feeding on it: hide gone from the ribs, teal rot bubbling out of the back."""
    hide_ = mane = neck_ramp = leg = "beast_coal"
    eye = "beast_fury"
    hr = (4.0, 2.8, 2.2)

    def body(self, f, t):
        super().body(f, t)
        # the open flank, lit from inside
        g = 3 if math.sin(2 * math.pi * t) > 0 else 2
        for y in range(11, 21):
            for x in range(8, 16):
                if abs(y - 15.5) + abs(x - 11.5) * 0.6 < 6.4:
                    f.dot("beast_fury", g if 12 < y < 18 and 9 < x < 14 else 1, (x, y))
        for i, x in enumerate((8, 11, 14)):
            curve(f, [(x, 10 + (i == 0)), (x + 2.6, 15), (x - 0.5, 20)], 2.0)

    def plates(self, f, t):
        for x, y, r, ph in ((2.5, 10.5, 2.0, 0.0), (7, 8.2, 2.8, 0.35), (12.5, 6, 2.2, 0.6), (17.5, 4, 3.2, 0.15), (22, 6.5, 1.8, 0.8)):
            sac(f, x, y, r, "beast_fury", t + ph)
        k = int(t * 4) % 4
        for i, (x, y) in enumerate(((5, 4), (13, 1), (19, -1))):
            f.dot("beast_fury", 4 - (k + i) % 3, (x, y - (k + i) % 4))
        spike(f, (10, 8), (8, 2), 2.6); spike(f, (15, 5), (14, -1), 2.6)


def claw(b, x=0, y=0):
    """Rear up, then bring a forepaw down across the target. x, y move the raised paw clear of the head."""
    return {
        "wind": [b.draw(P(d=(-1, 0), pitch=-12, head=(-1, 0, 4), t=0.1, tail=-0.5, paw=(6, 5))),
                 b.draw(P(d=(-3, 1), pitch=-40, head=(-3, 1, -4), mouth="open", t=0.2, tail=-1, paw=(-2 + x, -11 + y, 1), paw2=(7, 0), feet=((1, 0), (0, 0), (-1, 0), (0, 0))))],
        "hit": [b.draw(P(d=(1, 0), pitch=-34, head=(-1, 1, 4), mouth="open", t=0.4, tail=1, paw=(8 + x, -10 + y, 1), paw2=(6, 3), feet=((1, 0), (0, 0), (0, 0), (0, 0)))),
                b.draw(P(d=(5, 0), pitch=-6, head=(1, -1, 4), mouth="open", t=0.6, tail=0.6, paw=(13, 6, -1), feet=((3, 0), (0, 0), (2, 0), (7, 0)))),
                b.draw(P(d=(6, 1), pitch=3, head=(2, 2, 12), t=0.8, paw=(10, 8), feet=((3, 0), (0, 0), (2, 0), (8, 0))))],
        "rest": [b.draw(P(d=(4, 1), head=(1, 1, 6), t=0.9, feet=((2, 0), (6, 0), (2, 0), (6, 0)))), b.draw(P(d=(1, 0), t=1.0, feet=((0, 0), (2, 1), (0, 0), (1, 0))))],
    }


RHINO_HEAD = [
    "  4   45           ",
    " 23  345           ",
    " 233 34            ",
    "p2333444455        ",
    "p123344444555      ",
    "pq12233344444455   ",
    "qr1223334444445555 ",
    "qr11223333444444455",
    "qqr1122233333334445",
    " qr112222333333334#",
    "  q111222222333333 ",
    "   111121111111111 ",
    "     1112223334444 ",
    "       11111222    ",
]


class Rhino(Brute):
    hide_ = leg = mane = "beast_hide"
    tex = staticmethod(hide(4))
    neck_ramp, neck_r = "beast_hide", (7.5, 6.2)
    hr, fr = (5.0, 3.4, 2.7), (4.6, 3.2, 2.7)
    head0, neck = (24, 15), (20, 13)
    pad = 3
    horn, plate = "bone", "beast_shell"
    step, lift = 4.8, 2.6
    caps = (("hip", -1, -2, 5.4, 6.2, "beast_shell", None, scaly(1, 4, 3)), ("sho", 1, -4, 5.8, 6.4, "beast_shell", None, scaly(2, 4, 3)))

    def paw(self, f, x, y, dark, lift):
        self.toes(f, x, y, dark, "bone")

    def body(self, f, t):
        mass(f, [(5, 15.5, 7.4, 7.8), (12, 16, 7.5, 7.4), (19, 15, 7.4, 8.4)], self.hide_, self.tex)
        self.plates(f, t)

    def plates(self, f, t):
        """Three shields of horn, each over the next, seams alight."""
        g = 4 if math.sin(2 * math.pi * t) > 0 else 3
        f.dot(EYE, g, (9, 8), (9, 9), (8, 10), (9, 11), (9, 12), (8, 13), (16, 7), (16, 8), (15, 9), (16, 10), (16, 11), (15, 12))
        mass(f, [(4, 12.5, 6.4, 6.4)], self.plate, scaly(1, 4, 3), hi=5, bias=0.05)
        mass(f, [(12.5, 12, 4.6, 6)], self.plate, scaly(3, 4, 3), hi=5, bias=0.05)
        mass(f, [(20, 11, 5.4, 6.6)], self.plate, scaly(2, 4, 3), hi=5, bias=0.08)

    def tail_(self, f, at, p):
        x, y = at
        s = p.tail
        tube(f, [(x + 2, y - 1), (x - 1, y + 2), (x - 3 + s * 1.5, y + 6)], (1.4, 1.0, 0.8), self.hide_)
        f.dot("beast_coal", 2, (round(x - 3 + s * 1.5), round(y + 7)), (round(x - 4 + s * 1.5), round(y + 7)), (round(x - 3 + s * 1.5), round(y + 8)))

    def head(self, mouth, t):
        if mouth not in self._body:
            rows = RHINO_HEAD
            self._body[mouth] = piece(lambda f: self.face(f, rows, mouth), (4, 8), (9, 6, "beast_big"))
        return self._body[mouth]

    def face(self, f, rows, mouth):
        f.g(0, 0, rows, self.hide_, "bone", self.eye, "red", self.mane)
        curve(f, [(14.5, 6), (15.5, 3), (14, -0.5)], 3.6, self.horn)
        curve(f, [(17, 8), (21.5, 5), (20.5, -4)], 5.4, self.horn)


class SpikedRhino(Rhino):
    """Rust hide, a hedge of bone from neck to tail."""
    hide_ = leg = mane = neck_ramp = "beast_wine"
    plate = "beast_rust"
    step = 5.4
    caps = (("hip", -1, -2, 5.0, 5.6, "beast_rust", None, scaly(1, 4, 3)), ("sho", 1, -4, 5.4, 6.0, "beast_rust", None, scaly(2, 4, 3)))

    def over(self, f, J, p):
        super().over(f, J, p)
        for at, dx, dy in (("hip", -2, -1), ("sho", 0, -4)):
            x, y = J(getattr(self, at))
            spike(f, (x + dx, y + dy), (x + dx - 3, y + dy - 5), 2.8)

    def plates(self, f, t):
        super().plates(f, t)
        for x, y, tx, ty, w in ((1, 8, -5, 5, 3), (4, 7, -1, -1, 3.6), (8, 7, 5, -3, 3.6), (12, 6.5, 9.5, -4, 3.6), (16, 6, 14, -4, 3.6), (20, 5, 18.5, -4, 3.8), (24, 7, 24, -1, 3.2)):
            spike(f, (x, y), (tx, ty), w)


class IronRhino(Rhino):
    """A walking gate: black plate, gilt rivets, a steel ram and a red lure flying."""
    hide_ = leg = mane = neck_ramp = "beast_coal"
    plate = "iron"
    horn = "steel"
    eye = "red"
    caps = (("hip", -1, -1, 6.0, 7.4, "iron", "gold"), ("sho", 1, -3, 6.6, 8.2, "iron", "gold"))

    def over(self, f, J, p):
        super().over(f, J, p)
        x, y = J(self.sho)
        f.g(round(x) - 1, round(y) - 7, SKULL, "bone", rim=True)
        x, y = J(self.hip)
        f.dot("iron", 5, (round(x) - 3, round(y) - 5), (round(x) + 1, round(y) - 5))

    def body(self, f, t):
        flag("red", 9, 8, 15, 7)(f, t)
        super().body(f, t)

    def plates(self, f, t):
        mass(f, [(4, 13, 7, 7.4)], "iron", None, hi=5, bias=0.06)
        mass(f, [(13, 13, 5, 7.2)], "iron", None, hi=5, bias=0.06)
        mass(f, [(20.5, 12, 6.2, 8.2)], "iron", None, hi=5, bias=0.1)
        for pts in (((-2, 15), (1, 17), (5, 18), (9, 17)), ((10, 17), (13, 18), (16, 17)), ((16, 17), (20, 18), (25, 16))):
            for a, b in zip(pts, pts[1:]):
                f.dot("gold", 3, *line(a, b))
        f.dot("gold", 5, (0, 11), (4, 8), (8, 11), (12, 8), (15, 11), (18, 7), (23, 7), (25, 11), (17, 13))

    def face(self, f, rows, mouth):
        super().face(f, rows, mouth)
        f.g(4, 1, [
            "  34455   ",
            " 3344h455 ",
            "23344h4455",
            "ghhiihhiih",
        ], "iron", "red", "gold", rim=True)
        curve(f, [(17, 8), (21.5, 5), (20.5, -5)], 6.0, self.horn)
        f.dot("gold", 4, (16, 9), (17, 9), (18, 8), (19, 8))


def gore(b, r=6):
    """Head down, a step back, then the charge and the horn ripped upward."""
    return {
        "wind": [b.draw(P(d=(-1, 0), head=(0, 3, 16), t=0.1, tail=0.6, feet=((0, 0), (1, 2), (0, 0), (0, 0)))),
                 b.draw(P(d=(-4, 1), pitch=5, head=(-1, 3, 26), t=0.2, tail=1, feet=((-1, 0), (-3, 1), (-1, 0), (1, 0))))],
        "hit": [b.draw(P(d=(r * 0.7, 1), pitch=5, head=(3, 3, 20), t=0.4, tail=-1, feet=((-2, 0), (r + 1, 2), (0, 1), (r - 1, 0)))),
                b.draw(P(d=(r, -1), pitch=-9, head=(3, -2, -16), mouth="open", t=0.6, tail=-0.6, feet=((1, 0), (r, 0), (3, 0), (r + 2, 1)))),
                b.draw(P(d=(r, -1), pitch=-12, head=(1, -3, -30), mouth="open", t=0.8, feet=((1, 0), (r, 0), (3, 0), (r + 2, 2))))],
        "rest": [b.draw(P(d=(r * 0.6, 0), pitch=-3, head=(1, -1, -8), t=0.9, feet=((1, 0), (r * 0.7, 0), (2, 0), (r * 0.7, 0)))), b.draw(P(d=(1, 0), t=1.0))],
    }


class Mammoth(Brute):
    """A hill of hair on four pillars: domed skull, plated brow, a trunk that never rests."""
    n, foot, cell = 36, 34, 108
    hip, sho, rump = (7, 21), (24, 20), (0, 15)
    hind, fore = (7.5, 7.0), (8.0, 7.0)
    hr, fr = (5.6, 4.6, 3.8), (5.4, 4.4, 3.8)
    head0, neck = (29, 13), (22, 12)
    far, pad = (5, -1), 4
    step, lift = 4.6, 3.0
    hide_ = leg = mane = neck_ramp = "beast_umber"
    neck_r = (9.5, 8.0)
    tex = staticmethod(furry(5))
    hair = "beast_rust"
    tusk, brow = "bone", "bone"
    cloak = (("sho", 0, -4, 8.4, 9.6), ("hip", -1, -3, 7.6, 8.6))

    def over(self, f, J, p):
        """Long hair hung over haunch and shoulder, its ends swinging with the step."""
        for at, dx, dy, rx, ry in self.cloak:
            x, y = J(getattr(self, at))
            x, y = round(x) + dx, round(y) + dy
            tex = furry(9)
            cells = mass(f, [(x, y, rx, ry)], self.hair, tex, org=(x, y), bias=0.03, clip=lambda u, v: v <= y + ry * 0.35 + 2.6 * rnd(u - x + 40, 2, 6))
            low = {}
            for u, v in cells:
                low[u] = max(low.get(u, -99), v)
            for u, v in low.items():
                L = 1 + int(3.5 * rnd(u - x + 40, 7, 1))
                sw = round(0.7 * math.sin(2 * math.pi * p.t + (u - x) * 0.35) + p.tail * 0.4)
                for q in range(1, L + 1):
                    f.dot(self.hair, 2 if (u - x) % 3 else 1, (u + (sw if q > 1 else 0), v + q))

    def paw(self, f, x, y, dark, lift):
        self.toes(f, x, y, dark, "bone")

    def strike_paw(self, f, w, el, dark):
        self.toes(f, w[0], w[1] + 2, dark, "bone")

    def body(self, f, t):
        mass(f, [(6.5, 19, 9, 10), (14, 18.5, 9, 10), (22, 17, 9.5, 11.5), (21, 9.5, 7.5, 7)], self.hide_, self.tex)
        self.skirt(f, t)
        self.gear(f, t)

    def skirt(self, f, t):
        """Long hair off the hump and flanks, its ends swinging."""
        for i, x in enumerate(range(-1, 30, 1)):
            top = 24 + (i % 3)
            L = 4 + int(4 * rnd(i, 3, 8))
            sway = round(0.8 * math.sin(2 * math.pi * t + i * 0.3))
            for j in range(L):
                f.dot(self.hair, max(1, 3 - (j * 3) // L - (i % 4 == 0)), (x + (sway if j > L // 2 else 0), top + j))
        mass(f, [(20, 8, 8, 6), (14, 9, 6, 4.4)], self.hair, furry(9), rim=False)
        for i, x in enumerate((12, 15, 18, 21, 24)):
            f.dot(self.hair, 2, (x, 13 + i % 2), (x, 14 + i % 2), (x - 1, 15 + i % 2)); f.dot(self.hair, 4, (x + 1, 12 + i % 2), (x + 1, 13 + i % 2))

    def gear(self, f, t):
        for x, y, tx, ty, w in ((8, 9, 5, 4, 4), (14, 5, 12, -1, 4.6), (20, 3, 19, -4, 4.8)):
            spike(f, (x, y), (tx, ty), w)

    def tail_(self, f, at, p):
        x, y = at
        s = p.tail
        tube(f, [(x + 2, y - 1), (x - 2, y + 4), (x - 3 + s * 2, y + 10)], (2.0, 1.4, 0.9), self.hide_)
        tube(f, [(x - 3 + s * 2, y + 10), (x - 4 + s * 3, y + 13)], (1.4, 1.0), self.hair)

    skin_, mop, ring = "beast_brow", "beast_mane", "gold"
    TRUNK = {"shut": [(63, 27), (70, 33), (72, 43), (69, 53), (73, 60), (79, 58)], "open": [(63, 27), (72, 28), (81, 22), (84, 10), (79, 1), (84, -6)],
             "low": [(63, 27), (72, 35), (83, 40), (94, 40), (102, 34)]}

    def head(self, mouth, t):
        """`mouth` here is the trunk: shut hangs and sways, open is thrown up, low is flung ahead."""
        key = ("head", mouth, round(t * 8) % 8)
        if key not in self._body:
            self._body[key] = native(lambda f: self.skull(f, mouth, t), (51.8, 25.8))
        return self._body[key]

    def skull(self, f, mouth, t):
        """A domed skull sunk at the temple, a sail of an ear, a ringed trunk out of the middle of the face."""
        R, H, s = self.skin_, self.mop, math.sin(2 * math.pi * t)
        self.tusks(f, True)
        way = [(x + s * 1.6 * (i / 5.0) ** 2, y) for i, (x, y) in enumerate(self.TRUNK[mouth])]
        stroke(f, way, (6.4, 5.4, 4.4, 3.4, 2.4, 1.1), R, 2.4, 1.7, 0, tex=lambda X, Y, u, v: -1.0 if (u * 17) % 1 < 0.24 else 0.4 if (u * 17) % 1 < 0.5 else 0)
        f.dot("beast_maw", 4, (round(way[-1][0]), round(way[-1][1])), (round(way[-1][0]) + 1, round(way[-1][1])))
        # jaw and chin
        stroke(f, [(55, 39), (61, 43), (65, 41)], (3.4, 3.0, 1.4), R, 2.0, 1.3, 0.2)
        for i in range(6):
            stroke(f, [(53 + i * 2.2, 41 + i % 2), (52.4 + i * 2.3 + s * 0.4, 46), (53.4 + i * 2.2 + s, 51 - abs(i - 2) * 1.2)], (1.5, 1.2, 0.35), H, 2.2 + 0.3 * (i % 2), 1, 0.3)
        # the dome
        worn = lambda X, Y, u, v: -0.8 if rnd(X // 2, Y // 2, 19) < 0.10 else 0.7 if rnd(X // 2, Y // 2, 19) > 0.94 else 0
        stroke(f, [(50, 30), (57, 24), (64, 28)], (10.4, 12.2, 7.6), R, 2.5, 1.8, 0.2, tex=worn)
        stroke(f, [(54, 38), (60, 38.6), (66, 35)], (3.4, 3.4, 2.0), R, 2.9, 1.3, 0.1)
        self.crown(f, s)
        # the ear, a torn sail
        e = s * 0.8
        stroke(f, [(51, 20), (43.6 - e, 25), (42 - e, 35), (47, 44)], (4.4, 7.4, 7.2, 1.2), R, 2.2, 1.6, 0.1, tex=lambda X, Y, u, v: -0.8 if rnd(X // 2, Y // 3, 23) < 0.13 else 0.7 if rnd(X // 2, Y // 3, 23) > 0.93 else 0)
        for i in range(3):
            carve(f, [(50, 23), (45 + i * 1.4 - e, 30 + i * 2), (42 + i * 2.6 - e, 38 + i * 1.6)], (R,))
        stroke(f, [(51, 20), (45 - e * 0.5, 22.4), (38.6 - e, 29)], (1.1, 1.2, 0.6), R, 3.7, 1.2, -0.1, rim=False)
        f.dot(self.ring, 5, (46, 42), (46, 44)); f.dot(self.ring, 3, (46, 43), (47, 43))
        socket(f, 61, 29.6, 2.7, 1.7, (0.6, 0.1), self.lamp)
        stroke(f, [(55, 26.8), (60, 25), (65, 28.4)], (1.6, 2.4, 1.0), R, 3.4, 1.6, 0.1)
        for q in ([(56, 31), (59, 33), (63, 32.4)], [(55.6, 33.4), (59, 35.4), (63, 34.6)], [(66, 26), (67.4, 29), (66.4, 32)], [(69, 28.4), (70, 31), (69, 34)]):
            carve(f, q, (R,))
        self.tusks(f, False)

    lamp = "beast_amber"

    def crown(self, f, s):
        """A mop of hair down over the brow, a crest standing up behind it."""
        for i in range(9):
            u = i / 8.0
            stroke(f, [(46 + u * 19, 17.5 - 6.4 * math.sin(u * 3.1)), (45 + u * 20.6, 21 - 4.6 * math.sin(u * 3.1)), (44.6 + u * 21.6 + s * 0.6, 27.5 - 3.0 * math.sin(u * 3.1) + i % 3)], (2.0, 2.0, 0.35), self.mop, 2.5 + 0.5 * (i % 2), 1.2, 0.3)
        for i in range(6):
            plate(f, 49 + i * 2.6, 13.6 + abs(i - 2.6) * 0.5, -128 + i * 17 + s * 3, 10 - abs(i - 2) * 0.8, 3.8, self.mop, base=2.6, edge=False)

    def tusk_(self, f, pts, w, dark=0.0, bands=()):
        stroke(f, pts, (w, w * 0.95, w * 0.85, w * 0.6, 0.35) if len(pts) > 4 else (w, w * 0.92, w * 0.66, 0.35), self.tusk, 2.7 - dark, 1.7, 0.5, tex=lambda X, Y, u, v: -1 if (u * 9) % 1 < 0.16 and u < 0.6 else 0)
        for x, y in bands:
            stroke(f, [(x - 1.4, y - 3.6), (x + 1.6, y + 3.4)], (0.9, 0.9), self.ring, 3.4, 1.2, 0)

    def tusks(self, f, far):
        if far:
            self.tusk_(f, [(66, 33), (77, 38), (86, 33), (89, 22)], 3.0, 0.9)
        else:
            self.tusk_(f, [(62, 36), (72, 44), (84, 43), (92, 33), (94, 21)], 4.0, 0, ((68.7, 41.4), (72.1, 44.2)))


class WarMammoth(Mammoth):
    """Slate hide hung with iron, a tower of trophies and a red standard on its back."""
    hide_ = leg = mane = neck_ramp = "beast_shell"
    hair = "beast_coal"
    eye = lamp = "red"
    skin_, mop = "beast_shell", "beast_coal"
    caps = (("hip", -1, -1, 7.4, 9.0, "iron", "gold"), ("sho", 1, -3, 7.8, 9.6, "iron", "gold"))

    def body(self, f, t):
        flag("red", 9, 3, 18, 10)(f, t)
        super().body(f, t)

    def gear(self, f, t):
        # the tower
        f.g(3, 1, [
            "4 44 44 44 4 ",
            "44444444444445",
            "ghihhihhihhihh",
            "23333333333344",
            "2W3W32W23W3W34",
            "12222222222233",
            "ghihhihhihhihh",
            " 122222222223 ",
            "  1112222111  ",
        ], "iron", "steel", "gold", rim=True)
        for x in (6, 11):
            f.dot("fire", 4 if math.sin(2 * math.pi * t + x) > 0 else 5, (x, 4), (x, 5))

    def over(self, f, J, p):
        Quad.over(self, f, J, p)
        x, y = J(self.sho)
        f.g(round(x) - 1, round(y) - 9, SKULL, "bone", rim=True)
        x, y = J(self.hip)
        f.g(round(x) - 3, round(y) - 7, [" h ", "hih", " h "], "iron", "steel", "gold")

    def crown(self, f, s):
        """A war helm: three plates riveted over the dome, a gold rim, a spike."""
        plate(f, 55, 12, -100, 11, 5, "iron", base=3.0)
        for q, w, b in (([(45, 21), (49, 15.6), (55, 13)], (4.0, 4.6, 3.0), 2.4), ([(52, 14.4), (58, 13), (64, 16.4)], (4.6, 5.4, 3.4), 2.9), ([(60, 16), (65.4, 19), (68, 25)], (3.6, 3.8, 1.6), 3.1)):
            stroke(f, q, w, "iron", b, 1.7, 0.1)
        stroke(f, [(44, 25), (52, 19.6), (61, 19.4), (68.6, 26)], (1.1, 1.2, 1.2, 0.8), "gold", 3.3, 1.3, 0)
        for x, y in ((48, 17), (54, 13), (60, 13), (65, 18)):
            f.dot("iron", 5, (x, y)); f.dot("iron", 1, (x, y + 1))


class GreatTusk(Mammoth):
    """Four tusks and a crown of horn: all of it for the swing."""
    hide_ = leg = mane = neck_ramp = "beast_coal"
    hair = "beast_wine"
    skin_, mop = "beast_coal", "beast_wine"

    def gear(self, f, t):
        for x, y, tx, ty, w in ((5, 11, -1, 6, 4.4), (11, 7, 5, -1, 5.4), (18, 3, 13, -6, 6)):
            spike(f, (x, y), (tx, ty), w)
        g = 4 if math.sin(2 * math.pi * t) > 0 else 3
        for x, y in ((9, 13), (15, 10)):
            f.dot(EYE, g, (x, y), (x + 1, y + 1), (x, y + 2), (x + 1, y + 3)); f.dot(EYE, 5, (x + 1, y + 2))

    def crown(self, f, s):
        super().crown(f, s)
        self.tusk_(f, [(52, 16), (43, 9), (40, -3), (47, -12)], 3.6)

    def tusks(self, f, far):
        k = 0.9 if far else 0.0
        o = 4 if far else 0
        self.tusk_(f, [(62 + o, 37 - o * 0.6), (72 + o, 48 - o), (86 + o, 50 - o), (97 + o, 41 - o)], 3.4, k)
        self.tusk_(f, [(63 + o, 33 - o * 0.6), (76 + o, 38 - o), (88 + o, 32 - o), (93 + o, 18 - o), (90 + o, 4 - o)], 4.2, k, () if far else ((69.4, 36.4), (73, 38.4)))


def stomp(b):
    """Up on the hind legs, trunk thrown high, then all of it comes down."""
    return {
        "wind": [b.draw(P(d=(-1, 0), pitch=-9, head=(0, -1, -4), mouth="open", t=0.1, tail=0.6, paw=(5, 9, 1), feet=((1, 0),) * 4)),
                 b.draw(P(d=(-3, 0), pitch=-25, head=(-3, 0, -6), mouth="open", t=0.3, tail=1, paw=(7, 7, 1), paw2=(8, 5, 1), feet=((2, 0), (0, 0), (0, 0), (0, 0))))],
        "hit": [b.draw(P(d=(2, 0), pitch=-15, head=(0, 0, 0), mouth="low", t=0.4, tail=-1, paw=(7, 12, 1), paw2=(8, 9, 1), feet=((1, 0), (0, 0), (0, 0), (0, 0)))),
                b.draw(P(d=(5, 2), pitch=5, head=(3, 3, 12), mouth="low", t=0.6, tail=-0.5, feet=((3, 0), (7, 0), (3, 0), (6, 0)))),
                b.draw(P(d=(5, 1), pitch=2, head=(3, -1, -10), mouth="open", t=0.8, feet=((3, 0), (7, 0), (3, 0), (6, 0))))],
        "rest": [b.draw(P(d=(4, 1), head=(1, 1, 3), t=0.9, feet=((2, 0), (5, 0), (2, 0), (5, 0)))), b.draw(P(d=(1, 0), t=1.0))],
    }


# =================================================================================================
# QUILLBACKS
# =================================================================================================

QUILL_SHUT = [
    "   45          ",
    "  2344         ",
    " 2334445       ",
    "p23344444      ",
    "pq22334444cd   ",
    "qr12233344bccd#",
    " qr1222abbbbcc ",
    "  q1112aaaaaa  ",
    "    1122bbWb   ",
]
QUILL_OPEN = [
    "   45          ",
    "  2344         ",
    " 2334445    cd ",
    "p2334444 bccdd#",
    "pq22334abbbccc ",
    "qr122331aaaaW  ",
    " qr12221kl     ",
    "  q11221kkl  W ",
    "    11222bbbbc ",
    "      1122bbb  ",
]


class Quillback(Quad):
    n, foot, cell = 22, 20, 60
    hip, sho, rump = (4, 13), (13, 13), (0, 13)
    hind, fore = (4.2, 3.6), (4.0, 3.4)
    hr, fr = (3.2, 1.9, 1.2), (2.6, 1.6, 1.2)
    hock, wrist = (-1.2, -2.2), (-0.4, -1.8)
    head0, neck, neck_r = (16, 13), (13, 12), (4.4, 3.4)
    far = (2.5, -1)
    step, lift = 3.4, 2.4
    hide_ = leg = neck_ramp = "beast_ochre"
    mane, snout, eye = "beast_umber", "bone", EYE
    look = "beast/red"
    quill, quill_tip = "bone", "beast_rust"
    count, long, fan, thick = 10, 11.0, (-178, -84), 2.3
    shut, open_ = QUILL_SHUT, QUILL_OPEN

    def body(self, f, t): pass

    def under(self, f, J, p):
        """The body and its quills: `q` 0 at ease, 1 bristling, -1 just loosed."""
        q = p.kw.get("q", 0.0)
        ox, oy = J(self.hip)
        ox, oy = round(ox) - self.hip[0], round(oy) - self.hip[1]
        g = Fig()
        a0, a1 = self.fan
        L = self.long * (1.12 if q > 0 else 0.62 if q < 0 else 1.0)
        for layer in (1, 0):
            n = self.count - layer
            for i in range(n):
                k = (i + 0.5 * layer) / (self.count - 1.0)
                a = math.radians(a0 + (a1 - a0) * k + 12 * max(0.0, q) + 2.0 * math.sin(2 * math.pi * p.t + i))
                bx, by = 9.5 + 6.5 * math.cos(math.radians(-175 + 165 * k)), 13 + 4.5 * math.sin(math.radians(-175 + 165 * k))
                l = L * (0.8 + 0.35 * math.sin(math.pi * k)) * (0.9 + 0.2 * rnd(i, layer, 4))
                tx, ty = bx + l * math.cos(a), by + l * math.sin(a)
                spike(g, (bx, by), (tx, ty), self.thick, self.quill, hi=2 if layer else 5)
                if q >= 0:
                    g.dot(self.quill_tip, 2 if layer else 3, (round(tx), round(ty)), (round(tx - math.cos(a)), round(ty - math.sin(a))))
        mass(g, [(4, 13.5, 5.2, 5.0), (9.5, 13, 6, 5), (14, 13, 4.6, 4.8)], self.hide_, furry(3))
        self.extra(g, p)
        f.paint(Piece(g.px, self.hip).at((self.hip[0] + ox, self.hip[1] + oy), p.pitch))

    def extra(self, f, p):
        pass

    def tail_(self, f, at, p):
        x, y = at
        spike(f, (x + 1, y + 1), (x - 5, y + 1 + p.tail), 2.6, self.quill)

    def head(self, mouth, t):
        if mouth not in self._body:
            self._body[mouth] = Tool(self.shut if mouth == "shut" else self.open_, [self.hide_, self.snout, self.eye, "red", self.mane], (3, 6), eye=(6, 3, self.look))
        return self._body[mouth]


class Spinehunter(Quillback):
    """Black, striped, patient: a few great spears where the others have needles."""
    hide_ = leg = neck_ramp = "beast_coal"
    mane, eye = "bone", "red"
    look = "beast"
    quill, quill_tip = "bone", "beast_wine"
    count, long, fan, thick = 6, 15.0, (-170, -74), 3.8

    def extra(self, f, p):
        for x in (3, 8, 13):
            f.dot("bone", 3, (x, 11), (x, 12), (x - 1, 13), (x - 1, 14)); f.dot("bone", 4, (x, 10))


class Wildquill(Quillback):
    """Lean and long in the leg, quills swept back and tipped with light."""
    hide_ = leg = neck_ramp = "beast_shell"
    mane, eye = "beast_coal", "beast_fury"
    look = "beast"
    quill, quill_tip = "beast_coal", "beast_fury"
    count, long, fan, thick = 9, 12.0, (-186, -112), 2.6
    hip, sho = (4, 12), (13, 12)
    hind, fore = (4.8, 4.2), (4.6, 4.0)
    head0, neck = (16, 11), (13, 11)
    hr, fr = (2.8, 1.6, 1.1), (2.3, 1.4, 1.1)
    step, lift = 4.6, 3.0


def volley(b):
    """Hunch, bristle, and the back empties itself."""
    out = {
        "wind": [b.draw(P(d=(-1, 1), pitch=6, head=(0, 1, 6), t=0.1, q=0.6)), b.draw(P(d=(-1, 2), pitch=12, head=(-1, 1, 10), mouth="open", t=0.2, q=1.0))],
        "hit": [b.draw(P(d=(-2, 0), pitch=8, head=(0, 0, 0), mouth="open", t=0.4, q=-1.0)), b.draw(P(d=(-1, 0), pitch=4, head=(0, 0, 0), mouth="open", t=0.6, q=-1.0)),
                b.draw(P(d=(0, 0), t=0.8, q=-1.0))],
        "hold": [b.draw(P(d=(0, 1), pitch=6, head=(0, 1, 4), t=0.0, q=0.3)), b.draw(P(d=(0, 1), pitch=6, head=(0, 1, 4), t=0.5, q=0.5))],
    }
    return out


# =================================================================================================
# SNAPPERS
# =================================================================================================

SNAP_SHUT = [
    "   3444      ",
    "  334455     ",
    " 23344455    ",
    " 233444445c  ",
    "1223334444cd ",
    "1223333334ccd",
    "112222233bbcd",
    " 112222aaaabc",
    "   11222bbb b",
]
SNAP_OPEN = [
    "   3444      ",
    "  334455  c  ",
    " 23344455ccd ",
    " 23344444bccd",
    "122333444bbcd",
    "12223333aa bc",
    "1122221kk   b",
    " 112221kll   ",
    "  111222bbbc ",
    "     1122bb  ",
]
AIMS = (-60, -30, 0, 30, 60)


class Snapper(Quad):
    n, foot, cell = 26, 24, 64
    hip, sho, rump = (5, 17), (18, 17), (0, 17)
    hind, fore = (3.8, 3.8), (3.8, 3.8)
    hr, fr = (3.4, 2.8, 2.2), (3.2, 2.6, 2.2)
    hock, wrist, stand = (-0.4, -1.8), (0.0, -1.8), (-0.5, 0.5)
    far, step, lift = (3, -1), 2.8, 2.2
    head0, neck = (22, 15), (18, 17)
    neck_r = (4.2, 3.2)
    hide_ = leg = neck_ramp = "beast_shell"
    beak, eye = "bone", EYE
    shell, seam = "beast_ochre", EYE
    lip, cracks, shine = "beast_ochre", False, 4
    shut, open_ = SNAP_SHUT, SNAP_OPEN
    tex = staticmethod(scaly(0, 3, 2))

    def paw(self, f, x, y, dark, lift):
        self.toes(f, x, y, dark, "bone")

    def body(self, f, t): pass

    def tail_(self, f, at, p):
        x, y = at
        spike(f, (x + 3, y + 1), (x - 4, y + 3 + p.tail * 0.7), 4.0, self.hide_, hi=4)

    def over(self, f, J, p):
        """The shell sits over the legs like a lid."""
        ox, oy = J(self.hip)
        ox, oy = round(ox) - self.hip[0], round(oy) - self.hip[1]
        g = Fig()
        self.dome(g, p)
        f.paint(Piece(g.px, self.hip).at((self.hip[0] + ox, self.hip[1] + oy), p.pitch))

    # plates of the shell, back row first: (x, y, rx, ry)
    PLATES = ((11.5, 5.4, 5.4, 4.0), (4.4, 8.2, 5.2, 4.6), (18.6, 8.4, 5.2, 4.6), (0.6, 14.0, 4.6, 5.2), (22.6, 14.2, 4.2, 5.0), (11.5, 11.2, 5.6, 5.0), (6.0, 15.4, 4.6, 4.6), (17.2, 15.4, 4.6, 4.6))

    def under(self, f, J, p):
        x, y = J((11.5, 18.5))
        mass(f, [(round(x), round(y) - 1, 9.5, 3.4)], self.hide_, None, hi=2)

    def dome(self, f, p):
        g = 4 if math.sin(2 * math.pi * p.t) > 0 else 3
        heat = p.kw.get("heat", 0)
        mass(f, [(11.5, 13.5, 13, 9)], self.shell, None, hi=2, clip=lambda x, y: y <= 18)
        for i, (x, y, rx, ry) in enumerate(self.PLATES):
            mass(f, [(x, y, rx, ry)], self.shell, None, hi=self.shine, bias=0.04 if self.shine > 3 else -0.1, clip=lambda u, v: v <= 18)
            if self.shine < 4:
                continue
            f.dot(self.shell, 5, (round(x), round(y - ry * 0.45)), (round(x) + 1, round(y - ry * 0.45)))
        # light leaks from under the plates
        for i, (x, y) in enumerate(((8, 9), (15, 9), (3, 12), (20, 12), (11, 16), (12, 16), (11, 17), (12, 17), (8, 10), (15, 10))):
            f.dot(self.seam, min(5, g + heat), (x, y))
        if self.cracks:
            for (x, y), c in list(f.px.items()):
                if c == (self.shell, 0) and 1 < y < 18 and rnd(x // 2, y // 2, 5) > 0.2:
                    f.px[x, y] = (self.seam, min(5, g - 1 + heat + (y > 11)))
        for i in range(6):
            x = 23.5 - i * 4.6
            mass(f, [(x, 17.6, 3.2, 2.0), (x - 1.6, 18.8, 1.8, 1.3)], self.lip, None, hi=4 + (i % 2), bias=0.04)
        self.crest(f, p)

    def crest(self, f, p):
        for x, y, tx, ty, w in ((4, 6.5, 0, 0.5, 3.8), (11, 4, 9.5, -3, 4.2), (18, 6.5, 19, 0.5, 3.8), (0.5, 12, -5, 8.5, 3.4)):
            spike(f, (x, y), (tx, ty), w)

    def head(self, mouth, t):
        if mouth not in self._body:
            self._body[mouth] = Tool(self.shut if mouth == "shut" else self.open_, [self.hide_, self.beak, self.eye, "red"], (2, 5), eye=(6, 3, "beast_big"))
        return self._body[mouth]

    def aimed(self, aim, back=0.0, mouth="shut", d=(0, 0), t=0.0, **kw):
        """Neck run out toward the target, or drawn in by `back`."""
        a = math.radians(aim)
        x, y = 4.5 * math.cos(a) - back * math.cos(a) - 1.5, 4.5 * math.sin(a) - back * math.sin(a) - (1.5 if aim < 0 else 0)
        p = P(d=d, head=(x, y, aim * 0.75), mouth=mouth, t=t, **kw)
        J = self.joints(p)
        h = J(self.head0)
        b = math.radians(aim * 0.75)
        tip = (h[0] + x + 10 * math.cos(b), h[1] + y + 10 * math.sin(b))
        return self.draw(p), tip


    # --- burrowed ---
    SCUTES = ((-9.6, 0), (-3.8, 0.4), (3.8, 0.4), (9.6, 0), (-6.6, -3.2), (0, -3.4), (6.6, -3.2), (-7.0, 3.4), (0, 3.8), (7.0, 3.4))

    def scute(self, a, b):
        return self.shell

    def dug(self, t):
        """Only the crown of the shell above broken floor, low enough to stand on; light wells up in the seams as it heals."""
        f = Fig()
        glow = 0.5 - 0.5 * math.cos(2 * math.pi * t)
        cx, cy = 12.5, 21.0
        for i in range(13):   # slabs of floor heaved up round it
            a = 2 * math.pi * i / 13 + 0.2
            r = 1.0 + 0.12 * rnd(i, 7)
            x, y = cx + 14.0 * r * math.cos(a), cy + 4.4 * r * math.sin(a)
            mass(f, [(x, y, 2.4 + rnd(i, 3), 1.5 + 0.5 * rnd(i, 4))], "leather", lambda u, v: 0.8 if rnd(u, v, 9) > 0.86 else 0.0, lo=1, hi=4, bias=-0.06)
        mass(f, [(cx, cy, 13.4, 4.8)], "leather", None, lo=0, hi=1)
        lit = min(5, 2 + round(3 * glow))
        cells = {}
        for y in range(14, 26):
            for x in range(0, 26):
                u, v = (x - cx) / 11.8, (y - cy + 0.6) / 4.9
                if u * u + v * v > 1.0:
                    continue
                q = sorted((math.hypot(x - cx - a, (y - cy + 0.6 - b) * 1.7), a, b) for a, b in self.SCUTES)
                (d, a, b), e = q[0], q[1][0]
                if e - d < 1.1 and u * u + v * v < 0.86:
                    cells[x, y] = (self.seam, max(2, lit - (abs(u) > 0.55))) if (self.cracks or abs(x - cx) < 5 and y > 17) else (self.shell, 0)
                    continue
                w = 2.9 - 1.5 * v - (y - cy + 0.6 - b) * 0.5 + (0.5 if x > cx + a else 0)
                cells[x, y] = (self.scute(a, b), max(1, min(5 if self.shine > 3 else 4, round(w))))
        f.paint(cells)
        self.crown(f, t)
        for i, (x, ph) in enumerate(((5, 0.0), (12, 0.35), (19, 0.7))):   # what it heals with, rising out of the seams
            q = (t + ph) % 1.0
            if q < 0.7:
                x, y = x + round(math.sin(q * 9 + i)), round(18 - q * 9)
                f.dot(self.seam, 5 if q < 0.35 else 4, (x, y))
                if q < 0.35:
                    f.dot(self.seam, 4, (x + 1, y), (x, y + 1)); f.dot(self.seam, 3, (x + 1, y + 1))
        return f

    def crown(self, f, t):
        for x, y, tx, ty in ((5.5, 18.4, 3.6, 14.8), (12.5, 17.4, 12, 13), (19.5, 18.4, 21.4, 14.8)):
            spike(f, (x, y), (tx, ty), 3.0)


class Stinkback(Snapper):
    """Black shell, white stripe, and vents that never close."""
    hide_ = leg = neck_ramp = "beast_ash"
    shell, seam, eye, lip, shine = "beast_coal", "gold", "gold", "beast_coal", 3

    def crest(self, f, p):
        # two white stripes from brow to tail, then chimneys
        for x in range(-1, 25):
            for top, h in ((9.4, 3), (4.6, 2)):
                y = 13.0 - top * math.sqrt(max(0.0, 1 - ((x - 11.5) / 13.0) ** 2)) + (2.4 if h == 2 else 0)
                for j in range(h):
                    if (x + j) % 9 != 8:
                        f.dot("beast_cream", (5, 4, 3)[j], (x, round(y + j)))
        k = int(p.t * 4) % 4
        for i, (x, y) in enumerate(((1, 4), (9, 0), (17, 3))):
            f.g(x, y, ["3445", "gihh", "2334", "1233"], "iron", "steel", "gold", rim=True)
            f.dot("gold", 4 - (k + i) % 3, (x + 1 + (k + i) % 2, y - 2 - (k + i) % 4)); f.dot("gold", 3, (x + 2 - (k + i) % 2, y - 1 - (k + i + 2) % 4))


    def scute(self, a, b):
        return "beast_cream" if abs(b) < 1 else self.shell

    def crown(self, f, t):
        for x, y in ((4, 15), (11, 14), (18, 15)):
            f.g(x, y, ["3445", "gihh", "1233"], "iron", "steel", "gold", rim=True)


class Igniter(Snapper):
    """A furnace with legs: iron-red shell, fire in every seam."""
    hide_ = leg = neck_ramp = "beast_wine"
    shell, seam, eye, lip, cracks = "beast_coal", "fire", "fire", "iron", True

    def crest(self, f, p):
        k = int(p.t * 4) % 4
        for i, (x, y) in enumerate(((1, 4), (9, 0), (17, 3))):
            f.g(x, y, ["34 45", "2bcd4", "22334", "11233"], "iron", "fire", rim=True)
            h = (k + i) % 3 + 2 + p.kw.get("heat", 0)
            for j in range(h):
                f.dot("fire", 5 - (j * 3) // h, (x + 2 + (1 if (j + k) % 3 == 0 else 0), y - 1 - j))
                if j < h - 1:
                    f.dot("fire", 3, (x + 1 + (j + k) % 3, y - 1 - j)) if j < 2 else None


    def crown(self, f, t):
        k = int(t * 8)
        for i, (x, y) in enumerate(((4, 15), (11, 14), (18, 15))):
            f.g(x, y, ["34 45", "2bcd4", "11233"], "iron", "fire", rim=True)
            f.dot("fire", 5 - (k + i) % 2, (x + 2, y)); f.dot("fire", 4 - (k + i) % 2, (x + 2 + (k + i) % 2, y - 1))


def spit(b):
    """Neck drawn in, then thrown out with the shot, at five angles."""
    A = dict(idle=b.idle(), walk=b.walk())
    tips = []
    for i, aim in enumerate(AIMS):
        hold, tip = b.aimed(aim, 1.0, t=0.0)
        tips.append(tip)
        A["wind@%d" % i] = [b.aimed(aim, 4.0, d=(-1, 1), t=0.2)[0]]
        A["hit@%d" % i] = [b.aimed(aim, -2.0, "open", (0, 0), 0.4)[0], b.aimed(aim, -0.5, "open", (-1, 0), 0.6)[0], b.aimed(aim, 1.0, "open", t=0.8)[0]]
        A["hold@%d" % i] = [hold]
    return A, tips


def breath(b):
    A = dict(idle=b.idle(), walk=b.walk())
    tips = []
    for i, aim in enumerate(AIMS):
        out = []
        for j, q in enumerate((-1.0, 0.0, -0.6, 0.4)):
            fr, tip = b.aimed(aim, q, "open", (0, j % 2), j / 4.0, heat=1)
            out.append(fr)
        tips.append(b.aimed(aim, -0.5, "open")[1])
        A["loop@%d" % i] = out
    return A, tips


# =================================================================================================
# TOADS
# =================================================================================================

class Toad:
    """A mouth on springs. Everything is measured from the ground so it can squash, leap and land."""
    n, foot, cell, S = 24, 22, 68, 1.0
    hide_, belly, bile, eye = "beast_moor", "beast_ochre", "beast_bile", EYE
    horn = "bone"
    BOILS = ((2, 10.5, 1.8, 0.0), (6.5, 7.6, 2.4, 0.3), (10.5, 6.4, 1.7, 0.7), (4.4, 13.6, 1.4, 0.5))

    def draw(self, lift=0, sq=0.0, throat=0.2, mouth=0.0, lean=0.0, t=0.0, legs="sit", dx=0):
        f, S = Fig(), self.S
        gy = self.foot + 0.5

        def X(x, y):
            u = (22.5 - y) * (1 - 0.1 * sq)
            return (12 + (x - 12) * S * (1 + 0.05 * sq) + dx + lean * u * 0.12 + (self.n - 24) / 2, gy - u * S - lift)

        def M(blobs, ramp, **k):
            o = X(0, 0)
            mass(f, [X(x, y) + (rx * S * (1 + 0.06 * sq), ry * S * (1 - 0.08 * sq)) for x, y, rx, ry in blobs], ramp, org=(round(o[0]), round(o[1])), **k)

        def T(pts, radii, ramp, dark=0):
            tube(f, [X(*q) for q in pts], [r * S for r in radii], ramp, None, dark)

        def toes(x, y, dark, way=1):
            x, y = X(x, y)
            x, y = round(x), round(y)
            f.paint({(x + i * way, y): (self.hide_, max(1, s - dark)) for i, s in enumerate((2, 3, 4, 3))})
            f.dot(self.hide_, 4 - dark, (x + 2 * way, y - 1)); f.dot("bone", 4 - dark, (x + 4 * way, y)); f.dot("bone", 5 - dark, (x + 3 * way, y - 1))
        far = {"sit": 0, "push": 1, "air": 2}[legs]
        self.hind(T, M, toes, legs, 1)
        T([(18, 16), (20, 19), (20 + far, 21.5)], (2.0, 1.5, 1.2), self.hide_, 1)
        toes(20 + far, 22 - far * 0.5, 1)
        M([(6.5, 15, 7.4, 6.6), (13, 13.4, 8.2, 7.6)], self.hide_, tex=hide(3))
        M([(14, 18.4, 6.4, 3.4)], self.belly, rim=False, hi=4)
        self.back(f, X, t)
        # the throat swells out ahead of the chest, lit from inside once it is full
        o = mouth
        if throat > 0.05:
            rx, ry = 4.6 + 3.0 * throat, 2.6 + 3.2 * throat
            c = X(16.5 + 3.0 * throat, 21.6 - ry)
            hot = throat > 0.6
            f.ball(c[0], c[1], rx * S, ry * S, self.bile if hot else self.belly, lo=1, hi=5 if hot else 4)
            if hot:
                f.dot(self.bile, 1, *[(round(c[0] - 2 * S + q), round(c[1] + ((q * q) % 3))) for q in range(0, int(5 * S), 2)])
        # jaws: a wide lip, fangs up from the lower one
        M([(17, 15.4 + o * 0.8, 7.6, 2.9)], self.hide_, bias=0.0)
        if o > 0.2:
            c = X(18.5, 12.2)
            f.ball(c[0], c[1], 6.2 * S, (1.0 + 3.4 * o) * S, "red", lo=0, hi=2, rim=False)
            c = X(20.0, 12.6)
            f.ball(c[0], c[1], 2.8 * S, (0.8 + 1.6 * o) * S, self.bile, lo=3, hi=5, rim=False)
        M([(16.4 - o * 1.6, 10.8 - o * 4.6, 8.4, 4.6)], self.hide_, tex=hide(5), bias=0.05)
        e = X(23, 9 - o * 4.6)
        f.dot(self.hide_, 0, (round(e[0]), round(e[1])))
        for x, h in ((13.0, 2.4), (16.6, 2.0), (20.4, 3.0)):
            a, b = X(x, 15.2 + o * 0.8), X(x + 0.3, 14.4 - h + o * 0.8)
            spike(f, a, b, 1.9 * S, self.horn)
        self.eyes(f, X, o, t)
        self.gear(f, X, t, o)
        self.hind(T, M, toes, legs, 0)
        T([(10.5, 16.5), (11.4, 19.4), (13 + far, 21.5)], (2.4, 1.8, 1.3), self.hide_)
        toes(13 + far, 22 - far * 0.5, 0)
        return f, X(21, 10)

    def hind(self, T, M, toes, legs, dark):
        k = 3 if dark else 0
        if legs == "sit":
            T([(5 + k, 21), (9 + k, 21.4)], (1.4, 1.2), self.hide_, dark)
            M([(4.6 + k, 17, 5.2, 4.4)], self.hide_, tex=hide(8), hi=4 - dark, bias=0.06 - 0.14 * dark)
            toes(8 + k, 22, dark)
        elif legs == "push":
            T([(5 + k, 16.5), (1 + k, 19), (-2 + k, 22)], (4.0, 2.4, 1.4), self.hide_, dark)
            toes(-2 + k, 22, dark)
        else:
            T([(5 + k, 16), (-1 + k, 17.5), (-6 + k, 21)], (3.8, 2.4, 1.3), self.hide_, dark)
            toes(-6 + k, 21.6, dark, -1)

    def back(self, f, X, t):
        for x, y, r, ph in self.BOILS:
            c = X(x, y)
            sac(f, c[0], c[1], r * self.S, self.bile, t + ph)

    def eyes(self, f, X, o, t):
        """Lit eyes under a heavy brow, a horn over each."""
        for x, y, w in ((20.6, 7.4, 2), (14.6, 7.0, 3)):
            c = X(x, y - o * 4.6)
            cx, cy, w = round(c[0]), round(c[1]), round(w * self.S)
            f.ball(cx, cy - 0.4, w + 0.6, w + 0.2, self.hide_, lo=1, hi=5)
            for j in range(-1, 2):
                for i in range(-w + 1, w):
                    if j < 0 and i < 0:
                        continue
                    f.dot(self.eye, (3, 4, 3)[j + 1], (cx + i, cy + j))
            f.ink(INK, (cx, cy), (cx, cy + 1), (cx, cy - 1))
            for i in range(-w, w + 1):
                f.ink(core.RAMPS[self.hide_][0], (cx + i, cy - 2 + (i > -1) + 0 * i))
            h = (cx - 1, cy - w)
            spike(f, h, (h[0] - 2.6 * self.S, h[1] - 3.2 * self.S), 2.6 * self.S, self.horn)

    def gear(self, f, X, t, o): pass


class BigToad(Toad):
    """A cauldron of a beast: ochre, blistered from brow to rump, tusked."""
    n, foot, cell, S = 30, 28, 84, 1.32
    hide_, belly, bile, eye = "beast_ochre", "beast_cream", "beast_fury", "red"
    BOILS = ((0.5, 12, 1.6, 0.0), (3.2, 8.6, 2.2, 0.3), (7.6, 6.4, 2.7, 0.7), (11.6, 5.0, 1.7, 0.5), (3.6, 13.4, 1.5, 0.9), (8.6, 11.6, 1.6, 0.2))

    def gear(self, f, X, t, o):
        for x, tx in ((11.6, 10.4), (22.4, 24.6)):
            a, b, c = X(x, 15.6 + o), X(tx + (1 if tx > 20 else -1), 13 + o), X(tx, 8.6 + o)
            curve(f, [a, b, c], 3.0 * self.S)


class ArmourToad(Toad):
    """Red shell from brow to rump, plate over plate, over slate skin."""
    hide_, belly, bile, eye = "beast_shell", "beast_cream", "beast_bile", EYE
    BOILS = ()

    def back(self, f, X, t):
        for x, y, rx, ry in ((1.2, 13, 4.2, 4.6), (4.6, 10, 4.6, 4.8), (8.8, 7.8, 4.6, 4.8)):
            c = X(x, y)
            mass(f, [(c[0], c[1], rx, ry)], "red", None, hi=5, bias=0.04)
            a = X(x - 1, y - 3.2)
            spike(f, a, (a[0] - 3, a[1] - 4), 3.0)
        g = 4 if math.sin(2 * math.pi * t) > 0 else 3
        f.dot(EYE, g, *[(round(X(x, y)[0]), round(X(x, y)[1])) for x, y in ((3.6, 14.4), (7.6, 12.6), (3.4, 15.4), (7.6, 13.6))])

    def gear(self, f, X, t, o):
        c = X(16.4 - o * 1.6, 5.2 - o * 4.6)
        f.g(round(c[0]) - 5, round(c[1]) - 1, ["   34455  ", " 334444455", "2334444455"], "red", rim=True)

    def hind(self, T, M, toes, legs, dark):
        super().hind(T, M, toes, legs, dark)
        if legs == "sit" and not dark:
            M([(4.2, 15.6, 5.0, 3.4)], "red", hi=5, bias=0.04)


def hopper(b):
    D = lambda **k: b.draw(**k)[0]
    A = {
        "idle": [D(throat=q, sq=k, t=i / 4.0) for i, (q, k) in enumerate(((0.15, 0.0), (0.35, 0.3), (0.5, 0.5), (0.3, 0.2)))],
        "walk": [D(sq=1.2, t=0.0, throat=0.3), D(sq=-0.8, lift=1, legs="push", lean=1.0, t=0.12, throat=0.1), D(sq=-1.0, lift=5, legs="air", lean=1.2, t=0.25, throat=0.05), D(sq=-0.6, lift=8, legs="air", lean=0.6, t=0.37, throat=0.05),
                 D(sq=-0.3, lift=8, legs="air", t=0.5, throat=0.1), D(sq=-0.5, lift=4, legs="sit", lean=-0.8, t=0.62, throat=0.2), D(sq=1.6, legs="sit", t=0.75, throat=0.5), D(sq=0.6, t=0.87, throat=0.4)],
        "wind": [D(sq=0.6, throat=0.7, lean=-0.6, t=0.1), D(sq=1.2, throat=1.25, lean=-1.6, t=0.2, dx=-1)],
        "hit": [D(sq=-1.0, throat=0.5, mouth=1.0, lean=1.0, t=0.4, dx=1), D(sq=-0.5, throat=0.1, mouth=0.7, lean=0.6, t=0.6), D(sq=0.4, throat=0.0, mouth=0.35, t=0.8)],
        "rest": [D(sq=0.6, throat=0.05, t=0.9), D(sq=0.2, throat=0.1, t=1.0)],
        "hold": [D(sq=0.3, throat=0.5, t=0.0), D(sq=0.5, throat=0.65, t=0.5)],
    }
    return A, b.draw(sq=-1.0, throat=0.5, mouth=1.0, lean=1.0)[1]


# =================================================================================================
# BURROWERS
# =================================================================================================

# 0-5 hide, a-e bone, f-j eyes, k-o mouth, p-t shell. The skull is a wedge for breaking ground.
DIG_SHUT = [
    "   qrrss    ",
    " qrrssstt   ",
    "qrssrrrrss  ",
    "2qqqqqrrrrs ",
    "23333444444s",
    " 23344444445",
    " 1233333333#",
    "  1c1111c1c ",
    "   122b33b  ",
    "     112    ",
]
DIG_OPEN = [
    "    qrrsstt ",
    " qrrsssttss ",
    "qrssrrrrrrss",
    "2qqqqqrrrrrs",
    "23334444444s",
    " 2333334444#",
    " 2331111111W",
    " 233kllm    ",
    "  233klll   ",
    "  1223kkl W ",
    "    1223334 ",
    "      1122  ",
]
DIRT = "leather"


class Burrower:
    """A digger under a humped shell: scythes for forelegs, a wedge of a skull, a rack of spines on its back.
    Dug in, only the crown of the shell, the eyes and the spines show."""
    n, foot, cell = 30, 28, 96
    hide_, shell, ridge, eye, fang = "beast_rust", "beast_shell", "bone", EYE, "bone"
    look = "ember"
    # base x, base y, height, lean back
    quills = ((3, 14, 7, 5), (7, 10.5, 10, 5.5), (11.5, 8.5, 12, 5), (16, 9, 9, 3.6))
    plates = ((3.6, 19, 5.6, 6.0), (8.2, 16.4, 6.6, 7.6), (13.4, 15.2, 7.0, 8.2), (18.6, 16.6, 6.0, 7.0))

    def __init__(self):
        self.tex = scaly(2, 3, 2)

    def rack(self, f, dx, dy, k=1.0, fan=0.0, hot=False):
        for i, (x, y, h, lean) in enumerate(self.quills):
            tip = (x + dx - lean * k + fan * (i - 1.5), y + dy - h * k)
            spike(f, (x + dx, y + dy + 3), tip, 3.8, self.ridge)
            if hot:
                f.dot(self.eye, 5, (round(tip[0]), round(tip[1])), (round(tip[0]), round(tip[1]) + 1))

    def dome(self, f, dx, dy, low=22):
        for i, (x, y, rx, ry) in enumerate(self.plates):
            c = mass(f, [(x + dx, y + dy, rx, ry)], self.shell, hide(3 + i), hi=4, bias=0.02, clip=lambda u, v: v <= low + dy)
            edge = {}
            for u, v in c:
                edge[v] = max(edge.get(v, -99), u)
            for v, u in edge.items():  # a worn, lit lip where each plate rides over the next
                f.dot(self.shell, 5 if (v - round(dy)) % 3 else 3, (u, v))

    def scythe(self, f, sho, el, tip, dark):
        """Upper arm, elbow, and a long hooked blade down to `tip`."""
        tube(f, [sho, el], (2.6, 1.9), self.hide_, None if dark else self.tex, dark)
        mid = (max(el[0], tip[0]) + 3.2, (el[1] + tip[1]) / 2 - 2.5)
        curve(f, [el, mid, tip], 4.2, self.fang if not dark else "beast_cream")
        f.ball(el[0], el[1], 2.0, 1.9, self.shell, lo=1, hi=5 - dark)

    def horn(self, f, x, y): pass

    def skull(self, f, x, y, open_):
        f.g(round(x), round(y), DIG_OPEN if open_ else DIG_SHUT, self.hide_, self.fang, self.eye, "red", self.shell, rim=True)
        f.eye(round(x) + 5, round(y) + 4, self.look)
        self.horn(f, round(x), round(y))

    def draw(self, d=(0, 0), t=0.0, feet=((0, 0),) * 2, arms=((0, 0), (0, 0)), lift=0.0, head=(0, 0), open_=False, k=1.0):
        """`arms`: how far each blade's point is from its rest (near, far); `lift` raises both elbows."""
        f = Fig()
        dx, dy = d
        s = math.sin(2 * math.pi * t)
        for far in (1, 0):
            if not far:
                break
            self.scythe(f, (18 + dx, 18 + dy), (24.5 + dx, 8.5 + dy - lift), (32.5 + dx * 0.4 + arms[1][0], 26 + arms[1][1]), 1)
            q = feet[1]
            tube(f, [(9 + dx, 21 + dy), (7.4 + q[0] * 0.5, 24 - q[1] * 0.5), (9 + q[0], 26 - q[1])], (3.0, 2.2, 1.7), self.hide_, None, 1)
        tube(f, [(3 + dx, 21 + dy), (-1.6 + dx, 22.6 + dy + s * 0.6), (-5.4 + dx, 21.4 + dy + s * 1.3)], (3.4, 2.2, 0.9), self.hide_, banded(3, 0.3))
        mass(f, [(6 + dx, 21.4 + dy, 6.6, 4.4), (14 + dx, 21 + dy, 7.6, 4.8)], self.hide_, self.tex, org=(round(dx), round(dy)))
        f.dot("beast_sand", 3, *[(x, y) for x in range(5, 20) for y in (23 + round(dy), 24 + round(dy)) if (x, y) in f.px and (x + y) % 4])
        self.rack(f, dx, dy, k)
        self.dome(f, dx, dy)
        q = feet[0]
        tube(f, [(4.6 + dx, 21 + dy), (2.6 + q[0] * 0.5, 24.4 - q[1] * 0.5), (4.4 + q[0], 27 - q[1])], (3.6, 2.4, 1.9), self.hide_, self.tex)
        for i in (0, 2):
            f.dot("bone", 5, (round(6.4 + q[0]) + i - 1, round(28 - q[1])))
        self.skull(f, 19 + dx + head[0], 14 + dy + head[1], open_)
        self.scythe(f, (10 + dx, 20 + dy), (12.5 + dx, 13 + dy - lift), (17 + dx * 0.4 + arms[0][0], 27.6 + arms[0][1]), 0)
        return f

    # --- dug in ---
    def earth(self, f, k=0.0):
        """Broken floor heaved up round it, darker in the hole."""
        for i in range(11):
            a = math.pi * (0.02 + 0.096 * i)
            x, y = 14 + 17 * math.cos(a), 24.2 + 4.4 * math.sin(a)
            r = 1.8 + 1.5 * rnd(i, 5)
            mass(f, [(x, y + 0.4 - k * 0.5 * (i % 2), r + 0.8, r)], DIRT if i % 3 else "beast_shell", hide(i), hi=4)

    def clods(self, f, k):
        for i in range(11):
            a = math.radians(-168 + i * 15.6)
            r = (9 + 6 * rnd(i, 4)) * (0.6 + 0.6 * k)
            x, y = round(14 + r * 1.2 * math.cos(a)), round(20 + r * math.sin(a) + k * k * 3)
            f.dot(DIRT, 4 - i % 3, (x, y), (x + 1, y)); f.dot(DIRT, 2, (x, y + 1))

    def dug(self, rise=0.0, spines=1.0, clod=None, dig=0.0, hot=False):
        f = Fig()
        y = 7 - rise
        self.under_(f, rise, spines, hot)
        for i, (x, py, rx, ry) in enumerate(self.plates[:3]):
            c = mass(f, [(x + 2.6, py + y, rx, ry)], self.shell, hide(3 + i), hi=4, bias=0.02, clip=lambda u, v: v <= 25)
            edge = {}
            for u, v in c:
                edge[v] = max(edge.get(v, -99), u)
            for v, u in edge.items():
                f.dot(self.shell, 5 if v % 3 else 3, (u, v))
        # the brow just clear of the ground, eyes burning under it
        X, Y = 18, 17 - round(rise)
        f.g(X, Y, ["  qrrrss   ", " qrrssstt  ", "qrrrrrrrrs ", "2333444444s", " 2233344444", " 1222333334"], self.hide_, self.fang, self.eye, "red", self.shell, rim=True)
        f.eye(X + 5, Y + 3, self.look)
        self.horn(f, X, Y - 1)
        self.earth(f, rise)
        # both blades hooked over the lip of the hole
        for x in (28, 9.5):
            curve(f, [(x, 23 - dig), (x + 5, 18.5 - dig * 1.6), (x + 6, 28)], 3.8, self.fang)
        if clod is not None:
            self.clods(f, clod)
        return f

    def under_(self, f, rise, spines, hot):
        """The spines, stood up in a fan."""
        for i, (x, h, lean) in enumerate(((4, 9, 6), (7.5, 14, 4.6), (11.5, 17, 1.6), (15.5, 13, -1.4))):
            tip = (x - lean, 21 - rise - h * spines)
            spike(f, (x, 23 - rise), tip, 4.2, self.ridge)
            if hot:
                f.dot(self.eye, 5, (round(tip[0]), round(tip[1])), (round(tip[0]), round(tip[1]) + 1)); f.dot(self.eye, 4, (round(tip[0]) + 1, round(tip[1]) + 2))

    def burrow(self):
        D = self.dug
        return {"s_idle": [D(), D(rise=0.5), D(rise=1), D(rise=0.5)], "s_wind": [D(rise=1.5, spines=1.1, dig=1), D(rise=3, spines=1.28, dig=3, hot=True)],
                "s_hit": [D(rise=-1, spines=0.2, clod=0.25), D(rise=-0.5, spines=0.3, clod=0.65), D(spines=0.65, clod=1.0)]}, (10, 5)

    def anims(self):
        D = self.draw
        def go(i):
            k = i / 8.0
            st = lambda o, r, h: (r * math.cos(2 * math.pi * (k + o)), h * max(0.0, math.sin(2 * math.pi * (k + o))))
            n, f = st(0.0, 3.4, 3.4), st(0.5, 3.4, 3.4)
            return D(d=(0, -1 if i % 4 in (1, 2) else 0), t=k, feet=(st(0.5, 2.6, 2.2), st(0.0, 2.6, 2.2)), arms=((n[0], -n[1]), (f[0], -f[1])), head=(0, round(0.6 * math.sin(4 * math.pi * k))))
        return {
            "idle": [D(d=(0, (0, 0, 1, 1)[i]), t=i / 4.0, head=(0, (0, 0, 0, 1)[i])) for i in range(4)],
            "walk": [go(i) for i in range(8)],
            "wind": [D(d=(-1, 0), t=0.1, lift=3, arms=((-1, -6), (-1, -6)), head=(-1, 0)), D(d=(-2, -1), t=0.2, lift=5, arms=((0, -13), (0, -13)), head=(-2, -1), open_=True)],
            "hit": [D(d=(2, 1), t=0.4, lift=-2, arms=((5, 0), (4, 0)), head=(2, 1), open_=True), D(d=(2, 1), t=0.6, lift=-2, arms=((4, 0), (3, 0)), head=(2, 1)), D(d=(1, 0), t=0.8, arms=((2, 0), (1, 0)))],
            "rest": [D(t=0.9, arms=((1, -2), (0, 0))), D(t=1.0)],
        }


class Spearjaw(Burrower):
    """Black shell over blood-dark hide. All its bone has gone into one lance, drawn down before it flies."""
    hide_, shell, eye = "beast_wine", "beast_coal", "beast_fury"
    cell = 112
    quills = ((3, 14, 4, 3), (7, 10.5, 5, 3), (16, 9, 5, 2))

    def horn(self, f, x, y):
        spike(f, (x + 7, y + 3), (x + 12, y - 6), 3.4, "bone")

    def rack(self, f, dx, dy, k=1.0, fan=0.0, hot=False):
        super().rack(f, dx, dy, k)
        self.lance(f, (11 + dx, 11 + dy), 22 * k, 208, hot)

    def lance(self, f, root, L, deg, hot):
        a = math.radians(deg)
        tip = (root[0] + L * math.cos(a), root[1] + L * math.sin(a))
        px, py = -math.sin(a), math.cos(a)
        for k in (0.45, 0.68):
            q = (root[0] + L * k * math.cos(a), root[1] + L * k * math.sin(a))
            for sgn in (1, -1):
                if L > 12:
                    spike(f, q, (q[0] - 3.6 * math.cos(a) + sgn * 3.4 * px, q[1] - 3.6 * math.sin(a) + sgn * 3.4 * py), 2.2)
        spike(f, root, tip, 6.0)
        if hot:
            f.dot(self.eye, 5, (round(tip[0]), round(tip[1])), (round(tip[0]), round(tip[1]) + 1)); f.dot(self.eye, 4, (round(tip[0]) + 1, round(tip[1]) + 1), (round(tip[0]) - 1, round(tip[1]) + 1))

    def under_(self, f, rise, spines, hot):
        for x, h in ((2, 5), (6, 7), (17, 5)):
            spike(f, (x, 23 - rise), (x - 2.5, 21 - rise - h), 3.6, self.ridge)
        L = 25 * spines if spines > 0.5 else 0
        if L:
            self.lance(f, (11, 22 - rise + (spines - 1) * 18), L, -72, hot)

    def burrow(self):
        A, _ = super().burrow()
        return A, (19, -2)


class SandCroc(Burrower):
    """Sun-bleached hide under a rust shell, with a fan of flat blades that flings the ground forward."""
    hide_, shell, ridge = "beast_sand", "beast_umber", "beast_ochre"
    look = "ember/red"
    quills = ((3, 14, 6, 6), (6, 11.5, 8, 7), (9, 9.6, 9, 6.4), (12.5, 8.6, 9, 5), (16.5, 9, 7, 3.4))

    def rack(self, f, dx, dy, k=1.0, fan=0.0, hot=False):
        for x, y, h, lean in self.quills:
            spike(f, (x + dx, y + dy + 4), (x + dx - lean * k, y + dy - h * k), 6.4, self.ridge, hi=4)

    def under_(self, f, rise, spines, hot):
        for x, h, lean in ((3, 7, 8), (6, 10, 6.6), (9.5, 12, 4), (13, 12, 0.6), (16.5, 9, -2.4)):
            spike(f, (x, 23.5 - rise), (x - lean * (1.5 - 0.5 * spines), 21 - rise - h * spines), 6.6, self.ridge, hi=5 if hot else 4)

    def burrow(self):
        A, _ = super().burrow()
        return A, (17, 7)


# =================================================================================================
# WINGS
# =================================================================================================

# One beat: how far the arm swings (degrees up or down from straight back) and how far the hand is spread.
BEAT = ((72, 1.0), (50, 1.0), (14, 0.8), (-28, 0.85), (-55, 1.0), (-38, 0.7), (4, 0.5), (46, 0.7))


def beat(k):
    """The beat at any moment 0..1, eased between its eight poses."""
    x = (k % 1.0) * len(BEAT)
    i = int(x)
    a, b = BEAT[i], BEAT[(i + 1) % len(BEAT)]
    u = x - i
    return a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u


def skin(f, root, lift, spread, L, ramp, bone, rear, dark=0, fingers=3, vein=None, claw=True, lean=0.0, torn=0):
    """A bat's wing: arm to the wrist, fingers fanned from it, skin between them and back to `rear`."""
    s = 1 if lift >= 0 else -1
    up = math.radians(180 + (lift + 16 * s) - lean)
    wrist = (root[0] + 0.44 * L * math.cos(up), root[1] + 0.44 * L * math.sin(up))
    # the elbow sits back and low, so the arm reads as an arm
    elbow = (root[0] + 0.25 * L * math.cos(up - 0.5 * s), root[1] + 0.25 * L * math.sin(up - 0.5 * s))
    tips = []
    for i in range(fingers):
        k = i / max(1, fingers - 1.0)
        # fingers open back toward the tail and the far side of the arm
        th = math.radians(180 + lift - lean + 14 * s * spread - s * (8 + 92 * k * spread))
        r = L * (0.80 - 0.26 * k) * (0.72 + 0.28 * spread)
        tips.append((wrist[0] + r * math.cos(th), wrist[1] + r * math.sin(th)))
    edge = [root, elbow, wrist]
    for i, t in enumerate(tips):
        edge.append(t)
        n = tips[i + 1] if i + 1 < len(tips) else rear
        m = ((t[0] + n[0]) / 2, (t[1] + n[1]) / 2)
        pull = 0.3 if i + 1 < len(tips) else 0.36
        edge.append((m[0] + (wrist[0] - m[0]) * pull, m[1] + (wrist[1] - m[1]) * pull))
    edge.append(rear)

    def shade(x, y):
        # each web is lit along its leading finger and falls away behind it
        a = math.atan2(y - wrist[1], x - wrist[0])
        best = 9.0
        for t in tips:
            b = math.atan2(t[1] - wrist[1], t[0] - wrist[0])
            d = ((a - b) * -s + math.pi) % (2 * math.pi) - math.pi
            if d >= -0.05:
                best = min(best, d)
        far = math.hypot(x - wrist[0], y - wrist[1]) / L
        st = 3.7 - 2.9 * min(1.0, best / (1.9 / fingers)) - (0.9 if best > 1.2 else 0) + (0.5 if far > 0.45 else 0) - (0.5 if s < 0 else 0)
        if torn and rnd(x // 2, y // 2, torn) < 0.05 and far > 0.3:
            return None
        return (ramp, max(1, min(4, round(st)) - dark))
    f.paint(poly(edge, shade))
    for t in tips:
        px = line(wrist, t)
        for i, q in enumerate(px):
            f.dot(bone, max(1, (4 if i < len(px) * 0.7 else 3) - dark), q)
        if vein and not dark:
            for i, q in enumerate(px[2:-2]):
                if i % 3 != 2:
                    f.dot(vein, 4 if i < len(px) * 0.5 else 3, (q[0], q[1] + 1))
    w = max(1.0, L * 0.055)
    tube(f, [root, elbow, wrist], (w * 1.5, w * 1.15, w * 0.95), bone, None, dark)
    if claw:
        spike(f, wrist, (wrist[0] + 0.13 * L * math.cos(up + 0.9 * s), wrist[1] + 0.13 * L * math.sin(up + 0.9 * s)), max(1.8, L * 0.09), "bone", hi=5 - dark)
    return wrist, tips


def plume(f, root, lift, spread, L, ramp, tip, cover, dark=0, n=9, lean=0.0):
    """A bird's wing: long blades fanned off the arm, shorter ones laid over their roots."""
    s = 1 if lift >= 0 else -1
    up = math.radians(180 + (lift + 14 * s) - lean)
    wrist = (root[0] + 0.42 * L * math.cos(up), root[1] + 0.42 * L * math.sin(up))
    for row, (cnt, scale, r, w) in enumerate(((n, 1.0, ramp, 0.125), (n - 1, 0.52, cover, 0.13))):
        for i in reversed(range(cnt)):
            k = i / (cnt - 1.0)
            j = max(0.0, 1.0 - k * 1.5)  # the outer blades grow from the wrist, the rest along the arm
            q = min(1.0, max(0.0, (1 - k) * 1.6))
            b = (root[0] + (wrist[0] - root[0]) * q, root[1] + (wrist[1] - root[1]) * q)
            th = math.radians(180 + lift - lean + s * (12 * spread - (4 + 100 * k * spread)))
            l = L * scale * (0.78 - 0.30 * k) * (0.7 + 0.3 * spread)
            e = (b[0] + l * math.cos(th), b[1] + l * math.sin(th))
            blade(f, b, e, L * w, r, tip if row == 0 else None, dark, i)
    tube(f, [root, wrist], (L * 0.085, L * 0.07), cover, None, dark, hi=5)
    return wrist


@brush(a="pt", b="pt", w="size")
def blade(f, a, b, w, ramp, tip, dark, i=0):
    """One feather: a flat blade with a lit upper edge and a tip of another stuff."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    L = max(1.0, math.hypot(dx, dy))
    nx, ny = -dy / L, dx / L
    if ny > 0:
        nx, ny = -nx, -ny
    cells = {}
    for y in range(int(min(a[1], b[1]) - w), int(max(a[1], b[1]) + w + 2)):
        for x in range(int(min(a[0], b[0]) - w), int(max(a[0], b[0]) + w + 2)):
            px, py = x - a[0], y - a[1]
            u, v = (px * dx + py * dy) / (L * L), px * nx + py * ny
            half = w / 2 * (1.0 if u < 0.72 else max(0.0, (1.0 - u) / 0.28)) + 0.25
            if 0 <= u <= 1.02 and abs(v) <= half:
                r = tip if tip and u > 0.66 else ramp
                st = (4 if v > 0.15 * half else 3 if v > -0.45 * half else 2) - (1 if u < 0.25 else 0) + (1 if r != ramp else 0)
                cells[x, y] = (r, max(1, min(5, st - dark)))
    f.paint(cells)


# =================================================================================================
# BATS
# =================================================================================================

GLAIVE = [
    "    445     ",
    "  344  5    ",
    " 334        ",
    "233         ",
    "233      5  ",
    "2333    45  ",
    " 23334445   ",
    "  222333    ",
]
BAT_SHUT = [
    "   4   4    ",
    "  34  35    ",
    "  3a5 3a5   ",
    " 33a5 3a5   ",
    " 33a453a5   ",
    " 2333444a   ",
    " 23334444   ",
    "122333444445",
    "1223334 4455",
    "122333444#4 ",
    " 12223333345",
    " 1122W1W11  ",
    "  11222333  ",
    "    11222   ",
]
BAT_OPEN = BAT_SHUT[:10] + [
    " 1222W3W3345",
    " 1122kkkkW  ",
    " 1122klll   ",
    "  1122kkW   ",
    "   112W333  ",
    "     1122   ",
]


class Bat:
    n, cell, L = 24, 88, 22.0
    hide_, skin_, bone_, eye = "beast_umber", "beast_wine", "beast_umber", EYE
    ruff = "beast_ochre"
    glaive = ("bone",)
    vein, torn = None, 0
    shut, open_ = BAT_SHUT, BAT_OPEN
    look = (6, 8, "beast")
    big = 1.0

    def __init__(self):
        self._c = {}

    def draw(self, k, d=(0, 0), lean=0.0, mouth="shut", grip=(0, 0, 0), held=True, wing=None):
        """k: the beat. grip: where the claws hold the glaive, from rest, and its turn."""
        f = Fig()
        lift, spread = wing or beat(k)
        dx, dy = d[0], d[1] + (1 if -20 < lift < 30 else 0) - (1 if lift < -30 else 0)
        root = (11 + dx, 10 + dy)
        skin(f, (root[0] + 4, root[1] - 1), lift * 0.92 + 8, spread, self.L * 0.92, self.skin_, self.bone_, (root[0] + 1, root[1] + 5), 1, lean=lean - 34)
        # tail skin and body
        spike(f, (9 + dx, 16 + dy), (4 + dx - lean * 0.1, 20 + dy), 5.0, self.skin_, hi=3)
        mass(f, [(10.5 + dx, 11.5 + dy, 4.8 * self.big, 5.6 * self.big), (12.5 + dx, 9.5 + dy, 4.6 * self.big, 4.4 * self.big)], self.hide_, furry(1), org=(dx, dy))
        mass(f, [(14 + dx, 12 + dy, 2.8, 3.0)], self.ruff, furry(4), org=(dx, dy), rim=False)
        self.gear(f, dx, dy, k)
        self.claws(f, dx, dy, grip, held)
        skin(f, root, lift, spread, self.L, self.skin_, self.bone_, (root[0] - 3, root[1] + 6), 0, vein=self.vein, lean=lean, torn=self.torn)
        h = Tool(self.shut if mouth == "shut" else self.open_, [self.hide_, self.ruff, self.eye, "red"], (4, len(self.shut) - 4), eye=self.look)
        f.paint(h.at((15 + dx + round(lean * 0.03), 7 + dy), round(lean * 0.4)))
        return f

    def gear(self, f, dx, dy, k): pass

    def claws(self, f, dx, dy, grip, held):
        x, y = 13 + dx + grip[0], 19 + dy + grip[1]
        for o in (0, 3):
            tube(f, [(10 + o + dx, 15.5 + dy), (x - 1 + o * 0.6, y - 1)], (1.4, 0.9), self.bone_, None, 1 if o else 0)
        if held:
            self.weapon(f, x, y, grip[2])
        for o in (0, 3):
            f.dot("bone", 5, (round(x - 1 + o * 0.6), round(y))); f.dot("bone", 4, (round(x + o * 0.6), round(y)))

    def weapon(self, f, x, y, turn):
        f.paint(Tool(GLAIVE, list(self.glaive), (2, 4)).at((x - 1, y + 1), 60 + turn))


class NightBat(Bat):
    """Heavy, hooded, moon-eyed: it sees before it is seen, and throws a bigger blade."""
    hide_, skin_, bone_, eye = "beast_shell", "beast_umber", "beast_shell", "gold"
    ruff = "beast_cream"
    glaive = ("gold",)
    L, big, cell = 25.0, 1.08, 96
    look = (6, 6, "beast_big")
    # a cowl drawn low over a big moon of an eye
    shut = [
        " 34         ",
        " 234  35    ",
        " 2334345    ",
        "122333444   ",
        "1222333444  ",
        "12222333344 ",
        "112233444445",
        "1122334444 5",
        "112233344#4 ",
        " 1122abbbcc ",
        "  112aW1W1  ",
        "   112abbb  ",
        "     1122   ",
    ]
    open_ = shut[:9] + [" 1122abWbW  ", "  112kkkk   ", "  112kllW   ", "   112abbb  ", "     1122   "]

    def gear(self, f, dx, dy, k):
        f.g(7 + dx, 8 + dy, ["ghhi", " gh ", " g  "], "iron", "steel", "gold", rim=False)


class SwiftBat(Bat):
    """A dart with wings: black, thin, edged with light, a blade in each foot."""
    hide_, skin_, bone_, eye = "beast_coal", "beast_coal", "beast_shell", "beast_fury"
    ruff = "beast_shell"
    glaive = ("beast_fury",)
    look = (6, 8, "beast/beast_fury")
    vein = "beast_fury"
    L, big = 21.0, 0.86

    def weapon(self, f, x, y, turn):
        t = Tool([" 445  ", "34  5 ", "33    ", "2334 5", " 2333 "], list(self.glaive), (1, 2))
        f.paint(t.at((x + 3, y), 40 + turn)); f.paint(t.at((x - 2, y + 2), 75 + turn))


def flit(b):
    """Beating wings all the time; the throw is a somersault of the feet."""
    D = b.draw
    A = {"idle": [D(i / 8.0) for i in range(8)],
         "walk": [D(i / 8.0, lean=14, grip=(-2, -1, 20)) for i in range(8)],
         "wind": [D(0.05, d=(-1, -1), lean=-8, mouth="open", grip=(-4, 0, 40)), D(0.0, d=(-3, -2), lean=-18, mouth="open", grip=(-7, -2, 90))],
         "hit": [D(0.0, d=(2, 1), lean=10, mouth="open", grip=(6, -4, 0), held=False, wing=(-30, 1.0)), D(0.0, d=(3, 1), lean=16, mouth="open", grip=(7, -5, 0), held=False, wing=(-55, 1.0)),
                 D(0.0, d=(1, 0), lean=6, grip=(4, -3, 0), held=False, wing=(-20, 0.6))],
         "hold": [D(i / 4.0) for i in range(4)]}
    return A


# =================================================================================================
# NURSES
# =================================================================================================

class Nurse:
    """A war-hive's surgeon: a lamp of honey under it, four wings too quick to see, needles for feet."""
    n, cell = 24, 64
    hide_, band, eye, light = "beast_coal", "beast_amber", "beast_fury", "beast_amber"
    ruff, glass = "beast_cream", "ice"
    pairs, size = 2, 1.0
    HEAD = [
        "    1    1  ",
        "   1    1   ",
        "  23344     ",
        " 2334455    ",
        "1233bcc45   ",
        "123bcdec4   ",
        "122bccde34  ",
        " 12abccd334 ",
        "  11aab2 34 ",
        "    112 3   ",
    ]

    def draw(self, k, d=(0, 0), curl=0.0, glow=0.0, lean=0.0, up=None):
        """curl: the tail swung under toward the patient, 0..1."""
        f, S = Fig(), self.size
        dx, dy = d
        up = int(k * 4) % 2 if up is None else up
        self.wings(f, 11 + dx, 8 + dy, up, 1)
        # abdomen, banded, its tip alight
        a = math.radians(146 - 70 * curl - lean)
        x0, y0 = 9 + dx, 11.5 + dy
        pts = [(x0, y0), (x0 + 5 * S * math.cos(a), y0 + 5 * S * math.sin(a)), (x0 + 11 * S * math.cos(a - 0.3 * curl), y0 + 11 * S * math.sin(a - 0.3 * curl))]
        e = pts[-1]
        cells = tube(f, pts, (3.2 * S, 5.2 * S, 2.2 * S), self.band, None, hi=5)
        ux, uy = math.cos(a - 0.2 * curl), math.sin(a - 0.2 * curl)
        for (x, y), c in cells.items():
            u = (x - x0) * ux + (y - y0) * uy
            if 1.0 < u % 3.6 < 2.6:
                f.px[x, y] = (self.hide_, max(1, c[1] - 1))
        st = (e[0] + 4.5 * math.cos(a - 0.6 * curl), e[1] + 4.5 * math.sin(a - 0.6 * curl))
        spike(f, e, st, 2.4, "steel")
        if glow > 0:
            f.dot(self.light, 5, (round(st[0]), round(st[1])), (round(st[0]) + 1, round(st[1])))
            if glow > 0.6:
                f.dot(self.light, 4, (round(st[0]) + 1, round(st[1]) + 1), (round(st[0]) + 1, round(st[1]) - 1), (round(st[0]) + 2, round(st[1])))
        # legs, hooked round a lantern
        for i, x in enumerate((11, 13.5, 16)):
            s = math.sin(2 * math.pi * k + i * 1.4) * 0.5
            f.limb([(x + dx, 12 + dy), (x + 1.8 + dx, 15 + dy), (x + 1.2 + dx + s, 18 + dy)], self.hide_, 1, 0)
        self.lantern(f, 15 + dx, 18 + dy, k)
        mass(f, [(12.5 + dx, 9.5 + dy, 4.4 * S, 4.0 * S)], self.ruff, furry(6), org=(dx, dy))
        self.gear(f, dx, dy, k)
        f.g(13 + dx, 0 + dy, self.HEAD, self.hide_, self.eye, rim=True)
        f.dot(self.light, 4, (18 + dx, -1 + dy), (23 + dx, -1 + dy)); f.dot(self.light, 5, (18 + dx, 0 + dy), (23 + dx, 0 + dy))
        self.wings(f, 10 + dx, 8 + dy, up, 0)
        self.top(f, dx, dy)
        return f, st

    def lantern(self, f, x, y, k):
        g = 5 if math.sin(2 * math.pi * k) > 0 else 4
        f.g(x - 2, y - 1, [" 344 ", "3bcd4", "2cde4", "2bcd3", " 122 "], "iron", self.light, rim=True)
        f.dot(self.light, g, (x, y + 1), (x + 1, y + 1))

    def wings(self, f, x, y, up, far):
        """Two or three blurred panes a side, one frame up and the next down."""
        for i in range(self.pairs):
            a = math.radians((-112 if up else -148) + i * (-44 if up else -32) + (30 if far else 0))
            L = (17 - 4 * i) * self.size
            cx, cy = x + L * 0.52 * math.cos(a), y + L * 0.52 * math.sin(a)
            cells = {}
            ca, sa = math.cos(a), math.sin(a)
            for yy in range(int(cy - L), int(cy + L)):
                for xx in range(int(cx - L), int(cx + L)):
                    u, v = (xx - cx) * ca + (yy - cy) * sa, -(xx - cx) * sa + (yy - cy) * ca
                    q = (u / (L * 0.55)) ** 2 + (v / (L * 0.17 * (1.0 + 0.5 * u / L))) ** 2
                    if q <= 1:
                        cells[xx, yy] = (self.glass, (5 if abs(v) < 0.5 or q > 0.7 and v < 0 else 3 if q > 0.7 else 4) - far - (u < -0.2 * L))
            f.paint(cells, rim=False)

    def gear(self, f, dx, dy, k): pass
    def top(self, f, dx, dy): pass


class RoyalNurse(Nurse):
    """The hive's own blood: white ruff, crimson bands, a crown, a bigger lamp."""
    hide_, band, eye, light = "beast_wine", "gold", "beast_fury", "pink"
    ruff, glass = "white", "pink"
    size, cell = 1.12, 72

    def top(self, f, dx, dy):
        f.g(13 + dx, -1 + dy, ["i  j  i", "hi iji hi"[:7], "ghhihhg"], "steel", "steel", "gold", rim=True)
        f.dot("pink", 5, (16 + dx, 1 + dy))

    def gear(self, f, dx, dy, k):
        # a train of silk
        for i in range(8):
            s = math.sin(2 * math.pi * k - i * 0.7) * 0.25 * i
            for j in range(3):
                f.dot("pink", (4, 3, 2)[j] if i % 3 else (5, 4, 3)[j], (round(9 - i + dx), round(6 + j + i * 0.5 + dy + s)))

    def lantern(self, f, x, y, k):
        g = 5 if math.sin(2 * math.pi * k) > 0 else 4
        f.g(x - 3, y - 2, ["  hih  ", " ghihg ", " gbcdh ", "gbcdeeh", "gbcddeh", " gbccg ", "  ggg  "], "steel", self.light, "gold", rim=True)
        f.dot(self.light, g, (x, y + 1), (x + 1, y + 1), (x + 1, y))


class SwiftNurse(Nurse):
    """Three pairs of wings and a teal lamp: there before the wound opens."""
    hide_, band, eye, light = "beast_rust", "beast_cream", "beast_fury", "beast_fury"
    ruff, glass = "beast_ochre", "beast_fury"
    pairs, size = 3, 0.94


def tend(b):
    D = b.draw
    A = {"idle": [D(i / 4.0, d=(0, (0, 1, 1, 0)[i]))[0] for i in range(4)],
         "walk": [D(i / 6.0, d=(1, (0, 0, 1, 1, 1, 0)[i]), lean=-18, up=i % 2)[0] for i in range(6)]}
    loop = [D(i / 4.0, d=(1, (0, 0, 1, 0)[i]), curl=1.0, glow=(0.5, 1, 0.5, 1)[i]) for i in range(4)]
    A["loop"] = [q[0] for q in loop]
    A["hit"] = [D(0.0, d=(1, -1), curl=0.6, glow=1)[0], D(0.25, d=(1, 0), curl=1.0, glow=1)[0], D(0.5, d=(0, 0), curl=0.5, glow=0.5)[0]]
    return A, loop[0][1]


# =================================================================================================
# NESTS
# =================================================================================================

class Nest:
    """A brood that carries its own burrow: tiers of shell on a dozen legs, eggs alight in the crown, a maw in front."""
    n, foot, cell = 28, 27, 64
    shell, twig, egg, leg, eye = "beast_umber", "bone", EYE, "beast_rust", EYE
    tex = staticmethod(hide(6))

    def draw(self, d=(0, 0), t=0.0, step=None, maw=0.2, glow=0.0, squash=0):
        f = Fig()
        dx, dy = d
        self.feet(f, dx, dy, t, step, 1)
        self.behind(f, dx, dy, t)
        mass(f, [(14 + dx, 19.5 + dy, 13.4, 6.0)], self.shell, self.tex, org=(dx, dy))
        for i in range(-1, 27, 4):
            x = i + 2 + dx
            spike(f, (x, 21 + dy), (x + (i - 12) * 0.16, 25.5 + dy), 4.0, self.shell, hi=4)
        mass(f, [(13.5 + dx, 13.0 + dy + squash, 11.4, 7.6)], self.shell, self.tex, bias=0.05, org=(dx, dy))
        # the bowl and its eggs
        for i, (x, y, r) in enumerate(((7.4, 3.6, 3.1), (19.4, 3.6, 3.1), (13.4, 1.4, 4.0))):
            s = math.sin(2 * math.pi * (t + i * 0.3))
            f.ball(x + dx, y + dy + squash, r, r * 1.2, self.egg, lo=1, hi=5 if s > 0 or glow else 4)
            f.dot(self.egg, 1, (round(x + dx + s * 0.6), round(y + 1 + dy + squash)), (round(x + dx + s * 0.6), round(y + 2 + dy + squash)))
        self.rim(f, dx, dy + squash, t)
        self.face(f, dx, dy + squash, t, maw, glow)
        self.feet(f, dx, dy, t, step, 0)
        self.extra(f, dx, dy + squash, t)
        return f

    def rim(self, f, dx, dy, t):
        """Bone and briar woven round the eggs."""
        for i, (x, tx, ty) in enumerate(((3, -1, 0), (6, 3, 2.4), (10, 8.4, 4.2), (14, 14.6, 4.8), (18, 20, 4), (21, 24.6, 2.4), (24, 29, 0))):
            spike(f, (x + dx, 8.4 + dy), (tx + dx, ty + dy), 3.8, self.twig, hi=5 if i % 2 else 4)
        for x in range(3, 25):
            f.dot(self.twig, (3, 4, 2, 3)[x % 4], (x + dx, 8 + dy)); f.dot(self.twig, (1, 2, 2, 1)[x % 4], (x + dx, 9 + dy))

    def face(self, f, dx, dy, t, maw, glow):
        """From the side: a snout pushed out of the shell, its lips parting forward, three embers over it."""
        y, h = 16.2 + dy, 0.9 + 2.9 * maw
        cells = {}
        for X in range(14, 29):
            half = h * min(1.0, (X - 13.0) / 9.0) ** 0.8 + 0.4
            for Y in range(round(y - half), round(y + half) + 1):
                hot = glow and X > 17 and abs(Y - y) < half * 0.7
                cells[X + round(dx), Y] = (self.egg, 3 + (X > 20) + (X > 24)) if hot else ("red", 0 if X < 19 else 1 if X < 24 else 2)
        f.paint(cells, False)
        tube(f, [(12 + dx, y + 2.4), (19.5 + dx, y + 2.6 + h * 0.8), (26.5 + dx, y + 1.0 + h)], (3.0, 2.5, 1.5), self.shell, self.tex, 1)
        for x, b in ((20.4, 0), (24.6, 1)):
            spike(f, (x + dx, y + 1.6 + h - b * 0.4), (x + 0.6 + dx, y - 1.6 + h - b * 0.4), 2.2)
        tube(f, [(12 + dx, y - 1.4), (20 + dx, y - 2.2 - h * 0.8), (28 + dx, y - 0.6 - h)], (3.6, 3.1, 1.9), self.shell, self.tex, 0)
        for x, L in ((18.4, 3.0), (22.6, 3.4), (27.0, 4.0)):
            spike(f, (x + dx, y - 0.6 - h * (0.8 if x < 20 else 0.95)), (x + 0.4 + dx, y - 0.6 - h * (0.8 if x < 20 else 0.95) + L), 2.4)
        look = "ember" if self.eye == EYE else "ember/" + self.eye
        for ex, ey in ((9, 13), (13, 11), (18, 11)):
            f.eye(round(ex + dx), round(ey + dy), look)

    def feet(self, f, dx, dy, t, step, far):
        """Small legs that never keep time with each other."""
        for i in range(5):
            x = 3.5 + i * 5.2 + (2.4 if far else 0)
            q = (0.0 if step is None else step) + i * 0.37 + far * 0.5
            up = 0 if step is None else max(0.0, math.sin(2 * math.pi * q)) * 2.4
            sw = 0 if step is None else 2.4 * math.cos(2 * math.pi * q)
            out = (x - 14) * 0.18
            fx, fy = x + out + sw, self.foot - 1 - up - far
            f.limb([(x + dx, 21 + dy), (x + out * 1.6 + dx * 0.5 + sw * 0.4, 22 - up * 0.6 + dy), (fx, fy)], self.leg, 2, far)
            f.dot("bone", 5 - far, (round(fx), round(fy) + 1))

    def behind(self, f, dx, dy, t): pass
    def extra(self, f, dx, dy, t): pass


class CreeperNest(Nest):
    """All feelers: it is never where its edge is."""
    shell, twig, egg, leg, eye = "beast_wine", "beast_moor", "beast_fury", "beast_moor", "beast_fury"

    def feeler(self, f, x, y, tx, ty, t, ph, dark=0):
        s = math.sin(2 * math.pi * (t + ph))
        pts = [(x, y), ((x * 2 + tx) / 3 + s * 0.8, (y * 2 + ty) / 3), ((x + tx * 2) / 3 - s * 1.2, (y + ty * 2) / 3 - 0.6), (tx + s * 2.4, ty + s * 0.6)]
        tube(f, pts, (2.0, 1.6, 1.2, 0.8), "beast_moor", None, dark)
        e = pts[-1]
        f.ball(e[0], e[1], 1.5, 1.4, "beast_fury", lo=3 - dark, hi=5)

    def behind(self, f, dx, dy, t):
        for x, tx, ty, ph in ((7, 0, -8, 0.0), (14, 11, -11, 0.4), (20, 26, -9, 0.7)):
            self.feeler(f, x + dx, 10 + dy, tx + dx, ty + dy, t, ph, 1)

    def extra(self, f, dx, dy, t):
        for x, y, tx, ty, ph in ((3, 19, -7, 14, 0.2), (2, 22, -8, 24, 0.55), (25, 21, 34, 23, 0.85)):
            self.feeler(f, x + dx, y + dy, tx + dx, ty + dy, t, ph)


class StoneNest(Nest):
    """Slab over slab, banded in iron, the eggs behind a grille."""
    shell, twig, egg, leg, eye = "stone", "iron", "orange", "iron", "orange"
    tex = staticmethod(lambda x, y: -0.9 if (x + (y // 4) * 3) % 7 == 0 or y % 4 == 3 else 0.9 if y % 4 == 0 else 0.4)

    def extra(self, f, dx, dy, t):
        for y, x0, x1 in ((18, 0, 11),):
            for x in range(x0, x1):
                f.dot("iron", 4, (x + dx, y + dy)); f.dot("iron", 2, (x + dx, y + 1 + dy))
            for x in range(x0 + 1, x1, 4):
                f.dot("gold", 5, (x + dx, y + dy)); f.dot("gold", 3, (x + dx, y + 1 + dy))
        f.g(2 + dx, 12 + dy, SKULL, "bone", rim=True)


def brood(b):
    D = b.draw
    return {
        "idle": [D(t=i / 4.0, squash=(0, 0, 1, 1)[i], maw=(0.1, 0.2, 0.3, 0.2)[i]) for i in range(4)],
        "walk": [D(d=((0, 1, 1, 0, 0, -1, -1, 0)[i], (0, 0, -1, -1, 0, 0, -1, -1)[i]), t=i / 8.0, step=i / 8.0) for i in range(8)],
        "wind": [D(d=(-1, 0), t=0.1, maw=0.0, squash=1, glow=1), D(d=(-2, 1), t=0.2, maw=0.1, squash=2, glow=1)],
        "hit": [D(d=(1, -1), t=0.4, maw=1.3, glow=1, squash=-1), D(d=(1, 0), t=0.6, maw=0.9, glow=1), D(t=0.8, maw=0.5)],
        "hold": [D(t=0.0, maw=0.2, glow=0), D(t=0.5, maw=0.35, glow=1, squash=1)],
    }


# =================================================================================================
# THE PACK ALPHA
# =================================================================================================

LION_SHUT = [
    "   34444       ",
    " 334344445     ",
    " 3b4444444     ",
    " 2334443344    ",
    " 23344430 45   ",
    " 233444443445  ",
    " 2233444444ckl ",
    " 122334444bckk#",
    " 12223344bbcccd",
    "  1122233aaaaa ",
    "  111222bWbbW  ",
    "   1112bbbcc   ",
    "     11abbb    ",
    "       abb     ",
]
LION_OPEN = [
    "   34444        ",
    " 334344445      ",
    " 3b4444444   kl ",
    " 2334443344 ckk#",
    " 23344430 4bccd ",
    " 23344444bbcccc ",
    " 2233444baaaWaW ",
    " 12233441kk     ",
    " 1222333kkll    ",
    "  112223kklm    ",
    "  1112221kkl W  ",
    "   11122bkkWbbW ",
    "    111bbbbbcc  ",
    "     11abbbbc   ",
    "       aabb     ",
]


class PackAlpha(Quad):
    """The lion that leads: a mane of banked fire, a crown, the pack's banner and its kills on a chain."""
    n, foot, cell = 32, 30, 96
    hip, sho, rump = (6, 18), (21, 17), (1, 15)
    hind, fore = (7.5, 6.5), (7.5, 6.5)
    hr, fr = (4.6, 2.7, 1.8), (4.0, 2.6, 1.9)
    hock, wrist, stand = (-2.0, -3.8), (-0.4, -3.2), (-1.0, 0.0)
    far = (3.5, -1)
    head0, neck, neck_r, neck_ramp = (25, 11), (21, 13), (7.0, 6.0), "beast_ochre"
    step, lift = 5.6, 3.4
    phases = (0.0, 0.45, 0.5, 0.95)
    hide_ = leg = "beast_ochre"
    eye = "beast_fury"

    def body(self, f, t):
        flag("red", 9, 9, 24, 11)(f, t)
        mass(f, [(5.5, 17, 6.6, 6.8), (12, 16.5, 7.5, 5.8), (20, 16, 8, 8.8)], self.hide_, hide(9))
        # harness and trophies
        for x in (12, 13):
            for y in range(10, 23):
                f.dot("leather", 4 if x == 13 else 2, (x, y))
        f.g(9, 9, [" 344444 ", "3h3443h4", "23333333", " 111111 "], "iron", "steel", "gold", rim=True)
        s = round(math.sin(2 * math.pi * t) * 0.6)
        f.g(9 + s, 20, SKULL, "bone", rim=True)

    def tail_(self, f, at, p):
        x, y = at
        s = p.tail
        pts = [(x + 2, y), (x - 4, y + 1 + s * 0.6), (x - 8, y - 4 + s * 1.6), (x - 9 + s * 1.4, y - 10 + s)]
        tube(f, pts, (2.0, 1.5, 1.3, 1.1), self.hide_)
        e = pts[-1]
        for dx, dy in ((-4, -4), (0, -7), (3, -4)):
            spike(f, (e[0], e[1] + 1), (e[0] + dx, e[1] + dy), 3.0, "fire", hi=5)

    caps = (("hip", -1, -1, 6.4, 7.4, "iron", "gold"),)

    def over(self, f, J, p):
        super().over(f, J, p)
        x, y = J(self.hip)
        x, y = round(x), round(y)
        f.g(x - 3, y - 6, [" d ", "cde", "bcd", " b "], "steel", "red", rim=True)
        for bx, tx, ty in ((-5, -10, -8), (-2, -5, -13), (2, 1, -13)):
            spike(f, (x + bx, y - 5), (x + tx, y + ty), 3.4, "gold")

    def head(self, mouth, t):
        key = ("head", mouth, round(t * 8) % 8)
        if key not in self._body:
            self._body[key] = native(lambda f: self.face(f, 0 if mouth == "shut" else 4, t), (42.8, 31.7))
        return self._body[key]

    def face(self, f, gape, t):
        """A long furrowed snout under a heavy brow, out of three rings of mane; the crown sits on the brow."""
        R, dark, fire, g = "beast_lion", "beast_mane2", "beast_mane", gape
        tuft(f, 39, 28, 62, 298, 15, 16, 6.4, dark, 2.0, 3, -2, t)
        tuft(f, 39, 28, 70, 290, 13, 13, 6, fire, 2.4, 4, -2, t + 0.2)
        tuft(f, 41, 28, 84, 280, 10, 9, 5, fire, 3.2, 5, -1, t + 0.4)
        # the jaw, its beard, the throat
        tuft(f, 47 - g * 0.4, 38 + g, 50, 128, 6, 9, 3.8, dark, 2.6, 6, 0, t)
        stroke(f, [(42, 34.4 + g * 0.5), (47 - g * 0.2, 38.4 + g), (52 - g * 0.5, 37.4 + g)], (2.8, 2.5, 1.0), R, 2.1, 1.4, 0.4)
        tuft(f, 47 - g * 0.4, 39 + g, 58, 120, 5, 7, 3.2, fire, 2.8, 8, 0, t + 0.3)
        f.paint({(X, Y): ("beast_maw", 1 if Y < 36 + g else 2) for X in range(45, 55 - g // 2) for Y in range(32, 38 + g) if Y < 38 + g - (X - 45) * 0.14}, False)
        stroke(f, [(47, 36 + g * 0.8), (50.4, 35.6 + g * 0.8)], (0.8, 0.6), "beast_maw", 3.0, 0.8, 0.3, rim=False)
        # skull, cheek, snout, lip
        stroke(f, [(38, 27), (44, 24.6), (50, 27.4), (55, 30)], (6.4, 7.0, 4.7, 2.7), R, 2.6, 1.7, 0.3)
        stroke(f, [(41, 32), (45, 33), (49, 31.8)], (2.5, 2.7, 1.3), R, 3.0, 1.3, 0.2)
        stroke(f, [(49.4, 31.4), (52.6, 32.2), (55.4, 31.6)], (1.4, 1.7, 1.1), R, 4.0, 0.9, 0.1, rim=False)
        for q in ([(49.2, 24.6), (50.8, 27), (50, 29.8)], [(52, 26.4), (53.2, 28.2), (52.4, 30.4)], [(42.6, 26), (44, 29), (43, 32)]):
            carve(f, q, (R,))
        f.dot(dark, 2, (55, 27), (56, 27), (57, 28), (56, 28), (57, 29), (55, 28)); f.dot(dark, 4, (56, 27)); f.dot(R, 0, (54, 27), (54, 28), (55, 29), (56, 30))
        for x, y, h, w in ((53.8, 32.8, 5.4, 1.25), (50.8, 33.2, 2.4, 0.8), (48.2, 33.2, 2.2, 0.7)):
            fang(f, x, y, 0.4, h, w)
        fang(f, 51.8 - g * 0.4, 36.8 + g, 0.3, -4.2, 1.0, 0.3)
        socket(f, 47.4, 23.8, 2.5, 1.5, (0.7, 0.1))
        stroke(f, [(41.6, 21.6), (46, 19.6), (50.6, 22), (52.4, 24.4)], (1.8, 2.2, 1.7, 0.6), R, 3.4, 1.6, 0.2)
        f.ball(38.4, 19.4, 2.6, 2.8, R, lo=1, hi=4); f.ball(38.8, 20, 1.2, 1.5, dark, lo=1, hi=2, rim=False)
        for x, y, deg, L in ((38, 17.8, -122, 7), (41, 16.6, -108, 9), (44.4, 16.2, -95, 11), (48, 17.2, -80, 9), (51, 19, -66, 7)):
            plate(f, x, y + 1.5, deg, L, 3.6, "gold", base=2.9)
        stroke(f, [(36.6, 18.8), (44, 17.2), (52, 20.8)], (1.1, 1.2, 0.9), "gold", 3.4, 1.3, 0)
        f.dot("red", 4, (40, 18), (44, 17), (48, 18))


# =================================================================================================
# THE SKY EAGLE
# =================================================================================================

EAGLE_SHUT = [
    "   33445       ",
    "  3344455      ",
    " 233444455     ",
    " 2334444455    ",
    "22334444444cc  ",
    "223344444bccdd ",
    " 22334444bccdde",
    " 12233333abbcdd",
    "  112222  aa cd",
    "   1112      c ",
]
EAGLE_OPEN = [
    "   33445       ",
    "  3344455      ",
    " 233444455     ",
    " 2334444455 dd ",
    "2233444444bccdd",
    "223344444bbccdd",
    " 22334443a kl d",
    " 1223333 kkl c ",
    "  112222bbl    ",
    "   1112 abcc   ",
    "          ab   ",
]


class Eagle:
    """Bronze and bone: a helm for a head, steel in every flight feather, talons that carry chains."""
    n, cell = 32, 112
    L = 30.0

    def draw(self, k, d=(0, 0), lean=0.0, mouth="shut", talon=0.0, wing=None):
        f = Fig()
        lift, spread = wing or beat(k)
        dx, dy = d[0], d[1] + (1 if -20 < lift < 30 else 0) - (1 if lift < -30 else 0)
        root = (16 + dx, 14 + dy)
        plume(f, (root[0] + 5, root[1] - 1), lift * 0.9 + 6, spread, self.L * 0.9, "beast_umber", "iron", "beast_umber", 1, 8, lean - 26)
        a = math.radians(lean)
        R = lambda x, y: (16 + dx + (x - 16) * math.cos(a) - (y - 16) * math.sin(a), 16 + dy + (x - 16) * math.sin(a) + (y - 16) * math.cos(a))
        # tail fan
        for i in range(5):
            e = R(-7 + abs(i - 2) * 1.2, 17 + i * 2.2 + math.sin(2 * math.pi * k) * 0.8)
            blade(f, R(8, 18), e, 3.6, "beast_cream" if i % 2 else "beast_umber", "steel", i % 2 == 0)
        # legs
        for i, o in ((1, 3), (0, 0)):
            p0, p1 = R(14 + o, 20), R(14 + o + 1 + talon * 6, 24 - talon * 1.5)
            tube(f, [p0, p1], (2.6, 1.6), "beast_umber", furry(2), i)
            x, y = p1
            for q in (-0.5, 0.35, 1.2):
                b = q + 0.7 - talon * 1.1
                spike(f, (x, y), (x + 5.2 * math.cos(b), y + 5.2 * math.sin(b)), 2.2, "steel", hi=5 - i)
        o = (round(16 + dx), round(16 + dy))
        mass(f, [R(9, 17.5) + (5.6, 4.4), R(15, 16.5) + (7, 6.2), R(20, 14.5) + (5.6, 6.0)], "beast_umber", scaly(1, 3, 3), org=o)
        mass(f, [R(20.5, 17.5) + (4.4, 4.2)], "beast_cream", scaly(0, 3, 3), org=o, rim=False)
        c = R(20, 20.5)
        f.g(round(c[0]) - 3, round(c[1]) - 2, ["ghihh", "hbcdh", "gbccg", " ggg "], "steel", "red", "gold", rim=True)
        plume(f, root, lift, spread, self.L, "beast_ochre", "steel", "beast_rust", 0, 9, lean)
        h = R(23, 11)
        mass(f, [((R(20, 14)[0] + h[0]) / 2, (R(20, 14)[1] + h[1]) / 2, 4.6, 4.4)], "beast_cream", furry(3), org=o)
        # a crest of blades and a gilt mask
        for i, (bx, by, tx, ty) in enumerate(((-2, 0, -11, 3), (-2, -2, -11, -3), (0, -4, -8, -9))):
            q = math.sin(2 * math.pi * k + i) * 0.8
            blade(f, (h[0] + bx, h[1] + by), (h[0] + tx, h[1] + ty + q), 3.0, "red", "gold", 0)
        f.paint(Tool(EAGLE_SHUT if mouth == "shut" else EAGLE_OPEN, ["steel", "gold", "beast_fury", "red"], (4, 7), eye=(7, 4 if mouth == "shut" else 3, "beast_big")).at((round(h[0]), round(h[1])), round(lean * 0.45)))
        return f


def soar(b):
    D = b.draw
    return {
        "idle": [D(i / 8.0) for i in range(8)],
        "walk": [D(i / 8.0, lean=6) for i in range(8)],
        "wind": [D(0.0, d=(-2, -2), lean=-14, mouth="open", wing=(60, 1.0)), D(0.0, d=(-4, -4), lean=-24, mouth="open", talon=0.4, wing=(80, 1.0))],
        "hit": [D(0.0, d=(4, 1), lean=14, mouth="open", talon=1.0, wing=(20, 1.0)), D(0.0, d=(7, 4), lean=22, mouth="open", talon=1.0, wing=(-46, 1.0)), D(0.0, d=(4, 2), lean=8, mouth="shut", talon=0.6, wing=(-58, 0.9))],
        "rest": [D(0.0, d=(2, 0), lean=0, talon=0.2, wing=(-20, 0.7)), D(0.0, d=(0, 0), wing=(30, 0.7))],
        "hold": [D(i / 4.0) for i in range(4)],
    }


# =================================================================================================
# THE DRAGON
# =================================================================================================

DRAKE_UP = [
    "      345             ",
    "     34455   5        ",
    "   23444455 45    55  ",
    "  2334444455554 4455  ",
    " 12333444445555455#   ",
    "1233334444444444444455",
    "1233344444444444444444",
    " 122233333333333333344",
    "  11112111111111111113",
    "        W     W    W  ",
]
DRAKE_LOW = [
    "        W     W   ",
    " 23333444444444445",
    "12333333444444445 ",
    " 1223333333334444 ",
    "  1112222223333   ",
    "      1 1 1       ",
]


class Dragon:
    """Crimson and ember, plated in coal and gold: fire shows wherever the scales part."""
    n, cell, L = 50, 136, 44.0
    hide_, belly, web, plate = "beast_drake", "beast_ember", "beast_ember", "beast_coal"

    def __init__(self):
        self._j = {}

    def skull(self, g):
        """Two jaws on a hinge, a crown of horns, a gold band over the brow."""
        if g not in self._j:
            def fn(f):
                for a, b, c, w in (((3, 4), (-4, 3), (-9, -3), 4.4), ((4, 7), (-2, 9), (-7, 7), 3.2)):
                    curve(f, [a, b, c], w)
                a, b = math.radians(-g * 0.6), math.radians(g)
                f.paint(Tool(DRAKE_LOW, [self.hide_, "bone", EYE, "red"], (3, 1)).at((4, 9), g))
                if g:
                    f.paint(poly([(5, 7), (5 + 13 * math.cos(a), 7 + 13 * math.sin(a)), (5 + 11 * math.cos(b), 9 + 11 * math.sin(b)), (5, 9)],
                                 lambda x, y: ("fire", max(1, min(5, 5 - int(math.hypot(x - 6, y - 8) * 0.4))))), rim=False)
                curve(f, [(6, 4), (0, -3), (-8, -10)], 6.2)
                f.dot("gold", 4, (1, -2), (2, -2), (1, -1), (2, 0), (3, -1), (3, 0)); f.dot("gold", 5, (2, -1))
                f.paint(Tool(DRAKE_UP, [self.hide_, "bone", EYE, "red"], (4, 6)).at((4, 6), -g * 0.6))
            self._j[g] = piece(fn, (4, 7), (7 if g < 20 else 6, 4 if g < 20 else 3, "beast_big"))
        return self._j[g]

    def draw(self, k, d=(0, 0), aim=0.0, gape=0, heat=0.0, reach=0.0, lean=0.0, wing=None):
        f = Fig()
        lift, spread = wing or beat(k)
        bob = (2 if -20 < lift < 30 else 0) - (1 if lift < -30 else 0)
        dx, dy = d[0], d[1] + bob
        t = k
        X = lambda x, y: (x + dx, y + dy)
        w = lambda ph, a=1.0: a * math.sin(2 * math.pi * (t - ph))
        lit = 5 if heat > 0.5 or w(0) > 0.2 else 4
        # far wing
        skin(f, X(31, 17), lift * 0.92 + 6, spread, self.L * 0.94, self.web, self.hide_, X(24, 25), 1, fingers=4, lean=lean - 34)
        # tail
        tail = [X(12, 29), X(4, 35 + w(0.1)), X(-4, 36 + w(0.25, 1.6)), X(-10, 31 + w(0.4, 2.4)), X(-12 + w(0.5, 1.0), 23 + w(0.5, 2.6))]
        rad = (6.0, 4.2, 3.0, 2.0, 1.2)
        self.ridge(f, tail, rad, 0.0)
        tube(f, tail, rad, self.hide_, scaly(1, 4, 3))
        e = tail[-1]
        for a, L in ((-70, 9), (-130, 8), (-20, 6), (-175, 6)):
            r = math.radians(a + w(0.5, 10))
            spike(f, e, (e[0] + L * math.cos(r), e[1] + L * math.sin(r)), 3.8, "bone")
        self.leg(f, X, 18, 33, 1, w)
        self.leg(f, X, 34, 29, 1, w, True)
        # neck, then the trunk over its root
        a = math.radians(aim)
        base = X(35, 21)
        hx, hy = base[0] + 7 + (6 + reach) * math.cos(a), base[1] - 8 + (13 + reach) * math.sin(a)
        mid = (base[0] + 6.5 - 1.5 * math.sin(a), (base[1] * 0.6 + hy * 0.4) - 3 - 2 * math.cos(a))
        neck = [base, mid, (hx - 1, hy + 1)]
        self.ridge(f, neck, (7.0, 5.2, 4.2), 0.3)
        o = (round(base[0]), round(base[1]))
        cells = tube(f, neck, (7.4, 5.4, 4.4), self.hide_, scaly(2, 4, 3), org=o)
        self.scutes(f, cells, neck, (7.4, 5.4, 4.4), lit, heat, t)
        o = (dx, dy)
        body = mass(f, [X(14, 29) + (8, 7.6), X(21, 28) + (9.6, 9.4), X(30, 25) + (10.4, 10.6)], self.hide_, scaly(0, 4, 3), org=o)
        # belly plates, fire between them
        for (x, y), c in body.items():
            u, v = x - dx, y - dy
            edge = 31.5 + (u - 24) * -0.16 + (0 if u < 32 else (u - 32) * -0.9)
            if v > edge:
                q = (u + int((v - edge) * 0.5)) % 5
                f.px[x, y] = ("fire", lit - (0 if heat > 0.5 else 1)) if q == 0 and v > edge + 1 else ("beast_ochre", max(1, min(5, 5 - int((v - edge) * 0.7) - (1 if q == 1 else 0))))
        # a back of black plate, each under the next, gilt along the edge, spined down the middle
        ovals = ((6.5, 26.6, 5.0, 4.0), (12, 23.6, 5.4, 4.6), (18.5, 20.6, 5.6, 5.0), (25.5, 17.8, 5.8, 5.2), (33, 16.4, 5.0, 4.8))
        for x, y, tx, ty in ((7, 23, 0, 16), (12.5, 19.5, 7, 10.5), (19, 16.2, 15.5, 6), (26, 13.4, 23.6, 3), (33, 12.2, 32, 3.5)):
            c = X(x, y + 2)
            spike(f, c, X(tx, ty), 5.0, "bone")
        for x, y, rx, ry in ovals:
            c = X(x, y)
            low = c[1] + 1.5
            cells = mass(f, [(c[0], c[1], rx, ry)], self.plate, None, hi=4, bias=-0.05, clip=lambda u, v: v <= low + (u - c[0]) * -0.45)
            edge = {}
            for u, v in cells:
                edge[u] = max(edge.get(u, -99), v)
            for u, v in edge.items():
                f.dot("gold", 4 if u % 3 else 5, (u, v))
        # the harness: a red stone in a gold boss, chained
        c = X(33, 27)
        f.g(round(c[0]) - 3, round(c[1]) - 3, ["  hih  ", " hbcdh ", "gbcdeeh", "gbccdeh", " gbbch ", "  ggg  "], "steel", "beast_fury", "gold", rim=True)
        for i in range(12):
            q = (round(c[0]) - 4 - i, round(c[1] + 2.5 * math.sin(math.pi * i / 11.0)))
            f.dot("iron", 5 if i % 2 else 3, q)
        self.leg(f, X, 13, 35, 0, w)
        self.leg(f, X, 29, 32, 0, w, True)
        # near wing
        skin(f, X(23, 19), lift, spread, self.L, self.web, self.hide_, X(11, 27), 0, fingers=5, vein="fire", lean=lean, torn=7)
        c = X(23, 19)
        mass(f, [(c[0], c[1], 5.0, 4.6)], self.hide_, scaly(5, 4, 3), hi=5, bias=0.03)
        f.dot("gold", 5, (round(c[0]) + 1, round(c[1]) - 1), (round(c[0]) - 2, round(c[1]) + 1)); f.dot("gold", 4, *[(round(c[0]) - 3 + i, round(c[1]) + 4) for i in range(7)])
        hd = self.skull(gape)
        f.paint(hd.at((round(hx), round(hy)), round(aim * 0.9)))
        b = math.radians(aim * 0.9)
        # throat coals
        tip = (hx + 14 * math.cos(b) - 0.5 * math.sin(b), hy + 14 * math.sin(b) + 1.5 * math.cos(b))
        return f, tip

    def ridge(self, f, pts, rad, k0):
        """Spines down the back of a neck or tail."""
        runs = along(pts, rad)
        for i in range(3, len(runs) - 2, 6):
            x, y, r, _ = runs[i]
            x2, y2 = runs[min(len(runs) - 1, i + 1)][:2]
            a = math.atan2(y2 - y, x2 - x)
            nx, ny = math.sin(a), -math.cos(a)
            if ny > 0.35 or (ny > 0 and nx > 0):
                nx, ny = -nx, -ny
            h = 3.2 + r * 0.5
            spike(f, (x + nx * r * 0.6, y + ny * r * 0.6), (x + nx * (r + h) - 1.6, y + ny * (r + h)), 3.6, "bone")

    def scutes(self, f, cells, pts, rad, lit, heat, t):
        """Throat plates along the underside, glowing between: brighter up the neck as the fire comes."""
        runs = along(pts, rad)
        n = len(runs)
        for (x, y), c in cells.items():
            i = min(range(n), key=lambda q: (runs[q][0] - x) ** 2 + (runs[q][1] - y) ** 2)
            cx, cy, r, _ = runs[i]
            x2, y2 = runs[min(n - 1, i + 2)][:2] if i < n - 2 else (cx * 2 - runs[i - 2][0], cy * 2 - runs[i - 2][1])
            a = math.atan2(y2 - cy, x2 - cx)
            v = -(x - cx) * math.sin(a) + (y - cy) * math.cos(a)
            if v > r * 0.22:
                hot = heat and (i / n - t * 2) % 0.5 < 0.25
                f.px[x, y] = ("fire", 5 if hot else lit - (0 if heat else 1)) if i % 4 == 0 or hot and v < r * 0.7 else ("beast_ochre", 4 if v < r * 0.65 else 3)

    def leg(self, f, X, x, y, dark, w, fore=False):
        """Tucked in flight, claws hanging open."""
        s = w(0.2 + 0.1 * dark, 0.8)
        if fore:
            pts = [X(x, y - 1), X(x + 1, y + 5), X(x + 6, y + 6 + s)]
            rad = (3.6, 2.6, 2.0)
        else:
            pts = [X(x, y - 4), X(x + 4, y + 3), X(x, y + 8), X(x + 3, y + 11 + s)]
            rad = (5.6, 4.0, 2.6, 2.2)
        tube(f, pts, rad, self.hide_, scaly(3, 4, 3) if not dark else None, dark)
        e = pts[-1]
        for a in (-0.2, 0.5, 1.2):
            spike(f, (e[0] + 1, e[1]), (e[0] + 1 + 5.4 * math.cos(a), e[1] + 5.4 * math.sin(a)), 2.6, "bone", hi=5 - dark)


def drake(b):
    D = b.draw
    A = {"idle": [D(i / 10.0)[0] for i in range(10)], "walk": [D(i / 10.0, reach=2, lean=6)[0] for i in range(10)],
         "hit": [D(0.0, d=(-2, -2), aim=-28, gape=16, heat=1, wing=(70, 1.0))[0], D(0.2, d=(0, -2), aim=-34, gape=30, heat=1, wing=(74, 1.0))[0], D(0.4, d=(1, 0), aim=-10, gape=16, heat=1, wing=(40, 1.0))[0]]}
    tips = []
    for i, aim in enumerate(AIMS):
        fr = [D(j / 8.0, aim=aim, gape=(26, 30, 28, 24)[j % 4], heat=1, reach=3 + (j % 2)) for j in range(8)]
        A["loop@%d" % i] = [q[0] for q in fr]
        tips.append(fr[1][1])
    return A, tips


# =================================================================================================
# THE TITAN
# =================================================================================================

TITAN_SHUT = [
    "    3444445     ",
    "   344444445    ",
    "  23444444455   ",
    " 2334444444455  ",
    " 23344444444555 ",
    " 22333444555555 ",
    " 2223344110001  ",
    " 12223340###002 ",
    " 12223340#ih#23 ",
    " 122223341##3345",
    "  12222333444145",
    "  1122233333114 ",
    "  112kkkkkkkkk  ",
    "  112W1W1WW1W1  ",
    "  1223313313324 ",
    "  1222333333344 ",
    "  1122233333344 ",
    "   11222333344  ",
    "     1112222    ",
]
TITAN_ROAR = [
    "    3444445     ",
    "   344444445    ",
    "  23444444455   ",
    " 2334444444455  ",
    " 23344444444555 ",
    " 22333444555555 ",
    " 2223344110001  ",
    " 12223340###002 ",
    " 12223340#ih#23 ",
    " 122223341##3345",
    "  12222333444145",
    "  1122233333114 ",
    "  112kkkkkkkkk  ",
    "  112W1W1WW1W1  ",
    "   1klllmmmlk   ",
    "   1kllmmmmlk   ",
    "   1kkkkkkkkk   ",
    "  1223313313324 ",
    "  1222333333344 ",
    "  1122233333344 ",
    "   11222333344  ",
    "     1112222    ",
]


class Titan:
    """An ape the size of a gatehouse, stone grown over it, a furnace where its heart was."""
    n, foot, cell = 40, 38, 116
    hide_, limbs, rock, fire = "beast_coal", "beast_ash", "beast_shell", "beast_amber"

    def draw(self, d=(0, 0), near=(23, 37), far=(37, 36), feet=((10, 0), (20, 0)), head=(0, 0, 0), roar=False, t=0.0, heat=0.0, front=False):
        """near, far: where the fists are. front: the near arm crosses before the head."""
        f = Fig()
        dx, dy = d[0], d[1] - 4
        g = 5 if heat or math.sin(2 * math.pi * t) > 0 else 4
        tex = furry(7)
        self.arm(f, (30 + dx, 15 + dy), far, 1, g)
        self.leg(f, (20 + dx, 27 + dy), feet[1], 1)
        # trunk: a wedge, shoulders over all
        o = (dx, dy)
        mass(f, [(12 + dx, 25 + dy, 8.4, 8.2), (18 + dx, 19 + dy, 11.5, 10.5), (25 + dx, 15 + dy, 10, 9.6)], self.hide_, tex, org=o)
        # a slab of stone for a breastbone, split over the furnace
        c = (27 + dx, 22 + dy)
        mass(f, [(c[0], c[1] - 1, 6.4, 6.4), (c[0] - 1, c[1] + 4, 4.6, 4.2)], self.rock, lambda u, v: -1.0 if rnd(u // 2, v // 2, 13) < 0.14 else 0, hi=4, bias=-0.12, org=(round(c[0]), round(c[1])))
        X, Y = round(c[0]), round(c[1])
        for a, b in (((0, 0), (-5, -4)), ((0, 0), (4, -5)), ((0, 0), (5, 2)), ((0, 0), (-1, 7)), ((0, 0), (-5, 2)), ((-3, -2), (-3, -6)), ((-1, 4), (2, 6))):
            f.dot(self.fire, g - 2, *line((X + a[0], Y + a[1]), (X + b[0], Y + b[1])))
        f.ball(X, Y, 2.8, 2.8, self.fire, lo=g - 2, hi=g, rim=False)
        f.dot(self.fire, 5, (X, Y), (X + 1, Y), (X, Y - 1), (X + 1, Y - 1))
        self.leg(f, (11 + dx, 28 + dy), feet[0], 0)
        # a belt of iron and what it has taken
        for x in range(4, 23):
            f.dot("iron", 4 if x % 4 else 5, (x + dx, 28 + dy + (x > 14) - (x > 19))); f.dot("iron", 2, (x + dx, 29 + dy + (x > 14) - (x > 19)))
        s = round(math.sin(2 * math.pi * t) * 0.7)
        f.g(13 + dx + s, 30 + dy, SKULL, "bone", rim=True)
        # crags on the back, fire in the cracks
        for x, y, rx, ry, tx, ty in ((5.5, 17, 4.6, 4.8, -3, 9), (11, 11.5, 5.4, 5.6, 3.5, -1), (19, 7.6, 6.0, 5.4, 14.5, -6)):
            self.crag(f, x + dx, y + dy, rx, ry, tx + dx, ty + dy, g)
        hx, hy = 27 + dx + head[0], 6 + dy + head[1]
        hd = piece(lambda q: self.skull(q, roar, g), (7, 9))
        if not front:
            f.part("head", (round(hx) + 2, round(hy) + 12))
            f.paint(hd.at((round(hx) + 4, round(hy) + 6), head[2]))
            f.part(None)
        self.arm(f, (15 + dx, 16 + dy), near, 0, g)
        self.crag(f, 14.5 + dx, 12.0 + dy, 7.0, 5.8, 7 + dx, -2 + dy, g)
        if front:
            f.part("head", (round(hx) + 2, round(hy) + 12))
            f.paint(hd.at((round(hx) + 4, round(hy) + 6), head[2]))
            f.part(None)
        return f

    def crag(self, f, x, y, rx, ry, tx, ty, g):
        spike(f, (x - 0.5, y - 1), (tx, ty), rx * 0.95, self.rock, hi=5)
        spike(f, (x + rx * 0.45, y - 1), ((tx + x) / 2 + rx * 0.5, (ty * 1.4 + y) / 2.4), rx * 0.7, self.rock, hi=4)
        mass(f, [(x, y, rx, ry)], self.rock, lambda u, v: -1.0 if rnd(u // 3, v // 2, 21) < 0.2 else 0.8 if rnd(u // 2, v // 2, 5) > 0.84 else 0, hi=5, org=(round(x), round(y)))
        X, Y = round(x), round(y)
        f.dot(self.fire, g - 1, (X - 2, Y - 1), (X - 1, Y), (X - 1, Y + 1), (X, Y + 2), (X + 1, Y + 1)); f.dot(self.fire, g, (X, Y + 1), (X - 2, Y))

    def skull(self, f, roar, g):
        # the far horn, the skull, the near horn sweeping forward over the brow
        curve(f, [(9, 2), (15, -1), (17, -9)], 4.0)
        f.g(0, 0, TITAN_ROAR if roar else TITAN_SHUT, "bone", "iron", self.fire, "red", rim=True)
        f.dot(self.fire, g, (9, 8), (10, 8)); f.dot(self.fire, 5, (10, 8))
        curve(f, [(4, 4), (-3, 1), (2, -9)], 5.2)
        j = 19 if roar else 15
        spike(f, (12.4, j), (14.6, j - 6), 3.0)

    def leg(self, f, hip, foot, dark):
        fx, fy = foot[0], self.foot - foot[1] - dark
        kn = (max(hip[0], fx) + 3, (hip[1] + fy) / 2 - 0.5)
        tube(f, [hip, kn, (fx, fy - 2)], (5.6, 4.6, 3.2), self.limbs, furry(5) if not dark else None, dark)
        c = {}
        for i in range(8):
            c[round(fx) - 2 + i, fy] = (self.limbs, max(1, (2, 2, 3, 3, 3, 4, 4, 4)[i] - dark))
            if 0 < i < 7:
                c[round(fx) - 2 + i, fy - 1] = (self.limbs, max(1, 3 - dark))
        f.paint({(x, round(y)): v for (x, y), v in c.items()})
        for i in (3, 5, 7):
            f.dot("bone", 4 - dark, (round(fx) - 2 + i, round(fy)))

    def arm(self, f, sh, fist, dark, g):
        """Longer than it is tall: a rock-plated forearm, a shackle, a fist like an anvil."""
        L = max(11.0, math.hypot(fist[0] - sh[0], fist[1] - sh[1]) / 2.0 + 0.6)
        el = ik(sh, (fist[0], fist[1] - 3), L, L, -1 if fist[1] > sh[1] else 1)
        tube(f, [sh, el], (6.0, 4.6), self.limbs, furry(3) if not dark else None, dark)
        a = math.atan2(fist[1] - el[1], fist[0] - el[0])
        ca, sa = math.cos(a), math.sin(a)
        wrist = (fist[0] - 4 * ca, fist[1] - 4 * sa)
        tube(f, [el, wrist], (5.0, 4.6), self.rock, lambda u, v: -1.0 if rnd(u // 3, v // 2, 9) < 0.22 else 0.7 if rnd(u // 2, v // 2, 2) > 0.8 else 0, dark, org=(round(el[0]), round(el[1])), hi=5)
        m = ((el[0] * 1.2 + wrist[0]) / 2.2, (el[1] * 1.2 + wrist[1]) / 2.2)
        if not dark:
            f.dot(self.fire, g - 1, (round(m[0]), round(m[1])), (round(m[0] + ca), round(m[1] + sa)), (round(m[0] + 2 * ca + 1), round(m[1] + 2 * sa))); f.dot(self.fire, g, (round(m[0] + ca), round(m[1] + sa)))
        # shackle and a length of chain
        for q in (-4, -3, -2, -1, 0, 1, 2, 3, 4):
            for r in (0, 1):
                f.dot("iron" if q % 3 else "gold", max(1, (4 if q < 0 else 3) - r - dark), (round(wrist[0] - q * sa + r * ca), round(wrist[1] + q * ca + r * sa)))
        f.ball(fist[0], fist[1] - 1.5, 5.4, 4.6, self.limbs, lo=1, hi=4 - dark)
        for i in range(4):
            q = (round(fist[0] - 2 + i * 2 + ca), round(fist[1] - 1 + sa * 1.5))
            f.dot("bone", 5 - dark, q); f.dot("bone", 3 - dark, (q[0], q[1] + 1))


def quake(b):
    D = b.draw
    A = {"idle": [D(d=(0, (0, 1, 1, 0)[i]), head=(0, (0, 0, 1, 1)[i], 0), t=i / 4.0) for i in range(4)], "walk": []}
    for i in range(8):
        k = i / 8.0
        def swing(ph, c, r, up):
            q = (k + ph) % 1.0
            if q < 0.55:
                return c + r * (1 - 2 * q / 0.55), 0
            s = (q - 0.55) / 0.45
            return c + r * (2 * s - 1), up * math.sin(math.pi * s)
        n, fa = swing(0.0, 23, 5, 5), swing(0.5, 37, 5, 5)
        h, g = swing(0.62, 11, 4.4, 3), swing(0.12, 20, 4.4, 3)
        up = -1 if i in (2, 3, 6, 7) else 0
        A["walk"].append(D(d=(0, up), near=(n[0], 37 - n[1]), far=(fa[0], 36 - fa[1]), feet=((h[0], round(h[1])), (g[0], round(g[1]))), head=(1 if i in (1, 2) else 0, 1 if i in (0, 4) else 0, 0), t=k))
    A["wind"] = [D(d=(-2, -1), near=(5, 14), far=(41, 9), head=(-1, -1, -6), t=0.1, feet=((9, 0), (19, 0))), D(d=(-4, -3), near=(7, -15), far=(30, -17), head=(-1, -1, -14), roar=True, t=0.2, heat=1, feet=((9, 0), (19, 0)), front=True)]
    A["hit"] = [D(d=(1, -2), near=(37, -10), far=(47, -3), head=(1, 0, -4), roar=True, t=0.4, heat=1, feet=((9, 0), (21, 0)), front=True),
                D(d=(5, 2), near=(42, 37), far=(48, 35), head=(3, 3, 12), roar=True, t=0.6, heat=1, feet=((10, 0), (22, 0))),
                D(d=(5, 2), near=(42, 38), far=(48, 36), head=(3, 2, 6), roar=True, t=0.8, heat=1, feet=((10, 0), (22, 0)))]
    A["rest"] = [D(d=(3, 1), near=(33, 37), far=(43, 36), head=(1, 1, 2), t=0.9, feet=((10, 0), (21, 0))), D(d=(1, 0), near=(25, 36), far=(38, 36), t=1.0)]
    return A


# =================================================================================================
# WHAT THEY THROW, AND THE MARKS THEY LEAVE
# =================================================================================================

SHOTS = {
    # name: (frames, ramps, solid)
    "bile": ([["...344..", "b.344554", "ab344555", "b.234454", "...233.."], ["..3444..", ".b344554", "bab34455", ".a233444", "...23..."], [".b.344..", "a.344555", ".b344555", "b.233444", "..b.33.."]], ["beast_bile", "beast_bile"], True),
    "bigbile": ([["....3444...", "b..34455544", ".b344555554", "ab234455555", ".b233444554", "b..22334444", "....2233..."], ["...34444...", ".b344555544", "b.344555554", "bab34455555", "b.233444554", ".a.2233444.", "....223...."],
                 [".b..3444...", "..344555544", "ab344555554", ".b234455555", "ab233444554", "..b22334444", "....2233..."]], ["beast_fury", "beast_fury"], True),
    "spit": ([["..344.", "b34455", "a23445", "..233."], [".b344.", ".34455", "b23445", ".a233."]], [EYE, EYE], True),
    "stink": ([["b.b.34.", ".c.3455", "bcb3445", ".b.234."], [".b..34.", "bcb3455", ".c.3445", "b.b.23."]], ["beast_cream", "gold"], True),
    "spine": ([["bc.........", "abc23344455", "bc........."], [".bc........", "abc23344455", ".bc........"]], ["bone", "beast_rust"], True),
    "needle": ([["bcd......", "abcd34445", "bcd......"], [".bcd.....", "abcd34445", ".bcd....."]], ["bone", "beast_fury"], True),
    "spike": ([["b..334.......", "bc2334444....", "bc23344444455", "bc1222334....", "b..122......."], [".b.334.......", "bc2334444....", "ab23344444455", "bc1222334....", ".b.122......."]], ["bone", "beast_wine"], True),
    "barb": ([["2334445....", "...........", "..2334445..", "...........", "2334445...."], [".2334445...", "...........", "2334445....", "...........", ".2334445..."]], ["bone"], True),
    "spear": ([["bc..33................", "abc.3344443...........", "abcd2344444444444.....", "abcd223344444444444455", "abcd222333334444......", "abc.1222233...........", "bc..11................"], [".bc.33................", "babc3344443...........", ".bcd2344444444444.....", "babc223344444444444455", ".bcd222333334444......", "babc1222233...........", ".bc.11................"]], ["bone", "beast_fury"], True),
    "sand": ([["2..3.44..", ".23.34455", "3.2344555", ".2.33445.", "2..2.34.."], [".2..344.3", "2.3344455", ".32344455", "2.2334454", ".3..23.."], ["3..2.34..", "..3344454", "2323445 5".replace(" ", "4"), ".3.234445", "2...3.4.."]], ["beast_sand"], False),
    "feather": ([["...bcddddd....", "3344bcdddddee.", "2333abcccccddee", "...abbbccc...."], ["....bcddddd...", "3344bcdddddee.", "2333abcccccddee", "....abbbccc..."]], ["beast_umber", "steel"], True),
    "brood": ([[".344..", "3445bc", "23445c", ".233b."], [".344b.", "34445c", "2344bc", ".233.."]], [EYE, "beast_rust"], True),
    "shard": ([["..3445..", "234b4455", "1233b344", "..122..."], ["..3445..", "2344b455", "123b3344", "..122..."]], ["stone", "orange"], True),
}
SPINS = {
    "glaive": ([".....4455...", "...3445.....", "..344.......", ".334......5.", ".333......5.", ".2333....45.", "..233344445.", "...2223344..", ".....222...."], "bone"),
    "crescent": (["......44555....", "....34455......", "...3444........", "..3344.........", "..334........5.", "..333........5.", "..3333......45.", "...33334..4445.", "....223344445..", "......222334..."], "gold"),
    "dartblade": ([".....45....", "...344.....", "..34....5..", ".233...45..", "..2344445..", "...22233..."], "beast_fury"),
}


def shot_sheet():
    names, rows, m, c = [], [], 13, 27
    for k, (fr, ramps, solid) in SHOTS.items():
        names.append(k)
        tools = [Tool(r, ramps, ((max(len(x) for x in r) - 1) / 2.0, (len(r) - 1) / 2.0)) for r in fr]
        for deg in fx.DIRS:
            row = []
            for i in range(3):
                px = tools[i % len(tools)].at((m, m), deg)
                row.append(fx.lined(px) if solid else px)
            rows.append(row)
    fx.sheet("shot_beasts", c, rows, names=names, dirs=9)
    rows = []
    for k, (r, ramp) in SPINS.items():
        t = Tool(r, [ramp], ((len(r[0]) - 1) / 2.0, (len(r) - 1) / 2.0))
        row = []
        for a in range(8):
            px = fx.lined(t.at((11, 11), a * 45))
            # a broken ring of light behind the edge
            for q in range(0, 70, 7):
                b = math.radians(a * 45 + 150 + q)
                px.setdefault((round(11 + 8.6 * math.cos(b)), round(11 + 8.6 * math.sin(b))), (ramp, 5 if q > 40 else 4))
            row.append(px)
        rows.append(row)
    fx.sheet("spin_beasts", 23, rows, names=list(SPINS))


def cuts():
    """Marks on the target, drawn along +x then turned: claws, jaws, a horn's thrust."""
    c, m = 45, 22
    grow, fade = (0.45, 0.85, 1.0, 1.0, 1.0, 1.0), (0.0, 0.0, 0.05, 0.3, 0.58, 0.82)

    def field(fn):
        """fn(u, v, k) gives a step or None in the blow's own frame."""
        def frame(deg, k, ramp):
            a = math.radians(deg)
            ca, sa = math.cos(a), math.sin(a)
            px = {}
            for y in range(c):
                for x in range(c):
                    dx, dy = x - m, y - m
                    q = fn(dx * ca + dy * sa, -dx * sa + dy * ca, k, x, y)
                    if q is not None:
                        px[x, y] = q if isinstance(q, tuple) else (ramp, q)
            return px
        return frame

    def claw_(n, gap, L, w0):
        def fn(u, v, k, x, y):
            best = None
            for i in range(n):
                o = (i - (n - 1) / 2.0)
                l = L * (1.0 - 0.13 * abs(o))
                s = (v + l) / (2 * l)  # 0 at the top of the rake, 1 at its foot
                if not 0 <= s <= 1:
                    continue
                if s > grow[k] or s < fade[k]:
                    continue
                bow = 5.5 * math.sin(math.pi * s) + o * gap - 3 - (s - 0.5) * 7
                w = w0 * math.sin(math.pi * min(1.0, max(0.0, (s - fade[k]) / max(0.05, grow[k] - fade[k])))) ** 0.7
                d = abs(u - bow)
                if d <= w + 0.3:
                    if k > 2 and fx.dither(x, y) < (k - 2) * 0.16:
                        continue
                    st = 5 if d < w * 0.45 else 4 if d < w * 0.8 else 2
                    best = max(best or 0, st)
            return best
        return fn

    def jaws_(R, teeth):
        T = 2.0 * R / teeth
        H = 4.6 if R < 10 else 5.8

        def fn(u, v, k, x, y):
            open_ = (0.95 * R, 0.5 * R, 0.6, 0.4, 1.4, 2.4)[k]
            if abs(u) > R:
                return None
            curl = (u / R) ** 2  # the gums curve in at either end, like a mouth
            for sgn in (-1, 1):
                q = v * sgn - open_ + 0.4 * R * curl * min(1.0, open_ / 3.0)
                i = (u + (T / 2 if sgn > 0 else 0)) % T - T / 2
                h = H * (1.0 - 0.45 * curl)
                if 0 <= q <= h and abs(i) <= 0.35 + (T / 2 - 0.5) * q / h:
                    if k > 2 and fx.dither(x, y) < (k - 2) * 0.24:
                        return None
                    return ("bone", 5 if i > -0.2 and q < h * 0.7 else 3)
                if h < q <= h + 2.0 * (1.1 - curl):
                    if k > 2 and fx.dither(x, y) < (k - 2) * 0.3:
                        return None
                    return 3 if q < h + 1.0 else 2
            if k == 2 and abs(v) < 0.8 and abs(u) < R + 1:
                return ("white", 5)
            return None
        return fn

    def gore_(u, v, k, x, y):
        # a horn that comes in low and rips upward
        u, v = u / 0.8, v / 0.8
        s = (u + 17) / 32.0
        if not 0 <= s <= 1 or s > grow[k] or s < fade[k]:
            return None
        mid = 9 - 23 * s ** 1.9
        w = 5.6 * math.sin(math.pi * min(1.0, 0.18 + 0.78 * s)) * (1.0 - 0.13 * k)
        d = v - mid
        if abs(d) > w:
            return None
        if k > 2 and fx.dither(x, y) < (k - 2) * 0.24:
            return None
        return 5 if d < -w * 0.35 else 4 if d < w * 0.15 else 3 if d < w * 0.6 else 2
    small, large = claw_(3, 5.0, 11.5, 1.5), claw_(4, 5.6, 16, 2.1)
    kinds = [("claw", small, "white"), ("claw_red", small, "red"), ("claw_glow", small, "beast_fury"), ("claw_big", large, "gold"), ("jaws", jaws_(8.0, 4), "red"), ("jaws_glow", jaws_(8.0, 4), "beast_fury"),
             ("jaws_big", jaws_(11.5, 5), "red"), ("jaws_sand", jaws_(11.5, 5), "beast_rust"), ("jaws_deep", jaws_(11.5, 5), "beast_fury"), ("gore", gore_, "bone"), ("gore_red", gore_, "red"), ("gore_steel", gore_, "steel")]
    rows = []
    for name, fn, ramp in kinds:
        fr = field(fn)
        for deg in fx.DIRS:
            rows.append([fx.lined(fr(deg, k, ramp)) if name.startswith("jaws") and k < 4 else fr(deg, k, ramp) for k in range(6)])
    fx.sheet("cut_beasts", c, rows, names=[k[0] for k in kinds], dirs=9)


def meteor():
    """A mountain's heart coming down to the right, its fire streaming back over it. The rock is the cell's
    middle, so it lands where it is drawn."""
    c, row = 63, []
    a = math.atan2(2.6, 1.0)
    ca, sa = math.cos(a), math.sin(a)
    for k in range(4):
        px = {}
        cx, cy, r = 31, 31, 8.4
        for y in range(c):
            for x in range(c):
                dx, dy = x - cx, y - cy
                u, v = dx * ca + dy * sa, -dx * sa + dy * ca
                back = -u
                if back > -7:
                    wob = 1.6 * math.sin(back * 0.55 - k * math.pi / 2 + v * 0.3) + 1.2 * math.sin(back * 0.31 + k * math.pi / 2)
                    half = (r + 3.2) * (1.0 - max(0.0, back) / 33.0) ** 0.75 if back < 33 else 0
                    d = abs(v + wob * min(1.0, max(0.0, back) / 10.0)) / max(0.5, half)
                    lick = fx.dither(x, y + k) * 0.28
                    if d + lick * max(0.0, back) / 24.0 < 1.0:
                        heat = 1.0 - 0.62 * d - max(0.0, back) / 46.0
                        px[x, y] = ("fire", 5 if heat > 0.66 else 4 if heat > 0.46 else 3 if heat > 0.28 else 2 if heat > 0.12 else 1)
                d = math.hypot(dx, dy) + 1.1 * math.sin(3 * math.atan2(dy, dx) + 0.8)
                if d <= r + 2.0 and u > -2:
                    px[x, y] = ("fire", 5 if d < r + 1 else 4)
                if d <= r:
                    # black rock, white hot where it meets the air, two cracks across it
                    s = 2.2 - 0.17 * dx - 0.22 * dy + 0.8 * (rnd(int(x) // 2, int(y) // 2, 31) - 0.5)
                    front = (u + 0.0) / r
                    crack = abs(dy - 0.5 * dx + 1.4 * math.sin(dx * 0.7) + 1.5) < 0.75 or abs(dx + 0.7 * dy - 1.5 + 1.2 * math.sin(dy * 0.8)) < 0.7 and dy > -1
                    if d > r - 1.2 and front > 0.2:
                        px[x, y] = ("fire", 3)
                    elif crack:
                        px[x, y] = ("fire", 3 + (k + int(x)) % 2)
                    else:
                        px[x, y] = ("beast_coal", max(1, min(4, round(s))))
        for i in range(7):
            b = 4 + (i * 9 + k * 5) % 28
            v = (rnd(i, 3, 8) - 0.5) * 22
            px[round(cx - b * ca - v * sa), round(cy - b * sa + v * ca)] = ("fire", 4 if i % 2 else 5)
        row.append({q: v for q, v in px.items()})
    fx.sheet("meteor", c, [row], names=["meteor"])


def build_fx():
    shot_sheet()
    cuts()
    meteor()


def wolves(add_):
    A = lambda b: dict(idle=b.idle(), walk=b.walk(), **bite(b))
    R = lambda b: dict(idle=b.idle(), walk=b.bound(), **bite(b, 5))
    add_("wolf", Wolf(), R, (16, 7))
    add_("hound", AlphaWolf(), A, (18, 8))
    add_("fox", SwiftWolf(), R, (16, 7))


def bears(add_):
    A = lambda b: dict(idle=b.idle(), walk=b.walk(), **claw(b))
    add_("bear", Bear(), A, (31, 14))
    add_("polar_bear", ArmourBear(), A, (31, 14))
    add_("rot_panda", RotBear(), A, (31, 14))


def rhinos(add_):
    A = lambda b: dict(idle=b.idle(), walk=b.walk(), **gore(b))
    add_("rhino", Rhino(), A, (36, 12))
    add_("razorback", SpikedRhino(), A, (36, 12))
    add_("buffalo", IronRhino(), A, (36, 12))


def mammoths(add_):
    A = lambda b: dict(idle=b.idle(), walk=b.walk(), **stomp(b))
    add_("mammoth", Mammoth(), A, (40, 20))
    add_("war_elephant", WarMammoth(), A, (40, 20))
    add_("tyrant_bison", GreatTusk(), A, (40, 20))


def quills(add_):
    A = lambda b: dict(idle=b.idle(), walk=b.walk(), **volley(b))
    add_("quillback", Quillback(), A, (14, 3))
    add_("spinehunter", Spinehunter(), A, (14, 1))
    add_("wildquill", Wildquill(), A, (12, 4))


def digging(A, there):
    """The frames in which it digs itself in: the walker lower and lower, then what shows of it once it is under."""
    out = []
    for d in (2, 6, 10, 14):
        f = Fig()
        at = A["idle"][0]
        xs, low = [x for x, _ in at.px], max(y for _, y in at.px)
        f.paint({(x, y + d): c for (x, y), c in at.px.items() if y + d <= low}, False)
        out.append(sunk(f, low, (min(xs) + max(xs)) // 2, (max(xs) - min(xs)) * (0.25 + d * 0.018), (DIRT, "beast_shell")))
    return out + [there]


def snappers(add_):
    def low(make):
        def fn(b):
            A, tips = make(b)
            A["s_idle"] = [b.dug(i / 8.0) for i in range(8)]
            A["set"] = digging(A, b.dug(0.0))
            return A, tips
        return fn
    add_("snapper", Snapper(), low(spit))
    add_("stinkback", Stinkback(), low(spit))
    add_("igniter", Igniter(), low(breath))


def toads(add_):
    add_("toad", Toad(), hopper)
    add_("hippo", BigToad(), hopper)
    add_("lobster", ArmourToad(), hopper)


def crocs(add_):
    def make(b):
        S, tip = b.burrow()
        A = dict(b.anims(), **S)
        A["set"] = digging(A, S["s_idle"][0])
        return A, (31, 20), {"s_tip": tip}
    add_("croc", Burrower(), make)
    add_("spearjaw", Spearjaw(), make)
    add_("sand_serpent", SandCroc(), make)


def bats(add_):
    add_("bat", Bat(), flit, (15, 17))
    add_("night_owl", NightBat(), flit, (15, 17))
    add_("crow", SwiftBat(), flit, (15, 17))


def nurses(add_):
    add_("nurse", Nurse(), tend)
    add_("bloom_nurse", RoyalNurse(), tend)
    add_("swift_nurse", SwiftNurse(), tend)


def nests(add_):
    add_("nest", Nest(), brood, (26, 16))
    add_("creeper_nest", CreeperNest(), brood, (26, 16))
    add_("stone_nest", StoneNest(), brood, (26, 16))
    R = lambda b: dict(idle=b.idle(), walk=b.walk(6), **bite(b, 4))
    add_("hatchling", Hatchling(), R, (13, 7))
    add_("creeperling", Creeperling(), R, (13, 7))


class Gobbler:
    """A war-bird that is nearly all throat: a fan of painted feathers, a bare red neck, a trumpet of a beak."""
    n, foot, cell = 24, 22, 68

    def draw(self, d=(0, 0), t=0.0, feet=None, neck=0.0, fan=1.0, open_=False, puff=0.0):
        f = Fig()
        dx, dy = d
        s = math.sin(2 * math.pi * t)
        # the fan, each feather banded and tipped with an eye
        for i in range(7):
            a = math.radians(-172 + i * 17 * fan + s * 2)
            L = 12.5 + 1.5 * math.sin(math.pi * i / 6)
            x0, y0 = 7 + dx, 12 + dy
            tube(f, [(x0, y0), (x0 + L * 0.5 * math.cos(a), y0 + L * 0.5 * math.sin(a)), (x0 + L * math.cos(a), y0 + L * math.sin(a))], (1.2, 2.0, 2.4), "beast_umber" if i % 2 else "beast_rust", banded(4, 0))
            e = (round(x0 + (L - 1) * math.cos(a)), round(y0 + (L - 1) * math.sin(a)))
            f.dot("beast_fury", 4, e); f.dot("beast_cream", 5, (e[0] + (1 if i > 3 else -1), e[1] - 1))
        for i, (hx, dark) in enumerate(((12.5, 1), (9.5, 0))):
            q = (feet or ((0, 0), (0, 0)))[1 - i]
            fx, fy = hx + 0.5 + q[0], self.foot - 1 - q[1]
            f.limb([(hx + dx * 0.6, 16 + dy), (hx - 1.4 + q[0] * 0.4 + dx * 0.4, 18.5 - q[1] * 0.5), (fx, fy)], "beast_amber", 2, dark)
            f.dot("beast_amber", 3 - dark, (round(fx) + 2, round(fy) + 1), (round(fx) + 3, round(fy) + 1), (round(fx) - 1, round(fy) + 1), (round(fx) + 1, round(fy) + 1))
        mass(f, [(10 + dx, 13 + dy, 6.4 + puff, 5.4 + puff), (13.5 + dx, 12 + dy, 4.6 + puff, 5.0 + puff)], "beast_umber", furry(8), org=(dx, dy))
        mass(f, [(8 + dx, 13 + dy, 4.6, 3.0)], "beast_rust", banded(3, 0.5), org=(dx, dy))
        hx, hy = 18 + dx + neck, 4 + dy - (1 if open_ else 0)
        tube(f, [(15 + dx, 11 + dy), (18.4 + dx + neck * 0.4, 9 + dy), (hx, hy + 1)], (3.0, 2.2, 1.9), "red")
        f.ball(hx + 1.6, hy + 5.6 + abs(s) * 0.5, 1.4 + puff * 0.8, 2.2 + puff, "beast_wine", lo=2, hi=5)
        rows = [" 344  ", "23344 ", "23344bcd", "12333bccd", " 122 kk"] if not open_ else [" 344   bc", "23344 bcd", "23344bcd ", "1233kkl  ", " 122kbccd", "     bcd "]
        f.g(round(hx) - 2, round(hy) - 2, rows, "beast_shell", "beast_amber", "beast_fury", "red", rim=True)
        f.eye(round(hx), round(hy), "beast")
        return f


def strut(b):
    D = b.draw
    go = lambda k: tuple((3.0 * math.cos(2 * math.pi * (k + o)), 2.4 * max(0.0, math.sin(2 * math.pi * (k + o)))) for o in (0.0, 0.5))
    return {
        "idle": [D(d=(0, (0, 0, 1, 1)[i]), t=i / 4.0) for i in range(4)],
        "walk": [D(d=(0, (0, -1, 0, -1)[i // 2]), t=i / 8.0, feet=go(i / 8.0), neck=1.6 * math.sin(4 * math.pi * i / 8.0), fan=0.75) for i in range(8)],
        "wind": [D(d=(-1, 0), t=0.1, neck=-1.5, fan=1.1), D(d=(-2, 0), t=0.2, neck=-3, fan=1.2, open_=True, puff=0.6)],
        "hit": [D(d=(3, 1), t=0.4, neck=4, open_=True, fan=0.8), D(d=(4, 1), t=0.6, neck=5, fan=0.7), D(d=(2, 0), t=0.8, neck=2, fan=0.9)],
        "rest": [D(d=(1, 0), t=0.9, neck=0.5), D(t=1.0)],
    }


MOLE_SHUT = [
    "   344    ",
    "  23445   ",
    " 2344445kl",
    " 23f444klmm",
    " 12344455lm",
    "  1122334k",
    "    1b b ",
]
MOLE_OPEN = MOLE_SHUT[:5] + ["  1122 k ", "   12kb b", "    1223 "]


class Mole(Small):
    """Round, soft and half blind: a pink star of a nose, hands like shovels, a miner's candle on its hat."""
    n, foot, cell = 22, 20, 60
    hip, sho, rump = (5, 14), (13, 14.5), (0, 13)
    hind, fore = (3.2, 3.0), (3.0, 3.0)
    hr, fr = (2.6, 1.8, 1.2), (2.8, 2.2, 1.8)
    neck, head0 = (15, 11), (15.5, 11)
    leg, claw = "beast_coal", "bone"
    step, lift = 3.0, 2.0

    def body(self, f, t):
        mass(f, [(5, 12.6, 5.6, 5.4), (10.5, 12, 6.0, 5.8), (14, 12.4, 4.4, 4.8)], "beast_coal", furry(4), hi=5, bias=0.04)
        # a bedroll and a little spade strapped across its back
        f.g(3, 5, [" bcde bcd", "abccdbccd", " 11hh11h "], "leather", "beast_cream", "gold", rim=True)

    def tail_(self, f, at, p):
        x, y = at
        tube(f, [(x + 1, y), (x - 3, y - 1 + p.tail)], (1.2, 0.8), "beast_wine")

    def paw(self, f, x, y, dark, lift):
        x, y = round(x), round(y)
        f.paint({(x + i, y + j): ("beast_wine", max(1, 4 - j - dark)) for i in range(-1, 3) for j in (-1, 0)})
        for i in range(4):
            f.dot("bone", 5 - dark, (x + i, y + 1)) if i % 2 == 0 else None
        f.dot("bone", 5 - dark, (x + 3, y))

    def head(self, mouth, t):
        if mouth not in self._body:
            self._body[mouth] = piece(lambda f: (f.g(0, 0, MOLE_SHUT if mouth == "shut" else MOLE_OPEN, "beast_coal", "bone", "steel", "pink", rim=True),
                                                 f.g(1, -3, ["  bcdd ", " bccdde", "abbccccdd"], "leather", "leather", rim=True),
                                                 f.g(7, -5, [" e ", "ded", " c "], "leather", "fire")), (2, 4))
        return self._body[mouth]


def heroes(add_):
    add_("gobbler", Gobbler(), strut, (24, 7))
    add_("mole", Mole(), lambda b: dict(idle=b.idle(), walk=b.walk(), **claw(b, 2, 4)), (20, 13))
    add_("pack_alpha", PackAlpha(), lambda b: dict(idle=b.idle(), walk=b.walk(), **claw(b, 7, 6)), (36, 12))
    add_("eagle", Eagle(), soar, (28, 20))


def champions(add_):
    add_("dragon", Dragon(), drake)
    add_("titan", Titan(), quake, (44, 30))


def build(only=None):
    PACK.dress = core.BEAST_DRESS
    def add_(kind, b, make, tip=None, **m):
        if only is None or kind in only:
            A = made = make(b)
            if isinstance(A, tuple):
                A, tips = A[:2]
                m.update(made[2] if len(made) > 2 else {})
                tip = tips[2] if isinstance(tips, list) else tips
            if tip is not None and made is not A and isinstance(tips, list):
                m["aims"] = [[round(x + 0.5 - b.n / 2, 1), round(y + 0.5 - b.n / 2, 1)] for x, y in tips]
            add(b, kind, A, tip, **m)
    for fam in (wolves, bears, rhinos, mammoths, quills, snappers, toads, crocs, bats, nurses, nests, heroes, champions):
        fam(add_)
