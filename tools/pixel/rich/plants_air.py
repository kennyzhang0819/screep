"""The Plants pack's flyers: a flower-kite, a dew-lens, a trap-winged ray, a carved ark with a gate in its
belly, a lotus barge that gathers lightning, and a floating sacred grove. Also pollen_mother's drones."""
import math
from PIL import Image
import core, fx
from core import Fig, Tool, PACK, INK, RAMPS, rnd, rgb, brush, moved
from plants import BARK, OAK, IRON, ASH, HUSK, MOSS, FERN, AMBER, RUNE, WINE, ROSE, sw, lit, bark, leafy, petal, thorn, vine, curve

RAMPS.update({
    "air_flame": ["#4a1512", "#a3301a", "#e0601d", "#fb9a2f", "#ffcf62", "#fff3c0"],
    "air_blue":  ["#111a4c", "#1f3a94", "#2f68d4", "#55a4f4", "#a0dcff", "#eefcff"],
    "air_drop":  ["#0c2b4a", "#12527c", "#1b86ab", "#45c3d8", "#a2f0ee", "#ffffff"],
    "air_lotus": ["#2a2a44", "#5c6188", "#959cbc", "#ccd2e2", "#f2f1ee", "#ffffff"],
    "air_deep":  ["#0a1a24", "#103336", "#1b5548", "#2f7d58", "#5fae6c", "#a8dc86"],
})
FLAME, BLUE, DROP, LOTUS, DEEP = "air_flame", "air_blue", "air_drop", "air_lotus", "air_deep"


# =================================================================================================
# KIT
# =================================================================================================
class Air(Fig):
    """A figure with light behind (`under`) and before it (`over`) that gets no outline."""

    def __init__(self):
        super().__init__()
        self.under, self.over = {}, {}

    def render(self, cell, off):
        def lay(im, px):
            for (x, y), c in px.items():
                x, y = int(x) + off, int(y) + off
                if 0 <= x < cell and 0 <= y < cell:
                    im.putpixel((x, y), rgb(c if isinstance(c, str) else RAMPS[c[0]][max(0, min(5, c[1]))]))
        im = Image.new("RGBA", (cell, cell))
        lay(im, self.under)
        body = super().render(cell, off)
        im.paste(body, (0, 0), body)
        lay(im, self.over)
        return im


def inside(pts, x, y):
    hit = False
    for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
        if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax:
            hit = not hit
    return hit


@brush(pts="pts")
def facet(f, pts, ramp, s, tex=None, rim=True, slope=0.0, lip=True, hi=5):
    """A flat carved face: one tone, a lit lip along its top and a dark one along its foot."""
    x0, x1 = math.floor(min(p[0] for p in pts)), math.ceil(max(p[0] for p in pts))
    y0, y1 = math.floor(min(p[1] for p in pts)), math.ceil(max(p[1] for p in pts))
    on = {(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1) if inside(pts, x + 0.01, y + 0.01)}
    cells = {}
    for x, y in on:
        v = s + (tex(x, y) if tex else 0) + slope * ((x - x0) / max(1, x1 - x0) - 0.5)
        if lip:
            v += 1.0 if (x, y - 1) not in on else -0.9 if (x, y + 1) not in on else 0
        cells[x, y] = (ramp, max(1, min(hi, round(v))))
    f.paint(cells, rim)
    return cells


def grain(x, y):
    r = rnd((x + 2 * (y % 3)) // 4, y, 5)
    return -0.8 if r < 0.22 else 0.6 if r > 0.84 else 0.0


@brush(cx="at", cy="at", rx="rx", ry="size", h="width", x0="at", x1="at")
def hoop(f, cx, cy, rx, ry, h, ramp, front=True, s=2.6, tex=None, rim=True, x0=None, x1=None):
    """Half of a level ring seen from a little above: its wall `h` pixels tall, lit from the upper right."""
    cells = {}
    for x in range(math.ceil(cx - rx), math.floor(cx + rx) + 1):
        if (x0 is not None and x < x0) or (x1 is not None and x > x1):
            continue
        u = (x - cx) / rx
        yc = cy + ry * math.sqrt(max(0.0, 1 - u * u)) * (1 if front else -1)
        for j in range(h):
            v = s + 0.9 * math.sin(math.pi * min(1.0, max(0.0, (u + 1) / 2 * 0.8 + 0.05))) + 0.4 * u - 0.6
            v += (1.3 if j == 0 else -0.9 if j == h - 1 else 0) + (tex(x, round(yc) + j) if tex else 0)
            cells[x, round(yc) + j] = (ramp, max(1, min(5, round(v if front else v - 1.6))))
    f.paint(cells, rim)


def bolt(px, a, b, seed, ramp=BLUE, wild=2.2, hot=5, fork=True):
    """A jagged stroke of lightning into a dict of lights."""
    n = max(2, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 3.5))
    nx, ny = -(b[1] - a[1]), b[0] - a[0]
    d = math.hypot(nx, ny) or 1
    p = [a] + [(a[0] + (b[0] - a[0]) * i / n + nx / d * (rnd(seed, i) * 2 - 1) * wild, a[1] + (b[1] - a[1]) * i / n + ny / d * (rnd(seed, i) * 2 - 1) * wild) for i in range(1, n)] + [b]
    for i, (q, r) in enumerate(zip(p, p[1:])):
        m = max(1, int(max(abs(r[0] - q[0]), abs(r[1] - q[1]))))
        for j in range(m + 1):
            X, Y = round(q[0] + (r[0] - q[0]) * j / m), round(q[1] + (r[1] - q[1]) * j / m)
            px[X, Y] = (ramp, hot)
            if (i + j) % 3 == 0:
                px.setdefault((X, Y + 1), (ramp, hot - 1))
        if fork and i % 2 == 1 and rnd(seed, i, 3) > 0.4:
            for j in range(1, 4):
                px.setdefault((round(r[0] + nx / d * j * 0.8 + j * 0.4), round(r[1] + ny / d * j * 0.8)), (ramp, hot - 1 - (j > 2)))


def orb(px, x, y, r, ramp, t=0.0, hot=0.0, rays=0):
    """A ball of light with a ragged skin, white at heart."""
    R = int(r) + 2
    for Y in range(round(y) - R, round(y) + R + 1):
        for X in range(round(x) - R, round(x) + R + 1):
            d = math.hypot(X - x, Y - y)
            a = math.atan2(Y - y, X - x)
            e = r + 0.5 * math.sin(a * 3 + t * 2 * math.pi)
            if d <= e:
                u = d / max(0.7, e)
                px[X, Y] = (ramp, 5 if u < 0.5 + hot else 4 if u < 0.78 + hot else 3)
    for i in range(rays):
        a = 2 * math.pi * (i / rays + t / rays)
        for j in range(1, 3 + i % 2):
            px[round(x + (r + 0.5 + j) * math.cos(a)), round(y + (r + 0.5 + j) * math.sin(a))] = (ramp, 5 - j)


def motes(px, ramp, t, pts, rise=8.0, wave=1.2):
    """Lights that drift by `rise` pixels up (or down, if negative) and wink out; loops over t 0..1."""
    for i, (x, y) in enumerate(pts):
        k = (t + i * 0.37) % 1.0
        if k < 0.88:
            px[round(x + sw(k, i * 0.3, wave)), round(y - rise * k)] = (ramp, 5 if k < 0.45 else 4 if k < 0.7 else 3)


def shine(px, x, y, w0, w1, h, ramp, t, gap=0.5):
    """A shaft of light falling from (x, y), broken into dots toward its edges and foot."""
    for j in range(h):
        k = j / h
        w = w0 + (w1 - w0) * k
        for X in range(round(x - w), round(x + w) + 1):
            u = abs(X - x) / max(1.0, w)
            wave = 0.12 * math.sin((j * 0.5 - t * 4 * math.pi)) + 0.12 * math.sin(X * 1.1 + t * 2 * math.pi)
            full = 1.15 - u * 0.75 - k * gap * 1.5 + wave
            if fx.dither(X, y + j) < full:
                px[X, y + j] = (ramp, 5 if u < 0.25 and k < 0.35 else 4 if u < 0.55 and k < 0.7 else 3)


# =================================================================================================
# KITE BLOOM: a bird-of-paradise that learned to be a bird
# =================================================================================================
def kite_bloom():
    def draw(flap=0.0, d=(0, 0), t=0.0, crest=0.0, lean=0.0, glow=0, beam=False, tuck=0.0):
        """flap -1 wings down .. 1 up; crest opens the head fan; tuck sweeps the wings back."""
        f = Air()
        x, y = d
        def wing(near):
            a = -138 + 52 * flap - tuck * 16 if not near else -156 + 74 * flap - tuck * 8
            rx, ry = (10 + x, 11 + y) if not near else (9 + x, 12 + y)
            dk = 0.9 if not near else 0
            L = 16 if not near else 18.5
            up = 1 if a > -180 else -1
            petal(f, rx - 1, ry + 0.5, a - 38 * up, L * 0.62, 5.0, WINE, dark=dk, bend=-2 * up)
            petal(f, rx - 0.5, ry, a - 20 * up, L * 0.84, 5.6, FLAME, dark=dk + 0.7, bend=-2.4 * up)
            petal(f, rx, ry, a, L, 6.0, FLAME, dark=dk - 0.1, bend=-3.0 * up, rib=("gold", 5 - int(dk * 2)))
        # Streamers: ribbon petals that trail and ripple.
        for i, (ramp, L, q) in enumerate(((ROSE, 17, 5.0), (BLUE, 21, 1.5), (ROSE, 15, -2.0))):
            y0 = 12.5 + y
            pts = [(6 + x - L * k, y0 + q * k + math.sin(2 * math.pi * (t - k * 0.9 + i * 0.21)) * 2.6 * k + lean * -2 * k) for k in (0, 0.25, 0.5, 0.75, 1.0)]
            vine(f, pts, 1.7, 1.0, ramp, 0.3 + (i == 2) * 0.4, tip="gold" if i == 1 else ramp)
            petal(f, pts[-1][0] + 1, pts[-1][1], 180 + sw(t, i * 0.2, 16), 4.5, 3.0, ramp, rim=False)
        wing(False)
        # The crest: sails of flame behind the brow, a blue arrow among them.
        cx, cy = 14 + x, 9 + y
        for i, (a, L) in enumerate(((-162, 8), (-140, 10.5), (-116, 11.5), (-92, 10.5))):
            petal(f, cx - 1, cy + 1, a + (crest * (i - 1) * 9) + 14 * lean, L + crest, 4.0, FLAME, dark=0.7 - i * 0.28, rib=("gold", 4))
        petal(f, cx, cy + 1, -66 + crest * 14 + 10 * lean, 9.5 + crest, 3.0, BLUE, dark=-0.5)
        # The body, a green bud with a rose throat, and the long bill.
        petal(f, 3 + x, 12.6 + y, 0, 13, 6.0, FERN, bend=-0.6, fat=0.8)
        dip = 1 if beam else 0
        f.ball(14.5 + x, 11 + y, 3.8, 3.4, FERN, lo=2, hi=4)
        petal(f, 15 + x, 12.6 + y, 9 + 12 * dip, 10, 3.0, WINE, dark=0.2)
        petal(f, 14.5 + x, 10.8 + y, 2 + 12 * dip, 12.5, 3.6, FERN, edge=("gold"), bend=0.8)
        wing(True)
        # A sap light at the shoulder.
        f.ball(9 + x, 12.4 + y, 1.6, 1.6, BLUE, lo=3, hi=5)
        f.dot(BLUE, lit(t), (round(9 + x), round(12 + y)))
        if glow:
            orb(f.over, 25 + x, 11 + y, 0.6 + glow * 0.7, BLUE, t, 0.1, rays=4 if glow > 1 else 0)
        if beam:
            bx, by = 25 + x, 14 + y
            orb(f.over, bx, by, 1.9 + 0.4 * (int(t * 8) % 2), BLUE, t * 2, 0.15, rays=6)
            for i in range(3):
                k = (t * 2 + i / 3.0) % 1.0
                w = 1.5 + 3.5 * k
                for s in range(-6, 7):
                    f.over[round(bx + w * math.sin(s / 6 * 1.5)), round(by + 3 + 8 * k + 1.3 * math.cos(s / 6 * 1.5))] = (BLUE, 5 - int(k * 2.6))
        return f
    def fl(i, n):
        return math.sin(2 * math.pi * i / n)
    A = {
        "idle": [draw(0.15 + 0.75 * fl(i, 8), (0, (1, 1, 0, 0, -1, -1, 0, 0)[i]), i / 8) for i in range(8)],
        "walk": [draw(0.1 + 0.7 * fl(i, 6), (1, (1, 0, 0, -1, 0, 0)[i]), i / 6, crest=-1.2, lean=0.8, tuck=0.8) for i in range(6)],
        "wind": [draw(0.55, (-1, 0), 0.1, crest=0.8, glow=1), draw(0.9, (-2, 0), 0.2, crest=1.6, glow=2)],
        "hit": [draw(-0.5, (3, 0), 0.35, crest=-1.4, glow=3, lean=0.6), draw(-0.8, (2, 0), 0.5, crest=-0.6, glow=1), draw(-0.3, (1, 0), 0.65, crest=0)],
        "rest": [draw(0.1, (0, 0), 0.8), draw(0.35, (0, 0), 0.95, crest=0.3)],
        "loop": [draw(0.72 + 0.22 * fl(i, 6), (0, (0, 0, 1, 1, 0, 0)[i]), i / 6, crest=2.0, beam=True) for i in range(6)],
    }
    PACK.add("kite_bloom", 22, 72, A, (25, 11), beam_tip=(25, 15))


# =================================================================================================
# DEW LENS: a great drop held in a ring of bark, on a fern's curled tail
# =================================================================================================
def dew_lens():
    CX, CY, R = 18.0, 15.0, 9.6

    def drop(f, x, y, t, hot):
        """The lens: light pools at its foot as in real dew, a hard glint above, a seed of fire inside."""
        cells = {}
        for Y in range(int(y - R) - 1, int(y + R) + 2):
            for X in range(int(x - R) - 1, int(x + R) + 2):
                nx, ny = (X - x) / R, (Y - y) / R
                d = math.hypot(nx, ny)
                if d > 1:
                    continue
                pool = math.hypot(nx - 0.12, ny - 0.42)
                s = 1.5 + 2.6 * max(0.0, 1 - pool / 0.85) + (0.9 if d > 0.86 and ny > 0.15 else 0) - (0.7 if ny < -0.45 and d < 0.9 else 0)
                s += 0.55 * math.sin(nx * 5 + ny * 7 + t * 2 * math.pi) * (0.6 if ny > 0 else 0.35) + hot * 1.5
                cells[X, Y] = (DROP, max(1, min(5, round(s))))
        f.paint(cells)
        g = lambda a, b: (round(x + a), round(y + b))
        f.dot(DROP, 5, g(-5, -5), g(-4, -6), g(-3, -7), g(-6, -4), g(-4, -5), g(-5, -4), g(-6, -3))
        f.dot(DROP, 4, g(-2, -7), g(-3, -6), g(-7, -2))
        f.dot(DROP, 5, g(6, 4), g(5, 5), g(4, 6))
        # The seed, a spark of amber.
        for a, b, s in ((0, -3, 3), (0, -2, 4), (1, -2, 4), (0, -1, 5), (1, -1, 5), (-1, -1, 4), (2, -1, 4), (-1, 0, 4), (0, 0, 5), (1, 0, 5), (2, 0, 4), (0, 1, 4), (1, 1, 5), (1, 2, 3), (0, 2, 3)):
            f.dot(AMBER, min(5, s + int(hot > 0.4)), g(a, b))

    def draw(d=(0, 0), t=0.0, spin=0.0, hot=0.0, lean=0.0, reach=0.0, beam=False):
        f = Air()
        x, y = d
        cx, cy = CX + x, CY + y
        # The tail, a fern crozier that coils and breathes.
        kx, ky = cx - 20, cy + 0.5 + lean * 0.6
        for i, (dx, dy, a, L) in enumerate(((-12, 9, 110, 6), (-15, 9.5, 140, 5.5), (-9, 9, 85, 5.5))):
            petal(f, cx + dx, cy + dy + lean * 0.5, a + sw(t, i * 0.2, 8), L, 3.4, MOSS, rib=True, dark=0.4)
        tail = [(cx - 7, cy + 8), (cx - 13, cy + 9.5 + lean * 0.5)]
        for i in range(12):
            a = math.radians(80 + i * 46 + 6 * math.sin(2 * math.pi * t))
            r = 7.6 - i * 0.62
            tail.append((kx + r * math.cos(a), ky + r * math.sin(a)))
        vine(f, tail, 4.2, 2.0, FERN, 0.0, lambda X, Y: -0.9 if (X + Y) % 4 == 0 else 0)
        f.dot(AMBER, lit(t), (round(kx), round(ky)), (round(kx) + 1, round(ky)))
        for i, (dx, L, w) in enumerate(((-6, 11, 0.3), (-1, 14, 0.1), (4, 10, 0.5))):
            vine(f, [(cx + dx, cy + 11), (cx + dx - 1.5 - lean, cy + 11 + L * 0.5), (cx + dx - 3 + sw(t, i * 0.3, 1.5) - lean * 2, cy + 11 + L)], 2.2, 1.0, BARK, w, tip=AMBER)
        # Far side of the ring, the drop, then the ring's near face.
        drop(f, cx, cy, t, hot)
        cells = {}
        for Y in range(int(cy) - 18, int(cy) + 19):
            for X in range(int(cx) - 18, int(cx) + 19):
                nx, ny = X - cx, Y - cy
                r = math.hypot(nx, ny * 0.96)
                a = math.degrees(math.atan2(ny, nx))
                thick = 4.4 - (1.6 if abs(a) < 34 else 0)
                if not 9.4 <= r <= 9.4 + thick or abs(a) < 20:
                    continue
                u = (r - 9.4) / thick
                s = 2.6 + 1.2 * (nx * 0.35 - ny * 0.95) / r * (1 if u > 0.5 else -0.7) + 0.7 * math.sin(math.pi * u) + bark(X, Y) * 0.8
                if (a + 360) % 45 < 4.5:
                    s = 1
                cells[X, Y] = (BARK, max(1, min(5, round(s))))
        f.paint(cells)
        # Runes burn round the ring in turn.
        for i in range(7):
            a = math.radians(45 + 22.5 + i * 45)
            gx, gy = round(cx + 11.5 * math.cos(a)), round(cy + 11.9 * math.sin(a))
            on = (i + spin) % 7 < 2.2 or hot > 0.5
            f.dot(AMBER, 5 if on else 3, (gx, gy)); f.dot(AMBER, 4 if on else 2, (gx, gy + 1), (gx + 1, gy))
        # Thorns on the crest and three prongs that hold the light.
        for a, L in ((-128, 6), (-105, 7), (-150, 5)):
            q = math.radians(a)
            thorn(f, cx + 13 * math.cos(q), cy + 13 * math.sin(q), a - 18, L, 3.2, HUSK, bend=-1.5)
        for s in (1, -1):
            q = math.radians(-s * 52)
            rx, ry = cx + 11.5 * math.cos(q), cy + 12 * math.sin(q)
            k = 1.0 - reach * 0.35
            vine(f, [(rx - 1, ry - s * 1.5), (rx + 4, ry - s * 2.6 * k), (rx + 9.5, ry - s * 0.4 * k), (rx + 13, ry + s * (4.4 + reach * 0.8))], 4.2, 1.2, BARK, -0.1 if s > 0 else 0.4, lambda X, Y: -1.0 if X % 4 == 0 else 0, tip="gold")
            thorn(f, rx + 4, ry - s * 3.6 * k, -s * 62, 4, 2.0, HUSK, bend=s, rim=False)
            f.dot(AMBER, 5 if hot else 4, (round(rx + 4), round(ry - s * 1.5)), (round(rx + 5), round(ry - s * 1.5)))
        for s in (-1, 1):
            petal(f, cx - 5, cy + s * 12.5, 180 - s * 26 + sw(t, 0.2, 5), 9, 4.6, FERN, rib=(AMBER, 3), bend=-1.5 * s, dark=0 if s < 0 else 0.6)
        fx_, fy_ = 34.0 + x, cy
        if hot > 0:
            for s in (-1, 1):
                bolt(f.over, (cx + 21, cy + s * 5), (fx_, fy_), int(t * 40) + s, DROP, 0.8, 5, False)
            for i in range(int(cx + 9), int(fx_)):
                w = 1 + int(2 * (1 - (i - cx - 9) / max(1, fx_ - cx - 9)) + 0.5)
                for j in range(-w, w + 1):
                    f.over[i, round(cy + j)] = (DROP, 5 if abs(j) < w else 4)
            orb(f.over, fx_, fy_, 1.6 + 2.0 * hot + 0.4 * math.sin(4 * math.pi * t), DROP, t * 2, 0.2, rays=7 if hot > 0.6 else 4)
        else:
            f.over[round(fx_), round(fy_)] = (DROP, 5 if sw(t) > 0 else 4)
            if sw(t, 0.1) > 0.3:
                for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    f.over[round(fx_) + a, round(fy_) + b] = (DROP, 4)
        motes(f.over, DROP, t, [(cx - 3, cy + 26), (cx + 5, cy + 24)], -5, 0.8)
        return f
    N = 12
    bob = [round(1.3 * math.sin(2 * math.pi * i / N)) for i in range(N)]
    A = {
        "idle": [draw((0, bob[i]), i / N, i * 7 / N) for i in range(N)],
        "walk": [draw((1, bob[i * N // 8]), i / 8, i * 7 / 8, lean=2.0) for i in range(8)],
        "wind": [draw((-1, 0), 0.1, 0, 0.35, reach=0.8), draw((-1, 0), 0.3, 3, 0.55, reach=1.4)],
        "hit": [draw((-2, 0), 0.3, 0, 1.0, reach=1.6), draw((-1, 0), 0.5, 2, 0.6, reach=1), draw((0, 0), 0.7, 4, 0.3, reach=0.5)],
        "loop": [draw((-(i % 2), 0), i / 6, i * 7 / 6, 0.9, reach=1.6, beam=True) for i in range(6)],
    }
    PACK.add("dew_lens", 32, 96, A, (34, 15), beam_tip=(34, 15))


# =================================================================================================
# SNAPVINE: a flytrap that flies like a ray
# =================================================================================================
def snapvine():
    def draw(flap=0.0, d=(0, 0), t=0.0, gape=0.5, glow=0.0, lean=0.0):
        f = Air()
        x, y = d
        # Vine tails, barbed, lashing behind.
        for i, (q, L, ramp) in enumerate(((-3, 17, MOSS), (3.5, 19, MOSS), (0.5, 25, FERN))):
            pts = [(3 + x - L * k, 13.5 + y + q * k + math.sin(2 * math.pi * (t - k * 0.8 + i * 0.3)) * 3.0 * k) for k in (0, 0.25, 0.5, 0.75, 1)]
            vine(f, pts, 2.6, 1.0, ramp, 0.4 - (i == 2) * 0.3)
            if i == 2:
                petal(f, pts[-1][0] + 2, pts[-1][1], 180 + sw(t, 0.2, 20), 7, 5.0, WINE, rib=("gold", 4))
            else:
                thorn(f, pts[-1][0] + 1, pts[-1][1], 180 + q * 6, 4, 2.0, "bone")
        def wing(s, far):
            """A trap lobe spread as a wing: s -1 up, 1 down; its lashes line the trailing edge."""
            k = max(0.34, min(1.08, 0.74 + 0.34 * (flap if far else -flap)))
            my = 13 + y
            tip_ = (-9.0 + x - lean * 2, my + s * 20 * k)
            lead = curve([(20 + x, my + s * 1.5), (15 + x, my + s * (3 + 7.5 * k)), (6 + x - lean, my + s * (4 + 12.5 * k)), tip_], 8)
            back = curve([tip_, (0.5 + x - lean, my + s * 13 * k), (3 + x, my + s * 7 * k), (0 + x, my + s * 1.5)], 8)
            for i in range(6):
                p = back[int((0.08 + 0.15 * i) * (len(back) - 1))]
                thorn(f, p[0] + 1.5, p[1], 180 + s * (4 - i * 5), 5.0 - i * 0.3, 1.3, "bone", dark=1.0 if far else 0.4, rim=False)
            on = facet(f, lead + back[1:], FERN, 2.0 if far else 2.9, None, slope=1.0, hi=4)
            for (X, Y) in on:
                e = min(math.hypot(X - a, Y - b) for a, b in back)
                g = min(math.hypot(X - a, Y - b) for a, b in lead)
                if e < 3.2 and (Y - my) * s > 2:
                    f.dot(WINE, (1 if far else 2) + (e < 2.2) + (e < 1.1), (X, Y))
                elif g < 1.6 and s < 0 or g < 1.2:
                    f.dot(FERN, 4 if s < 0 else 2, (X, Y))
            # Lit veins fan from the shoulder.
            for i, u in enumerate((0.15, 0.42, 0.68)):
                b = back[int(u * (len(back) - 1))]
                for j in range(3, 11):
                    X, Y = round(15 + x + (b[0] - 15 - x) * j / 12), round(my + s * 3 + (b[1] - my - s * 3) * j / 12)
                    if (X, Y) in on:
                        f.dot("gold", 5 if (j - int(t * 12) - i * 2) % 12 < 3 else 3 if far else 4, (X, Y))
        wing(-1, True)
        wing(1, False)
        # A smooth keel along the back.
        petal(f, -5 + x, 13 + y, 0, 30, 8.0, MOSS, fat=1.0)
        for i in range(4):
            f.dot(AMBER, 5 if (i + int(t * 10)) % 5 < 2 else 3, (round(3 + i * 3.6 + x), round(12 + y)))
        # The trap: two shells on one hinge, lashed along the rim, red within.
        hx, hy = 16.5 + x, 13 + y
        g = 5 + 27 * gape
        def shell(s):
            q = math.radians(s * g)
            ca, sa = math.cos(q), math.sin(q)
            at = lambda u, v: (hx + u * ca - s * v * sa, hy + u * sa + s * v * ca)
            for i in range(6):
                u = 3.4 + i * 1.7
                p = at(u, -1.6)
                thorn(f, p[0], p[1], s * g - s * (78 - i * 9), 3.4 + 1.6 * math.sin(math.pi * (i + 1) / 7), 1.2, "bone", dark=0.2 if s < 0 else 0.5, rim=False)
            cells = {}
            for Y in range(int(hy) - 17, int(hy) + 18):
                for X in range(int(hx) - 4, int(hx) + 18):
                    dx, dy = X - hx, Y - hy
                    u, v = dx * ca + dy * sa, s * (-dx * sa + dy * ca)
                    if not -1 < u < 13:
                        continue
                    h = 5.4 * math.sqrt(max(0.0, 1 - ((u - 6) / 7) ** 2)) ** 0.8
                    lip = 2.4 * math.sin(math.pi * min(1, max(0, (u + 0.5) / 13)))
                    if 0 <= v <= h:
                        c = 2.9 - s * 0.5 - (1.6 if s > 0 else -0.8) * (v / max(1, h)) + 0.05 * u + (-0.9 if int(u) % 4 == 3 and v > 1.5 else 0)
                        cells[X, Y] = (FERN, max(1, min(5, round(c))))
                    elif -lip <= v < 0:
                        cells[X, Y] = (WINE, 3 if v > -1 else 2)
            f.paint(cells)
            return at
        for X in range(1, 9):
            for Y in range(-9, 10):
                if abs(Y) < X * math.tan(math.radians(g)) and math.hypot(X, Y) < 9.5:
                    f.dot(WINE, 1, (round(hx + X), round(hy + Y)))
        shell(1)
        at = shell(-1)
        for i, (u, a, L) in enumerate(((0.5, -172, 9), (2.5, -156, 8))):
            p = at(u, 3.6)
            petal(f, p[0], p[1], a + sw(t, i * 0.2, 5), L, 3.4, WINE, rib=("gold", 4), dark=0.3 - i * 0.5)
        hx, hy = hx + 1.5, hy
        if glow:
            orb(f.over, hx + 7, hy, 1.0 + 2.2 * glow, WINE, t, 0.25 * glow)
            orb(f.over, hx + 7, hy, 0.6 + 1.2 * glow, "gold", t, 0.3)
            if glow > 0.8:
                for i in range(5):
                    a = 2 * math.pi * (i / 5 + t)
                    f.over[round(hx + 9 + 4.6 * math.cos(a)), round(hy + 4.6 * math.sin(a))] = (WINE, 4)
                for i in range(8, 15):
                    for j in (-1, 0, 1):
                        f.over[round(hx + i), round(hy + j)] = ("gold", 5) if j == 0 else (WINE, 4)
        else:
            f.dot(AMBER, lit(t), (round(hx + 3), round(hy)), (round(hx + 4), round(hy)))
        return f
    s = lambda i, n: math.sin(2 * math.pi * i / n)
    A = {
        "idle": [draw(0.8 * s(i, 10), (0, round(-1.2 * s(i, 10))), i / 10, 0.35 + 0.1 * s(i, 10)) for i in range(10)],
        "walk": [draw(0.95 * s(i, 8), (1, round(-1.2 * s(i, 8))), i / 8, 0.12, lean=1.2) for i in range(8)],
        "wind": [draw(0.6, (-2, 0), 0.2, 0.9, 0.3), draw(0.8, (-2, 0), 0.3, 1.05, 0.6)],
        "hit": [draw(-0.7, (2, 0), 0.4, 1.1, 1.0), draw(-0.4, (1, 0), 0.5, 0.9, 0.6), draw(0, (0, 0), 0.6, 0.5, 0.2)],
        "loop": [draw(0.35 * s(i, 6), (-(i % 2), 0), i / 6, 1.0, 1.0) for i in range(6)],
    }
    PACK.add("snapvine", 28, 96, A, (32, 13), beam_tip=(32, 13))


# =================================================================================================
# SEED GATE: a stave-built ark cut like a gem, a rune gate in its belly
# =================================================================================================
def seed_gate():
    def rune(f, x, y, rows, ramp, s):
        for j, r in enumerate(rows):
            for i, ch in enumerate(r):
                if ch != ".":
                    f.dot(ramp, s, (x + i, y + j))

    def horn(f, x, y, s, k=1.0):
        """A gable end carved as a curling head."""
        vine(f, [(x, y), (x + s * 3, y - 4 * k), (x + s * 6.5, y - 5 * k), (x + s * 7.5, y - 2.5 * k)], 3.6, 1.6, HUSK, 0, tip="gold")
        f.dot(AMBER, 5, (round(x + s * 3), round(y - 4 * k)))

    def lamp(f, x, y, t, i, lag=0.0):
        x2 = x + sw(t, i * 0.23, 1.0) - lag
        vine(f, [(x, y), (x2, y + 4)], 1.0, 1.0, OAK, 0.4)
        X, Y = round(x2), round(y + 5)
        f.g(X - 1, Y, ["343", "bdb", "dee", "bdb", ".3."], "gold", AMBER, rim=True)

    def sail(f, x, y, up, ramp, s, near=True):
        """One husk folded back along the hull, long and pointed: a bowed leading edge that catches the light, a fuller
        trailing one in shade, ribs between, a worn red tip on the near ones. `up` 1 for the upper pair, -1 the lower."""
        Q = lambda *p: [(a + x, 13 + (b - 13) * up + y) for a, b in p]
        lead = [(22, 9.5), (14, 5.0), (5, 1.6), (-6, -0.9), (-18, -2.4)]
        trail = [(-13.6, 1.6), (-9.4, 5.2), (-3, 8.2), (4.6, 11.0), (12, 11.8)]
        facet(f, Q(*lead, *trail), ramp, s, grain if not near else None, slope=1.2)
        facet(f, Q((20, 10), (8, 6.6), (-3, 3.4), (-13.0, 1.2), *trail[1:]), ramp, s - 0.9, None, rim=False, slope=1.0, lip=False)
        for a, b in (((14, 9.0), (-6.4, 4.6)), ((15, 10.4), (-1, 7.6))):
            f.limb(Q(a, b), ramp, 1, 1 if up > 0 else 2, rim=False)
        f.limb(Q(*lead[1:4]), ramp, 1, -2 if up > 0 else -1, rim=False)
        if near:
            facet(f, Q((-6, -0.9), (-18, -2.4), (-13.6, 1.6), (-9.4, 5.2), (-4.6, 7.6), (-4.4, 3.2)), WINE, s - 0.2)
            facet(f, Q((-4.4, 3.2), (-12.6, 1.4), (-9.4, 5.2), (-4.6, 7.6)), WINE, s - 1.2, rim=False, lip=False)

    def draw(d=(0, 0), t=0.0, lag=0.0):
        f = Air()
        x, y = d
        P = lambda *p: [(a + x, b + y) for a, b in p]
        slat = lambda X, Y: grain(X, Y) + (-0.9 if (Y - round(y)) % 5 == 0 else 0)
        # The four sails, folded back along the hull like a shut bud.
        sail(f, x + 3, y - 6.2, 1, BARK, 2.5, False)
        sail(f, x + 4, y + 6.0, -1, BARK, 1.9, False)
        # Hull: a long cut gem of planks, its prow lifted.
        facet(f, P((-3, 13), (28, 13), (25, 26), (10, 26)), OAK, 2.0, slat)
        facet(f, P((28, 13), (43, 8), (35, 18), (25, 26)), OAK, 2.7, slat)
        facet(f, P((-3, 13), (8, 4), (28, 3.4), (28, 13)), BARK, 2.6, lambda X, Y: -1.0 if (Y - round(y)) % 4 == 0 else 0.6 if (X + (Y - round(y)) // 4 * 3) % 6 == 0 else 0)
        facet(f, P((28, 3.4), (43, 8), (28, 13)), HUSK, 4.0, grain)
        facet(f, P((10, 4), (15, -1.5), (25, -1), (30, 4.5)), HUSK, 3.6, grain)
        f.limb(P((27, 14), (42, 9)), "gold", 1, 0, rim=False)
        # Near sails lie over the shoulders, a rune line on each.
        sail(f, x, y, 1, HUSK, 3.3)
        sail(f, x + 1, y + 0.6, -1, HUSK, 2.8)
        for s_, y0 in ((1, 4.4), (-1, 21.6)):
            for i in range(6):
                on = 5 if (i + int(t * 8)) % 4 == 0 else 3
                X, Y = round(-2 + i * 3.4 + x), round(y0 - 0.4 * s_ + s_ * i * 0.85 + y)
                f.dot(RUNE, on, (X, Y), (X + 1, Y))
                f.dot(RUNE, 2, (X, Y + 1))
        # Prow: a carved scroll curling over, a light under it.
        vine(f, P((35, 9), (40, 5), (43, 0), (39, -3), (37, 0)), 4.4, 1.8, HUSK, -0.2, tip="gold")
        f.dot(AMBER, 5, (round(41 + x), round(1 + y)), (round(41 + x), round(2 + y)))
        f.dot(RUNE, 5, (round(33 + x), round(11 + y)), (round(34 + x), round(11 + y))); f.dot(RUNE, 4, (round(32 + x), round(12 + y)), (round(33 + x), round(12 + y)))
        # Moss and a sapling on the roof.
        for i, (a, L) in enumerate(((-160, 6), (-125, 8), (-90, 7), (-60, 5))):
            petal(f, 19 + x, 0 + y, a + sw(t, i * 0.2, 6) - lag * 4, L, 3.4, FERN, rib=True, dark=0.3 - i * 0.2)
        f.ball(19.5 + x, 0.2 + y, 3.6, 1.6, MOSS, leafy)
        # Runes along the flank, lit in turn.
        for i in range(3):
            on = (i - int(t * 8)) % 4
            f.dot(AMBER, 5 if on == 0 else 3, (round(24 + i * 3 + x), round(18 + y)), (round(24 + i * 3 + x), round(19 + y)))
        f.dot(RUNE, 5, (round(31 + x), round(17 + y)), (round(32 + x), round(17 + y))); f.dot(RUNE, 4, (round(30 + x), round(18 + y)), (round(31 + x), round(18 + y)))
        # The gate, shut: two leaves with light in the seam.
        facet(f, P((10, 23), (25, 23), (22, 29.5), (13, 29.5)), IRON, 2.8)
        f.limb(P((10, 23), (25, 23)), "gold", 1, 0, rim=False)
        for q in range(24, 29):
            f.dot(RUNE, 5 if q % 2 else 4, (round(17 + x), round(q + y)), (round(18 + x), round(q + y)))
        f.dot("gold", 4, (round(14 + x), round(26 + y)), (round(21 + x), round(26 + y)))
        lamp(f, 34 + x, 16 + y, t, 0, lag)
        motes(f.over, RUNE, t, [(13 + x, 32 + y), (19 + x, 33 + y), (16 + x, 31 + y)], -5, 0.8)
        return f

    def open_(d=(0, 0), t=0.0, k=1.0):
        """Unfolded: the hull's faces stand out as four carved sails round a hanging gate."""
        f = Air()
        x, y = d
        P = lambda *p: [(a + x, b + y) for a, b in p]
        o = 4 * k
        gx, gy = 17 + x, 22 + y
        shine(f.under, round(gx), round(gy) + 2, 8, 13, 26, RUNE, t)
        # Rear staves.
        for s in (-1, 1):
            X = lambda a: 17 + s * a
            facet(f, P((X(4), 9), (X(12 + o), 0 - o * 0.6), (X(20 + o), 5 - o * 0.4), (X(14), 14)), HUSK, 3.6 if s > 0 else 2.7, grain)
            facet(f, P((X(12 + o), 0 - o * 0.6), (X(20 + o), 5 - o * 0.4), (X(26 + o), -5 - o * 0.6)), WINE, 3.0 if s > 0 else 2.2)
            facet(f, P((X(11), 17), (X(18 + o), 16), (X(21 + o), 25), (X(15 + o), 29)), HUSK, 2.8 if s > 0 else 2.0, grain)
            facet(f, P((X(18 + o), 16), (X(27 + o), 23), (X(15 + o), 29), (X(20 + o), 24)), WINE, 2.6 if s > 0 else 2.0)
            # Sap light holds the pieces.
            bolt(f.over, (X(9) + x, 12 + y), (X(15 + o) + x, 6 + y), int(t * 8) * 7 + s, RUNE, 0.5, 4, False)
            for i in range(3):
                on = (i - int(t * 8)) % 3 == 0
                f.dot(RUNE, 5 if on else 3, (round(X(9 + i * 3.4 + o * 0.5) + x), round(10 - i * 2.6 - o * 0.25 + y)), (round(X(9.6 + i * 3.4 + o * 0.5) + x), round(9 - i * 2.6 - o * 0.25 + y)))
                f.dot(RUNE, 5 if on else 3, (round(X(14 + i * 2.4 + o * 0.6) + x), round(20 + i * 1.6 + y)), (round(X(14 + i * 2.4 + o * 0.6) + x), round(21 + i * 1.6 + y)))
            lamp(f, X(22 + o * 0.7) + x, 23 + y, t, s)
        # The core cabin over the gate.
        facet(f, P((8, 14), (11, 4), (23, 4), (26, 14), (24, 19), (10, 19)), BARK, 2.8, grain)
        facet(f, P((11, 4), (17, -4), (23, 4), (26, 13), (8, 13)), HUSK, 3.4, lambda X, Y: -1.0 if (Y - round(y)) % 4 == 0 else 0.5 if (X + (Y - round(y)) // 4 * 3) % 6 == 0 else 0)
        horn(f, 19 + x, -2 + y, 1, 0.8); horn(f, 15 + x, -2 + y, -1, 0.8)
        for i, (a, L) in enumerate(((-140, 6), (-90, 8), (-45, 6))):
            petal(f, 17 + x, -2 + y, a + sw(t, i * 0.2, 6), L, 3.4, FERN, rib=True, dark=0.2)
        rune(f, round(15 + x), round(5 + y), ["..x..", ".xxx.", ".x.x.", ".xxx.", "..x.."], AMBER, 5)
        # The gate: a hoop with day inside it.
        hoop(f, gx, gy, 12, 4.4, 4, IRON, False, 3.4)
        for X in range(round(gx) - 11, round(gx) + 12):
            for Y in range(round(gy) - 5, round(gy) + 7):
                u, v = (X - gx) / 11, (Y - gy - 1) / 4.6
                dd = math.hypot(u, v)
                if dd < 1:
                    sp = math.sin(math.atan2(v, u) * 3 + dd * 7 - t * 2 * math.pi)
                    f.px[X, Y] = (RUNE, 5 if dd < 0.45 else 4 if sp > -0.2 else 3)
        hoop(f, gx, gy, 12, 4.4, 4, IRON, True, 3.2)
        for i in range(-4, 5):
            u = i / 4.6
            f.dot(RUNE if i % 2 else "gold", 5 if (i + int(t * 8)) % 2 else 4, (round(gx + 12 * u), round(gy + 4.4 * math.sqrt(1 - u * u) + 1)))
        motes(f.over, "gold", t, [(9 + x, 32 + y), (14 + x, 30 + y), (19 + x, 34 + y), (24 + x, 30 + y), (17 + x, 38 + y)], 9, 1.0)
        return f
    N = 12
    bob = [round(1.2 * math.sin(2 * math.pi * i / N)) for i in range(N)]
    A = {
        "idle": [draw((0, bob[i]), i / N) for i in range(N)],
        "walk": [draw((0, bob[i * N // 8]), i / 8, 2.0) for i in range(8)],
        "s_idle": [open_((0, bob[i]), i / N) for i in range(N)],
    }
    PACK.add("seed_gate", 34, 100, A, (36, 15), s_tip=(17, 27))


# =================================================================================================
# STORM LOTUS: a moon-shaped barge of armoured petals, a storm between its horns
# =================================================================================================
def storm_lotus():
    CX = 22

    def draw(d=(0, 0), t=0.0, ball=0.35, lag=0.0, kick=0, out=False, seed=0):
        """ball 0..1 how much storm is gathered; out: it has just left."""
        f = Air()
        x, y = d
        cx, cy = CX + x, 10 + y
        # Roots trailing under the keel, and drifting pads that bear it.
        for i, (q, L) in enumerate(((-14, 9), (-7, 13), (0, 15), (8, 12), (15, 8))):
            vine(f, [(cx + q, cy + 20), (cx + q - 1 - lag, cy + 20 + L * 0.5), (cx + q - 2 + sw(t, i * 0.21, 1.8) - lag * 2, cy + 19 + L)], 2.6, 1.0, OAK, 0.3 + 0.2 * (i % 2), tip=BLUE)
        # Far petals inside the hollow.
        for i, a in enumerate((-158, -136, -44, -22, -114, -66, -90)):
            petal(f, cx + 1, cy + 19, a + sw(t, i * 0.15, 2), 15 + 3 * abs(math.sin(math.radians(a))), 8.0, ROSE, dark=1.0 - i * 0.1, rib=(ROSE, 2))
        for i in range(-3, 4):
            vine(f, [(cx + 1 + i, cy + 8), (cx + 1 + i * 1.7, cy + 3.5 + abs(i) * 0.6)], 1.0, 1.0, "gold", 0, tip=AMBER, rim=False)
        # The hull: a crescent, its horns rising past the flower.
        cells = {}
        for Y in range(int(cy) - 14, int(cy) + 25):
            for X in range(int(cx) - 33, int(cx) + 34):
                u, v = (X - cx) / 31.0, (Y - cy) / 23.0
                a, b = (X - cx - 0.5) / 27.0, (Y - cy + 6) / 20.0
                if u * u + v * v > 1 or a * a + b * b < 1 or (v < -0.45 - (0.12 if u > 0 else 0)):
                    continue
                dep = min(1.0, (math.hypot(a, b) - 1) / 0.34)
                s = 3.7 - 2.6 * dep + 0.8 * u + grain(X, Y) * 0.7
                if round(math.degrees(math.atan2(Y - cy + 14, X - cx)) * 1.0) % 12 == 0:
                    s = 1
                cells[X, Y] = (IRON, max(1, min(5, round(s))))
        f.paint(cells)
        # Bronze gunwale and storm-lights in the planks.
        for i in range(41):
            a = math.radians(180 - i * 4.5)
            X, Y = cx + 0.5 + 27.4 * math.cos(a), cy - 6 + 20.4 * math.sin(a)
            f.dot("gold", 4 if i > 16 else 3, (round(X), round(Y)))
            if i % 5 == 0 and 3 < i < 38:
                X, Y = cx + 28.4 * math.cos(a), cy - 2.0 + 21.4 * math.sin(a)
                on = ball > 0.7 or (i // 5 + int(t * 8)) % 4 == 0
                f.dot(BLUE, 5 if on else 3, (round(X), round(Y))); f.dot(BLUE, 3 if on else 2, (round(X) + 1, round(Y)), (round(X), round(Y) + 1))
        # Armoured petals, two rows, folded along the flank.
        for i, (q, a, L) in enumerate(((-17, -152, 14), (18, -28, 14), (-11, -128, 14), (12, -52, 14), (-5, -106, 14), (6, -74, 14), (0.5, -90, 14))):
            petal(f, cx + q * 0.85, cy + 22 - abs(q) * 0.32, a + sw(t, i * 0.13, 1.5), L + 3 - abs(q) * 0.1, 9.0, LOTUS, rib=(ROSE, 3), dark=0.7 if q < 0 else 0.35, edge=ROSE)
        for i, (q, a, L) in enumerate(((-14, -158, 9), (15, -22, 9), (-8, -132, 9), (9, -48, 9), (-2.6, -104, 9), (4, -76, 9))):
            petal(f, cx + q * 0.85, cy + 23 - abs(q) * 0.3, a, L, 6.8, LOTUS, rib=(ROSE, 4), dark=0.2 if q < 0 else -0.2)
        # Horn heads: thorn finials with lamps, the prow the taller.
        for s, hx, hy in ((-1, cx - 28, cy - 9), (1, cx + 28, cy - 11)):
            thorn(f, hx, hy, -90 - s * 8, 12 if s > 0 else 9, 4.6, IRON, bend=-s * 5, dark=-0.4)
            thorn(f, hx + s, hy + 4, -30 if s > 0 else -150, 7, 3.0, HUSK, bend=-s * 2)
            f.g(round(hx) - 2, round(hy) - 2, ["  4  ", " 345 ", "23445", "12344", " 234 ", "  2  "], BLUE, rim=True)
        # Banner of vines off the stern.
        for i in range(2):
            vine(f, [(cx - 30, cy - 1 + i * 4), (cx - 35 - lag, cy + 2 + i * 5 + sw(t, i * 0.3, 1.2)), (cx - 39 - lag, cy + 7 + i * 6 + sw(t, i * 0.3 + 0.2, 2))], 2.0, 1.0, FERN, 0.1, tip=ROSE)
        # The storm.
        bx, by = cx + 1 + kick, cy - 3
        r = 2.0 + 6.0 * ball
        n = int(t * 24) + seed
        horns = ((cx - 26, cy - 13), (cx + 26, cy - 16))
        if not out:
            if ball > 0.3:
                for i, h in enumerate(horns):
                    if ball > 0.5 or (n // 2 + i) % 3 == 0:
                        bolt(f.over, h, (bx, by), n * 3 + i, BLUE, 2.4, 5)
            orb(f.over, bx, by, r, BLUE, t * 3, 0.05)
            for i in range(3 + int(ball * 4)):
                a = 2 * math.pi * rnd(n, i, 5)
                bolt(f.over, (bx + r * 0.5 * math.cos(a), by + r * 0.5 * math.sin(a)), (bx + (r + 3.5) * math.cos(a + 0.4), by + (r + 3.5) * math.sin(a + 0.4)), n + i * 9, BLUE, 1.2, 4 + i % 2, False)
        else:
            for i in range(9):
                a = 2 * math.pi * (i / 9) + 0.2
                for j in range(3):
                    q = r * (1.0 + 0.24 * j) + 1
                    f.over[round(bx + q * math.cos(a)), round(by + q * 0.8 * math.sin(a))] = (BLUE, 5 - j)
        return f
    N = 16
    bob = [round(1.4 * math.sin(2 * math.pi * i / N)) for i in range(N)]
    A = {
        "idle": [draw((0, bob[i]), i / N, 0.3 + 0.08 * math.sin(4 * math.pi * i / N)) for i in range(N)],
        "walk": [draw((0, bob[i * 2]), i / 8, 0.25, 1.6) for i in range(8)],
        "wind": [draw((0, 0), i / 6, 0.42 + 0.15 * i, seed=i * 5) for i in range(5)],
        "hit": [draw((-3, 1), 0.2, 1.1, kick=7, seed=3), draw((-2, 0), 0.4, 0.8, out=True), draw((-1, 0), 0.5, 1.25, out=True)],
        "rest": [draw((0, 0), 0.6, 0.02), draw((0, 0), 0.7, 0.12), draw((0, 0), 0.85, 0.22)],
    }
    PACK.add("storm_lotus", 44, 128, A, (27, 7))


# =================================================================================================
# CANOPY ARK: a holy grove that left the ground
# =================================================================================================
def canopy_ark():
    CX = 30
    # The dome's clumps of leaves, far ones first: x, y, width, height, how dark.
    CLUMPS = [(-23, 12, 9, 7, 1.0), (23, 12, 9, 7, 0.6), (-13, 3, 10, 8, 0.8), (13, 2, 10, 8, 0.3), (0, -3, 12, 8, 0.3),
              (-19, 16, 9, 7, 0.5), (19, 16, 9, 7, 0.1), (-9, 11, 11, 8, 0.4), (10, 10, 11, 8, -0.1), (-5, 14, 8, 6, 0.25), (6, 14, 8, 6, 0.0), (-28, 19, 6, 5, 0.7), (28, 19, 6, 5, 0.3)]

    def leaves(x, y):
        """Overlapping leaf scales, some lit, some lost in shade."""
        row = y // 3
        u, v = (x + 2 * (row % 2)) % 4, y % 3
        r = rnd((x + 2 * (row % 2)) // 4, row, 17)
        return (1.0 if v == 0 and 0 < u < 3 else -1.0 if v == 2 and u != 1 or u == 0 else 0.1) * (0.4 + 0.9 * r) + (r - 0.5) * 0.7

    def dome(f, x, y, t):
        for i, (a, b, w, h, dk) in enumerate(CLUMPS):
            sway = round(sw(t, 0.12 * i, 0.7))
            cx, cy = CX + a + x + sway, b + y
            ramp = MOSS if i in (4, 8, 12) else FERN
            q = Fig()
            q.ball(CX + a, b, w, h, ramp if dk < 0.6 else DEEP, lambda X, Y: leaves(X, Y) - dk * 0.6, lo=1, hi=5)
            # A fringe of blades under each clump.
            for j in range(int(w * 0.8)):
                u = (j + 0.5) / int(w * 0.8) * 2 - 1
                petal(q, CX + a + u * w * 0.9, b + h * math.sqrt(1 - u * u) * 0.75, 90 - u * 55, 5.0, 3.6, ramp if dk < 0.6 else DEEP, dark=0.9 - u * 0.4, rim=False)
            f.paint(moved(q, x + sway, y))
        for i in range(11):
            a = -26 + 5.2 * i + 2 * rnd(i, 3)
            b = 18 - 17 * math.sqrt(max(0, 1 - (a / 31) ** 2)) + 13 * rnd(i, 8)
            X, Y = round(CX + a + x), round(b + y)
            r = (ROSE, "gold", LOTUS)[i % 3]
            f.g(X - 1, Y - 1, [".4.", "4e4", ".3."], r, AMBER, rim=True)
            if (i + int(t * 6)) % 5 == 0:
                f.dot(AMBER, 5, (X, Y))
        # Flowering vines let down from the eaves.
        for i, (q, b, L) in enumerate(((-26, 23, 7), (-19, 24, 9), (-12, 22, 6), (13, 22, 6), (19, 24, 8))):
            for j in range(L):
                X = round(CX + q + x + sw(t - j * 0.05, i * 0.23, 0.2 * j))
                f.dot(MOSS, 4 if j % 2 else 2, (X, b + j + y))
                if j % 3 == 2:
                    f.dot((ROSE, "gold")[i % 2], 4, (X + (1 if j % 2 else -1), b + j + y))
            f.dot((ROSE, "gold")[i % 2], 5, (X, b + L + y)); f.dot((ROSE, "gold")[i % 2], 3, (X, b + L + 1 + y))

    def crown(f, x, y, t, flare):
        """Golden branches risen from the dome, a ring of light through them."""
        def ring(front):
            for i in range(40):
                a = 2 * math.pi * i / 40
                if (math.sin(a) > 0) == front:
                    s = 5 if (i + int(t * 40)) % 10 < 4 or flare else 3
                    X, Y = round(CX + x + 15 * math.cos(a)), round(-12 + y + 3.4 * math.sin(a))
                    f.over[X, Y] = (AMBER, s)
        ring(False)
        for a, L, b, w in ((-152, 12, 6, 2.6), (-28, 12, -6, 2.6), (-124, 11, 3, 2.8), (-56, 11, -3, 2.8), (-90, 13, 0, 3.6)):
            q = math.radians(a)
            rx, ry = CX + x + 7 * math.cos(q), -5 + y + 3 * math.sin(q)
            thorn(f, rx, ry, a, L, w, "gold", bend=b, dark=0.2 if a < -90 else -0.2)
            thorn(f, rx + L * 0.45 * math.cos(q), ry + L * 0.45 * math.sin(q), a + (28 if a < -90 else -28), L * 0.4, 1.8, "gold")
        f.ball(CX + x, -7 + y, 3.2, 3.6, AMBER, lo=2, hi=5)
        f.dot(AMBER, 5, (CX + x, -8 + y), (CX + 1 + x, -8 + y), (CX + x, -9 + y))
        ring(True)

    def draw(d=(0, 0), t=0.0, flare=0.0, lag=0.0, charge=0.0):
        f = Air()
        x, y = d
        cx, hy = CX + x, 37 + y
        # Hanging roots.
        for i, (q, L) in enumerate(((-17, 10), (15, 11), (-11, 15), (10, 16), (-5, 19), (5, 18), (0, 23))):
            vine(f, [(cx + q * 0.7, hy + 4), (cx + q - lag * 0.6, hy + 4 + L * 0.5), (cx + q * 0.9 + sw(t, i * 0.17, 2.0) - lag * 1.6, hy + 4 + L)], 3.4, 1.0, BARK if i > 3 else OAK, 0.5 - 0.1 * i, bark, tip=AMBER)
        # Far wall of the ring, then the trunk with a lit door in it.
        hoop(f, cx, hy, 30, 7, 6, OAK, False, 3.0, grain)
        for q, b in ((-1, -8), (1, 8), (-1, -4), (1, 4)):
            vine(f, [(cx + b * 0.6, hy + 6), (cx + b * 0.7, hy - 6), (cx + b * 1.6 + q * 5, hy - 16)], 6.0, 4.0, BARK, 0.3 if q > 0 else 0.8, bark)
        f.ball(cx, hy + 1, 9, 8, BARK, bark)
        # A pointed door, light behind its tracery.
        for Y in range(-6, 8):
            for X in range(-5, 6):
                w = 5 if Y > -1 else 5 - ((-1 - Y) / 5.0) ** 1.6 * 5
                if abs(X) <= w:
                    e = abs(X) > w - 1.1
                    wood = not e and (X == 0 or Y == 0 or abs(X) == 2 and Y < 0)
                    f.px[cx + X, hy + Y + 3] = ("gold", 4 if X > 0 else 3) if e else (AMBER, 1 if wood and not flare else 5 if abs(X) + abs(Y - 3) < 4 + sw(t) or flare else 4)
        dome(f, x, y + 8, t)
        crown(f, x, y + 8, t, flare)
        # The ring hull before it all: carved band, gilded lip, runes and windows.
        hoop(f, cx, hy, 32, 9, 9, BARK, True, 2.9, grain)
        for X in range(-31, 32):
            u = X / 32.0
            yc = round(hy + 9 * math.sqrt(1 - u * u))
            f.dot("gold", 4 if X > -8 else 3, (cx + X, yc))
            if X % 2 == 0:
                f.dot("gold", 2, (cx + X, yc + 7))
        for i in range(-5, 6):
            u = math.sin(i * 0.27)
            X, Y = round(cx + 32 * u), round(hy + 9 * math.sqrt(1 - u * u))
            on = (i + 5 - int(t * 11)) % 11 < 3 or flare
            if i % 2:
                f.g(X - 1, Y + 2, ["bdb", "ded", "bdb"], "gold", AMBER)
            else:
                f.dot(RUNE, 5 if on else 3, (X, Y + 2), (X - 1, Y + 3), (X + 1, Y + 3), (X, Y + 4), (X, Y + 5))
        # Prow: a carved bill, the light it fires set in its tip.
        px_, py_ = cx + 29, hy + 5
        facet(f, [(px_ - 6, py_ - 5), (px_ + 4, py_ - 4), (px_ + 13, py_ + 2), (px_ + 3, py_ + 6), (px_ - 7, py_ + 8)], HUSK, 3.3, grain)
        facet(f, [(px_ - 7, py_ + 8), (px_ + 3, py_ + 6), (px_ + 13, py_ + 2), (px_ + 4, py_ + 10)], BARK, 2.0, grain)
        thorn(f, px_ - 2, py_ - 4, -120, 9, 3.4, "gold", bend=3); thorn(f, px_ + 2, py_ - 4, -100, 7, 2.8, "gold", bend=3)
        f.ball(px_ + 11, py_ + 2, 2.6, 2.4, RUNE, lo=3, hi=5)
        thorn(f, cx - 31, hy + 4, 200, 11, 5, HUSK, bend=4); thorn(f, cx - 31, hy + 8, 170, 8, 3.6, BARK, bend=3)
        # Lanterns on vines.
        for i, (q, L) in enumerate(((-24, 5), (-13, 8), (13, 8), (24, 5))):
            u = q / 32.0
            y0 = hy + 9 * math.sqrt(1 - u * u) + 8
            X = cx + q + sw(t, i * 0.25, 1.4) - lag
            vine(f, [(cx + q, y0), (X, y0 + L)], 1.0, 1.0, OAK, 0)
            f.g(round(X) - 2, round(y0 + L), [".343.", "34443", "bdedb", "deeed", "bdedb", ".232.", "..2.."], "gold", AMBER, rim=True)
        # Falling petals and motes.
        motes(f.over, AMBER, t, [(CX - 22, 50), (CX + 8, 58), (CX + 26, 52), (CX - 6, 54), (CX - 34, 40)], 16, 2.0)
        motes(f.over, ROSE, t, [(CX - 30, 26), (CX + 20, 30), (CX - 14, 32)], -24, 3.0)
        if charge:
            orb(f.over, px_ + 15, py_ + 2, 1 + 4.5 * charge, RUNE, t, 0.1, rays=8)
            for i in range(4):
                a = 2 * math.pi * (i / 4 + t)
                bolt(f.over, (px_ + 15 + 9 * charge * math.cos(a), py_ + 2 + 9 * charge * math.sin(a)), (px_ + 15, py_ + 2), i + int(t * 20), RUNE, 1.0, 4, False)
        return f
    N = 16
    bob = [round(1.4 * math.sin(2 * math.pi * i / N)) for i in range(N)]
    A = {
        "idle": [draw((0, bob[i]), i / N) for i in range(N)],
        "walk": [draw((1, bob[i * 2]), i / 8, lag=2.0) for i in range(8)],
        "wind": [draw((-1, 0), 0.1, 1, charge=0.35), draw((-1, 0), 0.25, 1, charge=0.6), draw((-2, 0), 0.4, 1, charge=0.85)],
        "hit": [draw((-3, 0), 0.5, 1, charge=1.25), draw((-2, 0), 0.6, 1, charge=0.6), draw((-1, 0), 0.7, 1, charge=0.2)],
        "rest": [draw((0, 0), 0.8), draw((0, 0), 0.9)],
    }
    PACK.add("canopy_ark", 60, 152, A, (72, 43))


KINDS = (kite_bloom, dew_lens, snapvine, seed_gate, storm_lotus, canopy_ark)


def build():
    for fn in KINDS:
        fn()


# =================================================================================================
# EFFECTS
# =================================================================================================
def shots():
    S = {
        "twin": ([["..bcdd...", "abcdeeeed", "..bccd...", ".........", "..bcdd...", "abcdeeeed", "..bccd..."], [".bcdd....", "bcdeeeeed", ".bccd....", ".........", ".bcdd....", "bcdeeeeed", ".bccd...."]], ["steel", BLUE], False),
        "star": ([["h....cdd.....", ".ih.ccdddd...", "..hcddeeeed..", "hiccdeWWWeedd", "..hcddeeeed..", ".ih.ccdddd...", "h....cdd....."], [".h...cdd.....", "h.i.ccdddd...", ".hicddeeeedd.", "ihccdeWWWeed.", ".hicddeeeedd.", "h.i.ccdddd...", ".h...cdd....."]], ["steel", RUNE, AMBER], False),
    }
    names, rows, m = [], [], 10
    for k, (fr, ramps, solid) in S.items():
        names.append(k)
        tools = [Tool(q, ramps, ((max(len(x) for x in q) - 1) / 2.0, (len(q) - 1) / 2.0)) for q in fr]
        for deg in fx.DIRS:
            rows.append([tools[(0, 1, 0)[i]].at((m, m), deg) for i in range(3)])
    fx.sheet("shot_plants_air", 21, rows, names=names, dirs=9)
    # The storm: a heavy ball that crackles, dragging torn light behind it.
    c, m = 47, 23
    rows = []
    for deg in fx.DIRS:
        a = math.radians(deg)
        row = []
        for i in range(3):
            px = {}
            for j in range(3):
                q = a + math.pi + (j - 1) * 0.5
                bolt(px, (m, m), (m + 19 * math.cos(q), m + 19 * math.sin(q)), i * 17 + j * 5 + int(deg + 90), BLUE, 2.6, 4 - (j != 1))
            for j in range(6):
                q = 2 * math.pi * rnd(i, j, int(deg + 90))
                bolt(px, (m + 5 * math.cos(q), m + 5 * math.sin(q)), (m + 12 * math.cos(q + 0.5), m + 12 * math.sin(q + 0.5)), i * 31 + j, BLUE, 1.6, 5, False)
            orb(px, m, m, 7.4, BLUE, i / 3.0, 0.05)
            row.append(px)
        rows.append(row)
    fx.sheet("storm_plants", c, rows, names=["storm"], dirs=9)


def drones():
    """pollen_mother's seedlings: a gold seed with a lit tip and two blade wings behind."""
    body = Tool([".g343..", "ghjj44.", "2hi3bcd", "ghjj44.", ".g343.."], ["gold", RUNE, AMBER], (3, 2))
    c, m = 17, 8
    rows = []
    for deg in fx.DIRS:
        a = math.radians(deg)
        row = []
        for k in range(3):
            f = Fig()
            bx, by = m - 1.0 * math.cos(a), m - 1.0 * math.sin(a)
            for s in (-1, 1):
                petal(f, bx, by, deg + s * (100, 128, 150)[k], 6.5, 3.4, "ice", dark=-0.6, rim=False)
            f.paint(body.at((m, m), deg))
            row.append(fx.lined(f.px))
        rows.append(row)
    fx.sheet("drone_plants", c, rows, names=["drone"], dirs=9)


def build_fx():
    shots()
    drones()
