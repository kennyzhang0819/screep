extends SceneTree
## Prints the bot's run wave by wave: godot --headless --path . -s tools/trace.gd -- [seed]

const Sim := preload("res://sim/sim.gd")
const Bot := preload("res://sim/bot.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var sim := Sim.new()
	sim.load_file("res://data/rooms/switchback.json", int(args[0]) if args.size() > 0 else 1)
	var bot := Bot.new(Bot.switchback_spots())
	var w := -1
	var leaks := 0
	while not sim.over() and sim.tick < 60 * 60 * 30:
		bot.act(sim)
		sim.step()
		for e in sim.events:
			if e.type == "leak":
				leaks += e.amount
		sim.events.clear()
		if sim.wave != w:
			var ts := ", ".join(sim.towers.map(func(t): return "%s%d" % [t.kind.left(4), t.level + 1]))
			print("w%2d t=%4.0fs money %4d lives %2d leaked %d props %d | %s" % [sim.wave, sim.tick / 60.0, sim.money, sim.lives, leaks, sim.props.size(), ts])
			w = sim.wave
	print(sim.state, " wave ", sim.wave, " lives ", sim.lives)
	quit()
