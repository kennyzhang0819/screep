extends RefCounted
## The abilities of the casters, each whole in its entry in the pack JSON: any unit may have any of them, whatever its kind,
## pack or weight and whether it flies (docs/units/kits.md). Also when a unit that has a choice uses which.
## `sim` is one side of a match (mission.gd); it is untyped because Squad preloads this file.

const D := preload("res://sim/squad_defs.gd")
const Late := preload("res://sim/kit_late.gd")
const TICKS := [] # the pack, passives and abilities `tick` is for
const DT := D.DT
const TAKES := ["leash", "deadeye", "backfire", "cling", "jam", "mirage"] # those that take one body
const PLANNED := ["leash", "sprout", "deadeye", "blackout", "backfire", "haze", "cling", "jam", "corrode", "mirage", "reveal", "storm", "fungus", "nuke", "abduct", "lull", "tangle"] # those whose time and place are found here
const HELD := 2 # ticks a cast that lasts keeps its caster busy, renewed each tick
const NEAR := 1.5 # tiles short of the nearest enemy that young come up
const ASIDE := 0.45 # tiles between them, by the root of their number
const FAR := 4.0 # range from which on it is worth pulling somebody out of his line
const MINOR := 25.0 # energy that a cast is counted as at least
const PAR := 50.0 # energy of a cast that is worth 1 if it takes an average enemy out of the fight
## What part of whoever it hits a spell takes out of the fight, or how much of its damage counts, since not all of it lands.
const PART := {"storm": 0.7, "fungus": 0.25, "nuke": 0.6, "leash": 1.5, "haze": 0.5, "jam": 0.7, "corrode": 0.25, "reveal": 0.8, "abduct": 0.7, "energy": 0.6, "young": 0.4, "sham": 0.6, "warp": 0.2, "trap": 0.5, "lull": 0.5, "tangle": 0.3}


## False refuses a cast before anything is paid for it.
static func can_use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2) -> bool:
	return not a.name in TAKES or not _mark(sim, u, a, at).is_empty()


## Does a paid cast of one of these abilities.
static func use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2, power: float) -> void:
	match a.name:
		"leash":
			_take(sim, u, a, _mark(sim, u, a, at))
		"sprout":
			var room: int = sim.nearest_room(at)
			for i in int(a.n):
				var y: Dictionary = sim._add_like(u, a.sows, sim.room_point(room, at + Vector2.from_angle(i * 2.4) * ASIDE * sqrt(i)), u.rank, room)
				y.expires = float(a.life)
				sim._send_out(y)
			sim.events.append({"type": "hatch", "id": u.id, "kind": u.kind, "pos": at})
		"deadeye":
			var b := _mark(sim, u, a, at)
			u.busy_to = sim.tick + HELD
			sim.zones.append({"kind": "deadeye", "owner": u.id, "target": b.id, "from": u.pos, "pos": b.pos, "radius": 0.5, "dmg": a.dmg * power, "t": float(a.charge), "time": float(a.charge), "energy": float(a.get("energy", 0.0)),
				"least": u.hp + u.bark - a.nerve * (u.max_hp + u.max_bark)})
		"blackout":
			sim.zones.append({"kind": "blackout", "from": u.pos, "pos": at, "radius": a.radius, "dmg": a.soak * power, "energy": float(a.drain), "t": float(a.fuse), "time": float(a.fuse)})
		"corrode":
			sim.zones.append({"kind": "corrode", "from": u.pos, "pos": at, "radius": a.radius, "armor": float(a.armor), "lasts": float(a.time), "t": float(a.fuse), "time": float(a.fuse)})
		"backfire":
			var b := _mark(sim, u, a, at)
			var had: float = b.body.energy
			b.body.energy = 0.0
			sim._hurt_bug(b, had * a.dmg * power, 1.0, true)
		"haze":
			sim.zones.append({"kind": "haze", "pos": at, "radius": a.radius, "far": float(a.range), "t": float(a.time), "time": float(a.time)})
		"cling":
			var b := _mark(sim, u, a, at)
			sim.zones.append({"kind": "cling", "target": b.id, "pos": b.pos, "radius": a.radius, "dps": a.dmg * power / a.time, "t": float(a.time), "time": float(a.time)})
		"jam":
			_mark(sim, u, a, at).jam = float(a.time)
		"mirage":
			var v := _mark(sim, u, a, at)
			for i in int(a.n):
				var y: Dictionary = sim._add_like(v, v.kind, v.pos, v.rank, v.room)
				y.form = D.sham(v.kind)
				y.sham = float(a.more)
				y.expires = float(a.time)
				y.max_hp = sim.evened(y.max_hp * a.hp)
				y.hp = y.max_hp
				y.max_bark = sim.evened(y.max_bark * a.hp)
				y.bark = y.max_bark
				sim._send_out(y)
			v.copied_to = sim.tick + int(a.time * D.TICK_HZ)
		"lull":
			for b: Dictionary in sim.near(at, a.radius):
				if not b.has("body"):
					b.stun = maxf(b.stun, a.time) # what never fights a side of its own only stands there
				elif b.body.has("rank") and not sim.unbowed(b.kind):
					b.doze = maxf(b.get("doze", 0.0), a.time)
		"reveal":
			for b: Dictionary in sim.near(at, a.radius):
				sim.expose(b, a.more, a.time)
				b.spotted = float(a.time)
				if b.has("body") and sim.rival.hidden(b.body):
					b.body.seen = float(a.time)


## Once a tick for every unit; `p` is its passive traits.
static func tick(_sim: RefCounted, _u: Dictionary, _s: Dictionary, _p: Dictionary) -> void:
	pass


## Once per blow, after the wind-up. True when it was handled here.
static func attack(_sim: RefCounted, _u: Dictionary, _s: Dictionary, _foe: Dictionary, _dmg: float) -> bool:
	return false


## A shot arriving; `target` is empty if its bug is gone.
static func landed(_sim: RefCounted, _shot: Dictionary, _target: Dictionary) -> void:
	pass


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


## Once a tick for every zone. True when the kind is one of these (Squad then leaves it alone).
static func zone(sim: RefCounted, z: Dictionary) -> bool:
	match z.kind:
		"leash":
			_hold(sim, z)
		"deadeye":
			_take_aim(sim, z)
		"blackout":
			if z.t <= 0.0:
				for b: Dictionary in sim.near(z.pos, z.radius):
					_drain(b, z)
				sim.events.append({"type": "boom", "pos": z.pos, "radius": z.radius, "kind": "blackout"})
		"corrode":
			if z.t <= 0.0:
				for b: Dictionary in sim.near(z.pos, z.radius):
					b.rend = maxf(z.armor, b.rend) if b.get("rend_t", 0.0) > 0.0 else float(z.armor)
					b.rend_t = float(z.lasts)
				sim.events.append({"type": "boom", "pos": z.pos, "radius": z.radius, "kind": "corrode"})
		"haze":
			for b: Dictionary in sim.near(z.pos, z.radius):
				if not sim.unbowed(b.kind):
					b.blind = 0.1
					b.blind_to = z.far
		"cling":
			var b: Dictionary = sim.find(z.target)
			if not b.is_empty():
				z.pos = b.pos
			for x: Dictionary in sim.near(z.pos, z.radius):
				if D.BUGS[x.kind].get("air", false) and is_same(sim.clung.get(x.id, z), z):
					sim._hurt_bug(x, z.dps * DT, DT, true)
		_:
			return false
	return true


# --- one body changes sides ---

## `b` fights for `u`'s side. Its own body waits in the other side's `taken`, and gets back what is left of it (`_hold`).
static func _take(sim: RefCounted, u: Dictionary, a: Dictionary, b: Dictionary) -> void:
	var x: Dictionary = b.body
	var other: RefCounted = sim.rival
	other.units = other.units.filter(func(v: Dictionary) -> bool: return v.id != x.id)
	other._ids.erase(x.id)
	sim.bugs = sim.bugs.filter(func(v: Dictionary) -> bool: return v.id != x.id)
	sim.shades.erase(x.id)
	sim._ids.erase(x.id)
	b.hp = 0.0
	var t: Dictionary = sim._add_like(x, x.kind, x.pos, x.rank, 0)
	for i: int in x.get("risen", 0):
		Late.step_up(sim, t, D.stats(x.kind).passive.rise)
	_pass_on(x, t)
	t.expires = a.time + 0.2 # it is given back before
	sim._send_out(t)
	other.taken.append(x)
	u.busy_to = sim.tick + HELD
	sim.zones.append({"kind": "leash", "owner": u.id, "target": t.id, "whose": x.id, "from": u.pos, "pos": t.pos, "radius": 0.5, "t": float(a.time), "time": float(a.time)})
	if a.get("spent", false): # nothing is left of him to hold it, or to stop
		sim.zones[-1].free = true
		u.raised = true
		sim._hurt_squad(u, INF)


## Everything about how a body stands goes from one side's to the other's.
static func _pass_on(from: Dictionary, to: Dictionary) -> void:
	for k: String in ["pos", "energy", "cd", "ab", "aim", "face", "air", "moded", "mode_to", "shift", "mark"]:
		to[k] = from[k]
	for k: String in ["was", "last", "trod"]:
		to[k] = from.pos
	to.hp = to.max_hp * (from.hp / from.max_hp)
	to.bark = to.max_bark * (from.bark / from.max_bark) if from.max_bark > 0.0 else 0.0
	if from.has("waits"):
		to.waits = from.waits.duplicate()
	if from.has("drones"):
		to.drones = from.drones
		to.drone_t = from.drone_t
	for k: String in ["trail", "shade"]:
		to.erase(k)
	to.holding = -1
	to.target = -1
	to.wind = 0.0
	to.dash = 0.0
	to.queue = []
	to.order = {"type": "stop", "at": to.pos, "target": -1}


## While the caster lives and has his hands free the leash holds, or, if it took his life, until its time is up. It is let go when nobody else is left over there: a side has
## not lost while one of its own is only led astray.
static func _hold(sim: RefCounted, z: Dictionary) -> void:
	var other: RefCounted = sim.rival
	var x: Dictionary = {}
	for v: Dictionary in other.taken:
		if v.id == z.whose:
			x = v
	var t: Dictionary = sim._unit(z.target)
	if t.is_empty() or t.hp <= 0.0:
		other.taken = other.taken.filter(func(v: Dictionary) -> bool: return v.id != x.id)
		x.pos = z.pos
		x.hp = 0.0
		other.mourn(x)
		z.t = 0.0
		return
	z.pos = t.pos
	x.pos = t.pos
	x.hp = x.max_hp * (t.hp / t.max_hp)
	var u: Dictionary = sim._unit(z.owner)
	if z.get("free", false) and z.t > 0.0 and not other.units.is_empty():
		z.from = t.pos
		return
	if z.t > 0.0 and not u.is_empty() and u.hp > 0.0 and not sim.silenced(u) and not other.units.is_empty():
		z.from = u.pos
		u.busy_to = sim.tick + HELD
		u.aim = (t.pos - u.pos).angle()
		return
	let_go(sim, x, t)
	z.t = 0.0


## `x`, who fought for `sim`'s side as `t`, is himself again and stands where `t` stood.
static func let_go(sim: RefCounted, x: Dictionary, t: Dictionary) -> void:
	var other: RefCounted = sim.rival
	sim.units = sim.units.filter(func(v: Dictionary) -> bool: return v.id != t.id)
	sim._ids.erase(t.id)
	other.taken = other.taken.filter(func(v: Dictionary) -> bool: return v.id != x.id)
	_pass_on(t, x)
	t.hp = 0.0
	other.units.append(x)
	other._ids[x.id] = x
	other.events.append({"type": "freed", "id": x.id, "kind": x.kind, "pos": x.pos})


# --- the others that last ---

## The aim is lost when its owner is stopped, or hit for more than his `nerve`; nothing is lost when his target is gone.
static func _take_aim(sim: RefCounted, z: Dictionary) -> void:
	var u: Dictionary = sim._unit(z.owner)
	if u.is_empty() or u.hp <= 0.0 or sim.silenced(u) or u.hp + u.bark < z.least:
		sim.events.append({"type": "missed", "id": z.owner, "pos": z.from})
		z.t = 0.0
		return
	var b: Dictionary = sim.find(z.target)
	if b.is_empty() or b.hp <= 0.0:
		u.energy = minf(D.ENERGY.max, u.energy + z.energy)
		z.t = 0.0
		return
	z.from = u.pos
	z.pos = b.pos
	u.aim = (b.pos - u.pos).angle()
	if z.t > 0.0:
		u.busy_to = sim.tick + HELD
		return
	sim._hurt_bug(b, z.dmg, 1.0, true)
	sim.events.append({"type": "deadeye", "id": u.id, "kind": u.kind, "pos": u.pos, "to": b.pos})


## Shields and energy of one body are gone; the shield starts to grow back late, as after any hit.
static func _drain(b: Dictionary, z: Dictionary) -> void:
	var x: Dictionary = b.get("body", {})
	if not x.has("rank"):
		return
	x.bark = maxf(0.0, x.bark - z.dmg)
	x.bark_t = 0.0
	x.ward_t = 0.0
	x.energy = maxf(0.0, x.energy - z.energy)


# --- whom ---

## Whether `a` of `u` can take the body `x` where they stand.
static func can_take(sim: RefCounted, u: Dictionary, a: Dictionary, x: Dictionary) -> bool:
	if a.name == "mirage":
		return x.has("rank") and x.id != u.id and D.armed(sim.ustats(x)) and not (x.champion or x.moded or x.has("expires") or x.has("form")) and x.shift <= 0.0 and x.pos.distance_to(u.pos) <= a.reach
	var y: Dictionary = x.get("body", {})
	if not y.has("rank") or x.pos.distance_to(u.pos) > a.reach + D.BUGS[x.kind].r:
		return false
	match a.name:
		"leash":
			return not y.has("expires") and sim.rival.units.size() > 1 and not sim.unbowed(y.kind)
		"backfire":
			return D.casts(y.kind) and y.energy > 0.0
		"cling":
			return y.air and not sim.zones.any(func(z: Dictionary) -> bool: return z.kind == "cling" and z.target == x.id)
		"jam":
			return D.BUGS[x.kind].weight == "heavy" and x.get("jam", 0.0) <= 0.0 and not sim.unbowed(y.kind)
	return true


## The one nearest `at` that `a` can take.
static func _mark(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2) -> Dictionary:
	if sim.aimed_at != -1:
		return sim.find(sim.aimed_at)
	var best := {}
	var bd := INF
	for x: Dictionary in sim.units if a.name == "mirage" else sim.near(at, D.PICK):
		var d: float = x.pos.distance_to(at)
		if d < bd and can_take(sim, u, a, x):
			bd = d
			best = x
	return best


# --- when, for units that act by themselves ---

## Where to cast `a` now, at whom (`id`, if it takes one body) and what that is worth, as {at, worth, id}, or {} for nowhere. 1 is an
## average enemy of this fight taken out of it for 50 energy.
static func advise(sim: RefCounted, u: Dictionary, a: Dictionary) -> Dictionary:
	if not "rival" in sim or not a.name in PLANNED:
		return {}
	var mean := _mean(sim)
	var got := {}
	match a.name:
		"sprout":
			got = _beside(sim, u, a, mean)
		"mirage":
			got = _likeness(sim, u, a)
		"leash", "deadeye", "backfire", "jam", "abduct":
			got = _best(sim, u, a, mean)
		_:
			got = _spot(sim, u, a, mean)
	if not got.is_empty():
		got.worth /= mean[0] * price(a)
	return got


## What an ability costs, by one of 50 energy.
static func price(a: Dictionary) -> float:
	return maxf(a.get("energy", 0.0), MINOR) / PAR


## What an average unit over there is at stake for (`stake` of a side), and its health with its shield.
static func _mean(sim: RefCounted) -> Array:
	var worth := 0.0
	var tough := 0.0
	var n := 0
	for b: Dictionary in sim.bugs:
		if b.body.has("rank"):
			worth += sim.rival.stake(b.body)
			tough += b.max_hp + b.body.max_bark
			n += 1
	return [worth / n, maxf(1.0, tough / n)] if n > 0 else [1.0, 1.0]


## What casting `a` is worth against one of them who is in it: the part of what he is at stake for that it takes out of the fight.
static func _gain(sim: RefCounted, u: Dictionary, a: Dictionary, b: Dictionary, mean: Array) -> float:
	var x: Dictionary = b.body
	var all: float = b.hp + x.bark
	var at_stake: float = sim.rival.stake(x)
	var hit: float = minf(1.0, a.get("dmg", 0.0) * sim.rank_power(u) / all)
	match a.name:
		"storm", "nuke":
			return at_stake * hit * PART[a.name]
		"fungus":
			return at_stake * (hit + (PART.fungus if not sim.unbowed(x.kind) else 0.0))
		"blackout":
			return at_stake * minf(x.bark + (x.ward if x.ward_t > 0.0 else 0.0), a.soak * sim.rank_power(u)) / all + (minf(x.energy, a.drain) / PAR * mean[0] * PART.energy if D.casts(x.kind) else 0.0)
		"haze":
			return at_stake * PART.haze if not x.air and not sim.unbowed(x.kind) and D.armed(sim.rival.ustats(x)) and sim.rival.ustats(x).range > 1.0 else 0.0
		"corrode":
			return at_stake * PART.corrode if b.get("rend_t", 0.0) < 1.0 else 0.0
		"reveal":
			return at_stake * PART.reveal * ((a.more if b.get("expose_t", 0.0) < 1.0 else 0.0) + (1.0 / (1.0 - D.STEALTH) - 1.0 if b.dim else 0.0))
		"cling":
			return at_stake * hit if x.air else 0.0
		"lull":
			return at_stake * PART.lull if not sim.unbowed(x.kind) and b.stun <= 0.0 and b.get("doze", 0.0) <= 0.0 else 0.0
		"tangle":
			return at_stake * PART.tangle if x.get("knot_to", -1) < sim.tick else 0.0
		"leash":
			return at_stake * PART.leash
		"jam":
			return at_stake * PART.jam if b.stun <= 0.0 and b.get("lift", 0.0) <= 0.0 else 0.0
		"abduct":
			var s: Dictionary = sim.rival.ustats(x)
			return at_stake * PART.abduct if b.get("fetched", 0.0) <= 0.0 and (not D.armed(s) or s.range >= FAR) else 0.0
		"deadeye":
			var left := all
			for z: Dictionary in sim.zones:
				if z.kind == "deadeye" and z.target == b.id:
					left -= z.dmg
			return at_stake * minf(hit, left / all) if left > 0.0 else 0.0
		"backfire":
			return at_stake * minf(1.0, x.energy * a.dmg * sim.rank_power(u) / all) + x.energy / PAR * mean[0] * PART.energy
	return 0.0


## Whether one of the same is at work there already, or on its way.
static func _covered(sim: RefCounted, a: Dictionary, at: Vector2, r: float) -> bool:
	for z: Dictionary in sim.zones:
		if z.kind == a.name and z.pos.distance_to(at) <= z.radius + r:
			return true
	return false


## The place in reach where `a` is worth most, counting everybody round it whom none of the same covers yet.
static func _spot(sim: RefCounted, u: Dictionary, a: Dictionary, mean: Array) -> Dictionary:
	var at := PackedVector2Array()
	var wide := PackedFloat64Array()
	var gains := PackedFloat64Array()
	var ids := PackedInt64Array()
	for b: Dictionary in sim.near(u.pos, a.reach + a.radius):
		if b.body.has("rank"):
			at.append(b.pos)
			ids.append(b.id)
			wide.append(a.radius + D.BUGS[b.kind].r)
			gains.append(0.0 if _covered(sim, a, b.pos, D.BUGS[b.kind].r) else _gain(sim, u, a, b, mean))
	var best := {}
	var most := 0.0
	for i in range(0, at.size(), maxi(1, at.size() / 10)):
		if gains[i] <= 0.0 or at[i].distance_to(u.pos) > a.reach:
			continue
		var sum := 0.0
		for k in at.size():
			if gains[k] > 0.0 and at[k].distance_to(at[i]) <= wide[k]:
				sum += gains[k]
		if sum > most:
			most = sum
			best = {"at": at[i], "worth": sum, "id": ids[i] if a.name == "cling" else -1}
	return best


## Whom in reach `a` is worth most against.
static func _best(sim: RefCounted, u: Dictionary, a: Dictionary, mean: Array) -> Dictionary:
	var best := {}
	var most := 0.0
	for b: Dictionary in sim.near(u.pos, a.reach):
		if not b.body.has("rank") or not sim.can_take(u, a, b):
			continue
		var gain := _gain(sim, u, a, b, mean)
		if gain > most:
			most = gain
			best = {"at": b.pos, "worth": gain, "id": b.id}
	return best


## Young come up just short of the nearest enemy, or on whoever is farthest back if they are thrown (`behind`).
static func _beside(sim: RefCounted, u: Dictionary, a: Dictionary, mean: Array) -> Dictionary:
	var best := {}
	var bd := INF
	for b: Dictionary in sim.near(u.pos, a.reach):
		var d: float = b.pos.distance_to(u.pos) if not a.get("behind", false) else -b.pos.x * sim.ahead.x
		if d < bd:
			bd = d
			best = b
	if best.is_empty():
		return {}
	var s := D.stats(a.sows)
	var one: float = s.dmg * s.rate * D.ALLY_POWER * sim.rank_power({"kind": a.sows, "rank": u.rank, "bulk": u.get("bulk", 1.0)})
	return {"at": best.pos.move_toward(u.pos, NEAR if not a.get("behind", false) else 0.0), "worth": one * a.n * a.life * PART.young / mean[1] * mean[0]}


## The strongest of ours in reach that is in the fight, and has no likeness yet.
static func _likeness(sim: RefCounted, u: Dictionary, a: Dictionary) -> Dictionary:
	var best := {}
	var most := 0.0
	for v: Dictionary in sim.units:
		var worth: float = sim.stake(v)
		if worth > most and v.target != -1 and v.get("copied_to", -1) < sim.tick and can_take(sim, u, a, v):
			most = worth
			best = {"at": v.pos, "id": v.id, "worth": worth * a.hp * a.n / a.more * PART.sham}
	return best


## What an ability of another kit is worth at `at`, for a unit that has others beside it.
static func worth(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2) -> float:
	var mean := _mean(sim)
	var sum: float = mean[0]
	var near: Array = sim.near(at, 0.1 if a.name == "yamato" else a.get("radius", 0.0)).filter(func(b: Dictionary) -> bool: return b.body.has("rank"))
	match a.name:
		"build":
			var g: Dictionary = D.TURRETS[a.turret]
			sum = g.get("dps", g.get("dmg", 0.0) * g.get("rate", 0.0)) * D.ALLY_POWER * sim.rank_power(u) * a.life * PART.young / mean[1] * mean[0]
			if g.has("hold") or g.has("heal"): # what it takes, or gives back to three
				sum = (g.hp if g.has("hold") else g.heal * a.life * 3.0) * sim.rank_power(u) * PART.sham / mean[1] * mean[0]
		"rampart":
			sum = a.hp * PART.sham / mean[1] * mean[0]
		"stasis", "timewarp":
			sum = 0.0
			for b: Dictionary in near:
				if a.name == "timewarp" or not sim.unbowed(b.kind):
					sum += sim.rival.stake(b.body) * PART["trap" if a.name == "stasis" else "warp"]
		"hush":
			sum = 0.0
			for b: Dictionary in near:
				if not sim.unbowed(b.kind):
					sum += sim.rival.stake(b.body) * PART.haze
		"nova", "nova_ball", "barrage", "yamato":
			sum = 0.0
			for b: Dictionary in near:
				sum += sim.rival.stake(b.body) * minf(1.0, a.dmg * sim.rank_power(u) / (b.hp + b.body.bark))
		"hop":
			return INF # it is about its life
	return sum / (mean[0] * price(a))
