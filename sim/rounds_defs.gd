extends RefCounted
## Numbers of a rounds run (docs/rounds.md): the shared pool of houses (data/rounds/houses.json), the commanders, who are
## one rule each (data/rounds/commanders.json), and the money. Times in seconds.

const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")

const VERSION := 8 # of the rules: a saved town of another version is not fought
const WINS := 10 # that end a run well
const LIVES := 5
const FIGHT := 45.0 # seconds, then whoever has more of his army left has won (sim/clash.gd)
const LAND := "arena"

const COLS := 4 # of plots, the last one is the front of the formation
const ROWS := 4
const SHOP := 5 # houses on offer
const REROLL := 1
const INCOME := 10 # every round
const PRICE := 3 # of any house
const TIER_COST := {2: 6, 3: 9} # each a copper cheaper for every round the tier before has stood
const MERGE := 3
const LEVELS := 3
const LEVEL_UNITS := 2 # times the units a merged house sends, once for every level
const LEVEL_MULT := 1.6 # times their health and damage, once for every level
const KIN := 0.25 # more health and damage for every neighbour of the same faction

const HOUSE_HP := 700.0
const PLOT := 3.2 # tiles from one plot of the yard to the next
const APART := 4.0 # tiles from one row of the formation to the next
const DEEP := 2.2 # tiles from one column to the next: less than guns reach, so those behind can fight over those before them
const FRONT := 23.0 # tiles from our edge to the first column, close enough that what stands in front is what is met
const MIDDLE := 9.5 # tiles down the land its middle is (tools/maps/arenas.py)
const HOLD_ON := 2.0 # tiles past its reach that a melee unit follows whom it has begun on, before it looks for another
const DUG := 12.0 # tiles from the enemy's edge where those who dig come up, behind his formation

static var HOUSES := {} # base kind -> {house, tier, units: how many it sends, might: their share of the health and damage of their kind}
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
		for k: String in ["merge", "plots", "hoard"]:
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


## How many units a house of this level sends.
static func units(kind: String, level: int) -> int:
	return HOUSES[kind].units * LEVEL_UNITS ** (level - 1)


## What the health and damage of one of them are multiplied by. Whoever comes from no house is as strong as ever.
static func power(kind: String, level: int) -> float:
	return (HOUSES[kind].might if HOUSES.has(kind) else 1.0) * pow(LEVEL_MULT, level - 1)


## The middle of plot `i` in the yard, which is laid over the floor behind the formation while one builds: down a column, then on to the next one
## towards the front. Only the view has a yard; to a fight a plot is a place in the formation.
static func plot_at(i: int) -> Array:
	return [0.6 + (i / ROWS) * PLOT, MIDDLE + (i % ROWS - 1.5) * PLOT]


## Where the units of plot `i` stand when the fight begins, in tiles as the left side has it.
static func stand(i: int) -> Array:
	return [FRONT - (COLS - 1 - i / ROWS) * DEEP, MIDDLE + (i % ROWS - 1.5) * APART]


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


## The column where units of `kind` do most: walls in front, long guns at the very back, healers before them. Nothing but
## their reach and toughness makes it so (docs/rounds.md). Only a proposal, for a bought house and for scripted players.
static func column_of(who: Dictionary, kind: String) -> int:
	var s := D.stats(kind)
	var col := 1 if s.role == "heal" else COLS - 1 if s.range <= 2.0 else 0 if s.range >= 7.0 else COLS - 2
	col = maxi(0, col - (COLS - plots(who) / ROWS))
	return maxi(1, col) if who.has("digs") else col # guns that come up behind the enemy are alone there


## Whether plot `i` is in a line of houses without a gap, across or down.
static func in_line(houses: Dictionary, i: int) -> bool:
	return range(ROWS).all(func(r: int) -> bool: return houses.has(i / ROWS * ROWS + r)) or range(COLS).all(func(c: int) -> bool: return houses.has(c * ROWS + i % ROWS))
