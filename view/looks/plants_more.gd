extends RefCounted
## The same fields as view/looks/humans.gd, for the kinds drawn by tools/pixel/rich/plants_more.py.
const S := "shot_plants_more"
const LOOK := {
	"pitcher_pit": {"dust": "red", "star": "gold"},
	"gourd_roller": {"dust": "leather", "star": "gold", "boom": "fire"},
	"glass_bud": {"shot": "shard", "sheet": S, "dust": "cyan", "flash": "cyan", "star": "ice", "pop": "cyan"},
	"hush_moss": {"shot": "mote", "sheet": S, "dust": "leaf", "star": "leaf"},
	"twinbud": {"shot": "bud", "sheet": S, "dust": "pink", "star": "pink", "pop": "pink"},
	"bigbloom": {"shot": "heart", "sheet": S, "dust": "pink", "flash": "pink", "big": true, "boom": "pink"},
	"ember_poppy": {"shot": "ember", "sheet": S, "dust": "fire", "star": "fire", "pop": "fire"},
}
