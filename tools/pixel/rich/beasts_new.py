"""Beasts added to complete the set: the Puffer, the Sporecap, the Gazer and its Changeling."""
import math
import core
from core import Fig, PACK, INK, rnd
from beasts import along, mass, tube, spike, curve, hide, banded, scaly, BONE

core.RAMPS.update({
    "bn_shell": ["#16141b", "#34313a", "#57535d", "#847e87", "#b7b0b1", "#e9e2d8"],
    "bn_coral": ["#4c1024", "#982846", "#dc5058", "#ff8c68", "#ffc890", "#fff4d0"],
    "bn_acid":  ["#4a3006", "#946408", "#dca016", "#fad43c", "#fff09c", "#fffff0"],
})
TAU = 2 * math.pi


def ring(cx, cy, r, squash=1.0):
    """Every pixel of a disc as (x, y, distance 0..1, angle)."""
    for y in range(int(cy - r - 1), int(cy + r + 2)):
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            dx, dy = x - cx, (y - cy) / squash
            d = math.hypot(dx, dy) / r
            if d <= 1.0:
                yield x, y, d, math.atan2(dy, dx)


# =================================================================================================
# PUFFER
# =================================================================================================

PUFF_HEAD = [
    " c  c ",
    " b44b ",
    "23444 ",
    "234445",
    "123444",
    "111111",
    " 12W3 ",
]


class Puffer:
    """A bladder of acid with a small bad temper at one end. It runs by curling up and rolling."""
    n, foot, cell = 16, 14, 48
    hide_, acid = "beast_wine", "bn_acid"

    def ball(self, f, cx, cy, r, turn, bare=0.0, hot=0):
        """The bladder, wrapped in hide that has split along the belly; `turn` rolls it."""
        cells = {}
        for x, y, d, a in ring(cx, cy, r):
            b = (a - turn + math.pi) % TAU - math.pi     # 0 is the middle of the back
            lit = 3.0 - 1.5 * (y - cy) / r + 0.5 * (x - cx) / r
            back = abs(b) < 1.75 - bare and d * math.cos(b * 0.75) > 0.12 + bare * 0.35
            rib = abs(abs(b) - 2.45) < 0.13 and d > 0.55
            if back:
                seam = abs((b + 0.425) % 0.85 - 0.425) * d * r < 0.5 and d > 0.45
                cells[x, y] = (self.hide_, 1 if seam else max(2, min(4, round(lit))))
            elif rib and not hot:
                cells[x, y] = (self.hide_, 2)
            else:
                cells[x, y] = (self.acid, max(2, min(5, round(lit + 1.0 - 1.2 * d * (d > 0.8) + hot))))
        f.paint(cells)

    def spurs(self, f, cx, cy, r, turn, L=3.4, at=(-1.35, -0.45, 0.45, 1.35)):
        for b in at:
            a = turn + b
            spike(f, (cx + (r - 1) * math.cos(a), cy + (r - 1) * math.sin(a)), (cx + (r + L) * math.cos(a), cy + (r + L) * math.sin(a)), 3.0)

    def roll(self, k):
        f = Fig()
        turn = TAU * k - 2.0
        cy = 8.0
        self.spurs(f, 7.5, cy, 6.2, turn, 2.6)
        self.ball(f, 7.5, cy, 6.3, turn)
        # the face goes round with it, screwed up tight
        a = turn + 2.3
        x, y = round(7.5 + 4.4 * math.cos(a)), round(cy + 4.4 * math.sin(a))
        f.dot(self.hide_, 3, (x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1), (x - 1, y), (x, y - 1)); f.ink(INK, (x, y), (x + 1, y))
        return f

    def stand(self, d=(0, 0), r=6.4, bare=0.4, hot=0, head=(0, 0)):
        f = Fig()
        dx, dy = d
        cx, cy = 5.8 + dx, self.foot - 1.2 - r + dy
        for x in (5.0, 11.5):
            f.dot(self.hide_, 2, *[(round(x) + i, self.foot - j) for i in (0, 1) for j in range(3)])
        self.spurs(f, cx, cy, r, -2.05, 3.0, (-1.05, -0.35, 0.35, 1.05))
        self.ball(f, cx, cy, r, -2.05, bare, hot)
        for x in (1, 7):
            f.paint({(x + i, self.foot - j): (self.hide_, 4 - j - (i == 0)) for i in (0, 1) for j in (0, 1)} | {(x + 2, self.foot): (BONE, 4)})
        f.g(round(10 + dx + head[0]), round(6 + dy + head[1]), PUFF_HEAD, self.hide_, BONE, "beast_amber", rim=True)
        f.eye(round(10 + dx + head[0]) + 3, round(6 + dy + head[1]) + 3, "beast")
        return f

    def burst(self, k):
        """The skin goes, then the acid, then nothing but rags."""
        f = Fig()
        cx, cy = 7.5, 8.0
        R = (8.6, 11.0, 12.5)[k]
        cells = {}
        for x, y, d, a in ring(cx, cy, R, 0.9):
            edge = 0.80 + 0.2 * math.sin(a * 7 + k * 1.7) * (0.6 + 0.4 * math.sin(a * 3 + 1))
            hole = (-1.0, 0.46, 0.66)[k] + 0.08 * math.sin(a * 5 + 2)
            if d > edge or d < hole:
                continue
            if k == 2 and rnd(x // 2, y // 2, 9) < 0.45:
                continue
            q = (edge - d) / max(0.1, edge - hole)
            cells[x, y] = (self.acid, 5 if (k == 0 and d < 0.5) or q < 0.18 and y < cy else 4 if q < 0.45 else 3 if q < 0.8 else 2)
        f.paint(cells)
        for i in range(7):   # rags of hide and spurs, thrown outward
            a = i * TAU / 7 + 0.4
            r = (6.5, 10.0, 13.0)[k] + 2 * rnd(i, 5)
            x, y = round(cx + r * math.cos(a)), round(cy + r * math.sin(a) * 0.9 + k * k * 0.8)
            if i % 2:
                spike(f, (x, y), (x + 3 * math.cos(a), y + 3 * math.sin(a)), 2.4)
            else:
                f.paint({(x + u, y + v): (self.hide_, 3 - v + (u == 1)) for u in range(3 - (k == 2)) for v in range(2) if (u, v) != (2, 1)})
        for i in range(9):   # drops
            a = i * TAU / 9
            r = (9.0, 12.5, 15.5)[k] + 1.5 * rnd(i, 8)
            x, y = round(cx + r * math.cos(a)), round(cy + r * math.sin(a) * 0.9)
            f.dot(self.acid, 4, (x, y))
            if k < 2:
                f.dot(self.acid, 3, (x, y + 1))
        return f

    def anims(self):
        S = self.stand
        return {
            "idle": [S(r=(6.2, 6.4, 6.7, 6.4)[i], head=(0, (0, 0, -1, 0)[i])) for i in range(4)],
            "walk": [self.roll(i / 8.0) for i in range(8)],
            "wind": [S(r=7.2, bare=0.55, head=(1, -1)), S(r=8.4, bare=0.85, hot=1, head=(2, -2))],
            "hit": [self.burst(k) for k in range(3)],
        }


# =================================================================================================
# SPORECAP
# =================================================================================================

SPORE_HEAD = [
    "   2344      ",
    " 23344455    ",
    "2334444445   ",
    "23344444445  ",
    "12333444444  ",
    " 12233344445 ",
    "  112223334cd",
    "    11bcc bcd",
    "     abccd cd",
    "      abbc c ",
]


class Sporecap:
    """A blind old crawler that has let its fungus win: slabs of shell, shelves of cap, and over all of it one
    great ribbed organ with a mouth on top."""
    n, foot, cell = 26, 24, 84
    shell, cap, organ_ = "bn_shell", "bn_coral", "bn_coral"

    def legs(self, f, dx, dy, step, far):
        for i in range(4):
            x = 3.6 + i * 4.6 + (2.6 if far else 0)
            q = (step or 0) + i * 0.27 + far * 0.5
            up = 0 if step is None else max(0.0, math.sin(TAU * q)) * 2.8
            sw = 0 if step is None else 2.2 * math.cos(TAU * q)
            side = (-5.4, -2.2, 1.6, 4.6)[i]
            foot = x + side + sw
            f.limb([(x + dx, 18 + dy), (x + side * 0.8 + sw * 0.6 + dx * 0.5, 17.2 - up * 0.6 + dy - far), (foot, self.foot - 1 - up - far)], self.shell, 2, 2 * far)
            f.dot(BONE, 5 - 2 * far, (round(foot), round(self.foot - up - far)))

    def organ(self, f, dx, dy, t, sq, gape, glow):
        """One huge ripe globe, ribbed like a gourd, with a crater tipped forward. `sq` presses it down and
        out; `gape` opens the crater."""
        s = 0.35 * math.sin(TAU * t)
        rx, ry = 10.6 + sq * 0.5 + s * 0.6, 8.6 - sq * 0.7 + s
        cx, cy = 8.0 + dx, 13.5 + dy - ry
        px, py = cx + 0.42 * rx, cy - 0.78 * ry     # the crater, where the ribs meet

        def ribs(x, y):
            # three furrows running down from the crater
            u = (x - px) / max(2.0, 0.55 * (y - py + 3) + 2)
            return -1.2 if y > py + 3 and min(abs(u + 1.55), abs(u + 0.55), abs(u - 0.5)) * (y - py + 3) * 0.55 < 0.6 else 0.0
        mass(f, [(cx, cy, rx, ry)], self.organ_, ribs, lo=1, hi=4, bias=0.02, side=0.2)
        g = 5 if glow or math.sin(TAU * t) > 0 else 4
        for u, v, r in ((-0.66, 0.05, 1), (-0.1, 0.12, 1), (-0.3, -0.52, 1), (0.52, 0.1, 1), (0.8, 0.4, 0)):   # pores, lit from inside
            x, y = round(cx + u * rx), round(cy + v * ry)
            f.dot(self.organ_, 1, *[(x + i, y + j) for i in range(-1, r + 2) for j in range(-1, r + 2) if (i in (-1, r + 1)) != (j in (-1, r + 1))])
            f.dot("beast_amber", g - (r == 0), *[(x + i, y + j) for i in range(r + 1) for j in range(r + 1)])
        r = 3.8 + gape * 1.4
        for u, lift in ((-1.0, 0.6), (-0.45, 2.4), (0.3, 2.8), (0.95, 1.6)):
            spike(f, (px + u * r * 0.8, py), (px + u * (r + 2 + gape) + 0.8, py - lift - 1.4), 2.4)
        f.ball(px, py, r, 2.2 + gape * 0.3, "beast_cream", lo=2, hi=5)
        f.ball(px + 0.2, py - 0.3, r - 1.2, 1.3 + gape * 0.4, "beast_amber" if glow else self.organ_, lo=2 if glow else 0, hi=5 if glow else 1, rim=False)

    def shelf(self, f, x, y, w, h):
        """A bracket of fungus: pale gills under a bright lid."""
        x, y = round(x), round(y)
        c = {}
        for i in range(-w, w + 1):
            c[x + i, y + 1] = ("beast_cream", 2 + (i % 2) + (i > 0))
        for i in range(-w + 1, w):
            c[x + i, y + 2] = ("beast_cream", 1 + i % 2)
        for j in range(h):
            half = round(w * math.sqrt(max(0, 1 - ((j) / h) ** 2)))
            for i in range(-half, half + 1):
                c[x + i, y - j] = ("beast_ochre", min(5, 3 + (j > 0) + (i > w * 0.3 and j == h - 1) - (i < -half * 0.6)))
        f.paint(c)

    def cloud(self, f, k, dx, dy):
        """Spores heaved up out of the mouth: a fist, then a head of cloud, then rags of it."""
        x0, y0 = 13 + dx, -4 + dy
        R, up = (3.4, 5.4, 6.4)[k], (3, 7, 10)[k]
        blobs = [(x0, y0 - up, R, R * 0.9)]
        for i in range(6):
            a = math.pi * (1.0 + i / 5.0) if i < 5 else 0.4
            blobs.append((x0 + R * 1.05 * math.cos(a), y0 - up + R * 0.6 * math.sin(a) + 1, R * (0.55 + 0.25 * rnd(i, 4)), R * 0.62))
        if k == 0:
            blobs.append((x0, y0, 2.4, 4.0))
        torn = lambda x, y: k < 2 or rnd(x // 3, y // 2, 21) > 0.42
        mass(f, blobs, self.cap, lambda x, y: 0.7 if rnd(x // 2, y // 2, 12) > 0.8 else 0.0, lo=2, hi=5, bias=-0.04, clip=torn)
        for i in range(12):
            a = -math.pi / 2 + (rnd(i, 13) - 0.5) * 3.6
            r = (6, 10, 14)[k] * (0.8 + 0.4 * rnd(i, 16))
            f.dot("beast_amber", 5 if i % 2 else 4, (round(x0 + r * math.cos(a)), round(y0 - up + 1 + r * math.sin(a) * 0.7)))

    def draw(self, d=(0, 0), t=0.0, step=None, sq=0.0, gape=0.0, glow=0, head=(0, 0), cloud=None):
        f = Fig()
        dx, dy = d
        self.legs(f, dx, dy, step, 1)
        if cloud is not None:
            self.cloud(f, cloud, dx, dy + sq)
        spike(f, (2 + dx, 16 + dy), (-6 + dx, 18.5 + dy), 5.4, self.shell, hi=4)   # the last plate, dragging
        for x, tx, ty in ((1, -5, 6.5), (0, -7, 11)):   # young ones, still shut
            sy = ty + dy + sq * 0.5 + 0.5 * math.sin(TAU * t + tx)
            tube(f, [(x + dx, 11 + dy), ((x + tx) / 2 + 0.8 + dx, (11 + dy + sy) / 2), (tx + dx, sy)], (1.4, 1.1, 0.9), "beast_cream", None, 1)
            f.ball(tx + dx, sy, 1.9, 1.7, self.organ_, lo=2, hi=5)
        self.shelf(f, 0 + dx, 10.5 + dy, 4, 3)
        self.organ(f, dx, dy, t, sq, gape, glow)
        self.legs(f, dx, dy, step, 0)
        mass(f, [(8.5 + dx, 14.8 + dy, 10.4, 4.2), (16 + dx, 14.5 + dy, 6.2, 4.8)], self.shell, banded(5, -0.4), org=(dx, 0), bias=0.1, hi=5)
        self.shelf(f, 5.5 + dx, 12.6 + dy, 4, 3)
        self.shelf(f, 13.5 + dx, 10.8 + dy, 3, 2)
        f.g(round(17 + dx + head[0]), round(11 + dy + head[1]), SPORE_HEAD, self.shell, BONE, "beast_amber", rim=True)
        f.eye(round(17 + dx + head[0]) + 6, round(11 + dy + head[1]) + 3, "ember")
        return f

    def anims(self):
        D = self.draw
        return {
            "idle": [D(t=i / 6.0, sq=(0, 0, 0.4, 0.8, 0.8, 0.4)[i], head=(0, (0, 0, 1, 1, 1, 0)[i])) for i in range(6)],
            "walk": [D(d=((0, 0, 1, 1, 0, 0, -1, -1)[i], (0, 0, -1, -1, 0, 0, -1, -1)[i]), t=i / 8.0, step=i / 8.0, sq=(0, 0.6, 0, -0.3, 0, 0.6, 0, -0.3)[i]) for i in range(8)],
            "wind": [D(d=(-1, 1), t=0.25, sq=1.6, glow=1, head=(0, 1)), D(d=(-2, 2), t=0.25, sq=3.0, glow=1, head=(-1, 1))],
            "hit": [D(d=(1, -1), sq=-2.0, gape=1.0, glow=1, head=(1, -1), cloud=0), D(d=(1, 0), sq=-0.6, gape=1.0, glow=1, head=(1, 0), cloud=1), D(sq=1.2, gape=0.4, head=(0, 1), cloud=2)],
            "rest": [D(sq=1.6, t=0.7), D(sq=0.8, t=0.9)],
        }


# =================================================================================================
# GAZER
# =================================================================================================

class Gazer:
    """A bladder in a helmet of bone, hung with feelers, and all the front of it is one eye."""
    n, cell = 26, 76
    skin_, plate, iris = "beast_drake", "beast_sand", "beast_fury"

    def feelers(self, f, dx, dy, t, lean, spread, far):
        for i, (x, L) in enumerate(((3, 11), (7, 14), (11, 12), (15, 13)) if not far else ((5, 9), (10, 10), (14, 9))):
            ph = t + i * 0.23 + far * 0.4
            a = math.radians(100 + lean + (1.5 - i) * 9 * spread)
            pts = []
            for j in range(5):
                u = j / 4.0
                w = 2.2 * u * math.sin(TAU * (ph - u * 0.7))
                pts.append((x + dx + L * u * math.cos(a) - w * math.sin(a), 16.5 + dy + L * u * math.sin(a) * 0.95 + w * math.cos(a)))
            tube(f, pts, (1.9, 1.5, 1.2, 1.0, 0.7), self.skin_, None, 1 + far)
            e = pts[-1]
            if not far:
                f.dot(self.iris, 4, (round(e[0]), round(e[1]))); f.dot(self.iris, 5, (round(e[0]), round(e[1]) - 1))

    def ball(self, f, x, y, r, look=(0, 0), lid=0.0):
        f.ball(x, y, r + 1, r + 1, self.skin_, lo=0, hi=2)
        f.ball(x, y, r, r, "beast_cream", lo=2, hi=5, rim=False)
        ix, iy = x + 1.6 + look[0] * 0.8, y + look[1] * 0.8
        f.ball(ix, iy, r * 0.62, r * 0.66, self.iris, lo=2, hi=3, rim=False)
        f.ball(ix + 0.8, iy, r * 0.32, r * 0.42, "beast_coal", lo=0, hi=0, rim=False)
        f.ink(core.WHITE, (round(ix) - 1, round(iy) - 2), (round(ix) - 2, round(iy) - 1))
        if lid > 0:
            f.paint({(px, py): (self.skin_, 3 if py < y else 2) for px, py, d, a in ring(x, y, r + 0.4) if py < y - r + 2 * r * lid * 0.6 or py > y + r - 2 * r * lid * 0.35}, rim=False)

    def draw(self, d=(0, 0), t=0.0, lean=0, swell=0.0, lid=0.0, look=(1, 0), spread=1.0, pod=None, gape=0.0):
        f = Fig()
        dx, dy = d
        s = 0.3 * math.sin(TAU * t)
        self.feelers(f, dx, dy, t, lean, spread, 1)
        self.feelers(f, dx, dy, t, lean, spread, 0)
        mass(f, [(10 + dx, 13 + dy + swell * 0.6, 9.4 + s + swell * 0.3, 6.6 + s + swell), (17 + dx, 12.5 + dy, 6, 6)], self.skin_, hide(5), org=(dx, dy))
        if gape:
            f.ball(9 + dx, 18.6 + dy, 4.2 * gape, 1.6, self.skin_, lo=0, hi=1)
        # spots of light in the bladder
        for x, y in ((3, 14), (6, 17), (9, 14)):
            f.dot("beast_amber", 4 if math.sin(TAU * t + x) > 0 else 3, (x + dx, round(y + dy + swell * 0.5)), (x + 1 + dx, round(y + dy + swell * 0.5)))
        # the helmet: three plates, back to front, each with its thorn
        for x, y, rx, ry, tx, ty in ((3.5, 9.5, 6.2, 6.0, -5, 3), (9.5, 7, 7.2, 6.6, 3, -5), (17, 6.8, 7.4, 5.8, 13, -5)):
            spike(f, (x - 1 + dx, y - ry + 2.5 + dy), (tx + dx, ty + dy), 4.4)
            low = y + ry * 0.42
            cells = mass(f, [(x + dx, y + dy, rx, ry)], self.plate, hide(int(x)), hi=5, bias=0.04, clip=lambda u, v, q=low: v <= q + dy)
            for u in range(int(x - rx), int(x + rx) + 1):
                if (u + dx, int(low) + dy) in cells:
                    f.dot("beast_ochre", 2 if u % 3 else 4, (u + dx, int(low) + dy))
        if pod is not None:
            self.pod(f, 9 + dx, 21 + dy + pod * 7, pod)
        self.ball(f, 19 + dx, 12 + dy, 5.4, look, lid)
        return f

    def pod(self, f, x, y, k):
        """A caul with somebody curled up in it: two ears, two eyes."""
        if k:
            f.limb([(x, y - 9), (x, y - 3)], "beast_amber", 1, 1)
        f.ball(x, y, 3.4, 3.8 + k * 0.4, "beast_amber", lo=2, hi=5)
        x, y = round(x), round(y)
        f.dot("beast_rust", 2, *[(x + i, y + j) for i in (-1, 0, 1) for j in (0, 1, 2)], (x - 1, y - 1), (x + 1, y - 1))
        f.dot(self.iris, 5, (x + 1, y)); f.dot(self.iris, 4, (x - 1, y))

    def anims(self):
        D = self.draw
        bob = lambda i, n: round(0.8 * math.sin(TAU * i / n))
        return {
            "idle": [D(d=(0, bob(i, 8)), t=i / 8.0, look=((1, 0), (1, 0), (1, 1), (1, 1), (1, 0), (0, 0), (0, 0), (1, 0))[i], lid=(0, 0, 0, 0, 0, 0.35, 0, 0)[i]) for i in range(8)],
            "walk": [D(d=(1, bob(i, 6)), t=i / 6.0, lean=42, spread=0.6, look=(2, 0)) for i in range(6)],
            "wind": [D(d=(0, -1), t=0.1, swell=1.0, lid=0.5, spread=1.4), D(d=(-1, -2), t=0.2, swell=2.2, lid=0.8, spread=1.9)],
            "hit": [D(d=(0, -1), t=0.4, swell=0.6, look=(1, 1), spread=2.2, pod=0, gape=1.0), D(d=(0, -2), t=0.55, look=(1, 2), spread=1.8, pod=1, gape=0.8), D(d=(0, -1), t=0.7, look=(1, 1), spread=1.3)],
        }


# =================================================================================================
# CHANGELING
# =================================================================================================

FAKE_HEAD = [
    "  l      l ",
    " mno 23 mno",
    " 12 33444 l",
    "1233344443 ",
    "1223bbccc3 ",
    "12bbcccccdd",
    "12bbccccccd",
    "12bbbccccdd",
    " 1abbbbccd ",
    " 1aaaaaaa  ",
    "   abWbcc  ",
]


class Lit(Fig):
    """Our own light round the whole of it, so nobody shoots the wrong one."""
    step = 2

    def render(self, cell, off):
        im = super().render(cell, off)
        solid = {(x, y) for x in range(cell) for y in range(cell) if im.getpixel((x, y))[3]}
        for x, y in solid:
            if any((x + i, y + j) not in solid for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                if (x - off, y - off) not in self.px or self.px[x - off, y - off] == INK or self.px[x - off, y - off][1] == 0:
                    im.putpixel((x, y), core.rgb(core.RAMPS["beast_fury"][self.step]))
        return im


class Changeling:
    """Its idea of a zombie: a mop, a green mask, a stolen shirt. The ears, the tail and the eyes are its own."""
    n, foot, cell = 16, 14, 48
    fur = "beast_rust"

    def draw(self, d=(0, 0), t=0.0, feet=((3, 0), (8, 0)), arms=0.0, head=(0, 0)):
        f = Lit()
        dx, dy = d
        s = math.sin(TAU * t)
        tube(f, [(4 + dx, 11 + dy), (0 + dx, 11.5 + dy), (-3 + dx, 8 + dy + s), (-2 + dx + s, 5 + dy)], (1.2, 1.5, 1.7, 0.9), self.fur)
        f.dot("beast_fury", 5, (round(-2 + dx + s), round(4 + dy)))
        f.limb([(8 + dx, 8.5 + dy), (13 + dx, 8 + dy - arms)], "purple", 2, 1)
        f.dot(self.fur, 3, (14 + dx, round(8 + dy - arms)), (14 + dx, round(7 + dy - arms)))
        for i in (1, 0):
            x, up = feet[i]
            f.limb([((4.5, 7.5)[i] + dx, 11 + dy), (x + 0.4, self.foot - 1 - up)], "dusk", 2, i)
            y = round(self.foot - up)
            f.dot(self.fur, 3 - i, (round(x), y), (round(x) + 1, y)); f.dot(BONE, 4 - i, (round(x) + 2, y))
        f.g(3 + dx, 7 + dy, ["233445", "1kn345", "1nok33", "12k3.2"], "purple", BONE, BONE, "beast_fury", rim=True)
        f.limb([(5 + dx, 8.5 + dy), (11 + dx, 9.5 + dy + arms)], "purple", 2)
        y = round(9.5 + dy + arms)
        f.dot(self.fur, 4, (12 + dx, y), (13 + dx, y - 1)); f.dot(self.fur, 3, (12 + dx, y - 1), (13 + dx, y)); f.dot(BONE, 5, (14 + dx, y - 1), (14 + dx, y + 1))
        f.g(2 + dx + head[0], -4 + dy + head[1], FAKE_HEAD, "dusk", "rot", "beast_amber", self.fur, rim=True)
        f.eye(2 + dx + head[0] + 7, -4 + dy + head[1] + 5, "zombie")
        f.step = 2 + (s > 0.9)
        return f

    def anims(self):
        D = self.draw
        walk = []
        for i in range(8):
            k = i / 8.0
            feet = []
            for base, ph in ((3, 0.0), (7.5, 0.5)):
                q = (k + ph) % 1.0
                feet.append((base + 2.4 * (1 - 4 * q), 0) if q < 0.5 else (base + 2.4 * (4 * q - 3), round(2 * math.sin(math.pi * (q - 0.5) * 2))))
            s = math.sin(TAU * k)
            walk.append(D(d=(1 if s > 0.3 else 0, (0, 0, -1, -1)[i % 4]), t=k, feet=tuple(feet), arms=0.9 * s, head=(1 if s > 0.5 else 0, 0)))
        return {"idle": [D(t=i / 4.0, d=(0, (0, 0, 1, 1)[i]), arms=(0, 0.5, 0, -0.5)[i], head=((0, 0), (0, 0), (0, 0), (0, -1))[i]) for i in range(4)], "walk": walk}


class Sporeling:
    """What a sporecap coughs up: a spotted cap on two stubby legs, one amber eye under the brim, and a spout on top."""
    n, foot, cell = 14, 13, 40

    def draw(self, d=(0, 0), sq=0.0, feet=((3, 0), (8, 0)), tilt=0, puff=None):
        """sq: the cap pressed down. feet: x and how far up each is. puff: how far a cough has got, 0 to 2."""
        f = Fig()
        dx, dy = d
        for i in (1, 0):
            x, up = feet[i]
            y = round(self.foot - up)
            f.dot("beast_cream", 2 - i, (round(x) + 1, y - 2), (round(x) + 1, y - 1)); f.dot("bn_shell", 3 - i, (round(x), y), (round(x) + 1, y), (round(x) + 2, y))
        mass(f, [(6.2 + dx, 9.4 + dy, 3.4, 2.9)], "beast_cream", None, lo=2, hi=5)
        cx, cy = 6 + dx + tilt, 4.6 + dy + sq
        if puff is not None:
            for i in range((4, 7, 6)[puff]):
                a = -math.pi / 2 + (rnd(i, 31) - 0.5) * (0.9, 1.6, 2.4)[puff]
                r = (3, 5, 7)[puff] * (0.7 + 0.5 * rnd(i, 32))
                f.dot("bn_coral" if i % 2 else "beast_amber", 5 - puff, (round(cx + 1 + r * math.cos(a)), round(cy - 2 + r * math.sin(a))))
        mass(f, [(cx, cy, 6.4 + sq * 0.4, 3.9 - sq * 0.5)], "bn_coral", None, lo=1, hi=5, clip=lambda x, y: y <= cy + 2.4)
        for u, v in ((-3.4, 0.4), (-0.6, -1.4), (2.6, 0.2)):
            x, y = round(cx + u), round(cy + v)
            f.dot("beast_cream", 5, (x, y)); f.dot("beast_cream", 4, (x + 1, y))
        f.dot("beast_cream", 3, *[(round(cx) + i, round(cy + 2.6)) for i in range(-4, 6, 2)])
        f.eye(round(8 + dx), round(8.6 + dy), "ember")
        return f

    def anims(self):
        D = self.draw
        st = (((5, 0), (6, 0)), ((3, 0), (8, 1)), ((2, 0), (10, 0)), ((5, 1), (6, 0)), ((8, 0), (3, 1)), ((9, 0), (3, 0)))
        return {
            "idle": [D(sq=(0, 0.5, 1.0, 0.5)[i]) for i in range(4)],
            "walk": [D(d=(0, (0, -1, 0)[i % 3]), feet=st[i], sq=(0.6, -0.3, 0.2)[i % 3], tilt=(0, 1, 0)[i % 3]) for i in range(6)],
            "wind": [D(sq=1.4, tilt=-1), D(sq=2.2, tilt=-1)],
            "hit": [D(sq=-1.0, tilt=1, puff=0), D(d=(0, -1), sq=-0.4, tilt=1, puff=1), D(sq=0.6, puff=2)],
            "rest": [D(sq=1.0), D(sq=0.4)],
        }


def build():
    PACK.dress = core.BEAST_DRESS
    for kind, b, tip in (("puffer", Puffer(), (12, 8)), ("sporecap", Sporecap(), (12, -2)), ("gazer", Gazer(), (9, 22)), ("changeling", Changeling(), (14, 8)), ("sporeling", Sporeling(), (7, 0))):
        PACK.add(kind, b.n, b.cell, b.anims(), tip)
