extends RefCounted
## The looks of a round's land (tools/maps/arenas.py): one ground, six arenas, in turn. What moves in them
## is drawn by view/ambience.gd; all of it is only for show.

const ALL := ["grove", "snow", "autumn", "strand", "desert", "inferno"]
const VOID := {"grove": Color("0a100b"), "snow": Color("0b1018"), "autumn": Color("120c0a"), "strand": Color("07141a"), "desert": Color("14100c"), "inferno": Color("0e0a0a")}
## The fog round each: the low bank's three tones and those of the clouds over it, dark to light.
const FOG := {
	"grove": ["18231f", "1f2d28", "283831", "2c3e37", "374b42", "445a4f"],
	"snow": ["2a3444", "343f51", "404d60", "47556a", "505f75", "5e6e84"],
	"autumn": ["2a1c17", "35241d", "422d24", "4a342a", "594036", "6a4e42"],
	"strand": ["1f363f", "2a434d", "36515c", "3f5b67", "4b6772", "5a7681"],
	"desert": ["4a3a2c", "574534", "65513d", "6e5944", "7b644d", "8a7259"],
	"inferno": ["1b1516", "241c1c", "2e2423", "312725", "3d302c", "493a34"],
}
## How fast and where to its fog drifts, in art pixels a second.
const WIND := {"grove": Vector2(2.0, 0.4), "snow": Vector2(4.0, 1.0), "autumn": Vector2(2.5, 0.5), "strand": Vector2(3.0, 0.3), "desert": Vector2(6.0, 0.6), "inferno": Vector2(2.0, -0.6)}
## What feet, wheels and blows stir up there, and the stones they throw: rows of the sheets of dust and puffs.
const DUST := {
	"grove": {"earth": "leather", "grit": "stone"},
	"snow": {"earth": "snow", "grit": "stone"},
	"autumn": {"earth": "leather", "grit": "stone"},
	"strand": {"earth": "sand", "grit": "stone"},
	"desert": {"earth": "sand", "grit": "leather"},
	"inferno": {"earth": "ash", "grit": "stone"},
}
## What drifts about: [what is drawn, how it moves (WAYS in view/ambience.gd), how many, their colours].
const DRIFTS := {
	"grove": [["dot", "firefly", 26, ["d9f08a", "b8dc78"]], ["leaf", "leaf", 9, ["6d9a4a", "8fae50"]]],
	"snow": [["dot", "snow", 260, ["eef7ff", "a9c0d2"]], ["puff", "puff", 14, ["dce9f2"]]],
	"autumn": [["leaf", "leaf", 44, ["d0752a", "b8481f", "d89a3a"]]],
	"strand": [["gull", "gull", 1, ["04121a"]]],
	"desert": [["sand", "sand", 46, ["cdb48c"]], ["devil", "devil", 1, ["d9c19a"]]],
	"inferno": [["dot", "ember", 30, ["c25a26", "94361a"]]],
}


static func of_round(n: int) -> String:
	return ALL[(n - 1) % ALL.size()]
