extends RefCounted
## The same fields as view/looks/humans.gd, for the kinds drawn by tools/pixel/rich/plants_bond.py and plants_grown.py.
const G := "bite_grown"
const LOOK := {
	"sapling": {"cut": ["cut_beasts", "claw"], "star": "leaf", "dust": "leaf"},
	"oldwood": {"cut": [G, "slam"], "big": true, "star": "white", "dust": "leather"},
	"snaptrap": {"cut": [G, "snap"], "star": "red", "dust": "red"},
	"maneater": {"cut": [G, "maw"], "big": true, "star": "red", "dust": "red"},
	"dewcup": {"shot": "dew", "sheet": "dew_bond", "dust": "cyan", "star": "ice", "pop": "cyan"},
	"bindweed": {"shot": "mote", "sheet": "shot_plants_more", "dust": "purple", "star": "purple", "pop": "purple"},
	"sunbloom": {"shot": "ember", "sheet": "shot_plants_more", "dust": "fire", "star": "gold", "pop": "fire"},
	"tangle_lily": {"shot": "puff", "sheet": "shot_plants_heroes", "dust": "orange", "star": "gold", "pop": "fire", "splash": "orange"},
	"grove_mother": {"cut": [G, "slam"], "big": true, "star": "ice", "dust": "leaf"},
}
