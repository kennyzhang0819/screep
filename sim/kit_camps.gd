extends RefCounted
## The one rule each faction of enemies has (docs/enemy-design.md): `camp` of a land's `foes` in data/rounds/zombies.json, which every kind of it
## obeys. `sim` is its side (clash_side.gd).

const D := preload("res://sim/squad_defs.gd")
const DT := D.DT


## Once a tick, after the auras and before anybody moves.
static func work(sim: RefCounted) -> void:
	if sim.camp.has("cry"):
		_cry(sim, sim.camp.cry)
	if sim.camp.has("infect"):
		_infect(sim, sim.camp.infect)


## War Cry: every so often all of them are `wild` for a while, the sooner the more of `by` are alive. The clock starts with the first contact.
static func _cry(sim: RefCounted, c: Dictionary) -> void:
	for u: Dictionary in sim.units:
		if u.get("wild", 0.0) > 0.0:
			u.wild = maxf(0.0, u.wild - DT)
	if sim.marching:
		return
	var by := 0
	for u: Dictionary in sim.units:
		by += int(u.kind == c.by and u.hp > 0.0)
	sim.cry_in -= DT * (1.0 + c.sooner * by)
	if sim.cry_in > 0.0:
		return
	sim.cry_in += c.every
	var ids: Array = []
	for u: Dictionary in sim.units:
		if u.hp > 0.0:
			u.wild = float(c.time)
			ids.append(u.id)
	sim.events.append({"type": "cry", "ids": ids})


## Infection: whoever is light and falls to them gets up on their side a moment later, for a while.
static func _infect(sim: RefCounted, c: Dictionary) -> void:
	for x: Array in sim.rival.dead:
		if x[1] and x[3]:
			sim.husks.append({"kind": c.kind, "pos": sim.room_point(0, x[0]), "face": sim.ahead.angle(), "rank": 1, "bulk": 1.0, "t": float(c.time), "time": float(c.time), "hp": 1.0, "life": float(c.life)})


## Whether a fallen one can be infected: no machine or beast of the heavy kind, and no structure.
static func soft(kind: String) -> bool:
	var s := D.stats(kind)
	return s.weight == "light" and not s.get("passive", {}).has("building")
