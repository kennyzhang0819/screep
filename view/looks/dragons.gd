extends RefCounted
## The same fields as view/looks/humans.gd, for the dragons of the inferno (view/extras/dragons.gd has the rest of what they do).
const C := "cut_beasts"
const LOOK := {
	"dragon_whelp": {"cut": [C, "gore"], "star": "fire", "dust": "fire"},
	"dragon_drake": {"star": "fire", "dust": "fire"},
	"dragon_wyvern": {"cut": [C, "claw_glow"], "star": "white", "dust": "stone"},
	"dragon_nest": {"dust": "stone", "star": "fire"},
	"dragon_horn": {"stomp": 0.9, "fists": true, "big": true, "star": "white", "dust": "stone"},
	"dragon_near": {"stomp": 1.6, "fists": true, "big": true, "star": "fire", "dust": "stone"},
	"dragon_far": {"sheet": "shot_dragons", "shot": "fire", "dust": "fire", "boom": "fire", "flash": "fire"},
}
