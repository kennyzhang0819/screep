extends RefCounted
## Specials, the first of the units that belong to no faction: what only these units do. Squad calls the hooks (docs/units/kits.md).
## `sim` is the Squad; it is untyped because Squad preloads this file.

const D := preload("res://sim/squad_defs.gd")
const DT := 1.0 / 60
const PAD := 2.0 # a wall block keeps this far from the middle of a landing pad
const RIM := 2 # and this many cells from the crystal
const LAST := 3.0 # seconds before it hatches in which an egg is at its last crack
const RING := [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]
const BESIDE := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


## False refuses a cast before anything is paid for it.
static func can_use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2) -> bool:
	match a.name:
		"duplicate", "hone":
			return not _pick(sim, u, a, at).is_empty()
		"wall_in":
			return can_wall(sim, Vector2i(at.floor()))
	return true


## Does a paid cast of one of this file's own abilities.
static func use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2, _power: float) -> void:
	match a.name:
		"duplicate":
			_duplicate(sim, _pick(sim, u, a, at))
		"hone":
			var v := _pick(sim, u, a, at)
			var paths: Array = D.stats(v.kind).paths
			var path: String = paths[sim.rng.randi_range(0, paths.size() - 1)]
			sim.chips += int(D.stats(path).cost) # what it takes away again
			sim.specialize(v.id, path)
		"wall_in":
			_wall(sim, u, Vector2i(at.floor()))
		_:
			return
	_spend(sim, u)


## Whether "duplicate" or "hone" (`a`) of `u` may take the ally `x`.
static func can_take(sim: RefCounted, u: Dictionary, a: Dictionary, x: Dictionary) -> bool:
	if not x.has("rank") or x.has("expires") or not (x.air or x.room == u.room) or x.pos.distance_to(u.pos) > a.reach + sim.ustats(x).r:
		return false
	if a.name == "hone":
		return not D.stats(x.kind).get("paths", []).is_empty()
	return not x.champion and sim.pack_of(x) != "specials"


## The ally a cast takes: the one clicked, or the nearest to `at` that it may.
static func _pick(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2) -> Dictionary:
	if sim.aimed_at != -1:
		return sim.find(sim.aimed_at)
	var best := {}
	var bd := D.PICK
	for v: Dictionary in sim.units:
		var d: float = v.pos.distance_to(at) - sim.ustats(v).r
		if d < bd and sim.can_take(u, a, v):
			bd = d
			best = v
	return best


## A Special that has given itself up leaves the board at once; nothing raises it.
static func _spend(sim: RefCounted, u: Dictionary) -> void:
	u.hp = 0.0
	sim.units.erase(u)
	sim._ids.erase(u.id)
	sim.events.append({"type": "spent", "id": u.id, "kind": u.kind, "pos": u.pos})


# --- duplicator ---

static func _duplicate(sim: RefCounted, v: Dictionary) -> void:
	var t: Dictionary = sim._add_unit(v.kind, v.pos, v.rank, v.room)
	if sim.events[-1].type == "join":
		sim.events.pop_back() # it is not beamed in
	t.pos = _free_spot(sim, v.pos, v.room, sim.ustats(v).r, v.air, t.id)
	for k: String in ["was", "last", "creep_at", "trod"]:
		t[k] = t.pos
	for k: String in ["max_hp", "hp", "max_bark", "bark", "energy", "moded", "mark", "face", "aim"]:
		t[k] = v[k]
	t.mode_to = v.moded
	for k: String in ["boon", "size", "sewn"]:
		if v.has(k):
			t[k] = v[k].duplicate(true) if v[k] is Dictionary else v[k]
	sim._refit(t)
	t.order = {"type": "hold", "at": t.pos, "target": -1} if v.order.type == "hold" else sim._rest(t.pos)
	sim.events.append({"type": "twin", "id": t.id, "kind": t.kind, "pos": t.pos, "from": v.pos})


## The free place nearest `at` for a body of radius `r` in room `room`, but for the one with id `but`.
static func _free_spot(sim: RefCounted, at: Vector2, room: int, r: float, air: bool, but: int) -> Vector2:
	for i in 60:
		var p := at + Vector2.from_angle(i * 2.4) * (0.32 * sqrt(i))
		if not air and (sim.room_at(p) != room or not sim.walkable(Vector2i(p.floor()))):
			continue
		if sim.units.all(func(v: Dictionary) -> bool: return v.id == but or v.air != air or v.pos.distance_to(p) >= sim.ustats(v).r + r - 0.05) \
			and (air or sim.turrets.all(func(t: Dictionary) -> bool: return t.pos.distance_to(p) >= r + 0.45)):
			return p
	return at


# --- keystone ---

## Whether a wall block may go on cell `c`: open floor, off the pads, the crystal's surroundings and the nest's
## yard, with no turret on it, and nothing cut off by it.
static func can_wall(sim: RefCounted, c: Vector2i) -> bool:
	if not sim.passable(c) or sim.nest_yard.has_point(c) or sim.crystal.grow(RIM).has_point(c):
		return false
	var at := Vector2(c) + Vector2(0.5, 0.5)
	if at.distance_to(sim.hive) < 3.0 or sim.feature_at(at) != "":
		return false
	for r: Dictionary in sim.rooms:
		if at.distance_to(r.centre) < (PAD if r.home else 1.0):
			return false
	for t: Dictionary in sim.turrets:
		if t.pos.distance_to(at) < 0.9:
			return false
	return not _splits(sim, c, -1) and (sim.region[c.x + c.y * sim.size.x] < 0 or not _splits(sim, c, sim.region[c.x + c.y * sim.size.x]))


## Whether closing cell `c` would part floor that is one now: the bugs' whole way, or with `room` that
## room's own floor, which its units cannot leave.
static func _splits(sim: RefCounted, c: Vector2i, room: int) -> bool:
	var open: Array = RING.map(func(d: Vector2i) -> bool: return sim._open(c + d, room, room < 0))
	# Runs of open cells round it that touch a side of it. One run: whoever crossed `c` walks round it.
	var runs := 0
	for i in 4:
		if open[i * 2] and not (open[i * 2 - 1] and open[i * 2 - 2]):
			runs += 1
	if runs <= 1:
		return not (open[0] or open[2] or open[4] or open[6])
	var left: Array = BESIDE.map(func(d: Vector2i) -> Vector2i: return c + d).filter(func(q: Vector2i) -> bool: return sim._open(q, room, room < 0))
	var wide: int = sim.size.x
	var seen := PackedByteArray()
	seen.resize(wide * sim.size.y)
	seen[c.x + c.y * wide] = 1
	var todo: Array = [left[0]]
	seen[left[0].x + left[0].y * wide] = 1
	while not todo.is_empty():
		var q: Vector2i = todo.pop_back()
		left.erase(q)
		if left.is_empty():
			return false
		for d: Vector2i in BESIDE:
			var n := q + d
			if sim._open(n, room, room < 0) and seen[n.x + n.y * wide] == 0:
				seen[n.x + n.y * wide] = 1
				todo.append(n)
	return true


## Cell `c` is rock from now on, whatever rounds come; who stood on it steps aside.
static func _wall(sim: RefCounted, u: Dictionary, c: Vector2i) -> void:
	var k: int = c.x + c.y * sim.size.x
	var at := Vector2(c) + Vector2(0.5, 0.5)
	var room: int = sim.region[k]
	sim.ground[k] = 0
	sim.region[k] = -1
	if sim.creep[k] == 1:
		sim.creep[k] = 0
		sim.creep_ver += 1
	if room >= 0:
		sim.rooms[room].cells.erase(c)
		sim.rooms[room].solid = true
	sim.blocks.append({"cell": c, "pos": at, "from": u.pos, "tick": sim.tick, "room": room})
	sim._route()
	for v: Dictionary in sim.units:
		v.way_t = 0
		if v.air or sim.strides(v):
			continue
		if Vector2i(v.pos.floor()) == c:
			v.pos = _aside(sim, v.pos, c, v.room)
			v.last = v.pos
			v.creep_at = v.pos
			if v.order.type in ["stop", "hold"]:
				v.order.at = v.pos
		elif v.order.has("at") and Vector2i(v.order.at.floor()) == c:
			v.order.at = _aside(sim, v.order.at, c, v.room)
	for b: Dictionary in sim.bugs:
		if Vector2i(b.pos.floor()) == c and not D.BUGS[b.kind].get("air", false):
			b.pos = _aside(sim, b.pos, c, -1)
			b.was = b.pos
			b.stuck = false
	sim.events.append({"type": "keystone", "id": u.id, "kind": u.kind, "pos": at, "from": u.pos})


## The nearest point beside cell `c`: in `room`, or on any floor with -1.
static func _aside(sim: RefCounted, p: Vector2, c: Vector2i, room: int) -> Vector2:
	var best := Vector2.INF
	for d: Vector2i in RING:
		if sim._open(c + d, room, room < 0):
			var lo := Vector2(c + d) + Vector2.ONE * 0.02
			var q := p.clamp(lo, lo + Vector2.ONE * 0.96)
			if best == Vector2.INF or q.distance_to(p) < best.distance_to(p):
				best = q
	return best if best != Vector2.INF else sim.room_point(room, p)


## Once a tick for every unit; `p` is its passive traits.
static func tick(sim: RefCounted, u: Dictionary, _s: Dictionary, p: Dictionary) -> void:
	if p.has("incubate"):
		_brood(sim, u, p.incubate)
	elif p.has("scapegoat") and (sim.tick + u.id) % 6 == 0:
		for v: Dictionary in sim.units:
			if v.id != u.id and (v.get("goat", -1) == u.id or v.get("goat_t", -1) < sim.tick) and v.pos.distance_to(u.pos) <= p.scapegoat.radius \
				and not sim.ustats(v).get("passive", {}).has("scapegoat"):
				v.goat = u.id
				v.goat_t = sim.tick + 7


# --- hero egg ---

## `u.due`: the wave of the round whose call hatches it. One that comes after the last call takes as long
## as a wave would (`u.late`, seconds).
static func _brood(sim: RefCounted, u: Dictionary, p: Dictionary) -> void:
	if not u.has("due"):
		var r: float = sim.ustats(u).r
		var at := _free_spot(sim, u.pos, u.room, r, false, u.id)
		u.pos = at
		u.last = at
		if u.order.type in ["stop", "hold"]:
			u.order.at = at
	var last: int = sim.waves_in(sim.round)
	if sim.state != "wave":
		u.due = mini(int(p.waves), last)
		u.erase("late")
	elif not u.has("due"):
		# One bought in the same tick as the round began still counts from the first wave.
		var gone: int = 0 if sim.wave == 1 and sim._wave_t > D.WAVE_EVERY - DT * 1.5 else sim.wave
		u.due = mini(gone + int(p.waves), last)
		if gone >= last:
			u.late = D.WAVE_EVERY
	if u.has("late"):
		u.late -= DT
	var left := waves_left(sim, u)
	var soon: float = u.late if u.has("late") else sim._wave_t if sim.state == "wave" else INF
	if left <= 0:
		_hatch(sim, u)
		return
	if left <= 2:
		u.look = "hero_egg_%d" % (1 if left == 2 else 3 if soon < LAST else 2)
	else:
		u.erase("look")


## Waves still to be called before an egg hatches.
static func waves_left(sim: RefCounted, u: Dictionary) -> int:
	if u.has("late"):
		return 1 if u.late > 0.0 else 0
	return u.get("due", 0) - (sim.wave if sim.state == "wave" else 0)


## The egg becomes the hero, where it stood; it keeps its id, so whoever had it selected has the hero.
static func _hatch(sim: RefCounted, u: Dictionary) -> void:
	var kinds: Array = sim.heroes(0)
	if kinds.is_empty():
		kinds = D.CHAMPIONS.keys().filter(func(k: String) -> bool: return D.CHAMPIONS[k].tier == 0)
	for k: String in ["due", "late", "look", "goat", "goat_t", "past"]:
		u.erase(k)
	var egg: String = u.kind
	u.kind = kinds[sim.rng.randi_range(0, kinds.size() - 1)]
	var s := D.stats(u.kind)
	u.champion = true
	u.air = s.get("air", false)
	u.max_hp = sim.unit_stat(u, "hp")
	u.hp = u.max_hp
	u.max_bark = sim._max_bark(u)
	u.bark = u.max_bark
	u.energy = D.ENERGY.start
	u.cd = 0.0
	u.ab = 0.0
	sim.events.append({"type": "egg", "id": u.id, "kind": u.kind, "from": egg, "pos": u.pos})


## Once per blow, after the wind-up. True when it was handled here.
static func attack(_sim: RefCounted, _u: Dictionary, _s: Dictionary, _foe: Dictionary, _dmg: float) -> bool:
	return false


## A shot arriving; `target` is empty if its bug is gone.
static func landed(_sim: RefCounted, _shot: Dictionary, _target: Dictionary) -> void:
	pass


## Once a tick for every zone. True when the kind is this file's own (Squad then leaves it alone).
static func zone(_sim: RefCounted, _z: Dictionary) -> bool:
	return false


## Once a tick for every bug with a `spell` (any value a kit has put on it). True when the bug's whole turn is done here.
static func spelled(_sim: RefCounted, _b: Dictionary, _s: Dictionary) -> bool:
	return false


## What is left of a bite on a unit, before its armor: nothing while a Scapegoat bears it. `bearing` keeps a
## hit it has taken over from being passed on again by anyone.
static func soften(sim: RefCounted, u: Dictionary, dmg: float, _from: Dictionary) -> float:
	if u.get("goat_t", -1) < sim.tick:
		return dmg
	var goat: Dictionary = sim.find(u.goat)
	if goat.is_empty() or goat.hp <= 0.0 or goat.get("bearing", false) or u.get("bearing", false):
		return dmg
	var p: Dictionary = sim.ustats(goat).get("passive", {}).get("scapegoat", {})
	if p.is_empty() or goat.pos.distance_to(u.pos) > p.radius:
		return dmg
	goat.bearing = true
	sim._hurt_squad(goat, dmg * (1.0 - p.less))
	goat.bearing = false
	u.borne = sim.tick
	return 0.0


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
		"duplicate", "hone":
			# The dearest troop in reach.
			var best := {}
			for v: Dictionary in sim.units:
				var worth: float = D.SHOP.get(D.base_of(v.kind), 0)
				if worth > best.get("worth", 0.0) and sim.can_take(u, a, v):
					best = {"at": v.pos, "worth": worth}
			return best
		"wall_in":
			# Beside the way in, so fewer come through it at once.
			if u.room < 0:
				return {}
			var r: Dictionary = sim.rooms[u.room]
			for off: float in [2.0, -2.0, 1.0, -1.0]:
				var at: Vector2 = r.mouth + r.into * 0.5 + r.into.orthogonal() * off
				if at.distance_to(u.pos) <= a.reach and can_wall(sim, Vector2i(at.floor())):
					return {"at": at, "worth": 80.0}
	return {}
