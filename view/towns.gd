extends RefCounted
## The pool of towns a run is played against: those that ship with the game (tools/rounds_league.gd) and every town this
## player has ever locked in. A server would answer here in place of the second file (docs/rounds.md).

const Rounds := preload("res://sim/rounds.gd")

const SHIPPED := "res://data/rounds/towns.json"
const MOST := 600 # of our own, the newest

static var path := "user://towns.json"


static func all() -> Array:
	return _read(SHIPPED) + _read(path)


static func _read(from: String) -> Array:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(from)) if FileAccess.file_exists(from) else null
	return got.filter(func(t: Variant) -> bool: return t is Dictionary and Rounds.fair(t)) if got is Array else []


## Every town goes in as it is locked, before its fight: those that lose are met too.
static func keep(town: Dictionary) -> void:
	var mine := _read(path).filter(func(t: Dictionary) -> bool: return t.id != town.id)
	mine.append(town)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(mine.slice(-MOST)))
