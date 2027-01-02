extends RefCounted
## Plants: the abilities and traits only this pack has. Squad calls every kit's hooks (docs/units/kits.md).
## `sim` is the Squad; it is untyped because Squad preloads this file.

const D := preload("res://sim/squad_defs.gd")
const TICKS := ["stride", "canopy", "drones"] # the pack, passives and abilities `tick` is for
const DT := D.DT
const TRIP := 0.2 # how close to a stasis trap's middle a bug's edge sets it off
const SHOT_SPEED := 14.0
const PERCH := 1.0 # how far from its bug a drone hovers to shoot


## False refuses a cast before anything is paid for it.
static func can_use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2) -> bool:
	match a.name:
		"shade":
			return not u.has("shade") and u.pos.distance_to(_ground_near(sim, u, at)) > 0.3
		"lift":
			return u.get("holding", -1) == -1 and not _bug_at(sim, at).is_empty()
		"stasis":
			return sim.passable(Vector2i(at.floor()))
	return true


## Does a paid cast of one of this pack's own abilities.
static func use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2, power: float) -> void:
	match a.name:
		"shade":
			u.shade = {"pos": u.pos, "from": u.pos, "to": _ground_near(sim, u, at), "t": float(a.time), "time": float(a.time)}
		"nova_ball":
			var far: float = u.pos.distance_to(at)
			sim.zones.append({"kind": "nova_ball", "owner": u.id, "pos": u.pos, "to": at, "speed": a.speed, "radius": a.radius, "dmg": a.dmg * power, "venom": a.get("venom", 0.0) * power, "t": far / a.speed + 1.0, "stun": 0.0, "low": a.get("hits", "") == "ground", "spell": true})
		"lift":
			var b := _bug_at(sim, at)
			u.holding = b.id
			u.hold_t = float(a.time)
			u.drain = float(a.drain)
			u.queue.clear()
			u.order = sim._rest(u.pos)
			b.lift = 0.1
			b.biting = false
			b.target = -1
		"align":
			u.aligned = float(a.time)
		"stasis":
			var own: Array = sim.zones.filter(func(z: Dictionary) -> bool: return z.kind == "stasis" and z.owner == u.id)
			if own.size() >= int(a.max):
				sim.zones.erase(own[0])
			sim.zones.append({"kind": "stasis", "owner": u.id, "pos": at, "radius": a.radius, "time": a.time, "t": 1e6, "arm": a.arm, "armed": false})
		"timewarp":
			sim.zones.append({"kind": "timewarp", "pos": at, "radius": a.radius, "slow": a.slow, "t": float(a.time)})


## Once a tick for every unit; `p` is its passive traits.
static func tick(sim: RefCounted, u: Dictionary, s: Dictionary, p: Dictionary) -> void:
	if u.has("shade"):
		_walk_shade(sim, u)
	if u.get("holding", -1) != -1:
		_hold_up(sim, u)
	if u.get("aligned", 0.0) > 0.0:
		u.aligned = maxf(0.0, u.aligned - DT)
	if p.has("stride") and not u.walking and sim.room_at(u.pos) < 0:
		_step_down(sim, u)
	if p.has("canopy"):
		for v: Dictionary in sim.units:
			if v.id != u.id and v.pos.distance_to(u.pos) <= p.canopy.radius and not D.stats(v.kind).get("passive", {}).has("canopy"):
				v.veil = maxf(v.veil, 0.2)
	if p.has("drones"):
		_fly_drones(sim, u, p.drones)


## Once per blow, after the wind-up. True when it was handled here.
static func attack(sim: RefCounted, u: Dictionary, s: Dictionary, foe: Dictionary, dmg: float) -> bool:
	if s.dmg <= 0.0:
		return true # unarmed, even when told to attack
	if s.has("sweep"):
		_sweep(sim, u, s, foe, dmg)
		return true
	if s.get("double", false):
		sim._fire(u, s, foe, dmg)
		sim._fire(u, s, foe, dmg)
		sim.shots[-1].flight += 0.1
		sim.events.append({"type": "shoot", "id": u.id, "kind": u.kind, "pos": u.pos, "dir": u.aim})
		return true
	return false


## A shot arriving; `target` is empty if its bug is gone.
static func landed(_sim: RefCounted, _shot: Dictionary, _target: Dictionary) -> void:
	pass


## Once a tick for every zone. True when the kind is this pack's own (Squad then leaves it alone).
static func zone(sim: RefCounted, z: Dictionary) -> bool:
	match z.kind:
		"nova_ball":
			var next: Vector2 = z.pos.move_toward(z.to, z.speed * DT)
			var open: bool = sim.walkable(Vector2i(next.floor()))
			if open:
				z.pos = next
			if not open or z.pos == z.to or z.t <= 0.0:
				sim._blow(z)
				z.t = 0.0
		"stasis":
			z.arm -= DT
			z.armed = z.arm <= 0.0
			if z.armed and sim.near(z.pos, TRIP).any(func(b: Dictionary) -> bool: return b.get("lift", 0.0) <= 0.0 and not sim.unbowed(b.kind)):
				for b: Dictionary in sim.near(z.pos, z.radius):
					if sim.unbowed(b.kind):
						continue
					b.stasis = maxf(b.get("stasis", 0.0), z.time)
					b.stun = maxf(b.stun, z.time)
					b.biting = false
				sim.events.append({"type": "boom", "pos": z.pos, "radius": z.radius, "kind": "stasis"})
				z.t = 0.0
		"timewarp":
			for b: Dictionary in sim.near(z.pos, z.radius):
				sim._afflict(b, {"slow": z.slow, "time": 0.2}, 0.0)
		_:
			return false
	return true


## Where a ground unit set down at `at` stands: there, or on its own area's floor if that is none.
static func _ground_near(sim: RefCounted, u: Dictionary, at: Vector2) -> Vector2:
	return at if sim.room_at(at) >= 0 and sim.walkable(Vector2i(at.floor())) else sim.room_point(u.room, at)


## The bug nearest `at` that is not in the air already.
static func _bug_at(sim: RefCounted, at: Vector2) -> Dictionary:
	if sim.aimed_at != -1:
		return sim.find(sim.aimed_at)
	var best := {}
	var bd := INF
	for b: Dictionary in sim.near(at, D.PICK):
		var d: float = b.pos.distance_to(at) - D.BUGS[b.kind].r
		if d < bd and b.get("lift", 0.0) <= 0.0 and not sim.unbowed(b.kind):
			bd = d
			best = b
	return best


static func _walk_shade(sim: RefCounted, u: Dictionary) -> void:
	var sh: Dictionary = u.shade
	sh.t -= DT
	sh.pos = sh.from.lerp(sh.to, clampf(1.0 - sh.t / sh.time, 0.0, 1.0))
	if sh.t > 0.0:
		return
	sim.events.append({"type": "shade", "id": u.id, "kind": u.kind, "pos": u.pos, "to": sh.to})
	sim._blink(u, sh.to, sim.room_at(sh.to))
	u.erase("shade")


## The lift is topped up a moment at a time, so the bug drops by itself if the kite dies.
static func _hold_up(sim: RefCounted, u: Dictionary) -> void:
	var b: Dictionary = sim.find(u.holding)
	u.hold_t -= DT
	u.energy = maxf(0.0, u.energy - u.drain * DT)
	if b.is_empty() or b.hp <= 0.0 or u.hold_t <= 0.0 or u.energy <= 0.0 or not u.order.type in ["stop", "hold"]:
		u.holding = -1
		if not b.is_empty():
			b.lift = 0.0
		return
	b.lift = 0.1
	u.aim = (b.pos - u.pos).angle()


## Long legs stopped over rock or a hall walk on to the nearest area's floor.
static func _step_down(sim: RefCounted, u: Dictionary) -> void:
	var o: Dictionary = u.order
	if o.type in ["move", "attack_move"] and o.target < 0 and sim.room_at(o.at) >= 0 or o.type in ["board", "load"]:
		return
	u.order = {"type": "move", "at": sim.footing(u, u.pos), "target": -1}
	u.best = INF
	u.since = 0.0


## Burns a row across the line of fire, `half` tiles either side of the bug and `width` deep.
static func _sweep(sim: RefCounted, u: Dictionary, s: Dictionary, foe: Dictionary, dmg: float) -> void:
	var way := Vector2.from_angle(u.aim)
	var side := way.orthogonal()
	for b: Dictionary in sim.within(s, foe.pos, s.sweep.half + s.sweep.width):
		var d: Vector2 = b.pos - foe.pos
		var r: float = D.BUGS[b.kind].r
		if absf(d.dot(side)) <= s.sweep.half + r and absf(d.dot(way)) <= s.sweep.width / 2.0 + r:
			sim._hurt_bug(b, dmg * D.edge(s, D.BUGS[b.kind].weight))
	sim.events.append({"type": "sweep", "id": u.id, "kind": u.kind, "pos": u.pos, "a": foe.pos - side * s.sweep.half, "b": foe.pos + side * s.sweep.half})


## Whom a carrier's drones go for: whom they are at already, unless he is gone, or out of `reach` while another is in it, or
## somebody more dangerous has come in reach.
static func _drone_prey(sim: RefCounted, u: Dictionary, p: Dictionary) -> Dictionary:
	if sim.shut_off(u):
		return {}
	var own: float = D.stats(u.kind).r
	var now: Dictionary = sim.find(u.target) if u.target != -1 else {}
	var gap := INF
	if now.has("slow") and now.hp > 0.0:
		gap = now.pos.distance_to(u.pos) - own - sim.keep_r(now)
	if gap > p.leash:
		now = {}
	if (sim.tick + u.id) % (3 if now.is_empty() else 8) != 0:
		return now
	var best := now if gap <= p.reach else {}
	var rank: int = sim.danger(u, best) if not best.is_empty() else -1
	var least := INF
	for b: Dictionary in sim.near(u.pos, p.reach + own):
		var k: int = sim.danger(u, b)
		var d: float = b.pos.distance_squared_to(u.pos)
		if k > rank or k == rank and least < INF and (d < least or d == least and b.id < best.id):
			rank = k
			least = d
			best = b
	return best if not best.is_empty() else now


static func _drone(u: Dictionary, life: float) -> Dictionary:
	return {"pos": u.pos, "target": -1, "cd": 0.0, "aim": 0.0, "life": life}


## The drones of a carrier, as in StarCraft II: it launches them all at one enemy within `reach`, and they stay with him until he
## is dead or farther than `leash`, whatever their mother does meanwhile. Then the next in reach, or home. Each lasts `life`
## seconds in the field; a new one grows every `rebuild` seconds.
static func _fly_drones(sim: RefCounted, u: Dictionary, p: Dictionary) -> void:
	var n := int(p.n)
	if not u.has("drones"):
		u.drones = []
		# The first ones wear out one after another, not all at once.
		for i in n:
			u.drones.append(_drone(u, p.life * (0.5 + 0.5 * (i + 1) / n)))
		u.drone_t = float(p.rebuild)
	if u.drones.size() < n:
		u.drone_t -= DT
		if u.drone_t <= 0.0:
			u.drone_t = float(p.rebuild)
			u.drones.append(_drone(u, p.life))
	var prey := _drone_prey(sim, u, p)
	u.target = prey.get("id", -1)
	for d: Dictionary in u.drones:
		d.target = u.target
	if not prey.is_empty():
		u.aim = (prey.pos - u.pos).angle()
	var power: float = sim.rank_power(u) * (1.0 + sim.buffs.dmg + u.aura_dmg) * D.ALLY_POWER
	for i in u.drones.size():
		var d: Dictionary = u.drones[i]
		d.cd -= DT
		var out := Vector2.from_angle(i * TAU / n + sim.tick * 0.01)
		var b: Dictionary = sim.find(d.target) if d.target != -1 else {}
		var goal: Vector2 = u.pos + out * (D.stats(u.kind).r + 0.4) if b.is_empty() else b.pos + out * PERCH
		if d.pos.distance_to(goal) > 0.05:
			d.aim = (goal - d.pos).angle()
		d.pos = d.pos.move_toward(goal, p.speed * DT)
		if b.is_empty():
			continue
		d.life -= DT
		d.aim = (b.pos - d.pos).angle()
		var gap: float = d.pos.distance_to(b.pos)
		if d.cd <= 0.0 and gap <= PERCH + 1.0:
			d.cd = 1.0 / (p.rate * (1.0 + sim.buffs.rate + u.aura_rate))
			sim.shots.append({"kind": u.kind, "pos": d.pos, "from": d.pos, "to": b.pos, "target": b.id, "dmg": p.dmg * power, "splash": 0.0, "t": 0.0, "flight": maxf(0.1, gap / SHOT_SPEED), "lob": false})
			sim.events.append({"type": "shoot", "id": u.id, "kind": u.kind, "pos": d.pos, "dir": d.aim, "drone": true})
	u.drones = u.drones.filter(func(d: Dictionary) -> bool: return d.life > 0.0)
