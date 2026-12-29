extends RefCounted
## Who wins many fights whose course nobody looks at. By rust/ where it was held against these very scripts, as the lab asks it to be
## (tools/lab/fast.py), or by the library the game itself would take: a hundred times as fast. Else by the scripts.

const Clash := preload("res://sim/clash.gd")
const Native := preload("res://native/native.gd")
const NativeClash := preload("res://native/clash.gd")

const PROGRAM := "res://rust/target/release/screep-fight"
const ASK := "import sys; sys.path.insert(0, 'tools/lab'); import fast; print(fast.why_not('.') or 'yes')"

static var _by := "" # who plays, once somebody asked


## What Clash.finish says of each of `pairs`, [left, right].
static func results(pairs: Array, game_seed := 1) -> Array:
	match by():
		"program":
			return _program(pairs, game_seed)
		"library":
			return pairs.map(func(p: Array) -> int:
				var core: RefCounted = ClassDB.instantiate("RustClash")
				var why: String = core.open(JSON.stringify(p[0], "", true, true), JSON.stringify(p[1], "", true, true), game_seed)
				while why == "" and not core.decided():
					why = core.step()
				return core.result() if why == "" else _scripts(p, game_seed))
	return pairs.map(func(p: Array) -> int: return _scripts(p, game_seed))


## Plays `c` to its end like Clash.finish. Only its last tick is written out if the library plays it: what came between is gone.
static func finish(c: Clash) -> int:
	if c is NativeClash and c.core != null:
		while c.core.step() == "" and not c.core.decided():
			pass
	return c.finish()


static func by() -> String:
	if _by == "": # no double quotes in what is executed: they are lost on the way
		_by = "library" if Native.why_not() == "" else "scripts"
		var said: Array = []
		if _by == "scripts" and FileAccess.file_exists(PROGRAM) and OS.execute("python3", ["-c", "import os; os.chdir('%s'); %s" % [ProjectSettings.globalize_path("res://"), ASK]], said) == 0 and said[0].strip_edges() == "yes":
			_by = "program"
	return _by


static func _scripts(p: Array, game_seed: int) -> int:
	var c := Clash.new()
	c.open(p[0], p[1], game_seed)
	return c.finish()


static func _program(pairs: Array, game_seed: int) -> Array:
	var at := ProjectSettings.globalize_path("user://fights_%d" % OS.get_process_id())
	var jobs := FileAccess.open(at + ".in", FileAccess.WRITE)
	for i in pairs.size():
		jobs.store_line(JSON.stringify({"do": "fight", "key": str(i), "a": pairs[i][0], "b": pairs[i][1], "seed": game_seed}, "", true, true))
	jobs.close()
	OS.execute(ProjectSettings.globalize_path(PROGRAM), [ProjectSettings.globalize_path("res://"), "fights", at + ".in", at + ".out", "1"])
	var out: Array = []
	out.resize(pairs.size())
	for line in FileAccess.get_file_as_string(at + ".out").split("\n", false):
		var row: Dictionary = JSON.parse_string(line)
		if not row.has("error"):
			out[int(row.key)] = int(row.r)
	for i in pairs.size():
		if out[i] == null:
			out[i] = _scripts(pairs[i], game_seed)
	for end: String in [".in", ".out"]:
		DirAccess.remove_absolute(at + end)
	return out
