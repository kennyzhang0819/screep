extends SceneTree
## The game's own fight screen on a fight that Rust runs (docs/rust.md), as a PNG. With `scripts` the same fight by the scripts, to hold against it.
## godot --path . -s tools/rust/shot.gd -- out.png [t=SECONDS into the fight] [round=R of=N: shipped towns] [scripts]

const View := preload("res://view/rounds_view.gd")
const Rich := preload("res://view/rich.gd")
const Towns := preload("res://view/towns.gd")
const Native := preload("res://native/native.gd")

const OURS := {0: ["storm_lotus", 1], 1: ["howitzer", 1], 2: ["pollen_mother", 1], 4: ["sporecaller", 2], 5: ["nurse", 1], 6: ["archer", 1], 8: ["hacker", 1], 9: ["cruiser", 1], 12: ["guard", 1], 13: ["puffer", 1], 14: ["flamer", 1], 15: ["rhino", 1]}
const THEIRS := {0: ["moth", 1], 1: ["canopy_ark", 1], 2: ["burstpod", 1], 4: ["kite_bloom", 1], 5: ["medic", 1], 6: ["nest", 1], 8: ["bulb", 1], 9: ["mosquito", 1], 10: ["raider", 1], 12: ["thunderer", 1], 13: ["mammoth", 1], 14: ["conscript", 1]}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var opts := {"t": "8", "round": "", "of": "0"}
	for a in args:
		opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
	Native.by_scripts = "scripts" in args
	Rich.enable(true)
	Towns.path = "user://rust_shot_towns.json"
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	var v := View.new()
	v.picked = "night_agent"
	root.add_child(v)
	await process_frame
	v.run.houses = _yard(OURS)
	v.foe = v.run.town().merged({"houses": _yard(THEIRS).keys().map(func(p: int) -> Dictionary: return {"plot": p, "kind": THEIRS[p][0], "makes": THEIRS[p][0], "level": THEIRS[p][1]})}, true)
	if opts.round != "": # the fight between two shipped towns of a round
		var towns: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/rounds/towns.json")).filter(func(t: Dictionary) -> bool: return int(t.round) == int(opts.round))
		var ours: Dictionary = towns[int(opts.of) % towns.size()]
		v.foe = towns[(int(opts.of) + 1) % towns.size()]
		v.run.start(ours.who, 1)
		v.run.houses = {}
		for h: Dictionary in ours.houses:
			v.run.houses[int(h.plot)] = {"kind": h.kind, "makes": h.makes, "level": int(h.level), "parts": int(h.get("parts", 1))}
	v.phase = "fight"
	seed(1) # of sparks and shake
	v.restart(7)
	for i in int(float(opts.t) * 30):
		v._advance()
		v._animate(1.0 / 30.0)
	v.paused = true
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	if (Native.why_so(v.duel) == "") == ("scripts" in args):
		printerr("not fought by whom it should be: %s" % Native.why_so(v.duel))
		quit(1)
		return
	root.get_texture().get_image().save_png(args[0])
	print("saved %s, tick %d, %s" % [args[0], v.duel.tick, "by the scripts" if "scripts" in args else "by Rust"])
	quit()


func _yard(of: Dictionary) -> Dictionary:
	var out := {}
	for p: int in of:
		out[p] = {"kind": of[p][0], "makes": of[p][0], "level": of[p][1], "parts": 1}
	return out
