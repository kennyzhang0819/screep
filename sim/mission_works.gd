extends RefCounted
## A commander's town: miners and pumps that bring in money, houses that send troops and bring in a little too, and heroes who come back. `sim` is his
## side of the match (mission.gd); it is untyped because that preloads this file.
## Buildings are bodies in `sim.turrets` with `of` (core, bunker, node or house), `wide` (their radius), `cells` (what they stand on)
## and `built` (0 to 1). They come up by themselves, behind their side's line. Those
## that were bought know what was `paid`. A house has `makes`, the kind it sends, and `done`, the seconds of the clock for the next one gone by. One of the
## Fence's has his `crew`, the outlaw it keeps: {kind, id, rank, xp, gear}.

const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const DT := D.DT


## The base, its first miners, and the hero of a commander who has one.
static func open(sim: RefCounted) -> void:
	var home: Dictionary = sim.plan.home
	sim.core = _raise(sim, sim.who.core.kind, sim.spot(home.core), 1.0)
	for at: Array in home.miners:
		var t := _raise(sim, sim.who.nodes.miner, sim.spot(at), 1.0)
		t.paid = M.NODES.miner.copper
	for at: Array in home.bunkers:
		_raise(sim, sim.who.bunker.kind, sim.spot(at), 1.0)
	sim._index()
	if sim.who.has("hero"):
		var u: Dictionary = sim._add_unit(sim.who.hero.kind, sim.spot(home.front), 1)
		sim.gang.append({"kind": u.kind, "id": u.id, "rank": 1, "back": 0.0})


static func _body(sim: RefCounted, kind: String, at: Vector2, hp: float) -> Dictionary:
	var t := {"id": sim._id(), "kind": kind, "pos": at, "hp": hp, "max_hp": hp, "cd": 0.0, "life": INF, "aim": sim.ahead.angle(), "firing": false, "beam": Vector2.ZERO, "room": 0, "built": 1.0, "sore": -999}
	sim.turrets.append(t)
	sim._ids[t.id] = t
	return t


## Puts a building on the ground, `built` of the way done.
static func _raise(sim: RefCounted, kind: String, at: Vector2, built: float) -> Dictionary:
	var e := M.setup(sim.who, kind)
	var cells: Rect2i = sim.footprint(at, e.wide)
	var t := _body(sim, kind, Vector2(cells.position) + Vector2(cells.size) / 2.0, e.hp)
	t.merge({"of": e.of, "cells": cells, "wide": float(e.r), "built": built, "time": float(e.get("time", 1.0)), "armor": 1.0 if e.of in ["node", "house"] else 4.0}, true)
	if e.of == "house":
		t.makes = first_of(sim, kind)
		t.done = 0.0
	if built < 1.0:
		t.hp = t.max_hp * 0.15
	sim._claim(cells, true)
	return t


static func tick(sim: RefCounted) -> void:
	for t: Dictionary in sim.turrets.duplicate():
		if t.has("cells") and t.built < 1.0:
			_grow(sim, t)
		elif t.has("makes"):
			_work(sim, t)
	_come_back(sim)
	_payday(sim)
	if sim.clock > M.LATE and not sim.holds:
		sim.core.hp -= M.DRAIN * (1.0 + (sim.clock - M.LATE) / M.WORSE) * DT
	if absf(sim.clock - M.LATE) < DT * 0.5:
		sim.events.append({"type": "late", "pos": sim.core.pos})


## The base has a gun, and so have its bunkers.
static func shoot(sim: RefCounted) -> void:
	for t: Dictionary in sim.turrets:
		if t.get("of", "") in ["core", "bunker"] and t.hp > 0.0:
			_fire(sim, t, sim.who.get("gun", M.CORE_GUN) if t.of == "core" else sim.who.get("tower_gun", M.BUNKER))


static func _fire(sim: RefCounted, t: Dictionary, g: Dictionary) -> void:
	t.cd -= DT
	if t.cd > 0.0:
		return
	var foe := {}
	var bd := INF
	for b: Dictionary in sim.near(t.pos, g.range):
		var d: float = b.pos.distance_squared_to(t.pos)
		if d < bd:
			bd = d
			foe = b
	if foe.is_empty():
		t.cd = 0.2
		return
	t.cd = 1.0 / g.rate
	t.aim = (foe.pos - t.pos).angle()
	sim.shots.append({"kind": "hive", "pos": t.pos, "from": t.pos, "to": foe.pos, "target": foe.id, "dmg": g.dmg, "splash": g.splash, "t": 0.0, "flight": maxf(0.15, foe.pos.distance_to(t.pos) / g.speed), "lob": false})
	sim.events.append({"type": "shoot", "id": t.id, "kind": "hive", "pos": t.pos, "dir": t.aim})


# --- money ---

## What a building adds to every payday: a miner or a pump its own, a house by what was paid for it.
static func pays(sim: RefCounted, t: Dictionary) -> int:
	match t.get("of", ""):
		"node":
			return M.setup(sim.who, t.kind).pays
		"house":
			return int(t.paid) / M.PER
	return 0


## What the next payday brings, by where it comes from: base, mines, houses, middle.
static func income(sim: RefCounted) -> Dictionary:
	var out := {"base": M.BASE, "mines": 0, "houses": 0, "middle": M.HOLD if sim.holds else 0}
	for t: Dictionary in standing(sim, "node"):
		out.mines += pays(sim, t)
	for t: Dictionary in standing(sim, "house"):
		out.houses += pays(sim, t)
	out.all = out.base + out.mines + out.houses + out.middle
	return out


static func earn(sim: RefCounted, n: int) -> void:
	sim.copper += n
	sim.earned += n


static func _payday(sim: RefCounted) -> void:
	sim.payday -= DT
	if sim.payday > 0.0:
		return
	sim.payday += M.PAYDAY
	sim.paydays += 1
	if sim.paydays % M.WAVE == 0:
		for u: Dictionary in sim.units:
			u.gone = true
		sim.events.append({"type": "wave", "pos": sim.spot(sim.plan.home.gather)})
	var n: int = income(sim).all
	earn(sim, n)
	sim.events.append({"type": "payday", "n": n, "pos": sim.core.pos})


## Seconds until the next wave sets out.
static func wave_in(sim: RefCounted) -> float:
	return sim.payday + (M.WAVE - 1 - sim.paydays % M.WAVE) * M.PAYDAY


## Copper for one of theirs that has fallen. The young, the borrowed and those that got up again are worth nothing.
static func bounty(sim: RefCounted, x: Dictionary) -> void:
	if sim.payday == INF: # a round has no money of its own
		return
	var n := 0
	if x.get("of", "") == "bunker":
		n = M.FALLEN
	elif x.has("rank") and not x.has("expires") and not x.has("relit"):
		n = roundi(float(M.roster(sim.rival.who, x.kind).get("every", 0.0)) * M.BOUNTY / M.litter(sim.rival.who, x.kind))
	if n > 0:
		earn(sim, n)
		sim.events.append({"type": "bounty", "n": n, "pos": x.pos})


# --- tiers ---

## Why the next tier cannot be had now: "" when it can, else copper or none.
static func bar_advance(sim: RefCounted) -> String:
	if sim.over() or not M.TIERS.has(sim.tier + 1):
		return "none"
	return "copper" if sim.copper < M.TIERS[sim.tier + 1] else ""


static func advance(sim: RefCounted) -> bool:
	if bar_advance(sim) != "":
		return false
	sim.tier += 1
	sim.copper -= M.TIERS[sim.tier]
	sim.events.append({"type": "tier", "n": sim.tier, "pos": sim.core.pos})
	return true


## Whether the houses may send this kind yet.
static func open_to(sim: RefCounted, kind: String) -> bool:
	return M.roster(sim.who, kind).tier <= sim.tier


## The first kind of a house that may be sent, or "" while there is none.
static func first_of(sim: RefCounted, house: String) -> String:
	for k: String in M.setup(sim.who, house).makes:
		if open_to(sim, k):
			return k
	return ""


## Every finished building of one sort: node or house.
static func standing(sim: RefCounted, of: String) -> Array:
	return sim.turrets.filter(func(t: Dictionary) -> bool: return t.get("of", "") == of and t.built >= 1.0 and t.hp > 0.0)


# --- houses ---

## Seconds a house takes for the next one of a kind.
static func every(sim: RefCounted, kind: String) -> float:
	return float(M.roster(sim.who, kind).every)


## How many more the army takes. The young and the borrowed do not count.
static func room(sim: RefCounted) -> int:
	return maxi(0, M.ARMY - sim.units.filter(func(u: Dictionary) -> bool: return not u.has("expires")).size())


## Whether a house has somebody ready whom the army has no room for.
static func waits(sim: RefCounted, t: Dictionary) -> bool:
	return t.done >= every(sim, t.makes)


## The clock of a house goes round and round, and every time somebody comes out.
static func _work(sim: RefCounted, t: Dictionary) -> void:
	var full := every(sim, t.makes)
	t.done = minf(full, t.done + DT)
	if t.done < full:
		return
	if sim.who.has("gang"):
		_keep(sim, t)
		t.done = 0.0
		return
	if room(sim) == 0:
		return
	t.done = 0.0
	for i in mini(room(sim), M.litter(sim.who, t.makes)):
		sim.sent_out(t, _send(sim, t, t.makes, t.get("level", 1), i))


## Somebody steps out of a building, on the side that faces the enemy.
static func _send(sim: RefCounted, t: Dictionary, kind: String, rank: int, n := 0) -> Dictionary:
	var door: Vector2 = sim.way_out(t.pos + sim.ahead * (t.wide + 0.6))
	var u: Dictionary = sim._add_unit(kind, sim.room_point(0, door + Vector2.from_angle(n * 2.4) * 0.45 * sqrt(n)), rank)
	sim.sent += 1
	sim.events.append({"type": "trained", "id": u.id, "kind": kind, "pos": door})
	return u


## Has a house send another kind. Its clock starts again, and an outlaw it kept goes home.
static func set_makes(sim: RefCounted, id: int, kind: String) -> bool:
	var t: Dictionary = sim.find(id)
	if sim.over() or not t.has("makes") or not kind in M.setup(sim.who, t.kind).makes or not open_to(sim, kind):
		return false
	sim.wants[t.kind] = kind
	if t.makes == kind:
		return true
	t.makes = kind
	t.done = 0.0
	if t.has("crew"):
		_dismiss(sim, t)
	return true


## The outlaw a house kept leaves for good.
static func _dismiss(sim: RefCounted, t: Dictionary) -> void:
	var u: Dictionary = sim._unit(t.crew.id)
	if not u.is_empty():
		sim.events.append({"type": "gone_home", "pos": u.pos})
		sim.units.erase(u)
		sim._ids.erase(u.id)
	t.erase("crew")


# --- outlaws, one to a house ---

## The clock of the Fence's house: whoever is not there comes, and whoever is learns.
static func _keep(sim: RefCounted, t: Dictionary) -> void:
	if not t.has("crew"):
		t.crew = {"kind": t.makes, "id": -1, "rank": 1, "xp": 0}
	var g: Dictionary = t.crew
	if sim._unit(g.id).is_empty():
		g.id = _send(sim, t, g.kind, g.rank).id
		equip(sim, g)
		return
	g.xp += 1
	if lesson(sim, g) > 0 and g.xp >= lesson(sim, g):
		g.xp = 0
		promote(sim, g)


## How many rounds of the clock an outlaw needs to the next rank or the gear, 0 when there is nothing left.
static func lesson(sim: RefCounted, g: Dictionary) -> int:
	return 0 if g.get("gear", false) else int(sim.who.gang.lessons[mini(g.rank, sim.who.ranks + 1) - 1])


## An outlaw goes up a rank, or once there are no more gets the gear that is only for him.
static func promote(sim: RefCounted, g: Dictionary) -> void:
	if g.is_empty():
		return
	if g.rank <= sim.who.ranks:
		rank_up(sim, g)
	else:
		g.gear = true
		equip(sim, g)


static func rank_up(sim: RefCounted, g: Dictionary) -> void:
	g.rank += 1
	var u: Dictionary = sim._unit(g.id)
	if u.is_empty():
		return
	var share: float = u.hp / u.max_hp
	u.rank = g.rank
	u.max_hp = sim.unit_stat(u, "hp")
	u.hp = maxf(share, 0.5) * u.max_hp
	sim.events.append({"type": "rank", "id": u.id, "kind": u.kind, "pos": u.pos})


## An outlaw takes up the gear that is only for them.
static func equip(sim: RefCounted, g: Dictionary) -> void:
	var u: Dictionary = sim._unit(g.id)
	if u.is_empty() or not g.get("gear", false):
		return
	var e: Dictionary = M.roster(sim.who, g.kind).gear
	if e.has("set"):
		u.form = D._merge(D.stats(u.kind), e.set)
	_boost(u, e.get("boon", {}))
	sim.events.append({"type": "rank", "id": u.id, "kind": u.kind, "pos": u.pos, "gear": e.name})


# --- heroes who come back ---

## A new body has what makes a hero one.
static func bless(sim: RefCounted, u: Dictionary) -> void:
	if sim.who.has("hero") and u.kind == sim.who.hero.kind:
		_boost(u, {"hp": D.stats(u.kind).hp * (sim.who.hero.hp - 1.0)})


static func _boost(u: Dictionary, by: Dictionary) -> void:
	if by.is_empty():
		return
	if not u.has("boon"):
		u.boon = {}
	for k: String in by:
		u.boon[k] = u.boon.get(k, 0.0) + by[k]
	if by.has("hp"):
		u.max_hp += by.hp
		u.hp = maxf(1.0, u.hp + by.hp)


## A hero goes up a rank once so many enemies have fallen.
static func grow_hero(sim: RefCounted) -> void:
	for g: Dictionary in sim.gang:
		var steps: Array = sim.who.hero.levels
		if g.rank <= steps.size() and sim.gathered >= steps[g.rank - 1]:
			rank_up(sim, g)


## Whichever hero fell this tick is on the way back.
static func count_losses(sim: RefCounted) -> void:
	for g: Dictionary in sim.gang:
		if g.id != -1 and sim._unit(g.id).is_empty():
			g.id = -1
			g.back = float(sim.who.hero.back)
			sim.events.append({"type": "fallen", "kind": g.kind, "pos": sim.core.pos})


static func _come_back(sim: RefCounted) -> void:
	for g: Dictionary in sim.gang:
		if g.id != -1:
			continue
		g.back -= DT
		if g.back <= 0.0:
			g.id = _send(sim, sim.core, g.kind, g.rank).id
			sim.events.append({"type": "back", "id": g.id, "kind": g.kind, "pos": sim.find(g.id).pos})


# --- building ---

## Whether something can be put on this cell: open floor on this side's own ground.
static func plot(sim: RefCounted, c: Vector2i) -> bool:
	return sim.own_ground(c) and sim._open_cell(c)


## Every cell something could be put on now.
static func plots(sim: RefCounted) -> Array:
	var out: Array = []
	for y in sim.size.y:
		for x in sim.size.x:
			if plot(sim, Vector2i(x, y)):
				out.append(Vector2i(x, y))
	return out


## Whether `kind` can stand with its middle at `at`.
static func fits(sim: RefCounted, kind: String, at: Vector2) -> bool:
	var e := M.setup(sim.who, kind)
	var cells: Rect2i = sim.footprint(at, e.wide)
	for y in range(cells.position.y, cells.end.y):
		for x in range(cells.position.x, cells.end.x):
			if not plot(sim, Vector2i(x, y)):
				return false
	return sim.near(Vector2(cells.position) + Vector2(cells.size) / 2.0, e.wide * 0.6).is_empty()


## Where a building asked for at `at` would go: there, or the nearest place within `far` that it fits; x is -1 when there
## is none.
static func site(sim: RefCounted, kind: String, at: Vector2, far := M.PLACE_SNAP) -> Vector2:
	var e: Dictionary = M.setup(sim.who, kind)
	for d: Vector2 in around(far):
		var cells: Rect2i = sim.footprint(at + d, e.wide)
		var p := Vector2(cells.position) + Vector2(cells.size) / 2.0
		if fits(sim, kind, p):
			return p
	return Vector2(-1, -1)


static var _rounds := {} # reach -> every whole step within it, the shortest first


static func around(far: float) -> Array:
	if not _rounds.has(far):
		var out: Array = []
		for y in range(-ceili(far), ceili(far) + 1):
			for x in range(-ceili(far), ceili(far) + 1):
				if Vector2(x, y).length() <= far:
					out.append(Vector2(x, y))
		out.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length_squared() < b.length_squared())
		_rounds[far] = out
	return _rounds[far]


## How many of a kind there are, those going up included.
static func count(sim: RefCounted, kind: String) -> int:
	return sim.turrets.filter(func(t: Dictionary) -> bool: return t.kind == kind).size()


## What a building costs now: every one there is of a kind makes the next one dearer.
static func cost(sim: RefCounted, kind: String) -> int:
	var e: Dictionary = M.setup(sim.who, kind)
	return e.copper + e.more * count(sim, kind)


## Why a kind cannot be set up now: "" when it can, else copper, most (there are as many as there can be), tier or none.
static func bar_place(sim: RefCounted, kind: String) -> String:
	var e: Dictionary = M.setup(sim.who, kind)
	if sim.over() or e.is_empty() or e.of in ["core", "bunker"]:
		return "none"
	if e.has("max") and count(sim, kind) >= e.max:
		return "most"
	if e.of == "house" and first_of(sim, kind) == "":
		return "tier"
	return "copper" if sim.copper < cost(sim, kind) else ""


## Sets up a building, which then comes up by itself: at `at` or close by, or with `exact` nowhere else.
static func place(sim: RefCounted, kind: String, at: Vector2, exact := false) -> bool:
	if bar_place(sim, kind) != "":
		return false
	var p := site(sim, kind, at, 0.0 if exact else M.PLACE_SNAP)
	if p.x < 0.0:
		return false
	var c := cost(sim, kind)
	sim.copper -= c
	var t := _raise(sim, kind, p, 0.0)
	t.paid = c
	if t.has("makes"):
		t.makes = sim.wants.get(kind, t.makes)
	sim.events.append({"type": "place", "id": t.id, "kind": kind, "pos": p})
	return true


## Comes up by itself.
static func _grow(sim: RefCounted, t: Dictionary) -> void:
	var more: float = minf(1.0 - t.built, DT / t.time)
	t.built = 1.0 if t.built + more > 0.9999 else t.built + more
	t.hp = minf(t.max_hp, t.hp + t.max_hp * 0.85 * more)
	if t.built >= 1.0:
		sim.events.append({"type": "built", "id": t.id, "kind": t.kind, "pos": t.pos})


## Takes down a building of ours for part of what it cost, or for all of it while it is not finished.
static func scrap(sim: RefCounted, id: int) -> bool:
	var t: Dictionary = sim.find(id)
	if sim.over() or not t.has("paid"):
		return false
	var share: float = M.SCRAP if t.built >= 1.0 else 1.0
	sim.copper += int(t.paid * share)
	raze(sim, t)
	sim.events.append({"type": "gone", "kind": t.kind, "pos": t.pos, "expired": true})
	return true


## Takes a building off the ground.
static func raze(sim: RefCounted, t: Dictionary) -> void:
	sim.turrets.erase(t)
	sim._ids.erase(t.id)
	sim._claim(t.cells, false)
