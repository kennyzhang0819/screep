extends SceneTree
## Draws moments of many fights twice, by the scripts and by the library (view/painter.gd), and says where the two pictures differ.
## godot --path . -s tools/paint_check.gd -- [part=K/N: every Nth fight from the Kth on] [fights=60] [every=SECONDS 1.7] [picked: with forty units selected] [one_sheet: as the game does it; some pixels then show their neighbour] [round=N: only of that round] [zombies=1: against armies of the zombie run] [stage=N: of that round of the run, not of the town's own] [land=ID: of that land, whatever its act] [out=FOLDER for the pictures that differ] [win=WxH] [zoom=Z] [SETTING=VALUE]

const View := preload("res://view/rounds_view.gd")
const Painter := preload("res://view/painter.gd")
const Native := preload("res://native/native.gd")
const Rich := preload("res://view/rich.gd")
const Towns := preload("res://view/towns.gd")
const R := preload("res://sim/rounds_defs.gd")
const Swarm := preload("res://view/attacks.gd")
const D := preload("res://sim/squad_defs.gd")
const Zombies := preload("res://sim/zombies.gd")

var opts := {}
var view: View
var looked := 0
var bad := 0
var ties := 0


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
	for k: String in opts:
		if View.Settings.ALL.has(k):
			View.Settings._values[k] = type_convert(opts[k], typeof(View.Settings.ALL[k].default))
	_run()


func _run() -> void:
	Painter.one_sheet = opts.has("one_sheet")
	Rich.enable(true)
	Towns.path = "user://paint_check_towns.json"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.mode = Window.MODE_WINDOWED
	await process_frame
	var win: String = opts.get("win", "1280x720")
	root.size = Vector2i(int(win.get_slice("x", 0)), int(win.get_slice("x", 1)))
	for i in 10:
		await process_frame
	view = View.new()
	root.add_child(view)
	view.set_process(false)
	await process_frame
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/rounds/towns.json"))
	all = all.filter(func(t: Dictionary) -> bool: return int(t.round) >= 3 and (not opts.has("round") or int(t.round) == int(opts.round)))
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var part: PackedStringArray = opts.get("part", "0/1").split("/")
	for n in int(opts.get("fights", "60")):
		var left: Dictionary = all[dice.randi() % all.size()]
		var foes := all.filter(func(t: Dictionary) -> bool: return t.round == left.round and t.id != left.id)
		var right: Dictionary = foes[dice.randi() % foes.size()]
		if opts.has("zombies"):
			Zombies.early = opts.has("land")
			var of := [opts.land, opts.land, opts.land] if opts.has("land") else []
			var stage := int(opts.get("stage", left.round))
			right = Zombies.army(stage, n % Zombies.armies(stage, of).size(), of)
		if n % int(part[1]) != int(part[0]):
			continue
		_open(left, right)
		if opts.has("picked"):
			view.selected.assign(view.m.units.slice(0, 40).map(func(u: Dictionary) -> int: return u.id))
		if Native.why_so(view.duel) != "":
			print("NOT BY THE LIBRARY: ", Native.why_so(view.duel))
			bad += 1
			continue
		if n < int(part[1]):
			await _particles(n)
		var gap := roundi(float(opts.get("every", "1.7")) * D.TICK_HZ)
		while not view.duel.over() and view.duel.tick < 40 * D.TICK_HZ:
			for i in gap:
				view._advance()
				view._animate(1.0 / D.TICK_HZ)
			view.lag = 0.4 * D.DT
			view.selected = view.selected.filter(func(id: int) -> bool: return not view.m.find(id).is_empty())
			var out := unsaid(view)
			if out != "":
				bad += 1
				print("the library does not say of %s that it is special: fight %d, tick %d" % [out, n, view.duel.tick])
			await _compare("fight %d, %s against %s, tick %d" % [n, left.id, right.id, view.duel.tick], "%d-%d" % [n, view.duel.tick])
			view.lag = 0.0
		await _towns(n, left)
	print("%d moments, %d differ, %d ties" % [looked, bad, ties])
	quit(int(bad > 0))


## Units that Kits.special() means and the library does not.
static func unsaid(v: View) -> String:
	var out: Array = []
	v._on_both(func() -> void:
		var said: PackedInt64Array = v.painter.notable()
		for u: Dictionary in v.sim.units:
			if v.Kits.special(u) and not said.has(u.id):
				out.append(u.kind))
	return ", ".join(out)


## Every kind of particle, at every age.
func _particles(n: int) -> void:
	for t in 14:
		for i in Swarm.KINDS.size():
			view.atk._part(Swarm.KINDS[i], (view.pan * -1.0 + Vector2(120 + 48 * i, 60 + 40 * t)) / view.zoom, Vector2.from_angle(i + t) * 90.0, 0.8, {"col": Color("e0a050"), "col2": Color("4060e0"), "s": 1 + t % 3, "g": 120.0, "spin": 4.0, "rot": 1.0})
		view.atk._advance(0.05)
	await _compare("particles %d" % n, "%d-particles" % n)
	view.atk.swarm.clear()


## The town of one side: at rest, with a house in the hand, one that lands and one that hops.
func _towns(n: int, town: Dictionary) -> void:
	view.phase = "build"
	view.rebuild()
	var plots: Array = view.run.houses.keys()
	await _compare("town of fight %d, %s" % [n, town.id], "%d-town" % n)
	view._mouse = Vector2(500, 330)
	view.carry = {"plot": plots[0], "from": Vector2(400, 300), "far": true, "double": false}
	view._hops[plots[-1]] = [view.Motion.now - 0.1, 11.0]
	view._drops[plots[plots.size() / 2]] = [Vector2(40, -30), view.Motion.now - 0.05]
	await _compare("town of fight %d, %s, a house in the hand" % [n, town.id], "%d-hand" % n)
	view.carry = {}
	view._hops.clear()
	view._drops.clear()


func _compare(what: String, name: String) -> void:
	var by := [await _picture(true), await _picture(false)]
	for i in 3: # an ellipse is on Pix's sheet only once it has been drawn some times
		if by[0].get_data() != by[1].get_data():
			by = [await _picture(true), await _picture(false)]
	looked += 1
	var off := _off(by)
	if off == 0:
		return
	bad += 1
	print("%d pixels differ: %s" % [off, what])
	if opts.has("out"):
		for i in 2:
			by[i].save_png("%s/%s-%s.png" % [opts.out, name, ["scripts", "library"][i]])


func _open(left: Dictionary, right: Dictionary) -> void:
	view.run.who = R.who(left.who, left.pack)
	view.run.houses.clear()
	for h: Dictionary in left.houses:
		view.run.houses[int(h.plot)] = {"kind": h.kind, "makes": h.makes, "level": int(h.level), "parts": int(h.get("parts", 1)), "grown": int(h.get("grown", 0)), "honed": int(h.get("honed", 0))}
	view.foe = right
	view.phase = "fight"
	seed(1)
	view.restart(7)
	if opts.has("zoom"):
		view.zoom = float(opts.zoom)
		view._zoom_to = view.zoom


func _picture(scripts: bool) -> Image:
	Painter.off = scripts
	Painter.Pix.brush = null if scripts else ClassDB.instantiate("RustBrush")
	seed(3) # of the shake
	view.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


## How many pixels differ. Where the border of two art pixels falls on the middle of a pixel of the screen, the size of the sheet decides
## which of them it shows, so one that shows its neighbour is only a tie.
func _off(by: Array) -> int:
	if by[0].get_data() == by[1].get_data():
		return 0
	var n := 0
	var size: Vector2i = by[0].get_size()
	for y in size.y:
		for x in size.x:
			var c: Color = by[1].get_pixel(x, y)
			if by[0].get_pixel(x, y) == c:
				continue
			var tie := false
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var at := (Vector2i(x, y) + d).clamp(Vector2i.ZERO, size - Vector2i.ONE)
				tie = tie or by[0].get_pixelv(at) == c
			if tie:
				ties += 1
			else:
				n += 1
	return n
