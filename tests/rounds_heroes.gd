extends RefCounted
## The packs of the heroes (docs/rounds.md, "Heroes and their packs"): the whole faction for each, enough in every tier and an answer to all that is
## common. A share of tests/rounds_check.gd, whose `t` it is given.

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Bot := preload("res://sim/rounds_bot.gd")
const Rich := preload("res://view/rich.gd")

## What is made against what one meets all the time.
const ANSWERS := {
	"many small ones": ["puffer", "croc", "whip_worm", "toad", "eagle", "dragon", "bat", "mammoth", "welder", "flamer", "buggy", "bombardier", "chopper", "war_engine", "snapmine", "howitzer", "marksman", "bomber", "thunderer",
		"glaive_fern", "burstpod", "gourd_roller", "sun_reed", "sporecaller", "canopy_ark", "snapvine", "everoak", "nightshade", "blight_lord", "elder_bloom"],
	"armored ones": ["dart_wasp", "bear", "devourer", "blightwing", "longneck", "titan", "sapper", "mechanic", "howitzer", "rover", "cruiser", "skyhawk", "arbalest", "bramble", "longthorn", "dew_lens", "storm_lotus", "ironbark", "nightthorn"],
	"long guns": ["wolf", "dart_wasp", "bat", "mosquito", "pack_alpha", "titan", "raider", "buggy", "chopper", "marksman", "warden", "skyhawk", "croc", "rhino", "gobbler", "thornblade", "nightthorn", "kite_bloom", "hush_moss", "nightshade", "blight_lord"],
}
const HEALERS := ["medic", "nurse", "ambulance"]
const ENDS := {"beasts": ["mammoth", "titan"], "plants": ["elder_bloom", "storm_lotus"], "humans": ["war_engine", "battle_bus"]} # who end a build


static func run(t: Object) -> void:
	for id: String in R.PACKS:
		_pack(t, id)
	_whole(t)
	_gone(t)


static func _pack(t: Object, id: String) -> void:
	var c: Dictionary = R.PACKS[id]
	var name: String = c.name
	var all: Array = c.pool.keys()
	t.expect(all.all(func(k: String) -> bool: return R.HOUSES.has(k) and D.UNITS.has(k) and Rich.has(k)) and all.size() >= 30, "%s: only units there are, and enough of them (%d)" % [name, all.size()])
	var tiers: Array = range(1, R.TIERS + 1).map(func(n: int) -> int: return c.pool.values().count(n))
	t.expect(tiers.all(func(n: int) -> bool: return n >= 5), "%s has enough in every tier (%s)" % [name, tiers])
	t.expect(all.filter(func(k: String) -> bool: return R.HOUSES[k].get("scout", false)).size() == 1, "%s has one scout, who sees the invisible" % name)
	t.expect(all.any(func(k: String) -> bool: return k in HEALERS) == (id != "plants"), "%s has a healer, but no plant is one" % name)
	t.expect(c.get("ranks", false) or all.any(func(k: String) -> bool: return R.most_gain(k) > R.FULL or c.houses[k].has("feeds") or c.houses[k].has("grows")), "%s has somebody to build up all run long" % name)
	var up: Array = all.filter(func(k: String) -> bool: return D.armed(D.stats(k)) and D.stats(k).get("hits", "") != "ground" and D.stats(k).role != "heal" and (D.stats(k).range >= 2.5 or D.stats(k).get("air", false)))
	t.expect(up.size() >= 5 and up.any(func(k: String) -> bool: return c.pool[k] == 1) and up.filter(func(k: String) -> bool: return c.pool[k] <= 3).size() >= 3 and up.any(func(k: String) -> bool: return c.pool[k] >= 4), "%s can shoot at flyers early and late (%s)" % [name, up])
	for what: String in ANSWERS:
		var some: Array = all.filter(func(k: String) -> bool: return k in ANSWERS[what])
		t.expect(some.size() >= 3 and some.any(func(k: String) -> bool: return c.pool[k] <= 2), "%s has answers to %s, one of them early (%s)" % [name, what, some])
	t.expect(ENDS[id].all(func(k: String) -> bool: return c.pool.get(k, 0) == R.TIERS), "%s has who ends a build" % name)


## Every hero buys all of his faction and nobody else, whoever else plays it.
static func _whole(t: Object) -> void:
	for who: String in R.COMMANDERS:
		var c: Dictionary = R.COMMANDERS[who]
		t.expect(c.pool == R.PACKS[c.pack].pool and c.stock == R.PACKS[c.pack].houses, "%s has the whole pack of his faction" % who)
	for id: String in R.PACKS:
		t.expect(R.COMMANDERS.values().any(func(c: Dictionary) -> bool: return c.pack == id), "somebody plays %s" % id)
		t.expect(R.who("stoker", id).pool == R.PACKS[id].pool, "with another pack he has all of that")
	for i in 30:
		var o := Bot.town_of(3, i)
		t.expect(o.pack == R.COMMANDERS[o.who].pack and Rounds.fair(o), "a scripted player who stands in has the pack of his hero")


## Who has left the game for now is in no town, and what there is of him on disk is passed over.
static func _gone(t: Object) -> void:
	for who: String in ["mole", "iron_sergeant"]:
		t.expect(not R.COMMANDERS.has(who) and R.commanders("res://data/rounds/shelved.json").has(who), "%s is shelved" % who)
		t.expect(not Rounds.fair(t.a_town(who, [[1, "wolf"]])), "a saved town of his is not met")
	t.expect(JSON.parse_string(FileAccess.get_file_as_string("res://data/rounds/towns.json")).all(func(o: Dictionary) -> bool: return R.COMMANDERS.has(o.who)), "and none ships")


## The page of heroes with forty units in a pack, as many as a faction is to have: all on it, none over another, and none over what is pressed.
static func crowded(t: Object, page: Node, name: String) -> void:
	var c: Dictionary = R.COMMANDERS[page.picked]
	var had: Dictionary = c.pool
	c.pool = had.duplicate()
	for k: String in R.HOUSES:
		var tier: int = R.HOUSES[k].get("tier", 0)
		if tier > 0 and not c.pool.has(k) and c.pool.values().count(tier) < [7, 10, 9, 7, 7][tier - 1]:
			c.pool[k] = tier
	page.queue_redraw()
	await t.frames(2)
	var rects: Array = page._units.map(func(u: Array) -> Rect2: return u[0])
	t.expect(rects.size() >= 40 and range(rects.size()).all(func(i: int) -> bool: return page.screen.encloses(rects[i]) and range(i).all(func(k: int) -> bool: return not rects[i].grow(-0.5).intersects(rects[k]))), "%s: forty units of a pack have a place each (%d)" % [name, rects.size()])
	t.expect(page._hits.all(func(h: Array) -> bool: return rects.all(func(r: Rect2) -> bool: return not r.intersects(h[0]))), "%s: and are clear of what is pressed" % name)
	c.pool = had
	page.queue_redraw()
	await t.frames(2)
