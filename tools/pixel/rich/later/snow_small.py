"""The third act's first small enemy of the snow, a still at its final size: a hunched hunter in pale fur with a blunt dark face and
two sickles of ice for hands. Every pixel is placed."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from core import Fig
import snow_boss  # its materials

RAMPS = ("s_hide", "s_fur", "s_ice", "s_lamp", "s_bone")
BODY = [
    "    12340012340 0            ",
    "    12344101233211223344     ",
    "    012344112223333444433    ",
    "     01234 0111122233321     ",
    "      0123  0123  0011       ",
    "       012   0123            ",
    "       023   0123            ",
    "      0123   0123            ",
    "     02343  0234             ",
    "    2344542 344542           ",
]
SICKLE = [
    "   hiij    ",
    " hiiihiij  ",
    "ghhgg ghij ",
    "gg     ghij",
    "        hij",
    "        ghi",
    "        ghi",
    "        gh ",
    "        g  ",
]
PELT = [  # few large locks that fall back and down, the light on their upper side
    "         e  e      ",
    "     e  de ded e   ",
    "    dd ddeeedeee   ",
    "  e cdddeeeddeeed  ",
    "  dddcdddeedddeedd ",
    "   cddbcdddedcdddd ",
    " dccdddbcddddbcddd ",
    "  cccddcbcdddcbccd ",
    " bccbccccbccdccbcc ",
    "  bbcabcccabcccbcc ",
    " b abbcabbccabbcbb ",
    "    bbb abbb abb b ",
    "    b    bb   b    ",
]
HEAD = [
    " 3           ",
    " 43          ",
    "  43444      ",
    "  2344444    ",
    " 22333444    ",
    " 23300000    ",
    " 2330lno43   ",
    " 2320o33444  ",
    " 122333333## ",
    " 1120000001  ",
    "  011Pt222   ",
    "    0111     ",
]


def dimmer(rows):
    return [r.translate(str.maketrans("ghij", "fggh")) for r in rows]


def still():
    f = Fig()
    f.g(14, 14, dimmer(SICKLE), *RAMPS)
    f.g(0, 13, BODY, *RAMPS, rim=True)
    f.g(21, 11, SICKLE, *RAMPS, rim=True)
    f.g(0, 0, PELT, *RAMPS, rim=True)
    f.g(15, 2, HEAD, *RAMPS, rim=True)
    return f


if __name__ == "__main__":
    im = still().render(44, 7)
    im.crop(im.getbbox()).save(sys.argv[1])
