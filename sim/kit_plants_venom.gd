extends RefCounted
## Poison: stacks on a body (`venom`), each of which takes 1 health a second, through armor and shields, until somebody heals it. Who gives it
## says so in its passives or its ability (`venom`), who hurts by it (`bursts`), is quicker for it (`reaps`) or passes it on as its bearer
## dies (`seeds`). Only fights of two sides know it (docs/units/kits.md).
## `sim` is the Squad; it is untyped because Squad preloads this file.

const D := preload("res://sim/squad_defs.gd")
const TICKS := ["reaps"] # the pack, passives and abilities `tick` is for
const DT := D.DT
const BITE := 1.0 # health a stack takes a second
const CURE := 0.1 # stacks that go with every health healed
const MARKED := 2.0 # times as many for whom an Ember Poppy has marked
const COUNT := 6 # ticks between two counts of who is poisoned


## False refuses a cast before anything is paid for it.
static func can_use(_sim: RefCounted, _u: Dictionary, _a: Dictionary, _at: Vector2) -> bool:
	return true


## Does a paid cast of one of this file's own abilities.
static func use(_sim: RefCounted, _u: Dictionary, _a: Dictionary, _at: Vector2, _power: float) -> void:
	pass


## Once a tick for every unit; `p` is its passive traits.
static func tick(sim: RefCounted, u: Dictionary, _s: Dictionary, p: Dictionary) -> void:
	if not p.has("reaps") or not "rival" in sim or (sim.tick + u.id) % COUNT != 0:
		return
	var n: int = mini(int(p.reaps.max), sim.rival.units.filter(func(x: Dictionary) -> bool: return x.hp > 0.0 and x.get("venom", 0.0) > 0.0).size())
	if n != u.get("reaped", 0):
		if not u.has("boon"):
			u.boon = {}
		u.boon.rate = u.boon.get("rate", 0.0) + (n - u.get("reaped", 0)) * p.reaps.rate
		u.reaped = n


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


# --- what a side does with it (sim/clash_side.gd) ---

## `n` stacks more for one of theirs, and a part of them for each he is tied to.
static func add(sim: RefCounted, b: Dictionary, n: float) -> void:
	var x: Dictionary = b.get("body", {})
	if n <= 0.0 or not x.has("rank") or x.hp <= 0.0:
		return
	for room: int in sim.embers:
		if sim.embers[room].get(b.id, [0.0, -9])[1] >= sim.tick - 1:
			n *= MARKED
	x.venom = x.get("venom", 0.0) + n
	if x.get("knot_to", -1) >= sim.rival.tick:
		for v: Dictionary in sim.rival.units:
			if v.id != x.id and v.hp > 0.0 and v.get("knot", -1) == x.knot and v.knot_to >= sim.rival.tick:
				v.venom = v.get("venom", 0.0) + n * x.knot_part


## All of it at once, `each` health a stack, and it is gone.
static func burst(sim: RefCounted, b: Dictionary, each: float) -> void:
	var x: Dictionary = b.get("body", {})
	if x.get("venom", 0.0) <= 0.0 or x.hp <= 0.0:
		return
	var n: float = x.venom
	x.venom = 0.0
	sim.events.append({"type": "venom", "pos": b.pos, "bug": b.id, "n": n})
	sim._hurt_bug(b, n * each, 1.0, true)


## Healing takes it off.
static func cure(x: Dictionary, healed: float) -> void:
	if x.get("venom", 0.0) > 0.0:
		x.venom = maxf(0.0, x.venom - healed * CURE)


## Once a tick: it works on all of ours, and that of theirs who have just died goes on to those near them, if somebody sees to it.
static func work(sim: RefCounted) -> void:
	for u: Dictionary in sim.units:
		if u.get("venom", 0.0) > 0.0 and u.hp > 0.0:
			var bite: float = u.venom * BITE * DT
			if bite >= u.hp:
				sim._hurt_squad(u, INF)
			else:
				u.hp -= bite
	for x: Array in sim.rival.dead:
		if x[2] > 0.0:
			_pass_on(sim, x[0], x[2])


static func _pass_on(sim: RefCounted, at: Vector2, n: float) -> void:
	var p := {}
	for u: Dictionary in sim.units:
		var got: Dictionary = D.stats(u.kind).get("passive", {}).get("seeds", {})
		if not got.is_empty() and u.hp > 0.0 and not u.has("sham") and u.pos.distance_to(at) <= got.radius:
			p = got
			break
	if p.is_empty():
		return
	var near: Array = sim.near(at, p.reach).filter(func(b: Dictionary) -> bool: return b.body.has("rank") and b.body.hp > 0.0)
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da: float = a.pos.distance_squared_to(at)
		var db: float = b.pos.distance_squared_to(at)
		return da < db if da != db else a.id < b.id)
	near = near.slice(0, int(p.n))
	for b: Dictionary in near:
		add(sim, b, n * p.part)
	if not near.is_empty():
		sim.events.append({"type": "seeds", "pos": at, "to": near.map(func(b: Dictionary) -> Vector2: return b.pos)})
