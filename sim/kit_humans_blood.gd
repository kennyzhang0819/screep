extends RefCounted
## Blood price: units that pay health for what they do (`pays`, `twice`, and whoever stims), and those who gain by it: who hits harder the
## less he has left (`rage`), who heals for what others near him pay (`tithe`), and who does not fall at once (`stands`). Only fights of two
## sides know them (docs/units/kits.md).
## `sim` is the Squad; it is untyped because Squad preloads this file.

const D := preload("res://sim/squad_defs.gd")
const More := preload("res://sim/kit_humans_more.gd")
const TICKS := ["rage", "stands"] # the pack, passives and abilities `tick` is for
const DT := D.DT
const SPARE := 1.25 # times what it costs he must have left to pay for it


## False refuses a cast before anything is paid for it.
static func can_use(sim: RefCounted, u: Dictionary, a: Dictionary, _at: Vector2) -> bool:
	return not a.has("pays") or u.hp > a.pays * sim.rank_power(u) * SPARE


## Does a paid cast of one of this file's own abilities.
static func use(_sim: RefCounted, _u: Dictionary, _a: Dictionary, _at: Vector2, _power: float) -> void:
	pass


## Once a tick for every unit; `p` is its passive traits.
static func tick(sim: RefCounted, u: Dictionary, _s: Dictionary, p: Dictionary) -> void:
	if p.has("rage"):
		var now: float = p.rage.dmg * (1.0 - maxf(0.0, u.hp) / u.max_hp)
		if now != u.get("raged", 0.0):
			if not u.has("boon"):
				u.boon = {}
			u.boon.dmg = u.boon.get("dmg", 0.0) + now - u.get("raged", 0.0)
			u.raged = now
	if p.has("stands") and u.get("last_stand", -9) == sim.tick - 1 and u.hp < u.max_hp * p.stands.least:
		sim._hurt_squad(u, INF)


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


## A unit out of health. True when it lives on (its `hp` must then be above 0). One who `stands` does so once, for a while in which
## nothing hurts him, and falls after it unless he has been healed to a part of his health.
static func fallen(sim: RefCounted, u: Dictionary) -> bool:
	var p: Dictionary = D.stats(u.kind).get("passive", {}).get("stands", {})
	if p.is_empty() or not "rival" in sim or u.has("eaten") or u.has("sham") or u.has("last_stand"):
		return false
	u.last_stand = sim.tick + roundi(p.time * D.TICK_HZ)
	u.hp = 1.0
	sim.events.append({"type": "stand", "id": u.id, "kind": u.kind, "pos": u.pos})
	return true


## Chips a living unit pays as its round ends, on top of what carries over.
static func dues(_sim: RefCounted, _u: Dictionary) -> int:
	return 0


## Where the scripted player should cast `a` now and how much it is worth, as {at, worth}, or {} for not now.
static func advise(_sim: RefCounted, _u: Dictionary, _a: Dictionary) -> Dictionary:
	return {}


# --- what a side does with it (sim/clash_side.gd) ---

## `u` pays `n` health for something, and never the last of it. Whoever lives on that has it at once.
static func pay(sim: RefCounted, u: Dictionary, n: float) -> void:
	var paid: float = minf(n, u.hp - 1.0)
	if paid <= 0.0:
		return
	u.hp -= paid
	sim.events.append({"type": "pay", "id": u.id, "kind": u.kind, "pos": u.pos, "n": paid})
	for v: Dictionary in sim.units:
		if v.hp <= 0.0:
			continue
		var p: Dictionary = D.stats(v.kind).get("passive", {})
		if p.has("tithe") and v.pos.distance_to(u.pos) <= p.tithe.radius:
			v.hp = minf(v.max_hp, v.hp + paid * p.tithe.share)
		elif p.has("jolt") and v.pos.distance_to(u.pos) <= p.jolt.get("heeds", 0.0) and sim.tick >= v.get("jolt_at", 0):
			More._jolt(sim, v, sim.ustats(v), p.jolt)


## How much more a healer gives somebody by how little he has left.
static func hurry(s: Dictionary, x: Dictionary) -> float:
	var p: Dictionary = s.get("passive", {}).get("rushes", {})
	return 1.0 if p.is_empty() else 1.0 + p.more * (1.0 - maxf(0.0, x.hp) / x.max_hp)


## A part of what he heals stays on the healed as a shield.
static func swathe(sim: RefCounted, u: Dictionary, s: Dictionary, x: Dictionary, healed: float) -> void:
	var p: Dictionary = s.get("passive", {}).get("swathes", {})
	if not p.is_empty():
		x.ward = minf(p.most * sim.rank_power(u), (x.ward if x.ward_t > 0.0 else 0.0) + healed * p.share)
		x.ward_t = maxf(x.ward_t, p.time)
