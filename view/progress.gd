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
