extends RefCounted
## The most wins a run has had with each commander, on disk.

const R := preload("res://sim/rounds_defs.gd")

static var path := "user://best.cfg" if R.grid == "" else "user://best.%s.cfg" % R.grid


static func of(who: String) -> int:
	var cfg := ConfigFile.new()
	cfg.load(path)
	return int(cfg.get_value("wins", who, 0))


static func note(who: String, wins: int) -> void:
	if wins <= of(who):
		return
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("wins", who, wins)
	cfg.save(path)
