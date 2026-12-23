extends RefCounted
## Squad defense numbers: units, champions, turrets, effects, bugs and the round economy.
## Distances are in tiles, times in seconds, rates in attacks per second.

## A run: every round adds a random room on the nest side, up to ROUNDS. Between rounds the player
## picks one of DRAFT artifacts and sets it in the VAULT by VAULT artifact room, for the whole run.
const ROUNDS := 6
const DRAFT := 3
const VAULT := 3
const VAULT_GAP := 2 # cells of rock between the artifact room and the hive's yard
const FIRST_ARTIFACT := "mint" # every run starts with it; it pays the coins
const ARTIFACT_FILE := "res://data/squad/artifacts.json"
## Rounds get harder by sending more waves, never bigger waves or tougher bugs.
const WAVE_SIZE := 40 # bugs in every wave, whatever the round or the number of rooms
const WAVES := [5, 7, 9, 11, 13, 15] # waves by round
const WAVE_EVERY := 10.0 # seconds from one wave to the next, whether or not the last one is dead
const SPAWN_GAP := 0.05 # between bugs inside a wave
## Gacha: one pool of coins and one of chips, and every purchase is for every room. A coin rolls the
## basic gacha (each room gets its own random bundle, unseen until it lands) or is exchanged for a
## random number of chips. Chips roll a hero for each room or buy one of a troop for each room.
## Neither outlasts its round. Artifacts pay the coins.
## Chips paid as each build phase opens, by round, like the original's growing gas stipend.
const CHIPS_PER_ROUND := [250, 300, 625, 650, 1160, 1190]
## Base kinds a new player can roll; the rest are unlocked after runs (see docs/squad.md).
const STARTER := ["guard", "archer", "flamer", "medic", "warden"]
const UNLOCK_OFFER := 3 # locked kinds offered per unlock pick
const UNLOCK_EVERY := 2 # one more pick for every this many rounds survived
## A kind that drops in no unlocked bundle rolls as a bundle of its own: this many chips' worth of it.
const SOLO_BUNDLE := 900.0
const EXCHANGE := [500, 1500] # chips one coin exchanges for, inclusive
const HERO_COST := [500, 1000] # chips for a hero roll, a great hero roll
const HIVE_HP := 2500.0 # bugs that reach the hive stop and bite it; at 0 the run is lost
const HIVE_GUN := {"dmg": 22.5, "rate": 2.0, "range": 7.0, "splash": 1.2} # a splash cannon on the hive
const ROUND_RESETS := true # a cleared round wipes every unit, turret, squad effect, creep, coin and chip; false keeps them
const MERGE := 0 # three of a kind at one rank become one of the next; 0 keeps every body
const ALLY_POWER := 1.3 # every squad and turret hit; at 1.25 the scripted player falls in round 4 now that bugs cannot push units
const RANK_MULT := 1.8 # hp and damage per rank above the first
const CHARGE_ROUND := 5 # from this round bugs run faster and lunge at the first unit they meet
const CHARGE_SPEED := 0.35
## Casters whose ability has an `energy` cost pay with it instead of waiting out a long cooldown.
const ENERGY := {"max": 100.0, "start": 75.0, "regen": 4.0} # regen is a second, in the build phase too
const AIR_BITE := 1.0 # how close a flyer must be before a bug leaps at it, and only with nothing on the ground to bite
## Heavy bugs in each wave, by round; they take the place of plain ones.
const BRUTES := [1, 2, 3, 4, 5, 6]
const PICK := 1.5 # how close to the click a bug or ally must be for an ability aimed at one body
const BOUNCE := {"range": 3.0, "keep": 0.6} # how far a bouncing shot jumps, and the share of its damage it keeps
const CHARGE_TIME := 0.7 # seconds a unit's charge lasts at most
const CHARGE_STAY := 1.2 # and that it stays out fighting before it walks back to its post
const MINE_ARM := 0.8 # seconds before a dropped mine can go off
const MINE_TRIP := 0.7 # how close a bug sets it off
const LUNGE := {"range": 4.0, "speed": 2.4, "time": 0.45}
const FORMATION := 6.0 # a group no wider than this keeps its shape when sent past itself
const TURN := 17.4 # radians a second: units turn almost at once, as in classic RTS
## Wind-up before a hit by role; a move order during it cancels the attack (stutter step).
const WINDUP := {"melee": 0.12, "ranged": 0.1, "lob": 0.2}
const AGGRO := 1.7 # how close a squad body must be before a bug turns to fight it
const LEASH := 3.0 # an idle unit chases this far past its range
const SETTLE := 1.0 # an idle unit nudged less than this stays put instead of walking back
const SEPARATE := 0.5 # share of an overlap undone per tick: bodies ease apart over a few ticks
const PUSH_SPEED := 1.0 # a body is never pushed faster than this times its walking speed
const PACKING := 0.7 # how tightly a group that walked to one point fills the disc around it
const WALL_R := 0.48 # the part of a body rock always stops; under half a cell so any body fits a one-cell gap
const REPATH := 6 # ticks a unit keeps heading for the same corner before looking again
const LOOK := 6 # cells ahead a unit looks for the farthest one it can walk straight to
const GIVE_UP := 0.6 # seconds without getting closer before a moving unit stops where it is
const JAM := 4.0 # and this many when it is still farther than this many tiles away: a jam clears

## Crossing rooms (docs/squad.md): airlift, creep and tunnels, the root network, bark.
const CARRY_REACH := 0.5 # how close (past touching) a passenger and its transport must be to board
const CREEP_SPEED := 0.3 # beasts on creep walk this much faster
const CREEP_REGEN := 0.01 # and regrow this share of their max HP a second
const TUNNEL_SPEED := 6.0 # tiles a second underground for a unit of body r TUNNEL_R or smaller
const TUNNEL_R := 0.55 # bigger bodies tunnel slower, in proportion
const REGROW_TIME := 4.0 # seconds a plant is gone between withering and sprouting
const REGROW_CD := 20.0 # seconds before a plant can regrow again
const BARK_RATE := 0.1 # share of max bark regrown a second
const BARK_DELAY := 3.0 # seconds without being hit before bark regrows

## Turrets are built by builder units, sit on a floor cell, block bugs, can be broken and fall after their life.
const TURRETS := {
	"glue": {"hp": 300.0, "dmg": 8.0, "rate": 1.3, "range": 5.0, "slow": 0.5, "slow_time": 3.0},
	"flame": {"hp": 300.0, "dps": 30.0, "range": 2.5, "cone": 0.55},
	"mortar": {"hp": 300.0, "dmg": 60.0, "rate": 0.33, "range": 9.0, "min": 2.5, "splash": 1.5, "flight": 1.1},
	"lightning": {"hp": 300.0, "dmg": 110.0, "rate": 0.5, "range": 6.0},
	"autogun": {"hp": 200.0, "dmg": 13.0, "rate": 2.5, "range": 6.0}, # dropped by a hacker
	"laser": {"hp": 300.0, "dmg": 30.0, "rate": 1.0, "range": 4.0, "reach": 10.0, "width": 0.4},
}

## Squad-wide effects a bundle can carry; they last until the round ends and stack.
const EFFECTS := {
	"might": {"dmg": 0.2},
	"vigor": {"hp": 0.25},
	"haste": {"rate": 0.15},
	"renew": {"heal": 1.0}, # heals every unit to full once
}

## Room layouts live in ROOM_DIR, one JSON each: a name and rows of cells (see docs/squad.md).
## Every room's middle row sits on LANE_ROW; halls are 3 rows high and HALL cells long.
const ROOM_DIR := "res://data/squad/rooms/"
const LANE_H := 25
const LANE_ROW := 12
const HALL := 4
const YARD := 5 # the hive's yard is this many cells square
const NEST_YARD := Vector2i(24, 21) # the nest's: room for every bug of the biggest round at once, so none ever stack
## Built-in features: the character that marks them in a layout's rows, and their numbers.
const FEATURES := {
	"plinth": {"char": "P", "power": 1.5, "name": "Plinth", "emoji": "🏛️",
		"desc": "A builder's turret set here hits 50% harder\nand stands for the whole round."},
	"shrine": {"char": "S", "radius": 2.5, "heal": 0.04, "name": "Shrine", "emoji": "⛩️",
		"desc": "Heals units within 2.5 tiles by 4% of\ntheir health every second."},
	"high": {"char": "^", "range": 1.5, "name": "High ground", "emoji": "⛰️",
		"desc": "Ranged units standing here reach 1.5 tiles farther."},
	"sandbag": {"char": "=", "name": "Sandbags", "emoji": "🧱",
		"desc": "Bugs cannot cross. Units can stand on them."},
	"tar": {"char": "~", "slow": 0.4, "name": "Tar", "emoji": "🛢️",
		"desc": "Bugs wading through are 40% slower."},
}
## Feature name by its index in a sim's feature grid; 0 is plain floor.
const FEATURE_IDS := ["", "plinth", "shrine", "high", "sandbag", "tar"]

## Enemies (the zombie and its heavy kin): hp, dmg, rate, reach (how far past touching it hits), speed, r,
## weight (light or heavy), thrall (the unit it becomes when turned), armor (flat cut from every hit) and bonus, extra damage per bite against one weight. See docs/units/roles.md.
const BUGS := {
	"basic": {"hp": 150.0, "dmg": 16.0, "rate": 1.17, "reach": 0.1, "speed": 1.575, "r": 0.5, "weight": "light", "bonus": {"light": 4.0}, "thrall": "thrall"},
	"brute": {"hp": 520.0, "dmg": 40.0, "rate": 0.7, "reach": 0.2, "speed": 1.15, "r": 0.75, "weight": "heavy", "armor": 4.0, "thrall": "thrall_brute"},
}



## Units, variants, heroes and bundles live in one JSON file per pack under PACK_DIR (see docs/squad.md).
## They are read once, packs in file-name order, so lookups stay deterministic.
const PACK_DIR := "res://data/squad/packs/"
## Fields that JSON gives as floats but the rules count with.
const INTS := ["tier", "shop", "cost", "brood", "multi", "bounce"]

## Every unit kind (base, variant and hero) -> its stats, with "pack" and, for a variant, "from".
static var UNITS := {}
## Heroes by kind; tier 0 costs HERO_COST[0], tier 1 the other.
static var CHAMPIONS := {}
## Bundle name -> {from: first round, w: weight, units: {kind: n}, effects: [...], packs: [...]}.
static var BUNDLES := {}
## Chips for one troop bought for the room you are looking at.
static var SHOP := {}
## Pack id -> {name, blurb, icon, kinds}; PACK_IDS in load order.
static var PACKS := {}
static var PACK_IDS: Array = []
## Room layout id -> {name, rows, size}; ROOM_IDS sorted by id.
static var ROOMS := {}
static var ROOM_IDS: Array = []
static var _moded := {}
## Artifact id -> {name, desc, and what it does (keys summed by Squad.perk)}.
static var ARTIFACTS := {}


static func _static_init() -> void:
	load_packs()
	load_rooms()
	ARTIFACTS = JSON.parse_string(FileAccess.get_file_as_string(ARTIFACT_FILE))


static func load_rooms() -> void:
	ROOMS.clear()
	ROOM_IDS.clear()
	var files: Array = Array(DirAccess.get_files_at(ROOM_DIR)).filter(func(f: String) -> bool: return f.ends_with(".json"))
	files.sort()
	for f: String in files:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROOM_DIR + f))
		var rows: Array = data.rows
		ROOMS[f.get_basename()] = {"name": data.get("name", f.get_basename()), "rows": rows, "size": Vector2i(String(rows[0]).length(), rows.size())}
		ROOM_IDS.append(f.get_basename())


## Every base kind (not a variant, nor one only hatched by others) in load order: what unlocks are made of.
static func base_kinds() -> Array:
	return UNITS.keys().filter(func(k: String) -> bool: return not UNITS[k].has("from") and not UNITS[k].get("hatch", false))


## The base a kind is a path of, or the kind itself.
static func base_of(kind: String) -> String:
	return UNITS[kind].get("from", kind) if UNITS.has(kind) else kind


static func load_packs() -> void:
	UNITS.clear()
	CHAMPIONS.clear()
	BUNDLES.clear()
	SHOP.clear()
	PACKS.clear()
	PACK_IDS.clear()
	_moded.clear()
	var files: Array = Array(DirAccess.get_files_at(PACK_DIR)).filter(func(f: String) -> bool: return f.ends_with(".json"))
	files.sort()
	var variants := {}
	for f: String in files:
		var id := f.get_basename()
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PACK_DIR + f))
		PACK_IDS.append(id)
		PACKS[id] = {"name": data.get("name", id), "blurb": data.get("blurb", ""), "icon": data.get("icon", ""), "kinds": []}
		for kind: String in data.get("units", {}):
			var s: Dictionary = _ints(data.units[kind])
			s.pack = id
			UNITS[kind] = s
			PACKS[id].kinds.append(kind)
			if s.has("tier"):
				CHAMPIONS[kind] = s
			if s.has("shop"):
				SHOP[kind] = s.shop
		for kind: String in data.get("variants", {}):
			variants[kind] = [id, data.variants[kind]]
		for name: String in data.get("bundles", {}):
			var b: Dictionary = data.bundles[name].duplicate(true)
			b.from = int(b.get("from", 1))
			var counts := {}
			for k: String in b.get("units", {}):
				counts[k] = int(b.units[k])
			b.units = counts
			BUNDLES[name] = b
	for kind: String in variants:
		var v: Dictionary = variants[kind][1]
		var s := _merge(UNITS[v.from], v)
		s.erase("paths")
		s.erase("shop")
		s.pack = variants[kind][0]
		UNITS[kind] = _ints(s)
	for name: String in BUNDLES:
		var need: Array = []
		for k: String in BUNDLES[name].units:
			if not UNITS[k].pack in need:
				need.append(UNITS[k].pack)
		BUNDLES[name].packs = need


static func _ints(s: Dictionary) -> Dictionary:
	for k: String in INTS:
		if s.has(k):
			s[k] = int(s[k])
	return s


## `over` laid on `base`: nested dictionaries merge, null removes a key, and an ability with a
## different name replaces the old one whole.
static func _merge(base: Dictionary, over: Dictionary) -> Dictionary:
	var out := base.duplicate(true)
	for k: String in over:
		var v: Variant = over[k]
		if v == null:
			out.erase(k)
		elif v is Dictionary and out.get(k) is Dictionary and (v.get("name", "") == "" or v.get("name") == out[k].get("name")):
			out[k] = _merge(out[k], v)
		else:
			out[k] = v.duplicate(true) if v is Dictionary or v is Array else v
	return out


## A kind's stats; `moded` gives them with its mode (siege) switched on.
static func stats(kind: String, moded := false) -> Dictionary:
	if not moded:
		return UNITS[kind]
	if not _moded.has(kind):
		var s: Dictionary = UNITS[kind]
		_moded[kind] = _merge(s, s.mode.set) if s.has("mode") else s
	return _moded[kind]


## Whether a kind's mode is for resting: a fighter that stops fighting in it.
static func rests(kind: String) -> bool:
	return UNITS[kind].has("mode") and UNITS[kind].dmg > 0.0 and stats(kind, true).dmg <= 0.0


## How many times its damage a hit by `s` (a unit's stats) does to a body of `weight`.
static func edge(s: Dictionary, weight: String) -> float:
	var more: float = s.get("bonus", {}).get(weight, 0.0)
	return 1.0 + more / s.dmg if more > 0.0 and s.dmg > 0.0 else 1.0


## "active" (Q), "auto" (an ability the unit uses by itself), "mode", "passive" or "none".
static func ability_kind(kind: String) -> String:
	var s: Dictionary = UNITS[kind]
	if s.has("ability"):
		return "auto" if s.ability.get("auto", false) else "active"
	if s.has("mode"):
		return "mode"
	return "passive" if not s.get("passive", {}).is_empty() else "none"
