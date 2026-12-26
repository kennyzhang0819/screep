extends RefCounted
## The commander's town: what stands on the ground and what it does, what he knows, how troops come in, and outlaws who
## come back. `sim` is the Mission; it is untyped because Mission preloads this file.
## Buildings are bodies in `sim.turrets` with `of` (core, node, house, hall, gun or lantern), `wide` (their radius), `cells`
## (what they stand on) and `built` (0 to 1). They come up by themselves, on lit ground. A hall with a `ring` lifts what
## stands within it; what all rings round a body give it is in its `lift`, {more, rank}. A node has a `load` it fills. The core has
## the formation, see mission_slots.gd, a `rally`: where troops
## go, INF for the Lantern, and `rally_on`: the id of whom that follows, or -1.

const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const DT := D.DT


## The base, its first miners, the Lantern, and everybody the commander starts with.
static func open(sim: RefCounted) -> void:
	sim.turrets.clear()
	sim.units.clear()
	sim.bugs.clear()
	sim.known.clear()
	sim.gang.clear()
	sim.leaving.clear()
	var home: Dictionary = sim.plan.home
	sim.core = _raise(sim, sim.who.core.kind, sim._spot(home.core), 1.0)
	for id: String in sim.who.get("knows", []):
		sim.known[id] = 1
	var l: Dictionary = sim.plan.lantern
	sim.lantern = _body(sim, "lantern", sim._spot(sim.plan.road[0]), l.hp)
	sim.lantern.merge({"of": "lantern", "wide": float(l.r), "way": 0.0, "rests": false, "rolling": false, "docked": -1, "armor": 2.0, "was": sim.lantern.pos})
	for at: Array in home.miners:
		var t := _raise(sim, sim.who.nodes.copper, sim._spot(at), 1.0)
		t.paid = {"copper": M.NODES.copper.copper, "oil": 0}
	sim._index()
	var start: Dictionary = sim.who.start
	var front: Vector2 = sim._spot(home.rally)
	var n := 0
	for kind: String in start.units:
		for i in start.units[kind]:
			var u: Dictionary = sim._add_unit(kind, sim.room_point(0, front + Vector2.from_angle(n * 2.4) * 0.6 * sqrt(n)), 1)
			n += 1
			if sim.who.has("gang"):
				sim.gang.append({"kind": kind, "id": u.id, "rank": 1, "back": 0.0, "xp": 0.0})
	if sim.who.has("hero"):
		var u: Dictionary = sim._add_unit(sim.who.hero.kind, front, 1)
		sim.gang.append({"kind": u.kind, "id": u.id, "rank": 1, "back": 0.0, "hero": true})


static func _body(sim: RefCounted, kind: String, at: Vector2, hp: float) -> Dictionary:
	var t := {"id": sim._id(), "kind": kind, "pos": at, "hp": hp, "max_hp": hp, "cd": 0.0, "life": INF, "aim": 0.0, "firing": false, "beam": Vector2.ZERO, "room": 0, "built": 1.0, "sore": -999}
	sim.turrets.append(t)
	sim._ids[t.id] = t
	return t


## Puts a building on the ground, `built` of the way done.
static func _raise(sim: RefCounted, kind: String, at: Vector2, built: float) -> Dictionary:
	var e := M.setup(sim.who, kind)
	var cells: Rect2i = sim.footprint(at, e.wide)
	var t := _body(sim, kind, Vector2(cells.position) + Vector2(cells.size) / 2.0, e.get("hp", 300.0))
	t.merge({"of": e.of, "cells": cells, "wide": float(e.r), "built": built, "time": float(e.get("time", 1.0)), "armor": 4.0 if e.of == "core" else 1.0, "power": e.get("power", 1.0), "lift": {"more": 0.0, "rank": 0.0}}, true)
	if e.of == "core":
		t.rally = Vector2.INF
		t.rally_on = -1
	if e.of == "node":
		t.load = 0.0
	if e.has("unit"):
		t.unit = e.unit
	if built < 1.0:
		t.hp = t.max_hp * 0.15
	sim._claim(cells, true)
	return t


static func tick(sim: RefCounted) -> void:
	_follow(sim)
	for t: Dictionary in sim.turrets.duplicate():
		if t.has("cells") and t.built < 1.0:
			_grow(sim, t)
		elif t.has("load"):
			_dig(sim, t)
	_come_back(sim)
	var firm: float = -float(M.upgrade(sim.who, "entrench").get("after", 0.0))
	for u: Dictionary in sim.units:
		if u.has("bound"):
			_keep_up(sim, u)
		if sim.known.has("entrench"):
			u.firm = u.get("firm", firm) + DT if u.order.type == "hold" else firm # above 0 once it has dug in
		if u.has("boon"):
			if u.boon.has("regen"):
				u.hp = minf(u.max_hp, u.hp + u.boon.regen * DT)
			if u.boon.has("wit"):
				u.ab -= DT * u.boon.wit
				u.energy = minf(D.ENERGY.max, u.energy + D.ENERGY.regen * u.boon.wit * DT)


## The base has a gun of its own: enough for strays, not for a raid.
static func shoot(sim: RefCounted) -> void:
	var t: Dictionary = sim.core
	var g: Dictionary = M.CORE_GUN
	t.cd -= DT
	if t.cd > 0.0 or t.hp <= 0.0:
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


# --- miners and pumps ---

## What a node brings in a second, its rings counted.
static func yields(sim: RefCounted, t: Dictionary) -> float:
	var e: Dictionary = M.setup(sim.who, t.kind)
	return e.load / e.every * (1.0 + t.lift.more)


## What all of them bring in a second.
static func income(sim: RefCounted) -> Dictionary:
	var out := {"copper": 0.0, "oil": 0.0}
	for t: Dictionary in standing(sim, "node"):
		out[M.setup(sim.who, t.kind).digs] += yields(sim, t)
	return out


static func _dig(sim: RefCounted, t: Dictionary) -> void:
	var e: Dictionary = M.setup(sim.who, t.kind)
	t.load += yields(sim, t) * DT
	if t.load < e.load:
		return
	t.load -= e.load
	if e.digs == "copper":
		sim.copper += e.load
	else:
		sim.oil += e.load
	sim.mined[e.digs] += e.load
	sim.events.append({"type": "dug", "id": t.id, "pos": t.pos, "what": e.digs, "n": e.load})


# --- rings ---

## Every finished building of one sort: node, house, hall or gun.
static func standing(sim: RefCounted, of: String) -> Array:
	return sim.turrets.filter(func(t: Dictionary) -> bool: return t.get("of", "") == of and t.built >= 1.0 and t.hp > 0.0)


## Whether a body at `at` stands in the ring of a hall of this kind that stands at `hall`.
static func in_ring(sim: RefCounted, kind: String, hall: Vector2, at: Vector2) -> bool:
	return hall.distance_to(at) <= M.setup(sim.who, kind).ring.reach


## Works out again what the rings give to whom: whenever something has come up or gone.
static func relift(sim: RefCounted) -> void:
	var halls := standing(sim, "hall").filter(func(h: Dictionary) -> bool: return M.setup(sim.who, h.kind).has("ring"))
	for t: Dictionary in sim.turrets:
		if not t.has("lift"):
			continue
		t.lift = {"more": 0.0, "rank": 0.0}
		for h: Dictionary in halls:
			var ring: Dictionary = M.setup(sim.who, h.kind).ring
			if ring.on == t.of and in_ring(sim, h.kind, h.pos, t.pos):
				t.lift.more += ring.get("more", 0.0)
				t.lift.rank += ring.get("rank", 0.0)


# --- what the commander knows ---

## What a known upgrade gives under `key`, for every level of it.
static func gift(sim: RefCounted, id: String, key: String) -> float:
	return float(M.upgrade(sim.who, id).get(key, 0.0)) * sim.known.get(id, 0)


## What one level of an upgrade adds to a unit of `kind`, as Squad.boon reads it, with `regen` and `wit` (how much sooner
## its ability is ready) for `tick`.
static func _gives(up: Dictionary, kind: String) -> Dictionary:
	var out: Dictionary = up.get("all", {}).duplicate()
	for k: String in up.get("kinds", {}).get(kind, {}):
		out[k] = out.get(k, 0.0) + up.kinds[kind][k]
	if up.has("regen"):
		out.regen = up.regen
	return out


## A new body has everything known so far, and a hero what makes it one.
static func bless(sim: RefCounted, u: Dictionary) -> void:
	for id: String in sim.known:
		for i in sim.known[id]:
			_boost(u, _gives(M.upgrade(sim.who, id), u.kind))
	if sim.who.has("hero") and u.kind == sim.who.hero.kind:
		_boost(u, {"hp": D.stats(u.kind).hp * (sim.who.hero.hp - 1.0)})


static func _boost(u: Dictionary, by: Dictionary, times := 1) -> void:
	if by.is_empty():
		return
	if not u.has("boon"):
		u.boon = {}
	for k: String in by:
		u.boon[k] = u.boon.get(k, 0.0) + by[k] * times
	if by.has("hp"):
		u.max_hp += by.hp * times
		u.hp = maxf(1.0, u.hp + by.hp * times)


## A level more of an upgrade for everybody, or one less.
static func learn(sim: RefCounted, id: String, by := 1) -> void:
	sim.known[id] = sim.known.get(id, 0) + by
	for u: Dictionary in sim.all_units():
		_boost(u, _gives(M.upgrade(sim.who, id), u.kind), by)
	if sim.known[id] <= 0:
		sim.known.erase(id)


## What a building teaches comes with it, and goes when it does.
static func _teach(sim: RefCounted, t: Dictionary, by: int) -> void:
	if (by > 0) == t.get("taught", false):
		return
	t.taught = by > 0
	for id: String in M.setup(sim.who, t.kind).get("gives", []):
		learn(sim, id, by)


# --- outlaws and heroes who come back ---

static func outlaw(sim: RefCounted, kind: String) -> Dictionary:
	for g: Dictionary in sim.gang:
		if g.kind == kind:
			return g
	return {}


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


## How many slots a house opens, with the ring it stands in.
static func opens(sim: RefCounted, kind: String, more := 0.0) -> int:
	return int(M.setup(sim.who, kind).get("beds", 1) * (1.0 + more))


## Whoever of the gang fell this tick is on the way back.
static func count_losses(sim: RefCounted) -> void:
	for g: Dictionary in sim.gang:
		if g.id != -1 and sim._unit(g.id).is_empty() and not sim.away.any(func(a: Dictionary) -> bool: return a.unit.id == g.id):
			g.id = -1
			g.back = float(sim.who.get("hero", sim.who.get("gang", {})).back) if not sim.known.has("patch") else gift(sim, "patch", "back")
			sim.events.append({"type": "fallen", "kind": g.kind, "back": g.back, "pos": sim.core.pos})
	for t: Dictionary in [sim.core, sim.lantern]:
		t.hp = maxf(t.hp, 0.0)


static func _come_back(sim: RefCounted) -> void:
	for g: Dictionary in sim.gang:
		if g.id != -1:
			continue
		g.back -= DT
		if g.back > 0.0:
			continue
		var u: Dictionary = sim._add_unit(g.kind, _door(sim, sim.core), g.rank)
		g.id = u.id
		equip(sim, g)
		_to_front(sim, u)
		sim.events.append({"type": "back", "id": u.id, "kind": u.kind, "pos": u.pos})


# --- how troops come in ---

static func pay(sim: RefCounted, e: Dictionary) -> void:
	sim.copper -= e.get("copper", 0)
	sim.oil -= e.get("oil", 0)


## A wave of troops, [{kind, rank, power, from}]: down in pods at the rally point, or out of the door of the house `from`
## and to the front.
static func send_in(sim: RefCounted, comers: Array) -> void:
	if sim.who.get("pods", false):
		drop(sim, comers.map(func(c: Dictionary) -> String: return c.kind), pod_point(sim), 0.0, comers.map(func(c: Dictionary) -> int: return c.rank), true, comers.map(func(c: Dictionary) -> float: return c.get("power", 0.0)))
		return
	var out := {} # house -> [where its door is, how many came out of it]
	for c: Dictionary in comers:
		if not out.has(c.from):
			var t: Dictionary = sim.find(c.from)
			out[c.from] = [_door(sim, t if not t.is_empty() else sim.core), 0]
		var door: Array = out[c.from]
		_arrive(sim, sim._add_unit(c.kind, sim.room_point(0, door[0] + Vector2.from_angle(door[1] * 2.4) * 0.45 * sqrt(door[1])), c.rank), c.get("power", 0.0))
		door[1] += 1
	for from: int in out:
		sim.events.append({"type": "trained", "kind": comers[0].kind, "pos": out[from][0]})


static func _arrive(sim: RefCounted, u: Dictionary, power: float) -> void:
	strengthen(u, power)
	_to_front(sim, u)


## Harder to kill and harder hitting by this share, for the slot it came from.
static func strengthen(u: Dictionary, power: float) -> void:
	if power > 0.0:
		u.strong = power
		_boost(u, {"hp": u.max_hp * power, "dmg": power})


## Where troops go: a point, or after the body `on`, or after the Lantern with neither.
static func set_rally(sim: RefCounted, at := Vector2.INF, on := -1) -> void:
	sim.core.rally_on = on if on != sim.lantern.id and not sim.find(on).is_empty() else -1
	sim.core.rally = at if sim.core.rally_on == -1 else _beside(sim, sim.find(on))


## Where somebody bound for `x` goes: to a unit itself, before the door of a building.
static func _beside(sim: RefCounted, x: Dictionary) -> Vector2:
	return x.pos if x.has("rank") else _door(sim, x) if x.has("wide") else sim.way_out(x.pos + Vector2(0.2, 1.1))


## The rally point goes with whom it is on. When they fall it stays where that was.
static func _follow(sim: RefCounted) -> void:
	if sim.core.rally_on == -1:
		return
	var x: Dictionary = sim.find(sim.core.rally_on)
	if x.is_empty() or x.hp <= 0.0:
		sim.core.rally_on = -1
	elif x.has("rank"):
		sim.core.rally = x.pos


## Before a building, where there is a way out.
static func _door(sim: RefCounted, t: Dictionary) -> Vector2:
	return sim.way_out(t.pos + Vector2(0.2, t.wide + 0.6))


## Beside the Lantern, on the side it came from.
static func beside_lantern(sim: RefCounted) -> Vector2:
	var l: Dictionary = sim.lantern
	var back: Vector2 = sim.on_way(maxf(0.0, l.way - 3.5)) - l.pos
	return sim.room_point(0, l.pos + (back.limit_length(3.0) if l.way > 0.5 else (l.pos - sim.on_way(3.0)).limit_length(2.6)))


## Where new troops gather: the rally point, or beside the Lantern.
static func rally_point(sim: RefCounted) -> Vector2:
	return sim.core.rally if sim.core.rally != Vector2.INF else beside_lantern(sim)


## Where pods come down for it: there, or in the dark beside whatever light is nearest, to walk the rest.
static func pod_point(sim: RefCounted) -> Vector2:
	var at := rally_point(sim)
	if sim.lit(at, 1.5):
		return at
	var best := beside_lantern(sim)
	for l: Array in sim.lights():
		var edge: Vector2 = l[0] + (at - l[0]).limit_length(l[1] - 2.0)
		if edge.distance_squared_to(at) < best.distance_squared_to(at):
			best = edge
	return sim.way_out(best)


## Sent to the rally point, fighting on the way. `bound` for somebody (their id), it follows where they go.
static func _to_front(sim: RefCounted, u: Dictionary) -> void:
	sim.order([u.id], "attack_move", rally_point(sim))
	if sim.core.rally == Vector2.INF or sim.core.rally_on != -1:
		u.bound = sim.lantern.id if sim.core.rally == Vector2.INF else sim.core.rally_on


static func _keep_up(sim: RefCounted, u: Dictionary) -> void:
	var to: Dictionary = sim.find(u.bound)
	var near: float = 5.0 if u.bound == sim.lantern.id else 2.5
	if to.is_empty() or u.pos.distance_to(to.pos) < near or not u.order.type in ["attack_move", "stop"]:
		u.erase("bound")
	elif (sim.tick + u.id) % 15 == 0 and (u.order.type == "stop" or u.order.at.distance_to(to.pos) > near):
		var whom: int = u.bound
		sim.order([u.id], "attack_move", beside_lantern(sim) if whom == sim.lantern.id else _beside(sim, to))
		u.bound = whom


# --- pods ---

## Pods come down round `at` with these troops in them, who go again after `stay` seconds (0: never). `ranks` has a
## rank for each; none given, they are all of the first. Those `rolled` in a wave go on to the rally point, and `powers` is how much stronger each is.
static func drop(sim: RefCounted, kinds: Array, at: Vector2, stay: float, ranks: Array = [], rolled := false, powers: Array = []) -> void:
	var loads: Array = []
	for i in kinds.size():
		var one := [kinds[i], ranks[i] if i < ranks.size() else 1, powers[i] if i < powers.size() else 0.0]
		if D.stats(kinds[i]).r <= 0.55 and not loads.is_empty() and loads[-1].size() < M.POD_HOLDS and D.stats(loads[-1][0][0]).r <= 0.55:
			loads[-1].append(one)
		else:
			loads.append([one])
	for i in loads.size():
		var p: Vector2 = _landing(sim, at, i)
		sim.pods.append({"pos": p, "t": M.POD + i * 0.16, "time": M.POD, "units": loads[i], "stay": stay, "rolled": rolled})


## An open spot near `at` with a way out, that no other pod is coming down on.
static func _landing(sim: RefCounted, at: Vector2, n: int) -> Vector2:
	for i in range(n, n + 40):
		var p: Vector2 = at + Vector2.from_angle(i * 2.4) * 0.95 * sqrt(i)
		if sim._open_cell(Vector2i(p.floor())) and sim.pods.all(func(o: Dictionary) -> bool: return o.pos.distance_to(p) > 1.0) and p.distance_to(sim.lantern.pos) > 1.8 and sim.leads_out(Vector2i(p.floor())):
			return p
	return sim.way_out(at)


static func land(sim: RefCounted, pod: Dictionary) -> void:
	for i in pod.units.size():
		var p: Vector2 = pod.pos + Vector2.from_angle(i * 2.4) * 0.35 * sqrt(i)
		var u: Dictionary = sim._add_unit(pod.units[i][0], sim.room_point(0, p), pod.units[i][1])
		strengthen(u, pod.units[i][2])
		if pod.stay > 0.0:
			u.leaves = float(pod.stay)
			sim.leaving.append(u.id)
		u.order = sim._rest(u.pos)
		if pod.rolled and (sim.core.rally_on != -1 or u.pos.distance_to(rally_point(sim)) > 5.0):
			_to_front(sim, u)
	if sim.known.has("hot_pods"):
		var e: Dictionary = M.upgrade(sim.who, "hot_pods")
		for b: Dictionary in sim.near(pod.pos, e.radius):
			sim._hurt_bug(b, e.dmg)
			b.stun = maxf(b.stun, e.stun)
		sim.events.append({"type": "boom", "pos": pod.pos, "radius": float(e.radius), "kind": "pod"})
	sim.events.append({"type": "landed", "pos": pod.pos})


# --- building ---

## Whether something can be put on this cell: open level floor off the rails, and in the light.
static func plot(sim: RefCounted, c: Vector2i) -> bool:
	return _bare(sim, c) and sim.lit(Vector2(c) + Vector2(0.5, 0.5))


static func _bare(sim: RefCounted, c: Vector2i) -> bool:
	if not sim.inside(c) or not sim._open_cell(c) or sim.by_rail.has(c):
		return false
	var h: float = sim.heights[c.x + c.y * sim.size.x]
	return h == roundf(h)


## Every cell something could be put on now.
static func plots(sim: RefCounted) -> Array:
	var out := {}
	for l: Array in sim.lights():
		for y in range(floori(l[0].y - l[1]), ceili(l[0].y + l[1])):
			for x in range(floori(l[0].x - l[1]), ceili(l[0].x + l[1])):
				var c := Vector2i(x, y)
				if not out.has(c) and l[0].distance_to(Vector2(x + 0.5, y + 0.5)) <= l[1] and _bare(sim, c):
					out[c] = true
	return out.keys()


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
static func cost(sim: RefCounted, kind: String) -> Dictionary:
	var e: Dictionary = M.setup(sim.who, kind)
	return {"copper": e.copper + e.more * count(sim, kind), "oil": e.oil}


## Why a kind cannot be set up now: "" when it can, else copper, oil, most (there can be only one) or none.
static func bar_place(sim: RefCounted, kind: String) -> String:
	var e: Dictionary = M.setup(sim.who, kind)
	if sim.over() or e.is_empty() or e.of == "core":
		return "none"
	if e.has("max") and count(sim, kind) >= e.max:
		return "most"
	var c := cost(sim, kind)
	return "copper" if sim.copper < c.copper else "oil" if sim.oil < c.oil else ""


## Sets up a building, which then comes up by itself: at `at` or close by, or with `exact` nowhere else.
static func place(sim: RefCounted, kind: String, at: Vector2, exact := false) -> bool:
	if bar_place(sim, kind) != "":
		return false
	var p := site(sim, kind, at, 0.0 if exact else M.PLACE_SNAP)
	if p.x < 0.0:
		return false
	var c := cost(sim, kind)
	pay(sim, c)
	var t := _raise(sim, kind, p, 0.0)
	t.paid = c
	sim.events.append({"type": "place", "id": t.id, "kind": kind, "pos": p})
	return true


## Comes up by itself. What it turns into, when it does, takes its place.
static func _grow(sim: RefCounted, t: Dictionary) -> void:
	var more: float = minf(1.0 - t.built, DT / t.time)
	t.built = 1.0 if t.built + more > 0.9999 else t.built + more
	t.hp = minf(t.max_hp, t.hp + t.max_hp * 0.85 * more)
	if t.built < 1.0:
		return
	sim.events.append({"type": "built", "id": t.id, "kind": t.kind, "pos": t.pos})
	_teach(sim, t, 1)
	relift(sim)
	if t.has("unit"):
		raze(sim, t)
		var u: Dictionary = sim._add_unit(t.unit, t.pos, 1)
		u.pos = t.pos
		u.last = t.pos
		u.order = sim._rest(t.pos)
		if D.stats(t.unit).has("mode"):
			sim.set_mode(u.id, true)


## Takes down a building of ours for part of what it cost, or for all of it while it is not finished.
static func scrap(sim: RefCounted, id: int) -> bool:
	var t: Dictionary = sim.find(id)
	if sim.over() or not t.has("paid"):
		return false
	var share: float = M.SCRAP if t.built >= 1.0 else 1.0
	sim.copper += int(t.paid.copper * share)
	sim.oil += int(t.paid.oil * share)
	raze(sim, t)
	sim.events.append({"type": "gone", "kind": t.kind, "pos": t.pos, "expired": true})
	return true


## Takes a building off the ground.
static func raze(sim: RefCounted, t: Dictionary) -> void:
	_teach(sim, t, -1)
	sim.turrets.erase(t)
	sim._ids.erase(t.id)
	sim._claim(t.cells, false)
	relift(sim)
