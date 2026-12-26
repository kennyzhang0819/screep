extends RefCounted
## Numbers of the missions: the commanders (data/commanders), the missions (data/missions) and the rules of
## the economy, the light and the horde that all of them share. Distances in tiles, times in seconds.

const D := preload("res://sim/squad_defs.gd")
const COMMANDER_DIR := "res://data/commanders/"
const MISSION_DIR := "res://data/missions/"
const MAP_DIR := "res://data/missions/maps/" # the land of each mission, written by tools/maps/
const COMMANDER_IDS := ["marshal", "shepherd", "fence", "stoker", "architect", "gardener"]
const FIRST_MISSION := "lantern_road"
## How many zombies come, by difficulty: a share of what the mission says.
const LEVELS := [{"name": "Casual", "horde": 0.6}, {"name": "Normal", "horde": 1.0}, {"name": "Hard", "horde": 1.45}]

# --- the town ---
## What brings in copper and oil by itself: `load` of it every `every` seconds. Every one there is makes the next `more`
## dearer. The commanders differ only in what theirs look like (`nodes` in data/commanders).
const NODES := {
	"copper": {"name": "Miner", "wide": 1, "hp": 160, "copper": 40, "more": 2, "time": 4, "load": 3, "every": 6.0},
	"oil": {"name": "Pump", "wide": 2, "hp": 360, "copper": 100, "more": 20, "time": 7, "load": 3, "every": 6.0},
}
const WIDE := {"core": 3, "hall": 3, "house": 2, "gun": 1} # cells across; the bigger, the fewer of them
const STURDY := {"hall": 1500, "house": 650} # their health
const FIRST_WAVE := 10.0 # seconds until the formation comes in for the first time
const CROWD := 0.15 # so many more of a kind come for every house of it past the first
const ARMY := 180 # troops at most: a wave that would make it more waits outside
const MAX_RANK := 3
const SCRAP := 0.6 # share of its price a building gives back when it is taken down; all of it while it is unfinished
const NEAR_ROAD := 1.7 # tiles round the Lantern's rails nothing may stand on
const PLACE_SNAP := 1.6 # tiles a building goes from the click when that spot is taken
const CORE_GUN := {"dmg": 28.0, "rate": 1.3, "range": 8.0, "splash": 0.8, "speed": 24.0} # the base shoots at whoever comes near

# --- light ---
const HEAL := {"after": 5.0, "share": 0.02} # troops in the light nobody has hurt for `after` seconds mend this share a second

# --- the horde ---
const WAKE := 6.5 # tiles at which a sleeper notices somebody
const DOZE := 4.0 # seconds with nobody to fight after which a camp that is back at its place sleeps again
const CLIMB := 0.06 # seconds between two zombies climbing out of one gate
const DAWN := 0.34 # share of its health a horde left over at dawn loses a second
const WARNED := 12.0 # seconds a raid is announced before it climbs out
const UPHILL := 1.0 # tiles farther a shooter reaches at whoever stands lower
const QUIET := 20.0 # seconds before dawn at which the last of a night's hordes has come up
const EXTRA := 0.25 # how much a night grows once the mission has run out of new ones
const CHARGE_NIGHT := 3 # from this night on, and in the last stand, zombies run faster and lunge as they do late in a run
const TOLL := 9.0 # seconds between two tolls of the Bell

# --- pods ---
const POD := 1.1 # seconds a pod takes to come down
const POD_HOLDS := 4 # small troops to a pod

static var COMMANDERS := {}
static var MISSIONS := {}


static func _static_init() -> void:
	for id: String in COMMANDER_IDS:
		var c: Dictionary = _whole(JSON.parse_string(FileAccess.get_file_as_string(COMMANDER_DIR + id + ".json")))
		c.id = id
		COMMANDERS[id] = c
		# Every building of his, by the kind it is or the unit it turns into, with `of` (core, node, house, hall or gun).
		# They are his alone: two commanders may both set up a mortar.
		c.buildings = {}
		_own(c, "core", c.core)
		for what: String in c.nodes:
			_own(c, "node", NODES[what].merged({"kind": c.nodes[what], "digs": what}))
		for of: String in ["house", "hall", "gun"]:
			for e: Dictionary in c[of + "s"]:
				_own(c, of, e)
	for f: String in DirAccess.get_files_at(MISSION_DIR):
		if f.ends_with(".json"):
			var m: Dictionary = _whole(JSON.parse_string(FileAccess.get_file_as_string(MISSION_DIR + f)))
			m.id = f.get_basename()
			m.merge(_whole(JSON.parse_string(FileAccess.get_file_as_string(MAP_DIR + m.map + ".json"))))
			MISSIONS[m.id] = m


static func _own(who: Dictionary, of: String, e: Dictionary) -> void:
	var b := e.merged({"of": of, "wide": WIDE.get(of, 1), "copper": 0, "oil": 0, "more": 0})
	if STURDY.has(of):
		b.merge({"hp": STURDY[of]})
	if of == "hall":
		b.max = 1
	b.r = b.wide * 0.5 + 0.05 if b.wide > 1 else 0.45
	who.buildings[b.get("kind", b.get("unit"))] = b


## JSON gives every number as a float. Those under these keys are counted with, so they become ints, all the way
## down; the rest stay as they are, or a whole number of seconds would divide like an int.
static func _whole(v: Variant, key := "") -> Variant:
	const COUNTED := ["copper", "oil", "more", "n", "max", "size", "levels", "day", "leg", "home", "units", "souls", "light", "heavy", "mix", "ranks", "beds", "up", "slot"]
	if v is Dictionary:
		for k: String in v:
			v[k] = _whole(v[k], k if not (key in ["units", "mix"] and not v[k] is Dictionary) else key)
		return v
	if v is Array:
		for i in v.size():
			v[i] = _whole(v[i], key)
		return v
	return int(v) if v is float and key in COUNTED and v == floorf(v) else v


## The entry of a kind in a commander's roster, or {}.
static func roster(who: Dictionary, kind: String) -> Dictionary:
	for r: Dictionary in who.roster:
		if r.kind == kind:
			return r
	return {}


## What a commander calls a kind: his `names` hold those that go by another name in his army.
static func name_of(who: Dictionary, kind: String) -> String:
	return who.get("names", {}).get(kind, D.UNITS[kind].name)


## The entry of a building of a commander's, by the kind it is or the unit it turns into, or {}.
static func setup(who: Dictionary, kind: String) -> Dictionary:
	return who.buildings.get(kind, {})


## The kinds of one sort (node, house, hall, gun) a commander can set up, in the order of their buttons.
static func setups(who: Dictionary, of: String) -> Array:
	return who.buildings.keys().filter(func(k: String) -> bool: return who.buildings[k].of == of)


static func upgrade(who: Dictionary, id: String) -> Dictionary:
	for u: Dictionary in who.upgrades:
		if u.id == id:
			return u
	return {}
