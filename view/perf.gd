extends "res://view/rounds_view.gd"
## Measures the game where it runs, a phone too: the fight of the two biggest shipped towns of a round, for ten seconds, or the shop. It says
## what a frame took, in milliseconds, on the screen and in the log. `-- perf=12`, or `?perf=12` in a browser; `perf=shop`; `round=4` for another arena; with
## `army=N` the two towns whose armies come nearest to N, with `at=5` from the fifth second of the fight on.

const LONG := 10.0 # seconds
const PARTS := ["tick", "loop", "board", "hud", "render", "frame"]
const COUNTS := {"draw calls": RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME, "rects": RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME, "triangles": RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME}

var _spent := {} # part -> microseconds of this frame
var _rows: Array = [] # a frame each: what its parts took
var _since_draw := 0
var _last := 0
var _said: Array = []
var _armies := ""
var _worked := 0.0 # what Web.work() was when the measuring began


static func asked() -> Dictionary:
	var out := {}
	for a: String in OS.get_cmdline_user_args():
		if "=" in a:
			out[a.get_slice("=", 0)] = a.get_slice("=", 1)
	return out


func _ready() -> void:
	var opts := asked()
	run_seed = 7
	for k: String in opts:
		if Settings.ALL.has(k): # living_maps=0
			Settings._values[k] = type_convert(opts[k], typeof(Settings.ALL[k].default))
	var shop: bool = opts.perf == "shop"
	var two := [] if shop else _towns(int(opts.perf), int(opts.get("army", "999")))
	if not shop:
		picked = two[0].who
		pack = two[0].get("pack", "")
	super()
	var bot := Bot.new(7)
	for i in 8 if shop else 0:
		bot.build(run)
		run.settle(1, {})
	if not shop:
		run.houses.clear()
		for h: Dictionary in two[0].houses:
			run.houses[int(h.plot)] = {"kind": h.kind, "makes": h.makes, "level": int(h.level), "parts": int(h.get("parts", 1)), "paid": 3, "grown": 0}
		foe = two[1]
		phase = "fight"
	run.round = int(opts.get("round", run.round if shop else opts.perf)) # and with it the arena
	restart(7)
	for i in int(float(opts.get("at", "0")) * D.TICK_HZ):
		opening = OPENED
		_advance()
		_animate(1.0 / D.TICK_HZ)
	_armies = "shop, %d units" % m.units.size() if shop else "%d against %d, by the %s" % [duel.sides[0].units.size(), duel.sides[1].units.size(), "library" if Native.why_so(duel) == "" else "scripts: " + Native.why_so(duel)]
	RenderingServer.frame_pre_draw.connect(func() -> void: _since_draw = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(_drawn)


static func _towns(of_round: int, army: int) -> Array:
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string(Towns.SHIPPED))
	all = all.filter(func(t: Dictionary) -> bool: return int(t.round) == of_round)
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return [absi(_army(a) - army), a.id] < [absi(_army(b) - army), b.id])
	return all.slice(0, 2)


static func _army(t: Dictionary) -> int:
	return t.houses.reduce(func(n: int, h: Dictionary) -> int: return n + R.units(h.kind, int(h.level), int(h.get("parts", 1))), 0)


## Plays `many` fights of shipped towns to their end and writes a word for each, the same wherever a fight goes the same: `prints=12`, and
## `fight=scripts` has the scripts play them. `from=5` leaves out the first five, `ticks=300` ends them there. With `break=100`
## the library breaks in that tick, and the scripts have to go on.
static func prints(many: int) -> void:
	var opts := asked()
	for i in range(int(opts.get("from", "0")), int(opts.get("from", "0")) + many):
		var two := _towns(3 + i % 12, 999 - 60 * (i / 12))
		var c := Native.clash(two[0], two[1], 7 + i)
		var words: Array = []
		while not c.over() and c.tick < int(opts.get("ticks", "3000")):
			if c.tick == int(opts.get("break", "-1")) and c.get("core") != null:
				c.get("core").spoil()
			c.step()
			for s: RefCounted in c.sides:
				s.events.clear()
			if c.tick in [30, 300, 900]:
				words.append(c.print_of())
		print("print %d: tick %d, %s, %d, result %d, by the %s" % [i, c.tick, words, c.print_of(), c.result, "library" if Native.why_so(c) == "" else "scripts"])
	print("perf done")


func _add(part: String, since: int) -> void:
	_spent[part] = _spent.get(part, 0) + Time.get_ticks_usec() - since


func _advance() -> void:
	var t := Time.get_ticks_usec()
	super()
	_add("tick", t)


func _process(delta: float) -> void:
	_spent = {}
	var t := Time.get_ticks_usec()
	super(delta)
	_add("loop", t)
	_spent["loop"] -= _spent.get("tick", 0)


func _draw() -> void:
	var t := Time.get_ticks_usec()
	super()
	_add("board", t)


func _draw_ui() -> void:
	var t := Time.get_ticks_usec()
	super()
	_add("hud", t)
	if not _said.is_empty():
		Ui.panel(ui, Rect2(screen.position + Vector2(screen.size.x / 2.0 - 280, 92), Vector2(560, 16 + _said.size() * 20)))
	for i in _said.size():
		Ui.text(ui, screen.position + Vector2(screen.size.x / 2.0 - 260, 110 + i * 20), _said[i], Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)


func _drawn() -> void:
	var now := Time.get_ticks_usec()
	if phase == "fight" and opening < OPENED or not _said.is_empty():
		_last = now
		return
	if _last > 0:
		_spent["render"] = now - _since_draw
		_spent["frame"] = now - _last
		_spent["alive"] = 0 if phase == "build" else duel.sides[0].units.size() + duel.sides[1].units.size()
		for c: String in COUNTS:
			_spent[c] = RenderingServer.get_rendering_info(COUNTS[c])
		_rows.append(_spent.duplicate())
	else:
		_worked = Web.work()
	_last = now
	if _rows.reduce(func(n: int, r: Dictionary) -> int: return n + r["frame"], 0) > LONG * 1e6 or duel.over():
		_tell()


func _mean(of: String) -> float:
	return _rows.reduce(func(n: float, r: Dictionary) -> float: return n + r.get(of, 0), 0.0) / _rows.size()


## What of a frame is in none of the parts: work of the engine, and after it the browser, the graphics chip and waiting for the screen.
func _unknown() -> String:
	var known := 0.0
	for p: String in PARTS.slice(0, -1):
		known += _mean(p) / 1000.0
	var frame := _mean("frame") / 1000.0
	if not Web.on():
		return "rest of the frame: %.1f ms" % (frame - known)
	var work := (Web.work() - _worked) / _rows.size()
	return "engine: %.1f ms besides, then %.1f ms outside the game" % [work - known, frame - work]


func _tell() -> void:
	_said = [_armies, "%d frames, %.1f a second, %d alive at the end" % [_rows.size(), _rows.size() * 1e6 / _rows.reduce(func(n: int, r: Dictionary) -> int: return n + r["frame"], 0), _rows[-1]["alive"]]]
	for p: String in PARTS:
		# A tick is there only in some frames, so it is counted for those.
		var list := _rows.map(func(r: Dictionary) -> float: return r.get(p, 0) / 1000.0).filter(func(x: float) -> bool: return x > 0.0)
		if list.is_empty():
			continue
		list.sort()
		_said.append("%s: %.1f ms, median %.1f, 95th %.1f, worst %.1f" % [p, list.reduce(func(a: float, x: float) -> float: return a + x, 0.0) / list.size(), list[list.size() / 2], list[list.size() * 95 / 100], list[-1]])
	_said.append(_unknown())
	_said.append(", ".join(COUNTS.keys().map(func(c: String) -> String: return "%s %d" % [c, _mean(c)])))
	if Web.on():
		_said.append_array(Web.page().split("; "))
	if phase != "build":
		_said.append("tick %d, print %d" % [duel.tick, duel.print_of()])
	for l: String in _said:
		print("perf ", l)
	print("perf done")
