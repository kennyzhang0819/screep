extends SceneTree
## The run of rounds: the shop, the plots and merging, every commander's rule, the fight, the pool, and a whole run through
## the real screens.
## godot --headless --path . -s tests/rounds_check.gd     (`-- part=run`, `rules`, `kinds`, `view`: shares to run side by side)

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Bot := preload("res://sim/rounds_bot.gd")
const Clash := preload("res://sim/clash.gd")
const Towns := preload("res://view/towns.gd")
const Brief := preload("res://view/rounds_brief.gd")
const Rich := preload("res://view/rich.gd")
const Settings := preload("res://view/settings.gd")

var failures := 0


## Godot goes on after a script error, so without this a crash while drawing would pass.
class Ears extends Logger:
	var heard := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		heard += int(type == ERROR_TYPE_SCRIPT)


func _initialize() -> void:
	var ears := Ears.new()
	OS.add_logger(ears)
	var part := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = a.trim_prefix("part=")
	Rich.enable(true)
	Towns.path = "user://rounds_check_%s.json" % part
	if FileAccess.file_exists(Towns.path):
		DirAccess.remove_absolute(Towns.path)
	if part in ["", "run"]:
		check_data()
		check_shop()
		check_plots()
		check_score()
		check_pool()
	if part in ["", "rules"]:
		check_same()
		check_shop_rules()
		check_fight_rules()
		check_waves()
		check_strongholds()
		check_ahead()
	if part in ["", "kinds"]:
		check_kinds()
	if part in ["", "view"]:
		await check_view()
	expect(ears.heard == 0, "%d script errors" % ears.heard)
	print("rounds check %s" % ("ok" if failures == 0 else "FAILED (%d)" % failures))
	quit(1 if failures else 0)


func expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)


func a_run(who := "marshal", copper := 500) -> Rounds:
	var r := Rounds.new()
	r.start(who, 5)
	r.copper = copper
	return r


## Puts one of `kind` in the first slot and buys it.
func get_one(r: Rounds, kind: String, plot := -1) -> bool:
	r.shop[0] = {"kind": kind, "price": R.PRICE[R.HOUSES[kind].tier]}
	return r.buy(0, plot)


func a_town(who: String, list: Array, hero := false) -> Dictionary:
	var houses: Array = []
	for h: Array in list:
		houses.append({"plot": h[0], "kind": D.base_of(h[1]), "makes": h[1], "level": h[2] if h.size() > 2 else 1})
	return {"v": R.VERSION, "id": who, "run": 1, "who": who, "round": 1, "wins": 0, "losses": 0, "tier": 1, "hero": hero, "houses": houses}


func a_clash(a: Dictionary, b: Dictionary, seconds: float) -> Clash:
	var c := Clash.new()
	c.open(a, b, 3)
	for i in int(seconds * D.TICK_HZ):
		c.step()
	return c


# --- the run ---

func check_data() -> void:
	for k: String in R.HOUSES:
		expect(D.UNITS.has(k) and R.PRICE.has(R.HOUSES[k].tier) and Rich.has(R.HOUSES[k].house), "%s has a price and a house that is drawn" % k)
	var bends := {}
	for id: String in R.COMMANDERS:
		var c: Dictionary = R.COMMANDERS[id]
		bends[c.bends] = true
		expect(Rich.has(c.face) and Rich.has(c.core.kind), "%s has a face and a base" % id)
	expect(bends.size() == 7, "the commanders bend seven parts of the game")


func check_shop() -> void:
	var r := a_run("marshal", 0)
	r.copper = R.income(1)
	expect(r.shop.size() == R.SHOP and r.shop.all(func(s: Dictionary) -> bool: return R.HOUSES[s.kind].tier == 1), "the first shop has houses of the first tier only")
	var price: int = r.shop[0].price
	expect(r.buy(0) and r.copper == R.income(1) - price and r.houses.size() == 1 and r.shop[0].is_empty(), "a house costs its price and leaves its slot")
	expect(not r.buy(0), "an empty slot sells nothing")
	r.copper = 0
	expect(not r.buy(1) and not r.reroll() and not r.advance(), "nothing without copper")
	r.copper = 20
	var was := r.tier_cost()
	r.settle(0, {})
	expect(r.tier_cost() == was - 1, "the next tier is a copper cheaper every round")
	expect(r.advance() and r.tier == 2, "and is bought")
	var seen := {}
	for i in 40:
		r.copper = 10
		r.reroll()
		for s: Dictionary in r.shop:
			seen[R.HOUSES[s.kind].tier] = true
	expect(seen.has(2) and not seen.has(3), "then its houses turn up, and no higher ones")


func check_plots() -> void:
	var r := a_run()
	get_one(r, "guard", 5)
	expect(r.houses.has(5), "a house goes where it is put")
	get_one(r, "archer", 6)
	expect(r.move(5, 6) and r.houses[6].kind == "guard" and r.houses[5].kind == "archer", "two houses change places")
	expect(r.move(5, 0) and r.houses.has(0) and not r.houses.has(5), "one moves to a free plot")
	expect(not r.move(0, 16) and not r.move(9, 1), "not off the grid, and nothing from an empty plot")
	expect(R.kin(r.houses, 6).is_empty(), "far apart they do not help each other")
	r.move(0, 2)
	expect(R.kin(r.houses, 6) == [2], "side by side two of a faction do")
	get_one(r, "wolf", 7)
	expect(R.kin(r.houses, 7).is_empty(), "two of different factions do not")
	var had := r.copper
	expect(r.sell(6) and r.copper == had + R.PRICE[1] / 2, "a house sells for half")
	# Merging.
	r = a_run()
	for i in 3:
		get_one(r, "guard")
	expect(r.houses.size() == 1 and r.houses.values()[0].level == 2 and r.houses.values()[0].makes == "guard", "three merge into one of the next level, without asking anything")
	for i in 6:
		get_one(r, "guard")
	expect(r.houses.size() == 1 and r.houses.values()[0].level == 3, "three of those make the highest level")
	# A full town.
	r = a_run()
	var kinds := ["guard", "archer", "medic", "buggy", "wolf", "quillback", "puffer", "snapper"]
	for i in 16:
		get_one(r, kinds[i / 2])
	expect(r.houses.size() == 16 and not get_one(r, "bulb"), "a full town takes nothing new")
	expect(get_one(r, "guard") and r.houses.size() == 15, "but the third of a kind still merges")
	expect(r.houses.values().reduce(func(n: int, h: Dictionary) -> int: return n + h.paid, 0) == 51, "and no copper is lost count of")


func check_score() -> void:
	var r := a_run()
	for i in R.WINS:
		expect(not r.over(), "the run goes on")
		r.settle(1, {})
	expect(r.over() and r.round == R.WINS, "ten wins end it")
	r = a_run()
	for i in R.LIVES:
		r.settle(-1, {})
	expect(r.over() and not r.reroll(), "five losses end it, and nothing is bought after")


func check_pool() -> void:
	var all := Towns.all()
	expect(all.size() > 100, "towns ship with the game (%d)" % all.size())
	for n in range(1, 13):
		expect(all.filter(func(t: Dictionary) -> bool: return int(t.round) == n).size() >= 12, "enough of them for round %d" % n)
	var r := a_run("marshal", 0)
	r.round = 6
	r.wins = 3
	for i in 12:
		var foe := r.pick_foe(all)
		expect(int(foe.round) == 6 and absi(int(foe.wins) - r.wins) <= 1, "a foe of the same round with a record like ours")
		expect(not foe.id in r.met, "and nobody twice")
		r.met.append(foe.id)
	get_one(r, "guard")
	r.copper = 9
	get_one(r, "guard")
	var mine := r.ready()
	Towns.keep(mine)
	Towns.keep(mine)
	expect(Towns.all().size() == all.size() + 1, "a town that is locked in goes into the pool, once")
	expect(r.pick_foe([mine]).is_empty(), "nobody meets himself")
	var other := a_run()
	other.run = 99
	expect(other.pick_foe(Towns._read(Towns.path)).get("id", "") == mine.id, "another run does")
	var bad: Array = [a_town("nobody", []), a_town("duplicator", [[13, "guard"]]), a_town("marshal", [[1, "guard"], [1, "wolf"]]), a_town("marshal", [[1, "guard", 9]]), {}]
	bad.append(a_town("marshal", [[1, "guard"]]))
	bad[-1].houses[0].makes = "dragon"
	expect(bad.all(func(t: Dictionary) -> bool: return not Rounds.fair(t)), "a town that cannot be is not fought")
	expect(Rounds.fair(Bot.town_of(7, 3)) and not Bot.town_of(7, 3).houses.is_empty(), "a scripted player can stand in")


# --- the rules ---

## The same towns and seed give the same fight, on either machine and after a journey through JSON.
func check_same() -> void:
	var a := Bot.town_of(7, 11)
	var b := Bot.town_of(7, 12)
	var one := a_clash(a, b, 25.0)
	var two := a_clash(JSON.parse_string(JSON.stringify(a)), JSON.parse_string(JSON.stringify(b)), 25.0)
	expect(one.print_of() == two.print_of(), "a fight from saved towns is the same fight")
	var alone := Clash.new()
	alone.open(a_town("marshal", [[12, "guard"], [13, "archer"]]), a_town("marshal", []), 1)
	expect(alone.finish() == 1, "an empty town loses")
	var nobody := Clash.new()
	nobody.open(a_town("marshal", []), a_town("marshal", []), 1)
	expect(nobody.finish() == 0 and nobody.left() == 0.0, "two empty ones draw when the time is up")


func check_shop_rules() -> void:
	var r := a_run("night_agent")
	r.settle(1, a_town("marshal", [[3, "guard", 2]]))
	var had := r.copper
	expect(r.gifts.size() == 1 and r.buy(R.SHOP) and r.copper == had and r.houses.values()[0].makes == "guard", "Night Agent steals a house")
	r = a_run("copyvine")
	get_one(r, "wolf")
	expect(r.shop[-1].kind == "wolf" and r.reroll() and r.shop[-1].kind == "wolf", "Copy Vine's last house is the last one bought")
	r = a_run("grease_monk", 3)
	expect(r.reroll() and r.reroll() and r.copper == 3, "Grease Monk rerolls for nothing")
	get_one(r, "wolf")
	expect(r.reroll_cost() == R.REROLL, "until he buys")
	r = a_run("dragon", 10)
	expect(r.town().hero, "the Dragon wakes for ten copper")
	r.copper = 9
	expect(not r.town().hero, "and not for nine")
	r = a_run("duplicator")
	get_one(r, "wolf")
	get_one(r, "wolf")
	expect(r.houses.size() == 1 and r.houses.values()[0].level == 2, "Duplicator merges two")
	expect(not r.move(r.houses.keys()[0], 12) and r.free_plots().size() == 11, "and has twelve plots")
	r = a_run("iron_sergeant")
	for i in 3:
		get_one(r, "conscript")
	expect(r.gifts.size() == 1 and R.HOUSES[r.gifts[0].kind].tier == 2 and r.gifts[0].price == 0, "Iron Sergeant's merge brings a better house")


func check_fight_rules() -> void:
	var foe := a_town("marshal", [])
	var row: Array = [[0, "archer"], [4, "archer"], [8, "archer"], [12, "archer"]]
	var c := a_clash(a_town("architect", row), foe, 8.0)
	expect(c.sides[0].units.size() >= 3 and c.sides[0].units.all(func(u: Dictionary) -> bool: return u.get("boon", {}).get("dmg", 0.0) > 0.3), "the Architect's unbroken row hits harder")
	c = a_clash(a_town("architect", row.slice(1)), foe, 8.0)
	expect(c.sides[0].units.all(func(u: Dictionary) -> bool: return not u.has("boon")), "a broken one does not")
	c = a_clash(a_town("mole", [[0, "guard"], [12, "guard"]]), foe, 0.1)
	var at: Array = c.sides[0].units.map(func(u: Dictionary) -> float: return u.pos.x)
	expect(at.max() > c.sides[1].size.x / 2.0 and at.max() < c.sides[1].core.pos.x - R.GUN.range and at.min() < 25.0, "Old Mole's back column comes up near their base, out of its reach (%s)" % [at])
	var few := a_clash(a_town("marshal", [[12, "archer"]]), foe, 3.0)
	var many := a_clash(a_town("brood_matron", [[12, "archer"]]), foe, 3.0)
	expect(many.sides[0].sent > few.sides[0].sent and many.sides[0].units[0].max_hp < few.sides[0].units[0].max_hp, "Brood Matron's light troops are more, and weaker")
	expect(many.sides[0].sent == few.sides[0].sent * 2, "twice as many, in the same wave")
	# Heavy ones get up for the Stoker, light ones do not.
	c = a_clash(a_town("stoker", [[12, "rhino"], [13, "guard"]]), foe, 2.0)
	for u: Dictionary in c.sides[0].units:
		c.sides[0]._hurt_squad(u, INF)
	c.step()
	expect(c.sides[0].husks.size() == 1 and c.sides[0].husks[0].kind == "rhino", "the Stoker's heavy troops leave a shell, and only they")
	c = a_clash(a_town("shepherd", [[12, "guard"]], true), foe, 1.0)
	expect(c.sides[0].units.any(func(u: Dictionary) -> bool: return u.kind == "husk_shepherd"), "the Shepherd walks along")
	c = a_clash(a_town("dragon", [[12, "guard"]], false), foe, 1.0)
	expect(not c.sides[0].units.any(func(u: Dictionary) -> bool: return u.kind == "dragon"), "a Dragon who was not paid stays at home")
	c = a_clash(a_town("marshal", [[12, "guard", 2]]), foe, 0.1)
	var plain := a_clash(a_town("marshal", [[12, "guard", 1]]), foe, 0.1)
	for key: String in ["hp", "dmg"]:
		expect(is_equal_approx(c.sides[0].unit_stat(c.sides[0].units[0], key), plain.sides[0].unit_stat(plain.sides[0].units[0], key) * R.LEVEL_MULT), "a merged house's units have more %s" % key)


## Everybody comes in waves, on the same ticks for both, where his house's plot puts him.
func check_waves() -> void:
	expect(range(1, 7).map(func(n: int) -> int: return R.sent_by(1.0, 1.0, n)) == [1, 2, 3, 4, 5, 6], "a house sends its units with every wave")
	expect(range(1, 7).map(func(n: int) -> int: return R.sent_by(0.5, 1.0, n)) == [1, 1, 2, 2, 3, 3], "one of the dearest with every other, from the first on")
	expect(range(1, 5).map(func(n: int) -> int: return R.sent_by(1.0, 1.0 + R.KIN, n)) == [1, 2, 3, 5], "a neighbour of the same faction means one more every fourth")
	expect(R.sent_by(2.0, 2.0, 3) == 12, "and twice the units are twice the units")
	var list: Array = [[0, "guard"], [2, "archer"], [8, "conscript"], [13, "wolf"], [15, "cruiser"]]
	var c := Clash.new()
	c.open(a_town("marshal", list), a_town("marshal", list), 1)
	var came: Array = [{}, {}] # by side: tick -> [kind, where] of everybody
	while c.tick < int((R.WAVE + 1.0) * D.TICK_HZ):
		c.step()
		for i in 2:
			for e: Dictionary in c.sides[i].events:
				if e.type == "trained":
					came[i].get_or_add(c.tick, []).append([e.kind, Vector2(e.pos.x if i == 0 else c.sides[i].size.x - e.pos.x, e.pos.y).snappedf(0.01)])
			c.sides[i].events.clear()
	var ticks: Array = came[0].keys()
	expect(ticks == came[1].keys() and ticks == [1, int(R.WAVE * D.TICK_HZ) + 1], "both sides' waves come at the same moment (%s)" % [ticks])
	expect(came[0].hash() == came[1].hash(), "and equal towns stand as mirror images")
	for e: Array in list:
		var at: Array = R.stand(e[0])
		var first: Array = came[0][ticks[0]].filter(func(x: Array) -> bool: return x[0] == e[1])
		expect(first.size() == ceili(R.HOUSES[e[1]].wave) and first[0][1].distance_to(Vector2(at[0], at[1])) < 0.01, "%s stands where its plot is in the formation" % e[1])
		var next: Array = came[0][ticks[1]].filter(func(x: Array) -> bool: return x[0] == e[1])
		expect(next == (first if R.HOUSES[e[1]].wave >= 1.0 else []), "%s in the same place with the next wave" % e[1])
	# A hero comes back with a wave, not between two.
	c = a_clash(a_town("shepherd", [], true), a_town("marshal", []), 1.0)
	c.sides[0]._hurt_squad(c.sides[0].units[0], INF)
	while c.sides[0].units.is_empty() or c.sides[0].units[0].hp <= 0.0:
		c.step()
	expect(c.tick == int(2 * R.WAVE * D.TICK_HZ) + 1, "a hero comes back with a wave (%d)" % c.tick)


## A base is all that is built, and an enemy who has won a clash still has it to get through.
func check_strongholds() -> void:
	var c := a_clash(a_town("mole", [[0, "guard"], [5, "wolf"]]), a_town("dragon", [[1, "bear"]]), 0.1)
	for s: RefCounted in c.sides:
		expect(s.turrets.map(func(t: Dictionary) -> String: return t.of) == ["core"] and s.core.hp == R.CORE_HP, "nothing but a base stands on the land")
	expect(c.sides[0].core.pos.x + c.sides[1].core.pos.x == c.sides[0].size.x, "the same from both sides")
	# One small house cannot take a base, but the clock ends the fight and the middle decides it.
	c = Clash.new()
	c.open(a_town("marshal", [[12, "guard"]]), a_town("marshal", []), 1)
	expect(c.finish() == 1 and c.left() == 0.0 and c.sides[1].core.hp > 0.0, "a trickle does not take a base, and wins by the middle")
	c = Clash.new()
	c.open(a_town("marshal", []), a_town("marshal", []), 1)
	expect(c.finish() == 0 and c.left() == 0.0, "nobody against nobody ends too, in a draw")
	c = Clash.new()
	c.open(a_town("marshal", range(16).map(func(i: int) -> Array: return [i, "bear", 3])), a_town("marshal", []), 1)
	expect(c.finish() == 1 and c.left() > 0.0, "a great army takes the base (%.0f s left)" % c.left())


## When the time is up the bases decide, and the middle only between equals.
func check_ahead() -> void:
	var c := a_clash(a_town("marshal", []), a_town("marshal", []), 1.0)
	expect(c.ahead() == 0, "nobody is ahead at first")
	c.sides[1].holds = true
	expect(c.ahead() == -1, "between equal bases the middle decides")
	c.sides[1].core.hp -= 1.0
	expect(c.ahead() == 1, "a base that was hit counts for more")
	c.sides[0].core.hp -= 2.0
	expect(c.ahead() == -1, "and whose lost more is behind")
	expect(c.finish() == -1 and c.left() == 0.0, "which is how it ends")


## Everybody in the pool comes out of a house and takes part.
func check_kinds() -> void:
	var all: Array = R.HOUSES.keys()
	for n in range(0, all.size(), 12):
		var list: Array = []
		for i in mini(12, all.size() - n):
			list.append([i + 4, all[n + i]])
		var c := Clash.new()
		c.open(a_town("marshal", list), a_town("stoker", [[12, "guard", 2], [13, "sapper", 2], [14, "bear", 2], [9, "archer", 3], [10, "bat"]]), n + 1)
		var came := {}
		var fought := 0.0
		for i in 34 * D.TICK_HZ:
			c.step()
			for u: Dictionary in c.sides[0].units:
				came[u.kind] = true
			for s in c.sides:
				s.events.clear()
		fought = c.sides[0].kills
		for e: Array in list:
			expect(came.has(e[1]), "%s comes out" % e[1])
		expect(fought > 0.0 or c.over(), "and they fight")


# --- through the screens ---

func frames(n: int) -> void:
	for i in n:
		await process_frame


func click_at(at: Vector2, down := true, up := true) -> void:
	var to := root.get_final_transform()
	for press in ([true] if down else []) + ([false] if up else []):
		var move := InputEventMouseMotion.new()
		move.position = to * at
		root.push_input(move)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = press
		e.position = to * at
		root.push_input(e)
	await frames(2)


func tap_action(screen: Node, action: String) -> void:
	for h: Array in screen._hits:
		if h[1] == action:
			await click_at(h[0].get_center())
			return
	expect(false, "there is a button for %s" % action)


func check_view() -> void:
	var kept := Settings.path
	Settings.path = "user://rounds_check_settings.cfg"
	Brief.path = "user://rounds_check_last.cfg"
	DirAccess.remove_absolute(Brief.path)
	var app: Node = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	await frames(4)
	await tap_action(app.screen, "rounds")
	await frames(3)
	expect(app.current == "rounds_brief", "Play opens the commanders")
	var page: Node = app.screen
	var on := func() -> Array: return page._hits.map(func(h: Array) -> String: return h[1])
	expect(R.COMMANDERS.keys().all(func(id: String) -> bool: return "pick:" + id in on.call()) and "start" in on.call(), "all of them, and Start")
	expect(page.picked == R.COMMANDERS.keys()[0], "with one picked from the start")
	expect(R.COMMANDERS.values().all(func(c: Dictionary) -> bool: return Rich._info[c.face].n == page.BUST), "their faces are all drawn at one scale")
	for id: String in R.COMMANDERS:
		await tap_action(page, "pick:" + id)
		expect(page.picked == id, "a click picks %s" % id)
	expect(page._hits.all(func(h: Array) -> bool: return page.screen.encloses(h[0])), "and all of it is on the screen")
	var first := "mole"
	await tap_action(page, "pick:" + first)
	await tap_action(page, "start")
	await frames(4)
	var v: Node = app.screen
	expect(app.current == "rounds" and v.run.who.key == first, "Start starts the run with him")
	await tap_action(v, "r_ready")
	expect(v.phase == "build", "nobody goes without a house")
	await tap_action(v, "slot:0")
	expect(v.run.houses.size() == 1, "a click buys a house")
	var stood: Dictionary = v.m.units[-1]
	expect(stood.kind == v.run.houses.values()[0].makes and v.m.turrets.size() == 1, "and its units stand in the formation, the house itself off the land")
	var from: int = v.run.houses.keys()[0]
	var to: int = v.run.free_plots()[0]
	var spot := func(i: int) -> Vector2: return v.hud_at_tile(v.m.spot(R.plot_at(i)))
	await click_at(spot.call(from), true, false)
	await click_at(spot.call(to), false, true)
	expect(v.run.houses.has(to) and not v.run.houses.has(from), "a drag moves it")
	v.run.copper = 50
	var plot: int = v.run.free_plots()[3]
	await click_at(v.hud.slot_rect(1, R.SHOP).get_center(), true, false)
	await click_at(spot.call(plot), false, true)
	expect(v.run.houses.has(plot), "a drag from the shop puts it on a plot")
	var had: int = v.run.copper
	await click_at(spot.call(plot), true, false)
	await click_at(v.hud.shop_rect().get_center(), false, true)
	expect(not v.run.houses.has(plot) and v.run.copper > had, "a drag to the shop sells it")
	for i in 3:
		v.run.gifts.append({"kind": "wolf", "price": 0})
	for i in 3:
		v.act("slot:%d" % R.SHOP)
	await frames(2)
	expect(v.run.houses.values().any(func(h: Dictionary) -> bool: return h.level == 2 and h.makes == "wolf"), "three gifts of a kind merge")
	await tap_action(v, "r_ready")
	expect(v.phase == "fight" and not v.foe.is_empty(), "Ready brings somebody to fight")
	expect(Towns._read(Towns.path).size() == 1, "and keeps our town for others")
	for i in 3:
		v._advance()
		v._animate(0.03)
		await frames(1)
	expect(v.m.units.size() > 0 and v.m.waves == 1, "the first wave comes")
	var body := func(x: Dictionary) -> Vector2: return v.hud_at_tile(v._unit_drawn(x))
	var ours: Dictionary = v.m.units[-1]
	var foe: Dictionary = v.m.rival.units[-1]
	ours.pos = Vector2(22, 3)
	foe.pos = Vector2(30, 12)
	for u: Dictionary in v.m.units + v.m.rival.units:
		if u.id != ours.id and u.id != foe.id:
			u.pos = Vector2(26, 7)
	v.paused = true
	v._was.clear()
	v.duel._watch()
	await frames(2)
	await click_at(body.call(ours))
	expect(v.selected == [ours.id] and v.card.seat.has_area(), "a click on a unit of ours shows it")
	await click_at(body.call(foe))
	expect(v.selected.is_empty() and v.watched == foe.id, "and one on theirs shows that instead")
	expect(v._hits.filter(func(h: Array) -> bool: return h[1].begins_with("speed:")).all(func(h: Array) -> bool: return not h[0].intersects(v.hud.mid_block()) and h[0].end.y < v._open_view().position.y), "the speed is out of the way at the top")
	await click_at(v.hud_at_tile(v.m.turrets[-1].pos))
	expect(v.selected.is_empty() and v.sites.is_empty() and v.watched == v.NOTHING, "a click on a base or the floor shows nobody")
	v.paused = false
	v.m.rival.core.hp = 0.0
	v._advance()
	v._ending = v.ENDS
	await frames(2)
	expect(v.phase == "result" and v.run.wins == 1, "a base that falls wins the round")
	await tap_action(v, "r_next")
	expect(v.phase == "build" and v.run.round == 2, "Next opens the next one")
	v.run.wins = R.WINS - 1
	v.act("r_ready")
	v.m.rival.core.hp = 0.0
	v._advance()
	v._ending = v.ENDS
	await frames(2)
	await tap_action(v, "r_next")
	expect(v.phase == "end", "the tenth win ends the run")
	await tap_action(v, "r_next")
	await frames(3)
	expect(app.current == "rounds_brief" and app.screen.picked == first, "and Leave goes back to the commanders, with him still picked")
	app.queue_free()
	Settings.path = kept
	await frames(2)
