extends RefCounted
## The commander's works: workers and what they mine, buildings, training, upgrades, and outlaws who come back.
## `sim` is the Mission; it is untyped because Mission preloads this file.
## A worker at work has `job`: {do: mine, build or mend, ...}. Buildings are bodies in `sim.turrets` with `of`
## (core, works, lab, gun or lantern), `wide` (their radius), `cells` (what they stand on) and `built` (0 to 1).
## A core, a works and a lab each have a `queue` of their own, worked off one after another: {kind: whom it trains}
## or {study: which upgrade}, with t, time, chips and oil. A core and a works have a `rally`, INF for none.

const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const DT := D.DT
const TOUCH := 0.55 # how far past touching a worker reaches
const STAND := 0.92 # tiles from the middle of a seam to whoever digs at it


## The base, its first building, the Lantern, and everybody the commander starts with.
static func open(sim: RefCounted) -> void:
	sim.turrets.clear()
	sim.units.clear()
	sim.bugs.clear()
	sim.known.clear()
	sim.gang.clear()
	sim.leaving.clear()
	var home: Dictionary = sim.plan.home
	sim.core = _raise(sim, sim.who.core.kind, sim._spot(home.core), 1.0)
	_raise(sim, sim.who.works.kind, sim._spot(home.works), 1.0)
	var l: Dictionary = sim.plan.lantern
	sim.lantern = _body(sim, "lantern", sim._spot(sim.plan.road[0]), l.hp)
	sim.lantern.merge({"of": "lantern", "wide": float(l.r), "way": 0.0, "held": true, "rests": false, "rolling": false, "docked": -1, "armor": 2.0, "was": sim.lantern.pos})
	sim._index()
	var at: Vector2 = sim.core.pos
	var start: Dictionary = sim.who.start
	for i in start.workers:
		var u: Dictionary = sim._add_unit(sim.who.worker.kind, at + Vector2.from_angle(i * TAU / start.workers) * 2.4, 1)
		if i < start.pumping:
			mine(sim, [u.id], _nearest_seam(sim, at, "oil").id)
		else:
			find_work(sim, u)
	var front: Vector2 = sim._spot(home.rally)
	var n := 0
	for kind: String in start.units:
		for i in start.units[kind]:
			var u: Dictionary = sim._add_unit(kind, sim.room_point(0, front + Vector2.from_angle(n * 2.4) * 0.6 * sqrt(n)), 1)
			n += 1
			if sim.who.has("gang"):
				sim.gang.append({"kind": kind, "id": u.id, "rank": 1, "back": 0.0})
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
	t.merge({"of": e.of, "cells": cells, "built": built, "time": float(e.get("time", 1.0)), "armor": 4.0 if e.of == "core" else 1.0, "power": e.get("power", 1.0), "seat": {"core": 3, "works": 2, "lab": 2}.get(e.of, 1)}, true)
	if e.of != "gun":
		t.wide = float(e.r)
		t.queue = []
	if e.of in ["core", "works"]:
		t.rally = Vector2.INF
		t.rally_seam = -1 # a seam new workers are sent to
	if e.has("unit"):
		t.unit = e.unit
	if built < 1.0:
		t.hp = t.max_hp * 0.15
	sim._claim(cells, true)
	return t


static func tick(sim: RefCounted) -> void:
	for t: Dictionary in sim.turrets.duplicate():
		if t.has("cells"):
			if t.built < 1.0:
				_grow(sim, t)
			elif not t.get("queue", []).is_empty():
				_work_off(sim, t)
	_come_back(sim)
	var firm: float = -float(M.upgrade(sim.who, "entrench").get("after", 0.0))
	for u: Dictionary in sim.units.duplicate():
		if u.has("job"):
			_work(sim, u)
		elif u.kind == sim.who.worker.kind:
			_look_round(sim, u)
		elif u.has("bound"):
			_keep_up(sim, u)
		if sim.known.has("entrench"):
			u.firm = u.get("firm", firm) + DT if u.order.type == "hold" else firm # above 0 once it has dug in
		if u.has("boon") and u.boon.has("regen"):
			u.hp = minf(u.max_hp, u.hp + u.boon.regen * DT)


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


# --- upgrades ---

## What a known upgrade gives under `key`, 0 while it is unknown.
static func gift(sim: RefCounted, id: String, key: String) -> float:
	return float(M.upgrade(sim.who, id).get(key, 0.0)) if sim.known.has(id) else 0.0


## What one level of an upgrade adds to a unit of `kind`, as Squad.boon reads it.
static func _gives(sim: RefCounted, up: Dictionary, kind: String) -> Dictionary:
	if kind == sim.who.worker.kind:
		return {}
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
			_boost(u, _gives(sim, M.upgrade(sim.who, id), u.kind))
	if sim.who.has("hero") and u.kind == sim.who.hero.kind:
		_boost(u, {"hp": D.stats(u.kind).hp * (sim.who.hero.hp - 1.0)})
		_shape_hero(sim, u)


static func _boost(u: Dictionary, by: Dictionary) -> void:
	if by.is_empty():
		return
	if not u.has("boon"):
		u.boon = {}
	for k: String in by:
		u.boon[k] = u.boon.get(k, 0.0) + by[k]
	if by.has("hp"):
		u.max_hp += by.hp
		u.hp += by.hp


## The hero's stats with what the upgrades change in his traits.
static func _shape_hero(sim: RefCounted, u: Dictionary) -> void:
	if sim.known.has("flock"):
		u.form = D._merge(D.stats(u.kind), {"passive": {"herd": M.upgrade(sim.who, "flock").herd}})


## What the next level of an upgrade costs, or {} when there is none.
static func next_level(sim: RefCounted, id: String) -> Dictionary:
	if id.begins_with("rank:"):
		var g := outlaw(sim, id.substr(5))
		if g.is_empty():
			return {}
		return sim.who.ranks[g.rank - 1] if g.rank <= sim.who.ranks.size() else {} if g.get("gear", false) else sim.who.gear
	var levels: Array = M.upgrade(sim.who, id).get("levels", [])
	var have: int = sim.known.get(id, 0)
	return levels[have] if have < levels.size() else {}


## Whether an upgrade is on order in any lab.
static func studying(sim: RefCounted, id: String) -> bool:
	return sim.turrets.any(func(t: Dictionary) -> bool: return t.get("queue", []).any(func(q: Dictionary) -> bool: return q.get("study", "") == id))


static func can_pay(sim: RefCounted, e: Dictionary) -> bool:
	return sim.chips >= e.get("chips", 0) and sim.oil >= e.get("oil", 0)


static func _pay(sim: RefCounted, e: Dictionary) -> void:
	sim.chips -= e.get("chips", 0)
	sim.oil -= e.get("oil", 0)


## Everything lab `t` can study: the ids of upgrades, and "rank:" with the kind of every outlaw hired.
static func studies(sim: RefCounted) -> Array:
	var out: Array = sim.gang.map(func(g: Dictionary) -> String: return "rank:" + g.kind) if sim.who.has("gang") else []
	return out + sim.who.upgrades.map(func(u: Dictionary) -> String: return u.id)


## Why lab `t` cannot take up an upgrade now: "" when it can, else none, done, busy, room, chips or oil.
static func bar_study(sim: RefCounted, t: Dictionary, id: String) -> String:
	if sim.over() or t.get("of", "") != "lab" or t.built < 1.0 or t.hp <= 0.0:
		return "none"
	var next := next_level(sim, id)
	if next.is_empty():
		return "done"
	if studying(sim, id):
		return "busy"
	return "room" if t.queue.size() >= M.QUEUE else "chips" if sim.chips < next.chips else "oil" if sim.oil < next.get("oil", 0) else ""


## Orders an upgrade in a lab, or a promotion ("rank:" and the outlaw's kind).
static func research(sim: RefCounted, body: int, id: String) -> bool:
	var t: Dictionary = sim.find(body)
	if bar_study(sim, t, id) != "":
		return false
	var next := next_level(sim, id)
	_pay(sim, next)
	t.queue.append({"study": id, "t": 0.0, "time": float(next.time), "chips": next.chips, "oil": next.get("oil", 0)})
	return true


static func _learn(sim: RefCounted, t: Dictionary, id: String) -> void:
	sim.events.append({"type": "learned", "id": id, "pos": t.pos})
	if id.begins_with("rank:"):
		var g := outlaw(sim, id.substr(5))
		if g.is_empty():
			return
		if g.rank <= sim.who.ranks.size():
			rank_up(sim, g)
		else:
			g.gear = true
			equip(sim, g)
		return
	sim.known[id] = sim.known.get(id, 0) + 1
	for u: Dictionary in sim.all_units():
		_boost(u, _gives(sim, M.upgrade(sim.who, id), u.kind))
		if sim.who.has("hero") and u.kind == sim.who.hero.kind:
			_shape_hero(sim, u)


# --- outlaws and heroes who come back ---

static func outlaw(sim: RefCounted, kind: String) -> Dictionary:
	for g: Dictionary in sim.gang:
		if g.kind == kind:
			return g
	return {}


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


## Outlaws the tavern has room for by now, and when the next place opens (INF when all have).
static func slots(sim: RefCounted) -> int:
	return sim.who.gang.slots.filter(func(at: int) -> bool: return sim.clock >= at).size()


static func next_slot(sim: RefCounted) -> float:
	for at: int in sim.who.gang.slots:
		if sim.clock < at:
			return at - sim.clock
	return INF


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
		var home := makers(sim, "works")
		var from: Dictionary = home[0] if not home.is_empty() else sim.core
		var u: Dictionary = sim._add_unit(g.kind, _door(sim, from), g.rank)
		g.id = u.id
		equip(sim, g)
		_to_front(sim, u, from)
		sim.events.append({"type": "back", "id": u.id, "kind": u.kind, "pos": u.pos})


# --- training ---

## The finished buildings of one sort (core, works, lab).
static func makers(sim: RefCounted, of: String) -> Array:
	return sim.turrets.filter(func(t: Dictionary) -> bool: return t.get("of", "") == of and t.built >= 1.0 and t.hp > 0.0)


## Whom building `t` trains: a core workers, a works the roster, anything else nobody.
static func trains(sim: RefCounted, t: Dictionary) -> Array:
	match t.get("of", ""):
		"core": return [sim.who.worker.kind]
		"works": return sim.who.roster.map(func(r: Dictionary) -> String: return r.kind)
	return []


## Seconds until everything on order in building `t` is done.
static func wait(t: Dictionary) -> float:
	return t.queue.reduce(func(sum: float, q: Dictionary) -> float: return sum + q.time - q.t, 0.0)


## Of the buildings `ids`, the one of sort `of` with room that would get to a new order first; {} when none has room.
static func quickest(sim: RefCounted, ids: Array, of: String) -> Dictionary:
	var best := {}
	for t: Dictionary in makers(sim, of):
		if t.id in ids and t.queue.size() < M.QUEUE and (best.is_empty() or wait(t) < wait(best)):
			best = t
	return best


## How many of a kind are on order.
static func ordered(sim: RefCounted, kind: String) -> int:
	var n := 0
	for t: Dictionary in sim.turrets:
		for q: Dictionary in t.get("queue", []):
			n += int(q.get("kind", "") == kind)
	return n


## Why building `t` cannot train a kind now: "" when it can, else chips, oil, room (a full queue), one (outlaws
## are), slots (no place for another outlaw yet) or none.
static func bar_train(sim: RefCounted, t: Dictionary, kind: String) -> String:
	if sim.over() or not kind in trains(sim, t) or t.built < 1.0 or t.hp <= 0.0:
		return "none"
	var e: Dictionary = price(sim, kind)
	if t.of == "works" and sim.who.has("gang"):
		if not outlaw(sim, kind).is_empty() or ordered(sim, kind) > 0:
			return "one"
		var coming := 0
		for w: Dictionary in makers(sim, "works"):
			coming += w.queue.size()
		if sim.gang.size() + coming >= slots(sim):
			return "slots"
	return "room" if t.queue.size() >= M.QUEUE else "chips" if sim.chips < e.chips else "oil" if sim.oil < e.get("oil", 0) else ""


## The entry of a worker or a troop: chips, oil, time, n.
static func price(sim: RefCounted, kind: String) -> Dictionary:
	return sim.who.worker if kind == sim.who.worker.kind else M.roster(sim.who, kind)


## Orders one lot of a kind in a building.
static func train(sim: RefCounted, body: int, kind: String) -> bool:
	var t: Dictionary = sim.find(body)
	if bar_train(sim, t, kind) != "":
		return false
	var e := price(sim, kind)
	_pay(sim, e)
	t.queue.append({"kind": kind, "t": 0.0, "time": float(e.time), "chips": e.chips, "oil": e.get("oil", 0)})
	return true


## Takes an order back, for all it cost.
static func cancel(sim: RefCounted, body: int, i: int) -> bool:
	var list: Array = sim.find(body).get("queue", [])
	if i < 0 or i >= list.size():
		return false
	var q: Dictionary = list.pop_at(i)
	sim.chips += q.chips
	sim.oil += q.oil
	return true


static func _work_off(sim: RefCounted, t: Dictionary) -> void:
	var q: Dictionary = t.queue[0]
	q.t += DT
	if q.t < q.time:
		return
	t.queue.pop_front()
	if q.has("study"):
		_learn(sim, t, q.study)
	elif t.of == "core":
		_hatch(sim, t, q.kind)
	else:
		_breed(sim, t, q.kind)


static func _breed(sim: RefCounted, t: Dictionary, kind: String) -> void:
	var n: int = M.roster(sim.who, kind).get("n", 1)
	for id: String in sim.known:
		n += int(M.upgrade(sim.who, id).get("litter", {}).get(kind, 0))
	if sim.who.has("gang"):
		sim.gang.append({"kind": kind, "id": -1, "rank": 1, "back": 0.0})
		return # he walks out of the door in _come_back
	if sim.who.works.get("pods", false):
		var kinds: Array = []
		kinds.resize(n)
		kinds.fill(kind)
		drop(sim, kinds, rally_point(sim, t), 0.0)
		return
	for i in n:
		_to_front(sim, sim._add_unit(kind, _door(sim, t) + Vector2.from_angle(i * 2.4) * 0.3 * sqrt(i), 1), t)
	sim.events.append({"type": "trained", "kind": kind, "pos": _door(sim, t)})


## New workers go to the seam they are rallied to, else to the rally point, else they find work by themselves.
static func _hatch(sim: RefCounted, t: Dictionary, kind: String) -> void:
	for i in sim.who.worker.n:
		var u: Dictionary = sim._add_unit(kind, _door(sim, t) + Vector2(i * 0.5, 0.0), 1)
		var s := seam(sim, t.rally_seam)
		if not s.is_empty() and s.left > 0 and open_field(sim, s.field):
			mine(sim, [u.id], s.id)
		elif t.rally != Vector2.INF:
			sim.order([u.id], "move", t.rally)
		else:
			find_work(sim, u)
	sim.events.append({"type": "trained", "kind": kind, "pos": _door(sim, t)})


## Where what a building trains goes: a point, a seam, or by itself when `at` is INF.
static func set_rally(sim: RefCounted, ids: Array, at := Vector2.INF, on_seam := -1) -> void:
	for id: int in ids:
		var t: Dictionary = sim.find(id)
		if t.has("rally"):
			t.rally = at
			t.rally_seam = on_seam if t.of == "core" else -1


static func _door(sim: RefCounted, t: Dictionary) -> Vector2:
	return sim.room_point(0, t.pos + Vector2(0.2, t.get("wide", 0.5) + 0.7))


## Beside the Lantern, on the side it came from.
static func beside_lantern(sim: RefCounted) -> Vector2:
	var l: Dictionary = sim.lantern
	var back: Vector2 = sim.on_way(maxf(0.0, l.way - 3.5)) - l.pos
	return sim.room_point(0, l.pos + (back.limit_length(3.0) if l.way > 0.5 else (l.pos - sim.on_way(3.0)).limit_length(2.6)))


## Where new troops of works `t` gather: its rally point, or beside the Lantern. Pods land on lit ground only.
static func rally_point(sim: RefCounted, t: Dictionary) -> Vector2:
	if t.get("rally", Vector2.INF) != Vector2.INF and (not sim.who.works.get("pods", false) or sim.lit(t.rally)):
		return t.rally
	return beside_lantern(sim)


## Sent to the rally point of `t`, fighting on the way; `bound` for the Lantern it follows where that goes.
static func _to_front(sim: RefCounted, u: Dictionary, t: Dictionary) -> void:
	sim.order([u.id], "attack_move", rally_point(sim, t))
	if t.get("rally", Vector2.INF) == Vector2.INF:
		u.bound = true


static func _keep_up(sim: RefCounted, u: Dictionary) -> void:
	if u.pos.distance_to(sim.lantern.pos) < 5.0 or not u.order.type in ["attack_move", "stop"]:
		u.erase("bound")
	elif (sim.tick + u.id) % 30 == 0 and (u.order.type == "stop" or u.order.at.distance_to(sim.lantern.pos) > 5.0):
		sim.order([u.id], "attack_move", beside_lantern(sim))
		u.bound = true


# --- pods ---

## Pods come down round `at` with these troops in them, who go again after `stay` seconds (0: never).
static func drop(sim: RefCounted, kinds: Array, at: Vector2, stay: float) -> void:
	var loads: Array = []
	for k: String in kinds:
		var small: bool = D.stats(k).r <= 0.55
		if small and not loads.is_empty() and loads[-1].size() < M.POD_HOLDS and D.stats(loads[-1][0]).r <= 0.55:
			loads[-1].append(k)
		else:
			loads.append([k])
	for i in loads.size():
		var p: Vector2 = _landing(sim, at, i)
		sim.pods.append({"pos": p, "t": M.POD + i * 0.16, "time": M.POD, "units": loads[i], "stay": stay})


## An open spot near `at` that no other pod is coming down on.
static func _landing(sim: RefCounted, at: Vector2, n: int) -> Vector2:
	for i in range(n, n + 40):
		var p: Vector2 = at + Vector2.from_angle(i * 2.4) * 0.95 * sqrt(i)
		if sim._open_cell(Vector2i(p.floor())) and sim.pods.all(func(o: Dictionary) -> bool: return o.pos.distance_to(p) > 1.0) and p.distance_to(sim.lantern.pos) > 1.8:
			return p
	return sim.room_point(0, at)


static func land(sim: RefCounted, pod: Dictionary) -> void:
	for i in pod.units.size():
		var p: Vector2 = pod.pos + Vector2.from_angle(i * 2.4) * 0.35 * sqrt(i)
		var u: Dictionary = sim._add_unit(pod.units[i], sim.room_point(0, p), 1)
		if pod.stay > 0.0:
			u.leaves = float(pod.stay)
			sim.leaving.append(u.id)
		u.order = sim._rest(u.pos)
	if sim.known.has("hot_pods"):
		var e: Dictionary = M.upgrade(sim.who, "hot_pods")
		for b: Dictionary in sim.near(pod.pos, e.radius):
			sim._hurt_bug(b, e.dmg)
			b.stun = maxf(b.stun, e.stun)
		sim.events.append({"type": "boom", "pos": pod.pos, "radius": float(e.radius), "kind": "pod"})
	sim.events.append({"type": "landed", "pos": pod.pos, "units": pod.units})


# --- building ---

## Whether `kind` can stand with its middle on `at`: on lit open floor, off the rails, clear of zombies.
static func fits(sim: RefCounted, kind: String, at: Vector2) -> bool:
	var e := M.setup(sim.who, kind)
	var cells: Rect2i = sim.footprint(at, e.wide)
	var mid := Vector2(cells.position) + Vector2(cells.size) / 2.0
	for y in range(cells.position.y, cells.end.y):
		for x in range(cells.position.x, cells.end.x):
			if not sim.inside(Vector2i(x, y)) or not sim._open_cell(Vector2i(x, y)):
				return false
	if not sim.lit(mid, 0.5) or sim.from_road(mid) < M.NEAR_ROAD + e.wide * 0.5 - 0.5:
		return false
	return sim.near(mid, e.wide * 0.6).is_empty() and sim.seams.all(func(s: Dictionary) -> bool: return s.pos.distance_to(mid) > 1.2 + e.wide * 0.5)


## Where a building asked for at `at` would go: there, or the nearest place it fits; x is -1 when there is none.
static func site(sim: RefCounted, kind: String, at: Vector2) -> Vector2:
	var wide: int = M.setup(sim.who, kind).wide
	var best := Vector2(-1, -1)
	var bd := M.PLACE_SNAP
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var cells: Rect2i = sim.footprint(at + Vector2(dx, dy), wide)
			var p := Vector2(cells.position) + Vector2(cells.size) / 2.0
			var d := p.distance_to(at)
			if d < bd and fits(sim, kind, p):
				bd = d
				best = p
	return best


## Why a kind cannot be set up now: "" when it can, else chips, oil, room, hands (no worker) or none.
static func bar_place(sim: RefCounted, kind: String) -> String:
	var e: Dictionary = M.setup(sim.who, kind)
	if sim.over() or e.is_empty() or e.of == "core":
		return "none"
	if e.has("max") and sim.turrets.filter(func(t: Dictionary) -> bool: return t.kind == kind).size() >= e.max:
		return "room"
	if sim.who.worker.build != "drop" and not sim.units.any(func(u: Dictionary) -> bool: return u.kind == sim.who.worker.kind):
		return "hands"
	return "chips" if sim.chips < e.chips else "oil" if sim.oil < e.get("oil", 0) else ""


## Sets up a building. One of the workers `by`, or whoever is nearest, sees to it, unless it falls from the sky.
static func place(sim: RefCounted, kind: String, at: Vector2, by: Array = []) -> bool:
	if bar_place(sim, kind) != "":
		return false
	var p := site(sim, kind, at)
	if p.x < 0.0:
		return false
	_pay(sim, M.setup(sim.who, kind))
	var t := _raise(sim, kind, p, 0.0)
	sim.events.append({"type": "place", "id": t.id, "kind": kind, "pos": p})
	if sim.who.worker.build == "drop":
		t.grows = true
		return true
	var best := {}
	var bd := INF
	for u: Dictionary in sim.units:
		if u.kind != sim.who.worker.kind or u.get("job", {}).get("do", "") == "build":
			continue
		var d: float = u.pos.distance_to(p) + (0.0 if by.is_empty() or u.id in by else 1000.0)
		if d < bd:
			bd = d
			best = u
	if not best.is_empty():
		build(sim, [best.id], t.id)
	return true


static func build(sim: RefCounted, ids: Array, body: int) -> void:
	for id: int in ids:
		var u: Dictionary = sim._unit(id)
		if not u.is_empty() and u.kind == sim.who.worker.kind:
			_take_job(sim, u, {"do": "build", "id": body})


## A building nobody has to stand by grows by itself; what it turns into then takes its place.
static func _grow(sim: RefCounted, t: Dictionary) -> void:
	if t.get("grows", false):
		_add_work(sim, t, DT)
	if t.built < 1.0:
		return
	sim.events.append({"type": "built", "id": t.id, "kind": t.kind, "pos": t.pos})
	if t.has("unit"):
		raze(sim, t)
		var u: Dictionary = sim._add_unit(t.unit, t.pos, 1)
		u.pos = t.pos
		u.last = t.pos
		u.order = sim._rest(t.pos)
		if D.stats(t.unit).has("mode"):
			sim.set_mode(u.id, true)


static func _add_work(_sim: RefCounted, t: Dictionary, by: float) -> void:
	var more: float = minf(1.0 - t.built, by / t.time)
	t.built = 1.0 if t.built + more > 0.9999 else t.built + more
	t.hp = minf(t.max_hp, t.hp + t.max_hp * 0.85 * more)


## Takes down a gun, a lab or a works of ours for part of what it cost. The last works stays.
static func scrap(sim: RefCounted, id: int) -> bool:
	var t: Dictionary = sim.find(id)
	if sim.over() or not t.get("of", "") in ["gun", "works", "lab"] or t.of == "works" and t.built >= 1.0 and makers(sim, "works").size() < 2:
		return false
	var e := M.setup(sim.who, t.kind)
	var share: float = M.SCRAP if t.built >= 1.0 else 1.0
	sim.chips += int(e.chips * share)
	sim.oil += int(e.get("oil", 0) * share)
	for q: Dictionary in t.get("queue", []):
		sim.chips += q.chips
		sim.oil += q.oil
	raze(sim, t)
	sim.events.append({"type": "gone", "kind": t.kind, "pos": t.pos, "expired": true})
	return true


## Takes a building off the ground.
static func raze(sim: RefCounted, t: Dictionary) -> void:
	sim.turrets.erase(t)
	sim._ids.erase(t.id)
	if t.has("cells"):
		sim._claim(t.cells, false)


# --- workers ---

static func _take_job(sim: RefCounted, u: Dictionary, job: Dictionary) -> void:
	drop_job(sim, u)
	u.job = job
	u.queue.clear()
	u.order = sim._rest(u.pos)
	u.erase("trail")


## Lets go of whatever a worker was at. What it carries it keeps.
static func drop_job(sim: RefCounted, u: Dictionary) -> void:
	if not u.has("job"):
		return
	if u.job.do == "mine":
		var s := seam(sim, u.job.seam)
		s.crew -= 1
		if s.by == u.id:
			s.by = -1
	u.erase("job")


static func seam(sim: RefCounted, id: int) -> Dictionary:
	for s: Dictionary in sim.seams:
		if s.id == id:
			return s
	return {}


static func mine(sim: RefCounted, ids: Array, id: int) -> void:
	var first := seam(sim, id)
	if first.is_empty():
		return
	for uid: int in ids:
		var u: Dictionary = sim._unit(uid)
		if u.is_empty() or u.kind != sim.who.worker.kind:
			continue
		# One after another on the same seam spreads over those beside it.
		var s := first
		drop_job(sim, u)
		if s.crew >= M.CREW[s.what] or s.left <= 0:
			s = _roomy(sim, first.field, first.what, first.pos)
			s = first if s.is_empty() else s
		s.crew += 1
		_take_job(sim, u, {"do": "mine", "seam": s.id, "step": "home" if u.get("load", 0) > 0 else "out", "t": 0.0})


## The seam of a field with the most room, the nearest to `p` of those.
static func _roomy(sim: RefCounted, field: int, what: String, p: Vector2) -> Dictionary:
	var best := {}
	var bd := INF
	for s: Dictionary in sim.seams:
		if s.field != field or s.what != what or s.left <= 0 or s.crew >= M.CREW[what]:
			continue
		var d: float = s.pos.distance_to(p) + s.crew * 20.0
		if d < bd:
			bd = d
			best = s
	return best


static func _nearest_seam(sim: RefCounted, p: Vector2, what: String) -> Dictionary:
	var best := {}
	for s: Dictionary in sim.seams:
		if s.what == what and s.left > 0 and (best.is_empty() or s.pos.distance_squared_to(p) < best.pos.distance_squared_to(p)):
			best = s
	return best


## Whether a field has somewhere to carry its chips: the base for the first, its beacon once lit for the others.
static func open_field(sim: RefCounted, field: int) -> bool:
	return field == 0 or sim.beacons[field - 1].lit


static func depot(sim: RefCounted, p: Vector2) -> Array:
	var best := [sim.core.pos, sim.core.wide]
	for b: Dictionary in sim.beacons:
		if b.lit and b.pos.distance_squared_to(p) < best[0].distance_squared_to(p):
			best = [b.pos, 0.6]
	return best


## Workers and room for them at the chips of a field.
static func crews(sim: RefCounted, field: int, what := "chips") -> Vector2i:
	var out := Vector2i.ZERO
	for s: Dictionary in sim.seams:
		if s.field == field and s.what == what and s.left > 0:
			out += Vector2i(s.crew, M.CREW[what])
	return out


## Sends a worker to the nearest open field with room at its chips, else to the nearest at all.
static func find_work(sim: RefCounted, u: Dictionary) -> bool:
	var best := {}
	var bd := INF
	for f in sim.beacons.size() + 1:
		if not open_field(sim, f):
			continue
		var s := _roomy(sim, f, "chips", depot(sim, sim.core.pos if f == 0 else sim.beacons[f - 1].pos)[0])
		if not s.is_empty() and s.pos.distance_to(u.pos) < bd:
			bd = s.pos.distance_to(u.pos)
			best = s
	if best.is_empty():
		best = _nearest_seam(sim, u.pos, "chips")
		if best.is_empty() or not open_field(sim, best.field):
			return false
	mine(sim, [u.id], best.id)
	return true


## Whether there is something to do for a worker sent to `t`: it is half built or hurt, or it is the Lantern, to go along with.
static func broken(t: Dictionary) -> bool:
	return t.has("of") and (t.built < 1.0 or t.hp < t.max_hp or t.of == "lantern")


static func mend(sim: RefCounted, ids: Array, body: int) -> void:
	var t: Dictionary = sim.find(body)
	if not t.has("of"):
		return
	for id: int in ids:
		var u: Dictionary = sim._unit(id)
		if not u.is_empty() and u.kind == sim.who.worker.kind:
			_take_job(sim, u, {"do": "build" if t.built < 1.0 else "mend", "id": body, "stay": t.of == "lantern"})


## A parked worker mends what is broken close by.
static func _look_round(sim: RefCounted, u: Dictionary) -> void:
	if u.order.type != "stop" or (sim.tick + u.id) % 15 != 0:
		return
	for t: Dictionary in sim.turrets:
		if t.has("of") and t.hp < t.max_hp and t.pos.distance_to(u.pos) < M.LOOK_FOR:
			mend(sim, [u.id], t.id)
			u.job.parked = u.pos
			return


## Walks a worker toward `to`; true once it is there.
static func _go(sim: RefCounted, u: Dictionary, to: Vector2, close: float) -> bool:
	if u.pos.distance_to(to) <= close:
		return true
	u.walking = true
	sim._walk(u, to, sim.ustats(u).speed, false)
	return false


static func _work(sim: RefCounted, u: Dictionary) -> void:
	var j: Dictionary = u.job
	match j.do:
		"mine":
			_mine(sim, u, j)
		"build":
			var t: Dictionary = sim.find(j.id)
			if t.is_empty() or t.built >= 1.0:
				drop_job(sim, u)
				find_work(sim, u)
			elif _go(sim, u, t.pos, t.get("wide", 0.45) + TOUCH):
				if sim.who.worker.build == "become":
					t.grows = true
					drop_job(sim, u)
					sim.units.erase(u)
					sim._ids.erase(u.id)
					return
				if sim.who.worker.build == "leave":
					t.grows = true
					drop_job(sim, u)
					find_work(sim, u)
					return
				u.aim = (t.pos - u.pos).angle()
				u.firing = true
				_add_work(sim, t, DT)
		"mend":
			var t: Dictionary = sim.find(j.id)
			if j.get("stay", false) and not t.is_empty() and t.hp >= t.max_hp:
				# Goes with the Lantern, for when it is needed.
				_go(sim, u, t.pos, t.wide + 1.6)
			elif t.is_empty() or t.hp >= t.max_hp or t.hp <= 0.0:
				drop_job(sim, u)
				if j.has("parked"):
					sim.order([u.id], "move", j.parked)
				else:
					find_work(sim, u)
			elif _go(sim, u, t.pos, t.get("wide", 0.45) + TOUCH):
				u.aim = (t.pos - u.pos).angle()
				u.firing = true
				t.hp = minf(t.max_hp, t.hp + t.max_hp * M.MEND * DT)


static func _mine(sim: RefCounted, u: Dictionary, j: Dictionary) -> void:
	var s := seam(sim, j.seam)
	var home := depot(sim, s.pos)
	match j.step:
		"out":
			if s.left <= 0:
				_next_seam(sim, u, s)
				return
			var stand: Vector2 = s.pos + (home[0] - s.pos).normalized() * STAND
			if not _go(sim, u, stand, 0.25 if s.by == -1 else 0.7):
				return
			if s.by != -1 and s.by != u.id and sim.find(s.by).get("job", {}).get("seam", -1) == s.id:
				# Somebody digs: another seam with nobody at it, or wait.
				if (sim.tick + u.id) % 10 == 0 and s.what == "chips":
					for o: Dictionary in sim.seams:
						if o.field == s.field and o.what == s.what and o.left > 0 and o.by == -1 and o.crew < M.CREW[o.what] and o.id != s.id:
							s.crew -= 1
							o.crew += 1
							j.seam = o.id
							return
				return
			s.by = u.id
			j.step = "dig"
			j.t = M.DIG[s.what]
		"dig":
			u.aim = (s.pos - u.pos).angle()
			u.firing = true
			j.t -= DT
			if j.t > 0.0:
				return
			var got: int = mini(M.LOAD[s.what], s.left)
			s.left -= got
			u.load = got
			u.carries = s.what
			if s.by == u.id:
				s.by = -1
			j.step = "home"
			if s.left <= 0:
				sim.events.append({"type": "spent", "id": s.id, "pos": s.pos, "what": s.what})
		"home":
			if not _go(sim, u, home[0], home[1] + 0.6):
				return
			if u.get("load", 0) > 0:
				if u.carries == "chips":
					sim.chips += u.load
				else:
					sim.oil += u.load
				sim.mined[u.carries] += u.load
				sim.events.append({"type": "paid", "pos": home[0], "what": u.carries, "n": u.load})
				u.load = 0
			if s.left <= 0:
				_next_seam(sim, u, s)
			else:
				j.step = "out"


static func _next_seam(sim: RefCounted, u: Dictionary, s: Dictionary) -> void:
	var o := _roomy(sim, s.field, s.what, s.pos)
	if not o.is_empty():
		mine(sim, [u.id], o.id)
		return
	drop_job(sim, u)
	find_work(sim, u)
