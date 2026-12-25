"""The Fence's gang: the outlaws of humans*.py in one set of stolen clothes. Brown leather, scrap iron, worn brass, a red
scarf on every neck and lamplight in every lens. See docs/missions/commanders.md."""
import math
import core
from core import Fig, PACK
from army import borrowed

core.RAMPS.update({
    "hide":      ["#1f110c", "#452818", "#6f4527", "#9b693b", "#c69658", "#edca90"],
    "hide_dark": ["#140c0a", "#2d1c15", "#4a3125", "#6b4d3b", "#947157", "#c4a181"],
    "scrap":     ["#1c1715", "#3d342e", "#61564c", "#8a7e71", "#b8ad9d", "#ebe2d1"],
    "scrap_dark": ["#141110", "#2a2420", "#453d37", "#655c52", "#908577", "#c8bdac"],
    "sailcloth": ["#372a20", "#7c6750", "#ae9778", "#d6c2a1", "#f1e3c8", "#fffaea"],
    "lamplight": ["#4a1f08", "#9c4c0c", "#e2881a", "#ffc03e", "#ffe78c", "#fffbe0"],
    "scarf":     ["#2e0a10", "#701521", "#b02731", "#e04c40", "#ff8c6a", "#ffd6ba"],
    "oldbrass":  ["#2c190d", "#664019", "#9e6c28", "#cf9b42", "#f0ca78", "#fff0c4"],
})
WEAR = {
    "steel": "scrap", "iron": "scrap_dark", "stone": "scrap_dark", "mech": "scrap", "mech_dark": "scrap_dark", "mech_pale": "scrap", "white": "sailcloth", "grey": "sailcloth",
    "navy": "hide_dark", "dusk": "hide_dark", "cloth": "hide", "cloth_dark": "hide_dark", "cloth_drab": "hide", "blue": "lamplight", "red": "scarf", "gold": "oldbrass",
    "cyan": "lamplight", "pink": "lamplight", "purple": "lamplight", "ice": "lamplight", "ember": "lamplight", "bone": "sailcloth", "velvet": "scarf",
}


def scarf(f, x, y, t, n=6, w=5):
    """Round the neck, both ends flying. (x, y) is under the chin at the back."""
    f.paint({(x + i, y + (i > 1) + (i > 3)): ("scarf", 4 if i > 2 else 3) for i in range(w)})
    for i in range(n):
        s = round(math.sin(2 * math.pi * t * 2 + i * 0.9) * min(1.2, i * 0.35))
        f.dot("scarf", 4 - min(2, i // 2), (x - 1 - i, y + s)); f.dot("scarf", 2, (x - 1 - i, y + 1 + s))


SCARF = {"fence": (7, 9), "grease_monk": (4, 8), "harpooner": (9, 11), "fuse_sister": (5, 8), "sage": (5, 8), "night_agent": (5, 8), "warden": (10, 12), "porter": (5, 9)}


def outlaw(kind, build):
    """One of them, with a scarf added after his head."""
    import rig
    real = rig.Human.draw

    def draw(self, p):
        f = real(self, p)
        x, y = SCARF[kind]
        scarf(f, round(x + p.d[0] + p.head[0] * 0.5), round(y + p.d[1]), p.t)
        return f
    rig.Human.draw = draw
    try:
        borrowed("fence", (kind,), WEAR, build)
    finally:
        rig.Human.draw = real


def build():
    import humans, humans_heroes, machines, humans_air, missions, structures
    outlaw("grease_monk", humans_heroes.grease_monk)
    outlaw("harpooner", humans_heroes.harpooner)
    outlaw("fuse_sister", humans_heroes.fuse_sister)
    outlaw("fence", humans_heroes.fence)
    # the soldiers' module draws all of its kinds in one go: let it draw only the one
    real = humans.register
    for kind in ("sage", "night_agent", "warden"):
        humans.register = lambda k, h, made, kind=kind, **m: real(k, h, made, **m) if k == kind else None
        try:
            outlaw(kind, humans.build)
        finally:
            humans.register = real
    outlaw("porter", lambda: PACK.add("porter", 20, 44, missions.porter(), (16, 9)))
    borrowed("fence", ("iron_sergeant",), WEAR, machines.tanks)
    borrowed("fence", ("cruiser",), WEAR, humans_air.cruiser)
    borrowed("fence", ("laser", "lightning"), WEAR, structures.build)


KINDS = ["fence_porter", "fence_fence", "fence_harpooner", "fence_grease_monk", "fence_fuse_sister", "fence_sage", "fence_night_agent", "fence_warden", "fence_iron_sergeant", "fence_cruiser", "fence_laser", "fence_lightning"]
