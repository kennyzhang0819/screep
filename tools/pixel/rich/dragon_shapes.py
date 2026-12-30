"""The black shapes the dragons of the inferno were chosen from, at true size. See dragons_sheet.py."""
import math
from beast_titan_brush import fill, smooth
from kit import spline


def form(pts, w):
    """A limb along a curve; `w` its half widths."""
    ln, out = spline(pts, 14), set()
    for i, (x, y) in enumerate(ln):
        u = i / (len(ln) - 1) * (len(w) - 1)
        k = min(int(u), len(w) - 2)
        r = w[k] + (w[k + 1] - w[k]) * (u - k)
        out |= {(X, Y) for X in range(math.floor(x - r), math.ceil(x + r) + 1) for Y in range(math.floor(y - r), math.ceil(y + r) + 1)
                if math.hypot(X - x, Y - y) <= max(r, .55)}
    return out


def poly(*pts):
    return fill(list(pts))


def blob(*pts):
    return fill(smooth(list(pts), 5))


def scallop(a, b, hub, k=.22, n=8):
    """The free edge of a membrane between two finger tips, drawn in toward the wrist."""
    m = ((a[0] + b[0]) / 2 + (hub[0] - (a[0] + b[0]) / 2) * k * 2, (a[1] + b[1]) / 2 + (hub[1] - (a[1] + b[1]) / 2) * k * 2)
    return [((1 - t) ** 2 * a[0] + 2 * t * (1 - t) * m[0] + t * t * b[0], (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * m[1] + t * t * b[1]) for t in (i / n for i in range(1, n))]


def leg(hip, knee, hock, toe, w, claws=6):
    out = form([hip, knee], (w[0], w[1])) | form([knee, hock], (w[1], w[2])) | form([hock, toe], (w[2], w[2] * 1.05))
    x, y = toe
    for i, d in enumerate((-2, 1, 4)):
        out |= form([(x + d - 1, y), (x + d + 4, y), (x + d + claws + 2, y + 3)], (w[2] * .8, 2, .4))
    return out


def head(x, y, k=1.0, deg=0, horns=(((-3, -7), (-14, -15), (-26, -16), (-33, -10)), ((-5, -2), (-14, -4), (-21, -2))), w=(3.6, 2.4)):
    """A long wedge of a skull whose joint is at (x, y): horns, brow, a dip, the nose with its small horn, a deep jaw."""
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    X = lambda p: (x + (p[0] * c - p[1] * s) * k, y + (p[0] * s + p[1] * c) * k)
    out = poly(*[X(p) for p in ((-7, 5), (-7, -5), (-1, -10), (7, -10), (11, -6), (19, -5), (22, -9), (25, -5), (29, -1), (28, 4), (22, 5), (24, 8), (12, 11), (4, 11), (0, 14), (-1, 8))])
    for h, r in zip(horns, w):
        out |= form([X(p) for p in h], (r * k, r * k * .85, r * k * .55, .3))
    return out


def wing(shoulder, elbow, wrist, tips, rear, w=(6, 4, 3), k=.22):
    """Arm, a spur at the wrist, fingers, and between them a membrane that ends at `rear` on the flank."""
    edge = [tips[0]]
    for a, b in zip(tips, tips[1:] + [rear]):
        edge += scallop(a, b, wrist, k) + [b]
    out = poly(shoulder, elbow, wrist, *edge) | form([shoulder, elbow], w[:2]) | form([elbow, wrist], w[1:])
    for t in tips:
        out |= form([wrist, ((wrist[0] + t[0]) / 2 + (t[1] - wrist[1]) * .06, (wrist[1] + t[1]) / 2 - (t[0] - wrist[0]) * .06), t], (2, 1.4, .4))
    return out | form([wrist, (wrist[0] + 5, wrist[1] - 6), (wrist[0] + 11, wrist[1] - 6)], (2.6, 1.6, .4))


RAM = ((-2, -7), (-12, -17), (-24, -14), (-26, -2), (-17, 3)), ((-5, 0), (-12, 3), (-18, 9))
BULL = ((-2, -6), (-10, -15), (-6, -26), (6, -31)), ((-5, -1), (-13, -3), (-20, -9))


def boss_a():  # the bull: all shoulders, head low, wings shut over the back
    b = blob((22, 62), (32, 48), (50, 44), (72, 28), (94, 28), (106, 44), (102, 62), (86, 74), (60, 74), (36, 76))
    b |= form([(32, 60), (16, 66), (4, 80), (-10, 86), (-24, 80), (-30, 68)], (13, 9, 7, 5, 3, 1))
    b |= form([(94, 44), (108, 48), (118, 56)], (16, 12, 9)) | head(121, 58, 1.2, 16, BULL, (4.2, 2.6))
    b |= leg((40, 62), (54, 76), (42, 88), (46, 96), (15, 8, 5)) | leg((90, 56), (86, 78), (92, 88), (92, 96), (15, 9, 6.5))
    b |= leg((62, 66), (72, 78), (64, 87), (68, 93), (9, 6, 4)) | leg((102, 56), (110, 74), (112, 86), (113, 93), (10, 7, 5.5))
    return b | wing((84, 44), (60, 34), (78, 4), [(44, 10), (20, 22), (2, 44)], (36, 66))


def boss_b():  # sits, neck in an S, wings folded high
    b = blob((26, 74), (38, 58), (58, 44), (76, 38), (88, 50), (82, 70), (64, 84), (36, 90))
    b |= form([(34, 82), (14, 92), (-6, 92), (-20, 84), (-20, 70)], (11, 9, 6, 4, 1))
    b |= form([(76, 50), (90, 38), (84, 22), (92, 8)], (15, 10, 7, 6)) | head(94, 6, 1.05, 10)
    b |= leg((40, 74), (64, 80), (46, 91), (54, 96), (15, 9, 5)) | leg((78, 56), (74, 74), (84, 86), (84, 96), (11, 7, 4.5)) | leg((84, 56), (92, 72), (98, 84), (100, 93), (8, 6, 4))
    return b | wing((70, 46), (50, 38), (62, -6), [(34, 0), (10, 20), (-4, 48)], (28, 72))


def boss_c():  # low and long
    b = blob((22, 70), (40, 58), (66, 56), (92, 54), (104, 64), (98, 78), (64, 82), (30, 82))
    b |= form([(30, 70), (12, 72), (-6, 84), (-24, 84), (-36, 70)], (12, 9, 6, 4, 1))
    b |= form([(94, 64), (110, 58), (120, 62)], (13, 9, 7)) | head(122, 63, 1.1, 6)
    b |= leg((38, 70), (52, 80), (38, 90), (43, 96), (13, 8, 5)) | leg((92, 66), (82, 80), (94, 89), (96, 96), (11, 7, 5)) | leg((104, 66), (112, 78), (118, 88), (120, 93), (8, 6, 4))
    return b | wing((84, 60), (60, 52), (76, 28), [(42, 30), (16, 40), (-6, 56)], (28, 72))


def boss_d():  # walks on the knuckles of its wings
    b = blob((34, 62), (46, 48), (66, 32), (88, 26), (102, 38), (100, 58), (80, 68), (56, 72), (38, 76))
    b |= form([(42, 64), (22, 66), (6, 78), (-10, 82), (-24, 72)], (12, 9, 6, 4, 1))
    b |= form([(92, 42), (108, 42), (118, 52)], (15, 11, 9)) | head(121, 54, 1.2, 18, RAM, (5, 2.6))
    b |= leg((48, 64), (64, 76), (50, 88), (55, 96), (13, 8, 5))
    b |= form([(88, 44), (70, 58)], (14, 8)) | form([(70, 58), (84, 76), (94, 90)], (8, 7, 6)) | leg((92, 84), (92, 88), (92, 92), (94, 96), (6, 6, 5))
    edge = [(26, -10)] + scallop((26, -10), (6, 14), (90, 90), .1) + [(6, 14)] + scallop((6, 14), (4, 42), (90, 90), .12) + [(4, 42)] + scallop((4, 42), (36, 70), (90, 90), .1) + [(36, 70)]
    b |= poly((94, 90), (70, 54), *edge) | form([(92, 88), (64, 40), (26, -10)], (5, 3.4, .4))
    return b | form([(102, 48), (112, 66), (114, 88)], (10, 7, 5)) | leg((114, 82), (114, 86), (114, 90), (115, 94), (5, 5, 4))


def boss_e():  # half reared, one claw up, wings high behind
    b = blob((24, 74), (38, 54), (58, 34), (80, 24), (96, 34), (92, 54), (70, 74), (40, 88))
    b |= form([(34, 76), (14, 86), (-6, 92), (-22, 86), (-28, 72)], (12, 9, 6, 4, 1))
    b |= form([(86, 38), (100, 28), (98, 12), (108, 4)], (14, 9, 7, 6)) | head(110, 4, 1.1, 16)
    b |= leg((40, 72), (64, 78), (46, 91), (54, 96), (16, 9, 5)) | leg((62, 72), (82, 82), (70, 90), (76, 94), (10, 7, 4))
    b |= leg((86, 46), (96, 64), (112, 58), (116, 60), (11, 6, 4)) | leg((80, 54), (84, 72), (98, 76), (101, 79), (9, 6, 4))
    return b | wing((76, 38), (54, 32), (54, -16), [(24, -24), (-2, -8), (-18, 20)], (24, 66))


def boss_f():  # stands four square, wings half up, the neck an arch
    b = blob((26, 60), (40, 48), (66, 44), (86, 36), (100, 46), (98, 62), (78, 72), (52, 70), (32, 74))
    b |= form([(34, 60), (18, 58), (2, 70), (-14, 74), (-28, 62)], (11, 8, 6, 4, 1))
    b |= form([(90, 50), (106, 36), (108, 20), (120, 18)], (14, 10, 8, 7)) | head(122, 20, 1.1, 26)
    b |= leg((40, 60), (56, 76), (42, 89), (48, 96), (13, 8, 5)) | leg((92, 56), (86, 76), (94, 88), (95, 96), (12, 7, 5))
    b |= leg((60, 62), (72, 78), (64, 88), (68, 93), (9, 6, 4)) | leg((100, 56), (108, 72), (112, 86), (114, 93), (9, 6, 4))
    b |= wing((86, 46), (92, 20), (80, -14), [(62, -28), (40, -22)], (64, 40), (4, 3, 2.4))
    return b | wing((80, 46), (60, 34), (62, -4), [(34, -18), (6, -6), (-10, 22)], (32, 60))


BOSSES = [boss_a, boss_b, boss_c, boss_d, boss_e, boss_f]


SMALL_HEAD = ["##...##......", ".##...##.....", ".###..###....", "..########...", "..##########.", ".############", ".############", "..##########.", "...#######..."]


def small_head(x, y):
    return {(x + i, y + j) for j, r in enumerate(SMALL_HEAD) for i, c in enumerate(r) if c == "#"}


def whelp_a():  # hangs from a wing on its way up, tail and legs trailing
    b = form([(16, 14), (12, 19), (9, 24)], (3, 4, 3)) | small_head(15, 6) | form([(9, 24), (5, 28), (1, 27), (-1, 23)], (2.4, 1.6, 1, .5))
    b |= form([(11, 25), (14, 28), (17, 28)], (1.8, 1, .5)) | form([(15, 19), (18, 22), (20, 22)], (1.4, .9, .5))
    return b | wing((12, 16), (9, 11), (12, 1), [(3, -2), (-4, 4), (-6, 13)], (7, 21), (1.6, 1.2, 1), .25)


def whelp_b():  # darts along, everything swept back
    b = form([(17, 15), (11, 17), (4, 18)], (3.4, 4, 2.6)) | small_head(16, 8) | form([(4, 18), (-3, 18), (-9, 15), (-12, 10)], (2.4, 1.7, 1.1, .4))
    b |= form([(6, 20), (2, 23), (-2, 23)], (2, 1.1, .5)) | form([(13, 20), (10, 23), (7, 23)], (1.6, 1, .5))
    return b | wing((13, 14), (9, 9), (12, 1), [(1, -3), (-7, 1), (-9, 8)], (4, 16), (1.6, 1.2, 1), .25)


def whelp_c():  # the wing at the bottom of its beat
    b = form([(16, 11), (10, 13), (4, 13)], (3.4, 4, 2.6)) | small_head(15, 3) | form([(4, 13), (-3, 11), (-8, 6), (-8, 1)], (2.4, 1.7, 1.1, .4))
    return b | wing((12, 11), (8, 16), (13, 25), [(5, 30), (-3, 28), (-7, 21)], (3, 14), (1.6, 1.2, 1), .25)


def whelp_d():  # sits up in the air like a cock, chest out
    b = form([(15, 13), (14, 19), (9, 24)], (3, 4.6, 3)) | small_head(12, 4) | form([(9, 24), (2, 25), (-3, 20), (-1, 15)], (2.4, 1.6, 1, .5))
    b |= form([(12, 25), (15, 28), (18, 29)], (1.8, 1, .5)) | form([(17, 19), (20, 21), (22, 20)], (1.4, .9, .5))
    return b | wing((11, 17), (6, 13), (6, 3), [(-3, 2), (-9, 9), (-9, 17)], (6, 23), (1.6, 1.2, 1), .25)


WHELPS = [whelp_a, whelp_b, whelp_c, whelp_d]
