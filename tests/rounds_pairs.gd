extends RefCounted
## Any commander with any pack, which the game no longer offers but the code still knows (docs/rounds.md): what he can buy, the town he locks in, what is fair, and the fight. Shares of tests/rounds_check.gd, whose
## `t` it is given.

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Bot := preload("res://sim/rounds_bot.gd")
const Clash := preload("res://sim/clash.gd")
const Towns := preload("res://view/towns.gd")


## [commander, pack], every one there is.
static func pairs() -> Array:
	var out: Array = []
	for w: String in R.COMMANDERS:
		for p: String in R.PACKS:
			out.append([w, p])
	return out


## Whom he can buy then: his own list with his own pack, else all of the other.
static func pool(who: String, pack: String) -> Dictionary:
	return R.COMMANDERS[who].pool if pack == R.COMMANDERS[who].pack else R.PACKS[pack].pool


static func town(t: Object, who: String, pack: String, list: Array) -> Dictionary:
	return t.a_town(who, list).merged({"pack": pack})


static func run(t: Object) -> void:
	for x: Array in pairs():
		var own: Dictionary = R.COMMANDERS[x[0]]
		var his := R.who(x[0], x[1])
		t.expect(his.pool == pool(x[0], x[1]) and his.pack == x[1] and his.key == x[0] and his.rule == own.rule and his.name == own.name, "%s with %s is himself, with that shop" % x)
		var r := Rounds.new()
		r.start(x[0], 5, x[1])
		var seen := {}
		for n in 8:
			for i in 4:
				r.copper = 50
				r.reroll()
				for s: Dictionary in r.shop + r.gifts:
					if s.price > 0: # what is free, he stole
						seen[s.kind] = true
			r.settle(0, {})
		t.expect(seen.size() > 12 and seen.keys().all(func(k: String) -> bool: return pool(x[0], x[1]).has(k)), "and is offered nobody else (%s, %s)" % x)
		var bot := Bot.new(3)
		r = Rounds.new()
		r.start(x[0], 9, x[1])
		for n in 6:
			bot.build(r)
			r.settle(0, {})
		bot.build(r)
		var saved: Dictionary = JSON.parse_string(JSON.stringify(r.ready()))
		t.expect(saved.who == x[0] and saved.pack == x[1] and not saved.houses.is_empty() and t.could_be(saved), "his town says so, and is fair after a journey through a file (%s, %s)" % x)
	for w: String in R.COMMANDERS:
		t.expect(R.who(w) == R.COMMANDERS[w] and R.who(w, R.COMMANDERS[w].pack) == R.COMMANDERS[w], "%s has his own pack if nobody says another" % w)
	# On disk, and met by others.
	var mine := town(t, "stoker", "plants", [[1, "thornblade"]])
	Towns.keep(mine.merged({"id": "mixed"}, true))
	t.expect(Towns._read(Towns.path).any(func(o: Dictionary) -> bool: return o.id == "mixed" and o.pack == "plants" and R.who_of(o).pool == R.PACKS.plants.pool), "a town keeps its pack on disk")
	# What is fair goes by the pack of the town, and by the commander's own where a town from before names none.
	t.expect(Rounds.fair(t.a_town("stoker", [[1, "wolf"]])) and not Rounds.fair(t.a_town("stoker", [[1, "thornblade"]])), "a town without a pack has that of its commander")
	t.expect(Rounds.fair(mine) and not Rounds.fair(town(t, "stoker", "plants", [[1, "wolf"]])), "one with a pack has units of that")
	for odd: Variant in ["nobody", 5, null, {}, ["plants"]]:
		var bad: Dictionary = t.a_town("stoker", [])
		bad["pack"] = odd
		t.expect(not Rounds.fair(bad), "there is no pack %s" % [odd])
	var two := town(t, "duplicator", "beasts", [[9, "wolf"]])
	t.expect(Rounds.fair(town(t, "stoker", "", [[1, "wolf"]])) and Rounds.fair(two), "a town goes by its pack")
	two.houses[0].parts = 2
	t.expect(not Rounds.fair(two) and Rounds.fair(two.merged({"who": "stoker"}, true)), "and all else goes by the commander: two are a level 2 for the Duplicator")
	# What a pack brings to a run.
	var grown := func(who: String, pack: String) -> int:
		var r: Rounds = t.a_run(who, 0, pack)
		r.houses[0] = {"kind": "thornblade", "makes": "thornblade", "level": 1, "parts": 1, "paid": 3, "grown": 0}
		r.settle(0, {})
		return r.houses[0].grown
	t.expect(grown.call("marshal", "plants") == 10 and grown.call("night_agent", "plants") == 10 and grown.call("night_agent", "") == 0 and grown.call("copyvine", "beasts") == 0, "plants grow with whoever plays them, and with nobody else")
	var given: Rounds = t.a_run("marshal", 500, "plants")
	given.tier = 2
	for i in 3:
		t.get_one(given, "thornblade", 0)
	t.expect(given.gifts.size() == 1 and R.PACKS.plants.pool.get(given.gifts[0].kind, 0) == given.tier + R.GIFT, "what a new level offers is out of his pack")
	# Night Agent takes what his pack has not, whichever it is, and a unit has the tier of its own pack: the Snapper is in tier 1 of Beasts and in tier 2 of the shared shop.
	t.expect(R.tier_of(R.COMMANDERS.night_agent, "snapper") == 1, "a stolen unit has the tier of its pack")
	for pack: String in R.PACKS:
		var thief: Rounds = t.a_run("night_agent", 500, pack)
		thief.settle(1, {})
		t.expect(thief.gifts.size() == thief.who.steals and thief.gifts.all(func(g: Dictionary) -> bool: return not thief.who.pool.has(g.kind)), "he steals what he cannot buy with %s" % pack)
		t.expect(thief.buy(R.SHOP, 0) and Rounds.fair(thief.town()) and thief.town().pack == pack, "and with %s his town is fair with it" % pack)
	var met := {}
	for i in 60:
		var o := Bot.town_of(3, i)
		met[[o.who, o.pack]] = true
	t.expect(met.size() == R.COMMANDERS.size() and met.keys().all(func(x: Array) -> bool: return R.COMMANDERS[x[0]].pack == x[1]), "the scripted players who stand in play every hero, each with his own pack (%d)" % met.size())


static func rules(t: Object) -> void:
	# A pack that is named and is his own changes nothing.
	var a: Dictionary = t.a_town("stoker", [[1, "wolf"], [2, "rhino"], [8, "bear"]])
	var b: Dictionary = t.a_town("marshal", [[1, "archer"], [8, "guard"]])
	t.expect(t.a_clash(a, b, 20.0).print_of() == t.a_clash(a.merged({"pack": "beasts"}), b.merged({"pack": "humans"}), 20.0).print_of(), "a town that names its commander's own pack fights as one that does not")
	# Blood Scent, guns and the plants' finisher come with the pack, whoever plays it.
	var wolves := [[8, "wolf"], [9, "wolf", 2]]
	for who: String in ["marshal", "copyvine", "stoker"]:
		var c: Clash = t.a_clash(town(t, who, "beasts", wolves), town(t, "stoker", "humans", [[8, "flamer", 3], [9, "guard", 3]]), 0.0)
		var s: Clash.ClashSide = c.sides[0]
		t.expect(s.who.pack == "beasts" and s.units.all(func(u: Dictionary) -> bool: return s.keen(u)), "wolves have the scent with %s" % who)
		while not c.over() and s.scent == 0:
			c.step()
		t.expect(s.scent > 0 and c.sides[1].scent == 0, "and it comes up as they die")
	var guns := range(5).map(func(i: int) -> Array: return [i + 1, "welder", 3])
	for pack: Array in [["stoker", "humans"], ["marshal", ""]]:
		var c: Clash = t.a_clash(town(t, pack[0], pack[1], guns + [[8, "guard", 3]]), town(t, "marshal", "", [[8, "guard", 3], [9, "guard", 3], [10, "guard", 3]]), 0.0)
		var most := 0
		for i in 12 * D.TICK_HZ:
			c.step()
			most = maxi(most, c.sides[0].turrets.size())
		t.expect(most > 0 and most <= int(R.PACKS.humans.guns), "builders set down no more guns than their pack allows (%d)" % most)
	t.expect(t.Texts.says(R.who("stoker", "plants"), "elder_bloom") != t.Texts.says(R.who("copyvine", "beasts"), "elder_bloom"), "and so does what a card says of them")
	# Every commander and every pack among them; all pairs are held against each other by tools/rust/check.py.
	var all := pairs()
	for i in range(0, all.size(), 4):
		var sides: Array = [all[i], all[(i * 7 + 3) % all.size()]].map(func(x: Array) -> Dictionary:
			var r := Rounds.new()
			r.start(x[0], 40 + i, x[1])
			var bot := Bot.new(i)
			bot.build(r)
			r.settle(0, {})
			bot.build(r)
			return r.town())
		var one: Clash = t.a_clash(sides[0], sides[1], 2.0)
		t.expect(one.sides[0].who.pack == all[i][1] and one.sides[0].began > 0, "%s fights with %s" % all[i])
		if i % 12 == 0:
			t.expect(one.print_of() == t.a_clash(JSON.parse_string(JSON.stringify(sides[0])), JSON.parse_string(JSON.stringify(sides[1])), 2.0).print_of(), "and the same way out of a file")
