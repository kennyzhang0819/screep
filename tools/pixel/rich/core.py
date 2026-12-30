"""The rich style's drawing kit: material ramps, a sparse pixel figure, limbs, rotated weapons, sheets.

A figure is drawn in its base canvas (0..n-1, feet on the bottom row) but may reach outside it: every
frame of a sheet is a larger cell with the base canvas in its middle, so a swung sword has room.
See docs/rich-style.md.
"""
import inspect, json, math, os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
OUT = os.path.join(ROOT, "art", "rich")

# Each material: outline tint, then deep, shade, mid, light, glint. Lights lean warm or cyan.
RAMPS = {
    "steel":  ["#1c2136", "#39415f", "#5f6b8a", "#8f9db6", "#c3cfd9", "#f7f8ee"],
    "iron":   ["#17171f", "#2b2d3a", "#444858", "#666c7c", "#959ca8", "#d3d8d8"],
    "stone":  ["#22222f", "#3d3f50", "#5b6072", "#7f8694", "#a9b0b5", "#dcdfd6"],
    "white":  ["#2f3350", "#7d86a8", "#adb7cd", "#d8e0e8", "#f3f5f0", "#ffffff"],
    "blue":   ["#101a49", "#1d3488", "#2c57cb", "#4a86ee", "#86bdff", "#d6f0ff"],
    "navy":   ["#0e1230", "#1a2450", "#28397c", "#3c57a8", "#6284d0", "#a4c2f2"],
    "gold":   ["#45200f", "#864617", "#c98426", "#f2bf45", "#ffe88a", "#fffbdc"],
    "skin":   ["#4b2126", "#9c4f3c", "#d5855c", "#f3b887", "#ffdcb4", "#fff3dc"],
    "wood":   ["#2a141b", "#4b2826", "#754430", "#a56a40", "#cf9a5e", "#f0cd8d"],
    "leather":["#2b1716", "#54301f", "#80502e", "#ad7742", "#d6a566", "#f4d59c"],
    "hair":   ["#24141a", "#3f2422", "#61382b", "#8a5638", "#b57d4e", "#dcae78"],
    "ginger": ["#3f1610", "#83301a", "#c2541f", "#ec8434", "#ffb864", "#ffe2a6"],
    "grey":   ["#2b2c38", "#5c6070", "#8b91a0", "#b9bfc8", "#e0e4e4", "#ffffff"],
    "rot":    ["#15281f", "#2b4c37", "#4d7a4c", "#83ae5e", "#c0d983", "#eef5b5"],
    "purple": ["#1c0f3a", "#3a2170", "#653aae", "#9563dc", "#cba2f8", "#f4e0ff"],
    "dusk":   ["#171127", "#2a2140", "#43365f", "#63528a", "#8f7db4", "#c5b8dc"],
    "red":    ["#390b1d", "#77172f", "#bd2d39", "#ea5a47", "#ffa078", "#ffe0bd"],
    "orange": ["#43180f", "#8f3a16", "#d0641c", "#f79a34", "#ffcb6b", "#fff0bd"],
    "bone":   ["#43303a", "#86685e", "#bd9f84", "#e6d2ae", "#faf0d4", "#ffffff"],
    "leaf":   ["#10291f", "#1f5132", "#37833f", "#66b84e", "#afe070", "#ecf9ac"],
    "olive":  ["#1b2316", "#364423", "#566a30", "#7f9444", "#b0bf68", "#e0e3a0"],
    "cyan":   ["#0d2c4a", "#165f86", "#2aa2c0", "#64dcea", "#b5f8f5", "#ffffff"],
    "ice":    ["#1b3566", "#3a6fae", "#6ea9dc", "#a6d8f6", "#d9f3ff", "#ffffff"],
    "pink":   ["#431236", "#8b2766", "#cf4d8e", "#f58bb4", "#ffc4d6", "#fff0f2"],
    "fire":   ["#5a1410", "#a82a14", "#e8581c", "#ff9d2e", "#ffdd5c", "#fffbd2"],
    # Humans: every plate is one of three greys, every cloth one of three.
    "mech":       ["#181a22", "#343843", "#595f6c", "#878d99", "#bcc1c8", "#f0f1ee"],
    "mech_dark":  ["#121319", "#252831", "#3d414c", "#5c616d", "#8a8f99", "#c8ccd0"],
    "mech_pale":  ["#2a2d37", "#636875", "#959ba6", "#c5cad0", "#e8eae9", "#ffffff"],
    "cloth":      ["#1c1a20", "#3a373f", "#5b5760", "#807b83", "#aaa5a8", "#dad5d2"],
    "cloth_dark": ["#131218", "#26242c", "#3e3b45", "#5b5762", "#837e88", "#bdb8bd"],
    "cloth_drab": ["#231c1c", "#463b38", "#6c5f57", "#94857a", "#c0b2a2", "#e9decd"],
    # Specials: white marble and gold with an opal light, like nobody's army.
    "marble":     ["#3a2f3d", "#8a7a86", "#bcaeb4", "#e4dad6", "#f8f3ea", "#ffffff"],
    "marble_dark": ["#1f1824", "#453a48", "#6d5f6c", "#988a92", "#c6bbbd", "#efe9e4"],
    "opal":       ["#3d1846", "#8a3f8e", "#d76fb8", "#7fd6d8", "#d6f7ea", "#ffffff"],
    # Every beast's eye.
    "beast_amber": ["#64240a", "#b04a08", "#ee8412", "#ffbc2c", "#ffe878", "#fffce0"],
    "snow":   ["#3f4d61", "#6d7f94", "#97aabc", "#bfced9", "#dfe8ee", "#f6fafb"],
    "sand":   ["#3a2c20", "#6b5540", "#8f755a", "#b39674", "#cfb894", "#e8d8ba"],
    "ash":    ["#1d191a", "#393333", "#544d4d", "#736b69", "#938a86", "#b7afa9"],
    "smoke":  ["#2c2b33", "#46444d", "#66636b", "#8d8a8e", "#b6b3b1", "#dcdad4"],
    # What the missions mine.
    "copper": ["#3b120c", "#85301a", "#c4572a", "#ec8a4a", "#ffc08a", "#fff0d8"],
}
BLOCKS = ("012345", "Aabcde", "Ffghij", "Kklmno", "Ppqrst", "Uuvwxy")
INK = "#1a1420"
WHITE = "#fbf7ea"

# The eyes that are shared, by who looks out of them (docs/rich-style.md, Faces). All face right: what is lit sits
# behind, the dark in front. (x, y, colour) from the eye's top left pixel; a head names one and says where.
# A number for a colour shades what is there by that many steps: the brow and the socket.
EYES = {
    "person": ((0, 0, WHITE), (0, 1, WHITE), (1, 0, INK), (1, 1, INK)),
    "beast": ((0, 0, ("beast_amber", 4)), (1, 0, INK), (0, -1, -1), (1, -1, -2)),
    "beast_big": ((0, 0, ("beast_amber", 4)), (1, 0, INK), (0, 1, ("beast_amber", 3)), (1, 1, INK),
                  (-1, -1, -1), (0, -1, -2), (1, -1, -3), (2, 0, -2), (-1, 0, -1), (0, 2, -1), (1, 2, -1)),
    # a bar of light under a brow, no pupil: things that live in the dark
    "ember": ((0, 0, ("beast_amber", 3)), (1, 0, ("beast_amber", 4)), (2, 0, ("beast_amber", 5)), (-1, 0, -2), (0, -1, -3), (1, -1, -3), (2, -1, -3), (3, -1, -2), (3, 0, -2), (0, 1, -1), (1, 1, -1), (2, 1, -1)),
    "zombie": ((0, 0, WHITE), (0, 1, WHITE), (1, 0, ("red", 3)), (1, 1, ("red", 2)), (0, -1, -1), (1, -1, -1)),
    "zombie_big": ((0, 0, WHITE), (1, 0, WHITE), (0, 1, WHITE), (1, 1, WHITE), (2, 0, ("red", 3)), (2, 1, ("red", 2)),
                   (-1, -1, -1), (0, -1, -2), (1, -1, -2), (2, -1, -2), (3, 0, -1), (-1, 0, -1), (0, 2, -1), (1, 2, -1), (2, 2, -1)),
    # the family's eye on heads from 11 pixels up (docs/rich-style.md, The zombies' face): upright, white, the pupil at the
    # front edge, one dark line of brow over it, sunk in a dark ring
    "zombie_3": ((0, 0, WHITE), (1, 0, WHITE), (0, 1, WHITE), (1, 1, WHITE), (0, 2, WHITE), (1, 2, WHITE), (2, 0, ("red", 3)), (2, 1, ("red", 3)), (2, 2, ("red", 2)),
                 (-1, -1, -5), (0, -1, -5), (1, -1, -5), (2, -1, -5), (3, -1, -5), (-1, 0, -2), (-1, 1, -2), (-1, 2, -1), (3, 1, -1), (0, 3, -2), (1, 3, -2), (2, 3, -2)),
    "zombie_4": tuple((x, y, WHITE) for x in range(3) for y in range(4) if (x, y) != (0, 3)) + ((2, 1, ("red", 3)), (3, 1, ("red", 3)), (2, 2, ("red", 2)), (3, 2, ("red", 2)), (3, 0, WHITE), (3, 3, WHITE))
                + tuple((x, -1, -5) for x in range(-2, 5)) + tuple((x, 4, -2) for x in range(0, 4)) + ((-1, 0, -3), (-1, 1, -2), (-1, 2, -2), (-1, 3, -2), (0, 3, -2), (4, 0, -3), (4, 1, -1), (4, 2, -1), (4, 3, -1)),
    "zombie_5": tuple((x, y, WHITE) for x in range(5) for y in range(5) if (x, y) not in ((0, 0), (0, 4), (4, 4))) + tuple((x, y, ("red", 4 if (x, y) == (3, 1) else 3 if y < 3 else 2)) for x in (3, 4) for y in (1, 2, 3))
                + tuple((x, y, -5) for x in range(-2, 6) for y in (-1,)) + tuple((x, -2, -5) for x in range(2, 6)) + tuple((x, 5, -2) for x in range(0, 5)) + ((-1, 0, -3), (0, 0, -3), (-1, 1, -3), (-1, 2, -2), (-1, 3, -2), (0, 4, -2), (4, 4, -2), (5, 0, -3), (5, 1, -2), (5, 2, -1), (5, 3, -1)),
    # one that somebody else looks out of
    "thrall": ((0, 0, WHITE), (0, 1, WHITE), (1, 0, ("cyan", 4)), (1, 1, ("cyan", 3)), (0, -1, -1), (1, -1, -1)),
    "thrall_big": ((0, 0, WHITE), (1, 0, WHITE), (0, 1, WHITE), (1, 1, WHITE), (2, 0, ("cyan", 4)), (2, 1, ("cyan", 3)),
                   (-1, -1, -1), (0, -1, -2), (1, -1, -2), (2, -1, -2), (3, 0, -1), (-1, 0, -1), (0, 2, -1), (1, 2, -1), (2, 2, -1)),
    # bare bone: one hollow, a coal at the bottom of it
    "socket": ((0, 0, INK), (1, 0, INK), (0, 1, INK), (1, 1, ("red", 4))),
}

EYES["thrall_4"] = tuple((x, y, ("cyan", c[1] + 1) if isinstance(c, tuple) else c) for x, y, c in EYES["zombie_4"])


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


def rnd(*k):
    """A fixed 0..1 scatter per key, so every run draws the same sprite."""
    n = 2166136261
    for v in k:
        n = ((n ^ (int(v) & 0xffff)) * 16777619) & 0xffffffff
    n ^= n >> 13
    return ((n * 1274126177) & 0xffffffff) / 4294967296.0


def fur(x, y):
    r = rnd((x + y) // 2, y // 2, 7)
    return -1.0 if r < 0.24 else 0.9 if r > 0.74 else 0.0


def smooth(x, y):
    return 0.0


def keyed(rows, ramps):
    """An ASCII patch as {(x, y): colour}. Each ramp in turn owns one block of letters: 012345, Aabcde,
    Ffghij, Kklmno, Ppqrst, Uuvwxy (line, deep, shade, mid, light, glint). '#' ink, 'W' white, '.' and
    ' ' nothing."""
    keys = {ch: (r, i) for r, b in zip(ramps, BLOCKS) for i, ch in enumerate(b)}
    out = {}
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch == "#":
                out[i, j] = INK
            elif ch == "W":
                out[i, j] = WHITE
            elif ch not in " .":
                out[i, j] = keys[ch]
    return out


def grow(rows, cols=(), lines=()):
    """An ASCII patch made bigger by drawing the named columns and rows twice."""
    w = max(len(r) for r in rows)
    wide = ["".join(ch * (2 if i in cols else 1) for i, ch in enumerate(r.ljust(w))) for r in rows]
    return [r for j, r in enumerate(wide) for _ in range(2 if j in lines else 1)]


class Stamp(dict):
    """Pixels that know how they were made, so a resized figure can make them afresh: (tool, hand, degrees) for a
    turned thing, (figure, dx, dy) for a moved one, (function, points) for a shape filled by a function of the place."""

    def __init__(self, px, how):
        dict.__init__(self, px)
        self.how = how


def moved(fig, dx, dy):
    """A finished figure's pixels, moved whole pixels: to paint on another."""
    return Stamp({(x + dx, y + dy): c for (x, y), c in fig.px.items()}, (fig, dx, dy))


class Tool:
    """A held thing drawn pointing right (angle 0), gripped at `grip`; `tip` is where shots leave it. A head has an
    `eye`: (x, y, name in EYES), or several. It is set in place after the turn, so it never smears."""

    eye = ()

    def __init__(self, rows, ramps, grip, tip=None, grip2=None, eye=()):
        self.px = keyed(rows, ramps)
        self.rows = True
        self.grip = grip
        w = max(x for x, _ in self.px)
        self.tip = tip or (w, grip[1])
        self.grip2 = grip2
        self.eye = eye

    def at(self, hand, deg):
        """Pixels of the tool turned `deg` clockwise about the hand, with its eye."""
        out = Stamp(self.turned(hand, deg), (self, hand, deg))
        for x, y, name in (self.eye,) if self.eye and not isinstance(self.eye[0], tuple) else self.eye:
            q = self.turn((x, y), hand, deg)
            set_eye(out, math.floor(q[0] + 0.5), math.floor(q[1] + 0.5), name)
        return out

    def turned(self, hand, deg):
        """Chosen by coverage, so thin blades keep their width at every angle."""
        if deg % 360 == 0:
            ox, oy = math.floor(hand[0] - self.grip[0] + 0.5), math.floor(hand[1] - self.grip[1] + 0.5)
            return {(ox + x, oy + y): c for (x, y), c in self.px.items()}
        a = math.radians(deg)
        ca, sa = math.cos(a), math.sin(a)
        reach = 2 + max(math.hypot(x - self.grip[0], y - self.grip[1]) for x, y in self.px)
        out = {}
        sub = (-0.33, 0.0, 0.33)
        for Y in range(int(hand[1] - reach) - 1, int(hand[1] + reach) + 2):
            for X in range(int(hand[0] - reach) - 1, int(hand[0] + reach) + 2):
                votes = {}
                for sy in sub:
                    for sx in sub:
                        dx, dy = X + sx - hand[0], Y + sy - hand[1]
                        q = (round(dx * ca + dy * sa + self.grip[0]), round(-dx * sa + dy * ca + self.grip[1]))
                        c = self.px.get(q)
                        if c is not None:
                            votes[c] = votes.get(c, 0) + 1
                if sum(votes.values()) >= 4:
                    out[X, Y] = max(votes, key=lambda k: (votes[k], str(k)))
        return out

    def turn(self, p, hand, deg):
        a = math.radians(deg)
        x, y = p[0] - self.grip[0], p[1] - self.grip[1]
        return (hand[0] + x * math.cos(a) - y * math.sin(a), hand[1] + x * math.sin(a) + y * math.cos(a))


def set_eye(px, x, y, name):
    """`name` may end in /ramp: the same eye with another iris, for a hide its own would be lost on."""
    name, _, iris = name.partition("/")
    for i, j, c in EYES[name]:
        q = (x + i, y + j)
        if iris and isinstance(c, tuple):
            c = (iris, c[1] - 1)
        if not isinstance(c, int):
            px[q] = c
        elif isinstance(px.get(q), tuple) and px[q][1] > 0:
            px[q] = (px[q][0], max(1, px[q][1] + c))


class Px(dict):
    """A figure's pixels. What is set in them from outside its brushes is noted, so it can be drawn at another size."""

    def __init__(self, fig, px=()):
        dict.__init__(self, px)
        self.fig = fig

    def __setitem__(self, q, c):
        dict.__setitem__(self, q, c)
        self.fig.note_dots({q: c})

    def __delitem__(self, q):
        dict.__delitem__(self, q)
        self.fig.note_cut(q)

    def update(self, px=()):
        px = dict(px)
        dict.update(self, px)
        self.fig.note_dots(px)

    def pop(self, q, *other):
        self.fig.note_cut(q)
        return dict.pop(self, q, *other)


def brush(**how):
    """Marks a function that draws on a figure (its first argument) from places and sizes: a resized figure calls it
    again with those scaled. `how` says which arguments they are: `at` a place along one axis, `pt` (x, y), `pts` a
    list of them, `size` a length, `sizes` a list, `by` an offset (dx, dy), `blobs` ovals (x, y, rx, ry), `rx` a
    radius, `where` a function of (x, y). All others are passed on as they are."""
    def wrap(fn):
        def drawn(f, *a, **kw):
            if f.quiet:
                return fn(f, *a, **kw)
            f.ops.append(("call", fn, a, kw, how))
            f.quiet += 1
            try:
                return fn(f, *a, **kw)
            finally:
                f.quiet -= 1
        drawn.__doc__, drawn.__name__, drawn.plain = fn.__doc__, fn.__name__, fn
        return drawn
    return wrap


def sunk(f, ground, cx, wide, earth=("leather", "stone")):
    """What of a figure still stands over the floor while it digs itself in, with the earth it throws up before it."""
    f.ground(ground)
    for i in range(-int(wide), int(wide) + 1):
        for j in range(1 + int(3.2 * rnd(i + 40, 7, 3) * (1.0 - abs(i) / (wide + 2.0)) + 0.5)):
            f.put(cx + i, ground + 1 - j, earth[0] if rnd(i, j, 4) > 0.35 else earth[1], 2 + min(2, j) - (i + j) % 2)
    return f


class Fig:
    def __init__(self):
        self.ops, self.quiet = [], 0
        self._px = Px(self)

    def blank(self):
        return type(self)()

    @property
    def px(self):
        return self._px

    @px.setter
    def px(self, px):
        if not self.quiet:
            self.ops = [("paint", px if isinstance(px, Stamp) else dict(px), False)]
        self._px = Px(self, px)

    def note_dots(self, px):
        if self.quiet:
            return
        if not self.ops or self.ops[-1][0] != "dots":
            self.ops.append(("dots", {}))
        self.ops[-1][1].update(px)

    def note_cut(self, q):
        if self.quiet:
            return
        if not self.ops or self.ops[-1][0] != "cut":
            self.ops.append(("cut", set()))
        self.ops[-1][1].add(q)

    def part(self, name, joint=None):
        """What is drawn from here on is a part of its own, on a joint, that sizes.PART may keep smaller; None ends it."""
        if not self.quiet:
            self.ops.append(("part", name, joint))

    def eye(self, x, y, name):
        if not self.quiet:
            self.ops.append(("eye", int(x), int(y), name))
        self.quiet += 1
        set_eye(self.px, int(x), int(y), name)
        self.quiet -= 1

    def put(self, x, y, ramp, step):
        self.px[int(x), int(y)] = (ramp, max(0, min(5, int(step))))

    def dot(self, ramp, step, *pts):
        for x, y in pts:
            self.put(x, y, ramp, step)

    def ink(self, c, *pts):
        for p in pts:
            self.px[p] = c

    def cut(self, *pts):
        for p in pts:
            self.px.pop(p, None)

    def ground(self, y):
        """Hides all that is below row `y`: what is dug in is hidden, not made smaller."""
        if not self.quiet:
            self.ops.append(("ground", y))
        for q in [q for q in self._px if q[1] > y]:
            dict.pop(self._px, q)

    def paint(self, cells, rim=True):
        """Lays cells over the figure. With `rim`, what they cover darkens to a line around them, so one
        part never melts into the next."""
        if not self.quiet:
            self.ops.append(("paint", Stamp(cells, (cells.fig, 0, 0)) if isinstance(cells, Px) else cells if isinstance(cells, Stamp) else dict(cells), rim))
        px = self._px
        if rim:
            for (x, y), c in cells.items():
                line = (c[0], 0) if isinstance(c, tuple) else INK
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    q = (x + dx, y + dy)
                    if q in px and q not in cells:
                        dict.__setitem__(px, q, line)
        dict.update(px, cells)

    def g(self, x, y, rows, *ramps, rim=False):
        if not self.quiet:
            self.ops.append(("g", x, y, rows, ramps, rim))
        self.quiet += 1
        self.paint({(x + i, y + j): c for (i, j), c in keyed(rows, ramps).items()}, rim)
        self.quiet -= 1

    @brush(pts="pts", w="width")
    def limb(self, pts, ramp, w=2, dark=0, rim=True):
        """A thick jointed line, lit on its upper side."""
        cells = {}
        for a, b in zip(pts, pts[1:]):
            n = max(1, int(max(abs(b[0] - a[0]), abs(b[1] - a[1])) * 2))
            for i in range(n + 1):
                k = i / n
                x, y = a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k
                x0, y0 = math.floor(x - (w - 1) / 2 + 0.5), math.floor(y - (w - 1) / 2 + 0.5)
                for dy in range(w):
                    for dx in range(w):
                        s = 3 - dark + (1 if dy == 0 and dx > 0 else 0) - (1 if dy == w - 1 and dx == 0 else 0)
                        q = (x0 + dx, y0 + dy)
                        cells[q] = (ramp, max(1, max(s, cells.get(q, (0, 0))[1])))
        self.paint(cells, rim)
        return cells

    @brush(cx="at", cy="at", rx="rx", ry="rx", clip="where")
    def ball(self, cx, cy, rx, ry, ramp, tex=smooth, lo=1, hi=4, rim=True, clip=None):
        cells = {}
        for y in range(int(cy - ry - 1), int(cy + ry + 2)):
            for x in range(int(cx - rx - 1), int(cx + rx + 2)):
                nx, ny = (x - cx) / rx, (y - cy) / ry
                if nx * nx + ny * ny > 1.0 or (clip and not clip(x, y)):
                    continue
                nz = math.sqrt(max(0.0, 1.0 - nx * nx - ny * ny))
                s = max(0.0, min(1.0, 0.42 + 0.16 * nx - 0.5 * ny + 0.22 * nz))
                cells[x, y] = (ramp, max(lo, min(hi, round(s * (hi - lo) + lo + tex(x, y)))))
        self.paint(cells, rim)

    @brush(x0="low", y0="low", x1="high", y1="high")
    def box(self, x0, y0, x1, y1, ramp, lo=1, hi=4, rim=True):
        cells = {}
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                s = hi - (hi - lo) * (y - y0) / max(1, y1 - y0) - (1 if x == x0 and x1 > x0 else 0)
                cells[x, y] = (ramp, max(lo, min(hi, round(s))))
        self.paint(cells, rim)

    def shift(self, dx, dy):
        was = Fig()
        was.ops, was._px = self.ops, self._px
        self.px = Stamp({(x + dx, y + dy): c for (x, y), c in self.px.items()}, (was, dx, dy))

    def render(self, cell, off):
        """The figure in a cell-sized image, moved by `off`, with its tinted outline."""
        im = Image.new("RGBA", (cell, cell))
        px = {(x + off, y + off): c for (x, y), c in self.px.items()}
        for (x, y), v in px.items():
            if 0 <= x < cell and 0 <= y < cell:
                im.putpixel((x, y), rgb(v if isinstance(v, str) else RAMPS[v[0]][v[1]]))
        edge = {}
        for (x, y), v in px.items():
            if v == INK or (isinstance(v, tuple) and v[1] == 0):
                continue
            for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
                q = (x + dx, y + dy)
                if q not in px and q not in edge:
                    edge[q] = INK if isinstance(v, str) else RAMPS[v[0]][0]
        for (x, y), c in edge.items():
            if 0 <= x < cell and 0 <= y < cell:
                im.putpixel((x, y), rgb(c))
        return im


def deco(fn):
    """Marks pixels that must not get an outline (glows, flames): painted after render."""
    return fn


class Pack:
    """Collects kinds: a still for icons and a sheet of named animations, plus a manifest for the game."""

    def __init__(self):
        self.kinds = {}
        self.dress = {}

    def add(self, kind, n, cell, anims, tip=(0, 0), **meta):
        """`anims`: name -> list of Fig. `tip`: where shots leave, in base-canvas pixels. A module's `dress`
        turns ramps the whole pack shares (its metals) into the faction's own."""
        k = sizes.size(kind)
        if k != 1:
            import resize
            sizer = resize.Sizer(k, sizes.PART.get(kind, 1))
            anims = {name: [sizer.fig(f) for f in figs] for name, figs in anims.items()}
            n, cell, tip, meta = sizer.canvas(n, anims, tip, meta)
        for f in (f for figs in anims.values() for f in figs if self.dress and isinstance(f, Fig)):
            f._px = Px(f, {q: (self.dress.get(c[0], c[0]), c[1]) if isinstance(c, tuple) else c for q, c in f.px.items()})
        frames, index = [], {}
        off = (cell - n) // 2
        for name, figs in anims.items():
            index[name] = [len(frames), len(figs)]
            frames += [f.render(cell, off) if isinstance(f, Fig) else f for f in figs]
        sheet = Image.new("RGBA", (cell * len(frames), cell))
        for i, im in enumerate(frames):
            sheet.paste(im, (i * cell, 0))
        # The icon: the first frame cut to a square round the figure, so no barrel is cropped.
        x0, y0, x1, y1 = frames[0].getbbox()
        side = max(x1 - x0, y1 - y0)
        still = Image.new("RGBA", (side, side))
        still.paste(frames[0].crop((x0, y0, x1, y1)), ((side - x1 + x0) // 2, side - (y1 - y0)))
        info = {"n": n, "cell": cell, "anims": index, "tip": [round(tip[0] + 0.5 - n / 2, 1), round(tip[1] + 0.5 - n / 2, 1)]}
        if k != 1:
            info["k"] = k
        tops = [max(0, -min(y for _, y in f.px)) for f in anims["idle"] if isinstance(f, Fig) and f.px]
        up = round(sum(tops) / max(1, len(tops)))  # over a whole beat of its wings, if it has any
        if up:
            info["up"] = up  # how far it stands out over its canvas, for what hangs above it
        for k, v in meta.items():
            info[k] = [round(v[0] + 0.5 - n / 2, 1), round(v[1] + 0.5 - n / 2, 1)] if k.endswith("tip") else v
        self.kinds[kind] = {"still": still, "sheet": sheet, "frames": frames, "info": info, "n": n}

    def save(self, name, out=OUT):
        """Writes every kind added since the last save, and their manifest `<name>.json`. A kind of OWN is written by its own module."""
        self.kinds = {k: d for k, d in self.kinds.items() if OWN.get(k, name) == name and (name not in OWN.values() or k in OWN)}
        os.makedirs(out, exist_ok=True)
        open(os.path.join(out, ".gdignore"), "w").close()
        for k, d in self.kinds.items():
            d["still"].save(os.path.join(out, k + ".png"))
            d["sheet"].save(os.path.join(out, k + "_sheet.png"))
        with open(os.path.join(out, name + ".json"), "w") as f:
            json.dump({k: d["info"] for k, d in sorted(self.kinds.items())}, f, separators=(",", ":"))
            f.write("\n")
        n = sum(len(d["frames"]) for d in self.kinds.values())
        print("%s: %d kinds, %d frames" % (name, len(self.kinds), n))
        self.kinds, self.dress = {}, {}


HUMAN_DRESS = {"steel": "mech", "iron": "mech_dark", "stone": "mech_dark", "white": "mech_pale", "navy": "cloth_dark", "dusk": "cloth_dark"}
BEAST_DRESS = {"steel": "beast_shell", "iron": "beast_shell", "stone": "beast_shell"}
OWN = {"ambulance": "unit_ambulance", "bomber": "unit_bomber", "rover": "unit_rover", "battle_bus": "unit_battle_bus", "thunderer": "unit_thunderer", "seed_gate": "unit_seed_gate", "bear": "unit_bear"}  # kind -> the module that draws it alone
PACK = Pack()

import sizes


def contact(kinds, path, z=3, cols=None, bg=(46, 50, 64), names=True):
    """Every frame of every kind, one row per kind."""
    from PIL import ImageDraw
    rows = [PACK.kinds[k] for k in kinds]
    w = max(len(r["frames"]) * r["info"]["cell"] for r in rows) * z + 80
    h = sum(r["info"]["cell"] for r in rows) * z
    im = Image.new("RGB", (w, h), bg)
    d = ImageDraw.Draw(im)
    y = 0
    for k, r in zip(kinds, rows):
        c = r["info"]["cell"]
        s = r["sheet"].resize((r["sheet"].width * z, c * z), Image.NEAREST)
        im.paste(s, (80, y), s)
        d.text((4, y + c * z // 2), k, fill=(230, 230, 235))
        y += c * z
    im.save(path)
