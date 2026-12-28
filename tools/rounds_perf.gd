extends SceneTree
## How long the fight of two late towns takes: a tick of it, phase by phase, and with `view` a frame of it on screen, by how many are alive.
## godot --headless --path . -s tools/rounds_perf.gd -- [round=10] [left=N] [right=N] [towns=FILE] [t=SECONDS] [plain: without the phases]
## godot --path . -s tools/rounds_perf.gd -- view [scripts: without the renderer] [rust: the library of rust/ runs the fight] [win=WxH] [shot=out.png] [...]
## `left` and `right` count the shipped towns of that round, the biggest armies first; without `left` it is BOARD.

const Clash := preload("res://sim/clash.gd")
const R := preload("res://sim/rounds_defs.gd")
const D := preload("res://sim/squad_defs.gd")
const View := preload("res://view/rounds_view.gd")
const Rich := preload("res://view/rich.gd")
const Towns := preload("res://view/towns.gd")

## A full board of round 10, many of them flyers: [kind, level, parts] by plot.
const BOARD := {0: ["blightwing", 1, 1], 1: ["hacker", 1, 2], 2: ["toad", 1, 2], 3: ["howitzer", 1, 1], 4: ["canopy_ark", 1, 1], 5: ["chopper", 1, 2], 6: ["nurse", 1, 2], 7: ["bat", 2, 1],
	8: ["kite_bloom", 1, 2], 9: ["watchpod", 1, 2], 10: ["nurse", 1, 2], 11: ["hacker", 1, 2], 12: ["guard", 3, 1], 13: ["rhino", 1, 1], 14: ["conscript", 1, 2], 15: ["glaive_fern", 2, 2]}
const BANDS := [160, 120, 80, 40, 0] # units alive, of both sides

var opts := {}


class Timed extends View:
	var spent := {"bodies": 0, "bars": 0, "board": 0, "hud": 0}
	var by_rust := false

	func _new_sim(game_seed: int) -> Squad:
		var made := super(game_seed)
		if phase != "fight" or not by_rust:
			return made
		var clash: Clash = load("res://tools/rust/clash_rust.gd").new()
		clash.open(run.town(), foe, game_seed)
		if clash.why != "":
			push_error(clash.why)
			return made
		duel = clash
		m = duel.sides[0]
		_other.sim = duel.sides[1]
		_other.m = _other.sim
		return m

	func _draw() -> void:
		var t := Time.get_ticks_usec()
		super()
		spent.board += Time.get_ticks_usec() - t

	func _draw_bodies(doomed: Array, base: Transform2D) -> void:
		var t := Time.get_ticks_usec()
		super(doomed, base)
		spent.bodies += Time.get_ticks_usec() - t

	func _draw_bars(air: bool) -> void:
		var t := Time.get_ticks_usec()
		super(air)
		spent.bars += Time.get_ticks_usec() - t

	func _draw_ui() -> void:
		var t := Time.get_ticks_usec()
		super()
		spent.hud += Time.get_ticks_usec() - t


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var left := _town("left")
	var right := _town("right")
	if opts.has("view"):
		await _frames(left, right)
	else:
		_ticks(left, right)
	quit()


func _town(side: String) -> Dictionary:
	if side == "left" and not opts.has("left"):
		var houses: Array = []
		for i: int in BOARD:
			houses.append({"plot": i, "kind": BOARD[i][0], "makes": BOARD[i][0], "level": BOARD[i][1], "parts": BOARD[i][2]})
		return {"who": "marshal", "houses": houses, "hero": false}
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/rounds/towns.json" if not opts.has("towns") else opts.towns))
	all = all.filter(func(t: Dictionary) -> bool: return int(t.round) == int(opts.get("round", "10")))
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return [_army(a), a.id] > [_army(b), b.id])
	return all[int(opts.get(side, "0"))]


func _army(t: Dictionary) -> int:
	return t.houses.reduce(func(n: int, h: Dictionary) -> int: return n + R.units(h.kind, int(h.level)) * int(h.get("parts", 1)), 0)


func _alive(c: Clash) -> int:
	return c.sides[0].units.size() + c.sides[1].units.size()


func _band(n: int) -> int:
	return BANDS.filter(func(b: int) -> bool: return n >= b)[0]


func _ticks(left: Dictionary, right: Dictionary) -> void:
	var c := Clash.new()
	c.open(left, right, 7)
	print("%d units against %d" % [c.sides[0].units.size(), c.sides[1].units.size()])
	var bands := {}
	var phases := {}
	var worst: Array = []
	for i in int(float(opts.get("t", "60")) * D.TICK_HZ):
		if c.over():
			break
		var b := _band(_alive(c))
		var spent := _step(c, phases)
		worst.append(spent)
		bands.get_or_add(b, []).append(spent)
		for s: RefCounted in c.sides:
			s.events.clear()
	_tell(bands, "tick")
	var first := worst.slice(0, 10 * D.TICK_HZ)
	print("first ten seconds: %.2f ms a tick" % (first.reduce(func(a: int, x: int) -> int: return a + x, 0) / 1000.0 / first.size()))
	var names := phases.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return phases[a] > phases[b])
	for p: String in names:
		print("  %-16s %6.2f ms a tick of the first ten seconds" % [p, phases[p] / 1000.0 / first.size()])
	print("tick %d, print %d" % [c.tick, c.print_of()])


## Duel.step, with a clock on its parts.
func _step(c: Clash, phases: Dictionary) -> int:
	var began := Time.get_ticks_usec()
	if c.tick >= 10 * D.TICK_HZ or opts.has("plain"):
		c.step()
		return Time.get_ticks_usec() - began
	c.tick += 1
	var turn: Array = c.sides if c.tick % 2 == 0 else [c.sides[1], c.sides[0]]
	for list: Array in [["open_tick"], ["_watch"], ["_fill_buckets", "_wear_off", "auto", "_passives", "knacks", "_move_units", "pass_on"], ["_watch"], ["_collide", "_keep_in_rooms", "_solid"], ["_watch"], ["shoot"], ["_reap"], ["forget"]]:
		for s: RefCounted in turn if list != ["_watch"] else [c]:
			for f: String in list:
				var t := Time.get_ticks_usec()
				match f:
					"auto": s.Auto.act(s)
					"knacks": s.Knacks.tick(s)
					_: s.call(f)
				phases[f] = phases.get(f, 0) + Time.get_ticks_usec() - t
	c._hold()
	c._judge()
	return Time.get_ticks_usec() - began


func _tell(bands: Dictionary, of: String) -> void:
	for b: int in BANDS:
		if bands.has(b):
			var list: Array = bands[b]
			list.sort()
			print("  %3d or more alive: %6.2f ms a %s, median %.2f, 95th %.2f, worst %.2f (%d)" % [b, list.reduce(func(a: int, x: int) -> int: return a + x, 0) / 1000.0 / list.size(), of, list[list.size() / 2] / 1000.0, list[list.size() * 95 / 100] / 1000.0, list[-1] / 1000.0, list.size()])


## Thirty frames a second of the fight, each with one tick, as fast as they can be drawn.
func _frames(left: Dictionary, right: Dictionary) -> void:
	Rich.enable(true)
	Towns.path = "user://rounds_perf_towns.json"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.mode = Window.MODE_WINDOWED
	await process_frame
	root.size = Vector2i(int(opts.get("win", "1920x1080").get_slice("x", 0)), int(opts.get("win", "1920x1080").get_slice("x", 1)))
	for i in 10:
		await process_frame
	var v := Timed.new()
	v.by_rust = opts.has("rust")
	root.add_child(v)
	v.set_process(false) # or its clocks would start with the time this took
	await process_frame
	for h: Dictionary in left.houses:
		v.run.houses[int(h.plot)] = {"kind": h.kind, "makes": h.makes, "level": int(h.level), "parts": int(h.get("parts", 1))}
	v.foe = right
	v.phase = "fight" if not opts.has("build") else "build"
	seed(1) # of sparks and shake
	v.restart(7)
	v.queue_redraw()
	for i in 5:
		await process_frame
	print("%d units against %d" % [v.duel.sides[0].units.size(), v.duel.sides[1].units.size()])
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var sums := {}
	if opts.has("scripts"): # what the scripts take alone, without the renderer
		RenderingServer.render_loop_enabled = false
	for i in int(float(opts.get("t", "10")) * D.TICK_HZ):
		if v.duel.over():
			break
		var b := _band(_alive(v.duel))
		var a := Time.get_ticks_usec()
		var had: Dictionary = v.spent.duplicate()
		v._was.clear()
		for s: RefCounted in v.duel.sides:
			for u: Dictionary in s.units:
				v._was[u.id] = u.pos
		v._on_both(func() -> void: v.kits.mark())
		var t0 := Time.get_ticks_usec()
		v.duel.step()
		var t1 := Time.get_ticks_usec()
		v._take_events()
		var t2 := Time.get_ticks_usec()
		v._animate(1.0 / D.TICK_HZ)
		var t3 := Time.get_ticks_usec()
		v.queue_redraw()
		v.ui.queue_redraw()
		await process_frame
		var end := Time.get_ticks_usec()
		var row: Dictionary = sums.get_or_add(b, {"n": 0, "tick": 0, "events": 0, "animate": 0, "board": 0, "bodies": 0, "bars": 0, "hud": 0, "rest": 0, "calls": 0, "items": 0})
		row.n += 1
		row.tick += t1 - t0
		row.events += t2 - t1 + t0 - a
		row.animate += t3 - t2
		for k: String in had:
			row[k] += v.spent[k] - had[k]
		row.rest += end - t3 - (v.spent.board - had.board) - (v.spent.hud - had.hud)
		row.calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		row.items += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	for b: int in BANDS:
		if sums.has(b):
			var r: Dictionary = sums[b]
			print("  %3d or more alive: tick %.2f  events %.2f  animate %.2f  board %.2f (bodies %.2f, bars %.2f)  hud %.2f  renderer %.2f ms, %d draw calls, %d primitives (%d)" % [b, r.tick / 1000.0 / r.n, r.events / 1000.0 / r.n, r.animate / 1000.0 / r.n, r.board / 1000.0 / r.n, r.bodies / 1000.0 / r.n, r.bars / 1000.0 / r.n, r.hud / 1000.0 / r.n, r.rest / 1000.0 / r.n, r.calls / r.n, r.items / r.n, r.n])
	if opts.has("shot"):
		RenderingServer.render_loop_enabled = true
		v.queue_redraw()
		v.ui.queue_redraw()
		for i in 2:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(opts.shot)
	print("tick %d, print %d" % [v.duel.tick, v.duel.print_of()])
