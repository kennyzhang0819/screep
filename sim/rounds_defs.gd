extends RefCounted
## Numbers of a rounds run (docs/rounds.md): the houses (data/rounds/houses.json), the packs that some commanders shop from in place
## of the shared shop (data/rounds/packs.json), the commanders, who are one rule each (data/rounds/commanders.json), and the money.
## Times in seconds.

const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")

const VERSION := 17 # of the rules: a saved town of another version is not fought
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
const TIER_OPENS := [3, 5, 7, 9] # the rounds in which the second and those after it open by themselves
const TIER_ROUND := 4 # what a round brings towards the next one
const TIER_SCOUT := 1 # and a scout that is bought
const MERGE := 3 # copies of a unit, as it is bought, that make one of level 2, and how many more make one of the next
const LEVELS := 3
const LEVEL_UNITS := 2 # times the units a house of level 2 sends
const LEVEL_MULT := 1.6 # times their health and damage
const TOP_UNITS := 3 # the same at level 3
const TOP_MULT := 2.2
const MANY_UNITS := 4 # at level 3 for those who count by the head (`many`)
const MANY_MULT := 1.65
const EVEN := 5.0 # what health and shields are whole multiples of
const LIMIT := 120 # units a town sends at most; past it houses send fewer and stronger ones (muster)

const HOUSE_HP := 700.0
const PLOT := 4.0 # tiles a plot is wide and high
const EDGE := 8.0 # tiles from our edge of the land to the first plots: near enough to the middle that whoever stands in front is met first
const DEEP := 2.2 # tiles healers stay behind the first of the army for every column they were put behind it: less than their reach
const MIDDLE := 13.5 # tiles down the land its middle is (tools/maps/arenas.py)
const SCAN := 5.0 # tiles at which a unit sees whom to fight, or its reach if that is more
const DUG := 6.0 # tiles from the enemy's edge where those who dig come up, behind his plots

const RISE := 1.4 # seconds the ground shakes before a sleeper comes up
const PAST := 2.0 # tiles behind the last of the enemy where he does
const STRAY := 7.0 # tiles from the middle of the enemy at most: a straggler does not count as the last
const BESIDE := 3.0 # tiles between two who come up together

static var HOUSES := {} # base kind -> {house, tier: in the shared shop, 0 for whoever is not in it, scout: whether buying it brings the next tier nearer, units: how many it sends, might: their share of the health and damage of their kind, many: four at level 3 in place of three, and not as strong}
static var PACKS := {} # id -> {name, icon, houses: kind -> {tier: in this pack, might: another one here, gives: times the points it leaves for a Mega Beast}, mega: who rises once the whole army is dead {kind, points: by tier, rise: seconds, time: at least so many more on the clock, throw: whom it throws back as it comes {radius, far}, looks: its bigger sprites and the points they are for}, guns: how many of an army stand at once}
static var COMMANDERS := {}
static var GROW := {"step": 0.0, "most": 0.0} # what a round does for a plant that is kept (`grow` of its pack): more health and damage, at most so much. Whoever has one, stolen too, has this
static var GROWERS := {} # kind -> true, who grows in the pack that has them (`grows`)
static var TURNS := {} # kind -> {into, at}: who sends out another kind once it has grown so many steps
static var SHARED := {} # kind -> tier of the shared shop, in the order it is drawn from


static func _static_init() -> void:
	HOUSES = _read("res://data/rounds/houses.json")
	for k: String in HOUSES:
		HOUSES[k].tier = int(HOUSES[k].get("tier", 0))
		HOUSES[k].units = int(HOUSES[k].units)
		HOUSES[k].might = float(HOUSES[k].get("might", 1.0))
		if HOUSES[k].tier > 0:
			SHARED[k] = HOUSES[k].tier
	PACKS = _read("res://data/rounds/packs.json")
	for id: String in PACKS:
		PACKS[id].pool = {}
		for k: String in PACKS[id].houses:
			PACKS[id].pool[k] = int(PACKS[id].houses[k].tier)
			if PACKS[id].houses[k].get("grows", false):
				GROWERS[k] = true
			if PACKS[id].houses[k].has("turns"):
				TURNS[k] = PACKS[id].houses[k].turns
		if PACKS[id].has("grow"):
			GROW = PACKS[id].grow
	COMMANDERS = commanders("res://data/rounds/commanders.json")


## The commanders in a file. Those of shelved.json, who are nothing without their hero, are not in the game for now.
static func commanders(path: String) -> Dictionary:
	var out := _read(path)
	for id: String in out:
		var c: Dictionary = out[id]
		c.key = id
		c.id = "rounds_" + id # not a match's commander, whose army would be dressed as his
		for k: String in ["merge", "plots", "hoard", "repeats", "free_rolls", "income", "steals", "fee", "rewards"]:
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
	c.pool = PACKS[c.pack].pool if c.has("pack") else SHARED
	c.says = {} # sentences his pack has of its own
	for k: String in PACKS[c.pack].houses if c.has("pack") else {}:
		if PACKS[c.pack].houses[k].has("desc"):
			c.says[k] = PACKS[c.pack].houses[k].desc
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


## The tier a kind has for this commander. Whoever is not in his shop has that of a pack that has him.
static func tier_of(who: Dictionary, kind: String) -> int:
	var pool: Dictionary = who.get("pool", SHARED)
	if pool.has(kind):
		return pool[kind]
	if HOUSES[kind].tier > 0:
		return HOUSES[kind].tier
	for id: String in PACKS:
		if PACKS[id].pool.has(kind):
			return PACKS[id].pool[kind]
	return 1


## Whether a kind can be in a town of this commander: it is in his shop, or he may have stolen it.
static func may_have(who: Dictionary, kind: String) -> bool:
	return who.pool.has(kind) or who.has("steals") and HOUSES.has(kind)


## What the pack of a commander says about a kind, {} without a pack or in none.
static func entry(who: Dictionary, kind: String) -> Dictionary:
	return PACKS[who.pack].houses.get(kind, {}) if who.has("pack") else {}


## Whether a kind grows from round to round with this commander.
static func grows(who: Dictionary, kind: String) -> bool:
	return entry(who, kind).get("grows", false)


## What a copy of `kind` leaves for the Mega Beast when it is dead, by its tier. 0 in a pack without one.
static func points(who: Dictionary, kind: String) -> int:
	var mega: Dictionary = PACKS[who.pack].get("mega", {}) if who.has("pack") else {}
	return int(mega.points[tier_of(who, kind) - 1]) * int(entry(who, kind).get("gives", 1)) if not mega.is_empty() else 0


## The sprites of a Mega Beast of so many points.
static func mega_look(rule: Dictionary, points: int) -> String:
	var out: String = rule.kind
	for k: String in rule.looks:
		if points >= int(rule.looks[k]):
			out = k
	return out


## How many steps a plant can grow.
static func ripe() -> int:
	return roundi(GROW.most / GROW.step) if GROW.step > 0.0 else 0


## How much more health and damage one has who has grown so far.
static func lush(grown: int) -> float:
	return GROW.step * grown if grown > 0 else 0.0


## Whom a house of `kind` sends that has grown so far.
static func makes(kind: String, grown: int) -> String:
	return TURNS[kind].into if TURNS.has(kind) and grown >= int(TURNS[kind].at) else kind


static func plots(who: Dictionary) -> int:
	return who.get("plots", COLS * ROWS)


static func merge(who: Dictionary) -> int:
	return who.get("merge", MERGE)


## How many copies are in a house: `parts` is 1 when it reaches its level, and one more for each that was put on it since.
static func copies(who: Dictionary, level: int, parts := 1) -> int:
	return merge(who) * (level - 1) + parts - mini(level - 1, 1)


## The level and the parts of a house with so many copies in it.
static func stage(who: Dictionary, n: int) -> Array:
	var level := mini(1 + n / merge(who), LEVELS)
	return [level, 1 + n - copies(who, level)]


## The most copies a house takes.
static func most(who: Dictionary) -> int:
	return copies(who, LEVELS)


## The most parts one of this level has.
static func most_parts(who: Dictionary, level: int) -> int:
	return 1 if level >= LEVELS else merge(who) - int(level == 1)


static func level_units(kind: String, level: int) -> int:
	return 1 if level <= 1 else LEVEL_UNITS if level == 2 else MANY_UNITS if _many(kind) else TOP_UNITS


static func level_mult(kind: String, level: int) -> float:
	return 1.0 if level <= 1 else LEVEL_MULT if level == 2 else MANY_MULT if _many(kind) else TOP_MULT


## Whether a kind is worth more by its number than by its strength: a charge that is one blow, an ability each has once.
static func _many(kind: String) -> bool:
	return HOUSES.get(kind, {}).get("many", false)


## Whom a house sends, as [level, how many]: those of its level first, then those of level 1 for each copy put on it since.
static func sends(kind: String, level: int, parts := 1) -> Array:
	var n: int = HOUSES[kind].units
	if level == 1:
		return [[1, n * parts]]
	return [[level, n * level_units(kind, level)]] + ([[1, n * (parts - 1)]] if parts > 1 else [])


## How many units that is.
static func units(kind: String, level: int, parts := 1) -> int:
	return HOUSES[kind].units * (level_units(kind, level) + parts - 1)


## What a unit of this level cost, in units of level 1.
static func dear(kind: String, level: int) -> float:
	return float(MERGE * (level - 1)) / level_units(kind, level) if level > 1 else 1.0


## How many each group of units (`sends`) really is, by how many it would be: all of them as long as they are no more than LIMIT together. Past it
## nobody sends more than so many, so the big crowds shrink first, and who comes in ones and twos stays. Never less than one.
static func muster(wants: Array) -> Array:
	var most := LIMIT
	var sum := func(cap: int) -> int: return wants.reduce(func(all: int, n: int) -> int: return all + mini(n, cap), 0)
	if sum.call(1 << 30) <= LIMIT:
		return wants
	while most > 1 and sum.call(most) > LIMIT:
		most -= 1
	var left: int = LIMIT - sum.call(most)
	var out: Array = []
	for n: int in wants: # what is left over goes to the first who gave some up
		var more := int(n > most and left > 0)
		left -= more
		out.append(mini(n, most) + more)
	return out


## What the health and damage of one of them are multiplied by. Whoever comes from no house is as strong as ever.
static func power(kind: String, level: int) -> float:
	return (HOUSES[kind].might if HOUSES.has(kind) else 1.0) * level_mult(kind, level)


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
	elif p.has("crew"):
		pass # with the guns, as those who ride in it are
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
