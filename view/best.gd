extends RefCounted
## The most wins a run has had with each commander and pack, on disk.

const R := preload("res://sim/rounds_defs.gd")

static var path := "user://best.cfg"


## What a commander and the pack he plays are written down by: himself alone if it is the pack of his entry, as all were once.
static func pair(who: Dictionary) -> String:
	return who.key if who.pack == R.COMMANDERS[who.key].pack else "%s@%s" % [who.key, who.pack]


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
