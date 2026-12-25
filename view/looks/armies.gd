extends RefCounted
## How a commander's troops strike, where that differs from the same kinds elsewhere: army -> kind -> look. The fields are
## those of view/looks/humans.gd, and `family` is the kind of blow (FAMILY in view/attacks.gd), `light` the colour a healer gives. An entry with a shot, a cut
## or a slash stands for the whole look; any other is laid over what the kind has. Every army has one light, so its shots
## have one colour (docs/missions/commanders.md).
const ICE_BOLT := {"shot": "bolt", "dust": "cyan", "flash": "cyan", "star": "cyan", "pop": "cyan"}
const ICE_SHELL := {"shot": "stunshell", "dust": "cyan", "flash": "cyan", "big": true, "boom": "cyan"}
const LAMP_SHOT := {"shot": "rayfire", "dust": "gold", "flash": "fire", "star": "gold", "pop": "gold"}
const LOOK := {
	"marshal": {
		"archer": {"family": "energy", "shot": "ray", "dust": "cyan", "flash": "cyan", "star": "cyan", "pop": "cyan"},
		"conscript": ICE_BOLT, "autogun": ICE_BOLT, "walker": {"shot": "bolt", "dust": "cyan", "flash": "cyan", "big": true, "star": "cyan", "pop": "cyan"},
		"guard": {"slash": "cyan", "star": "cyan", "dust": "cyan"},
		"flamer": {"family": "frost"}, "medic": {"light": "cyan"},
		"sapper": {"shot": "stunshell", "dust": "cyan", "flash": "cyan", "big": true, "star": "cyan", "pop": "cyan"},
		"howitzer": ICE_SHELL, "war_engine": ICE_SHELL, "mortar": ICE_SHELL,
	},
	"shepherd": {
		"wolf": {"star": "gold", "dust": "fire"}, "hatchling": {"star": "gold", "dust": "fire"},
		"rhino": {"star": "gold", "dust": "fire"}, "mammoth": {"star": "gold", "dust": "fire"}, "brood_matron": {"star": "gold", "dust": "fire"},
		"thrall": {"star": "gold", "dust": "fire"}, "nurse": {"light": "gold"},
	},
	"fence": {
		"sage": {"shot": "orb", "dust": "gold", "flash": "fire", "star": "gold", "pop": "gold"},
		"night_agent": LAMP_SHOT, "laser": LAMP_SHOT,
		"warden": {"slash": "orange", "big": true, "star": "gold", "dust": "gold"},
		"harpooner": {"dust": "gold"},
	},
}
