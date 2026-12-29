extends RefCounted
## Beasts, the second batch of troops: what only these units do. Squad calls the hooks (docs/units/kits.md).
## `sim` is the Squad; it is untyped because Squad preloads this file.

const D := preload("res://sim/squad_defs.gd")
const TICKS := ["dive", "egg", "maw"] # the pack, passives and abilities `tick` is for
const DT := D.DT
const LOOK := 6 # ticks between two looks round for a wasp
const SHELL := 1.4 # seconds an opened egg's shell lies about
const LIP := 0.3 # how far from touching a Tunnel Worm its mouth takes a troop
const HOLE := 0.8 # and from the middle of its other mouth
const CLICK := 1.0 # how close to a mouth an order must be to mean it


## False refuses a cast before anything is paid for it.
static func can_use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2) -> bool:
	if a.name == "bore":
		var r: int = sim.room_at(at)
		return r >= 0 and r != u.room and sim.rooms[r].home and sim.walkable(Vector2i(at.floor()))
	return true


## Does a paid cast of one of this file's own abilities.
static func use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2, _power: float) -> void:
	match a.name:
		"murk":
			sim.zones.append({"kind": "murk", "pos": at, "radius": a.radius, "cut": a.cut, "t": float(a.time), "time": float(a.time)})
		"bore":
			if u.has("far_mouth"):
				u.far_mouth.t = 0.0
			u.far_mouth = {"kind": "maw", "owner": u.id, "pos": at, "room": sim.room_at(at), "radius": 0.9, "t": 1e6, "open": float(a.open), "time": float(a.open), "go": [], "n": 0}
			sim.zones.append(u.far_mouth)


## Once a tick for every unit; `p` is its passive traits.
static func tick(sim: RefCounted, u: Dictionary, s: Dictionary, p: Dictionary) -> void:
	if u.hp <= 0.0:
		return
	if p.has("dive"):
		_dive(sim, u, p.dive)
	elif p.has("egg"):
		_sit(sim, u, s)
		if sim.state == "wave" and (sim.wave > 0 or "rival" in sim) and u.get("warm", 0.0) < p.egg.time:
			u.warm = u.get("warm", 0.0) + DT * (1.0 + sim.warmth())
			if u.warm >= p.egg.time:
				# Opened with the zones: the unit list is being walked now.
				sim.zones.append({"kind": "eggshell", "egg": u.id, "pos": u.pos, "radius": 0.5, "t": SHELL})
	elif p.has("maw"):
		_sit(sim, u, s)
		if not u.has("brand"):
			u.brand = _brand(sim)
	if u.order.has("hole"):
		_enter(sim, u, s)


## Once per blow, after the wind-up. True when it was handled here.
static func attack(sim: RefCounted, u: Dictionary, s: Dictionary, foe: Dictionary, dmg: float) -> bool:
	if s.has("lash"):
		_lash(sim, u, s, foe, dmg)
		return true
	if s.get("passive", {}).has("dive"):
		sim._hurt_bug(foe, dmg * D.edge(s, D.BUGS[foe.kind].weight))
		sim.events.append({"type": "spent", "id": u.id, "kind": u.kind, "pos": foe.pos, "from": u.pos, "dir": u.aim})
		u.raised = true # nothing is left of it to stand up again
		sim._hurt_squad(u, INF)
		return true
	return false


## A shot arriving; `target` is empty if its bug is gone.
static func landed(_sim: RefCounted, _shot: Dictionary, _target: Dictionary) -> void:
	pass


## Once a tick for every zone. True when the kind is this file's own (Squad then leaves it alone).
static func zone(sim: RefCounted, z: Dictionary) -> bool:
	match z.kind:
		"murk":
			if (sim.tick % 3) == 0 or z.t >= z.time - DT * 1.5:
				for u: Dictionary in sim.units:
					if u.pos.distance_to(z.pos) <= z.radius:
						u.murk = maxf(z.cut, u.murk) if _murky(sim, u) else float(z.cut)
						u.murk_until = sim.tick + 3
		"eggshell":
			if z.egg != -1:
				_open(sim, z)
				z.egg = -1
		"maw":
			_swallow(sim, z)
		_:
			return false
	return true


## Once a tick for every bug with a `spell` (any value a kit has put on it). True when the bug's whole turn is done here.
static func spelled(_sim: RefCounted, _b: Dictionary, _s: Dictionary) -> bool:
	return false


## What is left of a bite on a unit, before its armor.
static func soften(sim: RefCounted, u: Dictionary, dmg: float, _from: Dictionary) -> float:
	return dmg * (1.0 - u.murk) if _murky(sim, u) else dmg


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
		"murk":
			return _shelter(sim, u, a)
		"bore":
			if u.has("far_mouth"):
				return {}
			# A way back to the area nearest the crystal, or on from there to the next one.
			var best := -1
			for r: int in sim.homes():
				if r != u.room and (best < 0 or sim.flow_at(sim.rooms[r].centre) < sim.flow_at(sim.rooms[best].centre)):
					best = r
			return {"at": sim.rooms[best].centre, "worth": 40.0} if best >= 0 else {}
	return {}


## Whether a dark cloud covers `u`.
static func _murky(sim: RefCounted, u: Dictionary) -> bool:
	return u.get("murk_until", -1) >= sim.tick


## The spot where a cloud covers the most troops that are being bitten.
static func _shelter(sim: RefCounted, u: Dictionary, a: Dictionary) -> Dictionary:
	var held: Array = []
	for v: Dictionary in sim.units:
		if held.size() < 24 and v.pos.distance_to(u.pos) <= a.reach + a.radius and not v.air and not _murky(sim, v) and not sim.near(v.pos, 1.2).is_empty():
			held.append(v)
	var best := {}
	for i in range(0, held.size(), 1 + held.size() / 10):
		var c: Vector2 = held[i].pos
		if c.distance_to(u.pos) > a.reach:
			continue
		var n: int = held.filter(func(v: Dictionary) -> bool: return v.pos.distance_to(c) <= a.radius).size()
		if n >= 2 and n * 80.0 > best.get("worth", 0.0):
			best = {"at": c, "worth": n * 80.0}
	return best


## Everything on the ground in front of it, out to the end of its lash.
static func _lash(sim: RefCounted, u: Dictionary, s: Dictionary, foe: Dictionary, dmg: float) -> void:
	var span: float = sim.reach(u, s) + s.r
	var half: float = deg_to_rad(s.lash.arc) / 2.0
	for b: Dictionary in sim.within(s, u.pos, span):
		var d: Vector2 = b.pos - u.pos
		# A body counts as soon as its edge is inside the arc.
		if b.get("lift", 0.0) <= 0.0 and absf(angle_difference(u.aim, d.angle())) <= half + asin(minf(1.0, D.BUGS[b.kind].r / maxf(0.01, d.length()))):
			sim._hurt_bug(b, dmg * D.edge(s, D.BUGS[b.kind].weight))
	sim.events.append({"type": "strike", "id": u.id, "target": foe.id, "kind": u.kind, "pos": foe.pos, "dir": u.aim, "reach": span, "half": half})


# --- Dart Wasp ---

## Off at the nearest flyer or heavy bug that needs one more; afterwards, if it is cheated of it, back to its post.
static func _dive(sim: RefCounted, u: Dictionary, p: Dictionary) -> void:
	u.dash_cd = 1.0 # it is off by itself, not by Squad's own charge
	if u.order.type == "attack":
		u.dash = 0.1
		return
	if sim.state != "wave" or u.order.type in ["move", "attack_own"] or (sim.tick + u.id) % LOOK != 0:
		return
	var foe := _worthy(sim, u, p.range)
	if foe.is_empty():
		return
	u.queue.push_front({"type": "attack_move", "at": u.order.at, "target": -1, "n": 1})
	u.order = {"type": "attack", "at": foe.pos, "target": foe.id}
	u.dash = 0.1
	sim.events.append({"type": "dive", "id": u.id, "kind": u.kind, "pos": u.pos, "to": foe.pos})


## The nearest flyer or heavy bug in reach that the wasps already on their way will not finish. In a match, others too once there are none.
static func _worthy(sim: RefCounted, u: Dictionary, span: float) -> Dictionary:
	var suits := func(b: Dictionary) -> bool: return D.BUGS[b.kind].weight == "heavy" or D.BUGS[b.kind].get("air", false)
	var able: Array = sim.near(u.pos, span)
	if not "rival" in sim or sim.bugs.any(suits): # with none left of them anywhere it takes whom it finds, or a fight would never end
		able = able.filter(suits)
	if able.is_empty():
		return {}
	var doom := {}
	for v: Dictionary in sim.units:
		if v.order.type == "attack" and D.stats(v.kind).get("passive", {}).has("dive"):
			doom[v.order.target] = doom.get(v.order.target, 0.0) + _sting(sim, v, sim.find(v.order.target))
	var best := {}
	var bd := INF
	for b: Dictionary in able:
		var d: float = b.pos.distance_squared_to(u.pos)
		if d < bd and b.hp > doom.get(b.id, 0.0):
			bd = d
			best = b
	return best


## What one wasp takes off a bug.
static func _sting(sim: RefCounted, u: Dictionary, b: Dictionary) -> float:
	if not b.has("slow"):
		return 0.0
	var k: Dictionary = D.BUGS[b.kind]
	return sim.unit_stat(u, "dmg") * D.edge(D.stats(u.kind), k.weight) - k.get("armor", 0.0)


# --- those that never move ---

## Stays where it landed, clear of the others that cannot step aside for it.
static func _sit(sim: RefCounted, u: Dictionary, s: Dictionary) -> void:
	if not u.has("laid") and not "rival" in sim: # in a match it lies where it was put
		u.laid = true
		var fixed: Array = sim.turrets + sim.units.filter(func(v: Dictionary) -> bool: return v.id != u.id and (v.moded or D.stats(v.kind).speed <= 0.0))
		var body := minf(s.r, D.WALL_R)
		for i in 80:
			var at: Vector2 = u.pos + Vector2.from_angle(i * 2.4) * 0.3 * sqrt(i)
			if sim.room_at(at) == u.room and sim._clearance(at, body, false) >= body and fixed.all(func(x: Dictionary) -> bool: return x.pos.distance_to(at) >= s.r + sim._radius(x) + 0.1):
				u.pos = at
				u.last = at
				break
	if u.order.type != "hold":
		u.order = {"type": "hold", "at": u.pos, "target": -1}
		u.queue.clear()


## Who can come out of an egg: every basic beast but another egg.
static func brood() -> Array:
	return D.UNITS.keys().filter(func(k: String) -> bool:
		var s: Dictionary = D.UNITS[k]
		return s.pack == "beasts" and s.has("shop") and not s.has("from") and not s.has("tier") and not s.get("hatch", false) and not s.get("passive", {}).has("egg"))


## The egg makes way for what was in it, in the numbers one buy of that gives.
static func _open(sim: RefCounted, z: Dictionary) -> void:
	var u: Dictionary = sim._unit(z.egg)
	if u.is_empty() or u.hp <= 0.0:
		z.t = 0.0
		return
	if sim.has_method("hatch_out"):
		sim.hatch_out(u)
		return
	sim.units.erase(u)
	sim._ids.erase(u.id)
	var pool := brood()
	var kind: String = pool[sim.rng.randi_range(0, pool.size() - 1)]
	for i in int(D.UNITS[kind].get("brood", 1)):
		var y: Dictionary = sim._add_unit(kind, u.pos, u.rank, u.room)
		# A copy's young last no longer than the copy, and what an egg was given stays with it.
		for k: String in ["expires", "ghost", "boon"]:
			if u.has(k):
				y[k] = u[k]
	sim.events.append({"type": "hatch", "id": u.id, "kind": u.kind, "pos": u.pos, "born": kind})


# --- Tunnel Worm ---

## The lowest number no other worm wears: it tells the view which mouths belong together.
static func _brand(sim: RefCounted) -> int:
	var worn: Array = sim.units.map(func(v: Dictionary) -> int: return v.get("brand", -1))
	var n := 0
	while n in worn:
		n += 1
	return n


## Squad.order asks this for every unit told to move: one aimed at a mouth, from the area of either, goes through.
static func route(sim: RefCounted, u: Dictionary, o: Dictionary, at: Vector2) -> void:
	if u.air or u.has("expires") or D.stats(u.kind).speed <= 0.0:
		return
	for z: Dictionary in sim.zones:
		if z.kind != "maw" or z.t <= 0.0:
			continue
		var w: Dictionary = sim._unit(z.owner)
		if w.is_empty() or not u.room in [w.room, z.room]:
			continue
		if o.target == w.id or o.target < 0 and (at.distance_to(z.pos) <= CLICK or at.distance_to(w.pos) <= CLICK):
			o.at = w.pos if u.room == w.room else z.pos
			o.target = -1
			o.n = 1
			o.erase("flock")
			o.hole = w.id
			return


## One on its way to a mouth steps in when it is there. With the way gone it just walks on to where that was.
static func _enter(sim: RefCounted, u: Dictionary, s: Dictionary) -> void:
	var w: Dictionary = sim._unit(u.order.hole)
	var z: Dictionary = w.get("far_mouth", {})
	if z.is_empty() or z.t <= 0.0 or not u.room in [w.room, z.room]:
		u.order.erase("hole")
	elif u.pos.distance_to(w.pos) <= sim.ustats(w).r + s.r + LIP if u.room == w.room else u.pos.distance_to(z.pos) <= HOLE:
		z.go.append(u.id)
		u.order.erase("hole")


static func _swallow(sim: RefCounted, z: Dictionary) -> void:
	var w: Dictionary = sim._unit(z.owner)
	if w.is_empty() or w.hp <= 0.0 or w.room == z.room or not is_same(w.get("far_mouth"), z):
		z.t = 0.0
		return
	z.t = 1e6
	z.open = maxf(0.0, z.open - DT)
	for id: int in z.go:
		var u: Dictionary = sim._unit(id)
		if u.is_empty() or u.hp <= 0.0:
			continue
		var back: bool = u.room == z.room
		var r: int = w.room if back else z.room
		var mouth: Vector2 = w.pos if back else z.pos
		var out := mouth
		for i in 12:
			# The worm itself is solid: they come out round it.
			out = mouth + Vector2.from_angle((z.n + i) * 2.4) * ((sim.ustats(w).r + D.stats(u.kind).r + 0.1 if back else 0.2) + 0.2 * sqrt(z.n % 9))
			if sim.room_at(out) == r and sim.walkable(Vector2i(out.floor())):
				break
			out = sim.room_point(r, mouth)
		z.n += 1
		sim.events.append({"type": "mouthful", "id": w.id, "kind": w.kind, "pos": z.pos if back else w.pos, "back": back})
		sim._go_under(u, out, u.pos.distance_to(out) / (sim.ustats(w).passive.maw.trip + z.open))
	z.go.clear()
