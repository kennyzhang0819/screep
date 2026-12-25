"""The Gardener's army: the plants, all grown from one stock. The same bark, the same leaf, rose-red petals and golden
pollen for every light. See docs/missions/commanders.md."""
from army import borrowed

BARK, LEAF, PETAL, POLLEN = "plant_bark", "plant_fern", "plant_rose", "plant_amber"
WEAR = {
    "": {"plant_husk": BARK, "plant_oak": BARK, "plant_wine": PETAL, "plant_moss": LEAF, "plant_iron": LEAF, "cyan": POLLEN, "gold": POLLEN, "fire": POLLEN},
    "sun_reed": {"pnew_reed": LEAF, "gold": PETAL, "fire": "plant_wine", "bone": BARK},
    "dew_lens": {"air_drop": POLLEN},
    "root_smith": {"phero_root": BARK, "phero_slate": LEAF, "phero_gentian": PETAL},
    "thornblade": {"bone": PETAL},
    "sporecaller": {"plant_husk": BARK},
    "elder_bloom": {"plant_wine": "plant_wine"},
}


def build():
    import plants, plants_new, plants_more, plants_heroes, plants_air
    borrowed("gardener", ("thornblade", "bulb", "bramble", "ironbark", "heartwood", "sporecaller", "elder_bloom"), WEAR, plants.build)
    borrowed("gardener", ("sun_reed",), WEAR, plants_new.build)
    borrowed("gardener", ("twinbud",), WEAR, plants_more.build)
    borrowed("gardener", ("root_smith",), WEAR, plants_heroes.build)
    borrowed("gardener", ("dew_lens",), WEAR, plants_air.build)


KINDS = ["gardener_" + k for k in ("twinbud", "thornblade", "bulb", "sporecaller", "bramble", "ironbark", "sun_reed", "dew_lens", "heartwood", "root_smith", "elder_bloom")]
