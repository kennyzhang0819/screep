"""The Everoak, who gets bigger as a fight goes on, and the Drowsebell. Both at their final size out of cut plates
(unit_ground_brush.py). The Everoak is drawn again at every size it reaches (`everoak`, `everoak_2` to `_4`): the same parts, longer
and thicker, never a stretched picture. No faces: the one has the rings of its age for a light, the other its clapper."""
import math
from core import PACK
from beast_titan_brush import Place
from plants import AMBER, BARK, FERN, HUSK, MOSS, NIGHT, OAK, ROSE, RUNE, WINE
from icons import icon
from unit_ground_brush import Iron, add

N = 26  # the canvas of the smallest
SIZES = (1.0, 1.2, 1.42, 1.66)


class Tree:
    def __init__(self, k):
        self.k, self.n = k, 2 * round(N * k / 2)
        self.parts = {}

    def at(self, x, y, deg=0.0, up=None):
        """A joint: (x, y) in the drawing of the smallest."""
        return Place((x * self.k, y * self.k), deg, up)

    def once(self, name, draw):
        """A part is drawn once for every turn of it."""
        if name not in self.parts:
            s = Iron()
            draw(s)
            self.parts[name] = s
        return self.parts[name]

    def K(self, *pts):
        return [(x * self.k, y * self.k) for x, y in pts]

    def crown(self, sway):
        """One round head of oak leaves on three limbs, the sprays at the back dark, those in front light."""
        def draw(s):
            X, k = self.at(12.6, 6.6, sway), self.k
            for pts, w in ((((-1, 1), (-3, -3), (-6, -6)), 3.4), (((2, 1), (4, -3), (7, -5)), 3.2), (((0.4, 1), (0, -4), (0.6, -8)), 3.6)):
                s.spine(X, self.K(*pts), w * k, 1.6 * k, BARK, 2, 3)
            for x, y, step in ((-9, -5, 1), (9.4, -4.6, 1), (-5.6, -9.6, 1), (5.6, -9.4, 1), (0, -11.6, 2), (-7, -6.2, 2), (7, -6.4, 2), (-3.2, -8.8, 3), (3.4, -8.8, 3), (0, -6.6, 3)):
                out = math.degrees(math.atan2(y + 5, x))
                for i, d in enumerate((-105, 105, -62, 62, -24, 24)):
                    s.tuft(X, (x * k, y * k), out + d, (4.4 + (i * 5 + round(x)) % 3 * 0.7) * k, 3.4 * k, FERN, min(4, step + (1 if math.sin(math.radians(out + d)) < -0.2 else 0)), 0.12 if i % 2 else -0.12, 3)
            for x, y in ((-7.4, -3.4), (5, -4), (8.6, -7), (-2, -11), (-0.4, -4)):  # acorns
                a, b = (round(v) for v in X((x * k, y * k)))
                s.dots(WINE, 2, (a, b), (a + 1, b)); s.dots(AMBER, 5, (a, b + 1)); s.dots(AMBER, 4, (a + 1, b + 1))
                if k > 1.3:
                    s.dots(AMBER, 3, (a, b + 2), (a + 1, b + 2))
        return self.once(("crown", sway), draw)

    def trunk(self):
        def draw(s):
            K, X = self.K, Place()
            s.plate(K((6.4, 19), (7, 10), (10, 5.4), (16, 5.4), (19.4, 10), (19.4, 19), (13, 22)), OAK, 2)
            s.plate(K((6.4, 19), (7, 10), (10, 5.4), (13.4, 6), (12.4, 13), (13.4, 21.4)), OAK, 4, fold=(K((10, 5.4), (8.4, 20))))
            s.plate(K((13.4, 6), (17, 6), (19.4, 11), (18, 15), (14, 12)), OAK, 3, fold=(K((14, 6), (18.6, 14))))
            s.plate(K((13, 13), (16, 13), (19.4, 16), (18.4, 20), (13.4, 21.4)), BARK, 3, fold=(K((13, 13), (17, 20))))
            for a, b in (((8.4, 10), (8, 16)), ((10.6, 9), (10.4, 14)), ((16.4, 8), (17.4, 11))):
                s.crack(X, *K(a, b))
            for x in range(round(6.6 * self.k), round(13 * self.k)):  # moss hangs from the shoulder
                for y in range(round((2.0 + (x * 7 % 5) * 0.5) * self.k)):
                    s.dots(MOSS, 4 if y == 0 else 3 if y < 2 * self.k else 2, (x, round(6.4 * self.k - (x / self.k - 6.6) * 0.18 * self.k) + y))
            # the rings of its age, where a limb was lost
            cx, cy, r = 10.4 * self.k, 13.6 * self.k, 2.9 * self.k
            for y in range(int(cy - r - 1), int(cy + r + 2)):
                for x in range(int(cx - r - 1), int(cx + r + 2)):
                    d = math.hypot((x - cx), (y - cy) * 0.96)
                    if d <= r + 0.2:
                        s.dots(HUSK if d > r - 1 else AMBER, 2 if d > r - 1 else 5 if d < 1 or int(d) % 2 else 3, (x, y))
        return self.once("trunk", draw)

    def leg(self, x, lift, far):
        def draw(s):
            k = self.k
            hip, foot = (x * 0.55 + 13 * 0.45, 17.6), (x, 25.2 - lift)
            s.spine(Place(), self.K(hip, ((hip[0] + foot[0]) / 2 + (1.4 if x > 13 else -1.4), 21 - lift * 0.4), foot), 5.0 * k, 4.6 * k, OAK if far else BARK, 1 if far else 2, 2 if far else 3)
            for d, l in ((-2.6, 2.6), (0.4, 1.6), (3.4, 2.8)):
                s.spine(Place(), self.K((x + d * 0.3, 24 - lift), (x + d, 25.4 - lift)), 2.4 * k, 1.0 * k, OAK if far else BARK, 2 if far else 3, 4)
        return self.once(("leg", x, lift, far), draw)

    def arm(self, deg, bend):
        """The near arm holds a root with one great acorn on it, as another would a mace."""
        def draw(s):
            k, K = self.k, self.K
            X = self.at(14.6, 10.2, deg)
            Y = Place((3.0 * k, 6.6 * k), bend, X)
            s.spine(Y, K((-5, 3.4), (0, 0), (5, -3), (8, -4.4)), 1.8 * k, 2.2 * k, HUSK, 2, 3)
            s.plate(K((6, -9), (11, -10.4), (14.6, -8), (15.6, -4), (13.6, -0.6), (9, 0)), AMBER, 3, X=Y, fold=(K((7, -7), (15.6, -4))))
            s.plate(K((8, -8.8), (11, -9.4), (13.4, -7.4), (11, -6.6)), AMBER, 5, X=Y)
            s.spine(Y, K((14.4, -4.6), (17, -4.8)), 1.8 * k, 0.8, AMBER, 4, 5)
            s.plate(K((5.2, -9.8), (7.6, -11.4), (10, -10.6), (10.6, -5), (9.6, 0.4), (7.2, 1), (4.6, -0.6), (3.6, -5)), HUSK, 3, X=Y, fold=(K((4, -5), (10.4, -5))))
            for x, y in ((5, -7), (7, -9), (7, -5), (5, -3), (7.4, -1.4), (9, -7.4), (9, -3)):
                s.by([tuple(round(v) for v in Y((x * k + i, y * k + i))) for i in (0, 1)], -2)
            s.spine(X, K((0, -1), (-0.6, 4), (3, 6.6)), 5.0 * k, 3.4 * k, BARK, 3, 3)
            s.plate(K((-3.6, -1.6), (0, -3.8), (3.6, -1.6), (2.6, 2.6), (-2.6, 2.8)), OAK, 4, X=X, fold=(K((0, -3.8), (0, 2.8))))
            for d in (-1.4, 0.4, 2.0):  # fingers over it
                s.spine(Y, K((d, -1.6), (d + 0.6, 1.4)), 1.6 * k, 1.0 * k, BARK, 3, 4)
        return self.once(("arm", deg, bend), draw)

    def back_arm(self, deg):
        def draw(s):
            k, X = self.k, self.at(18, 10.5, deg)
            s.spine(X, self.K((0, 0), (3, 3), (3.4, 8)), 4.2 * k, 3.0 * k, OAK, 1, 2)
            for d in (-2.4, 0, 2.4):
                s.spine(X, self.K((3.4, 7.4), (3.8 + d, 11)), 1.9 * k, 0.8, OAK, 2, 4)
        return self.once(("back", deg), draw)

    def frame(self, feet=((8.5, 0), (18, 0)), dy=0.0, dx=0.0, sway=0, arm=(0, 0), back=0):
        s = Iron()
        d = (round(dx * self.k), round(dy * self.k))
        s.stamp(self.leg(feet[1][0], feet[1][1], True))
        s.stamp(self.back_arm(back), d)
        s.stamp(self.leg(feet[0][0], feet[0][1], False))
        s.stamp(self.trunk(), d)
        s.stamp(self.crown(sway), d)
        s.stamp(self.arm(*arm), d)
        return s


def grow_up(kind, k):
    t = Tree(k)
    walk = []
    for i in range(6):
        a = i / 6 * math.tau
        step = lambda ph: (13 + 4.8 * math.cos(a + ph) + (-0.4 if ph else 0.4), max(0.0, 2.6 * math.sin(a + ph)))
        near, far = (tuple(round(v, 1) for v in step(p)) for p in (0, math.pi))
        walk.append(t.frame((near, far), -0.8 if i % 3 == 1 else 0, 0, (0, 3, 3, 0, -3, -3)[i], ((10, 4, -6, -10, -4, 6)[i], 0), (-8, 0, 8, 8, 0, -8)[i]))
    add(kind, k, t.n, {
        "idle": [t.frame(sway=(0, 2, 0, -2)[i], arm=((0, 2, 0, -2)[i], 0)) for i in range(4)],
        "walk": walk,
        "wind": [t.frame(dx=-0.8, sway=-3, arm=(-60, -30), back=10), t.frame(dx=-1.6, sway=-5, arm=(-120, -40), back=16)],
        "hit": [t.frame(((8, 0), (19.5, 0)), 0.6, 2.4, 6, (-10, 40), -14), t.frame(((8, 0), (19.5, 0)), 1.2, 3.0, 7, (10, 50), -16), t.frame(((8, 0), (19, 0)), 0.6, 1.6, 4, (4, 26), -8)],
        "rest": [t.frame(dy=0.4, dx=0.6, sway=1, arm=(4, 10))],
    }, (22 * k, 16 * k))


# --- Drowsebell ---

B = 20


def bell(deg, hot, up=None):
    """The flower: a deep hanging bell, violet with a rose lip, and its clapper."""
    s = Iron()
    X = Place((0, 0), deg, up)
    s.stroke(X, ((0, 8), (0, 12)), HUSK, 3); s.stroke(X, ((1, 8), (1, 12)), HUSK, 2)
    s.plate([(-1.6, 12), (0.4, 10.8), (2.6, 12), (2.6, 14.4), (0.6, 15.6), (-1.6, 14.4)], AMBER, 4 + (hot > 1), X=X)
    s.dots(AMBER, 5, X((0, 13)), X((1, 13)))
    s.plate([(-5.6, 10), (0, 8.6), (6, 10), (4.4, 6), (-4, 6)], NIGHT, 1, X=X)
    s.plate([(-3, 0), (3.2, 0), (4.8, 4), (5.4, 8), (7.6, 11), (3.4, 10.6), (0.4, 12), (-2.8, 10.6), (-7, 11), (-5, 8), (-4.4, 4)], NIGHT, 3, X=X, fold=((1.6, 0), (2.4, 12)))
    s.plate([(-3, 0), (-0.6, 0), (-1.8, 5), (-2.8, 10.4), (-7, 11), (-5, 8), (-4.4, 4)], NIGHT, 4, X=X)
    s.stroke(X, ((-2.4, 1), (-3.4, 4), (-3.8, 7)), NIGHT, 5)
    s.stroke(X, ((2, 2), (2.8, 6), (3, 9)), NIGHT, 1)
    s.stroke(X, ((-6.6, 11), (-2.8, 10.6), (0.4, 12), (3.4, 10.6), (7.2, 11)), ROSE, 4)
    s.stroke(X, ((-5.6, 9.6), (-2.6, 9.4), (0.4, 10.8)), ROSE, 3)
    if hot:
        for x in (-3.4, 0.2, 3.6):
            s.dots(RUNE, 3 + hot // 2, *(X((x * (0.8 + y / 30), y)) for y in (3, 5, 7)))
    s.plate([(-4.4, 2.6), (-2.6, -1.6), (0, -3), (2.8, -1.6), (4.8, 2.6), (2, 0.8), (0.2, 3.4), (-1.8, 0.8)], FERN, 4, X=X, fold=((0, -3), (0.2, 3)))
    return s


def stalk(dx):
    s = Iron()
    s.spine(Place(), ((5, 16), (3, 9), (2.6, 1), (6 + dx * 0.5, -5.4), (11 + dx, -5.8), (12.6 + dx, -3)), 3.4, 1.8, FERN, 2, 4)
    s.tuft(Place(), (3, 10), 200, 7.4, 4.4, FERN, 3, 0.2)
    s.tuft(Place(), (3, 4), 172, 6.4, 3.8, FERN, 4, 0.2)
    s.tuft(Place(), (4, -3), -140, 6.4, 3.6, FERN, 4, 0.2)
    return s


def feet(a, b):
    s = Iron()
    for (x, lift), dark in ((b, 1), (a, 0)):
        s.spine(Place(), ((6, 14), (x, 16.4 - lift), (x + 0.6, 19 - lift)), 2.6, 2.2, BARK, 3 - dark, 4 - dark)
        s.dots(BARK, 4 - dark, (x + 2, 19 - lift))
    s.plate([(1.4, 15), (3, 11.4), (7.6, 11), (10, 14.4), (8, 17.2), (3.4, 17.2)], HUSK, 3, fold=((5, 11), (6, 17)))
    s.tuft(Place(), (3, 15), 160, 5, 3, MOSS, 3); s.tuft(Place(), (8.6, 15), 24, 4.6, 3, MOSS, 3)
    return s


def drowse(swing=0, hot=0, sway=0, legs=((3.4, 0), (9, 0)), dy=0):
    s = Iron()
    s.stamp(feet(*legs), (0, 0))
    s.stamp(stalk(sway), (0, dy))
    s.stamp(bell(swing, hot), (13 + sway, -1 + dy))
    return s


def i_lull(f):  # the bell, and somebody asleep
    f.paint({(x + 6, y + 1): c for (x, y), c in bell(0, 1).px.items() if x + 6 < 12 and y + 1 > 0})
    f.g(10, 0, ["cccc", "  d ", " d  ", "eeee"], "white", "white")
    f.g(12, 6, ["ccc", " d ", "eee"], "white", "white")


def build():
    icon("icon_lull", i_lull)
    for i, k in enumerate(SIZES):
        grow_up("everoak" + ("" if i == 0 else "_%d" % (i + 1)), k)
    legs = lambda i: tuple((round(6.2 + 3.4 * math.cos(math.tau * i / 6 + p), 1), max(0, round(2 * math.sin(math.tau * i / 6 + p)))) for p in (0, math.pi))
    add("drowsebell", 1.0, B, {
        "idle": [drowse((0, 6, 0, -6)[i], 0, 0) for i in range(4)],
        "walk": [drowse((10, 4, -6, -10, -4, 6)[i], 0, 0, legs(i), -(i % 3 == 1)) for i in range(6)],
        "wind": [drowse(18, 1, -1), drowse(32, 2, -2)],
        "hit": [drowse(-34, 2, 1), drowse(26, 2, 0), drowse(-16, 1, 0)],
        "rest": [drowse(8, 1)],
    }, (13, 13))


if __name__ == "__main__":
    build()
