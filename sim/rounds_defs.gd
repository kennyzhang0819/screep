extends RefCounted
## Numbers of a rounds run (docs/rounds.md): the houses (data/rounds/houses.json), the packs one shops from in place
## of the shared shop (data/rounds/packs.json), the commanders, who are one rule each (data/rounds/commanders.json), and the money.
## Times in seconds.

const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")

const VERSION := 21 # of the rules: a saved town of another version is not fought
const WINS := 10 # that end a run well
const LIVES := 5
const FIGHT := 60.0 # seconds, then whoever has more of his army left has won (sim/clash.gd)
const CLEARING := 45.0 # seconds the clock stands still at most while a side with nobody armed left is cleared away
const LAND := "arena"

const COLS := 3 # of plots, the last one is the front of the formation
const ROWS := 3
const SHOP := 5 # houses on offer
const REROLL := 1
const INCOME := 10 # every round
const PRICE := 3 # of any house
const TIERS := 5 # of the shop, which rise by themselves
const TIER_OPENS := [3, 6, 9, 12] # the rounds in which the second and those after it open by themselves
const TIER_ROUND := 4 # what a round brings towards the next one
const TIER_SCOUT := 1 # and a scout that is bought
const MERGE := 3 # copies of a unit, as it is bought, that make one of level 2, and how many more make one of the next
const LEVELS := 3
const LEVEL_MULT := 1.1 # times the health and damage of a unit of level 2
const TOP_MULT := 1.2 # the same at level 3
const GIFT := 1 # tiers the unit offered for a new level is above the one of GIFT_FROM
const GIFT_FROM := 1 # 1: the tier the shop has open. 2: that of the unit that got there, but then never above the shop's
const GIFT_LAST := 4 # the last tier it is of before the shop has it open
const EVEN := 5.0 # what health and shields are whole multiples of
const FULL := 100 # percent of its health, and of its damage, a house can gain for good, unless its pack says otherwise (`most`)
const RANK := 15 # percent of health and of damage a rank gives, in a pack that has `ranks`, and
const RANKS := 3 # how many there are
const RIPE := 50 # percent of health a plant has gained when a Grave Bloom can raise it
const LIMIT := 120 # units a town sends at most; past it houses send fewer and stronger ones (muster)

const ABREAST := 2.7 # how far units of a group with a banner stand apart, in radii
const WIDER := 1.0 # and how much wider than deep they do

const HOUSE_HP := 700.0
const PLOT := 5.0 # tiles a plot is wide and high
const EDGE := 2.0 # tiles from our edge of the land to the first plots: a rim, and then as far to the enemy as it ever was
const DEEP := 2.2 # tiles healers stay behind the first of the army for every column they were put behind it: less than their reach
const MIDDLE := 13.5 # tiles down the land its middle is (tools/maps/arenas.py)
const SCAN := 5.0 # tiles at which a unit sees whom to fight, or its reach if that is more
const FAR := 6.0 # reach from which on one belongs behind the front
const DUG := 1.5 # tiles from the enemy's edge where those who dig come up, behind his plots

const RISE := 1.4 # seconds the ground shakes before a sleeper comes up
const PAST := 2.0 # tiles behind the last of the enemy where he does
const STRAY := 7.0 # tiles from the middle of the enemy at most: a straggler does not count as the last
const BESIDE := 3.0 # tiles between two who come up together

static var HOUSES := {} # base kind -> {house, tier: in the shared shop, 0 for whoever is not in it, scout: whether buying it brings the next tier nearer, units: how many it sends, might: their share of the health and damage of their kind, stolen: {of: the enemy he was, tier} for those only a thief has}
static var SPOILS := {} # an enemy of data/rounds/zombies.json -> the kind he is once he is stolen; nobody steals those who are not in it
static var PACKS := {} # id -> {name, icon, houses: kind -> {tier: in this pack, might: another one here, scent: whether Blood Scent is for it, grows: percent of health and damage it gains each round, feeds: the same for each unit from the shop that is dropped on it, trains: {hp, dmg} what those beside it gain when it is placed, learns: how many times that counts for it, drills: percent of health and damage those beside it gain each round, food: how many units it counts as when it is eaten, most: percent it can gain}, scent: {rate, most}, guns: how many of an army stand at once}
static var COMMANDERS := {}
static var ZOMBIES := {} # data/rounds/zombies.json: who {} leads them, their houses {}, which are in HOUSES too but in no shop, and the armies of every round (sim/zombies.gd)
static var GROWERS := {} # kind -> true, who grows in the pack that has them (`grows`), and whom they turn into
static var EATERS := {} # kind -> true, who eats what is dropped on it from the shop (`feeds`)
static var TURNS := {} # kind -> {into, at}: who sends out another kind once it has gained so many percent of health
static var MOST := {} # kind -> percent it can gain for good, for who has another limit than FULL
static var SHARED := {} # kind -> tier of the shared shop, in the order it is drawn from


static func _static_init() -> void:
	HOUSES = _read("res://data/rounds/houses.json")
	for k: String in HOUSES:
		HOUSES[k].tier = int(HOUSES[k].get("tier", 0))
		HOUSES[k].units = int(HOUSES[k].units)
		HOUSES[k].might = float(HOUSES[k].get("might", 1.0))
		if HOUSES[k].tier > 0:
			SHARED[k] = HOUSES[k].tier
		if HOUSES[k].has("stolen"):
			SPOILS[HOUSES[k].stolen.of] = k
	PACKS = _read("res://data/rounds/packs.json")
	for id: String in PACKS:
		PACKS[id].pool = {}
		for k: String in PACKS[id].houses:
			PACKS[id].pool[k] = int(PACKS[id].houses[k].tier)
			if PACKS[id].houses[k].has("grows"):
				GROWERS[k] = true
			if PACKS[id].houses[k].has("feeds"):
				EATERS[k] = true
			if PACKS[id].get("ranks", false):
				MOST[k] = RANK * RANKS
			if PACKS[id].houses[k].has("most"):
				MOST[k] = int(PACKS[id].houses[k].most)
			if PACKS[id].houses[k].has("turns"):
				TURNS[k] = PACKS[id].houses[k].turns
				GROWERS[TURNS[k].into] = true
	ZOMBIES = _read("res://data/rounds/zombies.json")
	for k: String in ZOMBIES.houses:
		var h: Dictionary = ZOMBIES.houses[k]
		h.tier = int(h.tier)
		h.units = int(h.units)
		h.might = float(h.get("might", 1.0))
		HOUSES[k] = h
	COMMANDERS = commanders("res://data/rounds/commanders.json")
	var boss: Dictionary = ZOMBIES.who
	boss.key = "zombies"
	boss.id = "rounds_zombies"
	_furnish(boss)
	boss.pool = {}
	for k: String in ZOMBIES.houses:
		boss.pool[k] = ZOMBIES.houses[k].tier


## The commanders in a file. Those of shelved.json, who are nothing without their hero, are not in the game for now.
static func commanders(path: String) -> Dictionary:
	var out := _read(path)
	for id: String in out:
		var c: Dictionary = out[id]
		c.key = id
		c.id = "rounds_" + id # not a match's commander, whose army would be dressed as his
		for k: String in ["merge", "plots", "hoard", "repeats", "free_rolls", "income", "steals", "level_price"]:
			if c.has(k):
				c[k] = int(c[k])
		_furnish(c)
	return out


static func _read(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


## A commander as he plays `pack`, or the one of his entry. All that asks what he can buy, or what his pack brings, asks this.
static func who(commander: String, pack := "") -> Dictionary:
	var c: Dictionary = ZOMBIES.who if commander == ZOMBIES.who.key else COMMANDERS[commander]
	if pack == "" or pack == c.get("pack", ""):
		return c
	c = c.duplicate()
	c.pack = pack
	_stock_up(c)
	return c


## Whose town this is. One that names no pack is from before anybody could pick it.
static func who_of(town: Dictionary) -> Dictionary:
	return who(town.who, town.get("pack", ""))


## What his pack has for him: whom he can buy, and what it says about them.
static func _stock_up(c: Dictionary) -> void:
	c.stock = PACKS[c.pack].houses if c.has("pack") else {}
	c.pool = PACKS[c.pack].pool if c.has("pack") else SHARED


## The pack a kind is from.
static func home_of(kind: String) -> String:
	for id: String in PACKS:
		if PACKS[id].houses.has(kind):
			return id
	return ""


## What a side of a match (sim/mission.gd) looks up about its commander.
static func _furnish(c: Dictionary) -> void:
	c.title = c.bends
	c.names = {}
	_stock_up(c)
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
	var home := home_of(kind)
	return PACKS[home].pool[kind] if home != "" else int(HOUSES[kind].stolen.tier) if HOUSES[kind].has("stolen") else maxi(1, HOUSES[kind].tier)


## Whom a thief can take from a town or an army he has beaten, each once: no boss, nobody who cannot fight for him, and a scout only where there is nobody else.
static func spoils(town: Dictionary) -> Array:
	var all: Array = []
	for h: Dictionary in town.get("houses", []):
		var kind: String = SPOILS.get(h.kind, "" if is_zombie(h.kind) else h.kind)
		if kind != "" and not kind in all:
			all.append(kind)
	var some := all.filter(func(k: String) -> bool: return not HOUSES[k].get("scout", false))
	return all if some.is_empty() else some


## Whether a kind is one of the zombies, whom nobody can buy.
static func is_zombie(kind: String) -> bool:
	return ZOMBIES.houses.has(kind)


## Whether a kind can be in a town of this commander: it is in his shop, or he may have stolen it.
static func may_have(who: Dictionary, kind: String) -> bool:
	return who.pool.has(kind) or who.has("steals") and HOUSES.has(kind) and not is_zombie(kind)


## What the pack of a commander says about a kind, {} without a pack or in none.
static func entry(who: Dictionary, kind: String) -> Dictionary:
	return who.stock.get(kind, {}) if who.has("pack") else {}


## Percent of health and damage a kind gains from round to round with this commander.
static func grows(who: Dictionary, kind: String) -> int:
	return int(entry(who, kind).get("grows", 0))


## The most a house of this kind can gain for good, in percent.
static func most_gain(kind: String) -> int:
	return MOST.get(kind, FULL)


## The ranks of who has gained so much, in the army of a commander whose pack has them.
static func ranks(who: Dictionary, grown: int) -> int:
	return mini(RANKS, grown / RANK) if who.has("pack") and PACKS[who.pack].get("ranks", false) else 0


## So many percent as a share.
static func lush(gain: int) -> float:
	return gain / 100.0


## The kind that is bought for units of `kind`: a Bigbloom is a Twinbud's.
static func house_of(kind: String) -> String:
	for k: String in TURNS:
		if TURNS[k].into == kind:
			return k
	return kind


## The plots next to plot `i`, in its column and in its row.
static func beside(i: int) -> Array:
	return [i - 1, i + 1, i - ROWS, i + ROWS].filter(func(j: int) -> bool: return j >= 0 and j < COLS * ROWS and (j / ROWS == i / ROWS or j % ROWS == i % ROWS))


## Whom a house of `kind` sends that has gained so much health.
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


## Times the units of one copy that a level sends: those of every copy that is in it, `of` of which make a level (`merge`). The highest is the same
## for everybody, however few copies it took.
static func level_units(level: int, of := MERGE) -> int:
	return (MERGE if level >= LEVELS else of) * (level - 1) if level > 1 else 1


static func level_mult(level: int) -> float:
	return 1.0 if level <= 1 else LEVEL_MULT if level == 2 else TOP_MULT


## Whom a house sends, as [level, how many]: those of its level first, then those of level 1 for each copy put on it since.
static func sends(kind: String, level: int, parts := 1, of := MERGE) -> Array:
	var n: int = HOUSES[kind].units
	if level == 1:
		return [[1, n * parts]]
	return [[level, n * level_units(level, of)]] + ([[1, n * (parts - 1)]] if parts > 1 else [])


## How many units that is.
static func units(kind: String, level: int, parts := 1, of := MERGE) -> int:
	return HOUSES[kind].units * (level_units(level, of) + parts - 1)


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
	return (HOUSES[kind].might if HOUSES.has(kind) else 1.0) * level_mult(level)


## Health or a shield, as even as players read it. Nobody who has any has none.
static func even(x: float) -> float:
	return maxf(EVEN, snappedf(x, EVEN)) if x > 0.0 else 0.0


## The middle of plot `i` on the land, in tiles as the left side has it: down a column, then on to the next one towards the
## front. Its units stand there when the fight begins.
static func plot_at(i: int) -> Array:
	return [EDGE + (i / ROWS + 0.5) * PLOT, MIDDLE + (i % ROWS - (ROWS - 1) / 2.0) * PLOT]


## Where the `k`th of `n` units of radius `r` stands in a group with a banner (sim/banners.gd), from its middle and with x towards the
## enemy: in ranks, wider than they are deep.
static func in_rank(k: int, n: int, r: float) -> Vector2:
	var files := files_of(n)
	var ranks := ceili(float(n) / files)
	var row := k / files
	var of := files if row < ranks - 1 else n - files * row
	return Vector2(((ranks - 1) / 2.0 - row) * r * ABREAST, (k % files - (of - 1) / 2.0) * r * ABREAST)


static func files_of(n: int) -> int:
	return ceili(sqrt(n * WIDER))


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
	if p.has("drones") or p.has("lays") or p.has("calls"):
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
