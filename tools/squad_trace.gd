extends SceneTree
## Prints the scripted squad player's run round by round, for balance.
## godot --headless --path . -s tools/squad_trace.gd -- [seed] [starter]
## With `starter` the run has only D.STARTER unlocked; otherwise every kind.

const Squad := preload("res://sim/squad.gd")
const D := preload("res://sim/squad_defs.gd")
const Bot := preload("res://sim/squad_bot.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var game_seed := int(args[0]) if args.size() > 0 else 4
	var sim := Squad.new()
	sim.start(game_seed, D.STARTER if "starter" in args else [])
	var bot := Bot.new(true)
	var start := Time.get_ticks_msec()
	var round := 0
	while not sim.over() and sim.tick < 3600 * Squad.TICK_HZ:
		bot.act(sim)
		if sim.state == "wave" and sim.round != round:
			round = sim.round
			print("round %d: %d rooms (%s), %d units, %d bugs coming, hive %d, chips %d, %d s real" % [round, sim.rooms.size(), sim.rooms[-1].id, sim.units.size(), sim.waves_in(round) * D.WAVE_SIZE, sim.hive_hp, sim.chips, (Time.get_ticks_msec() - start) / 1000])
		if sim.state == "wave" and sim.tick % (60 * Squad.TICK_HZ) == 0:
			print("  %d s: %d bugs alive, %d to come, %d units, %d s real" % [sim.tick / Squad.TICK_HZ, sim.bugs.size(), sim._queue.size(), sim.units.size(), (Time.get_ticks_msec() - start) / 1000])
		sim.step()
		sim.events.clear()
	print("%s at round %d, %d units left, hive %d, %d s game, %d s real" % [sim.state, sim.round, sim.units.size(), sim.hive_hp, sim.tick / Squad.TICK_HZ, (Time.get_ticks_msec() - start) / 1000])
	quit()
