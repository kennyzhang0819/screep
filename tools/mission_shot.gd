extends SceneTree
## Renders a match and saves a PNG.
## godot --path . -s tools/mission_shot.gd -- out.png [commander] [against] [seconds] [zoom=Z] [at=X,Y] [mouse=X,Y]
##   [select=core|node|house|KIND,...] [watch=KIND] [mode=place:KIND] [group=N:SELECT/...] [refuse=WHY] [rich=1] [win=WxH] [say=0] [seed=N] [end=won|lost] [left=PLAN] [right=PLAN]
## Two scripted commanders play `seconds` of it first. It looks at the front unless `at` says where. `rich` hands out
## copper, `watch` looks at the first of a kind of theirs.
## `-- out.png brief [pick=COMMANDER]` is the page where one is picked.

const View := preload("res://view/mission_view.gd")
const Rival := preload("res://sim/mission_rival.gd")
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
	v.against = args[2] if args.size() > 2 else "shepherd"
	v.plan = opts.get("right", "steady")
	root.add_child(v)
	await process_frame
	v.restart(int(opts.get("seed", "1")))
	v.paused = true
	var m = v.m
	var us := Rival.new(0, opts.get("left", "steady"))
	var end := float(args[3]) if args.size() > 3 else 0.0
	while m.clock < end and not m.over():
		us.act(v.duel)
		if end - m.clock < 4.0:
			v._advance()
			v._animate(m.DT)
			v.hud.advance(m.DT)
		else:
			v.mind.act(v.duel)
			v.duel.step()
			for s in v.duel.sides:
				s.events.clear()
	if opts.has("end"):
		m.state = opts.end
		m.rival.state = "lost" if opts.end == "won" else "won"
		v._ending = v.ENDS
	if opts.get("say", "1") == "0":
		v.hud._banners.clear()
	if opts.has("zoom"):
		v.set_zoom(float(opts.zoom))
	v.look_at_tile(_xy("at", v.front() if m.clock > 0.0 else m.core.pos + Vector2(7, 0)))
	if opts.has("rich"):
		m.copper = 3000
	for g: String in opts.get("group", "").split("/", false):
		v.groups[int(g.get_slice(":", 0))] = _picked(v, g.get_slice(":", 1))
	v._choose(_picked(v, opts.get("select", "")))
	for b: Dictionary in m.bugs:
		if b.kind == opts.get("watch", ""):
			v.watched = b.id
	if opts.has("refuse"):
		v.hud.refuse(opts.refuse)
	if opts.has("mode"):
		v.mode = opts.mode.get_slice(":", 0)
		if v.mode == "place":
			v.picked_kind = opts.mode.get_slice(":", 1)
	v._mouse = _xy("mouse", Vector2(-99, -99))
	for i in 12:
		await process_frame
	v.set_process(false)
	v.queue_redraw()
	v.ui.queue_redraw()
	await _keep(out)
	print("tick ", m.tick, " state ", m.state, " fps ", Engine.get_frames_per_second())


## The ids that these words, with commas between, stand for.
func _picked(v: Node2D, words: String) -> Array:
	var m = v.m
	var out: Array = []
	for word: String in words.split(",", false):
		match word:
			"army":
				v._select_all()
				out.append_array(v.selected)
			"node", "house":
				out.append_array(m.turrets.filter(func(t: Dictionary) -> bool: return t.get("of", "") == word).map(func(t: Dictionary) -> int: return t.id))
			"core":
				out.append(m.core.id)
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
