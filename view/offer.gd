extends RefCounted
## The heroes that Start offers. They are kept on disk until a run with one of them has its first town locked, and then others come: a run left
## before that is none. The favorite, if there is one, is always the first of them.

const R := preload("res://sim/rounds_defs.gd")

const MANY := 3

static var path := "user://offer.cfg"


## Who is on offer now. What is wrong in the file is left out, and others are drawn in its place.
static func now() -> Array:
	var was: Variant = _file().get_value("offer", "commanders", [])
	var good: Array = []
	for id: Variant in was if was is Array else []:
		if id is String and R.COMMANDERS.has(id) and not id in good and good.size() < MANY:
			good.append(id)
	good = _led(good + _draw(MANY - good.size(), good), "")
	return good if was is Array and good == was else _keep(good)


## The next three, none of those just offered while there are enough others, but for the favorite.
static func renew() -> Array:
	return _keep(_led(_draw(MANY, now()), ""))


## The hero marked as favorite, or nothing.
static func favorite() -> String:
	var id: Variant = _file().get_value("offer", "favorite", "")
	return id if id is String and R.COMMANDERS.has(id) else ""


## Marks a hero as the favorite, or no longer if he is. He takes the place of the one before him in the offer that waits, so the others stay.
static func mark(id: String) -> void:
	var before := favorite()
	var three := now()
	var cfg := _file()
	cfg.set_value("offer", "favorite", "" if id == before else id)
	cfg.save(path)
	_keep(_led(three, before))


## Three with the favorite in front. If he is not among them, `last` goes, or else the first.
static func _led(ids: Array, last: String) -> Array:
	var first := favorite()
	if first == "":
		return ids
	ids = ids.duplicate()
	if not first in ids:
		ids[maxi(0, ids.find(last))] = first
	ids.erase(first)
	return [first] + ids


static func _draw(n: int, last: Array) -> Array:
	var some: Array = R.COMMANDERS.keys().filter(func(id: String) -> bool: return id != favorite())
	some.shuffle()
	return (some.filter(func(id: String) -> bool: return not id in last) + some.filter(func(id: String) -> bool: return id in last)).slice(0, n)


static func _file() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(path)
	return cfg


static func _keep(ids: Array) -> Array:
	var cfg := _file()
	cfg.set_value("offer", "commanders", ids)
	cfg.save(path)
	return ids
