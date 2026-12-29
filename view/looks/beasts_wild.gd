extends RefCounted
## The same fields as view/looks/humans.gd, for the kinds drawn by tools/pixel/rich/beasts_wild.py and beasts_brood.py.
const C := "cut_beasts"
const LOOK := {
	"carrion_rat": {"cut": [C, "jaws"], "star": "gold", "dust": "red"},
	"clutch_spider": {"sheet": "silk_brood", "shot": "silk", "dust": "white", "star": "white", "pop": "white"},
	"spiderling": {"cut": [C, "jaws"], "star": "gold", "dust": "gold"},
	"pangolin": {"cut": [C, "claw_big"], "star": "white", "dust": "leather"},
	"mind_leech": {"cut": [C, "jaws"], "star": "red", "dust": "red"},
	"blowfly": {"sheet": "shot_wild", "shot": "maggots", "dust": "gold", "star": "gold", "pop": "gold", "splash": "gold"},
	"maggot": {"cut": [C, "jaws"], "star": "gold", "dust": "gold"},
	"antlion": {"cut": [C, "jaws_big"], "big": true, "star": "white", "dust": "leather"},
	"locust": {"cut": [C, "jaws"], "star": "gold", "dust": "gold"},
}
