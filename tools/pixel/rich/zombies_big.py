"""The bloater going off and what it leaves on the floor, and ramps that others of the horde use. The big zombies themselves
are in zombie_hulk.py, zombie_maw.py, zombie_brute.py and zombie_small.py."""
import math
import core, fx
from core import Fig, rnd

core.RAMPS.update({
    "zb_iron": ["#19141d", "#3a3038", "#63565b", "#91827e", "#c6b6a4", "#f5ebd8"],
    "zb_tide": ["#0b1c38", "#12355c", "#1b5a86", "#2a86ac", "#64dcea", "#b5f8f5"],
    "zb_acid": ["#26340c", "#566f10", "#97b31c", "#d3e53a", "#f4fb8c", "#ffffe6"],
    "zb_dead": ["#17201f", "#30423b", "#506753", "#7b9068", "#afbc8a", "#e4e6bc"],
    "zb_rag":  ["#1c1214", "#3a2622", "#5c3d30", "#836047", "#b08d66", "#d8bf94"],
    "zb_rust": ["#2a1512", "#542a1c", "#8a4a2a", "#bd7a48", "#e3b27c", "#fbe6c0"],
    "zb_gate": ["#17151f", "#322f3e", "#544f5c", "#7f7678", "#b3a596", "#ece0c4"],
})
TAU = 2 * math.pi


# =================================================================================================
# EFFECTS: the bloater going off, and what it leaves on the floor.
# =================================================================================================
def splash(k):
    """The burst, k 0..5: a white flash, a crown of acid that opens, then drops and rags of skin."""
    c, px = 40, {}
    R, hole = (13, 21, 27, 30, 0, 0)[k], (0, 0, 13, 23, 0, 0)[k]
    for y in range(80):
        for x in range(80):
            dx, dy = x - c, (y - c) * 1.15
            r, a = math.hypot(dx, dy), math.atan2(dy, dx)
            wave = 0.55 * math.sin(7 * a + 0.8) + 0.3 * math.sin(11 * a + 2.1) + 0.15 * math.sin(4 * a)
            out, inn = R * (0.82 + 0.24 * wave), hole * (0.95 - 0.2 * wave)
            if inn <= r < out:
                u = (r - inn) / max(1.0, out - inn)
                px[x, y] = ("zb_acid", max(1, min(5, round((6.4, 5.4, 4.0, 3.2, 0, 0)[k] - 2.2 * u + (0.8 if dy < -abs(dx) * 0.3 and u > 0.7 else 0)))))
    f = Fig()
    f.px = px
    for i in range(16):
        a = TAU * (i + 0.6 * rnd(i, 1)) / 16
        far = (0, 15, 25, 31, 34, 36)[k] * (0.75 + 0.35 * rnd(i, 2))
        r = (0, 2.0, 2.2, 1.9, 1.4, 0.8)[k] * (0.6 + 0.6 * rnd(i, 3))
        if r > 0.45:
            x, y = c + math.cos(a) * far, c + math.sin(a) * far * 0.85 + max(0, k - 2) ** 2 * 0.6
            if i % 4 == 1 and k > 1:
                f.g(round(x) - 2, round(y) - 1, [["234 ", "1233", " 12 "], [" 23", "123", "12 "]][(i + k) % 2], "rot" if i % 8 == 1 else "dusk", rim=True)
            else:
                f.ball(x, y, max(0.7, r), max(0.7, r), "zb_acid", lo=3 if k < 4 else 2, hi=5 if k < 4 else 4, rim=False)
    return fx.lined({(round(x), round(y)): v for (x, y), v in f.px.items()})


def pool(k):
    """The puddle, k 0..6: it runs out, seethes for four frames, then dries in patches."""
    px, c = {}, (28, 16)
    R = (0.6, 0.94, 1.0, 1.0, 0.97, 0.9, 0.72)[k]
    for y in range(56):
        for x in range(56):
            u, v = (x - c[0]) / (25 * R), (y - c[1]) / (12.5 * R)
            a = math.atan2(v, u)
            r = math.hypot(u, v) / (0.86 + 0.09 * math.sin(5 * a + 1) + 0.05 * math.sin(9 * a))
            if r > 1 or (k > 4 and rnd((x + (y // 3) % 2 * 2) // 4, y // 3, 5) < 0.16 + (k - 4) * 0.2):
                continue
            px[x, y] = ("zb_acid", 1 if r > 0.9 else 2 if r > 0.62 else 3 if r > 0.25 or k > 4 else 4)
    if 0 < k < 5:
        for i in range(5):
            q = (k - 1 + i) % 4
            x, y = c[0] + round((rnd(i, 9) - 0.5) * 34), c[1] + round((rnd(i, 4) - 0.5) * 13)
            if q == 3:
                px.update({(x + a, y + b): ("zb_acid", 4) for a, b in ((-2, 0), (2, 0), (-1, -1), (1, -1), (0, 1))})
            else:
                px.update({(x + a, y - b): ("zb_acid", 5 if b == q // 2 else 4) for a in range(-(q > 0), 1 + (q > 1)) for b in range(1 + q // 2)})
    return fx.lined({(x, y + 12): v for (x, y), v in px.items()})


def build_fx():
    fx.sheet("zb_burst", 80, [[splash(k) for k in range(6)]])
    fx.sheet("zb_pool", 56, [[pool(k) for k in range(7)]])
