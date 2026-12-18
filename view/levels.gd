extends RefCounted
## The campaign: which levels there are and in what order (data/campaign.json), reading and
## writing each level's room JSON, and the player's progress (user://progress.cfg): stars per
## level and the squad units unlocked across runs.
## Levels are written into the project folder, so saving only works when run from source.

const D := preload("res://sim/squad_defs.gd")

const TEMPLATE := "switchback" # where a new level takes its money, lives and waves from

static var dir := "res://data/rooms/"
static var campaign := "res://data/campaign.json"
static var progress := "user://progress.cfg"


static func ids() -> Array:
	if not FileAccess.file_exists(campaign):
		return []
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(campaign))
	return data.get("levels", []) if data is Dictionary else []


static func load_level(id: String) -> Dictionary:
	var path := dir + id + ".json"
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}


## A fresh level: no path or props yet, the template's money, lives and waves.
static func blank() -> Dictionary:
	var t := load_level(TEMPLATE)
	if t.is_empty():
		t = {"money": 320, "lives": 20, "waves": [[["basic", 8]]]}
	return {"name": "Level %d" % (ids().size() + 1), "money": t.money, "lives": t.lives, "path": [], "props": [], "waves": t.waves}


static func new_id() -> String:
	var taken := ids()
	var n := taken.size() + 1
	while ("level-%d" % n) in taken or FileAccess.file_exists(dir + "level-%d.json" % n):
		n += 1
	return "level-%d" % n


## Writes the level and adds it to the end of the campaign if it is new. Returns false if the
## folder cannot be written.
static func save_level(id: String, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir + id + ".json", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(_format(data))
	f.close()
	var list := ids()
	if not id in list:
		list.append(id)
		var c := FileAccess.open(campaign, FileAccess.WRITE)
		if c == null:
			return false
		c.store_string("{\"levels\": [\n" + ",\n".join(list.map(func(s: String) -> String: return "  " + JSON.stringify(s))) + "\n]}\n")
		c.close()
	return true


## Room JSON laid out by hand: one line per field, one line per wave, so diffs stay readable.
static func _format(d: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("{\"name\": %s, \"money\": %d, \"lives\": %d," % [JSON.stringify(d.name), int(d.money), int(d.lives)])
	lines.append("  \"props\": %s," % _compact(d.get("props", [])))
	lines.append("  \"path\": %s," % _compact(d.path))
	lines.append("  \"waves\": [")
	var waves: Array = d.waves
	for i in waves.size():
		lines.append("    " + _compact(waves[i]) + ("," if i < waves.size() - 1 else ""))
	lines.append("  ]")
	lines.append("}")
	return "\n".join(lines) + "\n"


static func _compact(v: Variant) -> String:
	if v is Array:
		return "[" + ", ".join((v as Array).map(_compact)) + "]"
	if v is float and is_equal_approx(v, roundf(v)):
		return str(int(v))
	return JSON.stringify(v)


# --- progress ---

static func stars(id: String) -> int:
	var cfg := ConfigFile.new()
	cfg.load(progress)
	return int(cfg.get_value("stars", id, 0))


## Keeps the best result: 1 star for a win, 2 for keeping half the lives, 3 for losing none.
static func record(id: String, won: bool, lives: int, max_lives: int) -> int:
	if not won:
		return 0
	var got := 1 + int(lives * 2 >= max_lives) + int(lives >= max_lives)
	var cfg := ConfigFile.new()
	cfg.load(progress)
	cfg.set_value("stars", id, maxi(got, int(cfg.get_value("stars", id, 0))))
	cfg.save(progress)
	return got


## The first level is always open; each one after opens once the one before is beaten.
static func unlocked(i: int) -> bool:
	var list := ids()
	return i == 0 or (i < list.size() and stars(str(list[i - 1])) > 0)


## Squad base kinds the player has: the starter roster and every unlock kept so far.
static func unlocks() -> Array:
	var cfg := ConfigFile.new()
	cfg.load(progress)
	var out: Array = D.STARTER.duplicate()
	for k: String in cfg.get_value("unlocks", "kinds", []):
		if not k in out:
			out.append(k)
	return out.filter(func(k: String) -> bool: return D.UNITS.has(k))


## Keeps a squad unit unlocked for every later run.
static func unlock(kind: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(progress)
	var kinds: Array = cfg.get_value("unlocks", "kinds", [])
	if not kind in kinds:
		kinds.append(kind)
	cfg.set_value("unlocks", "kinds", kinds)
	cfg.save(progress)


# --- path cells ---

## The room's corner points, expanded to every cell along the way.
static func cells(path: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in path.size():
		var p := Vector2i(int(path[i][0]), int(path[i][1]))
		if out.is_empty():
			out.append(p)
			continue
		var c := out[-1]
		var d := (p - c).sign()
		while c != p and d != Vector2i.ZERO:
			c += Vector2i(d.x, 0) if c.x != p.x else Vector2i(0, d.y)
			out.append(c)
	return out


## Just the cells where the path turns, plus both ends.
static func corners(cells: Array[Vector2i]) -> Array:
	var out: Array = []
	for i in cells.size():
		if i == 0 or i == cells.size() - 1 or cells[i] - cells[i - 1] != cells[i + 1] - cells[i]:
			out.append([cells[i].x, cells[i].y])
	return out
