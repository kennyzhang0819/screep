extends RefCounted
## The same fields as view/looks/humans.gd, for the zombies of a run against them, who wear the sheets of the old horde (SAME in view/rich.gd).
const C := "cut_beasts"
const LOOK := {
	"zombie": {"star": "leaf", "dust": "rot"},
	"zombie_runner": {"cut": [C, "claw"], "star": "white", "dust": "rot"},
	"zombie_slinger": {"sheet": "shot_beasts_heroes", "shot": "hook", "dust": "steel", "star": "white", "splash": "red"},
	"zombie_bloater": {"dust": "gold", "star": "gold", "pop": "gold", "splash": "gold", "burst": "gold"},
	"zombie_seer": {"sheet": "shot_beasts_heroes", "shot": "needle", "dust": "purple", "star": "purple", "pop": "purple"},
	"zombie_ghoul": {"cut": [C, "claw_red"], "star": "red", "dust": "purple"},
	"zombie_lurker": {"cut": [C, "claw_glow"], "star": "purple", "dust": "purple"},
	"zombie_caller": {"sheet": "shot_beasts_heroes", "shot": "toll", "dust": "purple", "star": "purple", "pop": "purple"},
	"zombie_brute": {"stomp": 0.8, "fists": true, "big": true, "star": "white", "dust": "rot"},
	"zombie_hexer": {"dust": "purple", "star": "purple"},
	"zombie_rotter": {"sheet": "shot_beasts_heroes", "shot": "needle", "dust": "gold", "star": "gold", "pop": "gold", "splash": "gold"},
	"zombie_hurler": {"stomp": 1.0, "fists": true, "big": true, "star": "white", "dust": "rot"},
	"zombie_shrieker": {"cut": [C, "claw_red"], "star": "red", "dust": "purple"},
	"zombie_doorman": {"star": "white", "dust": "rot"},
	"zombie_grave": {"dust": "rot", "star": "white"},
	"zombie_totem": {"dust": "rot", "star": "gold"},
	"zombie_alpha": {"stomp": 2.0, "fists": true, "big": true, "star": "gold", "dust": "rot"},
	"zombie_hulk": {"stomp": 1.8, "fists": true, "big": true, "star": "gold", "dust": "rot"},
	"zombie_gravemaw": {"stomp": 2.0, "cut": [C, "gore_red"], "big": true, "fists": true, "star": "red", "dust": "rot"},
}
