extends SceneTree
## Headless check: godot --headless --path . -s tests/check.gd

const Defs := preload("res://sim/defs.gd")
const Sim := preload("res://sim/sim.gd")
const Bot := preload("res://sim/bot.gd")

const ROOM := "res://data/rooms/lights_out.json"
const OTHER_ROOMS := ["frost_hollow", "sunscorch_dunes", "ember_wastes"]
const MAX_TICKS := Sim.TICK_HZ * 60 * 30

var failures := 0


func _initialize() -> void:
	check_room(ROOM)
	for name in OTHER_ROOMS:
		check_room("res://data/rooms/%s.json" % name)
	check_idle_loses()
	check_lazy_loses()
	var a := check_bot_wins()
	var b := run(Bot.new(Bot.lights_out_plan()))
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
	while not sim.state in ["won", "lost"] and sim.tick < MAX_TICKS:
		if bot:
			bot.act(sim)
		elif sim.state == "build":
			sim.start_wave()
		sim.step()
		sim.events.clear()
	return sim


func check_room(file: String) -> void:
	var sim := Sim.new()
	sim.load_file(file)
	expect(sim.path_len > 10.0, "path has length")
	for c in sim.path_cells:
		expect(sim.in_bounds(c), "path cell %s in bounds" % c)
	var seen := {}
	for p in sim.props:
		for x in p.size.x:
			for y in p.size.y:
				var c: Vector2i = p.cell + Vector2i(x, y)
				expect(sim.in_bounds(c), "%s at %s in bounds" % [p.kind, c])
				expect(not sim.path_cells.has(c) and not sim.bed_cells.has(c), "%s at %s off the path" % [p.kind, c])
				expect(not seen.has(c), "%s at %s doesn't overlap" % [p.kind, c])
				seen[c] = true
	var free := 0
	for x in sim.cols:
		for y in sim.rows:
			if sim.cell_free(Vector2i(x, y)):
				free += 1
	expect(free >= 25, "%s leaves room to build" % sim.room_name)
	print("%s: path %.0f tiles, %d props, %d free cells, %d waves" % [sim.room_name, sim.path_len, sim.props.size(), free, sim.waves.size()])


func check_idle_loses() -> void:
	var sim := run(null)
	expect(sim.state == "lost", "doing nothing loses (got %s)" % sim.state)
	print("idle: %s at wave %d" % [sim.state, sim.wave])


func check_lazy_loses() -> void:
	var lazy := Bot.new([
		{"op": "build", "kind": "slingshot", "at": Vector2i(8, 2)},
		{"op": "build", "kind": "slingshot", "at": Vector2i(3, 3)},
		{"op": "upgrade", "at": Vector2i(8, 2)},
		{"op": "upgrade", "at": Vector2i(3, 3)},
		{"op": "upgrade", "at": Vector2i(8, 2)},
		{"op": "upgrade", "at": Vector2i(3, 3)},
	])
	var sim := run(lazy)
	expect(sim.state == "lost", "two slingshots alone lose (got %s, lives %d)" % [sim.state, sim.lives])
	print("lazy: %s at wave %d" % [sim.state, sim.wave])


func check_bot_wins() -> Sim:
	var bot := Bot.new(Bot.lights_out_plan())
	var sim := run(bot)
	print("bot: %s at wave %d, lives %d, money %d, plan %d/%d, props left %d, %.0f s" % [
		sim.state, sim.wave, sim.lives, sim.money, bot.next, bot.plan.size(), sim.props.size(),
		float(sim.tick) / Sim.TICK_HZ])
	expect(sim.state == "won", "scripted bot wins")
	expect(sim.lives >= 8, "scripted bot keeps at least 8 lives (got %d)" % sim.lives)
	return sim
