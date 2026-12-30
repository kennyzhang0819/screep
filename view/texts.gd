extends RefCounted
## What a player reads about a unit in rounds, out of the one file that has it: data/rounds/texts.json (docs/wording.md). `units` has for each what
## it is for (`says`) and a text for each square of its box but the numbers (`tips`): "Ability", "Trait", or the id of a spell. `without` is what is
## read in their place by a hero to whom the unit does not bring what its pack gives it. `shared` has the squares many have, unless a unit has its own.
## The numbers in them are filled in by view/words.gd.

const R := preload("res://sim/rounds_defs.gd")
const GIVEN := ["feeds", "grows", "trains", "learns", "drills", "food", "scent", "lifts"] # of an entry of a pack: what makes a unit another one there

const CAMP_ICONS := {"cry": "icon_rally", "infect": "icon_breeds", "frost": "icon_frost", "ignite": "icon_napalm", "curse": "icon_fear", "bubble": "icon_dew"}

static var ALL: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rounds/texts.json"))


## A kind's own entry, or that of the one whose rules it has.
static func _its(kind: String) -> Dictionary:
	return ALL.units.get(kind, ALL.units.get(R.D.UNITS.get(kind, {}).get("like", ""), {}))


## {says, tips} of a kind as this hero has it, {} for one that rounds do not know.
static func of(who: Dictionary, kind: String) -> Dictionary:
	var t := _its(kind)
	if not t.has("without"):
		return t
	var entry := R.entry(who, R.house_of(kind)) if who.has("stock") else {}
	if GIVEN.any(func(k: String) -> bool: return entry.has(k)) or not entry.is_empty() and R.PACKS[who.pack].get("ranks", false):
		return t
	return {"says": t.without.get("says", t.says), "tips": t.get("tips", {}).merged(t.without.get("tips", {}), true)}


static func says(who: Dictionary, kind: String) -> String:
	return of(who, kind).get("says", "")


## The text of a square, "" if this unit has none like it.
static func tip(who: Dictionary, kind: String, square: String) -> String:
	return of(who, kind).get("tips", {}).get(square, "")


## {says, tip} of what units set up on the land: a gun, a wall, a repair post.
static func structure(kind: String) -> Dictionary:
	return ALL.structures.get(kind, {})


## The rule a faction of enemies has: [{icon, name, tip}], with the numbers still to be filled in, or [] without one.
static func camp(foes: Dictionary) -> Array:
	return foes.get("camp", {}).keys().map(func(k: String) -> Dictionary: return {"icon": CAMP_ICONS[k], "name": ALL.camps[k].name, "says": ALL.camps[k].says, "of": foes.camp[k]})


## A square that many units have.
static func shared(kind: String, square: String) -> String:
	return _its(kind).get("tips", {}).get(square, ALL.shared[square])


## What a spell does, whoever has it now: the text of the one it is told of.
static func spell(id: String) -> String:
	for kind: String in ALL.units:
		var tips: Dictionary = ALL.units[kind].get("tips", {})
		if tips.has(id):
			return tips[id]
	return ""
