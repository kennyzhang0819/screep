"""The jointed person every human is built on: legs that step, a body that bobs and leans, arms that reach
for a tool turned to any angle. A kind is a Human (its gear); a pose is where its joints are."""
import math
from core import Fig, PACK

AIMS = (-60, -30, 0, 30, 60)  # degrees a gun, bow or nozzle can point, facing right

# Joints, in base-canvas pixels. SMALL is for light units, HEAVY for plated infantry. n: canvas, foot: ground row, body: torso patch corner, neck: head patch corner.
SMALL = dict(map=(1.0, 0.0, 1.0, 0.0), n=20, foot=18, body=(6, 8), neck=(3, 0), hip=(8, 9), hip_y=13, near=(7, 9), far=(10, 9), leg=2, step=3.2, stand=(6, 9), arm=2)
ARMOR = dict(map=(1.14, 0.4, 1.16, 0.6), n=24, foot=22, body=(7, 10), neck=(7, 1), hip=(8, 12), hip_y=16, near=(9, 12), far=(14, 12), leg=3, step=3.6, stand=(6, 12), arm=3)
HEAVY = dict(map=(1.34, 0.6, 1.36, 0.8), n=28, foot=26, body=(8, 12), neck=(9, 2), hip=(9, 14), hip_y=20, near=(10, 14), far=(17, 14), leg=4, step=3.8, stand=(7, 14), arm=4)
GIANT = dict(map=(1.36, 0.6, 1.42, 0.6), n=30, foot=28, body=(9, 12), neck=(8, 2), hip=(11, 16), hip_y=21, near=(12, 15), far=(18, 15), leg=4, step=4.4, stand=(8, 16), arm=3)


# The one face everybody bare-headed has, from the head patch's corner: a nose, an eye, no mouth. Hats, hair and
# beards tell people apart. The eye goes on last, over whatever they wear.
FACE = [
    "    bccdd ",
    "   bbccddd",
    "   bbccddd",
    "   bbccdddd",
    "    bbccd ",
    "    abbb  ",
]


def face(f, x, y, skin="skin"):
    f.g(x, y + 2, FACE, "iron", skin, rim=True)


def look(f, x, y):
    f.eye(x + 7, y + 4, "person")


class Pose:
    """feet: near and far foot (x, lift) or None to stand. d: body offset. hand/hand2: near and far hand from
    the body corner's frame. deg: tool angle. behind: tool drawn behind the body. show: tool visible."""

    def __init__(self, feet=None, d=(0, 0), head=(0, 0), hand=None, hand2=None, deg=0, behind=False, show=True, t=0.0, **kw):
        self.feet, self.d, self.head, self.hand, self.hand2 = feet, d, head, hand, hand2
        self.deg, self.behind, self.show, self.t = deg, behind, show, t
        self.kw = kw


class Human:
    def __init__(self, geo, torso, torso_ramps, sleeve, head, leg="steel", boot="leather", glove="skin", tool=None, style="gun",
                 back=None, front=None, robe=None, carry=None, pads=None, knee=None, cell=52):
        self.geo, self.torso, self.torso_ramps, self.sleeve, self.head = geo, torso, torso_ramps, sleeve, head
        self.leg, self.boot, self.glove, self.tool, self.style = leg, boot, glove, tool, style
        self.back, self.front, self.robe, self.carry = back, front, robe, carry
        self.pads, self.knee, self.cell = pads, knee, cell
        self.tips = {}

    # --- limbs ---
    def _leg(self, f, hx, x, lift, dy, dark):
        g = self.geo
        w, foot, top = g["leg"], g["foot"] - lift, g["hip_y"] + dy + 1
        ankle = foot - 2
        cells = {}
        for y in range(top, ankle + 1):
            k = (y - top + 1) / max(1, ankle - top + 1)
            bend = (1.0 + 0.4 * lift) * math.sin(math.pi * k) * (1 if lift else 0.4)
            x0 = round(hx + (x - hx) * k + bend)
            for i in range(w):
                cells[x0 + i, y] = (self.leg, max(1, {2: (2, 4), 3: (2, 3, 4), 4: (1, 2, 3, 4)}[w][i] - dark))
            if self.knee and y == (top + ankle) // 2:
                for i in range(1, w):
                    cells[x0 + i, y] = (self.knee, 4 - dark)
                cells[x0 + w - 1, y + 1] = (self.knee, 2)
        f.paint(cells)
        boot = {}
        toe = 1 if lift < 2 or x > hx else 0
        for i in range(w):
            boot[round(x) + i, foot - 1] = (self.boot, max(1, 2 + min(i, 1) - dark))
        for i in range(w + toe):
            boot[round(x) + i, foot] = (self.boot, max(1, (2 if i == 0 else 4 if i == w + toe - 1 else 3) - dark))
        f.paint(boot)

    def _hand(self, f, p, dark=0):
        w = self.geo["arm"]
        x, y = round(p[0]), round(p[1])
        c = {(x, y): (self.glove, 4 - dark), (x + 1, y): (self.glove, 5 - dark), (x, y + 1): (self.glove, 3 - dark), (x + 1, y + 1): (self.glove, 4 - dark)}
        if w >= 3:
            c.update({(x + 2, y): (self.glove, 4 - dark), (x + 2, y + 1): (self.glove, 3 - dark), (x + 1, y + 2): (self.glove, 2 - dark), (x, y + 2): (self.glove, 2 - dark)})
        f.paint(c)

    def _arm(self, f, sh, hand, dark):
        mx, my = (sh[0] + hand[0]) / 2, (sh[1] + hand[1]) / 2
        L = math.hypot(hand[0] - sh[0], hand[1] - sh[1])
        sag = max(0.0, 5.5 - L) * 0.45
        f.limb([sh, (mx - sag * 0.4, my + sag), hand], self.sleeve, self.geo["arm"], dark)

    # --- a whole frame ---
    def draw(self, p):
        g, f = self.geo, Fig()
        dx, dy = p.d
        if self.back:
            self.back(f, dx, dy, p)
        near_x, far_x = g["stand"]
        feet = p.feet or ((near_x, 0), (far_x, 0))
        far_sh = (g["far"][0] + dx, g["far"][1] + dy)
        near_sh = (g["near"][0] + dx, g["near"][1] + dy)
        tool = self.tool_for(p) if p.show else None
        if tool and p.behind:
            f.paint(tool.at(p.hand, p.deg))
        if p.hand2:
            self._arm(f, far_sh, p.hand2, 1)
            self._hand(f, p.hand2, 1)
        if self.pads:
            self.pads(f, dx, dy, p, 1)
        if self.robe:
            self.robe(f, dx, dy, p, feet)
        else:
            self._leg(f, g["hip"][1] + dx * 0.5, feet[1][0], feet[1][1], dy, 1)
            self._leg(f, g["hip"][0] + dx * 0.5, feet[0][0], feet[0][1], dy, 0)
        f.g(g["body"][0] + dx, g["body"][1] + dy, self.torso, *self.torso_ramps, rim=True)
        nx, ny = g["neck"][0] + dx + p.head[0], g["neck"][1] + dy + p.head[1]
        f.part("head", (nx + 4, ny + 10))
        self.head(f, nx, ny, p)
        f.part(None)
        if self.front and not p.kw.get("front_late"):
            self.front(f, dx, dy, p)
        if tool and not p.behind:
            f.paint(tool.at(p.hand, p.deg))
        if p.hand:
            self._arm(f, near_sh, p.hand, 0)
            self._hand(f, p.hand)
        if self.pads:
            self.pads(f, dx, dy, p, 0)
        if self.front and p.kw.get("front_late"):
            self.front(f, dx, dy, p)
        if self.carry and p.kw.get("item"):
            self.carry(f, p.hand, p)
        return f

    def tool_for(self, p):
        """The tool, or for a chain blade its frame at this moment."""
        if isinstance(self.tool, list):
            return self.tool[int(p.t * 10) % len(self.tool)]
        return self.tool

    def tip_at(self, p):
        t = self.tool_for(p)
        return t.turn(t.tip, p.hand, p.deg) if t else p.hand

    # --- walking ---
    def feet(self, k):
        g = self.geo
        out = []
        for base, ph in ((g["hip"][0], 0.0), (g["hip"][1], 0.5)):
            q = (k + ph) % 1.0
            if q < 0.5:
                out.append((base + g["step"] * (1 - 4 * q) - 0.5, 0))
            else:
                s = (q - 0.5) * 2
                out.append((base + g["step"] * (2 * s - 1) - 0.5, round(2.2 * math.sin(math.pi * s))))
        return tuple(out)

    def walk(self, carry):
        """Eight frames, the body rising a pixel as the legs pass."""
        bob = (0, 0, -1, -1, 0, 0, -1, -1)
        out = []
        for i in range(8):
            p = carry(i / 8.0, bob[i])
            p.feet = self.feet(i / 8.0)
            p.t = i / 8.0
            out.append(self.draw(p))
        return out


def lunge(g, k):
    """Feet of a step into a blow: k 0..1."""
    return ((g["stand"][0] - 1.5 * k, 0), (g["stand"][1] + 2.5 * k, 0))


# --- styles: each returns {anim: [frames]} and the shot tip(s) -----------------------------------
def _o(g, x, y):
    """Hand spots are written for the small body and stretched to the big one."""
    m = g["map"]
    return (x * m[0] + m[1], y * m[2] + m[3])


def swing(h, rest_deg=-50, two=False, wide=0, at=(12, 12)):
    g = h.geo
    P = lambda x, y: _o(g, x, y)
    h2 = (lambda x, y: P(x, y)) if two or h.front is None else (lambda x, y: None)

    def carry(k, bob):
        s = math.sin(2 * math.pi * k)
        hx, hy = at[0] + s * 0.8, at[1] + bob
        return Pose(d=(0, bob), hand=P(hx, hy), hand2=P(hx + 2, hy + 1) if two else None, deg=rest_deg + 6 * s)
    st = lambda **k: h.draw(Pose(**k))
    second = lambda x, y: P(x, y) if two else None
    A = {
        "idle": [st(hand=P(*at), hand2=second(at[0] + 2, at[1] - 1), deg=rest_deg), st(d=(0, 1), hand=P(at[0], at[1] + 1), hand2=second(at[0] + 2, at[1]), deg=rest_deg + 5, t=0.5)],
        "walk": h.walk(carry),
        "wind": [st(d=(-1, 0), hand=P(8, 6), hand2=second(10, 7), deg=-105 - wide, t=0.1),
                 st(d=(-2, 0), feet=((g["stand"][0] - 1, 0), (g["stand"][1], 0)), hand=P(5, 6), hand2=second(7, 8), deg=-150 - wide, behind=True, t=0.2)],
        "hit": [st(d=(1, -1), feet=lunge(g, 0.4), hand=P(10, 5), hand2=second(12, 7), deg=-75, t=0.4),
                st(d=(2, 0), feet=lunge(g, 1.0), hand=P(15, 9), hand2=second(13, 10), deg=-5, t=0.6),
                st(d=(2, 1), feet=lunge(g, 1.0), hand=P(14, 13), hand2=second(12, 12), deg=42 + wide, t=0.8)],
        "rest": [st(d=(2, 1), feet=lunge(g, 0.8), hand=P(13, 14), hand2=second(11, 13), deg=48 + wide, t=0.9),
                 st(d=(1, 0), feet=lunge(g, 0.3), hand=P(13, 13), hand2=second(12, 13), deg=5, t=1.0)],
    }
    return A, P(16, 9), {}


def gun(h, grip=(12, 10), fore=5, kick=2, low=(11, 12), low_deg=18, one=False):
    """Aimed at five angles, with the kick thrown back along the barrel."""
    g = h.geo
    P = lambda x, y: _o(g, x, y)

    def at(aim, back=0.0, up=0.0, d=(0, 0), t=0.0):
        a = math.radians(aim)
        hx, hy = P(9.5 + 2.5 * math.cos(a), grip[1] - 0.5 + 2.8 * math.sin(a))
        hx, hy = hx + d[0] - back * math.cos(a), hy + d[1] - back * math.sin(a)
        b = a - math.radians(up)
        h2 = None if one else (hx + fore * math.cos(b), hy + fore * math.sin(b) + 0.5)
        return Pose(d=d, feet=((g["stand"][0] - 1, 0), (g["stand"][1] + 1, 0)), hand=(hx, hy), hand2=h2, deg=aim - up, t=t,
                    head=(0, 0))

    def carry(k, bob):
        s = math.sin(2 * math.pi * k)
        x, y = P(low[0], low[1] + bob)
        b = math.radians(low_deg + 4 * s)
        return Pose(d=(0, bob), hand=(x, y), hand2=None if one else (x + fore * math.cos(b), y + fore * math.sin(b) + 0.5), deg=low_deg + 4 * s)

    def idle(bob):
        p = carry(0.0, bob)
        p.t = bob * 0.5
        return h.draw(p)
    A = {"idle": [idle(0), idle(1)], "walk": h.walk(carry)}
    tips = []
    for i, aim in enumerate(AIMS):
        hold = at(aim)
        tips.append(h.tip_at(hold))
        A["wind@%d" % i] = [h.draw(at(aim, 0, 0, (1, 0)))]
        A["hit@%d" % i] = [h.draw(at(aim, kick, 14 if kick > 1 else 7, (-1, 0), 0.5)), h.draw(at(aim, kick * 0.5, 8, (-1, 0), 0.7)), h.draw(at(aim, 0.5, 3, (0, 0), 0.9))]
        A["hold@%d" % i] = [h.draw(hold)]
    return A, tips[2], {"tips": tips}


def stream(h, **kw):
    """A gun that never lets go: a shuddering three-frame loop at each angle."""
    A, tip, m = gun(h, kick=1, **kw)
    g = h.geo
    grip, fore = kw.get("grip", (12, 10)), kw.get("fore", 5)
    for i, aim in enumerate(AIMS):
        out = []
        for j, (b, dd) in enumerate((((0.0, (1, 0))), (1.0, (0, 0)), (0.4, (1, 1)))):
            a = math.radians(aim)
            hx, hy = _o(g, 9.5 + 2.5 * math.cos(a), grip[1] - 0.5 + 2.8 * math.sin(a))
            hx, hy = hx + dd[0] - b * math.cos(a), hy + dd[1] - b * math.sin(a)
            out.append(h.draw(Pose(d=dd, feet=lunge(g, 0.7), hand=(hx, hy), hand2=None if kw.get("one") else (hx + fore * math.cos(a), hy + fore * math.sin(a) + 0.5), deg=aim, t=j / 3.0)))
        A["loop@%d" % i] = out
        for n in ("hit@%d", "wind@%d", "hold@%d"):
            A.pop(n % i)
    return A, tip, m


def throw(h, ready=(12, 12)):
    g = h.geo
    P = lambda x, y: _o(g, x, y)

    def carry(k, bob):
        s = math.sin(2 * math.pi * k)
        return Pose(d=(0, bob), hand=P(ready[0] + s, ready[1] + bob), hand2=P(12 - s * 1.5, 13 + bob), item=True)
    st = lambda **k: h.draw(Pose(**k))
    A = {
        "idle": [st(hand=P(*ready), hand2=P(12, 14), item=True), st(d=(0, 1), hand=P(ready[0], ready[1] + 1), hand2=P(12, 15), item=True, t=0.5)],
        "walk": h.walk(carry),
        "wind": [st(d=(-1, 0), hand=P(7, 8), hand2=P(14, 9), item=True, t=0.1),
                 st(d=(-2, 0), feet=((g["stand"][0] - 1, 0), (g["stand"][1] + 1, 1)), hand=P(2, 5), hand2=P(14, 7), item=True, t=0.2)],
        "hit": [st(d=(0, -1), feet=lunge(g, 0.5), hand=P(9, 1), hand2=P(12, 9), item=True, t=0.4),
                st(d=(2, 0), feet=lunge(g, 1.0), hand=P(16, 5), hand2=P(9, 12), t=0.6),
                st(d=(3, 1), feet=lunge(g, 1.0), hand=P(17, 11), hand2=P(7, 12), t=0.8)],
        "rest": [st(d=(2, 1), feet=lunge(g, 0.7), hand=P(14, 14), hand2=P(8, 13), t=0.9), st(hand=P(9, 14), hand2=P(12, 14), t=1.0)],
    }
    A["hold"] = [A["idle"][0]]
    return A, P(16, 4), {}


def cast(h, rest_deg=-90, hand=(13, 11), thrust=(16, 8), thrust_deg=-60, lift=(12, 8)):
    """A staff (or an open hand) drawn back, then thrust at the target."""
    g = h.geo
    P = lambda x, y: _o(g, x, y)

    def carry(k, bob):
        s = math.sin(2 * math.pi * k)
        return Pose(d=(0, bob), hand=P(hand[0], hand[1] + bob), hand2=P(9 - s * 2, 13 + bob), deg=rest_deg + 4 * s)
    st = lambda **k: h.draw(Pose(**k))
    A = {
        "idle": [st(hand=P(*hand), deg=rest_deg), st(d=(0, 1), hand=P(hand[0], hand[1] + 1), deg=rest_deg, t=0.5)],
        "walk": h.walk(carry),
        "wind": [st(d=(-1, 0), hand=P(9, 9), hand2=P(13, 9), deg=rest_deg - 15, t=0.1, glow=1), st(d=(-1, 0), hand=P(8, 8), hand2=P(15, 7), deg=rest_deg - 25, t=0.2, glow=2)],
        "hit": [st(d=(1, 0), feet=lunge(g, 0.6), hand=P(*thrust), hand2=P(13, 11), deg=thrust_deg, t=0.5, glow=3),
                st(d=(2, 0), feet=lunge(g, 1.0), hand=P(thrust[0] + 1, thrust[1]), hand2=P(13, 12), deg=thrust_deg + 12, t=0.7, glow=3),
                st(d=(1, 0), feet=lunge(g, 0.8), hand=P(*thrust), hand2=P(12, 12), deg=thrust_deg, t=0.8, glow=2)],
        "rest": [st(d=(1, 0), feet=lunge(g, 0.4), hand=P(14, 10), deg=(thrust_deg + rest_deg) / 2, t=0.9, glow=1), st(hand=P(*hand), deg=rest_deg, t=1.0)],
        "hold": [st(hand=P(*lift), hand2=P(13, 12), deg=rest_deg + 8, glow=1), st(d=(0, 1), hand=P(lift[0], lift[1] + 1), hand2=P(13, 13), deg=rest_deg + 8, t=0.5, glow=2)],
        "loop": [st(d=(0, b), hand=P(thrust[0] - 1, thrust[1] - 1 + b), hand2=P(12, 12 + b), deg=thrust_deg - 12 + 6 * i, t=i / 4.0, glow=2 + i % 2) for i, b in enumerate((0, 0, 1, 1))],
    }
    tip = h.tip_at(Pose(hand=P(*thrust), deg=thrust_deg)) if h.tool else P(thrust[0] + 2, thrust[1])
    return A, tip, {}


def bow(h, size=5):
    """The bow turned to the target, string drawn to the cheek, then loosed."""
    g = h.geo

    def frame(aim, pull, d=(0, 0), arrow=True, t=0.0, feet=None):
        a = math.radians(aim)
        ca, sa = math.cos(a), math.sin(a)
        p = Pose(d=d, feet=feet or ((g["stand"][0] - 1, 0), (g["stand"][1] + 1, 0)), t=t)
        bx, by = 9.5 + d[0] + 5.5 * ca, 9.0 + d[1] + 5.5 * sa
        sx, sy = bx - (1 + 5.0 * pull) * ca, by - (1 + 5.0 * pull) * sa
        p.hand, p.hand2 = (sx, sy), (bx, by)
        p.kw["bow"] = (bx, by, a, pull, arrow, size)
        return p

    def carry(k, bob):
        s = math.sin(2 * math.pi * k)
        p = Pose(d=(0, bob), hand=(7 - s * 1.5, 13 + bob), hand2=(12 + s, 12 + bob))
        p.kw["bow"] = (13 + s, 12 + bob, math.radians(25), 0.0, False, size)
        return p
    A = {"idle": [], "walk": h.walk(carry)}
    for b in (0, 1):
        p = carry(0.0, b)
        p.t = b * 0.5
        A["idle"].append(h.draw(p))
    tips = []
    for i, aim in enumerate(AIMS):
        a = math.radians(aim)
        tips.append((9.5 + 8 * math.cos(a), 9 + 8 * math.sin(a)))
        A["wind@%d" % i] = [h.draw(frame(aim, 1.0, (-1, 0)))]
        A["hit@%d" % i] = [h.draw(frame(aim, -0.15, (0, 0), False, 0.5)), h.draw(frame(aim, 0.1, (1, 0), False, 0.7)), h.draw(frame(aim, 0.0, (0, 0), False, 0.8))]
        A["rest@%d" % i] = [h.draw(frame(aim, 0.15, (0, 0), True, 0.9)), h.draw(frame(aim, 0.55, (0, 0), True, 1.0))]
        A["hold@%d" % i] = [h.draw(frame(aim, 0.85))]
    return A, tips[2], {"tips": tips}


def register(kind, h, made, **meta):
    A, tip, m = made
    m = dict(m)
    m.update(meta)
    tips = m.pop("tips", None)
    n = h.geo["n"]
    if tips:
        m["aims"] = [[round(x + 0.5 - n / 2, 1), round(y + 0.5 - n / 2, 1)] for x, y in tips]
    PACK.add(kind, n, h.cell, A, tip, **m)
