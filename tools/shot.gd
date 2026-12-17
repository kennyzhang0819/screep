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
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.restart(1)
	var sim: Sim = game.sim
	game.paused = true
	var bot := Bot.new(Bot.switchback_spots())
	while sim.tick < seconds * Sim.TICK_HZ and not sim.over():
		bot.act(sim)
		sim.step()
		game._take_events()
		game._animate(Sim.DT)
	if args.size() > 2 and args[2] != "-":
		var xy := args[2].split(",")
		game.selected_tower = sim.tower_at(Vector2i(int(xy[0]), int(xy[1]))).get("id", -1)
	game.set_process(false)
	game.queue_redraw()
	game.hud.queue_redraw()
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("saved ", out, " tick ", sim.tick, " wave ", sim.wave, " state ", sim.state)
	quit()
