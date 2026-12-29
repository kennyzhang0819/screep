extends RefCounted
## Humans of rounds only: units that are buildings themselves (`building`), and who makes the ground round all buildings safer (`shelter`).
## Only fights of two sides know them (docs/units/kits.md). `sim` is the Squad; it is untyped because Squad preloads this file.

const D := preload("res://sim/squad_defs.gd")
const Eggs := preload("res://sim/kit_beasts_more.gd")
const TICKS := ["building", "shelter"] # the pack, passives and abilities `tick` is for


## False refuses a cast before anything is paid for it.
static func can_use(_sim: RefCounted, _u: Dictionary, _a: Dictionary, _at: Vector2) -> bool:
	return true


## Does a paid cast of one of this file's own abilities.
static func use(_sim: RefCounted, _u: Dictionary, _a: Dictionary, _at: Vector2, _power: float) -> void:
	pass


## Once a tick for every unit; `p` is its passive traits.
static func tick(sim: RefCounted, u: Dictionary, s: Dictionary, p: Dictionary) -> void:
	if u.hp <= 0.0 or not "rival" in sim:
		return
	if p.has("building") and s.speed <= 0.0:
		Eggs._sit(sim, u, s)
	if p.has("shelter"):
		_shelter(sim, p.shelter)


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


## What is left of a bite on a unit, before its armor.
static func soften(_sim: RefCounted, _u: Dictionary, dmg: float, _from: Dictionary) -> float:
	return dmg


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


## Where every building of a side stands: what was set up, and units that are one.
static func buildings(sim: RefCounted) -> PackedVector2Array:
	var out := PackedVector2Array()
	for t: Dictionary in sim.turrets:
		if t.has("owner") and t.hp > 0.0:
			out.append(t.pos)
	for u: Dictionary in sim.units:
		if u.hp > 0.0 and D.stats(u.kind).get("passive", {}).has("building"):
			out.append(u.pos)
	return out


## Whoever of ours stands near one of them takes less, however many there are and however many shelter him.
static func _shelter(sim: RefCounted, p: Dictionary) -> void:
	if sim.sheltered_at == sim.tick:
		return
	sim.sheltered_at = sim.tick
	var at := buildings(sim)
	var far: float = p.radius * p.radius
	for u: Dictionary in sim.units:
		for b: Vector2 in at:
			if u.pos.distance_squared_to(b) <= far:
				u.aura_cut = maxf(u.aura_cut, p.cut)
				break
