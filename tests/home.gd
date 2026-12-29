extends RefCounted
## The casters' abilities as they were first dealt out, whoever has them in the packs now: a test about one caster stays true when they are swapped.
## The numbers are those of the packs.

const D := preload("res://sim/squad_defs.gd")
const Clash := preload("res://sim/clash.gd")
const HOME := {
	"sporecap": ["fungus", "leash", "sprout"], "marksman": ["nuke", "deadeye", "blackout"], "sporecaller": ["storm", "backfire"],
	"mosquito": ["abduct", "haze", "cling"], "hacker": ["build", "jam", "corrode"], "bulb": ["rampart", "mirage"], "snapvine": ["stasis", "reveal"],
}

static var _were := {} # kind -> its own [abilities, ability]


static func deal() -> void:
	var all := {}
	for kind: String in _pool():
		for a: Dictionary in D.spells(D.UNITS[kind]):
			if not all.has(a.name) and not _own(kind, a):
				all[a.name] = a
	var moved: Array = HOME.values().reduce(func(out: Array, names: Array) -> Array: return out + names, [])
	var lent: Array = [] # to somebody of the pool, and so to his paths too
	for kind: String in _pool():
		if not HOME.has(kind):
			lent.append_array(D.spells(D.UNITS[kind]).filter(func(a: Dictionary) -> bool: return a.name in moved and not _own(kind, a)))
	for kind: String in D.UNITS:
		var has: Array = D.spells(D.UNITS[kind])
		if not HOME.has(kind) and not has.any(func(a: Dictionary) -> bool: return a in lent):
			continue
		var s: Dictionary = D.UNITS[kind]
		_were[kind] = [s.get("abilities"), s.get("ability")]
		var list: Array = HOME.get(kind, []).filter(func(n: String) -> bool: return all.has(n)).map(func(n: String) -> Dictionary: return all[n])
		if not HOME.has(kind):
			list = has.filter(func(a: Dictionary) -> bool: return not a in lent)
		_give(s, null if list.is_empty() else list, null if list.is_empty() else list[0])
	_forget()


## The Warden's wall, the guns of the builders and the leash of a leech that dies of it have the names of a caster's abilities, but are their own.
static func _own(kind: String, a: Dictionary) -> bool:
	return kind == "warden" and a.name == "rampart" or a.get("turret", "autogun") != "autogun" or a.has("spent")


static func back() -> void:
	for kind: String in _were:
		_give(D.UNITS[kind], _were[kind][0], _were[kind][1])
	_were.clear()
	_forget()


## Whoever of the pool has this ability in the packs.
static func who(name: String) -> String:
	for kind: String in _pool():
		if not D.spell(D.UNITS[kind], name).is_empty():
			return kind
	return ""


static func _pool() -> Array:
	return Clash.ClashSide.R.HOUSES.keys()


static func _give(s: Dictionary, list: Variant, first: Variant) -> void:
	for x: Array in [["abilities", list], ["ability", first]]:
		if x[1] == null:
			s.erase(x[0])
		else:
			s[x[0]] = x[1]


static func _forget() -> void:
	for known: Dictionary in [D._casters, D._shams, D._moded, Clash.ClashSide._hurts, Clash.ClashSide._dangers, Clash.Mission._ticks]:
		known.clear()
