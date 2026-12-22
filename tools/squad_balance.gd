extends SceneTree
## How many waves an army holds in each round, for setting D.WAVES. Rounds start over, so each is
## measured alone: a chain of that many rooms, that round's coins and chips, and waves without end
## until the hive falls or `cap` waves are held.
## godot --headless --path . -s tools/squad_balance.gd -- [who=strong] [rounds=1,2,3,4,5,6] [seeds=1-6] [cap=40] [starter]
## `who` is idle, casual (sim/squad_bot.gd) or strong (sim/squad_pro.gd); any other key=value turns
## one of the strong player's knobs.

const Squad := preload("res://sim/squad.gd")
const D := preload("res://sim/squad_defs.gd")
const Bot := preload("res://sim/squad_bot.gd")
const Pro := preload("res://sim/squad_pro.gd")


func _initialize() -> void:
	var opts := {"who": "strong", "rounds": "1,2,3,4,5,6", "seeds": "1-6", "cap": "40"}
	var knobs := {}
	var args := OS.get_cmdline_user_args()
	for a: String in args:
		if "=" in a:
			var k := a.get_slice("=", 0)
			if opts.has(k):
				opts[k] = a.get_slice("=", 1)
			else:
				knobs[k] = a.get_slice("=", 1)
	var seeds := range(int(opts.seeds.get_slice("-", 0)), int(opts.seeds.get_slice("-", 1)) + 1)
	for r: String in opts.rounds.split(","):
		var held: Array = []
		var secs := 0.0
		for s: int in seeds:
			var got := measure(int(r), s, opts.who, int(opts.cap), D.STARTER if "starter" in args else [], knobs)
			held.append(got[0])
			secs += got[1] / maxf(1.0, got[0]) / seeds.size()
		var sorted := held.duplicate()
		sorted.sort()
		print("%s round %s: held %s | median %d | %.0f s a wave" % [opts.who, r, held, sorted[sorted.size() / 2], secs])
	quit()


## [waves held, seconds they took]
static func measure(r: int, game_seed: int, who: String, cap: int, kinds: Array, knobs := {}) -> Array:
	var sim := Squad.new()
	sim.start(game_seed, kinds)
	for i in r - 1:
		sim._end_round()
		sim.pick(0)
	var bot: RefCounted
	if who == "strong":
		bot = Pro.new()
		for k: String in knobs:
			var v: String = knobs[k]
			bot.opts[k] = float(v) if v.is_valid_float() else v == "true" if v in ["true", "false"] else v
	else:
		bot = Bot.new(who != "idle")
	if who == "idle":
		sim.ready()
	var began := 0
	while not sim.over() and sim.wave <= cap and sim.tick < 3600 * Squad.TICK_HZ:
		bot.act(sim)
		if sim.state == "wave":
			if began == 0:
				began = sim.tick
			while sim._queue.size() < D.WAVE_SIZE * 2:
				sim._queue.append("basic")
		sim.step()
		sim.events.clear()
	return [sim.wave - 1, float(sim.tick - began) / Squad.TICK_HZ]
