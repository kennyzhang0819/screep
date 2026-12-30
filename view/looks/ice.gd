extends RefCounted
## The same fields as view/looks/humans.gd, for the hunters from under the ice. `breaks`: how much ice flies when it dies, in tiles across; `pulls`:
## what drifts to its lamp, for the one that drags (view/extras/ice.gd).
const LOOK := {
	"ice_picker": {"slash": "steel", "dust": "ice", "star": "ice", "breaks": 0.6},
	"ice_lampling": {"dust": "pink", "star": "fire", "pop": "fire", "breaks": 0.5},
	"ice_lancer": {"stomp": 1.0, "fists": true, "big": true, "dust": "ice", "star": "ice", "breaks": 1.1},
	"ice_ray": {"sheet": "shot_ice", "shot": "lump", "dust": "ice", "star": "ice", "pop": "ice", "burst": "ice", "breaks": 0.8},
	"ice_lantern": {"dust": "ice", "star": "fire", "breaks": 1.4},
	"ice_hunter": {"stomp": 2.2, "fists": true, "big": true, "dust": "ice", "star": "ice", "breaks": 3.0, "pulls": ["fire", "pink"]},
}
