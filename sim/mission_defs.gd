extends RefCounted
## Numbers of the missions: the commanders (data/commanders), the missions (data/missions) and the rules of
## the economy, the light and the horde that all of them share. Distances in tiles, times in seconds.

const D := preload("res://sim/squad_defs.gd")
const COMMANDER_DIR := "res://data/commanders/"
const MISSION_DIR := "res://data/missions/"
const MAP_DIR := "res://data/missions/maps/" # the land of each mission, written by tools/maps/
const COMMANDER_IDS := ["marshal", "shepherd", "fence"]
const FIRST_MISSION := "lantern_road"
## How many zombies come, by difficulty: a share of what the mission says.
const LEVELS := [{"name": "Casual", "horde": 0.6}, {"name": "Normal", "horde": 1.0}, {"name": "Hard", "horde": 1.45}]

# --- the economy ---
const LOAD := {"chips": 5, "oil": 4} # what a worker carries home
const DIG := {"chips": 2.1, "oil": 1.6} # seconds at a seam; one worker digs at a time
const CREW := {"chips": 2, "oil": 3} # workers a seam or a well keeps busy
const QUEUE := 5 # troops waiting in one building at most
const MEND := 0.02 # share of its health a worker gives back a second to what it mends
const SCRAP := 0.6 # share of its price a building gives back when it is taken down; all of it while it is unfinished
const LOOK_FOR := 5.0 # tiles at which a parked worker sees something to mend
const NEAR_ROAD := 1.7 # tiles round the Lantern's rails nothing may stand on
const PLACE_SNAP := 2.2 # tiles a building goes from the click when that spot is taken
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
## Every building a commander can own: kind -> its entry, with `of` (core, works, lab or gun) and whose it is.
static var BUILDINGS := {}


static func _static_init() -> void:
	for id: String in COMMANDER_IDS:
		var c: Dictionary = _whole(JSON.parse_string(FileAccess.get_file_as_string(COMMANDER_DIR + id + ".json")))
		c.id = id
		COMMANDERS[id] = c
		BUILDINGS[c.core.kind] = c.core.merged({"of": "core", "whose": id, "wide": 3})
		BUILDINGS[c.works.kind] = c.works.merged({"of": "works", "whose": id, "wide": 2})
		BUILDINGS[c.lab.kind] = c.lab.merged({"of": "lab", "whose": id, "wide": 2})
		for g: Dictionary in c.guns:
			BUILDINGS[g.get("kind", g.get("unit"))] = g.merged({"of": "gun", "whose": id, "wide": 1})
	for f: String in DirAccess.get_files_at(MISSION_DIR):
		if f.ends_with(".json"):
			var m: Dictionary = _whole(JSON.parse_string(FileAccess.get_file_as_string(MISSION_DIR + f)))
			m.id = f.get_basename()
			m.merge(_whole(JSON.parse_string(FileAccess.get_file_as_string(MAP_DIR + m.map + ".json"))))
			MISSIONS[m.id] = m


## JSON gives every number as a float. Those under these keys are counted with, so they become ints, all the way
## down; the rest stay as they are, or a whole number of seconds would divide like an int.
static func _whole(v: Variant, key := "") -> Variant:
	const COUNTED := ["chips", "oil", "n", "max", "size", "levels", "day", "leg", "home", "slots", "workers", "pumping", "units", "litter", "souls", "light", "heavy", "field", "mix"]
	if v is Dictionary:
		for k: String in v:
			v[k] = _whole(v[k], k if not (key in ["units", "litter", "mix"] and not v[k] is Dictionary) else key)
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


## The entry of a building or gun a commander can set up, by the kind it is or the unit it turns into.
static func setup(who: Dictionary, kind: String) -> Dictionary:
	return BUILDINGS[kind] if BUILDINGS.has(kind) and BUILDINGS[kind].whose == who.id else {}


## Everything a commander's workers can set up, in the order of their buttons.
static func setups(who: Dictionary) -> Array:
	var out: Array = [who.works.kind] if who.works.max > 1 else []
	out.append(who.lab.kind)
	return out + who.guns.map(func(g: Dictionary) -> String: return g.get("kind", g.get("unit")))


static func upgrade(who: Dictionary, id: String) -> Dictionary:
	for u: Dictionary in who.upgrades:
		if u.id == id:
			return u
	return {}
