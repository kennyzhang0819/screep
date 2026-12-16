extends SceneTree
## Renders the game and saves a PNG.
## godot --path . -s tools/shot.gd -- out.png [bot_seconds] [select_x,select_y]
## bot_seconds > 0 lets the scripted bot play that long first.

const Sim := preload("res://sim/sim.gd")
const Bot := preload("res://sim/bot.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://shot.png"
	var seconds := float(args[1]) if args.size() > 1 else 0.0
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var bot := Bot.new(Bot.lights_out_plan())
	var sim: Sim = game.sim
	while sim.tick < seconds * Sim.TICK_HZ and not sim.state in ["won", "lost"]:
		bot.act(sim)
		sim.step()
		if sim.tick % 6 != 0:
			sim.events.clear()
	if args.size() > 2 and args[2] == "editor":
		game.open_editor()
	elif args.size() > 2:
		var xy := args[2].split(",")
		var c := Vector2i(int(xy[0]), int(xy[1]))
		if not sim.tower_at(c).is_empty():
			game.selected_tower = sim.tower_at(c).id
		else:
			game.selected_cell = c
	game._update_aim(1.0)
	game.paused = true
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("saved ", out, " tick ", sim.tick, " wave ", sim.wave, " state ", sim.state)
	quit()
