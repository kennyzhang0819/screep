"""The Thunderer: a walking organ of war. A squat body on two pillars of legs, a battery on each shoulder that stands wider
than its hips, its helm sunk between them, a furnace in its chest whose pipes rise from its back, and a twin cannon for each arm.
Legs and arms turn at their joints, all other parts are drawn once and only moved."""
import math
from forge import bones
from rig import AIMS
from unit_ground_brush import Iron, Place, add, cloth, once

N, GROWN = 58, 1.8  # the canvas, and what the view paces its walk by
GROUND = N - 1
THIGH, SHIN = 10, 9.5
HIP = (24, 35)
ELBOWS = ((29, 30), (24, 31), (18, 29), (16, 25), (18, 21))  # by the aim: it brings its gun out from under the shoulder
FAR_HIP, FAR_ELBOW = (13, -1), (17, -4)  # how far the other leg and arm stand from these
REACH = 33  # from the elbow to the muzzle


def leg(hip, foot, lift, tip, far):
    """`tip`: how far the foot hangs from its ankle while it is lifted."""
    s = Iron()
    ankle = (foot, GROUND - 6 - lift)
    knee = bones(hip, ankle, THIGH, SHIN)
    turn = lambda a, b: math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])) - 90
    T, S, F = Place(hip, turn(hip, knee)), Place(ankle, turn(knee, ankle) * 0.4), Place(ankle, tip)
    s.plate([(-9, 6), (-7, 1), (5, 1), (8, 6)], "mech_dark", 3, F)
    s.plate([(-10, 6), (-9, 3), (-5, 2), (-4, 6)], "mech", 3, F)
    s.plate([(2, 1), (7, 2), (12, 6), (3, 6)], "mech_pale", 2, F)
    s.plate([(-3, 1), (3, 1), (6, 6), (-3, 6)], "mech", 4, F)
    s.dots("gold", 5, F((11, 5)), F((5, 5)))
    s.plate([(-7, -5), (6, -5), (7, 3), (5, 10), (-5, 10), (-8, 3)], "mech_dark", 3, T, fold=((-1, -5), (0, 10)))
    s.plate([(-6, -10), (5, -11), (7, -4), (9, 3), (-9, 3), (-7, -4)], "mech", 3, S, fold=((1, -10), (1, 3)))
    s.seam((-7, -4), (7, -4), X=S)
    s.trim((-9, 2), (9, 2), X=S)
    K = Place((S((0, -9))[0] + 1, S((0, -9))[1]), 0)  # the knee's shield, which never turns
    s.plate([(-4, -4), (0, -7), (5, -5), (7, 0), (3, 6), (-3, 3)], "mech_pale", 3, K, fold=((1, -7), (2, 6)))
    s.dots("gold", 5, K((2, -1))); s.dots("gold", 4, K((2, 0)), K((1, -1)), K((3, -1)))
    s = Iron({q: c for q, c in s.px.items() if q[1] <= GROUND})
    return s.dimmer() if far else s


def arm(at, aim, back, hot, far):
    """The upper arm and the twin cannon that is its forearm."""
    s = Iron()
    a, elbow = math.radians(AIMS[aim]), at(ELBOWS[aim])
    x, y = at((18, 13))
    s.plate([(x - 5, y), (x + 5, y), (elbow[0] + 4, elbow[1] + 2), (elbow[0] - 4, elbow[1] + 2)], "mech_dark", 3)
    X = Place((elbow[0] - back * math.cos(a), elbow[1] - back * math.sin(a)), AIMS[aim])
    s.plate([(-12, -4), (-8, -6), (-8, 6), (-12, 4)], "mech_dark", 3, X)
    for y in (-4.6, 0.8):
        s.plate([(8, y), (31, y), (31, y + 3.6), (8, y + 3.6)], "mech", 3, X)
        s.plate([(28, y - 0.8), (33, y - 0.8), (33, y + 4.4), (28, y + 4.4)], "mech_pale", 2, X)
        s.dots("purple", 5 if hot else 3, X((33, y + 1.4)), X((33, y + 2.4)))
    s.plate([(-9, -6.6), (9, -6.6), (12, -4), (12, 5), (9, 7), (-9, 7)], "mech", 3, X, fold=((-9, 1), (12, 1)))
    s.plate([(15, -6.4), (20, -6.4), (20, 6), (15, 6)], "mech_dark", 3, X)
    s.plate([(21, -6), (23.6, -6), (23.6, 5.4), (21, 5.4)], "mech_pale" if far else "gold", 3, X)
    s.trim((-8, 6), (9, 6), X=X)
    s.light([(-4, -3.4), (5, -3.4), (5, 0), (-4, 0)], "purple", X, low=2)
    return s.dimmer() if far else s


@once
def pipes():
    """The organ on its back: five pipes, each with a lip and fire in its throat."""
    s = Iron()
    for x, y in ((13, -6), (8, -11), (3, -14), (-2, -8), (-7, -1)):
        s.plate([(x, y), (x + 4, y), (x + 4, 24), (x, 24)], "mech_dark", 3)
        s.dots("mech_dark", 4, *[(x + 3, j) for j in range(y + 4, y + 22)])
        s.plate([(x - 0.4, y), (x + 4.4, y), (x + 4.4, y + 2), (x - 0.4, y + 2)], "gold", 3)
        s.dots("purple", 4, (x + 1, y), (x + 2, y), (x + 3, y)); s.dots("purple", 5, (x + 2, y))
        s.dots("mech_dark", 0, (x + 1, y + 7), (x + 2, y + 7)); s.dots("purple", 2, (x + 1, y + 8), (x + 2, y + 8))
    s.plate([(-9, 20), (12, 20), (12, 30), (-4, 30), (-9, 26)], "mech", 2)
    s.trim((-9, 21), (12, 21))
    s.rivets((-6, 24), (-2, 24), (2, 24))
    return s


@once
def battery(far):
    """A shoulder: a gabled casket of rockets, with the army's badge on its flank."""
    s = Iron()
    s.plate([(0, 6), (5, 0), (26, -3), (31, 2), (31, 14), (26, 18), (5, 19), (0, 14)], "mech", 3, fold=((0, 11), (31, 8)))
    s.plate([(5, 0), (24, -3), (29, 1), (1, 6)], "mech_pale", 3)
    for x, y in ((8, -2), (15, -3), (22, -4)):
        s.dots("gold", 4, (x, y), (x - 1, y + 1)); s.dots("gold", 5, (x, y - 1))
    s.trim((1, 6), (29, 2)); s.trim((4, 18), (26, 17))
    s.seam((8, 7), (8, 16)); s.rivets((3, 9), (3, 14), (6, 9), (6, 14))
    # the mouths of the rockets
    s.plate([(22, 3), (31, 2), (31, 14), (27, 17), (22, 17)], "mech_dark", 1)
    for x in (23, 27):
        for y in (4, 8, 12):
            s.letters(x, y, ["de", "cd"], ("mech", "red"), dark=0)
    s.plate([(11, 7), (19, 6), (19, 12), (15, 16), (11, 12)], "red", 3)
    s.letters(13, 8, [" j ", "iji", " h "], dark=0)
    return s.dimmer() if far else s


@once
def seals():
    """Strips of vows that hang from the near shoulder."""
    s = Iron()
    for x, l in ((0, 6), (3, 4)):
        s.dots("red", 3, (x, 0), (x + 1, 0)); s.dots("bone", 4, *[(x, y) for y in range(1, l)]); s.dots("bone", 3, *[(x + 1, y) for y in range(1, l + 1)])
    return s


@once
def torso():
    s = Iron()
    s.plate([(12, 10), (40, 8), (47, 16), (45, 29), (36, 36), (17, 36), (10, 28)], "mech", 3, fold=((26, 8), (28, 36)))
    s.plate([(16, 33), (38, 33), (36, 40), (18, 40)], "mech_dark", 3)
    # the furnace
    s.plate([(33, 12), (45, 12), (47, 17), (45, 28), (40, 31), (33, 28)], "gold", 3)
    s.plate([(34, 14), (45, 14), (45.6, 18), (44, 27), (40, 29.4), (34, 27)], "mech_dark", 1)
    for x in (34.6, 38.4, 42.2):
        s.light([(x, 17), (x + 1.4, 14), (x + 2.8, 17), (x + 2.8, 26), (x, 26)], "purple")
    s.trim((16, 33), (38, 33))
    return s


@once
def helm():
    """Its head from the side: a neck of rings out of the collar, a dome with a gold comb, a visor open to the front, a jaw that juts."""
    s = Iron()
    s.plate([(0, 11), (13, 10), (16, 17), (-2, 17)], "mech_dark", 3)
    for y in (12, 14):
        s.dots("mech", 4, *[(x, y) for x in range(1, 13)])
    s.plate([(-3, 15), (15, 14), (17, 17), (-3, 18)], "mech", 3)
    s.plate([(0, 4), (3, -1), (9, -2), (13, 1), (14, 4), (14, 8), (10, 12), (3, 12), (0, 9)], "mech_pale", 3, fold=((0, 5), (13, 5)))
    s.plate([(8, 7), (17, 7), (17, 9), (14, 13), (8, 13)], "mech", 3)
    for x in (11, 13, 15):
        s.dots("mech_dark", 0, (x, 9), (x, 10))
    s.plate([(7, 3), (15, 3), (15, 6), (7, 6)], "mech_dark", 0)
    s.dots("purple", 3, (10, 4), (11, 4)); s.dots("purple", 4, (12, 4), (12, 5), (13, 5)); s.dots("purple", 5, (13, 4), (14, 4), (14, 5))
    s.plate([(2, 5), (5, 5), (5, 9), (2, 9)], "mech_dark", 3); s.dots("gold", 5, (3, 6)); s.dots("gold", 4, (4, 7))
    for x, y in ((2, -1), (3, -2), (4, -3), (5, -3), (6, -3), (7, -3), (8, -3), (9, -3), (10, -2), (11, -1)):
        s.dots("gold", 4 if x % 3 else 5, (x, y)); s.dots("gold", 3, (x, y + 1))
    return s


def frame(feet, d=(0, 0), hips=(0, 0), aim=2, back=(0, 0), hot=(0, 0), late=0, swing=0, t=0.0):
    """`feet`: near and far, (x, lift, tip); `hips`: how far each swings with its foot. `back` and `hot`: how far each cannon has kicked, and whether it glows. `late`: how much lower the
    shoulders hang than the hull, `swing`: how far the near arm is ahead."""
    s = Iron()
    x, y = d
    at = lambda p, q=(0, 0): (p[0] + q[0] + x, p[1] + q[1] + y)
    s.stamp(arm(lambda p: at(p, (FAR_ELBOW[0] - swing, FAR_ELBOW[1] + late)), aim, back[1], hot[1], True).dimmer())
    s.stamp(battery(True), at((13, -9 + late)))
    s.stamp(leg(at(HIP, (FAR_HIP[0] + hips[1], FAR_HIP[1])), *feet[1], True))
    s.stamp(pipes(), at((0, 0)))
    s.stamp(torso(), (x, y))
    s.stamp(helm(), at((34, -4)))
    s.stamp(cloth(9, 13, t), at((29, 37)))
    s.stamp(leg(at(HIP, (hips[0], 0)), *feet[0], False))
    s.stamp(arm(lambda p: at(p, (swing, late)), aim, back[0], hot[0], False))
    s.stamp(battery(False), at((0, -3 + late)))
    s.stamp(seals().rows(lambda q: math.sin(math.tau * t - q * 0.3) * q / 5), at((5, 15 + late)))
    return s


STAND = ((21, 0, 0), (41, 0, 0))
STEP = 10


def stride(q):
    """A foot at `q` of its stride: down for a little more than half of it, then lifted, swung and set down on its heel."""
    q %= 1.0
    if q < 0.55:
        return (round(STEP * (1 - 2 * q / 0.55)), 0, 0)
    k = (q - 0.55) / 0.45
    return (round(-STEP * math.cos(math.pi * k)), round(5 * math.sin(math.pi * k)), 14 if k < 0.35 else 0 if k < 0.7 else -8)


def walk(n=12):
    """It falls from one leg to the other: the hull sinks as a foot lands, the shoulders and arms a moment later."""
    out = []
    for i in range(n):
        k = i / n
        near, far = stride(k), stride(k + 0.5)
        sink = lambda late: round(1 + 1.2 * math.cos(2 * math.tau * (k - 0.06 - late)))
        out.append(frame(((22 + near[0], *near[1:]), (38 + far[0], *far[1:])), (0, sink(0)), (round(near[0] / 5), round(far[0] / 5)), late=sink(0.1) - sink(0),
                         swing=round(-1.6 * math.cos(math.tau * k)), t=2 * k))
    return out


def idle(n=8):
    """The bellows: the hull sinks and rises, the shoulders a moment later."""
    down = lambda i: 1 if 3 <= i % n <= 6 else 0
    return [frame(STAND, (0, down(i)), late=down(i - 1) - down(i), t=i / n) for i in range(n)]


def build():
    A, tips = {"idle": idle(), "walk": walk()}, []
    for i, aim in enumerate(AIMS):
        a, (x, y) = math.radians(aim), ELBOWS[i]
        tips.append((x + REACH * math.cos(a), y + REACH * math.sin(a)))
        A["hold@%d" % i] = [frame(STAND, aim=i)]
        # the cannons kick one after the other, and the whole of it rocks back on its heels
        A["hit@%d" % i] = [frame(STAND, (-2, 0), aim=i, back=(7, 0), hot=(1, 0), t=0.2), frame(STAND, (-2, 1), aim=i, back=(4, 6), hot=(0, 1), late=1, t=0.4),
                           frame(STAND, (-1, 0), aim=i, back=(1, 3), t=0.6)]
    add("thunderer", GROWN, N, A, tips[2], aims=[[round(x + 0.5 - N / 2, 1), round(y + 0.5 - N / 2, 1)] for x, y in tips])
