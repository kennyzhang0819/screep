extends RefCounted
## Numbers of a rounds run (docs/rounds.md): the houses (data/rounds/houses.json), the packs that some commanders shop from in place
## of the shared shop (data/rounds/packs.json), the commanders, who are one rule each (data/rounds/commanders.json), and the money.
## Times in seconds.

const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")

const GRIDS := "res://data/rounds/grids.json" # other grids and levels to try (docs/rounds.md, "Another grid"): name -> a change as tools/lab takes it

const VERSION := 16 # of the rules: a saved town of another version is not fought
const WINS := 10 # that end a run well
const LIVES := 5
const FIGHT := 60.0 # seconds, then whoever has more of his army left has won (sim/clash.gd)
const CLEARING := 45.0 # seconds the clock stands still at most while a side with nobody armed left is cleared away
const LAND := "arena"

static var COLS := 4 # of plots, the last one is the front of the formation
static var ROWS := 4
const SHOP := 5 # houses on offer
const REROLL := 1
const INCOME := 10 # every round
const PRICE := 3 # of any house
const TIERS := 5 # of the shop, which rise by themselves
const TIER_STEP := 8 # what the next one takes
const TIER_ROUND := 4 # of it a round brings
const TIER_SCOUT := 1 # and a scout that is bought
const MERGE := 3 # copies of a unit, as it is bought, that make one of level 2, and how many more make one of the next
static var LEVELS := 3
static var LEVEL_UNITS := 2 # times the units a house of level 2 sends
static var LEVEL_MULT := 1.6 # times their health and damage
static var TOP_UNITS := 3 # the same at level 3
static var TOP_MULT := 2.2
static var MANY_UNITS := 4 # at level 3 for those who count by the head (`many`)
static var MANY_MULT := 1.65
static var LAST_COPIES := 3 # more copies that level 4 takes, where LEVELS is 4
static var LAST_UNITS := 4 # the same at level 4
static var LAST_MULT := 2.5
static var MANY_LAST_UNITS := 6
static var MANY_LAST_MULT := 1.7
const EVEN := 5.0 # what health and shields are whole multiples of
const LIMIT := 120 # units a town sends at most; past it houses send fewer and stronger ones (muster)

const HOUSE_HP := 700.0
const PLOT := 4.0 # tiles a plot is wide and high
static var EDGE := 8.0 # tiles from our edge of the land to the first plots: near enough to the middle that whoever stands in front is met first
const DEEP := 2.2 # tiles healers stay behind the first of the army for every column they were put behind it: less than their reach
const MIDDLE := 13.5 # tiles down the land its middle is (tools/maps/arenas.py)
const SCAN := 5.0 # tiles at which a unit sees whom to fight, or its reach if that is more
const DUG := 6.0 # tiles from the enemy's edge where those who dig come up, behind his plots

const RISE := 1.4 # seconds the ground shakes before a sleeper comes up
const PAST := 2.0 # tiles behind the last of the enemy where he does
const STRAY := 7.0 # tiles from the middle of the enemy at most: a straggler does not count as the last
const BESIDE := 3.0 # tiles between two who come up together

static var HOUSES := {} # base kind -> {house, tier: in the shared shop, 0 for whoever is not in it, scout: whether buying it brings the next tier nearer, units: how many it sends, might: their share of the health and damage of their kind, many: four at level 3 in place of three, and not as strong}
static var PACKS := {} # id -> {name, icon, houses: kind -> {tier: in this pack, might: another one here, scent: whether Blood Scent is for it}, scent: {rate, most}, guns: how many of an army stand at once}
static var COMMANDERS := {}
static var GROW := {"step": 0.0, "most": 0.0} # what a round does for a plant that is kept (`grow` of its pack): more health and damage, at most so much. Whoever has one, stolen too, has this
static var GROWERS := {} # kind -> true, who grows in the pack that has them (`grows`)
static var TURNS := {} # kind -> {into, at}: who sends out another kind once it has grown so many steps
static var SHARED := {} # kind -> tier of the shared shop, in the order it is drawn from


static var grid := "" # the one of GRIDS that is played, "" for the game's own


static func _static_init() -> void:
	grid = _asked()
	var other: Dictionary = _read(GRIDS)[grid] if grid != "" else {}
	for k: String in other.get("rules", {}):
		var v: Variant = other.rules[k]
		match k: # static vars cannot be set by name while the script is being made
			"COLS": COLS = int(v)
			"ROWS": ROWS = int(v)
			"EDGE": EDGE = float(v)
			"LEVELS": LEVELS = int(v)
			"LEVEL_UNITS": LEVEL_UNITS = int(v)
			"LEVEL_MULT": LEVEL_MULT = float(v)
			"TOP_UNITS": TOP_UNITS = int(v)
			"TOP_MULT": TOP_MULT = float(v)
			"MANY_UNITS": MANY_UNITS = int(v)
			"MANY_MULT": MANY_MULT = float(v)
			"LAST_COPIES": LAST_COPIES = int(v)
			"LAST_UNITS": LAST_UNITS = int(v)
			"LAST_MULT": LAST_MULT = float(v)
			"MANY_LAST_UNITS": MANY_LAST_UNITS = int(v)
			"MANY_LAST_MULT": MANY_LAST_MULT = float(v)
			_: push_error("a grid cannot change %s" % k)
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
	for id: String in other.get("commanders", {}):
		COMMANDERS[id].merge(other.commanders[id], true)
		for k: String in ["merge", "plots"]:
			if COMMANDERS[id].has(k):
				COMMANDERS[id][k] = int(COMMANDERS[id][k])


## Which grid was asked for: `-- grid=NAME`, else `rounds/grid` in project.godot. grid=plain is the game's own.
static func _asked() -> String:
	var name := str(ProjectSettings.get_setting("rounds/grid", ""))
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("grid="):
			name = a.trim_prefix("grid=")
	return "" if name in ["", "plain"] or not _read(GRIDS).has(name) else name


## The texts of the scripts and the data by path, as they would be if the grid that is played were written in them: for the library, which
## reads its numbers there (native/native.gd).
static func on_grid(texts: Dictionary) -> Dictionary:
	var other: Dictionary = _read(GRIDS)[grid] if grid != "" else {}
	for k: String in other.get("rules", {}):
		var line := RegEx.create_from_string("(?m)^(static var %s := )([0-9.]+)" % k)
		var had := line.search(texts["sim/rounds_defs.gd"])
		texts["sim/rounds_defs.gd"] = line.sub(texts["sim/rounds_defs.gd"], "${1}" + (str(float(other.rules[k])) if "." in had.get_string(2) else str(int(other.rules[k]))))
	if other.has("commanders"):
		var who: Dictionary = JSON.parse_string(texts["data/rounds/commanders.json"])
		for id: String in other.commanders:
			who[id].merge(other.commanders[id], true)
		texts["data/rounds/commanders.json"] = JSON.stringify(who)
	return texts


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
	return need(who, level) + parts - mini(level - 1, 1)


## The copies that make one of this level.
static func need(who: Dictionary, level: int) -> int:
	return merge(who) * (mini(level, 3) - 1) + (mini(merge(who), LAST_COPIES) if level > 3 else 0)


## How many more the next one takes.
static func step(who: Dictionary, level: int) -> int:
	return need(who, level + 1) - need(who, level)


## The level and the parts of a house with so many copies in it.
static func stage(who: Dictionary, n: int) -> Array:
	var level := 1
	while level < LEVELS and n >= need(who, level + 1):
		level += 1
	return [level, 1 + n - copies(who, level)]


## The most copies a house takes.
static func most(who: Dictionary) -> int:
	return copies(who, LEVELS)


## The most parts one of this level has.
static func most_parts(who: Dictionary, level: int) -> int:
	return 1 if level >= LEVELS else step(who, level) - int(level == 1)


static func level_units(kind: String, level: int) -> int:
	if level > 3:
		return MANY_LAST_UNITS if _many(kind) else LAST_UNITS
	return 1 if level <= 1 else LEVEL_UNITS if level == 2 else MANY_UNITS if _many(kind) else TOP_UNITS


static func level_mult(kind: String, level: int) -> float:
	if level > 3:
		return MANY_LAST_MULT if _many(kind) else LAST_MULT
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
	return float(need({}, level)) / level_units(kind, level) if level > 1 else 1.0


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
	return [EDGE + (i / ROWS + 0.5) * PLOT, MIDDLE + (i % ROWS - (ROWS - 1) / 2.0) * PLOT]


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
