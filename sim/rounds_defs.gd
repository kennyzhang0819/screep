extends RefCounted
## Numbers of a rounds run (docs/rounds.md): the shared pool of houses (data/rounds/houses.json), the commanders, who are
## one rule each (data/rounds/commanders.json), and the money. Times in seconds.

const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")

const VERSION := 12 # of the rules: a saved town of another version is not fought
const WINS := 10 # that end a run well
const LIVES := 5
const FIGHT := 60.0 # seconds, then whoever has more of his army left has won (sim/clash.gd)
const CLEARING := 45.0 # seconds the clock stands still at most while a side with nobody armed left is cleared away
const LAND := "arena"

const COLS := 4 # of plots, the last one is the front of the formation
const ROWS := 4
const SHOP := 5 # houses on offer
const REROLL := 1
const INCOME := 10 # every round
const PRICE := 3 # of any house
const TIERS := 5 # of the shop, which rise by themselves
const TIER_STEP := 8 # what the next one takes
const TIER_ROUND := 4 # of it a round brings
const TIER_SCOUT := 1 # and a scout that is bought
const MERGE := 3 # houses of a level that make one of the next
const LEVELS := 3
const LEVEL_UNITS := 2 # times the units a merged house sends, once for every level
const LEVEL_MULT := 1.6 # times their health and damage, once for every level
const EVEN := 5.0 # what health and shields are whole multiples of

const HOUSE_HP := 700.0
const PLOT := 4.0 # tiles a plot is wide and high
const EDGE := 8.0 # tiles from our edge of the land to the first plots: near enough to the middle that whoever stands in front is met first
const DEEP := 2.2 # tiles healers stay behind the first of the army for every column they were put behind it: less than their reach
const MIDDLE := 9.5 # tiles down the land its middle is (tools/maps/arenas.py)
const SCAN := 5.0 # tiles at which a unit sees whom to fight, or its reach if that is more
const DUG := 6.0 # tiles from the enemy's edge where those who dig come up, behind his plots

static var HOUSES := {} # base kind -> {house, tier, scout: whether buying it brings the next tier nearer, units: how many it sends, might: their share of the health and damage of their kind}
static var COMMANDERS := {}


static func _static_init() -> void:
	HOUSES = _read("res://data/rounds/houses.json")
	for k: String in HOUSES:
		HOUSES[k].tier = int(HOUSES[k].tier)
		HOUSES[k].units = int(HOUSES[k].units)
		HOUSES[k].might = float(HOUSES[k].get("might", 1.0))
	COMMANDERS = commanders("res://data/rounds/commanders.json")


## The commanders in a file. Those of shelved.json, who are nothing without their hero, are not in the game for now.
static func commanders(path: String) -> Dictionary:
	var out := _read(path)
	for id: String in out:
		var c: Dictionary = out[id]
		c.key = id
		c.id = "rounds_" + id # not a match's commander, whose army would be dressed as his
		for k: String in ["merge", "plots", "hoard", "repeats", "free_rolls"]:
			if c.has(k):
				c[k] = int(c[k])
		_furnish(c)
	return out


static func _read(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


## What a side of a match (sim/mission.gd) looks up about its commander.
static func _furnish(c: Dictionary) -> void:
	c.title = c.bends
	c.names = {}
	c.houses = []
	c.nodes = {}
	c.start = {"copper": 0}
	c.roster = []
	c.buildings = {}
	for k: String in HOUSES:
		var h: Dictionary = HOUSES[k]
		c.buildings[h.house] = {"kind": h.house, "name": h.house.capitalize(), "of": "house", "wide": M.WIDE.house, "hp": HOUSE_HP, "r": M.WIDE.house * 0.5 + 0.05, "makes": []}
		c.roster.append({"kind": k, "tier": 1})
	if c.has("hero"):
		c.hero.merge({"back": INF, "levels": []})


static func plots(who: Dictionary) -> int:
	return who.get("plots", COLS * ROWS)


static func merge(who: Dictionary) -> int:
	return who.get("merge", MERGE)


## How many units a house of this level sends, with so many of them merged in it: each sends its own.
static func units(kind: String, level: int, parts := 1) -> int:
	return HOUSES[kind].units * LEVEL_UNITS ** (level - 1) * parts


## What the health and damage of one of them are multiplied by. Whoever comes from no house is as strong as ever.
static func power(kind: String, level: int) -> float:
	return (HOUSES[kind].might if HOUSES.has(kind) else 1.0) * pow(LEVEL_MULT, level - 1)


## Health or a shield, as even as players read it. Nobody who has any has none.
static func even(x: float) -> float:
	return maxf(EVEN, snappedf(x, EVEN)) if x > 0.0 else 0.0


## The middle of plot `i` on the land, in tiles as the left side has it: down a column, then on to the next one towards the
## front. Its units stand there when the fight begins.
static func plot_at(i: int) -> Array:
	return [EDGE + (i / ROWS + 0.5) * PLOT, MIDDLE + (i % ROWS - 1.5) * PLOT]


static func pack(kind: String) -> String:
	return D.UNITS[kind].pack


## The column where units of `kind` do most: walls in front, long guns at the very back, healers before them. Nothing but
## their reach and toughness makes it so (docs/rounds.md). Only a proposal, for a bought house and for scripted players.
static func column_of(who: Dictionary, kind: String) -> int:
	var s := D.stats(kind)
	if not D.armed(s) and s.role != "heal" and D.armed(D.stats(kind, true)):
		s = D.stats(kind, true) # it fights only once it has set up
	var p: Dictionary = s.get("passive", {})
	var col := COLS - 2
	if p.has("drones"):
		col = 0
	elif not p.has("sight") and not D.armed(s):
		col = 1
	elif not p.has("sight") and s.range <= (2.0 if s.get("air", false) else 3.0):
		col = COLS - 1
	elif D.armed(s) and s.range >= 7.0:
		col = 0
	col = maxi(0, col - (COLS - plots(who) / ROWS))
	return maxi(1, col) if who.has("digs") else col # guns that come up behind the enemy are alone there


## In how many lines of houses without a gap plot `i` is, across and down.
static func lines(houses: Dictionary, i: int) -> int:
	return int(range(ROWS).all(func(r: int) -> bool: return houses.has(i / ROWS * ROWS + r))) + int(range(COLS).all(func(c: int) -> bool: return houses.has(c * ROWS + i % ROWS)))
