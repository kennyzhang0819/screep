extends RefCounted
## The pack every hero has of his own (docs/rounds.md, "Heroes and their packs"): enough in every tier, an answer to all that is common, and guests from
## other packs who leave their pack's gimmick there. A share of tests/rounds_check.gd, whose `t` it is given.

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
const ENDS := {"night_agent": "nightshade", "copyvine": "canopy_ark", "grease_monk": "war_engine", "architect": "storm_lotus", "duplicator": "elder_bloom", "brood_matron": "nest", "marshal": "storm_lotus", "stoker": "mammoth"} # who ends his build


static func run(t: Object) -> void:
	for who: String in R.COMMANDERS:
		_pack(t, R.COMMANDERS[who])
	for id: String in R.PACKS:
		for k: String in R.PACKS[id].houses:
			t.expect(R.COMMANDERS.values().any(func(c: Dictionary) -> bool: return k in c.shop), "%s is in some hero's pack" % k)
	_guests(t)
	_alone(t)
	_gone(t)


static func _pack(t: Object, c: Dictionary) -> void:
	var name: String = c.name
	var home: Dictionary = R.PACKS[c.pack].houses
	t.expect(c.shop.all(func(k: Variant) -> bool: return k is String and R.HOUSES.has(k) and D.UNITS.has(k) and Rich.has(k)) and c.pool.size() == c.shop.size(), "%s: only units there are, and nobody twice" % name)
	t.expect(c.shop.size() >= 24 and c.shop.size() <= 28, "%s has 24 to 28 units (%d)" % [name, c.shop.size()])
	var tiers: Array = range(1, R.TIERS + 1).map(func(n: int) -> int: return c.pool.values().count(n))
	t.expect(tiers.all(func(n: int) -> bool: return n >= 4 and n <= 6) and tiers[0] >= 5, "%s has enough in every tier, and no more than the page of heroes shows (%s)" % [name, tiers])
	var guests: Array = c.shop.filter(func(k: String) -> bool: return not home.has(k))
	t.expect(guests.size() >= 1 and guests.size() <= 9, "%s: most are of his faction, a few are not (%s)" % [name, guests])
	t.expect(c.shop.filter(func(k: String) -> bool: return R.HOUSES[k].get("scout", false)).size() == 1, "%s has one scout, who sees the invisible" % name)
	t.expect(c.shop.any(func(k: String) -> bool: return k in HEALERS), "%s has a healer" % name)
	t.expect(c.shop.any(func(k: String) -> bool: return R.most_gain(k) > R.FULL or c.stock[k].has("feeds") or c.stock[k].has("grows")), "%s has somebody to build up all run long" % name)
	var up: Array = c.shop.filter(func(k: String) -> bool: return D.armed(D.stats(k)) and D.stats(k).get("hits", "") != "ground" and D.stats(k).role != "heal" and (D.stats(k).range >= 2.5 or D.stats(k).get("air", false)))
	t.expect(up.size() >= 5 and up.any(func(k: String) -> bool: return c.pool[k] == 1) and up.filter(func(k: String) -> bool: return c.pool[k] <= 3).size() >= 3 and up.any(func(k: String) -> bool: return c.pool[k] >= 4), "%s can shoot at flyers early and late (%s)" % [name, up])
	for what: String in ANSWERS:
		var some: Array = c.shop.filter(func(k: String) -> bool: return k in ANSWERS[what])
		t.expect(some.size() >= 3 and some.any(func(k: String) -> bool: return c.pool[k] <= 2), "%s has answers to %s, one of them early (%s)" % [name, what, some])
	t.expect(ENDS[c.key] in c.shop and c.pool[ENDS[c.key]] == R.TIERS, "%s has somebody to end his build" % name)


## Two of one faction are not the same: each has units none of the others of it has.
static func _alone(t: Object) -> void:
	for who: String in R.COMMANDERS:
		for other: String in R.COMMANDERS:
			if other != who and R.COMMANDERS[other].pack == R.COMMANDERS[who].pack:
				var only: Array = R.COMMANDERS[who].shop.filter(func(k: String) -> bool: return not k in R.COMMANDERS[other].shop)
				t.expect(only.size() >= 5, "%s has five units that %s has not (%s)" % [who, other, only])


## A guest has the tier, the strength and the ways to gain of his own pack, but nothing of its gimmick; and all of it goes with the list alone.
static func _guests(t: Object) -> void:
	for who: String in R.COMMANDERS:
		var c: Dictionary = R.COMMANDERS[who]
		for k: String in c.shop:
			var from := R.home_of(k)
			var e := R.entry(c, k)
			var his: Dictionary = R.PACKS[from].houses[k] if from != "" else {"tier": R.HOUSES[k].tier}
			t.expect(R.tier_of(c, k) == int(his.tier) and e.get("might", 0.0) == his.get("might", 0.0) and e.has("feeds") == his.has("feeds") and e.has("trains") == his.has("trains"), "%s is with %s who he is at home" % [k, who])
			t.expect(from == c.pack or not R.GIMMICKS.any(func(g: String) -> bool: return e.has(g)), "%s leaves his gimmick at home (%s)" % [k, who])
	var vine: Rounds = t.a_run("copyvine", 100)
	if vine.who.pool.has("snapper"):
		t.get_one(vine, "snapper", 9)
		vine.shop[0] = {"kind": "twinbud", "price": 3}
		t.expect(vine.buy(0, 9) and vine.houses[9].grown == int(R.PACKS.beasts.houses.snapper.feeds), "a Snapper eats plants too")
	# With another pack he has all of that, and nothing of his own list.
	var strange := R.who("stoker", "plants")
	t.expect(strange.pool == R.PACKS.plants.pool and strange.stock == R.PACKS.plants.houses and not strange.has("shop"), "with another pack he has all of that")
	t.expect(R.COMMANDERS.stoker.pool.size() == R.COMMANDERS.stoker.shop.size(), "and his own is as it was")
	for i in 30:
		var o := Bot.town_of(3, i)
		t.expect(o.pack == R.COMMANDERS[o.who].pack and Rounds.fair(o), "a scripted player who stands in has the pack of his hero")


## Who has left the game for now is in no town, and what there is of him on disk is passed over.
static func _gone(t: Object) -> void:
	for who: String in ["mole", "iron_sergeant"]:
		t.expect(not R.COMMANDERS.has(who) and R.commanders("res://data/rounds/shelved.json").has(who), "%s is shelved" % who)
		t.expect(not Rounds.fair(t.a_town(who, [[1, "wolf"]])), "a saved town of his is not met")
	t.expect(JSON.parse_string(FileAccess.get_file_as_string("res://data/rounds/towns.json")).all(func(o: Dictionary) -> bool: return R.COMMANDERS.has(o.who)), "and none ships")
