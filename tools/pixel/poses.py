"""Draws the attack pose of every squad sprite into art/pixel/<kind>_atk.png (the blow, shot or heal) and,
for units with a wind-up worth showing, <kind>_atk1.png (sword raised, arm cocked back), plus the contact
sheet art/pixel/_poses.png (idle, wind-up, attack side by side on white and dark).

Run after roster.py: python -I tools/pixel/poses.py
It reuses roster.py's palette, helpers and body functions; see docs/pixel-art.md.
"""
import importlib.util, os
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("roster", os.path.join(HERE, "roster.py"))
R = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(R)

Pen, paint, recolor, grid, mirror, flip, col = R.Pen, R.paint, R.recolor, R.grid, R.mirror, R.flip, R.col
OUT = R.OUT

ATK = {}   # kind -> Image: the blow / shot / heal
WIND = {}  # kind -> Image: the wind-up before it


class patched:
    """Temporarily swaps roster globals (helpers like sword or bow, grids like WOLF) so the roster's own
    body and path functions draw the attack pose with every path's gear still in place."""

    def __init__(self, **kw):
        self.kw = kw

    def __enter__(self):
        self.old = {k: getattr(R, k) for k in self.kw}
        for k, v in self.kw.items():
            setattr(R, k, v)

    def __exit__(self, *a):
        for k, v in self.old.items():
            setattr(R, k, v)


def put(kind, atk, wind=None):
    ATK[kind] = atk.done() if isinstance(atk, Pen) else atk
    if wind is not None:
        WIND[kind] = wind.done() if isinstance(wind, Pen) else wind


# ============================================================================================
# HUMANS
# ============================================================================================

# --- guard and paths: sword raised straight up (wind-up), thrust level forward (blow) -----------
def sword_up(pen):
    pen.l([(13, 0), (13, 4)], 'w'); pen.l([(14, 1), (14, 4)], 'l')
    pen.p('Y', (12, 5), (13, 5), (14, 5)); pen.p('N', (13, 6)); pen.p('s', (13, 7))


def sword_thrust(pen):  # drawn over the shield: the blade is the point of the pose
    pen.p('N', (11, 7)); pen.p('Y', (12, 6), (12, 7), (12, 8))
    pen.l([(13, 7), (15, 7)], 'w'); pen.l([(13, 8), (14, 8)], 'l')


def sword_none(pen):
    pass


def guard_poses(fn):
    with patched(sword=sword_up):
        w = fn(0)
    with patched(sword=sword_none):
        a = fn(1)
    sword_thrust(a)
    return a, w


for k in ("guard", "bulwark"):
    put(k, *guard_poses(getattr(R, k)))


def berserker_atk(f):  # the axe chopped down in front
    pen = R.guard_body(f, tab='R', tabD='N', cross='Y', sleeve='s', hand='s')
    pen.p('S', (4, 8), (4, 9), (4, 10))
    pen.p('l', (4, 1), (10, 1)); pen.p('w', (3, 0), (11, 0))
    pen.p('s', (11, 8), (12, 8))
    pen.l([(10, 6), (15, 11)], 'N')
    pen.g(12, 9, [" ll", "llll", "lllw", "llww", " lww"])
    return pen


put("berserker", berserker_atk(1), R.berserker(0))


# --- archer and paths: bow pushed out, string drawn back to the cheek -----------------------------
def bow_drawn(pen, top=3, bot=13, wood='n', woodD='N'):
    mid = (top + bot) // 2
    for y in range(top, bot + 1):
        x = 14 if y in (top, bot) else 15
        pen.p(wood if y < mid else woodD, (x, y))
    pen.l([(14, top + 1), (10, mid)], 'l'); pen.l([(10, mid), (14, bot - 1)], 'l')
    pen.p('s', (13, 8)); pen.p('s', (10, mid))
    pen.l([(10, 7), (15, 7)], 'q'); pen.p('w', (9, 7))


_archer_body = R.archer_body


def archer_arm(f, **kw):
    pen = _archer_body(f, **kw)
    pen.p(kw.get('topD', 'E'), (12, 8))
    return pen


with patched(bow=bow_drawn, archer_body=archer_arm):
    for k in ("archer", "skirmisher"):
        put(k, getattr(R, k)(0))
    put("marksman", R.marksman(0))


# --- flamer and paths: braced, nozzle up and forward, a jet of flame ------------------------------
def flamer_braced(f, suit='o', suitD='O', mask='G', lens='c', gun='G', gunD='X', belt='y', leg='G', legD='X'):
    pen = R.flamer_body(f, suit, suitD, mask, lens, gun, gunD, belt, leg, legD)
    pen.clr(9, 10, 13, 11)
    pen.r(9, 10, 9, 11, suitD)
    pen.r(9, 9, 13, 9, gun); pen.p(gunD, (13, 9), (10, 10))
    return pen


def flamer_atk(f):
    pen = flamer_braced(f)
    pen.g(14, 7, ["r", "oy", "ff", "oy", "r"])
    return pen


def incinerator_atk(f):
    pen = flamer_braced(f, suit='R', suitD='h', mask='X', lens='r', gun='X', gunD='h', belt='o')
    pen.r(2, 6, 4, 11, 'G'); pen.r(2, 6, 2, 11, 'g')
    pen.p('r', (2, 7), (3, 7), (4, 7), (2, 10), (3, 10), (4, 10))
    pen.g(14, 6, ["r", "oy", "fwr", "ww", "fwr", "oy", "r"])
    return pen


def frostcaller_atk(f):
    pen = flamer_braced(f, suit='C', suitD='B', mask='l', lens='u', gun='l', gunD='G', belt='u', leg='l', legD='G')
    pen.p('u', (6, 0), (9, 0), (3, 2)); pen.p('w', (6, 0))
    pen.g(14, 7, ["u", "wu", "ww", "cu", "u"])
    return pen


put("flamer", flamer_atk(1))
put("incinerator", incinerator_atk(1))
put("frostcaller", frostcaller_atk(1))


# --- medic and paths: the kit raised high, glowing ------------------------------------------------
def kit_up(pen, box='r', cross='w'):
    pen.clr(8, 9, 11, 9)
    pen.p(pen_sleeve(pen), (8, 8), (9, 7), (10, 6))
    pen.r(10, 2, 13, 4, box)
    pen.r(10, 4, 13, 4, 'R' if box == 'r' else 'Y')
    pen.p(cross, (11, 3), (12, 3)); pen.p('h', (11, 1), (12, 1)); pen.p('s', (10, 5))
    pen.p('e', (15, 2), (14, 0)); pen.p('z', (15, 5))


def pen_sleeve(pen):
    c = pen.im.getpixel((8, 8))
    for k, v in R.P.items():
        if v and R.col(k) == c:
            return k
    return 'l'


with patched(medkit=kit_up):
    put("medic", R.medic(0))
    put("angel", R.angel(0))


def combat_medic_atk(f):  # rifle shouldered at eye level, muzzle flash
    pen = R.medic_body(f, coat='e', coatD='E', cap=False)
    pen.g(4, 1, ["  EEEE", " EEEEEE", "EEEEEEEE", " EE", " EE"])
    pen.p('w', (6, 2)); pen.p('r', (7, 2))
    pen.clr(8, 9, 11, 9)
    pen.p('E', (8, 8), (9, 7))
    pen.r(8, 6, 14, 6, 'X'); pen.p('x', (11, 6), (12, 6)); pen.r(7, 7, 8, 7, 'N'); pen.p('s', (10, 7))
    pen.p('f', (15, 6)); pen.p('y', (15, 5), (15, 7))
    return pen


put("combat_medic", combat_medic_atk(0))


# --- chemist and paths: flask, ladle or staff raised to throw or cast ------------------------------
def raised_arm(pen, sleeve, hand='s'):
    pen.clr(8, 9, 11, 9)
    pen.p(sleeve, (8, 8), (9, 7), (10, 6))
    pen.p(hand, (11, 5))


def chemist_atk(f):
    pen = R.chemist_body(f)
    raised_arm(pen, 'l')
    pen.p('l', (12, 1)); pen.r(11, 2, 13, 4, 'e'); pen.p('z', (11, 2)); pen.p('E', (13, 4), (12, 4))
    pen.p('z', (14, 1), (15, 3))
    return pen


def brewer_atk(f):
    pen = R.chemist_body(f, tie='r')
    pen.g(5, 0, ["wwwww", "wwwwwl", "wwwwwl", "llllll"])
    pen.r(11, 10, 14, 13, 'G'); pen.r(11, 10, 14, 10, 'y'); pen.p('g', (11, 11))
    raised_arm(pen, 'l')
    pen.l([(11, 5), (14, 2)], 'n'); pen.p('y', (14, 1), (15, 1), (15, 2)); pen.p('f', (15, 0))
    return pen


def herbalist_atk(f):
    pen = R.chemist_body(f, coat='e', coatD='E', hair='l', tie='y')
    pen.p('l', (8, 3), (9, 3))
    pen.g(7, 5, [" lll", "llll", "lll"])
    pen.p('w', (10, 5))
    pen.l([(10, 14), (14, 3)], 'N'); pen.p('s', (12, 8))
    pen.g(13, 0, [" u", "uwz", "zu"]); pen.p('w', (12, 0), (15, 4))
    return pen


put("chemist", chemist_atk(0))
put("brewer", brewer_atk(0))
put("herbalist", herbalist_atk(0))


# --- welder and paths: torch thrust with a bright arc, hammer down, flaming punch -------------------
def torch_on(pen, flame=True):
    pen.r(11, 8, 13, 8, 'G'); pen.p('X', (11, 9))
    pen.p('w', (14, 8)); pen.p('c', (15, 8), (15, 7), (14, 9)); pen.p('f', (14, 7)); pen.p('y', (15, 10), (13, 6))


with patched(torch=torch_on):
    put("welder", R.welder(0))


def forgemaster_atk(f, up):
    pen = R.welder_body(f, mask=False)
    pen.g(4, 0, ["  GGGG", " Gghhhh", "GGggggG", " NN", " NO"])
    pen.g(7, 5, [" ooO", "ooooO", "oOOO", " OO"])
    pen.p('s', (10, 4)); pen.p('h', (9, 4))
    if up:  # hammer swung up overhead
        raised_arm(pen, 'B')
        pen.l([(11, 5), (12, 3)], 'N')
        pen.g(11, 0, ["gGGX", "gGGX", " XX"])
    else:   # hammer brought down in front
        pen.l([(10, 9), (13, 11)], 'N')
        pen.g(12, 10, ["GGG", "gGGX", "gGGX", " XX"])
        pen.p('f', (15, 9)); pen.p('y', (11, 13), (15, 12))
    return pen


put("forgemaster", forgemaster_atk(1, False), forgemaster_atk(0, True))


def strongarm_atk(f):
    pen = R.welder_body(f, shirt='g', shirtD='G', apron='X', apronD='h', leg='G', legD='X')
    pen.r(5, 7, 8, 8, 'l'); pen.p('G', (8, 8))
    pen.p('X', (9, 9), (10, 9), (11, 9))
    pen.g(12, 6, ["  r", " oyo", "Gfwy", "Gwwf", " yo", " r"])
    return pen


put("strongarm", strongarm_atk(1))


# --- mechanic and paths: wrench hammering, tablet flaring, coil gun arcing --------------------------
def mechanic_atk(f, up):
    pen = R.mechanic_body(f)
    if up:
        raised_arm(pen, 'B')
        pen.l([(11, 5), (12, 2)], 'G'); pen.g(11, 0, ["g.g", "ggg"]); pen.p('l', (11, 0))
    else:
        pen.l([(11, 9), (14, 11)], 'G'); pen.g(13, 11, ["ggg", "g.g"]); pen.p('l', (13, 11))
        pen.p('f', (15, 13)); pen.p('y', (12, 13))
    return pen


put("mechanic", mechanic_atk(1, False), mechanic_atk(0, True))


def technician_atk(f):
    pen = R.mechanic_body(f, suit='p', suitD='P', hard=False)
    pen.g(4, 1, ["  pppp", " ppXXpP", "PppXpp", " PpX", " PPP", " PP"])
    pen.p('X', (8, 5)); pen.p('c', (9, 6))
    raised_arm(pen, 'P')
    pen.r(11, 4, 13, 8, 'X'); pen.r(12, 5, 13, 7, 'w'); pen.p('c', (12, 7))
    pen.p('c', (15, 4), (15, 7), (14, 2))
    return pen


def lineman_atk(f):
    pen = R.mechanic_body(f, suit='e', suitD='E', hat='o', hatD='O')
    pen.r(8, 8, 14, 9, 'X'); pen.r(8, 8, 14, 8, 'x')
    pen.p('c', (10, 8), (12, 8)); pen.p('w', (14, 8)); pen.p('c', (15, 7), (15, 9))
    pen.p('y', (6, 8), (6, 10))
    return pen


put("technician", technician_atk(0))
put("lineman", lineman_atk(0))


# --- astronaut and paths: raygun raised to eye level, prism flaring, big raygun charged -------------
def astronaut_atk(f):
    pen = R.astronaut_body(f, gun=False)
    pen.clr(8, 9, 11, 9)
    pen.p('l', (8, 8), (9, 8), (10, 7)); pen.p('l', (11, 7))
    pen.r(11, 6, 13, 6, 'X'); pen.p('X', (12, 7)); pen.p('w', (14, 6)); pen.p('c', (15, 6), (14, 5), (14, 7))
    return pen


def lightsmith_atk(f):
    pen = R.astronaut_body(f, visor='f', visorD='y', patch='m', patch2='v', gun=False)
    pen.p('v', (5, 11), (6, 11), (7, 11), (8, 11), (9, 11))
    raised_arm(pen, 'l', 'l')
    pen.g(12, 1, [" v", "vwv", "vwwv", " vm"])
    pen.p('w', (15, 0), (11, 0), (15, 5))
    return pen


def saucer_atk(f):
    pen = R.astronaut_body(f, gun=False)
    pen.r(2, 6, 4, 11, 'G'); pen.r(2, 6, 2, 11, 'g')
    pen.p('o', (2, 12), (3, 12)); pen.p('y', (2, 13)); pen.p('f', (3, 13))
    pen.r(11, 8, 14, 9, 'X'); pen.r(11, 8, 14, 8, 'x'); pen.p('G', (11, 10))
    pen.p('w', (15, 8)); pen.p('c', (15, 7), (15, 9))
    return pen


put("astronaut", astronaut_atk(0))
put("lightsmith", lightsmith_atk(0))
put("saucer", saucer_atk(0))


# --- bombardier and paths: bomb hoisted over the shoulder to throw, spyglass down and pointing -------
def bombardier_atk(f):
    pen = R.bombardier_body(f)
    raised_arm(pen, 'N')
    pen.e(10, 1, 13, 4, 'h'); pen.p('x', (11, 2))
    pen.p('Y', (13, 0)); pen.p('f', (14, 0)); pen.p('o', (15, 1))
    return pen


def cadet_atk(f):
    pen = R.bombardier_body(f, coat='b', coatD='B', scarf='y', scarfD='Y')
    pen.g(4, 1, ["  BBBB", " BbbbbB", " BBByBBhh", " BB", " B"])
    raised_arm(pen, 'B')
    pen.r(11, 0, 12, 4, 'g'); pen.r(12, 0, 12, 4, 'G'); pen.r(11, 0, 12, 0, 'r')
    return pen


def spotter_atk(f):
    pen = R.bombardier_body(f, coat='X', coatD='h', scarf='r', scarfD='R')
    pen.g(3, 0, ["   hhhh", "   hhhhh", " hrrrrrrh", "  hh", "  h"])
    pen.clr(8, 9, 11, 9)
    pen.p('h', (8, 8), (9, 7), (10, 7), (11, 6)); pen.p('s', (12, 6))
    pen.p('r', (13, 5)); pen.p('f', (14, 5)); pen.p('o', (14, 4), (15, 5))
    pen.r(11, 10, 13, 10, 'y'); pen.p('Y', (13, 10))
    return pen


put("bombardier", bombardier_atk(0))
put("cadet", cadet_atk(0))
put("spotter", spotter_atk(0))


# --- sage: staff thrust up and forward, the orb blazing -------------------------------------------
def sage_atk(f):
    pen = R.sage(f)
    pen.clr(11, 0, 13, 14); pen.clr(12, 9, 12, 9)
    pen.p('P', (8, 8), (9, 7)); pen.p('s', (10, 6))
    pen.l([(9, 13), (13, 3)], 'N')
    pen.g(12, 0, ["ccc", "cwc", "ccc"])
    pen.p('w', (15, 1), (11, 0), (15, 4))
    return pen


put("sage", sage_atk(0))


# --- sapper (24 px) and paths: bomb drawn back over the head, then flung forward -----------------
def sapper_throw(f, back, helm='e', helmD='E', suit='e', suitD='E', belt='n'):
    pen = R.sapper(f, helm, helmD, suit, suitD, belt)
    pen.clr(12, 13, 16, 14)
    if back:  # elbow up beside the head, hand behind the helmet
        pen.r(10, 11, 11, 12, suitD); pen.r(7, 8, 9, 10, suitD); pen.r(4, 6, 6, 7, 's')
    else:     # arm flung up and forward
        pen.r(12, 11, 14, 12, suitD); pen.r(15, 9, 17, 10, suitD); pen.r(18, 8, 19, 9, 's')
    return pen


def sapper_atk(back):
    pen = sapper_throw(1 if not back else 0, back)
    if back:
        pen.e(0, 2, 5, 7, 'h'); pen.p('x', (1, 3), (2, 3)); pen.p('Y', (2, 1)); pen.p('f', (1, 0)); pen.p('o', (3, 0))
    else:
        pen.e(18, 3, 23, 8, 'h'); pen.p('x', (19, 4), (20, 4)); pen.p('Y', (21, 2)); pen.p('f', (22, 1)); pen.p('o', (23, 0))
    return pen


def grenadier_atk(back):
    pen = sapper_throw(1 if not back else 0, back, helm='g', helmD='G', suit='b', suitD='B', belt='n')
    for x in (9, 11, 13):
        pen.p('E', (x, 16))
    if back:
        pen.e(0, 2, 4, 6, 'E'); pen.p('e', (1, 3)); pen.p('l', (2, 1), (3, 1))
    else:
        pen.e(19, 3, 23, 7, 'E'); pen.p('e', (20, 4)); pen.p('l', (22, 2), (23, 2))
    return pen


def demolisher_atk(back):
    pen = sapper_throw(1 if not back else 0, back, helm='r', helmD='R', suit='o', suitD='O', belt='h')
    pen.r(2, 10, 5, 17, 'r'); pen.r(2, 10, 5, 10, 'R')
    pen.p('R', (3, 11), (3, 13), (3, 15), (3, 17)); pen.r(2, 14, 5, 14, 'h')
    pen.g(9, 13, ["y.y.y"])
    if back:
        pen.r(0, 1, 4, 5, 'r'); pen.p('R', (1, 1), (1, 3), (1, 5), (3, 2), (3, 4)); pen.r(0, 3, 4, 3, 'h'); pen.p('f', (0, 0))
    else:
        pen.r(19, 3, 23, 7, 'r'); pen.p('R', (20, 3), (20, 5), (20, 7), (22, 4), (22, 6)); pen.r(19, 5, 23, 5, 'h')
        pen.p('Y', (23, 2)); pen.p('f', (23, 1))
    return pen


put("sapper", sapper_atk(False), sapper_atk(True))
put("grenadier", grenadier_atk(False), grenadier_atk(True))
put("demolisher", demolisher_atk(False), demolisher_atk(True))


# --- warden (24 px): greatsword raised overhead, then swept level over the shield ------------------
def warden_atk(f, up):
    pen = Pen(24)
    pen.poly([(7, 8), (11, 8), (8, 20), (2, 21)], 'R')
    pen.l([(5, 12), (3, 20)], 'r')
    paint(pen, 0, 17, R.LEGS24[f], {'L': 'g', 'D': 'G', 'F': 'G', 'K': 'X'})
    pen.r(8, 8, 15, 16, 'g'); pen.r(8, 8, 9, 16, 'l'); pen.r(14, 9, 15, 16, 'G')
    pen.r(10, 10, 12, 13, 'y'); pen.r(11, 11, 11, 12, 'Y')
    pen.r(8, 16, 15, 16, 'Y')
    pen.r(9, 1, 15, 7, 'g'); pen.r(9, 2, 10, 7, 'l'); pen.r(15, 2, 15, 7, 'G')
    pen.r(16, 3, 16, 6, 'g'); pen.clear((9, 1), (15, 1))
    pen.r(12, 4, 16, 4, 'h'); pen.p('c', (15, 4))
    pen.p('G', (13, 6), (14, 6))
    pen.r(10, 0, 13, 0, 'r'); pen.r(8, 1, 9, 1, 'r'); pen.p('R', (8, 2))
    if up:  # blade straight up in front of the helm
        pen.r(18, 0, 18, 6, 'w'); pen.r(19, 0, 19, 6, 'l'); pen.clear((19, 0))
        pen.r(16, 7, 21, 7, 'Y'); pen.r(18, 8, 19, 9, 'N')
        pen.r(16, 11, 20, 23, 'b'); pen.r(16, 11, 16, 23, 'u'); pen.r(20, 11, 20, 23, 'B')
        pen.r(18, 14, 18, 19, 'y'); pen.r(17, 15, 19, 15, 'y')
    else:   # blade level and forward, shield tucked low
        pen.r(16, 13, 20, 23, 'b'); pen.r(16, 13, 16, 23, 'u'); pen.r(20, 13, 20, 23, 'B')
        pen.r(18, 16, 18, 21, 'y'); pen.r(17, 17, 19, 17, 'y')
        pen.r(14, 9, 15, 10, 'N'); pen.r(16, 8, 16, 11, 'Y')
        pen.r(17, 9, 23, 9, 'w'); pen.r(17, 10, 22, 10, 'l'); pen.clear((23, 10))
    return pen


put("warden", warden_atk(1, False), warden_atk(0, True))


# --- zombie: both arms thrown up, claws out, mouth open ------------------------------------------
def zombie_atk(f):
    pen = R.base(f, 'p', 'P', 'x', leg='z', legD='Z', boot='Z', bootD='H', skin='z', skinD='Z', eye='r', reach=False)
    pen.g(4, 1, ["  HHH", " HHHzH", "HHzz", " Hz"])
    pen.p('k', (10, 6), (11, 6)); pen.p('R', (10, 7))
    pen.p('P', (5, 10), (8, 11)); pen.clr(5, 11, 5, 11)
    pen.r(8, 7, 9, 7, 'P'); pen.p('P', (10, 6)); pen.p('z', (11, 5), (12, 4)); pen.p('k', (13, 3))
    pen.r(8, 9, 10, 9, 'p'); pen.p('p', (11, 8)); pen.p('Z', (12, 7), (13, 6)); pen.p('k', (14, 5))
    return pen


put("basic", zombie_atk(1))



# ============================================================================================
# BEASTS
# ============================================================================================

# --- wolf and paths: lunging, jaws open, front legs reaching, back legs pushing off ---------------
WOLF_ATK = [
"................",
"................",
"..........k..k..",
".........kxkkxk.",
".........klxlxk.",
"........kxlxklxk",
"..kkkkkkkxllllxk",
".kxxxxxxxxllkwwk",
"kxxxxxlxxxxlkRRk",
"kXxxxlxxxlllwk..",
".kXxXXXXxxllk...",
"..kXxkkkkkXxk...",
".kXk.......kXk..",
"kXk.........kXk.",
"kk...........kk.",
]

with patched(WOLF=WOLF_ATK):
    put("wolf", grid(WOLF_ATK))
    put("hound", R.hound())


def fox_atk():
    pen = grid(WOLF_ATK)
    pen.p('b', (12, 6), (13, 6), (11, 5))
    pen.g(3, 8, ["bbbbb"])
    pen.p('n', (8, 7), (8, 8), (8, 9))
    return pen


put("fox", fox_atk())


# --- quillback and paths: every spine flared up and out ------------------------------------------
def flare(rows, tip='T'):
    pen = grid(rows)
    for x0, pts in ((4, ((3, 2), (2, 1))), (6, ((6, 2), (5, 1), (5, 0))), (8, ((8, 2), (8, 1), (8, 0))),
                    (10, ((11, 2), (12, 1))), (2, ((1, 4), (0, 3)))):
        pen.p(tip, *pts)
    pen.p(tip, (13, 4))
    return pen


def quill_atk():
    return flare(R.QUILL)


put("quillback", quill_atk())


def spinehunter_atk():
    pen = flare(R.QUILL, 'w')
    for x in (3, 6, 9):
        pen.p('w', (x - 1, 1), (x, 2), (x, 3))
    pen.p('g', (12, 7), (13, 7)); pen.p('r', (12, 8))
    return pen


def wildquill_atk():
    pen = flare(recolor(R.QUILL, {'n': 'x', 'N': 'X', 'T': 'l'}), 'l')
    pen.g(11, 8, ["XhX"])
    pen.g(0, 7, ["l", "X", "l"])
    return pen


put("spinehunter", spinehunter_atk())
put("wildquill", wildquill_atk())


# --- snapper and paths: head thrust out, beak open ------------------------------------------------
SNAP_ATK = [
"................",
"................",
"................",
".............zz.",
".....eeeeee.zzhz",
"....eEeeeEeezz..",
"...eeeEeeeEeezzz",
"..eEeeeEeeeEez..",
"..eeeEeeeEeee...",
"..EEEEEEEEEEE...",
"..qqqqqqqqqqq...",
"...zz......zz...",
]

put("snapper", grid(SNAP_ATK))
with patched(SNAP=SNAP_ATK):
    put("stinkback", R.stinkback())


def igniter_atk():
    pen = grid(recolor(SNAP_ATK, {'e': 'o', 'E': 'O', 'q': 'y'}))
    for x in (5, 7, 9):
        pen.p('r', (x, 3))
    pen.p('y', (14, 5)); pen.p('f', (15, 5)); pen.p('r', (15, 4))
    return pen


put("igniter", igniter_atk())


# --- toad and paths: mouth thrown wide, tongue out ------------------------------------------------
_toad = R.toad


def toad_atk(body='e', shade='E', belly='y'):
    pen = _toad(body, shade, belly)
    pen.clr(11, 9, 15, 11); pen.p(body, (15, 7), (15, 8))
    pen.poly([(11, 10), (15, 9), (15, 11)], 'R')
    pen.p('m', (13, 10), (14, 10), (15, 10))
    pen.r(10, 12, 13, 12, belly); pen.p(belly, (14, 12))
    return pen


put("toad", toad_atk())
with patched(toad=toad_atk):
    put("lobster", R.lobster())


def hippo_atk():
    pen = Pen(24)
    pen.e(1, 8, 20, 21, 'E')
    pen.e(1, 7, 20, 18, 'e')
    pen.r(14, 10, 22, 13, 'e'); pen.r(23, 10, 23, 12, 'e')
    pen.poly([(15, 14), (23, 13), (23, 17)], 'R'); pen.r(19, 15, 23, 15, 'm')
    pen.r(9, 18, 21, 18, 'y'); pen.r(14, 17, 21, 17, 'y'); pen.p('y', (22, 18))
    pen.e(13, 4, 19, 10, 'e'); pen.r(15, 5, 16, 7, 'w'); pen.r(17, 6, 17, 7, 'h')
    pen.r(13, 8, 20, 9, 'G'); pen.r(13, 8, 20, 8, 'g'); pen.p('y', (15, 9), (18, 9))
    pen.r(4, 7, 12, 8, 'G'); pen.r(4, 7, 12, 7, 'g'); pen.p('y', (6, 8), (10, 8))
    pen.e(1, 12, 11, 20, 'E'); pen.l([(3, 13), (8, 12)], 'e')
    pen.r(4, 20, 14, 21, 'E'); pen.p('e', (14, 21))
    pen.r(17, 19, 19, 21, 'E'); pen.p('e', (20, 21))
    pen.p('z', (21, 18), (22, 19), (23, 19), (23, 20))
    return pen


put("hippo", hippo_atk())


# --- bear and paths: reared up on the hind legs, both paws raised with claws out, jaws open ---------
def bear_atk(body='n', dark='N', muzzle='q', legs=None, ear=None, patch=None):
    legs = legs or dark
    ear = ear or body
    pen = Pen(24)
    pen.r(9, 16, 12, 21, dark)                                        # far hind leg
    pen.e(3, 6, 15, 21, dark)
    pen.e(3, 5, 14, 19, body)                                         # upright body
    pen.r(5, 16, 8, 21, legs)                                         # near hind leg
    pen.p('w', (8, 21), (12, 21))
    pen.poly([(11, 7), (17, 2), (20, 4), (14, 10)], dark)            # far arm up
    pen.r(18, 1, 21, 3, dark); pen.p('w', (22, 1), (22, 3))
    pen.e(9, 0, 18, 9, body)                                          # head
    pen.e(9, 0, 12, 3, ear); pen.p(dark, (10, 1))
    pen.r(16, 4, 20, 6, muzzle); pen.r(19, 3, 20, 4, 'h')
    pen.r(16, 7, 19, 8, 'R'); pen.p('w', (17, 6), (19, 7))           # open jaw
    if patch:
        pen.r(12, 2, 14, 4, patch)
    pen.p('h', (14, 3))
    pen.poly([(10, 11), (18, 8), (19, 11), (12, 14)], body)          # near arm reaching
    pen.r(18, 8, 21, 11, body); pen.p('w', (22, 8), (22, 10), (21, 12))
    pen.l([(4, 9), (6, 6)], muzzle if body != 'w' else 'w')
    return pen


put("bear", bear_atk())


def polar_bear_atk():
    pen = bear_atk()
    pen.r(2, 7, 6, 15, 'g'); pen.r(2, 7, 2, 15, 'l'); pen.r(6, 7, 6, 15, 'G')
    pen.p('y', (4, 9), (4, 13))
    pen.r(10, 10, 14, 13, 'g'); pen.r(10, 13, 14, 13, 'G'); pen.p('l', (10, 10))
    pen.r(11, 0, 15, 1, 'G'); pen.p('g', (11, 0), (12, 0))
    return pen


def rot_panda_atk():
    pen = bear_atk()
    pen.poly([(4, 9), (9, 8), (10, 12), (8, 16), (4, 15)], 'Z')
    for y in (10, 12, 14):
        pen.l([(5, y), (8, y)], 'T')
    pen.p('z', (4, 10), (9, 9))
    pen.p('Z', (13, 2), (14, 5), (6, 18), (7, 19))
    pen.p('z', (20, 9), (20, 10))
    pen.g(1, 1, ["z.z", ".z."])
    pen.p('z', (21, 14), (6, 1))
    return pen


put("polar_bear", polar_bear_atk())
put("rot_panda", rot_panda_atk())


# --- rhino and paths: head down, horn levelled forward, legs driving --------------------------------
def rhino_atk(body='x', shade='X', light='l', horn='w'):
    pen = Pen(24)
    pen.poly([(5, 15), (8, 15), (5, 21), (2, 21)], shade)            # far legs pushing back
    pen.poly([(14, 15), (17, 15), (19, 21), (16, 21)], shade)
    pen.e(1, 7, 17, 18, shade)
    pen.e(1, 6, 17, 16, body)
    pen.poly([(2, 15), (6, 15), (3, 21), (0, 21)], body)              # near legs
    pen.poly([(11, 15), (14, 15), (17, 21), (14, 21)], body)
    pen.l([(0, 21), (3, 21)], shade); pen.l([(14, 21), (17, 21)], shade)
    pen.poly([(14, 10), (18, 12), (23, 17), (23, 20), (15, 18)], body)  # head down to the ground
    pen.poly([(19, 15), (22, 16), (23, 11)], horn)                       # horn levelled forward
    pen.p(horn, (18, 13), (19, 13))
    pen.poly([(15, 9), (14, 6), (17, 10)], body)
    pen.p('h', (19, 16))
    pen.p('T', (0, 19), (1, 18), (0, 17), (12, 20), (11, 19))            # dust kicked up behind
    pen.l([(9, 7), (9, 15)], shade); pen.l([(13, 8), (13, 15)], shade)
    pen.l([(4, 8), (10, 6)], light)
    return pen


put("rhino", rhino_atk())


def razorback_atk():
    pen = rhino_atk()
    for x in range(3, 15, 2):
        pen.p('w', (x, 4)); pen.p('T', (x, 5))
    pen.p('w', (21, 19), (22, 18))
    pen.p('r', (9, 9), (13, 10))
    return pen


def buffalo_atk():
    pen = rhino_atk(body='G', shade='X', light='g', horn='w')
    pen.r(3, 7, 12, 11, 'B'); pen.r(3, 7, 12, 7, 'b')
    pen.p('y', (5, 9), (8, 9), (11, 9))
    pen.poly([(15, 9), (12, 6), (17, 8)], 'l')
    pen.p('w', (12, 6))
    return pen


put("razorback", razorback_atk())
put("buffalo", buffalo_atk())


# --- mammoth and paths (drawn facing left, flipped): trunk flung up, tusks raised, mouth open --------
def mammoth_atk(body='q', dark='n', tusk='w', fur=True):
    pen = Pen(32)
    pen.e(6, 4, 30, 24, dark); pen.e(7, 5, 28, 20, body)
    if fur:
        for x in range(9, 28, 3):
            pen.l([(x, 8), (x - 1, 20)], dark)
    pen.e(0, 4, 13, 17, dark); pen.e(1, 5, 11, 14, body)
    pen.p('h', (5, 8))
    pen.r(0, 0, 2, 9, dark); pen.r(0, 0, 3, 1, 'N')                 # trunk up
    pen.r(3, 13, 6, 16, 'R')                                          # open mouth
    pen.d.arc([0, 9, 10, 23], 120, 230, fill=col(tusk)); pen.d.arc([1, 9, 11, 23], 120, 230, fill=col(tusk))
    pen.r(8, 21, 11, 29, 'N'); pen.r(13, 22, 16, 30, 'N')             # front legs braced forward
    for x in (21, 26):
        pen.r(x, 22, x + 3, 30, 'N')
    return pen


put("mammoth", flip(mammoth_atk().done()))


def war_elephant_atk():
    pen = mammoth_atk()
    pen.r(12, 6, 26, 14, 'R'); pen.r(12, 14, 26, 15, 'y')
    pen.r(15, 1, 23, 6, 'n'); pen.r(15, 1, 23, 1, 'q'); pen.r(17, 3, 18, 4, 'h'); pen.r(20, 3, 21, 4, 'h')
    pen.p('y', (0, 15), (1, 16), (1, 15))
    return flip(pen.done())


def tyrant_bison_atk():
    pen = mammoth_atk(body='n', dark='N')
    for dy in (0, 1):
        pen.l([(10, 5 + dy), (7, 2 + dy), (4, 1 + dy), (2, 3 + dy)], 'w' if dy == 0 else 'l')
    pen.p('w', (1, 4))
    for x in (12, 17, 22, 27):
        pen.p('g', (x, 8))
    return flip(pen.done())


put("war_elephant", war_elephant_atk())
put("tyrant_bison", tyrant_bison_atk())


# --- croc and paths: jaws gaping ----------------------------------------------------------------
def croc_atk(body='e', shade='E', belly='z'):
    pen = Pen(24)
    pen.poly([(1, 15), (8, 11), (8, 16)], body)
    pen.r(6, 11, 17, 16, body)
    pen.r(6, 15, 17, 16, shade)
    pen.r(15, 13, 22, 15, body)                                       # lower jaw
    pen.poly([(15, 10), (19, 9), (23, 6), (23, 8), (17, 13)], body)  # upper jaw raised
    pen.r(15, 10, 17, 13, body)
    pen.poly([(17, 13), (23, 9), (23, 12)], 'R')
    pen.p('w', (19, 11), (21, 9), (23, 8), (19, 12), (21, 12))
    pen.r(15, 8, 16, 9, body); pen.p('h', (16, 9))
    for x in range(3, 16, 2):
        pen.p(shade, (x, 10 if x > 6 else 12))
    pen.r(7, 17, 8, 18, shade); pen.r(14, 17, 15, 18, shade)
    pen.l([(8, 16), (17, 16)], belly)
    return pen


put("croc", croc_atk())


def spearjaw_atk():
    pen = croc_atk()
    pen.poly([(15, 9), (19, 8), (23, 5), (23, 6), (19, 9), (15, 10)], 'G'); pen.l([(15, 9), (19, 8)], 'g')
    pen.l([(19, 7), (23, 4)], 'w')
    pen.p('w', (20, 5))
    return pen


def sand_serpent_atk():
    pen = croc_atk(body='T', shade='q', belly='y')
    for x in range(7, 15, 3):
        pen.p('Y', (x, 12), (x + 1, 13))
    pen.r(14, 7, 17, 7, 'Y'); pen.p('Y', (13, 8))
    pen.p('r', (23, 11))
    pen.p('Y', (2, 14), (3, 14))
    return pen


put("spearjaw", spearjaw_atk())
put("sand_serpent", sand_serpent_atk())


# --- bat and paths: wings swept down in the stroke, fangs bared --------------------------------------
BAT_ATK = [
"................",
"................",
"................",
"...........b.b..",
"..........bbbb..",
"DDD......bbbebb.",
".DDDDDDDDbbbbbbb",
"..DDDDDDSbbbbw.w",
"..AASAAAAbbbbb..",
".AASAAAAS.bbb...",
"AAS..AAS..k.k...",
"AS....AS........",
"A......A........",
]


def bat_atk(wing='C', wingD='B', body='C', eye='w'):
    return grid(recolor(BAT_ATK, {'A': wing, 'S': wingD, 'D': wingD, 'b': body, 'e': eye}))


put("bat", bat_atk())


def night_owl_atk():
    pen = bat_atk('n', 'N', 'n', 'h')
    pen.r(11, 5, 14, 5, 'y'); pen.p('h', (12, 5))
    pen.p('w', (10, 10), (12, 10))
    return pen


def crow_atk():
    pen = bat_atk('x', 'X', 'x', 'r')
    pen.g(10, 2, [" gg", "lggg", "gggGG"]); pen.clear((11, 3), (13, 3))
    pen.p('r', (0, 10), (0, 11), (0, 12), (7, 12), (0, 5))
    return pen


put("night_owl", night_owl_atk())
put("crow", crow_atk())


# --- pack alpha (drawn facing left, flipped): roaring, forepaws thrown forward ----------------------
def lion_atk():
    pen = Pen(24)
    pen.r(7, 10, 20, 16, 'q'); pen.r(7, 15, 20, 16, 'Y')
    pen.e(1, 4, 11, 15, 'O'); pen.e(2, 5, 10, 14, 'o')
    pen.r(3, 7, 8, 11, 'q'); pen.p('h', (4, 8))
    pen.r(1, 10, 4, 13, 'R'); pen.p('w', (2, 10), (2, 13)); pen.r(3, 13, 5, 13, 'q')
    pen.poly([(8, 16), (10, 16), (6, 21), (4, 21)], 'Y'); pen.poly([(11, 16), (13, 16), (9, 21), (7, 21)], 'Y')
    pen.poly([(16, 16), (18, 16), (20, 21), (18, 21)], 'Y'); pen.poly([(19, 16), (21, 16), (23, 21), (21, 21)], 'Y')
    pen.l([(20, 11), (23, 7)], 'Y'); pen.p('O', (23, 6))
    return pen


put("pack_alpha", flip(lion_atk().done()))


# --- eagle: talons thrown forward, beak open --------------------------------------------------------
def eagle_atk():
    pen = Pen(24)
    pen.poly([(9, 11), (2, 4), (7, 4), (13, 10)], 'N')
    pen.poly([(1, 10), (9, 10), (8, 14)], 'w')
    pen.e(8, 9, 17, 15, 'n')
    pen.poly([(10, 11), (6, 1), (12, 2), (15, 11)], 'n')
    for x in (7, 9, 11):
        pen.p('N', (x, 2))
    pen.l([(9, 4), (13, 10)], 'q')
    pen.e(15, 5, 20, 10, 'w')
    pen.poly([(20, 6), (23, 7), (21, 8)], 'y'); pen.poly([(20, 9), (22, 10), (20, 10)], 'y')
    pen.p('h', (18, 7))
    pen.l([(14, 15), (18, 17)], 'y'); pen.l([(13, 15), (16, 18)], 'y')
    pen.p('h', (19, 17), (19, 18), (17, 19), (16, 19))
    return pen


put("eagle", eagle_atk())


# --- titan: the fist raised high over the head ------------------------------------------------------
def titan_atk():
    pen = Pen(32)
    pen.r(5, 20, 9, 29, 'X'); pen.r(5, 27, 10, 29, 'G')
    pen.e(3, 7, 25, 25, 'X')
    pen.e(4, 6, 23, 20, 'x')
    pen.l([(6, 9), (20, 7)], 'l'); pen.l([(6, 10), (20, 8)], 'l')
    pen.r(9, 22, 13, 29, 'X'); pen.r(14, 22, 18, 29, 'X')
    pen.e(17, 7, 27, 17, 'x')                         # head ducked forward
    pen.r(18, 9, 26, 10, 'X')
    pen.e(21, 11, 28, 17, 'g')
    pen.r(22, 12, 24, 13, 'l')
    pen.p('h', (23, 11), (27, 13), (25, 15), (26, 15), (27, 15), (26, 16))
    pen.poly([(13, 12), (17, 8), (25, 4), (29, 6), (19, 14)], 'g')   # arm raised up and forward
    pen.l([(13, 13), (19, 15), (29, 7)], 'G'); pen.l([(16, 9), (25, 5)], 'l')
    pen.r(22, 0, 31, 5, 'g'); pen.r(22, 0, 31, 0, 'l'); pen.r(22, 0, 22, 5, 'l')   # big pale fist
    pen.l([(25, 1), (25, 3)], 'G'); pen.l([(28, 1), (28, 3)], 'G'); pen.r(23, 4, 31, 5, 'G')
    pen.r(21, 6, 30, 7, 'y')                                          # gold bracer
    return pen


put("titan", titan_atk())


# --- dragon: neck stretched forward and down, jaws wide on a glowing throat -------------------------
def dragon_atk():
    pen = Pen(48)
    pen.poly([(14, 22), (4, 8), (12, 10), (18, 5), (22, 11), (26, 6), (28, 20)], 'R')
    pen.poly([(1, 30), (8, 27), (16, 26), (16, 31), (8, 32)], 'r')
    pen.poly([(1, 30), (0, 26), (4, 29)], 'R')
    pen.e(12, 21, 32, 34, 'r')
    pen.e(14, 28, 30, 35, 'y')
    pen.poly([(27, 24), (36, 17), (39, 21), (31, 28)], 'r')          # neck forward
    pen.e(34, 13, 43, 21, 'r')                                        # head
    pen.r(40, 15, 47, 17, 'r')                                        # upper jaw
    pen.poly([(39, 20), (46, 21), (46, 23), (40, 22)], 'R')          # lower jaw dropped
    pen.poly([(41, 18), (47, 18), (47, 20), (41, 20)], 'o'); pen.r(42, 18, 44, 19, 'f')
    pen.p('w', (43, 17), (45, 17), (44, 21))
    pen.p('h', (46, 15)); pen.p('y', (38, 15)); pen.p('h', (39, 15))
    pen.poly([(36, 14), (33, 8), (38, 13)], 'w'); pen.poly([(39, 13), (39, 7), (41, 13)], 'l')
    for x in range(16, 30, 3):
        pen.p('R', (x, 21))
    pen.r(16, 33, 19, 39, 'R'); pen.r(25, 33, 28, 39, 'R')
    pen.p('w', (19, 39), (28, 39))
    pen.poly([(20, 24), (8, 8), (17, 9), (22, 3), (29, 9), (35, 5), (30, 24)], 'r')   # near wing swept back
    pen.l([(22, 23), (17, 9)], 'R'); pen.l([(25, 23), (22, 4)], 'R'); pen.l([(28, 23), (34, 6)], 'R')
    pen.poly([(21, 22), (14, 11), (20, 13)], 'o'); pen.poly([(26, 22), (22, 11), (27, 12)], 'o')
    return pen


put("dragon", dragon_atk())



# ============================================================================================
# VEHICLES (humans): the barrel kicks back a pixel or two, the muzzle hot, a puff of smoke
# ============================================================================================

def howitzer_atk(hull='g', dark='G', accent='b', barrel=2):
    pen = Pen(24)
    R.treads(pen, 1, 19, 16)
    pen.poly([(2, 15), (4, 11), (18, 11), (20, 15)], hull)
    pen.r(4, 11, 18, 11, 'l')
    pen.r(3, 14, 19, 14, accent)
    pen.r(6, 6, 14, 10, hull); pen.r(6, 6, 14, 6, 'l'); pen.r(6, 10, 14, 10, dark)
    pen.l([(13, 8), (19, 4)], dark)
    pen.l([(13, 9), (19, 5)], 'X')
    if barrel > 2:
        pen.l([(13, 7), (19, 3)], dark)
    pen.r(18, 3, 20, 6, 'X'); pen.p('o', (20, 4)); pen.p('f', (20, 5))
    pen.p('l', (22, 1), (23, 0), (21, 2)); pen.p('w', (22, 2))
    return pen


with patched(howitzer=howitzer_atk):
    put("howitzer", howitzer_atk())
    put("bastion", R.bastion())


def breaker_atk():
    pen = howitzer_atk(accent='c')
    pen.p('c', (15, 6), (16, 7), (17, 5))
    pen.r(8, 2, 8, 5, 'G'); pen.p('c', (8, 1), (7, 2), (9, 2)); pen.p('w', (8, 0), (6, 2), (10, 2))
    return pen


put("breaker", breaker_atk())


def walker_atk(accent='b'):  # the arm cannon punched forward, legs braced
    pen = Pen(24)
    pen.r(2, 6, 5, 11, 'G')
    pen.r(5, 5, 17, 12, 'g'); pen.r(5, 5, 17, 5, 'l'); pen.r(5, 12, 17, 12, 'G')
    pen.r(12, 7, 16, 9, 'h'); pen.r(13, 8, 16, 8, 'c')
    pen.r(6, 10, 11, 10, accent)
    pen.r(17, 8, 22, 10, 'G'); pen.r(22, 9, 23, 9, 'X'); pen.p('l', (19, 8))
    pen.r(8, 13, 14, 14, 'X')
    pen.poly([(8, 14), (10, 14), (6, 20), (4, 20)], 'X')
    pen.poly([(12, 14), (15, 14), (18, 20), (16, 20)], 'G')
    pen.r(2, 20, 7, 21, 'G'); pen.r(15, 20, 20, 21, 'g')
    return pen


with patched(walker=walker_atk):
    put("walker", walker_atk())


def thunderer_atk():
    pen = walker_atk(accent='o')
    pen.r(3, 1, 11, 4, 'G'); pen.r(3, 1, 11, 1, 'g')
    for y in (2, 3):
        pen.p('f', (11, y)); pen.p('o', (12, y)); pen.p('r', (13, y))
    pen.p('h', (5, 2), (7, 2), (9, 2), (5, 3), (7, 3), (9, 3))
    pen.p('l', (14, 1), (15, 0))
    return pen


def aegis_atk():  # shield rammed forward
    pen = walker_atk(accent='y')
    pen.clr(17, 8, 23, 10)
    pen.r(17, 8, 19, 10, 'G')
    pen.r(20, 4, 23, 18, 'b'); pen.r(20, 4, 20, 18, 'u'); pen.r(23, 4, 23, 18, 'B')
    pen.r(21, 9, 22, 12, 'y')
    return pen


put("thunderer", thunderer_atk())
put("aegis", aegis_atk())


def buggy_atk():  # a jet of flame from the front grille
    pen = grid(R.BUGGY)
    pen.p('o', (14, 7)); pen.p('f', (15, 8)); pen.p('y', (14, 8)); pen.p('r', (15, 7), (15, 9))
    return pen


def torcher_atk():
    pen = Pen(24)
    pen.r(8, 6, 14, 9, 'h'); pen.r(11, 7, 13, 8, 'c')
    pen.r(4, 10, 21, 15, 'r'); pen.r(4, 10, 21, 10, 'o'); pen.r(4, 14, 21, 15, 'R')
    pen.r(5, 12, 20, 12, 'y')
    pen.e(1, 5, 6, 10, 'X'); pen.p('x', (2, 6))
    pen.r(15, 7, 20, 8, 'G')
    pen.g(21, 5, [" r", "oyr", "fwf", "oyr", " r"])
    pen.e(4, 14, 9, 19, 'X'); pen.e(15, 14, 20, 19, 'X')
    pen.r(6, 16, 7, 17, 'G'); pen.r(17, 16, 18, 17, 'G')
    return pen


def outrider_atk():
    pen = grid(recolor(R.BUGGY, {'r': 'b'}))
    pen.g(6, 2, ["l....l", "l....l", "llllll"])
    pen.p('o', (0, 9)); pen.p('y', (0, 8))
    pen.p('o', (14, 7)); pen.p('f', (15, 8)); pen.p('y', (14, 8)); pen.p('r', (15, 7), (15, 9))
    return pen


put("buggy", buggy_atk())
put("torcher", torcher_atk())
put("outrider", outrider_atk())

ROVER_ATK = [r[:9] + r[10:] + '.' if i == 6 else r for i, r in enumerate(R.ROVER)]


def rover_atk():
    pen = grid(ROVER_ATK)
    pen.p('f', (13, 6)); pen.p('l', (15, 5))
    return pen


def lancer_atk():
    pen = grid(recolor(ROVER_ATK, {'g': 'e', 'l': 'z', 'G': 'E', 'b': 'Z'}))
    pen.r(8, 6, 14, 6, 'X'); pen.p('w', (14, 6)); pen.p('c', (15, 6), (15, 5))
    pen.p('Z', (3, 9), (8, 8), (11, 9))
    return pen


def command_car_atk():
    pen = grid(recolor(ROVER_ATK, {'g': 'w', 'l': 'w', 'G': 'l'}))
    pen.r(9, 6, 11, 6, 'X'); pen.clr(12, 6, 14, 6); pen.p('f', (12, 6))
    pen.p('b', (5, 4)); pen.p('r', (7, 4)); pen.p('w', (6, 3))
    pen.r(3, 2, 3, 7, 'G'); pen.p('y', (4, 2), (5, 2), (4, 3))
    return pen


put("rover", rover_atk())
put("lancer", lancer_atk())
put("command_car", command_car_atk())


def iron_sergeant_atk():
    pen = Pen(24)
    R.treads(pen, 1, 20, 16)
    pen.poly([(1, 15), (3, 10), (19, 10), (21, 15)], 'e')
    pen.r(3, 10, 19, 10, 'z'); pen.r(2, 14, 20, 15, 'E')
    pen.r(6, 6, 15, 10, 'E'); pen.r(6, 6, 15, 6, 'e')
    pen.r(15, 7, 20, 8, 'X'); pen.r(18, 6, 20, 9, 'X'); pen.p('o', (20, 7)); pen.p('f', (20, 8))
    pen.p('l', (22, 6), (23, 5), (22, 9)); pen.p('w', (23, 7))
    pen.p('y', (9, 8), (8, 8), (10, 8), (9, 7), (9, 9))
    pen.r(10, 4, 12, 6, 's'); pen.r(10, 3, 12, 4, 'E'); pen.r(9, 4, 13, 4, 'E')
    pen.r(4, 1, 4, 6, 'G'); pen.r(5, 1, 7, 2, 'r'); pen.p('y', (5, 1))
    return pen


def war_engine_atk():  # steam blasting from the stack, the firebox glowing
    pen = Pen(32)
    for x in (4, 12, 20):
        pen.e(x, 21, x + 7, 28, 'X'); pen.r(x + 3, 24, x + 4, 25, 'r')
    pen.r(1, 5, 10, 21, 'B'); pen.r(1, 5, 10, 6, 'b'); pen.r(3, 8, 8, 12, 'c'); pen.r(3, 8, 8, 8, 'u')
    pen.r(0, 4, 11, 4, 'G')
    pen.r(10, 11, 27, 21, 'G'); pen.r(10, 11, 27, 13, 'g'); pen.r(10, 20, 27, 21, 'X')
    for x in (14, 20, 26):
        pen.r(x, 11, x, 21, 'y')
    pen.r(21, 4, 24, 10, 'X'); pen.r(20, 3, 25, 4, 'G')
    pen.g(19, 0, [" lww l", "lwwwwl", "  l"])
    pen.r(12, 7, 18, 10, 'G'); pen.r(12, 7, 18, 7, 'g')
    for y in (8, 9):
        pen.p('f', (19, y))
    pen.poly([(27, 18), (30, 26), (27, 26)], 'r')
    pen.r(28, 13, 29, 15, 'f'); pen.p('w', (29, 14)); pen.p('y', (30, 13), (30, 15)); pen.p('f', (31, 14))
    return pen


put("iron_sergeant", iron_sergeant_atk())
put("war_engine", war_engine_atk())



# ============================================================================================
# PLANTS, TRANSPORT NESTS AND NURSES
# ============================================================================================

def over(img):
    """A Pen over a finished sprite, to paint a pose's extras on top (done() re-outlines them)."""
    pen = Pen(img.size[0])
    pen.im = img.copy()
    pen.d = ImageDraw.Draw(pen.im)
    return pen


# --- thornblade and paths: blade-leaf raised (wind-up), thrust level forward (blow) ---------------
def leaf_up(pen, edge='l', face='z', stem='E'):
    pen.p(stem, (10, 8), (11, 8), (11, 7))
    pen.l([(12, 0), (12, 6)], edge); pen.l([(13, 1), (13, 6)], face); pen.p('e', (11, 6))


_leaf = {}


def leaf_held(pen, edge='l', face='z', stem='E'):
    _leaf.update(edge=edge, face=face, stem=stem)


def leaf_thrust(pen, edge, face, stem):
    pen.p(stem, (10, 8), (11, 8))
    pen.l([(12, 7), (15, 7)], edge); pen.l([(12, 8), (14, 8)], face); pen.p('e', (12, 9))


for k in ("thornblade", "ironthorn", "bloodthorn"):
    with patched(leaf_blade=leaf_up):
        w = getattr(R, k)(0)
    with patched(leaf_blade=leaf_held):
        a = getattr(R, k)(1)
    leaf_thrust(a, **_leaf)
    put(k, a, w)


# --- bramble and paths: spout thrust out, a thorn burst at its tip --------------------------------
def bramble_atk(leaf='e', leafD='E', berry='p', spout=13):
    pen = R.bramble_body(0, leaf, leafD, berry, 'N', min(spout + 1, 14))
    t = min(spout + 1, 14) + 1
    pen.p('w', (t, 6), (t, 8), (t - 1, 5), (t - 1, 9)); pen.p('f', (t, 7))
    return pen


put("bramble", bramble_atk())
put("swift_bramble", bramble_atk('z', 'e', 'o', 12))
pen = bramble_atk(leafD='Z', berry='R', spout=14); pen.p('N', (12, 6)); pen.p('w', (13, 6))
put("longthorn", pen)


# --- bulb ward and paths: the bloom thrown open, a glowing core ----------------------------------
def bulb_atk(bulb='T', bulbD='q', petal='m', petalD='R', extra=None):
    pen = R.bulb_body(0, bulb, bulbD, petal, petalD)
    pen.clr(6, 0, 10, 2)
    paint(pen, 5, 0, ["m.w.m", "mmfmm", " RmR"], {'m': petal, 'R': petalD})
    pen.p('f', (12, 1), (13, 0))
    if extra:
        extra(pen)
    return pen


put("bulb", bulb_atk())
put("sun_bulb", bulb_atk(petal='y', petalD='Y', extra=lambda p: p.p('f', (3, 1), (13, 3), (4, 3))))


def _stone(p):
    p.l([(4, 9), (10, 9)], 'G'); p.p('l', (6, 7), (8, 10))


put("stone_bulb", bulb_atk('g', 'G', 'v', 'P', _stone))


# --- sporecaller and paths: the cap squashed down, a spore cloud bursting up and out ---------------
def spore_atk(cap='r', capD='R', spot='w', stem='T', stemD='q', puff='v'):
    pen = R.spore_body(0, cap, capD, spot, stem, stemD, puff)
    pen.clr(1, 0, 14, 1)
    pen.e(1, 1, 14, 8, capD); pen.e(1, 1, 14, 7, cap); pen.r(2, 7, 13, 7, capD)
    pen.p(spot, (4, 3), (5, 3), (8, 2), (11, 4), (6, 5), (9, 5))
    pen.p(puff, (12, 9), (14, 8), (13, 10), (15, 10), (14, 0), (15, 2), (13, 1), (15, 5), (14, 6))
    pen.p('w', (14, 2), (15, 7))
    return pen


put("sporecaller", spore_atk())
put("puffcap", spore_atk(cap='p', capD='P', spot='v', puff='v'))
put("blightcap", spore_atk(cap='Z', capD='E', spot='y', stem='z', stemD='Z', puff='e'))


# --- ironbark and paths: the log cannon kicked back a pixel, flash and smoke at the mouth ------------
def bark_fire(pen):
    pen.clr(22, 12, 23, 17)
    pen.p('f', (22, 14), (22, 15)); pen.p('o', (23, 14), (23, 15), (22, 13), (22, 16))
    pen.p('l', (23, 12), (23, 17))


def ironbark_atk():
    pen = R.ironbark_body(0)
    pen.clr(14, 13, 23, 16)
    pen.r(13, 13, 20, 16, 'N'); pen.r(13, 13, 20, 13, 'n'); pen.r(21, 13, 21, 16, 'N'); pen.r(21, 14, 21, 15, 'h')
    bark_fire(pen)
    return pen


def splinterbark_atk():
    pen = R.ironbark_body(0)
    pen.clr(14, 13, 23, 16)
    pen.r(13, 13, 19, 16, 'N'); pen.r(20, 14, 21, 15, 'q')
    bark_fire(pen)
    return pen


def burlbark_atk():
    pen = R.burlbark(0)
    pen.clr(15, 12, 23, 17)
    pen.r(14, 12, 21, 17, 'N'); pen.r(14, 12, 21, 12, 'Y'); pen.r(19, 13, 21, 16, 'h')
    bark_fire(pen)
    return pen


put("ironbark", ironbark_atk())
put("splinterbark", splinterbark_atk())
put("burlbark", burlbark_atk())


# --- heartwood and paths: the rune and eye blaze, sparks fly from the crown ------------------------
for k in ("heartwood", "deeproot", "bloomwood"):
    pen = over(R.SPR[k])
    pen.p('w', (12, 15), (14, 11)); pen.p('f', (12, 13), (12, 17), (10, 15), (14, 15), (15, 11))
    pen.p('f', (23, 4), (22, 1), (20, 0), (23, 8))
    put(k, pen)


# --- nightshade: thorn blade up overhead (wind-up), then swept level forward -----------------------
def nightshade_atk(f_up):
    img = R.SPR["nightshade"]
    pen = over(img)
    pen.clr(15, 0, 23, 13)                      # the old blade and its outline
    pen.p('N', (15, 13), (16, 13))
    if f_up:
        pen.l([(16, 12), (16, 0)], 'v'); pen.l([(17, 12), (17, 1)], 'p'); pen.p('w', (16, 0))
    else:
        pen.l([(16, 12), (23, 12)], 'v'); pen.l([(16, 13), (22, 13)], 'p'); pen.p('w', (23, 12))
    return pen


put("nightshade", nightshade_atk(False), nightshade_atk(True))


# --- pollen mother: a volley of seeds bursting from the face ---------------------------------------
pen = over(R.SPR["pollen_mother"])
pen.p('q', (23, 9), (23, 13)); pen.p('N', (22, 11)); pen.p('f', (23, 11), (21, 5), (22, 17))
put("pollen_mother", pen)

# --- elder bloom: the core blazing white, pollen sparks thrown forward -------------------------------
pen = over(R.SPR["elder_bloom"])
pen.e(17, 6, 21, 9, 'w'); pen.r(19, 7, 20, 7, 'h')
pen.p('f', (31, 4), (31, 8), (30, 6), (26, 1), (27, 14))
put("elder_bloom", pen)


# --- brood nests: the maw yawns open and a glob of goo flies out ------------------------------------
for k, goo, gooL in (("nest", 'p', 'v'), ("creeper_nest", 'p', 'v'), ("stone_nest", 'p', 'v')):
    pen = over(R.SPR[k])
    pen.r(16, 10, 20, 13, 'h'); pen.r(17, 10, 18, 10, 'f'); pen.p('R', (18, 12), (19, 12))
    pen.e(20, 5, 23, 8, goo); pen.p(gooL, (21, 6)); pen.p(goo, (20, 9))
    put(k, pen)


# --- nurses: a mending sparkle in front, the cross glowing --------------------------------------
for k in ("nurse", "bloom_nurse", "swift_nurse"):
    pen = over(R.SPR[k])
    pen.p('m', (11, 11), (10, 12), (12, 12), (11, 13)); pen.p('w', (11, 12))
    pen.p('e', (15, 2), (14, 3), (15, 4)); pen.p('z', (15, 3)); pen.p('e', (15, 13))
    put(k, pen)


# ============================================================================================
# Output
# ============================================================================================


def main():
    for f in os.listdir(OUT):
        if f.endswith(".png") and ("_atk" in f or f == "_poses.png"):
            os.remove(os.path.join(OUT, f))
    problems = []
    for k, im in list(ATK.items()) + list(WIND.items()):
        if k not in R.SPR:
            problems.append("pose for unknown kind " + k)
        elif im.size != R.SPR[k].size:
            problems.append("%s pose is %s, sprite is %s" % (k, im.size, R.SPR[k].size))
    for k, im in ATK.items():
        im.save(os.path.join(OUT, k + "_atk.png"))
    for k, im in WIND.items():
        im.save(os.path.join(OUT, k + "_atk1.png"))
    groups = R.kinds_from_packs()
    for _, ks in groups:
        for k, _ in ks:
            if k in R.SPR and k not in ATK and R.SPR[k].size[0] > 0 and k not in NO_POSE:
                problems.append("no attack pose for " + k)
    sheet(groups)
    print("%d attack poses, %d wind-ups" % (len(ATK), len(WIND)))
    for p in problems:
        print("WARN", p)


NO_POSE = {"hauler", "skiff", "freighter", "glue", "flame", "mortar", "lightning", "laser", "stone", "hive", "fast", "spitter", "tank", "boss"}


def sheet(groups):
    K = 4
    W = 1500
    try:
        font = ImageFont.truetype("C:/Windows/Fonts/bahnschrift.ttf", 13)
        title = ImageFont.truetype("C:/Windows/Fonts/bahnschrift.ttf", 22)
    except OSError:
        font = title = ImageFont.load_default()
    rows = []
    for gname, ks in groups:
        rows.append((gname, [k for k, _ in ks if k in ATK]))
    halves = []
    for bg in ((255, 255, 255), (34, 31, 42)):
        ink = (30, 28, 40) if bg[0] > 128 else (225, 222, 235)
        soft = (110, 106, 120) if bg[0] > 128 else (160, 156, 175)
        items, y = [], 16
        for gname, ks in rows:
            if not ks:
                continue
            items.append(("title", gname, 20, y))
            y += 36
            x, rowh = 20, 0
            for k in ks:
                ims = [R.SPR[k]] + ([WIND[k]] if k in WIND else []) + [ATK[k]]
                w = max(sum(im.size[0] * K + 6 for im in ims) + 14, 92)
                h = max(im.size[1] for im in ims) * K + 22
                if x + w > W - 20:
                    x, y, rowh = 20, y + rowh + 10, 0
                items.append(("unit", k, x, y, ims))
                x += w
                rowh = max(rowh, h)
            y += rowh + 24
        im = Image.new("RGB", (W, y), bg)
        d = ImageDraw.Draw(im)
        for it in items:
            if it[0] == "title":
                d.text((it[2], it[3]), it[1], fill=ink, font=title)
                continue
            _, k, x, y0, ims = it
            hmax = max(s.size[1] for s in ims) * K
            xx = x
            for s in ims:
                b = s.resize((s.size[0] * K, s.size[1] * K), Image.NEAREST)
                im.paste(b, (xx, y0 + hmax - b.size[1]), b)
                xx += b.size[0] + 6
            d.text((x, y0 + hmax + 4), k, fill=soft, font=font)
        halves.append(im)
    out = Image.new("RGB", (W * 2, max(h.size[1] for h in halves)), (128, 128, 128))
    out.paste(halves[0], (0, 0)); out.paste(halves[1], (W, 0))
    out.save(os.path.join(OUT, "_poses.png"))


if __name__ == "__main__":
    main()
