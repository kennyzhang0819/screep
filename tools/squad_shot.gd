extends SceneTree
## Renders squad defense and saves a PNG.
## godot --path . -s tools/squad_shot.gd -- out.png [map|list] [bot_seconds] [kind] [siege]
## The bot plays `bot_seconds` first. With `kind` (or a comma list of kinds), two of that kind join
## the first room and are selected (the paths panel shows for one kind); `siege` sieges them.

const View := preload("res://view/squad_view.gd")
const Squad := preload("res://sim/squad.gd")
const Bot := preload("res://sim/squad_bot.gd")
const Select := preload("res://view/select.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://squad_shot.png"
	var map := args[1] if args.size() > 1 else "hive"
	var seconds := float(args[2]) if args.size() > 2 else 0.0
	var kind := args[3] if args.size() > 3 else ""
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	if map == "list":
		# The squad map list, with each map's packs on its card.
		var list: Node2D = Select.new()
		list.mode = "squad"
		root.add_child(list)
		for i in 30:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out)
		print("saved ", out)
		quit()
		return
	var v: Node2D = View.new()
	v.map_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/squad/%s.json" % map))
	root.add_child(v)
	await process_frame
	v.restart(1)
	v.paused = true
	var sim: Squad = v.sim
	var bot := Bot.new(true)
	while sim.tick < seconds * Squad.TICK_HZ and not sim.over():
		bot.act(sim)
		sim.step()
		v._take_events()
		v._animate(Squad.DT)
	var c: Vector2 = sim.rooms[0].centre
	if kind != "":
		var ids: Array = []
		var kinds := kind.split(",")
		for i in maxi(2, kinds.size()):
			var u := sim._add_unit(kinds[i % kinds.size()], c + Vector2(2.5 + (i / 2) * 1.5, -1.5 + (i % 2) * 3.0), 1, 0)
			ids.append(u.id)
			if "siege" in args:
				sim.set_mode(u.id, true)
		v._take_events()
		v.selected = ids
		if "siege" in args:
			for i in 5 * Squad.TICK_HZ:
				sim.step()
				v._take_events()
				v._animate(Squad.DT)
	v.look_at_tile(c + Vector2(1.5, 0))
	for i in 30:
		v._animate(Squad.DT)
		await process_frame
	v.set_process(false)
	v.queue_redraw()
	v.ui.queue_redraw()
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("saved ", out, " tick ", sim.tick, " round ", sim.round, " state ", sim.state)
	quit()
