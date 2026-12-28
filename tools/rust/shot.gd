extends SceneTree
## The game's own fight screen on a fight that Rust runs (docs/rust.md), as a PNG. With `scripts` the same fight by the scripts, to hold against it.
## godot --path . -s tools/rust/shot.gd -- out.png [t=SECONDS into the fight] [scripts]

const View := preload("res://view/rounds_view.gd")
const Rich := preload("res://view/rich.gd")
const Towns := preload("res://view/towns.gd")
const RustClash := preload("res://tools/rust/clash_rust.gd")

const OURS := {0: ["storm_lotus", 1], 1: ["howitzer", 1], 2: ["pollen_mother", 1], 4: ["sporecaller", 2], 5: ["nurse", 1], 6: ["archer", 1], 8: ["hacker", 1], 9: ["cruiser", 1], 12: ["guard", 1], 13: ["puffer", 1], 14: ["flamer", 1], 15: ["rhino", 1]}
const THEIRS := {0: ["moth", 1], 1: ["canopy_ark", 1], 2: ["burstpod", 1], 4: ["kite_bloom", 1], 5: ["medic", 1], 6: ["nest", 1], 8: ["bulb", 1], 9: ["mosquito", 1], 10: ["raider", 1], 12: ["thunderer", 1], 13: ["mammoth", 1], 14: ["conscript", 1]}


class RustView extends View:
	## As the view does it, but for whose fight it is.
	func _new_sim(game_seed: int) -> Squad:
		if phase != "fight":
			return super(game_seed)
		var made := super(game_seed)
		var clash := RustClash.new()
		clash.open(run.town(), foe, game_seed)
		if clash.why != "":
			push_error(clash.why)
			return made
		duel = clash
		m = duel.sides[0]
		_other.sim = duel.sides[1]
		_other.m = _other.sim
		return m


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var seconds := 8.0
	for a in args:
		if a.begins_with("t="):
			seconds = float(a.trim_prefix("t="))
	Rich.enable(true)
	Towns.path = "user://rust_shot_towns.json"
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	var v: View = View.new() if "scripts" in args else RustView.new()
	v.picked = "night_agent"
	root.add_child(v)
	await process_frame
	v.run.houses = _yard(OURS)
	v.foe = v.run.town().merged({"houses": _yard(THEIRS).keys().map(func(p: int) -> Dictionary: return {"plot": p, "kind": THEIRS[p][0], "makes": THEIRS[p][0], "level": THEIRS[p][1]})}, true)
	v.phase = "fight"
	seed(1) # of sparks and shake
	v.restart(7)
	for i in int(seconds * 30):
		v._advance()
		v._animate(1.0 / 30.0)
	v.paused = true
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	if (v.duel.get("core") != null) == ("scripts" in args):
		printerr("not fought by whom it should be: %s" % v.duel.get("why"))
		quit(1)
		return
	root.get_texture().get_image().save_png(args[0])
	print("saved %s, tick %d, %s" % [args[0], v.duel.tick, "by Rust" if v.duel.get("core") != null else "by the scripts"])
	quit()


func _yard(of: Dictionary) -> Dictionary:
	var out := {}
	for p: int in of:
		out[p] = {"kind": of[p][0], "makes": of[p][0], "level": of[p][1], "parts": 1}
	return out
