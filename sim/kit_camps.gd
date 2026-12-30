extends RefCounted
## The one rule each faction of enemies has (docs/enemy-design.md): `camp` of a land's `foes` in data/rounds/zombies.json, which every kind of it
## obeys. It lives in the units and their hits, never in the land. `sim` is its side (clash_side.gd).

const D := preload("res://sim/squad_defs.gd")
const DT := D.DT


## Once a tick, after the auras and before anybody moves.
static func work(sim: RefCounted) -> void:
	if sim.camp.has("cry"):
		_cry(sim, sim.camp.cry)
	if sim.camp.has("infect"):
		_infect(sim, sim.camp.infect)
	if sim.camp.has("bubble"):
		_blow(sim)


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


## Bubbles: a new one grows once the time of the last (`pop`) is over. Who `renews` gives all of them one the first time he is so low.
static func _blow(sim: RefCounted) -> void:
	for u: Dictionary in sim.units:
		if not u.get("film", false):
			u.pop = u.get("pop", 0.0) - DT
			u.film = u.pop <= 0.0
	for u: Dictionary in sim.units:
		var at: float = D.stats(u.kind).get("passive", {}).get("renews", 0.0)
		if at > 0.0 and u.hp > 0.0 and u.hp <= u.max_hp * at and not u.has("renewed"):
			u.renewed = true
			for v: Dictionary in sim.units:
				v.film = true
			sim.events.append({"type": "renew", "id": u.id, "pos": u.pos})


## Whether a bubble takes a whole hit on one of theirs, and bursts. What hurts all the time (`over` a tick) goes through.
static func bursts(sim: RefCounted, b: Dictionary, over: float) -> bool:
	var x: Dictionary = b.get("body", {})
	if over < 1.0 or not sim.rival.camp.has("bubble") or not x.get("film", false) or b.hp <= 0.0 or x.hp <= 0.0:
		return false
	x.film = false
	x.pop = float(sim.rival.camp.bubble.every)
	sim.events.append({"type": "pop", "bug": b.id, "pos": b.pos})
	return true


## Ignite, for the side that burns: whoever is alight loses health, armor or not, and one who dies of it or with it sets the nearest within `jump`
## tiles alight who is not yet.
static func burn(sim: RefCounted, c: Dictionary) -> void:
	for x: Array in sim.dead:
		if not x[4]:
			continue
		var next := {}
		for u: Dictionary in sim.units:
			var d: float = u.pos.distance_to(x[0])
			if u.hp > 0.0 and u.get("alight", 0.0) <= 0.0 and d <= c.jump and (next.is_empty() or d < next.pos.distance_to(x[0])):
				next = u
		if not next.is_empty():
			next.alight = float(c.time)
			sim.events.append({"type": "kindle", "id": next.id, "pos": x[0], "to": next.pos})
	for u: Dictionary in sim.units:
		if u.get("alight", 0.0) > 0.0 and u.hp > 0.0:
			sim._hurt_squad(u, c.dps * DT, {}, true)
			if u.hp > 0.0:
				u.alight = maxf(0.0, u.alight - DT)


## One of theirs, `b`, has been hit. Ignite: he burns, from the start again. Frost: a stack more, not more often than every `gap` seconds, and at `most` it freezes. Curse: whoever has
## killed one of the cursed kind deals less damage for the rest of the fight; ours is `by`, who did it.
static func struck(sim: RefCounted, b: Dictionary, by: int) -> void:
	var x: Dictionary = b.body
	if not x.has("rank"):
		return
	if x.hp > 0.0:
		if sim.camp.has("ignite"):
			x.alight = float(sim.camp.ignite.time)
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
