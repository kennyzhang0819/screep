extends RefCounted
## The same fields as view/looks/humans.gd, for the kinds drawn by tools/pixel/rich/plants_heroes.py.
const S := "shot_plants_heroes"
const LOOK := {
	"recall_lotus": {"shot": "mote", "sheet": S, "dust": "gold", "flash": "fire", "star": "gold", "pop": "gold"},
	"discord_lily": {"shot": "puff", "sheet": S, "dust": "orange", "star": "gold", "pop": "fire", "splash": "orange"},
	"briar": {"shot": "barb", "sheet": S, "dust": "leaf", "flash": "leaf", "star": "gold", "pop": "leaf"},
	"root_smith": {"stomp": 0.9, "big": true, "star": "gold", "dust": "gold"},
	"blight_lord": {"cut": ["cut_plants_heroes", "blight"], "big": true, "star": "red", "dust": "red"},
}
