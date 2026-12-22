extends RefCounted
## The same fields as view/looks/humans.gd. Shots are in shot_plants, blade marks in cut_plants
## (both drawn by tools/pixel/rich/plants.py).
const S := "shot_plants"
const LOOK := {
	"thornblade": {"cut": ["cut_plants", "leaf"], "star": "gold", "dust": "leaf"},
	"ironthorn": {"cut": ["cut_plants", "iron"], "star": "cyan", "dust": "cyan"},
	"bloodthorn": {"cut": ["cut_plants", "blood"], "star": "red", "dust": "red"},
	"bramble": {"shot": "thorn", "sheet": S, "dust": "wood", "flash": "leaf", "star": "gold", "pop": "leaf"},
	"swift_bramble": {"shot": "needle", "sheet": S, "dust": "cyan", "flash": "cyan", "star": "cyan"},
	"longthorn": {"shot": "spine", "sheet": S, "dust": "gold", "flash": "fire", "big": true, "star": "gold", "pop": "gold"},
	"bulb": {"shot": "seed", "sheet": S, "dust": "pink", "flash": "pink", "star": "pink", "splash": "pink"},
	"sun_bulb": {"shot": "sunseed", "sheet": S, "dust": "gold", "flash": "fire", "star": "gold", "pop": "gold"},
	"stone_bulb": {"shot": "crystal", "sheet": S, "dust": "cyan", "flash": "cyan", "star": "cyan", "pop": "cyan"},
	"ironbark": {"shot": "slug", "sheet": S, "dust": "wood", "flash": "fire", "big": true, "star": "gold", "pop": "fire"},
	"splinterbark": {"shot": "splinter", "sheet": S, "dust": "wood", "flash": "fire", "big": true, "star": "white", "pop": "gold", "splash": "wood"},
	"burlbark": {"shot": "burl", "sheet": S, "dust": "gold", "flash": "fire", "big": true, "boom": "fire"},
	"sporecaller": {"shot": "pod", "sheet": S, "dust": "gold", "star": "gold", "pop": "gold"},
	"puffcap": {"shot": "puff", "sheet": S, "dust": "cyan", "star": "cyan", "pop": "cyan"},
	"blightcap": {"shot": "blight", "sheet": S, "dust": "leaf", "star": "leaf", "pop": "leaf"},
	"heartwood": {"shot": "leaf", "sheet": S, "dust": "leaf", "star": "gold", "pop": "leaf"},
	"deeproot": {"shot": "rune", "sheet": S, "dust": "cyan", "star": "cyan", "pop": "cyan"},
	"bloomwood": {"shot": "petal", "sheet": S, "dust": "pink", "star": "pink", "pop": "pink"},
	"grave_bloom": {"shot": "rune", "sheet": S, "dust": "ice", "star": "ice", "pop": "ice"},
	"copyvine": {"shot": "leaf", "sheet": S, "dust": "leaf", "star": "leaf", "pop": "leaf"},
	"nightshade": {"cut": ["cut_plants", "night"], "big": true, "star": "purple", "dust": "purple"},
	"pollen_mother": {"shot": "pollen", "sheet": S, "dust": "gold", "flash": "fire", "star": "gold", "boom": "gold"},
	"elder_bloom": {"shot": "bloom", "sheet": S, "dust": "pink", "flash": "pink", "big": true, "boom": "pink"},
}
