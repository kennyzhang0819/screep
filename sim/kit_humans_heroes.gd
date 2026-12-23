extends RefCounted
## Humans, the second batch of heroes: what only these units do. Squad calls the hooks (docs/units/kits.md).
## `sim` is the Squad; it is untyped because Squad preloads this file.

const D := preload("res://sim/squad_defs.gd")
const TICKS := [] # the pack, passives and abilities `tick` is for
const DT := D.DT
const LOOK := 3 # ticks between two looks at who stands in a pool and what burns near it
const THROW := 0.22 # seconds an arm takes to let go of a jug or a bomb
const SOON := DT * 1.5 # a blast with this long to go goes off this tick
## What sets oil alight; a unit can also say so itself with "fire": true.
const CONES := {"flamer": true, "incinerator": true, "strongarm": true, "torcher": true, "igniter": true, "dragon": true}
const SHOTS := {"welder": true, "forgemaster": true, "sapper": true, "demolisher": true, "howitzer": true, "bastion": true, "iron_sergeant": true,
	"war_engine": true, "snapmine": true, "skyhawk": true, "chopper": true, "mortar": true}
const LINES := {"buggy": true}
const RAYS := {"sun_reed": true, "dew_lens": true}
const BLASTS := {"meteor": true, "barrage": true, "nuke": true, "charge": true}


## False refuses a cast before anything is paid for it.
static func can_use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2) -> bool:
	match a.name:
		"oil":
			return sim.passable(Vector2i(at.floor()))
		"harpoon":
			return not u.has("reel") and u.pos.distance_to(_floor_near(sim, at)) > 1.0
		"fuse_bomb":
			return not _mark(sim, at).is_empty()
	return true


## Does a paid cast of one of this file's own abilities.
static func use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2, power: float) -> void:
	var far: float = u.pos.distance_to(at)
	match a.name:
		"oil":
			var own: Array = sim.zones.filter(func(z: Dictionary) -> bool: return z.kind == "oil" and z.owner == u.id)
			if own.size() >= int(a.max):
				sim.zones.erase(own[0])
			var fly: float = THROW + maxf(0.1, far / 14.0)
			sim.zones.append({"kind": "oil", "owner": u.id, "pos": at, "from": u.pos, "fly": fly, "span": fly, "radius": a.radius, "slow": a.slow, "dps": a.dps * power,
				"burn": a.burn, "spark": a.spark, "wade": 0.0, "lit": false, "t": float(a.time)})
		"harpoon":
			var to := _floor_near(sim, at)
			far = u.pos.distance_to(to)
			u.reel = {"from": u.pos, "at": u.pos, "to": to, "room": sim.room_at(to), "t": 0.0, "out": far / a.hook, "fly": far / a.speed, "dmg": a.dmg * power, "then": {}}
			_hang(u)
		"fuse_bomb":
			var b := _mark(sim, at)
			var fly: float = THROW + maxf(0.1, u.pos.distance_to(b.pos) / 13.0)
			b.fused = true
			sim.zones.append({"kind": "fuse", "owner": u.id, "bug": b.id, "pos": b.pos, "from": u.pos, "fly": fly, "span": fly, "t": a.time + fly, "time": float(a.time), "last": b.hp,
				"dmg": a.dmg * power, "more": 0.0, "most": a.most * power, "share": a.share, "small": a.radius, "grow": a.grow, "radius": a.radius, "stun": 0.0})


## Once a tick for every unit; `p` is its passive traits.
static func tick(sim: RefCounted, u: Dictionary, s: Dictionary, _p: Dictionary) -> void:
	if u.has("reel"):
		_haul(sim, u, s)


## Once per blow, after the wind-up. True when it was handled here.
static func attack(sim: RefCounted, u: Dictionary, s: Dictionary, _foe: Dictionary, _dmg: float) -> bool:
	if s.dmg > 0.0 and s.has("line") and _burns(LINES, u.kind, s):
		_light_along(sim, u.pos, u.aim, sim.reach(u, s) + s.r)
	return false


## A shot arriving; `target` is empty if its bug is gone.
static func landed(sim: RefCounted, shot: Dictionary, _target: Dictionary) -> void:
	if shot.get("spark", false) or shot.has("toss") or SHOTS.has(shot.kind) or D.UNITS.get(shot.kind, {}).get("fire", false):
		_light_near(sim, shot.to, shot.splash)


## Once a tick for every zone. True when the kind is this file's own (Squad then leaves it alone).
static func zone(sim: RefCounted, z: Dictionary) -> bool:
	match z.kind:
		"oil":
			_pool(sim, z)
		"fuse":
			_fuse(sim, z)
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
static func dues(sim: RefCounted, u: Dictionary) -> int:
	var owed: int = int(D.stats(u.kind).get("passive", {}).get("dues", {}).get("chips", 0))
	if owed <= 0 or u.hp <= 0.0 or u.has("expires"):
		return 0
	sim.events.append({"type": "dues", "id": u.id, "kind": u.kind, "pos": u.pos, "chips": owed})
	return owed


## Where the scripted player should cast `a` now and how much it is worth, as {at, worth}, or {} for not now.
static func advise(sim: RefCounted, u: Dictionary, a: Dictionary) -> Dictionary:
	match a.name:
		"oil":
			var spot := _crowd(sim, u, a.reach, a.radius, 5)
			for z: Dictionary in sim.zones:
				if not spot.is_empty() and z.kind == "oil" and z.pos.distance_to(spot.at) < z.radius + a.radius * 0.5:
					return {}
			return {"at": spot.at, "worth": spot.n * 60.0} if not spot.is_empty() else {}
		"harpoon":
			# Into the thick of it, in his own room: his place in the line is there.
			var spot := _crowd(sim, u, a.reach, a.radius, 5)
			return {"at": spot.at, "worth": spot.n * 90.0} if not spot.is_empty() and spot.at.distance_to(u.pos) > 1.5 else {}
		"fuse_bomb":
			var best := {}
			for b: Dictionary in sim.near(u.pos, a.reach):
				if b.hp > best.get("hp", 100.0) and not b.get("fused", false):
					best = b
			if not best.is_empty():
				return {"at": best.pos, "worth": minf(best.hp, a.most) * 0.5 + sim.near(best.pos, a.radius).size() * 40.0}
	return {}


## The place in reach, on the caster's own floor, with the most bugs round it: {at, n}, or {} under `least`.
static func _crowd(sim: RefCounted, u: Dictionary, reach: float, r: float, least: int) -> Dictionary:
	var foes: Array = sim.near(u.pos, reach)
	var best := {}
	for i in range(0, foes.size(), maxi(1, foes.size() / 12)):
		var at: Vector2 = foes[i].pos
		if sim.room_at(at) != u.room or u.pos.distance_to(at) > reach:
			continue
		var n: int = sim.near(at, r).size()
		if n >= least and n > best.get("n", 0):
			best = {"at": at, "n": n}
	return best


# --- grease monk ---

## A pool slows whoever wades in it, and once lit burns them as well. Laid before the round, it waits for it.
static func _pool(sim: RefCounted, z: Dictionary) -> void:
	if z.fly > 0.0:
		z.fly -= DT
		z.t += DT
		return
	if sim.state == "build" and not z.lit:
		z.t += DT
	var wading: Array = sim._low(sim.near(z.pos, z.radius))
	if z.lit:
		for b: Dictionary in wading:
			sim._hurt_bug(b, z.dps * DT, DT)
	if (sim.tick + int(z.pos.x)) % LOOK != 0:
		if not z.lit and _blasted(sim, z):
			_ignite(sim, z)
		return
	for b: Dictionary in wading:
		sim._afflict(b, {"slow": z.slow, "time": 0.2}, 0.0)
	if z.lit:
		return
	if _blasted(sim, z) or _flamed(sim, z):
		_ignite(sim, z)
		return
	if not wading.is_empty() or z.wade > 0.0:
		z.wade += LOOK * DT
	if z.wade >= z.spark and not z.has("sparked"):
		var u: Dictionary = sim._unit(z.owner)
		if not u.is_empty() and u.hp > 0.0 and not wading.is_empty() and sim.ustats(u).has("ability") and u.pos.distance_to(z.pos) <= sim.ustats(u).ability.reach + z.radius:
			z.sparked = true
			var dir: float = (z.pos - u.pos).angle()
			sim.shots.append({"kind": u.kind, "pos": u.pos, "from": u.pos, "to": z.pos, "target": -1, "dmg": 0.0, "splash": 0.0, "t": 0.0, "flight": maxf(0.2, u.pos.distance_to(z.pos) / 12.0), "lob": true, "spark": true, "by": u.id})
			sim.events.append({"type": "shoot", "id": u.id, "kind": u.kind, "pos": u.pos, "dir": dir})


static func _ignite(sim: RefCounted, z: Dictionary) -> void:
	z.lit = true
	z.t = float(z.burn)
	sim.events.append({"type": "ignite", "pos": z.pos, "radius": z.radius})


## Whether burning ground, burning oil or a blast about to go off touches the pool.
static func _blasted(sim: RefCounted, z: Dictionary) -> bool:
	for o: Dictionary in sim.zones:
		var hot: bool = o.kind == "napalm" or BLASTS.has(o.kind) and o.t <= SOON or o.kind == "oil" and o.lit
		if hot and o.t > -SOON and o.pos.distance_to(z.pos) <= o.radius + z.radius:
			return true
	return false


## Whether a flame, a fire turret or a burning ray is on the pool.
static func _flamed(sim: RefCounted, z: Dictionary) -> bool:
	for u: Dictionary in sim.units:
		if u.firing:
			var s: Dictionary = sim.ustats(u)
			if s.role == "cone" and _burns(CONES, u.kind, s) and _on(z, u.pos, u.aim, s.range + s.r):
				return true
			if s.role == "beam" and RAYS.has(u.kind) and _under(sim, z, u.beam):
				return true
		elif RAYS.has(u.kind) and u.cd > 0.0 and _under(sim, z, u.target):
			return true
	for t: Dictionary in sim.turrets:
		if t.kind == "flame" and t.firing and _on(z, t.pos, t.aim, D.TURRETS.flame.range):
			return true
	return false


static func _burns(list: Dictionary, kind: String, s: Dictionary) -> bool:
	return list.has(kind) or s.get("fire", false)


static func _under(sim: RefCounted, z: Dictionary, id: int) -> bool:
	var b: Dictionary = sim.find(id) if id != -1 else {}
	return not b.is_empty() and b.pos.distance_to(z.pos) <= z.radius


## Whether a jet from `at` along `aim`, `reach` long, crosses the pool.
static func _on(z: Dictionary, at: Vector2, aim: float, reach: float) -> bool:
	return Geometry2D.get_closest_point_to_segment(z.pos, at, at + Vector2.from_angle(aim) * reach).distance_to(z.pos) <= z.radius


static func _light_along(sim: RefCounted, at: Vector2, aim: float, reach: float) -> void:
	for z: Dictionary in sim.zones:
		if z.kind == "oil" and not z.lit and z.fly <= 0.0 and _on(z, at, aim, reach):
			_ignite(sim, z)


static func _light_near(sim: RefCounted, at: Vector2, r: float) -> void:
	for z: Dictionary in sim.zones:
		if z.kind == "oil" and not z.lit and z.fly <= 0.0 and z.pos.distance_to(at) <= z.radius + r:
			_ignite(sim, z)


# --- harpooner ---

## The floor nearest `at`, in whatever room that is.
static func _floor_near(sim: RefCounted, at: Vector2) -> Vector2:
	return at if sim.room_at(at) >= 0 and sim.walkable(Vector2i(at.floor())) else sim.room_point(sim.nearest_room(at), at)


## While he braces and flies he does nothing else.
static func _hang(u: Dictionary) -> void:
	u.order = {"type": "hold", "at": u.pos, "target": -1, "reel": true}
	u.queue.clear()
	u.wind = 0.0
	u.cd = maxf(u.cd, 0.1)
	u.aim = (u.reel.to - u.reel.from).angle()


static func _haul(sim: RefCounted, u: Dictionary, s: Dictionary) -> void:
	var r: Dictionary = u.reel
	if u.pos.distance_to(r.at) > 1.0:
		# Something else has moved him: he lets go of the cable.
		u.erase("reel")
		if u.air:
			u.air = false
			u.room = sim.nearest_room(u.pos)
			sim._blink(u, sim.room_point(u.room, u.pos), u.room)
		return
	if not u.order.has("reel"):
		r.then = u.order # told to do something on the way, he does it once he is down
	_hang(u)
	r.t += DT
	if r.t < r.out:
		r.at = u.pos
		return
	if not u.air:
		u.air = true
		r.from = u.pos
		sim.events.append({"type": "reel", "id": u.id, "kind": u.kind, "pos": u.pos, "to": r.to})
	var k: float = minf(1.0, (r.t - r.out) / r.fly)
	u.pos = r.from.lerp(r.to, k)
	r.at = u.pos
	if k < 1.0:
		return
	u.air = false
	u.erase("reel")
	sim._blink(u, r.to, r.room)
	var a: Dictionary = s.ability
	for b: Dictionary in sim.within(s, r.to, a.radius):
		b.stun = maxf(b.stun, a.stun)
		sim._hurt_bug(b, r.dmg)
	sim.events.append({"type": "boom", "pos": r.to, "radius": a.radius, "kind": "harpooner"})
	if not r.then.is_empty():
		sim.order([u.id], r.then.type, r.then.at, r.then.target)


# --- fuse sister ---

## The bug a bomb thrown at `at` sticks to: one with no bomb on it yet.
static func _mark(sim: RefCounted, at: Vector2) -> Dictionary:
	if sim.aimed_at != -1:
		return sim.find(sim.aimed_at)
	var best := {}
	var bd := INF
	for b: Dictionary in sim.near(at, D.PICK):
		var d: float = b.pos.distance_to(at) - D.BUGS[b.kind].r
		if d < bd and b.hp > 0.0 and not b.get("fused", false):
			bd = d
			best = b
	return best


## The bomb rides on its bug and swells with all the health the bug loses, whoever takes it.
static func _fuse(sim: RefCounted, z: Dictionary) -> void:
	var b: Dictionary = sim.find(z.bug)
	var gone: bool = not b.has("fused")
	if not gone:
		z.pos = b.pos
	if z.fly > 0.0:
		z.fly -= DT
		z.last = b.get("hp", 0.0)
		z.t = maxf(z.t, DT) # in the air it never goes off
		return
	if not gone:
		var now: float = maxf(0.0, b.hp)
		z.more = minf(z.most, z.more + maxf(0.0, z.last - now) * z.share)
		z.last = now
		z.radius = z.small + z.grow * z.more / z.most
	if not gone and b.hp > 0.0 and z.t > 0.0:
		return
	z.dmg += z.more
	if not gone:
		b.erase("fused")
	sim._blow(z)
	_light_near(sim, z.pos, z.radius)
	z.t = 0.0
