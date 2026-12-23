extends RefCounted
## What sets each kind of zombie apart, by the traits in its D.BUGS entry (docs/enemies.md).
## `sim` is the Squad; it is untyped because Squad preloads this file.

const D := preload("res://sim/squad_defs.gd")
const DT := 1.0 / 60
const SEEN := 0.3 # seconds a unit stays seen after the last look
const BORED := 12.0 # seconds of biting after which a ghoul leaves the troops for the hive, or one nobody can hit would never end a round
const GRAVES := 60 # fallen remembered at most


## The kinds of every wave of round `r`, in the order they come up: D.HORDE says how many of each
## the round's first and last wave hold, plain zombies fill the rest, and each kind is spread evenly.
static func waves(r: int, n: int) -> Array:
	var mix: Dictionary = D.HORDE[mini(r, D.HORDE.size()) - 1]
	var out: Array = []
	for w in n:
		var k := float(w) / maxi(1, n - 1)
		var slots: Array = []
		for kind: String in mix:
			var m := roundi(lerpf(mix[kind][0], mix[kind][1], k))
			for i in m:
				slots.append([(i + 0.5) / m, kind])
		var plain: int = D.WAVE_SIZE - slots.size()
		for i in plain:
			slots.append([(i + 0.5) / plain, "basic"])
		slots.sort()
		for q: Array in slots:
			out.append(q[1])
	return out


static var _spots := PackedVector2Array()


## Places for a wave to come up, as offsets from the nest: a fine grid over its yard, the nearest
## first, a little out of order so a pack has a ragged edge.
static func spots() -> PackedVector2Array:
	if _spots.is_empty():
		var dice := RandomNumberGenerator.new()
		dice.seed = 1
		var all: Array = []
		for y in range(-D.NEST_YARD.y, D.NEST_YARD.y + 1):
			for x in range(-D.NEST_YARD.x, D.NEST_YARD.x + 1):
				var p := Vector2(x, y) * 0.5
				all.append([p.length() + dice.randf_range(0.0, 0.6), p])
		all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for a: Array in all:
			_spots.append(a[1])
	return _spots


## Once a tick for a bug that is free to act.
static func tick(sim: RefCounted, b: Dictionary, s: Dictionary) -> void:
	if s.has("sees") and (sim.tick + b.id) % 6 == 0:
		for u: Dictionary in sim.units:
			if u.pos.distance_to(b.pos) <= s.sees:
				u.seen = SEEN
	if s.has("raise"):
		_raise(sim, b, s.raise)
	if s.has("hunts") and b.biting:
		b.hunted = b.get("hunted", 0.0) + DT


## Whether it keeps back from `sim`'s troops instead of walking into them.
static func waits(sim: RefCounted, b: Dictionary, s: Dictionary) -> bool:
	if not s.has("keeps"):
		return false
	if (sim.tick + b.id) % 10 == 0:
		# Only with a crowd to stand behind, or a round would never end.
		b.back = sim.bugs.any(func(o: Dictionary) -> bool: return not D.BUGS[o.kind].has("keeps") and o.pos.distance_to(b.pos) < s.keeps * 1.5) \
			and sim.units.any(func(u: Dictionary) -> bool: return not sim.hidden(u) and u.pos.distance_to(b.pos) <= s.keeps)
	return b.get("back", false)


## Whether a kind can touch flyers: only those that fly themselves, or throw hooks.
static func hits_air(s: Dictionary) -> bool:
	return s.get("air", false) or s.has("hooks")


## What a kind's attack can hit, in the words of D.hits.
static func hits(s: Dictionary) -> String:
	return D.reach_name(true, hits_air(s))


## A blow of its own; false leaves the plain bite to Squad.
static func strike(sim: RefCounted, b: Dictionary, s: Dictionary, foe: Dictionary, dmg: float) -> bool:
	if s.has("burst"):
		b.hp = 0.0
		fall(sim, b, s)
		sim.events.append({"type": "kill", "id": b.id, "kind": b.kind, "pos": b.pos})
		return true
	var hook: bool = s.has("hooks") and foe.get("air", false)
	if hook or s.has("spit") and not sim.hidden(foe):
		var far: float = b.pos.distance_to(foe.pos)
		var time: float = maxf(0.15, far / (s.hooks.speed if hook else s.spit))
		sim.zones.append({"kind": "hook" if hook else "gob", "from": b.pos, "pos": b.pos, "to": foe.pos, "target": foe.id, "dmg": dmg, "radius": 0.0, "t": time, "time": time})
		return true
	if s.has("smash"):
		for list: Array in [sim.units, sim.turrets]:
			for x: Dictionary in list:
				if x.hp > 0.0 and not x.get("air", false) and x.pos.distance_to(foe.pos) <= s.smash + sim._radius(x):
					sim._hurt_squad(x, dmg, b)
		sim.events.append({"type": "smash", "id": b.id, "kind": b.kind, "pos": foe.pos, "radius": s.smash})
		return true
	return false


## A bug has just died: a swollen one bursts over whoever is near, and callers can raise the rest.
static func fall(sim: RefCounted, b: Dictionary, s: Dictionary) -> void:
	if b.get("burst", false):
		return
	if s.has("burst"):
		b.burst = true
		sim.zones.append({"kind": "bile", "pos": b.pos, "radius": s.burst.radius, "dmg": s.burst.dmg, "t": s.burst.fuse, "time": s.burst.fuse})
	elif s.weight == "light" and not s.get("air", false) and not b.get("risen", false):
		sim.graves.append({"pos": b.pos, "tick": sim.tick})
		if sim.graves.size() > GRAVES:
			sim.graves.pop_front()


## Once a tick for every zone. True when the kind is the horde's own.
static func zone(sim: RefCounted, z: Dictionary) -> bool:
	if z.kind in ["gob", "hook"]:
		var x: Dictionary = sim._squad_body(z.target)
		if not x.is_empty():
			z.to = x.pos
		z.pos = z.from.lerp(z.to, clampf(1.0 - z.t / z.time, 0.0, 1.0))
		if z.t <= 0.0:
			if not x.is_empty():
				sim._hurt_squad(x, z.dmg)
			sim.events.append({"type": "spat", "pos": z.to, "kind": z.kind})
		return true
	if z.kind == "bile":
		if z.t <= 0.0:
			for list: Array in [sim.units, sim.turrets]:
				for x: Dictionary in list:
					if x.hp > 0.0 and not x.get("air", false) and x.pos.distance_to(z.pos) <= z.radius + sim._radius(x):
						sim._hurt_squad(x, z.dmg)
			sim.events.append({"type": "bile", "pos": z.pos, "radius": z.radius})
		return true
	return false


## Calls the nearest fallen in its reach back up, once each.
static func _raise(sim: RefCounted, b: Dictionary, r: Dictionary) -> void:
	b.call_cd = b.get("call_cd", r.every * 0.5) - DT
	if b.call_cd > 0.0 or sim.graves.is_empty():
		return
	var near: Array = sim.graves.filter(func(g: Dictionary) -> bool: return g.pos.distance_to(b.pos) <= r.reach)
	if near.is_empty():
		return
	b.call_cd = r.every
	for g: Dictionary in near.slice(0, int(r.n)):
		sim.graves.erase(g)
		sim._add_bug("basic", g.pos)
		var up: Dictionary = sim.bugs[-1]
		up.hp = up.max_hp * r.hp
		up.risen = true
		up.was = up.pos
		up.stun = r.time
		sim.events.append({"type": "risen", "id": up.id, "kind": up.kind, "pos": g.pos})
	sim.events.append({"type": "call", "id": b.id, "kind": b.kind, "pos": b.pos})
