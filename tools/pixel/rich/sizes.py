"""How big every kind is made, as a multiple of the size its drawing was written at. See docs/rich-style.md, Sizes.

The scale is StarCraft II's, pushed a little further apart: a battleship covers what twenty soldiers do. Light units
are small or medium, heavy ones medium or big. A kind that is not here keeps its drawing's size.
"""

HUMANS = {
    # soldiers, about 15 by 19 pixels
    "archer": 0.84, "skirmisher": 0.84, "marksman": 0.86, "medic": 0.84, "combat_medic": 0.86, "angel": 0.86, "guard": 0.9, "berserker": 0.9,
    "chemist": 0.84, "herbalist": 0.84, "brewer": 0.84, "welder": 0.84, "forgemaster": 0.86, "mechanic": 0.84, "lineman": 0.84,
    "technician": 0.84, "astronaut": 0.84, "saucer": 0.84, "lightsmith": 0.84, "bombardier": 0.84, "cadet": 0.84, "spotter": 0.84,
    "conscript": 0.82, "cook": 0.85, "herald": 0.86, "raider": 0.84, "snapmine": 0.78,
    "night_agent": 0.88, "tinkerer": 0.86, "sage": 0.88, "grease_monk": 0.86, "fuse_sister": 0.88, "fence": 0.86,
    "flamer": 0.94, "incinerator": 0.94, "frostcaller": 0.94,
    # plated infantry
    "strongarm": 1.0, "sapper": 1.08, "grenadier": 1.08, "demolisher": 1.12, "bulwark": 1.15, "harpooner": 1.2, "warden": 1.25,
    # vehicles
    "prowler": 1.05, "buggy": 1.15, "outrider": 1.1, "command_car": 1.35, "rover": 1.35, "lancer": 1.35, "torcher": 1.45,
    "walker": 1.45, "aegis": 1.6, "thunderer": 1.8, "howitzer": 1.4, "bastion": 1.5, "breaker": 1.4, "iron_sergeant": 1.45, "battle_bus": 1.4, "war_engine": 1.85,
    # aircraft
    "hacker": 1.05, "skyhawk": 1.2, "chopper": 1.04, "ambulance": 1.35, "bomber": 1.3, "science_balloon": 1.35,
    "skiff": 1.3, "hauler": 1.6, "freighter": 1.9, "cruiser": 1.5,
}
BEASTS = {
    "hatchling": 0.85, "creeperling": 0.85, "mothling": 0.85, "puffer": 0.86, "brood_egg": 0.86, "dart_wasp": 0.82, "changeling": 0.86,
    "wolf": 0.8, "fox": 0.78, "hound": 0.9, "mole": 0.95, "gobbler": 0.95, "flesh_tailor": 0.95,
    "quillback": 0.95, "wildquill": 0.86, "spinehunter": 1.0, "longneck": 0.95, "plague_grub": 1.0, "husk_shepherd": 1.0,
    "snapper": 0.9, "stinkback": 0.9, "igniter": 0.92, "toad": 1.05, "lobster": 1.15, "hippo": 1.35, "sporecap": 1.05,
    "bat": 0.92, "crow": 0.88, "night_owl": 0.98, "nurse": 0.98, "swift_nurse": 0.9, "bloom_nurse": 1.02,
    "croc": 1.25, "spearjaw": 1.3, "sand_serpent": 1.15, "nest": 1.15, "stone_nest": 1.25, "creeper_nest": 1.15, "whip_worm": 1.3,
    "gazer": 1.3, "blightwing": 1.1, "mosquito": 1.05, "moth": 1.1, "eagle": 1.3,
    "bear": 1.3, "rot_panda": 1.3, "polar_bear": 1.35, "rhino": 1.5, "razorback": 1.45, "buffalo": 1.5,
    "mammoth": 1.5, "war_elephant": 1.5, "tyrant_bison": 1.5, "tunnel_worm": 1.45,
    "pack_alpha": 1.15, "devourer": 1.4, "brood_matron": 1.25, "titan": 1.7, "dragon": 1.4,
}
PLANTS = {
    "twinbud": 0.92, "watchpod": 0.9, "sporecaller": 0.8, "blightcap": 0.8, "puffcap": 0.8, "ember_poppy": 0.88, "copyvine": 0.88,
    "bulb": 0.88, "sun_bulb": 0.88, "stone_bulb": 1.1, "thornblade": 0.86, "bloodthorn": 0.88, "ironthorn": 1.12, "nightthorn": 0.85, "nightshade": 0.88,
    "glaive_fern": 0.84, "swift_bramble": 0.95, "bramble": 1.18, "longthorn": 1.2, "grave_bloom": 0.92, "discord_lily": 1.0,
    "kite_bloom": 1.1, "hush_moss": 1.0, "snapvine": 1.15, "burstpod": 1.0, "root_smith": 1.2, "blight_lord": 1.05,
    "ironbark": 1.4, "burlbark": 1.4, "splinterbark": 1.35, "glass_bud": 1.25, "pitcher_pit": 1.3, "gourd_roller": 1.4, "bigbloom": 1.4, "recall_lotus": 1.35,
    "heartwood": 1.4, "bloomwood": 1.4, "deeproot": 1.55, "elder_bloom": 1.25,
    "dew_lens": 1.35, "seed_gate": 1.25, "pollen_mother": 1.7, "storm_lotus": 1.5, "sun_reed": 1.55, "canopy_ark": 1.35,
}
SPECIALS = {"whetstone": 0.88, "duplicator": 0.92, "fate_die": 0.92, "scapegoat": 1.15, "last_bell": 1.25, "lodestone": 1.3}
ZOMBIES = {
    "basic": 0.86, "basic_b": 0.86, "basic_c": 0.86, "runner": 0.86, "seer": 0.92, "caller": 0.92, "ghoul": 0.92, "bloater": 1.05, "brute": 1.3, "hulk": 1.65, "gravemaw": 1.5,
    "thrall": 0.86, "thrall_brute": 1.3,
}
# What a commander builds: the great halls cover three tiles by three. The 1s are kinds named like a unit they are not.
TOWN = {
    "drill_yard": 1.4, "war_room": 1.4, "armory": 1.4, "milk_den": 1.35, "scent_post": 1.4, "brood_pit": 1.4, "bone_altar": 1.3,
    "tavern": 1.3, "clinic": 1.4, "chop_shop": 1.3,
    "cast_pit": 1.4, "bellows": 1.4, "loom": 1.4, "orrery": 1.4, "seedbed": 1.4, "bower": 1.4,
    "archer_range": 1, "puffer_pit": 1, "nurse_comb": 1, "bulwark_fold": 1, "bulb_bed": 1,
}
# The commanders' own looks (army_*.py) are drawn at their final size; these few reuse an older drawing.
ARMIES = {"shepherd_whip_worm": 1.3, "shepherd_brood_pit": 1.4}
SIZE = {**HUMANS, **BEASTS, **PLANTS, **SPECIALS, **ZOMBIES, **ARMIES, **TOWN}

# The head's share of that: giants have small heads for their bodies, and plate makes a helmet look small.
PART = {
    "titan": 0.7, "dragon": 0.9, "mammoth": 0.92, "war_elephant": 0.92, "tyrant_bison": 0.92, "bear": 0.9, "polar_bear": 0.9, "rot_panda": 0.9, "rhino": 0.94, "buffalo": 0.94, "razorback": 0.94,
    "hulk": 0.74, "brute": 0.9, "thrall_brute": 0.9, "sapper": 0.86, "grenadier": 0.86, "demolisher": 0.86, "bulwark": 0.88, "warden": 0.84, "harpooner": 0.86,
}


def size(kind):
    """A look of a kind (`fate_die_3`, `devourer_hulk`) is as big as the kind."""
    while kind and kind not in SIZE:
        kind = kind.rpartition("_")[0]
    return SIZE.get(kind, 1)
