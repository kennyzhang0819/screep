"""The colours of the mission maps: ground, cliffs, water, blight, and what grows there. The map painter
(tools/maps/) and the decorations (decor_*.py) share them, so a boulder is of the same rock as the cliff behind it.
Light comes from the upper left; lights lean warm, shadows cool. Nothing here is as bright or as saturated as a
troop: a map is a backdrop. Six steps each, as in core.RAMPS: line, deep, shade, mid, light, glint."""
import core

LAND = {
    "rock":    ["#1d181b", "#372e2f", "#554843", "#766557", "#9a866f", "#c4b08f"],  # cliffs, boulders, spires
    "earth":   ["#29201d", "#42342b", "#5a4838", "#715d48", "#8a7459", "#a9916e"],  # bare ground
    "withered": ["#26231a", "#3d3825", "#575030", "#716839", "#8f8449", "#b3a663"],  # dead grass, straw to ochre
    "ash":     ["#211e21", "#383436", "#524c4d", "#6d6663", "#8b837c", "#aea598"],  # gravel, ballast, cinders
    "paving":  ["#23212a", "#3a3842", "#53515b", "#6d6a72", "#8b878a", "#afa9a3"],  # flagstones, ruins, graves
    "water":   ["#0b1820", "#112c36", "#1a454c", "#286462", "#4a8d82", "#9fcfb8"],  # black water
    "blight":  ["#110b19", "#221531", "#37214c", "#533274", "#7d4ea6", "#bb86dc"],  # what the Wound does to the ground
    "bark":    ["#1b1417", "#31262a", "#4a3a39", "#67534d", "#897265", "#af9882"],  # dead wood
    "rust":    ["#2b1512", "#532617", "#83401f", "#ae622e", "#d18c4a", "#ecc07f"],  # old iron, last leaves
    "needle":  ["#12191b", "#1d2b2a", "#2c403a", "#40584c", "#5a7560", "#83997c"],  # dark pines
    "moss":    ["#1c2119", "#2f3724", "#465031", "#606b3f", "#828a55", "#aeb07a"],
    "glow":    ["#4a1c10", "#8f3d16", "#d9741f", "#ffab3d", "#ffdc7a", "#fff6cf"],  # candles, lamps, embers
}
core.RAMPS.update(LAND)
