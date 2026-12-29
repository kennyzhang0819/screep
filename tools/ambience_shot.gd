extends SceneTree
## Films an arena of rounds as it lives by itself, for judging how much moves (docs/missions/maps.md).
## godot --path . --rendering-driver opengl3 -s tools/ambience_shot.gd -- OUT_DIR ARENA [build|fight] [win=WxH] [secs=6] [fps=10] [from=SECONDS the arena has lived] [t=SECONDS into the fight] [zoom=Z|out] [at=X,Y: the tile in the middle] [bare=1: without HUD] [magenta=1: what no fog hides behind the picture] [SETTING=VALUE]
## Then: ffmpeg -framerate 10 -i OUT_DIR/%04d.png out.mp4

const View := preload("res://view/rounds_view.gd")
const Bot := preload("res://sim/rounds_bot.gd")
const Rich := preload("res://view/rich.gd")
const Towns := preload("res://view/towns.gd")


func _initialize() -> void:
	var args: Array = []
	var opts := {}
	for a: String in OS.get_cmdline_user_args():
		if "=" in a:
			opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
		else:
			args.append(a)
	for k: String in opts:
		if View.Settings.ALL.has(k):
			View.Settings._values[k] = type_convert(opts[k], typeof(View.Settings.ALL[k].default))
	Rich.enable(true)
	Towns.path = "user://ambience_shot_towns.json"
	DirAccess.make_dir_recursive_absolute(args[0])
	root.mode = Window.MODE_WINDOWED
	await process_frame
	root.size = _pair(opts.get("win", "1280x720"), "x")
	for i in 10:
		await process_frame
	if opts.has("magenta"):
		RenderingServer.set_default_clear_color(Color.MAGENTA)
	var v := View.new()
	v.run_seed = 7
	root.add_child(v)
	await process_frame
	v.set_process(false)
	var bot := Bot.new(7)
	for i in 4 + View.Arena.ALL.find(args[1]):
		bot.build(v.run)
		v.run.settle(1 if i % 3 != 1 else -1, {})
	while View.Arena.of_round(v.run.round) != args[1]:
		v.run.settle(1, {})
	bot.build(v.run)
	v.restart()
	var fight: bool = args.size() > 2 and args[2] == "fight"
	if fight:
		v._go()
		v.opening = 9.0
		v._glide()
		for i in int(float(opts.get("t", "8")) * 30):
			_tick(v)
	if opts.has("zoom"):
		v.zoom = v._zoom_out() if opts.zoom == "out" else float(opts.zoom)
		v.look_at_tile(Vector2(v.m.size) / 2.0)
	if opts.has("at"):
		v.look_at_tile(Vector2(_pair(opts.at, ",")))
	v.ui.visible = not opts.has("bare")
	v._from = []
	var fps := int(opts.get("fps", "10"))
	v.ambience.time = float(opts.get("from", "20"))
	for i in int(float(opts.get("secs", "6")) * fps):
		if fight and i > 0:
			for k in 30 / fps:
				_tick(v)
		v.ambience.advance(1.0 / fps, (v.screen.get_center() - v.pan) / v.zoom, v._shake)
		v._shake *= exp(-14.0 / fps)
		v.queue_redraw()
		v.ui.queue_redraw()
		root.canvas_transform = Transform2D.IDENTITY
		await RenderingServer.frame_post_draw
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%04d.png" % [args[0], i])
	quit()


func _tick(v: View) -> void:
	v.phase = "fight"
	v._advance()
	v._animate(1.0 / 30.0)


func _pair(s: String, by: String) -> Vector2i:
	return Vector2i(int(s.get_slice(by, 0)), int(s.get_slice(by, 1)))
