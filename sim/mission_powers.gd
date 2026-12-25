extends RefCounted
## The commanders' powers on the top bar. They work anywhere on the map, and cost time (`cd`) or souls. `sim` is
## the Mission; it is untyped because Mission preloads this file.

const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const Works := preload("res://sim/mission_works.gd")
const Knacks := preload("res://sim/mission_knacks.gd")
const Husks := preload("res://sim/kit_beasts_heroes.gd")
const DT := D.DT


static func open(sim: RefCounted) -> void:
	sim.souls = 0.0
	sim.gathered = 0.0
	sim.pods.clear()
	sim.shells.clear()
	sim.waits.clear()
	for p: Dictionary in sim.who.powers:
		sim.waits.append(float(p.get("first", 0.0)))


## Why a power cannot be used now: "" when it can, else time or souls.
static func bar(sim: RefCounted, i: int) -> String:
	var p: Dictionary = sim.who.powers[i]
	if sim.over() or sim.waits[i] > 0.0:
		return "time"
	return "souls" if sim.souls < p.get("souls", 0) else ""


static func use(sim: RefCounted, i: int, at: Vector2) -> bool:
	if i < 0 or i >= sim.waits.size() or bar(sim, i) != "":
		return false
	var p: Dictionary = sim.who.powers[i]
	if not sim.inside(Vector2i(at.floor())):
		return false
	match p.id:
		"shelling":
			for k in int(p.n):
				var q: Vector2 = at + Vector2.from_angle(k * 2.4) * (p.radius * sqrt((k + 0.4) / p.n))
				sim.shells.append({"pos": q, "t": 0.5 + p.time * k / p.n, "dmg": float(p.dmg), "splash": float(p.splash)})
		"rain":
			var kinds: Array = []
			for kind: String in p.units:
				for k in p.units[kind]:
					kinds.append(kind)
			Works.drop(sim, kinds, sim.room_point(0, at), float(p.stay))
		"summon":
			if sim.who.get("pods", false):
				Works.drop(sim, [p.kind], sim.room_point(0, at), float(p.stay))
			else:
				var u: Dictionary = sim._add_unit(p.kind, sim.room_point(0, at), 1)
				u.leaves = float(p.stay)
				sim.leaving.append(u.id)
				sim.events.append({"type": "called", "id": u.id, "kind": u.kind, "pos": u.pos})
		"raise":
			var dead: Array = sim.graves.filter(func(g: Dictionary) -> bool: return g.pos.distance_to(at) <= p.radius)
			if dead.is_empty():
				return false
			var by := {"id": -1, "rank": 1, "pos": at}
			for g: Dictionary in dead.slice(-int(p.n)):
				Husks._get_up(sim, by, "thrall", g.pos, {"hp": p.hp, "time": p.time})
		"fog":
			sim.zones.append({"kind": "storm", "pos": at, "radius": float(p.radius), "dps": float(p.dps), "t": float(p.time), "time": float(p.time), "slow": float(p.slow)})
		"getaway":
			if not _vanish(sim, p, at):
				return false
		"bribe":
			sim.zones.append({"kind": "discord", "owner": -1, "pos": at, "radius": float(p.radius), "more": float(p.more), "t": float(p.time), "time": float(p.time)})
		_:
			if not Knacks.use(sim, p, at):
				return false
	sim.souls -= p.get("souls", 0)
	sim.waits[i] = float(p.cd)
	sim.events.append({"type": "power", "id": p.id, "i": i, "pos": at, "radius": float(p.radius)})
	return true


## Every outlaw is gone from where he stands and steps out of the smoke round `at` a moment later.
static func _vanish(sim: RefCounted, p: Dictionary, at: Vector2) -> bool:
	var crew: Array = sim.gang.map(func(g: Dictionary) -> Dictionary: return sim._unit(g.id)).filter(func(u: Dictionary) -> bool: return not u.is_empty())
	if crew.is_empty():
		return false
	for i in crew.size():
		var u: Dictionary = crew[i]
		sim.events.append({"type": "smoke", "id": u.id, "kind": u.kind, "pos": u.pos})
		sim.units.erase(u)
		sim._ids.erase(u.id)
		u.erase("reel")
		u.air = false
		u.moded = false
		u.mode_to = false
		u.shift = 0.0
		u.hp = minf(u.max_hp, u.hp + u.max_hp * p.heal)
		sim.away.append({"unit": u, "t": float(p.time), "time": float(p.time), "from": u.pos, "to": sim.room_point(0, at + Vector2.from_angle(i * TAU / crew.size()) * (p.radius if crew.size() > 1 else 0.0)), "room": 0, "smoke": true})
	return true


static func tick(sim: RefCounted) -> void:
	for i in sim.waits.size():
		sim.waits[i] = maxf(0.0, sim.waits[i] - DT)
	for pod: Dictionary in sim.pods:
		pod.t -= DT
		if pod.t <= 0.0:
			Works.land(sim, pod)
	sim.pods = sim.pods.filter(func(q: Dictionary) -> bool: return q.t > 0.0)
	for s: Dictionary in sim.shells:
		s.t -= DT
		if s.t <= 0.0:
			for b: Dictionary in sim.near(s.pos, s.splash):
				sim._hurt_bug(b, s.dmg)
			sim.events.append({"type": "boom", "pos": s.pos, "radius": s.splash, "kind": "shell"})
			if s.has("pool"):
				Knacks.spill(sim, s)
	sim.shells = sim.shells.filter(func(q: Dictionary) -> bool: return q.t > 0.0)
	# Outlaws in the smoke step out of it.
	for a: Dictionary in sim.away.duplicate():
		a.t -= DT
		if a.t <= 0.0:
			sim.away.erase(a)
			sim._put_back(a.unit, sim.room_point(0, a.to), 0)
			sim.events.append({"type": "smoke", "id": a.unit.id, "kind": a.unit.kind, "pos": a.to})
	for id: int in sim.leaving.duplicate():
		var u: Dictionary = sim._unit(id)
		if u.is_empty():
			sim.leaving.erase(id)
			continue
		u.leaves -= DT
		if u.leaves <= 0.0:
			sim.leaving.erase(id)
			sim.units.erase(u)
			sim._ids.erase(id)
			sim.events.append({"type": "gone_home", "id": id, "kind": u.kind, "pos": u.pos})


# --- souls ---

## A fallen zombie's soul. Enough of them, and the Shepherd himself grows.
static func soul(sim: RefCounted, b: Dictionary) -> void:
	var e: Dictionary = sim.who.souls
	var n: float = e.heavy if D.BUGS[b.kind].weight == "heavy" else e.light
	for h: Dictionary in Works.standing(sim, "hall"):
		var ring: Dictionary = M.setup(sim.who, h.kind).get("ring", {})
		if ring.get("on", "") == "dead" and Works.in_ring(sim, h.kind, h.pos, b.pos):
			n *= 1.0 + ring.more
	sim.souls = minf(e.max, sim.souls + n)
	sim.gathered += n
	sim.events.append({"type": "soul", "pos": b.pos, "n": n})
	var h: Dictionary = sim.who.hero
	var g: Dictionary = Works.outlaw(sim, h.kind)
	if not g.is_empty() and g.rank <= h.levels.size() and sim.gathered >= h.levels[g.rank - 1]:
		Works.rank_up(sim, g)
