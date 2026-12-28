extends RefCounted
## Plants, the second batch of heroes: what only these units do. Squad calls the hooks (docs/units/kits.md).
## `sim` is the Squad; it is untyped because Squad preloads this file.

const D := preload("res://sim/squad_defs.gd")
const TICKS := ["tend", "court"] # the pack, passives and abilities `tick` is for
const DT := D.DT
const SCENT := 4.0 # tiles a maddened bug goes for another
const TENDED := 0.1 # seconds a smith's care outlasts him


## False refuses a cast before anything is paid for it.
static func can_use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2) -> bool:
	if a.name == "recall":
		return u.room >= 0 and not called(sim, u.id, at, a.radius).is_empty()
	return true


## Does a paid cast of one of this file's own abilities.
static func use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2, _power: float) -> void:
	match a.name:
		"recall":
			sim.zones.append({"kind": "recall", "owner": u.id, "pos": at, "radius": a.radius, "t": float(a.time), "time": float(a.time)})
		"discord":
			sim.zones.append({"kind": "discord", "owner": u.id, "pos": at, "radius": a.radius, "more": a.more, "t": float(a.time), "time": float(a.time)})


## Once a tick for every unit; `p` is its passive traits.
static func tick(sim: RefCounted, u: Dictionary, _s: Dictionary, p: Dictionary) -> void:
	if p.has("tend"):
		_tend(sim, u, p.tend.more)
	if p.has("court") and (sim.tick + u.id) % 6 == 0:
		var n := 0
		for v: Dictionary in sim.units:
			n += int(v.id != u.id and v.hp > 0.0 and v.pos.distance_to(u.pos) <= p.court.radius)
		n = mini(n, int(p.court.max))
		if not u.has("boon"):
			u.boon = {}
		u.boon.dmg = u.boon.get("dmg", 0.0) + (n - u.get("court", 0)) * p.court.step
		u.court = n


## Once per blow, after the wind-up. True when it was handled here.
static func attack(_sim: RefCounted, _u: Dictionary, _s: Dictionary, _foe: Dictionary, _dmg: float) -> bool:
	return false


## A shot arriving; `target` is empty if its bug is gone.
static func landed(_sim: RefCounted, _shot: Dictionary, _target: Dictionary) -> void:
	pass


## Once a tick for every zone. True when the kind is this file's own (Squad then leaves it alone).
static func zone(sim: RefCounted, z: Dictionary) -> bool:
	match z.kind:
		"recall":
			if z.t <= 0.0:
				_recall(sim, z)
		"discord":
			for b: Dictionary in sim.near(z.pos, z.radius):
				b.spell = b.get("spell", "discord")
				b.mad = sim.tick + maxi(1, ceili(z.t / DT))
				b.mad_more = z.more
		"tend":
			# Kept alive by the smith; when it runs out his turrets slow down again.
			for t: Dictionary in sim.turrets:
				if t.get("room", -1) == z.room and D.TURRETS.has(t.kind):
					# Beside a War Engine's (`battery`, renewed each tick) the larger of the two counts.
					t.tended = z.more if z.t > 0.0 else 0.0
					t.haste = maxf(t.tended, t.haste if t.get("hasty", -1) == sim.tick else 0.0)
		_:
			return false
	return true


## Once a tick for every bug with a `spell` (any value a kit has put on it). True when the bug's whole turn is done here.
static func spelled(sim: RefCounted, b: Dictionary, s: Dictionary) -> bool:
	if not b.has("mad"):
		return false
	if sim.tick > b.mad:
		b.erase("mad")
		b.erase("prey")
		if b.spell is String and b.spell == "discord":
			b.erase("spell")
		b.target = -1
		b.stuck = false
		b.mark = b.pos
		return false
	b.biting = false
	b.stuck = false
	b.target = -1
	if b.hp > 0.0:
		_rage(sim, b, s)
	return true


## What is left of a bite on a unit, before its armor.
static func soften(_sim: RefCounted, _u: Dictionary, dmg: float, _from: Dictionary) -> float:
	return dmg


## A bug that has just died, before it is taken off the board.
static func felled(_sim: RefCounted, _b: Dictionary) -> void:
	pass


## A unit out of health. True when it lives on (its `hp` must then be above 0).
static func fallen(sim: RefCounted, u: Dictionary) -> bool:
	var p: Dictionary = sim.ustats(u).get("passive", {}).get("usurp", {})
	if p.is_empty() or u.has("eaten") or u.has("fed") and sim.tick - u.fed < p.every / DT or u.get("lives", 0) >= int(p.get("most", 1 << 30)):
		return false
	var best := {}
	var bd := INF
	for v: Dictionary in sim.units:
		if v.hp <= 0.0 or v.room != u.room or D.stats(v.kind).get("passive", {}).has("usurp"):
			continue
		# A body that is only passing through is worth no life while there is a real one.
		var d: float = v.pos.distance_to(u.pos) + (1000.0 if v.has("expires") else 0.0)
		if d < bd:
			bd = d
			best = v
	if best.is_empty():
		return false
	if not best.cargo.is_empty():
		sim._drop(best, sim.nearest_room(best.pos))
	sim._hurt_squad(best, INF)
	u.fed = sim.tick
	u.lives = u.get("lives", 0) + 1
	u.hp = sim.evened(u.max_hp * p.hp)
	sim.events.append({"type": "usurp", "id": u.id, "kind": u.kind, "pos": u.pos, "from": best.pos, "prey": best.kind})
	return true


## Chips a living unit pays as its round ends, on top of what carries over.
static func dues(_sim: RefCounted, _u: Dictionary) -> int:
	return 0


## Where the scripted player should cast `a` now and how much it is worth, as {at, worth}, or {} for not now.
static func advise(sim: RefCounted, u: Dictionary, a: Dictionary) -> Dictionary:
	match a.name:
		"recall":
			return _advise_recall(sim, u, a)
		"discord":
			return _advise_discord(sim, u, a)
	return {}


# --- Recall Lotus ---

## The allies a call to `at` would bring: all but the rooted, the dug-in and those changing form.
static func called(sim: RefCounted, id: int, at: Vector2, radius: float) -> Array:
	return sim.units.filter(func(v: Dictionary) -> bool: return v.id != id and v.hp > 0.0 and v.pos.distance_to(at) <= radius + D.stats(v.kind).r \
		and D.stats(v.kind).speed > 0.0 and not v.moded and v.shift <= 0.0 and not sim.untouched(v))


## Everyone in the circle now stands round the lotus, the big ones nearest.
static func _recall(sim: RefCounted, z: Dictionary) -> void:
	var u: Dictionary = sim.find(z.owner)
	if u.is_empty() or u.hp <= 0.0 or u.room < 0:
		return
	var crew := called(sim, u.id, z.pos, z.radius)
	if crew.is_empty():
		return
	crew.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var rx: float = D.stats(x.kind).r
		var ry: float = D.stats(y.kind).r
		return rx > ry if rx != ry else x.id < y.id)
	var taken: Array = [] # [pos, r] of whatever a new body must not stand in
	for v: Dictionary in sim.units:
		if v.room == u.room and not v in crew and not sim.untouched(v):
			taken.append([v.pos, D.stats(v.kind).r])
	for t: Dictionary in sim.turrets:
		taken.append([t.pos, 0.5])
	var tried := {}
	var from: Array = []
	for v: Dictionary in crew:
		var r: float = D.stats(v.kind).r
		var at := _stand(sim, u, r, taken, tried)
		taken.append([at, r])
		from.append(v.pos)
		v.erase("shade")
		v.holding = -1
		v.dash = 0.0
		v.target = -1
		v.stuck = 0.0
		v.best = INF
		v.since = 0.0
		v.walking = false
		sim._blink(v, at, u.room)
		v.room = u.room
	sim.events.append({"type": "recall", "id": u.id, "kind": u.kind, "pos": z.pos, "at": u.pos, "radius": z.radius, "from": from, "ids": crew.map(func(v: Dictionary) -> int: return v.id)})


## Open floor in the lotus's room for a body of radius `r`, spiralling out from it.
static func _stand(sim: RefCounted, u: Dictionary, r: float, taken: Array, tried: Dictionary) -> Vector2:
	var base: float = D.stats(u.kind).r + r + 0.15
	for i in range(tried.get(r, 0), 320):
		var p: Vector2 = u.pos + Vector2.from_angle(i * 2.4) * (base + 0.42 * sqrt(i))
		if sim.room_at(p) != u.room or not sim.walkable(Vector2i(p.floor())) or sim._clearance(p, minf(r, D.WALL_R), false) < minf(r, D.WALL_R) - 0.02:
			continue
		if taken.any(func(q: Array) -> bool: return p.distance_to(q[0]) < r + q[1]) or not sim.near(p, r).is_empty():
			continue
		tried[r] = i + 1
		return p
	tried[r] = 320
	return sim.room_point(u.room, u.pos + Vector2.from_angle(taken.size() * 2.4) * base)


## Help for a pressed lotus, from the biggest group with nothing to do.
static func _advise_recall(sim: RefCounted, u: Dictionary, a: Dictionary) -> Dictionary:
	if u.room < 0 or sim.near(u.pos, 6.0).size() < 5:
		return {}
	var best := {}
	var busy := {}
	for v: Dictionary in sim.units:
		if v.room < 0 or v.room == u.room:
			continue
		if not busy.has(v.room):
			busy[v.room] = not sim.near(sim.rooms[v.room].centre, 9.0).is_empty()
		if busy[v.room] or v.id % 3 != 0 and not best.is_empty():
			continue
		var n := called(sim, u.id, v.pos, a.radius).size()
		if n >= 3 and n * 60.0 > best.get("worth", 0.0):
			best = {"at": v.pos, "worth": n * 60.0}
	return best


# --- Discord Lily ---

## One tick of a maddened bug: after the nearest other bug it can touch, or standing lost when alone.
static func _rage(sim: RefCounted, b: Dictionary, s: Dictionary) -> void:
	var foe: Dictionary = sim.find(b.get("prey", -1))
	if foe.is_empty() or foe.hp <= 0.0 or (sim.tick + b.id) % 8 == 0:
		foe = {}
		var bd := INF
		for o: Dictionary in sim.near(b.pos, SCENT):
			if o.id == b.id or o.get("lift", 0.0) > 0.0 or D.BUGS[o.kind].get("air", false) and not (s.get("air", false) or s.has("hooks")):
				continue
			var d: float = o.pos.distance_to(b.pos) - D.BUGS[o.kind].r
			if d < bd:
				bd = d
				foe = o
		b.prey = foe.get("id", -1)
	if foe.is_empty():
		b.aim += (2.2 if b.id % 2 == 0 else -2.2) * DT
		return
	var way: Vector2 = foe.pos - b.pos
	b.aim = way.angle()
	if way.length() - s.r - D.BUGS[foe.kind].r > s.reach + 0.05:
		sim._bug_step(b, way.normalized() * sim.bug_speed(b) * DT)
		return
	b.biting = true
	if b.cd > 0.0:
		return
	b.cd = 1.0 / s.rate
	if s.has("burst"):
		# It swells and bursts among its own, and leaves no bile for your troops.
		b.burst = true
		for o: Dictionary in sim.near(b.pos, s.burst.radius):
			if o.id != b.id:
				sim._hurt_bug(o, s.burst.dmg * b.mad_more)
		sim.events.append({"type": "bile", "pos": b.pos, "radius": s.burst.radius})
		sim._hurt_bug(b, INF)
		return
	for o: Dictionary in sim.near(foe.pos, s.smash) if s.has("smash") else [foe]:
		if o.id != b.id:
			sim._hurt_bug(o, s.dmg * b.mad_more)
	if s.has("smash"):
		sim.events.append({"type": "smash", "id": b.id, "kind": b.kind, "pos": foe.pos, "radius": s.smash})
	sim.events.append({"type": "bite", "id": b.id, "target": foe.id, "kind": b.kind, "pos": b.pos, "to": foe.pos, "ranged": s.reach > 1.0})


## The thickest bunch in reach that is not maddened yet.
static func _advise_discord(sim: RefCounted, u: Dictionary, a: Dictionary) -> Dictionary:
	var foes: Array = sim.near(u.pos, a.reach)
	var best := {}
	for i in range(0, foes.size(), maxi(1, foes.size() / 12)):
		var at: Vector2 = foes[i].pos
		if at.distance_to(u.pos) > a.reach or sim.zones.any(func(z: Dictionary) -> bool: return z.kind == "discord" and z.pos.distance_to(at) < z.radius + a.radius):
			continue
		var n: int = sim.near(at, a.radius).size()
		if n >= 5 and n * 100.0 > best.get("worth", 0.0):
			best = {"at": at, "worth": n * 100.0}
	return best


# --- Root Smith ---

static func _tend(sim: RefCounted, u: Dictionary, more: float) -> void:
	if u.room < 0:
		return
	for z: Dictionary in sim.zones:
		if z.kind == "tend" and z.room == u.room:
			z.t = TENDED
			return
	sim.zones.append({"kind": "tend", "room": u.room, "pos": u.pos, "more": more, "t": TENDED})
