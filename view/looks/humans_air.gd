extends RefCounted
## The same fields as view/looks/humans.gd, for the kinds drawn by tools/pixel/rich/humans_air.py.
const S := "shot_humans_air"
const LOOK := {
	"skyhawk": {"sheet": S, "shot": "missile", "dust": "fire", "flash": "fire", "star": "gold", "pop": "fire",
		"s": {"sheet": "shot", "shot": "bullet", "dust": "orange", "casing": true}},
	"bomber": {"sheet": S, "shot": "heavybolt", "dust": "cyan", "flash": "cyan", "big": true, "star": "cyan", "pop": "cyan"},
	"chopper": {"sheet": S, "shot": "squib", "dust": "orange", "flash": "fire", "boom": "fire"},
	"cruiser": {"sheet": S, "shot": "lance", "dust": "red", "flash": "red", "star": "red", "pop": "red"},
}
