extends RefCounted
## Beasts: the abilities and traits only this pack has. Squad calls every kit's hooks (docs/units/kits.md).
## `sim` is the Squad; it is untyped because Squad preloads this file.

const D := preload("res://sim/squad_defs.gd")
const TICKS := ["burst", "mingle", "sting", "consume"] # the pack, passives and abilities `tick` is for
const DT := D.DT
const LOOK := 3 # ticks between two looks round for a rolling one
const JAM := 0.5 # seconds one rolls against something before it bursts there or gives up
const WAIT := 1.0 # and that it then waits before it tries again
const WANDER := 10 # ticks between a changeling's changes of heart
const FETCHED := 4.0 # seconds in which nobody else pulls the same one
const HEALTHY := 0.7 # share of health an ally needs before it is drunk from
const SPARE := 4.0 # and times what is drunk


## False refuses a cast before anything is paid for it.
static func can_use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2) -> bool:
	if a.name == "abduct":
		return not _prey(sim, u, a, at).is_empty()
	return true


## Does a paid cast of one of this pack's own abilities.
static func use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2, power: float) -> void:
	match a.name:
		"fungus":
			sim.zones.append({"kind": "fungus", "pos": at, "radius": a.radius, "dps": a.dmg * power / a.time, "t": a.time})
		"changeling":
			var room: int = sim.nearest_room(u.pos)
			var y: Dictionary = sim._add_unit(a.kind, sim.room_point(room, u.pos), u.rank, room)
			y.expires = float(a.life)
			sim.events.append({"type": "hatch", "id": u.id, "kind": u.kind, "pos": y.pos})
			_wander(sim, y)
		"abduct":
			var b := _prey(sim, u, a, at)
			if sim.unbowed(b.kind):
				return
			var dir: Vector2 = (b.pos - u.pos).normalized()
			b.pin = 0.0
			b.fetched = FETCHED
			b.stun = maxf(b.stun, a.get("stun", 0.0))
			sim.fling(b, u.pos + dir * (sim.ustats(u).r + D.BUGS[b.kind].r))


## Once a tick for every unit; `p` is its passive traits.
static func tick(sim: RefCounted, u: Dictionary, s: Dictionary, p: Dictionary) -> void:
	if u.hp <= 0.0:
		return
	if p.get("burst", false) and p.has("charge") and sim.state == "wave":
		_roll(sim, u, s, p)
	if p.get("mingle", false) and (sim.tick + u.id) % WANDER == 0:
		_wander(sim, u)
	if p.has("sting"):
		_sting(sim, u, s, p.sting)
	if p.has("consume"):
		_consume(sim, u, p.consume)


## Once per blow, after the wind-up. True when it was handled here.
static func attack(sim: RefCounted, u: Dictionary, s: Dictionary, foe: Dictionary, dmg: float) -> bool:
	if not s.get("passive", {}).has("corrupt") or D.BUGS[foe.kind].weight == "heavy":
		return false
	# A corrupter goes for the heavy ones in its reach before the nearest.
	var best := {}
	var bd := INF
	var span: float = sim.reach(u, s) + s.r
	for b: Dictionary in sim.near(u.pos, span):
		var d: float = b.pos.distance_to(u.pos)
		if D.BUGS[b.kind].weight == "heavy" and d < bd:
			bd = d
			best = b
	if best.is_empty():
		return false
	u.target = best.id
	u.aim = (best.pos - u.pos).angle()
	sim._fire(u, s, best, dmg)
	sim.events.append({"type": "shoot", "id": u.id, "kind": u.kind, "pos": u.pos, "dir": u.aim})
	return true


## A shot arriving; `target` is empty if its bug is gone.
static func landed(sim: RefCounted, shot: Dictionary, target: Dictionary) -> void:
	var p: Dictionary = shot.get("edge", {}).get("passive", {})
	if p.has("corrupt") and not target.is_empty():
		sim.expose(target, p.corrupt.more, p.corrupt.time)
	if p.has("sow"):
		_sow(sim, shot, target, p.sow)


## Once a tick for every zone. True when the kind is this pack's own (Squad then leaves it alone).
static func zone(sim: RefCounted, z: Dictionary) -> bool:
	if z.kind != "fungus":
		return false
	for b: Dictionary in sim.near(z.pos, z.radius):
		if not sim.unbowed(b.kind):
			b.pin = maxf(b.get("pin", 0.0), 0.1)
		sim._hurt_bug(b, z.dps * DT, DT, true)
	return true


## The bug a tongue aimed at `at` takes: the heavy one nearest it, else the nearest.
static func _prey(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2) -> Dictionary:
	if sim.aimed_at != -1:
		return sim.find(sim.aimed_at)
	var best := {}
	var bd := INF
	for b: Dictionary in sim.near(at, D.PICK):
		var d: float = b.pos.distance_to(at) + (0.0 if D.BUGS[b.kind].weight == "heavy" else 100.0)
		if d < bd and b.pos.distance_to(u.pos) <= a.reach + D.BUGS[b.kind].r and not sim.unbowed(b.kind):
			bd = d
			best = b
	return best


## Rolls at the nearest bug it can touch without leaving its area. It never goes back to where it
## stood: when nothing is left to roll at, it waits where it got to.
static func _roll(sim: RefCounted, u: Dictionary, s: Dictionary, p: Dictionary) -> void:
	u.dash_cd = 1.0 # Squad's own charge would bring it back to its post
	u.roll_wait = u.get("roll_wait", 0.0) - DT
	if u.roll_wait > 0.0:
		return
	if u.order.type in ["move", "attack_own"]:
		return
	var going: bool = u.order.type == "attack"
	if (sim.tick + u.id) % LOOK == 0:
		var foe := _in_way(sim, u, s, p.charge.range)
		if foe.is_empty():
			if going:
				u.order = sim._rest(u.pos)
			return
		if not going:
			u.jam = 0.0
			sim.events.append({"type": "charge", "id": u.id, "kind": u.kind, "pos": u.pos, "to": foe.pos})
			going = true
		u.order = {"type": "attack", "at": foe.pos, "target": foe.id}
	if not going:
		return
	u.dash = 0.1
	var at: Vector2 = u.get("rolled", u.pos)
	u.jam = u.get("jam", 0.0) + DT if at.distance_to(u.pos) < s.speed * DT * 0.3 else 0.0
	u.rolled = u.pos
	if u.jam > JAM:
		u.jam = 0.0
		if not sim.near(u.pos, p.death.radius * 0.8).is_empty():
			sim._hurt_squad(u, INF)
			return
		u.order = sim._rest(u.pos)
		u.dash = 0.0
		u.roll_wait = WAIT


## The bug nearest to touching `u`, of those it can touch from inside its area.
static func _in_way(sim: RefCounted, u: Dictionary, s: Dictionary, span: float) -> Dictionary:
	var best := {}
	var bd := INF
	for b: Dictionary in sim.near(u.pos, span + s.r):
		var r: float = D.BUGS[b.kind].r
		var gap: float = b.pos.distance_to(u.pos) - r
		if gap >= bd or b.get("lift", 0.0) > 0.0 or not D.can_hit(s, D.BUGS[b.kind].get("air", false)):
			continue
		if u.room >= 0 and sim.room_at(b.pos) != u.room and sim.room_point(u.room, b.pos).distance_to(b.pos) > (s.r + r + s.range) * 0.9:
			continue
		bd = gap
		best = b
	return best


## A changeling keeps to the middle of the bugs in its area, or waits where they come in.
static func _wander(sim: RefCounted, u: Dictionary) -> void:
	if u.room < 0:
		return
	var mid := Vector2.ZERO
	var here: Array = sim.bugs.filter(func(b: Dictionary) -> bool: return b.hp > 0.0 and sim.room_at(b.pos) == u.room)
	for b: Dictionary in here:
		mid += b.pos / here.size()
	var goal: Vector2 = sim.rooms[u.room].mouth + sim.rooms[u.room].into * 0.5
	var bd := INF
	for b: Dictionary in here:
		var d: float = b.pos.distance_squared_to(mid)
		if d < bd:
			bd = d
			goal = b.pos
	u.order = {"type": "move", "at": goal, "target": -1}
	u.best = INF
	u.since = 0.0
	u.stuck = 0.0


## A healer with nobody hurt in reach stings the nearest bug.
static func _sting(sim: RefCounted, u: Dictionary, s: Dictionary, sting: Dictionary) -> void:
	if u.cd > 0.0 or u.order.type == "move":
		return
	var foe := {}
	var bd := INF
	for b: Dictionary in sim.near(u.pos, sting.range + s.r):
		var d: float = b.pos.distance_to(u.pos)
		if d < bd:
			bd = d
			foe = b
	if foe.is_empty() or sim.units.any(func(v: Dictionary) -> bool: return v.room == u.room and v.hp < v.max_hp * 0.999 and v.pos.distance_to(u.pos) <= s.range):
		return
	u.cd = 1.0 / (sting.rate * (1.0 + sim.buffs.rate + u.aura_rate))
	u.aim = (foe.pos - u.pos).angle()
	var hit := {"role": "ranged", "dmg": sting.dmg, "bonus": sting.get("bonus", {})}
	sim._fire(u, hit, foe, sting.dmg * sim.rank_power(u) * (1.0 + sim.buffs.dmg + u.aura_dmg) * D.ALLY_POWER)
	sim.events.append({"type": "shoot", "id": u.id, "kind": u.kind, "pos": u.pos, "dir": u.aim})


## Low on energy in a fight, it drinks from the healthiest ally in reach, which always lives.
static func _consume(sim: RefCounted, u: Dictionary, c: Dictionary) -> void:
	u.sip = u.get("sip", 0.0) - DT
	if u.sip > 0.0 or u.energy >= c.below or sim.state != "wave":
		return
	var best := {}
	for v: Dictionary in sim.units:
		if v.id == u.id or v.room != u.room or v.has("expires") or v.hp < v.max_hp * HEALTHY or v.hp < c.hp * SPARE or v.pos.distance_to(u.pos) > c.reach:
			continue
		if best.is_empty() or v.hp > best.hp:
			best = v
	if best.is_empty():
		return
	u.sip = c.every
	best.hp -= c.hp
	u.energy = minf(D.ENERGY.max, u.energy + c.energy)
	sim.events.append({"type": "consume", "id": u.id, "kind": u.kind, "pos": u.pos, "to": best.pos})


## The shot is a live larva: it lands just short of its bug and fights on, up to `max` for each parent.
static func _sow(sim: RefCounted, shot: Dictionary, target: Dictionary, sow: Dictionary) -> void:
	var by: int = shot.get("by", -1)
	if sim.units.filter(func(v: Dictionary) -> bool: return v.get("sown", -1) == by and v.hp > 0.0).size() >= int(sow.max):
		return
	var back: Vector2 = (shot.from - shot.to).normalized()
	var at: Vector2 = shot.to
	if not target.is_empty():
		at += back * (D.BUGS[target.kind].r + D.stats(sow.kind).r)
	if not sim.walkable(Vector2i(at.floor())):
		at = shot.to
	if not sim.walkable(Vector2i(at.floor())):
		return
	# Between two areas it belongs to none and goes where it likes; it does not live long.
	var y: Dictionary = sim._add_like(sim._unit(by), sow.kind, at, 1, sim.room_at(at))
	y.pos = at
	y.last = at
	y.was = at
	y.sown = by
	y.expires = float(sow.life)
	y.order = {"type": "stop", "at": at, "target": -1}
	sim.events.append({"type": "hatch", "id": by, "kind": shot.kind, "pos": at})
