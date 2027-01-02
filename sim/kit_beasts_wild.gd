extends RefCounted
## Beasts of rounds only: who eats the dead (`feasts`), hatches young out of them (`breeds`), or drags the enemy to its jaws (`drags`).
## Only fights of two sides know them (docs/units/kits.md). `sim` is the Squad; it is untyped because Squad preloads this file.

const D := preload("res://sim/squad_defs.gd")
const TICKS := ["drags"] # the pack, passives and abilities `tick` is for
const DT := D.DT
const CLOSE := 0.1 # tiles between it and whom it has dragged all the way


## False refuses a cast before anything is paid for it.
static func can_use(_sim: RefCounted, _u: Dictionary, _a: Dictionary, _at: Vector2) -> bool:
	return true


## Does a paid cast of one of this file's own abilities.
static func use(_sim: RefCounted, _u: Dictionary, _a: Dictionary, _at: Vector2, _power: float) -> void:
	pass


## Once a tick for every unit; `p` is its passive traits.
static func tick(sim: RefCounted, u: Dictionary, s: Dictionary, p: Dictionary) -> void:
	if p.has("drags") and u.hp > 0.0 and "rival" in sim and drags(sim, u):
		_drag(sim, u, s, p.drags)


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


# --- those who drag the enemy to them ---

## Whether one does so now: while it stands and fights.
static func drags(sim: RefCounted, u: Dictionary) -> bool:
	return u.target != -1 and not u.walking and not sim.silenced(u)


## Everybody on the ground round it comes nearer, armored ones slower. Whoever has dug in or anchored himself stays, and two do not pull harder than one.
static func _drag(sim: RefCounted, u: Dictionary, s: Dictionary, p: Dictionary) -> void:
	for b: Dictionary in sim.near(u.pos, p.radius):
		var x: Dictionary = b.body
		if not x.has("rank") or x.air or x.moded or sim.unbowed(x.kind) or b.get("lift", 0.0) > 0.0 or b.get("hauled", -1) == sim.tick or D.stats(x.kind).speed <= 0.0:
			continue
		var k: Dictionary = D.BUGS[b.kind]
		var gap: float = b.pos.distance_to(u.pos) - k.r - s.r - CLOSE
		if gap <= 0.0:
			continue
		b.hauled = sim.tick
		b.pos = sim._slide(b.pos, b.pos + (u.pos - b.pos).normalized() * minf(gap, p.pull * (p.heavy if k.weight == "heavy" else 1.0) * DT), k.r, true)


# --- those who live on the dead ---

## What became of `dead` ([place, whether it was of an army]), those of `ours` first: once a tick, before anybody moves.
static func after(sim: RefCounted, ours: Array, theirs: Array) -> void:
	if ours.is_empty() and theirs.is_empty():
		return
	var eaters: Array = []
	var breeders: Array = []
	for u: Dictionary in sim.units:
		var p: Dictionary = D.stats(u.kind).get("passive", {})
		if u.hp > 0.0 and not u.has("sham"):
			if p.has("feasts"):
				eaters.append(u)
			elif p.has("breeds"):
				breeders.append(u)
	for list: Array in [ours, theirs]:
		for x: Array in list:
			_feed(sim, eaters, x[0])
	for x: Array in ours:
		if x[1]:
			_breed(sim, breeders, x[0])


## The nearest who is in reach, of those who are in health and full grown the last.
static func _nearest(list: Array, at: Vector2, trait_of: String, spare: Callable) -> Dictionary:
	var best := {}
	var bd := INF
	for u: Dictionary in list:
		var d: float = u.pos.distance_to(at)
		if d <= D.stats(u.kind).passive[trait_of].radius and d < bd and not spare.call(u):
			bd = d
			best = u
	return best


## How often one can gain from it.
static func helpings(p: Dictionary) -> int:
	return roundi(p.most / p.dmg)


## One corpse feeds one of them: it heals, and hits harder from now on.
static func _feed(sim: RefCounted, eaters: Array, at: Vector2) -> void:
	var u := _nearest(eaters, at, "feasts", func(v: Dictionary) -> bool: return v.hp >= v.max_hp and v.get("ate", 0) >= helpings(D.stats(v.kind).passive.feasts))
	if u.is_empty():
		return
	var p: Dictionary = D.stats(u.kind).passive.feasts
	u.hp = minf(u.max_hp, u.hp + u.max_hp * p.heal)
	if u.get("ate", 0) < helpings(p):
		u.ate = u.get("ate", 0) + 1
		if not u.has("boon"):
			u.boon = {}
		u.boon.dmg = u.boon.get("dmg", 0.0) + p.dmg
	sim.events.append({"type": "feast", "id": u.id, "kind": u.kind, "pos": at, "to": u.pos})


## Young come out of one of ours, for the nearest who breeds them.
static func _breed(sim: RefCounted, breeders: Array, at: Vector2) -> void:
	var u := _nearest(breeders, at, "breeds", func(_v: Dictionary) -> bool: return false)
	if u.is_empty():
		return
	var p: Dictionary = D.stats(u.kind).passive.breeds
	for i in int(p.n):
		var y: Dictionary = sim._add_like(u, p.kind, at, u.rank, u.room)
		y.expires = float(p.life)
		sim._send_out(y)
	sim.events.append({"type": "hatch", "id": u.id, "kind": u.kind, "pos": at})
