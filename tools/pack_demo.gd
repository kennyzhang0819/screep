extends SceneTree
## A pack in the rich style, one squad at a time against a horde, on the real sim and view.
## godot --path . -s tools/pack_demo.gd [-- pack=humans|beasts|plants scene=NAME out=DIR secs=S fps=F]
## Humans have staged squads; other packs show each unit beside its paths (scene = the unit's id), then the champions.
## `kinds=a,b,c` shows just those units (with `alone=1` nobody guards them).
## Left and right change the squad, space pauses, F10 flips to the old art, Escape quits. With `out`
## it plays `scene` for S seconds and saves every frame there instead.

const View := preload("res://view/squad_view.gd")
const Squad := preload("res://sim/squad.gd")
const D := preload("res://sim/squad_defs.gd")
const Ui := preload("res://view/ui.gd")
const Rich := preload("res://view/rich.gd")
const Chain := preload("res://tests/chain.gd")

## Each squad: who stands where (tiles from the room's middle), and what comes with them.
const HUMANS := [
	["blades", "Guard, Bulwark, Berserker, Warden", [["bulwark", 0.6, -1.6], ["guard", 0.9, 0.0], ["berserker", 0.6, 1.7], ["warden", 1.2, 3.2]]],
	["bows", "Archer, Marksman, Skirmisher, Spotter", [["archer", -1.2, -2.2], ["marksman", -2.6, -0.8], ["skirmisher", -0.8, 0.6], ["spotter", -2.4, 2.1], ["bulwark", 2.2, -0.8], ["bulwark", 2.2, 1.4]]],
	["fire", "Flamer, Incinerator, Frostcaller, Strongarm", [["flamer", 0.4, -2.2], ["incinerator", 0.8, -0.6], ["frostcaller", 0.8, 1.0], ["strongarm", 0.4, 2.5]]],
	["bombs", "Sapper, Grenadier, Demolisher", [["sapper", -2.0, -2.0], ["grenadier", -1.4, 0.0], ["demolisher", -2.0, 2.0], ["bulwark", 1.4, -1.0], ["guard", 1.4, 1.0]]],
	["medics", "Medic, Angel, Combat medic", [["medic", -1.6, -1.6], ["angel", -1.9, 0.2], ["combat_medic", -1.2, 1.9], ["guard", 1.3, -1.2], ["bulwark", 1.6, 0.4], ["berserker", 1.2, 2.0]]],
	["adepts", "Chemist, Brewer, Herbalist, Sage", [["chemist", -0.8, -2.2], ["brewer", -0.4, -0.7], ["herbalist", -1.0, 0.9], ["sage", -1.8, 2.4], ["bulwark", 1.9, 0.2]], ["glue"]],
	["forge", "Welder, Forgemaster, Mechanic, Technician, Lineman", [["welder", -0.4, -2.4], ["forgemaster", 0.0, -0.9], ["mechanic", -0.4, 0.6], ["technician", -1.7, 1.6], ["lineman", -0.7, 2.6]], ["flame", "lightning"]],
	["void", "Astronaut, Lightsmith, Saucer, Bombardier, Cadet", [["astronaut", -0.6, -2.4], ["lightsmith", -1.8, -1.2], ["saucer", -0.4, 0.1], ["bombardier", -1.4, 1.4], ["cadet", -0.4, 2.6]], ["laser", "mortar"]],
	["tanks", "Howitzer, Bastion, Breaker, Iron sergeant", [["howitzer", -2.4, -2.2], ["bastion", -4.0, 0.0], ["breaker", -1.4, 0.0], ["iron_sergeant", -2.6, 2.3], ["bulwark", 2.0, -1.0], ["bulwark", 2.0, 1.2]]],
	["walkers", "Walker, Thunderer, Aegis", [["walker", 0.4, -2.0], ["thunderer", 0.6, 0.2], ["aegis", 0.4, 2.3]]],
	["riders", "Buggy, Outrider, Torcher, Rover, Lancer, Command car", [["buggy", 0.6, -2.4], ["outrider", 1.0, -0.6], ["torcher", 0.6, 1.4], ["rover", -1.8, -1.6], ["lancer", -2.6, 0.3], ["command_car", -1.7, 2.2]]],
	["engine", "War engine, Hauler, Skiff, Freighter", [["war_engine", -1.4, 1.2], ["hauler", -3.4, -1.2], ["skiff", -0.6, -1.8], ["freighter", 1.8, -1.4], ["bulwark", 2.2, 1.4]]],
	["raider", "Raider, Snap Mine", [["raider", -1.2, -2.0], ["raider", -1.6, 0.6], ["snapmine", 1.0, -0.8], ["snapmine", 1.0, 1.4], ["guard", 1.0, 1.4]]],
	["hacker", "Hacker, Ambulance", [["hacker", -1.4, -1.6], ["ambulance", -1.6, 1.0], ["bulwark", 1.6, -1.0], ["guard", 1.6, 1.0]]],
	["skyhawk", "Skyhawk, Gunship", [["skyhawk", -1.4, -1.8], ["chopper", -0.6, 0.4], ["bulwark", 1.8, -1.0], ["bulwark", 1.8, 1.0]]],
	["cruiser", "Bomber, Cruiser", [["bomber", -2.4, -1.6], ["cruiser", -1.8, 1.4], ["bulwark", 1.8, 0.0]]],
]

var scenes: Array = HUMANS
var v: Node2D
var at := 0
var clock := 0.0
var label: Label
var opts := {}
var rng := RandomNumberGenerator.new()
var spawned := 0.0
var c := Vector2.ZERO


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
	Rich.enable(opts.get("style", "rich") == "rich")
	if opts.get("pack", "humans") != "humans":
		scenes = _families(opts.pack)
	if opts.has("kinds"):
		# `kinds=a,b,c`: these units alone, in a column, behind a wall of two.
		var squad: Array = []
		var line: PackedStringArray = str(opts.kinds).split(",")
		for i in line.size():
			var near: bool = D.stats(line[i]).role == "melee"
			squad.append([line[i], 0.8 if near else -1.6, (i - (line.size() - 1) / 2.0) * 1.8])
		if not opts.has("alone"):
			squad.append_array([["bulwark", 1.8, -1.0], ["bulwark", 1.8, 1.0]])
		scenes = [["kinds", opts.kinds, squad]]
	RenderingServer.set_default_clear_color(Ui.BG)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	root.title = "Pixel Bonk: %s pack demo" % str(opts.get("pack", "humans")).capitalize()
	rng.seed = 5
	v = View.new()
	root.add_child(v)
	await process_frame
	var layer := CanvasLayer.new()
	root.add_child(layer)
	label = Label.new()
	label.position = Vector2(32, 26)
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", Ui.TEXT)
	layer.add_child(label)
	v.ui.visible = false
	for i in scenes.size():
		if scenes[i][0] == opts.get("scene", ""):
			at = i
	_stage(at)
	if opts.has("out"):
		await _record()
		quit()


## Each unit of a pack in line with its paths, champions two to a scene.
func _families(pack: String) -> Array:
	var out: Array = []
	var heroes: Array = []
	for k: String in D.UNITS:
		var d: Dictionary = D.UNITS[k]
		if d.get("pack", "") != pack or d.has("from") or d.get("hatch", false):
			continue
		if d.get("paths", []).is_empty():
			if d.has("tier"):
				heroes.append(k)
			else:
				var front: bool = d.get("role", "") == "melee"
				out.append([k, d.name, [[k, 0.8 if front else -1.6, -1.2], [k, 0.8 if front else -1.6, 1.2], ["bulwark", 2.0, 0.0]]])
			continue
		var melee: bool = d.get("role", "") == "melee"
		var squad: Array = []
		var line: Array = [k] + d.paths
		for i in line.size():
			squad.append([line[i], 0.8 if melee else -1.6, -2.0 + i * 2.0])
		if not melee:
			squad.append_array([["bulwark", 1.8, -1.0], ["bulwark", 1.8, 1.0]])
		out.append([k, ", ".join(line.map(func(q: String) -> String: return D.UNITS[q].get("name", q))), squad])
	for i in range(0, heroes.size(), 2):
		var two := heroes.slice(i, i + 2)
		var squad: Array = []
		for j in two.size():
			squad.append([two[j], -0.6, -1.7 + j * 3.6])
		out.append([two[0], ", ".join(two.map(func(q: String) -> String: return D.UNITS[q].get("name", q))), squad])
	return out


func _stage(i: int) -> void:
	at = posmod(i, scenes.size())
	clock = 0.0
	spawned = 0.0
	v.restart(7)
	var sim: Squad = v.sim
	Chain.lay(sim, ["hall"])
	v._terrain.queue_redraw()
	sim.draft.clear()
	sim.units.clear()
	sim._ids.clear()
	sim.state = "wave"
	sim.round = 1
	_hold(sim)
	c = sim.rooms[-1].centre
	var here := sim.rooms.size() - 1
	var sc: Array = scenes[at]
	for q: Array in sc[2]:
		# They march in from the left.
		var from := c + Vector2(maxf(q[1] - 4.0, -5.6), clampf(q[2], -2.9, 2.9))
		var u := sim._add_unit(q[0], from, 1, here)
		u.pos = from
		u.max_hp *= 6.0
		u.hp = u.max_hp * 0.7
		u.order = {"type": "attack", "at": c + Vector2(q[1], q[2]), "target": -1}
	for k in (sc[3] as Array).size() if sc.size() > 3 else 0:
		sim.turrets.append({"id": sim._id(), "kind": sc[3][k], "pos": (c + Vector2(-3.0, -1.6 + k * 3.0)).floor() + Vector2(0.5, 0.5), "hp": 4000.0, "max_hp": 4000.0, "cd": 0.0, "life": 1e6,
			"aim": 0.0, "firing": false, "beam": Vector2.ZERO, "room": here, "plinth": false, "power": 0.6})
	v.set_zoom(float(opts.get("zoom", "2")))
	v.look_at_tile(c + Vector2(-0.5, 0.0))
	v._pan_seen = v.pan
	label.text = "%d/%d   %s" % [at + 1, scenes.size(), sc[1]]


## Keeps the sim in its wave: one bug that never comes is always still to spawn.
func _hold(sim: Squad) -> void:
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e9


## Bugs trickle in from the right for as long as the squad is on stage.
func _feed(dt: float) -> void:
	var sim: Squad = v.sim
	clock += dt
	spawned += dt * (2.2 if scenes[at][0] in ["tanks", "bombs", "engine", "walkers", "riders"] else 1.6)
	while spawned >= 1.0 and sim.bugs.size() < 14 and clock > 1.0:
		spawned -= 1.0
		var kind := "brute" if rng.randf() < 0.12 else "basic"
		var hp := 400.0 if kind == "brute" else 130.0
		sim.bugs.append({"id": sim._id(), "kind": kind, "pos": c + Vector2(5.6, rng.randf_range(-2.4, 2.4)), "hp": hp, "max_hp": hp, "cd": 0.0, "stun": 0.0, "slow": 0.0,
			"slow_t": 0.0, "target": -1, "taunt": -1, "taunt_t": 0.0, "passed": 0, "aim": PI, "look": rng.randi_range(0, 9), "biting": false})
		sim._ids[sim.bugs[-1].id] = sim.bugs[-1]
	spawned = minf(spawned, 3.0)
	_hold(sim)
	sim.hive_hp = D.HIVE_HP
	if clock > 2.0 and clock - dt <= 2.0:
		# Tanks fire once or twice on the move, then dig in.
		for u: Dictionary in sim.units:
			if D.stats(u.kind).has("mode") and not D.rests(u.kind):
				sim.set_mode(u.id, true)
	# Every few seconds whoever can uses its Q, on the nearest bug or, with none about, ahead of it.
	if fmod(clock, 4.0) < fmod(clock - dt, 4.0) and clock > 3.0:
		for u: Dictionary in sim.units.duplicate():
			if not sim.can_use(u) or D.stats(u.kind).get("ability", {}).get("name", "") in ["hop", "dig"]:
				continue
			var to: Vector2 = c + Vector2(2.6, 0.0)
			for b: Dictionary in sim.bugs:
				if b.pos.distance_to(u.pos) < to.distance_to(u.pos) or b.kind == "brute":
					to = b.pos
			sim.cast(u.id, to)


func _process(dt: float) -> bool:
	if v == null or label == null or opts.has("out"):
		return false
	if not v.paused:
		_feed(dt)
	for q: Array in [[KEY_RIGHT, 1], [KEY_LEFT, -1]]:
		if Input.is_key_pressed(q[0]):
			if not _held:
				_stage(at + q[1])
			_held = true
			return false
	if Input.is_key_pressed(KEY_SPACE):
		if not _held:
			v.paused = not v.paused
		_held = true
		return false
	_held = false
	if clock > 14.0:
		_stage(at + 1)
	return Input.is_key_pressed(KEY_ESCAPE)


var _held := false


func _record() -> void:
	var fps := float(opts.get("fps", "30"))
	var skip := float(opts.get("skip", "1.5"))
	DirAccess.make_dir_recursive_absolute(opts.out)
	v.set_process(false)
	var n := 0
	var t := 0.0
	seed(3)
	var end := skip + float(opts.get("secs", "6"))
	while t < end:
		for k in int(60.0 / fps):
			_feed(Squad.DT)
			v.sim.step()
			v._take_events()
			v._animate(Squad.DT)
			v._shake *= exp(-14.0 * Squad.DT)
			t += Squad.DT
		if t < skip:
			continue
		v.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%04d.png" % [opts.out, n])
		n += 1
	print("recorded ", n, " frames of ", scenes[at][0])
