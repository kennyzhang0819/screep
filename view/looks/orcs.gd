extends RefCounted
## The same fields as view/looks/humans.gd, for the orcs of the forest. `wild`: which flame burns in his eye when the camp has gone wild (view/extras/orcs.gd).
const C := "cut_beasts"
const LOOK := {
	"orc_grunt": {"slash": "steel", "star": "white", "dust": "leather", "wild": "small"},
	"orc_spear": {"sheet": "shot_orcs", "shot": "spear", "dust": "leather", "star": "white", "splash": "red", "wild": "small"},
	"orc_shaman": {"sheet": "shot_orcs", "shot": "ember", "dust": "fire", "star": "fire", "pop": "fire", "wild": "small"},
	"orc_boar": {"cut": [C, "gore"], "star": "white", "dust": "leather", "wild": "small"},
	"orc_drum": {"star": "white", "dust": "leather", "wild": "small"},
	"orc_warlord": {"slash": "steel", "stomp": 1.6, "fists": true, "big": true, "star": "white", "dust": "stone", "wild": "big"},
}
