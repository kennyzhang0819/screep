extends RefCounted
## The commanders that Start offers. They are kept on disk until a run with one of them has its first
## town locked, and then others come: a run left before that is none.

const R := preload("res://sim/rounds_defs.gd")

const MANY := 3

static var path := "user://offer.cfg"


## Who is on offer now. What is wrong in the file is left out, and others are drawn in its place.
static func now() -> Array:
	var cfg := ConfigFile.new()
	cfg.load(path)
	var was: Variant = cfg.get_value("offer", "commanders", [])
	var good: Array = []
	for id: Variant in was if was is Array else []:
		if id is String and R.COMMANDERS.has(id) and not id in good and good.size() < MANY:
			good.append(id)
	if was is Array and good == was and good.size() == MANY:
		return good
	return _keep(good + _draw(MANY - good.size(), good))


## The next three, none of those just offered while there are enough others.
static func renew() -> Array:
	return _keep(_draw(MANY, now()))


static func _draw(n: int, last: Array) -> Array:
	var fresh: Array = R.COMMANDERS.keys().filter(func(id: String) -> bool: return not id in last)
	fresh.shuffle()
	return (fresh + last).slice(0, n)


static func _keep(ids: Array) -> Array:
	var cfg := ConfigFile.new()
	cfg.set_value("offer", "commanders", ids)
	cfg.save(path)
	return ids
