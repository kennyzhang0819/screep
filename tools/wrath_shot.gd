extends SceneTree
## Films what a boss does from far off: a PNG for every step from the moment he begins until all of it is over.
## godot --path . --fixed-fps 60 -s tools/wrath_shot.gd -- OUT_DIR fissure|spiral|lobs|swathe [commander] [nth=1: the how manieth] [army=0] [fps=15] [win=WxH] [zoom=Z] [seed=7] [secs=S]
## Then: ffmpeg -framerate 15 -i OUT_DIR/%03d.png out.mp4

const View := preload("res://view/rounds_view.gd")
const Bot := preload("res://sim/rounds_bot.gd")
const Rich := preload("res://view/rich.gd")
const Towns := preload("res://view/towns.gd")
const Motion := preload("res://view/motion.gd")
const ROUND := {"fissure": 5, "spiral": 10, "lobs": 15, "swathe": 15}


func _initialize() -> void:
	var args: Array = []
	var opts := {}
	for a: String in OS.get_cmdline_user_args():
		if "=" in a:
			opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
		else:
			args.append(a)
	DirAccess.make_dir_recursive_absolute(args[0])
	Rich.enable(true)
	Towns.path = "user://wrath_shot_towns.json"
	root.mode = Window.MODE_WINDOWED
	var win: PackedStringArray = opts.get("win", "1280x720").split("x")
	root.size = Vector2i(int(win[0]), int(win[1]))
	await process_frame
	var v := View.new()
	v.picked = args[2] if args.size() > 2 else "architect"
	v.run_seed = int(opts.get("seed", "7"))
	v.mode_of_run = "zombies"
	root.add_child(v)
	await process_frame
	var bot := Bot.new(v.run_seed)
	for i in int(ROUND[args[1]]) - 1:
		bot.build(v.run)
		v.run.settle(1, {})
	v.run.picks[v.run.stage() - 1] = int(opts.get("army", "0"))
	bot.build(v.run)
	v.restart()
	v._go()
	v.opening = 9.0
	v._glide()
	v.set_process(false)
	var nth := int(opts.get("nth", "1"))
	var known := {}
	var t := 0.0
	while not v.duel.over():
		v._advance()
		v._animate(1.0 / 30.0)
		t += 1.0 / 30.0
		for z: Dictionary in v.duel.sides[1].zones:
			var key := "%s %s" % [z.owner, roundi((t - z.time + z.t) * 10.0)] if z.has("owner") else ""
			if z.kind == args[1] and not known.keys().any(func(k: String) -> bool: return k.get_slice(" ", 0) == key.get_slice(" ", 0) and absi(int(k.get_slice(" ", 1)) - int(key.get_slice(" ", 1))) < 10):
				known[key] = z
				nth -= 1
		if nth <= 0:
			break
	if nth > 0:
		print("it never came")
		quit(1)
		return
	var secs: float = float(opts.get("secs", str(known.values()[-1].time + 0.7)))
	print("%s begins at %.1f s, %d spots" % [args[1], t, known.values()[-1].get("spots", []).size()])
	var fps := int(opts.get("fps", "15"))
	if opts.has("zoom"):
		v.zoom = float(opts.zoom)
		v.look_at_tile(known.values()[-1].from)
	for i in int(secs * fps):
		for k in 30 / fps:
			v._advance()
			v._animate(1.0 / 30.0)
		Motion.advance(1.0 / fps)
		root.propagate_call("queue_redraw")
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%03d.png" % [args[0], i])
	quit()
