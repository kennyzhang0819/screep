extends RefCounted
## The same fields as view/looks/humans.gd, for the kinds drawn by tools/pixel/rich/plants_air.py.
## The beams (dew_lens, snapvine) and seed_gate's gate only give their colours.
const S := "shot_plants_air"
const LOOK := {
	"kite_bloom": {"shot": "twin", "sheet": S, "dust": "ice", "flash": "cyan", "star": "ice", "pop": "ice"},
	"dew_lens": {"dust": "cyan", "flash": "cyan", "star": "cyan", "pop": "cyan"},
	"snapvine": {"dust": "red", "flash": "red", "star": "red", "pop": "red"},
	"seed_gate": {"dust": "cyan", "star": "cyan", "pop": "cyan"},
	"storm_lotus": {"shot": "storm", "sheet": "storm_plants", "dust": "ice", "flash": "cyan", "big": true, "star": "ice", "pop": "ice", "arc": true},
	"canopy_ark": {"shot": "star", "sheet": S, "dust": "cyan", "flash": "cyan", "big": true, "star": "cyan", "pop": "gold"},
}
