extends RefCounted
## Plants that work on others: who shares what its allies take (`bond`) or ties enemies together so that a hit on one hurts them all
## (`tangle`), who shields them (`dew`), who hits harder behind a shield (`gleam`) and the tree that lets all shields grow back under fire
## (`grove`). Only fights of two sides know them (docs/units/kits.md).
## `sim` is the Squad; it is untyped because Squad preloads this file.

const D := preload("res://sim/squad_defs.gd")
const TICKS := ["bond", "dew", "gleam", "grove"] # the pack, passives and abilities `tick` is for
const DT := D.DT
const LOOK := 6 # ticks between two looks at who stands near
const SORE := 45 # ticks after a hit in which somebody is worth a shield


## False refuses a cast before anything is paid for it.
static func can_use(_sim: RefCounted, _u: Dictionary, _a: Dictionary, _at: Vector2) -> bool:
	return true


## Does a paid cast of one of this file's own abilities.
static func use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2, _power: float) -> void:
	if a.name == "tangle":
		for b: Dictionary in _knot(sim, a, at):
			b.body.knot = u.id
			b.body.knot_to = sim.tick + roundi(a.time * D.TICK_HZ)
			b.body.knot_part = float(a.share)


## Once a tick for every unit; `p` is its passive traits.
static func tick(sim: RefCounted, u: Dictionary, _s: Dictionary, p: Dictionary) -> void:
	if u.hp <= 0.0 or not "rival" in sim:
		return
	if p.has("bond") and (sim.tick + u.id) % LOOK == 0:
		for v: Dictionary in sim.units:
			if v.hp > 0.0 and v.pos.distance_to(u.pos) <= p.bond.radius and (v.get("bond", -1) == u.id or v.get("bond_to", -1) < sim.tick):
				v.bond = u.id
				v.bond_to = sim.tick + LOOK
				v.bond_part = float(p.bond.share)
	if p.has("dew"):
		_dew(sim, u, p.dew)
	if p.has("gleam"):
		var lit: bool = u.bark > 0.0 or u.ward_t > 0.0
		if lit != u.get("lit", false):
			u.lit = lit
			if not u.has("boon"):
				u.boon = {}
			u.boon.dmg = u.boon.get("dmg", 0.0) + (p.gleam.dmg if lit else -p.gleam.dmg)
	if p.has("grove"):
		sim.grove = maxf(sim.grove, p.grove.back) if sim.grove_at == sim.tick else float(p.grove.back)
		sim.grove_at = sim.tick


## Once per blow, after the wind-up. True when it was handled here.
static func attack(_sim: RefCounted, _u: Dictionary, _s: Dictionary, _foe: Dictionary, _dmg: float) -> bool:
	return false


## A shot arriving; `target` is empty if its bug is gone.
static func landed(_sim: RefCounted, _shot: Dictionary, _target: Dictionary) -> void:
	pass


## Once a tick for every zone. True when the kind is this file's own (Squad then leaves it alone).
static func zone(_sim: RefCounted, _z: Dictionary) -> bool:
	return false


## Once a tick for every bug with a `spell` (any value a kit has put on it). True when the bug's whole turn is done here.
static func spelled(_sim: RefCounted, _b: Dictionary, _s: Dictionary) -> bool:
	return false


## What is left of a bite on a unit, before its armor. What goes to others goes as a spell does, so nobody passes it on.
static func soften(sim: RefCounted, u: Dictionary, dmg: float, _from: Dictionary) -> float:
	var left := dmg
	if u.get("bond_to", -1) >= sim.tick:
		var others: Array = sim.units.filter(func(v: Dictionary) -> bool: return v.id != u.id and v.hp > 0.0 and v.get("bond", -1) == u.bond and v.bond_to >= sim.tick)
		if not others.is_empty():
			left -= dmg * u.bond_part
			for v: Dictionary in others:
				sim._hurt_squad(v, dmg * u.bond_part / others.size(), {}, true)
	if u.get("knot_to", -1) >= sim.tick:
		for v: Dictionary in sim.units.filter(func(v: Dictionary) -> bool: return v.id != u.id and v.hp > 0.0 and v.get("knot", -1) == u.knot and v.knot_to >= sim.tick):
			sim._hurt_squad(v, dmg * u.knot_part, {}, true)
	return left


## A bug that has just died, before it is taken off the board.
static func felled(_sim: RefCounted, _b: Dictionary) -> void:
	pass


## A unit out of health. True when it lives on (its `hp` must then be above 0).
static func fallen(_sim: RefCounted, _u: Dictionary) -> bool:
	return false


## Chips a living unit pays as its round ends, on top of what carries over.
static func dues(_sim: RefCounted, _u: Dictionary) -> int:
	return 0


## Where the scripted player should cast `a` now and how much it is worth, as {at, worth}, or {} for not now.
static func advise(_sim: RefCounted, _u: Dictionary, _a: Dictionary) -> Dictionary:
	return {}


## Whom a cast at `at` ties together: all who stand there.
static func _knot(sim: RefCounted, a: Dictionary, at: Vector2) -> Array:
	return sim.near(at, a.radius).filter(func(b: Dictionary) -> bool: return b.has("body") and b.body.has("rank"))


## Shields the ally near it that has the least left, of those hit a moment ago and without such a shield; else it waits.
static func _dew(sim: RefCounted, u: Dictionary, p: Dictionary) -> void:
	u.dew_cd = maxf(0.0, u.get("dew_cd", 0.0) - DT)
	if u.dew_cd > 0.0 or (sim.tick + u.id) % 3 != 0:
		return
	var best := {}
	var low := INF
	for v: Dictionary in sim.units:
		var k: float = (v.hp + v.bark) / (v.max_hp + v.max_bark)
		if k < low and v.hp > 0.0 and v.id != u.id and v.ward_t <= 0.0 and v.get("sore", -1) >= maxi(0, sim.tick - SORE) and v.pos.distance_to(u.pos) <= p.radius:
			low = k
			best = v
	if best.is_empty():
		return
	u.dew_cd = float(p.every)
	best.ward = p.soak * sim.rank_power(u)
	best.ward_t = float(p.time)
	sim.events.append({"type": "dew", "id": u.id, "kind": u.kind, "pos": u.pos, "to": best.pos, "bug": best.id})
