extends RefCounted
## What pays off the longer a fight lasts: units that get stronger as it goes on (`rise`), huts that lay eggs (`lays`), who makes eggs
## come sooner (`warms`), beacons that call down structures (`calls`) and who looks after those (`upkeep`). Only fights of two sides know them (docs/units/kits.md).
## `sim` is the Squad; it is untyped because Squad preloads this file.

const D := preload("res://sim/squad_defs.gd")
const Eggs := preload("res://sim/kit_beasts_more.gd")
const TICKS := ["rise", "lays", "warms", "calls", "upkeep"] # the pack, passives and abilities `tick` is for
const DT := D.DT
const BESIDE := 1.2 # tiles between an egg before its hut and the next, to one side and then to the other
const GAP := 0.7 # and between them and the hut
const AGAIN := 0.1 # seconds until a structure that found no room tries once more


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
	if p.has("rise"):
		_rise(sim, u, p.rise)
	if p.has("warms"):
		sim.cosy = maxf(sim.cosy, p.warms.more) if sim.cosy_at == sim.tick else float(p.warms.more)
		sim.cosy_at = sim.tick
	if p.has("upkeep"):
		sim.upkeep = p.upkeep
		sim.kept_at = sim.tick
	if p.has("lays"):
		if not p.lays.get("walks", false):
			Eggs._sit(sim, u, s)
		_lay(sim, u, p.lays)
	if p.has("calls"):
		Eggs._sit(sim, u, s)
		_call(sim, u, p.calls)


## Once per blow, after the wind-up. True when it was handled here.
static func attack(_sim: RefCounted, _u: Dictionary, _s: Dictionary, _foe: Dictionary, _dmg: float) -> bool:
	return false


## A shot arriving; `target` is empty if its bug is gone.
static func landed(_sim: RefCounted, _shot: Dictionary, _target: Dictionary) -> void:
	pass


## Once a tick for every zone. True when the kind is this file's own (Squad then leaves it alone).
static func zone(sim: RefCounted, z: Dictionary) -> bool:
	match z.kind:
		"clutch":
			_drop_egg(sim, z)
			z.t = 0.0
		"pod":
			if z.t <= 0.0 and not _set_up(sim, z):
				z.t = AGAIN
		_:
			return false
	return true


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


# --- those that get stronger as the fight goes on ---

## How many steps one can rise.
static func steps(r: Dictionary) -> int:
	return roundi(r.most / r.step)


static func _rise(sim: RefCounted, u: Dictionary, r: Dictionary) -> void:
	if u.get("risen", 0) >= steps(r):
		return
	u.rise_t = u.get("rise_t", 0) + 1
	if u.rise_t < roundi(r.every / DT):
		return
	u.rise_t = 0
	step_up(sim, u, r)
	sim.events.append({"type": "rise", "id": u.id, "kind": u.kind, "pos": u.pos, "n": u.risen})


## One step more. Health that comes with it counts as part of the army's, or an army would grow by standing about.
static func step_up(sim: RefCounted, u: Dictionary, r: Dictionary) -> void:
	u.risen = u.get("risen", 0) + 1
	if not u.has("boon"):
		u.boon = {}
	if r.get("rate", false):
		u.boon.rate = u.boon.get("rate", 0.0) + r.step
	if r.get("dmg", false):
		u.boon.dmg = u.boon.get("dmg", 0.0) + r.step
	if r.get("hp", false):
		if u.risen == 1:
			u.rise_hp = sim.evened(u.max_hp * r.step)
		u.boon.hp = u.boon.get("hp", 0.0) + u.rise_hp
		u.max_hp += u.rise_hp
		u.hp += u.rise_hp
		if "whole" in sim and not u.has("expires"):
			sim.whole += u.rise_hp


# --- huts, and who lays as it `walks` ---

## An egg every so often, and with the last of them the hut falls in: it holds nobody up for ever. Whoever walks lays on, and behind him.
static func _lay(sim: RefCounted, u: Dictionary, p: Dictionary) -> void:
	if sim.bugs.is_empty() or sim.shut_off(u):
		return
	u.lay_t = u.get("lay_t", 0.0) + DT * (1.0 + sim.warmth())
	if u.lay_t < p.every:
		return
	u.lay_t = 0.0
	sim.zones.append({"kind": "clutch", "owner": u.id, "pos": u.pos, "radius": 0.5, "t": 1.0}) # laid with the zones: the unit list is being walked now


## Who is in it is settled as it is laid, so that one can see it.
static func _drop_egg(sim: RefCounted, z: Dictionary) -> void:
	var u: Dictionary = sim._unit(z.owner)
	if u.is_empty() or u.hp <= 0.0:
		return
	var s: Dictionary = sim.ustats(u)
	var p: Dictionary = s.passive.lays
	var n: int = u.get("laid", 0)
	u.laid = n + 1
	var walks: bool = p.get("walks", false)
	var at: Vector2 = sim.room_point(u.room, u.pos + Vector2(sim.ahead.x * (s.r + GAP) * (-1.0 if walks else 1.0), BESIDE * [0.0, -1.0, 1.0][n % 3]))
	var y: Dictionary = sim._add_like(u, p.kind, at, u.rank, u.room)
	for k: String in ["pos", "was", "last", "trod"]:
		y[k] = at
	y.expires = float(p.life)
	y.sown = u.id
	y.gone = true
	y.holds = sim.rng.randi_range(0, D.stats(p.kind).passive.egg.of.size() - 1) # a place in that list
	sim.events.append({"type": "laid", "id": y.id, "kind": u.kind, "pos": at, "by": u.id, "holds": y.holds})
	if u.laid >= int(p.n) and not walks:
		sim._hurt_squad(u, INF)


# --- beacons ---

## What comes down and where is settled when it is called, and shown until it lands: so far short of the nearest enemy.
static func _call(sim: RefCounted, u: Dictionary, p: Dictionary) -> void:
	if sim.bugs.is_empty() or sim.shut_off(u):
		return
	u.call_t = u.get("call_t", 0.0) + DT
	if u.call_t < p.every:
		return
	u.call_t = 0.0
	var foe := {}
	var bd := INF
	for b: Dictionary in sim.bugs:
		var d: float = b.pos.distance_squared_to(u.pos)
		if d < bd:
			bd = d
			foe = b
	var of: Array = p.of.keys()
	var what: String = of[sim.rng.randi_range(0, of.size() - 1)]
	var at: Vector2 = sim.room_point(u.room, foe.pos.move_toward(u.pos, p.of[what]))
	sim.zones.append({"kind": "pod", "holds": what, "owner": u.id, "pos": at, "radius": 0.7, "dmg": sim.rank_power(u), "t": float(p.fall), "time": float(p.fall), "lasts": float(p.life)})
	sim.events.append({"type": "beacon", "id": u.id, "kind": u.kind, "pos": at, "from": u.pos, "holds": what})


## It stands as one that a builder has set up, and counts with those. False if there is no room.
static func _set_up(sim: RefCounted, z: Dictionary) -> bool:
	var spot: Vector2i = sim._build_spot({}, z.pos)
	if spot.x < 0:
		return false
	var hp: float = D.TURRETS[z.holds].hp * z.dmg
	var t := {"id": sim._id(), "kind": z.holds, "pos": Vector2(spot) + Vector2(0.5, 0.5), "hp": hp, "max_hp": hp, "cd": 0.0, "life": z.lasts, "max_life": z.lasts,
		"aim": 0.0, "firing": false, "beam": Vector2.ZERO, "room": 0, "plinth": false, "owner": z.owner, "power": z.dmg}
	sim.turrets.append(t)
	sim._ids[t.id] = t
	sim.events.append({"type": "place", "id": t.id, "kind": t.kind, "pos": t.pos})
	if sim.has_method("keep_structures"):
		sim.keep_structures()
	return true
