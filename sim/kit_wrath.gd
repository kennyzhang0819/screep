extends RefCounted
## What the bosses of the zombie run do from far off, each his own shape (docs/enemy-design.md): a line of rock spikes (`fissure`), spikes that
## spiral outwards (`spiral`), lumps lobbed at several spots (`lobs`) and a beam that sweeps over the land (`swathe`). Each begins with a wind-up
## (`lands`, in seconds) in which he stands still, hits what is drawn when it is drawn, flyers too, and leaves nothing behind. Any unit may have them.
## `sim` is the Squad; it is untyped because Squad preloads this file.

const D := preload("res://sim/squad_defs.gd")
const TICKS := [] # the pack, passives and abilities `tick` is for
const DT := D.DT
const NAMES := ["fissure", "spiral", "lobs", "swathe"]
const HELD := 2 # ticks he is kept busy, renewed each tick
const LEAST := 3 # enemies together that are worth it
const PART := 4 # or this part of all who are left, if that is fewer
const LOOKS := 16 # how many enemies at most are tried as the one to aim at
const STEP := 1.5 # from one spike of a line to the next, in radii
const TURN := 1.7 # and along a spiral
const INNER := 1.0 # tiles from the middle of a spiral to its first spikes
const GAP := 0.16 # seconds between two lumps
const LEAN := 0.7 # how far up or down he turns his neck, in radians
const AFTER := 0.1 # seconds a zone outlives its last blow


## False refuses a cast before anything is paid for it.
static func can_use(sim: RefCounted, u: Dictionary, a: Dictionary, _at: Vector2) -> bool:
	return not a.name in NAMES or not plan(sim, u, a).is_empty()


## Does a paid cast of one of this file's own abilities.
static func use(sim: RefCounted, u: Dictionary, a: Dictionary, _at: Vector2, power: float) -> void:
	if not a.name in NAMES:
		return
	var z := plan(sim, u, a)
	z.merge({"kind": a.name, "owner": u.id, "pos": z.from, "radius": float(a.radius), "dmg": a.dmg * power, "stun": float(a.get("stun", 0.0)), "lands": float(a.lands), "been": {}, "done": 0})
	z.t = z.time
	sim.zones.append(z)
	u.busy_to = sim.tick + HELD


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


## Where to use an ability now, INF for not yet; empty if it is none of these.
static func advise(sim: RefCounted, u: Dictionary, a: Dictionary) -> Dictionary:
	if not a.name in NAMES:
		return {}
	return {"at": Vector2.INF if plan(sim, u, a).is_empty() else u.pos}


# --- where to ---

## How many enemies have to be caught.
static func worth(sim: RefCounted) -> int:
	return clampi(ceili(sim.bugs.size() / float(PART)), 1, LEAST)


## Where an attack would go now, empty if it would not catch enough: where it leaves him (`from`), and all that hangs on that.
static func plan(sim: RefCounted, u: Dictionary, a: Dictionary) -> Dictionary:
	# Only fights of two sides know it; `first` is how many seconds into one it may begin.
	if not "rival" in sim or sim.tick < a.get("first", 0.0) * D.TICK_HZ:
		return {}
	if a.name == "lobs":
		return _lobs(sim, u, a)
	var best := {}
	var most: int = worth(sim) - 1
	for side: float in [sim.ahead.x, -sim.ahead.x]:
		var from: Vector2 = u.pos + Vector2(a.tip[0] * side, a.tip[1]) if a.has("tip") else u.pos
		if a.name == "spiral":
			var n: int = sim.near(from, a.reach).size()
			if n > most:
				most = n
				best = {"from": from, "side": side, "aim": 0.0}
			continue
		var foes: Array = sim.near(from, a.reach).filter(func(b: Dictionary) -> bool: return (b.pos.x - from.x) * side > 0.0)
		for i in range(0, foes.size(), maxi(1, ceili(foes.size() / float(LOOKS)))):
			var aim := clampf(_lean(foes[i].pos - from, side), -LEAN, LEAN)
			var n := 0
			for b: Dictionary in foes:
				var off: Vector2 = b.pos - from
				if a.name == "swathe":
					n += int(absf(_lean(off, side) - aim) <= a.arc * PI / 360.0)
				else:
					n += int(absf(off.dot(_way(aim, side).orthogonal())) <= a.radius + D.BUGS[b.kind].r)
			if n > most:
				most = n
				best = {"from": from, "side": side, "aim": aim}
	if best.is_empty():
		return best
	match a.name:
		"fissure":
			return _line(sim, a, best)
		"spiral":
			return _spiral(sim, a, best)
	best.merge({"reach": float(a.reach), "arc": a.arc * PI / 180.0, "to": best.from + _way(best.aim - a.arc * PI / 360.0, best.side) * a.reach, "time": a.lands + float(a.time)})
	return best


## An angle up (-) or down from straight ahead on `side`, and the way it points.
static func _lean(off: Vector2, side: float) -> float:
	return Vector2(off.x * side, off.y).angle()


static func _way(lean: float, side: float) -> Vector2:
	var out := Vector2.from_angle(lean)
	return Vector2(out.x * side, out.y)


## Spikes one after another, as far as the land is open.
static func _line(sim: RefCounted, a: Dictionary, z: Dictionary) -> Dictionary:
	var way := _way(z.aim, z.side)
	var spots := PackedVector2Array()
	var when := PackedFloat64Array()
	var gap: float = a.radius * STEP
	for i in int(a.reach / gap) + 1:
		var at: Vector2 = z.from + way * (i * gap)
		if not sim._open_cell(Vector2i(at.floor())):
			break
		spots.append(at)
		when.append(a.lands + i * gap / a.speed)
	return _timed(z, spots, when)


## `n` arms that leave the middle one after another and go round `turns` times until they are `reach` tiles out.
static func _spiral(sim: RefCounted, a: Dictionary, z: Dictionary) -> Dictionary:
	var spots := PackedVector2Array()
	var when := PackedFloat64Array()
	var whole: float = a.turns * TAU
	var turn := 0.0
	while turn <= whole:
		var r: float = INNER + (a.reach - INNER) * turn / whole
		for i in int(a.n):
			var at: Vector2 = z.from + _way(turn + i * TAU / a.n, z.side) * r
			if sim._open_cell(Vector2i(at.floor())):
				spots.append(at)
				when.append(a.lands + a.time * turn / whole)
		turn += a.radius * TURN / r
	return _timed(z, spots, when)


## One lump on the thickest crowd, the next on the thickest of those whom none will hit, and so on.
static func _lobs(sim: RefCounted, u: Dictionary, a: Dictionary) -> Dictionary:
	var left: Array = sim.near(u.pos, a.reach)
	var spots := PackedVector2Array()
	var when := PackedFloat64Array()
	var least := worth(sim)
	for i in int(a.n):
		var best := []
		var at := Vector2.ZERO
		for j in range(0, left.size(), maxi(1, ceili(left.size() / float(LOOKS)))):
			var mid: Vector2 = left[j].pos
			var hit: Array = left.filter(func(b: Dictionary) -> bool: return b.pos.distance_to(mid) <= a.radius + D.BUGS[b.kind].r)
			if hit.size() > best.size():
				best = hit
				at = mid
		if best.size() < least:
			break
		least = 1
		spots.append(at)
		when.append(a.lands + i * GAP + a.fuse)
		left = left.filter(func(b: Dictionary) -> bool: return b.pos.distance_to(at) > a.radius + D.BUGS[b.kind].r)
	if spots.is_empty():
		return {}
	var side := -1.0 if spots[0].x < u.pos.x else 1.0
	return _timed({"from": u.pos + Vector2(a.tip[0] * side, a.tip[1]) if a.has("tip") else u.pos, "side": side, "aim": 0.0, "fuse": float(a.fuse)}, spots, when)


static func _timed(z: Dictionary, spots: PackedVector2Array, when: PackedFloat64Array) -> Dictionary:
	if spots.is_empty():
		return {}
	z.merge({"spots": spots, "when": when, "time": when[-1] + AFTER})
	return z


# --- as it goes on ---

## Once a tick for every zone. True when the kind is one of these (Squad then leaves it alone).
static func zone(sim: RefCounted, z: Dictionary) -> bool:
	if not z.kind in NAMES:
		return false
	var gone: float = z.time - z.t
	if gone < z.lands or z.kind == "swathe":
		# It is off when he falls or is stopped before it has begun, and a beam at any time.
		var u: Dictionary = sim._unit(z.owner)
		if u.is_empty() or u.hp <= 0.0 or sim.silenced(u):
			z.t = 0.0
			return true
		u.busy_to = sim.tick + HELD
		u.aim = _way(z.aim, z.side).angle()
		if z.kind == "swathe" and gone >= z.lands:
			_burn(sim, u, z, gone)
		return true
	while z.done < z.when.size() and z.when[z.done] <= gone:
		var at: Vector2 = z.spots[z.done]
		for b: Dictionary in sim.near(at, z.radius):
			if z.kind == "lobs" or not z.been.has(b.id):
				_hit(sim, z, b)
		sim.events.append({"type": "erupt", "kind": z.kind, "pos": at, "n": z.done})
		z.done += 1
	return true


## The beam is where it is for this tick, and hurts everybody it gets to once.
static func _burn(sim: RefCounted, u: Dictionary, z: Dictionary, gone: float) -> void:
	var k := minf(1.0, (gone - z.lands) / (z.time - z.lands))
	var way := _way(z.aim + z.arc * (k - 0.5), z.side)
	z.to = z.from + way * z.reach
	u.aim = way.angle()
	u.firing = true
	for b: Dictionary in sim.near(z.from + way * (z.reach / 2.0), z.reach / 2.0 + z.radius):
		if not z.been.has(b.id) and Geometry2D.get_closest_point_to_segment(b.pos, z.from, z.to).distance_to(b.pos) <= z.radius + D.BUGS[b.kind].r:
			_hit(sim, z, b)


static func _hit(sim: RefCounted, z: Dictionary, b: Dictionary) -> void:
	z.been[b.id] = true
	sim._hurt_bug(b, z.dmg, 1.0, true)
	sim._afflict(b, {}, z.stun)
