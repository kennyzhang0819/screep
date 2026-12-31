extends RefCounted
## Squad defense numbers: units, champions, turrets, effects, bugs and the round economy.
## Distances are in tiles, times in seconds, rates in attacks per second.

## A run: every round adds a random room on the nest side, up to ROUNDS. Between rounds the player
## picks one of DRAFT artifacts and sets it in the VAULT by VAULT artifact room, for the whole run.
const ROUNDS := 6
const TICK_HZ := 30 # how often the rules run; the view glides bodies between two ticks
const DT := 1.0 / TICK_HZ
static var RELICS := false # artifacts are shelved: no choice between rounds, no stands by the crystal (tests switch them on)
const RELIC_PAY := 1000 # chips a round in place of the first artifact's while they are shelved
const DRAFT := 3
const VAULT := 3
const VAULT_GAP := 2 # cells of floor between the artifact slots and the hive
const FIRST_ARTIFACT := "mint" # every run starts with it; it pays most of the chips
const ARTIFACT_FILE := "res://data/squad/artifacts.json"
## Rounds get harder by sending more waves, never bigger waves or tougher bugs.
const WAVE_SIZE := 40 # bugs in every wave, whatever the round or the number of rooms
const WAVES := [5, 7, 9, 11, 13, 15] # waves by round
const WAVE_EVERY := 10.0 # seconds from one wave to the next, whether or not the last one is dead
const SPAWN_GAP := 0.0125 # between bugs inside a wave: all of it is out in half a second
const SPAWN_WAIT := 0.2 # before looking again when the nest's yard is full
## Chips are the only money, and every purchase is for every room: a roll (each room gets its own random
## bundle, unseen until it lands), a hero for each room, or one of a troop on the menu for each.
const ROLL_COST := 1000
const CARRY := 0.5 # share of the unspent chips kept for the next round
## Chips paid as each build phase opens, by round, on top of what artifacts pay: with the Mint's 1,000 or RELIC_PAY that
## is 1,500 in round 1 and 500 more each round, 4,000 in round 6.
const CHIPS_PER_ROUND := [500, 1000, 1500, 2000, 2500, 3000]
## Base kinds a new player can roll; the rest are unlocked after runs (see docs/squad.md).
const STARTER := ["guard", "archer", "flamer", "medic", "warden"]
const UNLOCK_OFFER := 3 # locked kinds offered per unlock pick
const UNLOCK_EVERY := 2 # one more pick for every this many rounds survived
## A kind that drops in no unlocked bundle rolls as a bundle of its own: this many chips' worth of it.
const SOLO_BUNDLE := 900.0
## The unit menu: MENU random basic kinds, drawn as the run starts and kept until rerolled. Buying is
## the dear way to get exactly what you need: MARKUP times what a troop is worth (its `shop`).
const MENU := 10
const MARKUP := 2.5
const REROLL := 100 # chips for a run's first new menu; each one after costs this much more
const HERO_COST := [500, 1000] # chips for a hero roll, a great hero roll
const HIVE_HP := 2500.0 # bugs that reach the hive stop and bite it; at 0 the run is lost
const HIVE_GUN := {"dmg": 10.0, "rate": 1.5, "splash": 0.8, "speed": 30.0} # the crystal fires at whoever is nearest to reaching it, anywhere on the map
const ROUND_RESETS := true # a cleared round wipes every unit, turret and squad effect, and all but CARRY of the chips; false keeps them
const MERGE := 0 # three of a kind at one rank become one of the next; 0 keeps every body
const ALLY_POWER := 1.3 # every squad and turret hit; at 1.25 the scripted player falls in round 4 now that bugs cannot push units
const RANK_MULT := 1.8 # hp and damage per rank above the first
const CHARGE_ROUND := 5 # from this round bugs run faster and lunge at the first unit they meet
const CHARGE_SPEED := 0.35
## Casters whose ability has an `energy` cost pay with it instead of waiting out a long cooldown.
const ENERGY := {"max": 100.0, "start": 75.0, "regen": 4.0} # regen is a second, in the build phase too
const STEALTH := 0.5 # share of an attack that a unit with stealth does not take while it is undetected; spells are dealt in full
const AUTO := {"crowd": 3, "hurt": 0.7} # an ability fires by itself at this many zombies in its radius, or at an ally under this share of health
## What each wave holds besides plain zombies, by round: kind -> how many in the round's first and
## last wave. Later rounds are harder through new kinds, never through tougher ones (docs/enemies.md).
const HORDE := [
	{"slinger": [2, 4]},
	{"slinger": [3, 5], "runner": [6, 14], "brute": [0, 2]},
	{"slinger": [3, 5], "runner": [6, 10], "brute": [2, 4], "bloater": [1, 3]},
	{"slinger": [4, 6], "runner": [6, 10], "brute": [2, 4], "bloater": [2, 6], "seer": [1, 2]},
	{"slinger": [3, 5], "runner": [5, 7], "brute": [3, 4], "bloater": [2, 4], "seer": [1, 2], "ghoul": [3, 6], "caller": [1, 2]},
	{"slinger": [3, 5], "runner": [4, 5], "brute": [4, 6], "bloater": [2, 4], "seer": [1, 2], "ghoul": [4, 7], "caller": [1, 2], "hulk": [0, 2]},
]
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
const AGGRO := 5.0 # how close a squad body must be before a bug turns to fight it: a Zealot's scan range
const SORE := 3.0 # seconds a bug shot from farther than that goes after whoever shot it
const LEASH := 3.0 # an idle unit chases this far past its range
const SETTLE := 1.0 # an idle unit nudged less than this stays put instead of walking back
const SEPARATE := 0.5 # share of an overlap undone per tick: bodies ease apart over a few ticks
const PUSH_SPEED := 1.0 # a body is never pushed faster than this times its walking speed
const PACKING := 0.7 # how tightly a group that walked to one point fills the disc around it
const WALL_R := 0.48 # the part of a body rock always stops; under half a cell so any body fits a one-cell gap
const REPATH := 3 # ticks a unit keeps heading for the same corner before looking again
const LOOK := 6 # cells ahead a unit looks for the farthest one it can walk straight to
const ROUNDABOUTS := 6 # ways round held allies and turrets a unit tries on one order
const GIVE_UP := 0.6 # seconds without getting closer before a moving unit stops where it is
const JAM := 4.0 # and this many when it is still farther than this many tiles away: a jam clears

## Crossing rooms (docs/squad.md): airlift and tunnels. Then bark.
const CARRY_REACH := 0.5 # how close (past touching) a passenger and its transport must be to board
const TUNNEL_SPEED := 6.0 # tiles a second underground for a unit of body r TUNNEL_R or smaller
const TUNNEL_R := 0.55 # bigger bodies tunnel slower, in proportion
const BARK_RATE := 0.1 # share of its bark a plant gets back a second
const BARK_DELAY := 3.0 # seconds without being hit before it starts to

## Turrets are built by builder units, sit on a floor cell, block bugs, can be broken and fall after their life.
const TURRETS := {
	"glue": {"hp": 300.0, "dmg": 8.0, "rate": 1.3, "range": 5.0, "slow": 0.5, "slow_time": 3.0},
	"flame": {"hp": 300.0, "dps": 30.0, "range": 2.5, "cone": 0.55, "hits": "ground", "fire": true},
	"mortar": {"hp": 300.0, "dmg": 60.0, "rate": 0.33, "range": 9.0, "min": 2.5, "splash": 1.5, "flight": 1.1, "hits": "ground", "fire": true},
	"lightning": {"hp": 300.0, "dmg": 110.0, "rate": 0.5, "range": 6.0},
	"autogun": {"hp": 200.0, "dmg": 13.0, "rate": 2.5, "range": 6.0}, # dropped by a hacker
	"briar": {"hp": 260.0, "dmg": 18.0, "rate": 1.2, "range": 6.5}, # grown by a root smith
	"laser": {"hp": 300.0, "dmg": 30.0, "rate": 1.0, "range": 4.0, "reach": 10.0, "width": 0.4},
	"rocket": {"hp": 300.0, "dmg": 32.0, "rate": 0.8, "range": 9.0, "splash": 1.2}, # called down by a Drop Beacon
	"repair": {"hp": 300.0, "heal": 3.1, "range": 4.0}, # set up by an Ambulance
	"barricade": {"hp": 900.0, "range": 2.5, "hold": 2.0, "rate": 0.4, "r": 0.8}, # by a Barricader. Whoever is in range goes for it
	"stew": {"hp": 300.0, "heal": 6.0, "range": 3.0}, # a cook's pot
}

## Squad-wide effects a bundle can carry; they last until the round ends and stack.
const EFFECTS := {
	"might": {"dmg": 0.2},
	"vigor": {"hp": 0.25},
	"haste": {"rate": 0.15},
	"renew": {"heal": 1.0}, # heals every unit to full once
}

## Room layouts live in ROOM_DIR, one JSON each: a name and rows of cells, all ROOM_SIZE (see docs/squad.md).
const ROOM_DIR := "res://data/squad/rooms/"
const ROOM_SIZE := Vector2i(15, 11)
const HALL := 5 # halls are this many cells long, and as wide
const NEST_YARD := ROOM_SIZE # the nest's; what finds no room in it waits inside
## Where the rooms of a run sit in a grid of 3 by 3, from the base out along the bugs' way to the nest, which
## has the corner left. The first is the base's own room. Nobody lands in PASSAGES, the other corners.
const GRID := [Vector2i(1, 1), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(2, 1), Vector2i(2, 0), Vector2i(1, 0)]
const NEST_AT := Vector2i(0, 0)
const PASSAGES := [Vector2i(0, 2), Vector2i(2, 2), Vector2i(2, 0)]
const PLAIN_ROOM := "hall" # the layout of the base's room and the passages
## The crystal lengthens the reach of every shooter within `radius` tiles of it by `range`.
const AMPLIFY := {"radius": 6.0, "range": 7.0}
## Floor features: the character that marks them in a layout's rows, and their numbers. No layout
## of a run has any; only those in tests/fixtures do.
const FEATURES := {
	"plinth": {"char": "P", "power": 1.5, "name": "Plinth", "emoji": "🏛️",
		"desc": "Turrets here: {power}x damage, last all round."},
	"shrine": {"char": "S", "radius": 2.5, "heal": 0.04, "name": "Shrine", "emoji": "⛩️",
		"desc": "Units within {radius} tiles: +{heal%} health/s."},
	"high": {"char": "^", "range": 1.5, "name": "High ground", "emoji": "⛰️",
		"desc": "Ranged units here: +{range} range."},
	"sandbag": {"char": "=", "name": "Sandbags", "emoji": "🧱",
		"desc": "Enemies cannot cross."},
	"tar": {"char": "~", "slow": 0.4, "name": "Tar", "emoji": "🛢️",
		"desc": "Enemies: -{slow%} move speed."},
}
## Feature name by its index in a sim's feature grid; 0 is plain floor.
const FEATURE_IDS := ["", "plinth", "shrine", "high", "sandbag", "tar"]

## Enemies: hp, dmg, rate, reach (how far past touching it hits), speed, r, weight (light or heavy),
## thrall (the unit it becomes when turned), armor (flat cut from every hit) and bonus, extra damage per
## bite against one weight. `name`, `desc` (numbers filled in by view/words.gd) and `trick`, its card's
## last tag, are for the player. A match adds both sides' troops and buildings (M.enlist). The other keys are the tricks in sim/horde.gd; `air` flies over
## ground and rock. On the ground only a kind with `hooks` (how fast they fly) can touch a flyer.
static var BUGS := {
	"basic": {"name": "Zombie", "desc": "Walks up and bites. Light units take {bonus.light} more.",
		"hp": 150.0, "dmg": 16.0, "rate": 1.17, "reach": 0.1, "speed": 1.575, "r": 0.5, "weight": "light", "bonus": {"light": 4.0}, "thrall": "thrall"},
	"brute": {"name": "Brute", "trick": "Armored", "desc": "Slow and tough: its armor takes {armor} off every hit.",
		"hp": 520.0, "dmg": 40.0, "rate": 0.7, "reach": 0.2, "speed": 1.15, "r": 0.9, "weight": "heavy", "armor": 4.0, "thrall": "thrall_brute"},
	"slinger": {"name": "Slinger", "trick": "Hooks", "desc": "Throws hooks {reach} tiles, at ground troops and flyers.",
		"hp": 130.0, "dmg": 26.0, "rate": 0.8, "reach": 6.5, "speed": 1.5, "r": 0.5, "weight": "light", "thrall": "thrall", "hooks": 11.0},
	"runner": {"name": "Runner", "trick": "Fast", "desc": "Twice as fast as a zombie, with half the health.",
		"hp": 75.0, "dmg": 9.0, "rate": 2.0, "reach": 0.1, "speed": 3.4, "r": 0.4, "weight": "light", "thrall": "thrall"},
	"bloater": {"name": "Bloater", "trick": "Bursts", "desc": "Bursts when it dies or bites: {burst.dmg} damage to ground units within {burst.radius} tiles.",
		"hp": 240.0, "dmg": 1.0, "rate": 2.0, "reach": 0.1, "speed": 1.25, "r": 0.65, "weight": "light", "thrall": "thrall", "burst": {"radius": 1.6, "dmg": 90.0, "fuse": 0.25}},
	"seer": {"name": "Seer", "trick": "Detector", "desc": "Detects units with stealth within {sees} tiles.",
		"hp": 130.0, "dmg": 8.0, "rate": 1.0, "reach": 0.1, "speed": 1.5, "r": 0.5, "weight": "light", "thrall": "thrall", "sees": 5.0},
	"ghoul": {"name": "Ghoul", "trick": "Hunts shooters", "desc": "Flies over fighters to whoever shoots or heals, up to {hunts} tiles away.",
		"hp": 100.0, "dmg": 14.0, "rate": 1.2, "reach": 0.2, "speed": 2.4, "r": 0.45, "weight": "light", "thrall": "thrall", "air": true, "hunts": 5.0},
	"caller": {"name": "Gravecaller", "trick": "Raises dead", "desc": "Raises {raise.n} fallen light zombies every {raise.every} s, with {raise.hp%} of their health.",
		"hp": 170.0, "dmg": 8.0, "rate": 1.0, "reach": 0.1, "speed": 1.3, "r": 0.5, "weight": "light", "thrall": "thrall", "keeps": 5.0, "raise": {"n": 2, "every": 7.0, "reach": 5.0, "hp": 0.6, "time": 0.8}},
	"hulk": {"name": "Hulk", "trick": "Smashes", "desc": "Its fists hit every ground unit within {smash} tiles of the target.",
		"hp": 2400.0, "dmg": 80.0, "rate": 0.45, "reach": 0.4, "speed": 0.95, "r": 1.35, "weight": "heavy", "armor": 8.0, "thrall": "thrall_brute", "smash": 1.5},
	# Nobody sends these two now: they were the Lantern Road's.
	"gravemaw": {"name": "Gravemaw", "trick": "Smashes, raises", "desc": "Smashes every ground unit within {smash} tiles of its target, and raises {raise.n} fallen light zombies every {raise.every} s.",
		"mission": true, "hp": 9000.0, "dmg": 110.0, "rate": 0.45, "reach": 0.7, "speed": 0.9, "r": 1.8, "weight": "heavy", "armor": 6.0, "thrall": "thrall_brute", "smash": 2.2,
		"raise": {"n": 4, "every": 8.0, "reach": 7.0, "hp": 0.6, "time": 0.8}},
	"bell": {"name": "The Bell", "trick": "Tolls", "desc": "Stands still. As long as it tolls, the dead keep getting up round it.",
		"mission": true, "hp": 2600.0, "dmg": 0.0, "rate": 1.0, "reach": 0.1, "speed": 0.0, "r": 0.9, "weight": "heavy", "armor": 3.0, "thrall": "thrall_brute", "still": true},
}



## Units, variants, heroes and bundles live in one JSON file per pack under PACK_DIR (see docs/squad.md).
## They are read once, packs in file-name order, so lookups stay deterministic.
const PACK_DIR := "res://data/squad/packs/"
## Fields that JSON gives as floats but the rules count with.
const INTS := ["tier", "shop", "cost", "brood", "multi", "bounce"]

## Every unit kind (base, variant and hero) -> its stats, with "pack" and, for a variant, "from".
static var UNITS := {}
## Words the later pack files bring: ability or mode id -> {name, text}, and trait id -> its few words.
static var WORDS := {"abilities": {}, "traits": {}}
## Heroes by kind; tier 0 costs HERO_COST[0], tier 1 the other.
static var CHAMPIONS := {}
## Bundle name -> {from: first round, w: weight, units: {kind: n}, effects: [...], packs: [...]}.
static var BUNDLES := {}
## Chips a troop is worth, by kind; buying one costs price().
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
		load_room(ROOM_DIR + f)
		ROOM_IDS.append(f.get_basename())


## Reads one layout into ROOMS. Only those also in ROOM_IDS turn up in runs.
static func load_room(path: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var rows: Array = data.rows
	var id := path.get_file().get_basename()
	ROOMS[id] = {"name": data.get("name", id), "rows": rows, "size": Vector2i(String(rows[0]).length(), rows.size())}


## The kinds of zombie a run can send: those only missions send are left out.
static func run_bugs() -> Array:
	return BUGS.keys().filter(func(k: String) -> bool: return not BUGS[k].has("mission"))


## Every base kind (not a variant, nor one only hatched by others) in load order: what unlocks are made of.
static func base_kinds() -> Array:
	return UNITS.keys().filter(func(k: String) -> bool: return not UNITS[k].has("from") and not UNITS[k].get("hatch", false))


## The base a kind is a path of, or the kind itself.
static func base_of(kind: String) -> String:
	return UNITS[kind].get("from", kind) if UNITS.has(kind) else kind


## Chips to buy one of `kind` for every room.
static func price(kind: String) -> int:
	return roundi(SHOP[kind] * MARKUP)


## Whether a kind gets itself or others into another room: flyers (all transports but the bus), hoppers, long legs,
## diggers. None of these are for sale.
static func crosses(kind: String) -> bool:
	var s: Dictionary = UNITS[kind]
	return s.get("air", false) or s.get("ability", {}).get("name", "") in ["hop", "shade"] \
		or ["stride", "deep", "maw"].any(func(t: String) -> bool: return s.get("passive", {}).has(t))


## Every kind the unit menu may offer.
static func basics() -> Array:
	return SHOP.keys().filter(func(k: String) -> bool: return not CHAMPIONS.has(k) and not crosses(k))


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
		var id := f.get_slice(".", 0) # humans.json and humans.more.json are one pack
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PACK_DIR + f))
		if not PACKS.has(id):
			PACK_IDS.append(id)
			PACKS[id] = {"name": id, "blurb": "", "icon": "", "kinds": []}
		for k: String in ["name", "blurb", "icon"]:
			PACKS[id][k] = data.get(k, PACKS[id][k])
		for what: String in data.get("words", {}):
			WORDS[what].merge(data.words[what], true)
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
	for kind: String in UNITS: # with the rules of another, and what it says itself laid over them
		if UNITS[kind].has("like"):
			UNITS[kind] = _ints(_over(UNITS[UNITS[kind].like], UNITS[kind]))
	_first()
	for kind: String in variants:
		var v: Dictionary = variants[kind][1]
		var s := _over(UNITS[v.from], v)
		s.erase("paths")
		s.erase("shop")
		s.pack = variants[kind][0]
		UNITS[kind] = _ints(s)
	_first()
	for name: String in BUNDLES:
		var need: Array = []
		for k: String in BUNDLES[name].units:
			if not UNITS[k].pack in need:
				need.append(UNITS[k].pack)
		BUNDLES[name].packs = need


## What `v` changes about a unit.
static func _over(base: Dictionary, v: Dictionary) -> Dictionary:
	var s := _merge(base, v)
	if v.has("ability") != v.has("abilities"): # one form replaces the other
		s.erase("abilities" if v.has("ability") else "ability")
	return s


## A unit with a list of abilities has the first of them as its `ability` too, for whoever knows only one.
static func _first() -> void:
	for kind: String in UNITS:
		if not UNITS[kind].get("abilities", []).is_empty():
			UNITS[kind].ability = UNITS[kind].abilities[0]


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


## Whether an aura for `whom` is for a kind: "air", "melee", a weight or a pack.
static func is_for(whom: String, kind: String) -> bool:
	var s := stats(kind)
	return s.get("air", false) if whom == "air" else s.role == "melee" if whom == "melee" else whom in [s.get("weight", ""), s.get("pack", "")]


## The abilities of a unit with stats `s`: its list, or the one it has, or none.
static func spells(s: Dictionary) -> Array:
	return s.abilities if s.has("abilities") else [s.ability] if s.has("ability") else []


## Its ability of that name, {} without one.
static func spell(s: Dictionary, name: String) -> Dictionary:
	for a: Dictionary in spells(s):
		if a.name == name:
			return a
	return {}


static var _casters := {} # kind -> casts


## Whether a kind pays for an ability with energy.
static func casts(kind: String) -> bool:
	if not _casters.has(kind):
		_casters[kind] = spells(UNITS[kind]).any(func(a: Dictionary) -> bool: return float(a.get("energy", 0.0)) > 0.0)
	return _casters[kind]


static var _shams := {} # kind -> sham


## What a mirage of a kind is: its body and its weapon, without anything that would do something.
static func sham(kind: String) -> Dictionary:
	if not _shams.has(kind):
		var out := {}
		for k: String in ["name", "pack", "weight", "role", "air", "hits", "hp", "dmg", "rate", "range", "min", "speed", "r", "bark"]:
			if UNITS[kind].has(k):
				out[k] = UNITS[kind][k]
		_shams[kind] = out
	return _shams[kind]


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


## Whether a unit with stats `s` fights with a weapon of its own: not the unarmed, healers or transports.
static func armed(s: Dictionary) -> bool:
	return float(s.get("dmg", 0.0)) > 0.0 and s.role != "heal" and not s.has("carry")


## Whether that weapon can be aimed at a flyer (`air`) or at a body on the ground. All targeting asks
## this, and so does hits(): blades on the ground cannot reach flyers, nor can a unit with "hits": "ground".
static func can_hit(s: Dictionary, air: bool) -> bool:
	return armed(s) and (not air or s.get("hits", "") != "ground" and (s.role != "melee" or s.get("air", false)))


## Whether nothing this unit does with its weapon, splash and bursts included, touches a flyer.
static func grounded(s: Dictionary) -> bool:
	return s.get("hits", "") == "ground" or armed(s) and not can_hit(s, true)


## What a unit's attack can hit, in words; drones and a healer's sting reach everything.
static func hits(s: Dictionary) -> String:
	var p: Dictionary = s.get("passive", {})
	if p.has("crew"):
		return hits(stats(p.crew.kind))
	if s.role == "heal":
		return "Allies, ground and air" if p.has("sting") else "Allies"
	return "Ground and air" if p.has("drones") else reach_name(can_hit(s, false), can_hit(s, true))


static func reach_name(ground: bool, air: bool) -> String:
	return ("Ground and air" if air else "Ground") if ground else "Air" if air else "Nothing"


## "active" (Q), "auto" (an ability the unit uses by itself), "mode", "passive" or "none".
static func ability_kind(kind: String) -> String:
	var s: Dictionary = UNITS[kind]
	if s.has("ability"):
		return "auto" if s.ability.get("auto", false) else "active"
	if s.has("mode"):
		return "mode"
	return "passive" if not s.get("passive", {}).is_empty() else "none"
