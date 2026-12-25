extends SceneTree
## Renders a mission and saves a PNG.
## godot --path . -s tools/mission_shot.gd -- out.png [commander] [seconds] [from=FILE.sav] [zoom=Z] [at=X,Y] [mouse=X,Y]
##   [select=army|core|node|house|hall|gun|lantern|KIND,...] [watch=beacon] [mode=power:0|place:KIND|rally|patrol|...] [order=ROLL,...] [build=KIND:N,...] [spin=0..1]
##   [group=N:SELECT/...] [refuse=WHY] [rich=1] [win=WxH] [level=N] [say=0]
## `order` puts rolls on order, `build` sets up so many of a kind where the scripted player would, `spin` turns the first roll that far, `group` sets control groups, `rich` hands out copper and oil.
## The scripted player plays `seconds` of it first, or on from a state tools/mission_trace.gd saved (`from`).
## `-- out.png brief [pick=COMMANDER]` is the page where one is picked.

const View := preload("res://view/mission_view.gd")
const Bot := preload("res://sim/mission_bot.gd")
const M := preload("res://sim/mission_defs.gd")
const Rich := preload("res://view/rich.gd")

var opts := {}


func _initialize() -> void:
	var args := PackedStringArray()
	for a: String in OS.get_cmdline_user_args():
		if "=" in a:
			opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
		else:
			args.append(a)
	Rich.enable(opts.get("style", "rich") == "rich")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	if opts.has("win"):
		for i in 2:
			await process_frame
		root.size = Vector2i(int(opts.win.get_slice("x", 0)), int(opts.win.get_slice("x", 1)))
		for i in 10:
			await process_frame
	var out := args[0] if args.size() > 0 else "user://mission_shot.png"
	if args.size() > 1 and args[1] == "brief":
		var brief: Node2D = load("res://view/briefing.gd").new()
		brief.picked = opts.get("pick", "")
		root.add_child(brief)
		for i in 30:
			await process_frame
		brief._hover = _xy("mouse", Vector2(-99, -99))
		brief.queue_redraw()
		await _keep(out)
		return
	var v: Node2D = View.new()
	v.commander = args[1] if args.size() > 1 else "marshal"
	v.difficulty = int(opts.get("level", "1"))
	root.add_child(v)
	await process_frame
	v.restart(1)
	v.paused = true
	var m = v.m
	if opts.has("from"):
		m.thaw(FileAccess.get_file_as_bytes(opts.from))
		v._terrain.queue_redraw()
	var bot := Bot.new()
	var end: float = m.clock + (float(args[2]) if args.size() > 2 else 0.0)
	while m.clock < end and not m.over():
		bot.act(m)
		m.step()
		if end - m.clock < 4.0:
			v._take_events()
			v._animate(m.DT)
			v.hud.advance(m.DT)
		else:
			m.events.clear()
	v._dark = 1.0 if m.phase != "day" else 0.0
	if opts.get("say", "1") == "0":
		v.hud._banners.clear()
	if opts.has("zoom"):
		v.set_zoom(float(opts.zoom))
	v.look_at_tile(_xy("at", m.lantern.pos if m.clock > 90.0 else m.core.pos + Vector2(6, 1)))
	if opts.has("rich"):
		m.copper = 3000
		m.oil = 1500
	for one: String in opts.get("build", "").split(",", false):
		var kind := one.get_slice(":", 0)
		var e: Dictionary = M.setup(m.who, kind)
		for i in int(one.get_slice(":", 1)) if ":" in one else 1:
			var had := [m.copper, m.oil]
			m.copper = 9000
			m.oil = 9000
			var from: Vector2 = Bot.HALL_AT[M.setups(m.who, "hall").find(kind)] if e.of == "hall" else Bot.HALL_AT[1] if e.of == "house" else Bot.HALL_AT[0]
			if m.place(kind, bot._spot(m, kind, m.core.pos + from), true) and not e.has("unit"):
				m.turrets[-1].built = 1.0 - 1e-5
				m.turrets[-1].hp = m.turrets[-1].max_hp
			m.copper = had[0]
			m.oil = had[1]
	if opts.has("build"):
		m.step()
		m.events.clear()
	for g: String in opts.get("group", "").split("/", false):
		v.groups[int(g.get_slice(":", 0))] = _picked(v, g.get_slice(":", 1))
	v._choose(_picked(v, opts.get("select", "")))
	for what: String in opts.get("order", "").split(",", false):
		v.hud.orders.press("roll:" + what)
	if opts.has("spin") and not m.core.queue.is_empty():
		var q: Dictionary = m.core.queue[0]
		m.step()
		q.t = q.time * float(opts.spin) - m.DT
		m.step()
		v._take_events()
	match opts.get("watch", ""):
		"beacon": v.watched = v.CRYSTAL - 10
	if opts.has("refuse"):
		v.hud.refuse(opts.refuse)
	if opts.has("mode"):
		v.mode = opts.mode.get_slice(":", 0)
		if v.mode == "power":
			v.picked_power = int(opts.mode.get_slice(":", 1))
		elif v.mode == "place":
			v.picked_kind = opts.mode.get_slice(":", 1)
	v._mouse = _xy("mouse", Vector2(-99, -99))
	for i in 12:
		await process_frame
	v.set_process(false)
	v.queue_redraw()
	v.ui.queue_redraw()
	await _keep(out)
	print("tick ", m.tick, " ", m.phase, " ", m.day, " state ", m.state, " fps ", Engine.get_frames_per_second())


## The ids that these words, with commas between, stand for.
func _picked(v: Node2D, words: String) -> Array:
	var m = v.m
	var out: Array = []
	for word: String in words.split(",", false):
		match word:
			"army":
				v._select_all()
				out.append_array(v.selected)
			"node", "house", "hall", "gun":
				out.append_array(m.turrets.filter(func(t: Dictionary) -> bool: return t.get("of", "") == word).map(func(t: Dictionary) -> int: return t.id))
			"core":
				out.append(m.core.id)
			"lantern":
				out.append(m.lantern.id)
			_:
				out.append_array((m.units + m.turrets).filter(func(x: Dictionary) -> bool: return x.kind == word).map(func(x: Dictionary) -> int: return x.id))
	return out


func _xy(key: String, other: Vector2) -> Vector2:
	if not opts.has(key):
		return other
	return Vector2(float(opts[key].get_slice(",", 0)), float(opts[key].get_slice(",", 1)))


func _keep(out: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()
