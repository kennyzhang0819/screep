extends RefCounted
## Numbers of a rounds run (docs/rounds.md): the shared pool of houses (data/rounds/houses.json), the commanders, who are
## one rule each (data/rounds/commanders.json), and the money. Times in seconds.

const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")

const VERSION := 2 # of the rules: a saved town of another version is not fought
const WINS := 10 # that end a run well
const LIVES := 5
const FIGHT := 90.0 # then whoever holds the middle has won
const LAND := "arena"
const WAVE := 15.0 # from one wave to the next, the first at once, for both sides
const WAVES := 6

const COLS := 4 # of plots, the last one is the front of the formation
const ROWS := 4
const SHOP := 5 # houses on offer
const REROLL := 1
const INCOME := [7, 8, 9, 10, 11, 12] # by round, the last one from there on
const PRICE := {1: 3, 2: 4, 3: 6} # by the tier of a house
const TIER_COST := {2: 6, 3: 9} # each a copper cheaper for every round the tier before has stood
const MERGE := 3
const LEVELS := 3
const KIN := 0.25 # more units for every neighbour of the same faction
const VETERAN := "" # the only choice of a kind without variants: itself, a rank up

const HOUSE_HP := 700.0
## Strong enough that one lost clash does not lose the fight.
const CORE_HP := 9000.0
const TOWER_HP := 5000.0
const GUN := {"dmg": 70.0, "rate": 1.6, "range": 8.0, "splash": 1.2, "speed": 30.0}
const TOWER_GUN := {"dmg": 50.0, "rate": 1.5, "range": 8.0, "splash": 1.0, "speed": 30.0}
const TOWERS := {"citadel": "armory", "warren": "bone_altar", "vault": "chop_shop", "kiln": "bellows", "first_light": "lattice", "mother_tree": "bower"} # what goes with which base
const HERO_BACK := 25.0 # and then with the next wave
const UPSET := 4.5 # tiles behind the enemy's tower where those who dig come up

static var HOUSES := {} # base kind -> {house, tier, wave: units it sends each wave}
static var COMMANDERS := {}


static func _static_init() -> void:
	HOUSES = _read("res://data/rounds/houses.json")
	COMMANDERS = _read("res://data/rounds/commanders.json")
	for k: String in HOUSES:
		HOUSES[k].tier = int(HOUSES[k].tier)
	for id: String in COMMANDERS:
		var c: Dictionary = COMMANDERS[id]
		c.key = id
		c.id = "rounds_" + id # not a match's commander, whose army would be dressed as his
		for k: String in ["merge", "plots", "hoard"]:
			if c.has(k):
				c[k] = int(c[k])
		_furnish(c)


static func _read(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


## What a side of a match (sim/mission.gd) looks up about its commander.
static func _furnish(c: Dictionary) -> void:
	c.title = c.bends
	c.names = {}
	c.houses = []
	c.nodes = {}
	c.start = {"copper": 0}
	c.gun = GUN
	c.tower_gun = TOWER_GUN
	c.bunker = {"kind": TOWERS[c.core]}
	c.roster = []
	c.buildings = {c.core: {"kind": c.core, "name": "Base", "of": "core", "wide": M.WIDE.core, "hp": CORE_HP, "r": M.WIDE.core * 0.5 + 0.05}}
	c.buildings[c.bunker.kind] = {"kind": c.bunker.kind, "name": "Tower", "of": "bunker", "wide": M.WIDE.bunker, "hp": TOWER_HP, "r": M.WIDE.bunker * 0.5 + 0.05}
	c.core = {"kind": c.core}
	for k: String in HOUSES:
		var h: Dictionary = HOUSES[k]
		c.buildings[h.house] = {"kind": h.house, "name": h.house.capitalize(), "of": "house", "wide": M.WIDE.house, "hp": HOUSE_HP, "r": M.WIDE.house * 0.5 + 0.05, "makes": []}
		for made: String in [k] + variants(k):
			c.roster.append({"kind": made, "tier": 1, "every": WAVE})
	if c.has("hero"):
		c.hero.merge({"back": HERO_BACK, "levels": []})


## The two ways a house of this kind can go when it merges.
static func variants(kind: String) -> Array:
	return D.UNITS[kind].get("paths", [])


static func plots(who: Dictionary) -> int:
	return who.get("plots", COLS * ROWS)


static func merge(who: Dictionary) -> int:
	return who.get("merge", MERGE)


static func income(round: int) -> int:
	return INCOME[mini(round, INCOME.size()) - 1]


## The middle of plot `i` in the yard, which lies behind the base, off the land: down a column, then on to the next one
## towards the front. Only the view has a yard; to a fight a plot is a place in the formation.
static func plot_at(i: int) -> Array:
	return [-12.5 + (i / ROWS) * 3.0, 3.0 + (i % ROWS) * 3.0]


## Where the units of plot `i` stand when a wave comes, in tiles as the left side has it.
static func stand(i: int) -> Array:
	return [8.5 + (i / ROWS) * 3.0, 3.0 + (i % ROWS) * 3.0]


## How many units a house has sent by wave `n` (from 1). `rate` is its units each wave: with one half it sends one with the
## first and every other. `pace` is what it was multiplied by, so +25% is one more unit every fourth wave.
static func sent_by(rate: float, pace: float, n: int) -> int:
	return floori(n * rate * pace + maxf(0.0, 1.0 - rate) + 0.0001) if n > 0 else 0


static func pack(kind: String) -> String:
	return D.UNITS[kind].pack


## The plots next to plot `i`, not across corners.
static func beside(i: int) -> Array:
	var out: Array = []
	if i % ROWS > 0:
		out.append(i - 1)
	if i % ROWS < ROWS - 1:
		out.append(i + 1)
	if i >= ROWS:
		out.append(i - ROWS)
	if i < ROWS * (COLS - 1):
		out.append(i + ROWS)
	return out


## The neighbours of the house on plot `i` that are of its faction. `houses` is plot -> house.
static func kin(houses: Dictionary, i: int) -> Array:
	return beside(i).filter(func(j: int) -> bool: return houses.has(j) and pack(houses[j].kind) == pack(houses[i].kind))


## Whether plot `i` is in a line of houses without a gap, across or down.
static func in_line(houses: Dictionary, i: int) -> bool:
	return range(ROWS).all(func(r: int) -> bool: return houses.has(i / ROWS * ROWS + r)) or range(COLS).all(func(c: int) -> bool: return houses.has(c * ROWS + i % ROWS))
