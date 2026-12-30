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
	if sim.camp.has("scorch"):
		_scorch(sim, sim.camp.scorch)
	if sim.camp.has("tide"):
		_tide(sim, sim.camp.tide)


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


## Scorched ground: it burns where one of them falls, and every `every` seconds under whoever is in their fire.
static func _scorch(sim: RefCounted, c: Dictionary) -> void:
	for x: Array in sim.dead:
		if x[1]:
			_burn(sim, c, x[0])
	var turn := int(c.every * D.TICK_HZ)
	for u: Dictionary in sim.units:
		if (sim.tick + u.id) % turn != 0 or u.hp <= 0.0 or u.walking or u.target == -1 or not D.stats(u.kind).get("fire", false):
			continue
		var b: Dictionary = sim.find(u.target)
		if not b.is_empty() and b.hp > 0.0 and b.pos.distance_to(u.pos) <= D.stats(u.kind).range + D.stats(u.kind).r + D.BUGS[b.kind].r:
			_burn(sim, c, b.pos)


## Fires do not add up: one that would lie over another only feeds it.
static func _burn(sim: RefCounted, c: Dictionary, at: Vector2) -> void:
	for z: Dictionary in sim.zones:
		if z.has("camp") and z.pos.distance_to(at) < c.radius:
			z.t = maxf(z.t, c.time)
			return
	sim.zones.append({"kind": "napalm", "camp": true, "pos": at, "radius": float(c.radius), "dps": float(c.dps), "dmg": 0.0, "edge": {}, "t": float(c.time), "stun": 0.0, "low": true})


## Tide: every so often a wave from their side pushes back who is light and stands on the ground, and heals them.
static func _tide(sim: RefCounted, c: Dictionary) -> void:
	if sim.marching:
		return
	sim.tide_in -= DT
	if sim.tide_in > 0.0:
		return
	sim.tide_in += c.every
	sim.events.append({"type": "tide"})
	for b: Dictionary in sim.bugs:
		var s: Dictionary = D.BUGS[b.kind]
		if b.hp > 0.0 and s.weight == "light" and not s.get("air", false) and s.speed > 0.0 and b.body.has("rank") and not b.body.moded and b.get("lift", 0.0) <= 0.0:
			sim.fling(b, b.pos + sim.ahead * float(c.push))
	for u: Dictionary in sim.units:
		if u.hp > 0.0:
			u.hp = minf(u.max_hp, u.hp + u.max_hp * c.heal)


## One of theirs, `b`, has been hit. Frost: a stack more, not more often than every `gap` seconds, and at `most` it freezes. Curse: whoever has
## killed one of the cursed kind deals less damage for the rest of the fight; ours is `by`, who did it.
static func struck(sim: RefCounted, b: Dictionary, by: int) -> void:
	var x: Dictionary = b.body
	if not x.has("rank"):
		return
	if x.hp > 0.0:
		if not sim.camp.has("frost") or sim.tick < x.get("frost_at", -999):
			return
		var c: Dictionary = sim.camp.frost
		x.frost_at = sim.tick + int(c.gap * D.TICK_HZ)
		x.frost = x.get("frost", 0.0) + 1.0
		if x.frost >= c.most:
			x.frost = 0.0
			x.frost_at = sim.tick + int(c.rest * D.TICK_HZ)
			b.stun = maxf(b.stun, c.time)
			sim.events.append({"type": "freeze", "bug": b.id, "kind": b.kind, "pos": b.pos, "time": float(c.time)})
		return
	if by == -1 or x.has("expires") or not sim.rival.camp.has("curse"):
		return
	var u: Dictionary = sim._unit(by)
	if not u.is_empty() and u.hp > 0.0:
		u.curse = mini(int(sim.rival.camp.curse.most), u.get("curse", 0) + 1)
		sim.events.append({"type": "curse", "id": u.id, "kind": b.kind, "pos": b.pos, "to": u.pos})


## What is left of a stat of `u` under what the other side's rule has done to him.
static func dulled(sim: RefCounted, u: Dictionary, key: String, x: float) -> float:
	if key == "dmg" and u.get("curse", 0) > 0 and sim.rival.camp.has("curse"):
		return x * (1.0 - sim.rival.camp.curse.less * u.curse)
	if key == "rate" and u.get("frost", 0.0) > 0.0 and sim.rival.camp.has("frost"):
		return x * (1.0 - sim.rival.camp.frost.less * u.frost)
	return x


## Healing takes frost off.
static func thaw(sim: RefCounted, u: Dictionary, healed: float) -> void:
	if u.get("frost", 0.0) > 0.0 and sim.rival.camp.has("frost"):
		u.frost = maxf(0.0, u.frost - healed * sim.rival.camp.frost.cure)


## Whether a fallen one can be infected: no machine or beast of the heavy kind, and no structure.
static func soft(kind: String) -> bool:
	var s := D.stats(kind)
	return s.weight == "light" and not s.get("passive", {}).has("building")
