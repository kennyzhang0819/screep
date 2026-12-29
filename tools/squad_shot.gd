extends SceneTree
## Renders squad defense and saves a PNG.
## godot --path . -s tools/squad_shot.gd -- out.png [title|draft|unlock|layout,layout,...] [bot_seconds] [kind] [siege]
## `title` shows the title page; `map` plays on a run's own map; `draft` shows the first artifact choice; `unlock` the end screen of a lost run with unlock
## picks. Otherwise the run is built from the listed layouts (default "hall"), as if it had reached
## the round with that many rooms, and the bot plays `bot_seconds` of it. With `kind` (or a comma
## list of kinds), two of that kind join the front room and are selected (the paths panel shows for
## one kind); `siege` sieges them. `art=DIR` reads pixel art from DIR instead of art/pixel; `style=old` draws the old art; `zoom=Z` picks the nearest
## pixel-perfect zoom and centres the last room; `shop=1` opens the shop;
## `menu=1` opens the Escape menu; `settings=TAB` the settings page (also over `title`); `mouse=X,Y` rests the pointer there (HUD units, 1280 by 720), so
## buttons light up and tooltips show; `win=WxH` sets the window's size.

const View := preload("res://view/squad_view.gd")
const Squad := preload("res://sim/squad.gd")
const Chain := preload("res://tests/chain.gd")
const Bot := preload("res://sim/squad_bot.gd")
const D := preload("res://sim/squad_defs.gd")
const Sprites := preload("res://view/sprites.gd")
const Rich := preload("res://view/rich.gd")
const Title := preload("res://view/title.gd")

var opts := {}


func _initialize() -> void:
	var args := PackedStringArray()
	for a: String in OS.get_cmdline_user_args():
		if "=" in a:
			opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
		else:
			args.append(a)
	if opts.has("art"):
		Sprites.pixel_dir = opts.art.trim_suffix("/") + "/"
	Rich.enable(opts.get("style", "rich") == "rich")
	for k: String in opts: # and any setting, as font=kanit
		if View.Settings.ALL.has(k):
			View.Settings._values[k] = type_convert(opts[k], typeof(View.Settings.ALL[k].default))
	var out := args[0] if args.size() > 0 else "user://squad_shot.png"
	var what := args[1] if args.size() > 1 else "hall"
	var seconds := float(args[2]) if args.size() > 2 else 0.0
	var kind := args[3] if args.size() > 3 else ""
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	if opts.has("win"):
		# The window opens at the project's size, so it is changed once it is up.
		for i in 2:
			await process_frame
		root.size = Vector2i(int(opts.win.get_slice("x", 0)), int(opts.win.get_slice("x", 1)))
		for i in 10:
			await process_frame
	if what == "title":
		var title: Node2D = Title.new()
		root.add_child(title)
		title._hover = _mouse()
		_open_settings(title)
		for i in 30:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out)
		quit()
		return
	var v: Node2D = View.new()
	if what == "unlock":
		v.unlocked = D.STARTER.duplicate()
	root.add_child(v)
	await process_frame
	v.restart(1)
	v.paused = true
	var sim: Squad = v.sim
	if what == "draft":
		sim._end_round()
		v._take_events()
		await _save(v, out)
		return
	if what == "unlock":
		sim.round = 4
		sim.state = "lost"
		v._take_events()
		v._process(0.0)
		await _save(v, out)
		return
	var ids := what.split(",")
	if what != "map":
		Chain.lay(sim, ids)
	v._terrain.queue_redraw()
	sim.state = "build"
	sim.round = ids.size()
	sim.chips = sim._stipend() + int(sim.perk("chips"))
	var bot := Bot.new(true)
	var end := sim.tick + seconds * Squad.TICK_HZ
	while sim.tick < end and not sim.over():
		bot.act(sim)
		sim.step()
		v._take_events()
		v._animate(Squad.DT)
	var c: Vector2 = sim.rooms[-1].centre
	if kind != "":
		var picked: Array = []
		var kinds := kind.split(",")
		for i in maxi(2, kinds.size()):
			var u := sim._add_unit(kinds[i % kinds.size()], sim.room_point(sim.rooms.size() - 1, c + Vector2(-2.5 - (i / 2) * 1.5, -1.5 + (i % 2) * 3.0)), 1, sim.rooms.size() - 1)
			picked.append(u.id)
			if "siege" in args:
				sim.set_mode(u.id, true)
		v._take_events()
		v.selected = picked
		if "siege" in args:
			for i in 5 * Squad.TICK_HZ:
				sim.step()
				v._take_events()
				v._animate(Squad.DT)
	if opts.has("zoom"):
		v.set_zoom(float(opts.zoom))
		v.look_at_tile(c)
	elif what == "map":
		v.see_all()
	elif ids.size() > 1:
		# The whole chain in view.
		v.set_zoom(minf(1.0, 1180.0 / ((sim.rooms[-1].hi.x - sim.rooms[0].lo.x) * v.TILE)))
		v.look_at_tile((sim.rooms[-1].hi + sim.rooms[0].lo) / 2.0 + Vector2(0, 1.5))
	else:
		v.look_at_tile(c)
	v.focus = sim.rooms.size() - 1
	v._pan_seen = v.pan
	if opts.has("shop"):
		v._shop_open = true
	await _save(v, out)


## Where the pointer rests, off the window unless `mouse=` says.
func _mouse() -> Vector2:
	var xy: PackedStringArray = opts.get("mouse", "-99,-99").split(",")
	return Vector2(float(xy[0]), float(xy[1]))


func _open_settings(v: Node2D) -> void:
	v.settings.open = opts.has("settings")
	v.settings.tab = String(opts.get("settings", "Video")).capitalize()


func _save(v: Node2D, out: String) -> void:
	v.menu = opts.has("menu") or opts.has("settings")
	_open_settings(v)
	v._mouse = _mouse()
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
	print("saved ", out, " tick ", v.sim.tick, " round ", v.sim.round, " state ", v.sim.state)
	quit()
