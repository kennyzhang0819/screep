extends RefCounted
## Numbers of a match between two commanders: the commanders (data/commanders), the land (data/missions) and the rules of
## the economy both sides share. Distances in tiles, times in seconds.

const D := preload("res://sim/squad_defs.gd")
const COMMANDER_DIR := "res://data/commanders/"
const MISSION_DIR := "res://data/missions/"
const MAP_DIR := "res://data/missions/maps/" # the land of each, written by tools/maps/
const COMMANDER_IDS := ["marshal", "shepherd", "fence", "stoker", "architect", "gardener"]
const FIRST_MISSION := "lane"
## Whether the player may command troops. Off: they march, fight and cast by themselves (mission_auto.gd), and the view
## selects only buildings. All the orders are still there behind it.
static var MICRO := false

# --- the town ---
## There is one money, copper, and it comes in as one lump every PAYDAY seconds: BASE for nothing, `pays` for every miner and
## pump, a copper for every PER that was paid for a house, and HOLD for whoever holds the middle of the land.
const PAYDAY := 15.0
const WAVE := 2 # paydays from one wave setting out to the next
const BASE := 45
const PER := 25
const HOLD := 20
const BOUNTY := 0.2 # copper for a fallen enemy, for every second his house took to make him
const FALLEN := 120 # and for a bunker
## What tiers cost, bought once each: they open the stronger troops of every house, and bring in nothing.
const TIERS := {2: 300, 3: 700}
## What only brings in money. Every one there is makes the next `more` dearer. The commanders differ only in what theirs look
## like (`nodes` in data/commanders).
const NODES := {
	"miner": {"name": "Miner", "wide": 1, "hp": 160, "copper": 50, "more": 3, "time": 4, "pays": 3},
	"pump": {"name": "Pump", "wide": 2, "hp": 360, "copper": 150, "more": 75, "max": 4, "time": 8, "pays": 11},
}
const WIDE := {"core": 3, "bunker": 3, "house": 2} # cells across
const HOUSE_HP := 1500
const ARMY := 80 # troops at most: a house whose next one would make it more waits
const SCRAP := 0.6 # share of its price a building gives back when it is taken down; all of it while it is unfinished
const PLACE_SNAP := 1.6 # tiles a building goes from the click when that spot is taken
const CORE_GUN := {"dmg": 70.0, "rate": 1.6, "range": 17.0, "splash": 1.0, "speed": 30.0} # the base covers most of its own ground: whoever is pushed back can build again
## Two bunkers stand before the line on either side of the road: the last defence, and a prize for whoever breaks one.
const BUNKER := {"hp": 6000.0, "dmg": 45.0, "rate": 1.5, "range": 9.0, "splash": 0.8, "speed": 30.0}
## From LATE seconds on a base whose side does not hold the middle loses DRAIN health a second, and as much again every WORSE
## seconds: two even armies cannot keep a match going past 25 minutes.
const LATE := 900.0
const DRAIN := 20.0
const WORSE := 240.0
const SPOTTED := 2.5 # tiles from an enemy at which one with stealth is detected

static var COMMANDERS := {}
static var MISSIONS := {}


static func _static_init() -> void:
	for id: String in COMMANDER_IDS:
		var c: Dictionary = _whole(JSON.parse_string(FileAccess.get_file_as_string(COMMANDER_DIR + id + ".json")))
		c.id = id
		COMMANDERS[id] = c
		# Every building of his by its kind, with `of` (core, bunker, node or house).
		c.buildings = {}
		_own(c, "core", c.core)
		for what: String in c.nodes:
			_own(c, "node", NODES[what].merged({"kind": c.nodes[what]}))
		_own(c, "bunker", c.bunker.merged({"hp": BUNKER.hp}))
		for e: Dictionary in c.houses:
			_own(c, "house", e)
	for f: String in DirAccess.get_files_at(MISSION_DIR):
		if f.ends_with(".json"):
			var m: Dictionary = _whole(JSON.parse_string(FileAccess.get_file_as_string(MISSION_DIR + f)))
			m.id = f.get_basename()
			m.merge(_whole(JSON.parse_string(FileAccess.get_file_as_string(MAP_DIR + m.map + ".json"))))
			MISSIONS[m.id] = m


static func _own(who: Dictionary, of: String, e: Dictionary) -> void:
	var b := e.merged({"of": of, "wide": WIDE.get(of, 1), "copper": 0, "more": 0})
	if of == "house":
		b.hp = HOUSE_HP
	b.r = b.wide * 0.5 + 0.05 if b.wide > 1 else 0.45
	who.buildings[b.kind] = b


## JSON gives every number as a float. Those under these keys are counted with, so they become ints, all the way
## down; the rest stay as they are, or a whole number of seconds would divide like an int.
static func _whole(v: Variant, key := "") -> Variant:
	const COUNTED := ["copper", "more", "max", "size", "ranks", "line", "tier"]
	if v is Dictionary:
		for k: String in v:
			v[k] = _whole(v[k], k)
		return v
	if v is Array:
		for i in v.size():
			v[i] = _whole(v[i], key)
		return v
	return int(v) if v is float and key in COUNTED and v == floorf(v) else v


## Everything one side can field, as the other side's sim sees it: an entry in D.BUGS, where the squad's rules look up
## whoever is fought. A body keeps its armor to itself (Mission._hurt_bug), so none is written here.
static func enlist() -> void:
	if D.BUGS.has("citadel"):
		return
	for k: String in D.UNITS:
		var s: Dictionary = D.UNITS[k]
		D.BUGS[k] = {"name": s.get("name", k), "desc": "", "mission": true, "hp": float(s.hp), "dmg": float(s.dmg), "rate": float(s.rate), "reach": float(s.range), "speed": float(s.speed),
			"r": float(s.r), "weight": s.get("weight", "light"), "thrall": "thrall" if s.get("weight", "light") == "light" else "thrall_brute"}
		if s.get("air", false):
			D.BUGS[k].air = true
	var still := {"desc": "", "mission": true, "hp": 1.0, "dmg": 0.0, "rate": 1.0, "reach": 0.0, "speed": 0.0, "weight": "heavy", "thrall": "thrall_brute", "still": true}
	for k: String in D.TURRETS:
		D.BUGS[k] = still.merged({"name": k.capitalize(), "r": D.TURRETS[k].get("r", 0.45)})
	D.BUGS.stone = still.merged({"name": "Wall", "r": 0.32})
	for id: String in COMMANDER_IDS:
		for k: String in COMMANDERS[id].buildings:
			D.BUGS[k] = still.merged({"name": COMMANDERS[id].buildings[k].name, "r": COMMANDERS[id].buildings[k].r})


## The entry of a kind in a commander's roster, or {}.
static func roster(who: Dictionary, kind: String) -> Dictionary:
	for r: Dictionary in who.roster:
		if r.kind == kind:
			return r
	return {}


## How many of a kind a house sends at once: the small come in litters.
static func litter(who: Dictionary, kind: String) -> int:
	return 1 if who.has("gang") else int(D.UNITS[kind].get("brood", 1))


## What a commander calls a kind: his `names` hold those that go by another name in his army.
static func name_of(who: Dictionary, kind: String) -> String:
	return who.get("names", {}).get(kind, D.UNITS[kind].name)


## The entry of a building of a commander's, or {}.
static func setup(who: Dictionary, kind: String) -> Dictionary:
	return who.buildings.get(kind, {})


## The kinds of one sort (node or house) a commander can set up, in the order of their buttons.
static func setups(who: Dictionary, of: String) -> Array:
	return who.buildings.keys().filter(func(k: String) -> bool: return who.buildings[k].of == of)
