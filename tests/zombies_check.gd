extends SceneTree
## The run against zombies (docs/zombie-run.md): the armies in data/rounds/zombies.json, the rules of a run, and all of it through the real screens.
## godot --headless --path . -s tests/zombies_check.gd     (`-- part=data`, `rules`, `view`: shares to run side by side)

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Zombies := preload("res://sim/zombies.gd")
const Clash := preload("res://sim/clash.gd")
const Bot := preload("res://sim/rounds_bot.gd")
const View := preload("res://view/rounds_view.gd")
const Towns := preload("res://view/towns.gd")
const Best := preload("res://view/best.gd")
const Brief := preload("res://view/rounds_brief.gd")
const Rich := preload("res://view/rich.gd")
const Words := preload("res://view/words.gd")
const Texts := preload("res://view/texts.gd")
const Checks := preload("res://tests/rounds_check.gd")

var failures := 0


func _initialize() -> void:
	var ears := Checks.Ears.new()
	OS.add_logger(ears)
	var part := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = a.trim_prefix("part=")
	Rich.enable(true)
	Towns.path = "user://zombies_check_%s.json" % part
	Best.path = "user://zombies_check_best_%s.cfg" % part
	Brief.path = "user://zombies_check_last_%s.cfg" % part
	for p: String in [Towns.path, Best.path, Brief.path]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	if part in ["", "data"]:
		check_armies()
		check_units()
	if part in ["", "rules"]:
		check_run()
		check_ends()
		check_loot()
		check_apart()
		check_fight()
	if part in ["", "view"]:
		await check_view()
	expect(ears.heard == 0, "%d script errors" % ears.heard)
	print("zombies check %s" % ("ok" if failures == 0 else "FAILED (%d)" % failures))
	quit(1 if failures else 0)


func expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)


func a_run(who := "marshal", game_seed := 5) -> Zombies:
	var r := Zombies.new()
	r.start(who, game_seed)
	return r


# --- the armies ---

func check_armies() -> void:
	var all: Array = R.ZOMBIES.rounds
	expect(all.size() == R.WINS, "there is a round for every win (%d)" % all.size())
	var used := {}
	for stage in range(1, all.size() + 1):
		expect(all[stage - 1].size() >= 2, "round %d has several armies" % stage)
		var seen := {}
		for i: int in all[stage - 1].size():
			var its: Dictionary = all[stage - 1][i]
			var name := "round %d, %s" % [stage, its.get("name", "?")]
			expect(its.keys().all(func(k: String) -> bool: return k in ["name"] + Zombies.PLACES) and Zombies.PLACES.all(func(c: String) -> bool: return its.get(c, []).size() <= R.ROWS), "%s says who stands where and nothing else" % name)
			var town := Zombies.army(stage, i)
			var many := 0
			for h: Dictionary in town.houses:
				used[h.kind] = true
				many += h.n
				expect(R.HOUSES.has(h.kind) and h.level in range(1, R.LEVELS + 1) and h.n >= 1, "%s: nobody is called %s, or not so many of him, or of no such level" % [name, h.kind])
			expect(many > 0 and many <= R.LIMIT, "%s has %d units, and all of them can come" % [name, many])
			seen[JSON.stringify(town.houses)] = true
			var c := Clash.new()
			c.open({"who": "marshal", "houses": [], "hero": false}, town, 1)
			var side: RefCounted = c.sides[1]
			expect(side.units.size() == many and Zombies.roll_call(town).all(func(k: Array) -> bool: return side.units.filter(func(u: Dictionary) -> bool: return u.kind == k[0]).size() == k[1]), "%s: as many come as are told" % name)
			expect(side.units.all(func(u: Dictionary) -> bool: return is_equal_approx(side.rank_power(u), R.level_mult(u.rank))), "%s: they are as strong as their level" % name)
			expect(side.units.all(func(u: Dictionary) -> bool: return u.pos.x > side.size.x / 2.0), "%s stands on its side" % name)
		expect(seen.size() == all[stage - 1].size(), "the armies of round %d are not the same" % stage)
	# Others may stand among them, as strong as those one buys.
	var c := Clash.new()
	c.open({"who": "marshal", "houses": [], "hero": false}, Zombies.army(1, 0).merged({"houses": [{"plot": 8, "kind": "rhino", "makes": "rhino", "level": 1, "n": 3}]}, true), 1)
	expect(c.sides[1].units.size() == 3 and is_equal_approx(c.sides[1].rank_power(c.sides[1].units[0]), R.HOUSES.rhino.might), "a unit of the shop may stand among them")
	expect(R.ZOMBIES.houses.keys().all(func(k: String) -> bool: return used.has(k)), "every zombie comes at some time (%s)" % [R.ZOMBIES.houses.keys().filter(func(k: String) -> bool: return not used.has(k))])
	var boss := func(town: Dictionary) -> bool: return town.houses.any(func(h: Dictionary) -> bool: return R.HOUSES[h.kind].get("boss", false))
	for stage in range(1, all.size() + 1):
		for i: int in all[stage - 1].size():
			expect(boss.call(Zombies.army(stage, i)) == (stage == R.WINS), "a boss comes in the last round, and only there (%d)" % stage)


func check_units() -> void:
	for k: String in R.ZOMBIES.houses:
		expect(D.UNITS.has(k) and D.UNITS[k].pack == "zombies", "%s is a unit of the pack of zombies" % k)
		expect(not R.SHARED.has(k) and R.PACKS.values().all(func(p: Dictionary) -> bool: return not p.pool.has(k)) and not k in D.basics() and not k in D.base_kinds(), "nobody can buy %s" % k)
		expect(Rich.has(k), "%s has a picture" % k)
		var said: String = Texts.says({}, k)
		expect(not range(10).any(func(n: int) -> bool: return str(n) in said) and said.length() <= 80, "%s is told in a plain line: %s" % [k, said])
		expect(not "{" in Words.about(k), "and in numbers: %s" % Words.about(k))
	expect(not R.COMMANDERS.has(R.ZOMBIES.who.key) and is_same(R.who(R.ZOMBIES.who.key), R.ZOMBIES.who), "who leads them is no hero to pick, but can be looked up")


# --- the rules ---

func check_run() -> void:
	var a := a_run("stoker", 77)
	var b := a_run("stoker", 77)
	expect(a.picks == b.picks and a.shop == b.shop, "the same seed brings the same armies and the same shop")
	var plain := Rounds.new()
	plain.start("stoker", 77)
	expect(plain.shop == a.shop, "the armies are drawn apart from the shop")
	expect(range(40).map(func(i: int) -> Array: return a_run("stoker", i).picks).any(func(p: Array) -> bool: return p != a.picks), "another seed brings others")
	for stage in range(1, 11):
		var came := {}
		for i in 60:
			came[a_run("stoker", i).picks[stage - 1]] = true
		expect(came.size() == R.ZOMBIES.rounds[stage - 1].size(), "every army of round %d comes to somebody" % stage)
	var r := a_run()
	var first := r.ahead()
	expect(r.stage() == 1 and r.round == 1 and first.round == 1 and r.ahead() == first and r.pick_foe([]) == first, "who is seen is who is met")
	r.copper = 3
	r.settle(-1, first)
	expect(r.losses == 1 and r.stage() == 1 and r.ahead() == first, "a lost fight costs a life, and the same army waits")
	expect(r.round == 2 and r.copper == R.INCOME and r.grown == R.TIER_ROUND, "after another turn in the shop, with the copper of a round and nearer to the next tier")
	r.settle(0, first)
	expect(r.verdict(0) == -1 and r.losses == 2 and r.stage() == 1, "not to win is to lose")
	r.settle(1, first)
	expect(r.wins == 1 and r.losses == 2 and r.stage() == 2 and r.ahead().id != first.id and r.ahead().round == 2, "a win brings the next one")


func check_ends() -> void:
	var r := a_run()
	for i in Zombies.LIVES:
		expect(not r.over(), "a run goes on with a life left")
		r.settle(-1, r.ahead())
	expect(r.over() and not r.won() and not r.reroll() and r.ready().is_empty(), "three lost fights end it")
	r = a_run()
	for i in R.WINS:
		expect(not r.over(), "it goes on until all ten are beaten")
		r.settle(1, r.ahead())
	expect(r.over() and r.won() and not r.go_on() and r.stage() == R.WINS, "ten won ones end it well, and there is nobody after them")


## Night Agent takes the best of whom he has met, and they fight for him: a boss never.
func check_loot() -> void:
	var r := a_run("night_agent")
	var town := Zombies.army(8, 0)
	r.settle(1, town)
	expect(r.gifts.size() == mini(r.who.steals, town.houses.size()) and r.gifts.all(func(g: Dictionary) -> bool: return R.is_zombie(g.kind) and g.price == 0), "he gets free zombies (%s)" % [r.gifts])
	var kind: String = r.gifts[0].kind
	expect(r.buy(r.shop.size(), 8) and r.town().houses[0].kind == kind, "and can place them")
	var c := Clash.new()
	c.open(r.town(), r.ahead(), 1)
	expect(c.sides[0].units.size() == R.HOUSES[kind].units and is_equal_approx(c.sides[0].rank_power(c.sides[0].units[0]), R.HOUSES[kind].might), "as many as a house of them has, with a part of their strength")
	for i: int in R.ZOMBIES.rounds[R.WINS - 1].size():
		r = a_run("night_agent")
		r.settle(-1, Zombies.army(R.WINS, i))
		expect(r.gifts.all(func(g: Dictionary) -> bool: return not R.HOUSES[g.kind].get("boss", false)), "but no boss")


## No army is a player's town, and none of them is met in the other mode.
func check_apart() -> void:
	for stage in range(1, R.WINS + 1):
		for i: int in R.ZOMBIES.rounds[stage - 1].size():
			expect(not Rounds.fair(Zombies.army(stage, i)), "an army of zombies is no town that somebody could have bought")
	var r := Rounds.new()
	r.start("marshal", 3)
	expect(r.pick_foe([Zombies.army(1, 0)]).is_empty() and r.ahead().is_empty() and r.lives() == R.LIVES and r.stage() == r.round and r.verdict(0) == 0, "against other players all is as it was")
	expect(not Towns.all().any(func(t: Dictionary) -> bool: return t.houses.any(func(h: Dictionary) -> bool: return R.is_zombie(h.kind))), "no town that ships has a zombie")


## The same fight every time, and each side can win one.
func check_fight() -> void:
	var r := a_run("marshal", 9)
	Bot.new(9).build(r)
	var ends: Array = []
	for i in 2:
		var c := Clash.new()
		c.open(r.town(), r.ahead(), 4)
		ends.append([c.finish(), c.tick, c.print_of()])
	expect(ends[0] == ends[1], "a fight goes the same way twice")
	expect(ends[0][0] == 1, "a scripted player beats the first army")
	var c := Clash.new()
	c.open(r.town(), Zombies.army(9, 0), 4)
	expect(c.finish() == -1, "but not the ninth, with a town of round 1")


# --- through the screens ---

func frames(n: int) -> void:
	for i in n:
		await process_frame


func click_at(at: Vector2) -> void:
	var to := root.get_final_transform()
	for press in [true, false]:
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


## Ends the fight for one side, by the scripts: the library would play on by its own numbers.
func finish(v: Node, ours: bool) -> void:
	if v.duel.get("core") != null:
		v.duel._hand_over("a test")
	for i in 60 * D.TICK_HZ:
		if v.duel.over():
			break
		var side: RefCounted = v.duel.sides[int(ours)]
		for u: Dictionary in side.units + side.husks:
			u["hp" if u.has("hp") else "t"] = 0.0
		v._advance()
	v._ending = v.ENDS
	await frames(3)


func check_view() -> void:
	var app: Node = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	await frames(3)
	expect(app.screen._hits.map(func(h: Array) -> String: return h[1]) == ["start", "versus", "settings", "quit"], "the title page has both modes")
	await tap_action(app.screen, "versus")
	await frames(3)
	expect(app.current == "rounds_brief" and app.screen.mode == "versus", "Versus opens the heroes for a run against other players")
	await tap_action(app.screen, "back")
	await frames(3)
	await tap_action(app.screen, "start")
	await frames(3)
	expect(app.current == "rounds_brief" and app.screen.mode == "zombies", "and Start those for a run against zombies")
	await tap_action(app.screen, "pick:stoker")
	await tap_action(app.screen, "start")
	await frames(3)
	var v: Node = app.screen
	expect(app.current == "rounds" and v.run is Zombies and v.run.who.key == "stoker", "a run against zombies, with the hero that was picked")
	var town: Dictionary = v.run.ahead()
	var many: int = town.houses.reduce(func(n: int, h: Dictionary) -> int: return n + h.n, 0)
	var theirs: Array = v.m.rival.units
	expect(theirs.size() == many and v.foes().size() == many, "all of the first army stand there while one shops")
	expect(theirs.all(func(u: Dictionary) -> bool: return v.screen.has_point(v.hud_at_tile(u.pos))), "and all of them are on the screen")
	expect(range(R.plots(v.run.who)).all(func(i: int) -> bool: return v.screen.encloses(v.plot_rect(i)) and not v.plot_rect(i).intersects(v.hud.shop_rect()) and not v.plot_rect(i).intersects(v.hud.pad_rect())), "and so are all of our plots, clear of the shop and of the place to sell")
	for k: Array in Zombies.roll_call(town):
		await tap_action(v, "ahead:" + k[0])
		expect(v.foes().any(func(b: Dictionary) -> bool: return b.id == v.watched and b.kind == k[0]) and v.hud._boxed_at > 0.0, "a press on the face of a kind tells about it")
	v._take([])
	var one: Dictionary = theirs[0]
	await click_at(v.hud_at_tile(one.pos))
	expect(v.foes().any(func(b: Dictionary) -> bool: return b.id == v.watched and b.kind == one.kind), "and so does one on somebody of them")
	expect(v.says(one.kind) == Texts.says({}, one.kind), "with a plain line")
	var side: RefCounted = v.m.rival
	# The back column of whoever digs (Old Mole, who is shelved) stays at home until the fight.
	R.COMMANDERS.mole = R.commanders("res://data/rounds/shelved.json").mole
	v.run.who = R.COMMANDERS.mole
	v.run.houses.clear()
	for p: int in [0, 1, 4, 5, 8, 9]:
		v.run.houses[p] = {"kind": "bear", "makes": "bear", "level": 3, "parts": 1, "paid": 3, "grown": 0, "honed": 0}
	v.rebuild()
	expect(is_same(v.m.rival, side) and v.m.rival.units.all(func(u: Dictionary) -> bool: return v.m.shades.has(u.id)), "the army stays as it is when the town changes")
	expect(not v.m.units.is_empty() and v.m.units.all(func(u: Dictionary) -> bool: return u.pos.x < v.m.size.x / 2.0), "with ours at home")
	v.run.who = R.COMMANDERS.stoker
	v.rebuild()
	R.COMMANDERS.erase("mole")
	await tap_action(v, "r_ready")
	expect(v.phase == "fight" and v.foe == town, "who was seen is who is fought")
	expect(v.m.rival.units.size() == many and range(many).all(func(i: int) -> bool: return v.m.rival.units[i].kind == side.units[i].kind and v.m.rival.units[i].pos == side.units[i].pos), "as they stood")
	expect(not FileAccess.file_exists(Towns.path), "and the town is kept for nobody")
	await finish(v, false)
	expect(v.phase == "result" and v.outcome == -1 and v.run.losses == 1, "a lost fight costs a life")
	await tap_action(v, "r_next")
	await frames(3)
	expect(v.phase == "build" and v.run.ahead() == town and v.m.rival.units.size() == many and v.run.stage() == 1, "and the same army waits")
	await tap_action(v, "r_ready")
	await finish(v, true)
	expect(v.outcome == 1 and v.run.wins == 1, "a win")
	await tap_action(v, "r_next")
	await frames(3)
	expect(v.run.stage() == 2 and v.m.rival.town.id == v.run.ahead().id and v.m.rival.town.round == 2, "brings the next one")
	v.run.wins = 9
	v.restart()
	await frames(2)
	await tap_action(v, "r_ready")
	await finish(v, true)
	await tap_action(v, "r_next")
	await frames(3)
	var on: Array = v._hits.map(func(h: Array) -> String: return h[1])
	expect(v.phase == "end" and v.run.won() and "restart" in on and "r_next" in on and not "r_on" in on, "the tenth ends the run")
	expect(Best.of(v.best_key()) == 10 and Best.of(Best.pair(v.run.who)) == 0, "and is written down apart from the other mode")
	await tap_action(v, "restart")
	await frames(3)
	v = app.screen
	expect(app.current == "rounds" and v.run is Zombies and v.run.who.key == "stoker" and v.run.wins == 0, "Play again begins another of the same")
	v.run.houses[8] = {"kind": "bear", "makes": "bear", "level": 1, "parts": 1, "paid": 3, "grown": 0, "honed": 0}
	v.run.losses = 2
	v.rebuild()
	await tap_action(v, "r_ready")
	await finish(v, false)
	await tap_action(v, "r_next")
	await frames(3)
	expect(v.phase == "end" and not v.run.won(), "the third loss ends it too")
	await tap_action(v, "r_next")
	await frames(3)
	expect(app.current != "rounds" and app.screen.picked == "stoker", "and Leave goes back to the heroes")
	expect(not FileAccess.file_exists(Towns.path), "still with no town kept")
	app.queue_free()
	await frames(2)
