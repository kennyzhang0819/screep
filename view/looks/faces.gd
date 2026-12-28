extends RefCounted
## Where the face of a big unit is: the middle of its portrait, in percent of the drawing from its upper left corner.
## Portraits show these close up (`face` in view/mission_hud.gd). A unit over 36 art pixels needs one.

const Rich := preload("res://view/rich.gd")

const AT := {
	# beasts
	"devourer": [78, 30], "brood_matron": [72, 30], "bear": [82, 42], "rhino": [78, 38], "mammoth": [71, 45], "croc": [76, 66],
	"bat": [60, 50], "nest": [55, 52], "sporecap": [60, 50], "gazer": [62, 45], "moth": [82, 60], "blightwing": [78, 60],
	"mosquito": [70, 48], "pack_alpha": [72, 45], "eagle": [75, 58], "dragon": [82, 53], "titan": [70, 38], "longneck": [75, 30],
	"whip_worm": [80, 75], "tunnel_worm": [50, 28],
	"polar_bear": [80, 45], "rot_panda": [80, 48], "razorback": [78, 48], "buffalo": [78, 55], "war_elephant": [71, 58], "tyrant_bison": [70, 50],
	"hippo": [68, 40], "spinehunter": [65, 55], "spearjaw": [78, 60], "sand_serpent": [78, 60], "night_owl": [65, 52], "crow": [65, 50],
	"creeper_nest": [60, 62], "stone_nest": [50, 45],
	# humans
	"harpooner": [55, 50], "warden": [50, 45], "howitzer": [60, 50], "walker": [50, 38], "rover": [55, 50], "iron_sergeant": [45, 32],
	"war_engine": [45, 35], "hauler": [72, 50], "ambulance": [62, 50], "skyhawk": [65, 50], "bomber": [68, 50], "chopper": [50, 45],
	"cruiser": [61, 46], "thrall_brute": [70, 35], "borer": [78, 50], "battle_bus": [75, 50], "science_balloon": [50, 30],
	"bastion": [55, 45], "breaker": [48, 38], "thunderer": [52, 42], "aegis": [48, 35], "torcher": [55, 40], "lancer": [55, 45],
	"command_car": [50, 45], "skiff": [65, 45], "freighter": [72, 50],
	# plants
	"recall_lotus": [50, 35], "root_smith": [62, 45], "blight_lord": [58, 35], "ironbark": [62, 50], "heartwood": [50, 55], "sun_reed": [80, 20],
	"kite_bloom": [65, 50], "dew_lens": [58, 42], "snapvine": [78, 50], "seed_gate": [78, 42], "storm_lotus": [54, 50], "nightshade": [55, 45],
	"pollen_mother": [64, 45], "elder_bloom": [56, 58], "canopy_ark": [48, 60], "pitcher_pit": [50, 60], "gourd_roller": [72, 50], "glass_bud": [50, 45],
	"bigbloom": [50, 42],
	"ironthorn": [55, 45], "longthorn": [45, 40], "splinterbark": [60, 48], "burlbark": [68, 50], "deeproot": [52, 52], "bloomwood": [50, 50],
	# specials
	"last_bell": [50, 45], "lodestone": [50, 40],
	# the commanders' own, where the face is not where the kind has it
	"stoker_bomber": [72, 50], "stoker_howitzer": [78, 62], "stoker_mammoth": [45, 60], "stoker_walker": [65, 30], "stoker_war_engine": [50, 45], "marshal_howitzer": [55, 45],
	"marshal_walker": [45, 32], "marshal_war_engine": [53, 48], "shepherd_brood_matron": [75, 42], "shepherd_husk_shepherd": [55, 45], "shepherd_mammoth": [75, 42], "shepherd_nest": [55, 40],
	"shepherd_nurse": [65, 45], "shepherd_quillback": [62, 50], "shepherd_rhino": [75, 38], "architect_bramble": [55, 40], "architect_bulb": [50, 50], "architect_canopy_ark": [48, 58],
	"architect_howitzer": [50, 50], "architect_ironbark": [50, 50], "architect_storm_lotus": [50, 50], "architect_sun_reed": [75, 18],
}


static func has(kind: String) -> bool:
	return AT.has(Rich.art(kind)) or AT.has(kind)


static func at(kind: String) -> Vector2:
	var p: Array = AT.get(Rich.art(kind), AT.get(kind, [60, 30]))
	return Vector2(p[0], p[1]) / 100.0
