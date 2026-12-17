extends SceneTree
## Headless check: godot --headless --path . -s tests/check.gd

const Defs := preload("res://sim/defs.gd")
const Sim := preload("res://sim/sim.gd")
const Bot := preload("res://sim/bot.gd")

const ROOM := "res://data/rooms/switchback.json"
const MAX_TICKS := Sim.TICK_HZ * 60 * 30

var failures := 0


func _initialize() -> void:
	check_room(ROOM)
	check_economy()
	check_props()
	check_ported()
	check_upgrades()
	check_roles()
	var idle := run(null)
	expect(idle.state == "lost", "doing nothing loses (got %s)" % idle.state)
	print("idle: %s at wave %d" % [idle.state, idle.wave])
	var lazy := run(Bot.new(Bot.switchback_spots(), false))
	expect(lazy.state == "lost", "spending only the starting money loses (got %s, lives %d)" % [lazy.state, lazy.lives])
	print("lazy: %s at wave %d" % [lazy.state, lazy.wave])
	var a := run(Bot.new(Bot.switchback_spots()))
	print("bot: %s at wave %d, lives %d, money %d, %d towers, %.0f s" % [
		a.state, a.wave, a.lives, a.money, a.towers.size(), float(a.tick) / Sim.TICK_HZ])
	expect(a.state == "won", "scripted bot wins")
	var b := run(Bot.new(Bot.switchback_spots()))
	expect(a.tick == b.tick and a.money == b.money and a.lives == b.lives, "bot run is deterministic")
	print("check %s" % ("ok" if failures == 0 else "FAILED (%d)" % failures))
	quit(1 if failures else 0)


func expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)


func run(bot: Bot) -> Sim:
	var sim := Sim.new()
	sim.load_file(ROOM)
	while not sim.over() and sim.tick < MAX_TICKS:
		if bot:
			bot.act(sim)
		sim.step()
		sim.events.clear()
	return sim


func check_room(file: String) -> void:
	var sim := Sim.new()
	sim.load_file(file)
	expect(sim.path_len > 10.0, "path has length")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	expect(sim.props.size() == data.get("props", []).size(), "every room prop lands off the path")
	for w in sim.waves:
		for group in w:
			expect(Defs.ENEMIES.has(group[0]), "wave enemy %s exists" % group[0])
	print("%s: path %.0f tiles, %d props, %d waves" % [sim.room_name, sim.path_len, sim.props.size(), sim.waves.size()])


func small(money := 0) -> Sim:
	var sim := Sim.new()
	sim.load_room({"name": "t", "money": money, "lives": 5, "path": [[0, 1], [11, 1]], "waves": [[["basic", 1]]]})
	return sim


## Buying anywhere off the lane, upgrading at 1x then 2x the price, and selling.
func check_economy() -> void:
	var sim := Sim.new()
	sim.load_room({"name": "t", "money": 1000, "lives": 5, "path": [[0, 1], [11, 1]], "waves": [[["basic", 1]]]})
	var a := Vector2i(2, 2)
	var p := sim.price("blaster")
	expect(Defs.TOWER_ORDER.all(func(k: String) -> bool: return sim.can_buy(k)), "every tower can be bought from the start")
	expect(not sim.buy("nope", a), "only real towers can be bought")
	expect(not sim.buy("blaster", Vector2i(3, 1)), "can't build on the path")
	expect(sim.buy("blaster", a) and sim.money == 1000 - p, "buying costs the price")
	expect(not sim.buy("cannon", a), "can't build on a tower")
	expect(sim.buy("blaster", Vector2i(-40, 90)), "the board has no edge")
	var t: Dictionary = sim.tower_at(a)
	expect(sim.upgrade_cost(t) == p and sim.upgrade(t.id) and t.level == 1, "level 2 costs the price again")
	expect(sim.upgrade_cost(t) == 2 * p and sim.upgrade(t.id) and t.level == 2, "level 3 costs twice the price")
	expect(sim.upgrade_cost(t) == -1 and not sim.upgrade(t.id), "level 3 is the top")
	expect(t.spent == 4 * p, "a level 3 has cost four times the price")
	var before := sim.money
	expect(sim.sell(t.id) and sim.money == before + int(4 * p * Defs.SELL_RATE), "selling refunds 80%")
	sim.money = p - 1
	expect(not sim.buy("blaster", a), "no tower without the money")


## Towers shoot props on their own, but only while no enemy is in reach; breaking one pays.
func check_props() -> void:
	var sim := Sim.new()
	sim.load_room({"name": "t", "money": Defs.TOWERS.blaster.price, "lives": 5, "path": [[0, 1], [11, 1]],
		"waves": [[["basic", 3]]], "props": [["crystal", 3, 2], ["bush", 9, 3], ["rock", 4, 1]]})
	expect(sim.prop_at(Vector2i(4, 1)).is_empty(), "a room prop on the path is dropped")
	sim.buy("blaster", Vector2i(2, 2))
	var crystal: Dictionary = sim.prop_at(Vector2i(3, 2))
	while sim.enemies.is_empty() and sim.tick < 1000:
		sim.step()
	expect(sim.wave == 1, "the first wave starts by itself")
	var grown: Array = sim.props.filter(func(p: Dictionary) -> bool: return p.wave0 == 1)
	var near := grown.all(func(p: Dictionary) -> bool: return not sim.path_cells.has(p.cell) and absi(p.cell.y - 1) == 1)
	expect(grown.size() == Defs.PROP_WAVE and near, "each wave grows new props right beside the lane")
	expect(crystal.hp < crystal.max_hp, "an idle tower chips at a prop")
	# Let a shot already in the air land before comparing.
	for i in 8:
		sim.step()
	var hp: float = crystal.hp
	while sim.money == 0 and sim.tick < 2000:
		sim.step()
	expect(crystal.hp == hp, "an enemy in reach comes before a prop")
	var bush: Dictionary = sim.prop_at(Vector2i(9, 3))
	var before := sim.money
	sim._damage(bush, 999.0)
	expect(bush.dead and sim.money == before + int(Defs.PROPS.bush.pay), "breaking a prop pays out")


## Volley and needle hold a lane alone; one arc strike chains through a group; the mint pays on its timer.
func check_ported() -> void:
	for kind: String in ["volley", "needle", "arc"]:
		var sim := small(Defs.TOWERS[kind].price)
		sim.waves = [[["basic", 4]]]
		expect(sim.buy(kind, Vector2i(5, 2)), "%s places" % kind)
		var most := 0
		var first_kills := 0
		while not sim.over() and sim.tick < Sim.TICK_HZ * 60:
			sim.step()
			for e: Dictionary in sim.events:
				if e.type == "kill" and first_kills >= 0:
					first_kills += 1
				elif e.type == "zap" and first_kills > 0:
					first_kills = -first_kills
			sim.events.clear()
			most = maxi(most, sim.shots.size())
		if kind == "arc":
			expect(absi(first_kills) >= 3, "one arc strike kills three bunched enemies (got %d)" % absi(first_kills))
		else:
			expect(sim.state == "won" and sim.lives == 5, "%s alone clears a small wave (got %s, lives %d)" % [kind, sim.state, sim.lives])
		if kind == "volley":
			expect(most >= 3, "volley fires a fan of bolts (most in flight %d)" % most)
	var sim := small(Defs.TOWERS.mint.price)
	sim.buy("mint", Vector2i(5, 2))
	var before := sim.money
	for i in int(Defs.TOWERS.mint.every[0] * Sim.TICK_HZ) + 1:
		sim.step()
	expect(sim.money - before == Defs.TOWERS.mint.pay[0], "mint pays once per period (got %d)" % (sim.money - before))


## Each upgrade shows on the board: more blaster shots, twin shells, a wider volley, twin needles.
func check_upgrades() -> void:
	for want: Array in [["blaster", 1, 2], ["blaster", 2, 3], ["cannon", 2, 2], ["volley", 1, 4], ["needle", 1, 2]]:
		var sim := small(10000)
		sim.waves = [[["tank", 1]]]
		sim.buy(want[0], Vector2i(5, 2))
		var t: Dictionary = sim.towers[0]
		for i in want[1]:
			sim.upgrade(t.id)
		var fired := 0
		while fired == 0 and sim.tick < Sim.TICK_HZ * 30:
			sim.step()
			fired = sim.shots.size()
		expect(fired == want[2], "%s level %d fires %d at once (got %d)" % [want[0], want[1] + 1, want[2], fired])


## Each tower's job: the laser ramps on one target, the needle takes the toughest, volley shoves back.
func check_roles() -> void:
	var sim := small(10000)
	sim.waves = [[["boss", 1]]]
	sim.buy("laser", Vector2i(5, 2))
	var t: Dictionary = sim.towers[0]
	while (sim.enemies.is_empty() or not t.beam_on) and not sim.over() and sim.tick < Sim.TICK_HZ * 30:
		sim.step()
	var e: Dictionary = sim.enemies[0]
	var hp: float = e.hp
	sim.step()
	var early: float = hp - e.hp
	for i in int(Defs.TOWERS.laser.ramp_time * Sim.TICK_HZ):
		sim.step()
	hp = e.hp
	sim.step()
	var late: float = hp - e.hp
	expect(late > early * Defs.TOWERS.laser.ramp * 0.9, "the laser burns hotter the longer it holds (x%.1f)" % (late / maxf(early, 0.001)))

	sim = small(10000)
	sim.waves = [[["basic", 1], ["tank", 1]]]
	var spot := Vector2(5.5, 2.5)
	while not sim.over() and sim.tick < Sim.TICK_HZ * 20 and not (sim.enemies.size() == 2 and sim.enemies.all(
			func(x: Dictionary) -> bool: return x.pos.distance_to(spot) <= Defs.TOWERS.needle.range[0])):
		sim.step()
	sim.buy("needle", Vector2i(5, 2))
	var aimed := ""
	while aimed == "" and not sim.over() and sim.tick < Sim.TICK_HZ * 30:
		sim.step()
		if not sim.shots.is_empty():
			aimed = sim.find(sim.shots[0].target).get("kind", "")
	expect(aimed == "tank", "the needle shoots the toughest enemy in reach first (got %s)" % aimed)

	for kind: String in ["basic", "boss"]:
		sim = small(10000)
		sim.waves = [[[kind, 1]]]
		sim.buy("volley", Vector2i(6, 2))
		var back := false
		var last := 0.0
		while not sim.over() and sim.tick < Sim.TICK_HZ * 40 and not back:
			sim.step()
			if not sim.enemies.is_empty():
				back = sim.enemies[0].d < last - 0.01
				last = sim.enemies[0].d
		expect(back == (kind == "basic"), "volley shoves a %s back: %s" % [kind, back])
