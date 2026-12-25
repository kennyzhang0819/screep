extends RefCounted
## What the base rolls. Every reel has faces: a few of the base's own, and those the houses of the town add, so what is
## built decides who comes. `sim` is the Mission; it is untyped because Mission preloads this file. A roll waits in the
## base's `queue` as {roll, t, time, copper, oil}. Once it spins it also has `got`, what stands on each reel, as {kind, up
## (how many ranks higher it comes), from (the house whose face it is, -1 for the base's own)}, and `match`, whatever came
## up three times. A kind is a troop or an outlaw, or for a bet copper, oil, ready or nothing.

const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const Works := preload("res://sim/mission_works.gd")
const DT := D.DT


static func entry(sim: RefCounted, id: String) -> Dictionary:
	for r: Dictionary in sim.who.rolls:
		if r.id == id:
			return r
	return {}


## The roll that three of a kind can come up on, or {} for a commander who has none.
static func main_roll(sim: RefCounted) -> Dictionary:
	for r: Dictionary in sim.who.rolls:
		if r.get("main", false):
			return r
	return {}


# --- what can come up ---

## Whether a house puts its faces on this roll: on those it names, else on every roll of the commander's own troops.
static func feeds(e: Dictionary, r: Dictionary) -> bool:
	return r.id in e.on if e.has("on") else not r.has("faces") and not r.has("draws")


## Every face on a reel: [kind, how many of it, the house it is from, its chance to come a rank higher].
static func faces(sim: RefCounted, id: String) -> Array:
	var r := entry(sim, id)
	var own: Dictionary = r.get("faces", sim.who.get("faces", {}))
	if r.has("draws"):
		own = {}
		if r.draws == "outlaws":
			for e: Dictionary in sim.who.roster:
				if Works.outlaw(sim, e.kind).is_empty():
					own[e.kind] = 1.0
		else:
			for g: Dictionary in sim.gang:
				if not (g.rank > sim.who.ranks and g.get("gear", false)):
					own[g.kind] = 1.0
	var out: Array = []
	for k: String in own:
		out.append([k, float(own[k]), -1, 0.0])
	for t: Dictionary in Works.standing(sim, "house"):
		var e: Dictionary = M.setup(sim.who, t.kind)
		if not feeds(e, r):
			continue
		for k: String in e.get("faces", {}):
			if not r.has("draws") or own.has(k):
				out.append([k, e.faces[k] * (1.0 + t.lift.more), t.id, t.lift.rank])
	return out


## The share of each kind in what a reel shows, the likeliest first: [[kind, 0 to 1], ...]. `more` adds faces to those
## there are, kind -> how many, to tell what a house would change.
static func chances(sim: RefCounted, id: String, more := {}) -> Array:
	var all := {}
	for f: Array in faces(sim, id):
		all[f[0]] = all.get(f[0], 0.0) + f[1]
	for k: String in more:
		all[k] = all.get(k, 0.0) + more[k]
	var sum := 0.0
	for k: String in all:
		sum += all[k]
	var out := all.keys().map(func(k: String) -> Array: return [k, all[k] / sum])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1] if absf(a[1] - b[1]) > 1e-6 else a[0] < b[0])
	return out


static func reels(sim: RefCounted, id: String) -> int:
	var r := entry(sim, id)
	var n: int = r.reels
	for t: Dictionary in Works.standing(sim, "hall") if r.get("main", false) else []:
		n += M.setup(sim.who, t.kind).get("reels", 0)
	return n


# --- rolling ---

## The rolls on order; the first one spins.
static func now(sim: RefCounted) -> Dictionary:
	return {} if sim.core.queue.is_empty() else sim.core.queue[0]


## Why this cannot be rolled now: "" when it can, else none, room (a full queue), beds (none free for another outlaw),
## done (nobody left to hire or promote), copper or oil.
static func bar(sim: RefCounted, id: String) -> String:
	var r := entry(sim, id)
	if sim.over() or r.is_empty():
		return "none"
	if sim.core.queue.size() >= M.QUEUE:
		return "room"
	if r.has("draws"):
		var same: int = sim.core.queue.filter(func(q: Dictionary) -> bool: return q.roll == id).size()
		if chances(sim, id).size() <= same:
			return "done"
		if r.draws == "outlaws" and sim.gang.size() + same >= Works.beds(sim):
			return "beds"
	return "copper" if sim.copper < r.copper else "oil" if sim.oil < r.get("oil", 0) else ""


static func roll(sim: RefCounted, id: String) -> bool:
	if bar(sim, id) != "":
		return false
	var r := entry(sim, id)
	Works.pay(sim, r)
	sim.core.queue.append({"roll": id, "t": 0.0, "time": float(r.time), "copper": r.copper, "oil": r.get("oil", 0)})
	return true


## Takes order `i` of the base back, for all it cost. What spins is rolled.
static func cancel(sim: RefCounted, i: int) -> bool:
	var list: Array = sim.core.queue
	if i < 0 or i >= list.size() or list[i].has("got"):
		return false
	var q: Dictionary = list.pop_at(i)
	sim.copper += q.copper
	sim.oil += q.oil
	return true


static func tick(sim: RefCounted) -> void:
	var q := now(sim)
	if q.is_empty():
		return
	if not q.has("got"):
		spin(sim, q)
	q.t += DT
	if q.t >= q.time:
		sim.core.queue.erase(q)
		_land(sim, q)


## Decides what comes up, before the reels have come to rest.
static func spin(sim: RefCounted, q: Dictionary) -> void:
	var r := entry(sim, q.roll)
	var pool := faces(sim, q.roll)
	q.got = []
	for i in reels(sim, q.roll):
		if pool.is_empty():
			break
		var f: Array = pool[sim.rng.rand_weighted(PackedFloat32Array(pool.map(func(o: Array) -> float: return o[1])))]
		if r.has("draws"):
			pool = pool.filter(func(o: Array) -> bool: return o[0] != f[0])
		q.got.append({"kind": f[0], "up": int(f[3] > 0.0 and sim.rng.randf() < f[3]), "from": f[2]})
	for g: Dictionary in q.got:
		if D.UNITS.has(g.kind) and q.got.filter(func(o: Dictionary) -> bool: return o.kind == g.kind).size() >= M.MATCH:
			q.match = g.kind
	for g: Dictionary in q.got:
		g.up += int(g.kind == q.get("match", ""))


## Pays out what came up, and tells of it.
static func _land(sim: RefCounted, q: Dictionary) -> void:
	var r := entry(sim, q.roll)
	var comers: Array = []
	for g: Dictionary in q.got:
		match r.get("draws", ""):
			"outlaws":
				sim.gang.append({"kind": g.kind, "id": -1, "rank": 1, "back": 0.0}) # walks out of the door in _come_back
			"prizes":
				Works.promote(sim, Works.outlaw(sim, g.kind))
			_:
				if D.UNITS.has(g.kind):
					for n in M.roster(sim.who, g.kind).get("n", 1):
						comers.append({"kind": g.kind, "rank": mini(M.MAX_RANK, 1 + g.up), "from": g.from})
				else:
					_win(sim, r, g.kind)
	if not comers.is_empty():
		Works.send_in(sim, comers)
	sim.events.append({"type": "rolled", "id": q.roll, "got": q.got, "match": q.get("match", ""), "pos": sim.core.pos})


static func _win(sim: RefCounted, r: Dictionary, what: String) -> void:
	match what:
		"copper":
			sim.copper += int(r.pays.copper)
		"oil":
			sim.oil += int(r.pays.oil)
		"ready":
			sim.waits.fill(0.0)
