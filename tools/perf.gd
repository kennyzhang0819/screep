extends SceneTree
## How long a tick of a big battle takes, phase by phase, on one open field with casters casting.
## godot --headless --path . -s tools/perf.gd -- [troops] [zombies] [seconds]
## godot --path . -s tools/perf.gd -- [troops] [zombies] [seconds] view     (times the drawing as well)

const Squad := preload("res://sim/squad.gd")
const D := preload("res://sim/squad_defs.gd")
const PHASES := ["_spawn", "_fill_buckets", "_move_bugs", "_passives", "_move_units", "_collide", "_push_off_hive", "_keep_in_rooms", "_solid", "_update_turrets", "_update_hive", "_update_shots", "_update_zones", "_update_away", "_reap"]
## Everything a big fight has: blades, guns, shells, flames, healers, flyers and casters.
const TROOPS := ["guard", "archer", "bear", "quillback", "sporecaller", "howitzer", "medic", "mammoth", "flamer", "toad", "bulb", "chopper", "wolf", "sage", "conscript", "elder_bloom", "herald", "longneck", "sporecap", "night_agent"]
const HORDE := ["basic", "runner", "basic", "slinger", "basic", "brute", "basic", "bloater", "ghoul", "caller", "basic", "seer", "basic", "hulk", "basic", "basic"]

const FIELD := Vector2i(46, 14)

var sim: Squad
var troops := 200
var zombies := 400


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		troops = int(args[0])
	if args.size() > 1:
		zombies = int(args[1])
	var seconds := float(args[2]) if args.size() > 2 else 10.0
	if "view" in args:
		await _view(seconds)
		quit()
		return
	sim = Squad.new()
	open(sim)
	var spent := {}
	for p: String in PHASES:
		spent[p] = 0
	var ticks: Array = []
	var casts := 0
	for t in int(seconds * D.TICK_HZ):
		refill(sim)
		casts += cast_all(sim)
		var all := 0
		sim.tick += 1
		for p: String in PHASES:
			if p == "_move_bugs":
				for list: Array in [sim.units, sim.bugs]:
					for x: Dictionary in list:
						x.was = x.pos
			var began := Time.get_ticks_usec()
			sim.call(p)
			var us := Time.get_ticks_usec() - began
			spent[p] += us
			all += us
		ticks.append(all)
		sim.events.clear()
	ticks.sort()
	var sum := 0
	for x: int in ticks:
		sum += x
	print("%d troops, %d zombies, %d casts: %.2f ms a tick, median %.2f, 99th %.2f, worst %.2f" % [troops, zombies, casts, sum / 1000.0 / ticks.size(), ticks[ticks.size() / 2] / 1000.0, ticks[ticks.size() * 99 / 100] / 1000.0, ticks[-1] / 1000.0])
	var order: Array = PHASES.duplicate()
	order.sort_custom(func(a: String, b: String) -> bool: return spent[a] > spent[b])
	for p: String in order.slice(0, 9):
		print("  %-16s %6.2f ms" % [p, spent[p] / 1000.0 / ticks.size()])
	print("  end state %s" % [fingerprint(sim)])
	quit()


## Where a battle has got to, to tell whether a change altered the fight.
static func fingerprint(s: Squad) -> int:
	var all: Array = [s.kills, s.shots.size(), s.zones.size()]
	for list: Array in [s.units, s.bugs]:
		for x: Dictionary in list:
			all.append([x.id, snappedf(x.pos.x, 0.001), snappedf(x.pos.y, 0.001), snappedf(x.hp, 0.01)])
	return hash(all)


## One open field, the crystal at its left end and the nest at its right, in a battle that never ends.
func open(s: Squad) -> void:
	s.start(1)
	var rows: Array = []
	rows.resize(FIELD.y)
	rows.fill(".".repeat(FIELD.x))
	D.ROOMS["field"] = {"name": "Field", "rows": rows, "size": FIELD}
	var at := Vector2i(2, 2)
	s.lay_out({"size": FIELD + at * 2, "rooms": [{"id": "field", "at": at, "home": false}], "halls": [], "vault": Rect2i(),
		"castle": Rect2i(at, FIELD), "hive": at + Vector2i(2, FIELD.y / 2 - 1), "nest": Rect2i(at + Vector2i(FIELD.x - 6, FIELD.y / 2 - 3), Vector2i(6, 5))})
	s.units.clear()
	s.state = "wave"
	s.round = 6
	s.hive_hp = 1e12
	s._queue = ["basic"]
	s._wave_t = 1e9


## Keeps both sides at full strength: whoever falls is replaced behind the line.
func refill(s: Squad) -> void:
	var opening := s.tick == 0
	var i := s.tick
	while s.units.size() < troops:
		i += 1
		var x := s.rng.randf_range(8.0, 22.0) if opening else s.rng.randf_range(6.0, 12.0)
		var u := s._add_unit(TROOPS[i % TROOPS.size()], Vector2(x, s.rng.randf_range(3.0, 15.0)), 1, 0)
		u.order = {"type": "attack_move", "at": Vector2(44.0, u.pos.y), "target": -1, "n": 1}
	while s.bugs.size() < zombies:
		i += 1
		var x := s.rng.randf_range(25.0, 42.0) if opening else s.rng.randf_range(36.0, 45.0)
		s._add_bug(HORDE[i % HORDE.size()], Vector2(x, s.rng.randf_range(3.0, 15.0)))
	s._index()


## Every caster with its ability ready throws it at the zombies.
func cast_all(s: Squad) -> int:
	var n := 0
	for u: Dictionary in s.units:
		if (s.tick + u.id) % 15 != 0 or not s.can_use(u):
			continue
		var a: Dictionary = s.ustats(u).ability
		if a.get("auto", false):
			continue
		var foes := s.near(u.pos, minf(a.get("reach", 6.0), 8.0))
		if not foes.is_empty() and s.cast(u.id, foes[foes.size() / 2].pos):
			n += 1
	return n


func _view(seconds: float) -> void:
	preload("res://view/rich.gd").enable(true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var v: Node2D = load("res://view/squad_view.gd").new()
	root.add_child(v)
	await process_frame
	v.restart(1)
	open(v.sim)
	v._terrain.queue_redraw()
	v.see_all()
	v.paused = true
	var sums := {"sim": 0, "events": 0, "animate": 0, "draw": 0}
	var frames := 0
	var owed := 0.0
	var worst := 0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var gpu := 0.0
	var cpu := 0.0
	for t in int(seconds * 60) + 40: # 60 frames a second, D.TICK_HZ ticks
		if t == 40: # the first frames load the pictures
			sums = {"sim": 0, "events": 0, "animate": 0, "draw": 0}
			frames = 0
			worst = 0
			cpu = 0.0
			gpu = 0.0
		# Ticks are due on some frames only; between them the view glides.
		owed += Squad.TICK_HZ / 60.0
		var ticks := int(owed)
		owed -= ticks
		if ticks > 0:
			refill(v.sim)
			cast_all(v.sim)
		var a := Time.get_ticks_usec()
		if ticks > 0:
			v._was.clear()
			for list: Array in [v.sim.units, v.sim.bugs]:
				for b: Dictionary in list:
					v._was[b.id] = b.pos
			v.kits.mark()
			v.sim.step()
		v.lag = (1.0 - owed) * Squad.DT
		var b := Time.get_ticks_usec()
		v._take_events()
		var c := Time.get_ticks_usec()
		v._animate(1.0 / 60)
		var d := Time.get_ticks_usec()
		await process_frame
		var e := Time.get_ticks_usec()
		sums.sim += b - a
		sums.events += c - b
		sums.animate += d - c
		sums.draw += e - d
		worst = maxi(worst, e - a)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		frames += 1
	var line := "%d troops, %d zombies on screen:" % [troops, zombies]
	var all := 0
	for k: String in sums:
		line += "  %s %.2f" % [k, sums[k] / 1000.0 / frames]
		all += sums[k]
	print(line + "  = %.2f ms a frame, worst %.2f (of it render cpu %.2f, gpu %.2f), %d draw calls" % [all / 1000.0 / frames, worst / 1000.0, cpu / frames, gpu / frames, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
