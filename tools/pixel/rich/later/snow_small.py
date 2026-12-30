"""Three tries for the small enemy of the third act's snow, stills at their final size, every pixel placed. They are the boss's kin
(snow_boss.py): wet blue-black hide, a mask of bone, an ember in it."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from core import Fig
import snow_boss  # its materials

RAMPS = ("s_hide", "s_bone", "s_ice", "s_lamp", "s_fur", "s_belly")
LAMPLING = [
    "         3444433          ",
    "        23    2333        ",
    "       12        23       ",
    "   d   23         2       ",
    "   cd bcddd       233     ",
    "    cbcdeeddc     lmnl    ",
    "  dcccd0000ddc   lmoom    ",
    "   bbccd0mocddc  lmoom    ",
    "   1abccbbbccdd   lmml    ",
    "  p122abcbbabcc   k l     ",
    "  qr123322110a      k     ",
    " qrs0123333344d           ",
    " prs1011222333            ",
    "  rq2443100vww0           ",
    " 32p1234420uvw233         ",
    "344 01234411233444cd      ",
    "23   01233012332  c d     ",
    "2    01222uvw0    d       ",
    "     124430 2344          ",
    "     1233 0 1233          ",
    "    1233   1233           ",
    "    2344cd 2344cd         ",
]
LANCER = [
    "                          j",
    "                        ij ",
    "          d           hij  ",
    "           cd bcd   dei    ",
    "  4        dcbcdeddde      ",
    " 34   rst  bcd0000dcb      ",
    " 243 qrstsqccdd0mocddc     ",
    " 1344qrsstq1bccbbbccddd    ",
    "  12344qrsp12abbbabbccc    ",
    "  1234442q0123322110 a     ",
    "   1223444201233333444d    ",
    "   01123344301122233334    ",
    "   12442233440uvwx000      ",
    "   12331uvww23440          ",
    "   0123 01  1233 01        ",
    "   123  12   0123 12       ",
    "   2344cd23c 12344cd3c     ",
]
PICKER = [
    "                   ij      ",
    "                    ij     ",
    "   d                hij    ",
    "   cd bcddd         hhij   ",
    "    cbcdeeddc       ghij   ",
    "  dcccd0000ddc      ghij   ",
    "   bbccd0mocddc     ghi    ",
    "   1abccbbbccdd    fghi    ",
    "  p122abcbbabcc   2fgi     ",
    " qrs123322110a   234g      ",
    " qrst0123333344d3444       ",
    "pqrs21011222333 1233       ",
    " pqr344310vw00123442       ",
    "  p12344420123334421       ",
    "    01234432112221         ",
    "    1k1233uvw00            ",
    "    12k012uvw1             ",
    "    124430 2344            ",
    "    1233  01233            ",
    "   1233    1233            ",
    "   2344cd  2344cd          ",
]
TRIES = {"lampling": LAMPLING, "lancer": LANCER, "picker": PICKER}


def still(name):
    f = Fig()
    f.g(0, 0, TRIES[name], *RAMPS)
    im = f.render(48, 8)
    return im.crop(im.getbbox())


if __name__ == "__main__":
    for k in TRIES:
        still(k).save(os.path.join(sys.argv[1], k + ".png"))
