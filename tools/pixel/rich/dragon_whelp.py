"""The smallest of them: a pale mask, two horns, one hot eye, and darts along under its wings."""
from dragon_brush import *


def draw():
    f = canvas()
    cut(f, "fw")
    # far wing: only its leading edge shows before the near one
    f.g(8, -3, [
        "......rs",
        "...rrq..",
        "..23q...",
        ".g22....",
        "ggg22...",
        ".gfg2...",
        ".ggf2...",
        "..gg22..",
        "..fgg2..",
        "...ff2..",
        "....f2..",
    ], OB, ASH, WEB, BELLY, HORN, rim=True)
    cut(f, "tail")
    # tail, thin and lifted, with a barb
    f.g(-9, 9, [
        "s...............",
        "rs..............",
        "qr..............",
        ".q3.............",
        ".23.............",
        "..23............",
        "..123.......3443",
        "...12333334443332",
        "....112222333222",
        "......1111222211",
    ], OB, ASH, WEB, BELLY, HORN, rim=True)
    cut(f, "hind")
    # hind leg, trailing
    f.g(-1, 17, [
        "....2333",
        "...23332",
        "..2322..",
        "srs.....",
    ], OB, ASH, WEB, BELLY, HORN, rim=True)
    cut(f, "trunk")
    # trunk: scale over a pale belly
    f.g(4, 12, [
        ".....34444...",
        "..344554543..",
        ".34434434443.",
        "3433433433332",
        "2323323323222",
        ".12lmmlm2mnno",
        "..1klmlmmmnn.",
        "....kllmmm...",
    ], OB, ASH, WEB, BELLY, HORN, rim=True)
    cut(f, "fore")
    # foreleg tucked under the chest
    f.g(8, 17, [
        "..343.",
        ".3432.",
        "s233..",
        ".s.rs.",
    ], OB, ASH, WEB, BELLY, HORN, rim=True)
    cut(f, "nw")
    # near wing
    f.g(-8, -4, [
        "..................sst",
        "................srr..",
        ".......s.......433...",
        "......srrrrqqq343....",
        ".....jiiihhhqq343....",
        "....jiiihhqqgg343....",
        "...jiihqqqgghh243....",
        "s.jiqrrhhgghhg243....",
        ".rrrhhhhgghhgg343....",
        "..jiihhhghhgghh343...",
        "...jiihgghhggih343...",
        "....j.jihhgghhg343...",
        ".......jihhghhg3443..",
        "........j.ihgg.23432.",
        "...........jh...3333.",
    ], OB, ASH, WEB, BELLY, HORN, rim=True)
    cut(f, "head")
    # head: two horns laid back, a brow, a hot eye, a blunt nose, one tooth
    f.g(9, 4, [
        "......sr.........",
        ".t.....rrq.......",
        ".ss......qqq.....",
        "..ssr....deed....",
        "...srrrrdeeeed...",
        "....rrqqceeeeedd.",
        "......34c###eeeed",
        ".....234#wxy#ddde",
        "....2343ccccddd#d",
        ".....2333bcc###s.",
        "......23lmmnnnn..",
        "........lllm.....",
    ], OB, ASH, WEB, BELLY, HORN, HEAT, rim=True)
    return f
