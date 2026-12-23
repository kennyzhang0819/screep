extends RefCounted
## The same fields as view/looks/humans.gd, for the kinds drawn by tools/pixel/rich/beasts_heroes.py.
const S := "shot_beasts_heroes"
const C := "cut_beasts"
const LOOK := {
	"devourer": {"cut": [C, "jaws_big"], "big": true, "star": "red", "dust": "red"},
	"devourer_slinger": {"sheet": S, "shot": "hook", "dust": "steel", "star": "white", "splash": "red"},
	"devourer_spitter": {"sheet": "shot_beasts", "shot": "bile", "dust": "gold", "burst": "gold"},
	"flesh_tailor": {"sheet": S, "shot": "needle", "dust": "red", "star": "white"},
	"husk_shepherd": {"sheet": S, "shot": "toll", "dust": "gold", "star": "gold", "pop": "gold"},
	"brood_matron": {"cut": [C, "claw_big"], "big": true, "star": "red", "dust": "red"},
}
