extends RefCounted
## What a house gains for good (`gain` in sim/rounds.gd): who eats, who is trained, how far it goes, and how it is told. Plants that grow
## are in rounds_plants.gd. `t` is rounds_check.gd: its expect, a_run, a_town and get_one.

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Bot := preload("res://sim/rounds_bot.gd")
const Clash := preload("res://sim/clash.gd")
const View := preload("res://view/rounds_view.gd")
const Ui := preload("res://view/ui.gd")


static func _has(r: Rounds, i: int) -> Array:
	return [r.houses[i].get("grown", 0), r.houses[i].get("honed", 0)]


static func run(t: SceneTree) -> void:
	_meals(t)
	_lessons(t)
	_kept(t)
	_bots(t)
	# Who can go further than others is cheap, and there is one in every pack.
	for id: String in R.PACKS:
		var far: Array = R.PACKS[id].pool.keys().filter(func(k: String) -> bool: return R.most_gain(k) > R.FULL)
		t.expect(R.PACKS[id].get("ranks", false) or far.size() >= 1 and far.size() <= 2 and far.all(func(k: String) -> bool: return R.PACKS[id].pool[k] <= 2), "%s has ranks, or a cheap unit that can gain far more than others (%s)" % [id, far])
		var able: Array = R.PACKS[id].houses.values().filter(func(h: Dictionary) -> bool: return ["grows", "feeds", "trains", "learns", "drills", "joins"].any(func(k: String) -> bool: return h.has(k)))
		t.expect(able.size() >= 3, "%s has a way to grow (%d)" % [id, able.size()])


## Dropped from the shop on one who eats, a unit is gone and he is stronger for good.
static func _meals(t: SceneTree) -> void:
	var r: Rounds = t.a_run("stoker", 100, "beasts")
	var by := int(R.PACKS.beasts.houses.snapper.feeds)
	t.get_one(r, "snapper", 5)
	r.events.clear()
	r.shop[0] = {"kind": "wolf", "price": R.PRICE}
	var had := r.copper
	t.expect(r.eats(5, "wolf") and r.bar_buy(0, 5) == "" and r.buy(0, 5), "a Snapper eats what is dropped on it")
	t.expect(r.houses.size() == 1 and r.houses[5].level == 1 and r.houses[5].parts == 1 and _has(r, 5) == [by, by] and r.shop[0].is_empty() and r.copper == had - R.PRICE, "it costs what it costs, and is gone for %d%% more health and damage" % by)
	t.expect(r.events.map(func(e: Dictionary) -> String: return e.type) == ["eat", "grow"], "and both are told")
	t.expect(r.worth(5) == R.PRICE / 2, "he sells for no more")
	t.get_one(r, "snapper", 5)
	t.expect(r.houses[5].parts == 2 and _has(r, 5) == [by, by], "one of his own kind merges, as ever")
	r.gifts.append({"kind": "gazer", "price": 0})
	had = r.copper
	var scouted := r.scouts
	t.expect(r.buy(R.SHOP, 5) and r.copper == had and r.gifts.is_empty() and r.scouts == scouted + 1 and _has(r, 5) == [2 * by, 2 * by], "a free one is eaten too, and a scout has still been bought")
	t.get_one(r, "wolf", 6)
	t.expect(r.move(6, 5) and r.houses[5].kind == "wolf" and r.houses[6].kind == "snapper" and _has(r, 6) == [2 * by, 2 * by], "from a plot nobody is eaten: the two change places")
	r.shop[0] = {"kind": "bear", "price": R.PRICE}
	t.expect(not r.eats(5, "bear") and r.bar_buy(0, 5) == "taken" and not r.buy(0, 5), "a wolf eats nobody")
	for i in 20:
		r.shop[0] = {"kind": "wolf", "price": 0}
		r.buy(0, 6)
	var most := R.most_gain("snapper")
	t.expect(_has(r, 6) == [most, most] and most > R.FULL and not r.eats(6, "wolf") and r.bar_buy(0, 6) == "taken", "he stops at %d%%, and then eats no more" % most)
	# On a full board a meal is still to be had.
	for i in R.plots(r.who):
		if not r.houses.has(i):
			t.get_one(r, ["bear", "bat", "croc", "rhino"][i % 4], i)
	r.houses[6].honed = 0
	r.shop[0] = {"kind": "mammoth", "price": R.PRICE}
	t.expect(r.free_plots().is_empty() and r.bar_buy(0) == "" and r.buy(0, 6), "on a full board too")
	# Only out of the pack that has him.
	var thief: Rounds = t.a_run("night_agent", 100)
	thief.gifts = [{"kind": "snapper", "price": 0}]
	thief.buy(R.SHOP, 5)
	t.expect(not thief.eats(5, "guard") and R.entry(thief.who, "snapper").is_empty(), "one who was stolen does not eat")


## Ranks: who gets one, how far it goes, and that they are for the pack that has them.
static func _lessons(t: SceneTree) -> void:
	t.expect(R.beside(0) == [1, 4] and R.beside(5) == [4, 6, 1, 9] and R.beside(11) == [10, 7] and R.beside(3) == [2, 7], "next to a plot is what lies above, below, behind and before it")
	var each := [R.RANK, R.RANK]
	var both := [2 * R.RANK, 2 * R.RANK]
	var r: Rounds = t.a_run("marshal", 200)
	for h: Array in [["archer", 4], ["guard", 9], ["raider", 1], ["raider", 10]]:
		t.get_one(r, h[0], h[1])
	r.events.clear()
	t.expect(r.trained("tinkerer", 5) == [4, 1, 9] and r.trained("archer", 5).is_empty(), "one knows beforehand whom")
	t.get_one(r, "tinkerer", 5)
	t.expect(_has(r, 4) == each and _has(r, 1) == each and _has(r, 9) == both, "a Tinkerer gives those next to it a rank, and a Guard two")
	t.expect(_has(r, 10) == [0, 0] and _has(r, 5) == [0, 0], "nobody farther off, nor itself")
	t.expect(r.events.map(func(e: Dictionary) -> String: return e.type) == ["place", "grow", "grow", "grow"], "and all are told")
	t.get_one(r, "tinkerer", 5)
	t.expect(r.houses[5].parts == 2 and _has(r, 4) == both and _has(r, 9) == [R.RANK * R.RANKS, R.RANK * R.RANKS], "one more put on it does so again, up to the last rank")
	t.expect(r.move(5, 6) and _has(r, 10) == [0, 0] and r.move(6, 5) and _has(r, 4) == both, "moving it does nothing")
	t.expect(r.sell(5) and _has(r, 4) == both, "and a rank stays when it is sold")
	# Who joins those with a rank.
	t.expect(r.trained("conscript", 8) == [8] and r.trained("conscript", 11).is_empty(), "a Conscript beside one with a rank is told of it")
	t.get_one(r, "conscript", 8)
	t.get_one(r, "conscript", 11)
	t.expect(_has(r, 8) == each and _has(r, 11) == [0, 0], "and has one, elsewhere none")
	t.get_one(r, "conscript", 8)
	t.expect(_has(r, 8) == each, "and never a second")
	# Who comes through a fight.
	r.settle(1, {}, [4, 10, 7])
	t.expect(_has(r, 4) == [3 * R.RANK, 3 * R.RANK] and _has(r, 10) == each and _has(r, 11) == [0, 0], "who still stands after a fight has one more")
	r.settle(1, {}, [4])
	t.expect(_has(r, 4) == [3 * R.RANK, 3 * R.RANK], "but %d at most" % R.RANKS)
	var other: Rounds = t.a_run("marshal", 100, "beasts")
	t.get_one(other, "wolf", 4)
	other.settle(1, {}, [4])
	t.expect(_has(other, 4) == [0, 0] and R.ranks(other.who, 90) == 0, "Beasts have no ranks")
	var thief: Rounds = t.a_run("night_agent", 100, "beasts")
	thief.gifts = [{"kind": "archer", "price": 0}]
	thief.buy(R.SHOP, 5)
	thief.settle(1, {}, [5])
	t.expect(_has(thief, 5) == [0, 0], "nor has one who was stolen")


## What was gained stands in the town, and in the fight on every unit of the house.
static func _kept(t: SceneTree) -> void:
	var r: Rounds = t.a_run("marshal", 100)
	t.get_one(r, "archer", 8)
	r.gain(8, 40, 20)
	var town: Dictionary = JSON.parse_string(JSON.stringify(r.town()))
	t.expect(int(town.houses[0].grown) == 40 and int(town.houses[0].honed) == 20 and Rounds.fair(town), "a saved town knows it")
	var plain: Rounds = t.a_run("marshal", 100)
	t.get_one(plain, "archer", 8)
	var c := Clash.new()
	c.open(town, plain.town(), 1)
	var a: Dictionary = c.sides[0].units[0]
	var b: Dictionary = c.sides[1].units[0]
	t.expect(a.max_hp == R.even(D.stats("archer").hp * R.power("archer", 1) * 1.4) and is_equal_approx(c.sides[0].unit_stat(a, "dmg"), c.sides[1].unit_stat(b, "dmg") * 1.2), "and its units have 40% more health and 20% more damage")
	t.expect(a.grown == 40 and a.honed == 20 and not b.has("grown"), "and carry it")
	c = Clash.new()
	town.who = "stoker"
	town.pack = "humans"
	town.houses[0].merge({"kind": "guard", "makes": "guard", "grown": 40}, true)
	c.open(town, plain.town(), 1)
	t.expect(Rounds.fair(town) and c.finish() != -2, "whoever commands them")


## Scripted players feed and train, or the towns one meets would know nothing of it.
static func _bots(t: SceneTree) -> void:
	for pack: String in R.PACKS:
		var gained := 0
		for i in 12:
			var r: Rounds = t.a_run("marshal", 0, pack)
			r.start("marshal", 900 + i, pack)
			var bot := Bot.new(900 + i)
			for n in 9:
				bot.build(r)
				t.expect(r.copper >= 0 and Rounds.fair(r.town()), "a scripted player buys no more than he can")
				r.settle(0, {}, r.likely())
			gained += r.houses.values().filter(func(h: Dictionary) -> bool: return h.get("grown", 0) + h.get("honed", 0) > 0).size()
		t.expect(gained >= 6, "scripted players of %s have some who gained for good (%d)" % [pack, gained])


## On the screen: whom it is good for is framed while one drags, the box tells it in brackets, and nothing on the board does.
static func view(t: SceneTree) -> void:
	var v := View.new()
	v.picked = "marshal"
	t.root.add_child(v)
	await t.frames(2)
	v.run.houses.clear()
	for h: Array in [["archer", 4], ["guard", 9], ["raider", 10]]:
		t.get_one(v.run, h[0], h[1])
	v.run.shop[0] = {"kind": "tinkerer", "price": 3}
	v.run.copper = 20
	v.rebuild()
	await t.frames(2)
	var spot := func(i: int) -> Vector2: return v.hud_at_tile(v.m.spot(R.plot_at(i)))
	await t.click_at(v.hud.slot_rect(0, R.SHOP).get_center(), true, false)
	var over := InputEventMouseMotion.new()
	over.position = t.root.get_final_transform() * spot.call(5)
	t.root.push_input(over)
	await t.frames(1)
	t.expect(v.dragging() and v.gainers() == [4, 9], "whom a Tinkerer would promote is framed (%s)" % [v.gainers()])
	await t.click_at(spot.call(5), false, true)
	t.expect(_has(v.run, 4) == [R.RANK, R.RANK] and _has(v.run, 9) == [2 * R.RANK, 2 * R.RANK], "and promoted")
	var u: Dictionary = v.m.units.filter(func(x: Dictionary) -> bool: return x.plot == 4)[0]
	var n: Dictionary = v.card.numbers(u)
	t.expect(v.card.parts_of(n.hp)[2] == 1 and v.card.parts_of(n.dmg)[2] == 1 and "From: Rank" in "\n".join(v.card.squares_of(u).map(func(q: Dictionary) -> String: return q.tip)), "his box says how much health he gained, and from what (%s)" % v.card.said_of(n.hp))
	t.expect(v.card.statuses(u).is_empty(), "and no status says it")
	for pack: String in R.PACKS:
		v.run.who = R.who("marshal", pack)
		v.samples.clear()
		v.pack = pack
		for k: String in R.PACKS[pack].houses:
			var e: Dictionary = R.PACKS[pack].houses[k]
			v.looked = {"kind": k, "level": 1}
			var got: Array = v.looked_at()
			v.with_side(got[0], func() -> void:
				var names: Array = v.card.squares_of(got[1]).map(func(q: Dictionary) -> String: return q.name)
				var said: String = v.says(k)
				t.expect(("Eats" in names) == e.has("feeds") and ("Trains" in names) == e.has("trains") and ("Joins" in names) == e.has("joins") and ("Drills" in names) == e.has("drills") and ("Learns" in names) == e.has("learns") and ("Grows" in names) == e.has("grows"), "%s has a square for how it gains (%s)" % [k, names])
				t.expect(("for good" in said) == e.has("feeds") and ("rank" in said) == ("Rank" in names or k == "marksman") and ("Gets stronger each round." in said) == e.has("grows"), "%s says how it gains (%s)" % [k, said])
				t.expect(Ui.lines_of(said, v.card.aside - 26.0, v.card.SAID).size() <= 5, "%s has room for its words" % k))
	v.queue_free()
	await t.frames(2)
