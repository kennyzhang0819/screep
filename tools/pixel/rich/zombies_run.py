"""The zombies that only a run against zombies has (docs/zombie-run.md): the lurker, who comes unseen, and a bloater as small as a light unit is. The others wear the sheets of the old
horde. It is of their family: rotten flesh, growths, torn cloth, and one sickly light, here two slits under a hood and an edge on its blades."""
import math
import core
from core import Fig, PACK
from beasts import mass, tube, line
from zombies_big import Bloater
from zombies_new import SKIN, GROW, SOUL, TAU, wave, limb, cloth, cyst

core.RAMPS.update({"zr_dusk": ["#0d0a16", "#1c1730", "#30284d", "#4a3f70", "#6a5d96", "#978bbf"]})
DUSK = "zr_dusk"


class Lurker:
    n = 22

    def draw(self, d=(0, 0), t=0.0, feet=((5.0, 0), (12.0, 0)), near=(18.0, 14.0, 20), far=(19.0, 11.0, 0), low=0.0, trail=0.0, dim=False):
        """`near` and `far` are the hands and the angle of their blades, `low` how far it crouches."""
        f = Fig()
        G = self.n - 1
        hx, hy = 8.5 + d[0], 14.0 + d[1] + low
        sx, sy = 10.5 + d[0], 8.6 + d[1] + low
        self.arm(f, (sx + 1, sy + 1.0), far, 1, t)
        for i, (x, up) in enumerate(feet):
            limb(f, (hx + (0.8 if i else -0.8), hy), (x, G - 1 - up), 4.2, 4.4, -1, (1.8, 1.3, 1.0), dark=i)
            f.dot(SKIN, 3 - i, (round(x), round(G - 1 - up)), (round(x + 1), round(G - 1 - up)), (round(x + 2), round(G - 1 - up)))
        # a cloak from the hunch down to rags, blown back
        cloth(f, [(sy - 3, sx - 3.4, sx + 2.0), (sy, sx - 5.4, sx + 3.4), (sy + 4, sx - 7.0 - trail * 0.5, sx + 2.2), (hy + 2.5, sx - 9.0 - trail, sx + 0.6)], DUSK, t, folds=2.4, torn=4.0, seed=7, lo=1, hi=4)
        cyst(f, sx - 5.2, sy + 0.2, 2.0)
        cyst(f, sx - 6.2, sy + 3.4, 1.4)
        # the hood, its peak bent forward, and nothing in it but the eyes
        mass(f, [(sx + 1.2, sy - 3.6, 4.4, 4.0), (sx + 3.6, sy - 2.8, 3.0, 3.4), (sx - 1.6, sy - 1.8, 3.2, 3.0)], DUSK)
        for y in range(-1, 3):
            for x in range(0, 3):
                f.dot(DUSK, 0, (round(sx + 3.4 + x), round(sy - 3.4 + y)))
        lit = 3 if dim else 5
        f.dot(SOUL, lit, (round(sx + 3.6), round(sy - 2.6)), (round(sx + 5.6), round(sy - 2.6)))
        f.dot(SOUL, lit - 2, (round(sx + 4.6), round(sy - 2.6)))
        self.arm(f, (sx - 0.4, sy + 2.0), near, 0, t)
        return f

    def arm(self, f, a, to, dark, t):
        """A bare arm that ends in one long blade of bone."""
        b = (to[0], to[1])
        limb(f, a, b, 4.4, 5.0, -1, (1.5, 1.2, 1.0), dark=dark)
        tube(f, [a, (a[0] + (b[0] - a[0]) * 0.4, a[1] + (b[1] - a[1]) * 0.4)], (1.8, 1.5), DUSK, None, dark)
        r = math.radians(to[2])
        long = 7.5
        px = line(b, (b[0] + long * math.cos(r), b[1] + long * math.sin(r)))
        for i, q in enumerate(px):
            f.dot("bone", max(1, (4 if i < len(px) - 2 else 5) - dark), q)
            if i < len(px) - 2:
                f.dot(SOUL, 3 - dark, (q[0], q[1] + 1))

    def anims(self):
        def step(k):
            def foot(p):
                a = TAU * p
                return (8.0 + 4.6 * math.cos(a), max(0.0, -math.sin(a)) * 2.4)
            return self.draw(d=(1, -1 if int(k * 8) % 4 in (2, 3) else 0), feet=(foot(k), foot(k + 0.5)), t=k, low=0.6, trail=2.0 + wave(k), near=(15.0 + 1.6 * wave(k), 15.0, 60 + 12 * wave(k)), far=(17.0 - 1.6 * wave(k), 13.0, 50 - 12 * wave(k)))
        return {
            "idle": [self.draw(t=i / 6.0, low=0.5 * wave(i / 6.0), near=(17.5, 14.5 + 0.6 * wave(i / 6.0), 40), far=(18.5, 12.0 + 0.6 * wave(i / 6.0, 0.3), 25), dim=i == 3) for i in range(6)],
            "walk": [step(i / 8.0) for i in range(8)],
            "wind": [self.draw(d=(-1, 0), low=1.0, t=0.1, near=(11.0, 6.0, -120), far=(16.0, 12.0, 20)), self.draw(d=(-2, 0), low=1.6, t=0.2, near=(8.0, 4.0, -150), far=(15.0, 9.0, -40))],
            "hit": [self.draw(d=(2, 0), feet=((4, 0), (14, 0)), t=0.4, trail=2.0, near=(21.0, 9.0, -20), far=(17.0, 14.0, 60)),
                    self.draw(d=(3, 1), feet=((4, 0), (15, 0)), t=0.6, trail=3.0, near=(21.0, 14.5, 35), far=(20.0, 10.0, 0)),
                    self.draw(d=(2, 1), feet=((4, 0), (14, 0)), t=0.8, trail=1.0, near=(18.0, 17.0, 60), far=(20.0, 13.0, 20))],
            "rest": [self.draw(d=(1, 0), low=0.8, t=0.9, near=(17, 16, 55)), self.draw(t=1.0)],
        }


def build(only=None):
    PACK.add("zombie_lurker", Lurker.n, 72, Lurker().anims(), (28, 10))
    b = Bloater()
    PACK.add("zombie_bloater", b.n, b.cell, b.anims(), b.tip)
