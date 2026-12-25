extends RefCounted
## What the player keeps between runs: the squad units unlocked so far, in user://progress.cfg.

const D := preload("res://sim/squad_defs.gd")

static var path := "user://progress.cfg"


## Squad base kinds the player has: the starter roster and every unlock kept so far.
static func unlocks() -> Array:
	var cfg := ConfigFile.new()
	cfg.load(path)
	var out: Array = D.STARTER.duplicate()
	for k: String in cfg.get_value("unlocks", "kinds", []):
		if not k in out:
			out.append(k)
	return out.filter(func(k: String) -> bool: return D.UNITS.has(k))


## Keeps a squad unit unlocked for every later run.
static func unlock(kind: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)
	var kinds: Array = cfg.get_value("unlocks", "kinds", [])
	if not kind in kinds:
		kinds.append(kind)
	cfg.set_value("unlocks", "kinds", kinds)
	cfg.save(path)


## The best a commander has done in a mission at a difficulty: {time, stars}, or {} when it was never won.
static func best(mission: String, commander: String, level: int) -> Dictionary:
	var cfg := ConfigFile.new()
	cfg.load(path)
	return cfg.get_value("missions", "%s/%s/%d" % [mission, commander, level], {})


## Keeps a won mission when it beats what was there: more bonus objectives first, then less time.
static func keep_best(mission: String, commander: String, level: int, time: float, stars: int) -> void:
	var had := best(mission, commander, level)
	if not had.is_empty() and (had.stars > stars or had.stars == stars and had.time <= time):
		return
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("missions", "%s/%s/%d" % [mission, commander, level], {"time": time, "stars": stars})
	cfg.save(path)
