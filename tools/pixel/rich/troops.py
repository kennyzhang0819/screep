"""Small soldiers drawn straight at their final size, for the commanders' armies: every one of an army wears the same
helmet, coat and belts, and is told apart by what he carries. See docs/missions/commanders.md."""
import math
import core
from core import Fig, Tool, INK
from rig import Human, Pose, swing, gun, stream, cast, register

# rig.SMALL at 0.87, so nothing has to be shrunk after.
TROOP = dict(map=(0.87, 0.2, 0.87, -0.3), n=18, foot=16, body=(5, 7), neck=(3, 0), hip=(7, 8), hip_y=11, near=(6, 8), far=(9, 8), leg=2, step=2.8, stand=(5, 8), arm=2)


def patches(*qs):
    """A head from patches: (dx, dy, rows, ramps...) or a function(f, x, y, p)."""
    def fn(f, x, y, p):
        for q in qs:
            if callable(q):
                q(f, x, y, p)
            else:
                f.g(x + q[0], y + q[1], q[2], *q[3:], rim=True)
    return fn


def lit(p, ph=0.0):
    return 5 if math.sin(2 * math.pi * (p.t + ph)) > -0.2 else 4


def coat(cloth, trim, boot="iron", long=4, lining=None):
    """Coat tails to the shin, split in front, swinging with the stride; boots under them."""
    def fn(f, dx, dy, p, feet):
        g = TROOP
        s = (feet[0][0] - feet[1][0]) / 5.0
        for (x0, up), dark in ((feet[1], 1), (feet[0], 0)):
            x = round(x0)
            f.paint({(x, g["foot"] - 2 - up): (boot, 3 - dark), (x + 1, g["foot"] - 2 - up): (boot, 4 - dark),
                     (x, g["foot"] - 1 - up): (boot, 2 - dark + (dark and 1)), (x + 1, g["foot"] - 1 - up): (boot, 3 - dark),
                     (x, g["foot"] - up): (boot, 3 - dark), (x + 1, g["foot"] - up): (boot, 4 - dark), (x + 2, g["foot"] - up): (boot, 5 - dark)})
        top = g["hip_y"] + 1 + dy
        for j in range(long):
            k = j / max(1.0, long - 1.0)
            a, b = round(5 + dx - k * (1.2 + max(0.0, -s) + 0.6 * abs(s))), round(10 + dx + k * (0.6 + max(0.0, s) * 0.8))
            cells = {}
            for x in range(a, b + 1):
                u = (x - a) / max(1, b - a)
                step = 1 if u < 0.15 else 2 if u < 0.45 else 3 if u < 0.8 else 4
                if j > 0 and round(u * (b - a)) == round((b - a) * 0.62):
                    step = 1  # the split
                cells[x, top + j] = (trim, 3) if trim and j == long - 1 and u > 0.2 else (cloth, step)
            f.paint(cells, False)
    return fn


def trooper(torso, ramps, head, sleeve, tool=None, back=None, front=None, robe=None, leg="iron", boot="iron", glove="iron", cell=52, **k):
    return Human(TROOP, torso, ramps, sleeve, head, leg=leg, boot=boot, glove=glove, tool=tool, back=back, front=front, robe=robe, cell=cell, **k)
