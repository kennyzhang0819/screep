extends RefCounted
## The same fields as view/looks/humans.gd, for the kinds drawn by tools/pixel/rich/beasts_air.py.
const S := "shot_beasts_air"
const LOOK := {
	"moth": {"sheet": "spin_beasts_air", "spin": "larva", "dust": "gold", "star": "gold", "pop": "gold", "splash": "gold"},
	"mothling": {"cut": ["cut_beasts", "jaws"], "star": "gold", "dust": "gold"},
	"blightwing": {"sheet": S, "shot": "blight", "dust": "orange", "star": "gold", "pop": "fire", "splash": "orange"},
	"mosquito": {"cut": ["cut_beasts_air", "lash"], "sheet": S, "shot": "lance", "dust": "red", "star": "red", "pop": "red"},
}
