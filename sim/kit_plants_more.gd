extends RefCounted
## Plants, the second batch of troops: what only these units do. Squad calls the hooks (docs/units/kits.md).
## `sim` is the Squad; it is untyped because Squad preloads this file.

const D := preload("res://sim/squad_defs.gd")
const TICKS := ["replant", "gulp", "link", "ember"] # the pack, passives and abilities `tick` is for
const DT := D.DT
const NEST_FIELD := Vector3i(-1, -1, -2) # key of the bugs' walking distance from the nest among sim._fields
const HUSHED := 0.3 # seconds until the next bite that a web keeps every bug under it at


## False refuses a cast before anything is paid for it.
static func can_use(sim: RefCounted, u: Dictionary, a: Dictionary, _at: Vector2) -> bool:
	return a.name != "twine" or not _twin(sim, u, a).is_empty()


## Does a paid cast of one of this file's own abilities.
static func use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2, _power: float) -> void:
	match a.name:
		"hush":
			sim.zones.append({"kind": "hush", "owner": u.id, "pos": at, "radius": float(a.radius), "t": float(a.time), "time": float(a.time)})
		"twine":
			_twine(sim, u, _twin(sim, u, a), a)


## Once a tick for every unit; `p` is its passive traits.
static func tick(sim: RefCounted, u: Dictionary, _s: Dictionary, p: Dictionary) -> void:
	if p.has("replant"):
		_replant(sim, u)
	if p.has("gulp") and sim.state == "wave":
		_gulp(sim, u, p.gulp)
	if p.has("link") and (sim.tick + u.id) % 8 == 0:
		_link(sim, u, p.link)
	if p.has("ember"):
		_ember(sim, u, p.ember)
	if u.has("grow"):
		# A fresh Bigbloom swells to its size and does not fight until it is there.
		u.grow.t -= DT
		u.size = lerpf(0.05, 1.0, smoothstep(0.35, 1.0, 1.0 - u.grow.t / u.grow.time)) # the two come together first
		u.cd = maxf(u.cd, 0.1)
		if u.grow.t <= 0.0:
			u.size = 1.0
			u.erase("grow")


## Once per blow, after the wind-up. True when it was handled here.
static func attack(sim: RefCounted, u: Dictionary, s: Dictionary, foe: Dictionary, dmg: float) -> bool:
	var g: Dictionary = s.get("passive", {}).get("gourd", {})
	if g.is_empty():
		return false
	var to := _clump(sim, u, s, foe, g.radius)
	if to.is_empty():
		u.cd = 0.4 # rock in the way: look again soon
		return true
	u.aim = (to.pos - u.pos).angle()
	var far: float = u.pos.distance_to(to.pos)
	sim.zones.append({"kind": "gourd", "owner": u.id, "pos": u.pos, "to": to.pos, "target": to.id, "speed": float(g.speed), "radius": float(g.radius), "dmg": dmg, "edge": s,
		"t": far / g.speed + 1.5, "stun": 0.0, "low": true, "way": u.aim, "gone": 0.0})
	sim.events.append({"type": "shoot", "id": u.id, "kind": u.kind, "pos": u.pos, "dir": u.aim})
	return true


## A shot arriving; `target` is empty if its bug is gone.
static func landed(_sim: RefCounted, _shot: Dictionary, _target: Dictionary) -> void:
	pass


## Once a tick for every zone. True when the kind is this file's own (Squad then leaves it alone).
static func zone(sim: RefCounted, z: Dictionary) -> bool:
	match z.kind:
		"hush":
			if sim.tick % 3 == 0:
				for b: Dictionary in sim._low(sim.near(z.pos, z.radius)):
					if sim.unbowed(b.kind):
						continue
					b.hush = sim.tick + 4
					if not b.has("spell") and not b.has("body"): # in a match its own side holds its fire (mission.gd)
						b.spell = "hush"
		"gourd":
			var b: Dictionary = sim.find(z.target)
			if not b.is_empty() and b.hp > 0.0 and b.pos.distance_to(z.to) < 1.0:
				z.to = b.pos
			else:
				z.target = -1 # dead, thrown or swallowed: on to where it was
			var next: Vector2 = z.pos.move_toward(z.to, z.speed * DT)
			var open: bool = sim.walkable(Vector2i(next.floor()))
			if open:
				z.gone += z.pos.distance_to(next)
				if z.pos.distance_to(z.to) > 0.2:
					z.way = (z.to - z.pos).angle()
				z.pos = next
			if not open or z.pos.distance_to(z.to) < 0.15 or z.t <= 0.0:
				sim._blow(z)
				z.t = 0.0
		_:
			return false
	return true


## Once a tick for every bug with a `spell` (any value a kit has put on it). True when the bug's whole turn is done here.
static func spelled(sim: RefCounted, b: Dictionary, _s: Dictionary) -> bool:
	if b.get("hush", 0) >= sim.tick:
		b.cd = maxf(b.cd, HUSHED)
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


## Where the scripted player should cast `a` now and how much it is worth, as {at, worth}, or {} for not now.
static func advise(sim: RefCounted, u: Dictionary, a: Dictionary) -> Dictionary:
	match a.name:
		"twine":
			if not _twin(sim, u, a).is_empty():
				return {"at": u.pos, "worth": 260.0}
		"hush":
			# Over whoever bites, where they stand thickest, unless a web hangs there.
			var best := {}
			var foes: Array = sim._low(sim.near(u.pos, a.reach))
			for i in range(0, foes.size(), maxi(1, foes.size() / 10)):
				var b: Dictionary = foes[i]
				if not b.biting or sim.zones.any(func(z: Dictionary) -> bool: return z.kind == "hush" and z.pos.distance_to(b.pos) < z.radius * 1.5):
					continue
				var n: int = sim._low(sim.near(b.pos, a.radius)).filter(func(o: Dictionary) -> bool: return o.biting and not sim.unbowed(o.kind)).size()
				if n >= 3 and n * 70.0 > best.get("worth", 0.0):
					best = {"at": b.pos, "worth": n * 70.0}
			return best
	return {}


# --- rooted troops ---

## They cannot walk. An order given in the build phase sets them down there at once; in battle it is dropped.
static func _replant(sim: RefCounted, u: Dictionary) -> void:
	var o: Dictionary = u.order
	var sent: bool = o.type in ["move", "attack_move", "board"]
	if u.has("planted") and not sent:
		return
	if not u.has("planted") or sim.state == "build" and o.type != "board":
		var from: Vector2 = u.pos
		var to := _bed(sim, u, o.at if sent and sim.state == "build" else u.pos)
		u.pos = to
		u.was = to
		u.last = to
		if u.has("planted") and from.distance_to(to) > 0.05:
			sim.events.append({"type": "replant", "id": u.id, "kind": u.kind, "pos": to, "from": from})
		u.planted = true
	u.queue.clear()
	u.order = sim._rest(u.pos)
	u.target = -1


## The free floor nearest `at` in the unit's room, clear of whatever else cannot step aside.
static func _bed(sim: RefCounted, u: Dictionary, at: Vector2) -> Vector2:
	var r: float = D.stats(u.kind).r
	var posts: Array = sim.units.filter(func(v: Dictionary) -> bool: return v.id != u.id and v.room == u.room and D.stats(v.kind).speed <= 0.0 \
		and (v.has("planted") or not D.stats(v.kind).get("passive", {}).has("replant"))) + sim.turrets
	at = sim.room_point(u.room, at)
	for i in 160:
		var p: Vector2 = at + Vector2.from_angle(i * 2.4) * (0.22 * sqrt(i))
		if sim.room_at(p) == u.room and sim._clearance(p, 0.45, false) >= 0.45 and posts.all(func(v: Dictionary) -> bool: return v.pos.distance_to(p) >= r + sim._radius(v)):
			return p
	return at


# --- pitcher pit ---

static func _gulp(sim: RefCounted, u: Dictionary, g: Dictionary) -> void:
	u.maw = u.get("maw", 0.0) - DT
	if u.maw > 0.0 or (sim.tick + u.id) % 3 != 0:
		return
	for b: Dictionary in sim.near(u.pos, g.reach):
		var s: Dictionary = D.BUGS[b.kind]
		if s.get("air", false) or s.r > g.fits or b.get("lift", 0.0) > 0.0 or b.get("stasis", 0.0) > 0.0 or b.get("gulped", 0) >= int(g.most) or b.pos.distance_to(u.pos) > g.reach:
			continue
		var from: Vector2 = b.pos
		b.gulped = b.get("gulped", 0) + 1
		b.pos = _back(sim, u.pos, int(g.back), b.id)
		b.was = b.pos
		b.mark = b.pos
		b.stuck = false
		b.target = -1
		b.biting = false
		b.taunt_t = 0.0
		b.stun = maxf(b.stun, g.time) # climbing out
		u.maw = float(g.every)
		sim.events.append({"type": "cast", "ability": "gulp", "id": u.id, "kind": u.kind, "from": from, "pos": b.pos, "bug": b.id, "body": b.kind, "look": b.look})
		return


## The floor `n` cells back from `p` along the bugs' way, toward the nest; `salt` spreads those that come up one after another.
static func _back(sim: RefCounted, p: Vector2, n: int, salt: int) -> Vector2:
	if not sim._fields.has(NEST_FIELD):
		sim._fields[NEST_FIELD] = sim._dijkstra(Vector2i(sim.nest.floor()), -1, true)
	var field: PackedFloat32Array = sim._fields[NEST_FIELD]
	var c := Vector2i(p.floor())
	for i in n:
		c = sim._next_cell(field, c, true)
	var mid := Vector2(c) + Vector2(0.5, 0.5)
	var to := mid + Vector2.from_angle(salt * 2.4) * 0.45
	return to if sim._open(Vector2i(to.floor()), -1, true) else mid


# --- gourd roller ---

## The bug on open ground in reach with the most others round it. One it was told to attack, or a marked one, comes first.
static func _clump(sim: RefCounted, u: Dictionary, s: Dictionary, foe: Dictionary, radius: float) -> Dictionary:
	var far: float = sim.reach(u, s) + s.r
	if (u.order.type == "attack" or u.pos.distance_to(foe.pos) - D.BUGS[foe.kind].r > far) and sim._clear_line(u.pos, foe.pos):
		return foe
	var best := {}
	var most := 0
	var foes: Array = sim._low(sim.near(u.pos, far))
	for i in range(0, foes.size(), maxi(1, foes.size() / 24)):
		var b: Dictionary = foes[i]
		if not sim._clear_line(u.pos, b.pos):
			continue
		var n: int = sim._low(sim.near(b.pos, radius)).size()
		if n > most or n == most and b.pos.distance_squared_to(u.pos) < best.pos.distance_squared_to(u.pos):
			most = n
			best = b
	return best


# --- glass bud ---

## Every other bud close by quickens it. Its share goes in and out of `boon.rate`, which others may add to.
static func _link(sim: RefCounted, u: Dictionary, l: Dictionary) -> void:
	u.links = []
	for v: Dictionary in sim.units:
		if v.id != u.id and v.kind == u.kind and v.hp > 0.0 and v.room == u.room and v.pos.distance_to(u.pos) <= l.radius:
			u.links.append(v.id)
	var gain: float = l.rate * minf(l.max, u.links.size())
	var was: float = u.get("linked", 0.0)
	if gain != was:
		if not u.has("boon"):
			u.boon = {}
		u.boon.rate = u.boon.get("rate", 0.0) + gain - was
		u.linked = gain


# --- twinbud ---

## The nearest other Twinbud `u` can grow together with.
static func _twin(sim: RefCounted, u: Dictionary, a: Dictionary) -> Dictionary:
	var best := {}
	var bd: float = a.reach
	if u.has("expires"):
		return best
	for v: Dictionary in sim.units:
		if v.id != u.id and v.kind == u.kind and v.room == u.room and v.hp > 0.0 and not v.has("expires") and v.pos.distance_to(u.pos) <= bd:
			bd = v.pos.distance_to(u.pos)
			best = v
	return best


## `u` becomes the big one between the two, and `v` is gone in it.
static func _twine(sim: RefCounted, u: Dictionary, v: Dictionary, a: Dictionary) -> void:
	var at: Vector2 = sim.room_point(u.room, (u.pos + v.pos) / 2.0)
	sim.events.append({"type": "twine", "id": u.id, "kind": a.into, "pos": at, "a": u.pos, "b": v.pos, "time": float(a.time), "from": u.kind})
	sim.units.erase(v)
	sim._ids.erase(v.id)
	var hurt: float = (u.hp + v.hp) / (u.max_hp + v.max_hp)
	var shed: float = (u.bark + v.bark) / maxf(1.0, u.max_bark + v.max_bark)
	for key: String in v.get("boon", {}):
		u.boon = u.get("boon", {})
		u.boon[key] = maxf(u.boon.get(key, 0.0), v.boon[key])
	u.kind = a.into
	u.rank = maxi(u.rank, v.rank)
	u.max_hp = sim.unit_stat(u, "hp")
	u.hp = hurt * u.max_hp
	u.max_bark = sim._max_bark(u)
	u.bark = shed * u.max_bark
	u.pos = at
	u.was = at
	u.last = at
	u.queue.clear()
	u.order = sim._rest(at)
	u.target = -1
	u.wind = 0.0
	u.ab = 0.0
	u.grow = {"t": float(a.time), "time": float(a.time)}
	u.size = 0.05


# --- ember poppy ---

## Keeps one bug marked until it dies or leaves; sim.embers tells the shooters of its room.
static func _ember(sim: RefCounted, u: Dictionary, e: Dictionary) -> void:
	var room: int = u.room
	var b: Dictionary = sim.find(u.get("ember", -1))
	var gone: bool = b.is_empty() or b.hp <= 0.0 or b.pos.distance_to(u.pos) > e.radius + 1.0
	if (sim.tick + u.id) % (6 if gone else 60) == 0:
		var lit: Dictionary = sim.embers.get(room, {})
		for id: int in lit.keys():
			if lit[id][1] < sim.tick - 1:
				lit.erase(id)
		var best := {}
		for c: Dictionary in sim.near(u.pos, e.radius):
			if c.has("body") and not c.body.has("rank"):
				continue # in a match guns and walls are among them
			if (c.id == u.get("ember", -1) or not lit.has(c.id)) and (best.is_empty() or c.hp > best.hp):
				best = c
		# It leaves one for another only if that is far tougher.
		if not best.is_empty() and (gone or best.id != b.id and best.hp > b.hp * 2.0):
			lit.erase(u.get("ember", -1))
			b = best
			u.ember = b.id
			gone = false
			sim.events.append({"type": "ember", "id": u.id, "kind": u.kind, "pos": u.pos, "to": b.pos, "bug": b.id})
	if gone:
		u.ember = -1
		return
	if not sim.embers.has(room):
		sim.embers[room] = {}
	sim.embers[room][b.id] = [float(e.more), sim.tick]
